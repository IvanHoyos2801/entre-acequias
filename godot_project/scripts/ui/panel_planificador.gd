class_name PanelPlanificador
extends PanelContainer

## Modal "¿Cuándo volvés?" (GDD §4 · Planificar la próxima visita).
## Permite elegir 15 min, 2 horas, 8 horas o Mañana (24 h), muestra la tabla
## comparativa de margen y agua sobrante, avisa si hay pedido abierto y
## permite confirmar la siembra recomendada (nunca activa alarmas ni ejecuta solo).

signal cerrar_solicitado()
signal confirmar_siembra_solicitada(parcela_idx: int, receta_id: String)

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var horizonte_actual_id: String = "2h"
var _botones_horizonte: Dictionary = {}
var _lbl_resumen: Label
var _lbl_aviso_pedido: Label
var _lbl_tabla: Label
var _btn_confirmar: Button
var _ultima_recomendada: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 6)
	add_child(raiz)

	var cab := HBoxContainer.new()
	raiz.add_child(cab)

	var tit := Label.new()
	tit.text = "¿CUÁNDO VOLVÉS?  ·  PLANIFICADOR DE LA PRÓXIMA VISITA"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.clip_text = true
	tit.add_theme_font_size_override("font_size", 14)
	tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(tit)

	var btn_cerrar := _boton("Cerrar", 80.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var scroll_p := ScrollContainer.new()
	scroll_p.name = "ScrollPlanificador"
	scroll_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_p.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(scroll_p)

	var cuerpo := VBoxContainer.new()
	cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 6)
	scroll_p.add_child(cuerpo)

	var nota := Label.new()
	nota.text = "Elegí tu próximo horario de regreso. La chacra compara margen directo y agua sobrante sin activar alarmas."
	nota.add_theme_font_size_override("font_size", 12)
	nota.add_theme_color_override("font_color", Color("d4ccb8"))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(nota)

	var fila_h := HBoxContainer.new()
	fila_h.add_theme_constant_override("separation", 8)
	cuerpo.add_child(fila_h)

	for h in SistemaPlanificador.HORIZONTES:
		var hid: String = str(h["id"])
		var b := _boton(str(h["etiqueta"]), 110.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			horizonte_actual_id = hid
			if _modelo_cache != null:
				refrescar(_modelo_cache, _parcela_cache)
		)
		fila_h.add_child(b)
		_botones_horizonte[hid] = b

	cuerpo.add_child(HSeparator.new())

	_lbl_resumen = Label.new()
	_lbl_resumen.add_theme_font_size_override("font_size", 14)
	_lbl_resumen.add_theme_color_override("font_color", Color("7dffb8"))
	_lbl_resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_resumen)

	_lbl_aviso_pedido = Label.new()
	_lbl_aviso_pedido.add_theme_font_size_override("font_size", 12)
	_lbl_aviso_pedido.add_theme_color_override("font_color", COLOR_RESALTADO)
	_lbl_aviso_pedido.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_aviso_pedido)

	_lbl_tabla = Label.new()
	_lbl_tabla.add_theme_font_size_override("font_size", 12)
	_lbl_tabla.add_theme_color_override("font_color", COLOR_CREMA)
	_lbl_tabla.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_child(_lbl_tabla)

	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 8)
	raiz.add_child(pie)

	_btn_confirmar = _boton("Confirmar siembra recomendada", 260.0)
	_btn_confirmar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_confirmar.pressed.connect(func() -> void:
		if not _ultima_recomendada.is_empty():
			confirmar_siembra_solicitada.emit(int(_ultima_recomendada["parcela_idx"]), str(_ultima_recomendada["receta"]))
	)
	pie.add_child(_btn_confirmar)


var _modelo_cache: Object = null
var _parcela_cache: int = 0


func seleccionar_horizonte(horizonte_id: String, modelo: Object = null, parcela_idx: int = 0) -> void:
	horizonte_actual_id = horizonte_id
	if modelo != null:
		refrescar(modelo, parcela_idx)


func refrescar(modelo: Object, parcela_preferida: int = 0) -> void:
	_modelo_cache = modelo
	_parcela_cache = parcela_preferida
	if _lbl_resumen == null:
		return

	var seg_sel: int = 7200
	var etiq_sel: String = "2 horas"
	for h in SistemaPlanificador.HORIZONTES:
		var hid: String = str(h["id"])
		var activo: bool = (hid == horizonte_actual_id)
		if activo:
			seg_sel = int(h["segundos"])
			etiq_sel = str(h["etiqueta"])
		if _botones_horizonte.has(hid):
			var b: Button = _botones_horizonte[hid]
			b.add_theme_stylebox_override("normal", _estilo(COLOR_SELECCION if activo else Color("323438"), COLOR_RESALTADO if activo else Color("7a6a4c"), 6))

	var res: Dictionary = SistemaPlanificador.evaluar_horizonte(modelo, seg_sel, parcela_preferida)
	var aviso_ped: String = str(res.get("aviso_pedido", ""))
	_lbl_aviso_pedido.visible = not aviso_ped.is_empty()
	_lbl_aviso_pedido.text = "Aviso de pedido: " + aviso_ped

	if bool(res["ok"]):
		var rec: Dictionary = res["recomendada"]
		_ultima_recomendada = rec
		var bono_txt: String = " (+1 rotación)" if bool(rec["bono_rotacion"]) else ""
		var compra_txt: String = "semilla propia" if int(rec["costo_compra"]) == 0 else "compra semilla $R %d · te quedan $R %d" % [int(rec["costo_compra"]), int(rec["saldo_restante"])]
		_lbl_resumen.add_theme_color_override("font_color", Color("7dffb8"))
		_lbl_resumen.text = "Si volvés en %s → %s en Parcela %d\nSalida: %d u%s (margen +$R %d)  ·  Agua sobrante: %d  ·  %s" % [
			etiq_sel,
			str(rec["nombre"]),
			int(rec["parcela_idx"]) + 1,
			int(rec["salida"]),
			bono_txt,
			int(rec["margen"]),
			int(rec["agua_sobrante"]),
			compra_txt,
		]
		_btn_confirmar.disabled = false
		_btn_confirmar.text = "Confirmar: Sembrar %s en P%d" % [str(rec["nombre"]), int(rec["parcela_idx"]) + 1]
	else:
		_ultima_recomendada = {}
		_lbl_resumen.add_theme_color_override("font_color", Color("ffb58a"))
		_lbl_resumen.text = str(res["motivo"])
		_btn_confirmar.disabled = true
		_btn_confirmar.text = "Sin opción lista para confirmar en %s" % etiq_sel

	var tabla: Array[Dictionary] = SistemaPlanificador.evaluar_todos_los_horizontes(modelo, parcela_preferida)
	var lineas: Array[String] = ["Comparativa rápida por horario (margen al vender / agua que queda):"]
	for fila in tabla:
		if bool(fila["ok"]):
			var r: Dictionary = fila["recomendada"]
			var marca: String = "▶ " if str(fila["id"]) == horizonte_actual_id else "· "
			lineas.append("%s%-14s → %-22s | Margen +$R %d | Agua sobrante: %d" % [
				marca,
				str(fila["etiqueta"]),
				str(r["nombre"]),
				int(r["margen"]),
				int(r["agua_sobrante"]),
			])
		else:
			lineas.append("· %-14s → %s" % [str(fila["etiqueta"]), "Sin lote a tiempo"])
	_lbl_tabla.text = "\n".join(lineas)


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
