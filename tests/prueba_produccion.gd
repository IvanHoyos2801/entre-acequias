extends SceneTree

## Prueba automatizada integral del bloque de Producción y Pueblo (EA-006 a EA-011):
## - EA-006: Dos parcelas, reloj único, excepción de primer trigo única y equivalencia temporal.
## - EA-007: Riego compartido (12 -> 8 -> 10 a 600 s), recarga parcial y prioridad reproducible.
## - EA-008: Capacidad exacta (40 -> 38, rechazo 41 sin cobro), reservas y venta parcial.
## - EA-009: Cuatro cultivos, rotación (4 -> 4 -> 5), anco extendido 24 h y trigo de recuperación.
## - EA-010: Molino compartido para harina y aceite sin doble ocupación.
## - EA-011: Almacén y club (pago único de $R 24 y recorrido guiado de $R 41 y 7 de agua).

const ChacraScript = preload("res://chacra.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	_probar_ea006_dos_parcelas_y_reloj()
	_probar_ea007_riego_y_prioridad()
	_probar_ea008_inventario_y_venta_parcial()
	_probar_ea009_cuatro_cultivos_rotacion_y_recuperacion()
	_probar_ea010_molino_compartido()
	_probar_ea011_recorrido_guiado_y_pago_unico()
	print("PRODUCCION OK")
	quit()


func _probar_ea006_dos_parcelas_y_reloj() -> void:
	var m = ChacraScript.new()
	# Primer trigo en parcela 0: 30 s. Segundo trigo (primero en parcela 1): 300 s (excepción única!).
	assert(m.sembrar_parcela(0, "trigo", 1000))
	assert(m.d.parcelas[0].fin == 1030)
	assert(m.sembrar_parcela(1, "trigo", 1000))
	assert(m.d.parcelas[1].fin == 1300)
	assert(not m.d.tutorial)

	# Equivalencia temporal: 60 avances de 1 minuto == 1 avance de 1 hora.
	var copia = ChacraScript.new()
	copia.d = bytes_to_var(var_to_bytes(m.d))
	for k in range(1, 61):
		m.avanzar(1000 + k * 60)
	copia.avanzar(1000 + 3600)
	assert(m.d == copia.d)
	assert(m.d.inv.trigo == 8 and m.d.agua == 12)


func _probar_ea007_riego_y_prioridad() -> void:
	# Criterio de aceptación de specifications/irrigation.md:
	# Desde 12, sembrar dos trigos simultáneos deja 8. A los 600 s quedan 10.
	var m = ChacraScript.new()
	assert(m.d.agua == 12)
	assert(m.sembrar_parcela(0, "trigo", 100))
	assert(m.sembrar_parcela(1, "trigo", 100))
	assert(m.d.agua == 8)
	m.avanzar(700) # +600 s => +2 agua
	assert(m.d.agua == 10 and m.d.recarga == 1000)

	# Conservar fracción parcial mientras no se llene, y descartar sobrante al llegar a 12.
	m.avanzar(850) # +150 s parciales
	assert(m.d.agua == 10 and m.d.recarga == 1000)
	m.avanzar(1000)
	assert(m.d.agua == 11 and m.d.recarga == 1300)
	m.avanzar(1600)
	assert(m.d.agua == 12 and m.d.recarga == 0)

	# Prioridad por confirmación más antigua:
	# Con 1 de agua, P0 pide arveja (3 agua, primero) y P1 pide trigo (2 agua, después).
	# Al llegar a 2 agua (+300 s), P1 NO le roba el agua a P0.
	var p = ChacraScript.new()
	p.d.pesos = 50
	p.d.agua = 1
	p.d.recarga = 1300
	p.d.ultimo = 1000
	assert(p.comprar_semilla("arveja", 1, 1000))
	assert(p.sembrar_parcela(0, "arveja", 1000, true)) # Espera 3 agua (prioridad 1)
	assert(p.sembrar_parcela(1, "trigo", 1005, true))  # Espera 2 agua (prioridad 2)
	assert(p.d.parcelas[0].estado == "esperando_agua")
	assert(p.d.parcelas[1].estado == "esperando_agua")
	# Semilla de arveja y de trigo están reservadas (cantidad_libre == 0 para arveja).
	assert(p.cantidad_reservada("sem_arveja") == 1 and p.cantidad_libre("sem_arveja") == 0)

	p.avanzar(1300) # Agua sube a 2: P1 necesita 2 pero P0 tiene prioridad!
	assert(p.d.agua == 2)
	assert(p.d.parcelas[0].estado == "esperando_agua")
	assert(p.d.parcelas[1].estado == "esperando_agua")

	p.avanzar(1600) # Agua sube a 3: arranca P0 exactamente en t=1600 (agua -> 0), P1 sigue esperando.
	assert(p.d.parcelas[0].estado == "activa" and p.d.parcelas[0].inicio == 1600 and p.d.parcelas[0].fin == 2500)
	assert(p.d.parcelas[1].estado == "esperando_agua")
	assert(p.d.agua == 0)

	# Cancelar P1 en espera libera su semilla reservada sin tocar agua ni dinero.
	var pesos_antes: int = p.d.pesos
	var agua_antes: int = p.d.agua
	assert(p.cancelar_espera_parcela(1, 1650))
	assert(p.d.parcelas[1].estado == "libre")
	assert(p.d.pesos == pesos_antes and p.d.agua == agua_antes)
	assert(p.cantidad_reservada("sem_trigo") == 0 and p.cantidad_libre("sem_trigo") == 4)


func _probar_ea008_inventario_y_venta_parcial() -> void:
	# Criterio de aceptación de specifications/inventory.md:
	# Con 40 ocupados, moler 4 trigos por 2 harinas reduce a 38; 2 trigos por 3 huevos no caben.
	var m = ChacraScript.new()
	m.d.inv["sem_trigo"] = 0
	m.d.inv["trigo"] = 40
	m.sincronizar_espejos()
	assert(m.espacio() == 40)
	assert(not m.puede_iniciar_receta_generica("huevo")) # 40 - 2 + 3 = 41 > 40
	assert(m.moler_receta("harina", 100))                # 40 - 4 + 2 = 38 <= 40
	assert(m.espacio() == 38 and m.d.inv["trigo"] == 36)

	# Venta parcial y protección de semillas no vendibles.
	var pesos_ini: int = m.d.pesos
	assert(not m.vender_producto("sem_trigo", 1, 100)) # price == null
	assert(not m.vender_producto("trigo", 0, 100))
	assert(not m.vender_producto("trigo", 37, 100))    # excede stock libre (36)
	assert(m.vender_producto("trigo", 5, 100))         # 5 * $R 2 = +$R 10
	assert(m.d.inv["trigo"] == 31 and m.d.pesos == pesos_ini + 10)


func _probar_ea009_cuatro_cultivos_rotacion_y_recuperacion() -> void:
	# 1. Criterio de aceptación de specifications/farming.md:
	# Trigo, arveja y trigo en la misma parcela entregan 4, 4 y 5.
	var m = ChacraScript.new()
	assert(m.sembrar_parcela(0, "trigo", 100))
	m.avanzar(130)
	assert(m.d.inv["trigo"] == 4)
	assert(m.d.parcelas[0]["familia_previa"] == "cereal")

	assert(m.sembrar_parcela(0, "arveja", 130)) # Compra semilla $R 3 en la misma operación; bono rotación +1!
	assert(m.d.parcelas[0]["salida"] == 4)
	m.avanzar(1030) # +900 s
	assert(m.d.inv["arveja"] == 4)
	assert(m.d.parcelas[0]["familia_previa"] == "legumbre")

	assert(m.sembrar_parcela(0, "trigo", 1030)) # Bono rotación legumbre -> cereal: 4 + 1 = 5!
	assert(m.d.parcelas[0]["salida"] == 5)
	m.avanzar(1330) # +300 s
	assert(m.d.inv["trigo"] == 9) # 4 anteriores + 5 nuevos

	# 2. Dos zapallos anco normales (8 h cada uno) -> al volver a las 10 h: 20 ancos, 12 agua, 2 parcelas libres.
	var m_anco = ChacraScript.new()
	m_anco.d.pesos = 100
	m_anco.d.inv["sem_trigo"] = 0
	m_anco.sincronizar_espejos()
	assert(m_anco.sembrar_parcela(0, "anco", 0))
	assert(m_anco.sembrar_parcela(1, "anco", 0))
	assert(m_anco.d.agua == 0) # 12 - 6 - 6
	m_anco.avanzar(36000) # 10 horas
	assert(m_anco.d.inv["anco"] == 20 and m_anco.d.agua == 12)
	assert(m_anco.d.parcelas[0].estado == "libre" and m_anco.d.parcelas[1].estado == "libre")

	# 3. Dos ancos de ciclo extendido (2 semillas cada uno, 24 h) -> a 23h59m siguen activos; a 24h entregan 32.
	var m_largo = ChacraScript.new()
	m_largo.d.pesos = 100
	m_largo.d.inv["sem_trigo"] = 0
	m_largo.sincronizar_espejos()
	assert(m_largo.sembrar_parcela(0, "anco_largo", 0))
	assert(m_largo.sembrar_parcela(1, "anco_largo", 0))
	assert(m_largo.d.pesos == 60) # 100 - 20 - 20 (2 semillas de $R 10 por parcela)
	m_largo.avanzar(86340) # 23h 59m
	assert(m_largo.d.parcelas[0].estado == "activa" and m_largo.d.parcelas[1].estado == "activa")
	assert(m_largo.d.parcelas[0].fin - m_largo.d.ultimo == 60)
	m_largo.avanzar(86400) # 24h
	assert(m_largo.d.inv["anco"] == 32)
	# Segunda actualización idempotente mantiene exactamente 32.
	m_largo.avanzar(86400)
	assert(m_largo.d.inv["anco"] == 32)

	# 4. Girasol (2 h, 5 agua -> 8 girasoles).
	var m_gir = ChacraScript.new()
	m_gir.d.pesos = 50
	assert(m_gir.sembrar_parcela(0, "girasol", 0))
	m_gir.avanzar(7200)
	assert(m_gir.d.inv["girasol"] == 8)

	# 5. Trigo de recuperación gratis: sin dinero, sin semillas y sin producción vendible.
	var m_rec = ChacraScript.new()
	m_rec.d.pesos = 0
	m_rec.d.tutorial = false
	m_rec.d.inv["sem_trigo"] = 0
	m_rec.sincronizar_espejos()
	assert(m_rec.sembrar_parcela(0, "trigo", 500))
	assert(m_rec.d.pesos == 0 and m_rec.d.agua == 10 and m_rec.d.parcelas[0].fin == 800)
	assert(m_rec.d.inv["sem_trigo"] == 0) # Nunca crea semilla revendible.


func _probar_ea010_molino_compartido() -> void:
	# Criterio de aceptación de specifications/crafting.md:
	# 4 trigos en t=100 entregan 2 harinas en t=700, nunca antes; bloquea aceite en simultáneo.
	var m = ChacraScript.new()
	m.d.inv["trigo"] = 4
	m.d.inv["girasol"] = 4
	m.sincronizar_espejos()

	assert(m.moler_receta("harina", 100))
	assert(not m.moler_receta("aceite", 100)) # Molino ocupado: bloquea doble ocupación!
	m.avanzar(699)
	assert(m.d.inv["harina"] == 0 and m.d.molino_orden.fin == 700)
	assert(not m.moler_receta("aceite", 699))

	m.avanzar(700)
	assert(m.d.inv["harina"] == 2 and m.d.molino_orden.fin == 0)

	# Ahora el molino está libre para elaborar aceite (4 girasoles -> 1 aceite en 1200 s).
	assert(m.moler_receta("aceite", 700))
	m.avanzar(1899)
	assert(m.d.inv["aceite"] == 0)
	m.avanzar(1900)
	assert(m.d.inv["aceite"] == 1 and m.d.molino_orden.fin == 0)


func _probar_ea011_recorrido_guiado_y_pago_unico() -> void:
	# Recorrido guiado exacto de GDD §4 y DECISIONS.md:
	# Al minuto 10 y 30 s: $R 41, 2 semillas de trigo, 4 trigos, arveja activa y 7 de agua.
	var m = ChacraScript.new()
	assert(m.sembrar_parcela(0, "trigo", 0))     # Tutorial 30 s, agua -> 10
	assert(m.sembrar_parcela(1, "trigo", 0))     # Normal 300 s, agua -> 8
	assert(m.d.agua == 8)

	# Minuto 0:30 -> P0 entrega 4 trigos; moler harina (fin 630); comprar arveja ($R 3) y sembrar en P0 (agua -> 5).
	assert(m.moler_receta("harina", 30))
	assert(m.comprar_semilla("arveja", 1, 30))
	assert(m.sembrar_parcela(0, "arveja", 30))
	assert(m.d.parcelas[0].salida == 4)          # Bono rotación cereal -> legumbre
	assert(m.d.pesos == 17 and m.d.agua == 5)

	# Minuto 10:30 (t=630): entregar 2 harinas al club por $R 24.
	assert(m.entregar_pedido("club_pan", 630))
	assert(m.d.pesos == 41)
	assert(m.d.inv["sem_trigo"] == 2)
	assert(m.d.inv["trigo"] == 4)
	assert(m.d.parcelas[0].estado == "activa" and m.d.parcelas[0].cultivo == "arveja")
	assert(m.d.agua == 7) # 12 - 2 - 2 - 3 + 2 (recargas en t=300 y t=600)

	# Protección estricta de pago único: intentar cobrar de nuevo con 2 harinas nuevas falla.
	m.d.inv["harina"] = 2
	m.sincronizar_espejos()
	assert(not m.entregar_pedido("club_pan", 630))
	assert(m.d.pesos == 41 and m.d.inv["harina"] == 2)
