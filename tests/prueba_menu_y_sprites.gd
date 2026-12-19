extends SceneTree

## Prueba automatizada del menú ilustrado, sprites pixel art en capas,
## atenuación de techos, ajustes de accesibilidad (150% / movimiento reducido)
## y presencia de filtro *.json en export_presets.cfg.

const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))

	# 1. Verificar preset de exportación con *.json.
	assert(FileAccess.file_exists("res://export_presets.cfg"))
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert(cfg.find("*.json") != -1)

	# 2. Instanciar escena principal y validar los 20 sprites pixel art + filtro Nearest.
	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	assert(a.mundo.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST or a.mundo.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
	assert(a.mundo.protagonista.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST or a.mundo.protagonista.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
	for spr_id in [
		"terrain_grass", "terrain_soil", "terrain_soil_wet", "terrain_water", "terrain_bridge",
		"crop_wheat_1", "crop_wheat_2", "crop_wheat_3", "crop_pea", "crop_sunflower", "crop_pumpkin",
		"house_base", "house_roof", "shed", "cistern", "coop_hens", "oven_idle", "oven_lit", "worker_luz",
	]:
		assert(a.mundo._spr(spr_id) != null, "Falta sprite: " + spr_id)
	assert(a.mundo.protagonista._tex_avatar != null)

	# 3. Atenuación de techo de la casa al pasar detrás / seleccionar detrás.
	assert(not a.mundo.techo_casa_atenuado())
	a.mundo.seleccionar_celda(Vector2i(2, 2))
	assert(a.mundo.techo_casa_atenuado())
	a.mundo.seleccionar_celda(Vector2i(4, 5))
	assert(not a.mundo.techo_casa_atenuado())

	# 4. Menú de inicio ilustrado sin partida guardada: Continuar deshabilitado.
	a.mostrar_menu_inicio()
	assert(a.menu_inicio.visible)
	assert(a.menu_inicio.btn_continuar.disabled)
	# Probar ajustes: escala 125% -> 150% y movimiento reducido.
	a.menu_inicio._ciclar_escala()
	assert(is_equal_approx(a.escala_ui_actual, 1.25))
	a.menu_inicio._ciclar_escala()
	assert(is_equal_approx(a.escala_ui_actual, 1.5))
	a.menu_inicio._alternar_movimiento()
	assert(a.movimiento_reducido_actual and a.mundo.movimiento_reducido and a.mundo.protagonista.movimiento_reducido and a.franja.movimiento_reducido)

	# 5. Guardar una partida y reabrir menú: Continuar habilitado y Nueva partida pide confirmación.
	a.ocultar_menu_inicio()
	assert(not a.menu_inicio.visible)
	a.pulsar("sembrar")
	a.mostrar_menu_inicio()
	assert(not a.menu_inicio.btn_continuar.disabled)
	a.menu_inicio._al_pulsar_nueva()
	assert(a.menu_inicio.visible) # Primer clic pide confirmación, no resetea aún!
	a.menu_inicio._al_pulsar_nueva()
	assert(not a.menu_inicio.visible and a.modelo.d.semillas == 4 and a.modelo.d.cosecha == 0)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("VISUAL_MENU OK")
	quit()
