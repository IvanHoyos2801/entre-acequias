extends SceneTree

## Prueba automatizada de EA-002:
## - Transformaciones isométricas de ida y vuelta para las 144 celdas y puntos fuera del tablero.
## - Integración de mundo e interfaz en Inicio.tscn, selección en (4,5) y (7,5),
##   protección ante clics fuera/UI y guardado con trigo pendiente.

const GrillaScript = preload("res://scripts/systems/grilla.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	_probar_transformaciones()
	_probar_escena_y_guardado()
	print("GRILLA OK")
	quit()


func _probar_transformaciones() -> void:
	# Criterio de aceptación de specifications/world.md: (4,5) queda a (-32,144) del origen.
	var p45: Vector2 = GrillaScript.celda_a_mundo(Vector2i(4, 5), Vector2.ZERO)
	assert(p45 == Vector2(-32.0, 144.0))

	var origenes: Array[Vector2] = [Vector2.ZERO, Vector2(640.0, 128.0), Vector2(-120.0, 45.0)]
	for origen in origenes:
		var contador := 0
		for y in range(12):
			for x in range(12):
				var celda := Vector2i(x, y)
				assert(GrillaScript.en_limites(celda))
				var centro: Vector2 = GrillaScript.celda_a_mundo(celda, origen)
				assert(GrillaScript.mundo_a_celda(centro, origen) == celda)
				# Puntos interiores al rombo deben volver a la misma celda.
				assert(GrillaScript.mundo_a_celda(centro + Vector2(8.0, 0.0), origen) == celda)
				assert(GrillaScript.mundo_a_celda(centro + Vector2(-8.0, 0.0), origen) == celda)
				assert(GrillaScript.mundo_a_celda(centro + Vector2(0.0, 5.0), origen) == celda)
				assert(GrillaScript.mundo_a_celda(centro + Vector2(0.0, -5.0), origen) == celda)
				contador += 1
		assert(contador == 144)

	# Empates con floor(valor + 0.5): punto medio entre (0,0) y (1,0) -> dx=16, dy=8 => fx=0.5, fy=0.0 => (1,0)
	assert(GrillaScript.mundo_a_celda_cruda(Vector2(16.0, 8.0), Vector2.ZERO) == Vector2i(1, 0))
	# Punto medio entre (0,0) y (0,1) -> dx=-16, dy=8 => fx=0.0, fy=0.5 => (0,1)
	assert(GrillaScript.mundo_a_celda_cruda(Vector2(-16.0, 8.0), Vector2.ZERO) == Vector2i(0, 1))

	# Puntos fuera del tablero deben devolverse como inválidos.
	var celdas_fuera: Array[Vector2i] = [
		Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1),
		Vector2i(12, 0), Vector2i(0, 12), Vector2i(12, 12),
		Vector2i(4, -2), Vector2i(15, 5), Vector2i(-5, 11),
	]
	for cf in celdas_fuera:
		assert(not GrillaScript.en_limites(cf))
		var p_fuera: Vector2 = GrillaScript.celda_a_mundo(cf, Vector2(640.0, 128.0))
		assert(GrillaScript.mundo_a_celda(p_fuera, Vector2(640.0, 128.0)) == GrillaScript.CELDA_INVALIDA)

	assert(GrillaScript.mundo_a_celda(Vector2(-5000.0, -5000.0), Vector2(640.0, 128.0)) == GrillaScript.CELDA_INVALIDA)
	assert(GrillaScript.mundo_a_celda(Vector2(5000.0, 5000.0), Vector2(640.0, 128.0)) == GrillaScript.CELDA_INVALIDA)


func _probar_escena_y_guardado() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	# Limpiar archivos si existieran de otra prueba en el mismo perfil temporal.
	for ruta_limpia in ["user://semilla_v1.dat", "user://la_chacra_v2.dat", "user://la_chacra_v2.bak"]:
		if FileAccess.file_exists(ruta_limpia):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_limpia))

	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	assert(a.get_node_or_null("Mundo") != null)
	assert(a.get_node_or_null("Interfaz") is CanvasLayer)
	assert(a.mundo.PARCELA_ACTIVA == Vector2i(4, 5))
	assert(a.mundo.PARCELA_FUTURA == Vector2i(7, 5))

	# Verificar que los paneles de interfaz bloquean clics hacia el mundo.
	var barra_sup: Control = a.interfaz.get_node("Hud/BarraSuperior")
	var panel_inf: Control = a.interfaz.get_node("Hud/PanelInferior")
	assert(barra_sup.mouse_filter == Control.MOUSE_FILTER_STOP)
	assert(panel_inf.mouse_filter == Control.MOUSE_FILTER_STOP)

	# Clic fuera del tablero: nunca siembra.
	var fuera: Vector2i = a.mundo.procesar_clic_pantalla(Vector2(-200.0, -200.0))
	assert(fuera == GrillaScript.CELDA_INVALIDA)
	assert(a.seleccion_actual == "ninguna")
	assert(a.modelo.d.cosecha == 0 and a.modelo.d.semillas == 4)

	# Clic en segunda parcela (7,5): la selecciona sin sembrar accidentalmente.
	var pos_futura: Vector2 = a.mundo.obtener_pantalla_de_celda(Vector2i(7, 5))
	assert(a.mundo.procesar_clic_pantalla(pos_futura) == Vector2i(7, 5))
	assert(a.seleccion_actual == "parcela_2")
	assert(a.modelo.d.cosecha == 0 and a.modelo.d.semillas == 4)

	# Clic en parcela activa (4,5): selecciona y enfoca, sin sembrar accidentalmente.
	var pos_activa: Vector2 = a.mundo.obtener_pantalla_de_celda(Vector2i(4, 5))
	assert(a.mundo.procesar_clic_pantalla(pos_activa) == Vector2i(4, 5))
	assert(a.seleccion_actual == "parcela_activa")
	assert(a.modelo.d.cosecha == 0 and a.modelo.d.semillas == 4)

	# Sembrar desde el control existente, verificar reflejo visual, guardar y reabrir con trigo pendiente.
	a.pulsar("sembrar")
	assert(not a.error)
	assert(a.modelo.d.cosecha > a.modelo.d.ultimo)
	assert(a.mundo.estado_vista.cosecha_activa)
	var cosecha_guardada: int = int(a.modelo.d.cosecha)
	a.free()

	var b = escena.instantiate()
	root.add_child(b)
	assert(not b.error)
	assert(b.modelo.d.cosecha == cosecha_guardada)
	assert(b.modelo.d.semillas == 3)
	assert(b.mundo.estado_vista.cosecha_activa)
	b.free()

	# Limpiar para no afectar pruebas posteriores.
	for ruta_limpia in ["user://semilla_v1.dat", "user://la_chacra_v2.dat", "user://la_chacra_v2.bak"]:
		if FileAccess.file_exists(ruta_limpia):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_limpia))
