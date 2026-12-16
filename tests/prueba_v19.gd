extends SceneTree

## Suite de verificación v1.9.0 (Tanda A del GDD):
## - Planificador "¿Cuándo volvés?" (GDD §4): tabla exacta 15m/2h/8h/24h, rotación, aviso de pedido y confirmación UI.
## - Cartel de entrada personalizable (GDD §18) con persistencia v9.
## - Libreta de campo · Fauna silvestre (tero, hornero, choique — GDD §18) sin captura ni alteración económica.
## - Migración automática de guardado v8 -> v9 y atajo KEY_P.

const Chacra = preload("res://chacra.gd")
const EscenaInicio = preload("res://Inicio.tscn")


func _init() -> void:
	# 1. Tabla oficial del GDD §4: 6 agua, $R 20, sin pedidos ni cola, parcela libre sin bono
	var m := Chacra.new()
	m.d["agua"] = 6
	m.d["pesos"] = 20
	m.d["pedido"] = false
	m.d["entregas"]["club_pan"] = true
	m.d["tutorial"] = false
	m.d["inv"]["sem_trigo"] = 0
	m.sincronizar_espejos()

	var ev15: Dictionary = SistemaPlanificador.evaluar_horizonte(m, 900, 0)
	assert(bool(ev15["ok"]) and str(ev15["recomendada"]["receta"]) == "arveja")
	assert(int(ev15["recomendada"]["margen"]) == 15 and int(ev15["recomendada"]["agua_sobrante"]) == 3)

	var ev2h: Dictionary = SistemaPlanificador.evaluar_horizonte(m, 7200, 0)
	assert(bool(ev2h["ok"]) and str(ev2h["recomendada"]["receta"]) == "girasol")
	assert(int(ev2h["recomendada"]["margen"]) == 58 and int(ev2h["recomendada"]["agua_sobrante"]) == 1)

	var ev8h: Dictionary = SistemaPlanificador.evaluar_horizonte(m, 28800, 0)
	assert(bool(ev8h["ok"]) and str(ev8h["recomendada"]["receta"]) == "anco")
	assert(int(ev8h["recomendada"]["margen"]) == 130 and int(ev8h["recomendada"]["agua_sobrante"]) == 0)

	var ev24h: Dictionary = SistemaPlanificador.evaluar_horizonte(m, 86400, 0)
	assert(bool(ev24h["ok"]) and str(ev24h["recomendada"]["receta"]) == "anco_largo")
	assert(int(ev24h["recomendada"]["margen"]) == 204 and int(ev24h["recomendada"]["agua_sobrante"]) == 0)

	# 2. Aviso de pedido activo y bono de rotación en Planificador
	var m_ped := Chacra.new()
	m_ped.d["parcelas"][0]["familia_previa"] = "cereal"
	var ev_ped: Dictionary = SistemaPlanificador.evaluar_horizonte(m_ped, 900, 0)
	assert(bool(ev_ped["ok"]))
	assert(str(ev_ped["aviso_pedido"]) == "Tu pedido necesita 4 trigos.")
	assert(str(ev_ped["recomendada"]["receta"]) == "arveja")
	assert(bool(ev_ped["recomendada"]["bono_rotacion"]))
	assert(int(ev_ped["recomendada"]["salida"]) == 4 and int(ev_ped["recomendada"]["margen"]) == 21)

	# 3. Migración segura v8 -> v9 y persistencia de nombre_chacra + libreta_fauna
	var ruta_v9 := "user://test_v19_guardado.dat"
	var ruta_bak := "user://test_v19_guardado.bak"
	var estado_v8: Dictionary = m.d.duplicate(true)
	estado_v8.erase("nombre_chacra")
	estado_v8.erase("libreta_fauna")
	var txt_est: String = JSON.stringify(estado_v8, "", true)
	var paq_v8 := {
		"version": 8,
		"checksum": txt_est.sha256_text(),
		"estado": estado_v8,
	}
	var fv8 := FileAccess.open(ruta_v9, FileAccess.WRITE)
	assert(fv8 != null)
	fv8.store_string(JSON.stringify(paq_v8, "  ", true))
	fv8.close()

	var carga_mig: Dictionary = Guardado.cargar(m.agua_max, ruta_v9, "user://no_v1_v19.dat", ruta_bak)
	assert(bool(carga_mig["ok"]) and bool(carga_mig["migrado"]))
	assert(str(carga_mig["datos"]["nombre_chacra"]) == SistemaFauna.NOMBRE_CHACRA_DEFECTO)
	assert((carga_mig["datos"]["libreta_fauna"] as Dictionary).is_empty())

	# 4. Escena real: Planificador (tecla P + confirmar siembra), Cartel editable y Fauna silvestre
	var a = EscenaInicio.instantiate()
	root.add_child(a)
	await process_frame
	await process_frame

	assert(a.panel_planificador != null and not a.panel_planificador.visible)
	assert(a.procesar_atajo_tecla(KEY_P))
	assert(a.panel_planificador.visible)
	a.panel_planificador.seleccionar_horizonte("15m", a.modelo, 0)
	var pesos_antes: int = int(a.modelo.d["pesos"])
	a.panel_planificador._btn_confirmar.pressed.emit()
	assert(not a.panel_planificador.visible)
	assert(str(a.modelo.d["parcelas"][0]["estado"]) == "activa")
	assert(int(a.modelo.d["pesos"]) <= pesos_antes)

	# 5. Clic en cartel de entrada y renombrado persistente
	var res_cartel: String = a.mundo.seleccionar_celda(Terreno.CARTEL_CELDA)
	assert(res_cartel == "cartel" and a.panel_cartel.visible)
	var nom_nuevo: String = a.confirmar_nombre_cartel("  Chacra El Sauce  ")
	assert(nom_nuevo == "Chacra El Sauce")
	assert(not a.panel_cartel.visible)
	assert(a.encabezado_izq.text.begins_with("CHACRA EL SAUCE"))
	assert(a.modelo.renombrar_chacra("   ") == SistemaFauna.NOMBRE_CHACRA_DEFECTO)
	a.confirmar_nombre_cartel("Chacra El Sauce")

	# 6. Avistamiento de las 3 especies (sin alterar economía, agua ni inventario)
	var pesos_ref: int = int(a.modelo.d["pesos"])
	var agua_ref: int = int(a.modelo.d["agua"])
	var inv_ref: Dictionary = a.modelo.d["inv"].duplicate(true)
	for esp in SistemaFauna.ESPECIES:
		var r_sel: String = a.mundo.seleccionar_celda(esp["celda"])
		assert(r_sel == "fauna")
	assert(SistemaFauna.contar_avistados(a.modelo.d["libreta_fauna"]) == 3)
	assert(int(a.modelo.d["pesos"]) == pesos_ref)
	assert(int(a.modelo.d["agua"]) == agua_ref)
	assert(a.modelo.d["inv"] == inv_ref)

	# Verificar que PanelAyudaDiario muestra la Libreta de campo 3/3
	a.alternar_panel_ayuda(true)
	assert(a.panel_ayuda._lbl_fauna.text.contains("3/3"))
	assert(a.panel_ayuda._lbl_fauna.text.contains("Tero del camino"))

	# Verificar persistencia real en disco v9
	var relectura: Dictionary = Guardado.cargar(a.modelo.agua_max, Guardado.RUTA_ACTUAL, Guardado.RUTA_V1)
	assert(bool(relectura["ok"]) and str(relectura["datos"]["nombre_chacra"]) == "Chacra El Sauce")
	assert(SistemaFauna.contar_avistados(relectura["datos"]["libreta_fauna"]) == 3)

	# Limpieza de archivos temporales de prueba
	for r_tmp in [ruta_v9, ruta_bak]:
		if FileAccess.file_exists(r_tmp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(r_tmp))
	if FileAccess.file_exists(AjustesUsuario.RUTA_AJUSTES):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AjustesUsuario.RUTA_AJUSTES))

	a.queue_free()
	await process_frame
	print("PLANIFICADOR_FAUNA_V19 OK")
	quit(0)
