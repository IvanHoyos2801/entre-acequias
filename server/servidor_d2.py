"""Servidor HTTP/HTTPS+JSON aislado con persistencia SQLite y autenticación PBKDF2
para Entre Acequias D2 (v1.1.0).
Usa únicamente biblioteca estándar de Python (http.server, sqlite3, hashlib, hmac, secrets, ssl, json).
Nunca importa saldos de partidas locales.
Ejecución:
  python3 server/servidor_d2.py [--host 127.0.0.1 --port 8765 --db servidor_d2.sqlite]
  python3 server/servidor_d2.py --host 0.0.0.0 --port 8443 --db servidor_d2.sqlite --cert cert.pem --key key.pem
"""
from __future__ import annotations

import argparse
from contextlib import closing
import hashlib
import hmac
import json
import os
import re
import secrets
import sqlite3
import ssl
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

VERSION_SERVIDOR = "1.2.0"
PBKDF2_ITERACIONES = 100_000
MAX_BODY_BYTES = 65_536
MAX_COMPROBANTES = 4_000
MAX_IPS_LIMITADOR = 4_096
TOKEN_TTL_DEFAULT = 7 * 86_400
TOKENS_DEMO_PERMANENTES = {"tok_vuelta", "tok_sauzal", "tok_espiga"}


class LimitadorTasa:
    """Rate limiter en memoria por IP (ventana deslizante de 60 s con purga automática)."""
    def __init__(self, rpm_general: int = 120, rpm_auth: int = 20) -> None:
        self._lock = threading.Lock()
        self.rpm_general = max(10, int(rpm_general))
        self.rpm_auth = max(5, int(rpm_auth))
        self._hits_gen: dict[str, list[float]] = {}
        self._hits_auth: dict[str, list[float]] = {}

    def _purgar_si_crece(self, mapa: dict[str, list[float]], corte: float) -> None:
        if len(mapa) < MAX_IPS_LIMITADOR:
            return
        muertas = [k for k, v in mapa.items() if not v or v[-1] <= corte]
        for k in muertas:
            mapa.pop(k, None)
        while len(mapa) >= MAX_IPS_LIMITADOR:
            mapa.pop(next(iter(mapa)))

    def permitir(self, ip: str, es_auth: bool = False) -> bool:
        ahora = time.monotonic()
        corte = ahora - 60.0
        with self._lock:
            mapa = self._hits_auth if es_auth else self._hits_gen
            self._purgar_si_crece(mapa, corte)
            limite = self.rpm_auth if es_auth else self.rpm_general
            hist = [t for t in mapa.get(ip, []) if t > corte]
            if len(hist) >= limite:
                mapa[ip] = hist
                return False
            hist.append(ahora)
            mapa[ip] = hist
            return True


def _hash_clave(clave: str, salt_hex: str) -> str:
    return hashlib.pbkdf2_hmac("sha256", clave.encode("utf-8"), bytes.fromhex(salt_hex), PBKDF2_ITERACIONES).hex()


class EstadoServidorD2:
    def __init__(
        self,
        db_path: str | None = None,
        token_ttl_sec: int = TOKEN_TTL_DEFAULT,
        habilitar_demo: bool = True,
    ) -> None:
        self._lock = threading.Lock()
        self.db_path = db_path
        self.token_ttl_sec = max(60, int(token_ttl_sec))
        self.habilitar_demo = bool(habilitar_demo)
        self.wal_activo = False
        self.seq = 0
        self.cuentas: dict[str, dict[str, Any]] = {}
        self.tokens: dict[str, str] = {}
        self.tokens_expira: dict[str, int] = {}
        self.usuarios: dict[str, dict[str, Any]] = {}
        self.comprobantes: dict[str, dict[str, Any]] = {}
        self.publicaciones: dict[str, dict[str, Any]] = {}
        self.remates: dict[str, dict[str, Any]] = {}
        self.contratistas: dict[str, dict[str, Any]] = {}

        if db_path:
            self._init_db()
            if not self._cargar_db():
                if self.habilitar_demo:
                    self._sembrar_cuentas_demo()
                self._guardar_db()
            elif not self.habilitar_demo:
                for tk in list(TOKENS_DEMO_PERMANENTES):
                    self.tokens.pop(tk, None)
                    self.tokens_expira.pop(tk, None)
        elif self.habilitar_demo:
            self._sembrar_cuentas_demo()

    def _sembrar_cuentas_demo(self) -> None:
        self.registrar_cuenta("la_vuelta", "tok_vuelta", "La Vuelta", 120, {"valle": {"harina": 10}})
        self.registrar_cuenta("el_sauzal", "tok_sauzal", "El Sauzal", 200, {"valle": {"harina": 6}})
        self.registrar_cuenta("la_espiga", "tok_espiga", "La Espiga", 180, {"valle": {"harina": 4}})

    def _conectar_db(self) -> sqlite3.Connection:
        assert self.db_path is not None
        con = sqlite3.connect(self.db_path, timeout=5.0)
        con.execute("PRAGMA busy_timeout=5000")
        con.execute("PRAGMA journal_mode=WAL")
        con.execute("PRAGMA synchronous=NORMAL")
        return con

    def _init_db(self) -> None:
        assert self.db_path is not None
        Path(self.db_path).parent.mkdir(parents=True, exist_ok=True)
        with closing(self._conectar_db()) as con:
            modo = con.execute("PRAGMA journal_mode=WAL").fetchone()
            self.wal_activo = bool(modo and str(modo[0]).lower() == "wal")
            con.execute("CREATE TABLE IF NOT EXISTS estado_kv (clave TEXT PRIMARY KEY, valor TEXT NOT NULL)")
            con.commit()

    def _cargar_db(self) -> bool:
        if not self.db_path or not Path(self.db_path).is_file():
            return False
        with closing(self._conectar_db()) as con:
            fila = con.execute("SELECT valor FROM estado_kv WHERE clave = 'snapshot'").fetchone()
            if not fila:
                return False
            snap = json.loads(fila[0])
            self.seq = int(snap["seq"])
            self.cuentas = snap["cuentas"]
            self.tokens = snap["tokens"]
            self.tokens_expira = {str(k): int(v) for k, v in snap.get("tokens_expira", {}).items()}
            self.usuarios = snap.get("usuarios", {})
            self.comprobantes = snap["comprobantes"]
            self.publicaciones = snap["publicaciones"]
            self.remates = snap.get("remates", {})
            self.contratistas = snap.get("contratistas", {})
            return True

    def _guardar_db(self) -> None:
        if not self.db_path:
            return
        snap = json.dumps(
            {
                "seq": self.seq,
                "cuentas": self.cuentas,
                "tokens": self.tokens,
                "tokens_expira": self.tokens_expira,
                "usuarios": self.usuarios,
                "comprobantes": self.comprobantes,
                "publicaciones": self.publicaciones,
                "remates": self.remates,
                "contratistas": self.contratistas,
            },
            ensure_ascii=False,
        )
        with closing(self._conectar_db()) as con:
            con.execute(
                "INSERT INTO estado_kv (clave, valor) VALUES ('snapshot', ?) "
                "ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor",
                (snap,),
            )
            con.commit()

    def registrar_cuenta(self, cid: str, token: str, alias: str, pesos: int, plazas: dict[str, dict[str, int]]) -> None:
        self.cuentas[cid] = {
            "id": cid,
            "alias": alias,
            "revision": 1,
            "pesos": int(pesos),
            "comision_resto": 0,
            "plazas": {p: dict(v) for p, v in plazas.items()},
        }
        self.tokens[token] = cid

    def _purgar_estado_vencido(self, ahora_ts: int) -> None:
        expirados = [
            tk for tk, exp in list(self.tokens_expira.items())
            if tk not in TOKENS_DEMO_PERMANENTES and exp > 0 and ahora_ts > exp
        ]
        for tk in expirados:
            self.tokens.pop(tk, None)
            self.tokens_expira.pop(tk, None)
        while len(self.comprobantes) > MAX_COMPROBANTES:
            self.comprobantes.pop(next(iter(self.comprobantes)))

    def _registrar_comprobante(self, req_id: str, res: dict[str, Any]) -> None:
        if not req_id:
            return
        self.comprobantes[req_id] = dict(res)
        while len(self.comprobantes) > MAX_COMPROBANTES:
            self.comprobantes.pop(next(iter(self.comprobantes)))

    def procesar(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self._lock:
            ahora_ts = int(time.time())
            self._purgar_estado_vencido(ahora_ts)
            req_id = str(payload.get("request_id", ""))
            if req_id and req_id in self.comprobantes:
                return dict(self.comprobantes[req_id])

            accion = str(payload.get("action", ""))
            args = payload.get("args", {}) or {}

            # Acciones públicas de registro e inicio de sesión (PBKDF2-SHA256 salteado)
            if accion == "registrar_usuario":
                usuario = str(args.get("usuario", "")).strip().lower()
                clave = str(args.get("clave", ""))
                alias = str(args.get("alias", usuario or "Productor")).strip()[:32]
                if not re.fullmatch(r"[a-z0-9_]{3,24}", usuario) or len(clave) < 4:
                    return {"ok": False, "codigo": "CREDENCIALES_INVALIDAS", "mensaje": "Usuario (3-24 alfanum.) y clave (mín. 4 caracteres)."}
                if usuario in self.usuarios or usuario in self.cuentas:
                    return {"ok": False, "codigo": "USUARIO_EXISTENTE", "mensaje": "Ese usuario ya existe en el servidor."}
                salt_hex = secrets.token_hex(16)
                token_nuevo = "tok_" + secrets.token_hex(16)
                # Economía D2 siempre nace aislada, nunca importa saldos locales.
                self.registrar_cuenta(usuario, token_nuevo, alias or usuario, 120, {"valle": {"harina": 10}})
                ahora_ts = int(time.time())
                self.tokens_expira[token_nuevo] = ahora_ts + self.token_ttl_sec
                self.usuarios[usuario] = {"cuenta_id": usuario, "salt": salt_hex, "hash": _hash_clave(clave, salt_hex)}
                res_reg = {
                    "ok": True,
                    "token": token_nuevo,
                    "token_expira": self.tokens_expira[token_nuevo],
                    "cuenta": dict(self.cuentas[usuario]),
                    "revision": 1,
                    "request_id": req_id,
                    "timestamp": ahora_ts,
                }
                self._registrar_comprobante(req_id, res_reg)
                self._guardar_db()
                return res_reg

            if accion == "iniciar_sesion":
                usuario = str(args.get("usuario", "")).strip().lower()
                clave = str(args.get("clave", ""))
                rec = self.usuarios.get(usuario)
                if not rec or not hmac.compare_digest(rec["hash"], _hash_clave(clave, rec["salt"])):
                    return {"ok": False, "codigo": "LOGIN_INVALIDO", "mensaje": "Usuario o contraseña incorrectos."}
                token_nuevo = "tok_" + secrets.token_hex(16)
                cid_u = str(rec["cuenta_id"])
                # Mantener como máximo 3 sesiones activas por usuario (evita fuga de tokens)
                tks_u = [k for k, v in self.tokens.items() if v == cid_u and k not in TOKENS_DEMO_PERMANENTES]
                while len(tks_u) >= 3:
                    viejo = tks_u.pop(0)
                    self.tokens.pop(viejo, None)
                    self.tokens_expira.pop(viejo, None)
                self.tokens[token_nuevo] = cid_u
                self.tokens_expira[token_nuevo] = ahora_ts + self.token_ttl_sec
                self._guardar_db()
                return {
                    "ok": True,
                    "token": token_nuevo,
                    "token_expira": self.tokens_expira[token_nuevo],
                    "cuenta": dict(self.cuentas[cid_u]),
                    "revision": int(self.cuentas[cid_u]["revision"]),
                    "request_id": req_id,
                    "timestamp": ahora_ts,
                }

            token = str(payload.get("token", ""))
            if token in TOKENS_DEMO_PERMANENTES and not self.habilitar_demo:
                return {"ok": False, "codigo": "NO_AUTENTICADO"}
            cid = self.tokens.get(token)
            if not cid:
                return {"ok": False, "codigo": "NO_AUTENTICADO"}
            if token not in TOKENS_DEMO_PERMANENTES:
                exp_ts = int(self.tokens_expira.get(token, 0))
                if exp_ts > 0 and int(time.time()) > exp_ts:
                    self.tokens.pop(token, None)
                    self.tokens_expira.pop(token, None)
                    self._guardar_db()
                    return {"ok": False, "codigo": "TOKEN_EXPIRADO", "mensaje": "Tu sesión venció. Iniciá sesión nuevamente."}
            cuenta = self.cuentas.get(cid)
            if not cuenta:
                return {"ok": False, "codigo": "NO_AUTENTICADO"}
            expected_rev = int(payload.get("expected_revision", -1))
            if expected_rev >= 0 and cuenta["revision"] != expected_rev:
                return {"ok": False, "codigo": "REVISION_OBSOLETA", "revision_actual": cuenta["revision"]}

            res: dict[str, Any]
            if accion == "estado":
                res = {
                    "ok": True,
                    "cuenta": dict(cuenta),
                    "publicaciones": list(self.publicaciones.values()),
                    "remates": list(self.remates.values()),
                    "contratistas": list(self.contratistas.values()),
                }
            elif accion == "publicar_venta":
                plaza = str(args.get("plaza", "valle"))
                prod = str(args.get("producto", ""))
                cant = int(args.get("cantidad", 0))
                precio = int(args.get("precio", 0))
                stock = int(cuenta["plazas"].get(plaza, {}).get(prod, 0))
                if cant <= 0 or precio <= 0 or stock < cant:
                    res = {"ok": False, "codigo": "STOCK_INSUFICIENTE"}
                else:
                    cuenta["plazas"][plaza][prod] = stock - cant
                    self.seq += 1
                    pid = f"pub_{self.seq:04d}"
                    self.publicaciones[pid] = {
                        "id": pid, "vendedor": cid, "plaza": plaza,
                        "producto": prod, "pendiente": cant, "precio": precio, "activa": True,
                    }
                    res = {"ok": True, "pub_id": pid}
            elif accion == "comprar_bolsa":
                pid = str(args.get("pub_id", ""))
                cant = int(args.get("cantidad", 0))
                pub = self.publicaciones.get(pid) if pid else None
                if pub is None and not pid and cant > 0:
                    plaza_f = str(args.get("plaza", "valle"))
                    prod_f = str(args.get("producto", ""))
                    precio_max = int(args.get("precio_max", 10**9))
                    candidatas = [
                        p for p in self.publicaciones.values()
                        if p["activa"] and p["plaza"] == plaza_f and p["producto"] == prod_f
                        and p["vendedor"] != cid and p["pendiente"] >= cant and int(p["precio"]) <= precio_max
                    ]
                    candidatas.sort(key=lambda p: (int(p["precio"]), str(p["id"])))
                    pub = candidatas[0] if candidatas else None
                if not pub or not pub["activa"] or pub["pendiente"] < cant or cant <= 0:
                    res = {"ok": False, "codigo": "SIN_OFERTA"}
                elif pub["vendedor"] == cid:
                    res = {"ok": False, "codigo": "COMPRA_PROPIA"}
                else:
                    bruto = cant * int(pub["precio"])
                    if cuenta["pesos"] < bruto:
                        res = {"ok": False, "codigo": "SALDO_INSUFICIENTE"}
                    else:
                        vend = self.cuentas[pub["vendedor"]]
                        com, resto = divmod(vend["comision_resto"] + bruto, 20)
                        cuenta["pesos"] -= bruto
                        cuenta["plazas"].setdefault(pub["plaza"], {})
                        cuenta["plazas"][pub["plaza"]][pub["producto"]] = cuenta["plazas"][pub["plaza"]].get(pub["producto"], 0) + cant
                        vend["pesos"] += bruto - com
                        vend["comision_resto"] = resto
                        vend["revision"] += 1
                        pub["pendiente"] -= cant
                        if pub["pendiente"] == 0:
                            pub["activa"] = False
                        res = {"ok": True, "pub_id": pub["id"], "comprado": cant, "bruto": bruto, "comision": com, "resto_vendedor": resto}
            elif accion == "publicar_remate":
                animal_id = str(args.get("animal_id", "")).strip()
                base = int(args.get("base", 40))
                flete = max(0, int(args.get("flete", 4)))
                if not animal_id or base <= 0:
                    res = {"ok": False, "codigo": "REMATE_INVALIDO"}
                else:
                    self.seq += 1
                    rid = f"rem_{self.seq:04d}"
                    self.remates[rid] = {
                        "id": rid, "animal_id": animal_id, "vendedor": cid,
                        "especie": str(args.get("especie", "Cabra criolla")),
                        "base": base, "flete": flete, "oferta_actual": 0, "postor": "", "cerrado": False,
                    }
                    res = {"ok": True, "remate_id": rid}
            elif accion == "ofertar_remate":
                rid = str(args.get("remate_id", ""))
                monto = int(args.get("monto", 0))
                rm = self.remates.get(rid)
                if not rm or rm["cerrado"]:
                    res = {"ok": False, "codigo": "REMATE_CERRADO"}
                elif rm["vendedor"] == cid:
                    res = {"ok": False, "codigo": "AUTO_OFERTA"}
                else:
                    minimo = rm["base"] if rm["oferta_actual"] == 0 else rm["oferta_actual"] + 1
                    total_nuevo = monto + int(rm["flete"])
                    prev_postor = str(rm.get("postor", ""))
                    prev_retenido = (int(rm["oferta_actual"]) + int(rm["flete"])) if (prev_postor and int(rm["oferta_actual"]) > 0) else 0
                    # Si el mismo postor mejora su propia oferta, solo necesita cubrir la diferencia
                    costo_adicional = (total_nuevo - prev_retenido) if prev_postor == cid else total_nuevo
                    if monto < minimo or cuenta["pesos"] < costo_adicional:
                        res = {"ok": False, "codigo": "OFERTA_INVALIDA"}
                    else:
                        if prev_postor and prev_retenido > 0 and prev_postor != cid and prev_postor in self.cuentas:
                            self.cuentas[prev_postor]["pesos"] += prev_retenido
                            self.cuentas[prev_postor]["revision"] += 1
                        cuenta["pesos"] -= costo_adicional
                        rm["oferta_actual"] = monto
                        rm["postor"] = cid
                        rm["escrow"] = total_nuevo
                        res = {"ok": True, "remate_id": rid, "oferta_actual": monto, "postor": cid}
            elif accion == "cerrar_remate":
                rid = str(args.get("remate_id", ""))
                rm = self.remates.get(rid)
                if not rm:
                    res = {"ok": False, "codigo": "NO_ENCONTRADO"}
                elif rm["vendedor"] != cid:
                    res = {"ok": False, "codigo": "NO_AUTORIZADO", "mensaje": "Solo el vendedor puede cerrar su remate."}
                elif rm["cerrado"]:
                    res = {"ok": True, "remate_id": rid, "ya_cerrado": True}
                else:
                    rm["cerrado"] = True
                    ganador = str(rm.get("postor", ""))
                    oferta = int(rm["oferta_actual"])
                    escrow = int(rm.get("escrow", 0))
                    if ganador and oferta > 0:
                        pago = escrow if escrow > 0 else (oferta + int(rm["flete"]))
                        if escrow <= 0 and ganador in self.cuentas:
                            self.cuentas[ganador]["pesos"] = max(0, self.cuentas[ganador]["pesos"] - pago)
                        vend = self.cuentas.get(rm["vendedor"])
                        com, resto = divmod((vend["comision_resto"] if vend else 0) + oferta, 20)
                        if vend:
                            vend["pesos"] += oferta - com
                            vend["comision_resto"] = resto
                        rm["escrow"] = 0
                        res = {"ok": True, "remate_id": rid, "ganador": ganador, "pago_ganador": pago, "neto_vendedor": oferta - com, "comision": com}
                    else:
                        res = {"ok": True, "remate_id": rid, "ganador": "", "pago_ganador": 0}
            elif accion == "ofrecer_contratista":
                precio = int(args.get("precio", 12))
                if precio <= 0:
                    res = {"ok": False, "codigo": "SERVICIO_INVALIDO"}
                else:
                    self.seq += 1
                    sid = f"cont_{self.seq:04d}"
                    self.contratistas[sid] = {
                        "id": sid, "proveedor": cid,
                        "ruta": str(args.get("ruta", "La Barda -> Los Álamos")),
                        "precio": precio, "estado": "ofrecido", "cliente": "", "escrow": 0,
                    }
                    res = {"ok": True, "servicio_id": sid}
            elif accion == "reservar_contratista":
                sid = str(args.get("servicio_id", ""))
                serv = self.contratistas.get(sid)
                if not serv or serv["estado"] != "ofrecido":
                    res = {"ok": False, "codigo": "YA_RESERVADO"}
                elif serv["proveedor"] == cid or cuenta["pesos"] < int(serv["precio"]):
                    res = {"ok": False, "codigo": "RESERVA_INVALIDA"}
                else:
                    precio = int(serv["precio"])
                    cuenta["pesos"] -= precio
                    serv["estado"] = "reservado"
                    serv["cliente"] = cid
                    serv["escrow"] = precio
                    res = {"ok": True, "servicio_id": sid, "estado": "reservado"}
            elif accion == "entregar_contratista":
                sid = str(args.get("servicio_id", ""))
                serv = self.contratistas.get(sid)
                if not serv or serv["estado"] not in ("reservado", "en_viaje"):
                    res = {"ok": False, "codigo": "ESTADO_INVALIDO"}
                elif cid not in (serv["proveedor"], serv["cliente"]):
                    res = {"ok": False, "codigo": "NO_AUTORIZADO", "mensaje": "Solo el proveedor o el cliente pueden confirmar la entrega."}
                else:
                    precio = int(serv.get("escrow", 0)) or int(serv["precio"])
                    if int(serv.get("escrow", 0)) <= 0 and serv["cliente"] in self.cuentas:
                        self.cuentas[serv["cliente"]]["pesos"] = max(0, self.cuentas[serv["cliente"]]["pesos"] - precio)
                    if serv["proveedor"] in self.cuentas:
                        self.cuentas[serv["proveedor"]]["pesos"] += precio
                        if serv["proveedor"] != cid:
                            self.cuentas[serv["proveedor"]]["revision"] += 1
                    serv["escrow"] = 0
                    serv["estado"] = "devuelto"
                    res = {"ok": True, "servicio_id": sid, "estado": "devuelto", "pagado": precio}
            elif accion == "eliminar_cuenta":
                # Estándar comercial de privacidad: cancela y devuelve escrows pendientes antes de eliminar la cuenta.
                if cid in ("la_vuelta", "el_sauzal", "la_espiga"):
                    res = {"ok": False, "codigo": "CUENTA_DEMO_PROTEGIDA"}
                else:
                    for rm in self.remates.values():
                        if rm.get("cerrado"):
                            continue
                        if rm.get("vendedor") == cid:
                            postor_rm = str(rm.get("postor", ""))
                            esc_rm = int(rm.get("escrow", 0))
                            if postor_rm and esc_rm > 0 and postor_rm != cid and postor_rm in self.cuentas:
                                self.cuentas[postor_rm]["pesos"] += esc_rm
                                self.cuentas[postor_rm]["revision"] += 1
                            rm["escrow"] = 0
                            rm["cerrado"] = True
                        elif rm.get("postor") == cid:
                            rm["postor"] = ""
                            rm["oferta_actual"] = 0
                            rm["escrow"] = 0
                    for sv in self.contratistas.values():
                        if sv.get("estado") in ("ofrecido", "reservado", "en_viaje"):
                            if sv.get("proveedor") == cid:
                                cli_sv = str(sv.get("cliente", ""))
                                esc_sv = int(sv.get("escrow", 0))
                                if cli_sv and esc_sv > 0 and cli_sv != cid and cli_sv in self.cuentas:
                                    self.cuentas[cli_sv]["pesos"] += esc_sv
                                    self.cuentas[cli_sv]["revision"] += 1
                                sv["escrow"] = 0
                                sv["estado"] = "cancelado"
                            elif sv.get("cliente") == cid:
                                sv["cliente"] = ""
                                sv["escrow"] = 0
                                sv["estado"] = "ofrecido"
                    for tk in [k for k, v in self.tokens.items() if v == cid]:
                        self.tokens.pop(tk, None)
                        self.tokens_expira.pop(tk, None)
                    self.usuarios.pop(cid, None)
                    self.cuentas.pop(cid, None)
                    for pub in self.publicaciones.values():
                        if pub.get("vendedor") == cid:
                            pub["activa"] = False
                    self._guardar_db()
                    return {"ok": True, "eliminada": cid, "request_id": req_id, "timestamp": ahora_ts}
            else:
                res = {"ok": False, "codigo": "ACCION_DESCONOCIDA"}

            if res.get("ok") and accion != "estado":
                cuenta["revision"] += 1
            res["revision"] = cuenta["revision"]
            res["request_id"] = req_id
            res["timestamp"] = ahora_ts
            self._registrar_comprobante(req_id, res)
            self._guardar_db()
            return res


def crear_handler(
    estado: EstadoServidorD2,
    tls_activo: bool = False,
    cors_origin: str = "*",
    limitador: LimitadorTasa | None = None,
    trust_proxy: bool = False,
):
    origenes_permitidos = [o.strip() for o in str(cors_origin or "*").split(",") if o.strip()]
    limiter = limitador or LimitadorTasa()

    class Handler(BaseHTTPRequestHandler):
        def _resolver_cors(self) -> str:
            if "*" in origenes_permitidos or not origenes_permitidos:
                return "*"
            req_orig = str(self.headers.get("Origin", "")).strip()
            if req_orig and req_orig in origenes_permitidos:
                return req_orig
            return origenes_permitidos[0]

        def _enviar_cors(self) -> None:
            self.send_header("Access-Control-Allow-Origin", self._resolver_cors())
            self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
            self.send_header("Access-Control-Max-Age", "86400")
            self.send_header("Vary", "Origin")

        def _ip_cliente(self) -> str:
            if trust_proxy:
                partes = [p.strip() for p in str(self.headers.get("X-Forwarded-For", "")).split(",") if p.strip()]
                if partes:
                    return partes[-1]
            return str(self.client_address[0]) if self.client_address else "unknown"

        def do_OPTIONS(self) -> None:
            self.send_response(204)
            self._enviar_cors()
            self.send_header("Content-Length", "0")
            self.end_headers()

        def do_GET(self) -> None:
            ip = self._ip_cliente()
            if not limiter.permitir(ip, es_auth=False):
                cuerpo_429 = json.dumps({"ok": False, "codigo": "RATE_LIMIT", "mensaje": "Demasiadas solicitudes. Esperá un momento."}).encode("utf-8")
                self.send_response(429)
                self._enviar_cors()
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Retry-After", "15")
                self.send_header("Content-Length", str(len(cuerpo_429)))
                self.end_headers()
                self.wfile.write(cuerpo_429)
                return
            if self.path == "/":
                cuerpo = json.dumps({
                    "ok": True,
                    "servicio": "Entre Acequias · Servidor D2",
                    "version": VERSION_SERVIDOR,
                    "endpoints": {"salud": "/salud", "comando": "/comando"},
                    "cors": True,
                }).encode("utf-8")
            elif self.path == "/salud":
                with estado._lock:
                    cuerpo = json.dumps({
                        "ok": True,
                        "version": VERSION_SERVIDOR,
                        "cuentas": len(estado.cuentas),
                        "publicaciones": len(estado.publicaciones),
                        "tls": tls_activo,
                        "cors": True,
                        "wal": estado.wal_activo,
                        "rate_limit": True,
                        "escrow": True,
                        "demo_tokens": estado.habilitar_demo,
                        "token_ttl": estado.token_ttl_sec,
                    }).encode("utf-8")
            else:
                self.send_error(404)
                return
            self.send_response(200)
            self._enviar_cors()
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(cuerpo)))
            self.end_headers()
            self.wfile.write(cuerpo)

        def do_POST(self) -> None:
            if self.path != "/comando":
                self.send_error(404)
                return
            ip = self._ip_cliente()
            if not limiter.permitir(ip, es_auth=False):
                cuerpo_429 = json.dumps({"ok": False, "codigo": "RATE_LIMIT", "mensaje": "Demasiadas solicitudes. Esperá un momento."}).encode("utf-8")
                self.send_response(429)
                self._enviar_cors()
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Retry-After", "15")
                self.send_header("Content-Length", str(len(cuerpo_429)))
                self.end_headers()
                self.wfile.write(cuerpo_429)
                return
            try:
                largo = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                self.send_error(400)
                return
            if largo <= 0 or largo > MAX_BODY_BYTES:
                self.send_error(413 if largo > MAX_BODY_BYTES else 400)
                return
            raw = self.rfile.read(largo)
            try:
                data = json.loads(raw.decode("utf-8"))
                if not isinstance(data, dict):
                    raise ValueError("JSON debe ser objeto")
            except Exception:
                self.send_error(400)
                return
            accion = str(data.get("action", ""))
            if accion in ("registrar_usuario", "iniciar_sesion") and not limiter.permitir(ip, es_auth=True):
                cuerpo_429 = json.dumps({"ok": False, "codigo": "RATE_LIMIT_AUTH", "mensaje": "Demasiados intentos de autenticación."}).encode("utf-8")
                self.send_response(429)
                self._enviar_cors()
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Retry-After", "30")
                self.send_header("Content-Length", str(len(cuerpo_429)))
                self.end_headers()
                self.wfile.write(cuerpo_429)
                return
            resp = estado.procesar(data)
            cuerpo = json.dumps(resp).encode("utf-8")
            self.send_response(200)
            self._enviar_cors()
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(cuerpo)))
            self.end_headers()
            self.wfile.write(cuerpo)

        def log_message(self, format: str, *args: Any) -> None:
            return

    return Handler


def main() -> None:
    parser = argparse.ArgumentParser(description="Servidor D2 aislado de Entre Acequias (SQLite WAL + Auth PBKDF2 + Rate Limit + TLS + CORS)")
    parser.add_argument("--host", default=os.environ.get("HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int, default=int(os.environ.get("PORT", "8765")))
    parser.add_argument("--db", default=os.environ.get("DB_PATH", ""), help="Ruta al archivo SQLite de persistencia")
    parser.add_argument("--cors", default=os.environ.get("CORS_ORIGIN", "*"), help="Origen(es) CORS separados por coma o *")
    parser.add_argument("--rpm", type=int, default=int(os.environ.get("RATE_LIMIT_RPM", "120")), help="Máx. solicitudes/min por IP")
    parser.add_argument("--rpm-auth", type=int, default=int(os.environ.get("RATE_LIMIT_AUTH_RPM", "20")), help="Máx. intentos de login/registro por min por IP")
    parser.add_argument("--token-ttl", type=int, default=int(os.environ.get("TOKEN_TTL_SEC", str(TOKEN_TTL_DEFAULT))), help="TTL de tokens de sesión en segundos")
    parser.add_argument("--cert", default=os.environ.get("TLS_CERT", ""), help="Certificado PEM opcional para activar HTTPS/TLS")
    parser.add_argument("--key", default=os.environ.get("TLS_KEY", ""), help="Clave privada PEM opcional para activar HTTPS/TLS")
    parser.add_argument("--demo-tokens", default=os.environ.get("ENABLE_DEMO_TOKENS", "1"), help="1 para habilitar cuentas demo (0 en producción pública)")
    parser.add_argument("--trust-proxy", default=os.environ.get("TRUST_PROXY", "0"), help="1 si corre detrás de reverse proxy confiable (ej. Render)")
    ns = parser.parse_args()
    tls_activo = bool(ns.cert and ns.key)
    habilitar_demo = str(ns.demo_tokens).strip().lower() not in ("0", "false", "no")
    trust_proxy = str(ns.trust_proxy).strip().lower() in ("1", "true", "yes")
    estado = EstadoServidorD2(ns.db or None, token_ttl_sec=ns.token_ttl, habilitar_demo=habilitar_demo)
    limiter = LimitadorTasa(rpm_general=ns.rpm, rpm_auth=ns.rpm_auth)
    srv = ThreadingHTTPServer((ns.host, ns.port), crear_handler(estado, tls_activo, ns.cors, limiter, trust_proxy=trust_proxy))
    if tls_activo:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(certfile=ns.cert, keyfile=ns.key)
        srv.socket = ctx.wrap_socket(srv.socket, server_side=True)
    proto = "https" if tls_activo else "http"
    print(f"Servidor D2 v{VERSION_SERVIDOR} escuchando en {proto}://{ns.host}:{ns.port}/comando (db={ns.db or 'memoria'})")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()


if __name__ == "__main__":
    main()
