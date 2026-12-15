class_name PanelTaller
extends PanelContainer

## Panel modal de Ampliación local (EA-017 a EA-021):
## Horno y mejoras, Cría avícola, Maquinaria, Investigación/Energía y Automatización.
## Solicita comandos al modelo único; nunca duplica economía ni reloj.

signal comando_ejecutado()
signal construir_horno_solicitado()
signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var modelo
var parcela_seleccionada_idx: int = 0
var _lbl_mejoras: Label
var _lbl_cria: Label
var _lbl_maq: Label
var _lbl_inv: Label
var _lbl_auto: Label
var _lbl_feedback: Label
var _botones: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	add_child(raiz)

	var cab := HBoxContainer.new()
	raiz.add_child(cab)
	var titulo := Label.new()
	titulo.text = "TALLER, MEJORAS Y COOPERATIVA  ·  LA VUELTA"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(titulo)

	var btn_cerrar := _boton("Cerrar", 86.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(tabs)

	_construir_tab_mejoras(tabs)
	_construir_tab_cria(tabs)
	_construir_tab_maquinaria(tabs)
	_construir_tab_investigacion_auto(tabs)

	_lbl_feedback = Label.new()
	_lbl_feedback.text = "Seleccioná una mejora o acción. Ninguna operación consume insumos si falla."
	_lbl_feedback.add_theme_font_size_override("font_size", 13)
	_lbl_feedback.add_theme_color_override("font_color", Color("d7e8c5"))
	raiz.add_child(_lbl_feedback)


func _construir_tab_mejoras(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Horno y Mejoras"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)

	_lbl_mejoras = _etiqueta()
	box.add_child(_lbl_mejoras)

	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)

	_registrar_boton(g, "horno", "Construir Horno ($R 90)", func() -> void:
		if not modelo.tiene_edificio("horno"):
			construir_horno_solicitado.emit()
		else:
			_ejecutar(modelo.iniciar_horno(_ahora()), "Horno iniciado: 3 panes en 15 min.", "Necesitás 2 harinas, 1 agua y espacio libre.")
	)
	_registrar_boton(g, "cisterna18", "Cisterna 18 ($R 60)", func() -> void:
		_ejecutar(modelo.ampliar_cisterna(_ahora()), "Cisterna ampliada a 18 unidades.", "Ya ampliada o saldo insuficiente ($R 60).")
	)
	_registrar_boton(g, "galpon20", "Galpón +20 ($R 50)", func() -> void:
		_ejecutar(modelo.ampliar_galpon(_ahora()), "Galpón ampliado (+20 lugares).", "Saldo insuficiente ($R 50).")
	)
	_registrar_boton(g, "goteo", "Goteo en P1 ($R 60)", func() -> void:
		_ejecutar(modelo.instalar_goteo(parcela_seleccionada_idx, _ahora()), "Riego por goteo instalado (-1 agua/lote).", "Ya instalado o saldo insuficiente ($R 60).")
	)
	_registrar_boton(g, "cola_molino", "Cola Molino ($R 40)", func() -> void:
		_ejecutar(modelo.comprar_cola("molino", _ahora()), "Cola de espera habilitada en Molino.", "Ya comprada o saldo insuficiente ($R 40).")
	)
	_registrar_boton(g, "cola_gallinero", "Cola Gallinero ($R 40)", func() -> void:
		_ejecutar(modelo.comprar_cola("gallinero", _ahora()), "Cola de espera habilitada en Gallinero.", "Ya comprada o saldo insuficiente ($R 40).")
	)
	_registrar_boton(g, "parcela3", "3ª Parcela ($R 180)", func() -> void:
		_ejecutar(modelo.construir_tercera_parcela(4, 8, _ahora()), "Tercera parcela habilitada en (4,8).", "Requiere cosechar 2 familias distintas y $R 180.")
	)


func _construir_tab_cria(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Cría"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)

	_lbl_cria = _etiqueta()
	box.add_child(_lbl_cria)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)

	_registrar_boton(h, "ampliar_cria", "Ampliar a 6 plazas ($R 80)", func() -> void:
		_ejecutar(modelo.ampliar_gallinero_cria(_ahora()), "Gallinero ampliado a 6 plazas para cría.", "Construí el gallinero y reuní $R 80.")
	)
	_registrar_boton(h, "iniciar_cria", "Incubar huevo fértil ($R 6 + 4T + 2A)", func() -> void:
		var r: Dictionary = modelo.iniciar_cria(_ahora())
		_ejecutar(bool(r["ok"]), "Incubación iniciada (8 h + 16 h recría).", str(r.get("motivo", "No se pudo iniciar la cría.")))
	)
	_registrar_boton(h, "comprar_adulta", "Comprar ponedora ($R 22)", func() -> void:
		_ejecutar(modelo.comprar_ponedora_adulta(_ahora()), "Nueva ponedora incorporada al plantel.", "Sin plaza adulta libre o saldo insuficiente ($R 22).")
	)


func _construir_tab_maquinaria(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Maquinaria"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)

	_lbl_maq = _etiqueta()
	box.add_child(_lbl_maq)

	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)

	_registrar_boton(g, "gasoil", "Comprar +5 gasoil ($R 10)", func() -> void:
		_ejecutar(modelo.comprar_gasoil(5, _ahora()), "Se cargaron 5 unidades de gasoil.", "Saldo insuficiente ($R 10).")
	)
	_registrar_boton(g, "surco_sem", "Surco 65 + Sembradora (55 CV)", func() -> void:
		var r: Dictionary = modelo.usar_maquinaria("surco", 55, _ahora())
		_ejecutar(bool(r["ok"]), "Servicio de Surco 65 completado.", str(r.get("motivo", "No disponible.")))
	)
	_registrar_boton(g, "barda_enf", "Barda 95 + Enfardadora (80 CV)", func() -> void:
		var r: Dictionary = modelo.usar_maquinaria("barda", 80, _ahora())
		_ejecutar(bool(r["ok"]), "Servicio de Barda 95 completado.", str(r.get("motivo", "No disponible.")))
	)
	_registrar_boton(g, "rev_surco", "Revisar Surco 65 ($R 8 · 20m)", func() -> void:
		_ejecutar(modelo.iniciar_revision_maquinaria("surco", _ahora()), "Revisión de Surco 65 iniciada (20 min).", "No requiere revisión o saldo insuficiente.")
	)
	_registrar_boton(g, "rev_barda", "Revisar Barda 95 ($R 8 · 20m)", func() -> void:
		_ejecutar(modelo.iniciar_revision_maquinaria("barda", _ahora()), "Revisión de Barda 95 iniciada (20 min).", "No requiere revisión o saldo insuficiente.")
	)


func _construir_tab_investigacion_auto(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Investigación y Auto"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)

	_lbl_inv = _etiqueta()
	box.add_child(_lbl_inv)

	var h_inv := HBoxContainer.new()
	h_inv.add_theme_constant_override("separation", 6)
	box.add_child(h_inv)
	for pid in ["riego", "forraje", "tablero"]:
		_registrar_boton(h_inv, "inv_" + pid, "Investigar " + pid, func() -> void:
			var r: Dictionary = modelo.iniciar_investigacion(pid, _ahora())
			_ejecutar(bool(r["ok"]), "Investigación '%s' iniciada." % pid, str(r.get("motivo", "No disponible.")))
		)

	_lbl_auto = _etiqueta()
	box.add_child(_lbl_auto)

	var h_auto := HBoxContainer.new()
	h_auto.add_theme_constant_override("separation", 6)
	box.add_child(h_auto)
	_registrar_boton(h_auto, "res_trigo", "Proteger 4 trigos", func() -> void:
		_ejecutar(modelo.configurar_reserva_minima("trigo", 4), "Reserva mínima fijada: 4 trigos protegidos.", "Error al fijar reserva.")
	)
	_registrar_boton(h_auto, "regla_luz", "Regla: 2 moliendas Luz ($R 6)", func() -> void:
		var r: Dictionary = modelo.agregar_regla_automatizacion({
			"accion": "moler_harina_luz",
			"prioridad": 1,
			"max_repeticiones": 2,
			"presupuesto_max": 6,
		}, _ahora())
		_ejecutar(bool(r["ok"]), "Regla de molienda automática activada.", str(r.get("motivo", "No se pudo agregar la regla.")))
	)


func refrescar(mod, parcela_idx: int) -> void:
	modelo = mod
	parcela_seleccionada_idx = clampi(parcela_idx, 0, modelo.d["parcelas"].size() - 1)
	if not visible or modelo == null:
		return

	var d: Dictionary = modelo.d
	var mj: Dictionary = d["mejoras"]
	var tiene_horno: bool = modelo.tiene_edificio("horno")
	_lbl_mejoras.text = "Cisterna: %d agua  ·  Galpón: %d lugares  ·  Parcelas: %d  ·  Horno: %s  ·  Panes: %d" % [
		modelo.agua_max_actual(),
		modelo.capacidad_actual(),
		(d["parcelas"] as Array).size(),
		"Construido" if tiene_horno else "Sin construir",
		int(d["inv"].get("pan", 0)),
	]
	_botones["horno"].text = "Hornear 3 panes (2H + 1A)" if tiene_horno else "Construir Horno ($R %d)" % modelo.costo_horno
	_botones["goteo"].text = "Goteo en P%d ($R 60)" % (parcela_seleccionada_idx + 1)
	_botones["cisterna18"].disabled = bool(mj["cisterna_ampliada"])
	_botones["cola_molino"].disabled = bool(mj["colas"].get("molino", false))
	_botones["cola_gallinero"].disabled = bool(mj["colas"].get("gallinero", false))
	_botones["parcela3"].disabled = (d["parcelas"] as Array).size() >= 3

	var cr: Dictionary = d["cria"]
	_lbl_cria.text = "Plazas: %d/%d  ·  Adultas: %d  ·  Ciclos activos: %d  ·  Incubadora: %s" % [
		int(cr["adultas"]) + (cr["ciclos"] as Array).size(),
		int(cr["plazas_max"]),
		int(cr["adultas"]),
		(cr["ciclos"] as Array).size(),
		"Libre" if SistemaCria.incubadora_libre(cr) else "Ocupada",
	]
	_botones["ampliar_cria"].disabled = bool(cr["ampliado"]) or not modelo.tiene_edificio("gallinero")

	var mq: Dictionary = d["maquinaria"]
	var eq_s: Dictionary = mq["equipos"].get("surco", {})
	var eq_b: Dictionary = mq["equipos"].get("barda", {})
	_lbl_maq.text = "Gasoil: %d u  ·  Surco 65 (65 CV): %d/10 usos%s  ·  Barda 95 (95 CV): %d/10 usos%s" % [
		int(mq["gasoil"]),
		int(eq_s.get("usos_desde_revision", 0)),
		" [REVISIÓN]" if bool(eq_s.get("requiere_revision", false)) else "",
		int(eq_b.get("usos_desde_revision", 0)),
		" [REVISIÓN]" if bool(eq_b.get("requiere_revision", false)) else "",
	]

	var inv_e: Dictionary = d["investigacion"]
	var en: Dictionary = inv_e["energia"]
	_lbl_inv.text = "Investigación activa: %s  ·  Completadas: %d  ·  Energía: gen %d / bat %d/%d / tope red $R %d" % [
		str(inv_e["proyecto_activo"]) if not str(inv_e["proyecto_activo"]).is_empty() else "ninguna",
		(inv_e["completadas"] as Dictionary).size(),
		int(en["generacion"]),
		int(en["bateria"]),
		int(en["bateria_max"]),
		int(en["tope_red_pesos"]),
	]

	var auto: Dictionary = d["automatizacion"]
	_lbl_auto.text = "Automatización · Trigo protegido: %d  ·  Reglas activas: %d  ·  %s" % [
		int(auto["reservas_minimas"].get("trigo", 0)),
		(auto["reglas"] as Array).size(),
		str(auto["ultimo_motivo"]) if not str(auto["ultimo_motivo"]).is_empty() else "Lista",
	]


func _ejecutar(ok: bool, msg_ok: String, msg_err: String) -> void:
	_lbl_feedback.text = msg_ok if ok else msg_err
	_lbl_feedback.add_theme_color_override("font_color", Color("7dffb8") if ok else Color("ff9e9e"))
	comando_ejecutado.emit()


func _ahora() -> int:
	return int(Time.get_unix_time_from_system())


func _registrar_boton(padre: Control, clave: String, texto: String, cb: Callable) -> void:
	var b := _boton(texto, 160.0)
	b.pressed.connect(cb)
	padre.add_child(b)
	_botones[clave] = b


func _etiqueta() -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", COLOR_CREMA)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _boton(texto: String, ancho_min: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, 34.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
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
