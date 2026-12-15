extends SceneTree

## Prueba automatizada de v1.5.0:
## - Cuaderno de 10 Logros del Valle determinísticos (sin alterar economía ni guardado v8).
## - Integración visual en PanelAyudaDiario mostrando progreso X/10.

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

	# 1. Estado inicial: 0/10 logros
	var ev0: Dictionary = SistemaLogros.evaluar(a.modelo.d)
	assert(int(ev0["total"]) == 10 and int(ev0["total_ok"]) == 0)

	# 2. Completar hitos y verificar desbloqueo determinístico
	a.pulsar("sembrar") # Primera Espiga
	var ev1: Dictionary = SistemaLogros.evaluar(a.modelo.d)
	assert(bool(ev1["cumplidos"]["primera_espiga"]) and int(ev1["total_ok"]) == 1)

	a.modelo.d.pesos = 800 # Patrón de Estancia (queda en $R 580 tras construir)
	a.modelo.d.pedido = false
	a.modelo.d.entregas["club_pan"] = true # Panadero del Club
	a.modelo.d.entregas["club_huevos"] = true # Pastafrolas
	a.modelo.d.regiones["tambo_habilitado"] = true # Lechero de La Espiga
	a.modelo.d.regiones["puestos"]["patagonia"]["habilitado"] = true # Rutas Federales
	a.modelo.d.eventos["medallas_acequia"] = 1 # Corazón del Valle
	a.modelo.sincronizar_espejos()
	var t0: int = maxi(6000, int(a.modelo.d["ultimo"]) + 1)
	assert(a.modelo.construir_edificio("gallinero", 10, 4, 0, t0)) # Corral en Marcha
	assert(a.modelo.construir_edificio("horno", 10, 7, 0, t0)) # Horno de Barro
	assert(a.modelo.ampliar_cisterna(t0)) # Chacra Mejorada

	var ev_full: Dictionary = SistemaLogros.evaluar(a.modelo.d)
	assert(int(ev_full["total_ok"]) == 10)

	# 3. Visibilidad en PanelAyudaDiario
	a.alternar_panel_ayuda(true)
	assert(a.panel_ayuda._lbl_logros.text.find("LOGROS DEL VALLE (10/10)") != -1)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("LOGROS_RELEASE_V15 OK")
	quit()
