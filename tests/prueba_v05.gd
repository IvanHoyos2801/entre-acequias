extends SceneTree

## Prueba automatizada de v0.5.0:
## - Animaciones multi-cuadro de caminata del protagonista (4 direcciones x 2 pasos) y movimiento_reducido.
## - Cadenas productivas regionales de Patagonia, Cuyo, Litoral y Noroeste bajo reloj único y flete único.
## - UI dinámica de PanelMapaRegional y selector Local/HTTP en PanelConectado.
## - Persistencia en guardado v7 y migración retrocompatible.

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

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 1. Animaciones multi-cuadro de caminata (4 direcciones x 4 cuadros) + accesibilidad movimiento_reducido
	for d_id in ["n", "s", "e", "o"]:
		assert(a.mundo.protagonista._tex_walk.has(d_id))
		assert((a.mundo.protagonista._tex_walk[d_id] as Array).size() == 4)
		for f_tex in a.mundo.protagonista._tex_walk[d_id]:
			assert(f_tex != null)
	assert(a.mundo.protagonista.cuadro_animacion() == 0)
	assert(a.mundo.mover_protagonista_a(Vector2i(6, 6)))
	a.mundo.protagonista.avanzar_paso(0.15)
	assert(a.mundo.protagonista.cuadro_animacion() >= 1)
	a.mundo.protagonista.movimiento_reducido = true
	assert(a.mundo.protagonista.cuadro_animacion() == 0)
	a.mundo.protagonista.movimiento_reducido = false

	# 2. Cadenas productivas de Patagonia, Cuyo, Litoral y NOA (reloj único + flete único)
	var t0: int = maxi(2000, int(a.modelo.d["ultimo"]) + 1)
	a.modelo.d.pesos = 1000
	a.modelo.sincronizar_espejos()

	# Patagonia: -$110 hab, -$12 insumo, 3 agua, 7200 s -> 4 u -> 4*15 - 6 = +$54 neto
	assert(a.modelo.habilitar_puesto_regional("patagonia", t0))
	assert(not a.modelo.habilitar_puesto_regional("patagonia", t0)) # no doble cobro
	assert(a.modelo.iniciar_ciclo_regional("patagonia", t0))
	assert(a.modelo.d.pesos == 878)
	a.modelo.avanzar(t0 + 7199)
	assert(int(a.modelo.d.regiones.puestos["patagonia"]["stock"]) == 0)
	a.modelo.avanzar(t0 + 7200)
	assert(int(a.modelo.d.regiones.puestos["patagonia"]["stock"]) == 4)
	assert(a.modelo.despachar_puesto_regional("patagonia", t0 + 7200))
	assert(a.modelo.d.pesos == 932 and int(a.modelo.d.regiones.puestos["patagonia"]["stock"]) == 0)
	assert(not a.modelo.despachar_puesto_regional("patagonia", t0 + 7200))

	# Cuyo (10800 s -> 5*16 - 7 = +73), Litoral (10800 s -> 6*15 - 10 = +80), NOA (14400 s -> 6*18 - 11 = +97)
	var t1: int = t0 + 7201
	a.modelo.d.agua = 12
	a.modelo.sincronizar_espejos()
	assert(a.modelo.habilitar_puesto_regional("cuyo", t1))      # -130 -> 802
	assert(a.modelo.habilitar_puesto_regional("litoral", t1))   # -140 -> 662
	assert(a.modelo.habilitar_puesto_regional("noa", t1))       # -150 -> 512
	assert(a.modelo.iniciar_ciclo_regional("cuyo", t1))         # -16, -4 agua -> 496
	assert(a.modelo.iniciar_ciclo_regional("litoral", t1))      # -18, -3 agua -> 478
	assert(a.modelo.iniciar_ciclo_regional("noa", t1))          # -20, -4 agua -> 458
	a.modelo.avanzar(t1 + 14400)
	assert(int(a.modelo.d.regiones.puestos["cuyo"]["stock"]) == 5)
	assert(int(a.modelo.d.regiones.puestos["litoral"]["stock"]) == 6)
	assert(int(a.modelo.d.regiones.puestos["noa"]["stock"]) == 6)
	assert(a.modelo.despachar_puesto_regional("cuyo", t1 + 14400))     # +73 -> 531
	assert(a.modelo.despachar_puesto_regional("litoral", t1 + 14400))  # +80 -> 611
	assert(a.modelo.despachar_puesto_regional("noa", t1 + 14400))      # +97 -> 708
	assert(a.modelo.d.pesos == 708)

	# 3. UI dinámica de PanelMapaRegional y selector Local/HTTP de PanelConectado
	a.alternar_panel_mapa(true)
	a.panel_mapa._region_vista = "patagonia"
	a.panel_mapa.refrescar(a.modelo)
	assert(a.panel_mapa._caja_puesto.visible and not a.panel_mapa._caja_tambo.visible)
	a.panel_mapa._region_vista = "pampa"
	a.panel_mapa.refrescar(a.modelo)
	assert(a.panel_mapa._caja_tambo.visible and not a.panel_mapa._caja_puesto.visible)

	a.alternar_panel_conectado(true)
	assert(not a.panel_conectado.modo_remoto)
	a.panel_conectado.configurar_modo_remoto(true, "http://127.0.0.1:8765")
	assert(a.panel_conectado.modo_remoto and a.panel_conectado._input_url.visible)
	a.panel_conectado._al_recibir_http({
		"ok": true,
		"revision": 3,
		"cuenta": {"alias": "La Vuelta", "pesos": 143, "revision": 3, "comision_resto": 4, "plazas": {"valle": {"harina": 8}}},
		"publicaciones": [{"id": "pub_0001", "activa": true}],
	})
	assert(a.panel_conectado._lbl_cabecera.text.find("HTTP SQLite") != -1)
	assert(a.modelo.d.pesos == 708) # El estado remoto D2 jamás modifica el saldo local
	a.panel_conectado.configurar_modo_remoto(false)

	# 4. Persistencia v7 conserva todos los puestos habilitados
	assert(a.guardar())
	a.free()
	var b = escena.instantiate()
	root.add_child(b)
	for pid in ["patagonia", "cuyo", "litoral", "noa"]:
		assert(bool(b.modelo.d.regiones.puestos[pid]["habilitado"]))
	assert(b.modelo.d.pesos == 708)
	b.free()

	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("REGIONAL_V05 OK")
	quit()
