extends SceneTree

func _initialize() -> void:
	call_deferred("probar")

func probar() -> void:
	# 1. Verificar los 13 nuevos frames animados de v3.0.0 (108 sprites PNG totales)
	var animados := {
		"terrain_water_2": Vector2i(64, 32),
		"sluice_gate_2": Vector2i(64, 48),
		"coop_hens_2": Vector2i(128, 96),
		"avatar_s_idle": Vector2i(48, 64),
		"avatar_work_1": Vector2i(48, 64),
		"avatar_work_2": Vector2i(48, 64),
		"worker_luz_2": Vector2i(48, 64),
		"worker_malena_2": Vector2i(48, 64),
		"worker_ramiro_2": Vector2i(48, 64),
		"worker_nadia_2": Vector2i(48, 64),
		"fauna_tero_2": Vector2i(32, 32),
		"fauna_hornero_2": Vector2i(36, 44),
		"fauna_choique_2": Vector2i(44, 36),
	}
	for k in animados.keys():
		var ruta := "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite animado v3.0.0: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and Vector2i(tex.get_size()) == animados[k], "Dimensión inesperada en " + k)

	# 2. Instanciar Inicio y verificar animaciones vivas + UX
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)

	# Verificar tooltips y cursor manito en botones HUD
	for bk in ["taller", "mapa", "eventos", "planificador", "conectado", "cartel", "franja", "ayuda"]:
		assert(escena.botones.has(bk), "Falta botón HUD: " + bk)
		var btn: Button = escena.botones[bk]
		assert(not btn.tooltip_text.is_empty(), "Falta tooltip en botón: " + bk)
		assert(btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "Falta cursor manito en: " + bk)

	# Iniciar partida limpia antes de evaluar tooltips de parcela libre y animaciones
	escena._iniciar_nueva_partida_desde_menu()

	# Verificar tooltips contextuales del mundo en Terreno
	assert("Parcela 1" in escena.mundo._texto_tooltip_celda(Vector2i(4, 5)), "Tooltip de parcela libre esperado")
	assert("Casa" in escena.mundo._texto_tooltip_celda(Vector2i(1, 1)), "Tooltip de casa esperado")
	assert("Cartel" in escena.mundo._texto_tooltip_celda(Terreno.CARTEL_CELDA), "Tooltip de cartel esperado")

	# Verificar animación de acción agrícola y rebote elástico al sembrar
	escena.mundo.movimiento_reducido = false
	escena.mundo.protagonista.movimiento_reducido = false
	escena.botones["sembrar"].emit_signal("pressed")
	assert(escena.mundo.protagonista.esta_actuando(), "Protagonista debe ejecutar animación de trabajo al sembrar")
	assert(escena.mundo.rebotes_celda.has(Vector2i(4, 5)), "Parcela sembrada debe activar rebote elástico")

	# Verificar respeto estricto a movimiento_reducido
	escena.mundo.movimiento_reducido = true
	escena.mundo.rebotes_celda.clear()
	escena.mundo.animar_rebote_celda(Vector2i(7, 5))
	assert(not escena.mundo.rebotes_celda.has(Vector2i(7, 5)), "movimiento_reducido debe desactivar rebote")

	escena.free()
	print("ANIM_UX_V30 OK")
	quit(0)
