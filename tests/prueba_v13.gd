extends SceneTree

## Prueba automatizada de v1.3.0:
## - Integridad de los 39 sprites artesanales renovados.
## - Registrador local de métricas del Hito 6 (sin red), resumen en PanelAyudaDiario y exportación JSON.

const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES, RegistroHito6.RUTA_INFORME]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 1. Sprites renovados cargados con dimensiones esperadas
	var h_base: Texture2D = a.mundo._spr("house_base")
	var h_roof: Texture2D = a.mundo._spr("house_roof")
	var shed: Texture2D = a.mundo._spr("shed")
	var tree_ot: Texture2D = a.mundo._spr("tree_otono")
	assert(h_base != null and h_base.get_width() == 192 and h_base.get_height() == 112)
	assert(h_roof != null and h_roof.get_width() == 192 and h_roof.get_height() == 112)
	assert(shed != null and shed.get_width() == 192 and shed.get_height() == 104)
	assert(tree_ot != null and tree_ot.get_width() == 32 and tree_ot.get_height() == 64)

	# 2. Registrador local Hito 6 y exportación JSON
	assert(a.registro_hito6 != null)
	a._pulsar_siembra_ui()
	assert(a.registro_hito6.seg_primera_siembra >= 0)
	a.alternar_panel_mapa(true)
	a.alternar_panel_eventos(true)
	a.alternar_panel_conectado(true)
	assert(a.registro_hito6.abrio_mapa and a.registro_hito6.abrio_eventos and a.registro_hito6.abrio_bolsa_d2)

	a.alternar_panel_ayuda(true)
	assert(a.panel_ayuda._lbl_hito6.text.find("Hito 6") != -1)
	assert(a.registro_hito6.exportar_informe())
	assert(FileAccess.file_exists(RegistroHito6.RUTA_INFORME))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RegistroHito6.RUTA_INFORME))
	assert(typeof(parsed) == TYPE_DICTIONARY and int(parsed["seg_primera_siembra"]) >= 0 and bool(parsed["abrio_mapa"]))

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES, RegistroHito6.RUTA_INFORME]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("ARTE_HITO6_V13 OK")
	quit()
