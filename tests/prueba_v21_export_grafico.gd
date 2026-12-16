extends SceneTree

## Suite v2.1.0 · Embarque internacional de peras (§29-30), Préstamo de maquinaria (§32) y Gráfico de Bolsa (§26/§38).

func _init() -> void:
	var srv := ServicioConectado.crear_demo()

	# 1. Embarque internacional de 16 cajones de pera a $R 18 = $R 288 (tarifa $R 16, viaje 6 h)
	var pesos_ini: int = int(srv.cuentas["la_vuelta"]["pesos"])
	var r_res := srv.procesar_comando("tok_vuelta", "emb_res_1", -1, "reservar_embarque", {
		"meta_cajones": 16, "precio_u": 18, "tarifa_embarque": 16, "turno_seg": 86400, "viaje_seg": 21600,
	}, 1000)
	assert(bool(r_res["ok"]) and int(srv.cuentas["la_vuelta"]["reservado"]) == 16)
	var eid1: String = str(r_res["embarque_id"])

	var r_c1 := srv.procesar_comando("tok_vuelta", "emb_c1", -1, "cargar_embarque", {"embarque_id": eid1, "cantidad": 8}, 2000)
	assert(bool(r_c1["ok"]) and not bool(r_c1["zarpo"]))
	var r_c2 := srv.procesar_comando("tok_vuelta", "emb_c2", -1, "cargar_embarque", {"embarque_id": eid1, "cantidad": 8}, 3000)
	assert(bool(r_c2["ok"]) and bool(r_c2["zarpo"]))
	assert(int(srv.cuentas["la_vuelta"]["reservado"]) == 0)
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == pesos_ini - 16)

	# Llegada a las 6 h (+21600 s): acredita $R 288 una sola vez
	srv.avanzar_reloj(3000 + 21600)
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == pesos_ini - 16 + 288)
	assert(str(srv.embarques[eid1]["estado"]) == "liquidado")
	srv.avanzar_reloj(3000 + 50000)
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == pesos_ini - 16 + 288)

	# 2. Caso GDD §30: turno de embarque vencido incompleto -> libera tarifa y devuelve cajones a Puerto Sauzal
	srv.cuentas["la_vuelta"]["plazas"]["puerto_sauzal"]["pera"] = 8
	var p_antes_v: int = int(srv.cuentas["la_vuelta"]["pesos"])
	var r_res2 := srv.procesar_comando("tok_vuelta", "emb_res_2", -1, "reservar_embarque", {
		"meta_cajones": 16, "precio_u": 18, "tarifa_embarque": 16, "turno_seg": 86400,
	}, 60000)
	var eid2: String = str(r_res2["embarque_id"])
	assert(bool(srv.procesar_comando("tok_vuelta", "emb_c2_1", -1, "cargar_embarque", {"embarque_id": eid2, "cantidad": 8}, 61000)["ok"]))
	assert(srv.stock_en_plaza("la_vuelta", "puerto_sauzal", "pera") == 0)
	srv.avanzar_reloj(60000 + 86400 + 10)
	assert(str(srv.embarques[eid2]["estado"]) == "vencido")
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == p_antes_v and int(srv.cuentas["la_vuelta"]["reservado"]) == 0)
	assert(srv.stock_en_plaza("la_vuelta", "puerto_sauzal", "pera") == 8)

	# 3. Préstamo de maquinaria cooperativa (GDD §32): acortar por revisión, anti-superposición y retorno automático
	var rp1 := srv.procesar_comando("tok_vuelta", "pr_pub_1", -1, "publicar_prestamo_maquinaria", {
		"maquina_id": "surco_65", "franja_inicio": 200000, "franja_fin": 207200, "max_usos": 3, "usos_hasta_revision": 2,
	}, 190000)
	assert(bool(rp1["ok"]) and int(rp1["usos_autorizados"]) == 2 and bool(rp1["acortado"]))
	var pid1: String = str(rp1["prestamo_id"])

	var rp2 := srv.procesar_comando("tok_vuelta", "pr_pub_2", -1, "publicar_prestamo_maquinaria", {
		"maquina_id": "surco_65", "franja_inicio": 203600, "franja_fin": 210800, "max_usos": 2, "usos_hasta_revision": 5,
	}, 190001)
	var pid2: String = str(rp2["prestamo_id"])

	var rr1 := srv.procesar_comando("tok_sauzal", "pr_res_1", -1, "reservar_prestamo_maquinaria", {"prestamo_id": pid1}, 191000)
	assert(bool(rr1["ok"]) and str(rr1["dueno"]) == "la_vuelta")
	var rr_solap := srv.procesar_comando("tok_espiga", "pr_res_2", -1, "reservar_prestamo_maquinaria", {"prestamo_id": pid2}, 191001)
	assert(not bool(rr_solap["ok"]) and str(rr_solap["codigo"]) == "SUPERPOSICION")

	# Al terminar la franja vuelve automáticamente a su dueño
	srv.avanzar_reloj(207201)
	assert(str(srv.prestamos_maq[pid1]["estado"]) == "devuelta")
	assert(str(srv.prestamos_maq[pid1]["dueno"]) == "la_vuelta")

	# 4. PanelConectado: gráfico de precios 24h / 7d / 28d
	var panel := PanelConectado.new()
	root.add_child(panel)
	await process_frame
	assert(panel._grafico_bolsa != null)
	assert(panel._grafico_bolsa.serie.size() >= 5)
	panel._periodo_grafico = "28d"
	panel.refrescar()
	assert(panel._grafico_bolsa.periodo == "28d")
	panel.queue_free()
	await process_frame

	print("EXPORT_GRAFICO_V21 OK")
	quit(0)
