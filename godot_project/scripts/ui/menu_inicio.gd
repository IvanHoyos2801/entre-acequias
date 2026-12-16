class_name MenuInicio
extends Control

## Menú de inicio ilustrado de Entre Acequias (02-Arte.md §39 · Volver a La Vuelta).
## Presenta portada.png cubriendo los botones estáticos con controles reales de Godot:
## Continuar, Nueva partida (con confirmación) y Ajustes (escala 100%-150% y movimiento reducido).

signal continuar_pulsado()
signal nueva_partida_pulsado()
signal restaurar_respaldo_pulsado()
signal ajustes_cambiados(escala_ui: float, movimiento_reducido: bool, volumen_pct: int)

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var hay_guardado: bool = false
var hay_respaldo: bool = false
var escala_ui: float = 1.0
var movimiento_reducido: bool = false
var volumen_pct: int = 70
var _confirmando_nueva: bool = false
var _confirmando_restaurar: bool = false

var btn_continuar: Button
var btn_nueva: Button
var btn_ajustes: Button
var panel_ajustes: PanelContainer
var btn_escala: Button
var btn_mov: Button
var btn_vol: Button
var btn_restaurar: Button
var lbl_aviso: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var fondo := TextureRect.new()
	fondo.name = "PortadaFondo"
	if ResourceLoader.exists("res://portada.png"):
		fondo.texture = load("res://portada.png")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	# Contenedor sólido que cubre con holgura la zona de los botones estáticos de portada.png
	var caja := PanelContainer.new()
	caja.name = "CajaBotonesMenu"
	caja.anchor_left = 0.5
	caja.anchor_top = 0.64
	caja.anchor_right = 0.5
	caja.anchor_bottom = 0.96
	caja.offset_left = -210.0
	caja.offset_top = 0.0
	caja.offset_right = 210.0
	caja.offset_bottom = 0.0
	caja.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.96), COLOR_RESALTADO, 12))
	add_child(caja)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	caja.add_child(vbox)

	btn_continuar = _boton("Continuar")
	btn_continuar.name = "BtnContinuar"
	btn_continuar.add_theme_stylebox_override("normal", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	btn_continuar.pressed.connect(func() -> void: continuar_pulsado.emit())
	vbox.add_child(btn_continuar)

	btn_nueva = _boton("Nueva partida")
	btn_nueva.name = "BtnNuevaPartida"
	btn_nueva.pressed.connect(_al_pulsar_nueva)
	vbox.add_child(btn_nueva)

	btn_ajustes = _boton("Ajustes")
	btn_ajustes.name = "BtnAjustes"
	btn_ajustes.pressed.connect(func() -> void:
		panel_ajustes.visible = not panel_ajustes.visible
	)
	vbox.add_child(btn_ajustes)

	lbl_aviso = Label.new()
	lbl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_aviso.add_theme_font_size_override("font_size", 13)
	lbl_aviso.add_theme_color_override("font_color", COLOR_RESALTADO)
	lbl_aviso.text = "La Vuelta · Río Negro · Edición 2.4.0"
	vbox.add_child(lbl_aviso)

	# Subpanel de Ajustes accesible antes de entrar a la chacra
	panel_ajustes = PanelContainer.new()
	panel_ajustes.name = "PanelAjustes"
	panel_ajustes.anchor_left = 0.5
	panel_ajustes.anchor_top = 0.56
	panel_ajustes.anchor_right = 0.5
	panel_ajustes.anchor_bottom = 0.96
	panel_ajustes.offset_left = 224.0
	panel_ajustes.offset_right = 524.0
	panel_ajustes.visible = false
	panel_ajustes.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.96), COLOR_RESALTADO, 12))
	add_child(panel_ajustes)

	var v_aj := VBoxContainer.new()
	v_aj.add_theme_constant_override("separation", 8)
	panel_ajustes.add_child(v_aj)

	var tit_aj := Label.new()
	tit_aj.text = "AJUSTES Y ACCESIBILIDAD"
	tit_aj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit_aj.add_theme_font_size_override("font_size", 14)
	tit_aj.add_theme_color_override("font_color", COLOR_RESALTADO)
	v_aj.add_child(tit_aj)

	btn_escala = _boton("Escala de texto: 100%")
	btn_escala.name = "BtnEscalaUI"
	btn_escala.pressed.connect(_ciclar_escala)
	v_aj.add_child(btn_escala)

	btn_mov = _boton("Movimiento reducido: No")
	btn_mov.name = "BtnMovimientoReducido"
	btn_mov.pressed.connect(_alternar_movimiento)
	v_aj.add_child(btn_mov)

	btn_vol = _boton("Audio: 70%")
	btn_vol.name = "BtnVolumen"
	btn_vol.pressed.connect(_ciclar_volumen)
	v_aj.add_child(btn_vol)

	btn_restaurar = _boton("Restaurar respaldo (.bak)")
	btn_restaurar.name = "BtnRestaurarBak"
	btn_restaurar.disabled = true
	btn_restaurar.pressed.connect(_al_pulsar_restaurar)
	v_aj.add_child(btn_restaurar)


func sincronizar_ajustes(escala: float, mov: bool, vol: int) -> void:
	escala_ui = clampf(escala, 1.0, 1.5)
	movimiento_reducido = mov
	volumen_pct = clampi(vol, 0, 100)
	if btn_escala:
		btn_escala.text = "Escala de texto: %d%%" % int(round(escala_ui * 100.0))
	if btn_mov:
		btn_mov.text = "Movimiento reducido: %s" % ("Sí" if movimiento_reducido else "No")
	if btn_vol:
		btn_vol.text = "Audio: Silencio" if volumen_pct == 0 else "Audio: %d%%" % volumen_pct


func configurar_estado(existe_partida: bool, existe_respaldo: bool = false) -> void:
	hay_guardado = existe_partida
	hay_respaldo = existe_respaldo
	_confirmando_nueva = false
	_confirmando_restaurar = false
	btn_continuar.disabled = not hay_guardado
	btn_nueva.text = "Nueva partida"
	if btn_restaurar:
		btn_restaurar.disabled = not hay_respaldo
		btn_restaurar.text = "Restaurar respaldo (.bak)"
	if hay_guardado:
		btn_continuar.grab_focus()
	else:
		btn_nueva.grab_focus()


func _al_pulsar_restaurar() -> void:
	if not hay_respaldo:
		return
	if not _confirmando_restaurar:
		_confirmando_restaurar = true
		btn_restaurar.text = "Confirmar restaurar .bak"
		lbl_aviso.text = "Pulsá otra vez para volver a la copia de respaldo anterior."
		return
	_confirmando_restaurar = false
	btn_restaurar.text = "Restaurar respaldo (.bak)"
	restaurar_respaldo_pulsado.emit()


func _al_pulsar_nueva() -> void:
	if hay_guardado and not _confirmando_nueva:
		_confirmando_nueva = true
		btn_nueva.text = "Confirmar nueva partida"
		lbl_aviso.text = "Pulsá otra vez para iniciar de cero (tu respaldo .bak se conserva)."
		return
	_confirmando_nueva = false
	nueva_partida_pulsado.emit()


func _ciclar_escala() -> void:
	if is_equal_approx(escala_ui, 1.0):
		escala_ui = 1.25
	elif is_equal_approx(escala_ui, 1.25):
		escala_ui = 1.5
	else:
		escala_ui = 1.0
	btn_escala.text = "Escala de texto: %d%%" % int(round(escala_ui * 100.0))
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _alternar_movimiento() -> void:
	movimiento_reducido = not movimiento_reducido
	btn_mov.text = "Movimiento reducido: %s" % ("Sí" if movimiento_reducido else "No")
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _ciclar_volumen() -> void:
	if volumen_pct >= 70:
		volumen_pct = 35
	elif volumen_pct > 0:
		volumen_pct = 0
	else:
		volumen_pct = 70
	btn_vol.text = "Audio: Silencio" if volumen_pct == 0 else "Audio: %d%%" % volumen_pct
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _boton(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(260.0, 44.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("7a7b80"))
	b.add_theme_stylebox_override("normal", _estilo(Color("2e3034"), Color("c89f54"), 8))
	b.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("pressed", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("focus", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("disabled", _estilo(Color("1e1f22"), Color("44454a"), 8))
	return b


func _estilo(fondo: Color, borde: Color, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = 2
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_left = radio
	s.corner_radius_bottom_right = radio
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s
