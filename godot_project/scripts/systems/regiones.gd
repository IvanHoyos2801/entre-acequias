class_name SistemaRegiones
extends RefCounted

## Gestión de las 6 regiones de Argentina (regions.json), ciclo de estaciones australes,
## Tambo Holando Argentino en Colonia La Espiga (animals.json + recipes.json)
## y puestos regionales productivos en Patagonia, Cuyo, Litoral y Noroeste (v0.5.0).

const ESTACIONES: Array[String] = ["primavera", "verano", "otono", "invierno"]
const NOMBRES_ESTACION: Dictionary = {
	"primavera": "Primavera",
	"verano": "Verano",
	"otono": "Otoño",
	"invierno": "Invierno",
}

const COSTO_HABILITAR_TAMBO: int = 120
const COSTO_FARDO_COOP: int = 4
const PAGO_REMITO_LECHE: int = 10

const DETALLE_REGIONES: Dictionary = {
	"valle": {"especialidad": "Trigo, arveja, girasol, anco, harina y gallinero", "flete_ref": 4, "viaje_min": 30},
	"patagonia": {"especialidad": "Oveja Merino, cabra criolla, lana y queso", "flete_ref": 6, "viaje_min": 45},
	"pampa": {"especialidad": "Tambo Holando Argentino (2 vacas: 4 fardos + 4 agua → 8 leches en 4 h)", "flete_ref": 8, "viaje_min": 60},
	"cuyo": {"especialidad": "Uva Malbec, ajo y aceituna Arauco", "flete_ref": 7, "viaje_min": 50},
	"litoral": {"especialidad": "Yerba mate, mandioca, naranja y miel", "flete_ref": 10, "viaje_min": 75},
	"noa": {"especialidad": "Maíz capia, papa andina, pimentón y azúcar", "flete_ref": 11, "viaje_min": 80},
}

const PUESTOS_IDS: Array[String] = ["patagonia", "cuyo", "litoral", "noa"]

const PUESTOS_REGIONALES: Dictionary = {
	"patagonia": {
		"puesto": "Puesto La Jarilla (3 Merino · 2 cabras)",
		"ciclo": "Esquila y quesería",
		"producto": "Lana y queso",
		"costo_habilitar": 110,
		"costo_insumo": 12,
		"agua": 3,
		"segundos": 7200,
		"salida": 4,
		"precio_u": 15,
		"flete": 6,
	},
	"cuyo": {
		"puesto": "Vista del Parral (Malbec · olivar Arauco)",
		"ciclo": "Vendimia y oliva",
		"producto": "Cajas Malbec/oliva",
		"costo_habilitar": 130,
		"costo_insumo": 16,
		"agua": 4,
		"segundos": 10800,
		"salida": 5,
		"precio_u": 16,
		"flete": 7,
	},
	"litoral": {
		"puesto": "Puerto Lapacho (yerbal · colmenar)",
		"ciclo": "Secadero yerba y miel",
		"producto": "Paquetes yerba/miel",
		"costo_habilitar": 140,
		"costo_insumo": 18,
		"agua": 3,
		"segundos": 10800,
		"salida": 6,
		"precio_u": 15,
		"flete": 10,
	},
	"noa": {
		"puesto": "Quebrada del Molle (capia · papa andina)",
		"ciclo": "Cosecha andina y pimentón",
		"producto": "Bolsas andinas",
		"costo_habilitar": 150,
		"costo_insumo": 20,
		"agua": 4,
		"segundos": 14400,
		"salida": 6,
		"precio_u": 18,
		"flete": 11,
	},
}


static func _puesto_inicial() -> Dictionary:
	return {
		"habilitado": false,
		"activo": false,
		"inicio": 0,
		"fin": 0,
		"salida": 0,
		"stock": 0,
	}


static func estado_inicial() -> Dictionary:
	var puestos: Dictionary = {}
	for pid in PUESTOS_IDS:
		puestos[pid] = _puesto_inicial()
	return {
		"estacion": "primavera",
		"region_seleccionada": "valle",
		"tambo_habilitado": false,
		"vacas_seleccionadas": 2,
		"tambo_activo": false,
		"tambo_inicio": 0,
		"tambo_fin": 0,
		"tambo_salida": 0,
		"puestos": puestos,
	}


static func siguiente_estacion(actual: String) -> String:
	var idx: int = ESTACIONES.find(actual)
	if idx < 0:
		return "primavera"
	return ESTACIONES[(idx + 1) % ESTACIONES.size()]


static func hay_puesto_activo(estado_reg: Dictionary) -> bool:
	var puestos: Dictionary = estado_reg.get("puestos", {})
	for pid in PUESTOS_IDS:
		var p: Dictionary = puestos.get(pid, {})
		if bool(p.get("activo", false)):
			return true
	return false


static func siguiente_evento(estado_reg: Dictionary, limite_t: int) -> int:
	var mejor: int = -1
	if bool(estado_reg.get("tambo_activo", false)):
		var fin: int = int(estado_reg.get("tambo_fin", 0))
		if fin > 0 and fin <= limite_t:
			mejor = fin
	var puestos: Dictionary = estado_reg.get("puestos", {})
	for pid in PUESTOS_IDS:
		var p: Dictionary = puestos.get(pid, {})
		if bool(p.get("activo", false)):
			var pfin: int = int(p.get("fin", 0))
			if pfin > 0 and pfin <= limite_t and (mejor < 0 or pfin < mejor):
				mejor = pfin
	return mejor


static func finalizar_eventos(estado_reg: Dictionary, t_next: int) -> void:
	var puestos: Dictionary = estado_reg.get("puestos", {})
	for pid in PUESTOS_IDS:
		if not puestos.has(pid):
			continue
		var p: Dictionary = puestos[pid]
		if bool(p.get("activo", false)) and int(p.get("fin", 0)) == t_next:
			p["stock"] = int(p.get("stock", 0)) + int(p.get("salida", 0))
			p["activo"] = false
			p["inicio"] = 0
			p["fin"] = 0
			p["salida"] = 0


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "regiones inválidas"}
	var r: Dictionary = raw
	var est: String = str(r.get("estacion", "primavera"))
	if not ESTACIONES.has(est):
		return {"ok": false, "datos": {}, "error": "estación inválida"}

	var puestos_limpios: Dictionary = {}
	var puestos_raw: Variant = r.get("puestos", null)
	if puestos_raw != null and typeof(puestos_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "puestos regionales inválidos"}
	var pr: Dictionary = puestos_raw if typeof(puestos_raw) == TYPE_DICTIONARY else {}
	for pid in PUESTOS_IDS:
		if pr.has(pid):
			if typeof(pr[pid]) != TYPE_DICTIONARY:
				return {"ok": false, "datos": {}, "error": "puesto %s inválido" % pid}
			var pd: Dictionary = pr[pid]
			puestos_limpios[pid] = {
				"habilitado": bool(pd.get("habilitado", false)),
				"activo": bool(pd.get("activo", false)),
				"inicio": maxi(0, int(pd.get("inicio", 0))),
				"fin": maxi(0, int(pd.get("fin", 0))),
				"salida": maxi(0, int(pd.get("salida", 0))),
				"stock": maxi(0, int(pd.get("stock", 0))),
			}
		else:
			puestos_limpios[pid] = _puesto_inicial()

	return {
		"ok": true,
		"datos": {
			"estacion": est,
			"region_seleccionada": str(r.get("region_seleccionada", "valle")),
			"tambo_habilitado": bool(r.get("tambo_habilitado", false)),
			"vacas_seleccionadas": clampi(int(r.get("vacas_seleccionadas", 2)), 0, 2),
			"tambo_activo": bool(r.get("tambo_activo", false)),
			"tambo_inicio": maxi(0, int(r.get("tambo_inicio", 0))),
			"tambo_fin": maxi(0, int(r.get("tambo_fin", 0))),
			"tambo_salida": maxi(0, int(r.get("tambo_salida", 0))),
			"puestos": puestos_limpios,
		},
		"error": "",
	}
