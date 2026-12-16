class_name ServicioConectado
extends RefCounted

## Motor autoritativo de Economía Conectada D2 (EA-022 a EA-026).
## 100% separado de la partida local (nunca importa saldos ni inventarios locales).
## Contratos: multiplayer.md, marketplace.md, logistics.md, cooperatives.md y social.md.

const VENCIMIENTO_PUBLICACION_SEG: int = 172800 # 48 horas
const MAX_SOCIOS_COOP: int = 12
const DURACION_REMATE_SEG: int = 86400          # 24 horas (GDD §27)
const VENTANA_EXTENSION_REMATE_SEG: int = 120   # 2 minutos finales (GDD §27)
const MAX_EXTENSION_REMATE_SEG: int = 600       # +10 minutos máximo acumulado

var reloj_servidor: int = 1000
var _seq: int = 0

var cuentas: Dictionary = {}        # cuenta_id -> Dictionary
var tokens: Dictionary = {}         # token -> cuenta_id
var comprobantes: Dictionary = {}   # request_id -> Dictionary (idempotencia)
var publicaciones: Dictionary = {}  # pub_id -> Dictionary (Bolsa EA-023)
var fletes: Dictionary = {}         # flete_id -> Dictionary (Fletes EA-024)
var cooperativas: Dictionary = {}   # coop_id -> Dictionary (Cooperativas EA-025 + Sede §31-32)
var remates: Dictionary = {}        # remate_id -> Dictionary (Remate hacienda §27)
var contratistas: Dictionary = {}   # serv_id -> Dictionary (Contratistas rurales §33)
var embarques: Dictionary = {}      # emb_id -> Dictionary (Exportación peras §29)
var prestamos_maq: Dictionary = {}  # prest_id -> Dictionary (Préstamo maquinaria §32)
var historial_bolsa: Dictionary = { # Serie para gráfico 24h / 7d / 28d (GDD §26 y §38)
	"24h": [11, 12, 12, 11, 12, 13],
	"7d": [10, 11, 10, 12, 11, 12, 12],
	"28d": [9, 10, 11, 10, 11, 12, 12, 13],
}
var feria: Dictionary = {           # Feria/Copa aislada (EA-026)
	"remitos_registrados": {},      # remito_id -> true
	"cuentas": {},                  # cuenta_id -> {"presupuesto_copa": 100, "puntos": 0}
}


static func crear_demo() -> ServicioConectado:
	var srv := ServicioConectado.new()
	srv.registrar_cuenta("la_vuelta", "tok_vuelta", "La Vuelta", 120, {"valle": {"harina": 10, "trigo": 12}, "puerto_sauzal": {"pera": 16}})
	srv.registrar_cuenta("el_sauzal", "tok_sauzal", "El Sauzal", 200, {"valle": {"harina": 6}, "puerto_sauzal": {"trigo": 8}})
	srv.registrar_cuenta("la_espiga", "tok_espiga", "La Espiga", 180, {"valle": {"harina": 4, "trigo": 10}})
	return srv


func registrar_cuenta(
	cuenta_id: String,
	token: String,
	alias: String,
	pesos_iniciales: int = 100,
	inv_por_plaza: Dictionary = {}
) -> Dictionary:
	if cuentas.has(cuenta_id):
		return {"ok": false, "error": "Cuenta ya registrada"}
	var plazas: Dictionary = {"valle": {}, "puerto_sauzal": {}}
	for plaza in inv_por_plaza:
		plazas[str(plaza)] = (inv_por_plaza[plaza] as Dictionary).duplicate(true)
	cuentas[cuenta_id] = {
		"id": cuenta_id,
		"alias": alias,
		"revision": 1,
		"pesos": maxi(0, pesos_iniciales),
		"reservado": 0,
		"comision_resto": 0,
		"plazas": plazas,
		"capacidad_plaza": 80,
		"buzon": {},
		"edificios": [{"id": "casa", "x": 1, "y": 0}, {"id": "molino", "x": 7, "y": 0}],
		"bloqueados": {},
		"hacienda": {},
	}
	tokens[token] = cuenta_id
	feria["cuentas"][cuenta_id] = {"presupuesto_copa": 100, "puntos": 0}
	return {"ok": true, "cuenta_id": cuenta_id, "revision": 1}


func saldo_disponible(cuenta_id: String) -> int:
	var c: Dictionary = cuentas.get(cuenta_id, {})
	if c.is_empty():
		return 0
	return int(c["pesos"]) - int(c["reservado"])


func stock_en_plaza(cuenta_id: String, plaza: String, producto: String) -> int:
	var c: Dictionary = cuentas.get(cuenta_id, {})
	if c.is_empty():
		return 0
	return int(c["plazas"].get(plaza, {}).get(producto, 0))


func espacio_en_plaza(cuenta_id: String, plaza: String) -> int:
	var c: Dictionary = cuentas.get(cuenta_id, {})
	if c.is_empty():
		return 0
	var total: int = 0
	var mapa: Dictionary = c["plazas"].get(plaza, {})
	for k in mapa:
		total += int(mapa[k])
	return total


func avanzar_reloj(t_nuevo: int) -> void:
	reloj_servidor = maxi(reloj_servidor, t_nuevo)
	_procesar_vencimientos_bolsa()
	_procesar_llegadas_fletes()
	_procesar_cierres_remates()
	_procesar_embarques()
	_procesar_prestamos_maq()


func procesar_comando(
	token: String,
	request_id: String,
	expected_revision: int,
	action: String,
	args: Dictionary = {},
	t_servidor: int = -1
) -> Dictionary:
	if t_servidor >= 0:
		avanzar_reloj(t_servidor)

	# 1. Idempotencia estricta: reintentar la misma solicitud devuelve el comprobante previo.
	if not request_id.is_empty() and comprobantes.has(request_id):
		return (comprobantes[request_id] as Dictionary).duplicate(true)

	# 2. Autenticación
	if not tokens.has(token):
		return {"ok": false, "codigo": "NO_AUTENTICADO", "mensaje": "Token inválido."}
	var cuenta_id: String = str(tokens[token])
	var cuenta: Dictionary = cuentas[cuenta_id]

	# 3. Control de concurrencia optimista (revisión esperada)
	if expected_revision >= 0 and int(cuenta["revision"]) != expected_revision:
		return {
			"ok": false,
			"codigo": "REVISION_OBSOLETA",
			"revision_actual": int(cuenta["revision"]),
			"mensaje": "Estado actualizado; refrescá la previsión antes de confirmar.",
		}

	var res: Dictionary
	match action:
		"publicar_venta":
			res = _cmd_publicar_venta(cuenta_id, args)
		"cancelar_publicacion":
			res = _cmd_cancelar_publicacion(cuenta_id, args)
		"comprar_bolsa":
			res = _cmd_comprar_bolsa(cuenta_id, args)
		"programar_flete":
			res = _cmd_programar_flete(cuenta_id, args)
		"despachar_flete":
			res = _cmd_despachar_flete(cuenta_id, args)
		"cancelar_flete":
			res = _cmd_cancelar_flete(cuenta_id, args)
		"crear_cooperativa":
			res = _cmd_crear_cooperativa(cuenta_id, args)
		"unirse_cooperativa":
			res = _cmd_unirse_cooperativa(cuenta_id, args)
		"aportar_cooperativa":
			res = _cmd_aportar_cooperativa(cuenta_id, args)
		"salir_cooperativa":
			res = _cmd_salir_cooperativa(cuenta_id, args)
		"liquidar_cooperativa":
			res = _cmd_liquidar_cooperativa(cuenta_id, args)
		"visitar_finca":
			res = _cmd_visitar_finca(cuenta_id, args)
		"mover_edificio_visita":
			res = _cmd_mover_edificio_visita(cuenta_id, args)
		"bloquear_cuenta":
			res = _cmd_bloquear_cuenta(cuenta_id, args)
		"registrar_remito_feria":
			res = _cmd_registrar_remito_feria(cuenta_id, args)
		"publicar_remate":
			res = _cmd_publicar_remate(cuenta_id, args)
		"ofertar_remate":
			res = _cmd_ofertar_remate(cuenta_id, args)
		"cerrar_remate":
			res = _cmd_cerrar_remate(cuenta_id, args)
		"asignar_rol_cooperativa":
			res = _cmd_asignar_rol_cooperativa(cuenta_id, args)
		"donar_caja_cooperativa":
			res = _cmd_donar_caja_cooperativa(cuenta_id, args)
		"proponer_gasto_cooperativa":
			res = _cmd_proponer_gasto_cooperativa(cuenta_id, args)
		"aprobar_gasto_cooperativa":
			res = _cmd_aprobar_gasto_cooperativa(cuenta_id, args)
		"aportar_obra_cooperativa":
			res = _cmd_aportar_obra_cooperativa(cuenta_id, args)
		"ofrecer_contratista":
			res = _cmd_ofrecer_contratista(cuenta_id, args)
		"reservar_contratista":
			res = _cmd_reservar_contratista(cuenta_id, args)
		"iniciar_viaje_contratista":
			res = _cmd_iniciar_viaje_contratista(cuenta_id, args)
		"entregar_contratista":
			res = _cmd_entregar_contratista(cuenta_id, args)
		"reservar_embarque":
			res = _cmd_reservar_embarque(cuenta_id, args)
		"cargar_embarque":
			res = _cmd_cargar_embarque(cuenta_id, args)
		"publicar_prestamo_maquinaria":
			res = _cmd_publicar_prestamo_maquinaria(cuenta_id, args)
		"reservar_prestamo_maquinaria":
			res = _cmd_reservar_prestamo_maquinaria(cuenta_id, args)
		_:
			res = {"ok": false, "codigo": "ACCION_DESCONOCIDA", "mensaje": "Acción no soportada."}

	if bool(res.get("ok", false)):
		cuenta["revision"] = int(cuenta["revision"]) + 1
		res["revision"] = int(cuenta["revision"])
	else:
		res["revision"] = int(cuenta["revision"])

	res["request_id"] = request_id
	res["timestamp"] = reloj_servidor
	if not request_id.is_empty():
		comprobantes[request_id] = res.duplicate(true)
	return res


# --- EA-023: Bolsa Nacional ---

func _cmd_publicar_venta(cuenta_id: String, args: Dictionary) -> Dictionary:
	var plaza: String = str(args.get("plaza", "valle"))
	var producto: String = str(args.get("producto", ""))
	var calidad: String = str(args.get("calidad", "estandar"))
	var cantidad: int = int(args.get("cantidad", 0))
	var precio: int = int(args.get("precio", 0))
	if producto.is_empty() or cantidad <= 0 or precio <= 0:
		return {"ok": false, "codigo": "ARGUMENTOS_INVALIDOS", "mensaje": "Indicá producto, cantidad y precio positivos."}
	if stock_en_plaza(cuenta_id, plaza, producto) < cantidad:
		return {"ok": false, "codigo": "STOCK_INSUFICIENTE", "mensaje": "No tenés suficiente %s en %s." % [producto, plaza]}

	var cuenta: Dictionary = cuentas[cuenta_id]
	cuenta["plazas"][plaza][producto] = int(cuenta["plazas"][plaza][producto]) - cantidad
	_seq += 1
	var pub_id: String = "pub_%04d" % _seq
	publicaciones[pub_id] = {
		"id": pub_id,
		"orden": _seq,
		"vendedor": cuenta_id,
		"plaza": plaza,
		"producto": producto,
		"calidad": calidad,
		"cantidad_inicial": cantidad,
		"pendiente": cantidad,
		"precio": precio,
		"creada_en": reloj_servidor,
		"vence_en": reloj_servidor + VENCIMIENTO_PUBLICACION_SEG,
		"activa": true,
	}
	return {"ok": true, "pub_id": pub_id, "pendiente": cantidad, "vence_en": reloj_servidor + VENCIMIENTO_PUBLICACION_SEG}


func _cmd_cancelar_publicacion(cuenta_id: String, args: Dictionary) -> Dictionary:
	var pub_id: String = str(args.get("pub_id", ""))
	if not publicaciones.has(pub_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Publicación inexistente."}
	var pub: Dictionary = publicaciones[pub_id]
	if str(pub["vendedor"]) != cuenta_id or not bool(pub["activa"]) or int(pub["pendiente"]) <= 0:
		return {"ok": false, "codigo": "NO_CANCELABLE", "mensaje": "No queda saldo pendiente cancelable."}

	var devuelto: int = int(pub["pendiente"])
	pub["pendiente"] = 0
	pub["activa"] = false
	var prod: String = str(pub["producto"])
	var c: Dictionary = cuentas[cuenta_id]
	c["buzon"][prod] = int(c["buzon"].get(prod, 0)) + devuelto
	return {"ok": true, "pub_id": pub_id, "devuelto_buzon": devuelto}


func _cmd_comprar_bolsa(comprador_id: String, args: Dictionary) -> Dictionary:
	var plaza: String = str(args.get("plaza", "valle"))
	var producto: String = str(args.get("producto", ""))
	var calidad: String = str(args.get("calidad", "estandar"))
	var cantidad_pedida: int = int(args.get("cantidad", 0))
	var precio_limite: int = int(args.get("precio_max", 0))
	if producto.is_empty() or cantidad_pedida <= 0 or precio_limite <= 0:
		return {"ok": false, "codigo": "ARGUMENTOS_INVALIDOS", "mensaje": "Compra inválida."}

	# Buscar órdenes elegibles excluyendo propias, ordenadas por mejor precio, antigüedad e ID.
	var candidatas: Array = []
	for pid in publicaciones:
		var p: Dictionary = publicaciones[pid]
		if not bool(p["activa"]) or int(p["pendiente"]) <= 0:
			continue
		if str(p["plaza"]) != plaza or str(p["producto"]) != producto or str(p["calidad"]) != calidad:
			continue
		if int(p["precio"]) > precio_limite:
			continue
		if str(p["vendedor"]) == comprador_id:
			continue
		candidatas.append(p)

	if candidatas.is_empty():
		return {"ok": false, "codigo": "SIN_OFERTA", "mensaje": "No hay ofertas externas compatibles dentro de tu precio límite."}

	candidatas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["precio"]) != int(b["precio"]):
			return int(a["precio"]) < int(b["precio"])
		if int(a["creada_en"]) != int(b["creada_en"]):
			return int(a["creada_en"]) < int(b["creada_en"])
		return int(a["orden"]) < int(b["orden"])
	)

	# Liquidación atómica parcial/total contra el libro de órdenes al precio de cada orden previa.
	var comprador: Dictionary = cuentas[comprador_id]
	var comprado_total: int = 0
	var pagado_total: int = 0
	var comision_total: int = 0
	var restante: int = cantidad_pedida
	var operaciones: Array = []

	for pub in candidatas:
		if restante <= 0:
			break
		var precio_u: int = int(pub["precio"])
		var disp_comprador: int = saldo_disponible(comprador_id)
		var max_por_saldo: int = int(floor(float(disp_comprador) / float(precio_u)))
		var llenar: int = mini(restante, mini(int(pub["pendiente"]), max_por_saldo))
		if llenar <= 0:
			break

		var bruto: int = llenar * precio_u
		var vendedor_id: String = str(pub["vendedor"])
		var vendedor: Dictionary = cuentas[vendedor_id]
		var suma_com: int = int(vendedor["comision_resto"]) + bruto
		var comision: int = int(floor(float(suma_com) / 20.0))
		var nuevo_resto: int = suma_com % 20

		# Transacción atómica entre comprador y vendedor
		comprador["pesos"] = int(comprador["pesos"]) - bruto
		if not comprador["plazas"].has(plaza):
			comprador["plazas"][plaza] = {}
		comprador["plazas"][plaza][producto] = int(comprador["plazas"][plaza].get(producto, 0)) + llenar

		vendedor["pesos"] = int(vendedor["pesos"]) + bruto - comision
		vendedor["comision_resto"] = nuevo_resto
		vendedor["revision"] = int(vendedor["revision"]) + 1

		pub["pendiente"] = int(pub["pendiente"]) - llenar
		if int(pub["pendiente"]) <= 0:
			pub["activa"] = false

		comprado_total += llenar
		pagado_total += bruto
		comision_total += comision
		restante -= llenar
		operaciones.append({
			"pub_id": str(pub["id"]),
			"vendedor": vendedor_id,
			"cantidad": llenar,
			"precio": precio_u,
			"bruto": bruto,
			"comision": comision,
			"resto_vendedor": nuevo_resto,
		})

	if comprado_total <= 0:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Saldo insuficiente para completar la compra."}

	return {
		"ok": true,
		"comprado": comprado_total,
		"pagado": pagado_total,
		"comision_total": comision_total,
		"operaciones": operaciones,
	}


func _procesar_vencimientos_bolsa() -> void:
	for pid in publicaciones:
		var p: Dictionary = publicaciones[pid]
		if bool(p["activa"]) and reloj_servidor >= int(p["vence_en"]):
			var sobrante: int = int(p["pendiente"])
			p["pendiente"] = 0
			p["activa"] = false
			if sobrante > 0:
				var vend: Dictionary = cuentas[str(p["vendedor"])]
				var prod: String = str(p["producto"])
				vend["buzon"][prod] = int(vend["buzon"].get(prod, 0)) + sobrante


# --- EA-024: Fletes ---

func _cmd_programar_flete(cuenta_id: String, args: Dictionary) -> Dictionary:
	var origen: String = str(args.get("origen", "valle"))
	var destino: String = str(args.get("destino", "puerto_sauzal"))
	var carga: Dictionary = args.get("carga", {})
	var tarifa: int = int(args.get("tarifa", 4))
	var duracion: int = int(args.get("duracion", 1800))
	var pedido_vence_en: int = int(args.get("pedido_vence_en", 0))
	var salir_ya: bool = bool(args.get("salir_ya", false))

	if origen == destino or carga.is_empty() or tarifa < 0 or duracion <= 0:
		return {"ok": false, "codigo": "FLETE_INVALIDO", "mensaje": "Datos de flete inválidos."}
	if saldo_disponible(cuenta_id) < tarifa:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Saldo insuficiente para tarifa de flete."}

	var total_bultos: int = 0
	for prod in carga:
		var cant: int = int(carga[prod])
		if cant <= 0 or stock_en_plaza(cuenta_id, origen, str(prod)) < cant:
			return {"ok": false, "codigo": "CARGA_INSUFICIENTE", "mensaje": "Falta %s en %s." % [str(prod), origen]}
		total_bultos += cant

	var cuenta: Dictionary = cuentas[cuenta_id]
	if espacio_en_plaza(cuenta_id, destino) + total_bultos > int(cuenta["capacidad_plaza"]):
		return {"ok": false, "codigo": "DESTINO_SIN_ESPACIO", "mensaje": "No hay espacio suficiente en destino."}

	# Reservar fondos y transferir carga al remito único.
	cuenta["reservado"] = int(cuenta["reservado"]) + tarifa
	for prod in carga:
		cuenta["plazas"][origen][str(prod)] = int(cuenta["plazas"][origen][str(prod)]) - int(carga[prod])

	_seq += 1
	var flete_id: String = "flete_%04d" % _seq
	var estado_ini := "en_viaje" if salir_ya else "programado"
	fletes[flete_id] = {
		"id": flete_id,
		"cuenta": cuenta_id,
		"origen": origen,
		"destino": destino,
		"carga": carga.duplicate(true),
		"tarifa": tarifa,
		"duracion": duracion,
		"estado": estado_ini, # "programado" | "en_viaje" | "cumplido" | "cancelado"
		"inicio": reloj_servidor if salir_ya else 0,
		"llegada": (reloj_servidor + duracion) if salir_ya else 0,
		"pedido_vence_en": pedido_vence_en,
		"acreditado": false,
	}
	return {"ok": true, "flete_id": flete_id, "estado": estado_ini, "llegada": int(fletes[flete_id]["llegada"])}


func _cmd_despachar_flete(cuenta_id: String, args: Dictionary) -> Dictionary:
	var flete_id: String = str(args.get("flete_id", ""))
	if not fletes.has(flete_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Flete inexistente."}
	var fl: Dictionary = fletes[flete_id]
	if str(fl["cuenta"]) != cuenta_id or str(fl["estado"]) != "programado":
		return {"ok": false, "codigo": "ESTADO_INVALIDO", "mensaje": "El flete no está pendiente de salida."}
	fl["estado"] = "en_viaje"
	fl["inicio"] = reloj_servidor
	fl["llegada"] = reloj_servidor + int(fl["duracion"])
	return {"ok": true, "flete_id": flete_id, "llegada": int(fl["llegada"])}


func _cmd_cancelar_flete(cuenta_id: String, args: Dictionary) -> Dictionary:
	var flete_id: String = str(args.get("flete_id", ""))
	if not fletes.has(flete_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Flete inexistente."}
	var fl: Dictionary = fletes[flete_id]
	if str(fl["cuenta"]) != cuenta_id or str(fl["estado"]) != "programado":
		return {"ok": false, "codigo": "NO_CANCELABLE", "mensaje": "Solo se puede cancelar antes de salir."}
	var cuenta: Dictionary = cuentas[cuenta_id]
	cuenta["reservado"] = maxi(0, int(cuenta["reservado"]) - int(fl["tarifa"]))
	var origen: String = str(fl["origen"])
	for prod in fl["carga"]:
		cuenta["plazas"][origen][str(prod)] = int(cuenta["plazas"][origen].get(str(prod), 0)) + int(fl["carga"][prod])
	fl["estado"] = "cancelado"
	return {"ok": true, "flete_id": flete_id, "estado": "cancelado"}


func _procesar_llegadas_fletes() -> void:
	for fid in fletes:
		var fl: Dictionary = fletes[fid]
		if str(fl["estado"]) == "en_viaje" and not bool(fl["acreditado"]) and reloj_servidor >= int(fl["llegada"]):
			var cuenta: Dictionary = cuentas[str(fl["cuenta"])]
			var tarifa: int = int(fl["tarifa"])
			# El viaje cumplido se paga siempre, incluso si el pedido hubiera vencido.
			cuenta["reservado"] = maxi(0, int(cuenta["reservado"]) - tarifa)
			cuenta["pesos"] = int(cuenta["pesos"]) - tarifa
			var destino: String = str(fl["destino"])
			if not cuenta["plazas"].has(destino):
				cuenta["plazas"][destino] = {}
			for prod in fl["carga"]:
				cuenta["plazas"][destino][str(prod)] = int(cuenta["plazas"][destino].get(str(prod), 0)) + int(fl["carga"][prod])
			fl["estado"] = "cumplido"
			fl["acreditado"] = true


# --- EA-025: Cooperativas ---

static func repartir_mayores_restos(pago: int, aportes: Array) -> Array[int]:
	# Misma fórmula exacta que simulations/mercado.py (desempate por índice = primera entrega).
	var total: int = 0
	for a in aportes:
		total += int(a)
	var pagos: Array[int] = []
	if total <= 0:
		for _i in range(aportes.size()):
			pagos.append(0)
		return pagos
	var restos: Array[int] = []
	var suma_base: int = 0
	for a in aportes:
		var prod: int = pago * int(a)
		var q: int = int(floor(float(prod) / float(total)))
		var r: int = prod % total
		pagos.append(q)
		restos.append(r)
		suma_base += q
	var indices: Array[int] = []
	for i in range(aportes.size()):
		indices.append(i)
	indices.sort_custom(func(i: int, j: int) -> bool:
		if restos[i] != restos[j]:
			return restos[i] > restos[j]
		return i < j
	)
	var sobrante: int = pago - suma_base
	for k in range(sobrante):
		pagos[indices[k]] += 1
	return pagos


func _cmd_crear_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var nombre: String = str(args.get("nombre", "La Unión de los Sauces"))
	var meta: int = int(args.get("meta", 10))
	var producto: String = str(args.get("producto", "harina"))
	var precio: int = int(args.get("precio", 101))
	var tarifa_flete: int = int(args.get("tarifa_flete", 12))
	var caja: int = int(args.get("caja", 30))
	if meta <= 0 or precio <= 0 or tarifa_flete < 0 or tarifa_flete > caja:
		return {"ok": false, "codigo": "COOP_INVALIDA", "mensaje": "Parámetros de cooperativa inválidos."}
	_seq += 1
	var coop_id: String = "coop_%04d" % _seq
	cooperativas[coop_id] = {
		"id": coop_id,
		"nombre": nombre,
		"socios": {cuenta_id: true},
		"roles": {cuenta_id: "presidencia"},
		"meta": meta,
		"producto": producto,
		"precio": precio,
		"tarifa_flete": tarifa_flete,
		"caja": caja,
		"aportes": [], # [{"cuenta": id, "cantidad": n, "primera_entrega": t}] ordenado por primera entrega
		"propuestas_gasto": {},
		"libro_caja": [],
		"obra_balanza": {"tablas_req": 12, "pesos_req": 30, "tablas": 0, "pesos": 0, "completada": false},
		"liquidada": false,
		"resultado": {},
	}
	return {"ok": true, "coop_id": coop_id}


func _cmd_unirse_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	if not cooperativas.has(coop_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Cooperativa inexistente."}
	var coop: Dictionary = cooperativas[coop_id]
	if (coop["socios"] as Dictionary).size() >= MAX_SOCIOS_COOP:
		return {"ok": false, "codigo": "COOP_LLENA", "mensaje": "Límite de 12 socios alcanzado."}
	coop["socios"][cuenta_id] = true
	coop["roles"][cuenta_id] = "socio"
	return {"ok": true, "coop_id": coop_id}


func _cmd_aportar_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var cantidad: int = int(args.get("cantidad", 0))
	var plaza: String = str(args.get("plaza", "valle"))
	if not cooperativas.has(coop_id) or cantidad <= 0:
		return {"ok": false, "codigo": "APORTE_INVALIDO", "mensaje": "Aporte inválido."}
	var coop: Dictionary = cooperativas[coop_id]
	if bool(coop["liquidada"]) or not bool(coop["socios"].get(cuenta_id, false)):
		return {"ok": false, "codigo": "NO_AUTORIZADO", "mensaje": "Debés ser socio activo de una cooperativa abierta."}

	var suma_actual: int = 0
	for a in coop["aportes"]:
		suma_actual += int(a["cantidad"])
	if suma_actual + cantidad > int(coop["meta"]):
		return {"ok": false, "codigo": "EXCEDE_META", "mensaje": "El aporte supera la meta del remito."}

	var prod: String = str(coop["producto"])
	if stock_en_plaza(cuenta_id, plaza, prod) < cantidad:
		return {"ok": false, "codigo": "STOCK_INSUFICIENTE", "mensaje": "No tenés suficiente %s." % prod}

	cuentas[cuenta_id]["plazas"][plaza][prod] = int(cuentas[cuenta_id]["plazas"][plaza][prod]) - cantidad
	var encontrado := false
	for a in coop["aportes"]:
		if str(a["cuenta"]) == cuenta_id:
			a["cantidad"] = int(a["cantidad"]) + cantidad
			encontrado = true
			break
	if not encontrado:
		(coop["aportes"] as Array).append({
			"cuenta": cuenta_id,
			"cantidad": cantidad,
			"plaza_origen": plaza,
			"primera_entrega": reloj_servidor,
		})
	return {"ok": true, "coop_id": coop_id, "total_aportado": suma_actual + cantidad}


func _cmd_salir_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	if not cooperativas.has(coop_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Cooperativa inexistente."}
	var coop: Dictionary = cooperativas[coop_id]
	# Sale del grupo pero conserva intactos sus aportes y derecho de cobro en la liquidación.
	coop["socios"].erase(cuenta_id)
	return {"ok": true, "coop_id": coop_id, "derechos_conservados": true}


func _cmd_liquidar_cooperativa(_cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var estado_viaje: String = str(args.get("estado_viaje", "cumplido")) # "cumplido" | "cancelado"
	if not cooperativas.has(coop_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Cooperativa inexistente."}
	var coop: Dictionary = cooperativas[coop_id]
	if bool(coop["liquidada"]):
		return {"ok": false, "codigo": "YA_LIQUIDADA", "mensaje": "El remito ya fue liquidado."}
	if estado_viaje != "cumplido" and estado_viaje != "cancelado":
		return {"ok": false, "codigo": "ESTADO_INVALIDO", "mensaje": "Estado de viaje inválido."}

	var aportes_arr: Array = coop["aportes"]
	var cantidades: Array = []
	var suma: int = 0
	for a in aportes_arr:
		cantidades.append(int(a["cantidad"]))
		suma += int(a["cantidad"])

	var tarifa: int = int(coop["tarifa_flete"])
	var cobro_flete: int = tarifa if estado_viaje == "cumplido" else 0
	coop["caja"] = int(coop["caja"]) - cobro_flete

	var completa: bool = (suma == int(coop["meta"]))
	var pagos_por_cuenta: Dictionary = {}
	var devuelto_comprador: int = 0
	var bienes_devueltos: int = 0

	if completa:
		var pagos: Array[int] = repartir_mayores_restos(int(coop["precio"]), cantidades)
		for i in range(aportes_arr.size()):
			var cid: String = str(aportes_arr[i]["cuenta"])
			var monto: int = pagos[i]
			# Paga incluso si el socio ya salió del grupo!
			cuentas[cid]["pesos"] = int(cuentas[cid]["pesos"]) + monto
			cuentas[cid]["revision"] = int(cuentas[cid]["revision"]) + 1
			pagos_por_cuenta[cid] = monto
	else:
		# Pedido incompleto: devuelve bienes a cada socio y devuelve el pago al comprador.
		devuelto_comprador = int(coop["precio"])
		var prod: String = str(coop["producto"])
		for a in aportes_arr:
			var cid: String = str(a["cuenta"])
			var plaza_o: String = str(a.get("plaza_origen", "valle"))
			var cant: int = int(a["cantidad"])
			cuentas[cid]["plazas"][plaza_o][prod] = int(cuentas[cid]["plazas"][plaza_o].get(prod, 0)) + cant
			pagos_por_cuenta[cid] = 0
			bienes_devueltos += cant

	coop["liquidada"] = true
	coop["resultado"] = {
		"completa": completa,
		"pagos": pagos_por_cuenta,
		"devuelto_comprador": devuelto_comprador,
		"flete_pagado": cobro_flete,
		"caja_final": int(coop["caja"]),
		"bienes_devueltos": bienes_devueltos,
	}
	return {"ok": true, "coop_id": coop_id, "resultado": coop["resultado"]}


# --- EA-026: Visitas, bloqueo y feria aislada ---

func _cmd_visitar_finca(visitante_id: String, args: Dictionary) -> Dictionary:
	var anfitrion_id: String = str(args.get("anfitrion", ""))
	if not cuentas.has(anfitrion_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Finca inexistente."}
	var anfitrion: Dictionary = cuentas[anfitrion_id]
	if bool(anfitrion["bloqueados"].get(visitante_id, false)):
		return {"ok": false, "codigo": "BLOQUEADO", "mensaje": "El acceso a esta finca está bloqueado."}
	# Solo lectura, sin exponer jamás saldos privados ni reservas monetarias.
	return {
		"ok": true,
		"solo_lectura": true,
		"alias": str(anfitrion["alias"]),
		"edificios": (anfitrion["edificios"] as Array).duplicate(true),
	}


func _cmd_mover_edificio_visita(visitante_id: String, args: Dictionary) -> Dictionary:
	var anfitrion_id: String = str(args.get("anfitrion", ""))
	if anfitrion_id != visitante_id:
		return {"ok": false, "codigo": "SOLO_LECTURA", "mensaje": "Una visita no puede mover ni modificar edificios ajenos."}
	return {"ok": true, "mensaje": "Propietario autorizado."}


func _cmd_bloquear_cuenta(cuenta_id: String, args: Dictionary) -> Dictionary:
	var objetivo: String = str(args.get("objetivo", ""))
	if not cuentas.has(objetivo) or objetivo == cuenta_id:
		return {"ok": false, "codigo": "OBJETIVO_INVALIDO", "mensaje": "Cuenta inválida."}
	cuentas[cuenta_id]["bloqueados"][objetivo] = true
	# Corta contacto/visitas pero conserva intactos contratos, fletes y aportes en cooperativas.
	return {"ok": true, "bloqueado": objetivo, "contratos_conservados": true}


func _cmd_registrar_remito_feria(cuenta_id: String, args: Dictionary) -> Dictionary:
	var remito_id: String = str(args.get("remito_id", ""))
	var puntos: int = int(args.get("puntos", 0))
	var gasto_copa: int = int(args.get("gasto_copa", 0))
	if remito_id.is_empty() or puntos <= 0 or gasto_copa < 0:
		return {"ok": false, "codigo": "REMITO_INVALIDO", "mensaje": "Remito de feria inválido."}
	if bool(feria["remitos_registrados"].get(remito_id, false)):
		return {"ok": false, "codigo": "REMITO_DUPLICADO", "mensaje": "Este remito ya fue registrado en la feria."}
	var ficha: Dictionary = feria["cuentas"][cuenta_id]
	if int(ficha["presupuesto_copa"]) < gasto_copa:
		return {"ok": false, "codigo": "PRESUPUESTO_COPA_INSUFICIENTE", "mensaje": "Presupuesto aislado de feria insuficiente."}

	# Descuenta únicamente del presupuesto aislado de la feria, nunca del saldo de la economía real.
	ficha["presupuesto_copa"] = int(ficha["presupuesto_copa"]) - gasto_copa
	ficha["puntos"] = int(ficha["puntos"]) + puntos
	feria["remitos_registrados"][remito_id] = true
	return {
		"ok": true,
		"remito_id": remito_id,
		"puntos_totales": int(ficha["puntos"]),
		"presupuesto_copa_restante": int(ficha["presupuesto_copa"]),
	}


# --- Tanda D · Remate de hacienda de Puesto La Jarilla (GDD §27) ---

func _cmd_publicar_remate(cuenta_id: String, args: Dictionary) -> Dictionary:
	var animal_id: String = str(args.get("animal_id", ""))
	var especie: String = str(args.get("especie", "Cabra criolla"))
	var raza: String = str(args.get("raza", "Criolla patagónica"))
	var base: int = int(args.get("base", 40))
	var flete: int = maxi(0, int(args.get("flete", 4)))
	var duracion: int = maxi(60, int(args.get("duracion_seg", DURACION_REMATE_SEG)))
	var ocupado: bool = bool(args.get("ocupado_o_cria", false))
	if animal_id.is_empty() or base <= 0:
		return {"ok": false, "codigo": "REMATE_INVALIDO", "mensaje": "Indicá animal y base positiva."}
	if ocupado:
		return {"ok": false, "codigo": "ANIMAL_OCUPADO", "mensaje": "Solo se admiten animales sin trabajo ni cría en curso."}
	for rid in remates:
		var rm: Dictionary = remates[rid]
		if not bool(rm["cerrado"]) and str(rm["animal_id"]) == animal_id:
			return {"ok": false, "codigo": "YA_EN_REMATE", "mensaje": "Ese animal ya está en un remate abierto."}
	_seq += 1
	var remate_id: String = "rem_%04d" % _seq
	remates[remate_id] = {
		"id": remate_id,
		"animal_id": animal_id,
		"especie": especie,
		"raza": raza,
		"vendedor": cuenta_id,
		"base": base,
		"flete": flete,
		"oferta_actual": 0,
		"postor_actual": "",
		"creado_en": reloj_servidor,
		"cierre_original": reloj_servidor + duracion,
		"cierre_en": reloj_servidor + duracion,
		"extension_acum": 0,
		"cerrado": false,
		"resultado": {},
	}
	return {"ok": true, "remate_id": remate_id, "cierre_en": reloj_servidor + duracion}


func _cmd_ofertar_remate(postor_id: String, args: Dictionary) -> Dictionary:
	var remate_id: String = str(args.get("remate_id", ""))
	var monto: int = int(args.get("monto", 0))
	if not remates.has(remate_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Remate inexistente."}
	var rm: Dictionary = remates[remate_id]
	if bool(rm["cerrado"]) or reloj_servidor >= int(rm["cierre_en"]):
		return {"ok": false, "codigo": "REMATE_CERRADO", "mensaje": "El remate ya cerró."}
	if str(rm["vendedor"]) == postor_id:
		return {"ok": false, "codigo": "AUTO_OFERTA", "mensaje": "El dueño del animal no puede ofertar en su propio remate."}
	var oferta_prev: int = int(rm["oferta_actual"])
	var minimo: int = int(rm["base"]) if oferta_prev == 0 else (oferta_prev + 1)
	if monto < minimo:
		return {"ok": false, "codigo": "OFERTA_BAJA", "mensaje": "La postura mínima es $R %d." % minimo}
	var flete: int = int(rm["flete"])
	var reserva_req: int = monto + flete
	if saldo_disponible(postor_id) < reserva_req:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Necesitás $R %d libres (postura + flete)." % reserva_req}

	# Liberar reserva del postor anterior superado
	var anterior: String = str(rm["postor_actual"])
	if not anterior.is_empty() and cuentas.has(anterior):
		cuentas[anterior]["reservado"] = maxi(0, int(cuentas[anterior]["reservado"]) - (oferta_prev + flete))

	cuentas[postor_id]["reservado"] = int(cuentas[postor_id]["reservado"]) + reserva_req
	rm["oferta_actual"] = monto
	rm["postor_actual"] = postor_id

	# Extensión anti-sniping (GDD §27): si falta <= 2 min, extender hasta +2 min (máx +10 min acumulados)
	var extendido: bool = false
	var restante: int = int(rm["cierre_en"]) - reloj_servidor
	if restante <= VENTANA_EXTENSION_REMATE_SEG and int(rm["extension_acum"]) < MAX_EXTENSION_REMATE_SEG:
		var nuevo_cierre: int = mini(reloj_servidor + VENTANA_EXTENSION_REMATE_SEG, int(rm["cierre_original"]) + MAX_EXTENSION_REMATE_SEG)
		if nuevo_cierre > int(rm["cierre_en"]):
			rm["extension_acum"] = nuevo_cierre - int(rm["cierre_original"])
			rm["cierre_en"] = nuevo_cierre
			extendido = true

	return {
		"ok": true,
		"remate_id": remate_id,
		"oferta_actual": monto,
		"postor": postor_id,
		"reservado": reserva_req,
		"cierre_en": int(rm["cierre_en"]),
		"extendido": extendido,
	}


func _cmd_cerrar_remate(_cuenta_id: String, args: Dictionary) -> Dictionary:
	var remate_id: String = str(args.get("remate_id", ""))
	if not remates.has(remate_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Remate inexistente."}
	var rm: Dictionary = remates[remate_id]
	if bool(rm["cerrado"]):
		return {"ok": true, "remate_id": remate_id, "ya_cerrado": true, "resultado": rm["resultado"]}
	return _liquidar_remate_unico(rm)


func _procesar_cierres_remates() -> void:
	for rid in remates:
		var rm: Dictionary = remates[rid]
		if not bool(rm["cerrado"]) and reloj_servidor >= int(rm["cierre_en"]):
			_liquidar_remate_unico(rm)


func _liquidar_remate_unico(rm: Dictionary) -> Dictionary:
	rm["cerrado"] = true
	var ganador: String = str(rm["postor_actual"])
	var vendedor: String = str(rm["vendedor"])
	var oferta: int = int(rm["oferta_actual"])
	var flete: int = int(rm["flete"])
	if ganador.is_empty() or oferta <= 0:
		rm["resultado"] = {"vendido": false, "ganador": "", "pago_ganador": 0, "neto_vendedor": 0, "comision": 0}
		return {"ok": true, "remate_id": rm["id"], "resultado": rm["resultado"]}

	var pago_total: int = oferta + flete
	cuentas[ganador]["reservado"] = maxi(0, int(cuentas[ganador]["reservado"]) - pago_total)
	cuentas[ganador]["pesos"] = int(cuentas[ganador]["pesos"]) - pago_total
	cuentas[ganador]["revision"] = int(cuentas[ganador]["revision"]) + 1
	cuentas[ganador]["hacienda"][str(rm["animal_id"])] = {
		"animal_id": str(rm["animal_id"]),
		"especie": str(rm["especie"]),
		"raza": str(rm["raza"]),
		"origen": vendedor,
		"precio_compra": oferta,
	}

	# Comisión 5% acumulada en el vendedor (GDD §26 y §27: base 52 sin resto -> com=2, resto=12, neto=50)
	var vend: Dictionary = cuentas[vendedor]
	var suma_com: int = int(vend["comision_resto"]) + oferta
	var comision: int = int(floor(float(suma_com) / 20.0))
	var resto_nuevo: int = suma_com % 20
	var neto_vend: int = oferta - comision
	vend["comision_resto"] = resto_nuevo
	vend["pesos"] = int(vend["pesos"]) + neto_vend
	vend["revision"] = int(vend["revision"]) + 1

	rm["resultado"] = {
		"vendido": true,
		"ganador": ganador,
		"animal_id": str(rm["animal_id"]),
		"oferta": oferta,
		"flete": flete,
		"pago_ganador": pago_total,
		"comision": comision,
		"neto_vendedor": neto_vend,
	}
	return {"ok": true, "remate_id": rm["id"], "resultado": rm["resultado"]}


# --- Tanda D · Sede de Cooperativa y Doble Aprobación (GDD §31-32) ---

func _cmd_asignar_rol_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var objetivo: String = str(args.get("objetivo", ""))
	var rol: String = str(args.get("rol", "socio"))
	if not cooperativas.has(coop_id) or not ["presidencia", "tesoreria", "coordinacion", "socio"].has(rol):
		return {"ok": false, "codigo": "ROL_INVALIDO", "mensaje": "Cooperativa o rol inválido."}
	var coop: Dictionary = cooperativas[coop_id]
	if str(coop["roles"].get(cuenta_id, "")) != "presidencia":
		return {"ok": false, "codigo": "SOLO_PRESIDENCIA", "mensaje": "Solo la presidencia puede asignar roles."}
	if not bool(coop["socios"].get(objetivo, false)):
		return {"ok": false, "codigo": "NO_ES_SOCIO", "mensaje": "La cuenta objetivo no es socia activa."}
	coop["roles"][objetivo] = rol
	return {"ok": true, "coop_id": coop_id, "objetivo": objetivo, "rol": rol}


func _cmd_donar_caja_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var monto: int = int(args.get("monto", 0))
	if not cooperativas.has(coop_id) or monto <= 0:
		return {"ok": false, "codigo": "DONACION_INVALIDA", "mensaje": "Indicá cooperativa y monto positivo."}
	var coop: Dictionary = cooperativas[coop_id]
	if not bool(coop["socios"].get(cuenta_id, false)):
		return {"ok": false, "codigo": "NO_ES_SOCIO", "mensaje": "Debés ser socio activo."}
	if saldo_disponible(cuenta_id) < monto:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Saldo disponible insuficiente."}
	cuentas[cuenta_id]["pesos"] = int(cuentas[cuenta_id]["pesos"]) - monto
	coop["caja"] = int(coop["caja"]) + monto
	(coop["libro_caja"] as Array).append({"tipo": "donacion", "cuenta": cuenta_id, "monto": monto, "t": reloj_servidor})
	return {"ok": true, "coop_id": coop_id, "caja": int(coop["caja"])}


func _cmd_proponer_gasto_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var concepto: String = str(args.get("concepto", "Flete cooperativo"))
	var monto: int = int(args.get("monto", 0))
	var proveedor: String = str(args.get("proveedor", ""))
	if not cooperativas.has(coop_id) or monto <= 0 or not cuentas.has(proveedor):
		return {"ok": false, "codigo": "GASTO_INVALIDO", "mensaje": "Indicá cooperativa, monto positivo y proveedor válido."}
	var coop: Dictionary = cooperativas[coop_id]
	if not bool(coop["socios"].get(cuenta_id, false)):
		return {"ok": false, "codigo": "NO_ES_SOCIO", "mensaje": "Solo socios pueden proponer gastos."}
	if int(coop["caja"]) < monto:
		return {"ok": false, "codigo": "CAJA_INSUFICIENTE", "mensaje": "La caja común no alcanza ($R %d)." % int(coop["caja"])}
	_seq += 1
	var prop_id: String = "gasto_%04d" % _seq
	coop["propuestas_gasto"][prop_id] = {
		"id": prop_id,
		"proponente": cuenta_id,
		"proveedor": proveedor,
		"concepto": concepto,
		"monto": monto,
		"aprobado": false,
		"aprobador": "",
	}
	return {"ok": true, "coop_id": coop_id, "propuesta_id": prop_id}


func _cmd_aprobar_gasto_cooperativa(aprobador_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var prop_id: String = str(args.get("propuesta_id", ""))
	if not cooperativas.has(coop_id):
		return {"ok": false, "codigo": "NO_ENCONTRADA", "mensaje": "Cooperativa inexistente."}
	var coop: Dictionary = cooperativas[coop_id]
	if not coop["propuestas_gasto"].has(prop_id):
		return {"ok": false, "codigo": "PROPUESTA_INEXISTENTE", "mensaje": "Propuesta de gasto inexistente."}
	var rol: String = str(coop["roles"].get(aprobador_id, ""))
	if rol != "presidencia" and rol != "tesoreria":
		return {"ok": false, "codigo": "SIN_AUTORIDAD", "mensaje": "Solo presidencia o tesorería pueden aprobar gastos."}
	var prop: Dictionary = coop["propuestas_gasto"][prop_id]
	if bool(prop["aprobado"]):
		return {"ok": false, "codigo": "YA_APROBADO", "mensaje": "Este gasto ya fue aprobado."}
	if str(prop["proponente"]) == aprobador_id:
		return {"ok": false, "codigo": "AUTO_APROBACION", "mensaje": "Nadie puede aprobar su propia propuesta de gasto."}
	if str(prop["proveedor"]) == aprobador_id:
		return {"ok": false, "codigo": "CONFLICTO_PROVEEDOR", "mensaje": "Nadie puede aprobar un gasto del que es proveedor."}
	var monto: int = int(prop["monto"])
	if int(coop["caja"]) < monto:
		return {"ok": false, "codigo": "CAJA_INSUFICIENTE", "mensaje": "Fondos insuficientes en caja común."}

	coop["caja"] = int(coop["caja"]) - monto
	var prov_id: String = str(prop["proveedor"])
	cuentas[prov_id]["pesos"] = int(cuentas[prov_id]["pesos"]) + monto
	cuentas[prov_id]["revision"] = int(cuentas[prov_id]["revision"]) + 1
	prop["aprobado"] = true
	prop["aprobador"] = aprobador_id
	(coop["libro_caja"] as Array).append({
		"tipo": "gasto",
		"concepto": str(prop["concepto"]),
		"monto": monto,
		"proveedor": prov_id,
		"aprobador": aprobador_id,
		"t": reloj_servidor,
	})
	return {"ok": true, "coop_id": coop_id, "propuesta_id": prop_id, "caja": int(coop["caja"]), "pagado_a": prov_id}


func _cmd_aportar_obra_cooperativa(cuenta_id: String, args: Dictionary) -> Dictionary:
	var coop_id: String = str(args.get("coop_id", ""))
	var tablas: int = maxi(0, int(args.get("tablas", 0)))
	var pesos: int = maxi(0, int(args.get("pesos", 0)))
	if not cooperativas.has(coop_id) or (tablas == 0 and pesos == 0):
		return {"ok": false, "codigo": "APORTE_OBRA_INVALIDO", "mensaje": "Indicá tablas o pesos para la balanza."}
	var coop: Dictionary = cooperativas[coop_id]
	if not bool(coop["socios"].get(cuenta_id, false)):
		return {"ok": false, "codigo": "NO_ES_SOCIO", "mensaje": "Solo socios pueden aportar a la obra."}
	if pesos > 0 and saldo_disponible(cuenta_id) < pesos:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Saldo insuficiente."}
	if pesos > 0:
		cuentas[cuenta_id]["pesos"] = int(cuentas[cuenta_id]["pesos"]) - pesos
	var obra: Dictionary = coop["obra_balanza"]
	obra["tablas"] = mini(int(obra["tablas_req"]), int(obra["tablas"]) + tablas)
	obra["pesos"] = mini(int(obra["pesos_req"]), int(obra["pesos"]) + pesos)
	if int(obra["tablas"]) >= int(obra["tablas_req"]) and int(obra["pesos"]) >= int(obra["pesos_req"]):
		obra["completada"] = true
	return {"ok": true, "coop_id": coop_id, "obra": obra.duplicate(true)}


# --- Tanda D · Contratistas rurales "Fletes El Hornero" (GDD §33 y §36) ---

func _cmd_ofrecer_contratista(proveedor_id: String, args: Dictionary) -> Dictionary:
	var ruta: String = str(args.get("ruta", "Paraje La Barda -> Estación Los Álamos"))
	var vehiculo_id: String = str(args.get("vehiculo_id", "chata_hornero_1"))
	var v_ini: int = int(args.get("ventana_inicio", reloj_servidor))
	var v_fin: int = int(args.get("ventana_fin", reloj_servidor + 3600))
	var capacidad: int = maxi(1, int(args.get("capacidad", 8)))
	var precio: int = int(args.get("precio", 12))
	if precio <= 0 or v_fin <= v_ini:
		return {"ok": false, "codigo": "SERVICIO_INVALIDO", "mensaje": "Indicá precio positivo y ventana horaria válida."}
	_seq += 1
	var serv_id: String = "cont_%04d" % _seq
	contratistas[serv_id] = {
		"id": serv_id,
		"proveedor": proveedor_id,
		"vehiculo_id": vehiculo_id,
		"ruta": ruta,
		"ventana_inicio": v_ini,
		"ventana_fin": v_fin,
		"capacidad": capacidad,
		"precio": precio,
		"estado": "ofrecido", # ofrecido -> reservado -> en_viaje -> entregado -> devuelto
		"cliente": "",
		"pagado": false,
	}
	return {"ok": true, "servicio_id": serv_id}


func _cmd_reservar_contratista(cliente_id: String, args: Dictionary) -> Dictionary:
	var serv_id: String = str(args.get("servicio_id", ""))
	if not contratistas.has(serv_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Servicio de contratista inexistente."}
	var s: Dictionary = contratistas[serv_id]
	if str(s["estado"]) != "ofrecido":
		return {"ok": false, "codigo": "YA_RESERVADO", "mensaje": "Esta chata ya fue reservada por otro cliente."}
	if str(s["proveedor"]) == cliente_id:
		return {"ok": false, "codigo": "AUTO_RESERVA", "mensaje": "No podés reservar tu propio servicio."}
	# Bloquear superposición horaria del mismo vehículo
	for otro_id in contratistas:
		if str(otro_id) == serv_id:
			continue
		var o: Dictionary = contratistas[otro_id]
		if str(o["vehiculo_id"]) == str(s["vehiculo_id"]) and str(o["estado"]) in ["reservado", "en_viaje"]:
			var solapa: bool = int(s["ventana_inicio"]) < int(o["ventana_fin"]) and int(o["ventana_inicio"]) < int(s["ventana_fin"])
			if solapa:
				return {"ok": false, "codigo": "HORARIO_OCUPADO", "mensaje": "El vehículo ya tiene un viaje reservado en esa franja."}
	var precio: int = int(s["precio"])
	if saldo_disponible(cliente_id) < precio:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Necesitás $R %d libres para reservar el flete." % precio}
	cuentas[cliente_id]["reservado"] = int(cuentas[cliente_id]["reservado"]) + precio
	s["estado"] = "reservado"
	s["cliente"] = cliente_id
	return {"ok": true, "servicio_id": serv_id, "estado": "reservado", "tarifa_reservada": precio}


func _cmd_iniciar_viaje_contratista(cuenta_id: String, args: Dictionary) -> Dictionary:
	var serv_id: String = str(args.get("servicio_id", ""))
	if not contratistas.has(serv_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Servicio inexistente."}
	var s: Dictionary = contratistas[serv_id]
	if str(s["estado"]) != "reservado":
		return {"ok": false, "codigo": "ESTADO_INVALIDO", "mensaje": "El servicio debe estar reservado para iniciar."}
	if cuenta_id != str(s["proveedor"]) and cuenta_id != str(s["cliente"]):
		return {"ok": false, "codigo": "NO_AUTORIZADO", "mensaje": "Solo las partes pueden iniciar el viaje."}
	s["estado"] = "en_viaje"
	return {"ok": true, "servicio_id": serv_id, "estado": "en_viaje"}


func _cmd_entregar_contratista(_cuenta_id: String, args: Dictionary) -> Dictionary:
	var serv_id: String = str(args.get("servicio_id", ""))
	if not contratistas.has(serv_id):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Servicio inexistente."}
	var s: Dictionary = contratistas[serv_id]
	if bool(s["pagado"]):
		return {"ok": true, "servicio_id": serv_id, "ya_pagado": true, "estado": str(s["estado"])}
	if str(s["estado"]) != "en_viaje" and str(s["estado"]) != "reservado":
		return {"ok": false, "codigo": "ESTADO_INVALIDO", "mensaje": "El servicio no está activo."}
	var cli: String = str(s["cliente"])
	var prov: String = str(s["proveedor"])
	var precio: int = int(s["precio"])
	cuentas[cli]["reservado"] = maxi(0, int(cuentas[cli]["reservado"]) - precio)
	cuentas[cli]["pesos"] = int(cuentas[cli]["pesos"]) - precio
	cuentas[cli]["revision"] = int(cuentas[cli]["revision"]) + 1
	# GDD §33: sin comisión de Bolsa a servicios de contratistas rurales
	cuentas[prov]["pesos"] = int(cuentas[prov]["pesos"]) + precio
	cuentas[prov]["revision"] = int(cuentas[prov]["revision"]) + 1
	s["pagado"] = true
	s["estado"] = "devuelto"
	return {"ok": true, "servicio_id": serv_id, "estado": "devuelto", "pagado": precio, "proveedor": prov}


# --- Embarque internacional de peras en Puerto Sauzal (GDD §29 y §30) ---

func _cmd_reservar_embarque(cuenta_id: String, args: Dictionary) -> Dictionary:
	var meta: int = maxi(1, int(args.get("meta_cajones", 16)))
	var precio_u: int = maxi(1, int(args.get("precio_u", 18)))
	var tarifa: int = maxi(0, int(args.get("tarifa_embarque", 16)))
	var turno_seg: int = maxi(60, int(args.get("turno_seg", 86400)))
	var viaje_seg: int = maxi(60, int(args.get("viaje_seg", 21600)))
	if saldo_disponible(cuenta_id) < tarifa:
		return {"ok": false, "codigo": "SALDO_INSUFICIENTE", "mensaje": "Necesitás $R %d libres para reservar el turno de embarque." % tarifa}
	cuentas[cuenta_id]["reservado"] = int(cuentas[cuenta_id]["reservado"]) + tarifa
	_seq += 1
	var emb_id: String = "emb_%04d" % _seq
	embarques[emb_id] = {
		"id": emb_id,
		"exportador": cuenta_id,
		"producto": "pera",
		"meta": meta,
		"cargado": 0,
		"precio_u": precio_u,
		"tarifa": tarifa,
		"vence_turno_en": reloj_servidor + turno_seg,
		"viaje_seg": viaje_seg,
		"llegada_en": 0,
		"estado": "reservado", # reservado -> zarpado -> liquidado | vencido
	}
	return {"ok": true, "embarque_id": emb_id, "vence_turno_en": reloj_servidor + turno_seg, "tarifa_reservada": tarifa}


func _cmd_cargar_embarque(cuenta_id: String, args: Dictionary) -> Dictionary:
	var emb_id: String = str(args.get("embarque_id", ""))
	var cantidad: int = int(args.get("cantidad", 0))
	if not embarques.has(emb_id) or cantidad <= 0:
		return {"ok": false, "codigo": "CARGA_INVALIDA", "mensaje": "Embarque o cantidad inválida."}
	var emb: Dictionary = embarques[emb_id]
	if str(emb["exportador"]) != cuenta_id or str(emb["estado"]) != "reservado":
		return {"ok": false, "codigo": "NO_DISPONIBLE", "mensaje": "El turno de embarque ya no acepta carga."}
	if reloj_servidor >= int(emb["vence_turno_en"]):
		_procesar_embarques()
		return {"ok": false, "codigo": "TURNO_VENCIDO", "mensaje": "El turno venció; la carga queda en puerto sin cobrar embarque."}
	var faltan: int = int(emb["meta"]) - int(emb["cargado"])
	if cantidad > faltan:
		return {"ok": false, "codigo": "EXCEDE_META", "mensaje": "Solo faltan %d cajones para completar el embarque." % faltan}
	if stock_en_plaza(cuenta_id, "puerto_sauzal", "pera") < cantidad:
		return {"ok": false, "codigo": "STOCK_INSUFICIENTE", "mensaje": "Necesitás %d cajones de pera en Puerto Sauzal." % cantidad}
	cuentas[cuenta_id]["plazas"]["puerto_sauzal"]["pera"] = stock_en_plaza(cuenta_id, "puerto_sauzal", "pera") - cantidad
	emb["cargado"] = int(emb["cargado"]) + cantidad
	var zarpo: bool = false
	if int(emb["cargado"]) == int(emb["meta"]):
		var tar: int = int(emb["tarifa"])
		cuentas[cuenta_id]["reservado"] = maxi(0, int(cuentas[cuenta_id]["reservado"]) - tar)
		cuentas[cuenta_id]["pesos"] = int(cuentas[cuenta_id]["pesos"]) - tar
		emb["estado"] = "zarpado"
		emb["llegada_en"] = reloj_servidor + int(emb["viaje_seg"])
		zarpo = true
	return {"ok": true, "embarque_id": emb_id, "cargado": int(emb["cargado"]), "zarpo": zarpo, "llegada_en": int(emb["llegada_en"])}


func _procesar_embarques() -> void:
	for eid in embarques:
		var emb: Dictionary = embarques[eid]
		var est: String = str(emb["estado"])
		var exp_id: String = str(emb["exportador"])
		if est == "zarpado" and reloj_servidor >= int(emb["llegada_en"]):
			var bruto: int = int(emb["meta"]) * int(emb["precio_u"])
			cuentas[exp_id]["pesos"] = int(cuentas[exp_id]["pesos"]) + bruto
			cuentas[exp_id]["revision"] = int(cuentas[exp_id]["revision"]) + 1
			emb["estado"] = "liquidado"
		elif est == "reservado" and reloj_servidor >= int(emb["vence_turno_en"]):
			var tar: int = int(emb["tarifa"])
			cuentas[exp_id]["reservado"] = maxi(0, int(cuentas[exp_id]["reservado"]) - tar)
			var dev: int = int(emb["cargado"])
			if dev > 0:
				cuentas[exp_id]["plazas"]["puerto_sauzal"]["pera"] = stock_en_plaza(exp_id, "puerto_sauzal", "pera") + dev
			emb["cargado"] = 0
			emb["estado"] = "vencido"


# --- Préstamo de maquinaria cooperativa (GDD §32) ---

func _cmd_publicar_prestamo_maquinaria(dueno_id: String, args: Dictionary) -> Dictionary:
	var maq_id: String = str(args.get("maquina_id", "surco_65"))
	var f_ini: int = int(args.get("franja_inicio", reloj_servidor))
	var f_fin: int = int(args.get("franja_fin", reloj_servidor + 7200))
	var max_usos: int = maxi(1, int(args.get("max_usos", 3)))
	var usos_rev: int = maxi(0, int(args.get("usos_hasta_revision", 10)))
	if f_fin <= f_ini:
		return {"ok": false, "codigo": "FRANJA_INVALIDA", "mensaje": "Indicá una franja horaria válida."}
	_seq += 1
	var pid: String = "prest_%04d" % _seq
	prestamos_maq[pid] = {
		"id": pid,
		"dueno": dueno_id,
		"maquina_id": maq_id,
		"franja_inicio": f_ini,
		"franja_fin": f_fin,
		"max_usos": max_usos,
		"usos_hasta_revision": usos_rev,
		"usos_autorizados": mini(max_usos, usos_rev),
		"acortado_por_revision": usos_rev < max_usos,
		"prestatario": "",
		"estado": "disponible", # disponible -> prestada -> devuelta
	}
	return {"ok": true, "prestamo_id": pid, "usos_autorizados": int(prestamos_maq[pid]["usos_autorizados"]), "acortado": bool(prestamos_maq[pid]["acortado_por_revision"])}


func _cmd_reservar_prestamo_maquinaria(socio_id: String, args: Dictionary) -> Dictionary:
	var pid: String = str(args.get("prestamo_id", ""))
	if not prestamos_maq.has(pid):
		return {"ok": false, "codigo": "NO_ENCONTRADO", "mensaje": "Préstamo inexistente."}
	var pr: Dictionary = prestamos_maq[pid]
	if str(pr["estado"]) != "disponible" or int(pr["usos_autorizados"]) <= 0:
		return {"ok": false, "codigo": "NO_DISPONIBLE", "mensaje": "La máquina no está disponible o requiere revisión."}
	if str(pr["dueno"]) == socio_id:
		return {"ok": false, "codigo": "ES_DUENO", "mensaje": "Sos el propietario de esta máquina."}
	for otro_id in prestamos_maq:
		if str(otro_id) == pid:
			continue
		var o: Dictionary = prestamos_maq[otro_id]
		if str(o["maquina_id"]) == str(pr["maquina_id"]) and str(o["estado"]) == "prestada":
			if int(pr["franja_inicio"]) < int(o["franja_fin"]) and int(o["franja_inicio"]) < int(pr["franja_fin"]):
				return {"ok": false, "codigo": "SUPERPOSICION", "mensaje": "El calendario de préstamo ya tiene una reserva superpuesta."}
	pr["prestatario"] = socio_id
	pr["estado"] = "prestada"
	return {"ok": true, "prestamo_id": pid, "dueno": str(pr["dueno"]), "usos_autorizados": int(pr["usos_autorizados"]), "acortado_por_revision": bool(pr["acortado_por_revision"])}


func _procesar_prestamos_maq() -> void:
	for pid in prestamos_maq:
		var pr: Dictionary = prestamos_maq[pid]
		if str(pr["estado"]) == "prestada" and reloj_servidor >= int(pr["franja_fin"]):
			pr["estado"] = "devuelta"
			pr["prestatario"] = ""
