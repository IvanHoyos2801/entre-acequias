extends SceneTree


func _initialize() -> void:
	# 1. Verificar existencia y dimensiones de los 10 sprites nuevos de Nivel 2/5
	var flora_esperada := {
		"shrub_valley": Vector2i(36, 32),
		"lavender_clump": Vector2i(28, 32),
		"daisy_patch": Vector2i(32, 24),
		"rock_valley": Vector2i(32, 24),
	}
	for k in flora_esperada:
		var ruta: String = "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite flora Nivel 2: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and tex.get_size() == Vector2(flora_esperada[k]), "Tamaño inesperado en " + k)

	var iconos := ["icon_blossom", "icon_coin", "icon_water", "icon_crate", "icon_seed", "icon_hammer"]
	for ic in iconos:
		var ruta_i: String = "res://assets/sprites/%s.png" % ic
		assert(ResourceLoader.exists(ruta_i), "Falta ícono HUD Nivel 2: " + ruta_i)
		var tex_i: Texture2D = load(ruta_i)
		assert(tex_i != null and tex_i.get_size() == Vector2(20, 20), "Ícono debe ser 20x20: " + ic)

	# 2. Instanciar Inicio.tscn y validar HUD con píldoras pixel art + terreno Nivel 2
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	assert(raiz.lbl_hud_pesos.text.begins_with("$R "), "Píldora de pesos debe mostrar saldo")
	assert(raiz.lbl_hud_agua.text.contains("/"), "Píldora de agua debe mostrar actual/máx")
	assert(raiz.lbl_hud_galpon.text.contains("/"), "Píldora de galpón debe mostrar usado/cap")
	assert(raiz.encabezado_der.text.contains("$R ") and raiz.encabezado_der.text.contains("Agua "), "Compatibilidad encabezado_der intacta")
	assert(raiz.botones["sembrar"].icon != null, "Botón sembrar debe tener ícono pixel art")
	raiz.modelo.d["edificios_extra"] = []
	raiz.actualizar()
	assert(raiz.botones["gallinero"].icon != null, "Botón construir gallinero debe tener ícono martillo")

	var mundo: Terreno = raiz.mundo
	assert(mundo != null)
	for kf in flora_esperada:
		assert(mundo._spr(kf) != null, "Terreno debe cargar " + kf)

	# 3. Verificar sombras direccionales por franja horaria y foco inteligente de etiquetas
	mundo.configurar_franja_horaria("manana")
	var s_man: Vector2 = mundo._sombra_dia_datos()["off"]
	mundo.configurar_franja_horaria("atardecer")
	var s_ata: Vector2 = mundo._sombra_dia_datos()["off"]
	assert(s_man.x < 0.0 and s_ata.x > 0.0, "La dirección de sombra debe invertir entre mañana y atardecer")

	mundo.modo_construccion = false
	mundo.celda_hover = Grilla.CELDA_INVALIDA
	mundo.celda_seleccionada = Grilla.CELDA_INVALIDA
	assert(not mundo._celda_en_foco(Terreno.CARTEL_CELDA), "Cartel sin foco no debe saturar con etiqueta flotante")
	mundo.celda_hover = Terreno.CARTEL_CELDA
	assert(mundo._celda_en_foco(Terreno.CARTEL_CELDA), "Cartel en hover debe mostrar etiqueta")
	assert(not mundo._area_en_foco(Vector2i(1, 0), Vector2i(3, 2)), "Casa sin foco debe ocultar etiqueta")
	mundo.celda_seleccionada = Vector2i(2, 1)
	assert(mundo._area_en_foco(Vector2i(1, 0), Vector2i(3, 2)), "Casa seleccionada debe mostrar etiqueta")

	raiz.queue_free()
	await process_frame
	print("ARTE_NIVEL2_V23 OK")
	quit(0)
