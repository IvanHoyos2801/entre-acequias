class_name PanelEventos
extends PanelContainer

## Panel de Eventos del Valle (events.json: Fiesta de la Acequia y Copa Nacional de Productores)
## y selector visual de clima del valle.

signal comando_ejecutado()
signal clima_cambiado(nuevo_clima: String)
signal luz_ciclar_solicitada()
signal ciclo_estacional_cambiado(modo: String)
signal mision_cobrada(datos: Dictionary)
signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var modelo
var _btn_clima: Button
var _btn_luz: Button
var _btn_ciclo_est: Button
var _lbl_acequia: Label
var _btn_iniciar_acequia: Button
var _btn_h_harina: Button
var _btn_h_huevo: Button
var _btn_h_pan: Button
var _lbl_copa: Label
var _btn_iniciar_copa: Button
var _btn_c_harina: Button
var _btn_c_huevo: Button
var _btn_c_leche: Button
var _lbl_misiones_tit: Label
var _btns_mision: Array[Button] = []
var _lbl_feedback: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 6)
	add_child(raiz)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 6)
	raiz.add_child(cab)

	var tit := Label.new()
	tit.text = "EVENTOS DEL VALLE  ·  FIESTA DE LA ACEQUIA Y COPA NACIONAL"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.clip_text = true
	tit.add_theme_font_size_override("font_size", 14)
	tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(tit)

	_btn_clima = _boton("Clima: Despejado", 132.0)
	_btn_clima.size_flags_horizontal = 0
	_btn_clima.clip_text = true
	_btn_clima.pressed.connect(_ciclar_clima)
	cab.add_child(_btn_clima)

	_btn_luz = _boton("Luz: Mediodía", 108.0)
	_btn_luz.size_flags_horizontal = 0
	_btn_luz.clip_text = true
	_btn_luz.pressed.connect(func() -> void: luz_ciclar_solicitada.emit())
	cab.add_child(_btn_luz)

	_btn_ciclo_est = _boton("Estaciones: Manual", 146.0)
	_btn_ciclo_est.name = "BtnCicloEstacional"
	_btn_ciclo_est.size_flags_horizontal = 0
	_btn_ciclo_est.clip_text = true
	_btn_ciclo_est.tooltip_text = "Alterna cambio de estación manual o automático (cada 3 cosechas o cada 7 días)"
	_btn_ciclo_est.pressed.connect(func() -> void:
		if modelo == null:
			return
		var nuevo_m: String = modelo.ciclar_ciclo_estacional(_ahora())
		ciclo_estacional_cambiado.emit(nuevo_m)
		comando_ejecutado.emit()
		refrescar(modelo)
	)
	cab.add_child(_btn_ciclo_est)

	var btn_cerrar := _boton("Cerrar", 74.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var scroll_ev := ScrollContainer.new()
	scroll_ev.name = "ScrollEventos"
	scroll_ev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_ev.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_ev.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(scroll_ev)

	var cuerpo := VBoxContainer.new()
	cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 6)
	scroll_ev.add_child(cuerpo)

	# Bloque 1: Fiesta de la Acequia (604800 s / 7 días)
	_lbl_acequia = _etiqueta()
	cuerpo.add_child(_lbl_acequia)

	var fila_a := HBoxContainer.new()
	fila_a.add_theme_constant_override("separation", 6)
	cuerpo.add_child(fila_a)

	_btn_iniciar_acequia = _boton("Iniciar Fiesta (7 días)", 140.0)
	_btn_iniciar_acequia.clip_text = true
	_btn_iniciar_acequia.pressed.connect(func() -> void:
		_ejecutar(modelo.iniciar_fiesta_acequia(_ahora()), "Fiesta de la Acequia abierta por 7 días.", "La Fiesta de la Acequia ya está en curso.")
	)
	fila_a.add_child(_btn_iniciar_acequia)

	_btn_h_harina = _boton("2 harinas (+25 pts · +$R 18)", 140.0)
	_btn_h_harina.clip_text = true
	_btn_h_harina.pressed.connect(func() -> void:
		_ejecutar(modelo.entregar_hito_acequia("hito_harina", _ahora()), "Hito Empanadas cumplido (+25 pts · +$R 18).", "Requiere Fiesta activa, hito pendiente y 2 harinas libres.")
	)
	fila_a.add_child(_btn_h_harina)

	_btn_h_huevo = _boton("3 huevos (+30 pts · +$R 15)", 140.0)
	_btn_h_huevo.clip_text = true
	_btn_h_huevo.pressed.connect(func() -> void:
		_ejecutar(modelo.entregar_hito_acequia("hito_huevo", _ahora()), "Hito Torta cumplido (+30 pts · +$R 15).", "Requiere Fiesta activa, hito pendiente y 3 huevos libres.")
	)
	fila_a.add_child(_btn_h_huevo)

	_btn_h_pan = _boton("3 panes (+45 pts · +$R 30)", 140.0)
	_btn_h_pan.clip_text = true
	_btn_h_pan.pressed.connect(func() -> void:
		_ejecutar(modelo.entregar_hito_acequia("hito_pan", _ahora()), "Hito Mesa larga cumplido (+45 pts · +$R 30).", "Requiere Fiesta activa, hito pendiente y 3 panes libres.")
	)
	fila_a.add_child(_btn_h_pan)

	cuerpo.add_child(HSeparator.new())

	# Bloque 2: Copa Nacional de Productores (86400 s / 24 h)
	_lbl_copa = _etiqueta()
	cuerpo.add_child(_lbl_copa)

	var fila_c := HBoxContainer.new()
	fila_c.add_theme_constant_override("separation", 6)
	cuerpo.add_child(fila_c)

	_btn_iniciar_copa = _boton("Iniciar Copa (24 h)", 140.0)
	_btn_iniciar_copa.clip_text = true
	_btn_iniciar_copa.pressed.connect(func() -> void:
		_ejecutar(modelo.iniciar_copa_nacional(_ahora()), "Copa Nacional de Productores iniciada (ronda de 24 h).", "Ya hay una ronda de Copa en curso.")
	)
	fila_c.add_child(_btn_iniciar_copa)

	_btn_c_harina = _boton("Aportar 1 harina (+10 pts)", 140.0)
	_btn_c_harina.clip_text = true
	_btn_c_harina.pressed.connect(func() -> void:
		_ejecutar(modelo.aportar_copa_nacional("harina", _ahora()), "Aporte registrado en la Copa (+10 pts).", "Requiere Copa activa y 1 harina libre.")
	)
	fila_c.add_child(_btn_c_harina)

	_btn_c_huevo = _boton("Aportar 1 huevo (+5 pts)", 140.0)
	_btn_c_huevo.clip_text = true
	_btn_c_huevo.pressed.connect(func() -> void:
		_ejecutar(modelo.aportar_copa_nacional("huevo", _ahora()), "Aporte registrado en la Copa (+5 pts).", "Requiere Copa activa y 1 huevo libre.")
	)
	fila_c.add_child(_btn_c_huevo)

	_btn_c_leche = _boton("Aportar 1 leche (+15 pts)", 140.0)
	_btn_c_leche.clip_text = true
	_btn_c_leche.pressed.connect(func() -> void:
		_ejecutar(modelo.aportar_copa_nacional("leche", _ahora()), "Aporte registrado en la Copa (+15 pts).", "Requiere Copa activa y 1 leche libre.")
	)
	fila_c.add_child(_btn_c_leche)

	cuerpo.add_child(HSeparator.new())

	# Bloque 3 (v3.1.0): Misiones de Estación del Valle (3 metas sin vencimiento punitivo)
	_lbl_misiones_tit = Label.new()
	_lbl_misiones_tit.text = "MISIONES DE LA ESTACIÓN  ·  Sin vencimiento ni castigos"
	_lbl_misiones_tit.add_theme_font_size_override("font_size", 13)
	_lbl_misiones_tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	cuerpo.add_child(_lbl_misiones_tit)

	var fila_m := HBoxContainer.new()
	fila_m.add_theme_constant_override("separation", 6)
	cuerpo.add_child(fila_m)
	for mi in range(3):
		var bm := _boton("Misión %d" % (mi + 1), 160.0)
		bm.clip_text = true
		bm.name = "BtnMisionEst_%d" % mi
		var idx_loc := mi
		bm.pressed.connect(func() -> void: _pulsar_mision(idx_loc))
		fila_m.add_child(bm)
		_btns_mision.append(bm)

	_lbl_feedback = Label.new()
	_lbl_feedback.text = "Eventos oficiales del calendario (events.json). La Copa suma puntaje y récord sin alterar tu saldo."
	_lbl_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_feedback.add_theme_font_size_override("font_size", 13)
	_lbl_feedback.add_theme_color_override("font_color", Color("d7e8c5"))
	cuerpo.add_child(_lbl_feedback)


func _ciclar_clima() -> void:
	if modelo == null:
		return
	var nuevo: String = modelo.cambiar_clima()
	clima_cambiado.emit(nuevo)
	_lbl_feedback.text = "Clima del valle cambiado a %s." % str(SistemaEventos.NOMBRES_CLIMA.get(nuevo, nuevo))
	comando_ejecutado.emit()
	refrescar(modelo)


func refrescar(mod, nombre_luz: String = "") -> void:
	modelo = mod
	if modelo == null:
		return
	var ev: Dictionary = modelo.d["eventos"]
	var cl: String = str(ev["clima"])
	_btn_clima.text = "Clima: %s" % str(SistemaEventos.NOMBRES_CLIMA.get(cl, cl))
	if _btn_luz and not nombre_luz.is_empty():
		_btn_luz.text = "Luz: %s" % nombre_luz
	if _btn_ciclo_est:
		var modo_ce: String = str(modelo.d.get("relatos", {}).get("ciclo_estacional", {}).get("modo", "manual"))
		match modo_ce:
			"cosechas":
				_btn_ciclo_est.text = IdiomaValle.t("CICLO_EST_COSECHAS", "Estaciones: Auto (c/3 cosechas)")
			"dias":
				_btn_ciclo_est.text = IdiomaValle.t("CICLO_EST_DIAS", "Estaciones: Auto (c/7 días)")
			_:
				_btn_ciclo_est.text = IdiomaValle.t("CICLO_EST_MANUAL", "Estaciones: Manual")

	var ac_act: bool = bool(ev["acequia_activa"])
	var hitos: Dictionary = ev["acequia_hitos"]
	_lbl_acequia.text = "Fiesta de la Acequia (7 días): %s  ·  Puntos: %d/100  ·  Medallas del valle: %d" % [
		("Activa" if ac_act else "Disponible"),
		int(ev["acequia_puntos"]),
		int(ev["medallas_acequia"]),
	]
	_btn_iniciar_acequia.disabled = ac_act
	_btn_h_harina.disabled = (not ac_act) or bool(hitos.get("hito_harina", false))
	_btn_h_huevo.disabled = (not ac_act) or bool(hitos.get("hito_huevo", false))
	_btn_h_pan.disabled = (not ac_act) or bool(hitos.get("hito_pan", false))

	var co_act: bool = bool(ev["copa_activa"])
	_lbl_copa.text = "Copa Nacional de Productores (24 h): %s  ·  Puntaje ronda: %d  ·  Récord: %d (%d rondas)" % [
		("En curso" if co_act else "Lista para iniciar"),
		int(ev["copa_puntos"]),
		int(ev["copa_record"]),
		int(ev["copa_rondas"]),
	]
	_btn_iniciar_copa.disabled = co_act
	_btn_c_harina.disabled = not co_act
	_btn_c_huevo.disabled = not co_act
	_btn_c_leche.disabled = not co_act

	var est_act: String = str(modelo.d.get("estacion", "primavera"))
	var mis_lista: Array[Dictionary] = SistemaRelatos.evaluar_misiones(modelo.d, est_act)
	var listas_cobrar: int = SistemaRelatos.contar_misiones_listas_para_cobrar(modelo.d)
	_lbl_misiones_tit.text = "MISIONES DE %s  ·  Listas para cobrar en el año: %d" % [est_act.to_upper(), listas_cobrar]
	for i in range(_btns_mision.size()):
		var bm: Button = _btns_mision[i]
		if i < mis_lista.size():
			var m: Dictionary = mis_lista[i]
			bm.visible = true
			bm.set_meta("mision_id", str(m["id"]))
			bm.tooltip_text = str(m["desc"])
			if bool(m["cobrada"]):
				bm.text = "✓ %s (Cobrada)" % str(m["titulo"])
				bm.disabled = true
			elif bool(m["cumplida"]):
				bm.text = "★ Cobrar %s (+$R %d)" % [str(m["titulo"]), int(m["premio"])]
				bm.disabled = false
			else:
				bm.text = "○ %s (+$R %d)" % [str(m["titulo"]), int(m["premio"])]
				bm.disabled = true
		else:
			bm.visible = false


func _pulsar_mision(idx: int) -> void:
	if modelo == null or idx < 0 or idx >= _btns_mision.size():
		return
	var mid: String = str(_btns_mision[idx].get_meta("mision_id", ""))
	if mid.is_empty():
		return
	var res: Dictionary = modelo.cobrar_mision_estacion(mid, _ahora())
	if bool(res.get("ok", false)):
		_lbl_feedback.text = "¡Misión «%s» cobrada! +$R %d acreditados." % [str(res["titulo"]), int(res["premio"])]
		comando_ejecutado.emit()
		mision_cobrada.emit(res)
	else:
		_lbl_feedback.text = str(res.get("motivo", "Misión aún pendiente."))
	refrescar(modelo)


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
