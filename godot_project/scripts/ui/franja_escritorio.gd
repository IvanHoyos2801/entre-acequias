class_name FranjaEscritorio
extends PanelContainer

## Vista lateral de escritorio (720 x 120 píxeles lógicos) de La Vuelta.
## Lee la misma simulación y reloj que la vista isométrica; nunca crea eventos económicos.
## Contrato: specifications/desktop_mode.md y documentation/02-Arte.md (§38 F3).

signal abrir_solicitado(estacion_enfoque: String)
signal parcela_seguida_cambiada(indice: int)
signal transparencia_alternada(transparente: bool)

const ANCHO_LOGICO: float = 720.0
const ALTO_LOGICO: float = 120.0
const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var parcela_seguida: int = 0
var usar_fondo_opaco: bool = true
var siempre_encima: bool = false
var movimiento_reducido: bool = false
var estacion_proxima: String = "parcela_1"
var _anim: float = 0.0

var vista_datos: Dictionary = {
	"agua": 12,
	"agua_max": 12,
	"pesos_libres": 20,
	"parcela_nombre": "Parcela 1",
	"parcela_estado": "libre",
	"parcela_cultivo": "",
	"parcela_progreso": 0.0,
	"parcela_texto": "libre",
	"molino_activo": false,
	"molino_texto": "libre",
	"molino_producto": "",
	"luz_activa": false,
	"luz_estado": "libre",
	"gallinero_construido": false,
	"gallinero_activo": false,
	"gallinero_texto": "libre",
	"resumen_linea": "Sin tareas activas",
}

var _lienzo: Control
var _etiqueta_estado: Label
var _btn_parcela: Button
var _btn_fondo: Button
var _btn_fijar: Button
var _btn_abrir: Button


func _ready() -> void:
	custom_minimum_size = Vector2(ANCHO_LOGICO, ALTO_LOGICO)
	size = Vector2(ANCHO_LOGICO, ALTO_LOGICO)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_aplicar_estilo_fondo()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	_lienzo = Control.new()
	_lienzo.name = "LienzoLateral"
	_lienzo.custom_minimum_size = Vector2(ANCHO_LOGICO - 16.0, 74.0)
	_lienzo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lienzo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lienzo.draw.connect(_dibujar_franja)
	_lienzo.gui_input.connect(_al_input_lienzo)
	vbox.add_child(_lienzo)

	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 8)
	vbox.add_child(barra)

	_etiqueta_estado = Label.new()
	_etiqueta_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etiqueta_estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_etiqueta_estado.add_theme_font_size_override("font_size", 13)
	_etiqueta_estado.add_theme_color_override("font_color", COLOR_CREMA)
	barra.add_child(_etiqueta_estado)

	_btn_parcela = Button.new()
	_btn_parcela.name = "BtnSeguirParcela"
	_btn_parcela.text = "Seguir P1"
	_btn_parcela.custom_minimum_size = Vector2(82.0, 26.0)
	_btn_parcela.pressed.connect(_alternar_parcela)
	barra.add_child(_btn_parcela)

	_btn_fondo = Button.new()
	_btn_fondo.name = "BtnFondoFranja"
	_btn_fondo.text = "Opaco"
	_btn_fondo.custom_minimum_size = Vector2(68.0, 26.0)
	_btn_fondo.pressed.connect(_alternar_fondo)
	barra.add_child(_btn_fondo)

	_btn_fijar = Button.new()
	_btn_fijar.name = "BtnFijarFranja"
	_btn_fijar.text = "Fijar"
	_btn_fijar.custom_minimum_size = Vector2(62.0, 26.0)
	_btn_fijar.disabled = OS.has_feature("web")
	_btn_fijar.pressed.connect(_alternar_fijar)
	barra.add_child(_btn_fijar)

	_btn_abrir = Button.new()
	_btn_abrir.name = "BtnAbrirDesdeFranja"
	_btn_abrir.text = "Abrir"
	_btn_abrir.custom_minimum_size = Vector2(74.0, 26.0)
	_btn_abrir.pressed.connect(func() -> void: abrir_solicitado.emit(estacion_proxima))
	barra.add_child(_btn_abrir)


func _process(delta: float) -> void:
	if not visible:
		return
	if not movimiento_reducido and (bool(vista_datos.get("molino_activo", false)) or bool(vista_datos.get("luz_activa", false))):
		_anim += delta
		if _lienzo:
			_lienzo.queue_redraw()


func _aplicar_estilo_fondo() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = COLOR_CARBON if usar_fondo_opaco else Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.72)
	s.border_color = COLOR_RESALTADO
	s.border_width_left = 2
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = 8
	s.corner_radius_top_right = 8
	s.corner_radius_bottom_left = 8
	s.corner_radius_bottom_right = 8
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", s)


func _alternar_parcela() -> void:
	parcela_seguida = 1 - parcela_seguida
	if _btn_parcela:
		_btn_parcela.text = "Seguir P%d" % (parcela_seguida + 1)
	parcela_seguida_cambiada.emit(parcela_seguida)


func _alternar_fondo() -> void:
	# En entornos sin soporte de transparencia, conservar fondo opaco seguro.
	var soporta_transparencia: bool = DisplayServer.get_name() != "headless"
	usar_fondo_opaco = true if not soporta_transparencia else (not usar_fondo_opaco)
	if _btn_fondo:
		_btn_fondo.text = "Opaco" if usar_fondo_opaco else "Transp."
	_aplicar_estilo_fondo()
	transparencia_alternada.emit(not usar_fondo_opaco)


func _alternar_fijar() -> void:
	siempre_encima = not siempre_encima
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, siempre_encima)
	if _btn_fijar:
		_btn_fijar.text = "Fija ✓" if siempre_encima else "Fijar"


func _al_input_lienzo(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		var w: float = _lienzo.size.x
		if event.position.x < w * 0.36:
			abrir_solicitado.emit("parcela_%d" % (parcela_seguida + 1))
		elif event.position.x > w * 0.68:
			abrir_solicitado.emit("molino")
		else:
			abrir_solicitado.emit(estacion_proxima)


func actualizar_vista(datos: Dictionary) -> void:
	vista_datos = datos.duplicate(true)
	if bool(vista_datos.get("molino_activo", false)):
		estacion_proxima = "molino"
	elif str(vista_datos.get("parcela_estado", "libre")) != "libre":
		estacion_proxima = "parcela_%d" % (parcela_seguida + 1)
	elif bool(vista_datos.get("gallinero_activo", false)):
		estacion_proxima = "gallinero"
	else:
		estacion_proxima = "parcela_%d" % (parcela_seguida + 1)

	if _btn_parcela:
		_btn_parcela.text = "Seguir P%d" % (parcela_seguida + 1)
	if _etiqueta_estado:
		_etiqueta_estado.text = "Agua %d/%d  ·  $R %d  ·  %s" % [
			int(vista_datos.get("agua", 12)),
			int(vista_datos.get("agua_max", 12)),
			int(vista_datos.get("pesos_libres", 20)),
			str(vista_datos.get("resumen_linea", "")),
		]
	if _lienzo:
		_lienzo.queue_redraw()


func _dibujar_franja() -> void:
	var w: float = _lienzo.size.x
	var h: float = _lienzo.size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Cielo y suelo rural continuo (referencia 05-escritorio.png)
	_lienzo.draw_rect(Rect2(0.0, 0.0, w, h * 0.62), Color("7ec8e3"), true)
	_lienzo.draw_rect(Rect2(0.0, h * 0.62, w, h * 0.38), Color("6aa83a"), true)
	# Camino central de tierra
	_lienzo.draw_rect(Rect2(w * 0.32, h * 0.68, w * 0.36, h * 0.24), Color("b89262"), true)
	# Acequia azul cruzando el fondo
	_lienzo.draw_rect(Rect2(0.0, h * 0.57, w, 5.0), Color("24a8c8"), true)

	# Izquierda: Parcela seguida
	var p_rect := Rect2(22.0, h * 0.64, 175.0, 20.0)
	var p_est: String = str(vista_datos.get("parcela_estado", "libre"))
	_lienzo.draw_rect(p_rect, Color("5e3c23") if p_est == "activa" else Color("8b5e3c"), true)
	_lienzo.draw_rect(p_rect, Color("3f2614"), false, 1.5)
	if p_est == "activa":
		var prog: float = clampf(float(vista_datos.get("parcela_progreso", 0.0)), 0.0, 1.0)
		var alto_brote: float = 6.0 + prog * 12.0
		var col_cult: Color = Color("f4c44e") if prog >= 0.85 else Color("7bc938")
		for i in range(9):
			var px: float = 34.0 + float(i) * 18.0
			_lienzo.draw_line(Vector2(px, h * 0.66), Vector2(px, h * 0.66 - alto_brote), col_cult, 2.5)

	# Centro: Protagonista y Luz en el camino
	var base_camino_y: float = h * 0.72
	_dibujar_figura_lateral(Vector2(w * 0.42, base_camino_y), Color("c84b31"), Color("e6c26e"))
	if bool(vista_datos.get("luz_activa", false)):
		var lx: float = w * 0.54
		if not movimiento_reducido and str(vista_datos.get("luz_estado", "")) == "esperando_molino":
			lx += sin(_anim * 3.0) * 6.0
		_dibujar_figura_lateral(Vector2(lx, base_camino_y), Color("006b60"), Color("f6b94b"))

	# Derecha: Molino (y gallinero si está construido)
	var mx: float = w - 130.0
	var my: float = h * 0.68
	_lienzo.draw_line(Vector2(mx - 12.0, my), Vector2(mx, my - 38.0), Color("5a4e44"), 3.0)
	_lienzo.draw_line(Vector2(mx + 12.0, my), Vector2(mx, my - 38.0), Color("5a4e44"), 3.0)
	var m_activo: bool = bool(vista_datos.get("molino_activo", false))
	var ang: float = _anim * 2.2 if (m_activo and not movimiento_reducido) else 0.4
	for i in range(4):
		var a: float = ang + float(i) * (PI * 0.5)
		_lienzo.draw_line(Vector2(mx, my - 38.0), Vector2(mx + cos(a) * 15.0, my - 38.0 + sin(a) * 15.0), COLOR_RESALTADO if m_activo else Color("c9b99b"), 2.5)

	if bool(vista_datos.get("gallinero_construido", false)):
		var gx: float = w - 64.0
		_lienzo.draw_rect(Rect2(gx - 18.0, my - 18.0, 36.0, 18.0), Color("a67444"), true)
		_lienzo.draw_colored_polygon(PackedVector2Array([Vector2(gx - 21.0, my - 18.0), Vector2(gx, my - 30.0), Vector2(gx + 21.0, my - 18.0)]), Color("c84b31"))
		_lienzo.draw_circle(Vector2(gx - 8.0, my - 2.0), 3.0, Color("fff6e0"))
		_lienzo.draw_circle(Vector2(gx + 6.0, my - 2.0), 3.0, Color("e6c26e"))

	# Etiquetas claras de lectura rápida
	var f: Font = ThemeDB.fallback_font
	if f:
		var txt_p: String = "%s · %s" % [str(vista_datos.get("parcela_nombre", "P1")), str(vista_datos.get("parcela_texto", "libre"))]
		_lienzo.draw_string(f, Vector2(22.0, 16.0), txt_p, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_CARBON)
		var txt_m: String = "Molino · %s" % str(vista_datos.get("molino_texto", "libre"))
		_lienzo.draw_string(f, Vector2(w - 190.0, 16.0), txt_m, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_CARBON)


func _dibujar_figura_lateral(pies: Vector2, camisa: Color, sombrero: Color) -> void:
	_lienzo.draw_rect(Rect2(pies.x - 4.0, pies.y - 10.0, 8.0, 10.0), Color("2f5373"), true)
	_lienzo.draw_rect(Rect2(pies.x - 5.0, pies.y - 20.0, 10.0, 10.0), camisa, true)
	_lienzo.draw_circle(Vector2(pies.x, pies.y - 24.0), 4.0, Color("f0c29a"))
	_lienzo.draw_rect(Rect2(pies.x - 7.0, pies.y - 29.0, 14.0, 3.0), sombrero, true)
