class_name PanelMapaRegional
extends PanelContainer

## Mapa regional interactivo de Argentina (6 regiones de regions.json), lienzo visual con
## silueta y pines clicables, selector de estación austral, Tambo La Espiga y puestos productivos.

signal comando_ejecutado()
signal estacion_cambiada(nueva_estacion: String)
signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

# Coordenadas normalizadas (0..1) aproximadas de cada región sobre la silueta de Argentina
const PINES_MAPA: Dictionary = {
	"noa": {"pos": Vector2(0.42, 0.16), "sigla": "NOA"},
	"litoral": {"pos": Vector2(0.71, 0.25), "sigla": "Litoral"},
	"cuyo": {"pos": Vector2(0.35, 0.40), "sigla": "Cuyo"},
	"pampa": {"pos": Vector2(0.61, 0.45), "sigla": "Pampa"},
	"valle": {"pos": Vector2(0.44, 0.62), "sigla": "Valle"},
	"patagonia": {"pos": Vector2(0.39, 0.82), "sigla": "Patagonia"},
}

var modelo
var _region_vista: String = "valle"
var _lienzo_mapa: Control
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
	cab.add_theme_constant_override("separation", 6)
	raiz.add_child(cab)
	var tit := Label.new()
	tit.text = "RUTAS DE ARGENTINA  ·  ESTACIONES, TAMBO Y PUESTOS REGIONALES"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_size_override("font_size", 14)
	tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(tit)

	_btn_estacion = _boton("Estación: Primavera", 168.0)
	_btn_estacion.size_flags_horizontal = 0
	_btn_estacion.pressed.connect(_ciclar_estacion)
	cab.add_child(_btn_estacion)

	var btn_cerrar := _boton("Cerrar", 80.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 10)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(cuerpo)

	# Panel izquierdo: Mapa ilustrado interactivo de Argentina con pines clicables
	var marco_mapa := PanelContainer.new()
	marco_mapa.custom_minimum_size = Vector2(215.0, 260.0)
	marco_mapa.add_theme_stylebox_override("panel", _estilo(Color("1b2b36"), Color("5c7585"), 8))
	cuerpo.add_child(marco_mapa)

	_lienzo_mapa = Control.new()
	_lienzo_mapa.name = "LienzoMapaArgentina"
	_lienzo_mapa.custom_minimum_size = Vector2(195.0, 246.0)
	_lienzo_mapa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lienzo_mapa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lienzo_mapa.draw.connect(_dibujar_mapa_argentina)
	_lienzo_mapa.gui_input.connect(_al_input_mapa)
	marco_mapa.add_child(_lienzo_mapa)

	# Panel derecho: Controles regionales + Tambo / Puesto
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 7)
	cuerpo.add_child(der)

	var grilla := GridContainer.new()
	grilla.columns = 2
	grilla.add_theme_constant_override("h_separation", 6)
	grilla.add_theme_constant_override("v_separation", 5)
	der.add_child(grilla)

	var cat := Catalogo.por_defecto()
	for reg_id in ["valle", "patagonia", "pampa", "cuyo", "litoral", "noa"]:
		var reg: Dictionary = cat.obtener("regions", reg_id)
		var b := _boton("%s · %s" % [str(reg.get("name", reg_id)), str(reg.get("town", ""))], 190.0)
		b.pressed.connect(func() -> void: seleccionar_region(reg_id))
		grilla.add_child(b)
		_botones_reg[reg_id] = b

	_lbl_region = _etiqueta()
	der.add_child(_lbl_region)

	der.add_child(HSeparator.new())

	# Sección 1: Tambo Holando Argentino (visible en Valle / Pampa)
	_caja_tambo = VBoxContainer.new()
	_caja_tambo.add_theme_constant_override("separation", 6)
	der.add_child(_caja_tambo)

	_lbl_tambo = _etiqueta()
	_caja_tambo.add_child(_lbl_tambo)

	var fila_t := GridContainer.new()
	fila_t.columns = 2
	fila_t.add_theme_constant_override("h_separation", 6)
	fila_t.add_theme_constant_override("v_separation", 5)
	_caja_tambo.add_child(fila_t)

	_btn_hab_tambo = _boton("Habilitar Tambo ($R 120)", 170.0)
	_btn_hab_tambo.pressed.connect(func() -> void:
		_ejecutar(modelo.habilitar_tambo(_ahora()), "Tambo habilitado en Colonia La Espiga (2 vacas Holando).", "Ya habilitado o saldo insuficiente ($R 120).")
	)
	fila_t.add_child(_btn_hab_tambo)

	_btn_fardo = _boton("Comprar 4 fardos ($R 16)", 170.0)
	_btn_fardo.pressed.connect(func() -> void:
		_ejecutar(modelo.comprar_fardos(4, _ahora()), "4 fardos recibidos desde la cooperativa.", "Saldo o espacio insuficiente.")
	)
	fila_t.add_child(_btn_fardo)

	_btn_ordene = _boton("Ordeñe: 4 fardos + 4 agua → 8 leches", 210.0)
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
	der.add_child(_caja_puesto)

	_lbl_puesto = _etiqueta()
	_caja_puesto.add_child(_lbl_puesto)

	var fila_p := HBoxContainer.new()
	fila_p.add_theme_constant_override("separation", 6)
	_caja_puesto.add_child(fila_p)

	_btn_hab_puesto = _boton("Habilitar puesto", 150.0)
	_btn_hab_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.habilitar_puesto_regional(_region_vista, _ahora())
		_ejecutar(ok, "Puesto regional habilitado y listo para producir.", "Ya habilitado o saldo disponible insuficiente.")
	)
	fila_p.add_child(_btn_hab_puesto)

	_btn_ciclo_puesto = _boton("Iniciar ciclo regional", 210.0)
	_btn_ciclo_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.iniciar_ciclo_regional(_region_vista, _ahora())
		_ejecutar(ok, "Ciclo regional en marcha (avanza también mientras estás ausente).", "Requiere puesto libre, saldo para insumos y agua suficiente.")
	)
	fila_p.add_child(_btn_ciclo_puesto)

	_btn_remito_puesto = _boton("Despachar remito", 180.0)
	_btn_remito_puesto.pressed.connect(func() -> void:
		var ok: bool = modelo.despachar_puesto_regional(_region_vista, _ahora())
		_ejecutar(ok, "Remito regional liquidado con flete descontado una sola vez.", "No tenés stock listo en este puesto para despachar.")
	)
	fila_p.add_child(_btn_remito_puesto)

	_lbl_feedback = Label.new()
	_lbl_feedback.text = "Hacé clic en un pin del mapa o en una región para consultar rutas y puestos."
	_lbl_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_feedback.add_theme_color_override("font_color", Color("d7e8c5"))
	der.add_child(_lbl_feedback)


func seleccionar_region(reg_id: String) -> void:
	if not PINES_MAPA.has(reg_id):
		return
	_region_vista = reg_id
	if modelo:
		modelo.d["regiones"]["region_seleccionada"] = reg_id
	refrescar(modelo)


func _al_input_mapa(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var sz: Vector2 = _lienzo_mapa.size
		var mejor_id := ""
		var mejor_dist: float = 28.0
		for reg_id in PINES_MAPA:
			var norm: Vector2 = PINES_MAPA[reg_id]["pos"]
			var p := Vector2(norm.x * sz.x, norm.y * sz.y)
			var dist: float = event.position.distance_to(p)
			if dist < mejor_dist:
				mejor_dist = dist
				mejor_id = reg_id
		if not mejor_id.is_empty():
			seleccionar_region(mejor_id)


func _dibujar_mapa_argentina() -> void:
	var w: float = _lienzo_mapa.size.x
	var h: float = _lienzo_mapa.size.y
	if w <= 10.0 or h <= 10.0:
		return
	# v2.8.0: Océano Atlántico con líneas náuticas suaves y rosa de los vientos
	for gy in [0.22, 0.44, 0.66, 0.86]:
		_lienzo_mapa.draw_line(Vector2(4.0, h * gy), Vector2(w - 4.0, h * gy), Color(0.55, 0.78, 0.88, 0.10), 1.0)
	for ond in [Vector2(0.78, 0.58), Vector2(0.74, 0.72), Vector2(0.68, 0.82)]:
		_lienzo_mapa.draw_line(Vector2(w * ond.x, h * ond.y), Vector2(w * (ond.x + 0.08), h * ond.y), Color(0.65, 0.88, 0.96, 0.22), 1.2)
	# Silueta fiel de Argentina (24 vértices: NOA, Misiones, Río de la Plata, Península Valdés, Patagonia)
	var silueta := PackedVector2Array([
		Vector2(w * 0.36, h * 0.05),  # Jujuy
		Vector2(w * 0.50, h * 0.06),  # Salta norte
		Vector2(w * 0.68, h * 0.14),  # Formosa
		Vector2(w * 0.77, h * 0.20),  # Corrientes norte
		Vector2(w * 0.87, h * 0.17),  # Misiones noreste
		Vector2(w * 0.84, h * 0.24),  # Misiones sur
		Vector2(w * 0.74, h * 0.30),  # Uruguay/Entre Ríos
		Vector2(w * 0.71, h * 0.40),  # Río de la Plata
		Vector2(w * 0.76, h * 0.46),  # Costa bonaerense (Mar del Plata)
		Vector2(w * 0.65, h * 0.52),  # Bahía Blanca
		Vector2(w * 0.58, h * 0.56),  # Golfo San Matías
		Vector2(w * 0.60, h * 0.62),  # Península Valdés
		Vector2(w * 0.52, h * 0.69),  # Golfo San Jorge
		Vector2(w * 0.53, h * 0.76),  # Santa Cruz costa
		Vector2(w * 0.45, h * 0.86),  # Río Gallegos
		Vector2(w * 0.35, h * 0.86),  # Sur continental
		Vector2(w * 0.33, h * 0.74),  # Andes patagónicos
		Vector2(w * 0.31, h * 0.60),  # Neuquén / Río Negro cordillera
		Vector2(w * 0.28, h * 0.45),  # Mendoza / San Juan
		Vector2(w * 0.29, h * 0.30),  # La Rioja / Catamarca
		Vector2(w * 0.31, h * 0.16),  # Salta / Puna
	])
	# Sombra costera suave + territorio principal
	var sombra_s := PackedVector2Array()
	for pt in silueta:
		sombra_s.append(pt + Vector2(2.5, 2.5))
	_lienzo_mapa.draw_colored_polygon(sombra_s, Color(0.05, 0.10, 0.14, 0.45))
	_lienzo_mapa.draw_colored_polygon(silueta, Color("4f783d"))
	# Matiz estepario patagónico en la mitad sur
	_lienzo_mapa.draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.31, h * 0.60), Vector2(w * 0.58, h * 0.56),
		Vector2(w * 0.60, h * 0.62), Vector2(w * 0.52, h * 0.69),
		Vector2(w * 0.53, h * 0.76), Vector2(w * 0.45, h * 0.86),
		Vector2(w * 0.35, h * 0.86), Vector2(w * 0.33, h * 0.74),
	]), Color("6e7d47"))
	var borde_s := PackedVector2Array(silueta)
	borde_s.append(silueta[0])
	_lienzo_mapa.draw_polyline(borde_s, Color("a2cc78"), 1.6)
	# Tierra del Fuego e Islas Malvinas
	var tdf := PackedVector2Array([
		Vector2(w * 0.39, h * 0.89), Vector2(w * 0.47, h * 0.90),
		Vector2(w * 0.50, h * 0.95), Vector2(w * 0.41, h * 0.95),
	])
	_lienzo_mapa.draw_colored_polygon(tdf, Color("6e7d47"))
	_lienzo_mapa.draw_polyline(PackedVector2Array([tdf[0], tdf[1], tdf[2], tdf[3], tdf[0]]), Color("a2cc78"), 1.2)
	_lienzo_mapa.draw_circle(Vector2(w * 0.64, h * 0.88), 2.6, Color("6e7d47"))
	_lienzo_mapa.draw_circle(Vector2(w * 0.69, h * 0.89), 2.4, Color("6e7d47"))
	# Cordillera de los Andes con crestas nevadas sutiles
	var andes := PackedVector2Array([
		Vector2(w * 0.33, h * 0.12), Vector2(w * 0.31, h * 0.28),
		Vector2(w * 0.30, h * 0.45), Vector2(w * 0.33, h * 0.64),
		Vector2(w * 0.36, h * 0.82),
	])
	_lienzo_mapa.draw_polyline(andes, Color("9e886b"), 2.4)
	for ap in andes:
		_lienzo_mapa.draw_circle(ap, 1.8, Color(0.92, 0.96, 1.0, 0.72))

	# Rutas punteadas desde Valle de los Sauces hacia las demás regiones
	var p_valle: Vector2 = PINES_MAPA["valle"]["pos"] * Vector2(w, h)
	for reg_id in PINES_MAPA:
		if reg_id == "valle":
			continue
		var p_dest: Vector2 = PINES_MAPA[reg_id]["pos"] * Vector2(w, h)
		_lienzo_mapa.draw_dashed_line(p_valle, p_dest, Color(0.96, 0.73, 0.29, 0.55), 1.4, 4.0)

	# Pines de las 6 regiones (dorado=seleccionada, verde=habilitada, turquesa=activa, gris=pendiente)
	var fuente: Font = ThemeDB.fallback_font
	var reg_d: Dictionary = modelo.d["regiones"] if modelo else {}
	var puestos: Dictionary = reg_d.get("puestos", {})
	for reg_id in PINES_MAPA:
		var p: Vector2 = PINES_MAPA[reg_id]["pos"] * Vector2(w, h)
		var sel: bool = reg_id == _region_vista
		var hab: bool = (reg_id == "valle") or (reg_id == "pampa" and bool(reg_d.get("tambo_habilitado", false))) or bool(puestos.get(reg_id, {}).get("habilitado", false))
		var act: bool = (reg_id == "pampa" and bool(reg_d.get("tambo_activo", false))) or bool(puestos.get(reg_id, {}).get("activo", false))
		var col_pin: Color = Color("34c2e0") if act else (Color("67d66b") if hab else Color("8c949e"))
		if sel:
			_lienzo_mapa.draw_circle(p, 9.5, Color(COLOR_RESALTADO.r, COLOR_RESALTADO.g, COLOR_RESALTADO.b, 0.36))
		_lienzo_mapa.draw_circle(p, 5.5 if sel else 4.5, COLOR_RESALTADO if sel else col_pin)
		_lienzo_mapa.draw_arc(p, 5.5 if sel else 4.5, 0.0, TAU, 14, COLOR_CARBON, 1.4)
		if fuente:
			var sig: String = str(PINES_MAPA[reg_id]["sigla"])
			_lienzo_mapa.draw_string(fuente, p + Vector2(9.0, 5.0), sig, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.05, 0.08, 0.10, 0.85))
			_lienzo_mapa.draw_string(fuente, p + Vector2(8.0, 4.0), sig, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COLOR_RESALTADO if sel else COLOR_CREMA)
	# Rosa de los vientos mínima abajo derecha
	if fuente:
		var rc := Vector2(w - 20.0, h - 22.0)
		_lienzo_mapa.draw_line(rc + Vector2(0.0, -8.0), rc + Vector2(0.0, 8.0), Color(0.96, 0.73, 0.29, 0.55), 1.2)
		_lienzo_mapa.draw_line(rc + Vector2(-7.0, 0.0), rc + Vector2(7.0, 0.0), Color(0.96, 0.73, 0.29, 0.45), 1.0)
		_lienzo_mapa.draw_string(fuente, rc + Vector2(-3.5, -10.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, COLOR_RESALTADO)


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
		_btn_ciclo_puesto.text = "%s ($R %d + %dA → %du)" % [str(def["ciclo"]), int(def["costo_insumo"]), int(def["agua"]), int(def["salida"])]
		_btn_ciclo_puesto.disabled = (not hab_p) or act_p
		_btn_remito_puesto.text = ("Despachar %du (+$R %d)" % [stk, neto_est]) if stk > 0 else "Sin stock"
		_btn_remito_puesto.disabled = stk <= 0

	if _lienzo_mapa:
		_lienzo_mapa.queue_redraw()


func _ejecutar(ok: bool, msg_ok: String, msg_err: String) -> void:
	_lbl_feedback.text = msg_ok if ok else msg_err
	_lbl_feedback.add_theme_color_override("font_color", Color("7dffb8") if ok else Color("ff9e9e"))
	comando_ejecutado.emit()
	refrescar(modelo)


func _ahora() -> int:
	return int(Time.get_unix_time_from_system())


func _etiqueta() -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", COLOR_CREMA)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _boton(texto: String, ancho_min: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, 30.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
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
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 5.0
	s.content_margin_bottom = 5.0
	return s
