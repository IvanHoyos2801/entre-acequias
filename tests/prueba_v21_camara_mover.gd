extends SceneTree

## Suite v2.1.0 · Giro de cámara 90° (Q/G), seguimiento del protagonista y Mover edificios libres (GDD §7 y §37-38).

const EscenaInicio = preload("res://Inicio.tscn")


func _init() -> void:
	var a = EscenaInicio.instantiate()
	root.add_child(a)
	await process_frame
	await process_frame

	# 1. Criterio GDD §38: girar 4 veces 90° conservando parcela seleccionada y precisión de clic en las 4 orientaciones
	var cel_p1 := Vector2i(4, 5)
	a.mundo.seleccionar_celda(cel_p1)
	assert(a.mundo.celda_seleccionada == cel_p1)
	var pos_p1_inicial: Vector2 = a.mundo.obtener_pantalla_de_celda(cel_p1)
	for paso in range(4):
		var nueva_ori: int = a.girar_camara_paso(1)
		assert(nueva_ori == (paso + 1) % 4)
		assert(a.mundo.celda_seleccionada == cel_p1)
		var p_pant: Vector2 = a.mundo.obtener_pantalla_de_celda(cel_p1)
		assert(a.mundo.obtener_celda_en_pantalla(p_pant) == cel_p1)
	# Tras 4 giros vuelve exactamente a orientación 0 y posición original
	assert(a.mundo.orientacion_vista == 0)
	assert(a.mundo.obtener_pantalla_de_celda(cel_p1).is_equal_approx(pos_p1_inicial))
	# Atajo KEY_Q gira hacia atrás (-90° -> 3)
	assert(a.procesar_atajo_tecla(KEY_Q) and a.mundo.orientacion_vista == 3)
	assert(a.procesar_atajo_tecla(KEY_G) and a.mundo.orientacion_vista == 0)

	# 2. Seguimiento de cámara y liberación al desplazar manualmente
	a.mundo.camara.seguir_a(a.mundo.protagonista)
	assert(a.mundo.camara.siguiendo == a.mundo.protagonista)
	a.mundo.camara.desplazar(Vector2(20.0, 0.0))
	assert(a.mundo.camara.siguiendo == null)

	# 3. Mover edificio libre sin costo (Gallinero) y rechazo si está ocupado
	var t0: int = int(Time.get_unix_time_from_system())
	a.modelo.d["pesos"] = 120
	a.modelo.d["inv"]["trigo"] = 4
	a.modelo.sincronizar_espejos()
	assert(a.modelo.construir_edificio("gallinero", 10, 4, 0, t0))
	var pesos_tras_const: int = int(a.modelo.d["pesos"])
	assert(a.iniciar_modo_movimiento("gallinero"))
	a.mover_preview_construccion(Vector2i(10, 7))
	assert(a.confirmar_construccion())
	assert(int(a.modelo.d["pesos"]) == pesos_tras_const) # Sin costo
	assert(int(a.modelo.d["edificios_extra"][0]["x"]) == 10 and int(a.modelo.d["edificios_extra"][0]["y"]) == 7)

	# Con postura activa no permite mover el gallinero
	assert(a.modelo.iniciar_postura(t0))
	assert(not a.iniciar_modo_movimiento("gallinero"))

	a.queue_free()
	await process_frame
	print("CAMARA_MOVER_V21 OK")
	quit(0)
