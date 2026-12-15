class_name SistemaEventos
extends RefCounted

## Gestión de los eventos oficiales del catálogo events.json:
## - Fiesta de la Acequia (acequia, 604800 s / 7 días): 3 hitos comunitarios de entrega única.
## - Copa Nacional de Productores (copa, 86400 s / 24 h): ronda cronometrada con puntaje y récord.
## - Clima visual del Valle (despejado, brisa, lluvia, helada) sin alterar las reglas base de pruebas.

const CLIMAS_VALIDOS: Array[String] = ["despejado", "brisa", "lluvia", "helada"]
const NOMBRES_CLIMA: Dictionary = {
	"despejado": "Despejado",
	"brisa": "Brisa del valle",
	"lluvia": "Lluvia mansa",
	"helada": "Helada suave",
}

const HITOS_ACEQUIA: Dictionary = {
	"hito_harina": {"nombre": "Empanadas de bienvenida", "producto": "harina", "cantidad": 2, "puntos": 25, "premio": 18},
	"hito_huevo": {"nombre": "Torta de la colonia", "producto": "huevo", "cantidad": 3, "puntos": 30, "premio": 15},
	"hito_pan": {"nombre": "Mesa larga del valle", "producto": "pan", "cantidad": 3, "puntos": 45, "premio": 30},
}


static func estado_inicial() -> Dictionary:
	return {
		"clima": "despejado",
		"acequia_activa": false,
		"acequia_inicio": 0,
		"acequia_fin": 0,
		"acequia_puntos": 0,
		"acequia_hitos": {},
		"medallas_acequia": 0,
		"copa_activa": false,
		"copa_inicio": 0,
		"copa_fin": 0,
		"copa_puntos": 0,
		"copa_record": 0,
		"copa_rondas": 0,
	}


static func siguiente_clima(actual: String) -> String:
	var idx: int = CLIMAS_VALIDOS.find(actual)
	if idx < 0:
		return "despejado"
	return CLIMAS_VALIDOS[(idx + 1) % CLIMAS_VALIDOS.size()]


static func hay_evento_activo(ev: Dictionary) -> bool:
	return bool(ev.get("acequia_activa", false)) or bool(ev.get("copa_activa", false))


static func siguiente_evento(ev: Dictionary, limite_t: int) -> int:
	var mejor: int = -1
	if bool(ev.get("acequia_activa", false)):
		var fa: int = int(ev.get("acequia_fin", 0))
		if fa > 0 and fa <= limite_t:
			mejor = fa
	if bool(ev.get("copa_activa", false)):
		var fc: int = int(ev.get("copa_fin", 0))
		if fc > 0 and fc <= limite_t and (mejor < 0 or fc < mejor):
			mejor = fc
	return mejor


static func finalizar_eventos(ev: Dictionary, t_next: int) -> void:
	if bool(ev.get("acequia_activa", false)) and int(ev.get("acequia_fin", 0)) == t_next:
		ev["acequia_activa"] = false
		ev["acequia_inicio"] = 0
		ev["acequia_fin"] = 0
		if int(ev.get("acequia_puntos", 0)) >= 100:
			ev["medallas_acequia"] = int(ev.get("medallas_acequia", 0)) + 1
	if bool(ev.get("copa_activa", false)) and int(ev.get("copa_fin", 0)) == t_next:
		var pts: int = int(ev.get("copa_puntos", 0))
		if pts > int(ev.get("copa_record", 0)):
			ev["copa_record"] = pts
		ev["copa_rondas"] = int(ev.get("copa_rondas", 0)) + 1
		ev["copa_activa"] = false
		ev["copa_inicio"] = 0
		ev["copa_fin"] = 0


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "eventos inválidos"}
	var e: Dictionary = raw
	var clima: String = str(e.get("clima", "despejado"))
	if not CLIMAS_VALIDOS.has(clima):
		return {"ok": false, "datos": {}, "error": "clima inválido"}
	var hitos_raw: Variant = e.get("acequia_hitos", {})
	if typeof(hitos_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "hitos de acequia inválidos"}
	var hitos_limpios: Dictionary = {}
	for k in (hitos_raw as Dictionary):
		if HITOS_ACEQUIA.has(str(k)):
			hitos_limpios[str(k)] = bool((hitos_raw as Dictionary)[k])
	return {
		"ok": true,
		"datos": {
			"clima": clima,
			"acequia_activa": bool(e.get("acequia_activa", false)),
			"acequia_inicio": maxi(0, int(e.get("acequia_inicio", 0))),
			"acequia_fin": maxi(0, int(e.get("acequia_fin", 0))),
			"acequia_puntos": maxi(0, int(e.get("acequia_puntos", 0))),
			"acequia_hitos": hitos_limpios,
			"medallas_acequia": maxi(0, int(e.get("medallas_acequia", 0))),
			"copa_activa": bool(e.get("copa_activa", false)),
			"copa_inicio": maxi(0, int(e.get("copa_inicio", 0))),
			"copa_fin": maxi(0, int(e.get("copa_fin", 0))),
			"copa_puntos": maxi(0, int(e.get("copa_puntos", 0))),
			"copa_record": maxi(0, int(e.get("copa_record", 0))),
			"copa_rondas": maxi(0, int(e.get("copa_rondas", 0))),
		},
		"error": "",
	}
