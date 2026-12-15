extends SceneTree

## Prueba automatizada del bloque de Ampliación local (EA-017 a EA-021):
## - EA-017: Horno/pan ($R 90), colas ($R 40), cisterna 18 ($R 60), goteo ($R 60), galpón +20 ($R 50) y 3ª parcela ($R 180).
## - EA-018: Cría avícola (8 h incubación + 16 h recría, reserva no rematable, sin duplicar tras 48 h y 2 aperturas).
## - EA-019: Maquinaria (Surco 65 admite 55 CV, rechaza 80 CV sin consumir gasoil, revisión a los 10 usos por $R 8 / 20 min).
## - EA-020: Investigación única persistente y energía (demanda 6, gen 2, bat 3 -> $R 2 de red; sin consumo parcial).
## - EA-021: Automatización (12 trigos con 4 protegidos -> 2 moliendas Luz dejan 4 harinas y cuestan $R 6; rechaza ciclo).

const ChacraScript = preload("res://chacra.gd")
const GuardadoScript = preload("res://scripts/core/guardado.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	if OS.get_environment("EA_PRUEBA") != "1":
		print("Requiere EA_PRUEBA=1")
		quit(1)
		return
	_probar_ea017_taller_horno_colas_mejoras()
	_probar_ea018_cria_48h_y_reapertura()
	_probar_ea019_maquinaria_potencia_y_revision()
	_probar_ea020_investigacion_y_energia()
	_probar_ea021_automatizacion_reglas_y_ciclos()
	_limpiar_archivos()
	print("AMPLIACION OK")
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


func _probar_ea017_taller_horno_colas_mejoras() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 500
	# Horno bloqueado antes de cumplir pedido tutorial.
	assert(not m.construir_edificio("horno", 10, 7, 0, 0))
	m.d.entregas["club_pan"] = true
	m.d.pedido = false
	m.sincronizar_espejos()

	# Construir horno ($R 90) y hornear 2 harinas + 1 agua -> 3 panes en 900 s.
	assert(m.construir_edificio("horno", 10, 7, 0, 0))
	assert(m.d.pesos == 410 and m.tiene_edificio("horno"))
	m.d.inv["harina"] = 2
	m.sincronizar_espejos()
	assert(m.iniciar_horno(0))
	m.avanzar(899)
	assert(m.d.inv["pan"] == 0)
	m.avanzar(900)
	assert(m.d.inv["pan"] == 3)
	assert(m.vender_producto("pan", 3, 900)) # 3 * $R 9 = +$R 27
	assert(m.d.pesos == 437)

	# Mejoras del GDD: cisterna 18 ($R 60), goteo ($R 60), galpón +20 ($R 50).
	assert(m.ampliar_cisterna(900))
	assert(m.agua_max_actual() == 18 and m.d.pesos == 377)
	m.avanzar(900 + 3600)
	assert(m.d.agua == 18)
	assert(m.instalar_goteo(0, 4500))
	assert(m.d.pesos == 317)
	assert(m.prever_siembra(0, "trigo").agua_req == 1) # Ahorra 1 de agua (2 -> 1)
	assert(m.ampliar_galpon(4500))
	assert(m.capacidad_actual() == 60 and m.d.pesos == 267)

	# Tercera parcela ($R 180) requiere 2 familias distintas cosechadas.
	assert(not m.construir_tercera_parcela(4, 8, 4500))
	m.d.mejoras["familias_cosechadas"] = {"cereal": true, "legumbre": true}
	assert(m.construir_tercera_parcela(4, 8, 4500))
	assert(m.d.parcelas.size() == 3 and m.d.pesos == 87)

	# Escenario GDD §24: 12 trigos, colas en molino y gallinero -> tras 48 h: 4 harinas, 6 huevos, 0 trigos, 12 agua.
	var mq = ChacraScript.new()
	mq.d.pesos = 200
	mq.d.inv["sem_trigo"] = 0
	mq.d.inv["trigo"] = 12
	mq.sincronizar_espejos()
	assert(mq.construir_edificio("gallinero", 10, 4, 0, 0))
	assert(mq.comprar_cola("molino", 0))
	assert(mq.comprar_cola("gallinero", 0))
	# Activa + en espera en gallinero (4 trigos) y activa + en espera en molino (8 trigos).
	assert(mq.iniciar_postura(0))
	assert(mq.encolar_estacion("gallinero", "huevo", 0))
	assert(mq.moler_receta("harina", 0))
	assert(mq.encolar_estacion("molino", "harina", 0))
	# Verificar cancelación y re-encolado sin pérdida.
	assert(mq.cancelar_cola("molino", 0))
	assert(mq.cantidad_libre("trigo") == 4)
	assert(mq.encolar_estacion("molino", "harina", 0))
	assert(mq.cantidad_libre("trigo") == 0)

	mq.avanzar(172800) # 48 horas
	assert(mq.d.inv["harina"] == 4 and mq.d.inv["huevo"] == 6 and mq.d.inv["trigo"] == 0 and mq.d.agua == 12)


func _probar_ea018_cria_48h_y_reapertura() -> void:
	_limpiar_archivos()
	var m = ChacraScript.new()
	m.d.pesos = 200
	m.d.inv["trigo"] = 8
	m.sincronizar_espejos()
	assert(m.construir_edificio("gallinero", 10, 4, 0, 0))
	assert(m.ampliar_gallinero_cria(0)) # -$R 80 -> $R 50, plazas 3 -> 6
	assert(m.d.cria.plazas_max == 6 and m.d.cria.adultas == 3)

	# Iniciar cría ($R 6, 4 trigos, 2 agua) -> reserva plaza + incubadora.
	var r: Dictionary = m.iniciar_cria(0)
	assert(r.ok and int(r.reserva_id) > 0)
	var rid: int = int(r.reserva_id)
	assert(not SistemaCria.puede_ofrecer_en_remate(m.d.cria, rid)) # Nunca rematable!
	assert(not SistemaCria.incubadora_libre(m.d.cria))
	assert(SistemaCria.plazas_libres(m.d.cria) == 2) # 3 adultas + 1 reserva = 4/6

	# Ocupar las 2 plazas restantes comprando adultas; la 6ª plaza está reservada por la cría y no puede comprarse otra.
	assert(m.comprar_ponedora_adulta(0)) # 4 adultas
	assert(m.comprar_ponedora_adulta(0)) # 5 adultas
	assert(not m.comprar_ponedora_adulta(0)) # 5 adultas + 1 cría = 6/6 -> bloqueado!

	# A las 8 h (28800 s): pasa a "criando", conserva el mismo reserva_id y libera incubadora.
	m.avanzar(28800)
	assert(m.d.cria.ciclos.size() == 1 and m.d.cria.ciclos[0].fase == "criando" and int(m.d.cria.ciclos[0].reserva_id) == rid)
	assert(SistemaCria.incubadora_libre(m.d.cria))

	# Guardar durante recría, avanzar 48 h y reabrir dos veces -> exactamente 1 adulta nueva (total 6) sin duplicar.
	assert(GuardadoScript.guardar(m.d, m.agua_max_actual()))
	var c1 := GuardadoScript.cargar(m.agua_max_actual())
	assert(c1.ok)
	var m1 = ChacraScript.new()
	m1.d = c1.datos
	m1.avanzar(172800) # 48 h
	assert(m1.d.cria.adultas == 6 and m1.d.cria.ciclos.is_empty())
	assert(GuardadoScript.guardar(m1.d, m1.agua_max_actual()))

	var c2 := GuardadoScript.cargar(m1.agua_max_actual())
	assert(c2.ok)
	var m2 = ChacraScript.new()
	m2.d = c2.datos
	m2.avanzar(172800)
	assert(m2.d.cria.adultas == 6 and m2.d.cria.ciclos.is_empty())


func _probar_ea019_maquinaria_potencia_y_revision() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 200
	m.d.maquinaria["gasoil"] = 30

	# Criterio exacto de specifications/machinery.md: Surco 65 admite 55 CV y rechaza 80 CV sin consumir gasoil ni saldo.
	var rechazo: Dictionary = m.usar_maquinaria("surco", 80, 100)
	assert(not rechazo.ok)
	assert(m.d.maquinaria["gasoil"] == 30 and m.d.pesos == 200)

	# Barda 95 admite 80 CV.
	assert(m.usar_maquinaria("barda", 80, 100).ok)

	# Ejecutar 10 servicios en Surco 65 (55 CV): el décimo termina y exige revisión antes del 11°.
	for i in range(10):
		var res: Dictionary = m.usar_maquinaria("surco", 55, 200 + i * 10)
		assert(res.ok)
	assert(m.d.maquinaria.equipos["surco"].usos_desde_revision == 10)
	assert(m.d.maquinaria.equipos["surco"].requiere_revision)
	assert(not m.usar_maquinaria("surco", 55, 400).ok) # Bloqueado hasta revisar!

	# Revisión de 20 min por $R 8.
	var pesos_pre: int = m.d.pesos
	assert(m.iniciar_revision_maquinaria("surco", 400))
	assert(m.d.pesos == pesos_pre - 8)
	m.avanzar(1599)
	assert(not m.usar_maquinaria("surco", 55, 1599).ok) # Aún en revisión
	m.avanzar(1600) # +1200 s
	assert(not m.d.maquinaria.equipos["surco"].requiere_revision and m.d.maquinaria.equipos["surco"].usos_desde_revision == 0)
	assert(m.usar_maquinaria("surco", 55, 1600).ok)


func _probar_ea020_investigacion_y_energia() -> void:
	_limpiar_archivos()
	var m = ChacraScript.new()
	m.d.pesos = 100
	m.d.inv["arveja"] = 4
	m.d.inv["harina"] = 2
	m.sincronizar_espejos()

	# Criterio exacto de specifications/research.md: Demanda 6, generación 2, batería 3 -> requiere $R 2 de red.
	m.d.investigacion.energia["generacion"] = 2
	m.d.investigacion.energia["bateria"] = 3
	m.d.investigacion.energia["tope_red_pesos"] = 0 # Tope insuficiente -> no consume batería ni saldo!
	var falla_en: Dictionary = m.consumir_energia_empaque(6, 100)
	assert(not falla_en.ok and falla_en.costo_red == 2)
	assert(m.d.investigacion.energia["bateria"] == 3 and m.d.pesos == 100)

	m.d.investigacion.energia["tope_red_pesos"] = 4
	var ok_en: Dictionary = m.consumir_energia_empaque(6, 100)
	assert(ok_en.ok and ok_en.costo_red == 2 and ok_en.usa_red == 1)
	assert(m.d.pesos == 98 and m.d.investigacion.energia["bateria"] == 0)

	# Investigación: sin fondos no consume insumos parcialmente.
	m.d.pesos = 10
	assert(not m.iniciar_investigacion("riego", 100).ok)
	assert(m.d.inv["arveja"] == 4 and m.d.pesos == 10)

	# Con fondos inicia "riego" (3600 s) y bloquea segunda investigación simultánea ("tablero").
	m.d.pesos = 100
	assert(m.iniciar_investigacion("riego", 100).ok)
	assert(m.d.inv["arveja"] == 0 and m.d.pesos == 70)
	assert(not m.iniciar_investigacion("tablero", 200).ok)
	m.avanzar(3700)
	assert(m.d.investigacion.completadas.get("riego", false))

	# Persistencia en guardado v5.
	assert(GuardadoScript.guardar(m.d, m.agua_max_actual()))
	var carga := GuardadoScript.cargar(m.agua_max_actual())
	assert(carga.ok and carga.datos.investigacion.completadas.get("riego", false))


func _probar_ea021_automatizacion_reglas_y_ciclos() -> void:
	var m = ChacraScript.new()
	m.d.pesos = 20
	m.d.inv["trigo"] = 12
	m.d.investigacion.completadas["tablero"] = true
	m.sincronizar_espejos()

	# Rechazar traslados circulares directos e indirectos sin transformación.
	assert(not m.agregar_regla_automatizacion({"accion": "traslado", "origen": "galpon", "destino": "galpon", "transforma": false, "max_repeticiones": 1, "presupuesto_max": 0}, 0).ok)
	assert(m.agregar_regla_automatizacion({"accion": "traslado", "origen": "galpon", "destino": "silo", "transforma": false, "max_repeticiones": 1, "presupuesto_max": 0}, 0).ok)
	assert(not m.agregar_regla_automatizacion({"accion": "traslado", "origen": "silo", "destino": "galpon", "transforma": false, "max_repeticiones": 1, "presupuesto_max": 0}, 0).ok)

	# Criterio exacto de specifications/automation.md y GDD §20:
	# Con 12 trigos y 4 protegidos, 2 moliendas delegadas dejan 4 harinas y cuestan $R 6.
	assert(m.configurar_reserva_minima("trigo", 4))
	assert(m.agregar_regla_automatizacion({
		"id": "abastecer_molino",
		"accion": "moler_harina_luz",
		"prioridad": 1,
		"max_repeticiones": 2,
		"presupuesto_max": 6,
	}, 0).ok)

	# Equivalencia: 20 minutos paso a paso vs 8 horas offline -> idéntico resultado (4 harinas, 4 trigos, $R 14).
	var m_offline = ChacraScript.new()
	m_offline.d = bytes_to_var(var_to_bytes(m.d))
	m.avanzar(1200)       # 20 minutos
	m_offline.avanzar(28800) # 8 horas offline
	assert(m.d.inv["harina"] == 4 and m.d.inv["trigo"] == 4 and m.d.pesos == 14)
	assert(m_offline.d.inv["harina"] == 4 and m_offline.d.inv["trigo"] == 4 and m_offline.d.pesos == 14)

	# Caso con saldo justo ($R 3): ejecuta solo 1 tanda y registra motivo claro.
	var m_justo = ChacraScript.new()
	m_justo.d.pesos = 3
	m_justo.d.inv["trigo"] = 12
	m_justo.d.investigacion.completadas["tablero"] = true
	m_justo.sincronizar_espejos()
	assert(m_justo.configurar_reserva_minima("trigo", 4))
	assert(m_justo.agregar_regla_automatizacion({
		"id": "molienda_justa",
		"accion": "moler_harina_luz",
		"prioridad": 1,
		"max_repeticiones": 2,
		"presupuesto_max": 6,
	}, 0).ok)
	m_justo.avanzar(1200)
	assert(m_justo.d.inv["harina"] == 2 and m_justo.d.inv["trigo"] == 8 and m_justo.d.pesos == 0)
	assert(m_justo.d.automatizacion.ultimo_motivo.find("3") != -1)
