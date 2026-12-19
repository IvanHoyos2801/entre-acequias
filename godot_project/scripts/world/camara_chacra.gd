class_name CamaraChacra
extends Camera2D

## Cámara isométrica con desplazamiento (WASD / arrastrar con botón central)
## y zoom entero (1x, 2x, 3x) anclado al cursor.
## Contrato: specifications/camera.md

signal zoom_cambiado(nuevo_zoom: int)
signal camara_movida(nueva_posicion: Vector2)

const ZOOM_MIN: int = 1
const ZOOM_MAX: int = 3
const POSICION_INICIAL: Vector2 = Vector2(640.0, 345.0)
const LIMITE_MIN: Vector2 = Vector2(180.0, 60.0)
const LIMITE_MAX: Vector2 = Vector2(1100.0, 620.0)
const VELOCIDAD_PAN: float = 360.0

var zoom_entero: int = 1
var siguiendo: Node2D = null
var arrastrando: bool = false
var movimiento_reducido: bool = false
var _shake_tiempo: float = 0.0
var _shake_duracion: float = 0.0
var _shake_intensidad: float = 0.0


func sacudir(intensidad: float = 2.6, duracion: float = 0.14) -> void:
	if movimiento_reducido or intensidad <= 0.0 or duracion <= 0.0:
		return
	_shake_intensidad = maxf(_shake_intensidad, intensidad)
	_shake_duracion = maxf(0.05, duracion)
	_shake_tiempo = _shake_duracion


func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	position_smoothing_enabled = false
	ignore_rotation = true
	centrar()
	make_current()


func _tam_viewport() -> Vector2:
	var vp := get_viewport()
	if vp:
		var s := vp.get_visible_rect().size
		if s.x > 0.0 and s.y > 0.0:
			return s
	return Vector2(1280.0, 720.0)


func pantalla_a_mundo(pos_pantalla: Vector2) -> Vector2:
	var mitad: Vector2 = _tam_viewport() * 0.5
	return (pos_pantalla - mitad) / float(zoom_entero) + position


func mundo_a_pantalla(pos_mundo: Vector2) -> Vector2:
	var mitad: Vector2 = _tam_viewport() * 0.5
	return (pos_mundo - position) * float(zoom_entero) + mitad


func centrar() -> void:
	siguiendo = null
	zoom_entero = 1
	zoom = Vector2.ONE
	position = POSICION_INICIAL
	zoom_cambiado.emit(zoom_entero)
	camara_movida.emit(position)


func seguir_a(objetivo: Node2D) -> void:
	siguiendo = objetivo
	if siguiendo != null:
		position = _acotar_posicion(siguiendo.global_position)
		camara_movida.emit(position)


func desplazar(delta_mundo: Vector2) -> void:
	if delta_mundo == Vector2.ZERO:
		return
	if siguiendo != null:
		siguiendo = null
	position = _acotar_posicion(position + delta_mundo)
	camara_movida.emit(position)


func aplicar_zoom_en_pantalla(nuevo_zoom: int, pos_pantalla: Vector2) -> bool:
	var z: int = clampi(nuevo_zoom, ZOOM_MIN, ZOOM_MAX)
	if z == zoom_entero:
		return false
	var mundo_bajo_cursor: Vector2 = pantalla_a_mundo(pos_pantalla)
	var mitad: Vector2 = _tam_viewport() * 0.5
	zoom_entero = z
	zoom = Vector2(float(z), float(z))
	# Mantener el punto del mundo bajo el cursor tras cambiar el zoom.
	var nueva_pos: Vector2 = mundo_bajo_cursor - (pos_pantalla - mitad) / float(z)
	position = _acotar_posicion(nueva_pos)
	zoom_cambiado.emit(zoom_entero)
	camara_movida.emit(position)
	return true


func acercar_en_centro() -> bool:
	return aplicar_zoom_en_pantalla(zoom_entero + 1, _tam_viewport() * 0.5)


func alejar_en_centro() -> bool:
	return aplicar_zoom_en_pantalla(zoom_entero - 1, _tam_viewport() * 0.5)


func _acotar_posicion(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, LIMITE_MIN.x, LIMITE_MAX.x),
		clampf(pos.y, LIMITE_MIN.y, LIMITE_MAX.y)
	)


func _process(delta: float) -> void:
	if _shake_tiempo > 0.0:
		_shake_tiempo = maxf(0.0, _shake_tiempo - delta)
		if movimiento_reducido or _shake_tiempo <= 0.0:
			offset = Vector2.ZERO
			_shake_intensidad = 0.0
		else:
			var fac_s: float = _shake_tiempo / maxf(0.01, _shake_duracion)
			var amp_s: float = (_shake_intensidad * fac_s) / float(maxi(1, zoom_entero))
			offset = Vector2(sin(_shake_tiempo * 95.0) * amp_s, cos(_shake_tiempo * 112.0) * amp_s * 0.75)
	var vp := get_viewport()
	var foco := vp.gui_get_focus_owner() if vp else null
	if foco is LineEdit or foco is TextEdit:
		if siguiendo != null:
			position = _acotar_posicion(siguiendo.global_position)
		return

	var dir := Vector2.ZERO
	if InputMap.has_action("ea_cam_izq") and InputMap.has_action("ea_cam_der") and InputMap.has_action("ea_cam_arriba") and InputMap.has_action("ea_cam_abajo"):
		dir = Input.get_vector("ea_cam_izq", "ea_cam_der", "ea_cam_arriba", "ea_cam_abajo")
	else:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			dir.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			dir.y += 1.0

	if dir.length_squared() > 0.01:
		var v_norm: Vector2 = dir.normalized() if dir.length() > 1.0 else dir
		desplazar(v_norm * (VELOCIDAD_PAN / float(zoom_entero)) * delta)
	elif siguiendo != null:
		position = _acotar_posicion(siguiendo.global_position)


func _unhandled_input(event: InputEvent) -> void:
	var vp := get_viewport()
	var sobre_ui: bool = vp != null and vp.gui_get_hovered_control() != null

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			arrastrando = event.pressed and not sobre_ui
		elif event.pressed and not sobre_ui:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				aplicar_zoom_en_pantalla(zoom_entero + 1, event.position)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				aplicar_zoom_en_pantalla(zoom_entero - 1, event.position)
	elif event is InputEventMouseMotion and arrastrando:
		desplazar(-event.relative / float(zoom_entero))
	elif event.is_action_pressed("ea_zoom_in"):
		acercar_en_centro()
	elif event.is_action_pressed("ea_zoom_out"):
		alejar_en_centro()
