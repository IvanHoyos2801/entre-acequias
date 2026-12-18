class_name PanelPostal
extends Control

## Modo Postal / Foto de la Chacra (v4.1.0 · Bloque P2):
## Oculta el HUD para encuadrar la chacra, permite elegir luz del día y marco postal
## ("Saludos desde La Vuelta · Río Negro") y exportar una postal PNG real en user://postales/.

signal luz_cambiada_solicitada()
signal postal_guardada(ruta: String)
signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")
const DIR_POSTALES: String = "user://postales"

const MARCOS: Array[String] = ["postal", "polaroid", "ninguno"]

var modo_marco: String = "postal"
var nombre_chacra: String = "Chacra La Vuelta"
var estacion_nombre: String = "Primavera"
var franja_nombre: String = "Mediodía"
var postales_guardadas: int = 0

var barra_controles: PanelContainer
var marco_capa: Control
var lbl_pie_postal: Label
var lbl_sello_postal: Label
var btn_luz: Button
var btn_marco: Button
var btn_capturar: Button
var btn_salir: Button
var lbl_estado: Label


class MarcoPostalCanvas extends Control:
	var modo: String = "postal"
	var titulo: String = "Chacra La Vuelta"
	var subtitulo: String = "Saludos desde La Vuelta · Río Negro"

	func _draw() -> void:
		if modo == "ninguno":
			return
		var w: float = size.x
		var h: float = size.y
		var borde: float = 20.0 if modo == "postal" else 28.0
		var pie: float = 68.0 if modo == "postal" else 88.0
		var col_papel := Color("f7ecd4") if modo == "postal" else Color("fcfaf4")
		# Marco perimetral de papel postal
		draw_rect(Rect2(0.0, 0.0, w, borde), col_papel, true)
		draw_rect(Rect2(0.0, h - pie, w, pie), col_papel, true)
		draw_rect(Rect2(0.0, 0.0, borde, h), col_papel, true)
		draw_rect(Rect2(w - borde, 0.0, borde, h), col_papel, true)
		# Filete interior dorado/tinta
		draw_rect(Rect2(borde - 1.0, borde - 1.0, w - borde * 2.0 + 2.0, h - borde - pie + 2.0), Color("9e7840"), false, 2.0)
		var f: Font = ThemeDB.fallback_font
		if f:
			draw_string(f, Vector2(borde + 8.0, h - pie + 30.0), subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("2e251a"))
			draw_string(f, Vector2(borde + 8.0, h - pie + 54.0), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("6e5430"))
			if modo == "postal":
				# Sello postal decorativo a la derecha
				var sx: float = w - borde - 168.0
				var sy: float = h - pie + 12.0
				draw_rect(Rect2(sx, sy, 160.0, 44.0), Color("e8d5b0"), true)
				draw_rect(Rect2(sx, sy, 160.0, 44.0), Color("8a3b2a"), false, 1.5)
				draw_string(f, Vector2(sx + 10.0, sy + 19.0), "ALTO VALLE · AR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8a3b2a"))
				draw_string(f, Vector2(sx + 10.0, sy + 36.0), "ENTRE ACEQUIAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("4a3a28"))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	marco_capa = MarcoPostalCanvas.new()
	marco_capa.name = "MarcoPostalCanvas"
	marco_capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marco_capa)

	barra_controles = PanelContainer.new()
	barra_controles.name = "BarraPostal"
	barra_controles.anchor_left = 0.5
	barra_controles.anchor_top = 0.0
	barra_controles.anchor_right = 0.5
	barra_controles.anchor_bottom = 0.0
	barra_controles.offset_left = -360.0
	barra_controles.offset_top = 26.0
	barra_controles.offset_right = 360.0
	barra_controles.offset_bottom = 76.0
	barra_controles.mouse_filter = Control.MOUSE_FILTER_STOP
	barra_controles.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.92), COLOR_RESALTADO, 10))
	add_child(barra_controles)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	barra_controles.add_child(hb)

	btn_luz = _boton("Luz: Mediodía", 136.0)
	btn_luz.name = "BtnPostalLuz"
	btn_luz.pressed.connect(func() -> void: luz_cambiada_solicitada.emit())
	hb.add_child(btn_luz)

	btn_marco = _boton("Marco: Postal", 136.0)
	btn_marco.name = "BtnPostalMarco"
	btn_marco.pressed.connect(ciclar_marco)
	hb.add_child(btn_marco)

	btn_capturar = _boton("Guardar Postal PNG", 168.0)
	btn_capturar.name = "BtnPostalGuardar"
	btn_capturar.add_theme_stylebox_override("normal", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 6))
	btn_capturar.pressed.connect(func() -> void: capturar_postal())
	hb.add_child(btn_capturar)

	lbl_estado = Label.new()
	lbl_estado.text = "WASD/Rueda: encuadrar"
	lbl_estado.add_theme_font_size_override("font_size", 11)
	lbl_estado.add_theme_color_override("font_color", COLOR_CREMA)
	hb.add_child(lbl_estado)

	btn_salir = _boton("Salir (Esc)", 96.0)
	btn_salir.name = "BtnPostalSalir"
	btn_salir.pressed.connect(func() -> void: cerrar_solicitado.emit())
	hb.add_child(btn_salir)
	refrescar_vista()


func configurar_datos(chacra: String, estacion: String, franja: String) -> void:
	nombre_chacra = chacra if not chacra.is_empty() else "Chacra La Vuelta"
	estacion_nombre = estacion
	franja_nombre = franja
	refrescar_vista()


func ciclar_marco() -> String:
	var idx: int = MARCOS.find(modo_marco)
	modo_marco = MARCOS[(idx + 1) % MARCOS.size()] if idx >= 0 else "postal"
	refrescar_vista()
	return modo_marco


func refrescar_vista() -> void:
	if btn_luz:
		btn_luz.text = "%s: %s" % [IdiomaValle.t("POSTAL_LUZ", "Luz"), franja_nombre]
	if btn_marco:
		var nom_m: String = "Postal" if modo_marco == "postal" else ("Polaroid" if modo_marco == "polaroid" else IdiomaValle.t("POSTAL_SIN_MARCO", "Sin marco"))
		btn_marco.text = "%s: %s" % [IdiomaValle.t("POSTAL_MARCO", "Marco"), nom_m]
	if btn_capturar:
		btn_capturar.text = IdiomaValle.t("POSTAL_GUARDAR", "Guardar Postal PNG")
	if btn_salir:
		btn_salir.text = IdiomaValle.t("POSTAL_SALIR", "Salir (Esc)")
	if marco_capa is MarcoPostalCanvas:
		var mc := marco_capa as MarcoPostalCanvas
		mc.modo = modo_marco
		mc.subtitulo = IdiomaValle.t("POSTAL_SALUDO", "Saludos desde %s · Río Negro") % nombre_chacra
		mc.titulo = "%s · %s · Entre Acequias" % [estacion_nombre, franja_nombre]
		mc.queue_redraw()


func capturar_postal(ruta_destino: String = "") -> Dictionary:
	var ruta: String = ruta_destino
	if ruta.is_empty():
		var dir_abs: String = ProjectSettings.globalize_path(DIR_POSTALES)
		DirAccess.make_dir_recursive_absolute(dir_abs)
		var ts: int = int(Time.get_unix_time_from_system())
		var slug: String = nombre_chacra.to_lower().replace(" ", "_")
		ruta = "%s/postal_%s_%d.png" % [DIR_POSTALES, slug, ts]
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ruta).get_base_dir())

	var img: Image = null
	var es_headless: bool = DisplayServer.get_name() == "headless"
	if not es_headless and get_viewport() != null and get_viewport().get_texture() != null:
		var estaba_vis: bool = barra_controles.visible
		barra_controles.visible = false
		img = get_viewport().get_texture().get_image()
		barra_controles.visible = estaba_vis
	if img == null or img.is_empty():
		# Fallback determinístico en modo headless / sin framebuffer GPU
		img = Image.create(640, 360, false, Image.FORMAT_RGBA8)
		img.fill(Color("6da638"))
		if modo_marco != "ninguno":
			var papel := Color("f7ecd4")
			for x in range(640):
				for y in range(12):
					img.set_pixel(x, y, papel)
				for y in range(324, 360):
					img.set_pixel(x, y, papel)
			for y in range(360):
				for x in range(12):
					img.set_pixel(x, y, papel)
				for x in range(628, 640):
					img.set_pixel(x, y, papel)

	var err: int = img.save_png(ProjectSettings.globalize_path(ruta))
	if err != OK:
		if lbl_estado:
			lbl_estado.text = "No se pudo guardar PNG"
		return {"ok": false, "ruta": ruta, "error": err}
	postales_guardadas += 1
	if lbl_estado:
		lbl_estado.text = "✓ Guardada (%d)" % postales_guardadas
	postal_guardada.emit(ruta)
	return {"ok": true, "ruta": ruta, "ancho": img.get_width(), "alto": img.get_height()}


func _boton(texto: String, ancho_min: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, 30.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
