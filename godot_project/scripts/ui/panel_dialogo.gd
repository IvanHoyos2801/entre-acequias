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

const EMOCIONES_CONFIG: Dictionary = {
	"alegre": {"etiqueta": "Alegre", "simbolo": "✦", "color": Color("f6b94b")},
	"sorprendido": {"etiqueta": "Entusiasmado", "simbolo": "!", "color": Color("ff8c61")},
	"pensativo": {"etiqueta": "Reflexivo", "simbolo": "···", "color": Color("7bc8f6")},
	"calido": {"etiqueta": "Cálido", "simbolo": "♥", "color": Color("9be3a8")},
}

var movimiento_reducido: bool = false
var relato_actual: Dictionary = {}
var pagina_idx: int = 0
var emocion_actual: String = "calido"
var _texto_objetivo: String = ""
var _chars_visibles: float = 0.0
var _tiempo_anim: float = 0.0

var marco_retrato: PanelContainer
var retrato_rect: TextureRect
var badge_emocion: Label
var lbl_nombre: Label
var lbl_oficio: Label
var lbl_emocion: Label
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

	# Marco de retrato HD 92x92 con badge emocional vivo (v4.8.0)
	marco_retrato = PanelContainer.new()
	marco_retrato.name = "MarcoRetratoDialogo"
	marco_retrato.custom_minimum_size = Vector2(92.0, 92.0)
	marco_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marco_retrato.add_theme_stylebox_override("panel", _estilo(Color("16181c"), COLOR_RESALTADO, 8, 2))
	hb.add_child(marco_retrato)

	var cont_ret := Control.new()
	cont_ret.custom_minimum_size = Vector2(82.0, 82.0)
	marco_retrato.add_child(cont_ret)

	retrato_rect = TextureRect.new()
	retrato_rect.name = "RetratoDialogo"
	retrato_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retrato_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	retrato_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato_rect.pivot_offset = Vector2(41.0, 41.0)
	cont_ret.add_child(retrato_rect)

	badge_emocion = Label.new()
	badge_emocion.name = "BadgeEmocionDialogo"
	badge_emocion.text = "♥"
	badge_emocion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_emocion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_emocion.anchor_left = 1.0
	badge_emocion.anchor_top = 0.0
	badge_emocion.anchor_right = 1.0
	badge_emocion.anchor_bottom = 0.0
	badge_emocion.offset_left = -24.0
	badge_emocion.offset_top = -4.0
	badge_emocion.offset_right = 4.0
	badge_emocion.offset_bottom = 20.0
	badge_emocion.add_theme_font_size_override("font_size", 13)
	badge_emocion.add_theme_color_override("font_color", COLOR_RESALTADO)
	badge_emocion.add_theme_stylebox_override("normal", _estilo(Color(0.10, 0.11, 0.14, 0.94), COLOR_RESALTADO, 10, 1))
	cont_ret.add_child(badge_emocion)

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
	fila_cab.add_child(lbl_oficio)

	lbl_emocion = Label.new()
	lbl_emocion.name = "EtiquetaEmocionDialogo"
	lbl_emocion.add_theme_font_size_override("font_size", 11)
	lbl_emocion.add_theme_color_override("font_color", COLOR_RESALTADO)
	lbl_emocion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_cab.add_child(lbl_emocion)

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


static func inferir_emocion(texto: String, relato: Dictionary = {}, idx_pag: int = 0) -> String:
	var lista_em: Array = relato.get("emociones", [])
	if idx_pag >= 0 and idx_pag < lista_em.size():
		var e_ex: String = str(lista_em[idx_pag])
		if EMOCIONES_CONFIG.has(e_ex):
			return e_ex
	var e_uni: String = str(relato.get("emocion", ""))
	if EMOCIONES_CONFIG.has(e_uni):
		return e_uni
	var low: String = texto.to_lower()
	if low.contains("!?") or low.contains("¡¿") or low.contains("impecable") or low.contains("fauna") or low.contains("guau") or low.contains("estreno") or low.contains("increíble") or low.contains("mirá"):
		return "sorprendido"
	if low.contains("?") or low.contains("¿") or low.contains("secreto") or low.contains("conviene") or low.contains("ahorr") or low.contains("recordá") or low.contains("si después"):
		return "pensativo"
	if low.contains("!") or low.contains("¡") or low.contains("alegría") or low.contains("brindis") or low.contains("gracias") or low.contains("bienven"):
		return "alegre"
	return "calido"


func _aplicar_expresion(emocion: String) -> void:
	emocion_actual = emocion if EMOCIONES_CONFIG.has(emocion) else "calido"
	var cfg: Dictionary = EMOCIONES_CONFIG[emocion_actual]
	var col_e: Color = cfg["color"]
	var sim_e: String = str(cfg["simbolo"])
	var etq_e: String = str(cfg["etiqueta"])
	if badge_emocion:
		badge_emocion.text = sim_e
		badge_emocion.add_theme_color_override("font_color", col_e)
		var st_b := _estilo(Color(0.10, 0.11, 0.14, 0.94), col_e, 10, 1)
		st_b.content_margin_left = 4.0
		st_b.content_margin_right = 4.0
		st_b.content_margin_top = 1.0
		st_b.content_margin_bottom = 1.0
		badge_emocion.add_theme_stylebox_override("normal", st_b)
	if lbl_emocion:
		lbl_emocion.text = "%s %s" % [sim_e, etq_e]
		lbl_emocion.add_theme_color_override("font_color", col_e)
	if marco_retrato:
		marco_retrato.add_theme_stylebox_override("panel", _estilo(Color("16181c"), col_e, 8, 2))
	if retrato_rect:
		retrato_rect.rotation = 0.0
		if not movimiento_reducido:
			retrato_rect.scale = Vector2(0.93, 0.93)
			var tw_r := create_tween()
			tw_r.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw_r.tween_property(retrato_rect, "scale", Vector2.ONE, 0.18)
		else:
			retrato_rect.scale = Vector2.ONE


func _cargar_pagina() -> void:
	var pags: Array = relato_actual.get("paginas", [])
	if pags.is_empty():
		cerrar()
		return
	pagina_idx = clampi(pagina_idx, 0, pags.size() - 1)
	_texto_objetivo = str(pags[pagina_idx])
	_tiempo_anim = 0.0
	_aplicar_expresion(inferir_emocion(_texto_objetivo, relato_actual, pagina_idx))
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
	if not visible:
		return
	if movimiento_reducido:
		if retrato_rect:
			retrato_rect.rotation = 0.0
			retrato_rect.scale = Vector2.ONE
		return
	_tiempo_anim += delta
	var escribiendo: bool = lbl_texto.visible_characters >= 0 and lbl_texto.visible_characters < _texto_objetivo.length()
	if escribiendo:
		_chars_visibles += delta * 42.0
		var n: int = int(_chars_visibles)
		if n >= _texto_objetivo.length():
			lbl_texto.visible_characters = -1
		else:
			lbl_texto.visible_characters = n
	# Expresión orgánica del retrato al hablar y respirar (v4.8.0)
	if retrato_rect:
		retrato_rect.pivot_offset = retrato_rect.size * 0.5
		if escribiendo:
			match emocion_actual:
				"alegre":
					retrato_rect.rotation = sin(_tiempo_anim * 7.5) * 0.042
					retrato_rect.scale = Vector2(1.0 + absf(sin(_tiempo_anim * 7.5)) * 0.025, 1.0 + absf(sin(_tiempo_anim * 7.5)) * 0.032)
				"sorprendido":
					retrato_rect.rotation = sin(_tiempo_anim * 10.5) * 0.055
					retrato_rect.scale = Vector2(1.03, 1.03 + absf(sin(_tiempo_anim * 9.0)) * 0.03)
				"pensativo":
					retrato_rect.rotation = -0.025 + sin(_tiempo_anim * 2.8) * 0.024
					retrato_rect.scale = Vector2(1.0, 1.0 + sin(_tiempo_anim * 2.8) * 0.015)
				_:
					retrato_rect.rotation = sin(_tiempo_anim * 5.2) * 0.024
					retrato_rect.scale = Vector2(1.0, 1.0 + sin(_tiempo_anim * 5.2) * 0.02)
		else:
			var resp_d: float = sin(_tiempo_anim * 2.2)
			retrato_rect.rotation = lerpf(retrato_rect.rotation, resp_d * 0.012, minf(1.0, delta * 6.0))
			retrato_rect.scale = retrato_rect.scale.lerp(Vector2(1.0, 1.0 + resp_d * 0.012), minf(1.0, delta * 6.0))
	if badge_emocion:
		var pulso_b: float = 0.0 if movimiento_reducido else sin(_tiempo_anim * 4.2) * 1.8
		badge_emocion.offset_top = -4.0 + pulso_b
		badge_emocion.offset_bottom = 20.0 + pulso_b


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
