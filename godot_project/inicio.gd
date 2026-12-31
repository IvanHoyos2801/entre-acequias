extends Node2D

var modelo = preload("res://chacra.gd").new()
var estado: Label = Label.new()
var ayuda: Label = Label.new()
var encabezado_izq: Label = Label.new()
var encabezado_der: Label = Label.new()
var lbl_hud_pesos: Label = Label.new()
var lbl_hud_agua: Label = Label.new()
var lbl_hud_galpon: Label = Label.new()
var btn_luz_hud: Button = null
var ico_estacion_hud: TextureRect = null
var retrato_hud: TextureRect = null
var capa_postproceso: CanvasLayer = null
var capa_atmosfera: ColorRect = null
var scrim_modales: ColorRect = null
var _iconos_hud: Dictionary = {}
var ficha_seleccion: Label = Label.new()
var prevision_label: Label = Label.new()
var barra_parcela: ProgressBar = ProgressBar.new()
var etiqueta_zoom: Label = Label.new()
var selector_receta: OptionButton = OptionButton.new()
var selector_venta: OptionButton = OptionButton.new()
var botones: Dictionary = {}
var reloj: int = 0
var error: bool = false
var seleccion_actual: String = "ninguna"
var celda_decoracion_activa: Vector2i = Grilla.CELDA_INVALIDA
var parcela_activa_idx: int = 0
var aviso_guardado: String = ""

# Estado de modo construcción (EA-012) y movimiento libre (v2.1.0)
var construyendo: bool = false
var construccion_es_movimiento: bool = false
var construccion_id: String = "gallinero"
var construccion_celda: Vector2i = Vector2i(10, 4)
var construccion_rotacion: int = 0
var ultima_receta_siembra: String = "trigo"
var panel_construccion: PanelContainer
var etiqueta_construccion: Label
var btn_confirmar_const: Button

# Estado de franja lateral de escritorio (EA-015)
var en_modo_franja: bool = false
var franja: FranjaEscritorio
var panel_taller: PanelTaller
var panel_conectado: PanelConectado
var panel_mapa: PanelMapaRegional
var panel_eventos: PanelEventos
var panel_ayuda: PanelAyudaDiario
var panel_planificador: PanelPlanificador
var panel_dialogo: PanelDialogo
var panel_postal: PanelPostal
var en_modo_postal: bool = false
var _franja_previa_postal: String = "mediodia"
var _personaje_retrato_actual: String = "luz"
var panel_cartel: PanelContainer
var input_cartel: LineEdit
var input_granjero: LineEdit
var selector_camisa: OptionButton
var selector_sombrero: OptionButton
var menu_inicio: MenuInicio
var audio_valle: AudioValle
var registro_hito6: RegistroHito6 = RegistroHito6.new()
var diario_actividad: Array[String] = []
var guia_oculta: bool = false
var panel_guia: PanelContainer
var lbl_guia: Label
var panel_toast: PanelContainer
var lbl_toast: Label
var toast_restante: float = 0.0
var capa_transicion: ColorRect = null
var banner_estacion: PanelContainer = null
var lbl_banner_estacion: Label = null
var lbl_banner_sub: Label = null
var banner_estacion_restante: float = 0.0
var _transicion_activa_dur: float = 0.0
var panel_bienvenida: PanelContainer
var lbl_bienvenida: Label
var _resumen_regreso_pendiente: String = ""
var _logros_previos: Dictionary = {}
var contenedor_hud_principal: Control
var escala_ui_actual: float = 1.0
var movimiento_reducido_actual: bool = false
var volumen_audio_actual: int = 70
var volumen_musica_actual: int = 100
var volumen_ambiente_actual: int = 100
var volumen_sfx_actual: int = 100
var audio_silenciado: bool = false
var _volumen_previo_mute: int = 70
var camara_guardada_pos: Vector2 = CamaraChacra.POSICION_INICIAL
var camara_guardada_zoom: int = 1
var _camara_menu_base_pos: Vector2 = CamaraChacra.POSICION_INICIAL
var _estilo_btn_normal: StyleBoxFlat = null
var _estilo_btn_cta_oro: StyleBoxFlat = null
var _estilo_btn_cta_acento: StyleBoxFlat = null
var _ultimo_clic_parcela_idx: int = -1
var _ultimo_clic_parcela_ms: int = 0
var _tiempo_menu_paneo: float = 0.0

@onready var mundo: Terreno = $Mundo
@onready var interfaz: CanvasLayer = $Interfaz

const ARCHIVO: String = Guardado.RUTA_ACTUAL
const ARCHIVO_V1: String = Guardado.RUTA_V1

const RECETAS_UI: Array[String] = ["trigo", "arveja", "girasol", "anco", "anco_largo"]
const PRODUCTOS_VENTA_UI: Array[String] = ["trigo", "arveja", "girasol", "anco", "harina", "aceite", "huevo", "pan", "dulce_anco", "galleta_valle", "vino_malbec", "yerba_mate"]

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")


func _ready() -> void:
	audio_valle = AudioValle.new()
	audio_valle.name = "AudioValle"
	add_child(audio_valle)
	_construir_interfaz()
	if mundo:
		mundo.parcela_elegida.connect(_al_elegir_parcela)
		mundo.celda_pulsada.connect(_al_pulsar_celda)
		mundo.seleccion_limpiada.connect(_al_limpiar_seleccion)
		mundo.construccion_celda_cambiada.connect(mover_preview_construccion)
		mundo.construccion_rotar_solicitada.connect(rotar_preview_construccion)
		mundo.cartel_pulsado.connect(func() -> void: alternar_panel_cartel(true))
		mundo.fauna_pulsada.connect(_al_avistar_fauna)
		mundo.mascota_pulsada.connect(_al_acariciar_pampa)
		mundo.visitante_pulsado.connect(func() -> void: mostrar_siguiente_visita_vecindario())
		mundo.seguir_protagonista_solicitado.connect(func() -> void: mostrar_toast("Siguiendo a %s (mové la cámara para soltar)" % str(modelo.d.get("perfil_granjero", {}).get("nombre", "Granjero"))))
		if mundo.camara:
			mundo.camara.zoom_cambiado.connect(_al_cambiar_zoom)
			_al_cambiar_zoom(mundo.camara.zoom_entero)

	var resultado_carga: Dictionary = Guardado.cargar(modelo.agua_max, ARCHIVO, ARCHIVO_V1)
	if not resultado_carga.ok:
		error = true
		estado.text = resultado_carga.mensaje
		ayuda.text = "Revisá tu archivo de guardado en la carpeta de usuario antes de continuar."
		for b in botones.values():
			b.disabled = true
		set_process(false)
		return
	if resultado_carga.existe:
		var estado_antes_carga: Dictionary = resultado_carga.datos.duplicate(true)
		var ultimo_guardado: int = int(estado_antes_carga.get("ultimo", 0))
		modelo.d = resultado_carga.datos
		modelo.sincronizar_espejos()
		aviso_guardado = resultado_carga.mensaje
		var ahora_ini: int = int(Time.get_unix_time_from_system())
		var delta_aus: int = maxi(0, ahora_ini - ultimo_guardado) if ultimo_guardado > 0 else 0
		if delta_aus >= 60:
			modelo.avanzar(ahora_ini)
			_resumen_regreso_pendiente = resumen_regreso_offline(estado_antes_carga, modelo.d, delta_aus)
	var aj: Dictionary = AjustesUsuario.cargar()
	IdiomaValle.inicializar(str(aj.get("idioma", "es")))
	ControlesValle.registrar_acciones(aj.get("remapeos", {}))
	volumen_musica_actual = int(aj.get("volumen_musica_pct", 100))
	volumen_ambiente_actual = int(aj.get("volumen_ambiente_pct", 100))
	volumen_sfx_actual = int(aj.get("volumen_sfx_pct", 100))
	if audio_valle:
		audio_valle.aplicar_volumenes_canales(volumen_musica_actual, volumen_ambiente_actual, volumen_sfx_actual)
	if menu_inicio:
		menu_inicio.sincronizar_ajustes(
			float(aj["escala_ui"]),
			bool(aj["movimiento_reducido"]),
			int(aj["volumen_pct"]),
			str(aj.get("idioma", "es")),
			volumen_musica_actual,
			volumen_ambiente_actual,
			volumen_sfx_actual
		)
	aplicar_ajustes(float(aj["escala_ui"]), bool(aj["movimiento_reducido"]), int(aj["volumen_pct"]), false)
	cambiar_idioma(str(aj.get("idioma", "es")), false)
	_logros_previos = SistemaLogros.evaluar(modelo.d)["cumplidos"].duplicate(true)
	actualizar()
	if OS.get_environment("EA_PRUEBA") != "1":
		mostrar_menu_inicio()


func _construir_interfaz() -> void:
	var hud := Control.new()
	hud.name = "Hud"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interfaz.add_child(hud)
	contenedor_hud_principal = hud

	# v5.0.0: Capa Post-Process 2.5D en CanvasLayer (layer = 5, debajo de Interfaz layer = 10)
	# para aplicar Emissive Bloom + Volumetric Light + Color Grading filmico solo al mundo sin alterar el HUD.
	capa_postproceso = CanvasLayer.new()
	capa_postproceso.name = "CapaPostProceso"
	capa_postproceso.layer = 5
	add_child(capa_postproceso)

	capa_atmosfera = ColorRect.new()
	capa_atmosfera.name = "CapaAtmosfera"
	capa_atmosfera.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_atmosfera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_atmosfera.color = Color(1.0, 1.0, 1.0, 1.0)
	if ResourceLoader.exists("res://assets/shaders/luz_valle.gdshader"):
		var mat_atm := ShaderMaterial.new()
		mat_atm.shader = load("res://assets/shaders/luz_valle.gdshader")
		capa_atmosfera.material = mat_atm
	capa_postproceso.add_child(capa_atmosfera)

	# Barra superior
	var barra_sup := PanelContainer.new()
	barra_sup.name = "BarraSuperior"
	barra_sup.anchor_left = 0.0
	barra_sup.anchor_top = 0.0
	barra_sup.anchor_right = 1.0
	barra_sup.anchor_bottom = 0.0
	barra_sup.offset_left = 14.0
	barra_sup.offset_top = 10.0
	barra_sup.offset_right = -14.0
	barra_sup.offset_bottom = 56.0
	barra_sup.mouse_filter = Control.MOUSE_FILTER_STOP
	barra_sup.add_theme_stylebox_override("panel", _crear_estilo_panel(COLOR_CARBON, COLOR_RESALTADO, 8))
	hud.add_child(barra_sup)

	var hbox_sup := HBoxContainer.new()
	hbox_sup.add_theme_constant_override("separation", 10)
	hbox_sup.mouse_filter = Control.MOUSE_FILTER_PASS
	barra_sup.add_child(hbox_sup)

	ico_estacion_hud = _crear_icono_rect("icon_spring", 22.0)
	if ico_estacion_hud == null:
		ico_estacion_hud = _crear_icono_rect("icon_blossom", 22.0)
	if ico_estacion_hud:
		hbox_sup.add_child(ico_estacion_hud)

	encabezado_izq.text = "LA VUELTA  ·  Primavera"
	encabezado_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encabezado_izq.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	encabezado_izq.add_theme_font_size_override("font_size", 18)
	encabezado_izq.add_theme_color_override("font_color", COLOR_RESALTADO)
	hbox_sup.add_child(encabezado_izq)

	# Botón rápido para ciclar franja horaria (Mañana / Mediodía / Atardecer / Noche · tecla L)
	btn_luz_hud = _crear_boton("BtnLuzDia", "☀ Mediodía", 104.0, 26.0)
	btn_luz_hud.size_flags_horizontal = 0
	btn_luz_hud.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_luz_hud.tooltip_text = "Cambiar luz del día (L): Mañana · Mediodía · Atardecer · Noche"
	btn_luz_hud.pressed.connect(ciclar_luz_dia)
	hbox_sup.add_child(btn_luz_hud)
	botones["luz_dia"] = btn_luz_hud

	# Píldoras visuales con íconos pixel art (Nivel 2/5) + encabezado_der sincronizado para compatibilidad
	var box_recursos := HBoxContainer.new()
	box_recursos.name = "RecursosHud"
	box_recursos.add_theme_constant_override("separation", 8)
	hbox_sup.add_child(box_recursos)

	box_recursos.add_child(_crear_pildora_recurso("icon_coin", lbl_hud_pesos, COLOR_RESALTADO))
	box_recursos.add_child(_crear_pildora_recurso("icon_water", lbl_hud_agua, Color("8be6ff")))
	box_recursos.add_child(_crear_pildora_recurso("icon_crate", lbl_hud_galpon, COLOR_CREMA))

	encabezado_der.visible = false
	hbox_sup.add_child(encabezado_der)

	# Controles superiores izquierdos: Construir gallinero / Postura y Taller/Mejoras
	var panel_obra := PanelContainer.new()
	panel_obra.name = "ControlesObra"
	panel_obra.anchor_left = 0.0
	panel_obra.anchor_top = 0.0
	panel_obra.anchor_right = 0.0
	panel_obra.anchor_bottom = 0.0
	panel_obra.offset_left = 14.0
	panel_obra.offset_top = 64.0
	panel_obra.offset_right = 846.0
	panel_obra.offset_bottom = 106.0
	panel_obra.clip_contents = true
	panel_obra.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_obra.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.90), COLOR_RESALTADO, 8))
	hud.add_child(panel_obra)

	var hbox_obra := HBoxContainer.new()
	hbox_obra.add_theme_constant_override("separation", 4)
	panel_obra.add_child(hbox_obra)

	var btn_menu := _crear_boton("Btn_menu", "Menú", 52.0, 28.0)
	btn_menu.size_flags_horizontal = 0
	btn_menu.pressed.connect(mostrar_menu_inicio)
	hbox_obra.add_child(btn_menu)
	botones["menu"] = btn_menu

	var btn_gallinero := _crear_boton("Btn_gallinero", "Construir gallinero ($R 70)", 170.0, 28.0)
	btn_gallinero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_gallinero.icon = _cargar_icono_hud("icon_hammer")
	btn_gallinero.clip_text = true
	btn_gallinero.pressed.connect(_pulsar_boton_gallinero)
	hbox_obra.add_child(btn_gallinero)
	botones["gallinero"] = btn_gallinero

	var btn_plan := _crear_boton("Btn_planificador", "Plan", 62.0, 28.0)
	btn_plan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_plan.icon = _cargar_icono_hud("icon_clock")
	btn_plan.tooltip_text = "¿Cuándo volvés? Planificador de ausencia (P)"
	btn_plan.pressed.connect(func() -> void: alternar_panel_planificador(not panel_planificador.visible))
	hbox_obra.add_child(btn_plan)
	botones["planificador"] = btn_plan

	var btn_taller := _crear_boton("Btn_taller", "Taller", 68.0, 28.0)
	btn_taller.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_taller.icon = _cargar_icono_hud("icon_wrench")
	btn_taller.tooltip_text = "Taller: Horno, Equipo, Agro, Pedidos 6h y Perfil (T)"
	btn_taller.pressed.connect(func() -> void: alternar_panel_taller(not panel_taller.visible))
	hbox_obra.add_child(btn_taller)
	botones["taller"] = btn_taller

	var btn_mapa := _crear_boton("Btn_mapa", "Mapa", 64.0, 28.0)
	btn_mapa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_mapa.icon = _cargar_icono_hud("icon_map")
	btn_mapa.tooltip_text = "Mapa de las 6 Regiones de Argentina (M)"
	btn_mapa.pressed.connect(func() -> void: alternar_panel_mapa(not panel_mapa.visible))
	hbox_obra.add_child(btn_mapa)
	botones["mapa"] = btn_mapa

	var btn_eventos := _crear_boton("Btn_eventos", "Eventos", 64.0, 28.0)
	btn_eventos.tooltip_text = "Eventos del Valle, Clima y Estación"
	btn_eventos.pressed.connect(func() -> void: alternar_panel_eventos(not panel_eventos.visible))
	hbox_obra.add_child(btn_eventos)
	botones["eventos"] = btn_eventos

	var btn_d2 := _crear_boton("Btn_conectado", "Bolsa", 68.0, 28.0)
	btn_d2.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_d2.icon = _cargar_icono_hud("icon_market")
	btn_d2.tooltip_text = "Bolsa D2, Remates y Cooperativa (B)"
	btn_d2.pressed.connect(func() -> void: alternar_panel_conectado(not panel_conectado.visible))
	hbox_obra.add_child(btn_d2)
	botones["conectado"] = btn_d2

	var btn_cartel := _crear_boton("Btn_cartel", "Cartel", 54.0, 28.0)
	btn_cartel.tooltip_text = "Pintar y renombrar el cartel de entrada de la chacra"
	btn_cartel.pressed.connect(func() -> void: alternar_panel_cartel(not panel_cartel.visible))
	hbox_obra.add_child(btn_cartel)
	botones["cartel"] = btn_cartel

	# Controles superiores derechos: Cámara y Franja lateral
	var panel_cam := PanelContainer.new()
	panel_cam.name = "ControlesCamara"
	panel_cam.anchor_left = 1.0
	panel_cam.anchor_top = 0.0
	panel_cam.anchor_right = 1.0
	panel_cam.anchor_bottom = 0.0
	panel_cam.offset_left = -418.0
	panel_cam.offset_top = 64.0
	panel_cam.offset_right = -14.0
	panel_cam.offset_bottom = 106.0
	panel_cam.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_cam.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.90), COLOR_RESALTADO, 8))
	hud.add_child(panel_cam)

	var hbox_cam := HBoxContainer.new()
	hbox_cam.add_theme_constant_override("separation", 4)
	panel_cam.add_child(hbox_cam)

	var btn_franja := Button.new()
	btn_franja.name = "BtnFranjaLateral"
	btn_franja.text = "Franja"
	btn_franja.tooltip_text = "Cambiar a Franja lateral de escritorio (F)"
	btn_franja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_franja.custom_minimum_size = Vector2(68.0, 26.0)
	btn_franja.pressed.connect(func() -> void: alternar_franja_escritorio(not en_modo_franja))
	hbox_cam.add_child(btn_franja)
	botones["franja"] = btn_franja

	var btn_gir_izq := Button.new()
	btn_gir_izq.name = "BtnGirarIzq"
	btn_gir_izq.text = "↶"
	btn_gir_izq.tooltip_text = "Girar vista 90° izquierda (Q)"
	btn_gir_izq.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_gir_izq.custom_minimum_size = Vector2(26.0, 26.0)
	btn_gir_izq.pressed.connect(func() -> void: girar_camara_paso(-1))
	hbox_cam.add_child(btn_gir_izq)

	var btn_gir_der := Button.new()
	btn_gir_der.name = "BtnGirarDer"
	btn_gir_der.text = "↷"
	btn_gir_der.tooltip_text = "Girar vista 90° derecha (G)"
	btn_gir_der.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_gir_der.custom_minimum_size = Vector2(26.0, 26.0)
	btn_gir_der.pressed.connect(func() -> void: girar_camara_paso(1))
	hbox_cam.add_child(btn_gir_der)

	var btn_menos := Button.new()
	btn_menos.name = "BtnZoomMenos"
	btn_menos.text = "−"
	btn_menos.tooltip_text = "Alejar zoom de cámara (−)"
	btn_menos.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_menos.custom_minimum_size = Vector2(26.0, 26.0)
	btn_menos.pressed.connect(func() -> void:
		if mundo and mundo.camara:
			mundo.camara.alejar_en_centro()
	)
	hbox_cam.add_child(btn_menos)

	etiqueta_zoom.text = "1×"
	etiqueta_zoom.custom_minimum_size = Vector2(26.0, 26.0)
	etiqueta_zoom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_zoom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta_zoom.add_theme_font_size_override("font_size", 14)
	etiqueta_zoom.add_theme_color_override("font_color", COLOR_CREMA)
	hbox_cam.add_child(etiqueta_zoom)

	var btn_mas := Button.new()
	btn_mas.name = "BtnZoomMas"
	btn_mas.text = "+"
	btn_mas.tooltip_text = "Acercar zoom de cámara (+)"
	btn_mas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_mas.custom_minimum_size = Vector2(26.0, 26.0)
	btn_mas.pressed.connect(func() -> void:
		if mundo and mundo.camara:
			mundo.camara.acercar_en_centro()
	)
	hbox_cam.add_child(btn_mas)

	var btn_centrar := Button.new()
	btn_centrar.name = "BtnCentrar"
	btn_centrar.text = "Centrar"
	btn_centrar.tooltip_text = "Centrar cámara en la chacra"
	btn_centrar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_centrar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_centrar.pressed.connect(func() -> void:
		if mundo and mundo.camara:
			mundo.camara.centrar()
	)
	hbox_cam.add_child(btn_centrar)

	var btn_postal := Button.new()
	btn_postal.name = "BtnPostal"
	btn_postal.text = ""
	btn_postal.icon = _cargar_icono_hud("icon_camera")
	btn_postal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_postal.tooltip_text = "Modo Postal / Foto de la chacra (K)"
	btn_postal.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_postal.custom_minimum_size = Vector2(28.0, 26.0)
	btn_postal.pressed.connect(func() -> void: alternar_modo_postal(true))
	hbox_cam.add_child(btn_postal)
	botones["postal"] = btn_postal

	var btn_mute := Button.new()
	btn_mute.name = "BtnMute"
	btn_mute.text = "♪"
	btn_mute.tooltip_text = "Silenciar o activar música y efectos (N)"
	btn_mute.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_mute.custom_minimum_size = Vector2(26.0, 26.0)
	btn_mute.pressed.connect(alternar_silencio_rapido)
	hbox_cam.add_child(btn_mute)
	botones["mute"] = btn_mute

	var btn_ayuda := Button.new()
	btn_ayuda.name = "BtnAyuda"
	btn_ayuda.text = "?"
	btn_ayuda.tooltip_text = "Atajos de teclado, Logros y Diario (F1)"
	btn_ayuda.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_ayuda.custom_minimum_size = Vector2(26.0, 26.0)
	btn_ayuda.pressed.connect(func() -> void: alternar_panel_ayuda(not panel_ayuda.visible))
	hbox_cam.add_child(btn_ayuda)
	botones["ayuda"] = btn_ayuda

	# Barra contextual de modo construcción (referencia 01-construccion.png)
	panel_construccion = PanelContainer.new()
	panel_construccion.name = "BarraConstruccion"
	panel_construccion.anchor_left = 0.5
	panel_construccion.anchor_top = 1.0
	panel_construccion.anchor_right = 0.5
	panel_construccion.anchor_bottom = 1.0
	panel_construccion.offset_left = -360.0
	panel_construccion.offset_top = -236.0
	panel_construccion.offset_right = 360.0
	panel_construccion.offset_bottom = -190.0
	panel_construccion.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_construccion.visible = false
	panel_construccion.add_theme_stylebox_override("panel", _crear_estilo_panel(COLOR_CARBON, COLOR_RESALTADO, 10))
	hud.add_child(panel_construccion)

	var hbox_const := HBoxContainer.new()
	hbox_const.add_theme_constant_override("separation", 10)
	panel_construccion.add_child(hbox_const)

	etiqueta_construccion = Label.new()
	etiqueta_construccion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta_construccion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta_construccion.add_theme_font_size_override("font_size", 14)
	etiqueta_construccion.add_theme_color_override("font_color", COLOR_CREMA)
	hbox_const.add_child(etiqueta_construccion)

	var btn_rotar := _crear_boton("Btn_rotar_const", "Girar (R)", 84.0, 32.0)
	btn_rotar.size_flags_horizontal = 0
	btn_rotar.pressed.connect(rotar_preview_construccion)
	hbox_const.add_child(btn_rotar)

	btn_confirmar_const = _crear_boton("Btn_confirmar_const", "Construir", 122.0, 30.0)
	btn_confirmar_const.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_confirmar_const.icon = _cargar_icono_hud("icon_hammer")
	btn_confirmar_const.add_theme_stylebox_override("normal", _crear_estilo_panel(COLOR_SELECCION, COLOR_RESALTADO, 7, 2))
	btn_confirmar_const.add_theme_stylebox_override("hover", _crear_estilo_panel(Color("008275"), Color("ffd470"), 7, 2))
	btn_confirmar_const.size_flags_horizontal = 0
	btn_confirmar_const.pressed.connect(confirmar_construccion)
	hbox_const.add_child(btn_confirmar_const)

	var btn_canc_const := _crear_boton("Btn_cancelar_const", "Cancelar", 92.0, 32.0)
	btn_canc_const.size_flags_horizontal = 0
	btn_canc_const.pressed.connect(cancelar_construccion)
	hbox_const.add_child(btn_canc_const)

	# Panel inferior principal compacto (v2.8.0 · 176 px para máxima visibilidad de la chacra)
	var panel_inf := PanelContainer.new()
	panel_inf.name = "PanelInferior"
	panel_inf.anchor_left = 0.0
	panel_inf.anchor_top = 1.0
	panel_inf.anchor_right = 1.0
	panel_inf.anchor_bottom = 1.0
	panel_inf.offset_left = 14.0
	panel_inf.offset_top = -184.0
	panel_inf.offset_right = -14.0
	panel_inf.offset_bottom = -8.0
	panel_inf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_inf.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_inf.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.95), COLOR_RESALTADO, 10))
	hud.add_child(panel_inf)

	var hbox_inf := HBoxContainer.new()
	hbox_inf.add_theme_constant_override("separation", 14)
	hbox_inf.mouse_filter = Control.MOUSE_FILTER_PASS
	panel_inf.add_child(hbox_inf)

	# Nivel 4/5 + v3.1.0: Retrato pixel art contextual + botón rápido Charlar
	var col_retrato := VBoxContainer.new()
	col_retrato.name = "ColRetratoHud"
	col_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col_retrato.add_theme_constant_override("separation", 4)
	var marco_ret := PanelContainer.new()
	marco_ret.name = "MarcoRetratoHud"
	marco_ret.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st_ret := _crear_estilo_panel(Color("1a1b1f"), COLOR_RESALTADO, 8, 2)
	st_ret.content_margin_left = 4.0
	st_ret.content_margin_right = 4.0
	st_ret.content_margin_top = 4.0
	st_ret.content_margin_bottom = 4.0
	marco_ret.add_theme_stylebox_override("panel", st_ret)
	retrato_hud = _crear_icono_rect("portrait_granjero", 56.0)
	if retrato_hud:
		marco_ret.add_child(retrato_hud)
		col_retrato.add_child(marco_ret)
		var btn_charlar_hud := _crear_boton("Btn_charlar_hud", "Charlar", 66.0, 22.0)
		btn_charlar_hud.add_theme_font_size_override("font_size", 11)
		btn_charlar_hud.tooltip_text = "Conversar con el equipo de la chacra"
		btn_charlar_hud.pressed.connect(func() -> void:
			if SistemaRelatos.contar_visitas_pendientes(modelo.d) > 0:
				mostrar_siguiente_visita_vecindario()
			else:
				mostrar_charla_personaje(_personaje_retrato_actual)
		)
		col_retrato.add_child(btn_charlar_hud)
		botones["charlar_hud"] = btn_charlar_hud
		hbox_inf.add_child(col_retrato)

	var col_info := VBoxContainer.new()
	col_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_info.size_flags_stretch_ratio = 1.25
	col_info.add_theme_constant_override("separation", 4)
	hbox_inf.add_child(col_info)

	ficha_seleccion.text = "Elegí Parcela 1 (4,5) o Parcela 2 (7,5) en el terreno."
	ficha_seleccion.add_theme_font_size_override("font_size", 15)
	ficha_seleccion.add_theme_color_override("font_color", COLOR_RESALTADO)
	ficha_seleccion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_info.add_child(ficha_seleccion)

	var fila_cultivo := HBoxContainer.new()
	fila_cultivo.add_theme_constant_override("separation", 8)
	col_info.add_child(fila_cultivo)

	selector_receta.name = "SelectorReceta"
	selector_receta.custom_minimum_size = Vector2(204.0, 26.0)
	selector_receta.add_theme_font_size_override("font_size", 12)
	for rec_id in RECETAS_UI:
		var rec: Dictionary = modelo.catalogo.obtener("recipes", rec_id)
		var txt_dur: String = _formato_duracion_corta(int(rec["seconds"]))
		selector_receta.add_item("%s (%s · %d agua)" % [str(rec["name"]), txt_dur, int(rec["water"])])
	selector_receta.item_selected.connect(func(_i: int) -> void: actualizar())
	fila_cultivo.add_child(selector_receta)

	var btn_compra := _crear_boton("Btn_comprar_semilla", "Comprar semilla", 132.0, 26.0)
	btn_compra.pressed.connect(_pulsar_comprar_semilla)
	fila_cultivo.add_child(btn_compra)
	botones["comprar_semilla"] = btn_compra

	var btn_repetir := _crear_boton("Btn_repetir_orden", "Repetir", 72.0, 26.0)
	btn_repetir.size_flags_horizontal = 0
	btn_repetir.tooltip_text = "Repetir última siembra en la parcela activa"
	btn_repetir.pressed.connect(func() -> void: repetir_ultima_orden())
	fila_cultivo.add_child(btn_repetir)
	botones["repetir"] = btn_repetir

	var btn_mover := _crear_boton("Btn_mover_edificio", "Mover", 64.0, 26.0)
	btn_mover.size_flags_horizontal = 0
	btn_mover.visible = false
	btn_mover.tooltip_text = "Reubicar sin costo este edificio libre"
	btn_mover.pressed.connect(func() -> void: iniciar_modo_movimiento(seleccion_actual))
	fila_cultivo.add_child(btn_mover)
	botones["mover"] = btn_mover

	var btn_retirar_dec := _crear_boton("Btn_retirar_decor", "Retirar", 96.0, 26.0)
	btn_retirar_dec.size_flags_horizontal = 0
	btn_retirar_dec.visible = false
	btn_retirar_dec.tooltip_text = "Retirar decoración con reembolso íntegro (100%)"
	btn_retirar_dec.pressed.connect(_pulsar_retirar_decoracion)
	fila_cultivo.add_child(btn_retirar_dec)
	botones["retirar_decor"] = btn_retirar_dec

	prevision_label.add_theme_font_size_override("font_size", 12)
	prevision_label.add_theme_color_override("font_color", Color("d7e8c5"))
	prevision_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_info.add_child(prevision_label)

	barra_parcela.min_value = 0.0
	barra_parcela.max_value = 100.0
	barra_parcela.value = 0.0
	barra_parcela.show_percentage = true
	barra_parcela.custom_minimum_size = Vector2(0.0, 15.0)
	barra_parcela.add_theme_stylebox_override("background", _crear_estilo_panel(Color("16171a"), Color("5a4e3a"), 4))
	barra_parcela.add_theme_stylebox_override("fill", _crear_estilo_panel(COLOR_SELECCION, COLOR_RESALTADO, 4))
	barra_parcela.add_theme_color_override("font_color", COLOR_CREMA)
	barra_parcela.visible = false
	col_info.add_child(barra_parcela)

	estado.add_theme_font_size_override("font_size", 12)
	estado.add_theme_color_override("font_color", COLOR_CREMA)
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_info.add_child(estado)

	ayuda.add_theme_font_size_override("font_size", 11)
	ayuda.add_theme_color_override("font_color", Color("f9c678"))
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_info.add_child(ayuda)

	var col_acciones := VBoxContainer.new()
	col_acciones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_acciones.size_flags_stretch_ratio = 1.05
	col_acciones.add_theme_constant_override("separation", 4)
	hbox_inf.add_child(col_acciones)

	var grilla_botones := GridContainer.new()
	grilla_botones.name = "BotonesAcciones"
	grilla_botones.columns = 2
	grilla_botones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grilla_botones.add_theme_constant_override("h_separation", 8)
	grilla_botones.add_theme_constant_override("v_separation", 4)
	col_acciones.add_child(grilla_botones)

	var btn_sembrar := _crear_boton("Btn_sembrar", "Sembrar trigo", 200.0, 31.0)
	btn_sembrar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn_sembrar.icon = _cargar_icono_hud("icon_seed")
	btn_sembrar.add_theme_stylebox_override("normal", _crear_estilo_panel(COLOR_SELECCION, COLOR_RESALTADO, 7, 2))
	btn_sembrar.add_theme_stylebox_override("hover", _crear_estilo_panel(Color("008275"), Color("ffd470"), 7, 2))
	btn_sembrar.pressed.connect(_pulsar_siembra_ui)
	grilla_botones.add_child(btn_sembrar)
	botones["sembrar"] = btn_sembrar

	var btn_moler := _crear_boton("Btn_moler", "Moler 4 trigos → 2 harinas", 200.0, 31.0)
	btn_moler.pressed.connect(pulsar.bind("moler"))
	grilla_botones.add_child(btn_moler)
	botones["moler"] = btn_moler

	var btn_aceite := _crear_boton("Btn_moler_aceite", "Moler 4 girasoles → 1 aceite", 200.0, 31.0)
	btn_aceite.pressed.connect(pulsar.bind("moler_aceite"))
	grilla_botones.add_child(btn_aceite)
	botones["moler_aceite"] = btn_aceite

	var btn_entregar := _crear_boton("Btn_entregar", "Entregar 2 harinas +$R 24", 200.0, 31.0)
	btn_entregar.pressed.connect(_pulsar_entregar_club)
	grilla_botones.add_child(btn_entregar)
	botones["entregar"] = btn_entregar

	var btn_luz := _crear_boton("Btn_luz", "Delegar en Luz −$R 3", 200.0, 31.0)
	btn_luz.pressed.connect(_pulsar_delegar_luz_ui)
	grilla_botones.add_child(btn_luz)
	botones["luz"] = btn_luz

	var btn_cancelar := _crear_boton("Btn_cancelar", "Cancelar encargo", 200.0, 31.0)
	btn_cancelar.pressed.connect(pulsar.bind("cancelar"))
	grilla_botones.add_child(btn_cancelar)
	botones["cancelar"] = btn_cancelar

	var fila_almacen := HBoxContainer.new()
	fila_almacen.add_theme_constant_override("separation", 6)
	col_acciones.add_child(fila_almacen)

	selector_venta.name = "SelectorVenta"
	selector_venta.custom_minimum_size = Vector2(150.0, 29.0)
	selector_venta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector_venta.add_theme_font_size_override("font_size", 12)
	for prod_id in PRODUCTOS_VENTA_UI:
		var prod: Dictionary = modelo.catalogo.obtener("products", prod_id)
		var nom_prod_v: String = str(SistemaRelatos.NOMBRES_PRODUCTOS_ARTESANALES.get(prod_id, prod.get("name", prod_id)))
		var prec_prod_v: int = modelo.precio_venta_producto(prod_id)
		selector_venta.add_item("%s ($R %d)" % [nom_prod_v, prec_prod_v])
	selector_venta.item_selected.connect(func(_i: int) -> void: actualizar())
	fila_almacen.add_child(selector_venta)

	var btn_vender_uno := _crear_boton("Btn_vender_uno", "Vender 1", 96.0, 29.0)
	btn_vender_uno.pressed.connect(_pulsar_vender_uno)
	fila_almacen.add_child(btn_vender_uno)
	botones["vender_uno"] = btn_vender_uno

	var btn_vender := _crear_boton("Btn_vender", "Vender todo", 160.0, 29.0)
	btn_vender.pressed.connect(pulsar.bind("vender"))
	fila_almacen.add_child(btn_vender)
	botones["vender"] = btn_vender

	# Velo oscuro translúcido (scrim) detrás de paneles modales (v2.8.0 · clic fuera cierra el modal)
	scrim_modales = ColorRect.new()
	scrim_modales.name = "ScrimModales"
	scrim_modales.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim_modales.color = Color(0.04, 0.05, 0.07, 0.56)
	scrim_modales.visible = false
	scrim_modales.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim_modales.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_cerrar_otros_modales(null)
			_actualizar_visibilidad_guia()
	)
	hud.add_child(scrim_modales)

	# Panel modal de Taller, Mejoras, Cría, Maquinaria, Investigación y Automatización (EA-017..021)
	panel_taller = PanelTaller.new()
	panel_taller.name = "PanelTaller"
	panel_taller.anchor_left = 0.5
	panel_taller.anchor_top = 0.5
	panel_taller.anchor_right = 0.5
	panel_taller.anchor_bottom = 0.5
	panel_taller.offset_left = -430.0
	panel_taller.offset_top = -208.0
	panel_taller.offset_right = 430.0
	panel_taller.offset_bottom = 156.0
	panel_taller.visible = false
	panel_taller.comando_ejecutado.connect(func() -> void:
		error = not guardar()
		actualizar()
	)
	panel_taller.construir_horno_solicitado.connect(func() -> void:
		alternar_panel_taller(false)
		iniciar_modo_construccion("horno", _primera_celda_construible("horno", Vector2i(10, 7)))
	)
	panel_taller.construir_dulceria_solicitado.connect(func() -> void:
		alternar_panel_taller(false)
		iniciar_modo_construccion("dulceria", _primera_celda_construible("dulceria", Vector2i(2, 8)))
	)
	panel_taller.construir_bodega_solicitado.connect(func() -> void:
		alternar_panel_taller(false)
		iniciar_modo_construccion("bodega", _primera_celda_construible("bodega", Vector2i(10, 4)))
	)
	panel_taller.construir_decoracion_solicitado.connect(func(decor_id: String) -> void:
		alternar_panel_taller(false)
		iniciar_modo_construccion(decor_id, _primera_celda_construible(decor_id, Vector2i(3, 6)))
	)
	panel_taller.charlar_con_solicitado.connect(func(pid: String) -> void:
		alternar_panel_taller(false)
		mostrar_charla_personaje(pid)
	)
	panel_taller.visita_vecindario_solicitada.connect(func() -> void:
		alternar_panel_taller(false)
		mostrar_siguiente_visita_vecindario()
	)
	panel_taller.cerrar_solicitado.connect(func() -> void: alternar_panel_taller(false))
	hud.add_child(panel_taller)

	# Panel modal de Economía Conectada D2 (EA-022..026) con saldo separado del local
	panel_conectado = PanelConectado.new()
	panel_conectado.name = "PanelConectado"
	panel_conectado.anchor_left = 0.5
	panel_conectado.anchor_top = 0.5
	panel_conectado.anchor_right = 0.5
	panel_conectado.anchor_bottom = 0.5
	panel_conectado.offset_left = -445.0
	panel_conectado.offset_top = -208.0
	panel_conectado.offset_right = 445.0
	panel_conectado.offset_bottom = 156.0
	panel_conectado.visible = false
	panel_conectado.cerrar_solicitado.connect(func() -> void: alternar_panel_conectado(false))
	hud.add_child(panel_conectado)

	# Panel modal de Mapa Regional (6 regiones de Argentina, estaciones y Tambo La Espiga)
	panel_mapa = PanelMapaRegional.new()
	panel_mapa.name = "PanelMapaRegional"
	panel_mapa.anchor_left = 0.5
	panel_mapa.anchor_top = 0.5
	panel_mapa.anchor_right = 0.5
	panel_mapa.anchor_bottom = 0.5
	panel_mapa.offset_left = -435.0
	panel_mapa.offset_top = -208.0
	panel_mapa.offset_right = 435.0
	panel_mapa.offset_bottom = 156.0
	panel_mapa.visible = false
	panel_mapa.comando_ejecutado.connect(func() -> void:
		error = not guardar()
		actualizar()
	)
	panel_mapa.estacion_cambiada.connect(func(est: String) -> void:
		if mundo:
			mundo.configurar_estacion(est)
		mostrar_banner_estacion(est)
		mostrar_relato("estacion_" + est)
	)
	panel_mapa.cerrar_solicitado.connect(func() -> void: alternar_panel_mapa(false))
	hud.add_child(panel_mapa)

	# Panel modal de Eventos del Valle (Fiesta de la Acequia, Copa Nacional y Clima)
	panel_eventos = PanelEventos.new()
	panel_eventos.name = "PanelEventos"
	panel_eventos.anchor_left = 0.5
	panel_eventos.anchor_top = 0.5
	panel_eventos.anchor_right = 0.5
	panel_eventos.anchor_bottom = 0.5
	panel_eventos.offset_left = -430.0
	panel_eventos.offset_top = -208.0
	panel_eventos.offset_right = 430.0
	panel_eventos.offset_bottom = 156.0
	panel_eventos.visible = false
	panel_eventos.comando_ejecutado.connect(func() -> void:
		error = not guardar()
		actualizar()
	)
	panel_eventos.clima_cambiado.connect(func(cl: String) -> void:
		if mundo:
			mundo.configurar_clima(cl)
		if cl == "lluvia" and audio_valle:
			audio_valle.reproducir_sfx("lluvia")
		mostrar_toast("Clima: %s" % str(SistemaEventos.NOMBRES_CLIMA.get(cl, cl)))
	)
	panel_eventos.luz_ciclar_solicitada.connect(ciclar_luz_dia)
	panel_eventos.ciclo_estacional_cambiado.connect(func(modo_ce: String) -> void:
		var msg_ce: String = "Estaciones en modo manual" if modo_ce == "manual" else ("Ciclo automático: cada 3 cosechas" if modo_ce == "cosechas" else "Ciclo automático: cada 7 días")
		mostrar_toast(msg_ce)
		registrar_diario(msg_ce + ".")
	)
	panel_eventos.mision_cobrada.connect(func(res_m: Dictionary) -> void:
		if audio_valle:
			audio_valle.reproducir_sfx("logro")
		if mundo:
			mundo.lanzar_particulas(Vector2i(5, 1), "moneda")
			mundo.lanzar_texto_flotante(Vector2i(5, 1), "+$R %d" % int(res_m.get("premio", 0)), COLOR_RESALTADO)
		mostrar_toast("★ Misión: %s (+$R %d)" % [str(res_m.get("titulo", "")), int(res_m.get("premio", 0))], 4.0)
		registrar_diario("Misión de estación cobrada: %s (+$R %d)." % [str(res_m.get("titulo", "")), int(res_m.get("premio", 0))])
	)
	panel_eventos.cerrar_solicitado.connect(func() -> void: alternar_panel_eventos(false))
	hud.add_child(panel_eventos)

	# Panel modal de Atajos de Teclado y Diario de la Chacra (v1.2.0 / v1.9.0)
	panel_ayuda = PanelAyudaDiario.new()
	panel_ayuda.name = "PanelAyudaDiario"
	panel_ayuda.anchor_left = 0.5
	panel_ayuda.anchor_top = 0.5
	panel_ayuda.anchor_right = 0.5
	panel_ayuda.anchor_bottom = 0.5
	panel_ayuda.offset_left = -430.0
	panel_ayuda.offset_top = -208.0
	panel_ayuda.offset_right = 430.0
	panel_ayuda.offset_bottom = 156.0
	panel_ayuda.visible = false
	panel_ayuda.cerrar_solicitado.connect(func() -> void: alternar_panel_ayuda(false))
	panel_ayuda.exportar_hito6_solicitado.connect(func() -> void:
		var ok_h6: bool = registro_hito6.exportar_informe()
		registrar_diario("Informe local Hito 6 guardado en user://hito6_sesion.json." if ok_h6 else "No se pudo exportar el informe Hito 6.")
	)
	hud.add_child(panel_ayuda)

	# Panel modal "¿Cuándo volvés?" (Planificador GDD §4 · v1.9.0)
	panel_planificador = PanelPlanificador.new()
	panel_planificador.name = "PanelPlanificador"
	panel_planificador.anchor_left = 0.5
	panel_planificador.anchor_top = 0.5
	panel_planificador.anchor_right = 0.5
	panel_planificador.anchor_bottom = 0.5
	panel_planificador.offset_left = -410.0
	panel_planificador.offset_top = -206.0
	panel_planificador.offset_right = 410.0
	panel_planificador.offset_bottom = 124.0
	panel_planificador.visible = false
	panel_planificador.cerrar_solicitado.connect(func() -> void: alternar_panel_planificador(false))
	panel_planificador.confirmar_siembra_solicitada.connect(_al_confirmar_desde_planificador)
	hud.add_child(panel_planificador)

	# Panel compacto para pintar el cartel y personalizar al granjero (GDD §7 y §18 · v2.1.0)
	panel_cartel = PanelContainer.new()
	panel_cartel.name = "PanelCartelChacra"
	panel_cartel.anchor_left = 0.5
	panel_cartel.anchor_top = 0.5
	panel_cartel.anchor_right = 0.5
	panel_cartel.anchor_bottom = 0.5
	panel_cartel.offset_left = -260.0
	panel_cartel.offset_top = -150.0
	panel_cartel.offset_right = 260.0
	panel_cartel.offset_bottom = 110.0
	panel_cartel.visible = false
	panel_cartel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_cartel.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))
	hud.add_child(panel_cartel)

	var vb_cartel := VBoxContainer.new()
	vb_cartel.add_theme_constant_override("separation", 8)
	panel_cartel.add_child(vb_cartel)

	var tit_cartel := Label.new()
	tit_cartel.text = "CARTEL DE LA CHACRA Y PERSONALIZACIÓN DEL GRANJERO"
	tit_cartel.add_theme_font_size_override("font_size", 14)
	tit_cartel.add_theme_color_override("font_color", COLOR_RESALTADO)
	vb_cartel.add_child(tit_cartel)

	var nota_cartel := Label.new()
	nota_cartel.text = "Pintá el cartel de entrada y personalizá nombre, ropa y sombrero del protagonista:"
	nota_cartel.add_theme_font_size_override("font_size", 12)
	nota_cartel.add_theme_color_override("font_color", COLOR_CREMA)
	nota_cartel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_cartel.add_child(nota_cartel)

	input_cartel = LineEdit.new()
	input_cartel.name = "InputNombreChacra"
	input_cartel.placeholder_text = "Chacra La Vuelta"
	input_cartel.max_length = SistemaFauna.MAX_LARGO_NOMBRE_CHACRA
	input_cartel.text_submitted.connect(func(_t: String) -> void: confirmar_nombre_cartel())
	vb_cartel.add_child(input_cartel)

	input_granjero = LineEdit.new()
	input_granjero.name = "InputNombreGranjero"
	input_granjero.placeholder_text = "Nombre del granjero (ej: Mateo)"
	input_granjero.max_length = 20
	vb_cartel.add_child(input_granjero)

	var fila_ropa := HBoxContainer.new()
	fila_ropa.add_theme_constant_override("separation", 8)
	vb_cartel.add_child(fila_ropa)

	selector_camisa = OptionButton.new()
	selector_camisa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cam in SistemaPedidos.CAMISAS_VALIDAS:
		selector_camisa.add_item("Camisa: " + cam.capitalize())
	fila_ropa.add_child(selector_camisa)

	selector_sombrero = OptionButton.new()
	selector_sombrero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for som in SistemaPedidos.SOMBREROS_VALIDOS:
		selector_sombrero.add_item("Sombrero: " + som.capitalize())
	fila_ropa.add_child(selector_sombrero)

	var fila_cartel := HBoxContainer.new()
	fila_cartel.add_theme_constant_override("separation", 8)
	vb_cartel.add_child(fila_cartel)

	var btn_pintar := _crear_boton("BtnPintarCartel", "Guardar cartel y aspecto", 180.0, 30.0)
	btn_pintar.pressed.connect(confirmar_nombre_cartel)
	fila_cartel.add_child(btn_pintar)

	var btn_canc_cartel := _crear_boton("BtnCancelarCartel", "Cancelar", 100.0, 30.0)
	btn_canc_cartel.size_flags_horizontal = 0
	btn_canc_cartel.pressed.connect(func() -> void: alternar_panel_cartel(false))
	fila_cartel.add_child(btn_canc_cartel)

	# Franja lateral de escritorio (720 x 120 píxeles lógicos) en la misma capa de interfaz
	var escena_franja: PackedScene = load("res://scenes/ui/franja_escritorio.tscn")
	franja = escena_franja.instantiate()
	franja.name = "FranjaEscritorio"
	franja.anchor_left = 0.5
	franja.anchor_top = 1.0
	franja.anchor_right = 0.5
	franja.anchor_bottom = 1.0
	franja.offset_left = -360.0
	franja.offset_top = -132.0
	franja.offset_right = 360.0
	franja.offset_bottom = -12.0
	franja.visible = false
	franja.abrir_solicitado.connect(_al_abrir_desde_franja)
	franja.parcela_seguida_cambiada.connect(func(_idx: int) -> void: _sincronizar_franja())
	interfaz.add_child(franja)

	# Menú de inicio ilustrado interactivo (portada con botones reales y ajustes)
	var escena_menu: PackedScene = load("res://scenes/ui/menu_inicio.tscn")
	menu_inicio = escena_menu.instantiate()
	menu_inicio.name = "MenuInicio"
	menu_inicio.visible = false
	menu_inicio.continuar_pulsado.connect(ocultar_menu_inicio)
	menu_inicio.nueva_partida_pulsado.connect(_iniciar_nueva_partida_desde_menu)
	menu_inicio.restaurar_respaldo_pulsado.connect(_restaurar_respaldo_desde_menu)
	menu_inicio.ajustes_cambiados.connect(aplicar_ajustes)
	menu_inicio.volumenes_canales_cambiados.connect(aplicar_volumenes_canales)
	menu_inicio.controles_cambiados.connect(_al_cambiar_controles)
	menu_inicio.idioma_cambiado.connect(func(idm: String) -> void: cambiar_idioma(idm, true))
	interfaz.add_child(menu_inicio)

	# Modo Postal / Foto de la Chacra (v4.1.0 · Bloque P2)
	panel_postal = PanelPostal.new()
	panel_postal.name = "PanelPostal"
	panel_postal.visible = false
	panel_postal.luz_cambiada_solicitada.connect(func() -> void:
		ciclar_luz_dia()
		_sincronizar_panel_postal()
	)
	panel_postal.postal_guardada.connect(func(ruta_p: String) -> void:
		modelo.registrar_postal_tomada()
		error = not guardar()
		if audio_valle:
			audio_valle.reproducir_sfx("exito")
		mostrar_toast("★ Postal guardada: %s" % ruta_p.get_file(), 4.0)
		registrar_diario("Postal de la chacra guardada (%s)." % ruta_p.get_file())
	)
	panel_postal.cerrar_solicitado.connect(func() -> void: alternar_modo_postal(false))
	interfaz.add_child(panel_postal)

	# v4.8.0: Placa poética no bloqueante para cambios de estación + cortinilla de transición suave
	banner_estacion = PanelContainer.new()
	banner_estacion.name = "BannerEstacionValle"
	banner_estacion.visible = false
	banner_estacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_estacion.anchor_left = 0.5
	banner_estacion.anchor_top = 0.0
	banner_estacion.anchor_right = 0.5
	banner_estacion.anchor_bottom = 0.0
	banner_estacion.offset_left = -220.0
	banner_estacion.offset_top = 114.0
	banner_estacion.offset_right = 220.0
	banner_estacion.offset_bottom = 172.0
	banner_estacion.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(0.11, 0.12, 0.15, 0.90), COLOR_RESALTADO, 12, 2))
	interfaz.add_child(banner_estacion)

	var vb_ban := VBoxContainer.new()
	vb_ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_ban.add_theme_constant_override("separation", 2)
	banner_estacion.add_child(vb_ban)

	lbl_banner_estacion = Label.new()
	lbl_banner_estacion.name = "LblBannerEstacion"
	lbl_banner_estacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_banner_estacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_banner_estacion.add_theme_font_size_override("font_size", 17)
	lbl_banner_estacion.add_theme_color_override("font_color", COLOR_RESALTADO)
	vb_ban.add_child(lbl_banner_estacion)

	lbl_banner_sub = Label.new()
	lbl_banner_sub.name = "LblBannerSubtitulo"
	lbl_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_banner_sub.add_theme_font_size_override("font_size", 12)
	lbl_banner_sub.add_theme_color_override("font_color", COLOR_CREMA)
	vb_ban.add_child(lbl_banner_sub)

	capa_transicion = ColorRect.new()
	capa_transicion.name = "CapaTransicionValle"
	capa_transicion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_transicion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_transicion.color = Color(0.08, 0.09, 0.11, 0.0)
	capa_transicion.visible = false
	interfaz.add_child(capa_transicion)

	# Píldora discreta de Guía interactiva ("Primeros Pasos en La Vuelta" · v1.4.0)
	panel_guia = PanelContainer.new()
	panel_guia.name = "PanelGuiaPasos"
	panel_guia.anchor_left = 0.0
	panel_guia.anchor_top = 0.0
	panel_guia.anchor_right = 0.0
	panel_guia.anchor_bottom = 0.0
	panel_guia.offset_left = 14.0
	panel_guia.offset_top = 112.0
	panel_guia.offset_right = 638.0
	panel_guia.offset_bottom = 144.0
	panel_guia.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_guia.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(0.0, 0.34, 0.30, 0.92), COLOR_RESALTADO, 8))
	hud.add_child(panel_guia)

	var hb_guia := HBoxContainer.new()
	hb_guia.add_theme_constant_override("separation", 6)
	panel_guia.add_child(hb_guia)

	lbl_guia = Label.new()
	lbl_guia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_guia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_guia.add_theme_font_size_override("font_size", 13)
	lbl_guia.add_theme_color_override("font_color", COLOR_CREMA)
	hb_guia.add_child(lbl_guia)

	var btn_cerrar_guia := Button.new()
	btn_cerrar_guia.name = "BtnOcultarGuia"
	btn_cerrar_guia.text = "✕"
	btn_cerrar_guia.tooltip_text = "Ocultar guía de primeros pasos"
	btn_cerrar_guia.custom_minimum_size = Vector2(24.0, 22.0)
	btn_cerrar_guia.pressed.connect(func() -> void:
		guia_oculta = true
		actualizar()
	)
	hb_guia.add_child(btn_cerrar_guia)

	# Notificación flotante Toast no intrusiva (v2.8.0 · franja y=112..144 arriba de todos los modales y lejos de BarraConstruccion)
	panel_toast = PanelContainer.new()
	panel_toast.name = "PanelToastValle"
	panel_toast.anchor_left = 1.0
	panel_toast.anchor_top = 0.0
	panel_toast.anchor_right = 1.0
	panel_toast.anchor_bottom = 0.0
	panel_toast.offset_left = -420.0
	panel_toast.offset_top = 112.0
	panel_toast.offset_right = -14.0
	panel_toast.offset_bottom = 144.0
	panel_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_toast.visible = false
	panel_toast.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.94), COLOR_RESALTADO, 8))
	hud.add_child(panel_toast)

	lbl_toast = Label.new()
	lbl_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_toast.add_theme_font_size_override("font_size", 13)
	lbl_toast.add_theme_color_override("font_color", COLOR_RESALTADO)
	panel_toast.add_child(lbl_toast)

	# Caja de diálogo ilustrado con retratos del valle (v3.1.0 / v3.2.0 con opciones)
	panel_dialogo = PanelDialogo.new()
	panel_dialogo.dialogo_cerrado.connect(_al_cerrar_dialogo)
	panel_dialogo.opcion_elegida.connect(_al_elegir_opcion_dialogo)
	hud.add_child(panel_dialogo)

	# Cartel de bienvenida tras ausencia offline (>= 60 s · v1.7.0)
	panel_bienvenida = PanelContainer.new()
	panel_bienvenida.name = "PanelBienvenidaOffline"
	panel_bienvenida.anchor_left = 0.5
	panel_bienvenida.anchor_top = 0.5
	panel_bienvenida.anchor_right = 0.5
	panel_bienvenida.anchor_bottom = 0.5
	panel_bienvenida.offset_left = -280.0
	panel_bienvenida.offset_top = -125.0
	panel_bienvenida.offset_right = 280.0
	panel_bienvenida.offset_bottom = 85.0
	panel_bienvenida.visible = false
	panel_bienvenida.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_bienvenida.add_theme_stylebox_override("panel", _crear_estilo_panel(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.97), COLOR_RESALTADO, 10))
	hud.add_child(panel_bienvenida)

	var vb_reg := VBoxContainer.new()
	vb_reg.add_theme_constant_override("separation", 10)
	panel_bienvenida.add_child(vb_reg)

	var tit_reg := Label.new()
	tit_reg.text = "¡BIENVENIDO DE VUELTA A LA VUELTA!"
	tit_reg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit_reg.add_theme_font_size_override("font_size", 16)
	tit_reg.add_theme_color_override("font_color", COLOR_RESALTADO)
	vb_reg.add_child(tit_reg)

	lbl_bienvenida = Label.new()
	lbl_bienvenida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_bienvenida.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_bienvenida.add_theme_font_size_override("font_size", 13)
	lbl_bienvenida.add_theme_color_override("font_color", COLOR_CREMA)
	vb_reg.add_child(lbl_bienvenida)

	var btn_seg_reg := _crear_boton("BtnSeguirRegreso", "Seguir en la chacra", 180.0, 34.0)
	btn_seg_reg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_seg_reg.pressed.connect(func() -> void: panel_bienvenida.visible = false)
	vb_reg.add_child(btn_seg_reg)


func _cargar_icono_hud(nombre: String) -> Texture2D:
	if _iconos_hud.has(nombre):
		return _iconos_hud[nombre]
	var ruta_hd: String = "res://assets/sprites_hd/%s_hd.png" % nombre
	if ResourceLoader.exists(ruta_hd):
		var tex_hd: Texture2D = load(ruta_hd)
		_iconos_hud[nombre] = tex_hd
		return tex_hd
	var ruta: String = "res://assets/sprites/%s.png" % nombre
	if ResourceLoader.exists(ruta):
		var tex: Texture2D = load(ruta)
		_iconos_hud[nombre] = tex
		return tex
	return null


func _crear_icono_rect(nombre: String, tam: float = 20.0) -> TextureRect:
	var tex := _cargar_icono_hud(nombre)
	if tex == null:
		return null
	var tr := TextureRect.new()
	tr.name = "Ico_" + nombre
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if nombre.begins_with("portrait_") else CanvasItem.TEXTURE_FILTER_NEAREST
	tr.custom_minimum_size = Vector2(tam, tam)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr


func _crear_pildora_recurso(icono_nombre: String, lbl: Label, color_texto: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Pildora_" + icono_nombre
	var st := _crear_estilo_panel(Color("1a1b1f"), Color("6e5d40"), 6)
	st.shadow_size = 0
	st.content_margin_left = 8.0
	st.content_margin_right = 9.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	var ico := _crear_icono_rect(icono_nombre, 18.0)
	if ico:
		hb.add_child(ico)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", color_texto)
	hb.add_child(lbl)
	return p


func _crear_boton(nombre: String, texto: String, ancho_min: float, alto_min: float) -> Button:
	var b := Button.new()
	b.name = nombre
	b.text = texto
	b.custom_minimum_size = Vector2(ancho_min, alto_min)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("7a7b80"))

	var estilo_normal := _crear_estilo_panel(Color("2d2e33"), Color("8f7a56"), 7)
	estilo_normal.border_width_bottom = 2
	var estilo_hover := _crear_estilo_panel(COLOR_SELECCION, Color("ffd970"), 7, 2)
	var estilo_pressed := _crear_estilo_panel(Color("004d45"), COLOR_RESALTADO, 7, 2)
	estilo_pressed.shadow_size = 1
	estilo_pressed.shadow_offset = Vector2(0.0, 0.0)
	var estilo_focus := _crear_estilo_panel(COLOR_SELECCION, COLOR_RESALTADO, 7, 2)
	var estilo_disabled := _crear_estilo_panel(Color("1c1d20"), Color("3e4047"), 7)

	b.add_theme_stylebox_override("normal", estilo_normal)
	b.add_theme_stylebox_override("hover", estilo_hover)
	b.add_theme_stylebox_override("pressed", estilo_pressed)
	b.add_theme_stylebox_override("focus", estilo_focus)
	b.add_theme_stylebox_override("disabled", estilo_disabled)
	return b


func _crear_estilo_panel(fondo: Color, borde: Color, radio: int, grosor_borde: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = grosor_borde
	s.border_width_top = grosor_borde
	s.border_width_right = grosor_borde
	s.border_width_bottom = grosor_borde
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_left = radio
	s.corner_radius_bottom_right = radio
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0.0, 2.0)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s


func _primera_celda_construible(edificio_id: String, preferida: Vector2i) -> Vector2i:
	if bool(modelo.validar_construccion(edificio_id, preferida.x, preferida.y, 0, false).get("ok", false)):
		return preferida
	for y_c in range(3, 10):
		for x_c in range(1, 12):
			if bool(modelo.validar_construccion(edificio_id, x_c, y_c, 0, false).get("ok", false)):
				return Vector2i(x_c, y_c)
	return preferida


func mostrar_relato(relato_id: String, forzar: bool = false) -> bool:
	if panel_dialogo == null:
		return false
	if not forzar and OS.get_environment("EA_PRUEBA") == "1":
		return false
	if not forzar and modelo.relato_ya_visto(relato_id):
		return false
	var relato: Dictionary = SistemaRelatos.obtener_relato(relato_id)
	if relato.is_empty():
		return false
	if panel_bienvenida:
		panel_bienvenida.visible = false
	panel_dialogo.movimiento_reducido = movimiento_reducido_actual
	panel_dialogo.mostrar_relato(relato)
	if audio_valle:
		audio_valle.establecer_ducking_dialogo(true)
		audio_valle.reproducir_sfx("dialogo")
	return true


func mostrar_charla_personaje(personaje_id: String) -> bool:
	if panel_dialogo == null:
		return false
	var charla: Dictionary = SistemaRelatos.charla_contextual(personaje_id, modelo.d)
	if charla.is_empty():
		return false
	if panel_bienvenida:
		panel_bienvenida.visible = false
	panel_dialogo.movimiento_reducido = movimiento_reducido_actual
	panel_dialogo.mostrar_relato(charla)
	if audio_valle:
		audio_valle.establecer_ducking_dialogo(true)
		audio_valle.reproducir_sfx("dialogo")
	return true


func mostrar_siguiente_visita_vecindario() -> bool:
	if panel_dialogo == null:
		return false
	var visita: Dictionary = SistemaRelatos.siguiente_visita_pendiente(modelo.d)
	if visita.is_empty():
		mostrar_toast("Ya compartiste todas las visitas del vecindario (5/5).")
		return false
	if panel_bienvenida:
		panel_bienvenida.visible = false
	panel_dialogo.movimiento_reducido = movimiento_reducido_actual
	panel_dialogo.mostrar_relato(visita)
	if audio_valle:
		audio_valle.establecer_ducking_dialogo(true)
		audio_valle.reproducir_sfx("dialogo")
	return true


func _al_elegir_opcion_dialogo(relato_id: String, opcion_id: String) -> void:
	if audio_valle:
		audio_valle.establecer_ducking_dialogo(false)
	var res: Dictionary = modelo.resolver_visita_vecindario(relato_id, opcion_id, int(Time.get_unix_time_from_system()))
	if bool(res.get("ok", false)):
		if audio_valle:
			audio_valle.reproducir_sfx("logro")
		if mundo:
			mundo.lanzar_particulas(Vector2i(5, 1), "moneda")
			mundo.lanzar_texto_flotante(Vector2i(5, 1), str(res.get("resumen", "")), Color("7dffb8"))
		mostrar_toast("★ %s · %s" % [str(res.get("titulo", "Visita")), str(res.get("resumen", ""))], 4.2)
		registrar_diario("Visita del vecindario: %s (%s)." % [str(res.get("titulo", "")), str(res.get("resumen", ""))])
		error = not guardar()
		actualizar()
	else:
		mostrar_toast(str(res.get("motivo", "No se pudo recibir el regalo.")), 4.0)
	_actualizar_visibilidad_guia()


func _al_cerrar_dialogo(relato_id: String) -> void:
	if audio_valle:
		audio_valle.establecer_ducking_dialogo(false)
	if not relato_id.is_empty() and not relato_id.begins_with("charla_") and not relato_id.begins_with("visita_"):
		modelo.marcar_relato_visto(relato_id)
		error = not guardar()
	_actualizar_visibilidad_guia()


# --- Modo construcción (EA-012) ---

func iniciar_modo_construccion(edificio_id: String = "gallinero", celda: Vector2i = Vector2i(10, 4)) -> void:
	construyendo = true
	construccion_es_movimiento = false
	construccion_id = edificio_id
	construccion_celda = celda
	construccion_rotacion = 0
	panel_construccion.visible = true
	_refrescar_preview_construccion()


func iniciar_modo_movimiento(edificio_id: String) -> bool:
	if not modelo.tiene_edificio(edificio_id):
		return false
	if edificio_id == "gallinero" and bool(modelo.d["gallinero_orden"]["activo"]):
		mostrar_toast("Esperá a que termine la postura antes de mover el gallinero.")
		return false
	if edificio_id == "horno" and bool(modelo.d["horno_orden"]["activo"]):
		mostrar_toast("Esperá a que termine el horneado antes de mover el horno.")
		return false
	if edificio_id == "dulceria" and bool(modelo.d["relatos"]["dulceria_orden"]["activo"]):
		mostrar_toast("Esperá a que termine el lote en la Dulcería antes de moverla.")
		return false
	if edificio_id == "bodega" and bool(modelo.d["relatos"]["bodega_orden"]["activo"]):
		mostrar_toast("Esperá a que termine el lote en la Bodega Regional antes de moverla.")
		return false
	var c_ini := Vector2i(10, 4)
	for ed in modelo.d["edificios_extra"]:
		if str(ed["id"]) == edificio_id:
			c_ini = Vector2i(int(ed["x"]), int(ed["y"]))
			break
	construyendo = true
	construccion_es_movimiento = true
	construccion_id = edificio_id
	construccion_celda = c_ini
	construccion_rotacion = 0
	panel_construccion.visible = true
	_refrescar_preview_construccion()
	return true


func mover_preview_construccion(celda: Vector2i) -> void:
	if not construyendo:
		return
	construccion_celda = celda
	_refrescar_preview_construccion()


func rotar_preview_construccion() -> void:
	if not construyendo:
		return
	construccion_rotacion = (construccion_rotacion + 1) % 4
	_refrescar_preview_construccion()


func confirmar_construccion() -> bool:
	if not construyendo:
		return false
	var ok: bool
	var t_now: int = int(Time.get_unix_time_from_system())
	if construccion_es_movimiento:
		ok = modelo.mover_edificio(construccion_id, construccion_celda.x, construccion_celda.y, construccion_rotacion, t_now)
	else:
		ok = modelo.construir_edificio(construccion_id, construccion_celda.x, construccion_celda.y, construccion_rotacion, t_now)
	if ok:
		if not construccion_es_movimiento and construccion_id == "gallinero":
			registro_hito6.marcar("gallinero")
		var ed_recien_construido: String = "" if construccion_es_movimiento else construccion_id
		if audio_valle:
			audio_valle.reproducir_sfx("construir")
		if mundo:
			mundo.lanzar_particulas(construccion_celda, "construir")
			mundo.animar_rebote_celda(construccion_celda)
			mundo.acercar_protagonista_a(construccion_celda)
			if mundo.camara:
				mundo.camara.sacudir(2.6, 0.14)
			if mundo.protagonista:
				mundo.protagonista.iniciar_accion(0.65)
		if construccion_es_movimiento:
			mostrar_toast("Edificio reubicado sin costo en (%d,%d)" % [construccion_celda.x, construccion_celda.y])
		error = not guardar()
		cancelar_construccion()
		actualizar()
		if mundo:
			mundo.asegurar_protagonista_fuera_de_obstaculo()
		if ed_recien_construido == "horno":
			mostrar_relato("ramiro_horno")
		elif ed_recien_construido == "dulceria":
			mostrar_relato("dulceria_estreno")
		elif ed_recien_construido == "bodega":
			mostrar_relato("bodega_estreno")
	else:
		_refrescar_preview_construccion()
	return ok


func cancelar_construccion() -> void:
	construyendo = false
	construccion_es_movimiento = false
	if panel_construccion:
		panel_construccion.visible = false
	if mundo:
		mundo.configurar_preview_construccion(false)


func _refrescar_preview_construccion() -> void:
	if not construyendo:
		return
	var val: Dictionary = modelo.validar_construccion(construccion_id, construccion_celda.x, construccion_celda.y, construccion_rotacion, construccion_es_movimiento)
	var nombre_ed: String = (
		"Dulcería del Valle" if construccion_id == "dulceria"
		else ("Bodega y Secadero Regional" if construccion_id == "bodega"
		else (str(SistemaRelatos.DECORACIONES_CATALOGO[construccion_id]["nombre"]) if SistemaRelatos.es_decoracion(construccion_id)
		else str(modelo.catalogo.obtener("buildings", construccion_id).get("name", construccion_id))))
	)
	var pref: String = "Mover " if construccion_es_movimiento else ""
	btn_confirmar_const.text = "Mover" if construccion_es_movimiento else "Construir"
	if bool(val["ok"]):
		etiqueta_construccion.text = "%s%s (%d,%d)  |  $R %d  |  Te quedan $R %d" % [
			pref,
			nombre_ed,
			construccion_celda.x,
			construccion_celda.y,
			int(val["costo"]),
			int(val["saldo_restante"]),
		]
	else:
		etiqueta_construccion.text = "%s%s (%d,%d)  |  $R %d  |  %s" % [
			pref,
			nombre_ed,
			construccion_celda.x,
			construccion_celda.y,
			int(val["costo"]),
			str(val["motivo"]),
		]
	btn_confirmar_const.disabled = not bool(val["ok"])
	if mundo:
		mundo.configurar_preview_construccion(true, val)


func _pulsar_boton_gallinero() -> void:
	if not modelo.tiene_edificio("gallinero"):
		if construyendo:
			cancelar_construccion()
		else:
			iniciar_modo_construccion("gallinero", Vector2i(10, 4))
	else:
		pulsar("postura")


# --- Franja lateral de escritorio (EA-015) ---

func _hud_visibilidad_para_menu(menu_activo: bool) -> void:
	if contenedor_hud_principal == null:
		return
	for hijo in contenedor_hud_principal.get_children():
		if hijo == capa_atmosfera:
			continue
		if hijo is Control:
			if menu_activo:
				hijo.set_meta("_vis_prev_menu", hijo.visible)
				hijo.visible = false
			elif hijo.has_meta("_vis_prev_menu"):
				hijo.visible = bool(hijo.get_meta("_vis_prev_menu"))
				hijo.remove_meta("_vis_prev_menu")


func _enfocar_primer_control(nodo: Node) -> bool:
	if nodo == null:
		return false
	for hijo in nodo.get_children():
		if hijo is BaseButton and (hijo as BaseButton).visible and not (hijo as BaseButton).disabled and (hijo as BaseButton).focus_mode != Control.FOCUS_NONE:
			(hijo as BaseButton).grab_focus()
			return true
		if _enfocar_primer_control(hijo):
			return true
	return false


func _animar_panel_modal(panel: Control, mostrar: bool) -> void:
	if panel == null:
		return
	var estaba_oculto: bool = not panel.visible
	panel.visible = mostrar
	if not mostrar:
		panel.modulate.a = 1.0
		return
	if estaba_oculto and panel != panel_toast and audio_valle:
		audio_valle.reproducir_sfx("pagina")
	if panel != panel_toast and panel != panel_cartel:
		_enfocar_primer_control(panel)
	if movimiento_reducido_actual or not is_inside_tree():
		panel.modulate.a = 1.0
		return
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)


func mostrar_menu_inicio() -> void:
	if not menu_inicio:
		return
	cancelar_construccion()
	alternar_panel_taller(false)
	alternar_panel_conectado(false)
	alternar_panel_mapa(false)
	alternar_panel_eventos(false)
	alternar_panel_ayuda(false)
	alternar_panel_planificador(false)
	alternar_panel_cartel(false)
	if panel_dialogo:
		panel_dialogo.visible = false
	if mundo and mundo.camara:
		_camara_menu_base_pos = mundo.camara.position
		_tiempo_menu_paneo = 0.0
	_hud_visibilidad_para_menu(true)
	var hay_partida: bool = FileAccess.file_exists(ARCHIVO) or FileAccess.file_exists(ARCHIVO_V1)
	var hay_bak: bool = FileAccess.file_exists(Guardado.RUTA_RESPALDO)
	menu_inicio.visible = true
	menu_inicio.configurar_estado(hay_partida, hay_bak)
	reproducir_transicion_suave(0.24)
	if audio_valle:
		audio_valle.cambiar_modo_menu(true)


func ocultar_menu_inicio() -> void:
	if menu_inicio:
		menu_inicio.visible = false
	if audio_valle:
		audio_valle.cambiar_modo_menu(false)
	_hud_visibilidad_para_menu(false)
	reproducir_transicion_suave(0.28)
	if mundo and mundo.camara:
		mundo.camara.position = _camara_menu_base_pos
	if OS.has_feature("web") and audio_valle:
		audio_valle.aplicar_volumen(volumen_audio_actual)
	if not _resumen_regreso_pendiente.is_empty() and OS.get_environment("EA_PRUEBA") != "1":
		mostrar_bienvenida_offline(_resumen_regreso_pendiente)
		_resumen_regreso_pendiente = ""
	elif OS.get_environment("EA_PRUEBA") != "1":
		mostrar_relato("bienvenida_valle")
	actualizar()


func mostrar_bienvenida_offline(texto: String) -> void:
	if panel_bienvenida == null or lbl_bienvenida == null or texto.is_empty():
		return
	lbl_bienvenida.text = texto
	panel_bienvenida.visible = true


static func resumen_regreso_offline(antes: Dictionary, despues: Dictionary, delta_seg: int) -> String:
	var horas: int = delta_seg / 3600
	var mins: int = (delta_seg % 3600) / 60
	var tiempo_txt: String = ("%d h %d min" % [horas, mins]) if horas > 0 else ("%d min" % maxi(1, mins))
	var cambios: Array[String] = []
	var d_agua: int = int(despues.get("agua", 0)) - int(antes.get("agua", 0))
	if d_agua > 0:
		cambios.append("+%d agua recargada" % d_agua)
	var d_pesos: int = int(despues.get("pesos", 0)) - int(antes.get("pesos", 0))
	if d_pesos > 0:
		cambios.append("+$R %d acreditados" % d_pesos)
	var inv_a: Dictionary = antes.get("inv", {})
	var inv_d: Dictionary = despues.get("inv", {})
	for k in ["trigo", "arveja", "girasol", "anco", "harina", "aceite", "huevo", "pan", "dulce_anco", "galleta_valle", "vino_malbec", "yerba_mate", "leche"]:
		var diff: int = int(inv_d.get(k, 0)) - int(inv_a.get(k, 0))
		if diff > 0:
			cambios.append("+%d %s" % [diff, k])
	if cambios.is_empty():
		return "Estuviste ausente %s.\nTu chacra te esperó tranquila, con reservas y agua al día." % tiempo_txt
	return "Estuviste ausente %s.\nMientras tanto avanzó tu chacra:\n%s" % [tiempo_txt, "  ·  ".join(cambios)]


func _iniciar_nueva_partida_desde_menu() -> void:
	modelo = preload("res://chacra.gd").new()
	aviso_guardado = ""
	_resumen_regreso_pendiente = ""
	if panel_bienvenida:
		panel_bienvenida.visible = false
	guia_oculta = false
	_logros_previos = SistemaLogros.evaluar(modelo.d)["cumplidos"].duplicate(true)
	error = not guardar()
	ocultar_menu_inicio()


func _restaurar_respaldo_desde_menu() -> void:
	var res: Dictionary = Guardado.restaurar_respaldo(modelo.agua_max, ARCHIVO, Guardado.RUTA_RESPALDO)
	if not bool(res["ok"]):
		if menu_inicio:
			menu_inicio.lbl_aviso.text = str(res["mensaje"])
		return
	modelo.d = res["datos"]
	modelo.sincronizar_espejos()
	aviso_guardado = str(res["mensaje"])
	registrar_diario(aviso_guardado)
	if audio_valle:
		audio_valle.reproducir_sfx("exito")
	ocultar_menu_inicio()


func texto_guia_interactiva() -> String:
	if guia_oculta:
		return ""
	return OnboardingValle.texto_guia(modelo.d)


func cambiar_idioma(nuevo_idioma: String, guardar_disco: bool = true) -> void:
	var loc: String = IdiomaValle.establecer_idioma(nuevo_idioma)
	if guardar_disco:
		AjustesUsuario.guardar(
			escala_ui_actual,
			movimiento_reducido_actual,
			volumen_audio_actual,
			AjustesUsuario.RUTA_AJUSTES,
			loc,
			ControlesValle.obtener_remapeos(),
			volumen_musica_actual,
			volumen_ambiente_actual,
			volumen_sfx_actual
		)
	if menu_inicio:
		menu_inicio.idioma_actual = loc
		menu_inicio.aplicar_idioma()
	if panel_taller:
		panel_taller.aplicar_idioma()
	var mapa_botones: Dictionary = {
		"menu": "HUD_MENU",
		"planificador": "HUD_PLAN",
		"taller": "HUD_TALLER",
		"mapa": "HUD_MAPA",
		"eventos": "HUD_EVENTOS",
		"conectado": "HUD_BOLSA",
		"franja": "HUD_FRANJA",
		"charlar_hud": "HUD_CHARLAR",
	}
	for k in mapa_botones.keys():
		if botones.has(k) and botones[k] is Button:
			(botones[k] as Button).text = IdiomaValle.t(str(mapa_botones[k]), (botones[k] as Button).text)
	actualizar()


func aplicar_volumenes_canales(mus_pct: int, amb_pct: int, sfx_pct: int, guardar_disco: bool = true) -> void:
	volumen_musica_actual = clampi(mus_pct, 0, 100)
	volumen_ambiente_actual = clampi(amb_pct, 0, 100)
	volumen_sfx_actual = clampi(sfx_pct, 0, 100)
	if audio_valle:
		audio_valle.aplicar_volumenes_canales(volumen_musica_actual, volumen_ambiente_actual, volumen_sfx_actual)
	if guardar_disco:
		AjustesUsuario.guardar(
			escala_ui_actual,
			movimiento_reducido_actual,
			volumen_audio_actual,
			AjustesUsuario.RUTA_AJUSTES,
			IdiomaValle.obtener_idioma(),
			ControlesValle.obtener_remapeos(),
			volumen_musica_actual,
			volumen_ambiente_actual,
			volumen_sfx_actual
		)


func _al_cambiar_controles() -> void:
	AjustesUsuario.guardar(
		escala_ui_actual,
		movimiento_reducido_actual,
		volumen_audio_actual,
		AjustesUsuario.RUTA_AJUSTES,
		IdiomaValle.obtener_idioma(),
		ControlesValle.obtener_remapeos(),
		volumen_musica_actual,
		volumen_ambiente_actual,
		volumen_sfx_actual,
		true
	)


func aplicar_ajustes(escala_ui: float, mov_reducido: bool, volumen_pct: int = 70, guardar_disco: bool = true) -> void:
	escala_ui_actual = clampf(escala_ui, 1.0, 1.5)
	movimiento_reducido_actual = mov_reducido
	volumen_audio_actual = clampi(volumen_pct, 0, 100)
	if guardar_disco:
		AjustesUsuario.guardar(
			escala_ui_actual,
			movimiento_reducido_actual,
			volumen_audio_actual,
			AjustesUsuario.RUTA_AJUSTES,
			IdiomaValle.obtener_idioma(),
			ControlesValle.obtener_remapeos(),
			volumen_musica_actual,
			volumen_ambiente_actual,
			volumen_sfx_actual
		)
	if audio_valle:
		audio_valle.aplicar_volumen(volumen_audio_actual)
	audio_silenciado = (volumen_audio_actual == 0)
	_actualizar_boton_mute_hud()
	if mundo:
		mundo.configurar_movimiento_reducido(mov_reducido)
		if mundo.protagonista:
			mundo.protagonista.movimiento_reducido = mov_reducido
		if mundo.camara:
			mundo.camara.movimiento_reducido = mov_reducido
	_sincronizar_atmosfera_shader()
	if franja:
		franja.movimiento_reducido = mov_reducido
	if panel_dialogo:
		panel_dialogo.movimiento_reducido = mov_reducido
	var factor: float = escala_ui_actual
	var factor_hud: float = 1.0 + (factor - 1.0) * 0.60
	encabezado_izq.add_theme_font_size_override("font_size", int(round(18.0 * factor_hud)))
	encabezado_der.add_theme_font_size_override("font_size", int(round(17.0 * factor_hud)))
	ficha_seleccion.add_theme_font_size_override("font_size", int(round(15.0 * factor_hud)))
	prevision_label.add_theme_font_size_override("font_size", int(round(13.0 * factor_hud)))
	estado.add_theme_font_size_override("font_size", int(round(13.0 * factor_hud)))
	ayuda.add_theme_font_size_override("font_size", int(round(12.0 * factor_hud)))


func _cerrar_otros_modales(excepto: Control = null) -> void:
	for p in [panel_taller, panel_conectado, panel_mapa, panel_eventos, panel_ayuda, panel_planificador, panel_cartel, panel_bienvenida]:
		if p != null and p != excepto:
			p.visible = false
	if panel_dialogo and excepto != null:
		panel_dialogo.visible = false
		if audio_valle:
			audio_valle.establecer_ducking_dialogo(false)


func alternar_panel_taller(mostrar: bool) -> void:
	if not panel_taller:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_taller)
	_animar_panel_modal(panel_taller, mostrar)
	if mostrar:
		panel_taller.refrescar(modelo, parcela_activa_idx)
	_actualizar_visibilidad_guia()


func alternar_panel_mapa(mostrar: bool) -> void:
	if not panel_mapa:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_mapa)
	_animar_panel_modal(panel_mapa, mostrar)
	if mostrar:
		registro_hito6.marcar("mapa")
		panel_mapa.refrescar(modelo)
	_actualizar_visibilidad_guia()


func alternar_panel_eventos(mostrar: bool) -> void:
	if not panel_eventos:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_eventos)
	_animar_panel_modal(panel_eventos, mostrar)
	if mostrar:
		registro_hito6.marcar("eventos")
		var nom_luz: String = str(Terreno.NOMBRES_FRANJA.get(mundo.franja_horaria, "Mediodía")) if mundo else "Mediodía"
		panel_eventos.refrescar(modelo, nom_luz)
	_actualizar_visibilidad_guia()


func alternar_panel_conectado(mostrar: bool) -> void:
	if not panel_conectado:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_conectado)
	_animar_panel_modal(panel_conectado, mostrar)
	if mostrar:
		registro_hito6.marcar("bolsa_d2")
		panel_conectado.refrescar()
	_actualizar_visibilidad_guia()


func alternar_panel_ayuda(mostrar: bool) -> void:
	if not panel_ayuda:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_ayuda)
	_animar_panel_modal(panel_ayuda, mostrar)
	if mostrar:
		panel_ayuda.refrescar(
			diario_actividad,
			registro_hito6.resumen_texto(),
			SistemaLogros.resumen_compacto(modelo.d),
			SistemaLogros.resumen_patrimonio(modelo),
			SistemaFauna.resumen_libreta(modelo.d.get("libreta_fauna", {})),
			SistemaLogros.evaluar(modelo.d)["cumplidos"],
			modelo.d.get("libreta_fauna", {}),
			SistemaRelatos.resumen_coleccion(modelo.d) + "\n" + SistemaRelatos.resumen_contable(modelo.d)
		)
	_actualizar_visibilidad_guia()


func alternar_panel_planificador(mostrar: bool) -> void:
	if not panel_planificador:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_planificador)
	_animar_panel_modal(panel_planificador, mostrar)
	if mostrar:
		panel_planificador.refrescar(modelo, parcela_activa_idx)
	_actualizar_visibilidad_guia()


func alternar_panel_cartel(mostrar: bool) -> void:
	if not panel_cartel:
		return
	if mostrar:
		cancelar_construccion()
		_cerrar_otros_modales(panel_cartel)
		if input_cartel:
			input_cartel.text = str(modelo.d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
			input_cartel.grab_focus()
			input_cartel.caret_column = input_cartel.text.length()
		var pf: Dictionary = modelo.d.get("perfil_granjero", SistemaPedidos.perfil_granjero_inicial())
		if input_granjero:
			input_granjero.text = str(pf.get("nombre", "Granjero"))
		if selector_camisa:
			selector_camisa.selected = maxi(0, SistemaPedidos.CAMISAS_VALIDAS.find(str(pf.get("camisa", "crema"))))
		if selector_sombrero:
			selector_sombrero.selected = maxi(0, SistemaPedidos.SOMBREROS_VALIDOS.find(str(pf.get("sombrero", "paja"))))
	_animar_panel_modal(panel_cartel, mostrar)
	_actualizar_visibilidad_guia()


func confirmar_nombre_cartel(texto_forzado: String = "") -> String:
	var entrada: String = texto_forzado if not texto_forzado.is_empty() else (input_cartel.text if input_cartel else "")
	var nuevo: String = modelo.renombrar_chacra(entrada)
	if texto_forzado.is_empty() and input_granjero and selector_camisa and selector_sombrero:
		var cam_id: String = SistemaPedidos.CAMISAS_VALIDAS[clampi(selector_camisa.selected, 0, SistemaPedidos.CAMISAS_VALIDAS.size() - 1)]
		var som_id: String = SistemaPedidos.SOMBREROS_VALIDOS[clampi(selector_sombrero.selected, 0, SistemaPedidos.SOMBREROS_VALIDOS.size() - 1)]
		modelo.configurar_perfil_granjero(input_granjero.text, cam_id, som_id)
	error = not guardar()
	alternar_panel_cartel(false)
	mostrar_toast("Cartel pintado: %s" % nuevo)
	registrar_diario("Cartel de la chacra actualizado a «%s»." % nuevo)
	if audio_valle:
		audio_valle.reproducir_sfx("exito")
	if mundo:
		mundo.lanzar_texto_flotante(Terreno.CARTEL_CELDA, nuevo, COLOR_RESALTADO)
	actualizar()
	return nuevo


func girar_camara_paso(delta: int) -> int:
	if mundo == null:
		return 0
	var nueva: int = mundo.girar_vista(delta)
	mostrar_toast("Orientación de vista: %d°" % (nueva * 90), 2.0)
	return nueva


func repetir_ultima_orden() -> bool:
	var ahora: int = int(Time.get_unix_time_from_system())
	var ok_r: bool = modelo.sembrar_parcela(parcela_activa_idx, ultima_receta_siembra, ahora, true)
	if ok_r:
		var nom_r: String = str(modelo.catalogo.obtener("recipes", ultima_receta_siembra).get("name", ultima_receta_siembra))
		mostrar_toast("Orden repetida: %s en P%d" % [nom_r, parcela_activa_idx + 1])
		registrar_diario("Repetiste última siembra: %s en Parcela %d." % [nom_r, parcela_activa_idx + 1])
		if audio_valle:
			audio_valle.reproducir_sfx("sembrar")
		error = not guardar()
		actualizar()
	return ok_r


func _al_confirmar_desde_planificador(p_idx: int, receta_id: String) -> void:
	var ahora: int = int(Time.get_unix_time_from_system())
	parcela_activa_idx = clampi(p_idx, 0, modelo.d["parcelas"].size() - 1)
	var ok_s: bool = modelo.sembrar_parcela(parcela_activa_idx, receta_id, ahora, true)
	if ok_s:
		var nom_r: String = str(modelo.catalogo.obtener("recipes", receta_id).get("name", receta_id))
		registro_hito6.marcar("siembra")
		registrar_diario("Planificador: sembraste %s en Parcela %d." % [nom_r, parcela_activa_idx + 1])
		mostrar_toast("Plan confirmado: %s en P%d" % [nom_r, parcela_activa_idx + 1])
		if audio_valle:
			audio_valle.reproducir_sfx("sembrar")
		if mundo:
			var pc: Dictionary = modelo.d["parcelas"][parcela_activa_idx]
			mundo.lanzar_texto_flotante(Vector2i(int(pc["celda_x"]), int(pc["celda_y"])), nom_r, Color("7dffb8"))
		alternar_panel_planificador(false)
		error = not guardar()
		actualizar()


func _al_acariciar_pampa() -> void:
	var res: Dictionary = modelo.acariciar_pampa()
	if not bool(res.get("ok", false)):
		return
	var frase: String = str(res.get("frase", "¡Guau! Pampa feliz ♥"))
	if audio_valle:
		audio_valle.reproducir_sfx("pampa")
	if mundo:
		mundo.acercar_protagonista_a(Terreno.PAMPA_CELDA)
		mundo.lanzar_texto_flotante(Terreno.PAMPA_CELDA, "♥ ¡Guau!", Color("ff9eb5"))
		mundo.lanzar_particulas(Terreno.PAMPA_CELDA, "cosecha")
	mostrar_toast(frase, 3.6)
	if int(res.get("caricias", 0)) == 1:
		registrar_diario("Acariciaste a Pampa, el perro ovejero criollo de La Vuelta.")
		mostrar_relato("pampa_bienvenida")
	error = not guardar()
	actualizar()


func _al_avistar_fauna(especie_id: String) -> void:
	var res: Dictionary = modelo.registrar_avistamiento(especie_id)
	if not bool(res["ok"]):
		return
	var esp: Dictionary = res["especie"]
	var nom: String = str(esp["nombre"])
	var cel: Vector2i = esp["celda"]
	var total_av: int = SistemaFauna.contar_avistados(modelo.d.get("libreta_fauna", {}))
	if bool(res["nuevo"]):
		error = not guardar()
		mostrar_toast("Libreta (%d/%d): %s" % [total_av, SistemaFauna.ESPECIES.size(), nom], 4.2)
		registrar_diario("Avistamiento en Libreta de campo: %s — %s" % [nom, str(esp["nota"])])
		if audio_valle:
			audio_valle.reproducir_sfx("ave")
		if mundo:
			mundo.lanzar_texto_flotante(cel, "✓ " + nom, Color("bfe8ff"))
		mostrar_relato("fauna_avistada")
	else:
		mostrar_toast("%s: %s" % [nom, str(esp["nota"])], 4.0)
	actualizar()


func _actualizar_visibilidad_guia() -> void:
	if not panel_guia or not lbl_guia:
		return
	var hay_panel_modal: bool = (
		(panel_taller and panel_taller.visible)
		or (panel_mapa and panel_mapa.visible)
		or (panel_eventos and panel_eventos.visible)
		or (panel_conectado and panel_conectado.visible)
		or (panel_ayuda and panel_ayuda.visible)
		or (panel_planificador and panel_planificador.visible)
		or (panel_cartel and panel_cartel.visible)
	)
	if scrim_modales:
		scrim_modales.visible = hay_panel_modal
	var algun_modal: bool = construyendo or en_modo_franja or hay_panel_modal
	var txt_g: String = "" if algun_modal else texto_guia_interactiva()
	panel_guia.visible = not txt_g.is_empty()
	if panel_guia.visible:
		lbl_guia.text = txt_g


func registrar_diario(evento_txt: String) -> void:
	diario_actividad.push_front("· " + evento_txt)
	if diario_actividad.size() > 8:
		diario_actividad.resize(8)
	if panel_ayuda and panel_ayuda.visible:
		panel_ayuda.refrescar(
			diario_actividad,
			registro_hito6.resumen_texto(),
			SistemaLogros.resumen_compacto(modelo.d),
			SistemaLogros.resumen_patrimonio(modelo),
			SistemaFauna.resumen_libreta(modelo.d.get("libreta_fauna", {})),
			SistemaLogros.evaluar(modelo.d)["cumplidos"],
			modelo.d.get("libreta_fauna", {}),
			SistemaRelatos.resumen_coleccion(modelo.d) + "\n" + SistemaRelatos.resumen_contable(modelo.d)
		)


func mostrar_toast(texto: String, duracion: float = 3.5) -> void:
	if panel_toast == null or lbl_toast == null or texto.is_empty():
		return
	lbl_toast.text = texto
	toast_restante = duracion
	_animar_panel_modal(panel_toast, true)


func _sincronizar_atmosfera_shader() -> void:
	if capa_atmosfera == null or not (capa_atmosfera.material is ShaderMaterial) or mundo == null:
		return
	var mat: ShaderMaterial = capa_atmosfera.material
	var vel: float = 0.0 if movimiento_reducido_actual else 0.35
	mat.set_shader_parameter("velocidad_anim", vel)

	var est_s: String = mundo.estacion_actual
	var clima_s: String = mundo.clima_actual
	var temp_est: float = 0.03 if est_s == "primavera" else (0.07 if est_s == "verano" else (0.11 if est_s == "otono" else -0.09))
	var sat_clima: float = 0.88 if clima_s == "lluvia" else (0.94 if clima_s == "helada" else 1.06)
	var factor_rayo_clima: float = 0.25 if clima_s == "lluvia" else 1.0

	match mundo.franja_horaria:
		"manana":
			mat.set_shader_parameter("sol_uv", Vector2(0.16, 0.14))
			mat.set_shader_parameter("color_rayo", Color(1.0, 0.94, 0.78, 1.0))
			mat.set_shader_parameter("intensidad_rayo", 0.13 * factor_rayo_clima)
			mat.set_shader_parameter("bloom_umbral", 0.78)
			mat.set_shader_parameter("bloom_intensidad", 0.24)
			mat.set_shader_parameter("bloom_radio", 0.0052)
			mat.set_shader_parameter("bloom_tinte", Color(1.0, 0.96, 0.85, 1.0))
			mat.set_shader_parameter("temperatura", clampf(0.05 + temp_est, -0.30, 0.30))
			mat.set_shader_parameter("saturacion", sat_clima)
			mat.set_shader_parameter("contraste", 1.03)
			mat.set_shader_parameter("color_sombras", Color(0.96, 0.98, 1.04, 1.0))
			mat.set_shader_parameter("color_luces", Color(1.04, 1.01, 0.95, 1.0))
			mat.set_shader_parameter("fuerza_vineta", 0.14)
			mat.set_shader_parameter("color_vineta", Color(0.10, 0.12, 0.15, 1.0))
		"atardecer":
			mat.set_shader_parameter("sol_uv", Vector2(0.24, 0.12))
			mat.set_shader_parameter("color_rayo", Color(1.0, 0.72, 0.30, 1.0))
			mat.set_shader_parameter("intensidad_rayo", 0.22 * factor_rayo_clima)
			mat.set_shader_parameter("bloom_umbral", 0.68)
			mat.set_shader_parameter("bloom_intensidad", 0.38)
			mat.set_shader_parameter("bloom_radio", 0.0068)
			mat.set_shader_parameter("bloom_tinte", Color(1.0, 0.84, 0.56, 1.0))
			mat.set_shader_parameter("temperatura", clampf(0.16 + temp_est * 0.5, -0.30, 0.32))
			mat.set_shader_parameter("saturacion", sat_clima * 1.05)
			mat.set_shader_parameter("contraste", 1.07)
			mat.set_shader_parameter("color_sombras", Color(0.94, 0.92, 1.06, 1.0))
			mat.set_shader_parameter("color_luces", Color(1.08, 0.98, 0.86, 1.0))
			mat.set_shader_parameter("fuerza_vineta", 0.22)
			mat.set_shader_parameter("color_vineta", Color(0.16, 0.08, 0.11, 1.0))
		"noche":
			mat.set_shader_parameter("sol_uv", Vector2(0.76, 0.12))
			mat.set_shader_parameter("color_rayo", Color(0.56, 0.74, 1.0, 1.0))
			mat.set_shader_parameter("intensidad_rayo", 0.08 * factor_rayo_clima)
			mat.set_shader_parameter("bloom_umbral", 0.56)
			mat.set_shader_parameter("bloom_intensidad", 0.52)
			mat.set_shader_parameter("bloom_radio", 0.0076)
			mat.set_shader_parameter("bloom_tinte", Color(1.0, 0.90, 0.66, 1.0))
			mat.set_shader_parameter("temperatura", -0.14)
			mat.set_shader_parameter("saturacion", 0.94)
			mat.set_shader_parameter("contraste", 1.09)
			mat.set_shader_parameter("color_sombras", Color(0.88, 0.94, 1.12, 1.0))
			mat.set_shader_parameter("color_luces", Color(1.06, 1.00, 0.90, 1.0))
			mat.set_shader_parameter("fuerza_vineta", 0.30)
			mat.set_shader_parameter("color_vineta", Color(0.03, 0.05, 0.12, 1.0))
		_:
			mat.set_shader_parameter("sol_uv", Vector2(0.18, 0.10))
			mat.set_shader_parameter("color_rayo", Color(1.0, 0.97, 0.85, 1.0))
			mat.set_shader_parameter("intensidad_rayo", 0.08 * factor_rayo_clima)
			mat.set_shader_parameter("bloom_umbral", 0.84)
			mat.set_shader_parameter("bloom_intensidad", 0.18)
			mat.set_shader_parameter("bloom_radio", 0.0048)
			mat.set_shader_parameter("bloom_tinte", Color(1.0, 0.98, 0.90, 1.0))
			mat.set_shader_parameter("temperatura", clampf(0.02 + temp_est, -0.30, 0.30))
			mat.set_shader_parameter("saturacion", sat_clima * 0.98)
			mat.set_shader_parameter("contraste", 1.03)
			mat.set_shader_parameter("color_sombras", Color(0.96, 0.99, 1.03, 1.0))
			mat.set_shader_parameter("color_luces", Color(1.02, 1.00, 0.96, 1.0))
			mat.set_shader_parameter("fuerza_vineta", 0.13)
			mat.set_shader_parameter("color_vineta", Color(0.07, 0.11, 0.10, 1.0))


func _actualizar_boton_luz_hud() -> void:
	if btn_luz_hud == null or mundo == null:
		return
	var pref: Dictionary = {"manana": "🌤 ", "mediodia": "☀ ", "atardecer": "🌅 ", "noche": "🌙 "}
	var nom: String = str(Terreno.NOMBRES_FRANJA.get(mundo.franja_horaria, "Mediodía"))
	btn_luz_hud.text = str(pref.get(mundo.franja_horaria, "☀ ")) + nom
	_sincronizar_atmosfera_shader()


func ciclar_luz_dia() -> String:
	if mundo == null:
		return "mediodia"
	var nueva: String = mundo.ciclar_franja_horaria()
	_actualizar_boton_luz_hud()
	var nom: String = str(Terreno.NOMBRES_FRANJA.get(nueva, nueva))
	if audio_valle:
		audio_valle.cambiar_franja_horaria(nueva)
	mostrar_toast("Luz del día: %s" % nom)
	if panel_eventos and panel_eventos.visible:
		panel_eventos.refrescar(modelo, nom)
	return nueva


func _verificar_logros_nuevos() -> void:
	var actual: Dictionary = SistemaLogros.evaluar(modelo.d)["cumplidos"]
	for def_l in SistemaLogros.DEFINICIONES:
		var lid: String = str(def_l["id"])
		if bool(actual.get(lid, false)) and not bool(_logros_previos.get(lid, false)):
			var tit: String = str(def_l["titulo"])
			mostrar_toast("★ Logro desbloqueado: %s" % tit, 4.5)
			registrar_diario("★ Logro desbloqueado: %s." % tit)
			if audio_valle:
				audio_valle.reproducir_sfx("logro")
	_logros_previos = actual.duplicate(true)


func procesar_accion_control(accion: String) -> bool:
	var foco := get_viewport().gui_get_focus_owner() if get_viewport() else null
	if foco is LineEdit or foco is TextEdit:
		return false
	if menu_inicio and menu_inicio.visible:
		if accion == "ea_cancelar" and not menu_inicio.btn_continuar.disabled:
			ocultar_menu_inicio()
			return true
		return false
	match accion:
		"ea_cancelar":
			if en_modo_postal:
				alternar_modo_postal(false)
			elif panel_dialogo and panel_dialogo.visible:
				panel_dialogo.cerrar()
			elif construyendo:
				cancelar_construccion()
			elif panel_cartel and panel_cartel.visible:
				alternar_panel_cartel(false)
			elif panel_planificador and panel_planificador.visible:
				alternar_panel_planificador(false)
			elif panel_ayuda and panel_ayuda.visible:
				alternar_panel_ayuda(false)
			elif panel_eventos and panel_eventos.visible:
				alternar_panel_eventos(false)
			elif panel_mapa and panel_mapa.visible:
				alternar_panel_mapa(false)
			elif panel_taller and panel_taller.visible:
				alternar_panel_taller(false)
			elif panel_conectado and panel_conectado.visible:
				alternar_panel_conectado(false)
			elif en_modo_franja:
				alternar_franja_escritorio(false)
			else:
				mostrar_menu_inicio()
			return true
		"ea_parcela_1":
			parcela_activa_idx = 0
			actualizar()
			return true
		"ea_parcela_2":
			parcela_activa_idx = 1
			actualizar()
			return true
		"ea_parcela_3":
			if (modelo.d["parcelas"] as Array).size() >= 3:
				parcela_activa_idx = 2
				actualizar()
				return true
			return false
		"ea_plan":
			alternar_panel_planificador(not panel_planificador.visible)
			return true
		"ea_girar_izq":
			girar_camara_paso(-1)
			return true
		"ea_girar_der":
			girar_camara_paso(1)
			return true
		"ea_mapa":
			alternar_panel_mapa(not panel_mapa.visible)
			return true
		"ea_taller":
			alternar_panel_taller(not panel_taller.visible)
			return true
		"ea_eventos":
			alternar_panel_eventos(not panel_eventos.visible)
			return true
		"ea_luz":
			ciclar_luz_dia()
			if en_modo_postal:
				_sincronizar_panel_postal()
			return true
		"ea_postal":
			alternar_modo_postal(not en_modo_postal)
			return true
		"ea_mute":
			alternar_silencio_rapido()
			return true
		"ea_rotar_obra":
			if construyendo:
				rotar_preview_construccion()
				return true
			return false
		"ea_bolsa":
			alternar_panel_conectado(not panel_conectado.visible)
			return true
		"ea_franja":
			alternar_franja_escritorio(not en_modo_franja)
			return true
		"ea_diario":
			alternar_panel_ayuda(not panel_ayuda.visible)
			return true
		"ea_confirmar":
			if panel_dialogo and panel_dialogo.visible:
				panel_dialogo.avanzar_o_cerrar()
				return true
			if construyendo:
				return confirmar_construccion()
			var hay_mod_c: bool = (
				(panel_taller and panel_taller.visible)
				or (panel_mapa and panel_mapa.visible)
				or (panel_eventos and panel_eventos.visible)
				or (panel_conectado and panel_conectado.visible)
				or (panel_ayuda and panel_ayuda.visible)
				or (panel_planificador and panel_planificador.visible)
				or (panel_cartel and panel_cartel.visible)
			)
			if not hay_mod_c and botones.has("sembrar") and not (botones["sembrar"] as Button).disabled:
				_pulsar_siembra_ui()
				return true
		"ea_centrar":
			if panel_dialogo and panel_dialogo.visible:
				panel_dialogo.avanzar_o_cerrar()
				return true
			if mundo and mundo.camara:
				mundo.camara.centrar()
			return true
	return false


func alternar_silencio_rapido() -> bool:
	audio_silenciado = not audio_silenciado
	if audio_silenciado:
		if volumen_audio_actual > 0:
			_volumen_previo_mute = volumen_audio_actual
		if audio_valle:
			audio_valle.aplicar_volumen(0)
		mostrar_toast("Audio silenciado (tecla N para reactivar)", 2.2)
	else:
		var vol_rec: int = maxi(20, _volumen_previo_mute)
		volumen_audio_actual = vol_rec
		if audio_valle:
			audio_valle.aplicar_volumen(vol_rec)
		mostrar_toast("Audio activo (%d%%)" % vol_rec, 2.2)
	_actualizar_boton_mute_hud()
	return audio_silenciado


func _actualizar_boton_mute_hud() -> void:
	if botones.has("mute"):
		var bm: Button = botones["mute"]
		bm.text = "×" if audio_silenciado else "♪"
		bm.modulate = Color(0.95, 0.55, 0.50, 1.0) if audio_silenciado else Color.WHITE
		bm.tooltip_text = "Activar música y efectos (N)" if audio_silenciado else "Silenciar música y efectos (N)"


func procesar_atajo_tecla(keycode: int) -> bool:
	var accion: String = ControlesValle.accion_para_tecla(keycode)
	if not accion.is_empty():
		return procesar_accion_control(accion)
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if procesar_atajo_tecla(event.keycode):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		var accion_j: String = ControlesValle.accion_para_evento_joypad(event)
		if not accion_j.is_empty() and procesar_accion_control(accion_j):
			get_viewport().set_input_as_handled()


func alternar_modo_postal(activar: bool) -> void:
	if panel_postal == null or activar == en_modo_postal:
		return
	en_modo_postal = activar
	if en_modo_postal:
		cancelar_construccion()
		_cerrar_otros_modales()
		if en_modo_franja:
			alternar_franja_escritorio(false)
		_franja_previa_postal = mundo.franja_horaria if mundo else "mediodia"
		if contenedor_hud_principal:
			contenedor_hud_principal.visible = false
		_sincronizar_panel_postal()
		panel_postal.visible = true
	else:
		panel_postal.visible = false
		if mundo and mundo.franja_horaria != _franja_previa_postal:
			mundo.configurar_franja_horaria(_franja_previa_postal)
			_sincronizar_atmosfera_shader()
			if audio_valle:
				audio_valle.cambiar_franja_horaria(_franja_previa_postal)
		if contenedor_hud_principal:
			contenedor_hud_principal.visible = true
		actualizar()


func _sincronizar_panel_postal() -> void:
	if panel_postal == null:
		return
	var nom_c: String = str(modelo.d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
	var est_c: String = str(modelo.d.get("regiones", {}).get("estacion", "primavera")).capitalize()
	var fr_c: String = str(Terreno.NOMBRES_FRANJA.get(mundo.franja_horaria, "Mediodía")) if mundo else "Mediodía"
	panel_postal.configurar_datos(nom_c, est_c, fr_c)


func alternar_franja_escritorio(activar: bool) -> void:
	if activar == en_modo_franja:
		return
	en_modo_franja = activar
	if en_modo_franja:
		cancelar_construccion()
		alternar_panel_taller(false)
		alternar_panel_conectado(false)
		alternar_panel_mapa(false)
		alternar_panel_eventos(false)
		alternar_panel_ayuda(false)
		alternar_panel_planificador(false)
		alternar_panel_cartel(false)
		if mundo and mundo.camara:
			camara_guardada_pos = mundo.camara.position
			camara_guardada_zoom = mundo.camara.zoom_entero
		if contenedor_hud_principal:
			contenedor_hud_principal.visible = false
		if mundo:
			mundo.visible = false
		if capa_postproceso:
			capa_postproceso.visible = false
		if franja:
			franja.visible = true
			_sincronizar_franja()
	else:
		if franja:
			franja.visible = false
		if capa_postproceso:
			capa_postproceso.visible = true
		if mundo:
			mundo.visible = true
			if mundo.camara:
				mundo.camara.zoom_entero = camara_guardada_zoom
				mundo.camara.zoom = Vector2(float(camara_guardada_zoom), float(camara_guardada_zoom))
				mundo.camara.position = camara_guardada_pos
				_al_cambiar_zoom(camara_guardada_zoom)
		if contenedor_hud_principal:
			contenedor_hud_principal.visible = true
		actualizar()


func _al_abrir_desde_franja(estacion: String) -> void:
	alternar_franja_escritorio(false)
	match estacion:
		"parcela_1":
			if mundo:
				mundo.seleccionar_celda(Terreno.PARCELA_1)
		"parcela_2":
			if mundo:
				mundo.seleccionar_celda(Terreno.PARCELA_2)
		"molino":
			seleccion_actual = "molino"
			_actualizar_ficha_seleccion()
		"gallinero":
			seleccion_actual = "gallinero"
			_actualizar_ficha_seleccion()


func _sincronizar_franja() -> void:
	if not franja:
		return
	var d: Dictionary = modelo.d
	var p_idx: int = clampi(franja.parcela_seguida, 0, 1)
	var p: Dictionary = d["parcelas"][p_idx]
	var mo: Dictionary = d["molino_orden"]
	var go: Dictionary = d["gallinero_orden"]
	var texto_p: String = "libre"
	if p["estado"] == "activa":
		texto_p = tiempo(int(p["fin"]))
	elif p["estado"] == "esperando_agua":
		texto_p = "espera agua"

	var resumen := "Sin tareas activas"
	if bool(d["luz"]) and str(d["luz_estado"]) == "esperando_molino":
		resumen = "4 trigos reservados · molino ocupado"
	elif int(mo["fin"]) > 0:
		resumen = "%s en %s" % [str(mo["producto"]).capitalize(), tiempo(int(mo["fin"]))]
	elif p["estado"] == "activa":
		var nom_c: String = str(modelo.catalogo.obtener("crops", str(p["cultivo"])).get("name", p["cultivo"]))
		resumen = "%s en %s" % [nom_c, tiempo(int(p["fin"]))]
	elif bool(go["activo"]):
		resumen = "Huevos en %s" % tiempo(int(go["fin"]))
	elif int(d["inv"]["harina"]) >= 2:
		resumen = "%d harinas listas" % int(d["inv"]["harina"])

	franja.actualizar_vista({
		"agua": int(d["agua"]),
		"agua_max": modelo.agua_max,
		"pesos_libres": modelo.disponible(),
		"parcela_nombre": "Parcela %d" % (p_idx + 1),
		"parcela_estado": str(p["estado"]),
		"parcela_cultivo": str(p["cultivo"]),
		"parcela_progreso": _calcular_progreso_parcela(p),
		"parcela_texto": texto_p,
		"molino_activo": int(mo["fin"]) > 0,
		"molino_texto": tiempo(int(mo["fin"])),
		"molino_producto": str(mo["producto"]),
		"luz_activa": bool(d["luz"]),
		"luz_estado": str(d["luz_estado"]),
		"gallinero_construido": modelo.tiene_edificio("gallinero"),
		"gallinero_activo": bool(go["activo"]),
		"gallinero_texto": tiempo(int(go["fin"])) if bool(go["activo"]) else "libre",
		"resumen_linea": resumen,
	})


# --- Selección y acciones ---

func _receta_seleccionada() -> String:
	var idx: int = clampi(selector_receta.selected, 0, RECETAS_UI.size() - 1)
	return RECETAS_UI[idx]


func _producto_venta_seleccionado() -> String:
	var idx: int = clampi(selector_venta.selected, 0, PRODUCTOS_VENTA_UI.size() - 1)
	return PRODUCTOS_VENTA_UI[idx]


func _al_elegir_parcela(indice: int, _celda: Vector2i) -> void:
	var ahora_ms: int = Time.get_ticks_msec()
	var es_doble_clic: bool = (indice == _ultimo_clic_parcela_idx) and (ahora_ms - _ultimo_clic_parcela_ms <= 450)
	_ultimo_clic_parcela_idx = indice
	_ultimo_clic_parcela_ms = ahora_ms
	parcela_activa_idx = clampi(indice, 0, modelo.d["parcelas"].size() - 1)
	seleccion_actual = "parcela_activa" if parcela_activa_idx == 0 else ("parcela_%d" % (parcela_activa_idx + 1))
	if es_doble_clic:
		var p_dob: Dictionary = modelo.d["parcelas"][parcela_activa_idx]
		if str(p_dob.get("estado", "")) == "libre" and botones.has("sembrar") and not botones["sembrar"].disabled:
			_ultimo_clic_parcela_idx = -1
			_pulsar_siembra_ui()
			return
	actualizar()
	_enfocar_control_parcela()


func _al_pulsar_celda(celda: Vector2i) -> void:
	if mundo and mundo.indice_parcela_en_celda(celda) >= 0:
		return
	var ed: String = mundo.edificio_en_celda(celda) if mundo else ""
	celda_decoracion_activa = Grilla.CELDA_INVALIDA
	if ed == "molino":
		seleccion_actual = "molino"
		if botones.has("moler") and not botones["moler"].disabled:
			botones["moler"].grab_focus()
	elif ed != "":
		seleccion_actual = ed
	elif mundo and not mundo.decoracion_en_celda(celda).is_empty():
		seleccion_actual = "decoracion"
		celda_decoracion_activa = celda
	else:
		seleccion_actual = "suelo"
	_actualizar_ficha_seleccion()


func _pulsar_retirar_decoracion() -> void:
	if not Grilla.en_limites(celda_decoracion_activa):
		return
	var res: Dictionary = modelo.retirar_decoracion(celda_decoracion_activa.x, celda_decoracion_activa.y, int(Time.get_unix_time_from_system()))
	if bool(res.get("ok", false)):
		if audio_valle:
			audio_valle.reproducir_sfx("moneda")
		if mundo:
			mundo.lanzar_texto_flotante(celda_decoracion_activa, "+$R %d" % int(res.get("reembolso", 0)), COLOR_RESALTADO)
		mostrar_toast("Retiraste %s (+$R %d devueltos)" % [str(res.get("nombre", "adorno")), int(res.get("reembolso", 0))])
		celda_decoracion_activa = Grilla.CELDA_INVALIDA
		seleccion_actual = "suelo"
		error = not guardar()
		actualizar()


func _al_limpiar_seleccion() -> void:
	seleccion_actual = "ninguna"
	_actualizar_ficha_seleccion()


func _al_cambiar_zoom(nuevo_zoom: int) -> void:
	etiqueta_zoom.text = "%d×" % nuevo_zoom


func _enfocar_control_parcela() -> void:
	var p: Dictionary = modelo.d["parcelas"][parcela_activa_idx]
	if p["estado"] == "libre" or p["estado"] == "esperando_agua":
		if botones.has("sembrar") and not botones["sembrar"].disabled:
			botones["sembrar"].grab_focus()
	else:
		if bool(modelo.d["luz"]) and botones.has("cancelar") and not botones["cancelar"].disabled:
			botones["cancelar"].grab_focus()
		elif botones.has("luz") and not botones["luz"].disabled:
			botones["luz"].grab_focus()


func guardar() -> bool:
	modelo.sincronizar_espejos()
	return Guardado.guardar(modelo.d, modelo.agua_max_actual(), ARCHIVO)


func pulsar(id: String) -> void:
	var ok_act: bool = modelo.actuar(id, int(Time.get_unix_time_from_system()))
	if ok_act:
		if id == "sembrar":
			registro_hito6.marcar("siembra")
		elif id == "moler" or id == "moler_aceite":
			registro_hito6.marcar("molino")
		elif id == "entregar" or id == "entregar_huevos":
			registro_hito6.marcar("entrega")
	if ok_act and audio_valle:
		if id == "sembrar":
			audio_valle.reproducir_sfx("sembrar")
		elif id == "vender" or id == "entregar" or id == "entregar_huevos":
			audio_valle.reproducir_sfx("moneda")
		else:
			audio_valle.reproducir_sfx("clic")
	error = not guardar()
	actualizar()


func _pulsar_siembra_ui() -> void:
	var ahora: int = int(Time.get_unix_time_from_system())
	var p: Dictionary = modelo.d["parcelas"][parcela_activa_idx]
	var ok_s: bool
	if p["estado"] == "esperando_agua":
		ok_s = modelo.cancelar_espera_parcela(parcela_activa_idx, ahora)
	else:
		var rec_u: String = _receta_seleccionada()
		ok_s = modelo.sembrar_parcela(parcela_activa_idx, rec_u, ahora, true)
		if ok_s:
			ultima_receta_siembra = rec_u
	if ok_s and audio_valle:
		audio_valle.reproducir_sfx("sembrar")
	if ok_s:
		registro_hito6.marcar("siembra")
		registrar_diario("Siembra / agua actualizada en Parcela %d." % (parcela_activa_idx + 1))
		if mundo:
			var p_c: Dictionary = modelo.d["parcelas"][parcela_activa_idx]
			var cel_sem := Vector2i(int(p_c["celda_x"]), int(p_c["celda_y"]))
			mundo.acercar_protagonista_a(cel_sem)
			mundo.lanzar_texto_flotante(cel_sem, "Sembrado", Color("7dffb8"))
			mundo.lanzar_particulas(cel_sem, "sembrar")
			mundo.animar_rebote_celda(cel_sem)
			if mundo.protagonista:
				mundo.protagonista.iniciar_accion(0.75)
		mostrar_relato("primera_siembra")
	error = not guardar()
	actualizar()


func _pulsar_delegar_luz_ui() -> void:
	if modelo.delegar_luz(parcela_activa_idx, int(Time.get_unix_time_from_system())):
		registro_hito6.marcar("luz")
		registrar_diario("Delegaste Parcela %d en Luz Ferreyra ($R %d reservados)." % [parcela_activa_idx + 1, modelo.jornal_luz])
	error = not guardar()
	actualizar()


func _pulsar_entregar_club() -> void:
	var ahora: int = int(Time.get_unix_time_from_system())
	var era_club_pan: bool = bool(modelo.d["pedido"])
	var ok_e: bool
	if era_club_pan:
		ok_e = modelo.entregar_pedido("club_pan", ahora)
	else:
		ok_e = modelo.entregar_pedido("club_huevos", ahora)
	if ok_e and audio_valle:
		audio_valle.reproducir_sfx("exito")
	if ok_e:
		registro_hito6.marcar("entrega")
		registrar_diario("Entrega cumplida para el club de la colonia.")
		if mundo:
			mundo.lanzar_texto_flotante(Vector2i(5, 1), "+Entrega club", COLOR_RESALTADO)
			mundo.lanzar_particulas(Vector2i(5, 1), "moneda")
			if mundo.protagonista:
				mundo.protagonista.iniciar_accion(0.65)
		if era_club_pan:
			mostrar_relato("club_harina")
	error = not guardar()
	actualizar()


func _pulsar_comprar_semilla() -> void:
	var ahora: int = int(Time.get_unix_time_from_system())
	var cultivo_id: String = modelo.cultivo_de_receta(_receta_seleccionada())
	modelo.comprar_semilla(cultivo_id, 1, ahora)
	error = not guardar()
	actualizar()


func _pulsar_vender_uno() -> void:
	var ahora: int = int(Time.get_unix_time_from_system())
	if modelo.vender_producto(_producto_venta_seleccionado(), 1, ahora) and audio_valle:
		audio_valle.reproducir_sfx("moneda")
	error = not guardar()
	actualizar()


func reproducir_transicion_suave(duracion: float = 0.26) -> void:
	if capa_transicion == null:
		return
	if movimiento_reducido_actual:
		capa_transicion.visible = false
		capa_transicion.color.a = 0.0
		_transicion_activa_dur = 0.0
		return
	_transicion_activa_dur = maxf(0.12, duracion)
	capa_transicion.color = Color(0.08, 0.09, 0.11, 0.52)
	capa_transicion.visible = true
	var tw := create_tween()
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(capa_transicion, "color:a", 0.0, _transicion_activa_dur)
	tw.tween_callback(func() -> void:
		if capa_transicion:
			capa_transicion.visible = false
	)


func mostrar_banner_estacion(estacion: String, duracion: float = 2.6) -> void:
	if banner_estacion == null or lbl_banner_estacion == null or lbl_banner_sub == null:
		return
	var textos: Dictionary = {
		"primavera": ["Primavera en La Vuelta", "Deshielo en la acequia y manzanos en flor"],
		"verano": ["Verano en el Alto Valle", "Sol alto, girasoles dorados y brisa tibia"],
		"otono": ["Otoño de Álamos Dorados", "Hojas sobre la acequia y cosecha serena"],
		"invierno": ["Invierno en la Barda", "Escarcha en las orillas y humo en el horno"],
	}
	var par: Array = textos.get(estacion, textos["primavera"])
	lbl_banner_estacion.text = str(par[0])
	lbl_banner_sub.text = str(par[1])
	banner_estacion.visible = true
	banner_estacion_restante = maxf(0.5, duracion)
	if not movimiento_reducido_actual:
		banner_estacion.modulate.a = 0.0
		var tw := create_tween()
		tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(banner_estacion, "modulate:a", 1.0, 0.24)
	else:
		banner_estacion.modulate.a = 1.0


func _process(delta: float) -> void:
	if menu_inicio and menu_inicio.visible and menu_inicio.modo_chacra_viva and not movimiento_reducido_actual and mundo and mundo.camara:
		_tiempo_menu_paneo += delta
		mundo.camara.position = _camara_menu_base_pos + Vector2(sin(_tiempo_menu_paneo * 0.28) * 34.0, cos(_tiempo_menu_paneo * 0.21) * 10.0)
	if toast_restante > 0.0:
		toast_restante -= delta
		if toast_restante <= 0.0 and panel_toast:
			panel_toast.visible = false
	if banner_estacion_restante > 0.0:
		banner_estacion_restante -= delta
		if banner_estacion_restante <= 0.0 and banner_estacion:
			banner_estacion.visible = false
		elif banner_estacion_restante < 0.45 and banner_estacion and not movimiento_reducido_actual:
			banner_estacion.modulate.a = clampf(banner_estacion_restante / 0.45, 0.0, 1.0)
	if int(Time.get_unix_time_from_system()) != reloj:
		actualizar()


func tiempo(fin: int) -> String:
	if fin <= 0:
		return "libre"
	var n: int = maxi(0, fin - int(modelo.d.ultimo))
	if n >= 3600:
		var h: int = int(floor(float(n) / 3600.0))
		var m: int = int(floor(float(n % 3600) / 60.0))
		return "%dh %02dm" % [h, m]
	return "%02d:%02d" % [floori(n / 60.0), n % 60]


func _formato_duracion_corta(seg: int) -> String:
	if seg >= 3600:
		return "%d h" % int(seg / 3600)
	if seg >= 60:
		return "%d min" % int(seg / 60)
	return "%d s" % seg


func _calcular_progreso_parcela(p: Dictionary) -> float:
	if p["estado"] != "activa" or int(p["fin"]) <= 0:
		return 0.0
	var restante: int = maxi(0, int(p["fin"]) - int(modelo.d.ultimo))
	var total: int = maxi(1, int(p.get("duracion", 300)))
	return clampf(1.0 - float(restante) / float(total), 0.0, 1.0)


func _actualizar_ficha_seleccion() -> void:
	var d: Dictionary = modelo.d
	var p: Dictionary = d["parcelas"][parcela_activa_idx]
	var rec_id: String = _receta_seleccionada()
	var prev: Dictionary = modelo.prever_siembra(parcela_activa_idx, rec_id)
	var rec_info: Dictionary = modelo.catalogo.obtener("recipes", rec_id)
	var cult_info: Dictionary = modelo.catalogo.obtener("crops", str(prev["cultivo"]))

	var extras_agro: Array[String] = []
	if bool(prev.get("bono_rotacion", false)):
		extras_agro.append("+1 rotación")
	if bool(prev.get("bono_polinizacion", false)):
		extras_agro.append("+1 colmenar")
	if bool(prev.get("usa_seleccionada", false)):
		extras_agro.append("+1 selec.")
	if bool(prev.get("ahorro_lluvia", false)):
		extras_agro.append("-1 lluvia")
	if bool(prev.get("ahorro_compost", false)):
		extras_agro.append("-1 compost")
	if bool(prev.get("aviso_salud", false)):
		extras_agro.append("⚠ salud: sin bonos")
	var texto_bono := (" (" + ", ".join(extras_agro) + ")") if not extras_agro.is_empty() else ""
	var texto_sem := "recuperación gratis" if bool(prev["es_recuperacion"]) else (
		"usa %d propia" % int(prev["semillas_req"]) if int(prev["semillas_a_comprar"]) == 0 else "compra %d ($R %d)" % [int(prev["semillas_a_comprar"]), int(prev["costo_compra"])]
	)
	var aviso_agua := ""
	if p["estado"] == "libre" and int(d["agua"]) < int(prev["agua_req"]):
		var t_agua: int = modelo.proxima_hora_agua_para(int(prev["agua_req"]))
		aviso_agua = "  ·  Espera agua: %s" % tiempo(t_agua)

	prevision_label.text = "P%d · %s: %d u%s (venta $R %d) · %s · %d agua · %s%s" % [
		parcela_activa_idx + 1,
		str(rec_info["name"]),
		int(prev["salida"]),
		texto_bono,
		int(prev["valor_venta"]),
		texto_sem,
		int(prev["agua_req"]),
		_formato_duracion_corta(int(prev["duracion"])),
		aviso_agua,
	]

	var progreso: float = _calcular_progreso_parcela(p)
	match seleccion_actual:
		"parcela_activa", "parcela_2", "parcela_3":
			var coord := "(%d,%d)" % [int(p["celda_x"]), int(p["celda_y"])]
			if p["estado"] == "activa":
				var pct := int(round(progreso * 100.0))
				var extra_luz := "  ·  Delegada a Luz" if (bool(d["luz"]) and int(d["luz_parcela"]) == parcela_activa_idx) else ""
				var nom_c: String = str(modelo.catalogo.obtener("crops", str(p["cultivo"])).get("name", p["cultivo"]))
				ficha_seleccion.text = "Parcela %d %s  ·  %s (%d u)  ·  Restan %s (%d%%)%s" % [parcela_activa_idx + 1, coord, nom_c, int(p["salida"]), tiempo(int(p["fin"])), pct, extra_luz]
				barra_parcela.visible = true
				barra_parcela.value = progreso * 100.0
			elif p["estado"] == "esperando_agua":
				var t_ini: int = modelo.proxima_hora_agua_para(int(p["agua_req"]), parcela_activa_idx)
				ficha_seleccion.text = "Parcela %d %s  ·  Esperando %d de agua (arranca en %s)" % [parcela_activa_idx + 1, coord, int(p["agua_req"]), tiempo(t_ini)]
				barra_parcela.visible = false
			else:
				var fam_prev: String = str(p["familia_previa"])
				var nota_rot := "  ·  Alterná arveja (+1)" if fam_prev == "cereal" else ("  ·  Alterná trigo (+1)" if fam_prev == "legumbre" else "")
				ficha_seleccion.text = "Parcela %d %s  ·  Libre%s" % [parcela_activa_idx + 1, coord, nota_rot]
				barra_parcela.visible = false
		"horno":
			var ho: Dictionary = d["horno_orden"]
			if bool(ho["activo"]):
				ficha_seleccion.text = "Horno  ·  Horneando 3 panes · Listo en %s" % tiempo(int(ho["fin"]))
			else:
				ficha_seleccion.text = "Horno  ·  Libre · 2 harinas + 1 agua → 3 panes en 15 min."
			barra_parcela.visible = false
		"dulceria":
			var duo: Dictionary = d["relatos"]["dulceria_orden"]
			if bool(duo["activo"]):
				var nom_dl: String = str(SistemaRelatos.NOMBRES_PRODUCTOS_ARTESANALES.get(str(duo.get("producto", "dulce_anco")), "Dulce"))
				ficha_seleccion.text = "Dulcería del Valle  ·  Elaborando %d %s · Listo en %s" % [int(duo.get("salida", 2)), nom_dl, tiempo(int(duo["fin"]))]
			else:
				ficha_seleccion.text = "Dulcería del Valle  ·  Libre · Dulce de Anco ($R 22) o Galletas del Valle ($R 16) en Taller [T]."
			barra_parcela.visible = false
		"bodega":
			var bdo: Dictionary = d["relatos"]["bodega_orden"]
			if bool(bdo["activo"]):
				var nom_bd: String = str(SistemaRelatos.NOMBRES_PRODUCTOS_ARTESANALES.get(str(bdo.get("producto", "vino_malbec")), "Regional"))
				ficha_seleccion.text = "Bodega y Secadero Regional  ·  Elaborando %d %s · Listo en %s" % [int(bdo.get("salida", 2)), nom_bd, tiempo(int(bdo["fin"]))]
			else:
				ficha_seleccion.text = "Bodega y Secadero Regional  ·  Libre · Vino Malbec ($R 34, +1 Cuyo) y Yerba Mate ($R 28, +1 Litoral) en Taller [T]."
			barra_parcela.visible = false
		"decoracion":
			var dec_sel: Dictionary = modelo.obtener_decoracion_en(celda_decoracion_activa.x, celda_decoracion_activa.y)
			if not dec_sel.is_empty():
				var dd_s: Dictionary = SistemaRelatos.DECORACIONES_CATALOGO.get(str(dec_sel["id"]), {})
				ficha_seleccion.text = "%s (%d,%d)  ·  Belleza +%d ★  ·  %s" % [str(dd_s.get("nombre", "Adorno")), celda_decoracion_activa.x, celda_decoracion_activa.y, int(dd_s.get("belleza", 1)), str(dd_s.get("desc", ""))]
			else:
				ficha_seleccion.text = "Decoración de la plaza."
			barra_parcela.visible = false
		"gallinero":
			var go: Dictionary = d["gallinero_orden"]
			if bool(go["activo"]):
				ficha_seleccion.text = "Gallinero (3 ponedoras)  ·  Postura activa · 3 huevos en %s" % tiempo(int(go["fin"]))
			else:
				ficha_seleccion.text = "Gallinero (3 ponedoras)  ·  Libre · 2 trigos + 1 agua → 3 huevos en 30 min."
			barra_parcela.visible = false
		"molino":
			var mo: Dictionary = d["molino_orden"]
			if int(mo["fin"]) > 0:
				ficha_seleccion.text = "Molino  ·  Elaborando %s · Libre en %s" % [str(mo["producto"]), tiempo(int(mo["fin"]))]
			else:
				ficha_seleccion.text = "Molino  ·  Libre · Harina (4 trigos, 10 min) o Aceite (4 girasoles, 20 min)."
			barra_parcela.visible = false
		"casa":
			ficha_seleccion.text = "Casa  ·  Hogar de %s · Tablón de equipo (Malena, Ramiro, Nadia) en Taller [T]." % str(d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
			barra_parcela.visible = false
		"galpon":
			ficha_seleccion.text = "Galpón  ·  %d/%d lugares comprometidos." % [modelo.espacio(), modelo.capacidad]
			barra_parcela.visible = false
		"cisterna":
			var prox_rec := " (próx. +1 en %s)" % tiempo(int(d["recarga"])) if int(d["recarga"]) > 0 else " (llena)"
			ficha_seleccion.text = "Cisterna  ·  Agua %d/%d%s." % [int(d["agua"]), modelo.agua_max, prox_rec]
			barra_parcela.visible = false
		_:
			var nom_f: String = str(d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
			ficha_seleccion.text = "%s  ·  Parcela activa: P%d · Elegí (4,5) o (7,5) para sembrar o consultar." % [nom_f, parcela_activa_idx + 1]
			barra_parcela.visible = p["estado"] == "activa"
			barra_parcela.value = progreso * 100.0

	if botones.has("comprar_semilla"):
		botones["comprar_semilla"].text = "+1 sem. %s ($R %d)" % [str(cult_info["name"]).to_lower(), int(cult_info["seed_cost"])]
	if botones.has("mover"):
		var movible: bool = (
			(seleccion_actual == "gallinero" and modelo.tiene_edificio("gallinero") and not bool(d["gallinero_orden"]["activo"]))
			or (seleccion_actual == "horno" and modelo.tiene_edificio("horno") and not bool(d["horno_orden"]["activo"]))
			or (seleccion_actual == "dulceria" and modelo.tiene_edificio("dulceria") and not bool(d["relatos"]["dulceria_orden"]["activo"]))
			or (seleccion_actual == "bodega" and modelo.tiene_edificio("bodega") and not bool(d["relatos"]["bodega_orden"]["activo"]))
		)
		botones["mover"].visible = movible
	if botones.has("retirar_decor"):
		var dec_act: Dictionary = modelo.obtener_decoracion_en(celda_decoracion_activa.x, celda_decoracion_activa.y) if seleccion_actual == "decoracion" else {}
		botones["retirar_decor"].visible = not dec_act.is_empty()
		if not dec_act.is_empty():
			var c_reb: int = int(SistemaRelatos.DECORACIONES_CATALOGO.get(str(dec_act["id"]), {}).get("costo", 0))
			botones["retirar_decor"].text = "Retirar (+$R %d)" % c_reb
	if retrato_hud:
		var clave_ret: String = "portrait_granjero"
		_personaje_retrato_actual = "luz"
		if bool(d["luz"]) and (seleccion_actual == "parcela_activa" or seleccion_actual == "parcela_2" or seleccion_actual == "molino"):
			clave_ret = "portrait_luz"
			_personaje_retrato_actual = "luz"
		elif seleccion_actual == "molino" or seleccion_actual == "horno":
			clave_ret = "portrait_ramiro"
			_personaje_retrato_actual = "ramiro"
		elif seleccion_actual == "galpon" or seleccion_actual == "dulceria" or seleccion_actual == "bodega":
			clave_ret = "portrait_nadia"
			_personaje_retrato_actual = "nadia"
		elif seleccion_actual == "parcela_2":
			var t_mal: Dictionary = d.get("equipo", {}).get("trabajadores", {}).get("malena", {})
			if int(t_mal.get("servicios_totales", 0)) > 0:
				clave_ret = "portrait_malena"
				_personaje_retrato_actual = "malena"
		var tex_r := _cargar_icono_hud(clave_ret)
		if tex_r:
			retrato_hud.texture = tex_r


func actualizar() -> void:
	reloj = int(Time.get_unix_time_from_system())
	var d: Dictionary = modelo.d
	var antes := [d.parcelas[0]["fin"], d.parcelas[1]["fin"], d.molino_orden["fin"], d.gallinero_orden["fin"], d.relatos["dulceria_orden"]["fin"], d.relatos["bodega_orden"]["fin"], d.agua]
	var inv_prev: Dictionary = d["inv"].duplicate()
	var pesos_prev: int = int(d["pesos"])
	modelo.avanzar(reloj)
	var despues := [d.parcelas[0]["fin"], d.parcelas[1]["fin"], d.molino_orden["fin"], d.gallinero_orden["fin"], d.relatos["dulceria_orden"]["fin"], d.relatos["bodega_orden"]["fin"], d.agua]
	if antes != despues:
		error = not guardar()
	if mundo:
		var hubo_cosecha_nueva: bool = false
		for k_f in ["trigo", "arveja", "girasol", "anco", "harina", "aceite", "huevo", "pan", "dulce_anco", "galleta_valle", "vino_malbec", "yerba_mate"]:
			var g_f: int = int(d["inv"].get(k_f, 0)) - int(inv_prev.get(k_f, 0))
			if g_f > 0:
				hubo_cosecha_nueva = true
				var cel_f: Vector2i = Vector2i(7, 1) if k_f in ["harina", "aceite"] else Vector2i(4, 5)
				var nom_kf: String = str(SistemaRelatos.NOMBRES_PRODUCTOS_ARTESANALES.get(k_f, k_f))
				mundo.lanzar_texto_flotante(cel_f, "+%d %s" % [g_f, nom_kf], Color("7dffb8"))
				mundo.lanzar_particulas(cel_f, "cosecha")
		if hubo_cosecha_nueva and audio_valle:
			audio_valle.reproducir_sfx("cosecha")
		var g_p: int = int(d["pesos"]) - pesos_prev
		if g_p > 0:
			mundo.lanzar_texto_flotante(Vector2i(5, 1), "+$R %d" % g_p, COLOR_RESALTADO)
			mundo.lanzar_particulas(Vector2i(5, 1), "moneda")

	var est_actual: String = str(d["regiones"]["estacion"])
	var clima_actual: String = str(d["eventos"]["clima"])
	var suf_clima: String = "" if clima_actual == "despejado" else ("  ·  " + str(SistemaEventos.NOMBRES_CLIMA.get(clima_actual, clima_actual)))
	var nombre_ch: String = str(d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
	encabezado_izq.text = "%s  ·  %s%s" % [nombre_ch.to_upper(), str(SistemaRegiones.NOMBRES_ESTACION.get(est_actual, "Primavera")), suf_clima]
	if ico_estacion_hud:
		var mapa_est_ico: Dictionary = {"primavera": "icon_spring", "verano": "icon_summer", "otono": "icon_autumn", "invierno": "icon_winter"}
		var tex_est := _cargar_icono_hud(str(mapa_est_ico.get(est_actual, "icon_spring")))
		if tex_est:
			ico_estacion_hud.texture = tex_est
	if mundo and mundo.estacion_actual != est_actual:
		mundo.configurar_estacion(est_actual)
		if menu_inicio == null or not menu_inicio.visible:
			mostrar_banner_estacion(est_actual)
	if mundo and mundo.clima_actual != clima_actual:
		mundo.configurar_clima(clima_actual)
	if audio_valle and audio_valle.estacion_actual != est_actual:
		audio_valle.cambiar_estacion(est_actual)
	if audio_valle and audio_valle.clima_actual != clima_actual:
		audio_valle.cambiar_clima(clima_actual)
	if audio_valle and mundo and audio_valle.franja_actual != mundo.franja_horaria:
		audio_valle.cambiar_franja_horaria(mundo.franja_horaria)

	var texto_reserva := " (%d reserv.)" % modelo.jornal_luz if bool(d["luz"]) else ""
	var texto_rec := " (+1 en %s)" % tiempo(int(d["recarga"])) if int(d["recarga"]) > 0 else ""
	encabezado_der.text = "$R %d libres%s   |   Agua %d/%d%s   |   Galpón %d/%d" % [
		modelo.disponible(),
		texto_reserva,
		int(d["agua"]),
		modelo.agua_max_actual(),
		texto_rec,
		modelo.espacio(),
		modelo.capacidad_actual(),
	]
	lbl_hud_pesos.text = "$R %d%s" % [modelo.disponible(), texto_reserva]
	lbl_hud_pesos.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl_hud_pesos.tooltip_text = "Pesos del Valle disponibles%s · Vendé en Galpón o Feria Artesanal" % texto_reserva
	lbl_hud_agua.text = "%d/%d%s" % [int(d["agua"]), modelo.agua_max_actual(), texto_rec]
	lbl_hud_agua.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl_hud_agua.tooltip_text = "Agua en cisterna (%d/%d) · Se recarga +1 cada %d min" % [int(d["agua"]), modelo.agua_max_actual(), int(modelo.seg_recarga / 60)]
	lbl_hud_galpon.text = "%d/%d" % [modelo.espacio(), modelo.capacidad_actual()]
	lbl_hud_galpon.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl_hud_galpon.tooltip_text = "Espacio del galpón: %d ocupados, %d libres" % [modelo.espacio(), maxi(0, modelo.capacidad_actual() - modelo.espacio())]
	_actualizar_boton_luz_hud()
	_actualizar_boton_mute_hud()

	var inv: Dictionary = d["inv"]
	var lista_sem: Array[String] = []
	for par_s in [["sem_trigo", "Trigo"], ["sem_arveja", "Arveja"], ["sem_girasol", "Girasol"], ["sem_anco", "Anco"]]:
		var cs: int = int(inv[par_s[0]])
		if cs > 0:
			lista_sem.append("%s %d" % [par_s[1], cs])
	var lista_st: Array[String] = []
	for par_p in [["trigo", "Trigo"], ["arveja", "Arveja"], ["girasol", "Girasol"], ["anco", "Anco"], ["harina", "Harina"], ["aceite", "Aceite"], ["huevo", "Huevos"], ["pan", "Pan"], ["dulce_anco", "Dulce"], ["galleta_valle", "Galletas"], ["vino_malbec", "Malbec"], ["yerba_mate", "Yerba"]]:
		var cp: int = int(inv.get(par_p[0], 0))
		if cp > 0:
			lista_st.append("%s %d" % [par_p[1], cp])
	var txt_sem_hud: String = " · ".join(lista_sem) if not lista_sem.is_empty() else "ninguna"
	var txt_st_hud: String = " · ".join(lista_st) if not lista_st.is_empty() else "sin cosecha aún"
	estado.text = "Semillas: %s  |  Galpón: %s" % [txt_sem_hud, txt_st_hud]

	# Evaluar botones sobre copias profundas del modelo.
	var p_sel: Dictionary = d["parcelas"][parcela_activa_idx]
	var rec_id: String = _receta_seleccionada()
	var prueba_sem = preload("res://chacra.gd").new(modelo.catalogo)
	prueba_sem.d = d.duplicate(true)
	if p_sel["estado"] == "esperando_agua":
		botones["sembrar"].disabled = not prueba_sem.cancelar_espera_parcela(parcela_activa_idx, reloj)
		botones["sembrar"].text = "Cancelar espera (P%d)" % [parcela_activa_idx + 1]
	else:
		var puede_sembrar: bool = prueba_sem.sembrar_parcela(parcela_activa_idx, rec_id, reloj, true)
		botones["sembrar"].disabled = not puede_sembrar
		var prev := modelo.prever_siembra(parcela_activa_idx, rec_id)
		var nom_rec: String = str(modelo.catalogo.obtener("recipes", rec_id)["name"])
		var bono_rot: bool = modelo.tiene_bono_rotacion(parcela_activa_idx, modelo.cultivo_de_receta(rec_id))
		var suf_rot: String = " ★+1" if bono_rot else ""
		if bool(prev["es_recuperacion"]):
			botones["sembrar"].text = "Trigo de recuperación (P%d)" % [parcela_activa_idx + 1]
		elif int(d["agua"]) < int(prev["agua_req"]):
			botones["sembrar"].text = "Programar %s en P%d (espera)" % [nom_rec, parcela_activa_idx + 1]
		else:
			botones["sembrar"].text = "Sembrar %s en P%d%s" % [nom_rec, parcela_activa_idx + 1, suf_rot]

	var prueba_comp = preload("res://chacra.gd").new(modelo.catalogo)
	prueba_comp.d = d.duplicate(true)
	botones["comprar_semilla"].disabled = not prueba_comp.comprar_semilla(modelo.cultivo_de_receta(rec_id), 1, reloj)

	for id_std in ["moler", "moler_aceite", "cancelar", "vender"]:
		var pr = preload("res://chacra.gd").new(modelo.catalogo)
		pr.d = d.duplicate(true)
		botones[id_std].disabled = not pr.actuar(id_std, reloj)

	# Luz sobre la parcela seleccionada (P1 o P2)
	var pr_luz = preload("res://chacra.gd").new(modelo.catalogo)
	pr_luz.d = d.duplicate(true)
	botones["luz"].disabled = not pr_luz.delegar_luz(parcela_activa_idx, reloj)
	botones["luz"].text = "Delegar P%d a Luz −$R %d" % [parcela_activa_idx + 1, modelo.jornal_luz]

	# Pedido del club (harina primero, luego huevos)
	var pr_ent = preload("res://chacra.gd").new(modelo.catalogo)
	pr_ent.d = d.duplicate(true)
	if bool(d["pedido"]):
		botones["entregar"].disabled = not pr_ent.entregar_pedido("club_pan", reloj)
		botones["entregar"].text = "Entregar %d harinas +$R %d" % [modelo.harina_pedido, modelo.premio_pedido]
	else:
		var mis_hv: Dictionary = modelo.catalogo.obtener("missions", "club_huevos")
		var ya_hv: bool = bool(d["entregas"].get("club_huevos", false))
		botones["entregar"].disabled = ya_hv or not pr_ent.entregar_pedido("club_huevos", reloj)
		botones["entregar"].text = "Pedidos del club cumplidos" if ya_hv else "Entregar 6 huevos +$R %d" % int(mis_hv["reward"])

	# Botón de gallinero / postura
	if not modelo.tiene_edificio("gallinero"):
		botones["gallinero"].disabled = false
		botones["gallinero"].icon = _cargar_icono_hud("icon_hammer")
		botones["gallinero"].text = "Cerrar construcción" if construyendo else "Construir gallinero ($R %d)" % modelo.costo_gallinero
	else:
		var pr_post = preload("res://chacra.gd").new(modelo.catalogo)
		pr_post.d = d.duplicate(true)
		botones["gallinero"].disabled = not pr_post.iniciar_postura(reloj)
		botones["gallinero"].icon = null
		botones["gallinero"].text = "Postura activa (%s)" % tiempo(int(d["gallinero_orden"]["fin"])) if bool(d["gallinero_orden"]["activo"]) else "Iniciar postura (2T + 1A → 3 Hv)"

	var prod_v: String = _producto_venta_seleccionado()
	var prueba_v1 = preload("res://chacra.gd").new(modelo.catalogo)
	prueba_v1.d = d.duplicate(true)
	botones["vender_uno"].disabled = not prueba_v1.vender_producto(prod_v, 1, reloj)
	var libres_v: int = modelo.cantidad_libre(prod_v)
	var precio_v: int = modelo.precio_venta_producto(prod_v)
	botones["vender_uno"].text = "Vender 1 (+$R %d)" % precio_v if libres_v > 0 else "Sin stock"
	if botones.has("eventos"):
		var mis_listas: int = SistemaRelatos.contar_misiones_listas_para_cobrar(d)
		botones["eventos"].text = ("Eventos ★%d" % mis_listas) if mis_listas > 0 else "Eventos"
	if botones.has("charlar_hud"):
		var vis_p: int = SistemaRelatos.contar_visitas_pendientes(d)
		botones["charlar_hud"].text = "Visita ★" if vis_p > 0 else "Charlar"
		botones["charlar_hud"].tooltip_text = ("¡Tenés %d visitas del vecindario con regalo! Clic para recibir." % vis_p) if vis_p > 0 else "Conversar con el equipo de la chacra"

	for b in botones.values():
		if b.disabled and b.has_focus():
			b.release_focus()

	botones["moler"].text = "Moler %d trigos → 2 harinas" % modelo.trigo_para_harina
	botones["moler_aceite"].text = "Moler 4 girasoles → 1 aceite"
	botones["vender"].text = "Vender todo +$R %d" % modelo.valor_venta_total_libre()

	# Resalte dinámico de llamada a la acción (UX v3.0): destaca en dorado cuando un pedido está listo para entregar
	if _estilo_btn_normal == null:
		_estilo_btn_normal = _crear_estilo_panel(Color("2d2e33"), Color("8f7a56"), 7)
		_estilo_btn_normal.border_width_bottom = 2
		_estilo_btn_cta_oro = _crear_estilo_panel(Color("6e4a14"), COLOR_RESALTADO, 7, 2)
		_estilo_btn_cta_acento = _crear_estilo_panel(Color("264a46"), COLOR_RESALTADO, 7, 1)
		_estilo_btn_cta_acento.border_width_bottom = 2
	botones["entregar"].add_theme_stylebox_override("normal", _estilo_btn_cta_oro if not botones["entregar"].disabled else _estilo_btn_normal)
	botones["moler"].add_theme_stylebox_override("normal", _estilo_btn_cta_acento if (not botones["moler"].disabled and botones["entregar"].disabled) else _estilo_btn_normal)

	if bool(d["luz"]) and str(d["luz_estado"]) == "esperando_molino":
		ayuda.text = "Luz apartó 4 trigos y espera a que se libere el molino ($R %d reservados). Podés cancelar." % modelo.jornal_luz
	elif bool(d["pedido"]):
		ayuda.text = "Pedido del club · Entregá %d harinas por $R %d. Primer trigo único: %d s." % [modelo.harina_pedido, modelo.premio_pedido, modelo.seg_primer_trigo]
	elif not bool(d["entregas"].get("club_huevos", false)):
		ayuda.text = "Club · Nuevo pedido: 6 huevos por $R 23. Construí el gallinero ($R %d) y delegá trigo en Luz." % modelo.costo_gallinero
	else:
		ayuda.text = "Pedidos del club cumplidos · Administrá tus dos parcelas, el molino, el gallinero y Luz."

	if not aviso_guardado.is_empty():
		ayuda.text += "  ·  " + aviso_guardado
	if error:
		ayuda.text += "  ·  No se pudo guardar la última operación."

	_actualizar_ficha_seleccion()
	if construyendo:
		_refrescar_preview_construccion()

	if mundo and mundo.protagonista:
		mundo.protagonista.aplicar_perfil(d.get("perfil_granjero", SistemaPedidos.perfil_granjero_inicial()))
	if mundo:
		var parcelas_vista: Array = []
		var alguna_activa := false
		for i in range((d["parcelas"] as Array).size()):
			var pi: Dictionary = d["parcelas"][i]
			var est_i: String = str(pi["estado"])
			var texto_i := "libre"
			if est_i == "activa":
				alguna_activa = true
				texto_i = tiempo(int(pi["fin"]))
			elif est_i == "esperando_agua":
				texto_i = tiempo(modelo.proxima_hora_agua_para(int(pi["agua_req"]), i))
			var nom_i: String = str(modelo.catalogo.obtener("crops", str(pi["cultivo"])).get("name", "")) if not str(pi["cultivo"]).is_empty() else ""
			parcelas_vista.append({
				"celda_x": int(pi["celda_x"]),
				"celda_y": int(pi["celda_y"]),
				"estado": est_i,
				"cultivo": str(pi["cultivo"]),
				"nombre": nom_i,
				"progreso": _calcular_progreso_parcela(pi),
				"texto": texto_i,
				"familia_previa": str(pi["familia_previa"]),
			})
		var mo: Dictionary = d["molino_orden"]
		var go: Dictionary = d["gallinero_orden"]
		var ho: Dictionary = d["horno_orden"]
		var duo: Dictionary = d["relatos"]["dulceria_orden"]
		var bdo: Dictionary = d["relatos"]["bodega_orden"]
		var eqs_maq: Dictionary = d["maquinaria"].get("equipos", {})
		var cant_maq_activa: int = 0
		var nom_maq: String = "Surco 65"
		for eq_id in eqs_maq:
			var eq_d: Dictionary = eqs_maq[eq_id]
			if int(eq_d.get("usos_totales", 0)) > 0 or int(eq_d.get("revision_fin", 0)) > 0:
				cant_maq_activa += 1
				var def_m: Dictionary = modelo.catalogo.obtener("machinery", str(eq_id))
				var nom_base: String = str(def_m.get("name", str(eq_id)))
				nom_maq = "%s (%d/10)" % [nom_base, int(eq_d.get("usos_desde_revision", 0))]
		var eq_visibles: Array = []
		var trabs_eq: Dictionary = d.get("equipo", {}).get("trabajadores", {})
		for tid_v in ["malena", "ramiro", "nadia"]:
			var tv: Dictionary = trabs_eq.get(tid_v, {})
			if int(tv.get("servicios_totales", 0)) > 0 or int(tv.get("descanso_fin", 0)) > reloj:
				var def_v: Dictionary = SistemaEquipo.obtener_definicion(tid_v)
				eq_visibles.append({
					"id": tid_v,
					"nombre": str(def_v.get("nombre", tid_v.capitalize())),
					"oficio": str(def_v.get("oficio", "")),
					"feliz": bool(tv.get("felicidad_alta", false)),
				})
		mundo.actualizar_estado({
			"cosecha_activa": alguna_activa,
			"cosecha_progreso": _calcular_progreso_parcela(d["parcelas"][0]),
			"cosecha_texto": tiempo(int(d["parcelas"][0]["fin"])),
			"parcelas": parcelas_vista,
			"edificios_extra": d["edificios_extra"],
			"maquinaria_cantidad": cant_maq_activa,
			"maquinaria_nombre": nom_maq,
			"gallinero_activo": bool(go["activo"]),
			"gallinero_texto": tiempo(int(go["fin"])) if bool(go["activo"]) else "libre",
			"horno_activo": bool(ho["activo"]),
			"horno_texto": tiempo(int(ho["fin"])) if bool(ho["activo"]) else "libre",
			"dulceria_activo": bool(duo["activo"]),
			"dulceria_texto": tiempo(int(duo["fin"])) if bool(duo["activo"]) else "libre",
			"bodega_activo": bool(bdo["activo"]),
			"bodega_texto": tiempo(int(bdo["fin"])) if bool(bdo["activo"]) else "libre",
			"espacio_usado": modelo.espacio(),
			"espacio_max": modelo.capacidad_actual(),
			"trigo_en_galpon": int(inv["trigo"]),
			"harina_en_galpon": int(inv["harina"]),
			"molino_activo": int(mo["fin"]) > 0,
			"molino_nombre": str(mo["producto"]).capitalize(),
			"molino_texto": tiempo(int(mo["fin"])),
			"luz_activa": bool(d["luz"]),
			"luz_parcela": int(d["luz_parcela"]),
			"luz_estado": str(d["luz_estado"]),
			"agua": int(d["agua"]),
			"agua_max": modelo.agua_max_actual(),
			"nombre_chacra": str(d.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO)),
			"libreta_fauna": d.get("libreta_fauna", {}),
			"agro_compostera": bool(d["agro"]["compostera"]),
			"agro_colmenar": bool(d["agro"]["colmenar"]),
			"decoraciones": d["relatos"]["decoraciones"],
			"equipo_visibles": eq_visibles,
			"visitante_pendiente": SistemaRelatos.siguiente_visita_pendiente(d),
		})
		var est_mod: String = str(d.get("regiones", {}).get("estacion", "primavera"))
		if mundo.estacion_actual != est_mod:
			mundo.configurar_estacion(est_mod)
			if audio_valle:
				audio_valle.cambiar_estacion(est_mod)
			mostrar_toast("Nueva estación en La Vuelta: %s" % est_mod.capitalize(), 3.6)
			registrar_diario("Cambio automático de estación: %s." % est_mod.capitalize())

	if panel_taller and panel_taller.visible:
		panel_taller.refrescar(modelo, parcela_activa_idx)
	if panel_mapa and panel_mapa.visible:
		panel_mapa.refrescar(modelo)
	if panel_eventos and panel_eventos.visible:
		var nom_luz2: String = str(Terreno.NOMBRES_FRANJA.get(mundo.franja_horaria, "Mediodía")) if mundo else "Mediodía"
		panel_eventos.refrescar(modelo, nom_luz2)
	if panel_planificador and panel_planificador.visible:
		panel_planificador.refrescar(modelo, parcela_activa_idx)

	if panel_ayuda and panel_ayuda.visible:
		panel_ayuda.refrescar(
			diario_actividad,
			registro_hito6.resumen_texto(),
			SistemaLogros.resumen_compacto(modelo.d),
			SistemaLogros.resumen_patrimonio(modelo),
			SistemaFauna.resumen_libreta(modelo.d.get("libreta_fauna", {})),
			SistemaLogros.evaluar(modelo.d)["cumplidos"],
			modelo.d.get("libreta_fauna", {}),
			SistemaRelatos.resumen_coleccion(modelo.d) + "\n" + SistemaRelatos.resumen_contable(modelo.d)
		)

	_verificar_logros_nuevos()
	_actualizar_visibilidad_guia()

	if en_modo_franja:
		_sincronizar_franja()
