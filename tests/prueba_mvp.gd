extends SceneTree

## Prueba automatizada del cierre de MVP local (EA-012 a EA-016):
## - EA-012: Construcción de gallinero 2x2 ($R 90 -> $R 20), doble clic sin doble compra, bloqueos y movimiento.
## - EA-013: Postura de huevos (2 tandas -> 6 huevos en 3600 s), pausa sin deuda y pedido único de $R 23.
## - EA-014: Luz en parcela 2 con molino ocupado, espera sin doble cobro, excedente libre y cancelación.
## - EA-015: Franja lateral de escritorio con 10 cambios de vista durante molienda y restauración de cámara.
## - EA-016: Prueba local completa de 48 horas simuladas (equivalencia temporal y doble reapertura).

const ChacraScript = preload("res://chacra.gd")
const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	_probar_ea012_construccion()
	_probar_ea013_postura_y_pedido_huevos()
	_probar_ea014_luz_dos_parcelas_y_molino_ocupado()
	_probar_ea015_franja_lateral_y_diez_cambios()
	_probar_ea016_simulacion_48h_completa()
	_limpiar_archivos()
	print("MVP OK")
	quit()


func _limpiar_archivos() -> void:
	for ruta in [
		GuardadoScript.RUTA_V1,
		GuardadoScript.RUTA_ACTUAL,
		GuardadoScript.RUTA_RESPALDO,
		GuardadoScript.RUTA_ACTUAL + ".tmp",
		GuardadoScript.RUTA_RESPALDO + ".tmp",
	]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func _probar_ea012_construccion() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 90

	# Bloqueos: acequia (x=9), edificio (casa), parcela (4,5), fuera de mapa.
	assert(not m.construir_edificio("gallinero", 8, 4, 0, 100))  # Invade acequia x=9
	assert(not m.construir_edificio("gallinero", 9, 4, 0, 100))  # Sobre acequia/puente
	assert(not m.construir_edificio("gallinero", 1, 0, 0, 100))  # Superposición con casa
	assert(not m.construir_edificio("gallinero", 4, 5, 0, 100))  # Superposición con parcela 1
	assert(not m.construir_edificio("gallinero", 11, 11, 0, 100)) # Fuera de límites
	assert(m.d.pesos == 90 and not m.tiene_edificio("gallinero"))

	# Saldo insuficiente conserva mapa y saldo.
	m.d.pesos = 69
	assert(not m.construir_edificio("gallinero", 10, 4, 0, 100))
	assert(m.d.pesos == 69 and not m.tiene_edificio("gallinero"))

	# Criterio de aceptación de specifications/buildings.md:
	# Con $R 90 y gallinero válido 2x2 quedan $R 20. Doble clic no repite compra.
	m.d.pesos = 90
	var prev: Dictionary = m.validar_construccion("gallinero", 10, 4, 0)
	assert(prev.ok and prev.costo == 70 and prev.saldo_restante == 20)
	assert(m.construir_edificio("gallinero", 10, 4, 1, 100))
	assert(m.d.pesos == 20 and m.tiene_edificio("gallinero"))
	assert(not m.construir_edificio("gallinero", 10, 6, 0, 100)) # Doble clic rechazado!
	assert(m.d.pesos == 20 and m.d.edificios_extra.size() == 1)

	# Mover gallinero ocioso sin costo conserva su identidad.
	assert(m.mover_edificio("gallinero", 10, 6, 2, 110))
	var ed: Dictionary = m.obtener_edificio_extra("gallinero")
	assert(ed.x == 10 and ed.y == 6 and ed.rotacion == 2 and m.d.pesos == 20)


func _probar_ea013_postura_y_pedido_huevos() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 90
	m.d.inv["trigo"] = 4
	m.sincronizar_espejos()
	assert(m.construir_edificio("gallinero", 10, 4, 0, 0))

	# Criterio de aceptación de specifications/livestock.md:
	# Dos tandas consecutivas dan seis huevos en 3600 s.
	assert(m.iniciar_postura(0))
	assert(m.d.inv["trigo"] == 2 and m.d.agua == 11)
	# No puede moverse mientras hay postura activa.
	assert(not m.mover_edificio("gallinero", 10, 6, 0, 100))
	m.avanzar(1799)
	assert(m.d.inv["huevo"] == 0)
	m.avanzar(1800)
	assert(m.d.inv["huevo"] == 3 and not m.d.gallinero_orden.activo)

	assert(m.iniciar_postura(1800))
	m.avanzar(3600)
	assert(m.d.inv["huevo"] == 6 and m.d.inv["trigo"] == 0)

	# Sin trigo pausa sin deuda ni muerte y no produce.
	assert(not m.iniciar_postura(3600))
	m.avanzar(7200)
	assert(m.d.inv["huevo"] == 6 and m.d.pesos == 20)

	# Entrega única del pedido de Pastafrolas (6 huevos -> +$R 23).
	assert(m.entregar_pedido("club_huevos", 7200))
	assert(m.d.inv["huevo"] == 0 and m.d.pesos == 43)
	m.d.inv["huevo"] = 6
	m.sincronizar_espejos()
	assert(not m.entregar_pedido("club_huevos", 7200)) # Pago único garantizado!
	assert(m.d.pesos == 43 and m.d.inv["huevo"] == 6)


func _probar_ea014_luz_dos_parcelas_y_molino_ocupado() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 44
	m.d.tutorial = false
	m.d.entregas["club_pan"] = true
	m.d.pedido = false
	m.d.parcelas[1]["familia_previa"] = "legumbre" # Para obtener 5 trigos (+1 rotación) en parcela 2!
	m.d.inv["girasol"] = 4
	m.sincronizar_espejos()

	# Ocupar el molino con aceite (t=100 -> fin t=1300) y sembrar trigo en Parcela 2 (t=100 -> fin t=400, 5 trigos).
	assert(m.moler_receta("aceite", 100))
	assert(m.sembrar_parcela(1, "trigo", 100))
	assert(m.d.parcelas[1].salida == 5)

	# Delegar a Luz sobre Parcela 2 con molino ocupado: reserva $R 3 (disponible = 41).
	assert(m.delegar_luz(1, 120))
	assert(m.disponible() == 41 and m.d.pesos == 44 and m.d.luz_parcela == 1)

	# Al cosechar en t=400: 5 trigos en galpón, 4 reservados para Luz, 1 libre (excedente conservado!), molino aún ocupado.
	m.avanzar(400)
	assert(m.d.inv["trigo"] == 5)
	assert(m.cantidad_reservada("trigo") == 4 and m.cantidad_libre("trigo") == 1)
	assert(m.d.luz and m.d.luz_estado == "esperando_molino")
	assert(m.d.pesos == 44 and m.disponible() == 41) # Aún no se descontó definitivamente!
	# No se puede vender el trigo reservado de Luz, solo el 1 libre.
	assert(not m.vender_producto("trigo", 2, 400))
	assert(m.vender_producto("trigo", 1, 400)) # +$R 2 -> pesos=46, disponible=43
	assert(m.d.pesos == 46 and m.d.inv["trigo"] == 4)

	# Al liberarse el molino en t=1300: acredita 1 aceite, Luz cobra $R 3 una sola vez (pesos -> 43) y arranca harina (fin 1900).
	m.avanzar(1300)
	assert(m.d.inv["aceite"] == 1)
	assert(m.d.pesos == 43 and not m.d.luz and m.d.luz_estado == "libre")
	assert(m.d.inv["trigo"] == 0 and m.d.molino_orden.producto == "harina" and m.d.molino_orden.fin == 1900)

	# En t=1900 entrega 2 harinas sin doble cobro.
	m.avanzar(1900)
	assert(m.d.inv["harina"] == 2 and m.d.pesos == 43)

	# Cancelar mientras Luz espera molino devuelve los $R 3 y libera los 4 trigos.
	m.d.inv["girasol"] = 4
	m.sincronizar_espejos()
	assert(m.moler_receta("aceite", 2000))
	assert(m.sembrar_parcela(1, "trigo", 2000))
	assert(m.delegar_luz(1, 2010))
	m.avanzar(2300)
	assert(m.d.luz_estado == "esperando_molino" and m.cantidad_reservada("trigo") == 4)
	assert(m.cancelar_luz(2350))
	assert(not m.d.luz and m.disponible() == m.d.pesos and m.cantidad_reservada("trigo") == 0 and m.cantidad_libre("trigo") >= 4)


func _probar_ea015_franja_lateral_y_diez_cambios() -> void:
	_limpiar_archivos()
	var escena: PackedScene = load("res://Inicio.tscn")
	var a = escena.instantiate()
	root.add_child(a)

	# Construir gallinero vía modo construcción (y verificar cancelación sin cobro antes).
	a.modelo.d.pesos = 90
	a.modelo.d.inv["trigo"] = 4
	a.modelo.sincronizar_espejos()
	a.iniciar_modo_construccion("gallinero", Vector2i(10, 4))
	a.rotar_preview_construccion()
	a.cancelar_construccion()
	assert(a.modelo.d.pesos == 90 and not a.modelo.tiene_edificio("gallinero"))

	a.iniciar_modo_construccion("gallinero", Vector2i(10, 4))
	assert(a.confirmar_construccion())
	assert(a.modelo.d.pesos == 20 and a.modelo.tiene_edificio("gallinero"))
	# El protagonista no puede caminar sobre la huella 2x2 del gallinero.
	assert(not a.mundo.mover_protagonista_a(Vector2i(10, 4)))
	assert(not a.mundo.mover_protagonista_a(Vector2i(11, 5)))

	# Iniciar molienda y alternar 10 veces entre vista isométrica y franja lateral.
	a.pulsar("moler")
	assert(a.modelo.d.molino > 0)
	a.mundo.camara.desplazar(Vector2(60.0, -25.0))
	var pos_cam_antes: Vector2 = a.mundo.camara.position
	a.mundo.camara.acercar_en_centro()
	var zoom_cam_antes: int = a.mundo.camara.zoom_entero

	for _i in range(10):
		a.alternar_franja_escritorio(true)
		assert(a.en_modo_franja and a.franja.visible)
		assert(a.franja.usar_fondo_opaco) # En headless conserva fondo opaco seguro
		a.alternar_franja_escritorio(false)
		assert(not a.en_modo_franja and not a.franja.visible)
		assert(a.mundo.camara.position == pos_cam_antes and a.mundo.camara.zoom_entero == zoom_cam_antes)

	# Simular vencimiento de la molienda, guardar y reabrir dos veces -> un único lote de 2 harinas.
	a.modelo.d.molino_orden.fin -= 700
	a.modelo.sincronizar_espejos()
	assert(a.guardar())
	a.free()

	var b = escena.instantiate()
	root.add_child(b)
	assert(b.modelo.d.inv["harina"] == 2 and b.modelo.tiene_edificio("gallinero"))
	b.free()

	var c = escena.instantiate()
	root.add_child(c)
	assert(c.modelo.d.inv["harina"] == 2 and c.modelo.d.pesos == 20)
	c.free()


func _probar_ea016_simulacion_48h_completa() -> void:
	_limpiar_archivos()
	var m_pasos = ChacraScript.new()
	var t: int = 10000

	# Día 0: recorrido inicial -> harina -> club_pan ($R 24).
	assert(m_pasos.sembrar_parcela(0, "trigo", t))     # 30 s
	assert(m_pasos.sembrar_parcela(1, "trigo", t))     # 300 s
	t += 30
	assert(m_pasos.moler_receta("harina", t))          # fin t+600
	assert(m_pasos.sembrar_parcela(0, "arveja", t))    # rotación +1 -> 4 arvejas, fin t+900
	t += 600
	assert(m_pasos.entregar_pedido("club_pan", t))     # +$R 24 -> $R 41
	assert(m_pasos.d.pesos == 41)

	# Sembrar girasol en P1 y zapallo anco extendido (24 h) en P0 tras cosechar arveja.
	t += 300 # t = 10930 (arveja lista -> 4 arvejas)
	m_pasos.avanzar(t)
	assert(m_pasos.d.inv["arveja"] == 4)
	assert(m_pasos.vender_producto("arveja", 4, t))    # +$R 24 -> $R 65
	assert(m_pasos.vender_producto("trigo", 4, t))     # +$R 8 -> $R 73
	assert(m_pasos.construir_edificio("gallinero", 10, 4, 0, t)) # -$R 70 -> $R 3
	assert(m_pasos.d.pesos == 3)

	# Sembrar trigo en P0 (rotación +1 -> 5 trigos) y trigo en P1 -> cosechar -> postura de huevos.
	assert(m_pasos.sembrar_parcela(0, "trigo", t))
	assert(m_pasos.sembrar_parcela(1, "trigo", t))
	t += 300
	m_pasos.avanzar(t)
	assert(m_pasos.d.inv["trigo"] == 9)
	assert(m_pasos.iniciar_postura(t))                 # 2 trigos + 1 agua -> 3 huevos en 1800 s
	assert(m_pasos.moler_receta("harina", t))          # 4 trigos -> 2 harinas en 600 s

	# Clonar antes de simular 48 horas completas (172.800 s) y comparar pasos de 5 min vs salto único.
	var m_salto = ChacraScript.new()
	m_salto.d = bytes_to_var(var_to_bytes(m_pasos.d))
	var t_fin_48h: int = t + 172800
	for step in range(1, 577): # 576 pasos de 300 s = 48 horas exactas
		m_pasos.avanzar(t + step * 300)
	m_salto.avanzar(t_fin_48h)
	assert(m_pasos.d == m_salto.d)
	assert(m_pasos.d.agua == 12 and m_pasos.d.inv["huevo"] == 3 and m_pasos.d.inv["harina"] == 2)

	# Persistir en guardado v4 y reabrir dos veces sin duplicar nada.
	assert(GuardadoScript.guardar(m_pasos.d, m_pasos.agua_max))
	var carga1: Dictionary = GuardadoScript.cargar(m_pasos.agua_max)
	assert(carga1.ok and carga1.datos == m_pasos.d)
	var carga2: Dictionary = GuardadoScript.cargar(m_pasos.agua_max)
	assert(carga2.ok and carga2.datos == m_pasos.d)
