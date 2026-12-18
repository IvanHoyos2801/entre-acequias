class_name PanelDialogo
extends PanelContainer

## Caja de diálogo ilustrado estilo RPG cozy (v3.1.0) con retratos pixel art 48x48,
## efecto máquina de escribir (respetando movimiento_reducido) y navegación por páginas.

signal dialogo_cerrado(relato_id: String)
signal opcion_elegida(relato_id: String, opcion_id: String)

const COLOR_CARBON: Color = Color("1f2126")
const COLOR_CREMA: Color = Color("f6eedc")
const COLOR_RESALTADO: Color = Color("f6b94b")
const COLOR_SELECCION: Color = Color("006b60")

var movimiento_reducido: bool = false
var relato_actual: Dictionary = {}
var pagina_idx: int = 0
var _texto_objetivo: String = ""
var _chars_visibles: float = 0.0

var retrato_rect: TextureRect
var lbl_nombre: Label
var lbl_oficio: Label
var lbl_titulo: Label
var lbl_texto: RichTextLabel
var lbl_pagina: Label
var fila_opciones: HBoxContainer
var _btns_opcion: Array[Button] = []
var btn_siguiente: Button
var btn_cerrar: Button


func _ready() -> void:
	name = "PanelDialogoValle"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 0.5
	anchor_top = 1.0
	anchor_right = 0.5
	anchor_bottom = 1.0
	offset_left = -410.0
	offset_top = -340.0
	offset_right = 410.0
	offset_bottom = -196.0
	add_theme_stylebox_override("panel", _estilo(Color(0.11, 0.12, 0.15, 0.96), COLOR_RESALTADO, 12, 2))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	add_child(hb)

	# Marco de retrato pixel art 84x84
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(92.0, 92.0)
	marco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marco.add_theme_stylebox_override("panel", _estilo(Color("16181c"), COLOR_RESALTADO, 8, 2))
	hb.add_child(marco)

	retrato_rect = TextureRect.new()
	retrato_rect.name = "RetratoDialogo"
	retrato_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retrato_rect.custom_minimum_size = Vector2(82.0, 82.0)
	retrato_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco.add_child(retrato_rect)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)

	var fila_cab := HBoxContainer.new()
	fila_cab.add_theme_constant_override("separation", 10)
	vb.add_child(fila_cab)

	lbl_nombre = Label.new()
	lbl_nombre.add_theme_font_size_override("font_size", 16)
	lbl_nombre.add_theme_color_override("font_color", COLOR_RESALTADO)
	fila_cab.add_child(lbl_nombre)

	lbl_oficio = Label.new()
	lbl_oficio.add_theme_font_size_override("font_size", 12)
	lbl_oficio.add_theme_color_override("font_color", Color("b8c4cc"))
	lbl_oficio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_cab.add_child(lbl_oficio)

	lbl_titulo = Label.new()
	lbl_titulo.add_theme_font_size_override("font_size", 12)
	lbl_titulo.add_theme_color_override("font_color", Color("9be3a8"))
	fila_cab.add_child(lbl_titulo)

	lbl_texto = RichTextLabel.new()
	lbl_texto.bbcode_enabled = false
	lbl_texto.fit_content = false
	lbl_texto.scroll_active = false
	lbl_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_texto.add_theme_font_size_override("normal_font_size", 14)
	lbl_texto.add_theme_color_override("default_color", COLOR_CREMA)
	vb.add_child(lbl_texto)

	fila_opciones = HBoxContainer.new()
	fila_opciones.name = "FilaOpcionesDialogo"
	fila_opciones.add_theme_constant_override("separation", 8)
	fila_opciones.visible = false
	vb.add_child(fila_opciones)
	for i in range(2):
		var bo := _crear_btn("BtnOpcionDialogo_%d" % i, "Opción", Color("264a46"), COLOR_RESALTADO)
		bo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx_o: int = i
		bo.pressed.connect(func() -> void: _elegir_opcion(idx_o))
		fila_opciones.add_child(bo)
		_btns_opcion.append(bo)

	var fila_pie := HBoxContainer.new()
	fila_pie.add_theme_constant_override("separation", 8)
	vb.add_child(fila_pie)

	lbl_pagina = Label.new()
	lbl_pagina.add_theme_font_size_override("font_size", 11)
	lbl_pagina.add_theme_color_override("font_color", Color("a8b0b8"))
	lbl_pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_pie.add_child(lbl_pagina)

	btn_cerrar = _crear_btn("BtnCerrarDialogo", "Omitir", Color("2d2e33"), Color("8f7a56"))
	btn_cerrar.pressed.connect(cerrar)
	fila_pie.add_child(btn_cerrar)

	btn_siguiente = _crear_btn("BtnSiguienteDialogo", "Siguiente ▸", COLOR_SELECCION, COLOR_RESALTADO)
	btn_siguiente.pressed.connect(avanzar_o_cerrar)
	fila_pie.add_child(btn_siguiente)


func mostrar_relato(relato: Dictionary) -> void:
	if relato.is_empty():
		return
	relato_actual = relato.duplicate(true)
	pagina_idx = 0
	lbl_nombre.text = str(relato_actual.get("nombre", "Luz Ferreyra"))
	lbl_oficio.text = "· %s" % str(relato_actual.get("oficio", "Alto Valle"))
	lbl_titulo.text = str(relato_actual.get("titulo", ""))
	var ret_id: String = str(relato_actual.get("retrato", "portrait_luz"))
	var ruta_hd: String = "res://assets/sprites_hd/%s_hd.png" % ret_id
	var ruta: String = "res://assets/sprites/%s.png" % ret_id
	if ResourceLoader.exists(ruta_hd):
		retrato_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		retrato_rect.texture = load(ruta_hd)
	elif ResourceLoader.exists(ruta):
		retrato_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		retrato_rect.texture = load(ruta)
	_cargar_pagina()
	visible = true
	if not movimiento_reducido:
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.16)
	else:
		modulate.a = 1.0


func _cargar_pagina() -> void:
	var pags: Array = relato_actual.get("paginas", [])
	if pags.is_empty():
		cerrar()
		return
	pagina_idx = clampi(pagina_idx, 0, pags.size() - 1)
	_texto_objetivo = str(pags[pagina_idx])
	lbl_texto.text = _texto_objetivo
	if movimiento_reducido:
		_chars_visibles = float(_texto_objetivo.length())
		lbl_texto.visible_characters = -1
	else:
		_chars_visibles = 0.0
		lbl_texto.visible_characters = 0
	lbl_pagina.text = "Página %d de %d" % [pagina_idx + 1, pags.size()]
	var es_ultima: bool = pagina_idx >= pags.size() - 1
	var opciones: Array = relato_actual.get("opciones", [])
	var mostrar_ops: bool = es_ultima and not opciones.is_empty()
	fila_opciones.visible = mostrar_ops
	offset_top = -376.0 if mostrar_ops else -340.0
	if mostrar_ops:
		for i in range(_btns_opcion.size()):
			var b: Button = _btns_opcion[i]
			if i < opciones.size():
				var op: Dictionary = opciones[i]
				b.visible = true
				b.text = str(op.get("texto", "Elegir"))
				b.set_meta("opcion_id", str(op.get("id", "")))
			else:
				b.visible = false
		btn_siguiente.visible = false
		btn_cerrar.text = "Después"
	else:
		btn_siguiente.visible = true
		btn_siguiente.text = "Entendido ✓" if es_ultima else "Siguiente ▸"
		btn_cerrar.text = "Omitir"


func _elegir_opcion(idx: int) -> void:
	if not visible or idx < 0 or idx >= _btns_opcion.size():
		return
	var rid: String = str(relato_actual.get("id", ""))
	var op_id: String = str(_btns_opcion[idx].get_meta("opcion_id", ""))
	if rid.is_empty() or op_id.is_empty():
		return
	visible = false
	opcion_elegida.emit(rid, op_id)


func avanzar_o_cerrar() -> void:
	if not visible:
		return
	# Si todavía está escribiendo, completar el texto al primer clic
	if lbl_texto.visible_characters >= 0 and lbl_texto.visible_characters < _texto_objetivo.length():
		lbl_texto.visible_characters = -1
		_chars_visibles = float(_texto_objetivo.length())
		return
	var pags: Array = relato_actual.get("paginas", [])
	if pagina_idx + 1 < pags.size():
		pagina_idx += 1
		_cargar_pagina()
	elif fila_opciones.visible:
		# En visitas con decisión, elegir requiere pulsar explícitamente una opción (o Omitir/Esc)
		return
	else:
		cerrar()


func cerrar() -> void:
	if not visible:
		return
	var rid: String = str(relato_actual.get("id", ""))
	visible = false
	dialogo_cerrado.emit(rid)


func _process(delta: float) -> void:
	if not visible or movimiento_reducido:
		return
	if lbl_texto.visible_characters >= 0 and lbl_texto.visible_characters < _texto_objetivo.length():
		_chars_visibles += delta * 42.0
		var n: int = int(_chars_visibles)
		if n >= _texto_objetivo.length():
			lbl_texto.visible_characters = -1
		else:
			lbl_texto.visible_characters = n


func _crear_btn(nom: String, txt: String, fondo: Color, borde: Color) -> Button:
	var b := Button.new()
	b.name = nom
	b.text = txt
	b.custom_minimum_size = Vector2(104.0, 28.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_stylebox_override("normal", _estilo(fondo, borde, 7, 1))
	b.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 7, 2))
	b.add_theme_stylebox_override("pressed", _estilo(Color("004d45"), COLOR_RESALTADO, 7, 2))
	return b


func _estilo(fondo: Color, borde: Color, radio: int, grosor: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = grosor
	s.border_width_top = grosor
	s.border_width_right = grosor
	s.border_width_bottom = grosor
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_left = radio
	s.corner_radius_bottom_right = radio
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0.0, 3.0)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s
