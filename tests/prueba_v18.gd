extends SceneTree

## Prueba automatizada de v1.8.0:
## - Configuración ETC2 ASTC para exportación macOS universal en project.godot y export_presets.cfg.
## - Lienzo visual del Mapa de Argentina en PanelMapaRegional con los 6 pines interactivos.
## - Resumen de Patrimonio estimado y estadísticas económicas en PanelAyudaDiario.

const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))

	# 1. Soporte ETC2 ASTC para macOS universal
	var prj := FileAccess.get_file_as_string("res://project.godot")
	assert(prj.find("import_etc2_astc=true") != -1)
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert(cfg.find("texture_format/etc2_astc=true") != -1)

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 2. Mapa visual interactivo de Argentina (6 pines)
	a.alternar_panel_mapa(true)
	assert(a.panel_mapa._lienzo_mapa != null)
	assert(PanelMapaRegional.PINES_MAPA.size() == 6)
	a.panel_mapa.seleccionar_region("noa")
	assert(a.panel_mapa._region_vista == "noa" and a.panel_mapa._caja_puesto.visible)
	a.panel_mapa.seleccionar_region("pampa")
	assert(a.panel_mapa._region_vista == "pampa" and a.panel_mapa._caja_tambo.visible)

	# 3. Resumen de Patrimonio estimado (libres + stock galpón + leche + puesto regional)
	a.modelo.d.pesos = 300
	a.modelo.d.inv["harina"] = 2 # 2 * 10 = 20
	a.modelo.d.inv["leche"] = 4  # 4 * 10 = 40
	a.modelo.d.regiones["tambo_habilitado"] = true
	a.modelo.d.regiones["puestos"]["patagonia"]["habilitado"] = true
	a.modelo.d.regiones["puestos"]["patagonia"]["stock"] = 4 # 4*15 - 6 = 54
	a.modelo.sincronizar_espejos()
	var pat: String = SistemaLogros.resumen_patrimonio(a.modelo)
	assert(pat.find("$R 414") != -1 and pat.find("Puestos: 2/5") != -1)
	a.alternar_panel_ayuda(true)
	assert(a.panel_ayuda._lbl_patrimonio.text.find("$R 414") != -1)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("MAPA_VISUAL_MACOS_V18 OK")
	quit()
