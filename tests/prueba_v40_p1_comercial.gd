extends SceneTree

## Suite v4.0.0 (Bloque P1 · Estándar Comercial Steam / itch.io / Steam Deck):
## Verifica:
## 1. Localización ES-AR / EN real en TranslationServer + cambio en caliente en Menú, HUD, Taller y Guía.
## 2. InputMap con 21 acciones semánticas (Teclado + Gamepad / Steam Deck) y remapeo persistente.
## 3. Datos comerciales unificados en res://data/comercial_v4.json.
## 4. OnboardingValle progresivo (pasos 1..5 -> 0) y botón de privacidad/eliminación de cuenta D2.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	# 1. Localización ES/EN en TranslationServer
	var locs: PackedStringArray = TranslationServer.get_loaded_locales()
	assert(locs.has("es") and locs.has("en"), "TranslationServer debe tener locales es y en: %s" % str(locs))
	assert(IdiomaValle.total_claves() >= 50, "Debe haber >= 50 claves de traducción")

	escena.cambiar_idioma("en", false)
	assert(IdiomaValle.obtener_idioma() == "en")
	assert(escena.menu_inicio.btn_continuar.text == "Continue", "Menú debe traducirse a inglés")
	assert((escena.botones["taller"] as Button).text == "Workshop", "HUD Taller debe traducirse a Workshop")
	assert((escena.botones["mapa"] as Button).text == "Map", "HUD Mapa debe traducirse a Map")
	assert(escena.panel_taller._tabs.get_tab_title(0) == "Oven & Upgrades", "Tab 0 Taller en inglés")
	assert("Guide 1/5" in escena.texto_guia_interactiva(), "Guía debe traducirse a inglés")

	escena.cambiar_idioma("es", false)
	assert(IdiomaValle.obtener_idioma() == "es")
	assert(escena.menu_inicio.btn_continuar.text == "Continuar")
	assert((escena.botones["taller"] as Button).text == "Taller")
	assert("Guía 1/5" in escena.texto_guia_interactiva())

	# Persistencia de idioma y remapeos en AjustesUsuario
	var ruta_aj := "user://test_ajustes_v40.cfg"
	assert(AjustesUsuario.guardar(1.25, true, 50, ruta_aj, "en", {"ea_taller": KEY_U}))
	var aj_c: Dictionary = AjustesUsuario.cargar(ruta_aj)
	assert(str(aj_c["idioma"]) == "en" and int(aj_c["remapeos"].get("ea_taller", 0)) == KEY_U)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_aj))

	# 2. InputMap, Gamepad (Steam Deck) y remapeo en vivo
	assert(InputMap.has_action("ea_cam_izq") and InputMap.has_action("ea_taller") and InputMap.has_action("ea_mapa"))
	assert(ControlesValle.remapear_tecla("ea_taller", KEY_U))
	assert(not escena.panel_taller.visible)
	assert(escena.procesar_atajo_tecla(KEY_U), "Tecla remapeada KEY_U debe abrir Taller")
	assert(escena.panel_taller.visible, "PanelTaller debe haberse abierto con tecla remapeada")
	ControlesValle.restaurar_defecto()
	assert(escena.procesar_atajo_tecla(KEY_T), "KEY_T restaurada debe cerrar Taller")
	assert(not escena.panel_taller.visible)

	# Simulación de Gamepad: X abre Mapa, B lo cierra
	var ev_x := InputEventJoypadButton.new()
	ev_x.button_index = JOY_BUTTON_X
	ev_x.pressed = true
	assert(ControlesValle.accion_para_evento_joypad(ev_x) == "ea_mapa")
	assert(escena.procesar_accion_control("ea_mapa") and escena.panel_mapa.visible)
	var ev_b := InputEventJoypadButton.new()
	ev_b.button_index = JOY_BUTTON_B
	ev_b.pressed = true
	assert(ControlesValle.accion_para_evento_joypad(ev_b) == "ea_cancelar")
	assert(escena.procesar_accion_control("ea_cancelar") and not escena.panel_mapa.visible)

	# 3. Datos comerciales unificados en res://data/comercial_v4.json
	var com: Dictionary = SistemaRelatos.cargar_datos_comerciales()
	assert(int(com.get("version", 0)) == 1 and str(com.get("edicion", "")) == "4.0.0")
	assert((com.get("estaciones_expansion", []) as Array).size() == 2)
	assert((com.get("adornos_plaza", []) as Array).size() == 6)
	assert((com.get("feria_puestos", []) as Array).size() == 3)
	assert((com.get("visitas_requisitos", {}) as Dictionary).size() == 5)

	# 4. OnboardingValle progresivo
	var m = escena.modelo
	assert(OnboardingValle.paso_actual(m.d) == 1 and OnboardingValle.etapa_jugador(m.d) == "inicial")
	m.d["inv"]["harina"] = 2
	assert(OnboardingValle.paso_actual(m.d) == 3 and OnboardingValle.boton_recomendado(m.d) == "entregar")
	m.d["pedido"] = false
	assert(OnboardingValle.paso_actual(m.d) == 4 and OnboardingValle.etapa_jugador(m.d) == "expansion")

	# 5. Botón de privacidad / eliminación de cuenta D2
	var btn_del: Node = escena.panel_conectado.find_child("BtnEliminarCuentaD2", true, false)
	assert(btn_del is Button and not (btn_del as Button).tooltip_text.is_empty(), "Debe existir BtnEliminarCuentaD2 con aviso de privacidad")

	escena.free()
	print("P1_COMERCIAL_V40 OK")
	quit(0)
