class_name PanelConectado
extends PanelContainer

## Panel interactivo de Economía Conectada D2 (EA-022 a EA-026 + Cliente HTTP v0.5.0):
## Bolsa, Fletes, Cooperativa y Visitas/Feria, con selector Local / Servidor HTTP (SQLite).
## Mantiene saldo e inventario 100% separados de la partida local.

signal cerrar_solicitado()

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var servicio: ServicioConectado
var cliente_http: ClienteHttpD2
var modo_remoto: bool = false
var token_remoto: String = "tok_vuelta"
var estado_remoto: Dictionary = {}
var _req_seq: int = 0
var _lbl_cabecera: Label
var _lbl_bolsa: Label
var _lbl_fletes: Label
var _lbl_coop: Label
var _lbl_social: Label
var _lbl_log: Label
var _btn_modo: Button
var _btn_sync: Button
var _input_url: LineEdit
var _fila_auth: HBoxContainer
var _input_usuario: LineEdit
var _input_clave: LineEdit
var _coop_demo_id: String = ""


func _ready() -> void:
	servicio = ServicioConectado.crear_demo()
	cliente_http = ClienteHttpD2.new()
	cliente_http.name = "ClienteHttpD2"
	cliente_http.respuesta_recibida.connect(_al_recibir_http)
	add_child(cliente_http)

	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	add_child(raiz)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 6)
	raiz.add_child(cab)
	var titulo := Label.new()
	titulo.text = "ECONOMÍA CONECTADA D2  ·  BOLSA, FLETES Y COOPERATIVA"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", COLOR_RESALTADO)
	cab.add_child(titulo)

	_btn_modo = _boton("Modo: Local", 124.0)
	_btn_modo.size_flags_horizontal = 0
	_btn_modo.pressed.connect(alternar_modo_remoto)
	cab.add_child(_btn_modo)

	_btn_sync = _boton("Sincronizar", 104.0)
	_btn_sync.size_flags_horizontal = 0
	_btn_sync.visible = false
	_btn_sync.pressed.connect(solicitar_estado_remoto)
	cab.add_child(_btn_sync)

	var btn_cerrar := _boton("Cerrar", 80.0)
	btn_cerrar.size_flags_horizontal = 0
	btn_cerrar.pressed.connect(func() -> void: cerrar_solicitado.emit())
	cab.add_child(btn_cerrar)

	var fila_url := HBoxContainer.new()
	fila_url.add_theme_constant_override("separation", 8)
	raiz.add_child(fila_url)

	_lbl_cabecera = _etiqueta()
	_lbl_cabecera.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_url.add_child(_lbl_cabecera)

	_input_url = LineEdit.new()
	_input_url.text = cliente_http.url_base
	_input_url.custom_minimum_size = Vector2(210.0, 28.0)
	_input_url.visible = false
	_input_url.text_submitted.connect(func(txt: String) -> void:
		cliente_http.url_base = txt.strip_edges().trim_suffix("/")
		solicitar_estado_remoto()
	)
	fila_url.add_child(_input_url)

	_fila_auth = HBoxContainer.new()
	_fila_auth.add_theme_constant_override("separation", 6)
	_fila_auth.visible = false
	raiz.add_child(_fila_auth)

	_input_usuario = LineEdit.new()
	_input_usuario.placeholder_text = "usuario (ej: chacra_sur)"
	_input_usuario.custom_minimum_size = Vector2(180.0, 28.0)
	_fila_auth.add_child(_input_usuario)

	_input_clave = LineEdit.new()
	_input_clave.placeholder_text = "contraseña (mín. 4)"
	_input_clave.secret = true
	_input_clave.custom_minimum_size = Vector2(160.0, 28.0)
	_fila_auth.add_child(_input_clave)

	var btn_reg := _boton("Registrar cuenta", 136.0)
	btn_reg.size_flags_horizontal = 0
	btn_reg.pressed.connect(func() -> void:
		_enviar_http("", "registrar_usuario", {"usuario": _input_usuario.text, "clave": _input_clave.text, "alias": _input_usuario.text})
	)
	_fila_auth.add_child(btn_reg)

	var btn_login := _boton("Ingresar", 104.0)
	btn_login.size_flags_horizontal = 0
	btn_login.pressed.connect(func() -> void:
		_enviar_http("", "iniciar_sesion", {"usuario": _input_usuario.text, "clave": _input_clave.text})
	)
	_fila_auth.add_child(btn_login)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(tabs)

	_tab_bolsa(tabs)
	_tab_fletes(tabs)
	_tab_coop(tabs)
	_tab_social(tabs)

	_lbl_log = Label.new()
	_lbl_log.text = "Cuenta de prueba conectada: La Vuelta (nunca importa ni altera tu saldo local)."
	_lbl_log.add_theme_font_size_override("font_size", 13)
	_lbl_log.add_theme_color_override("font_color", Color("d7e8c5"))
	raiz.add_child(_lbl_log)

	refrescar()


func alternar_modo_remoto() -> void:
	configurar_modo_remoto(not modo_remoto)


func configurar_modo_remoto(activo: bool, url: String = "") -> void:
	modo_remoto = activo
	if not url.is_empty():
		cliente_http.url_base = url.strip_edges().trim_suffix("/")
		_input_url.text = cliente_http.url_base
	_btn_modo.text = "Modo: HTTP" if modo_remoto else "Modo: Local"
	_btn_sync.visible = modo_remoto
	_input_url.visible = modo_remoto
	_fila_auth.visible = modo_remoto
	if modo_remoto:
		_lbl_log.text = "Modo HTTP activo (%s). Presioná Sincronizar o ejecutá una orden de Bolsa." % cliente_http.url_base
		_lbl_log.add_theme_color_override("font_color", Color("d7e8c5"))
		solicitar_estado_remoto()
	else:
		_lbl_log.text = "Modo Local aislado activo (determinístico sin red)."
		_lbl_log.add_theme_color_override("font_color", Color("d7e8c5"))
	refrescar()


func solicitar_estado_remoto() -> int:
	if cliente_http == null:
		return ERR_UNCONFIGURED
	cliente_http.url_base = _input_url.text.strip_edges().trim_suffix("/")
	_req_seq += 1
	return cliente_http.enviar_comando(token_remoto, "http_estado_%d" % _req_seq, -1, "estado", {})


func _enviar_http(token: String, accion: String, args: Dictionary) -> void:
	cliente_http.url_base = _input_url.text.strip_edges().trim_suffix("/")
	_req_seq += 1
	var req_id: String = "http_req_%d_%d" % [int(Time.get_unix_time_from_system()), _req_seq]
	var err: int = cliente_http.enviar_comando(token, req_id, -1, accion, args)
	if err != OK:
		_lbl_log.text = "No se pudo iniciar petición HTTP (código %d)." % err
		_lbl_log.add_theme_color_override("font_color", Color("ff9e9e"))


func _al_recibir_http(resp: Dictionary) -> void:
	if bool(resp.get("ok", false)):
		if resp.has("token") and not str(resp["token"]).is_empty():
			token_remoto = str(resp["token"])
		if resp.has("cuenta"):
			estado_remoto = resp
			_lbl_log.text = "Sincronizado con servidor D2 HTTP (SQLite · %s · rev %d)." % [str(resp["cuenta"].get("alias", "La Vuelta")), int(resp.get("revision", 1))]
			_lbl_log.add_theme_color_override("font_color", Color("7dffb8"))
		else:
			_lbl_log.text = "Servidor D2 HTTP OK (rev %d · req %s)." % [int(resp.get("revision", 1)), str(resp.get("request_id", ""))]
			_lbl_log.add_theme_color_override("font_color", Color("7dffb8"))
			solicitar_estado_remoto()
	else:
		var cod: String = str(resp.get("codigo", "ERROR"))
		var msg: String = str(resp.get("mensaje", cod))
		_lbl_log.text = "HTTP D2: %s (%s)" % [msg, cod]
		_lbl_log.add_theme_color_override("font_color", Color("ff9e9e"))
	refrescar()


func _tab_bolsa(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Bolsa"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)
	_lbl_bolsa = _etiqueta()
	box.add_child(_lbl_bolsa)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	var b1 := _boton("Publicar 2 harinas a $R 12", 200.0)
	b1.pressed.connect(func() -> void:
		if modo_remoto:
			_enviar_http(token_remoto, "publicar_venta", {"plaza": "valle", "producto": "harina", "cantidad": 2, "precio": 12})
		else:
			var r := _enviar("tok_vuelta", "publicar_venta", {"plaza": "valle", "producto": "harina", "cantidad": 2, "precio": 12})
			_informar(r, "Publicación creada en Bolsa (vence en 48 h).")
	)
	var b2 := _boton("El Sauzal compra 2 harinas", 200.0)
	b2.pressed.connect(func() -> void:
		if modo_remoto:
			_enviar_http("tok_sauzal", "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 2, "precio_max": 12})
		else:
			var r := _enviar("tok_sauzal", "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 2, "precio_max": 12})
			_informar(r, "Compra liquidada con comisión acumulada (divmod/20).")
	)
	h.add_child(b1)
	h.add_child(b2)


func _tab_fletes(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Fletes"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)
	_lbl_fletes = _etiqueta()
	box.add_child(_lbl_fletes)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	var b1 := _boton("Enviar 4 harinas a Puerto Sauzal ($R 4)", 240.0)
	b1.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "programar_flete", {"origen": "valle", "destino": "puerto_sauzal", "carga": {"harina": 4}, "tarifa": 4, "duracion": 1800, "salir_ya": true})
		_informar(r, "Flete en camino hacia Puerto Sauzal (30 min).")
	)
	var b2 := _boton("Simular llegada (+30 min)", 190.0)
	b2.pressed.connect(func() -> void:
		servicio.avanzar_reloj(servicio.reloj_servidor + 1800)
		_lbl_log.text = "Reloj del servidor avanzado +30 min. Fletes llegados acreditados una sola vez."
		refrescar()
	)
	h.add_child(b1)
	h.add_child(b2)


func _tab_coop(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Cooperativa"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)
	_lbl_coop = _etiqueta()
	box.add_child(_lbl_coop)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	var b1 := _boton("Armar remito 5/3/2 ($R 101)", 210.0)
	b1.pressed.connect(_demo_cooperativa)
	h.add_child(b1)


func _tab_social(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Visitas y Feria"
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)
	_lbl_social = _etiqueta()
	box.add_child(_lbl_social)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	var b1 := _boton("Visitar El Sauzal (solo lectura)", 210.0)
	b1.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "visitar_finca", {"anfitrion": "el_sauzal"})
		_informar(r, "Visita de solo lectura a %s (sin saldos privados)." % str(r.get("alias", "")))
	)
	var b2 := _boton("Registrar remito de Copa (+10 pts)", 210.0)
	b2.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "registrar_remito_feria", {"remito_id": "rem_copa_1", "puntos": 10, "gasto_copa": 15})
		_informar(r, "Remito registrado una vez en la Copa aislada.")
	)
	h.add_child(b1)
	h.add_child(b2)


func _demo_cooperativa() -> void:
	if _coop_demo_id.is_empty():
		var c := _enviar("tok_vuelta", "crear_cooperativa", {"nombre": "La Unión de los Sauces", "meta": 10, "producto": "harina", "precio": 101, "tarifa_flete": 12, "caja": 30})
		if bool(c.get("ok", false)):
			_coop_demo_id = str(c["coop_id"])
			_enviar("tok_sauzal", "unirse_cooperativa", {"coop_id": _coop_demo_id})
			_enviar("tok_espiga", "unirse_cooperativa", {"coop_id": _coop_demo_id})
			_enviar("tok_vuelta", "aportar_cooperativa", {"coop_id": _coop_demo_id, "cantidad": 5})
			_enviar("tok_sauzal", "aportar_cooperativa", {"coop_id": _coop_demo_id, "cantidad": 3})
			_enviar("tok_espiga", "aportar_cooperativa", {"coop_id": _coop_demo_id, "cantidad": 2})
			var liq := _enviar("tok_vuelta", "liquidar_cooperativa", {"coop_id": _coop_demo_id, "estado_viaje": "cumplido"})
			_informar(liq, "Liquidado 5/3/2 por $R 101 → pagos exactos 51 / 30 / 20 (flete $R 12 desde caja).")
	else:
		_lbl_log.text = "El remito cooperativo de ejemplo ya fue liquidado."
	refrescar()


func _enviar(token: String, accion: String, args: Dictionary) -> Dictionary:
	_req_seq += 1
	var req_id: String = "ui_req_%d" % _req_seq
	return servicio.procesar_comando(token, req_id, -1, accion, args)


func _informar(res: Dictionary, msg_ok: String) -> void:
	if bool(res.get("ok", false)):
		_lbl_log.text = msg_ok
		_lbl_log.add_theme_color_override("font_color", Color("7dffb8"))
	else:
		_lbl_log.text = str(res.get("mensaje", res.get("codigo", "Error")))
		_lbl_log.add_theme_color_override("font_color", Color("ff9e9e"))
	refrescar()


func refrescar() -> void:
	if not servicio:
		return
	if modo_remoto and estado_remoto.has("cuenta"):
		var cr: Dictionary = estado_remoto["cuenta"]
		var plazas_r: Dictionary = cr.get("plazas", {})
		var har_v: int = int(plazas_r.get("valle", {}).get("harina", 0))
		_lbl_cabecera.text = "HTTP SQLite · %s: $R %d (rev %d) · Valle Harina:%d · Resto com.:%d/20" % [
			str(cr.get("alias", "La Vuelta")),
			int(cr.get("pesos", 0)),
			int(cr.get("revision", 1)),
			har_v,
			int(cr.get("comision_resto", 0)),
		]
		var pubs_r: Array = estado_remoto.get("publicaciones", [])
		var act_r: int = 0
		for pr in pubs_r:
			if bool(pr.get("activa", false)):
				act_r += 1
		_lbl_bolsa.text = "Bolsa remota HTTP (%s) · Publicaciones activas: %d · Comisión 5%% con arrastre." % [cliente_http.url_base, act_r]
	else:
		var cv: Dictionary = servicio.cuentas["la_vuelta"]
		var cs: Dictionary = servicio.cuentas["el_sauzal"]
		_lbl_cabecera.text = "La Vuelta (D2): $R %d libres (rev %d) · Valle Harina:%d · Puerto Harina:%d · Resto com.:%d/20" % [
			servicio.saldo_disponible("la_vuelta"),
			int(cv["revision"]),
			servicio.stock_en_plaza("la_vuelta", "valle", "harina"),
			servicio.stock_en_plaza("la_vuelta", "puerto_sauzal", "harina"),
			int(cv["comision_resto"]),
		]
		var activas: int = 0
		for pid in servicio.publicaciones:
			if bool(servicio.publicaciones[pid]["activa"]):
				activas += 1
		_lbl_bolsa.text = "Publicaciones activas en Bolsa: %d  ·  El Sauzal saldo: $R %d  ·  Comisión 5%% con arrastre exacto." % [activas, int(cs["pesos"])]
	_lbl_fletes.text = "Fletes registrados: %d  ·  Stock en Valle: %d harinas  ·  Stock en Puerto Sauzal: %d harinas." % [
		servicio.fletes.size(),
		servicio.stock_en_plaza("la_vuelta", "valle", "harina"),
		servicio.stock_en_plaza("la_vuelta", "puerto_sauzal", "harina"),
	]
	_lbl_coop.text = "Cooperativas activas: %d  ·  Reparto por mayores restos (5/3/2 por $R 101 → 51/30/20)." % servicio.cooperativas.size()
	var fc: Dictionary = servicio.feria["cuentas"]["la_vuelta"]
	_lbl_social.text = "Feria aislada · Presupuesto Copa: $R %d  ·  Puntos: %d  ·  Las visitas nunca alteran edificios ni muestran saldos." % [
		int(fc["presupuesto_copa"]),
		int(fc["puntos"]),
	]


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
