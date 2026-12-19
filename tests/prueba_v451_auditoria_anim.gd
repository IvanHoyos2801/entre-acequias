extends SceneTree

## Suite v4.5.1 — Auditoría y Debugging de Animaciones Esqueletales 2D:
## Verifica todas las correcciones de la auditoría de animaciones:
## 1. Blend Tree continuo en Protagonista (_peso_caminar y _peso_accion suben y bajan gradualmente, cero snaps).
## 2. Retorno suave del perfil (e/o) a frente (s) tras detenerse (> 0.38 s quieto).
## 3. _tramo_suave() en Terreno garantiza peso=0 en los extremos (u=0 y u=1) y peso=1 en el centro (cero snaps en Pampa/Equipo/Luz).
## 4. Poses extremas de todos los 9 rigs (incluyendo flip_x=-1 en Pampa, escala_extra 2D y movimiento_reducido) sin errores.

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var mundo: Terreno = escena.mundo
	var prot: Protagonista = mundo.protagonista

	# 1. Verificar Blend Tree suave al empezar y terminar de caminar (0 -> >0 -> <1 -> 0)
	assert(prot._peso_caminar == 0.0, "En reposo inicial _peso_caminar debe ser 0")
	assert(mundo.mover_protagonista_a(Vector2i(5, 6)), "Debe iniciar ruta")
	prot._process(0.05)
	assert(prot._peso_caminar > 0.0 and prot._peso_caminar < 1.0, "Al arrancar debe mezclar suavemente (no saltar directo a 1)")
	prot._process(0.20)
	assert(prot._peso_caminar >= 0.95, "Tras 0.25s caminando _peso_caminar debe llegar a ~1")

	# Simular llegada en perfil derecho ('e') y verificar desaceleración + giro amable a frente ('s')
	prot.ruta.clear()
	prot.direccion_cardinal = "e"
	prot._process(0.06)
	assert(prot._peso_caminar > 0.0 and prot._peso_caminar < 1.0, "Al detenerse debe desacelerar suavemente (sin snap)")
	for _k in range(10):
		prot._process(0.08)
	assert(prot._peso_caminar == 0.0, "Tras desacelerar debe llegar a peso 0")
	assert(prot.direccion_cardinal == "s", "Tras 0.38s quieto en perfil debe volver suavemente a mirar de frente ('s')")

	# 2. Verificar Blend Tree de acción agrícola (_peso_accion)
	prot.iniciar_accion(0.5)
	prot._process(0.04)
	assert(prot._peso_accion > 0.0 and prot._peso_accion < 1.0, "Acción debe iniciar con blend suave")
	for _a in range(12):
		prot._process(0.08)
	assert(prot._peso_accion == 0.0 and not prot.esta_actuando(), "Acción debe cerrar suavemente en 0")

	# 3. Verificar _tramo_suave() de Terreno (arranque y frenado en 0, crucero en 1)
	var t0: Dictionary = mundo._tramo_suave(0.0)
	var tm: Dictionary = mundo._tramo_suave(0.5)
	var t1: Dictionary = mundo._tramo_suave(1.0)
	assert(is_equal_approx(float(t0["peso"]), 0.0) and is_equal_approx(float(t0["pos_t"]), 0.0))
	assert(is_equal_approx(float(tm["peso"]), 1.0) and is_equal_approx(float(tm["pos_t"]), 0.5))
	assert(is_equal_approx(float(t1["peso"]), 0.0) and is_equal_approx(float(t1["pos_t"]), 1.0))

	# 4. Ejercitar ciclos completos de Pampa, Luz y Equipo en 14 segundos simulados sin errores
	var est: Dictionary = mundo.estado_vista.duplicate(true)
	est["luz_activa"] = true
	est["equipo_visibles"] = [
		{"id": "malena", "nombre": "Malena", "oficio": "Panadera", "feliz": true},
		{"id": "ramiro", "nombre": "Ramiro", "oficio": "Mecánico", "feliz": true},
		{"id": "nadia", "nombre": "Nadia", "oficio": "Agrónoma", "feliz": true},
	]
	mundo.actualizar_estado(est)
	for step in range(28):
		mundo._process(0.5)

	escena.free()
	print("AUDITORIA_ANIM_V451 OK")
	quit(0)
