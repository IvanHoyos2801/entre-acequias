extends SceneTree

## Suite v4.5.0 (Animaciones Esqueletales 2D Articuladas a 60 FPS):
## Verifica:
## 1. rigs_manifest.json y 61 capas PNG HD cargadas por RigPersonaje para los 9 rigs
##    (avatar_{s,n,e,o}, worker_{luz,malena,ramiro,nadia}, pet_pampa).
## 2. Capas de parpadeo real (head_blink) y extremidades articuladas (piernas, brazos, torso, cola de Pampa).
## 3. Integración viva en Protagonista y Terreno (caminata, acción agrícola, oficios del equipo, Pampa y movimiento_reducido).

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	assert(RigPersonaje.asegurar_cargado(), "RigPersonaje debe cargar rigs_manifest.json")
	assert(RigPersonaje.total_capas_cargadas() >= 61, "Se esperaban >= 61 capas PNG de rigs, hay %d" % RigPersonaje.total_capas_cargadas())

	for rid in ["avatar_s", "avatar_n", "avatar_e", "avatar_o", "worker_luz", "worker_malena", "worker_ramiro", "worker_nadia", "pet_pampa"]:
		assert(RigPersonaje.tiene_rig(rid), "Falta rig articulado: " + rid)

	# Verificar piezas clave de Pampa (cola articulada + 4 patas + cabeza + parpadeo)
	var pampa_parts: Dictionary = RigPersonaje._manifest["pet_pampa"]["parts"]
	for pk in ["tail", "leg_bl", "leg_br", "leg_fl", "leg_fr", "body", "head", "head_blink"]:
		assert(pampa_parts.has(pk), "Falta capa de Pampa: " + pk)

	# Verificar parpadeo real en todos los personajes frontales/perfil
	for rid_b in ["avatar_s", "avatar_e", "avatar_o", "worker_luz", "worker_malena", "worker_ramiro", "worker_nadia"]:
		assert((RigPersonaje._manifest[rid_b]["parts"] as Dictionary).has("head_blink"), "Falta parpadeo real en " + rid_b)

	# Instanciar escena real y ejercitar caminata, acción agrícola y reposo sin errores
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var mundo: Terreno = escena.mundo
	var prot: Protagonista = mundo.protagonista
	assert(prot.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)

	# Simular avance de tiempo: parpadeo, caminata y trabajo agrícola
	assert(mundo.mover_protagonista_a(Vector2i(5, 6)))
	for i in range(6):
		prot._process(0.12)
		mundo._process(0.12)
	prot.iniciar_accion(0.65)
	for j in range(4):
		prot._process(0.12)
		mundo._process(0.12)

	# Verificar modo accesible (movimiento_reducido)
	prot.movimiento_reducido = true
	mundo.movimiento_reducido = true
	prot._process(0.1)
	mundo._process(0.1)

	escena.free()
	print("ANIMACIONES_RIG_V45 OK")
	quit(0)
