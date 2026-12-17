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

VERSION_SERVIDOR = "1.1.0"
PBKDF2_ITERACIONES = 100_000


def _hash_clave(clave: str, salt_hex: str) -> str:
    return hashlib.pbkdf2_hmac("sha256", clave.encode("utf-8"), bytes.fromhex(salt_hex), PBKDF2_ITERACIONES).hex()


class EstadoServidorD2:
    def __init__(self, db_path: str | None = None) -> None:
        self._lock = threading.Lock()
        self.db_path = db_path
        self.seq = 0
        self.cuentas: dict[str, dict[str, Any]] = {}
        self.tokens: dict[str, str] = {}
        self.usuarios: dict[str, dict[str, Any]] = {}
        self.comprobantes: dict[str, dict[str, Any]] = {}
        self.publicaciones: dict[str, dict[str, Any]] = {}
        self.remates: dict[str, dict[str, Any]] = {}
        self.contratistas: dict[str, dict[str, Any]] = {}

        if db_path:
            self._init_db()
            if not self._cargar_db():
                self._sembrar_cuentas_demo()
                self._guardar_db()
        else:
            self._sembrar_cuentas_demo()

    def _sembrar_cuentas_demo(self) -> None:
        self.registrar_cuenta("la_vuelta", "tok_vuelta", "La Vuelta", 120, {"valle": {"harina": 10}})
        self.registrar_cuenta("el_sauzal", "tok_sauzal", "El Sauzal", 200, {"valle": {"harina": 6}})
        self.registrar_cuenta("la_espiga", "tok_espiga", "La Espiga", 180, {"valle": {"harina": 4}})

    def _init_db(self) -> None:
        assert self.db_path is not None
        Path(self.db_path).parent.mkdir(parents=True, exist_ok=True)
        with closing(sqlite3.connect(self.db_path)) as con:
            con.execute("CREATE TABLE IF NOT EXISTS estado_kv (clave TEXT PRIMARY KEY, valor TEXT NOT NULL)")
            con.commit()

    def _cargar_db(self) -> bool:
        if not self.db_path or not Path(self.db_path).is_file():
            return False
        with closing(sqlite3.connect(self.db_path)) as con:
            fila = con.execute("SELECT valor FROM estado_kv WHERE clave = 'snapshot'").fetchone()
            if not fila:
                return False
            snap = json.loads(fila[0])
            self.seq = int(snap["seq"])
            self.cuentas = snap["cuentas"]
            self.tokens = snap["tokens"]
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
                "usuarios": self.usuarios,
                "comprobantes": self.comprobantes,
                "publicaciones": self.publicaciones,
                "remates": self.remates,
                "contratistas": self.contratistas,
            },
            ensure_ascii=False,
        )
        with closing(sqlite3.connect(self.db_path)) as con:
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

    def procesar(self, payload: dict[str, Any]) -> dict[str, Any]:
        with self._lock:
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
                self.usuarios[usuario] = {"cuenta_id": usuario, "salt": salt_hex, "hash": _hash_clave(clave, salt_hex)}
                res_reg = {
                    "ok": True,
                    "token": token_nuevo,
                    "cuenta": dict(self.cuentas[usuario]),
                    "revision": 1,
                    "request_id": req_id,
                    "timestamp": int(time.time()),
                }
                if req_id:
                    self.comprobantes[req_id] = dict(res_reg)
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
                self.tokens[token_nuevo] = cid_u
                self._guardar_db()
                return {
                    "ok": True,
                    "token": token_nuevo,
                    "cuenta": dict(self.cuentas[cid_u]),
                    "revision": int(self.cuentas[cid_u]["revision"]),
                    "request_id": req_id,
                    "timestamp": int(time.time()),
                }

            token = str(payload.get("token", ""))
            cid = self.tokens.get(token)
            if not cid:
                return {"ok": False, "codigo": "NO_AUTENTICADO"}
            cuenta = self.cuentas[cid]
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
                    if monto < minimo or cuenta["pesos"] < monto + rm["flete"]:
                        res = {"ok": False, "codigo": "OFERTA_INVALIDA"}
                    else:
                        rm["oferta_actual"] = monto
                        rm["postor"] = cid
                        res = {"ok": True, "remate_id": rid, "oferta_actual": monto, "postor": cid}
            elif accion == "cerrar_remate":
                rid = str(args.get("remate_id", ""))
                rm = self.remates.get(rid)
                if not rm:
                    res = {"ok": False, "codigo": "NO_ENCONTRADO"}
                elif rm["cerrado"]:
                    res = {"ok": True, "remate_id": rid, "ya_cerrado": True}
                else:
                    rm["cerrado"] = True
                    ganador = rm["postor"]
                    oferta = int(rm["oferta_actual"])
                    if ganador and oferta > 0:
                        pago = oferta + int(rm["flete"])
                        self.cuentas[ganador]["pesos"] -= pago
                        vend = self.cuentas[rm["vendedor"]]
                        com, resto = divmod(vend["comision_resto"] + oferta, 20)
                        vend["pesos"] += oferta - com
                        vend["comision_resto"] = resto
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
                        "precio": precio, "estado": "ofrecido", "cliente": "",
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
                    serv["estado"] = "reservado"
                    serv["cliente"] = cid
                    res = {"ok": True, "servicio_id": sid, "estado": "reservado"}
            elif accion == "entregar_contratista":
                sid = str(args.get("servicio_id", ""))
                serv = self.contratistas.get(sid)
                if not serv or serv["estado"] not in ("reservado", "en_viaje"):
                    res = {"ok": False, "codigo": "ESTADO_INVALIDO"}
                else:
                    precio = int(serv["precio"])
                    self.cuentas[serv["cliente"]]["pesos"] -= precio
                    self.cuentas[serv["proveedor"]]["pesos"] += precio
                    serv["estado"] = "devuelto"
                    res = {"ok": True, "servicio_id": sid, "estado": "devuelto", "pagado": precio}
            else:
                res = {"ok": False, "codigo": "ACCION_DESCONOCIDA"}

            if res.get("ok") and accion != "estado":
                cuenta["revision"] += 1
            res["revision"] = cuenta["revision"]
            res["request_id"] = req_id
            res["timestamp"] = int(time.time())
            if req_id:
                self.comprobantes[req_id] = dict(res)
            self._guardar_db()
            return res


def crear_handler(estado: EstadoServidorD2, tls_activo: bool = False, cors_origin: str = "*"):
    class Handler(BaseHTTPRequestHandler):
        def _enviar_cors(self) -> None:
            self.send_header("Access-Control-Allow-Origin", cors_origin)
            self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
            self.send_header("Access-Control-Max-Age", "86400")

        def do_OPTIONS(self) -> None:
            self.send_response(204)
            self._enviar_cors()
            self.send_header("Content-Length", "0")
            self.end_headers()

        def do_GET(self) -> None:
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
            largo = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(largo)
            try:
                data = json.loads(raw.decode("utf-8"))
            except Exception:
                self.send_error(400)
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
    parser = argparse.ArgumentParser(description="Servidor D2 aislado de Entre Acequias (SQLite + Auth PBKDF2 + TLS + CORS)")
    parser.add_argument("--host", default=os.environ.get("HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int, default=int(os.environ.get("PORT", "8765")))
    parser.add_argument("--db", default=os.environ.get("DB_PATH", ""), help="Ruta al archivo SQLite de persistencia")
    parser.add_argument("--cors", default=os.environ.get("CORS_ORIGIN", "*"), help="Origen permitido para CORS (ej. * o https://ivanhoyos2801.github.io)")
    parser.add_argument("--cert", default=os.environ.get("TLS_CERT", ""), help="Certificado PEM opcional para activar HTTPS/TLS")
    parser.add_argument("--key", default=os.environ.get("TLS_KEY", ""), help="Clave privada PEM opcional para activar HTTPS/TLS")
    ns = parser.parse_args()
    tls_activo = bool(ns.cert and ns.key)
    srv = ThreadingHTTPServer((ns.host, ns.port), crear_handler(EstadoServidorD2(ns.db or None), tls_activo, ns.cors))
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
