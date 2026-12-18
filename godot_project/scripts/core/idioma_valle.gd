class_name IdiomaValle
extends RefCounted

## Gestor de localización ES-AR / EN de Entre Acequias (v4.0.0 · Estándar Comercial).
## Carga res://data/traducciones.json y registra Translation reales en TranslationServer
## para habilitar tr() nativo y cambio de idioma en caliente sin reiniciar.

const RUTA_TRADUCCIONES: String = "res://data/traducciones.json"
const IDIOMAS_SOPORTADOS: Array[String] = ["es", "en"]

static var _cargado: bool = false
static var _mapa: Dictionary = {}
static var _idioma_actual: String = "es"


static func inicializar(idioma_inicial: String = "es") -> void:
	if not _cargado:
		_cargar_desde_json()
	establecer_idioma(idioma_inicial)


static func _cargar_desde_json() -> void:
	_mapa.clear()
	if not FileAccess.file_exists(RUTA_TRADUCCIONES):
		return
	var raw: String = FileAccess.get_file_as_string(RUTA_TRADUCCIONES)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var strings: Dictionary = (parsed as Dictionary).get("strings", {})
	var tr_es := Translation.new()
	tr_es.locale = "es"
	var tr_en := Translation.new()
	tr_en.locale = "en"
	for clave in strings.keys():
		var k: String = str(clave)
		var entrada: Dictionary = strings[clave]
		var txt_es: String = str(entrada.get("es", k))
		var txt_en: String = str(entrada.get("en", txt_es))
		_mapa[k] = {"es": txt_es, "en": txt_en}
		tr_es.add_message(k, txt_es)
		tr_en.add_message(k, txt_en)
	TranslationServer.add_translation(tr_es)
	TranslationServer.add_translation(tr_en)
	_cargado = true


static func establecer_idioma(idioma: String) -> String:
	if not _cargado:
		_cargar_desde_json()
	var loc: String = idioma.strip_edges().to_lower()
	if loc.begins_with("en"):
		loc = "en"
	else:
		loc = "es"
	_idioma_actual = loc
	TranslationServer.set_locale(loc)
	return _idioma_actual


static func obtener_idioma() -> String:
	return _idioma_actual


static func alternar_idioma() -> String:
	return establecer_idioma("en" if _idioma_actual == "es" else "es")


static func t(clave: String, fallback: String = "") -> String:
	if not _cargado:
		_cargar_desde_json()
	var trad: String = TranslationServer.translate(clave)
	if trad != clave and not trad.is_empty():
		return trad
	if _mapa.has(clave):
		var ent: Dictionary = _mapa[clave]
		return str(ent.get(_idioma_actual, ent.get("es", fallback if not fallback.is_empty() else clave)))
	return fallback if not fallback.is_empty() else clave


static func total_claves() -> int:
	if not _cargado:
		_cargar_desde_json()
	return _mapa.size()
