extends SceneTree

## Suite v2.2.0 · Upgrade visual integral (51 sprites PNG con hue-shifting, acequia continua, compuerta y prado orgánico).

const EscenaInicio = preload("res://Inicio.tscn")


func _init() -> void:
	for spr in ["terrain_grass_v2", "terrain_grass_v3", "sluice_gate", "bush_flowers", "house_base", "house_roof", "windmill_base"]:
		assert(ResourceLoader.exists("res://assets/sprites/%s.png" % spr))

	var a = EscenaInicio.instantiate()
	root.add_child(a)
	await process_frame

	assert(a.mundo._spr("sluice_gate") != null)
	assert(a.mundo._spr("bush_flowers") != null)
	assert(a.mundo._spr("terrain_grass_v2") != null)
	assert(a.mundo._spr("terrain_grass_v3") != null)
	assert(not a.mundo.modo_construccion)
	a.iniciar_modo_construccion("gallinero", Vector2i(10, 4))
	assert(a.mundo.modo_construccion)
	a.cancelar_construccion()
	assert(not a.mundo.modo_construccion)

	a.queue_free()
	await process_frame
	print("ARTE_V22 OK")
	quit(0)
