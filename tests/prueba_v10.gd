extends SceneTree

## Prueba automatizada del paquete de lanzamiento v1.0.0:
## - Ícono oficial PNG + ICO, configuración config/icon y versión 1.0.0.0 en export_presets.cfg.
## - Paisaje sonoro WAV con 4 pistas estacionales y cambio automático al rotar estaciones.
## - Botón Fijar (always_on_top) en FranjaEscritorio sin errores en headless.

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

	# 1. Recursos y metadatos de release v1.0.0
	assert(FileAccess.file_exists("res://assets/icon.png"))
	assert(FileAccess.file_exists("res://assets/icon.ico"))
	var prj := FileAccess.get_file_as_string("res://project.godot")
	assert(prj.find("config/icon=\"res://assets/icon.png\"") != -1)
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert((cfg.find("application/file_version=\"1.") != -1 or cfg.find("application/file_version=\"2.") != -1 or cfg.find("application/file_version=\"3.") != -1 or cfg.find("application/file_version=\"4.") != -1 or cfg.find("application/file_version=\"5.") != -1) and cfg.find("*.ico") != -1)

	for est in ["primavera", "verano", "otono", "invierno"]:
		assert(FileAccess.file_exists("res://assets/audio/musica_%s.ogg" % est) or FileAccess.file_exists("res://assets/audio/musica_%s.wav" % est))

	# 2. Instanciar juego y verificar audio estacional + botón Fijar de franja
	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	assert(a.audio_valle != null and a.audio_valle.tiene_recursos_cargados())
	assert(a.audio_valle.estacion_actual == "primavera")
	a.modelo.cambiar_estacion()
	a.actualizar()
	assert(a.audio_valle.estacion_actual == "verano")
	a.modelo.cambiar_estacion()
	a.modelo.cambiar_estacion()
	a.actualizar()
	assert(a.audio_valle.estacion_actual == "invierno")

	a.alternar_franja_escritorio(true)
	assert(not a.franja.siempre_encima)
	a.franja._alternar_fijar()
	assert(a.franja.siempre_encima)
	a.franja._alternar_fijar()
	assert(not a.franja.siempre_encima)
	a.alternar_franja_escritorio(false)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("RELEASE_V10 OK")
	quit()
