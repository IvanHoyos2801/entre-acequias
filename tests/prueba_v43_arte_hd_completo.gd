extends SceneTree

## Suite v4.3.0 (Edición Arte HD Completo — Edificios, Personajes Cuerpo Entero y Mascota HD):
## Verifica:
## 1. 33 sprites HD ilustrados en res://assets/sprites_hd/ (incluye los 14 nuevos de v4.3.0:
##    oven_hd, oven_lit_hd, windmill_hd, tractor_hd, apiary_hd, pet_pampa_hd,
##    avatar_{s,n,e,o}_hd y worker_{luz,malena,ramiro,nadia}_hd).
## 2. Carga prioritaria en Terreno y Protagonista (filtro LINEAR para escalado sedoso).
## 3. Animación procedural activa (molino gira con brisa, protagonista camina y actúa con sprites HD).

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	var nuevos_v43: Array[String] = [
		"oven_hd", "oven_lit_hd", "windmill_hd", "tractor_hd", "apiary_hd",
		"pet_pampa_hd",
		"avatar_s_hd", "avatar_n_hd", "avatar_e_hd", "avatar_o_hd",
		"worker_luz_hd", "worker_malena_hd", "worker_ramiro_hd", "worker_nadia_hd",
	]
	for nhd in nuevos_v43:
		var rhd := "res://assets/sprites_hd/%s.png" % nhd
		assert(ResourceLoader.exists(rhd), "Falta sprite HD v4.3.0: " + rhd)
		var tex: Texture2D = load(rhd)
		assert(tex != null and tex.get_height() >= 90, "Sprite HD v4.3.0 inválido: " + nhd)

	var dir := DirAccess.open("res://assets/sprites_hd")
	assert(dir != null)
	var total_hd: int = 0
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if fn.ends_with(".png"):
			total_hd += 1
		fn = dir.get_next()
	dir.list_dir_end()
	assert(total_hd >= 33, "Se esperaban >= 33 sprites HD PNG, hay %d" % total_hd)

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var mundo: Terreno = escena.mundo
	for k in ["oven_hd", "oven_lit_hd", "windmill_hd", "tractor_hd", "apiary_hd", "pet_pampa_hd", "worker_luz_hd", "worker_malena_hd", "worker_ramiro_hd", "worker_nadia_hd"]:
		assert(mundo._spr_hd(k) != null, "Terreno no cargó sprite HD: " + k)

	var prot: Protagonista = mundo.protagonista
	assert(prot._tex_dirs_hd.size() == 4, "Protagonista debe cargar las 4 direcciones HD")
	assert(prot.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "Protagonista HD debe usar filtro LINEAR")

	# Verificar que el molino gira suavemente incluso con la brisa en reposo
	var ang0: float = mundo.angulo_aspas
	mundo._process(0.25)
	assert(mundo.angulo_aspas != ang0, "El molino debe girar suavemente con la brisa")

	# Verificar acción agrícola y caminata del protagonista con sprites HD
	prot.iniciar_accion(0.6)
	assert(prot.esta_actuando())
	prot._process(0.1)
	assert(mundo.mover_protagonista_a(Vector2i(4, 6)))
	prot._process(0.2)

	escena.free()
	print("ARTE_HD_COMPLETO_V43 OK")
	quit(0)
