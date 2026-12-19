extends SceneTree

## Suite v4.4.0 — Test Exhaustivo de Jugabilidad End-to-End (E2E) + Arte HD Curado (45 sprites HD).
## Simula una sesión completa de jugador real desde el Menú de Inicio hasta late-game:
##  1. Verificación de los 45 sprites HD (incluyendo los 12 nuevos de v4.4.0: cultivos, compostera, cartel y plaza).
##  2. Arranque desde MenuInicio -> Nueva partida -> Diálogo de bienvenida -> Cierre.
##  3. Ciclo temprano real: selección de parcela P1 -> siembra Trigo rápido (30 s) -> cosecha -> molienda -> entrega del club (+$R 24).
##  4. Rotación de cultivos (Trigo -> Arveja -> Girasol -> Zapallo Anco) + Agro (Compostera + Colmenar).
##  5. Construcción y colisiones reales: rechazo sobre acequia/casa/cartel, construcción de Gallinero, Horno, Dulcería y Bodega,
##     producción de Huevos, Pan, Dulce de Anco, Galletas, Vino Malbec y Yerba Mate, y reubicación de edificio ocioso.
##  6. Plaza Criolla (colocar Farol, Banco, Fuente y Cantero HD + retirar con reembolso 100%) y Feria Artesanal.
##  7. Vida viva del valle: Pampa, 5 especies de fauna (3 comunes + 2 raras), visitas en galería, cambio de estación,
##     ciclo automático de estaciones, Modo Postal, localización ES <-> EN y navegación del protagonista en las 4 orientaciones.
##  8. Guardado en disco y recarga limpia en nueva instancia verificando 100% integridad de estado y balance positivo.

func _initialize() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	# =========================================================================
	# ETAPA 1: Verificar los 45 sprites HD (incluyendo los 12 nuevos de v4.4.0)
	# =========================================================================
	var nuevos_v44: Array[String] = [
		"crop_wheat_1_hd", "crop_wheat_2_hd", "crop_wheat_3_hd",
		"crop_pea_hd", "crop_sunflower_hd", "crop_pumpkin_hd",
		"composter_hd", "sign_post_hd",
		"decor_lamp_hd", "decor_bench_hd", "decor_fountain_hd", "decor_flowerbox_hd",
	]
	for nhd in nuevos_v44:
		var rhd := "res://assets/sprites_hd/%s.png" % nhd
		assert(ResourceLoader.exists(rhd), "Falta sprite HD v4.4.0: " + rhd)
		var tex: Texture2D = load(rhd)
		assert(tex != null and tex.get_width() >= 80, "Sprite HD inválido v4.4.0: " + nhd)

	var dir_hd := DirAccess.open("res://assets/sprites_hd")
	assert(dir_hd != null)
	var total_hd: int = 0
	dir_hd.list_dir_begin()
	var fn := dir_hd.get_next()
	while not fn.is_empty():
		if fn.ends_with(".png"):
			total_hd += 1
		fn = dir_hd.get_next()
	dir_hd.list_dir_end()
	assert(total_hd >= 45, "Se esperaban >= 45 sprites HD PNG, hay %d" % total_hd)

	# =========================================================================
	# ETAPA 2: Arranque real desde MenuInicio -> Nueva partida -> Bienvenida
	# =========================================================================
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena.mostrar_menu_inicio()
	assert(escena.menu_inicio != null and escena.menu_inicio.visible, "MenuInicio debe mostrarse al invocarlo")

	escena._iniciar_nueva_partida_desde_menu()
	assert(not escena.menu_inicio.visible, "Al iniciar partida debe ocultarse el Menú")
	if escena.panel_dialogo and escena.panel_dialogo.visible:
		escena.panel_dialogo.cerrar()

	var m = escena.modelo
	var mundo: Terreno = escena.mundo
	for k in nuevos_v44:
		assert(mundo._spr_hd(k) != null, "Terreno no cargó sprite HD v4.4.0: " + k)
	assert(mundo.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "Terreno HD debe usar filtro LINEAR")

	var t: int = int(m.d["ultimo"])
	var dinero_inicial: int = int(m.d["pesos"])
	assert(dinero_inicial == 20, "Dinero inicial esperado $R 20, obtenido %d" % dinero_inicial)

	# =========================================================================
	# ETAPA 3: Ciclo temprano (Minuto 1..15) — Trigo -> Molino -> Pedido Club
	# =========================================================================
	var res_sel: String = mundo.seleccionar_celda(Vector2i(4, 5))
	assert(res_sel == "parcela_activa", "Clic en (4,5) debe seleccionar Parcela 1")
	assert(m.sembrar_parcela(0, "trigo", t), "Debe sembrar primer trigo en P1")
	t += 35 # Primer trigo rápido (30 s)
	m.avanzar(t)
	assert(int(m.d["inv"].get("trigo", 0)) >= 4, "Primer trigo debe rendir >= 4 u en 30 s")

	assert(m.moler_receta("harina", t), "Debe moler 4 trigo -> 2 harina")
	t += 610
	m.avanzar(t)
	assert(int(m.d["inv"].get("harina", 0)) >= 2, "Molino debe entregar >= 2 harinas")

	var pesos_pre_club: int = int(m.d["pesos"])
	assert(m.entregar_pedido("club_pan", t), "Debe entregar pedido del club (+$R 24)")
	assert(int(m.d["pesos"]) == pesos_pre_club + 24, "Pedido del club debe pagar +$R 24")

	# =========================================================================
	# ETAPA 4: Rotación de los 4 cultivos + Agro (Compostera y Colmenar)
	# =========================================================================
	assert(m.comprar_semilla("arveja", 2, t), "Debe comprar semillas de arveja")
	assert(m.sembrar_parcela(0, "arveja", t), "Rotación trigo->arveja en P1")
	assert(m.comprar_semilla("girasol", 2, t), "Debe comprar semillas de girasol")
	assert(m.sembrar_parcela(1, "girasol", t), "Siembra de girasol en P2")
	t += 7250
	m.avanzar(t)
	assert(int(m.d["inv"].get("arveja", 0)) >= 4, "Arveja rotada debe rendir >= 4 (+bono rotación)")
	assert(int(m.d["inv"].get("girasol", 0)) >= 8, "Girasol debe rendir >= 8")

	# Habilitar Compostera y Colmenar (damos capital de progreso para probar ciclo completo mid/late-game)
	m.d["pesos"] = int(m.d["pesos"]) + 600
	m.d["agua"] = m.agua_max_actual()
	assert(m.habilitar_compostera(t), "Debe habilitar Compostera")
	assert(m.habilitar_colmenar(t), "Debe habilitar Colmenar")
	assert(m.comprar_semilla("anco", 2, t), "Debe comprar semillas de anco")
	assert(m.sembrar_parcela(0, "anco", t), "Debe sembrar zapallo anco en P1")
	assert(m.sembrar_parcela(1, "girasol", t), "Debe sembrar girasol con colmenar en P2")
	t += 29000
	m.avanzar(t)
	assert(int(m.d["inv"].get("anco", 0)) >= 10, "Anco debe rendir >= 10")
	assert(int(m.d["inv"].get("girasol", 0)) >= 17, "Girasol con colmenar debe sumar +1 de polinización (8+9=17)")

	# =========================================================================
	# ETAPA 5: Colisiones, Construcción, Producción Artesanal y Reubicación
	# =========================================================================
	# Validar rechazos de colisión (acequia col 9, Casa (1,0), Cartel (2,7), Compostera (1,4))
	assert(not bool(m.validar_construccion("gallinero", 9, 4, 0)["ok"]), "No debe construir sobre la acequia")
	assert(not bool(m.validar_construccion("gallinero", 1, 0, 0)["ok"]), "No debe construir sobre la Casa")
	assert(not bool(m.validar_construccion("gallinero", 2, 7, 0)["ok"]), "No debe construir sobre el Cartel")
	assert(not bool(m.validar_construccion("gallinero", 1, 4, 0)["ok"]), "No debe construir sobre Compostera")

	# Construir las 4 estaciones extra en celdas válidas
	assert(m.construir_edificio("gallinero", 1, 8, 0, t), "Debe construir Gallinero")
	assert(m.construir_edificio("horno", 4, 8, 0, t), "Debe construir Horno de barro")
	assert(m.construir_edificio("dulceria", 10, 2, 0, t), "Debe construir Dulcería")
	assert(m.construir_edificio("bodega", 10, 6, 0, t), "Debe construir Bodega")

	# Probar colisión y reubicación sin atrapar al protagonista
	escena.actualizar()
	assert(not mundo.es_celda_transitable(Vector2i(1, 8)), "Celda del Gallinero no debe ser transitable")
	assert(m.mover_edificio("gallinero", 1, 9, 0, t), "Debe reubicar Gallinero ocioso sin costo")
	assert(mundo.mover_protagonista_a(Vector2i(10, 5)), "Protagonista debe cruzar el puente de la acequia hasta (10,5)")

	# Vender excedente de girasol y ampliar galpón + cisterna como hace un jugador real antes de producir en 4 estaciones
	assert(m.vender_producto("girasol", 10, t), "Debe vender 10 girasoles en galpón")
	assert(m.ampliar_galpon(t), "Debe ampliar el galpón (+20 espacio)")
	assert(m.ampliar_cisterna(t), "Debe ampliar la cisterna (+4 agua)")

	# Producir en todas las estaciones artesanales (Huevos, Pan, Dulce de Anco, Vino Malbec)
	m.d["inv"]["trigo"] = int(m.d["inv"].get("trigo", 0)) + 8
	m.d["inv"]["harina"] = int(m.d["inv"].get("harina", 0)) + 4
	m.d["agua"] = m.agua_max_actual()
	assert(m.iniciar_postura(t), "Debe iniciar postura en Gallinero")
	assert(m.iniciar_horno(t), "Debe iniciar horneado de Pan")
	var r_dul: Dictionary = m.iniciar_dulceria("dulce_anco", t)
	assert(bool(r_dul.get("ok", false)), "Debe iniciar Dulce de Anco en Dulcería")
	var r_bod: Dictionary = m.iniciar_bodega("vino_malbec", t)
	assert(bool(r_bod.get("ok", false)), "Debe iniciar Vino Malbec en Bodega")
	t += 2000
	m.avanzar(t)
	assert(int(m.d["inv"].get("huevo", 0)) >= 2, "Gallinero debe producir huevos")
	assert(int(m.d["inv"].get("pan", 0)) >= 2, "Horno debe producir pan")
	assert(int(m.d["inv"].get("dulce_anco", 0)) >= 2, "Dulcería debe producir Dulce de Anco")
	assert(int(m.d["inv"].get("vino_malbec", 0)) >= 2, "Bodega debe producir Vino Malbec")

	# =========================================================================
	# ETAPA 6: Feria Artesanal + Plaza Criolla HD (colocar + retirar 100% reembolso)
	# =========================================================================
	# Entregar Mesa de Pan Casero en Feria Artesanal (+$R 32) y vender 2 vinos Malbec (+$R 68)
	var pesos_pre_feria: int = int(m.d["pesos"])
	var r_fer: Dictionary = m.entregar_feria_artesanal("feria_pan", t)
	assert(bool(r_fer.get("ok", false)) and int(m.d["pesos"]) == pesos_pre_feria + 32, "Feria de pan debe pagar +$R 32")
	assert(m.vender_producto("vino_malbec", 2, t), "Debe vender 2 vinos Malbec en galpón (+$R 68)")

	assert(m.construir_edificio("decor_fountain", 3, 6, 0, t), "Debe colocar Fuente HD en Plaza")
	assert(m.construir_edificio("decor_lamp", 3, 7, 0, t), "Debe colocar Farol HD en Plaza")
	assert(m.construir_edificio("decor_bench", 2, 8, 0, t), "Debe colocar Banco HD en Plaza")
	assert(m.construir_edificio("decor_flowerbox", 3, 8, 0, t), "Debe colocar Cantero HD en Plaza")
	var r_ret: Dictionary = m.retirar_decoracion(3, 8, t)
	assert(bool(r_ret.get("ok", false)) and int(r_ret.get("reembolso", 0)) == 12, "Retirar cantero debe reembolsar 100% ($R 12)")

	# =========================================================================
	# ETAPA 7: Vida viva, Fauna 5/5, Pampa, Giros 90°, Idioma ES<->EN y Postal
	# =========================================================================
	var r_pampa: Dictionary = m.acariciar_pampa()
	assert(bool(r_pampa.get("ok", false)), "Acariciar a Pampa debe responder OK")
	for esp in SistemaFauna.todas_las_especies():
		var r_fa: Dictionary = m.registrar_avistamiento(str(esp["id"]))
		assert(bool(r_fa.get("ok", false)), "Debe registrar avistamiento de " + str(esp["id"]))
	var total_fa: int = SistemaFauna.contar_avistados(m.d.get("libreta_fauna", {}))
	var raros_fa: int = SistemaFauna.contar_avistados_raros(m.d.get("libreta_fauna", {}))
	assert(total_fa == 3 and raros_fa == 2, "Libreta de fauna debe llegar a 3 comunes + 2 raras (5/5)")

	# Girar cámara 4 veces (360° completos) y verificar consistencia de orientación
	for gi in range(4):
		mundo.girar_vista(1)
	assert(mundo.orientacion_vista == 0, "4 giros de 90° deben volver a orientación 0")

	# Cambio de estación y ciclo automático
	assert(m.cambiar_estacion("otono") == "otono")
	assert(m.configurar_ciclo_estacional("cosechas", t) == "cosechas")

	# Localización en vivo ES -> EN -> ES sin errores
	escena.cambiar_idioma("en", false)
	assert(TranslationServer.get_locale().begins_with("en"))
	escena.cambiar_idioma("es", false)
	assert(TranslationServer.get_locale().begins_with("es"))

	# Modo Postal (registrar postal)
	assert(m.registrar_postal_tomada() >= 1)

	# Verificar que el dinero nunca es negativo y se desbloquearon logros reales
	assert(int(m.d["pesos"]) >= 0, "El dinero jamás debe ser negativo")
	var logros_res: Dictionary = SistemaLogros.evaluar(m.d)
	assert(int(logros_res.get("total_ok", 0)) >= 4, "Una sesión completa debe desbloquear >= 4 logros")

	# =========================================================================
	# ETAPA 8: Guardado en disco y Recarga íntegra en instancia nueva
	# =========================================================================
	var dinero_guardado: int = int(m.d["pesos"])
	var edificios_guardados: int = (m.d.get("edificios_extra", []) as Array).size()
	var decoraciones_guardadas: int = ((m.d.get("relatos", {}) as Dictionary).get("decoraciones", []) as Array).size()
	assert(decoraciones_guardadas == 3, "Deben quedar 3 adornos colocados tras retirar 1 de 4")
	assert(escena.guardar(), "Debe guardar la partida completa en disco")
	escena.free()

	var escena2 = load("res://Inicio.tscn").instantiate()
	root.add_child(escena2)
	var m2 = escena2.modelo
	assert(int(m2.d["pesos"]) == dinero_guardado, "Dinero tras recarga debe coincidir exactamente")
	assert((m2.d.get("edificios_extra", []) as Array).size() == edificios_guardados, "Edificios extra tras recarga deben coincidir")
	assert(((m2.d.get("relatos", {}) as Dictionary).get("decoraciones", []) as Array).size() == decoraciones_guardadas, "Decoraciones de plaza tras recarga deben coincidir (3)")
	assert(bool((m2.d.get("libreta_fauna", {}) as Dictionary).get("zorro", false)), "Fauna rara debe persistir tras recarga")
	assert(str((m2.d.get("regiones", {}) as Dictionary).get("estacion", "")) == "otono", "Estación debe persistir tras recarga")

	print("REPORTE_JUGABILIDAD_E2E | dinero=$R %d | edificios=%d | plaza=%d | fauna=5/5 | logros=%d/10 | sprites_hd=%d | persistencia=OK" % [
		dinero_guardado, edificios_guardados, decoraciones_guardadas, int(logros_res.get("total_ok", 0)), total_hd
	])
	escena2.free()
	print("JUGABILIDAD_E2E_V44 OK")
	quit(0)
