extends SceneTree

## Prueba automatizada de v0.4.0 (Expansión visual, audio, estaciones y Mapa/Tambo):
## - Audio criollo WAV cargado (música + 4 sfx) y ajuste de volumen 70% -> 35% -> 0%.
## - Sprites direccionales (N/S/E/O) del protagonista y sprites estacionales + álamos.
## - Cambio de las 4 estaciones australes conservando progreso y reservas intactos.
## - Tambo Holando Argentino (La Espiga): 4 fardos + 4 agua -> 8 leches en 4 h (14400 s),
##   remito regional y persistencia v6.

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

	# Verificar filtro *.wav en export_presets.cfg
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert(cfg.find("*.wav") != -1)

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 1. Audio cargado y control de volumen en Ajustes
	assert(a.audio_valle != null and a.audio_valle.tiene_recursos_cargados())
	assert(a.volumen_audio_actual == 70)
	a.menu_inicio._ciclar_volumen()
	assert(a.volumen_audio_actual == 35)
	a.menu_inicio._ciclar_volumen()
	assert(a.volumen_audio_actual == 0)

	# 2. Sprites de 4 direcciones y 4 estaciones + álamos cargados
	for d_id in ["n", "s", "e", "o"]:
		assert(a.mundo.protagonista._tex_dirs.has(d_id))
	for est in ["primavera", "verano", "otono", "invierno"]:
		assert(a.mundo._spr("tree_" + est) != null)
	for est_p in ["verano", "otono", "invierno"]:
		assert(a.mundo._spr("terrain_grass_" + est_p) != null)

	# 3. Cambio de estaciones conserva progreso de siembra y saldo
	a.pulsar("sembrar")
	var cosecha_prev: int = int(a.modelo.d.cosecha)
	assert(a.modelo.cambiar_estacion() == "verano")
	assert(a.modelo.cambiar_estacion() == "otono")
	a.actualizar()
	assert(a.mundo.estacion_actual == "otono")
	assert(a.modelo.d.cosecha == cosecha_prev and a.modelo.d.semillas == 3)

	# 4. Cadena Tambo Holando Argentino (4 fardos + 4 agua -> 8 leches en 14400 s)
	var t0: int = maxi(1000, int(a.modelo.d["ultimo"]) + 1)
	a.modelo.d.pesos = 200
	a.modelo.sincronizar_espejos()
	assert(a.modelo.habilitar_tambo(t0)) # -$R 120 -> $R 80
	assert(a.modelo.comprar_fardos(4, t0)) # -$R 16 -> $R 64
	assert(a.modelo.d.inv["fardo"] == 4)
	assert(a.modelo.iniciar_ordene(t0))
	assert(a.modelo.d.inv["fardo"] == 0 and a.modelo.d.regiones.tambo_activo)
	a.modelo.avanzar(t0 + 14399)
	assert(a.modelo.d.inv["leche"] == 0)
	a.modelo.avanzar(t0 + 14400) # +14400 s (4 horas)
	assert(a.modelo.d.inv["leche"] == 8 and not a.modelo.d.regiones.tambo_activo)
	assert(a.modelo.despachar_leche_regional(8, t0 + 14400)) # +$R 80 -> $R 144
	assert(a.modelo.d.inv["leche"] == 0 and a.modelo.d.pesos == 144)

	# 5. Persistencia v6 conserva estación Otoño y tambo habilitado
	assert(a.guardar())
	a.free()
	var b = escena.instantiate()
	root.add_child(b)
	assert(b.modelo.d.regiones.estacion == "otono" and b.modelo.d.regiones.tambo_habilitado)
	assert(b.mundo.estacion_actual == "otono")
	b.free()

	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("EXPANSION OK")
	quit()
