class_name ServicioConectado
extends RefCounted

## Motor autoritativo de Economía Conectada D2 (EA-022 a EA-026).
## 100% separado de la partida local (nunca importa saldos ni inventarios locales).
## Contratos: multiplayer.md, marketplace.md, logistics.md, cooperatives.md y social.md.

const VENCIMIENTO_PUBLICACION_SEG: int = 172800 # 48 horas
const MAX_SOCIOS_COOP: int = 12

var reloj_servidor: int = 1000
var _seq: int = 0

var cuentas: Dictionary = {}        # cuenta_id -> Dictionary
var tokens: Dictionary = {}         # token -> cuenta_id
var comprobantes: Dictionary = {}   # request_id -> Dictionary (idempotencia)
var publicaciones: Dictionary = {}  # pub_id -> Dictionary (Bolsa EA-023)
var fletes: Dictionary = {}         # flete_id -> Dictionary (Fletes EA-024)
var cooperativas: Dictionary = {}   # coop_id -> Dictionary (Cooperativas EA-025)
var feria: Dictionary = {           # Feria/Copa aislada (EA-026)
	"remitos_registrados": {},      # remito_id -> true
	"cuentas": {},                  # cuenta_id -> {"presupuesto_copa": 100, "puntos": 0}
}


static func crear_demo() -> ServicioConectado:
	var srv := ServicioConectado.new()
	srv.registrar_cuenta("la_vuelta", "tok_vuelta", "La Vuelta", 120, {"valle": {"harina": 10, "trigo": 12}})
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
		"meta": meta,
		"producto": producto,
		"precio": precio,
		"tarifa_flete": tarifa_flete,
		"caja": caja,
		"aportes": [], # [{"cuenta": id, "cantidad": n, "primera_entrega": t}] ordenado por primera entrega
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
