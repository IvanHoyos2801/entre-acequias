extends SceneTree


func _initialize() -> void:
	# 1. Verificar los 12 nuevos sprites Nivel 4/5 (total 85 PNG en assets/sprites)
	var esperados := {
		"worker_malena": Vector2i(48, 64),
		"worker_ramiro": Vector2i(48, 64),
		"worker_nadia": Vector2i(48, 64),
		"portrait_granjero": Vector2i(48, 48),
		"portrait_luz": Vector2i(48, 48),
		"portrait_malena": Vector2i(48, 48),
		"portrait_ramiro": Vector2i(48, 48),
		"portrait_nadia": Vector2i(48, 48),
		"icon_spring": Vector2i(20, 20),
		"icon_summer": Vector2i(20, 20),
		"icon_autumn": Vector2i(20, 20),
		"icon_winter": Vector2i(20, 20),
	}
	for k in esperados:
		var ruta: String = "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite Nivel 4: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and tex.get_size() == Vector2(esperados[k]), "Dimensión inesperada en " + k)

	# 2. Verificar existencia y carga de ambos shaders Web-safe
	for sh_ruta in ["res://assets/shaders/luz_valle.gdshader", "res://assets/shaders/brisa_foliaje.gdshader"]:
		assert(ResourceLoader.exists(sh_ruta), "Falta shader Nivel 4: " + sh_ruta)
		var sh: Shader = load(sh_ruta)
		assert(sh != null, "No se pudo cargar shader: " + sh_ruta)

	# 3. Instanciar Inicio.tscn y verificar CapaAtmosfera, retrato HUD, emblema estacional, equipo y PanelTaller
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	assert(raiz.capa_atmosfera != null and raiz.capa_atmosfera.material is ShaderMaterial, "CapaAtmosfera debe tener ShaderMaterial")
	assert(raiz.capa_atmosfera.mouse_filter == Control.MOUSE_FILTER_IGNORE, "CapaAtmosfera no debe interceptar clics")
	assert(raiz.retrato_hud != null and raiz.retrato_hud.texture != null, "Panel inferior debe mostrar retrato pixel art")
	assert(raiz.ico_estacion_hud != null and raiz.ico_estacion_hud.texture != null, "Barra superior debe mostrar emblema estacional")

	# Verificar cambio de retrato contextual y emblema estacional
	raiz.modelo.d["regiones"]["estacion"] = "otono"
	raiz.seleccion_actual = "molino"
	raiz.modelo.d["luz"] = false
	raiz.actualizar()
	assert(raiz.ico_estacion_hud.texture.resource_path.ends_with("icon_autumn.png"), "Emblema debe cambiar a icon_autumn")
	assert(raiz.retrato_hud.texture.resource_path.ends_with("portrait_ramiro.png"), "Retrato en molino debe cambiar a Ramiro")

	# Verificar respeto de movimiento_reducido en el shader
	raiz.aplicar_ajustes(1.0, true, 70, false)
	var mat: ShaderMaterial = raiz.capa_atmosfera.material
	assert(is_equal_approx(float(mat.get_shader_parameter("velocidad_anim")), 0.0), "velocidad_anim del shader debe ser 0 con movimiento_reducido")

	# Verificar tarjetas con retratos en PanelTaller -> Equipo
	raiz.alternar_panel_taller(true)
	raiz.panel_taller.seleccionar_pestana(2)
	for tid in ["luz", "malena", "ramiro", "nadia"]:
		assert(raiz.panel_taller._tarjetas_equipo.has(tid), "Falta tarjeta de equipo para " + tid)
		var tr_p: TextureRect = raiz.panel_taller._tarjetas_equipo[tid]["retrato"]
		assert(tr_p != null and tr_p.texture != null, "Retrato faltante en PanelTaller para " + tid)

	# Verificar equipo visible en Terreno cuando prestaron servicio
	for tid_w in ["malena", "ramiro", "nadia"]:
		assert(raiz.mundo._spr("worker_" + tid_w) != null, "Terreno debe cargar sprite worker_" + tid_w)
		raiz.modelo.d["equipo"]["trabajadores"][tid_w]["servicios_totales"] = 1
	raiz.actualizar()
	assert((raiz.mundo.estado_vista["equipo_visibles"] as Array).size() == 3, "Los 3 trabajadores activos deben pasarse a Terreno")

	raiz.queue_free()
	await process_frame
	print("ARTE_NIVEL4_V25 OK")
	quit(0)
