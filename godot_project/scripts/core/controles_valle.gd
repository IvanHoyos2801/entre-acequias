class_name ControlesValle
extends RefCounted

## Gestor de InputMap, Gamepad (Steam Deck / Xbox / PS) y remapeo de teclas (v4.0.0).
## Registra acciones semánticas en InputMap manteniendo 100% compatibilidad con teclado y mouse.

const ACCIONES_DEFECTO: Dictionary = {
	"ea_cam_izq": {"teclas": [KEY_A, KEY_LEFT], "joy_axis": JOY_AXIS_LEFT_X, "joy_axis_val": -1.0},
	"ea_cam_der": {"teclas": [KEY_D, KEY_RIGHT], "joy_axis": JOY_AXIS_LEFT_X, "joy_axis_val": 1.0},
	"ea_cam_arriba": {"teclas": [KEY_W, KEY_UP], "joy_axis": JOY_AXIS_LEFT_Y, "joy_axis_val": -1.0},
	"ea_cam_abajo": {"teclas": [KEY_S, KEY_DOWN], "joy_axis": JOY_AXIS_LEFT_Y, "joy_axis_val": 1.0},
	"ea_zoom_in": {"teclas": [KEY_EQUAL, KEY_KP_ADD], "joy_axis": JOY_AXIS_TRIGGER_RIGHT, "joy_axis_val": 1.0},
	"ea_zoom_out": {"teclas": [KEY_MINUS, KEY_KP_SUBTRACT], "joy_axis": JOY_AXIS_TRIGGER_LEFT, "joy_axis_val": 1.0},
	"ea_girar_izq": {"teclas": [KEY_Q], "joy_btn": JOY_BUTTON_LEFT_SHOULDER},
	"ea_girar_der": {"teclas": [KEY_G], "joy_btn": JOY_BUTTON_RIGHT_SHOULDER},
	"ea_parcela_1": {"teclas": [KEY_1], "joy_btn": JOY_BUTTON_DPAD_LEFT},
	"ea_parcela_2": {"teclas": [KEY_2], "joy_btn": JOY_BUTTON_DPAD_RIGHT},
	"ea_parcela_3": {"teclas": [KEY_3]},
	"ea_taller": {"teclas": [KEY_T], "joy_btn": JOY_BUTTON_Y},
	"ea_mapa": {"teclas": [KEY_M], "joy_btn": JOY_BUTTON_X},
	"ea_eventos": {"teclas": [KEY_E], "joy_btn": JOY_BUTTON_DPAD_DOWN},
	"ea_bolsa": {"teclas": [KEY_B]},
	"ea_plan": {"teclas": [KEY_P]},
	"ea_diario": {"teclas": [KEY_F1], "joy_btn": JOY_BUTTON_BACK},
	"ea_franja": {"teclas": [KEY_F]},
	"ea_luz": {"teclas": [KEY_L], "joy_btn": JOY_BUTTON_DPAD_UP},
	"ea_postal": {"teclas": [KEY_K], "joy_btn": JOY_BUTTON_RIGHT_STICK},
	"ea_mute": {"teclas": [KEY_N]},
	"ea_rotar_obra": {"teclas": [KEY_R]},
	"ea_centrar": {"teclas": [KEY_SPACE], "joy_btn": JOY_BUTTON_LEFT_STICK},
	"ea_confirmar": {"teclas": [KEY_ENTER, KEY_KP_ENTER], "joy_btn": JOY_BUTTON_A},
	"ea_cancelar": {"teclas": [KEY_ESCAPE], "joy_btn": JOY_BUTTON_B},
}

const ACCIONES_REMAPEABLES: Array[Dictionary] = [
	{"id": "ea_taller", "nombre": "Taller"},
	{"id": "ea_mapa", "nombre": "Mapa"},
	{"id": "ea_eventos", "nombre": "Eventos"},
	{"id": "ea_luz", "nombre": "Luz día"},
	{"id": "ea_mute", "nombre": "Silenciar"},
]

static var _remapeos_activos: Dictionary = {}


static func registrar_acciones(remapeos: Dictionary = {}) -> void:
	_remapeos_activos = remapeos.duplicate()
	for accion in ACCIONES_DEFECTO.keys():
		var nom: String = str(accion)
		if not InputMap.has_action(nom):
			InputMap.add_action(nom, 0.22)
		else:
			InputMap.action_erase_events(nom)
		var def: Dictionary = ACCIONES_DEFECTO[accion]
		if _remapeos_activos.has(nom) and int(_remapeos_activos[nom]) > 0:
			var ev_custom := InputEventKey.new()
			ev_custom.keycode = int(_remapeos_activos[nom]) as Key
			InputMap.action_add_event(nom, ev_custom)
		else:
			for kc in def.get("teclas", []):
				var ev_k := InputEventKey.new()
				ev_k.keycode = int(kc) as Key
				InputMap.action_add_event(nom, ev_k)
		if def.has("joy_btn"):
			var ev_jb := InputEventJoypadButton.new()
			ev_jb.button_index = int(def["joy_btn"]) as JoyButton
			InputMap.action_add_event(nom, ev_jb)
		if def.has("joy_axis"):
			var ev_jm := InputEventJoypadMotion.new()
			ev_jm.axis = int(def["joy_axis"]) as JoyAxis
			ev_jm.axis_value = float(def.get("joy_axis_val", 1.0))
			InputMap.action_add_event(nom, ev_jm)


static func remapear_tecla(accion: String, nuevo_keycode: int) -> bool:
	if not ACCIONES_DEFECTO.has(accion) or nuevo_keycode <= 0:
		return false
	if nuevo_keycode == KEY_ESCAPE:
		return false
	var previa: int = tecla_actual(accion)
	var colision: String = accion_para_tecla(nuevo_keycode)
	if not colision.is_empty() and colision != accion:
		# v5.0.0 (CTRL-02): resolver colisión intercambiando la tecla previa para evitar duplicados silenciosos
		if previa > 0 and previa != nuevo_keycode:
			_remapeos_activos[colision] = previa
	_remapeos_activos[accion] = nuevo_keycode
	registrar_acciones(_remapeos_activos)
	return true


static func restaurar_defecto() -> void:
	_remapeos_activos.clear()
	registrar_acciones({})


static func obtener_remapeos() -> Dictionary:
	return _remapeos_activos.duplicate()


static func tecla_actual(accion: String) -> int:
	if _remapeos_activos.has(accion):
		return int(_remapeos_activos[accion])
	var def: Dictionary = ACCIONES_DEFECTO.get(accion, {})
	var teclas: Array = def.get("teclas", [])
	return int(teclas[0]) if not teclas.is_empty() else 0


static func etiqueta_tecla(accion: String) -> String:
	var kc: int = tecla_actual(accion)
	if kc <= 0:
		return "-"
	return OS.get_keycode_string(kc as Key)


static func accion_para_tecla(keycode: int) -> String:
	for accion in ACCIONES_DEFECTO.keys():
		var nom: String = str(accion)
		if _remapeos_activos.has(nom):
			if int(_remapeos_activos[nom]) == keycode:
				return nom
		else:
			var teclas: Array = ACCIONES_DEFECTO[accion].get("teclas", [])
			if teclas.has(keycode):
				return nom
	return ""


static func accion_para_evento_joypad(event: InputEvent) -> String:
	if not (event is InputEventJoypadButton):
		return ""
	var btn: int = int((event as InputEventJoypadButton).button_index)
	if btn == JOY_BUTTON_START:
		return "ea_cancelar"
	for accion in ACCIONES_DEFECTO.keys():
		var def: Dictionary = ACCIONES_DEFECTO[accion]
		if def.has("joy_btn") and int(def["joy_btn"]) == btn:
			return str(accion)
	return ""
