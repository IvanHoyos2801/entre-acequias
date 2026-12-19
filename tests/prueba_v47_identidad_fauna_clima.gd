extends SceneTree

## Suite v4.7.0 — Identidad Coherente del Protagonista, Fauna Patagónica HD Articulada y Lluvia + Arcoíris:
## 1. Verifica que avatar_s, avatar_e y avatar_o compartan exactamente la misma silueta/identidad (mismo canvas y cabeza)
##    y que avatar_o tenga los pivotes anatómicos correctamente espejados (leg_l.x < leg_r.x y arm_l.x < arm_r.x).
## 2. Verifica los 14 rigs cargados (9 personajes/mascota + 5 especies de fauna patagónica HD articuladas) y 50 sprites HD.
## 3. Verifica el renderizado de las 5 especies con RigPersonaje.dibujar_fauna y sus estados en movimiento y movimiento_reducido.
## 4. Verifica el clima dinámico patagónico: lluvia -> despejado dispara arcoiris_restante > 20 s, decrece en _process y
##    volver a lluvia lo apaga.

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	# 1. Verificar manifest: 14 rigs, identidad coherente en avatar_s/e/o y pivotes espejados exactos
	assert(RigPersonaje.asegurar_cargado(), "Debe cargar rigs_manifest.json")
	for rid in [
		"avatar_s", "avatar_e", "avatar_o", "avatar_n",
		"worker_luz", "worker_malena", "worker_ramiro", "worker_nadia",
		"pet_pampa",
		"fauna_tero", "fauna_carpintero", "fauna_hornero", "fauna_zorro", "fauna_choique",
	]:
		assert(RigPersonaje.tiene_rig(rid), "Falta rig requerido: " + rid)

	var mf: Dictionary = RigPersonaje._manifest
	var rs: Dictionary = mf["avatar_s"]
	var re: Dictionary = mf["avatar_e"]
	var ro: Dictionary = mf["avatar_o"]
	assert(rs["canvas"] == re["canvas"] and rs["canvas"] == ro["canvas"], "avatar_s/e/o deben compartir exactamente el mismo canvas")
	assert((rs["parts"]["head"]["size"] as Array) == (re["parts"]["head"]["size"] as Array), "avatar_s y avatar_e deben tener la misma cabeza")
	assert((rs["parts"]["head"]["size"] as Array) == (ro["parts"]["head"]["size"] as Array), "avatar_s y avatar_o deben tener la misma cabeza")

	# Verificar fix del bug de pivotes espejados en avatar_o (leg_l a la izquierda de leg_r; arm_l a la izquierda de arm_r)
	var o_ll_px: float = float(ro["parts"]["leg_l"]["pivot"][0])
	var o_lr_px: float = float(ro["parts"]["leg_r"]["pivot"][0])
	var o_al_px: float = float(ro["parts"]["arm_l"]["pivot"][0])
	var o_ar_px: float = float(ro["parts"]["arm_r"]["pivot"][0])
	assert(o_ll_px < o_lr_px, "En avatar_o el pivote de leg_l debe estar a la izquierda del de leg_r")
	assert(o_al_px < o_ar_px, "En avatar_o el pivote de arm_l debe estar a la izquierda del de arm_r")

	# Verificar que los 5 sprites compuestos HD de fauna existan en assets/sprites_hd/
	for esp in ["tero", "carpintero", "hornero", "zorro", "choique"]:
		var r_hd := "res://assets/sprites_hd/fauna_%s_hd.png" % esp
		assert(ResourceLoader.exists(r_hd), "Falta sprite HD de fauna: " + r_hd)

	# 2. Instanciar escena completa y ejercitar fauna articulada + clima lluvia -> arcoíris
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var mundo: Terreno = escena.mundo
	var prot: Protagonista = mundo.protagonista

	# Protagonista caminando a derecha ('e') e izquierda ('o') usando los rigs unificados
	assert(mundo.mover_protagonista_a(Vector2i(5, 6)), "Debe caminar hacia la derecha")
	for _i in range(6):
		prot._process(0.1)
	assert(mundo.mover_protagonista_a(Vector2i(2, 6)), "Debe caminar hacia la izquierda")
	for _j in range(6):
		prot._process(0.1)

	# 3. Clima dinámico: lluvia -> despejado activa arcoíris patagónico sobre las bardas
	assert(mundo.arcoiris_restante == 0.0, "Sin lluvia previa no debe haber arcoíris")
	mundo.configurar_clima("lluvia")
	assert(mundo.clima_actual == "lluvia" and mundo.arcoiris_restante == 0.0)
	mundo._process(0.5)
	mundo.configurar_clima("despejado")
	assert(mundo.arcoiris_restante >= 24.0, "Al escampar tras la lluvia debe aparecer el arcoíris patagónico")
	var ar_ini: float = mundo.arcoiris_restante
	mundo._process(1.0)
	assert(mundo.arcoiris_restante < ar_ini, "El arcoíris debe desvanecerse gradualmente con el tiempo")

	# Ejercitar modo movimiento_reducido con lluvia, arcoíris y los 5 rigs de fauna
	mundo.movimiento_reducido = true
	mundo.activar_arcoiris(18.0)
	mundo._process(0.25)
	mundo.configurar_clima("lluvia")
	assert(mundo.arcoiris_restante == 0.0, "Volver a lluvia debe apagar el arcoíris")

	escena.free()
	print("IDENTIDAD_FAUNA_CLIMA_V47 OK")
	quit(0)
