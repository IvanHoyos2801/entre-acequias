extends SceneTree

## Prueba automatizada de v1.2.0:
## - Persistencia independiente de AjustesUsuario (user://ajustes_usuario.cfg) que sobrevive
##   al cierre/reapertura y a iniciar una Nueva partida.
## - Atajos de teclado (1/2, M, T, E, B, F, F1, Esc) y registro en PanelAyudaDiario.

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

	# 1. Cambiar ajustes y verificar persistencia independiente tras cerrar y reabrir
	a.aplicar_ajustes(1.5, true, 35)
	assert(FileAccess.file_exists(AjustesUsuario.RUTA_AJUSTES))
	a.free()

	var b = escena.instantiate()
	root.add_child(b)
	assert(is_equal_approx(b.escala_ui_actual, 1.5))
	assert(b.movimiento_reducido_actual and b.mundo.movimiento_reducido)
	assert(b.volumen_audio_actual == 35 and b.audio_valle.volumen_pct == 35)
	assert(is_equal_approx(b.menu_inicio.escala_ui, 1.5) and b.menu_inicio.movimiento_reducido and b.menu_inicio.volumen_pct == 35)

	# Nueva partida NO debe borrar las preferencias del jugador
	b._iniciar_nueva_partida_desde_menu()
	assert(is_equal_approx(b.escala_ui_actual, 1.5) and b.volumen_audio_actual == 35)

	# 2. Atajos de teclado y Diario de la Chacra
	assert(b.procesar_atajo_tecla(KEY_2) and b.parcela_activa_idx == 1)
	assert(b.procesar_atajo_tecla(KEY_1) and b.parcela_activa_idx == 0)
	assert(b.procesar_atajo_tecla(KEY_M) and b.panel_mapa.visible)
	assert(b.procesar_atajo_tecla(KEY_ESCAPE) and not b.panel_mapa.visible)
	assert(b.procesar_atajo_tecla(KEY_E) and b.panel_eventos.visible)
	assert(b.procesar_atajo_tecla(KEY_F1) and b.panel_ayuda.visible and not b.panel_eventos.visible)
	b.registrar_diario("Prueba de diario de La Vuelta.")
	assert(b.diario_actividad.size() >= 1)
	assert(b.procesar_atajo_tecla(KEY_ESCAPE) and not b.panel_ayuda.visible)

	b.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("PULIDO_V12 OK")
	quit()
