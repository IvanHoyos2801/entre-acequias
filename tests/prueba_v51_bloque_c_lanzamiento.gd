extends SceneTree

## Suite #60 (v5.1.0 · Bloque C · Lanzamiento Público Real):
## Verifica coherencia final de versión 5.1, exportación, localización ES-AR / EN (Beta),
## y estabilidad del menú + HUD en escalas 100%, 125% y 150%.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Metadatos de export_presets.cfg en v5.1.0.0
	var cfg: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	assert("application/file_version=\"5.1.0.0\"" in cfg, "export_presets.cfg debe declarar file_version 5.1.0.0")
	assert("application/product_version=\"5.1.0.0\"" in cfg, "export_presets.cfg debe declarar product_version 5.1.0.0")

	# 2. Instanciar escena completa y verificar subtítulo 5.1 en ES y EN (Beta)
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	await process_frame

	escena.cambiar_idioma("es", false)
	assert("5.1" in escena.menu_inicio.lbl_aviso.text, "Subtítulo ES debe reflejar 5.1: " + escena.menu_inicio.lbl_aviso.text)
	escena.cambiar_idioma("en", false)
	assert("5.1" in escena.menu_inicio.lbl_aviso.text, "Subtítulo EN debe reflejar 5.1: " + escena.menu_inicio.lbl_aviso.text)
	assert("Beta" in escena.menu_inicio.btn_idioma.text, "Botón idioma EN debe indicar Beta")
	escena.cambiar_idioma("es", false)

	# 3. Verificar cambio limpio entre escalas 100%, 125% y 150% con panel de ajustes contenido dentro del viewport
	escena.mostrar_menu_inicio()
	escena.menu_inicio.panel_ajustes.visible = true
	var vp_sz: Vector2 = escena.menu_inicio.size
	assert(vp_sz.x >= 1200.0 and vp_sz.y >= 700.0, "MenuInicio debe cubrir el lienzo virtual: " + str(vp_sz))
	for esc_ui in [1.0, 1.25, 1.5, 1.0]:
		escena.aplicar_ajustes(esc_ui, false, 70, false)
		await process_frame
		assert(is_equal_approx(escena.escala_ui_actual, esc_ui))
		var r_aj: Rect2 = escena.menu_inicio.panel_ajustes.get_rect()
		assert(r_aj.position.x >= 0.0 and r_aj.position.y >= 0.0 and r_aj.end.x <= vp_sz.x + 1.0 and r_aj.end.y <= vp_sz.y + 1.0, "PanelAjustes fuera de MenuInicio %s en escala %.2f: %s" % [str(vp_sz), esc_ui, str(r_aj)])

	escena.free()
	print("BLOQUE_C_LANZAMIENTO_V51 OK")
	quit(0)
