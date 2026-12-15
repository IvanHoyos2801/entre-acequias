extends SceneTree
func _initialize():
	var modelo=preload("res://chacra.gd").new()
	var r=JSON.parse_string(FileAccess.get_file_as_string("res://data/rules.json")).items[0]
	assert(modelo.d.pesos==r.cash and modelo.d.semillas==r.seeds and modelo.d.agua==r.water_max)
	assert(modelo.actuar("sembrar",1000))
	assert(modelo.d.cosecha==1000+r.first_wheat_seconds)
	assert(not modelo.actuar("sembrar",1000))
	modelo.avanzar(1299)
	assert(modelo.d.agua==10)
	modelo.avanzar(1300)
	assert(modelo.d.agua==11)
	assert(modelo.actuar("vender",1300))
	assert(modelo.d.pesos==28)
	assert(not modelo.actuar("vender",1300))
	modelo.d.trigo=35
	assert(not modelo.actuar("sembrar",1300))
	assert(modelo.d.semillas==3 and modelo.d.agua==11)
	modelo.d.trigo=34
	assert(modelo.actuar("sembrar",1300))
	assert(modelo.espacio()==40)
	modelo.avanzar(1300+172800)
	assert(modelo.d.agua==12 and modelo.d.trigo==38)
	print("REGRESION OK")
	quit()
