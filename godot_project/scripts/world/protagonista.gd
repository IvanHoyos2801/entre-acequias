class_name Protagonista
extends Node2D

## Granjero protagonista de La Vuelta con anclaje en los pies.
## Camina por celdas libres y cruza la acequia únicamente por el puente.
## Su desplazamiento ilustra la actividad y nunca altera los relojes de producción.

signal paso_a_celda(celda: Vector2i)
signal llego_a_destino(celda: Vector2i)
signal paso_polvo(pos_mundo: Vector2)

const VELOCIDAD_PX: float = 128.0

var origen_grilla: Vector2 = Vector2.ZERO
var celda_actual: Vector2i = Vector2i(3, 5)
var ruta: Array[Vector2i] = []
var mirando_derecha: bool = true
var direccion_cardinal: String = "s" # "n" | "s" | "e" | "o"
var movimiento_reducido: bool = false
var orientacion_vista: int = 0
var color_camisa: String = "crema"
var tipo_sombrero: String = "paja"
var nombre_granjero: String = "Granjero"
var fase_paso: float = 0.0
var _tiempo_idle: float = 0.0
var _tiempo_accion: float = 0.0
var _peso_caminar: float = 0.0
var _peso_accion: float = 0.0
var _tiempo_quieto_perfil: float = 0.0
var _ultimo_paso_polvo: int = -1
var _tex_avatar: Texture2D = null
var _tex_idle_s: Texture2D = null
var _tex_blink_s: Texture2D = null
var _tex_work: Array[Texture2D] = []
var _tex_dirs: Dictionary = {}
var _tex_dirs_hd: Dictionary = {}
var _tex_walk: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/sprites/avatar.png"):
		_tex_avatar = load("res://assets/sprites/avatar.png")
	if ResourceLoader.exists("res://assets/sprites/avatar_s_idle.png"):
		_tex_idle_s = load("res://assets/sprites/avatar_s_idle.png")
	if ResourceLoader.exists("res://assets/sprites/avatar_s_blink.png"):
		_tex_blink_s = load("res://assets/sprites/avatar_s_blink.png")
	for rw in [
		"res://assets/sprites/avatar_work_1.png",
		"res://assets/sprites/avatar_work_2.png",
		"res://assets/sprites/avatar_work_3.png",
		"res://assets/sprites/avatar_work_4.png",
	]:
		if ResourceLoader.exists(rw):
			_tex_work.append(load(rw))
	for d_id in ["n", "s", "e", "o"]:
		var r: String = "res://assets/sprites/avatar_%s.png" % d_id
		var base_tex: Texture2D = load(r) if ResourceLoader.exists(r) else _tex_avatar
		if base_tex:
			_tex_dirs[d_id] = base_tex
		var r_hd: String = "res://assets/sprites_hd/avatar_%s_hd.png" % d_id
		if ResourceLoader.exists(r_hd):
			_tex_dirs_hd[d_id] = load(r_hd)
		var r1: String = "res://assets/sprites/avatar_%s_1.png" % d_id
		var r2: String = "res://assets/sprites/avatar_%s_2.png" % d_id
		var t1: Texture2D = load(r1) if ResourceLoader.exists(r1) else base_tex
		var t2: Texture2D = load(r2) if ResourceLoader.exists(r2) else base_tex
		_tex_walk[d_id] = [base_tex, t1, base_tex, t2]
	if not _tex_dirs_hd.is_empty() or RigPersonaje.asegurar_cargado():
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func configurar(celda_inicial: Vector2i, origen: Vector2) -> void:
	origen_grilla = origen
	celda_actual = celda_inicial
	ruta.clear()
	position = Grilla.celda_a_mundo_orientada(celda_actual, origen_grilla, orientacion_vista)
	queue_redraw()


func sincronizar_orientacion(nueva_orientacion: int) -> void:
	orientacion_vista = posmod(nueva_orientacion, 4)
	position = Grilla.celda_a_mundo_orientada(celda_actual, origen_grilla, orientacion_vista)
	queue_redraw()


func aplicar_perfil(perfil: Dictionary) -> void:
	nombre_granjero = str(perfil.get("nombre", "Granjero"))
	color_camisa = str(perfil.get("camisa", "crema"))
	tipo_sombrero = str(perfil.get("sombrero", "paja"))
	queue_redraw()


func esta_caminando() -> bool:
	return not ruta.is_empty()


func esta_actuando() -> bool:
	return _tiempo_accion > 0.0


func iniciar_accion(duracion: float = 0.72) -> void:
	if movimiento_reducido:
		return
	_tiempo_accion = maxf(0.2, duracion)
	direccion_cardinal = "s"
	queue_redraw()


func ir_a(destino: Vector2i, es_transitable: Callable) -> bool:
	if destino == celda_actual:
		ruta.clear()
		return true
	var nueva_ruta: Array[Vector2i] = Navegacion.calcular_ruta(celda_actual, destino, es_transitable)
	if nueva_ruta.is_empty():
		return false
	ruta = nueva_ruta
	if not movimiento_reducido:
		_peso_caminar = maxf(_peso_caminar, 0.22)
	queue_redraw()
	return true


func avanzar_paso(delta: float) -> void:
	if ruta.is_empty():
		return
	var restante: float = VELOCIDAD_PX * delta
	while restante > 0.0 and not ruta.is_empty():
		var siguiente: Vector2i = ruta[0]
		var objetivo: Vector2 = Grilla.celda_a_mundo_orientada(siguiente, origen_grilla, orientacion_vista)
		var vector: Vector2 = objetivo - position
		var dist: float = vector.length()
		if absf(vector.x) > 0.5 or absf(vector.y) > 0.5:
			mirando_derecha = vector.x >= 0.0
			if absf(vector.y) > absf(vector.x) * 0.7:
				direccion_cardinal = "n" if vector.y < 0.0 else "s"
			else:
				direccion_cardinal = "e" if vector.x >= 0.0 else "o"
		if dist <= restante:
			position = objetivo
			restante -= dist
			celda_actual = siguiente
			ruta.remove_at(0)
			paso_a_celda.emit(celda_actual)
			if ruta.is_empty():
				llego_a_destino.emit(celda_actual)
		else:
			position += vector.normalized() * restante
			restante = 0.0
	fase_paso += delta * 10.0
	var paso_i: int = int(fase_paso * 0.5)
	if not movimiento_reducido and paso_i != _ultimo_paso_polvo:
		_ultimo_paso_polvo = paso_i
		paso_polvo.emit(position)
	queue_redraw()


func _process(delta: float) -> void:
	var redibujar: bool = false
	if not movimiento_reducido:
		_tiempo_idle += delta
	var caminando_ahora: bool = not ruta.is_empty()
	var obj_walk: float = 1.0 if (caminando_ahora and not movimiento_reducido) else 0.0
	var obj_act: float = 1.0 if (_tiempo_accion > 0.0 and not movimiento_reducido) else 0.0
	_peso_caminar = move_toward(_peso_caminar, obj_walk, delta * 7.5)
	_peso_accion = move_toward(_peso_accion, obj_act, delta * 8.5)

	if caminando_ahora:
		_tiempo_quieto_perfil = 0.0
		avanzar_paso(delta)
		return
	if _peso_caminar > 0.01 and not movimiento_reducido:
		# Frenado sedoso sin snap al llegar a destino
		fase_paso += delta * 4.5 * _peso_caminar
		redibujar = true
	if _tiempo_accion > 0.0:
		_tiempo_accion = maxf(0.0, _tiempo_accion - delta)
		redibujar = true
	elif not movimiento_reducido:
		# v4.7.0: identidad 100% unificada en s/e/o (el mismo protagonista en reposo y movimiento).
		# Tras 0.38 s quieto vuelve amablemente a mirar al frente ('s') sin cambiar jamás de personaje.
		if direccion_cardinal == "e" or direccion_cardinal == "o":
			_tiempo_quieto_perfil += delta
			if _tiempo_quieto_perfil >= 0.38 and _peso_caminar <= 0.02:
				direccion_cardinal = "s"
				_tiempo_quieto_perfil = 0.0
		redibujar = true
	if redibujar:
		queue_redraw()


func cuadro_animacion() -> int:
	if movimiento_reducido or not esta_caminando():
		return 0
	return int(fase_paso) % 4


func _draw() -> void:
	# Anclaje en (0, 0) a nivel de los pies sobre el centro de la baldosa.
	var caminando: bool = esta_caminando()
	var actuando: bool = _tiempo_accion > 0.0 and not movimiento_reducido
	var balanceo: float = 0.0 if movimiento_reducido else (absf(sin(fase_paso)) * -4.2 if caminando else 0.0)
	var resp_y: float = 1.0
	var resp_x: float = 1.0
	var inclinacion: float = 0.0
	if not movimiento_reducido:
		if actuando:
			var prog_a: float = 1.0 - clampf(_tiempo_accion / 0.72, 0.0, 1.0)
			var golpe: float = sin(prog_a * PI * 4.0)
			inclinacion = golpe * 0.14
			resp_y = 1.0 - absf(golpe) * 0.06
			resp_x = 1.0 + absf(golpe) * 0.045
		elif caminando:
			var paso_s: float = sin(fase_paso)
			inclinacion = paso_s * 0.085
			resp_y = 1.0 + absf(paso_s) * 0.042
			resp_x = 1.0 - absf(paso_s) * 0.028
		else:
			resp_y = 1.0 + sin(_tiempo_idle * 2.5) * 0.025
			resp_x = 1.0 - sin(_tiempo_idle * 2.5) * 0.015

	var tinte: Color = Color.WHITE
	match color_camisa:
		"terracota":
			tinte = Color(1.0, 0.87, 0.80, 1.0)
		"azul":
			tinte = Color(0.86, 0.93, 1.0, 1.0)
		"oliva":
			tinte = Color(0.89, 1.0, 0.86, 1.0)

	# Prioridad v4.7.0: Rig 2D articulado a 60 FPS con Blend Tree suave (arranque y frenado sin snaps)
	var rig_id: String = "avatar_" + direccion_cardinal
	if RigPersonaje.tiene_rig(rig_id):
		var w_cam_ef: float = (_peso_caminar if _peso_caminar > 0.01 else (0.35 if caminando else 0.0)) if not movimiento_reducido else 0.0
		var w_act_ef: float = (_peso_accion if _peso_accion > 0.01 else (0.45 if actuando else 0.0)) if not movimiento_reducido else 0.0
		var s_fac_r: float = 1.0 - (absf(sin(fase_paso)) * 0.14 * w_cam_ef)
		draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 12.5 * s_fac_r, Color(0.06, 0.11, 0.14, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var prog_acc: float = 1.0 - clampf(_tiempo_accion / 0.72, 0.0, 1.0) if actuando else 1.0
		RigPersonaje.dibujar_humano(self, rig_id, Vector2(0.0, 4.0), 68.0, {
			"tiempo": _tiempo_idle,
			"caminando": caminando,
			"peso_caminar": w_cam_ef,
			"fase_paso": fase_paso,
			"actuando": actuando,
			"peso_accion": w_act_ef,
			"prog_accion": prog_acc,
			"oficio": "granjero",
			"tinte": tinte,
			"movimiento_reducido": movimiento_reducido,
			"fase_parpadeo": 0.0,
		})
		var bob_som: float = 0.0 if movimiento_reducido else lerpf(-sin(_tiempo_idle * 2.15 - 0.55) * 0.85, -absf(sin(fase_paso)) * 1.9, w_cam_ef)
		if tipo_sombrero == "boina":
			draw_circle(Vector2(0.0, -57.0 + bob_som), 9.5, Color("243b5a"))
			draw_line(Vector2(-9.0, -56.0 + bob_som), Vector2(9.0, -56.0 + bob_som), Color("16263b"), 2.2)
		elif tipo_sombrero == "gorra":
			draw_rect(Rect2(-9.0, -61.0 + bob_som, 18.0, 5.5), Color("006b60"), true)
			draw_line(Vector2(-3.0, -56.0 + bob_som), Vector2(12.0, -56.0 + bob_som), Color("f6b94b"), 2.2)
		return

	# Fallback v4.3.0: sprite HD único de cuerpo entero
	var tex_hd: Texture2D = _tex_dirs_hd.get(direccion_cardinal, _tex_dirs_hd.get("s", null))
	if tex_hd:
		var s_fac: float = 1.0 - absf(balanceo) * 0.055
		# Sombra elíptica suave bajo las botas
		draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 12.5 * s_fac, Color(0.06, 0.11, 0.14, 0.24))
		draw_set_transform(Vector2(0.0, balanceo), inclinacion, Vector2(resp_x, resp_y))
		var alto_hd: float = 68.0
		var sz_tex: Vector2 = tex_hd.get_size()
		var ancho_hd: float = alto_hd * (sz_tex.x / maxf(1.0, sz_tex.y))
		draw_texture_rect(tex_hd, Rect2(-ancho_hd * 0.5, 4.0 - alto_hd, ancho_hd, alto_hd), false, tinte)
		if tipo_sombrero == "boina":
			draw_circle(Vector2(0.0, -56.0), 9.5, Color("243b5a"))
			draw_line(Vector2(-9.0, -55.0), Vector2(9.0, -55.0), Color("16263b"), 2.2)
		elif tipo_sombrero == "gorra":
			draw_rect(Rect2(-9.0, -60.0, 18.0, 5.5), Color("006b60"), true)
			draw_line(Vector2(-3.0, -55.0), Vector2(12.0, -55.0), Color("f6b94b"), 2.2)
		if actuando:
			var prog_b: float = 1.0 - clampf(_tiempo_accion / 0.72, 0.0, 1.0)
			var ang_b: float = -0.6 + sin(prog_b * PI * 4.0) * 0.7
			draw_arc(Vector2(10.0, -24.0), 14.0, ang_b - 0.55, ang_b + 0.55, 8, Color(1.0, 0.93, 0.62, 0.75 * (1.0 - prog_b * 0.5)), 2.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var tex: Texture2D = null
	if actuando and not _tex_work.is_empty():
		var w_idx: int = int((1.0 - clampf(_tiempo_accion / 0.72, 0.0, 1.0)) * float(_tex_work.size()) * 2.0) % _tex_work.size()
		tex = _tex_work[w_idx]
	elif caminando:
		var cuadros: Array = _tex_walk.get(direccion_cardinal, [])
		var idx: int = cuadro_animacion()
		tex = cuadros[idx] if idx < cuadros.size() and cuadros[idx] != null else _tex_dirs.get(direccion_cardinal, _tex_avatar)
	else:
		var ciclo_parp: float = fmod(_tiempo_idle, 3.6)
		if not movimiento_reducido and direccion_cardinal == "s" and _tex_blink_s != null and ciclo_parp >= 3.44:
			tex = _tex_blink_s
		elif not movimiento_reducido and direccion_cardinal == "s" and _tex_idle_s != null and (int(_tiempo_idle / 1.8) % 2 == 1):
			tex = _tex_idle_s
		else:
			tex = _tex_dirs.get(direccion_cardinal, _tex_avatar)
	if tex:
		var s_fac2: float = 1.0 - absf(balanceo) * 0.06
		draw_circle(Vector2(0.0, 1.0), 7.5 * s_fac2, Color(0.06, 0.11, 0.15, 0.20))
		var dw: float = 48.0 * resp_x
		var dh: float = 64.0 * resp_y
		draw_texture_rect(tex, Rect2(-dw * 0.5, 4.0 - dh + balanceo, dw, dh), false, tinte)
		if tipo_sombrero == "boina":
			draw_circle(Vector2(0.0, -49.0 + balanceo), 7.5, Color("243b5a"))
			draw_line(Vector2(-7.0, -48.0 + balanceo), Vector2(7.0, -48.0 + balanceo), Color("16263b"), 2.0)
		elif tipo_sombrero == "gorra":
			draw_rect(Rect2(-7.0, -53.0 + balanceo, 14.0, 5.0), Color("006b60"), true)
			draw_line(Vector2(-3.0, -48.0 + balanceo), Vector2(10.0, -48.0 + balanceo), Color("f6b94b"), 2.0)
		return
	draw_circle(Vector2(0.0, 2.0), 8.0, Color(0.0, 0.0, 0.0, 0.28))
	draw_rect(Rect2(-5.0, -13.0, 10.0, 10.0), Color("2f5373"), true)
	draw_rect(Rect2(-6.0, -24.0, 12.0, 12.0), Color("c84b31"), true)
