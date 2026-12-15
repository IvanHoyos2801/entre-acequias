extends SceneTree

## Prueba automatizada del bloque conectado D2 (EA-022 a EA-026):
## - EA-022: Idempotencia por request_id, concurrencia optimista y 2 compradores para la última unidad (1 ganador, 1 cobro).
## - EA-023: Bolsa con venta parcial, vencimiento 48 h, bloqueo compra propia y comisión divmod(bruto+resto, 20) (2 ventas de 12 -> com 1, resto 4).
## - EA-024: Fletes con cancelación previa, llegada offline acreditada una vez y 8 bolsas a 12 con flete 4 -> 88 netos.
## - EA-025: Cooperativa de 3 cuentas (5/3/2 por 101 -> 51/30/20), salida de socio conservando derechos y pedido incompleto con viaje cumplido.
## - EA-026: Visitas de solo lectura sin saldos privados ni mover edificios, bloqueo conservando contratos y feria aislada sin duplicar remito.

const ServicioScript = preload("res://scripts/network/servicio_conectado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	_probar_ea022_servidor_idempotencia_y_ultimo_lote()
	_probar_ea023_bolsa_comision_y_vencimiento()
	_probar_ea024_fletes_exactos()
	_probar_ea025_cooperativas_y_salida_socio()
	_probar_ea026_visitas_bloqueo_y_feria()
	print("CONECTADO OK")
	quit()


func _probar_ea022_servidor_idempotencia_y_ultimo_lote() -> void:
	var srv = ServicioScript.new()
	srv.registrar_cuenta("vend", "tok_v", "Vendedor", 50, {"valle": {"harina": 1}})
	srv.registrar_cuenta("c1", "tok_c1", "Comprador 1", 100, {})
	srv.registrar_cuenta("c2", "tok_c2", "Comprador 2", 100, {})

	# Publicar última unidad de harina a $R 12 con request_id idempotente.
	var p1: Dictionary = srv.procesar_comando("tok_v", "req_pub_1", 1, "publicar_venta", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio": 12}, 1000)
	assert(p1.ok and p1.revision == 2)
	# Reintento con el mismo request_id devuelve recibo previo sin crear segunda publicación ni cambiar revisión.
	var p1_rep: Dictionary = srv.procesar_comando("tok_v", "req_pub_1", 1, "publicar_venta", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio": 12}, 1001)
	assert(p1_rep == p1 and srv.publicaciones.size() == 1)

	# Revisión obsoleta rechazada sin mutar estado.
	var obs: Dictionary = srv.procesar_comando("tok_v", "req_obs", 1, "cancelar_publicacion", {"pub_id": p1.pub_id}, 1002)
	assert(not obs.ok and obs.codigo == "REVISION_OBSOLETA")

	# Dos compradores simultáneos por la última unidad: solo uno gana y se cobra una vez.
	var r1: Dictionary = srv.procesar_comando("tok_c1", "req_buy_1", 1, "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio_max": 12}, 1010)
	var r2: Dictionary = srv.procesar_comando("tok_c2", "req_buy_2", 1, "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio_max": 12}, 1010)
	assert(r1.ok and r1.comprado == 1)
	assert(not r2.ok and r2.codigo == "SIN_OFERTA")
	assert(srv.cuentas["c1"].pesos == 88 and srv.stock_en_plaza("c1", "valle", "harina") == 1)
	assert(srv.cuentas["c2"].pesos == 100 and srv.stock_en_plaza("c2", "valle", "harina") == 0)


func _probar_ea023_bolsa_comision_y_vencimiento() -> void:
	# Criterio exacto de specifications/marketplace.md:
	# Dos ventas de 12 generan comisión total 1 y resto 4 desde cero.
	var srv = ServicioScript.new()
	srv.registrar_cuenta("v", "tok_v", "La Vuelta", 0, {"valle": {"harina": 5}})
	srv.registrar_cuenta("b", "tok_b", "Comprador", 200, {})

	var pub: Dictionary = srv.procesar_comando("tok_v", "r_pub", 1, "publicar_venta", {"plaza": "valle", "producto": "harina", "cantidad": 3, "precio": 12}, 1000)
	assert(pub.ok)
	# Bloquear compra propia.
	assert(not srv.procesar_comando("tok_v", "r_self", 2, "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio_max": 12}, 1005).ok)

	# Primera venta parcial de 1 bolsa a 12 -> comisión 0, resto 12.
	var b1: Dictionary = srv.procesar_comando("tok_b", "r_b1", 1, "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio_max": 15}, 1010)
	assert(b1.ok and b1.pagado == 12 and b1.comision_total == 0 and srv.cuentas["v"].comision_resto == 12)
	# Segunda venta parcial de 1 bolsa a 12 -> divmod(12+12, 20) = (1, 4).
	var b2: Dictionary = srv.procesar_comando("tok_b", "r_b2", 2, "comprar_bolsa", {"plaza": "valle", "producto": "harina", "cantidad": 1, "precio_max": 15}, 1020)
	assert(b2.ok and b2.pagado == 12 and b2.comision_total == 1 and srv.cuentas["v"].comision_resto == 4)
	assert(srv.cuentas["v"].pesos == 23) # 12 + (12 - 1) = 23

	# Queda 1 bolsa pendiente -> al vencer 48 h (172800 s) vuelve al buzón del vendedor.
	srv.avanzar_reloj(1000 + 172800)
	assert(not srv.publicaciones[pub.pub_id].activa)
	assert(int(srv.cuentas["v"].buzon.get("harina", 0)) == 1)


func _probar_ea024_fletes_exactos() -> void:
	# Criterio exacto de specifications/logistics.md:
	# Ocho bolsas a 12 con resto cero y flete 4 dejan 88 (96 bruto - 4 comisión - 4 flete = 88).
	var srv = ServicioScript.new()
	srv.registrar_cuenta("v", "tok_v", "La Vuelta", 10, {"valle": {"harina": 8}})
	srv.registrar_cuenta("b", "tok_b", "Puerto", 200, {})

	# Probar cancelación antes de salir libera reservas y carga.
	var fl_canc: Dictionary = srv.procesar_comando("tok_v", "fl_1", 1, "programar_flete", {"origen": "valle", "destino": "puerto_sauzal", "carga": {"harina": 8}, "tarifa": 4, "duracion": 1800, "salir_ya": false}, 1000)
	assert(fl_canc.ok and srv.saldo_disponible("v") == 6 and srv.stock_en_plaza("v", "valle", "harina") == 0)
	assert(srv.procesar_comando("tok_v", "fl_1_c", 2, "cancelar_flete", {"flete_id": fl_canc.flete_id}, 1010).ok)
	assert(srv.saldo_disponible("v") == 10 and srv.stock_en_plaza("v", "valle", "harina") == 8)

	# Despachar hacia Puerto Sauzal (tarifa 4, 30 min) y simular llegada offline doble -> acredita una sola vez.
	var fl_ok: Dictionary = srv.procesar_comando("tok_v", "fl_2", 3, "programar_flete", {"origen": "valle", "destino": "puerto_sauzal", "carga": {"harina": 8}, "tarifa": 4, "duracion": 1800, "salir_ya": true}, 1020)
	assert(fl_ok.ok)
	srv.avanzar_reloj(2820)
	srv.avanzar_reloj(5000) # Segundo avance no duplica la carga ni el cobro!
	assert(srv.stock_en_plaza("v", "puerto_sauzal", "harina") == 8 and srv.cuentas["v"].pesos == 6)

	# Vender las 8 bolsas en Puerto Sauzal a $R 12 -> bruto 96, comisión 4, neto +92 => variación total +88 (10 -> 98).
	assert(srv.procesar_comando("tok_v", "fl_pub", -1, "publicar_venta", {"plaza": "puerto_sauzal", "producto": "harina", "cantidad": 8, "precio": 12}, 5010).ok)
	var compra: Dictionary = srv.procesar_comando("tok_b", "fl_buy", -1, "comprar_bolsa", {"plaza": "puerto_sauzal", "producto": "harina", "cantidad": 8, "precio_max": 12}, 5020)
	assert(compra.ok and compra.comision_total == 4)
	assert(srv.cuentas["v"].pesos - 10 == 88)


func _probar_ea025_cooperativas_y_salida_socio() -> void:
	# Criterio exacto de specifications/cooperatives.md:
	# Diez cajones 5/3/2 por 101 pagan 51/30/20, conservando derechos aunque un socio salga del grupo.
	var srv = ServicioScript.new()
	srv.registrar_cuenta("a", "tok_a", "Socio A", 0, {"valle": {"harina": 10}})
	srv.registrar_cuenta("b", "tok_b", "Socio B", 0, {"valle": {"harina": 10}})
	srv.registrar_cuenta("c", "tok_c", "Socio C", 0, {"valle": {"harina": 10}})

	var cr: Dictionary = srv.procesar_comando("tok_a", "coop_1", -1, "crear_cooperativa", {"meta": 10, "producto": "harina", "precio": 101, "tarifa_flete": 12, "caja": 30}, 1000)
	var cid: String = str(cr.coop_id)
	assert(srv.procesar_comando("tok_b", "coop_ub", -1, "unirse_cooperativa", {"coop_id": cid}, 1001).ok)
	assert(srv.procesar_comando("tok_c", "coop_uc", -1, "unirse_cooperativa", {"coop_id": cid}, 1002).ok)
	assert(srv.procesar_comando("tok_a", "coop_aa", -1, "aportar_cooperativa", {"coop_id": cid, "cantidad": 5}, 1010).ok)
	assert(srv.procesar_comando("tok_b", "coop_ab", -1, "aportar_cooperativa", {"coop_id": cid, "cantidad": 3}, 1020).ok)
	assert(srv.procesar_comando("tok_c", "coop_ac", -1, "aportar_cooperativa", {"coop_id": cid, "cantidad": 2}, 1030).ok)
	# Socio B abandona la cooperativa antes de liquidar: debe conservar su derecho de $R 30!
	assert(srv.procesar_comando("tok_b", "coop_sb", -1, "salir_cooperativa", {"coop_id": cid}, 1040).ok)

	var liq: Dictionary = srv.procesar_comando("tok_a", "coop_liq", -1, "liquidar_cooperativa", {"coop_id": cid, "estado_viaje": "cumplido"}, 2000)
	assert(liq.ok and liq.resultado.completa)
	assert(srv.cuentas["a"].pesos == 51 and srv.cuentas["b"].pesos == 30 and srv.cuentas["c"].pesos == 20)
	assert(liq.resultado.flete_pagado == 12 and liq.resultado.caja_final == 18)

	# Pedido incompleto (5+3=8 de 10) con viaje cumplido: devuelve bienes y pago al comprador, pero paga flete ($R 12).
	var cr2: Dictionary = srv.procesar_comando("tok_a", "coop_2", -1, "crear_cooperativa", {"meta": 10, "producto": "harina", "precio": 101, "tarifa_flete": 12, "caja": 30}, 3000)
	var cid2: String = str(cr2.coop_id)
	assert(srv.procesar_comando("tok_b", "coop2_ub", -1, "unirse_cooperativa", {"coop_id": cid2}, 3001).ok)
	assert(srv.procesar_comando("tok_a", "coop2_aa", -1, "aportar_cooperativa", {"coop_id": cid2, "cantidad": 5}, 3010).ok)
	assert(srv.procesar_comando("tok_b", "coop2_ab", -1, "aportar_cooperativa", {"coop_id": cid2, "cantidad": 3}, 3020).ok)
	var liq2: Dictionary = srv.procesar_comando("tok_a", "coop2_liq", -1, "liquidar_cooperativa", {"coop_id": cid2, "estado_viaje": "cumplido"}, 4000)
	assert(liq2.ok and not liq2.resultado.completa)
	assert(liq2.resultado.devuelto_comprador == 101 and liq2.resultado.flete_pagado == 12 and liq2.resultado.caja_final == 18 and liq2.resultado.bienes_devueltos == 8)
	assert(srv.stock_en_plaza("a", "valle", "harina") == 5 and srv.stock_en_plaza("b", "valle", "harina") == 7)


func _probar_ea026_visitas_bloqueo_y_feria() -> void:
	var srv = ServicioScript.new()
	srv.registrar_cuenta("ana", "tok_ana", "Chacra Ana", 500, {"valle": {"harina": 4}})
	srv.registrar_cuenta("luis", "tok_luis", "Chacra Luis", 100, {})

	# Visita de solo lectura: no expone saldos privados y no permite mover edificios.
	var vis: Dictionary = srv.procesar_comando("tok_luis", "soc_1", -1, "visitar_finca", {"anfitrion": "ana"}, 1000)
	assert(vis.ok and vis.solo_lectura and not vis.has("pesos") and not vis.has("reservado"))
	var mov: Dictionary = srv.procesar_comando("tok_luis", "soc_2", -1, "mover_edificio_visita", {"anfitrion": "ana"}, 1001)
	assert(not mov.ok and mov.codigo == "SOLO_LECTURA")

	# Bloqueo corta visitas pero conserva contratos vigentes.
	assert(srv.procesar_comando("tok_ana", "soc_bloq", -1, "bloquear_cuenta", {"objetivo": "luis"}, 1002).ok)
	var vis_bloq: Dictionary = srv.procesar_comando("tok_luis", "soc_3", -1, "visitar_finca", {"anfitrion": "ana"}, 1003)
	assert(not vis_bloq.ok and vis_bloq.codigo == "BLOQUEADO")

	# Feria aislada: remito repetido no agrega puntos y nunca toca los $R 500 de economía real.
	var f1: Dictionary = srv.procesar_comando("tok_ana", "fer_1", -1, "registrar_remito_feria", {"remito_id": "rem_01", "puntos": 15, "gasto_copa": 20}, 1010)
	assert(f1.ok and f1.puntos_totales == 15 and f1.presupuesto_copa_restante == 80 and srv.cuentas["ana"].pesos == 500)
	var f2: Dictionary = srv.procesar_comando("tok_ana", "fer_2", -1, "registrar_remito_feria", {"remito_id": "rem_01", "puntos": 15, "gasto_copa": 20}, 1011)
	assert(not f2.ok and f2.codigo == "REMITO_DUPLICADO" and srv.feria["cuentas"]["ana"].puntos == 15)
