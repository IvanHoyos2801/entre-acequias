extends SceneTree
func _initialize():
	call_deferred("probar")
func probar():
	if OS.get_environment("EA_PRUEBA")!="1" or FileAccess.file_exists("user://semilla_v1.dat"):
		print("Requiere perfil de prueba vacío y EA_PRUEBA=1")
		quit(1)
		return
	var escena=load("res://Inicio.tscn")
	var a=escena.instantiate()
	root.add_child(a)
	a.pulsar("sembrar")
	assert(not a.error)
	a.modelo.d.cosecha-=60
	assert(a.guardar())
	a.free()
	var b=escena.instantiate()
	root.add_child(b)
	assert(b.modelo.d.trigo==4 and not b.error)
	b.free()
	var c=escena.instantiate()
	root.add_child(c)
	assert(c.modelo.d.trigo==4 and c.modelo.d.semillas==3)
	print("DISCO OK")
	quit()
