class_name SistemaMaquinaria
extends RefCounted

## Gestión de maquinaria agrícola, potencia en CV, gasoil y mantenimiento (EA-019).
## Contrato: specifications/machinery.md y documentation/01-GDD.md (§19).
## - Exige potencia suficiente (Surco 65 admite 55 CV y rechaza 80 CV sin consumir gasoil).
## - Cada servicio terminado suma 1 uso; al décimo servicio exige revisión (20 min, $R 8).

const USOS_PARA_REVISION: int = 10
const SEG_REVISION: int = 1200 # 20 minutos
const COSTO_REVISION: int = 8
const COSTO_GASOIL_UNIDAD: int = 2

const ACCESORIOS: Dictionary = {
	"sembradora": {"nombre": "Sembradora", "min_cv": 55},
	"enfardadora": {"nombre": "Enfardadora", "min_cv": 80},
	"caja_carga": {"nombre": "Caja de carga", "min_cv": 90},
}


static func estado_inicial(catalogo: Catalogo) -> Dictionary:
	var equipos: Dictionary = {}
	for eq_id in catalogo.tablas.get("machinery", {}):
		equipos[eq_id] = {
			"usos_totales": 0,
			"usos_desde_revision": 0,
			"requiere_revision": false,
			"revision_fin": 0,
		}
	return {
		"gasoil": 10,
		"equipos": equipos,
	}


static func validar_potencia(catalogo: Catalogo, equipo_id: String, cv_requeridos: int) -> Dictionary:
	var def_eq: Dictionary = catalogo.obtener("machinery", equipo_id)
	if def_eq.is_empty():
		return {"ok": false, "motivo": "Equipo desconocido"}
	var pot: int = int(def_eq["power_cv"])
	if pot < cv_requeridos:
		return {
			"ok": false,
			"motivo": "%s (%d CV) no alcanza los %d CV requeridos." % [str(def_eq["name"]), pot, cv_requeridos],
		}
	return {"ok": true, "motivo": "", "power_cv": pot}


static func siguiente_evento(estado_maq: Dictionary, limite_t: int) -> int:
	var mejor: int = -1
	var equipos: Dictionary = estado_maq.get("equipos", {})
	for eq_id in equipos:
		var fin: int = int(equipos[eq_id].get("revision_fin", 0))
		if fin > 0 and fin <= limite_t:
			if mejor < 0 or fin < mejor:
				mejor = fin
	return mejor


static func procesar_en_instante(estado_maq: Dictionary, t_actual: int) -> void:
	var equipos: Dictionary = estado_maq.get("equipos", {})
	for eq_id in equipos:
		var eq: Dictionary = equipos[eq_id]
		if int(eq.get("revision_fin", 0)) == t_actual and t_actual > 0:
			eq["revision_fin"] = 0
			eq["usos_desde_revision"] = 0
			eq["requiere_revision"] = false


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "maquinaria inválida"}
	var m: Dictionary = raw
	var gasoil: int = int(m.get("gasoil", 0))
	if gasoil < 0:
		return {"ok": false, "datos": {}, "error": "gasoil negativo"}
	var eq_raw: Variant = m.get("equipos", {})
	if typeof(eq_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "maquinaria.equipos inválido"}
	var eq_out: Dictionary = {}
	for k in eq_raw:
		var item: Variant = eq_raw[k]
		if typeof(item) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "equipo inválido"}
		eq_out[str(k)] = {
			"usos_totales": maxi(0, int(item.get("usos_totales", 0))),
			"usos_desde_revision": maxi(0, int(item.get("usos_desde_revision", 0))),
			"requiere_revision": bool(item.get("requiere_revision", false)),
			"revision_fin": maxi(0, int(item.get("revision_fin", 0))),
		}
	return {"ok": true, "datos": {"gasoil": gasoil, "equipos": eq_out}, "error": ""}
