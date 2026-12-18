class_name PanelTaller
extends PanelContainer

## Panel modal de Ampliación local (EA-017 a EA-021):
## Horno y mejoras, Cría avícola, Maquinaria, Investigación/Energía y Automatización.
## Solicita comandos al modelo único; nunca duplica economía ni reloj.

signal comando_ejecutado()
signal construir_horno_solicitado()
signal construir_dulceria_solicitado()
signal construir_bodega_solicitado()
signal construir_decoracion_solicitado(decor_id: String)
signal charlar_con_solicitado(personaje_id: String)
signal visita_vecindario_solicitada()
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
var _lbl_equipo: Label
var _lbl_agro: Label
var _lbl_pedidos: Label
var _lbl_plaza_feria: Label
var _lbl_feedback: Label
var _tabs: TabContainer
var _botones: Dictionary = {}
var _ofertas_ids: Array[String] = []
var _tarjetas_equipo: Dictionary = {}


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

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(_tabs)

	_construir_tab_mejoras(_tabs)
	_construir_tab_pedidos(_tabs)
	_construir_tab_equipo(_tabs)
	_construir_tab_agro(_tabs)
	_construir_tab_cria(_tabs)
	_construir_tab_maquinaria(_tabs)
	_construir_tab_investigacion_auto(_tabs)
	_construir_tab_plaza_feria(_tabs)

	_lbl_feedback = Label.new()
	_lbl_feedback.text = "Seleccioná una mejora o acción. Ninguna operación consume insumos si falla."
	_lbl_feedback.add_theme_font_size_override("font_size", 13)
	_lbl_feedback.add_theme_color_override("font_color", Color("d7e8c5"))
	raiz.add_child(_lbl_feedback)
	aplicar_idioma()


func aplicar_idioma() -> void:
	if _tabs == null:
		return
	var claves: Array[String] = [
		"TAB_MEJORAS", "TAB_PEDIDOS", "TAB_EQUIPO", "TAB_AGRO",
		"TAB_CRIA", "TAB_MAQ", "TAB_INV", "TAB_PLAZA",
	]
	for i in range(mini(claves.size(), _tabs.get_tab_count())):
		_tabs.set_tab_title(i, IdiomaValle.t(claves[i], _tabs.get_tab_title(i)))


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
	_registrar_boton(g, "dulceria", "Dulcería ($R 110)", func() -> void:
		if not modelo.tiene_edificio("dulceria"):
			construir_dulceria_solicitado.emit()
		else:
			var r_d: Dictionary = modelo.iniciar_dulceria("dulce_anco", _ahora())
			_ejecutar(bool(r_d["ok"]), "Dulcería encendida: 2 dulces de anco en 15 min ($R 22 c/u).", str(r_d.get("motivo", "No disponible.")))
	)
	_registrar_boton(g, "galleta_valle", "Galletas (1H+1Ac → 3)", func() -> void:
		var r_g: Dictionary = modelo.iniciar_dulceria("galleta_valle", _ahora())
		_ejecutar(bool(r_g["ok"]), "Dulcería encendida: 3 galletas del valle en 12 min ($R 16 c/u).", str(r_g.get("motivo", "No disponible.")))
	)

	var fila_bod := HBoxContainer.new()
	fila_bod.add_theme_constant_override("separation", 8)
	box.add_child(fila_bod)
	_registrar_boton(fila_bod, "bodega", "Bodega Regional ($R 140)", func() -> void:
		if not modelo.tiene_edificio("bodega"):
			construir_bodega_solicitado.emit()
		else:
			var r_m: Dictionary = modelo.iniciar_bodega("vino_malbec", _ahora())
			var extra_m: String = " (+1 bono Cuyo!)" if bool(r_m.get("bono_regional", false)) else ""
			_ejecutar(bool(r_m["ok"]), "Bodega en marcha: %d Vino Malbec en 18 min%s ($R 34 c/u)." % [int(r_m.get("salida", 2)), extra_m], str(r_m.get("motivo", "No disponible.")))
	)
	_registrar_boton(fila_bod, "yerba_mate", "Yerba Mate (3T+1G+1Ag)", func() -> void:
		var r_y: Dictionary = modelo.iniciar_bodega("yerba_mate", _ahora())
		var extra_y: String = " (+1 bono Litoral!)" if bool(r_y.get("bono_regional", false)) else ""
		_ejecutar(bool(r_y["ok"]), "Secadero en marcha: %d Yerba Mate en 15 min%s ($R 28 c/u)." % [int(r_y.get("salida", 2)), extra_y], str(r_y.get("motivo", "No disponible.")))
	)


func _construir_tab_plaza_feria(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Plaza y Feria"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)

	_lbl_plaza_feria = _etiqueta()
	box.add_child(_lbl_plaza_feria)

	var tit_dec := Label.new()
	tit_dec.text = "DECORACIÓN CRIOLLA (1×1 · Reembolso 100% al retirar · Iluminación y Belleza)"
	tit_dec.add_theme_font_size_override("font_size", 12)
	tit_dec.add_theme_color_override("font_color", COLOR_RESALTADO)
	box.add_child(tit_dec)

	var g_dec := GridContainer.new()
	g_dec.columns = 3
	g_dec.add_theme_constant_override("h_separation", 8)
	g_dec.add_theme_constant_override("v_separation", 5)
	box.add_child(g_dec)

	for did in ["decor_lamp", "decor_bench", "decor_pergola", "decor_fountain", "decor_willow", "decor_flowerbox"]:
		var dd: Dictionary = SistemaRelatos.DECORACIONES_CATALOGO[did]
		var id_cap: String = did
		_registrar_boton(g_dec, did, "%s ($R %d)" % [str(dd["nombre"]), int(dd["costo"])], func() -> void:
			construir_decoracion_solicitado.emit(id_cap)
		)

	box.add_child(HSeparator.new())

	var tit_fer := Label.new()
	tit_fer.text = "FERIA ARTESANAL DE TEMPORADA (Premios +31%..+35% por lotes artesanales)"
	tit_fer.add_theme_font_size_override("font_size", 12)
	tit_fer.add_theme_color_override("font_color", COLOR_RESALTADO)
	box.add_child(tit_fer)

	var h_fer := HBoxContainer.new()
	h_fer.add_theme_constant_override("separation", 8)
	box.add_child(h_fer)

	for ped in SistemaRelatos.FERIA_PEDIDOS:
		var pid: String = str(ped["id"])
		_registrar_boton(h_fer, pid, "%s\n%s" % [str(ped["titulo"]), str(ped["etiqueta"])], func() -> void:
			var r_f: Dictionary = modelo.entregar_feria_artesanal(pid, _ahora())
			_ejecutar(bool(r_f["ok"]), "¡Feria «%s» cobrada! +$R %d acreditados." % [str(r_f.get("titulo", "")), int(r_f.get("premio", 0))], str(r_f.get("motivo", "Faltan productos.")))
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


func _construir_tab_pedidos(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Pedidos 6h"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)

	_lbl_pedidos = _etiqueta()
	box.add_child(_lbl_pedidos)

	var h_of := HBoxContainer.new()
	h_of.add_theme_constant_override("separation", 6)
	box.add_child(h_of)
	for i in range(3):
		var idx: int = i
		_registrar_boton(h_of, "ped_of_%d" % i, "Aceptar pedido %d" % (i + 1), func() -> void:
			if idx < _ofertas_ids.size():
				_ejecutar(modelo.aceptar_pedido_opcional(_ofertas_ids[idx], _ahora()), "Pedido opcional aceptado (sin vencimiento tras aceptar).", "Ya tenés un pedido opcional activo.")
		)

	var h_act := HBoxContainer.new()
	h_act.add_theme_constant_override("separation", 6)
	box.add_child(h_act)
	_registrar_boton(h_act, "ped_entregar", "Entregar pedido activo", func() -> void:
		_ejecutar(modelo.entregar_pedido_opcional(_ahora()), "Pedido opcional cumplido y cobrado.", "Te falta stock libre del producto pedido.")
	)
	_registrar_boton(h_act, "ped_abandonar", "Abandonar sin multa", func() -> void:
		_ejecutar(modelo.abandonar_pedido_opcional(_ahora()), "Pedido abandonado sin multa. Podés elegir otro.", "No hay pedido opcional activo.")
	)


func _construir_tab_equipo(tabs: TabContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Equipo"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	# Nivel 4/5: Galería de 4 tarjetas con retratos pixel art 44x44 (Luz, Malena, Ramiro, Nadia)
	var fila_ret := HBoxContainer.new()
	fila_ret.name = "GaleriaRetratosEquipo"
	fila_ret.add_theme_constant_override("separation", 8)
	box.add_child(fila_ret)
	for def_t in SistemaEquipo.DEFINICIONES:
		var tid: String = str(def_t["id"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _estilo(Color("1c1e22"), Color("6e5d40"), 7))
		fila_ret.add_child(card)
		var hb_c := HBoxContainer.new()
		hb_c.add_theme_constant_override("separation", 8)
		card.add_child(hb_c)
		var ruta_hd: String = "res://assets/sprites_hd/portrait_%s_hd.png" % tid
		var ruta_p: String = "res://assets/sprites/portrait_%s.png" % tid
		var tr_p := TextureRect.new()
		tr_p.name = "Retrato_" + tid
		if ResourceLoader.exists(ruta_hd):
			tr_p.texture = load(ruta_hd)
			tr_p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		elif ResourceLoader.exists(ruta_p):
			tr_p.texture = load(ruta_p)
			tr_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_p.custom_minimum_size = Vector2(44.0, 44.0)
		tr_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb_c.add_child(tr_p)
		var vb_card := VBoxContainer.new()
		vb_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_card.add_theme_constant_override("separation", 2)
		hb_c.add_child(vb_card)
		var lbl_c := Label.new()
		lbl_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_c.add_theme_font_size_override("font_size", 11)
		lbl_c.add_theme_color_override("font_color", COLOR_CREMA)
		lbl_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_c.text = "%s\n%s" % [str(def_t["nombre"]).split(" ")[0], str(def_t["oficio"])]
		vb_card.add_child(lbl_c)
		var btn_ch := _boton("Charlar", 64.0)
		btn_ch.name = "BtnCharlar_" + tid
		btn_ch.custom_minimum_size = Vector2(64.0, 22.0)
		btn_ch.add_theme_font_size_override("font_size", 11)
		btn_ch.pressed.connect(func() -> void: charlar_con_solicitado.emit(tid))
		vb_card.add_child(btn_ch)
		_tarjetas_equipo[tid] = {"retrato": tr_p, "label": lbl_c, "charlar": btn_ch}

	_lbl_equipo = _etiqueta()
	_lbl_equipo.add_theme_font_size_override("font_size", 11)
	box.add_child(_lbl_equipo)

	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)

	_registrar_boton(g, "pan_luz", "Reservar 1 pan p/ Luz (descanso 20m)", func() -> void:
		_ejecutar(modelo.reservar_pan_descanso("luz", _ahora()), "1 pan reservado: el próximo descanso de Luz durará 20 min.", "Necesitás 1 pan libre del horno o ya hay pan reservado.")
	)
	_registrar_boton(g, "enc_malena", "Malena · Siembra rotada ($R 3)", func() -> void:
		var r: Dictionary = modelo.encargar_malena(parcela_seleccionada_idx, _ahora())
		_ejecutar(bool(r["ok"]), "Malena sembró %s rotado en P%d." % [str(r.get("receta", "")), parcela_seleccionada_idx + 1], str(r.get("motivo", "No disponible.")))
	)
	_registrar_boton(g, "enc_ramiro", "Ramiro · Molino + Horno ($R 5)", func() -> void:
		var r: Dictionary = modelo.encargar_ramiro(_ahora())
		_ejecutar(bool(r["ok"]), "Ramiro encadenó Molino → Horno (3 panes en 25 min).", str(r.get("motivo", "No disponible.")))
	)
	_registrar_boton(g, "enc_nadia", "Nadia · Envío 4 harinas ($R 4 → +$R 44)", func() -> void:
		var r: Dictionary = modelo.encargar_nadia(_ahora())
		_ejecutar(bool(r["ok"]), "Nadia consolidó 4 harinas (+$R %d netos)." % int(r.get("neto", 44)), str(r.get("motivo", "No disponible.")))
	)
	_registrar_boton(box, "visita_vecindario", "★ Recibir visita del vecindario (decisión con regalo)", func() -> void:
		visita_vecindario_solicitada.emit()
	)


func _construir_tab_agro(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Agro"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)

	_lbl_agro = _etiqueta()
	box.add_child(_lbl_agro)

	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)

	_registrar_boton(g, "compostera", "Compostera ($R 55)", func() -> void:
		if not bool(modelo.d["agro"]["compostera"]):
			_ejecutar(modelo.habilitar_compostera(_ahora()), "Compostera instalada (+1 compost inicial).", "Ya instalada o saldo insuficiente ($R 55).")
		else:
			_ejecutar(modelo.producir_compost(_ahora()), "Compost preparado (+2 unidades desde 2 trigos).", "Necesitás 2 trigos libres.")
	)
	_registrar_boton(g, "aplicar_compost", "Compost en P1", func() -> void:
		_ejecutar(modelo.aplicar_compost_parcela(parcela_seleccionada_idx, _ahora()), "Compost aplicado en P%d (-1 agua en arenoso y salud protegida)." % (parcela_seleccionada_idx + 1), "Necesitás 1 compost o la parcela ya tiene compost.")
	)
	_registrar_boton(g, "colmenar", "Colmenar ($R 65 · +1 girasol)", func() -> void:
		_ejecutar(modelo.habilitar_colmenar(_ahora()), "Colmenar instalado (+1 girasol por polinización en P1 y P2).", "Ya instalado o saldo insuficiente ($R 65).")
	)
	_registrar_boton(g, "vivero_sel", "Vivero: +1 sem. selec. (2T+$R 8)", func() -> void:
		_ejecutar(modelo.seleccionar_semilla_vivero("trigo", _ahora()), "Semilla seleccionada lista (+1 unidad en tu próxima siembra).", "Necesitás 2 semillas de trigo libres y $R 8.")
	)
	_registrar_boton(g, "usar_sel", "Usar sem. seleccionada", func() -> void:
		var act: bool = not bool(modelo.d["agro"]["usar_seleccionada_proxima"])
		_ejecutar(modelo.alternar_semilla_seleccionada(act), "Semilla seleccionada %s para la próxima siembra." % ("activada" if act else "desactivada"), "No tenés semillas seleccionadas disponibles.")
	)


func seleccionar_pestana(indice: int) -> void:
	if _tabs and indice >= 0 and indice < _tabs.get_tab_count():
		_tabs.current_tab = indice


func refrescar(mod, parcela_idx: int) -> void:
	modelo = mod
	parcela_seleccionada_idx = clampi(parcela_idx, 0, modelo.d["parcelas"].size() - 1)
	if not visible or modelo == null:
		return

	var d: Dictionary = modelo.d
	var mj: Dictionary = d["mejoras"]
	var tiene_horno: bool = modelo.tiene_edificio("horno")
	var tiene_dulc: bool = modelo.tiene_edificio("dulceria")
	var tiene_bod: bool = modelo.tiene_edificio("bodega")
	var n_dul: int = int(d["inv"].get("dulce_anco", 0))
	var n_gal: int = int(d["inv"].get("galleta_valle", 0))
	var n_vin: int = int(d["inv"].get("vino_malbec", 0))
	var n_yer: int = int(d["inv"].get("yerba_mate", 0))
	_lbl_mejoras.text = "Cisterna %d · Galpón %d · Horno %s (%d) · Dulcería %s (%d/%d) · Bodega %s (Malbec %d · Yerba %d)" % [
		modelo.agua_max_actual(),
		modelo.capacidad_actual(),
		"OK" if tiene_horno else "No",
		int(d["inv"].get("pan", 0)),
		"OK" if tiene_dulc else "No",
		n_dul,
		n_gal,
		"OK" if tiene_bod else "No",
		n_vin,
		n_yer,
	]
	_botones["horno"].text = "Hornear 3 panes (2H + 1A)" if tiene_horno else "Construir Horno ($R %d)" % modelo.costo_horno
	_botones["dulceria"].text = "Dulce Anco (2A+1Ag → 2)" if tiene_dulc else "Construir Dulcería ($R %d)" % SistemaRelatos.COSTO_DULCERIA
	_botones["galleta_valle"].disabled = not tiene_dulc
	_botones["bodega"].text = "Vino Malbec (2Ar+2An+1Ag)" if tiene_bod else "Construir Bodega Regional ($R %d)" % SistemaRelatos.COSTO_BODEGA
	_botones["yerba_mate"].disabled = not tiene_bod
	var vis_pend: int = SistemaRelatos.contar_visitas_pendientes(d)
	_botones["visita_vecindario"].disabled = vis_pend <= 0
	_botones["visita_vecindario"].text = ("★ Recibir visita del vecindario (%d pendientes)" % vis_pend) if vis_pend > 0 else "✓ Todas las visitas del vecindario completadas (5/5)"
	if _lbl_plaza_feria:
		var n_dec: int = (d.get("relatos", {}).get("decoraciones", []) as Array).size()
		var bel: int = SistemaRelatos.puntos_belleza(d)
		var n_fer: int = int(d.get("relatos", {}).get("feria_entregas", 0))
		_lbl_plaza_feria.text = "Plaza de La Vuelta: %d/%d adornos  ·  Belleza ★%d  ·  Entregas en Feria Artesanal: %d" % [n_dec, SistemaRelatos.MAX_DECORACIONES, bel, n_fer]
		for did in ["decor_lamp", "decor_bench", "decor_pergola", "decor_fountain", "decor_willow", "decor_flowerbox"]:
			if _botones.has(did):
				_botones[did].disabled = n_dec >= SistemaRelatos.MAX_DECORACIONES
		for ped in SistemaRelatos.FERIA_PEDIDOS:
			var pid: String = str(ped["id"])
			if _botones.has(pid):
				var puede_f: bool = true
				for prod_k in ped["inputs"]:
					if modelo.cantidad_libre(str(prod_k)) < int(ped["inputs"][prod_k]):
						puede_f = false
						break
				_botones[pid].disabled = not puede_f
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

	var eq: Dictionary = d["equipo"]
	var trs: Dictionary = eq["trabajadores"]
	var lineas_eq: Array[String] = []
	for def_t in SistemaEquipo.DEFINICIONES:
		var tid: String = str(def_t["id"])
		var tr: Dictionary = trs[tid]
		var est_t: String = "Descansando" if int(tr["descanso_fin"]) > int(d["ultimo"]) else ("Energía %d/4" % int(tr["energia"]))
		var feliz: String = " ★Feliz" if bool(tr["felicidad_alta"]) else ""
		var pan_t: String = " [Pan 20m]" if bool(tr["pan_reservado"]) else ""
		lineas_eq.append("%s (%s · $R %d): %s%s%s" % [str(def_t["nombre"]), str(def_t["oficio"]), int(def_t["jornal"]), est_t, pan_t, feliz])
		if _tarjetas_equipo.has(tid):
			var lbl_card: Label = _tarjetas_equipo[tid]["label"]
			lbl_card.text = "%s ($R %d)\n%s%s%s" % [str(def_t["nombre"]).split(" ")[0], int(def_t["jornal"]), est_t, pan_t, feliz]
	if bool(eq.get("foto_club_tablon", false)):
		lineas_eq.append("★ Foto del equipo del club colgada en el tablón de la casa.")
	_lbl_equipo.text = "\n".join(lineas_eq)

	var ag: Dictionary = d["agro"]
	var p_sel: Dictionary = d["parcelas"][parcela_seleccionada_idx]
	var id_ps: String = str(p_sel["id"])
	var suelo_s: String = str(SistemaAgro.NOMBRES_SUELO.get(SistemaAgro.suelo_de_parcela(id_ps), "Franco"))
	var rep_s: Dictionary = ag["repeticiones"].get(id_ps, {"cultivo": "", "seguidas": 0})
	var aviso_s: String = "  ·  ⚠ 2 seguidas de %s (rotá o aplicá compost)" % str(rep_s["cultivo"]) if int(rep_s.get("seguidas", 0)) >= 2 else ""
	_lbl_agro.text = "P%d Suelo: %s  ·  Compost: %d u%s\nColmenar: %s  ·  Semillas seleccionadas: %d (%s)%s" % [
		parcela_seleccionada_idx + 1,
		suelo_s,
		int(ag["compost"]),
		" [Aplicado en P%d]" % (parcela_seleccionada_idx + 1) if bool(ag["compost_parcelas"].get(id_ps, false)) else "",
		"Activo (+1 girasol)" if bool(ag["colmenar"]) else "Sin instalar ($R 65)",
		int(ag["semillas_seleccionadas"]),
		"ACTIVA" if bool(ag["usar_seleccionada_proxima"]) else "en espera",
		aviso_s,
	]
	_botones["compostera"].text = "Hacer +2 compost (2T)" if bool(ag["compostera"]) else "Compostera ($R 55)"
	_botones["aplicar_compost"].text = "Compost en P%d" % (parcela_seleccionada_idx + 1)
	_botones["colmenar"].disabled = bool(ag["colmenar"])
	_botones["usar_sel"].text = "Desactivar sem. selec." if bool(ag["usar_seleccionada_proxima"]) else "Usar sem. seleccionada"

	var ofertas: Array = modelo.refrescar_pedidos_opcionales(int(d["ultimo"]))
	var po: Dictionary = d["pedidos_opc"]
	var act: Dictionary = po.get("activo", {})
	var ren_m: int = maxi(1, int(SistemaPedidos.proxima_renovacion_seg(int(d["ultimo"])) / 60))
	var cab_p: String = "Pedidos opcionales cada 6 h (renueva en %d min · cumplidos: %d)\n" % [ren_m, int(po.get("completados", 0))]
	if not act.is_empty():
		cab_p += "ACTIVO: %s pide %d %s por $R %d (+%d%% sobre $R %d venta directa)." % [
			str(act["cliente"]), int(act["cantidad"]), str(act["producto"]), int(act["premio"]), int(act["bono_pct"]), int(act["venta_directa"])
		]
	else:
		cab_p += "Sin pedido opcional activo. Elegí uno abajo (un pedido activo a la vez; abandonar no tiene multa):"
	_lbl_pedidos.text = cab_p
	_ofertas_ids.clear()
	for i in range(3):
		var b_o: Button = _botones["ped_of_%d" % i]
		if i < ofertas.size():
			var of_d: Dictionary = ofertas[i]
			_ofertas_ids.append(str(of_d["id"]))
			b_o.text = "%s: %d %s → $R %d (+%d%%)" % [str(of_d["cliente"]).split(" ")[0], int(of_d["cantidad"]), str(of_d["producto"]), int(of_d["premio"]), int(of_d["bono_pct"])]
			b_o.disabled = not act.is_empty()
		else:
			b_o.disabled = true
	_botones["ped_entregar"].disabled = act.is_empty() or modelo.cantidad_libre(str(act.get("producto", ""))) < int(act.get("cantidad", 1))
	_botones["ped_abandonar"].disabled = act.is_empty()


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
