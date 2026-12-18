class_name AjustesUsuario
extends RefCounted

## Persistencia independiente de preferencias de accesibilidad y audio del jugador.
## Se guarda separado de la partida (la_chacra_v2.dat) para que "Nueva partida"
## nunca borre la escala de interfaz, movimiento reducido ni el volumen elegido.

const RUTA_AJUSTES: String = "user://ajustes_usuario.cfg"
const SECCION: String = "preferencias"
const SECCION_CONTROLES: String = "controles"


static func cargar(ruta: String = RUTA_AJUSTES) -> Dictionary:
	var res := {
		"escala_ui": 1.0,
		"movimiento_reducido": false,
		"volumen_pct": 70,
		"idioma": "es",
		"remapeos": {},
	}
	if not FileAccess.file_exists(ruta):
		return res
	var cfg := ConfigFile.new()
	if cfg.load(ruta) != OK:
		return res
	res["escala_ui"] = clampf(float(cfg.get_value(SECCION, "escala_ui", 1.0)), 1.0, 1.5)
	res["movimiento_reducido"] = bool(cfg.get_value(SECCION, "movimiento_reducido", false))
	res["volumen_pct"] = clampi(int(cfg.get_value(SECCION, "volumen_pct", 70)), 0, 100)
	var idm: String = str(cfg.get_value(SECCION, "idioma", "es")).strip_edges().to_lower()
	res["idioma"] = "en" if idm.begins_with("en") else "es"
	var rem: Dictionary = {}
	if cfg.has_section(SECCION_CONTROLES):
		for k in cfg.get_section_keys(SECCION_CONTROLES):
			var v: int = int(cfg.get_value(SECCION_CONTROLES, k, 0))
			if v > 0:
				rem[str(k)] = v
	res["remapeos"] = rem
	return res


static func guardar(
	escala_ui: float,
	mov_reducido: bool,
	volumen_pct: int,
	ruta: String = RUTA_AJUSTES,
	idioma: String = "",
	remapeos: Dictionary = {}
) -> bool:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(ruta):
		cfg.load(ruta)
	cfg.set_value(SECCION, "escala_ui", clampf(escala_ui, 1.0, 1.5))
	cfg.set_value(SECCION, "movimiento_reducido", mov_reducido)
	cfg.set_value(SECCION, "volumen_pct", clampi(volumen_pct, 0, 100))
	if not idioma.is_empty():
		cfg.set_value(SECCION, "idioma", "en" if idioma.to_lower().begins_with("en") else "es")
	if not remapeos.is_empty():
		for k in remapeos.keys():
			cfg.set_value(SECCION_CONTROLES, str(k), int(remapeos[k]))
	return cfg.save(ruta) == OK
