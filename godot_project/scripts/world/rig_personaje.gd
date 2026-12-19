class_name RigPersonaje
extends RefCounted

## Motor de animación esqueletal 2D por capas articuladas a 60 FPS (v4.5.1).
## Reconstruye las ilustraciones HD desde assets/rigs_hd/rigs_manifest.json y anima
## independientemente piernas, brazos/herramientas, torso (respiración), cabeza (seguimiento + parpadeo real)
## y en Pampa la cola peluda, 4 patas en trote diagonal cuadrúpedo, respiración y cabeza curiosa.
## Incluye Blend Tree continuo (peso_caminar / peso_accion en [0..1]) para cero snaps al arrancar o frenar.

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
	esc_x: float,
	esc_y: float,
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
	var pos_mundo: Vector2
	if flip_x < 0.0:
		var px_f: float = canvas_w - px
		pos_mundo = base_top_left + Vector2(px_f * esc_x, py * esc_y)
		canvas.draw_set_transform(pos_mundo, -rot_rad, Vector2(-scale_pieza.x * esc_x, scale_pieza.y * esc_y))
	else:
		pos_mundo = base_top_left + Vector2(px * esc_x, py * esc_y)
		canvas.draw_set_transform(pos_mundo, rot_rad, Vector2(scale_pieza.x * esc_x, scale_pieza.y * esc_y))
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
	var esc_base: float = alto_mundo / ch
	var esc_x: float = esc_base * esc_extra.x
	var esc_y: float = esc_base * esc_extra.y
	var base_tl := origen_pies + Vector2(-cw * 0.5 * esc_x, -ch * esc_y)

	var reducido: bool = bool(params.get("movimiento_reducido", false))
	var t: float = 0.0 if reducido else float(params.get("tiempo", 0.0))
	var caminando_flag: bool = bool(params.get("caminando", false))
	var w_walk: float = 0.0 if reducido else clampf(float(params.get("peso_caminar", 1.0 if caminando_flag else 0.0)), 0.0, 1.0)
	var fase: float = float(params.get("fase_paso", 0.0))
	var actuando_flag: bool = bool(params.get("actuando", false))
	var w_act: float = 0.0 if reducido else clampf(float(params.get("peso_accion", 1.0 if actuando_flag else 0.0)), 0.0, 1.0)
	var prog_a: float = clampf(float(params.get("prog_accion", 0.0)), 0.0, 1.0)
	var oficio: String = str(params.get("oficio", "granjero"))
	var tinte: Color = params.get("tinte", Color.WHITE)
	var flip_h: float = float(params.get("flip_x", 1.0))
	var arm_mode: String = str(rig.get("arm_mode", "sides"))
	var es_perfil: bool = (rig_id == "avatar_e" or rig_id == "avatar_o")
	var signo_dir: float = -1.0 if (rig_id == "avatar_o" or flip_h < 0.0) else 1.0

	# 1. Pose base de REPOSO ("breathing idle", pies 100% clavados al suelo)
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
		var desfase_p: float = float(params.get("fase_parpadeo", 0.0))
		var ciclo_p: float = fmod(t + desfase_p, 3.8)
		parpadeando = (ciclo_p >= 3.64) and parts.has("head_blink")

		var resp: float = sin(t * 2.15)
		var resp_ret: float = sin(t * 2.15 - 0.55)
		torso_dy = -resp * 1.35
		torso_scale = Vector2(1.0 + resp * 0.014, 1.0 + resp * 0.022)
		head_dy = -resp_ret * 1.65
		head_rot = sin(t * 1.1 - 0.4) * 0.048

		match oficio:
			"ramiro":
				var pulso_r: float = maxf(0.0, sin(t * 1.2))
				arm_l_rot = sin(t * 5.2) * 0.16 * pulso_r - 0.04
				arm_l_dy = torso_dy
				arm_r_rot = -resp_ret * 0.04
				arm_r_dy = torso_dy
			"luz":
				arm_l_rot = sin(t * 2.4) * 0.09
				arm_l_dy = torso_dy + sin(t * 2.4 - 0.4) * 1.2
				arm_r_rot = -sin(t * 2.15 - 0.5) * 0.055
				arm_r_dy = torso_dy
			"malena":
				arm_l_dy = torso_dy + sin(t * 2.6) * 1.8
				arm_l_rot = sin(t * 1.3) * 0.045
				head_rot = sin(t * 1.6) * 0.06
			"nadia":
				var escribiendo: float = 1.0 if fmod(t, 4.2) < 2.6 else 0.0
				arm_l_dx = sin(t * 9.5) * 1.1 * escribiendo
				arm_l_dy = torso_dy + cos(t * 9.5) * 0.7 * escribiendo
				arm_l_rot = sin(t * 4.8) * 0.03 * escribiendo
				head_rot = (0.055 + sin(t * 3.2) * 0.022) if escribiendo > 0.5 else (-0.035 + sin(t * 1.3) * 0.038)
			_:
				arm_l_rot = resp_ret * 0.05
				arm_r_rot = -resp_ret * 0.05
				arm_l_dy = torso_dy
				arm_r_dy = torso_dy

		# 2. Mezcla continua con MARCHA (Blend Tree según w_walk en [0..1], cero snaps!)
		if w_walk > 0.001:
			var s_p: float = sin(fase)
			var c_p: float = cos(fase)
			var amp_leg: float = 0.27 if es_perfil else (0.16 if arm_mode == "front_prop" else 0.22)
			var w_leg_l_rot: float = s_p * amp_leg
			var w_leg_r_rot: float = -s_p * amp_leg
			var w_leg_l_dy: float = -maxf(0.0, c_p) * (4.8 if es_perfil else 4.2)
			var w_leg_r_dy: float = -maxf(0.0, -c_p) * (4.8 if es_perfil else 4.2)

			var bob: float = -absf(s_p) * 3.4
			var w_torso_rot: float = (0.048 * signo_dir if es_perfil else 0.0) + s_p * 0.032
			var w_torso_scale := Vector2(1.0 - absf(s_p) * 0.016, 1.0 + absf(s_p) * 0.022)

			# Para front_prop (pan/libreta sostenidos con dos manos), mecido suave sin revoleo!
			var amp_arm: float = 0.045 if arm_mode == "front_prop" else (0.30 if es_perfil else 0.26)
			var w_arm_l_rot: float = (-s_p * amp_arm) if arm_mode != "front_prop" else (s_p * amp_arm)
			var w_arm_r_rot: float = s_p * amp_arm
			var w_head_dy: float = -absf(sin(fase - 0.45)) * 3.2
			var w_head_rot: float = sin(fase - 0.55) * 0.05

			leg_l_rot = lerpf(leg_l_rot, w_leg_l_rot, w_walk)
			leg_r_rot = lerpf(leg_r_rot, w_leg_r_rot, w_walk)
			leg_l_dy = lerpf(leg_l_dy, w_leg_l_dy, w_walk)
			leg_r_dy = lerpf(leg_r_dy, w_leg_r_dy, w_walk)
			torso_dy = lerpf(torso_dy, bob, w_walk)
			torso_rot = lerpf(torso_rot, w_torso_rot, w_walk)
			torso_scale = torso_scale.lerp(w_torso_scale, w_walk)
			arm_l_rot = lerpf(arm_l_rot, w_arm_l_rot, w_walk)
			arm_r_rot = lerpf(arm_r_rot, w_arm_r_rot, w_walk)
			arm_l_dx = lerpf(arm_l_dx, 0.0, w_walk)
			arm_l_dy = lerpf(arm_l_dy, bob, w_walk)
			arm_r_dy = lerpf(arm_r_dy, bob, w_walk)
			head_dy = lerpf(head_dy, w_head_dy, w_walk)
			head_rot = lerpf(head_rot, w_head_rot, w_walk)

		# 3. Mezcla continua con ACCIÓN AGRÍCOLA (brazos coordinados picando tierra + azada)
		if w_act > 0.001:
			var golpe: float = sin(prog_a * PI * 4.0)
			var a_leg_sy: float = 0.96 - absf(golpe) * 0.03
			var a_torso_dy: float = 3.0 + absf(golpe) * 2.4
			var a_torso_rot: float = (0.09 + golpe * 0.07) * signo_dir
			# Ambos brazos coordinados hacia el frente (brazo derecho lleva la azada, izquierdo acompaña)
			var a_arm_l_rot: float = -0.18 + golpe * 0.24
			var a_arm_r_rot: float = -0.22 + golpe * 0.44
			var a_head_rot: float = 0.08 + golpe * 0.045

			leg_scale_y = lerpf(leg_scale_y, a_leg_sy, w_act)
			torso_dy = lerpf(torso_dy, a_torso_dy, w_act)
			torso_rot = lerpf(torso_rot, a_torso_rot, w_act)
			arm_l_rot = lerpf(arm_l_rot, a_arm_l_rot, w_act)
			arm_r_rot = lerpf(arm_r_rot, a_arm_r_rot, w_act)
			arm_l_dy = lerpf(arm_l_dy, a_torso_dy + 1.2, w_act)
			arm_r_dy = lerpf(arm_r_dy, a_torso_dy + 1.2, w_act)
			head_dy = lerpf(head_dy, a_torso_dy + 0.8, w_act)
			head_rot = lerpf(head_rot, a_head_rot, w_act)

	# Dibujo en Z-order anatómico exacto:
	var leg_back: String = "leg_l"
	var leg_front: String = "leg_r"
	if w_walk > 0.2 and sin(fase) > 0.0:
		leg_back = "leg_r"
		leg_front = "leg_l"
	for lk in [leg_back, leg_front]:
		if parts.has(lk):
			var lr: float = leg_l_rot if lk == "leg_l" else leg_r_rot
			var ldy: float = leg_l_dy if lk == "leg_l" else leg_r_dy
			_dibujar_pieza(canvas, parts[lk], base_tl, esc_x, esc_y, 0.0, ldy, lr, Vector2(1.0, leg_scale_y), flip_h, cw, tinte)

	if parts.has("torso"):
		_dibujar_pieza(canvas, parts["torso"], base_tl, esc_x, esc_y, 0.0, torso_dy, torso_rot, torso_scale, flip_h, cw, tinte)

	if arm_mode == "sides":
		for ak in ["arm_l", "arm_r"]:
			if parts.has(ak):
				var ar: float = arm_l_rot if ak == "arm_l" else arm_r_rot
				var ady: float = arm_l_dy if ak == "arm_l" else arm_r_dy
				_dibujar_pieza(canvas, parts[ak], base_tl, esc_x, esc_y, 0.0, ady, ar, Vector2.ONE, flip_h, cw, tinte)
	elif arm_mode == "ramiro" or arm_mode == "luz":
		if parts.has("arm_r"):
			_dibujar_pieza(canvas, parts["arm_r"], base_tl, esc_x, esc_y, 0.0, arm_r_dy, arm_r_rot, Vector2.ONE, flip_h, cw, tinte)

	var head_key: String = "head_blink" if (parpadeando and parts.has("head_blink")) else "head"
	if parts.has(head_key):
		_dibujar_pieza(canvas, parts[head_key], base_tl, esc_x, esc_y, 0.0, head_dy, head_rot, Vector2.ONE, flip_h, cw, tinte)

	if (arm_mode == "front_prop" or arm_mode == "ramiro" or arm_mode == "luz") and parts.has("arm_l"):
		_dibujar_pieza(canvas, parts["arm_l"], base_tl, esc_x, esc_y, arm_l_dx, arm_l_dy, arm_l_rot, Vector2.ONE, flip_h, cw, tinte)

	# Azada agrícola anclada a la mano durante la acción (aparece/desaparece suavemente con w_act)
	if w_act > 0.15 and rig_id != "avatar_n":
		var g_h: float = sin(prog_a * PI * 4.0)
		var alfa_h: float = clampf(w_act * 1.2, 0.0, 1.0)
		canvas.draw_set_transform(origen_pies + Vector2(9.0 * signo_dir, -alto_mundo * 0.40 + torso_dy * esc_y), (-0.32 + g_h * 0.62) * signo_dir, Vector2.ONE)
		canvas.draw_line(Vector2(-3.0, 1.0), Vector2(18.0 * signo_dir, 14.0), Color(0.36, 0.22, 0.12, alfa_h), 3.6)
		canvas.draw_line(Vector2(-3.0, 1.0), Vector2(18.0 * signo_dir, 14.0), Color(0.62, 0.42, 0.24, alfa_h), 2.0)
		var hoja := PackedVector2Array([
			Vector2(14.0 * signo_dir, 10.0),
			Vector2(22.0 * signo_dir, 16.0),
			Vector2(19.0 * signo_dir, 21.0),
			Vector2(12.0 * signo_dir, 14.0),
		])
		canvas.draw_colored_polygon(hoja, Color(0.76, 0.81, 0.85, alfa_h))
		canvas.draw_polyline(hoja, Color(0.24, 0.26, 0.30, alfa_h), 1.2)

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
	var esc_base: float = alto_mundo / ch
	var esc_x: float = esc_base * esc_extra.x
	var esc_y: float = esc_base * esc_extra.y
	var base_tl := origen_pies + Vector2(-cw * 0.5 * esc_x, -ch * esc_y)

	var reducido: bool = bool(params.get("movimiento_reducido", false))
	var t: float = 0.0 if reducido else float(params.get("tiempo", 0.0))
	var flip_x: float = float(params.get("flip_x", 1.0))
	var trotando_flag: bool = bool(params.get("trotando", false))
	var w_trot: float = 0.0 if reducido else clampf(float(params.get("peso_trote", 1.0 if trotando_flag else 0.0)), 0.0, 1.0)
	var feliz: bool = (not reducido) and bool(params.get("feliz", false))

	var tail_rot: float = 0.0
	var body_dy: float = 0.0
	var body_scale := Vector2.ONE
	var head_rot: float = 0.0
	var head_dy: float = 0.0
	var leg_a_rot: float = 0.0
	var leg_b_rot: float = 0.0
	var leg_a_dy: float = 0.0
	var leg_b_dy: float = 0.0
	var parpadeando: bool = false

	if not reducido:
		var vel_cola: float = 16.5 if feliz else lerpf(7.2, 10.5, w_trot)
		var amp_cola: float = 0.42 if feliz else lerpf(0.22, 0.28, w_trot)
		tail_rot = sin(t * vel_cola) * amp_cola
		parpadeando = (fmod(t + 1.2, 4.1) >= 3.94) and parts.has("head_blink")

		# Reposo base
		var resp: float = sin(t * 2.8)
		body_dy = -resp * 1.1
		body_scale = Vector2(1.0 + resp * 0.015, 1.0 + resp * 0.025)
		head_dy = -sin(t * 2.8 - 0.4) * 1.4
		head_rot = (-0.12 + sin(t * 8.0) * 0.07) if feliz else (sin(t * 1.1) * 0.09)

		# Mezcla suave con trote diagonal cuadrúpedo (BL+FR vs BR+FL) según w_trot
		if w_trot > 0.001:
			var f_tr: float = t * 7.8
			var s_t: float = sin(f_tr)
			var c_t: float = cos(f_tr)
			leg_a_rot = s_t * 0.28 * w_trot
			leg_b_rot = -s_t * 0.28 * w_trot
			leg_a_dy = -maxf(0.0, c_t) * 4.2 * w_trot
			leg_b_dy = -maxf(0.0, -c_t) * 4.2 * w_trot
			body_dy = lerpf(body_dy, -absf(s_t) * 2.8, w_trot)
			body_scale = body_scale.lerp(Vector2.ONE, w_trot)
			head_dy = lerpf(head_dy, -absf(sin(f_tr - 0.4)) * 2.6, w_trot)
			head_rot = lerpf(head_rot, sin(f_tr - 0.5) * 0.055, w_trot)

	if parts.has("tail"):
		_dibujar_pieza(canvas, parts["tail"], base_tl, esc_x, esc_y, 0.0, body_dy, tail_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("leg_bl"):
		_dibujar_pieza(canvas, parts["leg_bl"], base_tl, esc_x, esc_y, 0.0, leg_a_dy, leg_a_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("leg_fr"):
		_dibujar_pieza(canvas, parts["leg_fr"], base_tl, esc_x, esc_y, 0.0, leg_a_dy, leg_a_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("body"):
		_dibujar_pieza(canvas, parts["body"], base_tl, esc_x, esc_y, 0.0, body_dy, 0.0, body_scale, flip_x, cw, Color.WHITE)
	if parts.has("leg_br"):
		_dibujar_pieza(canvas, parts["leg_br"], base_tl, esc_x, esc_y, 0.0, leg_b_dy, leg_b_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	if parts.has("leg_fl"):
		_dibujar_pieza(canvas, parts["leg_fl"], base_tl, esc_x, esc_y, 0.0, leg_b_dy, leg_b_rot, Vector2.ONE, flip_x, cw, Color.WHITE)
	var hk: String = "head_blink" if (parpadeando and parts.has("head_blink")) else "head"
	if parts.has(hk):
		_dibujar_pieza(canvas, parts[hk], base_tl, esc_x, esc_y, 0.0, head_dy, head_rot, Vector2.ONE, flip_x, cw, Color.WHITE)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func dibujar_fauna(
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
	var especie: String = str(rig.get("especie", ""))
	var canvas_sz: Array = rig.get("canvas", [88, 88])
	var cw: float = maxf(1.0, float(canvas_sz[0]))
	var ch: float = maxf(1.0, float(canvas_sz[1]))
	var esc_extra: Vector2 = params.get("escala_extra", Vector2.ONE)
	var esc_base: float = alto_mundo / ch
	var esc_x: float = esc_base * esc_extra.x
	var esc_y: float = esc_base * esc_extra.y
	var base_tl := origen_pies + Vector2(-cw * 0.5 * esc_x, -ch * esc_y)

	var reducido: bool = bool(params.get("movimiento_reducido", false))
	var t: float = 0.0 if reducido else float(params.get("tiempo", 0.0))
	var flip_x: float = float(params.get("flip_x", 1.0))
	var tinte: Color = params.get("tinte", Color.WHITE)

	var body_dy: float = 0.0
	var body_rot: float = 0.0
	var body_scale := Vector2.ONE
	var head_rot: float = 0.0
	var head_dy: float = 0.0
	var tail_rot: float = 0.0
	var wing_rot: float = 0.0
	var leg_l_rot: float = 0.0
	var leg_r_rot: float = 0.0
	var leg_l_dy: float = 0.0
	var leg_r_dy: float = 0.0
	var parpadeando: bool = false

	if not reducido:
		var desfase_f: float = float(params.get("fase_parpadeo", 0.0))
		parpadeando = (fmod(t + desfase_f, 4.3) >= 4.14) and parts.has("head_blink")
		var resp: float = sin(t * 2.6 + desfase_f)
		body_dy = -resp * 0.9
		body_scale = Vector2(1.0 + resp * 0.014, 1.0 + resp * 0.022)
		match especie:
			"tero":
				var fase_p: float = t * 5.2
				var cam_w: float = clampf(absf(cos(t * 1.1)), 0.0, 1.0)
				leg_l_rot = sin(fase_p) * 0.24 * cam_w
				leg_r_rot = -sin(fase_p) * 0.24 * cam_w
				leg_l_dy = -maxf(0.0, cos(fase_p)) * 2.8 * cam_w
				leg_r_dy = -maxf(0.0, -cos(fase_p)) * 2.8 * cam_w
				wing_rot = -absf(sin(t * 3.2)) * 0.14
				tail_rot = sin(t * 3.2) * 0.09
				head_rot = sin(t * 2.2) * 0.12 - (0.08 if fmod(t, 5.2) < 0.7 else 0.0)
				head_dy = body_dy - absf(sin(fase_p)) * 1.4 * cam_w
			"carpintero":
				var picando: bool = fmod(t, 3.6) < 1.35
				if picando:
					var gol: float = absf(sin(t * 24.0))
					head_rot = gol * 0.34
					body_rot = gol * 0.07
					wing_rot = -gol * 0.06
				else:
					head_rot = sin(t * 1.9) * 0.08 - 0.05
				head_dy = body_dy
			"hornero":
				var cantando: bool = fmod(t, 4.0) < 1.6
				if cantando:
					var trino: float = sin(t * 15.0)
					head_rot = -0.22 + trino * 0.06
					tail_rot = -0.22 - absf(trino) * 0.08
					wing_rot = -0.10 - absf(trino) * 0.07
					body_scale = Vector2(1.04, 1.05 + absf(trino) * 0.03)
				else:
					head_rot = sin(t * 2.1) * 0.09
					tail_rot = sin(t * 2.8) * 0.07
				head_dy = body_dy
			"zorro":
				tail_rot = sin(t * 3.4) * 0.24
				head_rot = sin(t * 1.4) * 0.12
				head_dy = body_dy - sin(t * 2.6 - 0.4) * 0.9
			"choique":
				var pasto_u: float = fmod(t + 1.5, 6.4)
				var agachado: float = 0.0
				if pasto_u < 2.2:
					agachado = smoothstep(0.0, 0.45, pasto_u) * (1.0 - smoothstep(1.75, 2.2, pasto_u))
				head_rot = lerpf(sin(t * 1.5) * 0.08, 0.48 + sin(t * 8.5) * 0.06, agachado)
				body_rot = agachado * 0.07
				head_dy = body_dy + agachado * 3.5

	# Z-order limpio sin costuras: cola y patas nacen detrás del cuerpo, luego ala y cabeza delante
	if parts.has("tail"):
		_dibujar_pieza(canvas, parts["tail"], base_tl, esc_x, esc_y, 0.0, body_dy, tail_rot, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_l"):
		_dibujar_pieza(canvas, parts["leg_l"], base_tl, esc_x, esc_y, 0.0, leg_l_dy, leg_l_rot, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_r"):
		_dibujar_pieza(canvas, parts["leg_r"], base_tl, esc_x, esc_y, 0.0, leg_r_dy, leg_r_rot, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_bl"):
		_dibujar_pieza(canvas, parts["leg_bl"], base_tl, esc_x, esc_y, 0.0, 0.0, 0.0, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_fl"):
		_dibujar_pieza(canvas, parts["leg_fl"], base_tl, esc_x, esc_y, 0.0, 0.0, 0.0, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_br"):
		_dibujar_pieza(canvas, parts["leg_br"], base_tl, esc_x, esc_y, 0.0, 0.0, 0.0, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("leg_fr"):
		_dibujar_pieza(canvas, parts["leg_fr"], base_tl, esc_x, esc_y, 0.0, 0.0, 0.0, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("legs"):
		_dibujar_pieza(canvas, parts["legs"], base_tl, esc_x, esc_y, 0.0, 0.0, 0.0, Vector2.ONE, flip_x, cw, tinte)
	if parts.has("body"):
		_dibujar_pieza(canvas, parts["body"], base_tl, esc_x, esc_y, 0.0, body_dy, body_rot, body_scale, flip_x, cw, tinte)
	if parts.has("wing"):
		_dibujar_pieza(canvas, parts["wing"], base_tl, esc_x, esc_y, 0.0, body_dy, wing_rot, Vector2.ONE, flip_x, cw, tinte)
	var hkf: String = "head_blink" if (parpadeando and parts.has("head_blink")) else "head"
	if parts.has(hkf):
		_dibujar_pieza(canvas, parts[hkf], base_tl, esc_x, esc_y, 0.0, head_dy, head_rot, Vector2.ONE, flip_x, cw, tinte)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
