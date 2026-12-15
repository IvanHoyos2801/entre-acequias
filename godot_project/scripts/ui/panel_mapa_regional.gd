class_name PanelMapaRegional
extends PanelContainer

## Mapa regional de Argentina (6 regiones de regions.json), selector de estación austral,
## gestión del Tambo en Colonia La Espiga (Pampa) y puestos productivos de Patagonia, Cuyo, Litoral y NOA.

signal comando_ejecutado()
signal estacion_cambiada(nueva_estacion: String)
signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var modelo
var _region_vista: String = "valle"
var _lbl_region: Label
var _lbl_tambo: Label
var _lbl_puesto: Label
var _lbl_feedback: Label
var _botones_reg: Dictionary = {}
var _btn_estacion: Button
var _caja_tambo: VBoxContainer
var _caja_puesto: VBoxContainer
var _btn_hab_tambo: Button
var _btn_fardo: Button
var _btn_ordene: Button
var _btn_despachar: Button
var _btn_hab_puesto: Button
var _btn_ciclo_puesto: Button
var _btn_remito_puesto: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	add_child(raiz)

	var cab := HBoxContainer.new()
	raiz.add_child(cab)
	var tit := Label.new()
	tit.text = "RUTAS DE ARGENTINA  ·  ESTACIONES, TAMBO Y PUESTOS REGIONALES"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_size_override("font_size", 15)
	tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(tit)

	_btn_estacion = _boton("Estación: Primavera", 175.0)
	_btn_estacion.size_flags_horizontal = 0
	_btn_estacion.pressed.connect(_ciclar_estacion)
	cab.add_child(_btn_estacion)

	var btn_cerrar := _boton("Cerrar", 84.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	# Grilla con las 6 regiones oficiales del catálogo regions.json
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 6)
	raiz.add_child(grilla)

	var cat := Catalogo.por_defecto()
	for reg_id in ["valle", "patagonia", "pampa", "cuyo", "litoral", "noa"]:
		var reg: Dictionary = cat.obtener("regions", reg_id)
		var b := _boton("%s · %s" % [str(reg.get("name", reg_id)), str(reg.get("town", ""))], 220.0)
		b.pressed.connect(func() -> void:
			_region_vista = reg_id
			if modelo:
				modelo.d["regiones"]["region_seleccionada"] = reg_id
			refrescar(modelo)
		)
		grilla.add_child(b)
		_botones_reg[reg_id] = b

	_lbl_region = _etiqueta()
	raiz.add_child(_lbl_region)

	var sep := HSeparator.new()
	raiz.add_child(sep)

	# Sección 1: Tambo Holando Argentino (visible en Valle / Pampa)
	_caja_tambo = VBoxContainer.new()
	_caja_tambo.add_theme_constant_override("separation", 6)
	raiz.add_child(_caja_tambo)

	_lbl_tambo = _etiqueta()
	_caja_tambo.add_child(_lbl_tambo)

	var fila_t := HBoxContainer.new()
	fila_t.add_theme_constant_override("separation", 8)
	_caja_tambo.add_child(fila_t)

	_btn_hab_tambo = _boton("Habilitar Tambo ($R 120)", 180.0)
	_btn_hab_tambo.pressed.connect(func() -> void:
		_ejecutar(modelo.habilitar_tambo(_ahora()), "Tambo habilitado en Colonia La Espiga (2 vacas Holando).", "Ya habilitado o saldo insuficiente ($R 120).")
	)
	fila_t.add_child(_btn_hab_tambo)

	_btn_fardo = _boton("Comprar 4 fardos ($R 16)", 180.0)
	_btn_fardo.pressed.connect(func() -> void:
		_ejecutar(modelo.comprar_fardos(4, _ahora()), "4 fardos recibidos desde la cooperativa.", "Saldo o espacio insuficiente.")
	)
	fila_t.add_child(_btn_fardo)

	_btn_ordene = _boton("Ordeñe: 4 fardos + 4 agua → 8 leches", 220.0)
	_btn_ordene.pressed.connect(func() -> void:
		_ejecutar(modelo.iniciar_ordene(_ahora()), "Ordeñe iniciado (2 seleccionadas · 8 leches en 4 h).", "Requiere Tambo libre, 4 fardos, 4 agua y espacio.")
	)
	fila_t.add_child(_btn_ordene)

	_btn_despachar = _boton("Remito regional leche (+$R 10/u)", 190.0)
	_btn_despachar.pressed.connect(func() -> void:
		var cant: int = int(modelo.d["inv"].get("leche", 0))
		_ejecutar(modelo.despachar_leche_regional(cant, _ahora()), "Remito regional liquidado (%d leches)." % cant, "No tenés leche disponible para despachar.")
	)
	fila_t.add_child(_btn_despachar)

	# Sección 2: Puesto Regional Productivo (Patagonia / Cuyo / Litoral / Noroeste)
	_caja_puesto = VBoxContainer.new()
	_caja_puesto.add_theme_constant_override("separation", 6)
	_caja_puesto.visible = false
	raiz.add_child(_caja_puesto)

	_lbl_puesto = _etiqueta()
	_caja_puesto.add_child(_lbl_puesto)

	var fila_p := HBoxContainer.new()
	fila_p.add_theme_constant_override("separation", 8)
	_caja_puesto.add_child(fila_p)

	_btn_hab_puesto = _boton("Habilitar puesto", 210.0)
	_btn_hab_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.habilitar_puesto_regional(_region_vista, _ahora())
		_ejecutar(ok, "Puesto regional habilitado y listo para producir.", "Ya habilitado o saldo disponible insuficiente.")
	)
	fila_p.add_child(_btn_hab_puesto)

	_btn_ciclo_puesto = _boton("Iniciar ciclo regional", 250.0)
	_btn_ciclo_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.iniciar_ciclo_regional(_region_vista, _ahora())
		_ejecutar(ok, "Ciclo regional en marcha (avanza también mientras estás ausente).", "Requiere puesto libre, saldo para insumos y agua suficiente.")
	)
	fila_p.add_child(_btn_ciclo_puesto)

	_btn_remito_puesto = _boton("Despachar remito regional", 220.0)
	_btn_remito_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.despachar_puesto_regional(_region_vista, _ahora())
		_ejecutar(ok, "Remito regional liquidado con flete descontado una sola vez.", "No tenés stock listo en este puesto para despachar.")
	)
	fila_p.add_child(_btn_remito_puesto)

	_lbl_feedback = Label.new()
	_lbl_feedback.text = "Elegí una región para consultar rutas, habilitar puestos productivos o despachar remitos."
	_lbl_feedback.add_theme_font_size_override("font_size", 13)
	_lbl_feedback.add_theme_color_override("font_color", Color("d7e8c5"))
	raiz.add_child(_lbl_feedback)


func _ciclar_estacion() -> void:
	if modelo == null:
		return
	var nueva: String = modelo.cambiar_estacion()
	estacion_cambiada.emit(nueva)
	_lbl_feedback.text = "Estación cambiada a %s (se conservan progreso y reservas)." % str(SistemaRegiones.NOMBRES_ESTACION.get(nueva, nueva))
	comando_ejecutado.emit()
	refrescar(modelo)


func refrescar(mod) -> void:
	modelo = mod
	if modelo == null:
		return
	var reg_d: Dictionary = modelo.d["regiones"]
	var est: String = str(reg_d["estacion"])
	_btn_estacion.text = "Estación: %s" % str(SistemaRegiones.NOMBRES_ESTACION.get(est, est))

	var info_cat: Dictionary = modelo.catalogo.obtener("regions", _region_vista)
	var det: Dictionary = SistemaRegiones.DETALLE_REGIONES.get(_region_vista, {})
	_lbl_region.text = "%s (%s)  ·  Flete orientativo: $R %d  ·  Viaje: %d min\nEspecialidad: %s" % [
		str(info_cat.get("name", _region_vista)),
		str(info_cat.get("town", "")),
		int(det.get("flete_ref", 6)),
		int(det.get("viaje_min", 40)),
		str(det.get("especialidad", "")),
	]

	var es_puesto: bool = SistemaRegiones.PUESTOS_REGIONALES.has(_region_vista)
	_caja_tambo.visible = not es_puesto
	_caja_puesto.visible = es_puesto

	if not es_puesto:
		var hab: bool = bool(reg_d["tambo_habilitado"])
		var act: bool = bool(reg_d["tambo_activo"])
		var inv: Dictionary = modelo.d["inv"]
		_lbl_tambo.text = "Tambo La Espiga (Holando Argentino · 2 seleccionadas): %s  ·  Fardos: %d  ·  Leche: %d" % [
			("Ordeñando (8 leches en marcha)" if act else ("Listo" if hab else "Sin habilitar")),
			int(inv.get("fardo", 0)),
			int(inv.get("leche", 0)),
		]
		_btn_hab_tambo.disabled = hab
		_btn_ordene.disabled = (not hab) or act
		_btn_despachar.disabled = int(inv.get("leche", 0)) <= 0
	else:
		var def: Dictionary = SistemaRegiones.PUESTOS_REGIONALES[_region_vista]
		var puesto: Dictionary = reg_d["puestos"][_region_vista]
		var hab_p: bool = bool(puesto["habilitado"])
		var act_p: bool = bool(puesto["activo"])
		var stk: int = int(puesto["stock"])
		var horas: int = int(def["segundos"]) / 3600
		var neto_est: int = maxi(0, stk * int(def["precio_u"]) - int(def["flete"])) if stk > 0 else 0
		_lbl_puesto.text = "%s: %s  ·  Acopio %s: %d u  (remito $R %d/u − flete $R %d)" % [
			str(def["puesto"]),
			("En marcha (%d u en %d h)" % [int(def["salida"]), horas] if act_p else ("Listo" if hab_p else "Sin habilitar")),
			str(def["producto"]),
			stk,
			int(def["precio_u"]),
			int(def["flete"]),
		]
		_btn_hab_puesto.text = "Habilitar ($R %d)" % int(def["costo_habilitar"])
		_btn_hab_puesto.disabled = hab_p
		_btn_ciclo_puesto.text = "%s ($R %d + %d agua → %d u)" % [str(def["ciclo"]), int(def["costo_insumo"]), int(def["agua"]), int(def["salida"])]
		_btn_ciclo_puesto.disabled = (not hab_p) or act_p
		_btn_remito_puesto.text = ("Despachar %d u (+$R %d neto)" % [stk, neto_est]) if stk > 0 else "Sin stock para remito"
		_btn_remito_puesto.disabled = stk <= 0


func _ejecutar(ok: bool, msg_ok: String, msg_err: String) -> void:
	_lbl_feedback.text = msg_ok if ok else msg_err
	_lbl_feedback.add_theme_color_override("font_color", Color("7dffb8") if ok else Color("ff9e9e"))
	comando_ejecutado.emit()
	refrescar(modelo)


func _ahora() -> int:
	return int(Time.get_unix_time_from_system())


func _etiqueta() -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", COLOR_CREMA)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _boton(texto: String, ancho_min: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, 32.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_stylebox_override("normal", _estilo(Color("323438"), Color("7a6a4c"), 6))
	b.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 6))
	b.add_theme_stylebox_override("pressed", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 6))
	b.add_theme_stylebox_override("disabled", _estilo(Color("202124"), Color("43444a"), 6))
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
