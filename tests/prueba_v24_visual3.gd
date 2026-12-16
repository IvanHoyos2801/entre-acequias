extends SceneTree


func _initialize() -> void:
	# 1. Verificar los 12 sprites nuevos de Nivel 3/5 (total 73 sprites en assets/sprites)
	var esperados := {
		"apple_tree_primavera": Vector2i(48, 56),
		"apple_tree_verano": Vector2i(48, 56),
		"apple_tree_otono": Vector2i(48, 56),
		"apple_tree_invierno": Vector2i(48, 56),
		"reeds_bank": Vector2i(28, 28),
		"woodpile_bench": Vector2i(44, 32),
		"hay_bales": Vector2i(44, 30),
		"water_trough": Vector2i(36, 24),
		"icon_clock": Vector2i(20, 20),
		"icon_wrench": Vector2i(20, 20),
		"icon_map": Vector2i(20, 20),
		"icon_market": Vector2i(20, 20),
	}
	for k in esperados:
		var ruta: String = "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite Nivel 3: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and tex.get_size() == Vector2(esperados[k]), "Dimensión inesperada en " + k)

	# 2. Instanciar Inicio.tscn y validar carga en Terreno + íconos HUD + botón rápido de luz
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	for bk in ["planificador", "taller", "mapa", "conectado"]:
		assert(raiz.botones.has(bk) and raiz.botones[bk].icon != null, "Botón HUD sin ícono Nivel 3: " + bk)

	assert(raiz.btn_luz_hud != null, "Debe existir botón rápido de luz en barra superior")
	var txt_antes: String = raiz.btn_luz_hud.text
	raiz.ciclar_luz_dia()
	assert(raiz.btn_luz_hud.text != txt_antes, "Botón rápido de luz debe actualizarse al ciclar franja")

	var mundo: Terreno = raiz.mundo
	for ks in ["apple_tree_primavera", "apple_tree_verano", "apple_tree_otono", "apple_tree_invierno", "reeds_bank", "woodpile_bench", "hay_bales", "water_trough"]:
		assert(mundo._spr(ks) != null, "Terreno debe cargar sprite Nivel 3: " + ks)

	# Verificar redibujo en las 4 estaciones y 4 franjas horarias sin errores
	for est in Terreno.ESTACIONES_VALIDAS:
		mundo.configurar_estacion(est)
		for fr in Terreno.FRANJAS_HORARIAS:
			mundo.configurar_franja_horaria(fr)
			mundo.queue_redraw()
	await process_frame

	raiz.queue_free()
	await process_frame
	print("ARTE_NIVEL3_V24 OK")
	quit(0)
