extends SceneTree

## Prueba automatizada de v1.1.0:
## - Fiesta de la Acequia (604800 s / 7 días): 3 hitos únicos, 100 pts -> medalla al vencer.
## - Copa Nacional de Productores (86400 s / 24 h): aportes sin premio en $R, cierre con récord histórico.
## - Clima visual del Valle (despejado -> brisa -> lluvia -> helada) y persistencia en guardado v8.
## - Login HTTP en PanelConectado actualizando token_remoto sin alterar saldo local + presets multiplataforma.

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

	# 1. Presets multiplataforma en export_presets.cfg (Windows, Linux, macOS)
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert(cfg.find("platform=\"Linux\"") != -1 and cfg.find("platform=\"macOS\"") != -1)

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 2. Clima del Valle y encabezado
	assert(a.modelo.d.eventos.clima == "despejado")
	assert(a.modelo.cambiar_clima() == "brisa")
	assert(a.modelo.cambiar_clima() == "lluvia")
	a.actualizar()
	assert(a.mundo.clima_actual == "lluvia")
	assert(a.encabezado_izq.text.find("Lluvia mansa") != -1)

	# 3. Fiesta de la Acequia (604800 s) con 3 hitos únicos -> 100 pts -> medalla al cerrar
	var t0: int = maxi(5000, int(a.modelo.d["ultimo"]) + 1)
	a.modelo.d.pesos = 50
	a.modelo.d.inv["harina"] = 4
	a.modelo.d.inv["huevo"] = 4
	a.modelo.d.inv["pan"] = 3
	a.modelo.sincronizar_espejos()

	assert(a.modelo.iniciar_fiesta_acequia(t0))
	assert(not a.modelo.iniciar_fiesta_acequia(t0))
	assert(a.modelo.entregar_hito_acequia("hito_harina", t0)) # +25 pts, +$18 -> $68
	assert(not a.modelo.entregar_hito_acequia("hito_harina", t0)) # no duplicable
	assert(a.modelo.entregar_hito_acequia("hito_huevo", t0))  # +30 pts, +$15 -> $83
	assert(a.modelo.entregar_hito_acequia("hito_pan", t0))    # +45 pts, +$30 -> $113
	assert(int(a.modelo.d.eventos.acequia_puntos) == 100 and a.modelo.d.pesos == 113)
	a.modelo.avanzar(t0 + 604800)
	assert(not bool(a.modelo.d.eventos.acequia_activa) and int(a.modelo.d.eventos.medallas_acequia) == 1)

	# 4. Copa Nacional de Productores (86400 s): aportes sin alterar saldo local + récord al cerrar
	var t1: int = t0 + 604801
	assert(a.modelo.iniciar_copa_nacional(t1))
	assert(a.modelo.aportar_copa_nacional("harina", t1)) # +10 pts
	assert(a.modelo.aportar_copa_nacional("huevo", t1))  # +5 pts
	assert(int(a.modelo.d.eventos.copa_puntos) == 15 and a.modelo.d.pesos == 113)
	a.modelo.avanzar(t1 + 86400)
	assert(not bool(a.modelo.d.eventos.copa_activa))
	assert(int(a.modelo.d.eventos.copa_record) == 15 and int(a.modelo.d.eventos.copa_rondas) == 1)

	# 5. PanelEventos y PanelConectado con login/token HTTP sin afectar saldo local
	a.alternar_panel_eventos(true)
	assert(a.panel_eventos.visible)
	a.alternar_panel_conectado(true)
	assert(not a.panel_eventos.visible and a.panel_conectado.visible)
	a.panel_conectado.configurar_modo_remoto(true, "http://127.0.0.1:8765")
	assert(a.panel_conectado._fila_auth.visible)
	a.panel_conectado._al_recibir_http({
		"ok": true,
		"token": "tok_sesion_nueva_abc",
		"revision": 1,
		"cuenta": {"alias": "Chacra Sur", "pesos": 120, "revision": 1, "comision_resto": 0, "plazas": {"valle": {"harina": 10}}},
	})
	assert(a.panel_conectado.token_remoto == "tok_sesion_nueva_abc")
	assert(a.modelo.d.pesos == 113)
	a.panel_conectado.configurar_modo_remoto(false)

	# 6. Persistencia v8 conserva clima, medalla de Acequia y récord de Copa
	assert(a.guardar())
	a.free()
	var b = escena.instantiate()
	root.add_child(b)
	assert(b.modelo.d.eventos.clima == "lluvia")
	assert(int(b.modelo.d.eventos.medallas_acequia) == 1)
	assert(int(b.modelo.d.eventos.copa_record) == 15)
	assert(b.mundo.clima_actual == "lluvia")
	b.free()

	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("EVENTOS_V11 OK")
	quit()
