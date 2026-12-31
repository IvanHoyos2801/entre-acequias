class_name MenuInicio
extends Control

## Menú de inicio ilustrado de Entre Acequias (02-Arte.md §39 · Volver a La Vuelta).
## Presenta portada.png cubriendo los botones estáticos con controles reales de Godot:
## Continuar, Nueva partida (con confirmación) y Ajustes (escala 100%-150% y movimiento reducido).

signal continuar_pulsado()
signal nueva_partida_pulsado()
signal restaurar_respaldo_pulsado()
signal ajustes_cambiados(escala_ui: float, movimiento_reducido: bool, volumen_pct: int)
signal volumenes_canales_cambiados(musica_pct: int, ambiente_pct: int, sfx_pct: int)
signal controles_cambiados()
signal idioma_cambiado(nuevo_idioma: String)

const COLOR_CARBON: Color = Color("242426")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")

var hay_guardado: bool = false
var hay_respaldo: bool = false
var escala_ui: float = 1.0
var movimiento_reducido: bool = false
var volumen_pct: int = 70
var volumen_musica_pct: int = 100
var volumen_ambiente_pct: int = 100
var volumen_sfx_pct: int = 100
var idioma_actual: String = "es"
var _confirmando_nueva: bool = false
var _confirmando_restaurar: bool = false
var _accion_escuchando: String = ""
var modo_chacra_viva: bool = true

var fondo_portada: TextureRect
var velo_vivo: ColorRect
var placa_titulo: PanelContainer
var btn_vista_menu: Button
var btn_continuar: Button
var btn_nueva: Button
var btn_ajustes: Button
var panel_ajustes: PanelContainer
var tit_ajustes: Label
var btn_escala: Button
var btn_mov: Button
var btn_vol: Button
var btn_vol_musica: Button
var btn_vol_ambiente: Button
var btn_vol_sfx: Button
var btn_idioma: Button
var btn_restaurar: Button
var btn_restaurar_controles: Button
var lbl_controles_tit: Label
var btns_remap: Dictionary = {}
var lbl_gamepad: Label
var lbl_aviso: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	fondo_portada = TextureRect.new()
	fondo_portada.name = "PortadaFondo"
	if ResourceLoader.exists("res://portada.webp"):
		fondo_portada.texture = load("res://portada.webp")
	elif ResourceLoader.exists("res://portada.png"):
		fondo_portada.texture = load("res://portada.png")
	fondo_portada.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo_portada.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo_portada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo_portada.visible = not modo_chacra_viva
	add_child(fondo_portada)

	# Velo cálido sutil sobre la chacra viva (Nivel 5/5 · Menú Showcase)
	velo_vivo = ColorRect.new()
	velo_vivo.name = "VeloChacraViva"
	velo_vivo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo_vivo.color = Color(0.08, 0.10, 0.12, 0.28)
	velo_vivo.visible = modo_chacra_viva
	add_child(velo_vivo)

	# Placa de título artesanal con escudo pixel art oficial (64x64)
	placa_titulo = PanelContainer.new()
	placa_titulo.name = "PlacaTituloShowcase"
	placa_titulo.anchor_left = 0.5
	placa_titulo.anchor_top = 0.03
	placa_titulo.anchor_right = 0.5
	placa_titulo.anchor_bottom = 0.03
	placa_titulo.offset_left = -270.0
	placa_titulo.offset_top = 0.0
	placa_titulo.offset_right = 270.0
	placa_titulo.offset_bottom = 104.0
	placa_titulo.visible = modo_chacra_viva
	placa_titulo.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.90), COLOR_RESALTADO, 14))
	add_child(placa_titulo)

	var hb_tit := HBoxContainer.new()
	hb_tit.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_tit.add_theme_constant_override("separation", 16)
	placa_titulo.add_child(hb_tit)

	if ResourceLoader.exists("res://assets/sprites/emblem_valley.png"):
		var esc_tr := TextureRect.new()
		esc_tr.name = "EscudoValle"
		esc_tr.texture = load("res://assets/sprites/emblem_valley.png")
		esc_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		esc_tr.custom_minimum_size = Vector2(72.0, 72.0)
		esc_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		esc_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		esc_tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb_tit.add_child(esc_tr)

	var vb_tit := VBoxContainer.new()
	vb_tit.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_tit.add_theme_constant_override("separation", 4)
	hb_tit.add_child(vb_tit)

	var lbl_tit := Label.new()
	lbl_tit.text = "ENTRE ACEQUIAS"
	lbl_tit.add_theme_font_size_override("font_size", 32)
	lbl_tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	vb_tit.add_child(lbl_tit)

	var lbl_sub := Label.new()
	lbl_sub.text = "Alto Valle de Río Negro · La Vuelta · Gestión rural sin apuros"
	lbl_sub.add_theme_font_size_override("font_size", 13)
	lbl_sub.add_theme_color_override("font_color", COLOR_CREMA)
	vb_tit.add_child(lbl_sub)

	# Botón discreto para alternar entre Chacra viva y Portada ilustrada
	btn_vista_menu = Button.new()
	btn_vista_menu.name = "BtnVistaMenu"
	btn_vista_menu.anchor_left = 1.0
	btn_vista_menu.anchor_top = 0.0
	btn_vista_menu.anchor_right = 1.0
	btn_vista_menu.anchor_bottom = 0.0
	btn_vista_menu.offset_left = -204.0
	btn_vista_menu.offset_top = 14.0
	btn_vista_menu.offset_right = -14.0
	btn_vista_menu.offset_bottom = 44.0
	btn_vista_menu.text = "Ver portada ilustrada"
	btn_vista_menu.add_theme_font_size_override("font_size", 12)
	btn_vista_menu.add_theme_color_override("font_color", COLOR_CREMA)
	btn_vista_menu.add_theme_stylebox_override("normal", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.88), COLOR_RESALTADO, 8))
	btn_vista_menu.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	btn_vista_menu.pressed.connect(alternar_vista_menu)
	add_child(btn_vista_menu)

	# Contenedor sólido que cubre con holgura la zona de los botones estáticos de portada.png
	var caja := PanelContainer.new()
	caja.name = "CajaBotonesMenu"
	caja.anchor_left = 0.5
	caja.anchor_top = 0.60
	caja.anchor_right = 0.5
	caja.anchor_bottom = 0.94
	caja.offset_left = -210.0
	caja.offset_top = 0.0
	caja.offset_right = 210.0
	caja.offset_bottom = 0.0
	caja.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.94), COLOR_RESALTADO, 12))
	add_child(caja)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	caja.add_child(vbox)

	btn_continuar = _boton("Continuar")
	btn_continuar.name = "BtnContinuar"
	btn_continuar.add_theme_stylebox_override("normal", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	btn_continuar.pressed.connect(func() -> void: continuar_pulsado.emit())
	vbox.add_child(btn_continuar)

	btn_nueva = _boton("Nueva partida")
	btn_nueva.name = "BtnNuevaPartida"
	btn_nueva.pressed.connect(_al_pulsar_nueva)
	vbox.add_child(btn_nueva)

	btn_ajustes = _boton("Ajustes")
	btn_ajustes.name = "BtnAjustes"
	btn_ajustes.pressed.connect(func() -> void:
		panel_ajustes.visible = not panel_ajustes.visible
		if panel_ajustes.visible:
			_refrescar_botones_remapeo()
			if btn_escala:
				btn_escala.grab_focus()
		else:
			_accion_escuchando = ""
	)
	vbox.add_child(btn_ajustes)

	lbl_aviso = Label.new()
	lbl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_aviso.add_theme_font_size_override("font_size", 13)
	lbl_aviso.add_theme_color_override("font_color", COLOR_RESALTADO)
	lbl_aviso.text = IdiomaValle.t("APP_SUBTITULO", "La Vuelta · Río Negro · Edición 5.0 · 2.5D HD & PBR")
	vbox.add_child(lbl_aviso)

	# Subpanel de Ajustes accesible antes de entrar a la chacra (con ScrollContainer para 150% UI)
	panel_ajustes = PanelContainer.new()
	panel_ajustes.name = "PanelAjustes"
	panel_ajustes.anchor_left = 0.5
	panel_ajustes.anchor_top = 0.22
	panel_ajustes.anchor_right = 0.5
	panel_ajustes.anchor_bottom = 0.96
	panel_ajustes.offset_left = 220.0
	panel_ajustes.offset_right = 560.0
	panel_ajustes.clip_contents = true
	panel_ajustes.visible = false
	panel_ajustes.add_theme_stylebox_override("panel", _estilo(Color(COLOR_CARBON.r, COLOR_CARBON.g, COLOR_CARBON.b, 0.96), COLOR_RESALTADO, 12))
	add_child(panel_ajustes)

	var scroll_aj := ScrollContainer.new()
	scroll_aj.name = "ScrollAjustes"
	scroll_aj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_aj.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_aj.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_ajustes.add_child(scroll_aj)

	var v_aj := VBoxContainer.new()
	v_aj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_aj.add_theme_constant_override("separation", 5)
	scroll_aj.add_child(v_aj)

	tit_ajustes = Label.new()
	tit_ajustes.text = IdiomaValle.t("MENU_AJUSTES_TIT", "AJUSTES Y ACCESIBILIDAD")
	tit_ajustes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit_ajustes.add_theme_font_size_override("font_size", 14)
	tit_ajustes.add_theme_color_override("font_color", COLOR_RESALTADO)
	v_aj.add_child(tit_ajustes)

	btn_escala = _boton("Escala de texto: 100%")
	btn_escala.name = "BtnEscalaUI"
	btn_escala.custom_minimum_size = Vector2(260.0, 32.0)
	btn_escala.add_theme_font_size_override("font_size", 14)
	btn_escala.pressed.connect(_ciclar_escala)
	v_aj.add_child(btn_escala)

	btn_mov = _boton("Movimiento reducido: No")
	btn_mov.name = "BtnMovimientoReducido"
	btn_mov.custom_minimum_size = Vector2(260.0, 32.0)
	btn_mov.add_theme_font_size_override("font_size", 14)
	btn_mov.pressed.connect(_alternar_movimiento)
	v_aj.add_child(btn_mov)

	btn_vol = _boton("Audio: 70%")
	btn_vol.name = "BtnVolumen"
	btn_vol.custom_minimum_size = Vector2(260.0, 32.0)
	btn_vol.add_theme_font_size_override("font_size", 14)
	btn_vol.pressed.connect(_ciclar_volumen)
	v_aj.add_child(btn_vol)

	# 3 canales independientes: Música / Ambiente / Efectos (AUD-02 · v5.0.0)
	var fila_canales := HBoxContainer.new()
	fila_canales.name = "FilaCanalesAudio"
	fila_canales.add_theme_constant_override("separation", 4)
	v_aj.add_child(fila_canales)

	btn_vol_musica = _boton("Música: 100%")
	btn_vol_musica.name = "BtnVolMusica"
	btn_vol_musica.custom_minimum_size = Vector2(88.0, 30.0)
	btn_vol_musica.add_theme_font_size_override("font_size", 11)
	btn_vol_musica.pressed.connect(_ciclar_vol_musica)
	fila_canales.add_child(btn_vol_musica)

	btn_vol_ambiente = _boton("Ambiente: 100%")
	btn_vol_ambiente.name = "BtnVolAmbiente"
	btn_vol_ambiente.custom_minimum_size = Vector2(88.0, 30.0)
	btn_vol_ambiente.add_theme_font_size_override("font_size", 11)
	btn_vol_ambiente.pressed.connect(_ciclar_vol_ambiente)
	fila_canales.add_child(btn_vol_ambiente)

	btn_vol_sfx = _boton("Efectos: 100%")
	btn_vol_sfx.name = "BtnVolSfx"
	btn_vol_sfx.custom_minimum_size = Vector2(88.0, 30.0)
	btn_vol_sfx.add_theme_font_size_override("font_size", 11)
	btn_vol_sfx.pressed.connect(_ciclar_vol_sfx)
	fila_canales.add_child(btn_vol_sfx)

	btn_idioma = _boton(IdiomaValle.t("MENU_IDIOMA", "Idioma: Español (AR)"))
	btn_idioma.name = "BtnIdioma"
	btn_idioma.custom_minimum_size = Vector2(260.0, 32.0)
	btn_idioma.add_theme_font_size_override("font_size", 14)
	btn_idioma.pressed.connect(_alternar_idioma)
	v_aj.add_child(btn_idioma)

	btn_restaurar = _boton(IdiomaValle.t("MENU_RESTAURAR", "Restaurar respaldo (.bak)"))
	btn_restaurar.name = "BtnRestaurarBak"
	btn_restaurar.custom_minimum_size = Vector2(260.0, 32.0)
	btn_restaurar.add_theme_font_size_override("font_size", 14)
	btn_restaurar.disabled = true
	btn_restaurar.pressed.connect(_al_pulsar_restaurar)
	v_aj.add_child(btn_restaurar)

	# Remapeo interactivo de teclas (CTRL-02 · v5.0.0)
	lbl_controles_tit = Label.new()
	lbl_controles_tit.name = "LblControlesTit"
	lbl_controles_tit.text = IdiomaValle.t("MENU_CONTROLES_TIT", "ATAJOS DE TECLADO (clic para remapear)")
	lbl_controles_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_controles_tit.add_theme_font_size_override("font_size", 11)
	lbl_controles_tit.add_theme_color_override("font_color", COLOR_RESALTADO)
	v_aj.add_child(lbl_controles_tit)

	var grid_rem := GridContainer.new()
	grid_rem.name = "GridRemapeo"
	grid_rem.columns = 2
	grid_rem.add_theme_constant_override("h_separation", 4)
	grid_rem.add_theme_constant_override("v_separation", 4)
	v_aj.add_child(grid_rem)

	for item_r in ControlesValle.ACCIONES_REMAPEABLES:
		var aid: String = str(item_r["id"])
		var anom: String = str(item_r["nombre"])
		var br := _boton("%s: [%s]" % [anom, ControlesValle.etiqueta_tecla(aid)])
		br.name = "BtnRemap_" + aid
		br.custom_minimum_size = Vector2(126.0, 28.0)
		br.add_theme_font_size_override("font_size", 11)
		br.pressed.connect(_iniciar_escucha_tecla.bind(aid))
		grid_rem.add_child(br)
		btns_remap[aid] = br

	btn_restaurar_controles = _boton(IdiomaValle.t("MENU_RESTAURAR_CONTROLES", "Restaurar controles"))
	btn_restaurar_controles.name = "BtnRestaurarControles"
	btn_restaurar_controles.custom_minimum_size = Vector2(126.0, 28.0)
	btn_restaurar_controles.add_theme_font_size_override("font_size", 11)
	btn_restaurar_controles.pressed.connect(_restaurar_controles_defecto)
	grid_rem.add_child(btn_restaurar_controles)

	lbl_gamepad = Label.new()
	lbl_gamepad.name = "LblGamepadHint"
	lbl_gamepad.text = IdiomaValle.t("MENU_GAMEPAD_HINT", "Teclado/Mouse y Gamepad (Steam Deck) activos · Stick izq: cámara · LB/RB: girar")
	lbl_gamepad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_gamepad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_gamepad.add_theme_font_size_override("font_size", 11)
	lbl_gamepad.add_theme_color_override("font_color", Color("bfe8ff"))
	v_aj.add_child(lbl_gamepad)


func alternar_vista_menu() -> bool:
	modo_chacra_viva = not modo_chacra_viva
	if fondo_portada:
		fondo_portada.visible = not modo_chacra_viva
	if velo_vivo:
		velo_vivo.visible = modo_chacra_viva
	if placa_titulo:
		placa_titulo.visible = modo_chacra_viva
	if btn_vista_menu:
		btn_vista_menu.text = "Ver portada ilustrada" if modo_chacra_viva else "Ver chacra viva"
	return modo_chacra_viva


func sincronizar_ajustes(
	escala: float,
	mov: bool,
	vol: int,
	idioma: String = "",
	vol_mus: int = -1,
	vol_amb: int = -1,
	vol_sfx: int = -1
) -> void:
	escala_ui = clampf(escala, 1.0, 1.5)
	movimiento_reducido = mov
	volumen_pct = clampi(vol, 0, 100)
	if vol_mus >= 0:
		volumen_musica_pct = clampi(vol_mus, 0, 100)
	if vol_amb >= 0:
		volumen_ambiente_pct = clampi(vol_amb, 0, 100)
	if vol_sfx >= 0:
		volumen_sfx_pct = clampi(vol_sfx, 0, 100)
	if not idioma.is_empty():
		idioma_actual = "en" if idioma.to_lower().begins_with("en") else "es"
	aplicar_idioma()


func aplicar_idioma() -> void:
	if btn_continuar:
		btn_continuar.text = IdiomaValle.t("MENU_CONTINUAR", "Continuar")
	if btn_nueva and not _confirmando_nueva:
		btn_nueva.text = IdiomaValle.t("MENU_NUEVA", "Nueva partida")
	if btn_ajustes:
		btn_ajustes.text = IdiomaValle.t("MENU_AJUSTES", "Ajustes")
	if tit_ajustes:
		tit_ajustes.text = IdiomaValle.t("MENU_AJUSTES_TIT", "AJUSTES Y ACCESIBILIDAD")
	if btn_escala:
		btn_escala.text = IdiomaValle.t("MENU_ESCALA", "Escala de texto: %d%%") % int(round(escala_ui * 100.0))
	if btn_mov:
		btn_mov.text = IdiomaValle.t("MENU_MOV_SI", "Movimiento reducido: Sí") if movimiento_reducido else IdiomaValle.t("MENU_MOV_NO", "Movimiento reducido: No")
	if btn_vol:
		btn_vol.text = IdiomaValle.t("MENU_AUDIO_SILENCIO", "Audio: Silencio") if volumen_pct == 0 else (IdiomaValle.t("MENU_AUDIO", "Audio: %d%%") % volumen_pct)
	if btn_vol_musica:
		btn_vol_musica.text = IdiomaValle.t("MENU_VOL_MUSICA", "Música: %d%%") % volumen_musica_pct
	if btn_vol_ambiente:
		btn_vol_ambiente.text = IdiomaValle.t("MENU_VOL_AMBIENTE", "Ambiente: %d%%") % volumen_ambiente_pct
	if btn_vol_sfx:
		btn_vol_sfx.text = IdiomaValle.t("MENU_VOL_SFX", "Efectos: %d%%") % volumen_sfx_pct
	if btn_idioma:
		btn_idioma.text = IdiomaValle.t("MENU_IDIOMA", "Idioma: Español (AR)")
	if btn_restaurar and not _confirmando_restaurar:
		btn_restaurar.text = IdiomaValle.t("MENU_RESTAURAR", "Restaurar respaldo (.bak)")
	if lbl_controles_tit:
		lbl_controles_tit.text = IdiomaValle.t("MENU_CONTROLES_TIT", "ATAJOS DE TECLADO (clic para remapear)")
	if btn_restaurar_controles:
		btn_restaurar_controles.text = IdiomaValle.t("MENU_RESTAURAR_CONTROLES", "Restaurar controles")
	_refrescar_botones_remapeo()
	if btn_vista_menu:
		btn_vista_menu.text = IdiomaValle.t("MENU_VER_PORTADA", "Ver portada ilustrada") if modo_chacra_viva else IdiomaValle.t("MENU_VER_CHACRA", "Ver chacra viva")
	if lbl_gamepad:
		lbl_gamepad.text = IdiomaValle.t("MENU_GAMEPAD_HINT", "Teclado/Mouse y Gamepad (Steam Deck) activos · Stick izq: cámara · LB/RB: girar")
	if lbl_aviso and not _confirmando_nueva and not _confirmando_restaurar:
		lbl_aviso.text = IdiomaValle.t("APP_SUBTITULO", "La Vuelta · Río Negro · Edición 5.0 · 2.5D HD & PBR")


func _alternar_idioma() -> void:
	idioma_actual = IdiomaValle.alternar_idioma()
	aplicar_idioma()
	idioma_cambiado.emit(idioma_actual)


func configurar_estado(existe_partida: bool, existe_respaldo: bool = false) -> void:
	hay_guardado = existe_partida
	hay_respaldo = existe_respaldo
	_confirmando_nueva = false
	_confirmando_restaurar = false
	btn_continuar.disabled = not hay_guardado
	btn_nueva.text = "Nueva partida"
	if btn_restaurar:
		btn_restaurar.disabled = not hay_respaldo
		btn_restaurar.text = "Restaurar respaldo (.bak)"
	if hay_guardado:
		btn_continuar.grab_focus()
	else:
		btn_nueva.grab_focus()


func _al_pulsar_restaurar() -> void:
	if not hay_respaldo:
		return
	if not _confirmando_restaurar:
		_confirmando_restaurar = true
		btn_restaurar.text = "Confirmar restaurar .bak"
		lbl_aviso.text = "Pulsá otra vez para volver a la copia de respaldo anterior."
		return
	_confirmando_restaurar = false
	btn_restaurar.text = "Restaurar respaldo (.bak)"
	restaurar_respaldo_pulsado.emit()


func _al_pulsar_nueva() -> void:
	if hay_guardado and not _confirmando_nueva:
		_confirmando_nueva = true
		btn_nueva.text = "Confirmar nueva partida"
		lbl_aviso.text = "Pulsá otra vez para iniciar de cero (tu respaldo .bak se conserva)."
		return
	_confirmando_nueva = false
	nueva_partida_pulsado.emit()


func _ciclar_escala() -> void:
	if is_equal_approx(escala_ui, 1.0):
		escala_ui = 1.25
	elif is_equal_approx(escala_ui, 1.25):
		escala_ui = 1.5
	else:
		escala_ui = 1.0
	btn_escala.text = IdiomaValle.t("MENU_ESCALA", "Escala de texto: %d%%") % int(round(escala_ui * 100.0))
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _alternar_movimiento() -> void:
	movimiento_reducido = not movimiento_reducido
	btn_mov.text = IdiomaValle.t("MENU_MOV_SI", "Movimiento reducido: Sí") if movimiento_reducido else IdiomaValle.t("MENU_MOV_NO", "Movimiento reducido: No")
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _ciclar_volumen() -> void:
	if volumen_pct >= 70:
		volumen_pct = 35
	elif volumen_pct > 0:
		volumen_pct = 0
	else:
		volumen_pct = 70
	btn_vol.text = IdiomaValle.t("MENU_AUDIO_SILENCIO", "Audio: Silencio") if volumen_pct == 0 else (IdiomaValle.t("MENU_AUDIO", "Audio: %d%%") % volumen_pct)
	ajustes_cambiados.emit(escala_ui, movimiento_reducido, volumen_pct)


func _siguiente_paso_canal(actual: int) -> int:
	if actual >= 100:
		return 65
	if actual >= 65:
		return 30
	if actual > 0:
		return 0
	return 100


func _ciclar_vol_musica() -> void:
	volumen_musica_pct = _siguiente_paso_canal(volumen_musica_pct)
	aplicar_idioma()
	volumenes_canales_cambiados.emit(volumen_musica_pct, volumen_ambiente_pct, volumen_sfx_pct)


func _ciclar_vol_ambiente() -> void:
	volumen_ambiente_pct = _siguiente_paso_canal(volumen_ambiente_pct)
	aplicar_idioma()
	volumenes_canales_cambiados.emit(volumen_musica_pct, volumen_ambiente_pct, volumen_sfx_pct)


func _ciclar_vol_sfx() -> void:
	volumen_sfx_pct = _siguiente_paso_canal(volumen_sfx_pct)
	aplicar_idioma()
	volumenes_canales_cambiados.emit(volumen_musica_pct, volumen_ambiente_pct, volumen_sfx_pct)


func _iniciar_escucha_tecla(accion_id: String) -> void:
	_accion_escuchando = accion_id
	_refrescar_botones_remapeo()


func _refrescar_botones_remapeo() -> void:
	for item_r in ControlesValle.ACCIONES_REMAPEABLES:
		var aid: String = str(item_r["id"])
		var anom: String = str(item_r["nombre"])
		if btns_remap.has(aid):
			var b: Button = btns_remap[aid]
			if _accion_escuchando == aid:
				b.text = "%s: [Pulsá tecla...]" % anom
			else:
				b.text = "%s: [%s]" % [anom, ControlesValle.etiqueta_tecla(aid)]


func _restaurar_controles_defecto() -> void:
	_accion_escuchando = ""
	ControlesValle.restaurar_defecto()
	_refrescar_botones_remapeo()
	controles_cambiados.emit()


func _input(event: InputEvent) -> void:
	if not visible or _accion_escuchando.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = int(event.keycode)
		if kc == KEY_ESCAPE:
			_accion_escuchando = ""
			_refrescar_botones_remapeo()
		elif ControlesValle.remapear_tecla(_accion_escuchando, kc):
			_accion_escuchando = ""
			_refrescar_botones_remapeo()
			controles_cambiados.emit()
		get_viewport().set_input_as_handled()


func _boton(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(260.0, 44.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", COLOR_CREMA)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("7a7b80"))
	b.add_theme_stylebox_override("normal", _estilo(Color("2e3034"), Color("c89f54"), 8))
	b.add_theme_stylebox_override("hover", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("pressed", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("focus", _estilo(COLOR_SELECCION, COLOR_RESALTADO, 8))
	b.add_theme_stylebox_override("disabled", _estilo(Color("1e1f22"), Color("44454a"), 8))
	return b


func _estilo(fondo: Color, borde: Color, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = 2
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_left = radio
	s.corner_radius_bottom_right = radio
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s
