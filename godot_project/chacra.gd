extends RefCounted

## Modelo de simulación local de La Vuelta (Ampliación local · EA-001 a EA-021).
## Un solo reloj absoluto en segundos enteros y bucle de eventos cronológicos.
## En coincidencias temporales resuelve: 1) Recarga de agua, 2) Finalizaciones, 3) Inicios.
## Toda mutación de economía, agua, construcciones o inventario pasa por avanzar() o comandos explícitos.

const CULTIVOS_ACTIVOS: Array[String] = ["trigo", "arveja", "girasol", "anco"]
const RECETAS_PARCELA: Array[String] = ["trigo", "arveja", "girasol", "anco", "anco_largo"]
const RECETAS_MOLINO: Array[String] = ["harina", "aceite"]
const PRODUCTOS_INVENTARIO: Array[String] = [
	"sem_trigo", "sem_arveja", "sem_girasol", "sem_anco",
	"trigo", "arveja", "girasol", "anco",
	"harina", "aceite", "huevo", "pan", "pera", "fardo", "leche",
	"dulce_anco", "galleta_valle", "vino_malbec", "yerba_mate",
]

const EDIFICIOS_INICIALES: Array[Dictionary] = [
	{"id": "casa", "x": 1, "y": 0, "ancho": 3, "alto": 2},
	{"id": "galpon", "x": 4, "y": 0, "ancho": 3, "alto": 2},
	{"id": "molino", "x": 7, "y": 0, "ancho": 2, "alto": 2},
	{"id": "cisterna", "x": 7, "y": 2, "ancho": 2, "alto": 2},
]
const ACEQUIA_COLUMNA: int = 9
const ANCHO_MAPA: int = 12
const ALTO_MAPA: int = 12

# Costos de mejoras locales (GDD §3, §6 y §7)
const COSTO_CISTERNA_18: int = 60
const AGUA_MAX_AMPLIADA: int = 18
const COSTO_GOTEO: int = 60
const COSTO_GALPON_PLUS: int = 50
const CAPACIDAD_GALPON_PLUS: int = 20
const COSTO_COLA: int = 40

var catalogo: Catalogo
var agua_max: int
var seg_recarga: int
var capacidad: int
var seg_primer_trigo: int
var costo_semilla_trigo: int
var agua_trigo: int
var seg_trigo: int
var salida_trigo: int
var trigo_para_harina: int
var seg_molino: int
var salida_harina: int
var precio_trigo: int
var precio_harina: int
var harina_pedido: int
var premio_pedido: int
var jornal_luz: int
var costo_gallinero: int
var costo_horno: int
var costo_tercera_parcela: int
var huevos_trigo_req: int
var huevos_agua_req: int
var huevos_seg: int
var huevos_salida: int
var pan_harina_req: int
var pan_agua_req: int
var pan_seg: int
var pan_salida: int

var costo_cisterna_18: int = COSTO_CISTERNA_18
var agua_max_ampliada: int = AGUA_MAX_AMPLIADA
var costo_goteo: int = COSTO_GOTEO
var costo_galpon_plus: int = COSTO_GALPON_PLUS
var capacidad_galpon_plus: int = CAPACIDAD_GALPON_PLUS
var costo_cola: int = COSTO_COLA
var d: Dictionary = {}
var _espejos_previos: Dictionary = {}


func _init(cat: Catalogo = null) -> void:
	catalogo = cat if cat != null else Catalogo.por_defecto()
	assert(catalogo != null and catalogo.valido, "Catálogo inválido: %s" % [str(catalogo.errores if catalogo else ["nulo"])])

	var reglas: Dictionary = catalogo.reglas_semilla()
	var cultivo_trigo: Dictionary = catalogo.obtener("crops", "trigo")
	var rec_trigo: Dictionary = catalogo.obtener("recipes", "trigo")
	var rec_harina: Dictionary = catalogo.obtener("recipes", "harina")
	var rec_huevo: Dictionary = catalogo.obtener("recipes", "huevo")
	var rec_pan: Dictionary = catalogo.obtener("recipes", "pan")
	var prod_trigo: Dictionary = catalogo.obtener("products", "trigo")
	var prod_harina: Dictionary = catalogo.obtener("products", "harina")
	var mision_pan: Dictionary = catalogo.obtener("missions", "club_pan")
	var trab_luz: Dictionary = catalogo.obtener("workers", "luz")
	var ed_gallinero: Dictionary = catalogo.obtener("buildings", "gallinero")
	var ed_horno: Dictionary = catalogo.obtener("buildings", "horno")
	var ed_parcela: Dictionary = catalogo.obtener("buildings", "parcela")

	agua_max = int(reglas["water_max"])
	seg_recarga = int(reglas["refill_seconds"])
	capacidad = int(reglas["capacity"])
	seg_primer_trigo = int(reglas["first_wheat_seconds"])
	costo_semilla_trigo = int(cultivo_trigo["seed_cost"])
	agua_trigo = int(rec_trigo["water"])
	seg_trigo = int(rec_trigo["seconds"])
	salida_trigo = int(rec_trigo["outputs"]["trigo"])
	trigo_para_harina = int(rec_harina["inputs"]["trigo"])
	seg_molino = int(rec_harina["seconds"])
	salida_harina = int(rec_harina["outputs"]["harina"])
	precio_trigo = int(prod_trigo["price"])
	precio_harina = int(prod_harina["price"])
	harina_pedido = int(mision_pan["inputs"]["harina"])
	premio_pedido = int(mision_pan["reward"])
	jornal_luz = int(trab_luz["wage"])
	costo_gallinero = int(ed_gallinero["cost"])
	costo_horno = int(ed_horno["cost"])
	costo_tercera_parcela = int(ed_parcela["cost"])
	huevos_trigo_req = int(rec_huevo["inputs"]["trigo"])
	huevos_agua_req = int(rec_huevo["water"])
	huevos_seg = int(rec_huevo["seconds"])
	huevos_salida = int(rec_huevo["outputs"]["huevo"])
	pan_harina_req = int(rec_pan["inputs"]["harina"])
	pan_agua_req = int(rec_pan["water"])
	pan_seg = int(rec_pan["seconds"])
	pan_salida = int(rec_pan["outputs"]["pan"])
	var mej_cfg: Dictionary = SistemaRelatos.obtener_mejoras_chacra()
	costo_cisterna_18 = int(mej_cfg.get("costo_cisterna_18", COSTO_CISTERNA_18))
	agua_max_ampliada = int(mej_cfg.get("agua_max_ampliada", AGUA_MAX_AMPLIADA))
	costo_goteo = int(mej_cfg.get("costo_goteo", COSTO_GOTEO))
	costo_galpon_plus = int(mej_cfg.get("costo_galpon_plus", COSTO_GALPON_PLUS))
	capacidad_galpon_plus = int(mej_cfg.get("capacidad_galpon_plus", CAPACIDAD_GALPON_PLUS))
	costo_cola = int(mej_cfg.get("costo_cola", COSTO_COLA))

	var inv_inicial: Dictionary = {}
	for prod in PRODUCTOS_INVENTARIO:
		inv_inicial[prod] = 0
	inv_inicial["sem_trigo"] = int(reglas["seeds"])

	d = {
		# Claves espejo de Semilla (siempre sincronizadas)
		"ultimo": 0,
		"pesos": int(reglas["cash"]),
		"semillas": int(reglas["seeds"]),
		"agua": agua_max,
		"recarga": 0,
		"trigo": 0,
		"harina": 0,
		"cosecha": 0,
		"molino": 0,
		"luz": false,
		"tutorial": true,
		"pedido": true,
		# Estado extendido (EA-006 a EA-021)
		"inv": inv_inicial,
		"parcelas": [
			_crear_parcela("parcela_1", 4, 5),
			_crear_parcela("parcela_2", 7, 5),
		],
		"molino_orden": _crear_molino_libre(),
		"horno_orden": _crear_horno_libre(),
		"luz_parcela": -1,
		"luz_estado": "libre",
		"luz_trigo_res": 0,
		"edificios_extra": [],
		"gallinero_orden": _crear_gallinero_libre(),
		"mejoras": _crear_mejoras_iniciales(),
		"colas_estacion": {"molino": {}, "horno": {}, "gallinero": {}},
		"cria": SistemaCria.estado_inicial(),
		"maquinaria": SistemaMaquinaria.estado_inicial(catalogo),
		"investigacion": SistemaInvestigacionEnergia.estado_inicial(),
		"automatizacion": SistemaAutomatizacion.estado_inicial(),
		"regiones": SistemaRegiones.estado_inicial(),
		"eventos": SistemaEventos.estado_inicial(),
		"equipo": SistemaEquipo.estado_inicial(),
		"agro": SistemaAgro.estado_inicial(),
		"relatos": SistemaRelatos.estado_inicial(),
		"pedidos_opc": SistemaPedidos.estado_inicial(),
		"perfil_granjero": SistemaPedidos.perfil_granjero_inicial(),
		"nombre_chacra": SistemaFauna.NOMBRE_CHACRA_DEFECTO,
		"libreta_fauna": {},
		"seq": 0,
		"entregas": {},
	}
	_guardar_espejos_previos()


static func _crear_parcela(id_p: String, cx: int, cy: int) -> Dictionary:
	return {
		"id": id_p,
		"celda_x": cx,
		"celda_y": cy,
		"estado": "libre",
		"receta": "",
		"cultivo": "",
		"semilla_prod": "",
		"semillas_res": 0,
		"agua_req": 0,
		"duracion": 0,
		"inicio": 0,
		"fin": 0,
		"salida": 0,
		"familia_previa": "",
		"confirmada_en": 0,
		"orden_seq": 0,
	}


static func _crear_molino_libre() -> Dictionary:
	return {"receta": "", "producto": "", "inicio": 0, "fin": 0, "salida": 0}


static func _crear_horno_libre() -> Dictionary:
	return {"activo": false, "inicio": 0, "fin": 0, "salida": 0}


static func _crear_gallinero_libre() -> Dictionary:
	return {"activo": false, "inicio": 0, "fin": 0, "salida": 0, "grupo": 3}


static func _crear_mejoras_iniciales() -> Dictionary:
	return {
		"cisterna_ampliada": false,
		"galpon_ampliaciones": 0,
		"goteo_parcelas": {},
		"colas": {},
		"familias_cosechadas": {},
	}


func agua_max_actual() -> int:
	_asegurar_estructura()
	return agua_max_ampliada if bool(d["mejoras"].get("cisterna_ampliada", false)) else agua_max


func capacidad_actual() -> int:
	_asegurar_estructura()
	return capacidad + capacidad_galpon_plus * int(d["mejoras"].get("galpon_ampliaciones", 0))


func _guardar_espejos_previos() -> void:
	_espejos_previos = {
		"semillas": int(d.get("semillas", 0)),
		"trigo": int(d.get("trigo", 0)),
		"harina": int(d.get("harina", 0)),
		"cosecha": int(d.get("cosecha", 0)),
		"molino": int(d.get("molino", 0)),
	}


func _asegurar_estructura() -> void:
	if not d.has("inv") or typeof(d["inv"]) != TYPE_DICTIONARY:
		var inv_nuevo: Dictionary = {}
		for prod in PRODUCTOS_INVENTARIO:
			inv_nuevo[prod] = 0
		inv_nuevo["sem_trigo"] = int(d.get("semillas", 0))
		inv_nuevo["trigo"] = int(d.get("trigo", 0))
		inv_nuevo["harina"] = int(d.get("harina", 0))
		d["inv"] = inv_nuevo
	else:
		for prod in PRODUCTOS_INVENTARIO:
			if not d["inv"].has(prod):
				d["inv"][prod] = 0

	if not d.has("parcelas") or typeof(d["parcelas"]) != TYPE_ARRAY or (d["parcelas"] as Array).size() < 2:
		var p1 := _crear_parcela("parcela_1", 4, 5)
		var p2 := _crear_parcela("parcela_2", 7, 5)
		if int(d.get("cosecha", 0)) > 0:
			p1["estado"] = "activa"
			p1["receta"] = "trigo"
			p1["cultivo"] = "trigo"
			p1["semilla_prod"] = "sem_trigo"
			p1["agua_req"] = agua_trigo
			p1["duracion"] = seg_trigo
			p1["fin"] = int(d["cosecha"])
			p1["salida"] = salida_trigo
		d["parcelas"] = [p1, p2]

	if not d.has("molino_orden") or typeof(d["molino_orden"]) != TYPE_DICTIONARY:
		var m := _crear_molino_libre()
		if int(d.get("molino", 0)) > 0:
			m["receta"] = "harina"
			m["producto"] = "harina"
			m["fin"] = int(d["molino"])
			m["salida"] = salida_harina
		d["molino_orden"] = m

	if not d.has("horno_orden") or typeof(d["horno_orden"]) != TYPE_DICTIONARY:
		d["horno_orden"] = _crear_horno_libre()
	if not d.has("luz_parcela"):
		d["luz_parcela"] = 0 if bool(d.get("luz", false)) else -1
	if not d.has("luz_estado"):
		d["luz_estado"] = "vigilando" if bool(d.get("luz", false)) else "libre"
	if not d.has("luz_trigo_res"):
		d["luz_trigo_res"] = 0
	if not d.has("edificios_extra") or typeof(d["edificios_extra"]) != TYPE_ARRAY:
		d["edificios_extra"] = []
	if not d.has("gallinero_orden") or typeof(d["gallinero_orden"]) != TYPE_DICTIONARY:
		d["gallinero_orden"] = _crear_gallinero_libre()
	if not d.has("mejoras") or typeof(d["mejoras"]) != TYPE_DICTIONARY:
		d["mejoras"] = _crear_mejoras_iniciales()
	if not d.has("colas_estacion") or typeof(d["colas_estacion"]) != TYPE_DICTIONARY:
		d["colas_estacion"] = {"molino": {}, "horno": {}, "gallinero": {}}
	if not d.has("cria") or typeof(d["cria"]) != TYPE_DICTIONARY:
		d["cria"] = SistemaCria.estado_inicial()
	if not d.has("maquinaria") or typeof(d["maquinaria"]) != TYPE_DICTIONARY:
		d["maquinaria"] = SistemaMaquinaria.estado_inicial(catalogo)
	if not d.has("investigacion") or typeof(d["investigacion"]) != TYPE_DICTIONARY:
		d["investigacion"] = SistemaInvestigacionEnergia.estado_inicial()
	if not d.has("automatizacion") or typeof(d["automatizacion"]) != TYPE_DICTIONARY:
		d["automatizacion"] = SistemaAutomatizacion.estado_inicial()
	if not d.has("regiones") or typeof(d["regiones"]) != TYPE_DICTIONARY:
		d["regiones"] = SistemaRegiones.estado_inicial()
	if not d.has("eventos") or typeof(d["eventos"]) != TYPE_DICTIONARY:
		d["eventos"] = SistemaEventos.estado_inicial()
	if not d.has("equipo") or typeof(d["equipo"]) != TYPE_DICTIONARY:
		d["equipo"] = SistemaEquipo.estado_inicial()
	if not d.has("agro") or typeof(d["agro"]) != TYPE_DICTIONARY:
		d["agro"] = SistemaAgro.estado_inicial()
	if not d.has("pedidos_opc") or typeof(d["pedidos_opc"]) != TYPE_DICTIONARY:
		d["pedidos_opc"] = SistemaPedidos.estado_inicial()
	if not d.has("perfil_granjero") or typeof(d["perfil_granjero"]) != TYPE_DICTIONARY:
		d["perfil_granjero"] = SistemaPedidos.perfil_granjero_inicial()
	if not d.has("nombre_chacra") or typeof(d["nombre_chacra"]) != TYPE_STRING:
		d["nombre_chacra"] = SistemaFauna.NOMBRE_CHACRA_DEFECTO
	if not d.has("libreta_fauna") or typeof(d["libreta_fauna"]) != TYPE_DICTIONARY:
		d["libreta_fauna"] = {}
	if not d.has("relatos") or typeof(d["relatos"]) != TYPE_DICTIONARY:
		d["relatos"] = SistemaRelatos.estado_inicial()
	if not d.has("seq"):
		d["seq"] = 0
	if not d.has("entregas") or typeof(d["entregas"]) != TYPE_DICTIONARY:
		d["entregas"] = {} if bool(d.get("pedido", true)) else {"club_pan": true}


func sincronizar_espejos() -> void:
	_sincronizar_desde_espejos()
	_sincronizar_hacia_espejos()


func _sincronizar_desde_espejos() -> void:
	_asegurar_estructura()
	var inv: Dictionary = d["inv"]

	if int(d["trigo"]) != int(inv["trigo"]):
		if int(d["trigo"]) != int(_espejos_previos.get("trigo", -1)):
			inv["trigo"] = int(d["trigo"])
		else:
			d["trigo"] = int(inv["trigo"])

	if int(d["harina"]) != int(inv["harina"]):
		if int(d["harina"]) != int(_espejos_previos.get("harina", -1)):
			inv["harina"] = int(d["harina"])
		else:
			d["harina"] = int(inv["harina"])

	if int(d["semillas"]) != int(inv["sem_trigo"]):
		if int(d["semillas"]) != int(_espejos_previos.get("semillas", -1)):
			inv["sem_trigo"] = int(d["semillas"])
		else:
			d["semillas"] = int(inv["sem_trigo"])

	var p0: Dictionary = d["parcelas"][0]
	var fin_p0: int = int(p0["fin"]) if p0["estado"] == "activa" else 0
	if int(d["cosecha"]) != fin_p0:
		if int(d["cosecha"]) != int(_espejos_previos.get("cosecha", -1)):
			if p0["estado"] == "activa":
				p0["fin"] = int(d["cosecha"])
			elif int(d["cosecha"]) > 0:
				p0["estado"] = "activa"
				p0["receta"] = "trigo"
				p0["cultivo"] = "trigo"
				p0["semilla_prod"] = "sem_trigo"
				p0["agua_req"] = agua_trigo
				p0["duracion"] = seg_trigo
				p0["fin"] = int(d["cosecha"])
				p0["salida"] = salida_trigo
		else:
			d["cosecha"] = fin_p0

	var mo: Dictionary = d["molino_orden"]
	if int(mo["fin"]) != int(d["molino"]):
		if int(d["molino"]) != int(_espejos_previos.get("molino", -1)):
			mo["fin"] = int(d["molino"])
			if int(d["molino"]) > 0 and str(mo["producto"]).is_empty():
				mo["receta"] = "harina"
				mo["producto"] = "harina"
				mo["salida"] = salida_harina
		else:
			d["molino"] = int(mo["fin"])

	if bool(d["luz"]) and str(d["luz_estado"]) == "libre":
		d["luz_estado"] = "vigilando"
		if int(d["luz_parcela"]) < 0:
			d["luz_parcela"] = 0
	elif not bool(d["luz"]):
		d["luz_parcela"] = -1
		d["luz_estado"] = "libre"
		d["luz_trigo_res"] = 0

	_guardar_espejos_previos()


func _sincronizar_hacia_espejos() -> void:
	var inv: Dictionary = d["inv"]
	d["semillas"] = int(inv["sem_trigo"])
	d["trigo"] = int(inv["trigo"])
	d["harina"] = int(inv["harina"])
	var p0: Dictionary = d["parcelas"][0]
	d["cosecha"] = int(p0["fin"]) if p0["estado"] == "activa" else 0
	d["molino"] = int(d["molino_orden"]["fin"])
	d["pedido"] = not bool(d["entregas"].get("club_pan", false))
	_guardar_espejos_previos()


func avanzar(t: int) -> void:
	_sincronizar_desde_espejos()
	t = maxi(t, int(d["ultimo"]))
	var max_agua: int = agua_max_actual()

	var iteraciones: int = 0
	var repeticiones_mismo_t: int = 0
	var t_prev_iter: int = -1
	while iteraciones < 4096:
		iteraciones += 1
		var t_next: int = _siguiente_evento(t)
		if t_next < 0:
			break
		if t_next == t_prev_iter:
			repeticiones_mismo_t += 1
			if repeticiones_mismo_t > 16:
				break
		else:
			t_prev_iter = t_next
			repeticiones_mismo_t = 0
		d["ultimo"] = t_next

		# 1. Recargas de agua
		if int(d["recarga"]) > 0 and int(d["recarga"]) == t_next:
			d["agua"] = mini(max_agua, int(d["agua"]) + 1)
			d["recarga"] = 0 if int(d["agua"]) >= max_agua else int(d["recarga"]) + seg_recarga

		# 2. Finalizaciones (parcelas, molino, horno, gallinero, cría, revisiones, investigación)
		for idx in range(d["parcelas"].size()):
			var p: Dictionary = d["parcelas"][idx]
			if p["estado"] == "activa" and int(p["fin"]) == t_next:
				_finalizar_parcela(idx, t_next)

		var mo: Dictionary = d["molino_orden"]
		if int(mo["fin"]) > 0 and int(mo["fin"]) == t_next:
			var prod_out: String = str(mo["producto"])
			d["inv"][prod_out] = int(d["inv"][prod_out]) + int(mo["salida"])
			d["molino_orden"] = _crear_molino_libre()

		var ho: Dictionary = d["horno_orden"]
		if bool(ho["activo"]) and int(ho["fin"]) == t_next:
			d["inv"]["pan"] = int(d["inv"]["pan"]) + int(ho["salida"])
			d["horno_orden"] = _crear_horno_libre()

		var go: Dictionary = d["gallinero_orden"]
		if bool(go["activo"]) and int(go["fin"]) == t_next:
			d["inv"]["huevo"] = int(d["inv"]["huevo"]) + int(go["salida"])
			d["gallinero_orden"] = _crear_gallinero_libre()

		var dl: Dictionary = d["relatos"]["dulceria_orden"]
		if bool(dl.get("activo", false)) and int(dl.get("fin", 0)) == t_next:
			var prod_dl: String = str(dl.get("producto", "dulce_anco"))
			var sal_dl: int = int(dl.get("salida", 0))
			d["inv"][prod_dl] = int(d["inv"].get(prod_dl, 0)) + sal_dl
			d["relatos"]["dulces_elaborados"] = int(d["relatos"].get("dulces_elaborados", 0)) + sal_dl
			d["relatos"]["dulceria_orden"] = {"activo": false, "receta": "", "producto": "", "inicio": 0, "fin": 0, "salida": 0}

		var bd: Dictionary = d["relatos"]["bodega_orden"]
		if bool(bd.get("activo", false)) and int(bd.get("fin", 0)) == t_next:
			var prod_bd: String = str(bd.get("producto", "vino_malbec"))
			var sal_bd: int = int(bd.get("salida", 0))
			d["inv"][prod_bd] = int(d["inv"].get(prod_bd, 0)) + sal_bd
			d["relatos"]["regionales_elaborados"] = int(d["relatos"].get("regionales_elaborados", 0)) + sal_bd
			d["relatos"]["bodega_orden"] = {"activo": false, "receta": "", "producto": "", "inicio": 0, "fin": 0, "salida": 0}

		SistemaCria.procesar_en_instante(d["cria"], t_next)
		SistemaMaquinaria.procesar_en_instante(d["maquinaria"], t_next)
		SistemaInvestigacionEnergia.procesar_en_instante(d["investigacion"], t_next)
		var reg_t: Dictionary = d["regiones"]
		if bool(reg_t["tambo_activo"]) and int(reg_t["tambo_fin"]) == t_next:
			d["inv"]["leche"] = int(d["inv"]["leche"]) + int(reg_t["tambo_salida"])
			reg_t["tambo_activo"] = false
			reg_t["tambo_inicio"] = 0
			reg_t["tambo_fin"] = 0
			reg_t["tambo_salida"] = 0
		SistemaRegiones.finalizar_eventos(reg_t, t_next)
		SistemaEventos.finalizar_eventos(d["eventos"], t_next)
		SistemaEquipo.finalizar_eventos(d["equipo"], t_next)

		# 3. Inicios pendientes (Luz, colas de taller/gallinero, parcelas esperando agua, automatización)
		_procesar_luz_esperando_molino(t_next)
		_procesar_colas_estacion(t_next)
		_procesar_inicios_pendientes(t_next)
		_procesar_automatizacion(t_next)

	# Sin eventos activos antes de t: calcular recarga restante de una vez.
	if int(d["recarga"]) > 0 and t >= int(d["recarga"]):
		var n: int = 1 + int((t - int(d["recarga"])) / float(seg_recarga))
		d["agua"] = mini(max_agua, int(d["agua"]) + n)
		d["recarga"] = 0 if int(d["agua"]) >= max_agua else int(d["recarga"]) + seg_recarga * n

	d["ultimo"] = t
	_verificar_ciclo_estacional_por_tiempo(t)
	_sincronizar_hacia_espejos()


func _siguiente_evento(limite_t: int) -> int:
	var mejor: int = -1

	if bool(d["luz"]) and str(d["luz_estado"]) == "esperando_molino" and int(d["molino_orden"]["fin"]) == 0:
		var req_luz_tr: int = maxi(trigo_para_harina, int(d["luz_trigo_res"]))
		if int(d["inv"]["trigo"]) >= req_luz_tr:
			return int(d["ultimo"])

	if _puede_arrancar_alguna_cola():
		return int(d["ultimo"])

	if _puede_disparar_automatizacion_ahora():
		return int(d["ultimo"])

	var hay_esperando := false
	for p in d["parcelas"]:
		if p["estado"] == "esperando_agua":
			hay_esperando = true
			break

	if hay_esperando:
		var prio_idx: int = _indice_prioridad_agua()
		if prio_idx >= 0 and int(d["agua"]) >= int(d["parcelas"][prio_idx]["agua_req"]):
			return int(d["ultimo"])

	var hay_cola_esperando_agua := _hay_cola_esperando_agua()
	if int(d["recarga"]) > 0 and int(d["recarga"]) <= limite_t:
		if hay_esperando or hay_cola_esperando_agua or _hay_estacion_activa():
			mejor = int(d["recarga"])

	for p in d["parcelas"]:
		if p["estado"] == "activa" and int(p["fin"]) > 0 and int(p["fin"]) <= limite_t:
			if mejor < 0 or int(p["fin"]) < mejor:
				mejor = int(p["fin"])

	var mo: Dictionary = d["molino_orden"]
	if int(mo["fin"]) > 0 and int(mo["fin"]) <= limite_t:
		if mejor < 0 or int(mo["fin"]) < mejor:
			mejor = int(mo["fin"])

	var ho: Dictionary = d["horno_orden"]
	if bool(ho["activo"]) and int(ho["fin"]) > 0 and int(ho["fin"]) <= limite_t:
		if mejor < 0 or int(ho["fin"]) < mejor:
			mejor = int(ho["fin"])

	var go: Dictionary = d["gallinero_orden"]
	if bool(go["activo"]) and int(go["fin"]) > 0 and int(go["fin"]) <= limite_t:
		if mejor < 0 or int(go["fin"]) < mejor:
			mejor = int(go["fin"])

	var dl_ev: Dictionary = d["relatos"]["dulceria_orden"]
	if bool(dl_ev.get("activo", false)) and int(dl_ev.get("fin", 0)) > 0 and int(dl_ev.get("fin", 0)) <= limite_t:
		if mejor < 0 or int(dl_ev["fin"]) < mejor:
			mejor = int(dl_ev["fin"])

	var bd_ev: Dictionary = d["relatos"]["bodega_orden"]
	if bool(bd_ev.get("activo", false)) and int(bd_ev.get("fin", 0)) > 0 and int(bd_ev.get("fin", 0)) <= limite_t:
		if mejor < 0 or int(bd_ev["fin"]) < mejor:
			mejor = int(bd_ev["fin"])

	for t_ev in [
		SistemaCria.siguiente_evento(d["cria"], limite_t),
		SistemaMaquinaria.siguiente_evento(d["maquinaria"], limite_t),
		SistemaInvestigacionEnergia.siguiente_evento(d["investigacion"], limite_t),
		SistemaRegiones.siguiente_evento(d["regiones"], limite_t),
		SistemaEventos.siguiente_evento(d["eventos"], limite_t),
		SistemaEquipo.siguiente_evento(d["equipo"], limite_t),
	]:
		if t_ev > 0 and (mejor < 0 or t_ev < mejor):
			mejor = t_ev

	return mejor


func _hay_estacion_activa() -> bool:
	for p in d["parcelas"]:
		if p["estado"] == "activa":
			return true
	if int(d["molino_orden"]["fin"]) > 0:
		return true
	if bool(d["horno_orden"]["activo"]) or bool(d["gallinero_orden"]["activo"]) or bool(d["relatos"]["dulceria_orden"].get("activo", false)) or bool(d["relatos"]["bodega_orden"].get("activo", false)):
		return true
	if not (d["cria"]["ciclos"] as Array).is_empty():
		return true
	if not str(d["investigacion"]["proyecto_activo"]).is_empty():
		return true
	if bool(d["regiones"]["tambo_activo"]) or SistemaRegiones.hay_puesto_activo(d["regiones"]) or SistemaEventos.hay_evento_activo(d["eventos"]) or SistemaEquipo.hay_descanso_activo(d["equipo"]):
		return true
	return false


func _hay_cola_esperando_agua() -> bool:
	var colas: Dictionary = d["colas_estacion"]
	var ch: Dictionary = colas.get("horno", {})
	if not ch.is_empty() and not bool(d["horno_orden"]["activo"]):
		return true
	var cg: Dictionary = colas.get("gallinero", {})
	if not cg.is_empty() and not bool(d["gallinero_orden"]["activo"]):
		return true
	return false


func _puede_arrancar_alguna_cola() -> bool:
	var colas: Dictionary = d["colas_estacion"]
	if not (colas.get("molino", {}) as Dictionary).is_empty() and int(d["molino_orden"]["fin"]) == 0:
		return true
	var ch: Dictionary = colas.get("horno", {})
	if not ch.is_empty() and not bool(d["horno_orden"]["activo"]) and int(d["agua"]) >= int(ch.get("agua_req", 0)):
		return true
	var cg: Dictionary = colas.get("gallinero", {})
	if not cg.is_empty() and not bool(d["gallinero_orden"]["activo"]) and int(d["agua"]) >= int(cg.get("agua_req", 0)):
		return true
	return false


func _finalizar_parcela(idx: int, t_fin: int) -> void:
	var p: Dictionary = d["parcelas"][idx]
	var cultivo_id: String = str(p["cultivo"])
	var salida: int = int(p["salida"])
	d["inv"][cultivo_id] = int(d["inv"][cultivo_id]) + salida
	var est_c: Dictionary = d["relatos"]["estadisticas"]
	est_c["cosechas_totales"] = int(est_c.get("cosechas_totales", 0)) + salida
	_verificar_ciclo_estacional_por_cosecha(t_fin)
	var datos_cultivo: Dictionary = catalogo.obtener("crops", cultivo_id)
	var familia: String = str(datos_cultivo.get("family", ""))
	if not familia.is_empty():
		d["mejoras"]["familias_cosechadas"][familia] = true

	if bool(d["luz"]) and str(d["luz_estado"]) == "vigilando" and int(d["luz_parcela"]) == idx:
		d["luz_trigo_res"] = trigo_para_harina
		d["luz_estado"] = "esperando_molino"
		_procesar_luz_esperando_molino(t_fin)

	var id_p: String = str(p["id"])
	SistemaAgro.registrar_cosecha(d["agro"], id_p, cultivo_id, bool(p.get("uso_compost", false)))
	var cx: int = int(p["celda_x"])
	var cy: int = int(p["celda_y"])
	var limpia := _crear_parcela(id_p, cx, cy)
	limpia["familia_previa"] = familia
	d["parcelas"][idx] = limpia


func _procesar_luz_esperando_molino(t_actual: int) -> void:
	if not bool(d["luz"]) or str(d["luz_estado"]) != "esperando_molino":
		return
	if int(d["molino_orden"]["fin"]) > 0:
		return
	var req_trigo: int = maxi(trigo_para_harina, int(d["luz_trigo_res"]))
	if int(d["inv"]["trigo"]) < req_trigo:
		return

	d["pesos"] = int(d["pesos"]) - jornal_luz
	d["inv"]["trigo"] = int(d["inv"]["trigo"]) - req_trigo
	var pan_para_luz: int = _cantidad_libre_interna("pan") + (1 if bool(d["equipo"]["trabajadores"]["luz"].get("pan_reservado", false)) else 0)
	var res_eq: Dictionary = SistemaEquipo.consumir_servicio(d["equipo"], "luz", true, t_actual, pan_para_luz)
	if int(res_eq["pan_consumido"]) > 0:
		d["inv"]["pan"] = maxi(0, int(d["inv"]["pan"]) - int(res_eq["pan_consumido"]))
	d["luz"] = false
	d["luz_parcela"] = -1
	d["luz_estado"] = "libre"
	d["luz_trigo_res"] = 0
	d["molino_orden"] = {
		"receta": "harina",
		"producto": "harina",
		"inicio": t_actual,
		"fin": t_actual + seg_molino,
		"salida": salida_harina,
	}


func _procesar_colas_estacion(t_actual: int) -> void:
	var colas: Dictionary = d["colas_estacion"]
	var max_agua: int = agua_max_actual()

	# Cola de molino
	var cm: Dictionary = colas.get("molino", {})
	if not cm.is_empty() and int(d["molino_orden"]["fin"]) == 0:
		var inputs_m: Dictionary = cm["inputs"]
		for k in inputs_m:
			d["inv"][str(k)] = maxi(0, int(d["inv"][str(k)]) - int(inputs_m[k]))
		d["molino_orden"] = {
			"receta": str(cm["receta"]),
			"producto": str(cm["producto"]),
			"inicio": t_actual,
			"fin": t_actual + int(cm["duracion"]),
			"salida": int(cm["salida"]),
		}
		colas["molino"] = {}

	# Cola de horno
	var ch: Dictionary = colas.get("horno", {})
	if not ch.is_empty() and not bool(d["horno_orden"]["activo"]):
		var agua_h: int = int(ch.get("agua_req", pan_agua_req))
		if int(d["agua"]) >= agua_h:
			if int(d["agua"]) == max_agua:
				d["recarga"] = t_actual + seg_recarga
			d["agua"] = int(d["agua"]) - agua_h
			var inputs_h: Dictionary = ch["inputs"]
			for k in inputs_h:
				d["inv"][str(k)] = maxi(0, int(d["inv"][str(k)]) - int(inputs_h[k]))
			d["horno_orden"] = {
				"activo": true,
				"inicio": t_actual,
				"fin": t_actual + int(ch["duracion"]),
				"salida": int(ch["salida"]),
			}
			colas["horno"] = {}

	# Cola de gallinero
	var cg: Dictionary = colas.get("gallinero", {})
	if not cg.is_empty() and not bool(d["gallinero_orden"]["activo"]):
		var agua_g: int = int(cg.get("agua_req", huevos_agua_req))
		if int(d["agua"]) >= agua_g:
			if int(d["agua"]) == max_agua:
				d["recarga"] = t_actual + seg_recarga
			d["agua"] = int(d["agua"]) - agua_g
			var inputs_g: Dictionary = cg["inputs"]
			for k in inputs_g:
				d["inv"][str(k)] = maxi(0, int(d["inv"][str(k)]) - int(inputs_g[k]))
			d["gallinero_orden"] = {
				"activo": true,
				"inicio": t_actual,
				"fin": t_actual + int(cg["duracion"]),
				"salida": int(cg["salida"]),
				"grupo": 3,
			}
			colas["gallinero"] = {}


func _indice_prioridad_agua() -> int:
	var mejor_idx: int = -1
	for i in range(d["parcelas"].size()):
		var p: Dictionary = d["parcelas"][i]
		if p["estado"] != "esperando_agua":
			continue
		if mejor_idx < 0:
			mejor_idx = i
		else:
			var best: Dictionary = d["parcelas"][mejor_idx]
			if int(p["confirmada_en"]) < int(best["confirmada_en"]):
				mejor_idx = i
			elif int(p["confirmada_en"]) == int(best["confirmada_en"]):
				if int(p["orden_seq"]) < int(best["orden_seq"]):
					mejor_idx = i
				elif int(p["orden_seq"]) == int(best["orden_seq"]) and str(p["id"]) < str(best["id"]):
					mejor_idx = i
	return mejor_idx


func _procesar_inicios_pendientes(t_actual: int) -> void:
	var max_agua: int = agua_max_actual()
	var limite_iter: int = maxi(4, (d["parcelas"] as Array).size() + 1)
	for _step in range(limite_iter):
		var idx: int = _indice_prioridad_agua()
		if idx < 0:
			return
		var p: Dictionary = d["parcelas"][idx]
		var agua_req: int = int(p["agua_req"])
		if int(d["agua"]) < agua_req:
			return
		if int(d["agua"]) == max_agua:
			d["recarga"] = t_actual + seg_recarga
		d["agua"] = int(d["agua"]) - agua_req

		var sem_prod: String = str(p["semilla_prod"])
		var sem_res: int = int(p["semillas_res"])
		if sem_res > 0 and not sem_prod.is_empty():
			d["inv"][sem_prod] = maxi(0, int(d["inv"][sem_prod]) - sem_res)
			p["semillas_res"] = 0

		var dur: int = int(p["duracion"])
		if str(p["receta"]) == "trigo" and bool(d["tutorial"]):
			dur = seg_primer_trigo
			d["tutorial"] = false
			p["duracion"] = dur

		p["estado"] = "activa"
		p["inicio"] = t_actual
		p["fin"] = t_actual + dur


func _puede_disparar_automatizacion_ahora() -> bool:
	var auto: Dictionary = d["automatizacion"]
	if bool(auto.get("pausado", false)):
		return false
	if not bool(d["investigacion"]["completadas"].get("tablero", false)):
		return false
	for r in SistemaAutomatizacion.ordenar_reglas(auto.get("reglas", [])):
		if not bool(r.get("activa", true)):
			continue
		if int(r["ejecuciones"]) >= int(r["max_repeticiones"]):
			continue
		var acc: String = str(r["accion"])
		if acc == "moler_harina_luz":
			if int(d["molino_orden"]["fin"]) == 0 and not bool(d["luz"]):
				if int(r["gasto_acumulado"]) + jornal_luz <= int(r["presupuesto_max"]) and disponible() >= jornal_luz:
					if _cantidad_libre_para_auto("trigo") >= trigo_para_harina and _espacio_interno() - trigo_para_harina + salida_harina <= capacidad_actual():
						return true
		elif acc == "postura_gallinero":
			if tiene_edificio("gallinero") and not bool(d["gallinero_orden"]["activo"]):
				if _cantidad_libre_para_auto("trigo") >= huevos_trigo_req and int(d["agua"]) >= huevos_agua_req and _espacio_interno() - huevos_trigo_req + huevos_salida <= capacidad_actual():
					return true
	return false


func _procesar_automatizacion(t_actual: int) -> void:
	var auto: Dictionary = d["automatizacion"]
	if bool(auto.get("pausado", false)):
		return
	if not bool(d["investigacion"]["completadas"].get("tablero", false)):
		return
	var max_agua: int = agua_max_actual()
	var ordenadas: Array = SistemaAutomatizacion.ordenar_reglas(auto.get("reglas", []))
	for r in ordenadas:
		if not bool(r.get("activa", true)):
			continue
		if int(r["ejecuciones"]) >= int(r["max_repeticiones"]):
			continue
		var acc: String = str(r["accion"])
		if acc == "moler_harina_luz":
			if int(d["molino_orden"]["fin"]) > 0 or bool(d["luz"]):
				continue
			if _cantidad_libre_para_auto("trigo") < trigo_para_harina:
				continue
			if _espacio_interno() - trigo_para_harina + salida_harina > capacidad_actual():
				continue
			if int(r["gasto_acumulado"]) + jornal_luz > int(r["presupuesto_max"]):
				auto["ultimo_motivo"] = "Presupuesto máximo alcanzado para la regla %s." % str(r["id"])
				continue
			if disponible() < jornal_luz:
				auto["ultimo_motivo"] = "Faltan %d monedas para el próximo jornal." % (jornal_luz - disponible())
				continue
			d["pesos"] = int(d["pesos"]) - jornal_luz
			d["inv"]["trigo"] = int(d["inv"]["trigo"]) - trigo_para_harina
			d["molino_orden"] = {
				"receta": "harina",
				"producto": "harina",
				"inicio": t_actual,
				"fin": t_actual + seg_molino,
				"salida": salida_harina,
			}
			r["ejecuciones"] = int(r["ejecuciones"]) + 1
			r["gasto_acumulado"] = int(r["gasto_acumulado"]) + jornal_luz
			auto["ultimo_motivo"] = ""
		elif acc == "postura_gallinero":
			if not tiene_edificio("gallinero") or bool(d["gallinero_orden"]["activo"]):
				continue
			if _cantidad_libre_para_auto("trigo") < huevos_trigo_req or int(d["agua"]) < huevos_agua_req:
				continue
			if _espacio_interno() - huevos_trigo_req + huevos_salida > capacidad_actual():
				continue
			d["inv"]["trigo"] = int(d["inv"]["trigo"]) - huevos_trigo_req
			if int(d["agua"]) == max_agua:
				d["recarga"] = t_actual + seg_recarga
			d["agua"] = int(d["agua"]) - huevos_agua_req
			d["gallinero_orden"] = {
				"activo": true,
				"inicio": t_actual,
				"fin": t_actual + huevos_seg,
				"salida": huevos_salida,
				"grupo": 3,
			}
			r["ejecuciones"] = int(r["ejecuciones"]) + 1


func _cantidad_libre_para_auto(producto_id: String) -> int:
	var libre: int = _cantidad_libre_interna(producto_id)
	var min_res: int = int(d["automatizacion"]["reservas_minimas"].get(producto_id, 0))
	return maxi(0, libre - min_res)


func _cantidad_reservada_interna(producto_id: String) -> int:
	var total: int = 0
	for p in d["parcelas"]:
		if p["estado"] == "esperando_agua" and str(p["semilla_prod"]) == producto_id:
			total += int(p["semillas_res"])
	if producto_id == "trigo" and bool(d["luz"]) and str(d["luz_estado"]) == "esperando_molino":
		total += int(d["luz_trigo_res"])
	for est in ["molino", "horno", "gallinero"]:
		var q: Dictionary = d["colas_estacion"].get(est, {})
		if not q.is_empty():
			total += int(q.get("inputs", {}).get(producto_id, 0))
	if producto_id == "pan":
		var trabs: Dictionary = d.get("equipo", {}).get("trabajadores", {})
		for tid in trabs:
			if bool((trabs[tid] as Dictionary).get("pan_reservado", false)):
				total += 1
	return total


func _cantidad_libre_interna(producto_id: String) -> int:
	return maxi(0, int(d["inv"].get(producto_id, 0)) - _cantidad_reservada_interna(producto_id))


func cantidad_reservada(producto_id: String) -> int:
	_sincronizar_desde_espejos()
	return _cantidad_reservada_interna(producto_id)


func cantidad_libre(producto_id: String) -> int:
	_sincronizar_desde_espejos()
	return _cantidad_libre_interna(producto_id)


func _espacio_interno() -> int:
	var total: int = 0
	for prod in PRODUCTOS_INVENTARIO:
		total += int(d["inv"].get(prod, 0))
	for p in d["parcelas"]:
		if p["estado"] == "activa":
			total += int(p["salida"])
		elif p["estado"] == "esperando_agua":
			total += maxi(0, int(p["salida"]) - int(p["semillas_res"]))
	if int(d["molino_orden"]["fin"]) > 0:
		total += int(d["molino_orden"]["salida"])
	if bool(d["horno_orden"]["activo"]):
		total += int(d["horno_orden"]["salida"])
	if bool(d["gallinero_orden"]["activo"]):
		total += int(d["gallinero_orden"]["salida"])
	if bool(d["relatos"]["dulceria_orden"].get("activo", false)):
		total += int(d["relatos"]["dulceria_orden"].get("salida", 0))
	if bool(d["relatos"]["bodega_orden"].get("activo", false)):
		total += int(d["relatos"]["bodega_orden"].get("salida", 0))
	if bool(d["regiones"]["tambo_activo"]):
		total += int(d["regiones"]["tambo_salida"])
	for est in ["molino", "horno", "gallinero"]:
		var q: Dictionary = d["colas_estacion"].get(est, {})
		if not q.is_empty():
			var sum_in: int = 0
			for k in q.get("inputs", {}):
				sum_in += int(q["inputs"][k])
			total += maxi(0, int(q.get("salida", 0)) - sum_in)
	return total


func espacio() -> int:
	_sincronizar_desde_espejos()
	return _espacio_interno()


func disponible() -> int:
	return int(d["pesos"]) - (jornal_luz if bool(d["luz"]) else 0)


# --- EA-017: Horno, pan, colas y mejoras locales ---

func iniciar_horno(t: int) -> bool:
	avanzar(t)
	if not tiene_edificio("horno"):
		return false
	if bool(d["horno_orden"]["activo"]):
		return false
	if _cantidad_libre_interna("harina") < pan_harina_req:
		return false
	if int(d["agua"]) < pan_agua_req:
		return false
	if _espacio_interno() - pan_harina_req + pan_salida > capacidad_actual():
		return false

	d["inv"]["harina"] = int(d["inv"]["harina"]) - pan_harina_req
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - pan_agua_req
	d["horno_orden"] = {
		"activo": true,
		"inicio": int(d["ultimo"]),
		"fin": int(d["ultimo"]) + pan_seg,
		"salida": pan_salida,
	}
	_sincronizar_hacia_espejos()
	return true


func ampliar_cisterna(t: int) -> bool:
	avanzar(t)
	if bool(d["mejoras"]["cisterna_ampliada"]) or disponible() < costo_cisterna_18:
		return false
	d["pesos"] = int(d["pesos"]) - costo_cisterna_18
	d["mejoras"]["cisterna_ampliada"] = true
	if int(d["agua"]) < agua_max_ampliada and int(d["recarga"]) == 0:
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	_sincronizar_hacia_espejos()
	return true


func instalar_goteo(parcela_idx: int, t: int) -> bool:
	avanzar(t)
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return false
	var id_p: String = str(d["parcelas"][parcela_idx]["id"])
	if bool(d["mejoras"]["goteo_parcelas"].get(id_p, false)) or disponible() < costo_goteo:
		return false
	d["pesos"] = int(d["pesos"]) - costo_goteo
	d["mejoras"]["goteo_parcelas"][id_p] = true
	_sincronizar_hacia_espejos()
	return true


func ampliar_galpon(t: int) -> bool:
	avanzar(t)
	if disponible() < costo_galpon_plus:
		return false
	d["pesos"] = int(d["pesos"]) - costo_galpon_plus
	d["mejoras"]["galpon_ampliaciones"] = int(d["mejoras"]["galpon_ampliaciones"]) + 1
	_sincronizar_hacia_espejos()
	return true


func comprar_cola(estacion_id: String, t: int) -> bool:
	avanzar(t)
	if not ["molino", "horno", "gallinero"].has(estacion_id):
		return false
	if bool(d["mejoras"]["colas"].get(estacion_id, false)) or disponible() < costo_cola:
		return false
	d["pesos"] = int(d["pesos"]) - costo_cola
	d["mejoras"]["colas"][estacion_id] = true
	_sincronizar_hacia_espejos()
	return true


func encolar_estacion(estacion_id: String, receta_id: String, t: int) -> bool:
	avanzar(t)
	if not bool(d["mejoras"]["colas"].get(estacion_id, false)):
		return false
	if not (d["colas_estacion"].get(estacion_id, {}) as Dictionary).is_empty():
		return false
	var rec: Dictionary = catalogo.obtener("recipes", receta_id)
	if rec.is_empty() or str(rec["station"]) != estacion_id:
		return false
	if estacion_id == "horno" and not tiene_edificio("horno"):
		return false
	if estacion_id == "gallinero" and not tiene_edificio("gallinero"):
		return false

	var inputs: Dictionary = rec["inputs"]
	var total_in: int = 0
	for k in inputs:
		var req: int = int(inputs[k])
		if _cantidad_libre_interna(str(k)) < req:
			return false
		total_in += req
	var prod_out: String = ""
	var total_out: int = 0
	for k in rec["outputs"]:
		prod_out = str(k)
		total_out += int(rec["outputs"][k])

	var exceso: int = maxi(0, total_out - total_in)
	if _espacio_interno() + exceso > capacidad_actual():
		return false

	d["colas_estacion"][estacion_id] = {
		"receta": receta_id,
		"producto": prod_out,
		"inputs": inputs.duplicate(true),
		"agua_req": int(rec["water"]),
		"duracion": int(rec["seconds"]),
		"salida": total_out,
	}
	# Si la estación está libre y alcanza el agua, arranca de inmediato.
	_procesar_colas_estacion(int(d["ultimo"]))
	_sincronizar_hacia_espejos()
	return true


func cancelar_cola(estacion_id: String, t: int) -> bool:
	avanzar(t)
	if not d["colas_estacion"].has(estacion_id):
		return false
	if (d["colas_estacion"][estacion_id] as Dictionary).is_empty():
		return false
	d["colas_estacion"][estacion_id] = {}
	_sincronizar_hacia_espejos()
	return true


func construir_tercera_parcela(cx: int, cy: int, t: int) -> bool:
	avanzar(t)
	if d["parcelas"].size() >= 3:
		return false
	if (d["mejoras"]["familias_cosechadas"] as Dictionary).size() < 2:
		return false
	if disponible() < costo_tercera_parcela:
		return false
	var c := Vector2i(cx, cy)
	if not _causa_bloqueo_celda_construccion(c, "").is_empty():
		return false
	d["pesos"] = int(d["pesos"]) - costo_tercera_parcela
	d["parcelas"].append(_crear_parcela("parcela_3", cx, cy))
	_sincronizar_hacia_espejos()
	return true


# --- EA-018: Cría ---

func ampliar_gallinero_cria(t: int) -> bool:
	avanzar(t)
	if not tiene_edificio("gallinero") or bool(d["cria"]["ampliado"]):
		return false
	if disponible() < SistemaCria.COSTO_AMPLIACION_PLAZAS:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaCria.COSTO_AMPLIACION_PLAZAS
	d["cria"]["ampliado"] = true
	d["cria"]["plazas_max"] = SistemaCria.PLAZAS_AMPLIADO
	_sincronizar_hacia_espejos()
	return true


func iniciar_cria(t: int) -> Dictionary:
	avanzar(t)
	if not tiene_edificio("gallinero") or not bool(d["cria"]["ampliado"]):
		return {"ok": false, "motivo": "Ampliá primero el gallinero a 6 plazas."}
	if SistemaCria.plazas_libres(d["cria"]) <= 0:
		return {"ok": false, "motivo": "No hay plazas adultas libres."}
	if not SistemaCria.incubadora_libre(d["cria"]):
		return {"ok": false, "motivo": "La incubadora está ocupada."}
	if disponible() < SistemaCria.COSTO_HUEVO_FERTIL:
		return {"ok": false, "motivo": "Saldo insuficiente para huevo fértil ($R 6)."}
	if _cantidad_libre_interna("trigo") < SistemaCria.TRIGO_CRIA:
		return {"ok": false, "motivo": "Necesitás 4 trigos libres."}
	if int(d["agua"]) < SistemaCria.AGUA_CRIA:
		return {"ok": false, "motivo": "Necesitás 2 unidades de agua."}

	d["pesos"] = int(d["pesos"]) - SistemaCria.COSTO_HUEVO_FERTIL
	d["inv"]["trigo"] = int(d["inv"]["trigo"]) - SistemaCria.TRIGO_CRIA
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - SistemaCria.AGUA_CRIA
	d["seq"] = int(d["seq"]) + 1
	var reserva_id: int = int(d["seq"])
	var ahora: int = int(d["ultimo"])
	(d["cria"]["ciclos"] as Array).append({
		"reserva_id": reserva_id,
		"fase": "incubando",
		"inicio": ahora,
		"fin_fase": ahora + SistemaCria.SEG_INCUBACION,
		"rematable": false,
	})
	_sincronizar_hacia_espejos()
	return {"ok": true, "reserva_id": reserva_id, "motivo": ""}


func comprar_ponedora_adulta(t: int) -> bool:
	avanzar(t)
	if not tiene_edificio("gallinero") or SistemaCria.plazas_libres(d["cria"]) <= 0:
		return false
	if disponible() < SistemaCria.COSTO_ADULTA_FERIA:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaCria.COSTO_ADULTA_FERIA
	d["cria"]["adultas"] = int(d["cria"]["adultas"]) + 1
	_sincronizar_hacia_espejos()
	return true


# --- EA-019: Maquinaria ---

func usar_maquinaria(equipo_id: String, cv_requeridos: int, t: int) -> Dictionary:
	avanzar(t)
	var pot: Dictionary = SistemaMaquinaria.validar_potencia(catalogo, equipo_id, cv_requeridos)
	if not bool(pot["ok"]):
		return pot
	var eq: Dictionary = d["maquinaria"]["equipos"].get(equipo_id, {})
	if eq.is_empty():
		return {"ok": false, "motivo": "Equipo no registrado."}
	if int(eq["revision_fin"]) > 0:
		return {"ok": false, "motivo": "Equipo en revisión mecánica."}
	if bool(eq["requiere_revision"]):
		return {"ok": false, "motivo": "Requiere revisión de mantenimiento ($R 8, 20 min)."}

	var def_eq: Dictionary = catalogo.obtener("machinery", equipo_id)
	var fuel_req: int = int(def_eq["fuel"])
	var wage_req: int = int(def_eq["wage"])
	if int(d["maquinaria"]["gasoil"]) < fuel_req:
		return {"ok": false, "motivo": "Gasoil insuficiente."}
	if disponible() < wage_req:
		return {"ok": false, "motivo": "Saldo insuficiente para el jornal del operador."}

	d["maquinaria"]["gasoil"] = int(d["maquinaria"]["gasoil"]) - fuel_req
	d["pesos"] = int(d["pesos"]) - wage_req
	eq["usos_totales"] = int(eq["usos_totales"]) + 1
	eq["usos_desde_revision"] = int(eq["usos_desde_revision"]) + 1
	if int(eq["usos_desde_revision"]) >= SistemaMaquinaria.USOS_PARA_REVISION:
		eq["requiere_revision"] = true
	_sincronizar_hacia_espejos()
	return {"ok": true, "motivo": "", "usos_desde_revision": int(eq["usos_desde_revision"]), "requiere_revision": bool(eq["requiere_revision"])}


func iniciar_revision_maquinaria(equipo_id: String, t: int) -> bool:
	avanzar(t)
	var eq: Dictionary = d["maquinaria"]["equipos"].get(equipo_id, {})
	if eq.is_empty() or not bool(eq["requiere_revision"]) or int(eq["revision_fin"]) > 0:
		return false
	if disponible() < SistemaMaquinaria.COSTO_REVISION:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaMaquinaria.COSTO_REVISION
	eq["revision_fin"] = int(d["ultimo"]) + SistemaMaquinaria.SEG_REVISION
	_sincronizar_hacia_espejos()
	return true


func comprar_gasoil(unidades: int, t: int) -> bool:
	avanzar(t)
	if unidades <= 0 or disponible() < unidades * SistemaMaquinaria.COSTO_GASOIL_UNIDAD:
		return false
	d["pesos"] = int(d["pesos"]) - unidades * SistemaMaquinaria.COSTO_GASOIL_UNIDAD
	d["maquinaria"]["gasoil"] = int(d["maquinaria"]["gasoil"]) + unidades
	_sincronizar_hacia_espejos()
	return true


# --- EA-020: Investigación y energía ---

func iniciar_investigacion(proyecto_id: String, t: int) -> Dictionary:
	avanzar(t)
	var inv_est: Dictionary = d["investigacion"]
	if not str(inv_est["proyecto_activo"]).is_empty():
		return {"ok": false, "motivo": "Ya hay una investigación en curso."}
	if bool(inv_est["completadas"].get(proyecto_id, false)):
		return {"ok": false, "motivo": "Proyecto ya completado."}
	var def_p: Dictionary = catalogo.obtener("research", proyecto_id)
	if def_p.is_empty():
		return {"ok": false, "motivo": "Proyecto desconocido."}
	var costo: int = int(def_p["cost"])
	if disponible() < costo:
		return {"ok": false, "motivo": "Saldo insuficiente ($R %d)." % costo}
	var inputs: Dictionary = def_p["inputs"]
	for prod in inputs:
		if _cantidad_libre_interna(str(prod)) < int(inputs[prod]):
			return {"ok": false, "motivo": "Faltan insumos (%s)." % str(prod)}

	# Descontar todo en una única operación atómica (sin consumo parcial).
	d["pesos"] = int(d["pesos"]) - costo
	for prod in inputs:
		d["inv"][str(prod)] = int(d["inv"][str(prod)]) - int(inputs[prod])
	inv_est["proyecto_activo"] = proyecto_id
	inv_est["inicio"] = int(d["ultimo"])
	inv_est["fin"] = int(d["ultimo"]) + int(def_p["seconds"])
	_sincronizar_hacia_espejos()
	return {"ok": true, "fin": int(inv_est["fin"]), "motivo": ""}


func consumir_energia_empaque(demanda: int, t: int) -> Dictionary:
	avanzar(t)
	var en: Dictionary = d["investigacion"]["energia"]
	var res: Dictionary = SistemaInvestigacionEnergia.evaluar_energia(
		demanda,
		int(en["generacion"]),
		int(en["bateria"]),
		int(en["tope_red_pesos"]),
		disponible()
	)
	if not bool(res["ok"]):
		return res
	en["bateria"] = int(res["bateria_restante"])
	d["pesos"] = int(d["pesos"]) - int(res["costo_red"])
	_sincronizar_hacia_espejos()
	return res


# --- EA-021: Automatización ---

func configurar_reserva_minima(producto_id: String, cantidad: int) -> bool:
	_sincronizar_desde_espejos()
	if cantidad < 0 or not PRODUCTOS_INVENTARIO.has(producto_id):
		return false
	d["automatizacion"]["reservas_minimas"][producto_id] = cantidad
	return true


func agregar_regla_automatizacion(regla: Dictionary, t: int) -> Dictionary:
	avanzar(t)
	if not bool(d["investigacion"]["completadas"].get("tablero", false)):
		return {"ok": false, "motivo": "Investigá primero 'Tablero de órdenes'."}
	var val: Dictionary = SistemaAutomatizacion.validar_nueva_regla(regla, d["automatizacion"]["reglas"])
	if not bool(val["ok"]):
		return val
	d["seq"] = int(d["seq"]) + 1
	var nueva: Dictionary = {
		"id": str(regla.get("id", "regla_%d" % int(d["seq"]))),
		"accion": str(regla["accion"]),
		"prioridad": int(regla.get("prioridad", 10)),
		"creada_en": int(d["ultimo"]),
		"max_repeticiones": int(regla.get("max_repeticiones", 1)),
		"ejecuciones": 0,
		"presupuesto_max": int(regla.get("presupuesto_max", 0)),
		"gasto_acumulado": 0,
		"activa": true,
		"origen": str(regla.get("origen", "")),
		"destino": str(regla.get("destino", "")),
		"transforma": bool(regla.get("transforma", false)),
	}
	d["automatizacion"]["reglas"].append(nueva)
	_procesar_automatizacion(int(d["ultimo"]))
	_sincronizar_hacia_espejos()
	return {"ok": true, "id": nueva["id"], "motivo": ""}


# --- Estaciones australes y Tambo La Espiga (v0.4.0) ---

func cambiar_estacion(nueva: String = "") -> String:
	_sincronizar_desde_espejos()
	var reg: Dictionary = d["regiones"]
	var destino: String = nueva if SistemaRegiones.ESTACIONES.has(nueva) else SistemaRegiones.siguiente_estacion(str(reg["estacion"]))
	reg["estacion"] = destino
	var ce: Dictionary = d["relatos"].get("ciclo_estacional", {})
	if ce is Dictionary:
		ce["cosechas_desde_cambio"] = 0
		ce["ultimo_cambio_ts"] = int(d["ultimo"])
	return destino


func configurar_ciclo_estacional(modo: String, t: int = -1) -> String:
	_sincronizar_desde_espejos()
	var m_ok: String = modo if modo in ["manual", "cosechas", "dias"] else "manual"
	if not d["relatos"].has("ciclo_estacional"):
		d["relatos"]["ciclo_estacional"] = {"modo": "manual", "cosechas_desde_cambio": 0, "ultimo_cambio_ts": 0}
	var ce: Dictionary = d["relatos"]["ciclo_estacional"]
	ce["modo"] = m_ok
	ce["cosechas_desde_cambio"] = 0
	ce["ultimo_cambio_ts"] = t if t > 0 else int(d["ultimo"])
	return m_ok


func ciclar_ciclo_estacional(t: int = -1) -> String:
	var modos: Array[String] = ["manual", "cosechas", "dias"]
	var actual: String = str(d["relatos"].get("ciclo_estacional", {}).get("modo", "manual"))
	var idx: int = modos.find(actual)
	var prox: String = modos[(idx + 1) % modos.size()] if idx >= 0 else "cosechas"
	return configurar_ciclo_estacional(prox, t)


func _verificar_ciclo_estacional_por_cosecha(t_ev: int) -> void:
	var ce: Dictionary = d["relatos"].get("ciclo_estacional", {})
	if str(ce.get("modo", "manual")) != "cosechas":
		return
	var c: int = int(ce.get("cosechas_desde_cambio", 0)) + 1
	if c >= 3:
		ce["cosechas_desde_cambio"] = 0
		ce["ultimo_cambio_ts"] = t_ev
		var reg: Dictionary = d["regiones"]
		reg["estacion"] = SistemaRegiones.siguiente_estacion(str(reg["estacion"]))
	else:
		ce["cosechas_desde_cambio"] = c


func _verificar_ciclo_estacional_por_tiempo(t_now: int) -> void:
	var ce: Dictionary = d["relatos"].get("ciclo_estacional", {})
	if str(ce.get("modo", "manual")) != "dias":
		return
	var ult: int = int(ce.get("ultimo_cambio_ts", 0))
	if ult <= 0:
		ce["ultimo_cambio_ts"] = t_now
		return
	var paso_s: int = 604800
	if t_now - ult >= paso_s:
		var pasos: int = int((t_now - ult) / float(paso_s))
		var reg: Dictionary = d["regiones"]
		for _i in range(mini(pasos, 4)):
			reg["estacion"] = SistemaRegiones.siguiente_estacion(str(reg["estacion"]))
		ce["ultimo_cambio_ts"] = ult + pasos * paso_s


func registrar_postal_tomada() -> int:
	_sincronizar_desde_espejos()
	var st: Dictionary = d["relatos"]["estadisticas"]
	var n: int = int(st.get("postales_tomadas", 0)) + 1
	st["postales_tomadas"] = n
	return n


func habilitar_tambo(t: int) -> bool:
	avanzar(t)
	var reg: Dictionary = d["regiones"]
	if bool(reg["tambo_habilitado"]) or disponible() < SistemaRegiones.COSTO_HABILITAR_TAMBO:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaRegiones.COSTO_HABILITAR_TAMBO
	reg["tambo_habilitado"] = true
	reg["vacas_seleccionadas"] = int(catalogo.obtener("animals", "holando").get("group_size", 2))
	_sincronizar_hacia_espejos()
	return true


func comprar_fardos(cantidad: int, t: int) -> bool:
	avanzar(t)
	if cantidad <= 0 or disponible() < cantidad * SistemaRegiones.COSTO_FARDO_COOP:
		return false
	if _espacio_interno() + cantidad > capacidad_actual():
		return false
	d["pesos"] = int(d["pesos"]) - cantidad * SistemaRegiones.COSTO_FARDO_COOP
	d["inv"]["fardo"] = int(d["inv"]["fardo"]) + cantidad
	_sincronizar_hacia_espejos()
	return true


func iniciar_ordene(t: int) -> bool:
	avanzar(t)
	var reg: Dictionary = d["regiones"]
	if not bool(reg["tambo_habilitado"]) or bool(reg["tambo_activo"]):
		return false
	var rec: Dictionary = catalogo.obtener("recipes", "leche")
	var fardos_req: int = int(rec["inputs"]["fardo"])
	var agua_req: int = int(rec["water"])
	var salida_leche: int = int(rec["outputs"]["leche"])
	var seg_ordene: int = int(rec["seconds"])
	if _cantidad_libre_interna("fardo") < fardos_req or int(d["agua"]) < agua_req:
		return false
	if _espacio_interno() - fardos_req + salida_leche > capacidad_actual():
		return false

	d["inv"]["fardo"] = int(d["inv"]["fardo"]) - fardos_req
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - agua_req
	reg["tambo_activo"] = true
	reg["tambo_inicio"] = int(d["ultimo"])
	reg["tambo_fin"] = int(d["ultimo"]) + seg_ordene
	reg["tambo_salida"] = salida_leche
	_sincronizar_hacia_espejos()
	return true


func despachar_leche_regional(cantidad: int, t: int) -> bool:
	avanzar(t)
	if cantidad <= 0 or _cantidad_libre_interna("leche") < cantidad:
		return false
	d["inv"]["leche"] = int(d["inv"]["leche"]) - cantidad
	d["pesos"] = int(d["pesos"]) + cantidad * SistemaRegiones.PAGO_REMITO_LECHE
	_sincronizar_hacia_espejos()
	return true


func habilitar_puesto_regional(region_id: String, t: int) -> bool:
	avanzar(t)
	if not SistemaRegiones.PUESTOS_REGIONALES.has(region_id):
		return false
	var def: Dictionary = SistemaRegiones.PUESTOS_REGIONALES[region_id]
	var puestos: Dictionary = d["regiones"]["puestos"]
	var puesto: Dictionary = puestos[region_id]
	if bool(puesto["habilitado"]):
		return false
	var costo: int = int(def["costo_habilitar"])
	if disponible() < costo:
		return false
	d["pesos"] = int(d["pesos"]) - costo
	puesto["habilitado"] = true
	_sincronizar_hacia_espejos()
	return true


func iniciar_ciclo_regional(region_id: String, t: int) -> bool:
	avanzar(t)
	if not SistemaRegiones.PUESTOS_REGIONALES.has(region_id):
		return false
	var def: Dictionary = SistemaRegiones.PUESTOS_REGIONALES[region_id]
	var puesto: Dictionary = d["regiones"]["puestos"][region_id]
	if not bool(puesto["habilitado"]) or bool(puesto["activo"]):
		return false
	var costo_ins: int = int(def["costo_insumo"])
	var agua_req: int = int(def["agua"])
	if disponible() < costo_ins or int(d["agua"]) < agua_req:
		return false
	d["pesos"] = int(d["pesos"]) - costo_ins
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - agua_req
	puesto["activo"] = true
	puesto["inicio"] = int(d["ultimo"])
	puesto["fin"] = int(d["ultimo"]) + int(def["segundos"])
	puesto["salida"] = int(def["salida"])
	_sincronizar_hacia_espejos()
	return true


func despachar_puesto_regional(region_id: String, t: int) -> bool:
	avanzar(t)
	if not SistemaRegiones.PUESTOS_REGIONALES.has(region_id):
		return false
	var def: Dictionary = SistemaRegiones.PUESTOS_REGIONALES[region_id]
	var puesto: Dictionary = d["regiones"]["puestos"][region_id]
	var stock: int = int(puesto["stock"])
	if stock <= 0:
		return false
	var bruto: int = stock * int(def["precio_u"])
	var flete: int = int(def["flete"])
	var neto: int = maxi(0, bruto - flete)
	puesto["stock"] = 0
	d["pesos"] = int(d["pesos"]) + neto
	_sincronizar_hacia_espejos()
	return true


# --- Eventos del Valle y Clima (events.json · v1.1.0) ---

func cambiar_clima() -> String:
	_sincronizar_desde_espejos()
	var ev: Dictionary = d["eventos"]
	ev["clima"] = SistemaEventos.siguiente_clima(str(ev["clima"]))
	_sincronizar_hacia_espejos()
	return str(ev["clima"])


func iniciar_fiesta_acequia(t: int) -> bool:
	avanzar(t)
	var ev: Dictionary = d["eventos"]
	if bool(ev["acequia_activa"]):
		return false
	var def_ev: Dictionary = catalogo.obtener("events", "acequia")
	var dur: int = int(def_ev.get("seconds", 604800))
	ev["acequia_activa"] = true
	ev["acequia_inicio"] = int(d["ultimo"])
	ev["acequia_fin"] = int(d["ultimo"]) + dur
	ev["acequia_puntos"] = 0
	ev["acequia_hitos"] = {}
	_sincronizar_hacia_espejos()
	return true


func entregar_hito_acequia(hito_id: String, t: int) -> bool:
	avanzar(t)
	var ev: Dictionary = d["eventos"]
	if not bool(ev["acequia_activa"]) or not SistemaEventos.HITOS_ACEQUIA.has(hito_id):
		return false
	var hitos: Dictionary = ev["acequia_hitos"]
	if bool(hitos.get(hito_id, false)):
		return false
	var def_h: Dictionary = SistemaEventos.HITOS_ACEQUIA[hito_id]
	var prod: String = str(def_h["producto"])
	var cant: int = int(def_h["cantidad"])
	if _cantidad_libre_interna(prod) < cant:
		return false
	d["inv"][prod] = int(d["inv"][prod]) - cant
	d["pesos"] = int(d["pesos"]) + int(def_h["premio"])
	hitos[hito_id] = true
	ev["acequia_puntos"] = int(ev["acequia_puntos"]) + int(def_h["puntos"])
	_sincronizar_hacia_espejos()
	return true


func iniciar_copa_nacional(t: int) -> bool:
	avanzar(t)
	var ev: Dictionary = d["eventos"]
	if bool(ev["copa_activa"]):
		return false
	var def_ev: Dictionary = catalogo.obtener("events", "copa")
	var dur: int = int(def_ev.get("seconds", 86400))
	ev["copa_activa"] = true
	ev["copa_inicio"] = int(d["ultimo"])
	ev["copa_fin"] = int(d["ultimo"]) + dur
	ev["copa_puntos"] = 0
	_sincronizar_hacia_espejos()
	return true


func aportar_copa_nacional(producto_id: String, t: int) -> bool:
	avanzar(t)
	var ev: Dictionary = d["eventos"]
	if not bool(ev["copa_activa"]):
		return false
	var puntos_map := {"harina": 10, "huevo": 5, "pan": 12, "aceite": 25, "leche": 15}
	if not puntos_map.has(producto_id) or _cantidad_libre_interna(producto_id) < 1:
		return false
	d["inv"][producto_id] = int(d["inv"][producto_id]) - 1
	ev["copa_puntos"] = int(ev["copa_puntos"]) + int(puntos_map[producto_id])
	_sincronizar_hacia_espejos()
	return true


# --- Construcción y edificios (EA-012 / EA-017) ---

func tiene_edificio(edificio_id: String) -> bool:
	_sincronizar_desde_espejos()
	for ed in d["edificios_extra"]:
		if str(ed.get("id", "")) == edificio_id:
			return true
	return false


func obtener_edificio_extra(edificio_id: String) -> Dictionary:
	_sincronizar_desde_espejos()
	for ed in d["edificios_extra"]:
		if str(ed.get("id", "")) == edificio_id:
			return ed
	return {}


func validar_construccion(edificio_id: String, cx: int, cy: int, rotacion: int = 0, es_movimiento: bool = false) -> Dictionary:
	_sincronizar_desde_espejos()
	var def_ed: Dictionary = catalogo.obtener("buildings", edificio_id)
	if edificio_id == "dulceria":
		def_ed = {"id": "dulceria", "name": "Dulcería del Valle", "width": SistemaRelatos.DULCERIA_ANCHO, "height": SistemaRelatos.DULCERIA_ALTO, "cost": SistemaRelatos.costo_estacion_expansion("dulceria")}
	elif edificio_id == "bodega":
		def_ed = {"id": "bodega", "name": "Bodega y Secadero Regional", "width": SistemaRelatos.BODEGA_ANCHO, "height": SistemaRelatos.BODEGA_ALTO, "cost": SistemaRelatos.costo_estacion_expansion("bodega")}
	elif SistemaRelatos.es_decoracion(edificio_id):
		var dec_def: Dictionary = SistemaRelatos.catalogo_decoraciones()[edificio_id]
		def_ed = {"id": edificio_id, "name": str(dec_def["nombre"]), "width": 1, "height": 1, "cost": int(dec_def["costo"])}
	if def_ed.is_empty() or def_ed.get("width", null) == null or def_ed.get("height", null) == null:
		return {"ok": false, "motivo": "Edificio no habilitado", "celdas": [], "celdas_bloqueadas": [], "costo": 0, "saldo_restante": disponible()}

	var costo: int = 0 if es_movimiento else int(def_ed.get("cost", 0))
	var w: int = int(def_ed["width"])
	var h: int = int(def_ed["height"])
	if (rotacion % 2) != 0:
		var tmp := w
		w = h
		h = tmp

	var celdas: Array[Vector2i] = []
	var bloqueadas: Array[Vector2i] = []
	var motivo: String = ""

	if not es_movimiento and SistemaRelatos.es_decoracion(edificio_id):
		if (d["relatos"].get("decoraciones", []) as Array).size() >= SistemaRelatos.MAX_DECORACIONES:
			motivo = "Alcanzaste el máximo de %d adornos en la chacra." % SistemaRelatos.MAX_DECORACIONES
	elif not es_movimiento and edificio_id == "horno" and bool(d["pedido"]):
		motivo = "Cumplí primero el pedido de harina del club."
	elif not es_movimiento and tiene_edificio(edificio_id):
		motivo = "Ya construiste este edificio."

	for dy in range(h):
		for dx in range(w):
			var c := Vector2i(cx + dx, cy + dy)
			celdas.append(c)
			var causa := _causa_bloqueo_celda_construccion(c, edificio_id if es_movimiento else "")
			if not causa.is_empty():
				bloqueadas.append(c)
				if motivo.is_empty():
					motivo = causa

	var saldo_disp: int = disponible()
	if motivo.is_empty() and saldo_disp < costo:
		motivo = "Saldo insuficiente (necesitás $R %d)." % costo

	return {
		"ok": motivo.is_empty() and bloqueadas.is_empty(),
		"motivo": motivo,
		"celdas": celdas,
		"celdas_bloqueadas": bloqueadas,
		"ancho": w,
		"alto": h,
		"costo": costo,
		"saldo_restante": saldo_disp - costo,
	}


func _causa_bloqueo_celda_construccion(c: Vector2i, ignorar_edificio_id: String) -> String:
	if c.x < 0 or c.x >= ANCHO_MAPA or c.y < 0 or c.y >= ALTO_MAPA:
		return "Fuera de los límites de la chacra."
	if c.x == ACEQUIA_COLUMNA:
		return "Invade la acequia o el puente."
	if c == Vector2i(2, 7):
		return "Superposición con el cartel de entrada."
	if c == Vector2i(2, 2):
		return "Espacio reservado para la galería y visitas del vecindario."
	if c == Vector2i(3, 2):
		return "Espacio de descanso de Pampa."
	if c == Vector2i(4, 2):
		return "Superposición con el leñero del patio."
	if c == Vector2i(5, 2):
		return "Espacio reservado frente al galpón (Tractor Surco 65)."
	if c == Vector2i(5, 3):
		return "Superposición con los fardos de heno del patio."
	var trabs_eq: Dictionary = d.get("equipo", {}).get("trabajadores", {})
	var puestos_eq: Dictionary = {"malena": Vector2i(4, 7), "ramiro": Vector2i(6, 3), "nadia": Vector2i(3, 3)}
	for tid_eq in puestos_eq.keys():
		var tv_eq: Dictionary = trabs_eq.get(tid_eq, {})
		if (int(tv_eq.get("servicios_totales", 0)) > 0 or int(tv_eq.get("descanso_fin", 0)) > 0) and c == puestos_eq[tid_eq]:
			return "Puesto de trabajo de %s." % str(tid_eq).capitalize()
	if bool(d.get("agro", {}).get("compostera", false)) and c == Vector2i(1, 4):
		return "Superposición con la compostera."
	if bool(d.get("agro", {}).get("colmenar", false)) and c == Vector2i(6, 7):
		return "Superposición con el colmenar."
	for p in d["parcelas"]:
		if c.x == int(p["celda_x"]) and c.y == int(p["celda_y"]):
			return "Superposición con una parcela."
	for ed in EDIFICIOS_INICIALES:
		if c.x >= int(ed["x"]) and c.x < int(ed["x"]) + int(ed["ancho"]) and c.y >= int(ed["y"]) and c.y < int(ed["y"]) + int(ed["alto"]):
			return "Superposición con %s." % str(ed["id"])
	for ed in d["edificios_extra"]:
		if str(ed["id"]) == ignorar_edificio_id:
			continue
		if c.x >= int(ed["x"]) and c.x < int(ed["x"]) + int(ed["ancho"]) and c.y >= int(ed["y"]) and c.y < int(ed["y"]) + int(ed["alto"]):
			return "Superposición con %s." % str(ed["id"])
	for dec in d.get("relatos", {}).get("decoraciones", []):
		if c.x == int((dec as Dictionary).get("x", -1)) and c.y == int((dec as Dictionary).get("y", -1)):
			return "Superposición con una decoración."
	return ""


func construir_edificio(edificio_id: String, cx: int, cy: int, rotacion: int, t: int) -> bool:
	avanzar(t)
	var val: Dictionary = validar_construccion(edificio_id, cx, cy, rotacion, false)
	if not bool(val["ok"]):
		return false
	d["pesos"] = int(d["pesos"]) - int(val["costo"])
	if SistemaRelatos.es_decoracion(edificio_id):
		d["relatos"]["decoraciones"].append({"id": edificio_id, "x": cx, "y": cy})
	else:
		d["edificios_extra"].append({
			"id": edificio_id,
			"x": cx,
			"y": cy,
			"ancho": int(val["ancho"]),
			"alto": int(val["alto"]),
			"rotacion": posmod(rotacion, 4),
		})
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return true


func obtener_decoracion_en(cx: int, cy: int) -> Dictionary:
	_sincronizar_desde_espejos()
	for dec in d.get("relatos", {}).get("decoraciones", []):
		if int((dec as Dictionary).get("x", -1)) == cx and int((dec as Dictionary).get("y", -1)) == cy:
			return dec
	return {}


func retirar_decoracion(cx: int, cy: int, t: int) -> Dictionary:
	avanzar(t)
	var lista: Array = d["relatos"]["decoraciones"]
	for i in range(lista.size()):
		var dec: Dictionary = lista[i]
		if int(dec.get("x", -1)) == cx and int(dec.get("y", -1)) == cy:
			var did: String = str(dec.get("id", ""))
			var def_d: Dictionary = SistemaRelatos.DECORACIONES_CATALOGO.get(did, {})
			var reembolso: int = int(def_d.get("costo", 0))
			lista.remove_at(i)
			d["pesos"] = int(d["pesos"]) + reembolso
			d["seq"] = int(d["seq"]) + 1
			_sincronizar_hacia_espejos()
			return {"ok": true, "id": did, "nombre": str(def_d.get("nombre", did)), "reembolso": reembolso}
	return {"ok": false, "motivo": "No hay decoración en esa celda."}


func entregar_feria_artesanal(pedido_id: String, t: int) -> Dictionary:
	avanzar(t)
	var ped: Dictionary = SistemaRelatos.obtener_pedido_feria(pedido_id)
	if ped.is_empty():
		return {"ok": false, "motivo": "Puesto de feria desconocido."}
	var inputs: Dictionary = ped["inputs"]
	for prod in inputs:
		var req: int = int(inputs[prod])
		if _cantidad_libre_interna(str(prod)) < req:
			var nom_p: String = str(SistemaRelatos.NOMBRES_PRODUCTOS_ARTESANALES.get(str(prod), str(prod)))
			return {"ok": false, "motivo": "Faltan %d %s libres en el galpón." % [req, nom_p]}
	for prod in inputs:
		d["inv"][str(prod)] = int(d["inv"][str(prod)]) - int(inputs[prod])
	var premio: int = int(ped["premio"])
	d["pesos"] = int(d["pesos"]) + premio
	_registrar_ingreso(premio, true)
	d["relatos"]["feria_entregas"] = int(d["relatos"].get("feria_entregas", 0)) + 1
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return {"ok": true, "titulo": str(ped["titulo"]), "premio": premio, "total_feria": int(d["relatos"]["feria_entregas"])}


func _registrar_ingreso(monto: int, contar_venta: bool = true) -> void:
	if monto <= 0:
		return
	var st: Dictionary = d["relatos"]["estadisticas"]
	st["ingresos_totales"] = int(st.get("ingresos_totales", 0)) + monto
	if contar_venta:
		st["ventas_totales"] = int(st.get("ventas_totales", 0)) + 1


func acariciar_pampa() -> Dictionary:
	_sincronizar_desde_espejos()
	var st: Dictionary = d["relatos"]["estadisticas"]
	var n: int = int(st.get("caricias_pampa", 0)) + 1
	st["caricias_pampa"] = n
	var frases: Array[String] = [
		"¡Guau! Pampa mueve la cola feliz junto a la galería ♥",
		"Pampa se sienta orgulloso cuidando las acequias ♥",
		"¡Guau! Pampa te saluda agitando su pañuelo celeste ♥",
		"Pampa disfruta el sol del Alto Valle a tu lado ♥",
	]
	return {"ok": true, "caricias": n, "frase": frases[(n - 1) % frases.size()]}


func mover_edificio(edificio_id: String, nuevo_x: int, nuevo_y: int, rotacion: int, t: int) -> bool:
	avanzar(t)
	if not tiene_edificio(edificio_id):
		return false
	if edificio_id == "gallinero" and bool(d["gallinero_orden"]["activo"]):
		return false
	if edificio_id == "horno" and bool(d["horno_orden"]["activo"]):
		return false
	if edificio_id == "dulceria" and bool(d["relatos"]["dulceria_orden"].get("activo", false)):
		return false
	if edificio_id == "bodega" and bool(d["relatos"]["bodega_orden"].get("activo", false)):
		return false
	var val: Dictionary = validar_construccion(edificio_id, nuevo_x, nuevo_y, rotacion, true)
	if not bool(val["ok"]):
		return false
	for ed in d["edificios_extra"]:
		if str(ed["id"]) == edificio_id:
			ed["x"] = nuevo_x
			ed["y"] = nuevo_y
			ed["ancho"] = int(val["ancho"])
			ed["alto"] = int(val["alto"])
			ed["rotacion"] = posmod(rotacion, 4)
			break
	_sincronizar_hacia_espejos()
	return true


# --- Gallinero y postura de huevos (EA-013) ---

func iniciar_postura(t: int) -> bool:
	avanzar(t)
	if not tiene_edificio("gallinero"):
		return false
	if bool(d["gallinero_orden"]["activo"]):
		return false
	if _cantidad_libre_interna("trigo") < huevos_trigo_req:
		return false
	if int(d["agua"]) < huevos_agua_req:
		return false
	if _espacio_interno() - huevos_trigo_req + huevos_salida > capacidad_actual():
		return false

	d["inv"]["trigo"] = int(d["inv"]["trigo"]) - huevos_trigo_req
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - huevos_agua_req
	d["gallinero_orden"] = {
		"activo": true,
		"inicio": int(d["ultimo"]),
		"fin": int(d["ultimo"]) + huevos_seg,
		"salida": huevos_salida,
		"grupo": 3,
	}
	_sincronizar_hacia_espejos()
	return true


# --- Delegación en Luz (EA-014) ---

func delegar_luz(parcela_idx: int, t: int) -> bool:
	avanzar(t)
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return false
	if bool(d["pedido"]) or bool(d["luz"]) or disponible() < jornal_luz:
		return false
	if not SistemaEquipo.puede_trabajar(d["equipo"], "luz", int(d["ultimo"])):
		return false
	var p: Dictionary = d["parcelas"][parcela_idx]
	if p["estado"] != "activa" or str(p["cultivo"]) != "trigo":
		return false
	d["luz"] = true
	d["luz_parcela"] = parcela_idx
	d["luz_estado"] = "vigilando"
	d["luz_trigo_res"] = 0
	_sincronizar_hacia_espejos()
	return true


func cancelar_luz(t: int) -> bool:
	avanzar(t)
	if not bool(d["luz"]):
		return false
	d["luz"] = false
	d["luz_parcela"] = -1
	d["luz_estado"] = "libre"
	d["luz_trigo_res"] = 0
	_sincronizar_hacia_espejos()
	return true


# --- Agricultura, riego, inventario, molino y pedidos (EA-006 a EA-011) ---

func cultivo_de_receta(receta_id: String) -> String:
	var rec: Dictionary = catalogo.obtener("recipes", receta_id)
	if rec.is_empty():
		return ""
	var outs: Dictionary = rec.get("outputs", {})
	for k in outs:
		return str(k)
	return ""


func tiene_bono_rotacion(parcela_idx: int, cultivo_id: String) -> bool:
	_sincronizar_desde_espejos()
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return false
	var previa: String = str(d["parcelas"][parcela_idx]["familia_previa"])
	var nueva: String = str(catalogo.obtener("crops", cultivo_id).get("family", ""))
	return (previa == "cereal" and nueva == "legumbre") or (previa == "legumbre" and nueva == "cereal")


func prever_siembra(parcela_idx: int, receta_id: String) -> Dictionary:
	_sincronizar_desde_espejos()
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return {"ok": false, "motivo": "Parcela inexistente"}
	if not RECETAS_PARCELA.has(receta_id):
		return {"ok": false, "motivo": "Receta de parcela inválida"}

	var p: Dictionary = d["parcelas"][parcela_idx]
	var rec: Dictionary = catalogo.obtener("recipes", receta_id)
	var cultivo_id: String = cultivo_de_receta(receta_id)
	var crop: Dictionary = catalogo.obtener("crops", cultivo_id)
	var sem_prod: String = str(crop["seed"])
	var sem_req: int = int(rec["inputs"][sem_prod])
	var sem_costo: int = int(crop["seed_cost"])
	var agua_base: int = int(rec["water"])
	var tiene_goteo: bool = bool(d["mejoras"]["goteo_parcelas"].get(str(p["id"]), false))
	var salida_base: int = int(rec["outputs"][cultivo_id])
	var bono: bool = tiene_bono_rotacion(parcela_idx, cultivo_id)
	var clima_act: String = str(d["eventos"].get("clima", "despejado"))
	var mods: Dictionary = SistemaAgro.evaluacion_modificadores(d["agro"], str(p["id"]), cultivo_id, tiene_goteo, bono, clima_act)
	var agua_req: int = maxi(1, agua_base - int(mods["ahorro_agua"]))
	var salida_total: int = salida_base + int(mods["bono_salida"])
	var es_tutorial: bool = (receta_id == "trigo" and bool(d["tutorial"]))
	var duracion: int = seg_primer_trigo if es_tutorial else int(rec["seconds"])
	var sem_libre: int = _cantidad_libre_interna(sem_prod)
	var sem_comprar: int = maxi(0, sem_req - sem_libre)
	var costo_compra: int = sem_comprar * sem_costo
	var es_recuperacion: bool = false

	if receta_id == "trigo" and sem_comprar > 0 and disponible() < costo_compra and _elegible_recuperacion():
		es_recuperacion = true
		sem_comprar = 0
		costo_compra = 0

	var precio_venta: int = int(catalogo.obtener("products", cultivo_id).get("price", 0))
	var valor_venta: int = salida_total * precio_venta

	return {
		"ok": p["estado"] == "libre",
		"parcela_idx": parcela_idx,
		"receta": receta_id,
		"cultivo": cultivo_id,
		"semilla_prod": sem_prod,
		"semillas_req": sem_req,
		"semillas_libres": sem_libre,
		"semillas_a_comprar": sem_comprar,
		"costo_compra": costo_compra,
		"es_recuperacion": es_recuperacion,
		"agua_req": agua_req,
		"con_goteo": tiene_goteo,
		"duracion": duracion,
		"es_tutorial": es_tutorial,
		"bono_rotacion": bono and not bool(mods["aviso_salud"]),
		"suelo": str(mods["suelo"]),
		"aviso_salud": bool(mods["aviso_salud"]),
		"bono_polinizacion": bool(mods["bono_polinizacion"]),
		"usa_seleccionada": bool(mods["usa_seleccionada"]),
		"ahorro_lluvia": bool(mods["ahorro_lluvia"]),
		"ahorro_compost": bool(mods["ahorro_compost"]),
		"tope_bono_alcanzado": bool(mods["tope_bono_alcanzado"]),
		"tope_agua_alcanzado": bool(mods["tope_agua_alcanzado"]),
		"salida": salida_total,
		"valor_venta": valor_venta,
		"margen_bruto": valor_venta - sem_req * sem_costo,
	}


func _elegible_recuperacion() -> bool:
	if disponible() >= costo_semilla_trigo:
		return false
	for prod in PRODUCTOS_INVENTARIO:
		if int(d["inv"].get(prod, 0)) > 0:
			return false
	for p in d["parcelas"]:
		if p["estado"] != "libre":
			return false
	if int(d["molino_orden"]["fin"]) > 0 or bool(d["gallinero_orden"]["activo"]) or bool(d["horno_orden"]["activo"]) or bool(d["relatos"]["dulceria_orden"]["activo"]) or bool(d["relatos"]["bodega_orden"]["activo"]):
		return false
	return true


func proxima_hora_agua_para(agua_necesaria: int, parcela_idx_existente: int = -1) -> int:
	_sincronizar_desde_espejos()
	var agua_sim: int = int(d["agua"])
	var rec_sim: int = int(d["recarga"])
	var t_sim: int = int(d["ultimo"])
	var max_agua: int = agua_max_actual()

	var cola: Array[int] = []
	for i in range(d["parcelas"].size()):
		if d["parcelas"][i]["estado"] == "esperando_agua":
			cola.append(i)
	cola.sort_custom(func(a: int, b: int) -> bool:
		var pa: Dictionary = d["parcelas"][a]
		var pb: Dictionary = d["parcelas"][b]
		if int(pa["confirmada_en"]) != int(pb["confirmada_en"]):
			return int(pa["confirmada_en"]) < int(pb["confirmada_en"])
		if int(pa["orden_seq"]) != int(pb["orden_seq"]):
			return int(pa["orden_seq"]) < int(pb["orden_seq"])
		return str(pa["id"]) < str(pb["id"])
	)

	for idx in cola:
		var req: int = int(d["parcelas"][idx]["agua_req"])
		if agua_sim < req:
			var faltan: int = req - agua_sim
			if rec_sim <= 0:
				rec_sim = t_sim + seg_recarga
			t_sim = rec_sim + (faltan - 1) * seg_recarga
			agua_sim = req
			rec_sim = t_sim + seg_recarga
		if idx == parcela_idx_existente:
			return t_sim
		if agua_sim == max_agua:
			rec_sim = t_sim + seg_recarga
		agua_sim -= req

	if parcela_idx_existente >= 0:
		return t_sim

	if agua_sim >= agua_necesaria:
		return t_sim
	var faltan_final: int = agua_necesaria - agua_sim
	if rec_sim <= 0:
		rec_sim = t_sim + seg_recarga
	return rec_sim + (faltan_final - 1) * seg_recarga


func comprar_semilla(cultivo_id: String, cantidad: int, t: int) -> bool:
	avanzar(t)
	if cantidad <= 0 or not CULTIVOS_ACTIVOS.has(cultivo_id):
		return false
	var crop: Dictionary = catalogo.obtener("crops", cultivo_id)
	var costo: int = int(crop["seed_cost"]) * cantidad
	if disponible() < costo:
		return false
	if _espacio_interno() + cantidad > capacidad_actual():
		return false
	var sem_prod: String = str(crop["seed"])
	d["pesos"] = int(d["pesos"]) - costo
	d["inv"][sem_prod] = int(d["inv"][sem_prod]) + cantidad
	_sincronizar_hacia_espejos()
	return true


func sembrar_parcela(parcela_idx: int, receta_id: String, t: int, permitir_espera_agua: bool = false) -> bool:
	avanzar(t)
	var prev: Dictionary = prever_siembra(parcela_idx, receta_id)
	if not bool(prev.get("ok", false)):
		return false

	var sem_prod: String = str(prev["semilla_prod"])
	var sem_req: int = int(prev["semillas_req"])
	var sem_libres: int = int(prev["semillas_libres"])
	var sem_a_comprar: int = int(prev["semillas_a_comprar"])
	var costo_compra: int = int(prev["costo_compra"])
	var es_recup: bool = bool(prev["es_recuperacion"])
	var agua_req: int = int(prev["agua_req"])
	var salida_total: int = int(prev["salida"])
	var duracion: int = int(prev["duracion"])

	if not es_recup and sem_a_comprar > 0 and disponible() < costo_compra:
		return false

	var hay_cola_agua: bool = _indice_prioridad_agua() >= 0
	var puede_arrancar_ya: bool = (not hay_cola_agua) and (int(d["agua"]) >= agua_req)
	if not puede_arrancar_ya and not permitir_espera_agua:
		return false
	if es_recup and not puede_arrancar_ya:
		return false

	var delta_espacio: int
	if puede_arrancar_ya:
		var sem_propias_usadas: int = 0 if es_recup else mini(sem_libres, sem_req)
		delta_espacio = salida_total - sem_propias_usadas
	else:
		delta_espacio = sem_a_comprar + maxi(0, salida_total - sem_req)

	if _espacio_interno() + delta_espacio > capacidad_actual():
		return false

	if not es_recup and sem_a_comprar > 0:
		d["pesos"] = int(d["pesos"]) - costo_compra
		d["inv"][sem_prod] = int(d["inv"][sem_prod]) + sem_a_comprar

	d["seq"] = int(d["seq"]) + 1
	var p: Dictionary = d["parcelas"][parcela_idx]
	p["receta"] = receta_id
	p["cultivo"] = str(prev["cultivo"])
	p["semilla_prod"] = sem_prod
	p["agua_req"] = agua_req
	p["salida"] = salida_total
	p["confirmada_en"] = int(d["ultimo"])
	p["orden_seq"] = int(d["seq"])
	var id_p_sem: String = str(p["id"])
	var uso_comp: bool = bool(d["agro"]["compost_parcelas"].get(id_p_sem, false))
	p["uso_compost"] = uso_comp
	if uso_comp:
		d["agro"]["compost_parcelas"].erase(id_p_sem)
	var uso_sel: bool = bool(prev.get("usa_seleccionada", false)) and int(d["agro"]["semillas_seleccionadas"]) > 0
	p["uso_seleccionada"] = uso_sel
	if uso_sel:
		d["agro"]["semillas_seleccionadas"] = int(d["agro"]["semillas_seleccionadas"]) - 1
		d["agro"]["usar_seleccionada_proxima"] = false

	if puede_arrancar_ya:
		if not es_recup:
			d["inv"][sem_prod] = int(d["inv"][sem_prod]) - sem_req
		if int(d["agua"]) == agua_max_actual():
			d["recarga"] = int(d["ultimo"]) + seg_recarga
		d["agua"] = int(d["agua"]) - agua_req
		if receta_id == "trigo" and bool(d["tutorial"]):
			duracion = seg_primer_trigo
			d["tutorial"] = false
		p["semillas_res"] = 0
		p["duracion"] = duracion
		p["estado"] = "activa"
		p["inicio"] = int(d["ultimo"])
		p["fin"] = int(d["ultimo"]) + duracion
	else:
		p["semillas_res"] = sem_req
		p["duracion"] = int(catalogo.obtener("recipes", receta_id)["seconds"])
		p["estado"] = "esperando_agua"
		p["inicio"] = 0
		p["fin"] = 0

	_sincronizar_hacia_espejos()
	return true


func cancelar_espera_parcela(parcela_idx: int, t: int) -> bool:
	avanzar(t)
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return false
	var p: Dictionary = d["parcelas"][parcela_idx]
	if p["estado"] != "esperando_agua":
		return false
	var id_p: String = str(p["id"])
	if bool(p.get("uso_compost", false)):
		d["agro"]["compost_parcelas"][id_p] = true
	if bool(p.get("uso_seleccionada", false)):
		d["agro"]["semillas_seleccionadas"] = int(d["agro"]["semillas_seleccionadas"]) + 1
	var cx: int = int(p["celda_x"])
	var cy: int = int(p["celda_y"])
	var previa: String = str(p["familia_previa"])
	var limpia := _crear_parcela(id_p, cx, cy)
	limpia["familia_previa"] = previa
	d["parcelas"][parcela_idx] = limpia
	_procesar_inicios_pendientes(int(d["ultimo"]))
	_sincronizar_hacia_espejos()
	return true


func moler_receta(receta_id: String, t: int) -> bool:
	avanzar(t)
	if not RECETAS_MOLINO.has(receta_id):
		return false
	if int(d["molino_orden"]["fin"]) > 0:
		return false
	if bool(d["luz"]) and str(d["luz_estado"]) == "esperando_molino":
		return false

	var rec: Dictionary = catalogo.obtener("recipes", receta_id)
	var inputs: Dictionary = rec["inputs"]
	var outputs: Dictionary = rec["outputs"]
	var total_in: int = 0
	var total_out: int = 0
	var prod_out: String = ""

	for prod in inputs:
		var req: int = int(inputs[prod])
		if _cantidad_libre_interna(str(prod)) < req:
			return false
		total_in += req
	for prod in outputs:
		prod_out = str(prod)
		total_out += int(outputs[prod])

	if _espacio_interno() - total_in + total_out > capacidad_actual():
		return false

	for prod in inputs:
		d["inv"][str(prod)] = int(d["inv"][str(prod)]) - int(inputs[prod])

	var dur: int = int(rec["seconds"])
	d["molino_orden"] = {
		"receta": receta_id,
		"producto": prod_out,
		"inicio": int(d["ultimo"]),
		"fin": int(d["ultimo"]) + dur,
		"salida": total_out,
	}
	_sincronizar_hacia_espejos()
	return true


func precio_venta_producto(producto_id: String) -> int:
	var p_art: int = SistemaRelatos.precio_artesanal(producto_id)
	if p_art > 0:
		return p_art
	var prod: Dictionary = catalogo.obtener("products", producto_id)
	if prod.is_empty() or prod.get("price", null) == null:
		return 0
	return int(prod["price"])


func vender_producto(producto_id: String, cantidad: int, t: int) -> bool:
	avanzar(t)
	if cantidad <= 0:
		return false
	var precio: int = precio_venta_producto(producto_id)
	if precio <= 0:
		return false
	if _cantidad_libre_interna(producto_id) < cantidad:
		return false
	d["inv"][producto_id] = int(d["inv"][producto_id]) - cantidad
	var ingreso_v: int = precio * cantidad
	d["pesos"] = int(d["pesos"]) + ingreso_v
	_registrar_ingreso(ingreso_v, true)
	_sincronizar_hacia_espejos()
	return true


func valor_venta_total_libre() -> int:
	_sincronizar_desde_espejos()
	var total: int = 0
	for prod_id in PRODUCTOS_INVENTARIO:
		var precio: int = precio_venta_producto(prod_id)
		if precio <= 0:
			continue
		total += _cantidad_libre_interna(prod_id) * precio
	return total


func entregar_pedido(mission_id: String, t: int) -> bool:
	avanzar(t)
	var mis: Dictionary = catalogo.obtener("missions", mission_id)
	if mis.is_empty():
		return false
	if bool(mis.get("once", true)) and bool(d["entregas"].get(mission_id, false)):
		return false
	var inputs: Dictionary = mis["inputs"]
	for prod in inputs:
		if _cantidad_libre_interna(str(prod)) < int(inputs[prod]):
			return false

	for prod in inputs:
		d["inv"][str(prod)] = int(d["inv"][str(prod)]) - int(inputs[prod])
	var premio_m: int = int(mis["reward"])
	d["pesos"] = int(d["pesos"]) + premio_m
	_registrar_ingreso(premio_m, true)
	if bool(mis.get("once", true)):
		d["entregas"][mission_id] = true
	if mission_id == "club_huevos":
		d["equipo"]["foto_club_tablon"] = true
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return true


func puede_iniciar_receta_generica(receta_id: String) -> bool:
	_sincronizar_desde_espejos()
	var rec: Dictionary = catalogo.obtener("recipes", receta_id)
	if rec.is_empty():
		return false
	var total_in: int = 0
	var total_out: int = 0
	for prod in rec["inputs"]:
		var req: int = int(rec["inputs"][prod])
		if _cantidad_libre_interna(str(prod)) < req:
			return false
		total_in += req
	for prod in rec["outputs"]:
		total_out += int(rec["outputs"][prod])
	return _espacio_interno() - total_in + total_out <= capacidad_actual()


func actuar(id: String, t: int) -> bool:
	avanzar(t)
	match id:
		"sembrar":
			return sembrar_parcela(0, "trigo", t, false)
		"moler":
			return moler_receta("harina", t)
		"moler_aceite":
			return moler_receta("aceite", t)
		"hornear":
			return iniciar_horno(t)
		"postura":
			return iniciar_postura(t)
		"luz":
			return delegar_luz(0, t)
		"cancelar":
			return cancelar_luz(t)
		"entregar":
			return entregar_pedido("club_pan", t)
		"entregar_huevos":
			return entregar_pedido("club_huevos", t)
		"vender":
			var vendido: bool = false
			var total_venta: int = 0
			for prod_id in PRODUCTOS_INVENTARIO:
				var precio_v: int = precio_venta_producto(prod_id)
				if precio_v <= 0:
					continue
				var cant: int = _cantidad_libre_interna(prod_id)
				if cant > 0:
					d["inv"][prod_id] = int(d["inv"][prod_id]) - cant
					var sub_v: int = cant * precio_v
					d["pesos"] = int(d["pesos"]) + sub_v
					total_venta += sub_v
					vendido = true
			if vendido:
				_registrar_ingreso(total_venta, true)
				_sincronizar_hacia_espejos()
			return vendido
		_:
			return false


# --- Cartel editable de la chacra y Libreta de Fauna Silvestre (GDD §18 · v1.9.0) ---

func renombrar_chacra(nuevo_nombre: String) -> String:
	_sincronizar_desde_espejos()
	var limpio: String = SistemaFauna.normalizar_nombre_chacra(nuevo_nombre)
	d["nombre_chacra"] = limpio
	return limpio


func registrar_avistamiento(especie_id: String) -> Dictionary:
	_sincronizar_desde_espejos()
	var esp: Dictionary = SistemaFauna.obtener_especie(especie_id)
	if esp.is_empty():
		return {"ok": false, "nuevo": false, "especie": {}}
	var ya: bool = bool(d["libreta_fauna"].get(especie_id, false))
	d["libreta_fauna"][especie_id] = true
	return {"ok": true, "nuevo": not ya, "especie": esp}


# --- Tanda B · Equipo de la chacra (GDD §14) ---

func reservar_pan_descanso(trab_id: String, t: int) -> bool:
	avanzar(t)
	var trabs: Dictionary = d["equipo"]["trabajadores"]
	if not trabs.has(trab_id):
		return false
	if _cantidad_libre_interna("pan") < 1 or bool(trabs[trab_id]["pan_reservado"]):
		return false
	trabs[trab_id]["pan_reservado"] = true
	_sincronizar_hacia_espejos()
	return true


func encargar_malena(parcela_idx: int, t: int) -> Dictionary:
	# Malena (horticultora, $R 3): enlaza parcela libre con la siembra rotada de otra familia.
	avanzar(t)
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return {"ok": false, "motivo": "Parcela inexistente."}
	if not SistemaEquipo.puede_trabajar(d["equipo"], "malena", int(d["ultimo"])):
		return {"ok": false, "motivo": "Malena está descansando."}
	var jornal: int = 3
	var p: Dictionary = d["parcelas"][parcela_idx]
	if str(p["estado"]) != "libre":
		return {"ok": false, "motivo": "La parcela debe estar libre para el encargo de Malena."}
	var fam_prev: String = str(p["familia_previa"])
	var receta_rot: String = "arveja" if fam_prev == "cereal" else "trigo"
	var prev: Dictionary = prever_siembra(parcela_idx, receta_rot)
	var costo_total: int = jornal + int(prev["costo_compra"])
	if disponible() < costo_total:
		return {"ok": false, "motivo": "Necesitás $R %d ($R %d jornal + semilla)." % [costo_total, jornal]}
	if int(d["agua"]) < int(prev["agua_req"]):
		return {"ok": false, "motivo": "Falta agua (%d req.) para iniciar ahora." % int(prev["agua_req"])}
	d["pesos"] = int(d["pesos"]) - jornal
	var ok_s: bool = sembrar_parcela(parcela_idx, receta_rot, int(d["ultimo"]), false)
	if not ok_s:
		d["pesos"] = int(d["pesos"]) + jornal
		return {"ok": false, "motivo": "Sin espacio libre en el galpón para la cosecha."}
	var cumplio_pref: bool = (fam_prev == "cereal" or fam_prev == "legumbre")
	var pan_malena: int = _cantidad_libre_interna("pan") + (1 if bool(d["equipo"]["trabajadores"]["malena"].get("pan_reservado", false)) else 0)
	var res_eq: Dictionary = SistemaEquipo.consumir_servicio(d["equipo"], "malena", cumplio_pref, int(d["ultimo"]), pan_malena)
	if int(res_eq["pan_consumido"]) > 0:
		d["inv"]["pan"] = maxi(0, int(d["inv"]["pan"]) - int(res_eq["pan_consumido"]))
	_sincronizar_hacia_espejos()
	return {"ok": true, "receta": receta_rot, "jornal": jornal, "energia": int(res_eq["energia_restante"]), "motivo": ""}


func encargar_ramiro(t: int) -> Dictionary:
	# Ramiro (molinero, $R 5): encadena una molienda de harina con el horno disponible.
	avanzar(t)
	if not SistemaEquipo.puede_trabajar(d["equipo"], "ramiro", int(d["ultimo"])):
		return {"ok": false, "motivo": "Ramiro está descansando."}
	if not tiene_edificio("horno"):
		return {"ok": false, "motivo": "Construí primero el Horno ($R 90) para encadenar con Ramiro."}
	var jornal: int = 5
	if disponible() < jornal:
		return {"ok": false, "motivo": "Saldo insuficiente para el jornal de Ramiro ($R 5)."}
	if int(d["molino_orden"]["fin"]) > 0 or bool(d["horno_orden"]["activo"]):
		return {"ok": false, "motivo": "Molino y Horno deben estar libres."}
	if _cantidad_libre_interna("trigo") < trigo_para_harina:
		return {"ok": false, "motivo": "Necesitás 4 trigos libres."}
	if int(d["agua"]) < pan_agua_req:
		return {"ok": false, "motivo": "Necesitás 1 unidad de agua para el horno."}
	if _espacio_interno() - trigo_para_harina + pan_salida > capacidad_actual():
		return {"ok": false, "motivo": "Falta espacio en el galpón."}
	d["pesos"] = int(d["pesos"]) - jornal
	d["inv"]["trigo"] = int(d["inv"]["trigo"]) - trigo_para_harina
	if int(d["agua"]) == agua_max_actual():
		d["recarga"] = int(d["ultimo"]) + seg_recarga
	d["agua"] = int(d["agua"]) - pan_agua_req
	var t0: int = int(d["ultimo"])
	d["molino_orden"] = {
		"receta": "harina",
		"producto": "harina",
		"inicio": t0,
		"fin": t0 + seg_molino,
		"salida": 0,
	}
	# Encadena el horno automáticamente tras el molino (salida 3 panes al finalizar)
	d["horno_orden"] = {
		"activo": true,
		"inicio": t0 + seg_molino,
		"fin": t0 + seg_molino + pan_seg,
		"salida": pan_salida,
	}
	var pan_ramiro: int = _cantidad_libre_interna("pan") + (1 if bool(d["equipo"]["trabajadores"]["ramiro"].get("pan_reservado", false)) else 0)
	var res_eq: Dictionary = SistemaEquipo.consumir_servicio(d["equipo"], "ramiro", true, t0, pan_ramiro)
	if int(res_eq["pan_consumido"]) > 0:
		d["inv"]["pan"] = maxi(0, int(d["inv"]["pan"]) - int(res_eq["pan_consumido"]))
	_sincronizar_hacia_espejos()
	return {"ok": true, "jornal": jornal, "fin_pan": t0 + seg_molino + pan_seg, "energia": int(res_eq["energia_restante"]), "motivo": ""}


func encargar_nadia(t: int) -> Dictionary:
	# Nadia (transportista, $R 4): agrupa 4 harinas en un viaje corto consolidado ($R 48 bruto - $R 4 jornal = $R 44 neto vs $R 40 pueblo).
	avanzar(t)
	if not SistemaEquipo.puede_trabajar(d["equipo"], "nadia", int(d["ultimo"])):
		return {"ok": false, "motivo": "Nadia está descansando."}
	var jornal: int = 4
	if _cantidad_libre_interna("harina") < 4:
		return {"ok": false, "motivo": "Necesitás 4 harinas libres para consolidar el envío con Nadia."}
	if disponible() < jornal:
		return {"ok": false, "motivo": "Saldo insuficiente para reservar el jornal de Nadia ($R 4)."}
	d["inv"]["harina"] = int(d["inv"]["harina"]) - 4
	var bruto: int = 48
	var neto: int = bruto - jornal
	d["pesos"] = int(d["pesos"]) + neto
	var pan_nadia: int = _cantidad_libre_interna("pan") + (1 if bool(d["equipo"]["trabajadores"]["nadia"].get("pan_reservado", false)) else 0)
	var res_eq: Dictionary = SistemaEquipo.consumir_servicio(d["equipo"], "nadia", true, int(d["ultimo"]), pan_nadia)
	if int(res_eq["pan_consumido"]) > 0:
		d["inv"]["pan"] = maxi(0, int(d["inv"]["pan"]) - int(res_eq["pan_consumido"]))
	_sincronizar_hacia_espejos()
	return {"ok": true, "bruto": bruto, "jornal": jornal, "neto": neto, "energia": int(res_eq["energia_restante"]), "motivo": ""}


# --- Tanda C · Agricultura avanzada (GDD §15) ---

func habilitar_compostera(t: int) -> bool:
	avanzar(t)
	if bool(d["agro"]["compostera"]) or disponible() < SistemaAgro.COSTO_COMPOSTERA:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaAgro.COSTO_COMPOSTERA
	d["agro"]["compostera"] = true
	d["agro"]["compost"] = int(d["agro"]["compost"]) + 1
	_sincronizar_hacia_espejos()
	return true


func producir_compost(t: int) -> bool:
	avanzar(t)
	if not bool(d["agro"]["compostera"]):
		return false
	if _cantidad_libre_interna("trigo") < SistemaAgro.COSTO_COMPOST_TRIGO:
		return false
	d["inv"]["trigo"] = int(d["inv"]["trigo"]) - SistemaAgro.COSTO_COMPOST_TRIGO
	d["agro"]["compost"] = int(d["agro"]["compost"]) + 2
	_sincronizar_hacia_espejos()
	return true


func aplicar_compost_parcela(parcela_idx: int, t: int) -> bool:
	avanzar(t)
	if parcela_idx < 0 or parcela_idx >= d["parcelas"].size():
		return false
	if int(d["agro"]["compost"]) < 1:
		return false
	var id_p: String = str(d["parcelas"][parcela_idx]["id"])
	if bool(d["agro"]["compost_parcelas"].get(id_p, false)):
		return false
	d["agro"]["compost"] = int(d["agro"]["compost"]) - 1
	d["agro"]["compost_parcelas"][id_p] = true
	_sincronizar_hacia_espejos()
	return true


func habilitar_colmenar(t: int) -> bool:
	avanzar(t)
	if bool(d["agro"]["colmenar"]) or disponible() < SistemaAgro.COSTO_COLMENAR:
		return false
	d["pesos"] = int(d["pesos"]) - SistemaAgro.COSTO_COLMENAR
	d["agro"]["colmenar"] = true
	_sincronizar_hacia_espejos()
	return true


func seleccionar_semilla_vivero(cultivo_id: String, t: int) -> bool:
	# GDD §15: combinar 2 semillas de la misma especie en el vivero para obtener 1 semilla seleccionada (+1 unidad).
	avanzar(t)
	if not CULTIVOS_ACTIVOS.has(cultivo_id):
		return false
	var sem_prod: String = str(catalogo.obtener("crops", cultivo_id)["seed"])
	if _cantidad_libre_interna(sem_prod) < 2 or disponible() < SistemaAgro.COSTO_VIVERO_SELECCION:
		return false
	d["inv"][sem_prod] = int(d["inv"][sem_prod]) - 2
	d["pesos"] = int(d["pesos"]) - SistemaAgro.COSTO_VIVERO_SELECCION
	d["agro"]["semillas_seleccionadas"] = int(d["agro"]["semillas_seleccionadas"]) + 1
	_sincronizar_hacia_espejos()
	return true


func alternar_semilla_seleccionada(activar: bool) -> bool:
	_sincronizar_desde_espejos()
	if activar and int(d["agro"]["semillas_seleccionadas"]) < 1:
		return false
	d["agro"]["usar_seleccionada_proxima"] = activar
	return true


# --- Pedidos opcionales cada 6 h y Perfil del granjero (GDD §7, §8 y §28 · v2.1.0) ---

func refrescar_pedidos_opcionales(t: int) -> Array:
	avanzar(t)
	SistemaPedidos.asegurar_ofertas(d["pedidos_opc"], int(d["ultimo"]), catalogo, tiene_edificio("gallinero"), tiene_edificio("horno"))
	return d["pedidos_opc"]["ofertas"]


func aceptar_pedido_opcional(pedido_id: String, t: int) -> bool:
	avanzar(t)
	SistemaPedidos.asegurar_ofertas(d["pedidos_opc"], int(d["ultimo"]), catalogo, tiene_edificio("gallinero"), tiene_edificio("horno"))
	var po: Dictionary = d["pedidos_opc"]
	if not (po["activo"] as Dictionary).is_empty():
		return false
	for of_var in po["ofertas"]:
		var of_d: Dictionary = of_var
		if str(of_d["id"]) == pedido_id:
			po["activo"] = of_d.duplicate(true)
			_sincronizar_hacia_espejos()
			return true
	return false


func abandonar_pedido_opcional(t: int) -> bool:
	avanzar(t)
	var po: Dictionary = d["pedidos_opc"]
	if (po["activo"] as Dictionary).is_empty():
		return false
	po["activo"] = {}
	_sincronizar_hacia_espejos()
	return true


func entregar_pedido_opcional(t: int) -> bool:
	avanzar(t)
	var po: Dictionary = d["pedidos_opc"]
	var act: Dictionary = po["activo"]
	if act.is_empty():
		return false
	var prod: String = str(act["producto"])
	var cant: int = int(act["cantidad"])
	if _cantidad_libre_interna(prod) < cant:
		return false
	d["inv"][prod] = int(d["inv"][prod]) - cant
	var premio_po: int = int(act["premio"])
	d["pesos"] = int(d["pesos"]) + premio_po
	_registrar_ingreso(premio_po, true)
	po["activo"] = {}
	po["completados"] = int(po["completados"]) + 1
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return true


func configurar_perfil_granjero(nombre: String, camisa: String, sombrero: String) -> Dictionary:
	_sincronizar_desde_espejos()
	var val: Dictionary = SistemaPedidos.validar_perfil({"nombre": nombre, "camisa": camisa, "sombrero": sombrero})
	d["perfil_granjero"] = val["datos"]
	return d["perfil_granjero"]


# --- Dulcería Artesanal, Relatos Ilustrados y Misiones Estacionales (v3.1.0) ---

func iniciar_dulceria(receta_id: String, t: int) -> Dictionary:
	avanzar(t)
	if not tiene_edificio("dulceria"):
		return {"ok": false, "motivo": "Construí primero la Dulcería Artesanal ($R %d)." % SistemaRelatos.COSTO_DULCERIA}
	var orden: Dictionary = d["relatos"]["dulceria_orden"]
	if bool(orden.get("activo", false)):
		return {"ok": false, "motivo": "La Dulcería ya está elaborando una tanda."}
	if not SistemaRelatos.RECETAS_DULCERIA.has(receta_id):
		return {"ok": false, "motivo": "Receta desconocida."}
	var rec: Dictionary = SistemaRelatos.RECETAS_DULCERIA[receta_id]
	var agua_req: int = int(rec["agua"])
	if int(d["agua"]) < agua_req:
		return {"ok": false, "motivo": "Necesitás %d de agua en la cisterna." % agua_req}
	var inputs: Dictionary = rec["inputs"]
	var sum_in: int = 0
	for k in inputs:
		var req: int = int(inputs[k])
		if _cantidad_libre_interna(str(k)) < req:
			return {"ok": false, "motivo": "Faltan ingredientes libres (%s: %d)." % [str(k), req]}
		sum_in += req
	var sal: int = int(rec["salida"])
	if _espacio_interno() - sum_in + sal > capacidad_actual():
		return {"ok": false, "motivo": "Falta espacio en el galpón."}
	for k in inputs:
		d["inv"][str(k)] = int(d["inv"][str(k)]) - int(inputs[k])
	if agua_req > 0:
		if int(d["agua"]) == agua_max_actual():
			d["recarga"] = int(d["ultimo"]) + seg_recarga
		d["agua"] = int(d["agua"]) - agua_req
	var t0: int = int(d["ultimo"])
	var dur: int = int(rec["segundos"])
	d["relatos"]["dulceria_orden"] = {
		"activo": true,
		"receta": receta_id,
		"producto": str(rec["producto"]),
		"inicio": t0,
		"fin": t0 + dur,
		"salida": sal,
	}
	_sincronizar_hacia_espejos()
	return {"ok": true, "fin": t0 + dur, "salida": sal, "motivo": ""}


func marcar_relato_visto(relato_id: String) -> bool:
	_sincronizar_desde_espejos()
	var vistos: Dictionary = d["relatos"]["vistos"]
	if bool(vistos.get(relato_id, false)):
		return false
	vistos[relato_id] = true
	return true


func relato_ya_visto(relato_id: String) -> bool:
	_sincronizar_desde_espejos()
	return bool(d["relatos"]["vistos"].get(relato_id, false))


func cobrar_mision_estacion(mision_id: String, t: int) -> Dictionary:
	avanzar(t)
	var cobradas: Dictionary = d["relatos"]["misiones_cobradas"]
	if bool(cobradas.get(mision_id, false)):
		return {"ok": false, "motivo": "Esta misión ya fue cobrada."}
	var def_m: Dictionary = {}
	for m in SistemaRelatos.MISIONES_ESTACION:
		if str(m["id"]) == mision_id:
			def_m = m
			break
	if def_m.is_empty():
		return {"ok": false, "motivo": "Misión desconocida."}
	if not SistemaRelatos.mision_cumplida(d, mision_id):
		return {"ok": false, "motivo": "Todavía falta completar el objetivo."}
	var premio: int = int(def_m["premio"])
	cobradas[mision_id] = true
	d["pesos"] = int(d["pesos"]) + premio
	_registrar_ingreso(premio, false)
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return {"ok": true, "premio": premio, "titulo": str(def_m["titulo"]), "personaje": str(def_m["personaje"])}


# --- Bodega y Secadero Regional + Visitas Interactivas del Vecindario (v3.2.0) ---

func iniciar_bodega(receta_id: String, t: int) -> Dictionary:
	avanzar(t)
	if not tiene_edificio("bodega"):
		return {"ok": false, "motivo": "Construí primero la Bodega y Secadero Regional ($R %d)." % SistemaRelatos.COSTO_BODEGA}
	var orden: Dictionary = d["relatos"]["bodega_orden"]
	if bool(orden.get("activo", false)):
		return {"ok": false, "motivo": "La Bodega y Secadero ya está elaborando una tanda."}
	if not SistemaRelatos.RECETAS_BODEGA.has(receta_id):
		return {"ok": false, "motivo": "Receta regional desconocida."}
	var rec: Dictionary = SistemaRelatos.RECETAS_BODEGA[receta_id]
	var agua_req: int = int(rec["agua"])
	if int(d["agua"]) < agua_req:
		return {"ok": false, "motivo": "Necesitás %d de agua en la cisterna." % agua_req}
	var inputs: Dictionary = rec["inputs"]
	var sum_in: int = 0
	for k in inputs:
		var req: int = int(inputs[k])
		if _cantidad_libre_interna(str(k)) < req:
			return {"ok": false, "motivo": "Faltan ingredientes libres (%s: %d)." % [str(k), req]}
		sum_in += req
	var region_bono: String = str(rec.get("region_bono", ""))
	var tiene_bono_reg: bool = false
	if not region_bono.is_empty():
		var puestos: Dictionary = d.get("regiones", {}).get("puestos", {})
		tiene_bono_reg = bool((puestos.get(region_bono, {}) as Dictionary).get("habilitado", false))
	var sal: int = int(rec["salida"]) + (1 if tiene_bono_reg else 0)
	if _espacio_interno() - sum_in + sal > capacidad_actual():
		return {"ok": false, "motivo": "Falta espacio en el galpón."}
	for k in inputs:
		d["inv"][str(k)] = int(d["inv"][str(k)]) - int(inputs[k])
	if agua_req > 0:
		if int(d["agua"]) == agua_max_actual():
			d["recarga"] = int(d["ultimo"]) + seg_recarga
		d["agua"] = int(d["agua"]) - agua_req
	var t0: int = int(d["ultimo"])
	var dur: int = int(rec["segundos"])
	d["relatos"]["bodega_orden"] = {
		"activo": true,
		"receta": receta_id,
		"producto": str(rec["producto"]),
		"inicio": t0,
		"fin": t0 + dur,
		"salida": sal,
	}
	_sincronizar_hacia_espejos()
	return {"ok": true, "fin": t0 + dur, "salida": sal, "bono_regional": tiene_bono_reg, "motivo": ""}


func resolver_visita_vecindario(visita_id: String, opcion_id: String, t: int) -> Dictionary:
	avanzar(t)
	var visita: Dictionary = SistemaRelatos.obtener_visita(visita_id)
	if visita.is_empty():
		return {"ok": false, "motivo": "Visita desconocida."}
	var resueltas: Dictionary = d["relatos"]["visitas_resueltas"]
	if resueltas.has(visita_id):
		return {"ok": false, "motivo": "Ya compartiste esta visita con el vecindario."}
	if not SistemaRelatos.visita_desbloqueada(visita_id, d):
		return {"ok": false, "motivo": "Visita aún bloqueada: %s" % SistemaRelatos.requisito_visita(visita_id)}
	var op_valida: Dictionary = {}
	for op in visita.get("opciones", []):
		if str((op as Dictionary).get("id", "")) == opcion_id:
			op_valida = op
			break
	if op_valida.is_empty():
		return {"ok": false, "motivo": "Opción desconocida."}

	# Validar espacio si otorga ítems de galpón
	var items_otorgar: Dictionary = {}
	var pesos_extra: int = 0
	var agua_extra: int = 0
	var comp_extra: int = 0
	var sel_extra: int = 0
	match visita_id + ":" + opcion_id:
		"visita_mateada_luz:semillas":
			items_otorgar["sem_trigo"] = 2
		"visita_mateada_luz:agua":
			agua_extra = 3
		"visita_vivero_malena:seleccionada":
			sel_extra = 1
		"visita_vivero_malena:compost":
			comp_extra = 2
		"visita_feria_ramiro:dulce":
			items_otorgar["dulce_anco"] = 1
		"visita_feria_ramiro:pan":
			items_otorgar["pan"] = 2
		"visita_flete_nadia:pesos":
			pesos_extra = 16
		"visita_flete_nadia:girasol":
			items_otorgar["sem_girasol"] = 2
		"visita_brindis_regional:malbec":
			items_otorgar["vino_malbec"] = 1
		"visita_brindis_regional:yerba":
			items_otorgar["yerba_mate"] = 1
		_:
			return {"ok": false, "motivo": "Combinación de visita inválida."}

	var total_items: int = 0
	for k in items_otorgar:
		total_items += int(items_otorgar[k])
	if total_items > 0 and _espacio_interno() + total_items > capacidad_actual():
		return {"ok": false, "motivo": "Necesitás %d lugares libres en el galpón para recibir este regalo." % total_items}

	for k in items_otorgar:
		d["inv"][str(k)] = int(d["inv"].get(str(k), 0)) + int(items_otorgar[k])
	if pesos_extra > 0:
		d["pesos"] = int(d["pesos"]) + pesos_extra
		_registrar_ingreso(pesos_extra, false)
	if agua_extra > 0:
		var max_a: int = agua_max_actual()
		d["agua"] = mini(max_a, int(d["agua"]) + agua_extra)
		if int(d["agua"]) >= max_a:
			d["recarga"] = 0
	if comp_extra > 0:
		d["agro"]["compost"] = int(d["agro"].get("compost", 0)) + comp_extra
	if sel_extra > 0:
		d["agro"]["semillas_seleccionadas"] = int(d["agro"].get("semillas_seleccionadas", 0)) + sel_extra

	resueltas[visita_id] = opcion_id
	d["seq"] = int(d["seq"]) + 1
	_sincronizar_hacia_espejos()
	return {
		"ok": true,
		"titulo": str(visita["titulo"]),
		"resumen": str(op_valida["resumen"]),
		"visita_id": visita_id,
		"opcion_id": opcion_id,
	}
