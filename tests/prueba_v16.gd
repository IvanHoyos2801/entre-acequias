extends SceneTree

## Prueba automatizada de v1.6.0:
## - Ciclo de iluminación del día (mediodía -> atardecer -> noche -> mañana) con tecla L.
## - Notificaciones Toast no intrusivas (mouse_filter == IGNORE) y disparo automático al desbloquear logros.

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

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 1. Ciclo de iluminación del día vía tecla L
	assert(a.mundo.franja_horaria == "mediodia")
	assert(a.procesar_atajo_tecla(KEY_L) and a.mundo.franja_horaria == "atardecer")
	assert(a.panel_toast.visible and a.panel_toast.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(a.lbl_toast.text.find("Atardecer") != -1)
	assert(a.procesar_atajo_tecla(KEY_L) and a.mundo.franja_horaria == "noche")
	assert(a.procesar_atajo_tecla(KEY_L) and a.mundo.franja_horaria == "manana")
	assert(a.procesar_atajo_tecla(KEY_L) and a.mundo.franja_horaria == "mediodia")

	# 2. Toast automático al desbloquear un Logro del Valle + expiración por delta
	a.panel_toast.visible = false
	a.toast_restante = 0.0
	a.pulsar("sembrar") # desbloquea Primera Espiga
	assert(a.panel_toast.visible and a.lbl_toast.text.find("Primera Espiga") != -1)
	a._process(5.0)
	assert(not a.panel_toast.visible)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("AMBIENTE_TOAST_V16 OK")
	quit()
