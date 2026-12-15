extends SceneTree

## Prueba automatizada de EA-003 (Cámara y paseo):
## - Desplazamiento, zoom entero 1x/2x/3x anclado al cursor y cancelación de seguimiento.
## - Seleccionar la misma parcela antes y después del zoom conserva su identificador.
## - Protagonista camina por celdas libres, cruza la acequia solo por el puente y nunca atraviesa edificios.
## - Un destino bloqueado conserva la posición del protagonista.


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	for ruta_limpia in ["user://semilla_v1.dat", "user://la_chacra_v2.dat", "user://la_chacra_v2.bak"]:
		if FileAccess.file_exists(ruta_limpia):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_limpia))

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	var mundo = a.mundo
	var camara = mundo.camara
	var avatar = mundo.protagonista
	assert(camara != null and avatar != null)
	assert(camara.zoom_entero == 1)

	# 1. Seleccionar la parcela (4,5) antes del zoom.
	var cursor_p1: Vector2 = mundo.obtener_pantalla_de_celda(Vector2i(4, 5))
	assert(mundo.procesar_clic_pantalla(cursor_p1) == Vector2i(4, 5))
	assert(a.seleccion_actual == "parcela_activa")

	# 2. Acercar a zoom 2x y 3x sobre el cursor: el mismo punto de pantalla conserva la parcela (4,5).
	assert(camara.aplicar_zoom_en_pantalla(2, cursor_p1))
	assert(camara.zoom_entero == 2)
	assert(mundo.procesar_clic_pantalla(cursor_p1) == Vector2i(4, 5))
	assert(a.seleccion_actual == "parcela_activa")

	assert(camara.aplicar_zoom_en_pantalla(3, cursor_p1))
	assert(camara.zoom_entero == 3)
	assert(mundo.procesar_clic_pantalla(cursor_p1) == Vector2i(4, 5))
	assert(a.seleccion_actual == "parcela_activa")

	# Zoom tope 3x no pasa de 3; bajar vuelve a 2x y 1x.
	assert(not camara.aplicar_zoom_en_pantalla(4, cursor_p1))
	assert(camara.aplicar_zoom_en_pantalla(1, cursor_p1))
	assert(camara.zoom_entero == 1)

	# 3. Desplazar cámara y verificar que la selección recalculada sigue devolviendo (4,5) y cancela seguimiento.
	camara.siguiendo = avatar
	camara.desplazar(Vector2(110.0, -45.0))
	assert(camara.siguiendo == null)
	var cursor_desplazado: Vector2 = mundo.obtener_pantalla_de_celda(Vector2i(4, 5))
	assert(mundo.procesar_clic_pantalla(cursor_desplazado) == Vector2i(4, 5))
	assert(a.seleccion_actual == "parcela_activa")

	# 4. Destinos bloqueados conservan la posición del avatar.
	var celda_inicial: Vector2i = avatar.celda_actual
	var pos_inicial: Vector2 = avatar.position
	assert(not mundo.mover_protagonista_a(Vector2i(2, 0))) # Casa
	assert(not mundo.mover_protagonista_a(Vector2i(5, 0))) # Galpón
	assert(not mundo.mover_protagonista_a(Vector2i(7, 0))) # Molino
	assert(not mundo.mover_protagonista_a(Vector2i(7, 2))) # Cisterna
	assert(not mundo.mover_protagonista_a(Vector2i(9, 2))) # Acequia sin puente
	assert(not mundo.mover_protagonista_a(Vector2i(-1, 5))) # Fuera del mapa
	assert(avatar.celda_actual == celda_inicial and avatar.position == pos_inicial)

	# 5. Cruzar la acequia hacia (10,5): debe usar el puente (9,5) y nunca pisar obstáculos.
	assert(mundo.mover_protagonista_a(Vector2i(10, 5)))
	var paso_por_puente := false
	for paso in avatar.ruta:
		assert(mundo.es_celda_transitable(paso))
		assert(mundo.edificio_en_celda(paso) == "")
		assert(not mundo.es_acequia(paso))
		if paso == mundo.PUENTE_CELDA:
			paso_por_puente = true
	assert(paso_por_puente)
	while avatar.esta_caminando():
		avatar.avanzar_paso(0.25)
	assert(avatar.celda_actual == Vector2i(10, 5))

	# 6. Recorrido largo rodeando edificios desde (10,5) hasta (0,1).
	assert(mundo.mover_protagonista_a(Vector2i(0, 1)))
	for paso in avatar.ruta:
		assert(mundo.es_celda_transitable(paso))
		assert(mundo.edificio_en_celda(paso) == "")
		assert(not mundo.es_acequia(paso))
	while avatar.esta_caminando():
		avatar.avanzar_paso(0.25)
	assert(avatar.celda_actual == Vector2i(0, 1))

	a.free()
	print("CAMARA OK")
	quit()
