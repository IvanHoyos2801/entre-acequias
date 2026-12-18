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
var _ultimo_paso_polvo: int = -1
var _tex_avatar: Texture2D = null
var _tex_idle_s: Texture2D = null
var _tex_blink_s: Texture2D = null
var _tex_work: Array[Texture2D] = []
var _tex_dirs: Dictionary = {}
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
		var r1: String = "res://assets/sprites/avatar_%s_1.png" % d_id
		var r2: String = "res://assets/sprites/avatar_%s_2.png" % d_id
		var t1: Texture2D = load(r1) if ResourceLoader.exists(r1) else base_tex
		var t2: Texture2D = load(r2) if ResourceLoader.exists(r2) else base_tex
		_tex_walk[d_id] = [base_tex, t1, base_tex, t2]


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
	if not ruta.is_empty():
		avanzar_paso(delta)
		return
	if _tiempo_accion > 0.0:
		_tiempo_accion = maxf(0.0, _tiempo_accion - delta)
		redibujar = true
	elif not movimiento_reducido:
		_tiempo_idle += delta
		redibujar = true
	if redibujar:
		queue_redraw()


func cuadro_animacion() -> int:
	if movimiento_reducido or not esta_caminando():
		return 0
	return int(fase_paso) % 4


func _draw() -> void:
	# Anclaje en (0, 0) a nivel de los pies sobre el centro de la baldosa (pivote 24,60 en 48x64).
	var caminando: bool = esta_caminando()
	var balanceo: float = 0.0 if movimiento_reducido else (absf(sin(fase_paso)) * -2.6 if caminando else 0.0)
	var resp_y: float = 1.0 if (movimiento_reducido or caminando) else (1.0 + sin(_tiempo_idle * 2.6) * 0.024)
	var resp_x: float = 1.0 if (movimiento_reducido or caminando) else (1.0 - sin(_tiempo_idle * 2.6) * 0.014)
	var tex: Texture2D = null
	if _tiempo_accion > 0.0 and not _tex_work.is_empty() and not movimiento_reducido:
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
		# Sombra suave dinámica bajo los pies (se estrecha al despegar el paso)
		var s_fac: float = 1.0 - absf(balanceo) * 0.06
		draw_circle(Vector2(0.0, 1.0), 7.5 * s_fac, Color(0.06, 0.11, 0.15, 0.20))
		var tinte: Color = Color.WHITE
		match color_camisa:
			"terracota":
				tinte = Color(1.0, 0.86, 0.78, 1.0)
			"azul":
				tinte = Color(0.84, 0.92, 1.0, 1.0)
			"oliva":
				tinte = Color(0.88, 1.0, 0.84, 1.0)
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
