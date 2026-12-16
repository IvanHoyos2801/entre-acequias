class_name PanelAyudaDiario
extends PanelContainer

## Modal compacto de Atajos de Teclado y Diario de Actividad de la Chacra (v1.2.0).

signal cerrar_solicitado()
signal exportar_hito6_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var _lbl_diario: Label
var _lbl_patrimonio: Label
var _lbl_fauna: Label
var _lbl_logros: Label
var _lbl_hito6: Label
var _btn_exportar_h6: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	add_child(raiz)

	var cab := HBoxContainer.new()
	raiz.add_child(cab)

	var tit := Label.new()
	tit.text = "ATAJOS, LOGROS DEL VALLE Y DIARIO DE LA CHACRA"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_size_override("font_size", 14)
	tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(tit)

	var btn_cerrar := _boton("Cerrar", 80.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var lbl_atajos := Label.new()
	lbl_atajos.text = (
		"Atajos:  [1/2] Parcela  ·  [P] ¿Cuándo volvés?  ·  [Q/G] Girar vista 90°  ·  [M] Mapa  ·  [T] Taller/Pedidos\n"
		+ "[E] Eventos/clima  ·  [L] Luz día  ·  [B] Bolsa D2  ·  [F] Franja  ·  [R] Rotar obra  ·  [Espacio] Centrar\n"
		+ "[F1] Ayuda/Libreta  ·  [Esc] Cerrar/Menú  ·  Doble clic en el granjero para seguirlo  ·  Clic en cartel/fauna"
	)
	lbl_atajos.add_theme_font_size_override("font_size", 13)
	lbl_atajos.add_theme_color_override("font_color", COLOR_CREMA)
	lbl_atajos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(lbl_atajos)

	raiz.add_child(HSeparator.new())

	var sub := Label.new()
	sub.text = "DIARIO RECIENTE DE LA VUELTA"
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", COLOR_RESALTADO)
	raiz.add_child(sub)

	_lbl_diario = Label.new()
	_lbl_diario.text = "Todavía no registraste acciones en esta sesión."
	_lbl_diario.add_theme_font_size_override("font_size", 13)
	_lbl_diario.add_theme_color_override("font_color", Color("d7e8c5"))
	_lbl_diario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(_lbl_diario)

	raiz.add_child(HSeparator.new())

	_lbl_patrimonio = Label.new()
	_lbl_patrimonio.text = "Patrimonio estimado: $R 20"
	_lbl_patrimonio.add_theme_font_size_override("font_size", 12)
	_lbl_patrimonio.add_theme_color_override("font_color", Color("7dffb8"))
	_lbl_patrimonio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(_lbl_patrimonio)

	_lbl_fauna = Label.new()
	_lbl_fauna.text = "LIBRETA DE CAMPO · FAUNA SILVESTRE (0/3)"
	_lbl_fauna.add_theme_font_size_override("font_size", 12)
	_lbl_fauna.add_theme_color_override("font_color", Color("bfe8ff"))
	_lbl_fauna.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(_lbl_fauna)

	_lbl_logros = Label.new()
	_lbl_logros.text = "LOGROS DEL VALLE (0/10)"
	_lbl_logros.add_theme_font_size_override("font_size", 12)
	_lbl_logros.add_theme_color_override("font_color", COLOR_CREMA)
	_lbl_logros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(_lbl_logros)

	raiz.add_child(HSeparator.new())

	var fila_h6 := HBoxContainer.new()
	fila_h6.add_theme_constant_override("separation", 8)
	raiz.add_child(fila_h6)

	_lbl_hito6 = Label.new()
	_lbl_hito6.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_hito6.add_theme_font_size_override("font_size", 12)
	_lbl_hito6.add_theme_color_override("font_color", COLOR_RESALTADO)
	_lbl_hito6.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fila_h6.add_child(_lbl_hito6)

	_btn_exportar_h6 = _boton("Exportar Hito 6", 132.0)
	_btn_exportar_h6.size_flags_horizontal = 0
	_btn_exportar_h6.pressed.connect(func() -> void: exportar_hito6_solicitado.emit())
	fila_h6.add_child(_btn_exportar_h6)


func refrescar(entradas: Array[String], resumen_h6: String = "", resumen_logros: String = "", resumen_pat: String = "", resumen_fauna: String = "") -> void:
	if _lbl_diario == null:
		return
	if entradas.is_empty():
		_lbl_diario.text = "Todavía no registraste acciones en esta sesión. Sembrá en P1 o explorá el Mapa regional."
	else:
		var ultimas: Array[String] = entradas.slice(0, mini(2, entradas.size()))
		_lbl_diario.text = "\n".join(ultimas)
	if _lbl_patrimonio != null and not resumen_pat.is_empty():
		_lbl_patrimonio.text = resumen_pat
	if _lbl_fauna != null and not resumen_fauna.is_empty():
		_lbl_fauna.text = resumen_fauna
	if _lbl_logros != null and not resumen_logros.is_empty():
		_lbl_logros.text = resumen_logros
	if _lbl_hito6 != null and not resumen_h6.is_empty():
		_lbl_hito6.text = resumen_h6


func _boton(texto: String, ancho_min: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, 30.0)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_stylebox_override("normal", _estilo(Color("323438"), Color("7a6a4c"), 6))
	b.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 6))
	return b


func _estilo(fondo: Color, borde: Color, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_left = radio
	s.corner_radius_bottom_right = radio
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s
