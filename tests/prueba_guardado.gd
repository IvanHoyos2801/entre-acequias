extends SceneTree

## Prueba automatizada de EA-005 (Guardado versionado):
## - Migración segura desde semilla_v1.dat conservando el original intacto.
## - Dos reaperturas de cosecha vencida mantienen exactamente 4 trigos.
## - Archivo v1 truncado, archivo v2 truncado, checksum alterado y tipos/rangos inválidos
##   conservan el archivo original y bloquean acciones sin sobrescribir.
## - Copia histórica .bak generada al reemplazar un guardado válido.

const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return

	_probar_migracion_semilla_v1()
	_probar_migracion_v2_a_v3()
	_probar_v1_truncado_conserva_original()
	_probar_v2_corrupto_y_validacion_estricta()
	_probar_copia_historica_bak()
	_limpiar_archivos()

	print("GUARDADO OK")
	quit()


func _limpiar_archivos() -> void:
	for ruta in [
		GuardadoScript.RUTA_V1,
		GuardadoScript.RUTA_ACTUAL,
		GuardadoScript.RUTA_RESPALDO,
		GuardadoScript.RUTA_ACTUAL + ".tmp",
		GuardadoScript.RUTA_RESPALDO + ".tmp",
	]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func _probar_migracion_semilla_v1() -> void:
	_limpiar_archivos()
	var ahora: int = int(Time.get_unix_time_from_system())
	var estado_v1: Dictionary = {
		"ultimo": ahora - 120,
		"pesos": 20,
		"semillas": 3,
		"agua": 10,
		"recarga": ahora + 180,
		"trigo": 0,
		"harina": 0,
		"cosecha": ahora - 30, # Cosecha ya vencida al abrir
		"molino": 0,
		"luz": false,
		"tutorial": false,
		"pedido": true,
	}
	var f := FileAccess.open(GuardadoScript.RUTA_V1, FileAccess.WRITE)
	assert(f != null)
	f.store_var(estado_v1)
	f.flush()
	f.close()
	var bytes_v1_originales: PackedByteArray = FileAccess.get_file_as_bytes(GuardadoScript.RUTA_V1)

	var escena: PackedScene = load("res://Inicio.tscn")
	# Primera apertura: migra a v2, conserva v1 intacto y acredita 4 trigos.
	var a = escena.instantiate()
	root.add_child(a)
	assert(not a.error)
	assert(a.modelo.d.trigo == 4 and a.modelo.d.semillas == 3)
	assert(FileAccess.file_exists(GuardadoScript.RUTA_ACTUAL))
	assert(FileAccess.file_exists(GuardadoScript.RUTA_V1))
	assert(FileAccess.get_file_as_bytes(GuardadoScript.RUTA_V1) == bytes_v1_originales)
	a.free()

	# Segunda apertura: lee v2 y mantiene exactamente 4 trigos (sin duplicación).
	var b = escena.instantiate()
	root.add_child(b)
	assert(not b.error)
	assert(b.modelo.d.trigo == 4 and b.modelo.d.semillas == 3)
	b.free()

	# Tercera apertura: mantiene 4 trigos y conserva v1.
	var c = escena.instantiate()
	root.add_child(c)
	assert(not c.error)
	assert(c.modelo.d.trigo == 4 and c.modelo.d.semillas == 3)
	assert(FileAccess.get_file_as_bytes(GuardadoScript.RUTA_V1) == bytes_v1_originales)
	c.free()


func _probar_migracion_v2_a_v3() -> void:
	_limpiar_archivos()
	# Simular archivo guardado en esquema v2 (EA-005, 1 parcela sin inv/parcelas).
	var estado_v2 := {
		"ultimo": 500, "pesos": 44, "semillas": 3, "agua": 10, "recarga": 800,
		"trigo": 4, "harina": 2, "cosecha": 0, "molino": 0,
		"luz": false, "tutorial": false, "pedido": false,
	}
	var chk := JSON.stringify(estado_v2, "", true).sha256_text()
	var doc_v2 := {"version": 2, "checksum": chk, "estado": estado_v2}
	var f := FileAccess.open(GuardadoScript.RUTA_ACTUAL, FileAccess.WRITE)
	assert(f != null)
	f.store_string(JSON.stringify(doc_v2, "  ", true))
	f.flush()
	f.close()

	var carga: Dictionary = GuardadoScript.cargar(12)
	assert(carga.ok and carga.existe and carga.migrado)
	assert(carga.datos.pesos == 44 and carga.datos.inv.trigo == 4 and carga.datos.inv.harina == 2)
	assert(carga.datos.parcelas.size() == 2 and carga.datos.entregas.get("club_pan", false))
	assert(FileAccess.file_exists(GuardadoScript.RUTA_RESPALDO))
	# El archivo actual quedó en la versión vigente (v4).
	var relectura := GuardadoScript._leer_json_versionado(GuardadoScript.RUTA_ACTUAL, 12)
	assert(relectura.ok and relectura.version_leida == GuardadoScript.VERSION_ACTUAL)


func _probar_v1_truncado_conserva_original() -> void:
	_limpiar_archivos()
	var muestra := {"ultimo": 100, "pesos": 20, "semillas": 4, "agua": 12}
	var f := FileAccess.open(GuardadoScript.RUTA_V1, FileAccess.WRITE)
	assert(f != null)
	f.store_var(muestra)
	f.flush()
	f.close()
	var completos: PackedByteArray = FileAccess.get_file_as_bytes(GuardadoScript.RUTA_V1)
	var truncados: PackedByteArray = completos.slice(0, int(completos.size() / 2))
	var ft := FileAccess.open(GuardadoScript.RUTA_V1, FileAccess.WRITE)
	ft.store_buffer(truncados)
	ft.flush()
	ft.close()

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)
	assert(a.error)
	assert(not FileAccess.file_exists(GuardadoScript.RUTA_ACTUAL))
	assert(FileAccess.get_file_as_bytes(GuardadoScript.RUTA_V1) == truncados)
	assert(a.estado.text.find("conserva") != -1)
	for btn in a.botones.values():
		assert(btn.disabled)
	a.free()


func _probar_v2_corrupto_y_validacion_estricta() -> void:
	_limpiar_archivos()
	# 1. Archivo v2 JSON truncado.
	var texto_truncado := "{\"version\": 2, \"checksum\": \"abc\", \"estado\": {\"pesos\": 20"
	var f := FileAccess.open(GuardadoScript.RUTA_ACTUAL, FileAccess.WRITE)
	f.store_string(texto_truncado)
	f.flush()
	f.close()

	var res_trunc: Dictionary = GuardadoScript.cargar(12)
	assert(not res_trunc.ok and res_trunc.existe)
	assert(FileAccess.get_file_as_string(GuardadoScript.RUTA_ACTUAL) == texto_truncado)

	# 2. Checksum alterado (manipulación o corrupción parcial).
	var estado_valido := {
		"ultimo": 100, "pesos": 20, "semillas": 4, "agua": 12, "recarga": 0,
		"trigo": 0, "harina": 0, "cosecha": 0, "molino": 0,
		"luz": false, "tutorial": true, "pedido": true,
	}
	assert(GuardadoScript.guardar(estado_valido, 12))
	var raw_ok := FileAccess.get_file_as_string(GuardadoScript.RUTA_ACTUAL)
	var alterado := raw_ok.replace("\"pesos\": 20", "\"pesos\": 999")
	var fa := FileAccess.open(GuardadoScript.RUTA_ACTUAL, FileAccess.WRITE)
	fa.store_string(alterado)
	fa.flush()
	fa.close()
	var res_chk: Dictionary = GuardadoScript.cargar(12)
	assert(not res_chk.ok and res_chk.existe)
	assert(FileAccess.get_file_as_string(GuardadoScript.RUTA_ACTUAL) == alterado)

	# 3. Validación estricta de tipos y límites.
	var con_tipo_malo := estado_valido.duplicate()
	con_tipo_malo["pesos"] = "veinte"
	assert(not GuardadoScript.validar_estado(con_tipo_malo, 12).ok)

	var con_agua_excedida := estado_valido.duplicate()
	con_agua_excedida["agua"] = 99
	assert(not GuardadoScript.validar_estado(con_agua_excedida, 12).ok)

	var con_negativo := estado_valido.duplicate()
	con_negativo["trigo"] = -1
	assert(not GuardadoScript.validar_estado(con_negativo, 12).ok)

	var con_fraccion := estado_valido.duplicate()
	con_fraccion["pesos"] = 20.5
	assert(not GuardadoScript.validar_estado(con_fraccion, 12).ok)


func _probar_copia_historica_bak() -> void:
	_limpiar_archivos()
	var estado_a := {
		"ultimo": 100, "pesos": 20, "semillas": 4, "agua": 12, "recarga": 0,
		"trigo": 0, "harina": 0, "cosecha": 0, "molino": 0,
		"luz": false, "tutorial": true, "pedido": true,
	}
	var estado_b := estado_a.duplicate()
	estado_b["pesos"] = 44
	estado_b["pedido"] = false

	assert(GuardadoScript.guardar(estado_a, 12))
	assert(not FileAccess.file_exists(GuardadoScript.RUTA_RESPALDO))
	assert(GuardadoScript.guardar(estado_b, 12))
	assert(FileAccess.file_exists(GuardadoScript.RUTA_RESPALDO))

	var lectura_actual: Dictionary = GuardadoScript.cargar(12)
	assert(lectura_actual.ok and lectura_actual.datos.pesos == 44)
	var lectura_bak: Dictionary = GuardadoScript._leer_v2(GuardadoScript.RUTA_RESPALDO, 12)
	assert(lectura_bak.ok and lectura_bak.datos.pesos == 20)
