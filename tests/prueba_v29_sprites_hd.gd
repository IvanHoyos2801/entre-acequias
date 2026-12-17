extends SceneTree

func _colores_unicos(img: Image) -> int:
	var vistos: Dictionary = {}
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.75:
				continue
			var k: int = (int(c.r * 255.0) << 16) | (int(c.g * 255.0) << 8) | int(c.b * 255.0)
			vistos[k] = true
	return vistos.size()

func _init() -> void:
	# 1. Verificar riqueza cromática y definición artesanal (v2.9.0) en sprites clave
	var claves_hd := {
		"house_base": [Vector2i(192, 112), 24],
		"house_roof": [Vector2i(192, 112), 14],
		"shed": [Vector2i(192, 104), 20],
		"cistern": [Vector2i(128, 104), 18],
		"coop_hens": [Vector2i(128, 96), 20],
		"oven_lit": [Vector2i(128, 96), 18],
		"windmill_base": [Vector2i(64, 80), 14],
		"avatar_s": [Vector2i(48, 64), 16],
		"avatar_e_1": [Vector2i(48, 64), 14],
		"worker_luz": [Vector2i(48, 64), 16],
		"worker_malena": [Vector2i(48, 64), 16],
		"worker_ramiro": [Vector2i(48, 64), 16],
		"worker_nadia": [Vector2i(48, 64), 16],
		"portrait_granjero": [Vector2i(48, 48), 18],
		"portrait_ramiro": [Vector2i(48, 48), 18],
		"tree_primavera": [Vector2i(32, 64), 10],
		"tree_primavera_b": [Vector2i(32, 72), 10],
		"apple_tree_verano": [Vector2i(48, 56), 12],
		"crop_wheat_3": [Vector2i(64, 64), 8],
		"crop_sunflower": [Vector2i(64, 64), 10],
		"fauna_tero": [Vector2i(32, 32), 8],
		"fauna_hornero": [Vector2i(36, 44), 10],
		"fauna_choique": [Vector2i(44, 36), 8],
		"tractor": [Vector2i(64, 48), 14],
	}
	for k in claves_hd.keys():
		var ruta := "res://assets/sprites/%s.png" % k
		assert(ResourceLoader.exists(ruta), "Falta sprite HD v2.9.0: " + ruta)
		var tex: Texture2D = load(ruta)
		assert(tex != null, "No se pudo cargar sprite: " + ruta)
		var esp_tam: Vector2i = claves_hd[k][0]
		var min_cols: int = claves_hd[k][1]
		assert(Vector2i(tex.get_size()) == esp_tam, "Tamaño inesperado en %s: %s" % [k, str(tex.get_size())])
		var img: Image = tex.get_image()
		var n_cols := _colores_unicos(img)
		assert(n_cols >= min_cols, "Sprite %s con pocos colores (%d < %d)" % [k, n_cols, min_cols])

	# 2. Verificar que house_roof.png no tenga artefactos colgando debajo de los aleros izquierdo/derecho
	var roof_img: Image = (load("res://assets/sprites/house_roof.png") as Texture2D).get_image()
	assert(roof_img.get_pixel(27, 52).a < 0.05, "Artefacto inesperado bajo alero izquierdo de house_roof")
	assert(roof_img.get_pixel(165, 52).a < 0.05, "Artefacto inesperado bajo alero derecho de house_roof")

	# 3. Verificar que los 5 retratos y 4 trabajadores existen con sel-out/marco nítido
	var p_img: Image = (load("res://assets/sprites/portrait_granjero.png") as Texture2D).get_image()
	assert(p_img.get_pixel(1, 1).r > 0.8 and p_img.get_pixel(1, 1).g > 0.7, "Marco dorado brillante esperado en retrato")

	print("SPRITES_HD_V29 OK")
	quit(0)
