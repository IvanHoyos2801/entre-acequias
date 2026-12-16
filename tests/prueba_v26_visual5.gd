extends SceneTree


func _initialize() -> void:
	# 1. Verificar los 6 nuevos sprites Nivel 5/5 (total 91 PNG en assets/sprites)
	var esperados := {
		"badge_trophy_gold": Vector2i(24, 24),
		"badge_trophy_locked": Vector2i(24, 24),
		"badge_feather": Vector2i(24, 24),
		"badge_compass": Vector2i(24, 24),
		"emblem_valley": Vector2i(64, 64),
		"sparkle_harvest": Vector2i(16, 16),
	}
	for k in esperados:
		var ruta: String = "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite Nivel 5: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and tex.get_size() == Vector2(esperados[k]), "Dimensión inesperada en " + k)

	# 2. Instanciar Inicio.tscn y validar Menú Showcase sobre chacra viva + toggle a portada
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	raiz.mostrar_menu_inicio()
	assert(raiz.menu_inicio.visible and raiz.menu_inicio.modo_chacra_viva, "MenuInicio debe abrir en modo chacra viva")
	assert(raiz.menu_inicio.placa_titulo.visible and not raiz.menu_inicio.fondo_portada.visible, "Placa Showcase visible sobre chacra viva")
	var v_after: bool = raiz.menu_inicio.alternar_vista_menu()
	assert(not v_after and raiz.menu_inicio.fondo_portada.visible and not raiz.menu_inicio.placa_titulo.visible, "Toggle debe mostrar portada.png")
	raiz.menu_inicio.alternar_vista_menu()
	raiz.ocultar_menu_inicio()
	assert(not raiz.menu_inicio.visible)

	# 3. Validar Vitrina visual de 10 Logros y 3 Tarjetas visuales de Fauna en PanelAyudaDiario
	raiz.modelo.d["libreta_fauna"]["tero"] = true
	raiz.modelo.d["libreta_fauna"]["choique"] = false
	raiz.modelo.d["pesos"] = 180
	raiz.alternar_panel_ayuda(true)
	assert(raiz.panel_ayuda._medallas_logros.size() == 10, "Vitrina debe tener 10 medallas de logros")
	assert(raiz.panel_ayuda._tarjetas_fauna.size() == 3, "Libreta visual debe tener 3 tarjetas de fauna")
	var sp_tero: TextureRect = raiz.panel_ayuda._tarjetas_fauna["tero"]["sprite"]
	var sp_ch: TextureRect = raiz.panel_ayuda._tarjetas_fauna["choique"]["sprite"]
	assert(sp_tero.modulate == Color.WHITE, "Tero avistado debe mostrarse iluminado")
	assert(sp_ch.modulate.r < 0.3, "Choique pendiente debe mostrarse en silueta")

	# 4. Validar partículas de celebración y transiciones respetando movimiento_reducido
	raiz.mundo.lanzar_particulas(Vector2i(4, 5), "sembrar")
	raiz.mundo.lanzar_particulas(Vector2i(5, 1), "moneda")
	assert(raiz.mundo.particulas_evento.size() >= 8, "Debe generar partículas de feedback en Terreno")
	assert(raiz.mundo._spr("sparkle_harvest") != null, "Terreno debe cargar sparkle_harvest")

	raiz.aplicar_ajustes(1.0, true, 70, false)
	raiz.alternar_panel_taller(true)
	assert(is_equal_approx(raiz.panel_taller.modulate.a, 1.0), "Con movimiento_reducido el panel debe abrir instantáneo")

	raiz.queue_free()
	await process_frame
	print("ARTE_NIVEL5_V26 OK")
	quit(0)
