class_name RigPersonaje
extends RefCounted

## Motor de animación esqueletal 2D por capas articuladas a 60 FPS (v4.5.0).
## Reconstruye las ilustraciones HD desde assets/rigs_hd/rigs_manifest.json y anima
## independientemente piernas, brazos/herramientas, torso (respiración), cabeza (seguimiento + parpadeo real)
## y en Pampa la cola peluda, 4 patas en trote diagonal cuadrúpedo, respiración y cabeza curiosa.

const RUTA_MANIFEST: String = "res://assets/rigs_hd/rigs_manifest.json"
const DIR_RIGS: String = "res://assets/rigs_hd/"

static var _cargado: bool = false
static var _manifest: Dictionary = {}
static var _texturas: Dictionary = {} # nombre_archivo -> Texture2D


static func asegurar_cargado() -> bool:
	if _cargado:
		return not _manifest.is_empty()
	_cargado = true
	if not FileAccess.file_exists(RUTA_MANIFEST):
		return false
	var f := FileAccess.open(RUTA_MANIFEST, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_manifest = parsed as Dictionary
	for rig_id in _manifest.keys():
		var rig: Dictionary = _manifest[rig_id]
		var parts: Dictionary = rig.get("parts", {})
		for pk in parts.keys():
			var fname: String = str((parts[pk] as Dictionary).get("file", ""))
			if not fname.is_empty() and not _texturas.has(fname):
				var ruta := DIR_RIGS + fname
				if ResourceLoader.exists(ruta):
					_texturas[fname] = load(ruta)
	return not _manifest.is_empty()


static func tiene_rig(rig_id: String) -> bool:
	asegurar_cargado()
	return _manifest.has(rig_id)


static func total_capas_cargadas() -> int:
	asegurar_cargado()
	return _texturas.size()


static func _dibujar_pieza(
	canvas: CanvasItem,
	pieza: Dictionary,
	base_top_left: Vector2,
	esc_mundo: float,
	dx_canvas: float,
	dy_canvas: float,
	rot_rad: float,
	scale_pieza: Vector2,
	flip_x: float,
	canvas_w: float,
	tinte: Color
) -> void:
	var fname: String = str(pieza.get("file", ""))
	var tex: Texture2D = _texturas.get(fname, null)
	if tex == null:
		return
	var piv: Array = pieza.get("pivot", [0.0, 0.0])
	var off: Array = pieza.get("offset", [0.0, 0.0])
	var sz: Array = pieza.get("size", [tex.get_width(), tex.get_height()])
	var px: float = float(piv[0]) + dx_canvas
	var py: float = float(piv[1]) + dy_canvas
	# En caso de flip_x == -1 (ej. Pampa mirando al otro lado), reflejar respecto al centro horizontal del canvas
	var pos_mundo: Vector2
	if flip_x < 0.0:
		var px_f: float = canvas_w - px
		pos_mundo = base_top_left + Vector2(px_f * esc_mundo, py * esc_mundo)
		canvas.draw_set_transform(pos_mundo, -rot_rad, Vector2(-scale_pieza.x * esc_mundo, scale_pieza.y * esc_mundo))
	else:
		pos_mundo = base_top_left + Vector2(px * esc_mundo, py * esc_mundo)
		canvas.draw_set_transform(pos_mundo, rot_rad, Vector2(scale_pieza.x * esc_mundo, scale_pieza.y * esc_mundo))
	canvas.draw_texture_rect(tex, Rect2(float(off[0]), float(off[1]), float(sz[0]), float(sz[1])), false, tinte)


static func dibujar_humano(
	canvas: CanvasItem,
	rig_id: String,
	origen_pies: Vector2,
	alto_mundo: float,
	params: Dictionary = {}
) -> bool:
	if not tiene_rig(rig_id):
		return false
	var rig: Dictionary = _manifest[rig_id]
	var parts: Dictionary = rig.get("parts", {})
	var canvas_sz: Array = rig.get("canvas", [64, 128])
	var cw: float = maxf(1.0, float(canvas_sz[0]))
	var ch: float = maxf(1.0, float(canvas_sz[1]))
	var esc_extra: Vector2 = params.get("escala_extra", Vector2.ONE)
	var esc_m: float = (alto_mundo / ch) * esc_extra.y
	var base_tl := origen_pies + Vector2(-cw * 0.5 * esc_m, -ch * esc_m)

	var reducido: bool = bool(params.get("movimiento_reducido", false))
	var t: float = 0.0 if reducido else float(params.get("tiempo", 0.0))
	var caminando: bool = (not reducido) and bool(params.get("caminando", false))
	var fase: float = float(params.get("fase_paso", 0.0))
	var actuando: bool = (not reducido) and bool(params.get("actuando", false))
	var prog_a: float = clampf(float(params.get("prog_accion", 0.0)), 0.0, 1.0)
	var oficio: String = str(params.get("oficio", "granjero"))
	var tinte: Color = params.get("tinte", Color.WHITE)
	var arm_mode: String = str(rig.get("arm_mode", "sides"))
	var es_perfil: bool = (rig_id == "avatar_e" or rig_id == "avatar_o")
	var signo_dir: float = -1.0 if rig_id == "avatar_o" else 1.0

	# Variables cinemáticas por extremidad (en coordenadas del canvas de ~128 px)
	var leg_l_rot: float = 0.0
	var leg_r_rot: float = 0.0
	var leg_l_dy: float = 0.0
	var leg_r_dy: float = 0.0
	var leg_scale_y: float = 1.0

	var torso_dy: float = 0.0
	var torso_rot: float = 0.0
	var torso_scale := Vector2.ONE

	var arm_l_rot: float = 0.0
	var arm_r_rot: float = 0.0
	var arm_l_dx: float = 0.0
	var arm_l_dy: float = 0.0
	var arm_r_dy: float = 0.0

	var head_rot: float = 0.0
	var head_dy: float = 0.0
	var parpadeando: bool = false

	if not reducido:
		# Parpadeo orgánico desfasado por personaje (cada ~3.6 s durante 0.15 s)
		var desfase_p: float = float(params.get("fase_parpadeo", 0.0))
		var ciclo_p: float = fmod(t + desfase_p, 3.8)
		parpadeando = (ciclo_p >= 3.64) and parts.has("head_blink")

		if actuando:
			# Acción agrícola real: agacha ligeramente, brazos trabajan en arco rítmico, cabeza enfoca abajo
			var golpe: float = sin(prog_a * PI * 4.0)
			leg_scale_y = 0.96 - absf(golpe) * 0.03
			torso_dy = 3.2 + absf(golpe) * 2.6
			torso_rot = (0.10 + golpe * 0.08) * signo_dir
			arm_l_rot = -0.35 + golpe * 0.42
			arm_r_rot = 0.32 - golpe * 0.48
			arm_l_dy = torso_dy + 1.5
			arm_r_dy = torso_dy + 1.5
			head_dy = torso_dy + 1.0
			head_rot = 0.09 + golpe * 0.05
		elif caminando:
			# Ciclo de marcha humano realista a 60 FPS:
			# - Piernas alternan desde cadera + elevación en arco cuando avanza la bota
			# - Torso rebota a doble frecuencia (2 pasos por ciclo)
			# - Brazos en contrafase natural respecto a las piernas
			# - Cabeza con seguimiento secundario retardado (-0.55 rad)
			var s_p: float = sin(fase)
			var c_p: float = cos(fase)
			var amp_leg: float = 0.34 if es_perfil else (0.16 if arm_mode == "front_prop" else 0.22)
			leg_l_rot = s_p * amp_leg
			leg_r_rot = -s_p * amp_leg
			leg_l_dy = -maxf(0.0, c_p) * (6.2 if es_perfil else 4.8)
			leg_r_dy = -maxf(0.0, -c_p) * (6.2 if es_perfil else 4.8)

			var bob: float = -absf(s_p) * 3.8
			torso_dy = bob
			torso_rot = (0.045 * signo_dir if es_perfil else 0.0) + s_p * 0.035
			torso_scale = Vector2(1.0 - absf(s_p) * 0.018, 1.0 + absf(s_p) * 0.025)

			var amp_arm: float = 0.42 if es_perfil else 0.28
			arm_l_rot = -s_p * amp_arm
			arm_r_rot = s_p * amp_arm
			arm_l_dy = bob
			arm_r_dy = bob

			head_dy = -absf(sin(fase - 0.45)) * 3.4
			head_rot = sin(fase - 0.55) * 0.055
		else:
			# Reposo orgánico ("breathing idle"): pies 100% clavados al suelo!
			var resp: float = sin(t * 2.15)
			var resp_ret: float = sin(t * 2.15 - 0.55)
			torso_dy = -resp * 1.35
			torso_scale = Vector2(1.0 + resp * 0.014, 1.0 + resp * 0.022)
			head_dy = -resp_ret * 1.65
			head_rot = sin(t * 1.1 - 0.4) * 0.048

			# Animaciones de oficio específicas para cada integrante del equipo
			match oficio:
				"ramiro":
					# Golpea suavemente la llave inglesa sobre el hombro con pausas naturales
					var pulso_r: float = maxf(0.0, sin(t * 1.2))
					arm_l_rot = sin(t * 5.2) * 0.16 * pulso_r - 0.04
					arm_l_dy = torso_dy
					arm_r_rot = -resp_ret * 0.04
					arm_r_dy = torso_dy
				"luz":
					# Mece suavemente el canasto de cosecha mientras observa las parcelas
					arm_l_rot = sin(t * 2.4) * 0.09
					arm_l_dy = torso_dy + sin(t * 2.4 - 0.4) * 1.2
					arm_r_rot = -sin(t * 2.15 - 0.5) * 0.055
					arm_r_dy = torso_dy
				"malena":
					# Acuna la hogaza de pan casero con orgullo y asiente alegre
					arm_l_dy = torso_dy + sin(t * 2.6) * 2.0
					arm_l_rot = sin(t * 1.3) * 0.055
					head_rot = sin(t * 1.6) * 0.065
				"nadia":
					# Escribe en su libreta de campo en ráfagas y levanta la vista para observar
					var escribiendo: float = 1.0 if fmod(t, 4.2) < 2.6 else 0.0
					arm_l_dx = sin(t * 9.5) * 1.1 * escribiendo
					arm_l_dy = torso_dy + cos(t * 9.5) * 0.8 * escribiendo
					arm_l_rot = sin(t * 4.8) * 0.035 * escribiendo
					head_rot = (0.06 + sin(t * 3.2) * 0.025) if escribiendo > 0.5 else (-0.04 + sin(t * 1.3) * 0.04)
				_:
					# Protagonista / visitante: balanceo natural de brazos acompañando la respiración
					arm_l_rot = resp_ret * 0.055
					arm_r_rot = -resp_ret * 0.055
					arm_l_dy = torso_dy
					arm_r_dy = torso_dy

	# Dibujo en Z-order anatómico exacto:
	# 1. Pierna trasera y delantera
	var leg_back: String = "leg_l"
	var leg_front: String = "leg_r"
	if caminando and sin(fase) > 0.0:
		leg_back = "leg_r"
		leg_front = "leg_l"
	for lk in [leg_back, leg_front]:
		if parts.has(lk):
			var lr: float = leg_l_rot if lk == "leg_l" else leg_r_rot
			var ldy: float = leg_l_dy if lk == "leg_l" else leg_r_dy
			_dibujar_pieza(canvas, parts[lk], base_tl, esc_m, 0.0, ldy, lr, Vector2(1.0, leg_scale_y), 1.0, cw, tinte)

	# 2. Brazo trasero (en perfil) antes del torso
	if arm_mode == "sides" and es_perfil and parts.has("arm_l"):
		var b_back: String = "arm_r" if rig_id == "avatar_o" else "arm_l"
		if parts.has(b_back):
			var br: float = arm_l_rot if b_back == "arm_l" else arm_r_rot
			var bdy: float = arm_l_dy if b_back == "arm_l" else arm_r_dy
			_dibujar_pieza(canvas, parts[b_back], base_tl, esc_m, 0.0, bdy, br, Vector2.ONE, 1.0, cw, tinte)

	# 3. Torso (con respiración independiente)
	if parts.has("torso"):
		_dibujar_pieza(canvas, parts["torso"], base_tl, esc_m, 0.0, torso_dy, torso_rot, torso_scale, 1.0, cw, tinte)

	# 4. Brazos laterales (cuando no es perfil trasero)
	if arm_mode == "sides":
		for ak in ["arm_l", "arm_r"]:
			if es_perfil and ((rig_id == "avatar_e" and ak == "arm_l") or (rig_id == "avatar_o" and ak == "arm_r")):
				continue
			if parts.has(ak):
				var ar: float = arm_l_rot if ak == "arm_l" else arm_r_rot
				var ady: float = arm_l_dy if ak == "arm_l" else arm_r_dy
				_dibujar_pieza(canvas, parts[ak], base_tl, esc_m, 0.0, ady, ar, Vector2.ONE, 1.0, cw, tinte)
	elif arm_mode == "ramiro" or arm_mode == "luz":
		if parts.has("arm_r"):
			_dibujar_pieza(canvas, parts["arm_r"], base_tl, esc_m, 0.0, arm_r_dy, arm_r_rot, Vector2.ONE, 1.0, cw, tinte)

	# 5. Cabeza (normal o con parpadeo real)
	var head_key: String = "head_blink" if (parpadeando and parts.has("head_blink")) else "head"
	if parts.has(head_key):
		_dibujar_pieza(canvas, parts[head_key], base_tl, esc_m, 0.0, head_dy, head_rot, Vector2.ONE, 1.0, cw, tinte)

	# 6. Brazo delantero con herramienta / canasto / pan / libreta encima del torso
	if (arm_mode == "front_prop" or arm_mode == "ramiro" or arm_mode == "luz") and parts.has("arm_l"):
		_dibujar_pieza(canvas, parts["arm_l"], base_tl, esc_m, arm_l_dx, arm_l_dy, arm_l_rot, Vector2.ONE, 1.0, cw, tinte)

	# 7. Herramienta agrícola visible al actuar (azada de madera/hierro siguiendo el brazo)
	if actuando:
		var g_h: float = sin(prog_a * PI * 4.0)
		canvas.draw_set_transform(origen_pies + Vector2(10.0 * signo_dir, -alto_mundo * 0.42), (-0.45 + g_h * 0.72) * signo_dir, Vector2.ONE)
		canvas.draw_line(Vector2(-4.0, 2.0), Vector2(18.0 * signo_dir, 14.0), Color("8c5a32"), 2.4)
		canvas.draw_line(Vector2(14.0 * signo_dir, 10.0), Vector2(21.0 * signo_dir, 18.0), Color("b8c2c8"), 3.0)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func dibujar_pampa(
	canvas: CanvasItem,
	origen_pies: Vector2,
	alto_mundo: float,
	params: Dictionary = {}
) -> bool:
	if not tiene_rig("pet_pampa"):
		return false
	var rig: Dictionary = _manifest["pet_pampa"]
	var parts: Dictionary = rig.get("parts", {})
	var canvas_sz: Array = rig.get("canvas", [96, 100])
	var cw: float = maxf(1.0, float(canvas_sz[0]))
	var ch: float = maxf(1.0, float(canvas_sz[1]))
	var esc_extra: Vector2 = params.get("escala_extra", Vector2.ONE)
	var esc_m: float = (alto_mundo / ch) * esc_extra.y
	var base_tl := origen_pies + Vector2(-cw * 0.5 * esc_m, -ch * esc_m)

	var reducido: bool = bool(params.get("movimiento_reducido", false))
	var t: float = 0.0 if reducido else float(params.get("tiempo", 0.0))
	var flip_x: float = float(params.get("flip_x", 1.0))
	var trotando: bool = (not reducido) and bool(params.get("trotando", false))
	var feliz: bool = (not reducido) and bool(params.get("feliz", false))

	var tail_rot: float = 0.0
	var body_dy: float = 0.0
	var body_scale := Vector2.ONE
	var head_rot: float = 0.0
	var head_dy: float = 0.0
	var leg_a_rot: float = 0.0 # diagonal A: back-left + front-right
	var leg_b_rot: float = 0.0 # diagonal B: back-right + front-left
	var leg_a_dy: float = 0.0
	var leg_b_dy: float = 0.0
	var parpadeando: bool = false

	if not reducido:
		# Cola peluda siempre viva: menea alegre normal y se vuelve loca de felicidad al acariciar!
		var vel_cola: float = 16.5 if feliz else (10.5 if trotando else 7.2)
		var amp_cola: float = 0.42 if feliz else (0.28 if trotando else 0.22)
		tail_rot = sin(t * vel_cola) * amp_cola

		# Parpadeo suave cada 4.1 s
		parpadeando = (fmod(t + 1.2, 4.1) >= 3.94) and parts.has("head_blink")

		if trotando:
			# Trote diagonal cuadrúpedo real (BL+FR vs BR+FL)
			var f_tr: float = t * 7.8
			var s_t: float = sin(f_tr)
			var c_t: float = cos(f_tr)
			leg_a_rot = s_t * 0.30
			leg_b_rot = -s_t * 0.30
			leg_a_dy = -maxf(0.0, c_t) * 4.5
			leg_b_dy = -maxf(0.0, -c_t) * 4.5
			body_dy = -absf(s_t) * 3.0
			head_dy = -absf(sin(f_tr - 0.4)) * 2.8
			head_rot = sin(f_tr - 0.5) * 0.06
		else:
			# Descansando en la galería: patas clavadas, respira el lomo, inclina la cabecita curioso!
			var resp: float = sin(t * 2.8)
			body_dy = -resp * 1.1
			body_scale = Vector2(1.0 + resp * 0.015, 1.0 + resp * 0.025)
			head_dy = -sin(t * 2.8 - 0.4) * 1.4
			head_rot = (-0.12 + sin(t * 8.0) * 0.07) if feliz else (sin(t * 1.1) * 0.09)

	# Z-order cuadrúpedo real:
	# 1. Cola peluda atrás
	if parts.has("tail"):
		_dibujar_pieza(canvas, parts["tail"], base_tl, esc_m, 0.0, body_dy, tail_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	# 2. Patas lejanas (back-left y front-right)
	if parts.has("leg_bl"):
		_dibujar_pieza(canvas, parts["leg_bl"], base_tl, esc_m, 0.0, leg_a_dy, leg_a_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("leg_fr"):
		_dibujar_pieza(canvas, parts["leg_fr"], base_tl, esc_m, 0.0, leg_a_dy, leg_a_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	# 3. Cuerpo respirando
	if parts.has("body"):
		_dibujar_pieza(canvas, parts["body"], base_tl, esc_m, 0.0, body_dy, 0.0, body_scale, flip_x, cw, Color.WHITE)
	# 4. Patas cercanas (back-right y front-left)
	if parts.has("leg_br"):
		_dibujar_pieza(canvas, parts["leg_br"], base_tl, esc_m, 0.0, leg_b_dy, leg_b_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("leg_fl"):
		_dibujar_pieza(canvas, parts["leg_fl"], base_tl, esc_m, 0.0, leg_b_dy, leg_b_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	# 5. Cabeza con pañuelo rojo (con parpadeo)
	var hk: String = "head_blink" if (parpadeando and parts.has("head_blink")) else "head"
	if parts.has(hk):
		_dibujar_pieza(canvas, parts[hk], base_tl, esc_m, 0.0, head_dy, head_rot, Vector2.ONE, flip_x, cw, Color.WHITE)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
