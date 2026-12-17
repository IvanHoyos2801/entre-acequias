class_name SistemaRelatos
extends RefCounted

## Sistema de Relatos Ilustrados, Misiones de Estación y Dulcería Artesanal del Valle (v3.1.0).
## Mantiene la identidad argentina del Alto Valle de Río Negro y la regla de oro de Entre Acequias:
## ninguna misión vence ni castiga ausencias.

const COSTO_DULCERIA: int = 110
const DULCERIA_ANCHO: int = 2
const DULCERIA_ALTO: int = 2

const PRECIOS_ARTESANALES: Dictionary = {
	"dulce_anco": 22,
	"galleta_valle": 16,
}

const NOMBRES_PRODUCTOS_ARTESANALES: Dictionary = {
	"dulce_anco": "Dulce de anco",
	"galleta_valle": "Galletas del valle",
}

const RECETAS_DULCERIA: Dictionary = {
	"dulce_anco": {
		"id": "dulce_anco",
		"nombre": "Dulce de Zapallo Anco",
		"inputs": {"anco": 2},
		"agua": 1,
		"segundos": 900,
		"producto": "dulce_anco",
		"salida": 2,
		"descripcion": "2 zapallos anco + 1 agua → 2 frascos de dulce artesanal ($R 22 c/u · 15 min)",
	},
	"galleta_valle": {
		"id": "galleta_valle",
		"nombre": "Galletas de Girasol y Harina",
		"inputs": {"harina": 1, "aceite": 1},
		"agua": 0,
		"segundos": 720,
		"producto": "galleta_valle",
		"salida": 3,
		"descripcion": "1 harina + 1 aceite → 3 paquetes de galletas criollas ($R 16 c/u · 12 min)",
	},
}

const PERSONAJES_INFO: Dictionary = {
	"luz": {"nombre": "Luz Ferreyra", "oficio": "Molinera del club", "retrato": "portrait_luz"},
	"malena": {"nombre": "Malena", "oficio": "Horticultora", "retrato": "portrait_malena"},
	"ramiro": {"nombre": "Ramiro", "oficio": "Molinero y hornero", "retrato": "portrait_ramiro"},
	"nadia": {"nombre": "Nadia", "oficio": "Transportista del valle", "retrato": "portrait_nadia"},
	"granjero": {"nombre": "La Vuelta", "oficio": "Chacra familiar", "retrato": "portrait_granjero"},
}

const RELATOS: Dictionary = {
	"bienvenida_valle": {
		"id": "bienvenida_valle",
		"personaje": "luz",
		"titulo": "Mate de bienvenida en La Vuelta",
		"paginas": [
			"¡Buen día! Soy Luz Ferreyra, del club de la colonia. Qué alegría ver movimiento de nuevo en La Vuelta.",
			"La acequia trae agua clara de deshielo y tenés 4 semillas de trigo listas. Sembrá la primera en P1 (tarda solo 30 s) y arrancamos sin apuros.",
		],
	},
	"primera_siembra": {
		"id": "primera_siembra",
		"personaje": "luz",
		"titulo": "Primera espiga en el surco",
		"paginas": [
			"¡Así se arranca! Apenas madure ese trigo vas a juntar 4 unidades en el galpón.",
			"Cuando quieras, pasalo por el molino compartido para sacar 2 harinas y cumplir el primer pedido del club.",
		],
	},
	"club_harina": {
		"id": "club_harina",
		"personaje": "luz",
		"titulo": "Harina fresca para la colonia",
		"paginas": [
			"¡Impecable esta harina! Ya la anoté en la libreta del club y te acredité el premio.",
			"Con esa plata podés levantar el Gallinero, probar el Horno de barro o ahorrar para la nueva Dulcería Artesanal del Valle.",
		],
	},
	"malena_rotacion": {
		"id": "malena_rotacion",
		"personaje": "malena",
		"titulo": "El secreto de la tierra viva",
		"paginas": [
			"¡Hola! Soy Malena. En el Alto Valle la tierra rinde mucho mejor si alternás cereal con legumbre.",
			"Si después del trigo sembrás arvejas —o al revés—, la parcela te regala +1 unidad extra. ¡Y si sumás compost, ahorrás agua en suelo arenoso!",
		],
	},
	"ramiro_horno": {
		"id": "ramiro_horno",
		"personaje": "ramiro",
		"titulo": "Olor a pan casero y leña",
		"paginas": [
			"Nada levanta más una mañana fresca en Río Negro que prender el horno de barro.",
			"Acordate de que un pan tibio también acorta el descanso del equipo a 20 minutos si lo reservás desde el Taller.",
		],
	},
	"nadia_rutas": {
		"id": "nadia_rutas",
		"personaje": "nadia",
		"titulo": "Caminos de la Patagonia al Litoral",
		"paginas": [
			"¡Buenas! Soy Nadia. Cuando juntes 4 harinas, puedo llevártelas en un solo flete consolidado para mejorar el margen.",
			"Y apenas te animes, abrí el Mapa de Argentina: hay seis regiones productivas esperando conectarse con tu chacra.",
		],
	},
	"fauna_avistada": {
		"id": "fauna_avistada",
		"personaje": "malena",
		"titulo": "Vecinos alados del Alto Valle",
		"paginas": [
			"¡Qué buena vista! Acabás de sumar un avistamiento a tu Libreta de Fauna Silvestre.",
			"Acá en la chacra los observamos sin molestarlos: teros en el camino, horneros junto a la acequia y choiques en la barda.",
		],
	},
	"dulceria_estreno": {
		"id": "dulceria_estreno",
		"personaje": "ramiro",
		"titulo": "¡Se inaugura la Dulcería del Valle!",
		"paginas": [
			"¡Qué lujo esa Dulcería Artesanal con toldo y olla de cobre! Ahora el zapallo anco y el aceite de girasol rinden el doble.",
			"Desde el Taller ya podés elaborar Dulce de Zapallo Anco ($R 22 c/u) y Galletas de Girasol y Harina ($R 16 c/u).",
		],
	},
	"estacion_primavera": {
		"id": "estacion_primavera",
		"personaje": "luz",
		"titulo": "Primavera de manzanos en flor",
		"paginas": [
			"Llegó la primavera al valle: los manzanos se llenan de flor rosada y las acequias corren a pleno.",
			"Revisá las Misiones de Primavera en el botón Misiones para llevarte premios extra sin presión de reloj.",
		],
	},
	"estacion_verano": {
		"id": "estacion_verano",
		"personaje": "malena",
		"titulo": "Sol alto de verano",
		"paginas": [
			"¡Llegó el verano! Los manzanos cargan fruta roja y es el momento ideal para girasoles, aceite y el corral.",
			"Si te vas unas horas, usá el Planificador (P) para elegir el cultivo que mejor calza con tu vuelta.",
		],
	},
	"estacion_otono": {
		"id": "estacion_otono",
		"personaje": "ramiro",
		"titulo": "Álamos dorados de otoño",
		"paginas": [
			"Mirá cómo se pintaron de oro las cortinas de álamos. El otoño pide horno encendido, pan casero y galletas del valle.",
			"Tu chacra sigue avanzando mansa aunque cierres el juego: acá jamás se pudre la cosecha.",
		],
	},
	"estacion_invierno": {
		"id": "estacion_invierno",
		"personaje": "nadia",
		"titulo": "Invierno sereno y mate caliente",
		"paginas": [
			"Helada suave sobre la barda y ramas escarchadas: invierno tranquilo en La Vuelta.",
			"Es una estación perfecta para ordenar el galpón, avistar fauna y habilitar puestos en otras regiones del Mapa.",
		],
	},
}

const MISIONES_ESTACION: Array[Dictionary] = [
	# Primavera (3)
	{"id": "prim_brote", "estacion": "primavera", "titulo": "Brote del Valle", "desc": "Sembrá tu primer cultivo (o tené 1 parcela activa / cosecha).", "premio": 12, "personaje": "luz"},
	{"id": "prim_harina", "estacion": "primavera", "titulo": "Trigo al Molino", "desc": "Juntá al menos 2 harinas o cumplí el pedido de harina del club.", "premio": 18, "personaje": "luz"},
	{"id": "prim_fauna", "estacion": "primavera", "titulo": "Avistador Criollo", "desc": "Anotá al menos 1 especie en la Libreta de Fauna Silvestre.", "premio": 15, "personaje": "malena"},
	# Verano (3)
	{"id": "ver_corral", "estacion": "verano", "titulo": "Corral en Marcha", "desc": "Construí el Gallinero en la chacra.", "premio": 22, "personaje": "luz"},
	{"id": "ver_aceite", "estacion": "verano", "titulo": "Aceite del Sol", "desc": "Tené al menos 1 aceite de girasol en galpón o moliendo.", "premio": 20, "personaje": "malena"},
	{"id": "ver_dulceria", "estacion": "verano", "titulo": "Dulce Casero del Valle", "desc": "Construí la Dulcería Artesanal ($R 110) en la chacra.", "premio": 28, "personaje": "ramiro"},
	# Otoño (3)
	{"id": "oto_horno", "estacion": "otono", "titulo": "Horneada Dorada", "desc": "Construí el Horno de barro o tené al menos 2 panes en galpón.", "premio": 24, "personaje": "ramiro"},
	{"id": "oto_artesanias", "estacion": "otono", "titulo": "Frascos y Galletas", "desc": "Elaborá al menos 2 unidades de Dulce de anco o Galletas del valle.", "premio": 30, "personaje": "ramiro"},
	{"id": "oto_equipo", "estacion": "otono", "titulo": "Mano del Equipo", "desc": "Realizá al menos 1 encargo con Luz, Malena, Ramiro o Nadia.", "premio": 18, "personaje": "nadia"},
	# Invierno (3)
	{"id": "inv_galpon", "estacion": "invierno", "titulo": "Despensa de Invierno", "desc": "Almacená 12 o más unidades en el Galpón.", "premio": 20, "personaje": "nadia"},
	{"id": "inv_fauna_full", "estacion": "invierno", "titulo": "Libreta Completa", "desc": "Avistá las 3 especies de fauna silvestre del Alto Valle.", "premio": 30, "personaje": "malena"},
	{"id": "inv_region", "estacion": "invierno", "titulo": "Horizonte Argentino", "desc": "Habilitá al menos 1 puesto productivo en el Mapa de Argentina.", "premio": 35, "personaje": "nadia"},
]


static func estado_inicial() -> Dictionary:
	return {
		"vistos": {},
		"misiones_cobradas": {},
		"dulceria_orden": {
			"activo": false,
			"receta": "",
			"producto": "",
			"inicio": 0,
			"fin": 0,
			"salida": 0,
		},
		"dulces_elaborados": 0,
	}


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "relatos debe ser diccionario"}
	var src: Dictionary = raw
	var out: Dictionary = estado_inicial()
	if src.has("vistos"):
		if typeof(src["vistos"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.vistos inválido"}
		for k in src["vistos"]:
			if bool(src["vistos"][k]):
				out["vistos"][str(k)] = true
	if src.has("misiones_cobradas"):
		if typeof(src["misiones_cobradas"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.misiones_cobradas inválido"}
		for k in src["misiones_cobradas"]:
			if bool(src["misiones_cobradas"][k]):
				out["misiones_cobradas"][str(k)] = true
	if src.has("dulces_elaborados"):
		out["dulces_elaborados"] = maxi(0, int(src["dulces_elaborados"]))
	if src.has("dulceria_orden"):
		if typeof(src["dulceria_orden"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.dulceria_orden inválido"}
		var od: Dictionary = src["dulceria_orden"]
		out["dulceria_orden"] = {
			"activo": bool(od.get("activo", false)),
			"receta": str(od.get("receta", "")),
			"producto": str(od.get("producto", "")),
			"inicio": maxi(0, int(od.get("inicio", 0))),
			"fin": maxi(0, int(od.get("fin", 0))),
			"salida": maxi(0, int(od.get("salida", 0))),
		}
	return {"ok": true, "datos": out, "error": ""}


static func obtener_relato(relato_id: String) -> Dictionary:
	if not RELATOS.has(relato_id):
		return {}
	var r: Dictionary = (RELATOS[relato_id] as Dictionary).duplicate(true)
	var pid: String = str(r.get("personaje", "luz"))
	var pinfo: Dictionary = PERSONAJES_INFO.get(pid, PERSONAJES_INFO["luz"])
	r["nombre"] = str(pinfo["nombre"])
	r["oficio"] = str(pinfo["oficio"])
	r["retrato"] = str(pinfo["retrato"])
	return r


static func charla_contextual(personaje_id: String, d: Dictionary) -> Dictionary:
	var pid: String = personaje_id if PERSONAJES_INFO.has(personaje_id) else "luz"
	var pinfo: Dictionary = PERSONAJES_INFO[pid]
	var est: String = str(d.get("regiones", {}).get("estacion", "primavera"))
	var inv: Dictionary = d.get("inv", {})
	var agua: int = int(d.get("agua", 0))
	var lineas: Array[String] = []
	match pid:
		"luz":
			if agua <= 2:
				lineas = [
					"La cisterna está bajita (%d de agua). Aprovechá para moler o mirar el Mapa mientras la acequia la recarga." % agua,
					"Acordate: cada 5 minutos reales vuelve +1 unidad sin que tengas que hacer nada.",
				]
			elif int(inv.get("trigo", 0)) >= 4:
				lineas = [
					"¡Tenés %d trigos en el galpón! El molino está ideal para sacar harina fresca." % int(inv.get("trigo", 0)),
					"Si me delegás una parcela de trigo, yo me encargo de llevar la cosecha directo al molino.",
				]
			else:
				lineas = [
					"Qué linda está La Vuelta en %s. El agua corre limpia y el club siempre agradece harina y huevos frescos." % est,
					"¿Sabías que haciendo doble clic en una parcela libre sembrás al instante con tu cultivo elegido?",
				]
		"malena":
			var n_f: int = SistemaFauna.contar_avistados(d.get("libreta_fauna", {}))
			lineas = [
				"En %s el suelo responde bárbaro si alternás trigo con arveja. ¡Ese +1 por rotación se acumula rápido!" % est,
				"Ya anotaste %d/3 especies en la Libreta de Fauna. Pasá el mouse por los bordes del camino y la barda para encontrarlas." % n_f,
			]
		"ramiro":
			var tiene_dulc: bool = false
			for ed in d.get("edificios_extra", []):
				if str(ed.get("id", "")) == "dulceria":
					tiene_dulc = true
			if tiene_dulc:
				lineas = [
					"¡La Dulcería Artesanal anda una maravilla! Dos zapallos anco rinden $R 44 en frascos de dulce.",
					"Y si juntás 1 harina + 1 aceite de girasol, sacamos 3 paquetes de Galletas del Valle ($R 48 en total).",
				]
			else:
				lineas = [
					"Cuando juntes $R 110, probá construir la Dulcería Artesanal desde el Taller: le da un valor enorme al zapallo anco y al aceite.",
					"Y si prendés el Horno de barro, el pan tibio nos acorta el descanso a 20 minutos.",
				]
		_:
			var reg_d: Dictionary = d.get("regiones", {})
			lineas = [
				"Tengo el acoplado listo para rutas cortas en %s. Con 4 harinas juntas te mejoro el ingreso neto." % est,
				"Desde el Mapa de Argentina podés habilitar la Pampa, Patagonia, Cuyo, Litoral y Noroeste cuando quieras expandirte.",
			]
			if bool(reg_d.get("tambo_habilitado", false)):
				lineas[1] = "¡Ya conectaste el Tambo en la Pampa! Seguí sumando regiones para completar el mapa productivo."
	return {
		"id": "charla_" + pid,
		"personaje": pid,
		"nombre": str(pinfo["nombre"]),
		"oficio": str(pinfo["oficio"]),
		"retrato": str(pinfo["retrato"]),
		"titulo": "Charla con %s" % str(pinfo["nombre"]),
		"paginas": lineas,
	}


static func _tiene_ed(d: Dictionary, ed_id: String) -> bool:
	for ed in d.get("edificios_extra", []):
		if str(ed.get("id", "")) == ed_id:
			return true
	return false


static func mision_cumplida(d: Dictionary, mision_id: String) -> bool:
	var inv: Dictionary = d.get("inv", {})
	var entregas: Dictionary = d.get("entregas", {})
	var rel: Dictionary = d.get("relatos", {})
	match mision_id:
		"prim_brote":
			if not bool(d.get("tutorial", true)):
				return true
			for p in d.get("parcelas", []):
				if str(p.get("estado", "")) != "libre":
					return true
			return int(inv.get("trigo", 0)) > 0
		"prim_harina":
			return int(inv.get("harina", 0)) >= 2 or bool(entregas.get("club_pan", false))
		"prim_fauna":
			return SistemaFauna.contar_avistados(d.get("libreta_fauna", {})) >= 1
		"ver_corral":
			return _tiene_ed(d, "gallinero")
		"ver_aceite":
			return int(inv.get("aceite", 0)) >= 1 or str(d.get("molino_orden", {}).get("producto", "")) == "aceite"
		"ver_dulceria":
			return _tiene_ed(d, "dulceria")
		"oto_horno":
			return _tiene_ed(d, "horno") or int(inv.get("pan", 0)) >= 2
		"oto_artesanias":
			return int(rel.get("dulces_elaborados", 0)) >= 2 or (int(inv.get("dulce_anco", 0)) + int(inv.get("galleta_valle", 0))) >= 2
		"oto_equipo":
			var trabs: Dictionary = d.get("equipo", {}).get("trabajadores", {})
			for tid in trabs:
				if int((trabs[tid] as Dictionary).get("servicios_totales", 0)) >= 1:
					return true
			return bool(d.get("luz", false))
		"inv_galpon":
			var suma: int = 0
			for k in inv:
				suma += int(inv[k])
			return suma >= 12
		"inv_fauna_full":
			return SistemaFauna.contar_avistados(d.get("libreta_fauna", {})) >= SistemaFauna.ESPECIES.size()
		"inv_region":
			var reg: Dictionary = d.get("regiones", {})
			if bool(reg.get("tambo_habilitado", false)):
				return true
			var puestos: Dictionary = reg.get("puestos", {})
			for rid in puestos:
				if bool((puestos[rid] as Dictionary).get("habilitado", false)):
					return true
			return false
	return false


static func evaluar_misiones(d: Dictionary, estacion_filtro: String = "") -> Array[Dictionary]:
	var cobradas: Dictionary = d.get("relatos", {}).get("misiones_cobradas", {})
	var out: Array[Dictionary] = []
	for m in MISIONES_ESTACION:
		if not estacion_filtro.is_empty() and str(m["estacion"]) != estacion_filtro:
			continue
		var mid: String = str(m["id"])
		var item: Dictionary = m.duplicate(true)
		item["cobrada"] = bool(cobradas.get(mid, false))
		item["cumplida"] = item["cobrada"] or mision_cumplida(d, mid)
		out.append(item)
	return out


static func contar_misiones_listas_para_cobrar(d: Dictionary) -> int:
	var n: int = 0
	for m in evaluar_misiones(d, ""):
		if bool(m["cumplida"]) and not bool(m["cobrada"]):
			n += 1
	return n
