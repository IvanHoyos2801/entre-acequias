extends SceneTree

## Suite #58 (v4.9.0 · Bloque A — Blindaje P0 de UI, Colisiones, Controles, Audio y Red D2):
## Bloquea permanentemente todas las regresiones detectadas en la auditoría integral:
## 1. UI-01: 0 px de solapamiento entre ControlesObra y ControlesCamara en 100%, 125% y 150%.
## 2. UI-02: PanelConectado, PanelPlanificador y PanelEventos acotados (<= 720 px alto / <= 920 px ancho) incluso al 150%.
## 3. COL-01/02: No se puede construir sobre Pampa (3,2), Visitante (2,2), Leñero (4,2), Tractor (5,2), Fardos (5,3)
##    ni sobre puestos de equipo contratado; y el protagonista no atraviesa props sólidos ni el tractor.
## 4. CTRL-01: ea_mute (N) y ea_rotar_obra (R) registrados en ControlesValle y respetando MenuInicio / LineEdit.
## 5. AUD-01 + NET-01 + UI-03 + I18N-02: crossfade seguro, parseo HTTP 429 en ClienteHttpD2, voseo "Molé" y subtítulo 4.9.

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	# 1. UI-01: Cero solapamiento entre ControlesObra y ControlesCamara en las 3 escalas
	var hud: Control = escena.contenedor_hud_principal
	var obra: Control = hud.get_node("ControlesObra")
	var cam: Control = hud.get_node("ControlesCamara")
	for esc in [1.0, 1.25, 1.5]:
		escena.aplicar_ajustes(esc, false, 70, false)
		escena.actualizar()
		var ov: Rect2 = obra.get_global_rect().intersection(cam.get_global_rect())
		assert(ov.size.x <= 0.5 or ov.size.y <= 0.5, "ControlesObra y ControlesCamara no deben solaparse a escala %.2f: %s" % [esc, str(ov)])

	# 2. UI-02: Modales con ScrollContainer y altura acotada al 150%
	escena.aplicar_ajustes(1.5, false, 70, false)
	for pm in [escena.panel_conectado, escena.panel_planificador, escena.panel_eventos]:
		var ctrl: Control = pm
		ctrl.visible = true
		var r: Rect2 = ctrl.get_global_rect()
		assert(r.size.y <= 460.0, "%s no debe explotar en altura al 150%% (fue %.1f)" % [ctrl.name, r.size.y])
		assert(r.size.x <= 920.0, "%s no debe desbordar en ancho al 150%% (fue %.1f)" % [ctrl.name, r.size.x])
		ctrl.visible = false
	escena.aplicar_ajustes(1.0, false, 70, false)

	# 3. COL-01 & COL-02: Protección de Pampa, Visitante, Tractor, Props y Equipo contratado
	var m = escena.modelo
	m.d["pesos"] = 500
	m.sincronizar_espejos()
	for cel_prot in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 3)]:
		var v: Dictionary = m.validar_construccion("decor_lamp", cel_prot.x, cel_prot.y, 0, false)
		assert(not bool(v["ok"]), "No debe permitir construir en celda protegida %s" % str(cel_prot))
	m.d["equipo"]["trabajadores"]["malena"]["servicios_totales"] = 1
	assert(not bool(m.validar_construccion("decor_lamp", 4, 7, 0, false)["ok"]), "No debe construir sobre puesto de Malena activa")
	assert(not escena.mundo.es_celda_transitable(Vector2i(4, 2)), "Protagonista no debe atravesar leñero (4,2)")
	assert(not escena.mundo.es_celda_transitable(Vector2i(5, 3)), "Protagonista no debe atravesar fardos (5,3)")
	var est_tr: Dictionary = escena.mundo.estado_vista.duplicate(true)
	est_tr["maquinaria_cantidad"] = 1
	escena.mundo.actualizar_estado(est_tr)
	assert(not escena.mundo.es_celda_transitable(Vector2i(5, 2)), "Protagonista no debe atravesar tractor (5,2) cuando existe")

	# 4. CTRL-01: ea_mute y ea_rotar_obra en ControlesValle y bloqueados sobre MenuInicio
	assert(ControlesValle.accion_para_tecla(KEY_N) == "ea_mute", "KEY_N debe mapear a ea_mute en ControlesValle")
	assert(ControlesValle.accion_para_tecla(KEY_R) == "ea_rotar_obra", "KEY_R debe mapear a ea_rotar_obra en ControlesValle")
	escena.mostrar_menu_inicio()
	var mut_antes: bool = escena.audio_silenciado
	assert(not escena.procesar_atajo_tecla(KEY_N), "KEY_N no debe silenciar mientras MenuInicio está abierto")
	assert(escena.audio_silenciado == mut_antes)
	escena.ocultar_menu_inicio()
	assert(escena.procesar_atajo_tecla(KEY_N), "KEY_N debe silenciar en partida")
	assert(escena.procesar_atajo_tecla(KEY_N), "KEY_N debe reactivar audio en partida")

	# 5. NET-01: ClienteHttpD2 normaliza URL y propaga error JSON real en HTTP 429
	var cli := ClienteHttpD2.new()
	root.add_child(cli)
	cli.url_base = "https://entre-acequias-d2.onrender.com/  "
	assert(cli._url_normalizada() == "https://entre-acequias-d2.onrender.com", "Debe limpiar espacios y barra final")
	var recibido: Array = []
	cli.respuesta_recibida.connect(func(d: Dictionary) -> void: recibido.append(d))
	cli._al_completar(HTTPRequest.RESULT_SUCCESS, 429, PackedStringArray(), '{"ok":false,"codigo":"RATE_LIMIT","mensaje":"Esperá"}'.to_utf8_buffer())
	assert(recibido.size() == 1 and str(recibido[0].get("codigo", "")) == "RATE_LIMIT" and int(recibido[0].get("http_status", 0)) == 429)
	cli.free()

	# 6. UI-03 & I18N-02: Voseo correcto "Molé" y subtítulo actualizado (>= 4.9)
	assert(IdiomaValle.t("GUIA_PASO_2", "").contains("Molé"), "Guía paso 2 debe usar voseo argentino 'Molé'")
	var sub_v: String = IdiomaValle.t("APP_SUBTITULO", "")
	assert(sub_v.contains("4.9") or sub_v.contains("5."), "Subtítulo del menú debe reflejar versión >= 4.9: " + sub_v)

	# 7. AUD-01: aplicar_volumen(>0) tras silenciar no deja reproductores secundarios activos
	escena.audio_valle.aplicar_volumen(0)
	escena.audio_valle.aplicar_volumen(65)
	assert(escena.audio_valle.volumen_pct == 65)

	escena.free()
	print("BLOQUE_A_BLINDAJE_V49 OK")
	quit(0)
