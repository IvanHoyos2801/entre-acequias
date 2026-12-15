class_name RegistroHito6
extends RefCounted

## Registrador local (sin red) de métricas observables del Hito 6 del Roadmap:
## tiempo a primera siembra, primer molino, primera entrega al club, delegación en Luz,
## gallinero, mapa regional, eventos y Bolsa D2. Se guarda en user://hito6_sesion.json.

const RUTA_INFORME: String = "user://hito6_sesion.json"

var inicio_unix: int = 0
var seg_primera_siembra: int = -1
var seg_primer_molino: int = -1
var seg_primera_entrega: int = -1
var uso_luz: bool = false
var construyo_gallinero: bool = false
var abrio_mapa: bool = false
var abrio_eventos: bool = false
var abrio_bolsa_d2: bool = false


func _init() -> void:
	inicio_unix = int(Time.get_unix_time_from_system())


func marcar(hito: String, ahora_unix: int = -1) -> void:
	var t: int = ahora_unix if ahora_unix >= 0 else int(Time.get_unix_time_from_system())
	var delta: int = maxi(0, t - inicio_unix)
	match hito:
		"siembra":
			if seg_primera_siembra < 0:
				seg_primera_siembra = delta
		"molino":
			if seg_primer_molino < 0:
				seg_primer_molino = delta
		"entrega":
			if seg_primera_entrega < 0:
				seg_primera_entrega = delta
		"luz":
			uso_luz = true
		"gallinero":
			construyo_gallinero = true
		"mapa":
			abrio_mapa = true
		"eventos":
			abrio_eventos = true
		"bolsa_d2":
			abrio_bolsa_d2 = true


func a_diccionario() -> Dictionary:
	return {
		"inicio_unix": inicio_unix,
		"seg_primera_siembra": seg_primera_siembra,
		"seg_primer_molino": seg_primer_molino,
		"seg_primera_entrega": seg_primera_entrega,
		"uso_luz": uso_luz,
		"construyo_gallinero": construyo_gallinero,
		"abrio_mapa": abrio_mapa,
		"abrio_eventos": abrio_eventos,
		"abrio_bolsa_d2": abrio_bolsa_d2,
	}


func resumen_texto() -> String:
	var s_siem: String = ("%d s" % seg_primera_siembra) if seg_primera_siembra >= 0 else "pendiente"
	var s_mol: String = ("%d s" % seg_primer_molino) if seg_primer_molino >= 0 else "pendiente"
	var s_ent: String = ("%d s" % seg_primera_entrega) if seg_primera_entrega >= 0 else "pendiente"
	return "Hito 6 · 1ª siembra: %s · Molino: %s · Club: %s · Luz:%s · Mapa:%s · Bolsa:%s" % [
		s_siem, s_mol, s_ent,
		("Sí" if uso_luz else "No"),
		("Sí" if abrio_mapa else "No"),
		("Sí" if abrio_bolsa_d2 else "No"),
	]


func exportar_informe(ruta: String = RUTA_INFORME) -> bool:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(a_diccionario(), "  ", true))
	f.close()
	return true
