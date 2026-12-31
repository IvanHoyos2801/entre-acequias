class_name SistemaRelatos
extends RefCounted

## Sistema de Relatos Ilustrados, Misiones de Estación y Dulcería Artesanal del Valle (v3.1.0).
## Mantiene la identidad argentina del Alto Valle de Río Negro y la regla de oro de Entre Acequias:
## ninguna misión vence ni castiga ausencias.

const COSTO_DULCERIA: int = 110
const DULCERIA_ANCHO: int = 2
const DULCERIA_ALTO: int = 2

const COSTO_BODEGA: int = 140
const BODEGA_ANCHO: int = 2
const BODEGA_ALTO: int = 2

const MAX_DECORACIONES: int = 24

const DECORACIONES_CATALOGO: Dictionary = {
	"decor_lamp": {"id": "decor_lamp", "nombre": "Farol criollo", "costo": 18, "belleza": 2, "sprite": "decor_lamp", "desc": "Ilumina la chacra al atardecer y de noche"},
	"decor_bench": {"id": "decor_bench", "nombre": "Banco de plaza", "costo": 15, "belleza": 2, "sprite": "decor_bench", "desc": "Banco de madera cálida y hierro forjado"},
	"decor_pergola": {"id": "decor_pergola", "nombre": "Pérgola con parra", "costo": 28, "belleza": 3, "sprite": "decor_pergola", "desc": "Sombra verde y uvas Malbec"},
	"decor_fountain": {"id": "decor_fountain", "nombre": "Fuente de piedra", "costo": 35, "belleza": 4, "sprite": "decor_fountain", "desc": "Agua cristalina patagónica animada"},
	"decor_willow": {"id": "decor_willow", "nombre": "Sauce llorón", "costo": 32, "belleza": 4, "sprite": "decor_willow", "desc": "Sombra ribereña con mesita y mate"},
	"decor_flowerbox": {"id": "decor_flowerbox", "nombre": "Cantero floral", "costo": 12, "belleza": 2, "sprite": "decor_flowerbox", "desc": "Malvones, lavandas y margaritas del valle"},
}

const FERIA_PEDIDOS: Array[Dictionary] = [
	{
		"id": "feria_pan",
		"titulo": "Mesa de Pan Casero",
		"inputs": {"pan": 2},
		"premio": 32,
		"etiqueta": "2 panes → +$R 32 (+33%)",
	},
	{
		"id": "feria_dulces",
		"titulo": "Canasta de la Dulcería",
		"inputs": {"dulce_anco": 1, "galleta_valle": 1},
		"premio": 50,
		"etiqueta": "1 dulce + 1 galleta → +$R 50 (+31%)",
	},
	{
		"id": "feria_federal",
		"titulo": "Caja Regional Federal",
		"inputs": {"vino_malbec": 1, "yerba_mate": 1},
		"premio": 84,
		"etiqueta": "1 Malbec + 1 Yerba → +$R 84 (+35%)",
	},
]

const PRECIOS_ARTESANALES: Dictionary = {
	"dulce_anco": 22,
	"galleta_valle": 16,
	"vino_malbec": 34,
	"yerba_mate": 28,
}

const NOMBRES_PRODUCTOS_ARTESANALES: Dictionary = {
	"dulce_anco": "Dulce de anco",
	"galleta_valle": "Galletas del valle",
	"vino_malbec": "Vino Malbec",
	"yerba_mate": "Yerba mate",
}

const RECETAS_BODEGA: Dictionary = {
	"vino_malbec": {
		"id": "vino_malbec",
		"nombre": "Vino Malbec de Cuyo",
		"inputs": {"arveja": 2, "anco": 2},
		"agua": 1,
		"segundos": 1080,
		"producto": "vino_malbec",
		"salida": 2,
		"region_bono": "cuyo",
		"descripcion": "2 arvejas + 2 ancos + 1 agua → 2 Malbec ($R 34 c/u · +1 con Cuyo · 18 min)",
	},
	"yerba_mate": {
		"id": "yerba_mate",
		"nombre": "Yerba Mate Estacionada",
		"inputs": {"trigo": 3, "girasol": 1},
		"agua": 1,
		"segundos": 900,
		"producto": "yerba_mate",
		"salida": 2,
		"region_bono": "litoral",
		"descripcion": "3 trigos + 1 girasol + 1 agua → 2 Yerba mate ($R 28 c/u · +1 con Litoral · 15 min)",
	},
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
	"bodega_estreno": {
		"id": "bodega_estreno",
		"personaje": "nadia",
		"titulo": "¡Bodega y Secadero Regional en marcha!",
		"paginas": [
			"¡Qué obra tremenda levantaste en La Vuelta! Esos toneles de roble y el secadero conectan tu chacra con Cuyo y el Litoral.",
			"Ya podés elaborar Vino Malbec ($R 34 c/u) y Yerba Mate estacionada ($R 28 c/u). ¡Y si habilitás Cuyo o Litoral en el Mapa, ganás +1 unidad extra en cada tanda!",
		],
	},
	"pampa_bienvenida": {
		"id": "pampa_bienvenida",
		"personaje": "luz",
		"titulo": "Pampa, el guardián de La Vuelta",
		"paginas": [
			"¡Mirá cómo mueve la cola Pampa! Es el perro ovejero criollo de la chacra, siempre atento al patio con su pañuelo celeste.",
			"Podés acariciarlo cada vez que pases por la casa. ¡Y revisá el nuevo Libro Contable en Diario [F1] para seguir tus ingresos y cosechas!",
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


const VISITAS_VECINDARIO: Array[Dictionary] = [
	{
		"id": "visita_mateada_luz",
		"personaje": "luz",
		"titulo": "Mateada en la galería con Luz",
		"paginas": [
			"Pasé por el club con el termo recién cebado y me sobraron provisiones de la cooperativa.",
			"¿Qué te viene mejor hoy para impulsar La Vuelta?",
		],
		"opciones": [
			{"id": "semillas", "texto": "Aceptar +2 semillas de trigo criollo", "resumen": "+2 semillas de trigo"},
			{"id": "agua", "texto": "Abrir turno de riego (+3 agua en cisterna)", "resumen": "+3 agua en cisterna"},
		],
	},
	{
		"id": "visita_vivero_malena",
		"personaje": "malena",
		"titulo": "Trueque de vivero con Malena",
		"paginas": [
			"Estuve seleccionando espigas en el vivero del valle y preparé compost maduro con rastrojo.",
			"Te dejo elegir uno de los dos para tu próxima siembra:",
		],
		"opciones": [
			{"id": "seleccionada", "texto": "Elegir +1 semilla seleccionada (+1 cosecha)", "resumen": "+1 semilla seleccionada"},
			{"id": "compost", "texto": "Elegir +2 bolsas de compost orgánico", "resumen": "+2 compost"},
		],
	},
	{
		"id": "visita_feria_ramiro",
		"personaje": "ramiro",
		"titulo": "Muestra artesanal de Ramiro",
		"paginas": [
			"Hoy probamos receta nueva en el pueblo y quiero que te lleves una muestra para vender o compartir con el equipo.",
			"¿Qué preferís que te deje en el galpón?",
		],
		"opciones": [
			{"id": "dulce", "texto": "Llevar +1 frasco de Dulce de Anco ($R 22)", "resumen": "+1 Dulce de anco"},
			{"id": "pan", "texto": "Llevar +2 panes caseros recién horneados", "resumen": "+2 panes caseros"},
		],
	},
	{
		"id": "visita_flete_nadia",
		"personaje": "nadia",
		"titulo": "Adelanto rutero de Nadia",
		"paginas": [
			"Volví temprano de General Roca con lugar libre en el acoplado y un bono del club de productores.",
			"¿Cómo preferís recibir este gesto del vecindario?",
		],
		"opciones": [
			{"id": "pesos", "texto": "Cobrar adelanto solidario (+$R 16)", "resumen": "+$R 16"},
			{"id": "girasol", "texto": "Recibir +2 semillas de girasol del valle", "resumen": "+2 semillas de girasol"},
		],
	},
	{
		"id": "visita_brindis_regional",
		"personaje": "nadia",
		"titulo": "Brindis Federal del Valle",
		"paginas": [
			"Llegó un envío de cortesía desde nuestras regiones hermanas de Cuyo y el Litoral para celebrar el crecimiento de La Vuelta.",
			"Elegí qué especialidad querés sumar al galpón:",
		],
		"opciones": [
			{"id": "malbec", "texto": "Sumar +1 Vino Malbec de Cuyo ($R 34)", "resumen": "+1 Vino Malbec"},
			{"id": "yerba", "texto": "Sumar +1 Yerba Mate del Litoral ($R 28)", "resumen": "+1 Yerba mate"},
		],
	},
]


static func estado_inicial() -> Dictionary:
	return {
		"vistos": {},
		"misiones_cobradas": {},
		"visitas_resueltas": {},
		"dulceria_orden": {
			"activo": false,
			"receta": "",
			"producto": "",
			"inicio": 0,
			"fin": 0,
			"salida": 0,
		},
		"bodega_orden": {
			"activo": false,
			"receta": "",
			"producto": "",
			"inicio": 0,
			"fin": 0,
			"salida": 0,
		},
		"dulces_elaborados": 0,
		"regionales_elaborados": 0,
		"decoraciones": [],
		"feria_entregas": 0,
		"estadisticas": {
			"ingresos_totales": 0,
			"cosechas_totales": 0,
			"ventas_totales": 0,
			"caricias_pampa": 0,
			"postales_tomadas": 0,
		},
		"ciclo_estacional": {
			"modo": "manual",
			"cosechas_desde_cambio": 0,
			"ultimo_cambio_ts": 0,
		},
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
	if src.has("visitas_resueltas"):
		if typeof(src["visitas_resueltas"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.visitas_resueltas inválido"}
		for k in src["visitas_resueltas"]:
			var val_op: String = str(src["visitas_resueltas"][k])
			if not val_op.is_empty():
				out["visitas_resueltas"][str(k)] = val_op
	if src.has("dulces_elaborados"):
		out["dulces_elaborados"] = maxi(0, int(src["dulces_elaborados"]))
	if src.has("regionales_elaborados"):
		out["regionales_elaborados"] = maxi(0, int(src["regionales_elaborados"]))
	if src.has("feria_entregas"):
		out["feria_entregas"] = maxi(0, int(src["feria_entregas"]))
	if src.has("estadisticas"):
		if typeof(src["estadisticas"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.estadisticas inválido"}
		var st_s: Dictionary = src["estadisticas"]
		out["estadisticas"] = {
			"ingresos_totales": maxi(0, int(st_s.get("ingresos_totales", 0))),
			"cosechas_totales": maxi(0, int(st_s.get("cosechas_totales", 0))),
			"ventas_totales": maxi(0, int(st_s.get("ventas_totales", 0))),
			"caricias_pampa": maxi(0, int(st_s.get("caricias_pampa", 0))),
			"postales_tomadas": maxi(0, int(st_s.get("postales_tomadas", 0))),
		}
	if src.has("ciclo_estacional"):
		if typeof(src["ciclo_estacional"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "relatos.ciclo_estacional inválido"}
		var ce_s: Dictionary = src["ciclo_estacional"]
		var modo_c: String = str(ce_s.get("modo", "manual"))
		if not (modo_c in ["manual", "cosechas", "dias"]):
			modo_c = "manual"
		out["ciclo_estacional"] = {
			"modo": modo_c,
			"cosechas_desde_cambio": maxi(0, int(ce_s.get("cosechas_desde_cambio", 0))),
			"ultimo_cambio_ts": maxi(0, int(ce_s.get("ultimo_cambio_ts", 0))),
		}
	if src.has("decoraciones"):
		if typeof(src["decoraciones"]) != TYPE_ARRAY:
			return {"ok": false, "datos": {}, "error": "relatos.decoraciones inválido"}
		var decs_ok: Array = []
		for item in src["decoraciones"]:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var did: String = str((item as Dictionary).get("id", ""))
			if not DECORACIONES_CATALOGO.has(did):
				continue
			var dx: int = int((item as Dictionary).get("x", -1))
			var dy: int = int((item as Dictionary).get("y", -1))
			if dx >= 0 and dx < 12 and dy >= 0 and dy < 12 and decs_ok.size() < MAX_DECORACIONES:
				decs_ok.append({"id": did, "x": dx, "y": dy})
		out["decoraciones"] = decs_ok
	for clave_ord in ["dulceria_orden", "bodega_orden"]:
		if src.has(clave_ord):
			if typeof(src[clave_ord]) != TYPE_DICTIONARY:
				return {"ok": false, "datos": {}, "error": "relatos.%s inválido" % clave_ord}
			var od: Dictionary = src[clave_ord]
			out[clave_ord] = {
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


static func obtener_visita(visita_id: String) -> Dictionary:
	for v in VISITAS_VECINDARIO:
		if str(v["id"]) == visita_id:
			var r: Dictionary = v.duplicate(true)
			var pid: String = str(r.get("personaje", "luz"))
			var pinfo: Dictionary = PERSONAJES_INFO.get(pid, PERSONAJES_INFO["luz"])
			r["nombre"] = str(pinfo["nombre"])
			r["oficio"] = str(pinfo["oficio"])
			r["retrato"] = str(pinfo["retrato"])
			return r
	return {}


static func visita_desbloqueada(visita_id: String, d: Dictionary) -> bool:
	var ed_extra: Array = d.get("edificios_extra", [])
	var puestos: Dictionary = d.get("regiones", {}).get("puestos", {})
	var hay_region: bool = false
	for pk in puestos.keys():
		if bool((puestos[pk] as Dictionary).get("habilitado", false)):
			hay_region = true
			break
	var entregas: Dictionary = d.get("entregas", {})
	var hay_entrega: bool = not bool(d.get("pedido", true))
	if not hay_entrega:
		for ek in entregas.keys():
			if bool(entregas[ek]):
				hay_entrega = true
				break
	match visita_id:
		"visita_mateada_luz":
			return true
		"visita_vivero_malena":
			return hay_entrega or ed_extra.size() >= 1 or int(d.get("pesos", 0)) >= 40
		"visita_feria_ramiro":
			return ed_extra.size() >= 1
		"visita_flete_nadia":
			return hay_region or ed_extra.size() >= 2 or int(d.get("pesos", 0)) >= 120
		"visita_brindis_regional":
			if hay_region:
				return true
			for e in ed_extra:
				var tid: String = str((e as Dictionary).get("id", ""))
				if tid == "dulceria" or tid == "bodega":
					return true
			return false
		_:
			return true


static func requisito_visita(visita_id: String) -> String:
	match visita_id:
		"visita_mateada_luz":
			return "Disponible desde el inicio."
		"visita_vivero_malena":
			return "Completá tu 1.º pedido del Club o juntá $R 40."
		"visita_feria_ramiro":
			return "Construí tu 1.º edificio extra (Gallinero, Horno, Dulcería o Bodega)."
		"visita_flete_nadia":
			return "Habilitá 1 puesto regional, construí 2 edificios o juntá $R 120."
		"visita_brindis_regional":
			return "Habilitá 1 puesto regional o construí la Dulcería / Bodega."
		_:
			return ""


static func siguiente_visita_pendiente(d: Dictionary) -> Dictionary:
	var resueltas: Dictionary = d.get("relatos", {}).get("visitas_resueltas", {})
	for v in VISITAS_VECINDARIO:
		var vid: String = str(v["id"])
		if not resueltas.has(vid) and visita_desbloqueada(vid, d):
			return obtener_visita(vid)
	return {}


static func contar_visitas_pendientes(d: Dictionary) -> int:
	var resueltas: Dictionary = d.get("relatos", {}).get("visitas_resueltas", {})
	var n: int = 0
	for v in VISITAS_VECINDARIO:
		var vid: String = str(v["id"])
		if not resueltas.has(vid) and visita_desbloqueada(vid, d):
			n += 1
	return n


static var _cache_comercial: Dictionary = {}


static func cargar_datos_comerciales() -> Dictionary:
	var ruta: String = "res://data/comercial_v4.json"
	if not FileAccess.file_exists(ruta):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if parsed is Dictionary:
		_cache_comercial = parsed
		return parsed
	return {}


static func _datos_comerciales() -> Dictionary:
	if _cache_comercial.is_empty():
		cargar_datos_comerciales()
	return _cache_comercial


static func obtener_mejoras_chacra() -> Dictionary:
	var com: Dictionary = _datos_comerciales()
	var mej: Dictionary = com.get("mejoras_chacra", {})
	return {
		"costo_cisterna_18": int(mej.get("costo_cisterna_18", 60)),
		"agua_max_ampliada": int(mej.get("agua_max_ampliada", 18)),
		"costo_goteo": int(mej.get("costo_goteo", 60)),
		"costo_galpon_plus": int(mej.get("costo_galpon_plus", 50)),
		"capacidad_galpon_plus": int(mej.get("capacidad_galpon_plus", 20)),
		"costo_cola": int(mej.get("costo_cola", 40)),
	}


static func costo_estacion_expansion(estacion_id: String) -> int:
	var com: Dictionary = _datos_comerciales()
	for est in com.get("estaciones_expansion", []):
		if str((est as Dictionary).get("id", "")) == estacion_id:
			return int((est as Dictionary).get("costo", COSTO_DULCERIA if estacion_id == "dulceria" else COSTO_BODEGA))
	return COSTO_DULCERIA if estacion_id == "dulceria" else COSTO_BODEGA


static func precio_artesanal(producto_id: String) -> int:
	var com: Dictionary = _datos_comerciales()
	for est in com.get("estaciones_expansion", []):
		for rec in (est as Dictionary).get("recetas", []):
			if str((rec as Dictionary).get("producto", "")) == producto_id:
				return int((rec as Dictionary).get("precio", PRECIOS_ARTESANALES.get(producto_id, 0)))
	return int(PRECIOS_ARTESANALES.get(producto_id, 0))


static func catalogo_decoraciones() -> Dictionary:
	var out: Dictionary = DECORACIONES_CATALOGO.duplicate(true)
	var com: Dictionary = _datos_comerciales()
	for item in com.get("adornos_plaza", []):
		var d_it: Dictionary = item
		var did: String = str(d_it.get("id", ""))
		if did.is_empty():
			continue
		var base: Dictionary = out.get(did, {"id": did, "sprite": did, "desc": ""}).duplicate(true)
		base["nombre"] = str(d_it.get("nombre", base.get("nombre", did)))
		base["costo"] = int(d_it.get("costo", base.get("costo", 15)))
		base["belleza"] = int(d_it.get("belleza", base.get("belleza", 2)))
		if d_it.has("sprite"):
			base["sprite"] = str(d_it["sprite"])
		if d_it.has("desc"):
			base["desc"] = str(d_it["desc"])
		out[did] = base
	return out


static func pedidos_feria() -> Array[Dictionary]:
	var com: Dictionary = _datos_comerciales()
	var raw: Array = com.get("feria_puestos", [])
	if raw.is_empty():
		return FERIA_PEDIDOS.duplicate(true)
	var fallback_por_id: Dictionary = {}
	for fp in FERIA_PEDIDOS:
		fallback_por_id[str(fp["id"])] = fp
	var out: Array[Dictionary] = []
	for item in raw:
		var it: Dictionary = item
		var pid: String = str(it.get("id", ""))
		var fb: Dictionary = fallback_por_id.get(pid, {})
		var inp_raw: Dictionary = it.get("inputs", fb.get("inputs", {}))
		var inp_int: Dictionary = {}
		for k in inp_raw:
			inp_int[str(k)] = int(inp_raw[k])
		out.append({
			"id": pid,
			"titulo": str(it.get("titulo", fb.get("titulo", pid))),
			"inputs": inp_int,
			"premio": int(it.get("premio", fb.get("premio", 30))),
			"etiqueta": str(it.get("etiqueta", fb.get("etiqueta", ""))),
		})
	return out


static func es_decoracion(item_id: String) -> bool:
	return catalogo_decoraciones().has(item_id)


static func puntos_belleza(d: Dictionary) -> int:
	var cat: Dictionary = catalogo_decoraciones()
	var total: int = 0
	for dec in d.get("relatos", {}).get("decoraciones", []):
		var def_d: Dictionary = cat.get(str((dec as Dictionary).get("id", "")), {})
		total += int(def_d.get("belleza", 0))
	return total


static func valor_decoraciones(d: Dictionary) -> int:
	var cat: Dictionary = catalogo_decoraciones()
	var total: int = 0
	for dec in d.get("relatos", {}).get("decoraciones", []):
		var def_d: Dictionary = cat.get(str((dec as Dictionary).get("id", "")), {})
		total += int(def_d.get("costo", 0))
	return total


static func obtener_pedido_feria(pedido_id: String) -> Dictionary:
	for p in pedidos_feria():
		if str(p["id"]) == pedido_id:
			return p
	return {}


static func resumen_contable(d: Dictionary) -> String:
	var st: Dictionary = d.get("relatos", {}).get("estadisticas", {})
	return "Libro contable · Ingresos acumulados: $R %d · Ventas/Entregas: %d · Cosechas: %d u · Caricias a Pampa: %d ♥" % [
		int(st.get("ingresos_totales", 0)),
		int(st.get("ventas_totales", 0)),
		int(st.get("cosechas_totales", 0)),
		int(st.get("caricias_pampa", 0)),
	]


static func resumen_coleccion(d: Dictionary) -> String:
	var rel: Dictionary = d.get("relatos", {})
	var v_vistos: int = (rel.get("vistos", {}) as Dictionary).size()
	var v_mis: int = (rel.get("misiones_cobradas", {}) as Dictionary).size()
	var v_vis: int = (rel.get("visitas_resueltas", {}) as Dictionary).size()
	var bel: int = puntos_belleza(d)
	var fer: int = int(rel.get("feria_entregas", 0))
	return "Relatos: %d/%d · Visitas: %d/%d · Misiones: %d/%d · Belleza ★%d · Feria: %d" % [
		v_vistos,
		RELATOS.size(),
		v_vis,
		VISITAS_VECINDARIO.size(),
		v_mis,
		MISIONES_ESTACION.size(),
		bel,
		fer,
	]
