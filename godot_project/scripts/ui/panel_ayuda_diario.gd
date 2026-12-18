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
var _medallas_logros: Dictionary = {}
var _tarjetas_fauna: Dictionary = {}
var _tex_trofeo_oro: Texture2D
var _tex_trofeo_gris: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 3)
	add_child(raiz)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 8)
	raiz.add_child(cab)

	if ResourceLoader.exists("res://assets/sprites/badge_compass.png"):
		var ic_c := TextureRect.new()
		ic_c.texture = load("res://assets/sprites/badge_compass.png")
		ic_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_c.custom_minimum_size = Vector2(22.0, 22.0)
		ic_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cab.add_child(ic_c)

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

	var scroll := ScrollContainer.new()
	scroll.name = "ScrollDiario"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(scroll)

	var cuerpo := VBoxContainer.new()
	cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 4)
	scroll.add_child(cuerpo)

	var lbl_atajos := Label.new()
	lbl_atajos.text = (
		"Atajos: [1/2] Parcela · [P] Plan · [Q/G] Girar 90° · [M] Mapa · [T] Taller · [E] Eventos · [L] Luz día\n"
		+ "[B] Bolsa D2 · [F] Franja · [R] Rotar obra · [Espacio] Centrar · [F1] Diario · [Esc] Cerrar · Doble clic: seguir"
	)
	lbl_atajos.add_theme_font_size_override("font_size", 12)
	lbl_atajos.add_theme_color_override("font_color", COLOR_CREMA)
	lbl_atajos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(lbl_atajos)

	cuerpo.add_child(HSeparator.new())

	var sub := Label.new()
	sub.text = "DIARIO RECIENTE DE LA VUELTA"
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", COLOR_RESALTADO)
	cuerpo.add_child(sub)

	_lbl_diario = Label.new()
	_lbl_diario.text = "Todavía no registraste acciones en esta sesión."
	_lbl_diario.add_theme_font_size_override("font_size", 13)
	_lbl_diario.add_theme_color_override("font_color", Color("d7e8c5"))
	_lbl_diario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_diario)

	cuerpo.add_child(HSeparator.new())

	_lbl_patrimonio = Label.new()
	_lbl_patrimonio.text = "Patrimonio estimado: $R 20"
	_lbl_patrimonio.add_theme_font_size_override("font_size", 11)
	_lbl_patrimonio.add_theme_color_override("font_color", Color("7dffb8"))
	_lbl_patrimonio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_patrimonio)

	_lbl_fauna = Label.new()
	_lbl_fauna.text = "LIBRETA DE CAMPO · FAUNA SILVESTRE (0/3)"
	_lbl_fauna.add_theme_font_size_override("font_size", 12)
	_lbl_fauna.add_theme_color_override("font_color", Color("bfe8ff"))
	_lbl_fauna.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_fauna)

	# Nivel 5/5: Tarjetas visuales de la Libreta de Fauna (sprite real iluminado al avistar o silueta)
	var fila_fauna := HBoxContainer.new()
	fila_fauna.name = "TarjetasFaunaVisual"
	fila_fauna.add_theme_constant_override("separation", 8)
	cuerpo.add_child(fila_fauna)
	for esp in SistemaFauna.ESPECIES:
		var eid: String = str(esp["id"])
		var cf := PanelContainer.new()
		cf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cf.add_theme_stylebox_override("panel", _estilo(Color("1c1e22"), Color("4a616e"), 6))
		fila_fauna.add_child(cf)
		var hbf := HBoxContainer.new()
		hbf.add_theme_constant_override("separation", 6)
		cf.add_child(hbf)
		var tr_f := TextureRect.new()
		tr_f.name = "SprFauna_" + eid
		var rf: String = "res://assets/sprites/fauna_%s.png" % eid
		if ResourceLoader.exists(rf):
			tr_f.texture = load(rf)
		tr_f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_f.custom_minimum_size = Vector2(28.0, 28.0)
		tr_f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_f.modulate = Color(0.18, 0.20, 0.24, 0.85)
		hbf.add_child(tr_f)
		var lf := Label.new()
		lf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lf.add_theme_font_size_override("font_size", 11)
		lf.add_theme_color_override("font_color", Color("9aa3ad"))
		lf.text = "%s · Pendiente" % str(esp["nombre"])
		hbf.add_child(lf)
		_tarjetas_fauna[eid] = {"sprite": tr_f, "label": lf, "panel": cf, "nombre": str(esp["nombre"])}

	_lbl_logros = Label.new()
	_lbl_logros.text = "LOGROS DEL VALLE (0/10)"
	_lbl_logros.add_theme_font_size_override("font_size", 12)
	_lbl_logros.add_theme_color_override("font_color", COLOR_CREMA)
	_lbl_logros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_logros)

	# Nivel 5/5: Vitrina visual de los 10 Logros del Valle con medallas pixel art 22x22
	if ResourceLoader.exists("res://assets/sprites/badge_trophy_gold.png"):
		_tex_trofeo_oro = load("res://assets/sprites/badge_trophy_gold.png")
	if ResourceLoader.exists("res://assets/sprites/badge_trophy_locked.png"):
		_tex_trofeo_gris = load("res://assets/sprites/badge_trophy_locked.png")
	var fila_logros := HBoxContainer.new()
	fila_logros.name = "VitrinaLogrosVisual"
	fila_logros.add_theme_constant_override("separation", 6)
	cuerpo.add_child(fila_logros)
	for def_l in SistemaLogros.DEFINICIONES:
		var lid: String = str(def_l["id"])
		var tr_l := TextureRect.new()
		tr_l.name = "Medalla_" + lid
		tr_l.texture = _tex_trofeo_gris
		tr_l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_l.custom_minimum_size = Vector2(22.0, 22.0)
		tr_l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_l.tooltip_text = "%s: %s" % [str(def_l["titulo"]), str(def_l.get("descripcion", ""))]
		fila_logros.add_child(tr_l)
		_medallas_logros[lid] = tr_l

	cuerpo.add_child(HSeparator.new())

	var fila_h6 := HBoxContainer.new()
	fila_h6.add_theme_constant_override("separation", 8)
	cuerpo.add_child(fila_h6)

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


func refrescar(entradas: Array[String], resumen_h6: String = "", resumen_logros: String = "", resumen_pat: String = "", resumen_fauna: String = "", cumplidos_logros: Dictionary = {}, libreta_fauna_dict: Dictionary = {}, resumen_col: String = "") -> void:
	if _lbl_diario == null:
		return
	if entradas.is_empty():
		_lbl_diario.text = "Todavía no registraste acciones en esta sesión. Sembrá en P1 o explorá el Mapa regional."
	else:
		var ultimas: Array[String] = entradas.slice(0, mini(4, entradas.size()))
		_lbl_diario.text = "\n".join(ultimas)
	if _lbl_patrimonio != null and not resumen_pat.is_empty():
		_lbl_patrimonio.text = (resumen_pat + "\n" + resumen_col) if not resumen_col.is_empty() else resumen_pat
	if _lbl_fauna != null and not resumen_fauna.is_empty():
		_lbl_fauna.text = resumen_fauna
	if _lbl_logros != null and not resumen_logros.is_empty():
		_lbl_logros.text = resumen_logros
	if _lbl_hito6 != null and not resumen_h6.is_empty():
		_lbl_hito6.text = resumen_h6
	for lid in _medallas_logros:
		var tr_m: TextureRect = _medallas_logros[lid]
		var ok_l: bool = bool(cumplidos_logros.get(lid, false))
		tr_m.texture = _tex_trofeo_oro if ok_l else _tex_trofeo_gris
		tr_m.modulate = Color.WHITE if ok_l else Color(0.70, 0.72, 0.76, 0.78)
	for eid in _tarjetas_fauna:
		var tf: Dictionary = _tarjetas_fauna[eid]
		var visto: bool = bool(libreta_fauna_dict.get(eid, false))
		(tf["sprite"] as TextureRect).modulate = Color.WHITE if visto else Color(0.18, 0.20, 0.24, 0.85)
		var lbl_f: Label = tf["label"]
		lbl_f.text = "%s · ★ Avistado" % str(tf["nombre"]) if visto else "%s · Pendiente" % str(tf["nombre"])
		lbl_f.add_theme_color_override("font_color", Color("7dffb8") if visto else Color("9aa3ad"))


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
