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
var _lbl_remate: Label
var _lbl_sede: Label
var _lbl_log: Label
var _btn_modo: Button
var _btn_sync: Button
var _btn_probar: Button
var _input_url: LineEdit
var _fila_auth: HBoxContainer
var _input_usuario: LineEdit
var _input_clave: LineEdit
var _coop_demo_id: String = ""
var _remate_demo_id: String = ""
var _sede_coop_id: String = ""
var _prop_gasto_id: String = ""
var _serv_cont_id: String = ""
var _emb_demo_id: String = ""
var _prest_demo_id: String = ""
var _periodo_grafico: String = "24h"
var _grafico_bolsa: Control


class GraficoBolsa extends Control:
	var serie: Array = [11, 12, 12, 11, 12, 13]
	var periodo: String = "24h"

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("1a1b1e"), true)
		draw_rect(r, Color("5a503a"), false, 1.0)
		var f: Font = ThemeDB.fallback_font
		if serie.is_empty():
			return
		var min_v: float = 999.0
		var max_v: float = 0.0
		for v in serie:
			min_v = minf(min_v, float(v))
			max_v = maxf(max_v, float(v))
		min_v = maxf(0.0, min_v - 1.0)
		max_v = maxf(min_v + 2.0, max_v + 1.0)
		var pts := PackedVector2Array()
		var pad_x: float = 42.0
		var pad_y: float = 16.0
		var w_g: float = maxf(20.0, size.x - pad_x - 16.0)
		var h_g: float = maxf(20.0, size.y - pad_y * 2.0)
		for i in range(serie.size()):
			var x: float = pad_x + (float(i) / maxf(1.0, float(serie.size() - 1))) * w_g
			var y: float = size.y - pad_y - ((float(serie[i]) - min_v) / (max_v - min_v)) * h_g
			pts.append(Vector2(x, y))
		draw_line(Vector2(pad_x, size.y - pad_y), Vector2(size.x - 12.0, size.y - pad_y), Color("4a4c52"), 1.0)
		draw_line(Vector2(pad_x, pad_y), Vector2(pad_x, size.y - pad_y), Color("4a4c52"), 1.0)
		if pts.size() >= 2:
			draw_polyline(pts, Color("4bf29c"), 2.2)
		for p in pts:
			draw_circle(p, 3.2, Color("f6b94b"))
		if f:
			draw_string(f, Vector2(6.0, pad_y + 6.0), "$R %d" % int(round(max_v)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d4ccb8"))
			draw_string(f, Vector2(6.0, size.y - pad_y), "$R %d" % int(round(min_v)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d4ccb8"))
			var ord_s: Array = serie.duplicate()
			ord_s.sort()
			var med: int = int(ord_s[ord_s.size() / 2])
			draw_string(f, Vector2(pad_x + 6.0, 14.0), "Harina (%s) · Mediana $R %d/u · 8 bolsas: Pueblo $R 80 vs Puerto $R 88 (+$R 8)" % [periodo, med], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f6b94b"))


func _ready() -> void:
	servicio = ServicioConectado.crear_demo()
	cliente_http = ClienteHttpD2.new()
	cliente_http.name = "ClienteHttpD2"
	cliente_http.respuesta_recibida.connect(_al_recibir_http)
	add_child(cliente_http)

	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 6)
	add_child(raiz)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 6)
	raiz.add_child(cab)
	var titulo := Label.new()
	titulo.text = "ECONOMÍA CONECTADA D2  ·  BOLSA, FLETES Y COOPERATIVA"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.clip_text = true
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

	var scroll_cuerpo := ScrollContainer.new()
	scroll_cuerpo.name = "ScrollCuerpoD2"
	scroll_cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_cuerpo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(scroll_cuerpo)

	var cuerpo := VBoxContainer.new()
	cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 6)
	scroll_cuerpo.add_child(cuerpo)

	var fila_url := HBoxContainer.new()
	fila_url.add_theme_constant_override("separation", 8)
	cuerpo.add_child(fila_url)

	_lbl_cabecera = _etiqueta()
	_lbl_cabecera.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_url.add_child(_lbl_cabecera)

	_input_url = LineEdit.new()
	_input_url.text = cliente_http.url_base
	_input_url.placeholder_text = "https://entre-acequias-d2.onrender.com"
	_input_url.add_theme_font_size_override("font_size", 12)
	_input_url.custom_minimum_size = Vector2(288.0, 26.0)
	_input_url.visible = false
	_input_url.text_submitted.connect(func(txt: String) -> void:
		cliente_http.url_base = txt.strip_edges().trim_suffix("/")
		solicitar_estado_remoto()
	)
	fila_url.add_child(_input_url)

	_btn_probar = _boton("Probar conexión", 124.0)
	_btn_probar.name = "BtnProbarD2"
	_btn_probar.size_flags_horizontal = 0
	_btn_probar.visible = false
	_btn_probar.tooltip_text = "Verificar /salud del servidor D2 (local o nube HTTPS)"
	_btn_probar.pressed.connect(probar_salud_remota)
	fila_url.add_child(_btn_probar)

	_fila_auth = HBoxContainer.new()
	_fila_auth.add_theme_constant_override("separation", 6)
	_fila_auth.visible = false
	cuerpo.add_child(_fila_auth)

	_input_usuario = LineEdit.new()
	_input_usuario.placeholder_text = "usuario (ej: chacra_sur)"
	_input_usuario.add_theme_font_size_override("font_size", 12)
	_input_usuario.custom_minimum_size = Vector2(200.0, 26.0)
	_fila_auth.add_child(_input_usuario)

	_input_clave = LineEdit.new()
	_input_clave.placeholder_text = "contraseña (mín. 4)"
	_input_clave.secret = true
	_input_clave.add_theme_font_size_override("font_size", 12)
	_input_clave.custom_minimum_size = Vector2(170.0, 26.0)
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

	var btn_del := _boton("Eliminar cuenta", 122.0)
	btn_del.name = "BtnEliminarCuentaD2"
	btn_del.tooltip_text = IdiomaValle.t("D2_PRIVACIDAD", "Privacidad D2: podés eliminar tu cuenta D2 en cualquier momento.")
	btn_del.size_flags_horizontal = 0
	btn_del.pressed.connect(func() -> void:
		if token_remoto in ["tok_vuelta", "tok_sauzal", "tok_espiga", ""]:
			_lbl_log.text = "Las cuentas demo no se eliminan. Ingresá con tu cuenta propia para eliminarla."
		else:
			_enviar_http(token_remoto, "eliminar_cuenta", {})
	)
	_fila_auth.add_child(btn_del)

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(0.0, 230.0)
	cuerpo.add_child(tabs)

	_tab_bolsa(tabs)
	_tab_fletes(tabs)
	_tab_coop(tabs)
	_tab_remate(tabs)
	_tab_sede_contratistas(tabs)
	_tab_social(tabs)

	_lbl_log = Label.new()
	_lbl_log.text = "Cuenta de prueba conectada: La Vuelta (nunca importa ni altera tu saldo local)."
	_lbl_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_log.add_theme_font_size_override("font_size", 13)
	_lbl_log.add_theme_color_override("font_color", Color("d7e8c5"))
	cuerpo.add_child(_lbl_log)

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
	if _btn_probar:
		_btn_probar.visible = modo_remoto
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


func probar_salud_remota() -> int:
	if cliente_http == null:
		return ERR_UNCONFIGURED
	cliente_http.url_base = _input_url.text.strip_edges().trim_suffix("/")
	_lbl_log.text = "Probando conexión con %s/salud ..." % cliente_http.url_base
	_lbl_log.add_theme_color_override("font_color", COLOR_RESALTADO)
	return cliente_http.consultar_salud()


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
	if bool(resp.get("_es_salud", false)):
		if bool(resp.get("ok", false)):
			var cors_txt: String = " · CORS Web OK" if bool(resp.get("cors", false)) else ""
			_lbl_log.text = "Conexión OK (%s · v%s · %d cuentas%s)." % [cliente_http.url_base, str(resp.get("version", "")), int(resp.get("cuentas", 0)), cors_txt]
			_lbl_log.add_theme_color_override("font_color", Color("7dffb8"))
		else:
			_lbl_log.text = "Sin respuesta en %s/salud (%s)." % [cliente_http.url_base, str(resp.get("codigo", "SIN_CONEXION"))]
			_lbl_log.add_theme_color_override("font_color", Color("ff9e9e"))
		return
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
	for per in ["24h", "7d", "28d"]:
		var bp := _boton(per, 52.0)
		bp.size_flags_horizontal = 0
		bp.pressed.connect(func() -> void:
			_periodo_grafico = per
			refrescar()
		)
		h.add_child(bp)
	_grafico_bolsa = GraficoBolsa.new()
	_grafico_bolsa.custom_minimum_size = Vector2(0.0, 96.0)
	_grafico_bolsa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_grafico_bolsa)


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
	var b3 := _boton("Embarque 16 peras ($R 288 · tar. $R 16)", 230.0)
	b3.pressed.connect(func() -> void:
		var r1 := _enviar("tok_vuelta", "reservar_embarque", {"meta_cajones": 16, "precio_u": 18, "tarifa_embarque": 16})
		if bool(r1.get("ok", false)):
			_emb_demo_id = str(r1["embarque_id"])
			var r2 := _enviar("tok_vuelta", "cargar_embarque", {"embarque_id": _emb_demo_id, "cantidad": 16})
			_informar(r2, "Embarque zarpó con 16 cajones de pera (llegada 6 h → +$R 288 bruto vs $R 240 local).")
		else:
			_informar(r1, "")
	)
	h.add_child(b3)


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


func _tab_remate(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Remate"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)
	_lbl_remate = _etiqueta()
	box.add_child(_lbl_remate)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	box.add_child(h)
	var b1 := _boton("Publicar cabra ($R 40)", 160.0)
	b1.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "publicar_remate", {"animal_id": "cabra_jarilla_%d" % (_req_seq + 1), "especie": "Cabra criolla", "base": 40, "flete": 4})
		if bool(r.get("ok", false)):
			_remate_demo_id = str(r["remate_id"])
		_informar(r, "Remate abierto en Puesto La Jarilla (base $R 40 · 24 h · flete $R 4).")
	)
	var b2 := _boton("El Sauzal oferta $R 45", 160.0)
	b2.pressed.connect(func() -> void:
		var r := _enviar("tok_sauzal", "ofertar_remate", {"remate_id": _remate_demo_id, "monto": 45})
		_informar(r, "El Sauzal ofertó $R 45 (+$R 4 flete reservados).")
	)
	var b3 := _boton("La Espiga oferta $R 52", 160.0)
	b3.pressed.connect(func() -> void:
		var r := _enviar("tok_espiga", "ofertar_remate", {"remate_id": _remate_demo_id, "monto": 52})
		_informar(r, "La Espiga ofertó $R 52 (reserva anterior liberada).")
	)
	var b4 := _boton("Cerrar y liquidar", 140.0)
	b4.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "cerrar_remate", {"remate_id": _remate_demo_id})
		var res_r: Dictionary = r.get("resultado", {})
		_informar(r, "Remate cerrado: ganador %s pagó $R %d · vendedor recibió $R %d." % [str(res_r.get("ganador", "-")), int(res_r.get("pago_ganador", 0)), int(res_r.get("neto_vendedor", 0))])
	)
	for b in [b1, b2, b3, b4]:
		h.add_child(b)


func _tab_sede_contratistas(tabs: TabContainer) -> void:
	var box := VBoxContainer.new()
	box.name = "Sede y Fletes"
	box.add_theme_constant_override("separation", 6)
	tabs.add_child(box)
	_lbl_sede = _etiqueta()
	box.add_child(_lbl_sede)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)
	var b_sede := _boton("Abrir Sede La Unión", 160.0)
	b_sede.pressed.connect(func() -> void:
		var c := _enviar("tok_vuelta", "crear_cooperativa", {"nombre": "La Unión de los Sauces", "meta": 10, "producto": "harina", "precio": 101, "tarifa_flete": 12, "caja": 30})
		if bool(c.get("ok", false)):
			_sede_coop_id = str(c["coop_id"])
			_enviar("tok_sauzal", "unirse_cooperativa", {"coop_id": _sede_coop_id})
			_enviar("tok_espiga", "unirse_cooperativa", {"coop_id": _sede_coop_id})
			_enviar("tok_vuelta", "asignar_rol_cooperativa", {"coop_id": _sede_coop_id, "objetivo": "el_sauzal", "rol": "tesoreria"})
		_informar(c, "Sede La Unión lista (La Vuelta: Presidencia · El Sauzal: Tesorería).")
	)
	var b_prop := _boton("Proponer gasto $R 12", 160.0)
	b_prop.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "proponer_gasto_cooperativa", {"coop_id": _sede_coop_id, "concepto": "Flete El Hornero", "monto": 12, "proveedor": "la_espiga"})
		if bool(r.get("ok", false)):
			_prop_gasto_id = str(r["propuesta_id"])
		_informar(r, "Gasto propuesto ($R 12 a La Espiga). Requiere 2ª firma de Tesorería.")
	)
	var b_aprob := _boton("Aprobar (Tesorería)", 160.0)
	b_aprob.pressed.connect(func() -> void:
		var r := _enviar("tok_sauzal", "aprobar_gasto_cooperativa", {"coop_id": _sede_coop_id, "propuesta_id": _prop_gasto_id})
		_informar(r, "Doble aprobación OK: $R 12 pagados desde caja común.")
	)
	var b_bal := _boton("Obra balanza (2T+$R 5)", 160.0)
	b_bal.pressed.connect(func() -> void:
		var r := _enviar("tok_vuelta", "aportar_obra_cooperativa", {"coop_id": _sede_coop_id, "tablas": 2, "pesos": 5})
		_informar(r, "Aporte registrado en la reparación de la balanza del galpón.")
	)
	var b_of := _boton("Fletes El Hornero ($R 12)", 160.0)
	b_of.pressed.connect(func() -> void:
		var r := _enviar("tok_espiga", "ofrecer_contratista", {"ruta": "La Barda -> Los Álamos", "precio": 12})
		if bool(r.get("ok", false)):
			_serv_cont_id = str(r["servicio_id"])
		_informar(r, "Contratista Fletes El Hornero publicado ($R 12 · 8 cajones).")
	)
	var b_res := _boton("Reservar y entregar", 160.0)
	b_res.pressed.connect(func() -> void:
		var r1 := _enviar("tok_vuelta", "reservar_contratista", {"servicio_id": _serv_cont_id})
		if bool(r1.get("ok", false)):
			_enviar("tok_espiga", "iniciar_viaje_contratista", {"servicio_id": _serv_cont_id})
			var r2 := _enviar("tok_espiga", "entregar_contratista", {"servicio_id": _serv_cont_id})
			_informar(r2, "Flete El Hornero cumplido: $R 12 pagados sin comisión de Bolsa.")
		else:
			_informar(r1, "")
	)
	for b in [b_sede, b_prop, b_aprob, b_bal, b_of, b_res]:
		g.add_child(b)
	var h_pr := HBoxContainer.new()
	h_pr.add_theme_constant_override("separation", 6)
	box.add_child(h_pr)
	var b_pr := _boton("Prestar Surco 65 (calendario coop.)", 240.0)
	b_pr.pressed.connect(func() -> void:
		var rp := _enviar("tok_vuelta", "publicar_prestamo_maquinaria", {"maquina_id": "surco_65", "max_usos": 3, "usos_hasta_revision": 2})
		if bool(rp.get("ok", false)):
			_prest_demo_id = str(rp["prestamo_id"])
			var rr := _enviar("tok_sauzal", "reservar_prestamo_maquinaria", {"prestamo_id": _prest_demo_id})
			_informar(rr, "Préstamo reservado por El Sauzal (acortado a %d usos por revisión; propiedad intacta)." % int(rr.get("usos_autorizados", 2)))
		else:
			_informar(rp, "")
	)
	h_pr.add_child(b_pr)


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
	_lbl_fletes.text = "Fletes: %d  ·  Embarques peras: %d  ·  Puerto Sauzal: %d harinas, %d peras." % [
		servicio.fletes.size(),
		servicio.embarques.size(),
		servicio.stock_en_plaza("la_vuelta", "puerto_sauzal", "harina"),
		servicio.stock_en_plaza("la_vuelta", "puerto_sauzal", "pera"),
	]
	if _grafico_bolsa:
		_grafico_bolsa.periodo = _periodo_grafico
		_grafico_bolsa.serie = servicio.historial_bolsa.get(_periodo_grafico, [11, 12, 12])
		_grafico_bolsa.queue_redraw()
	_lbl_coop.text = "Cooperativas activas: %d  ·  Reparto por mayores restos (5/3/2 por $R 101 → 51/30/20)." % servicio.cooperativas.size()
	if _lbl_remate:
		if not _remate_demo_id.is_empty() and servicio.remates.has(_remate_demo_id):
			var rm: Dictionary = servicio.remates[_remate_demo_id]
			_lbl_remate.text = "Remate %s (%s)  ·  Base $R %d  ·  Postura: $R %d (%s)  ·  Estado: %s" % [
				_remate_demo_id,
				str(rm["especie"]),
				int(rm["base"]),
				int(rm["oferta_actual"]),
				str(rm["postor_actual"]) if not str(rm["postor_actual"]).is_empty() else "sin ofertas",
				"CERRADO" if bool(rm["cerrado"]) else "ABIERTO (+2m anti-sniping)",
			]
		else:
			_lbl_remate.text = "Remate de hacienda · Puesto La Jarilla (GDD §27): publicá una cabra, pujá con flete $R 4 y liquidá con comisión 5%."
	if _lbl_sede:
		var caja_txt: String = "$R %d" % int(servicio.cooperativas[_sede_coop_id]["caja"]) if (not _sede_coop_id.is_empty() and servicio.cooperativas.has(_sede_coop_id)) else "sin abrir"
		_lbl_sede.text = "Sede La Unión (Caja común: %s · doble aprobación)  ·  Contratistas publicados: %d (Fletes El Hornero)." % [caja_txt, servicio.contratistas.size()]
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
