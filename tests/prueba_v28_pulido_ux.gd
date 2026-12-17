extends SceneTree


func _initialize() -> void:
	# 1. Verificar las 4 nuevas variantes esbeltas de álamos (total 95 PNG en assets/sprites)
	for k in ["tree_primavera_b", "tree_verano_b", "tree_otono_b", "tree_invierno_b"]:
		var ruta: String = "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta variante de álamo v2.8: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null and tex.get_size() == Vector2(32, 72), "Dimensión inesperada en " + k)

	# 2. Instanciar Inicio.tscn y validar ScrimModales, geometría sin solapamiento y HUD legible
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	assert(raiz.scrim_modales != null and not raiz.scrim_modales.visible, "ScrimModales debe iniciar oculto")
	raiz.alternar_panel_mapa(true)
	assert(raiz.scrim_modales.visible, "ScrimModales debe activarse al abrir un modal")
	# Verificar que el modal arranca debajo del Toast (y >= 150) y termina arriba del Panel Inferior (y <= 530) en 1280x720
	assert(raiz.panel_mapa.offset_top >= -210.0 and raiz.panel_mapa.offset_bottom <= 168.0, "PanelMapa debe respetar zona segura")
	assert(raiz.panel_toast.offset_bottom <= 146.0, "PanelToast debe permanecer arriba de la zona modal")
	raiz.alternar_panel_mapa(false)
	assert(not raiz.scrim_modales.visible, "ScrimModales debe ocultarse al cerrar el modal")

	# Verificar resumen legible sin abreviaturas crípticas T: A: G: Z:
	assert(raiz.estado.text.contains("Semillas:") and raiz.estado.text.contains("Galpón:"), "Resumen de inventario debe ser legible")

	# Verificar variantes de álamos cargadas en Terreno
	for kb in ["tree_primavera_b", "tree_verano_b", "tree_otono_b", "tree_invierno_b"]:
		assert(raiz.mundo._spr(kb) != null, "Terreno debe cargar " + kb)

	raiz.queue_free()
	await process_frame
	print("PULIDO_VISUAL_UX_V28 OK")
	quit(0)
