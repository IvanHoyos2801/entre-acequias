extends SceneTree

## Prueba automatizada de v1.4.0:
## - Banco de audio ampliado a 11 WAV (incluyendo sfx_agua y sfx_exito).
## - Guía interactiva contextual ("Primeros Pasos en La Vuelta") 1/5 -> 4/5 y ocultamiento manual.
## - Restauración segura de respaldo (.bak) desde MenuInicio con doble confirmación.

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

	assert(FileAccess.file_exists("res://assets/audio/sfx_agua.wav"))
	assert(FileAccess.file_exists("res://assets/audio/sfx_exito.wav"))

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 1. Audio con 6 SFX + 4 músicas estacionales
	assert(a.audio_valle.tiene_recursos_cargados())

	# 2. Progresión de guía interactiva contextual
	assert(a.texto_guia_interactiva().find("Guía 1/5") != -1)
	assert(a.panel_guia.visible)
	a.pulsar("sembrar")
	assert(a.texto_guia_interactiva().find("Guía 2/5") != -1)
	a.modelo.d.inv["harina"] = 2
	a.modelo.sincronizar_espejos()
	assert(a.texto_guia_interactiva().find("Guía 3/5") != -1)
	a.modelo.d.pedido = false
	a.modelo.d.entregas["club_pan"] = true
	a.modelo.sincronizar_espejos()
	assert(a.texto_guia_interactiva().find("Guía 4/5") != -1)
	a.guia_oculta = true
	a.actualizar()
	assert(not a.panel_guia.visible)

	# 3. Restaurar copia de respaldo (.bak) desde MenuInicio con doble confirmación
	a.modelo.d.pesos = 55
	a.modelo.sincronizar_espejos()
	assert(a.guardar()) # escribe la_chacra_v2.dat con pesos=55
	a.modelo.d.pesos = 199
	a.modelo.sincronizar_espejos()
	assert(a.guardar()) # rota pesos=55 a .bak y deja pesos=199 en actual
	assert(FileAccess.file_exists(GuardadoScript.RUTA_RESPALDO))

	a.mostrar_menu_inicio()
	assert(not a.menu_inicio.btn_restaurar.disabled)
	a.menu_inicio._al_pulsar_restaurar() # 1er clic pide confirmación
	assert(a.menu_inicio.visible and a.modelo.d.pesos == 199)
	a.menu_inicio._al_pulsar_restaurar() # 2do clic restaura .bak
	assert(not a.menu_inicio.visible and a.modelo.d.pesos == 55)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("GUIA_RESPALDO_V14 OK")
	quit()
