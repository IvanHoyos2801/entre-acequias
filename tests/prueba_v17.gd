extends SceneTree

## Prueba automatizada de v1.7.0:
## - Sprite tractor.png (40 sprites) y visibilidad del tractor al poseer maquinaria.
## - Textos flotantes animados en Terreno y expiración con _process().
## - Resumen exacto de regreso offline tras ausencia (>= 60 s).
## - Preset Web HTML5 sin hilos (variant/thread_support=false) para GitHub Pages.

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

	# 1. Preset Web single-thread en export_presets.cfg
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert(cfg.find("platform=\"Web\"") != -1 and cfg.find("variant/thread_support=false") != -1)

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# 2. Tractor sprite cargado y estado de maquinaria pasado a Terreno tras 1er servicio
	assert(a.mundo._spr("tractor") != null)
	a.modelo.d.pesos = 500
	a.modelo.sincronizar_espejos()
	var t0: int = maxi(5000, int(a.modelo.d["ultimo"]) + 1)
	var r_m: Dictionary = a.modelo.usar_maquinaria("surco", 55, t0)
	assert(bool(r_m["ok"]))
	a.actualizar()
	assert(int(a.mundo.estado_vista.get("maquinaria_cantidad", 0)) >= 1)

	# 3. Textos flotantes en Terreno y limpieza automática por delta
	a.mundo.lanzar_texto_flotante(Vector2i(4, 5), "+4 trigo")
	assert(a.mundo.textos_flotantes.size() == 1)
	a.mundo._process(2.0)
	assert(a.mundo.textos_flotantes.is_empty())

	# 4. Resumen de regreso offline exacto (2 h 15 min, +3 agua, +4 trigo, +$R 24)
	var d_antes := {"agua": 8, "pesos": 20, "inv": {"trigo": 0, "harina": 0}}
	var d_despues := {"agua": 11, "pesos": 44, "inv": {"trigo": 4, "harina": 2}}
	var txt_reg: String = a.resumen_regreso_offline(d_antes, d_despues, 8100)
	assert(txt_reg.find("2 h 15 min") != -1)
	assert(txt_reg.find("+3 agua") != -1 and txt_reg.find("+$R 24") != -1 and txt_reg.find("+4 trigo") != -1 and txt_reg.find("+2 harina") != -1)
	a.mostrar_bienvenida_offline(txt_reg)
	assert(a.panel_bienvenida.visible)

	a.free()
	for ruta in [GuardadoScript.RUTA_V1, GuardadoScript.RUTA_ACTUAL, GuardadoScript.RUTA_RESPALDO, AjustesUsuario.RUTA_AJUSTES]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	print("JUICE_WEB_V17 OK")
	quit()
