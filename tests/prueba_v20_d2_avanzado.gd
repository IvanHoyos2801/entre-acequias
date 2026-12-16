extends SceneTree

## Suite v2.0.0 · Tanda D: Economía conectada D2 avanzada (GDD §27, §31-33 y §36).
## Verifica:
## - Remate de hacienda de Puesto La Jarilla (base $R 40, ofertas $R 45 y $R 52, flete $R 4 -> ganador paga $R 56, vendedor cobra $R 50, extensión +2m, cierre idempotente).
## - Sede de Cooperativa La Unión de los Sauces: roles, caja común, doble aprobación (proponente != aprobador, proveedor != aprobador) y obra balanza.
## - Contratistas rurales Fletes El Hornero: anti-doble reserva, anti-solapamiento horario y pago sin comisión de Bolsa.

func _init() -> void:
	var srv := ServicioConectado.crear_demo()

	# 1. Remate de hacienda (prueba exacta del GDD §27)
	# Animal en cría rechazado
	var r_oc := srv.procesar_comando("tok_vuelta", "rem_oc", -1, "publicar_remate", {
		"animal_id": "cabra_cria", "base": 40, "flete": 4, "ocupado_o_cria": true,
	})
	assert(not bool(r_oc["ok"]) and str(r_oc["codigo"]) == "ANIMAL_OCUPADO")

	var r_pub := srv.procesar_comando("tok_vuelta", "rem_pub_1", -1, "publicar_remate", {
		"animal_id": "cabra_1", "especie": "Cabra criolla", "base": 40, "flete": 4, "duracion_seg": 86400,
	}, 1000)
	assert(bool(r_pub["ok"]))
	var rid: String = str(r_pub["remate_id"])

	# Auto-oferta del vendedor prohibida
	var r_auto := srv.procesar_comando("tok_vuelta", "rem_auto", -1, "ofertar_remate", {"remate_id": rid, "monto": 40})
	assert(not bool(r_auto["ok"]) and str(r_auto["codigo"]) == "AUTO_OFERTA")

	# Oferta $R 45 de El Sauzal (reserva 45+4=49)
	var r_of1 := srv.procesar_comando("tok_sauzal", "rem_of_1", -1, "ofertar_remate", {"remate_id": rid, "monto": 45})
	assert(bool(r_of1["ok"]) and int(srv.cuentas["el_sauzal"]["reservado"]) == 49)

	# Oferta $R 52 de La Espiga en los últimos 60 s -> libera reserva de El Sauzal y extiende cierre +2 min
	var t_ult := int(r_pub["cierre_en"]) - 60
	var r_of2 := srv.procesar_comando("tok_espiga", "rem_of_2", -1, "ofertar_remate", {"remate_id": rid, "monto": 52}, t_ult)
	assert(bool(r_of2["ok"]) and bool(r_of2["extendido"]))
	assert(int(srv.cuentas["el_sauzal"]["reservado"]) == 0)
	assert(int(srv.cuentas["la_espiga"]["reservado"]) == 56)
	assert(int(r_of2["cierre_en"]) == t_ult + 120)

	# Cierre al vencer el tiempo extendido -> ganador paga $R 56, vendedor cobra $R 50 (comisión $R 2, resto 12)
	var pesos_vuelta_antes: int = int(srv.cuentas["la_vuelta"]["pesos"])
	var pesos_espiga_antes: int = int(srv.cuentas["la_espiga"]["pesos"])
	srv.avanzar_reloj(int(r_of2["cierre_en"]) + 1)
	assert(int(srv.cuentas["la_espiga"]["pesos"]) == pesos_espiga_antes - 56)
	assert(int(srv.cuentas["la_espiga"]["reservado"]) == 0)
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == pesos_vuelta_antes + 50)
	assert(int(srv.cuentas["la_vuelta"]["comision_resto"]) == 12)
	assert(srv.cuentas["la_espiga"]["hacienda"].has("cabra_1"))

	# Reintentar cerrar remate no duplica cobro ni animal
	var r_dup := srv.procesar_comando("tok_vuelta", "rem_cerrar_dup", -1, "cerrar_remate", {"remate_id": rid})
	assert(bool(r_dup["ok"]) and bool(r_dup["ya_cerrado"]))
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == pesos_vuelta_antes + 50)

	# 2. Sede de Cooperativa y Doble Aprobación (GDD §31-32)
	var c_sede := srv.procesar_comando("tok_vuelta", "sede_crear", -1, "crear_cooperativa", {
		"nombre": "La Unión de los Sauces", "meta": 10, "producto": "harina", "precio": 101, "tarifa_flete": 12, "caja": 20,
	})
	assert(bool(c_sede["ok"]))
	var cid: String = str(c_sede["coop_id"])
	assert(bool(srv.procesar_comando("tok_sauzal", "sede_u1", -1, "unirse_cooperativa", {"coop_id": cid})["ok"]))
	assert(bool(srv.procesar_comando("tok_espiga", "sede_u2", -1, "unirse_cooperativa", {"coop_id": cid})["ok"]))
	assert(bool(srv.procesar_comando("tok_vuelta", "sede_rol", -1, "asignar_rol_cooperativa", {"coop_id": cid, "objetivo": "el_sauzal", "rol": "tesoreria"})["ok"]))
	assert(bool(srv.procesar_comando("tok_vuelta", "sede_don", -1, "donar_caja_cooperativa", {"coop_id": cid, "monto": 10})["ok"]))
	assert(int(srv.cooperativas[cid]["caja"]) == 30)

	# Proponer gasto de $R 12 para La Espiga
	var r_prop := srv.procesar_comando("tok_vuelta", "sede_prop", -1, "proponer_gasto_cooperativa", {
		"coop_id": cid, "concepto": "Flete El Hornero", "monto": 12, "proveedor": "la_espiga",
	})
	assert(bool(r_prop["ok"]))
	var pid_g: String = str(r_prop["propuesta_id"])

	# Auto-aprobación del proponente bloqueada
	var r_ap_bad1 := srv.procesar_comando("tok_vuelta", "sede_ap_bad1", -1, "aprobar_gasto_cooperativa", {"coop_id": cid, "propuesta_id": pid_g})
	assert(not bool(r_ap_bad1["ok"]) and str(r_ap_bad1["codigo"]) == "AUTO_APROBACION")

	# Aprobación por socio sin rol bloqueada
	var r_ap_bad2 := srv.procesar_comando("tok_espiga", "sede_ap_bad2", -1, "aprobar_gasto_cooperativa", {"coop_id": cid, "propuesta_id": pid_g})
	assert(not bool(r_ap_bad2["ok"]) and str(r_ap_bad2["codigo"]) == "SIN_AUTORIDAD")

	# Tesorería (El Sauzal) aprueba correctamente -> caja baja a $R 18 y La Espiga recibe +$R 12
	var esp_antes_g: int = int(srv.cuentas["la_espiga"]["pesos"])
	var r_ap_ok := srv.procesar_comando("tok_sauzal", "sede_ap_ok", -1, "aprobar_gasto_cooperativa", {"coop_id": cid, "propuesta_id": pid_g})
	assert(bool(r_ap_ok["ok"]) and int(r_ap_ok["caja"]) == 18)
	assert(int(srv.cuentas["la_espiga"]["pesos"]) == esp_antes_g + 12)

	# Aporte a obra semanal de la balanza
	var r_ob := srv.procesar_comando("tok_vuelta", "sede_obra", -1, "aportar_obra_cooperativa", {"coop_id": cid, "tablas": 12, "pesos": 30})
	assert(bool(r_ob["ok"]) and bool(r_ob["obra"]["completada"]))

	# 3. Contratistas rurales "Fletes El Hornero" (GDD §33)
	var r_of_c := srv.procesar_comando("tok_espiga", "cont_of1", -1, "ofrecer_contratista", {
		"ruta": "Paraje La Barda -> Estación Los Álamos",
		"vehiculo_id": "chata_hornero_1",
		"ventana_inicio": 100000,
		"ventana_fin": 103600,
		"capacidad": 8,
		"precio": 12,
	})
	assert(bool(r_of_c["ok"]))
	var sid1: String = str(r_of_c["servicio_id"])

	# Segunda publicación solapada con el mismo vehículo
	var r_of_c2 := srv.procesar_comando("tok_espiga", "cont_of2", -1, "ofrecer_contratista", {
		"ruta": "Otra ruta",
		"vehiculo_id": "chata_hornero_1",
		"ventana_inicio": 101800,
		"ventana_fin": 105400,
		"precio": 12,
	})
	var sid2: String = str(r_of_c2["servicio_id"])

	# Dos clientes intentan reservar la misma chata: solo 1 confirma
	var r_res1 := srv.procesar_comando("tok_vuelta", "cont_res1", -1, "reservar_contratista", {"servicio_id": sid1})
	var r_res2 := srv.procesar_comando("tok_sauzal", "cont_res2", -1, "reservar_contratista", {"servicio_id": sid1})
	assert(bool(r_res1["ok"]) and not bool(r_res2["ok"]) and str(r_res2["codigo"]) == "YA_RESERVADO")

	# Reservar la franja solapada del mismo vehículo también queda bloqueada
	var r_solap := srv.procesar_comando("tok_sauzal", "cont_solap", -1, "reservar_contratista", {"servicio_id": sid2})
	assert(not bool(r_solap["ok"]) and str(r_solap["codigo"]) == "HORARIO_OCUPADO")

	# Viaje y entrega: pago único de $R 12 sin comisión de Bolsa
	var prov_antes: int = int(srv.cuentas["la_espiga"]["pesos"])
	var cli_antes: int = int(srv.cuentas["la_vuelta"]["pesos"])
	assert(bool(srv.procesar_comando("tok_espiga", "cont_ini", -1, "iniciar_viaje_contratista", {"servicio_id": sid1})["ok"]))
	var r_ent := srv.procesar_comando("tok_espiga", "cont_ent", -1, "entregar_contratista", {"servicio_id": sid1})
	assert(bool(r_ent["ok"]) and int(r_ent["pagado"]) == 12)
	assert(int(srv.cuentas["la_espiga"]["pesos"]) == prov_antes + 12)
	assert(int(srv.cuentas["la_vuelta"]["pesos"]) == cli_antes - 12)
	# Reintentar entrega con nuevo request_id no cobra dos veces
	var r_ent2 := srv.procesar_comando("tok_espiga", "cont_ent_dup", -1, "entregar_contratista", {"servicio_id": sid1})
	assert(bool(r_ent2["ok"]) and bool(r_ent2["ya_pagado"]))
	assert(int(srv.cuentas["la_espiga"]["pesos"]) == prov_antes + 12)

	print("D2_AVANZADO_V20 OK")
	quit(0)
