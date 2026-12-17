extends SceneTree

## Suite de regresión de auditoría técnica integral v3.0.1:
## Cubre colisiones de construcción y navegación, protagonista nunca atrapado,
## protección de pan reservado, reembolso de semilla seleccionada al cancelar espera,
## protección contra bucle caliente en avanzar(), clic prioritario de edificios sobre fauna
## y biyección exacta de grilla en las 4 rotaciones 90°.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	# 1. Biyección exacta de grilla en las 4 rotaciones (0..3) x 144 celdas
	for ori in range(4):
		for y in range(Grilla.ALTO):
			for x in range(Grilla.ANCHO):
				var c := Vector2i(x, y)
				var w := Grilla.celda_a_mundo_orientada(c, Terreno.ORIGEN_GRILLA, ori)
				assert(Grilla.mundo_a_celda_orientada(w, Terreno.ORIGEN_GRILLA, ori) == c, "Biyección rota")

	# 2. Protagonista nunca atrapado al construir edificio encima de su celda ni atravesando cartel/agro
	assert(not escena.mundo.es_celda_transitable(Terreno.CARTEL_CELDA), "Cartel debe bloquear tránsito")
	escena.modelo.d["pesos"] = 500
	escena.mundo.protagonista.configurar(Vector2i(10, 4), Terreno.ORIGEN_GRILLA)
	escena.iniciar_modo_construccion("gallinero", Vector2i(10, 4))
	assert(escena.confirmar_construccion(), "Debe construir gallinero en (10,4)")
	assert(escena.mundo.es_celda_transitable(escena.mundo.protagonista.celda_actual), "Protagonista debe ser desplazado fuera del edificio nuevo")

	# 3. Validación de construcción bloquea Cartel (2,6), Compostera (1,4) y Colmenar (6,7)
	escena.modelo.d["pedido"] = false
	escena.modelo.d["entregas"]["club_pan"] = true
	var val_cartel: Dictionary = escena.modelo.validar_construccion("horno", 2, 6, 0, false)
	assert(not bool(val_cartel["ok"]), "No debe permitir construir encima del cartel")
	var t_now: int = int(escena.modelo.d["ultimo"])
	assert(escena.modelo.habilitar_compostera(t_now))
	var val_comp: Dictionary = escena.modelo.validar_construccion("horno", 1, 4, 0, false)
	assert(not bool(val_comp["ok"]), "No debe permitir construir encima de compostera")
	assert(escena.modelo.habilitar_colmenar(t_now))
	var val_col: Dictionary = escena.modelo.validar_construccion("horno", 6, 7, 0, false)
	assert(not bool(val_col["ok"]), "No debe permitir construir encima de colmenar")
	escena.actualizar()
	assert(not escena.mundo.es_celda_transitable(Vector2i(1, 4)), "Compostera debe bloquear tránsito")
	assert(not escena.mundo.es_celda_transitable(Vector2i(6, 7)), "Colmenar debe bloquear tránsito")

	# 4. Clic sobre edificio que cubre una celda de fauna NO debe disparar fauna oculta
	assert(escena.modelo.construir_edificio("horno", 1, 8, 0, t_now)) # cubre (1,9) del tero
	escena.actualizar()
	assert(escena.mundo.seleccionar_celda(Vector2i(1, 9)) != "fauna", "Edificio debe tener prioridad sobre fauna oculta")

	# 5. Pan reservado para descanso protegido contra doble reserva y venta
	escena.modelo.d["inv"]["pan"] = 1
	assert(escena.modelo.reservar_pan_descanso("malena", t_now), "Primera reserva de pan debe prosperar")
	assert(not escena.modelo.reservar_pan_descanso("ramiro", t_now), "No puede reservarse el mismo único pan dos veces")
	escena.modelo.actuar("vender", t_now)
	assert(int(escena.modelo.d["inv"]["pan"]) == 1, "Vender todo no debe vender pan reservado")

	# 6. Protección contra bucle caliente si Luz espera molino sin trigo suficiente (< 20 ms)
	var m2 = preload("res://chacra.gd").new(escena.modelo.catalogo)
	var t2: int = int(m2.d["ultimo"])
	m2.d["luz"] = true
	m2.d["luz_estado"] = "esperando_molino"
	m2.d["luz_trigo_res"] = 4
	m2.d["inv"]["trigo"] = 0
	var ms0: int = Time.get_ticks_msec()
	m2.avanzar(t2 + 86400)
	var ms_el: int = Time.get_ticks_msec() - ms0
	assert(ms_el < 25, "avanzar() no debe caer en bucle caliente (%d ms)" % ms_el)

	# 7. Cancelar parcela en espera devuelve la semilla seleccionada del vivero
	var m3 = preload("res://chacra.gd").new(escena.modelo.catalogo)
	var t3: int = int(m3.d["ultimo"])
	m3.d["agro"]["semillas_seleccionadas"] = 1
	m3.d["agro"]["usar_seleccionada_proxima"] = true
	m3.d["agua"] = 0
	m3.d["recarga"] = t3 + 300
	assert(m3.sembrar_parcela(0, "trigo", t3, true))
	assert(int(m3.d["agro"]["semillas_seleccionadas"]) == 0)
	assert(m3.cancelar_espera_parcela(0, t3))
	assert(int(m3.d["agro"]["semillas_seleccionadas"]) == 1, "Cancelar espera debe devolver semilla seleccionada")

	escena.free()
	print("AUDITORIA_V301 OK")
	quit(0)
