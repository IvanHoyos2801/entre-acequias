extends SceneTree

## Suite v4.2.0 (Edición Arte HD Ilustrado y Animaciones Profesionales):
## Verifica:
## 1. 19 sprites HD ilustrados en res://assets/sprites_hd/ (5 retratos 160x160, 6 edificios heroicos, 8 árboles estacionales).
## 2. Nuevos frames animados en res://assets/sprites/ (>= 144 PNG: parpadeo avatar_s_blink, 4 frames trabajo agrícola,
##    4 frames de equipo x 4 integrantes, 4 frames Pampa y 4 frames agua de acequia).
## 3. Carga prioritaria de sprites HD en Terreno, PanelDialogo, PanelTaller e Inicio sin romper compatibilidad.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Verificar los 19 sprites HD en res://assets/sprites_hd/
	var esperados_hd: Array[String] = [
		"portrait_granjero_hd", "portrait_luz_hd", "portrait_malena_hd", "portrait_ramiro_hd", "portrait_nadia_hd",
		"house_hd", "shed_hd", "cistern_hd", "coop_hd", "jam_house_hd", "winery_hd",
		"tree_primavera_hd", "tree_verano_hd", "tree_otono_hd", "tree_invierno_hd",
		"apple_tree_primavera_hd", "apple_tree_verano_hd", "apple_tree_otono_hd", "apple_tree_invierno_hd",
	]
	for nhd in esperados_hd:
		var rhd := "res://assets/sprites_hd/%s.png" % nhd
		assert(ResourceLoader.exists(rhd), "Falta sprite HD v4.2.0: " + rhd)
		var tex: Texture2D = load(rhd)
		assert(tex != null and tex.get_width() >= 80, "Sprite HD inválido: " + nhd)

	# 2. Verificar nuevos frames de animación en res://assets/sprites/ (>= 144 PNG)
	for nsp in ["avatar_s_blink", "avatar_work_3", "avatar_work_4", "terrain_water_3", "terrain_water_4", "pet_pampa_3", "pet_pampa_4", "worker_luz_3", "worker_luz_4"]:
		assert(ResourceLoader.exists("res://assets/sprites/%s.png" % nsp), "Falta frame animado v4.2.0: " + nsp)

	var dir := DirAccess.open("res://assets/sprites")
	assert(dir != null)
	var pngs: int = 0
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if fn.ends_with(".png"):
			pngs += 1
		fn = dir.get_next()
	dir.list_dir_end()
	assert(pngs >= 144, "Se esperaban >= 144 sprites PNG base, hay %d" % pngs)

	# 3. Instanciar Inicio.tscn y verificar carga HD en Terreno, Protagonista y UI
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	assert(escena.mundo._spr_hd("house_hd") != null and escena.mundo._spr_hd("shed_hd") != null)
	assert(escena.mundo._spr_hd("tree_otono_hd") != null and escena.mundo._spr_hd("apple_tree_primavera_hd") != null)
	assert(escena.mundo._tex_agua_animada() != null)
	assert(escena.mundo.protagonista._tex_blink_s != null, "Protagonista debe cargar parpadeo")
	assert(escena.mundo.protagonista._tex_work.size() == 4, "Protagonista debe cargar 4 frames de trabajo")

	# Retrato HD en HUD y en Diálogo
	assert(escena.retrato_hud != null and escena.retrato_hud.texture.get_width() >= 128, "Retrato HUD debe usar HD 160x160")
	escena.mostrar_siguiente_visita_vecindario()
	assert(escena.panel_dialogo.retrato_rect.texture.get_width() >= 128, "PanelDialogo debe usar retrato HD 160x160")
	escena.panel_dialogo.cerrar()

	escena.free()
	print("ARTE_HD_ANIM_V42 OK")
	quit(0)
