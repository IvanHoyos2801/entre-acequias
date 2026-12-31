extends SceneTree

## Suite v3.2.0 (Edición Sabores Regionales y Decisiones del Valle):
## Verifica Bodega y Secadero Regional (construcción, Vino Malbec + bono Cuyo, Yerba Mate + bono Litoral,
## venta, reubicación y sprites), 5 Visitas del Vecindario con opciones interactivas en PanelDialogo,
## resumen de colección y Guardado v13.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Sprites nuevos v3.2.0 y total >= 116
	for sp in ["winery_house", "winery_house_2", "icon_wine", "icon_mate"]:
		var ruta := "res://assets/sprites/%s.png" % sp
		assert(ResourceLoader.exists(ruta), "Falta sprite v3.2.0: " + ruta)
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
	assert(pngs >= 116, "Se esperaban >= 116 sprites PNG, hay %d" % pngs)

	# 2. Catálogo de relatos (13) y visitas interactivas (5)
	assert(SistemaRelatos.RELATOS.size() >= 13, "Debe haber al menos 13 relatos")
	assert(SistemaRelatos.VISITAS_VECINDARIO.size() == 5, "Debe haber 5 visitas interactivas")

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])
	m.d["pesos"] = 600
	m.d["agua"] = 10
	m.d["inv"]["arveja"] = 6
	m.d["inv"]["anco"] = 6
	m.d["inv"]["trigo"] = 6
	m.d["inv"]["girasol"] = 4
	escena.actualizar()

	# 3. Construir Bodega Regional ($R 140) en (10, 4)
	var p_pre: int = int(m.d["pesos"])
	escena.iniciar_modo_construccion("bodega", Vector2i(10, 4))
	assert(escena.confirmar_construccion(), "Debe construir Bodega en (10,4)")
	assert(m.tiene_edificio("bodega"))
	assert(escena.mundo._spr("winery_house") != null and escena.mundo._spr("winery_house_2") != null, "Terreno debe cargar sprites winery_house")
	assert(int(m.d["pesos"]) == p_pre - SistemaRelatos.COSTO_BODEGA)
	assert("Bodega" in escena.mundo._texto_tooltip_celda(Vector2i(10, 4)))
	assert(escena.mundo.edificio_en_celda(Vector2i(10, 4)) == "bodega")

	# 4. Elaborar Vino Malbec base (sin Cuyo -> 2 botellas en 1080 s, $R 34 c/u)
	t0 = maxi(t0, int(m.d["ultimo"]))
	var r_m1: Dictionary = m.iniciar_bodega("vino_malbec", t0)
	assert(bool(r_m1["ok"]) and int(r_m1["salida"]) == 2 and not bool(r_m1["bono_regional"]))
	assert(not escena.iniciar_modo_movimiento("bodega"), "No puede moverse Bodega activa")
	m.avanzar(t0 + 1080)
	assert(int(m.d["inv"]["vino_malbec"]) == 2)
	assert(m.precio_venta_producto("vino_malbec") == 34)
	var p_v0: int = int(m.d["pesos"])
	assert(m.vender_producto("vino_malbec", 1, t0 + 1081))
	assert(int(m.d["pesos"]) == p_v0 + 34)

	# 5. Bono regional de Cuyo (+1 Malbec -> 3 botellas) y Litoral (+1 Yerba -> 3 paquetes)
	m.d["regiones"]["puestos"]["cuyo"]["habilitado"] = true
	var r_m2: Dictionary = m.iniciar_bodega("vino_malbec", t0 + 1082)
	assert(bool(r_m2["ok"]) and int(r_m2["salida"]) == 3 and bool(r_m2["bono_regional"]), "Cuyo debe dar +1 Malbec")
	m.avanzar(t0 + 1082 + 1080)
	assert(int(m.d["inv"]["vino_malbec"]) == 4)

	m.d["regiones"]["puestos"]["litoral"]["habilitado"] = true
	var r_y: Dictionary = m.iniciar_bodega("yerba_mate", t0 + 2200)
	assert(bool(r_y["ok"]) and int(r_y["salida"]) == 3 and bool(r_y["bono_regional"]), "Litoral debe dar +1 Yerba Mate")
	m.avanzar(t0 + 2200 + 900)
	assert(int(m.d["inv"]["yerba_mate"]) == 3)
	assert(m.precio_venta_producto("yerba_mate") == 28)
	assert(int(m.d["relatos"]["regionales_elaborados"]) == 8)

	# Reubicar Bodega libre sin costo
	assert(escena.iniciar_modo_movimiento("bodega"))
	escena.mover_preview_construccion(Vector2i(2, 8))
	assert(escena.confirmar_construccion())
	assert(escena.mundo.edificio_en_celda(Vector2i(2, 8)) == "bodega")

	# 6. Visitas interactivas del vecindario con botones de elección en PanelDialogo
	assert(SistemaRelatos.contar_visitas_pendientes(m.d) == 5)
	escena.movimiento_reducido_actual = true
	assert(escena.mostrar_siguiente_visita_vecindario(), "Debe abrir visita #1 (Luz)")
	assert(escena.panel_dialogo.visible and not escena.panel_dialogo.fila_opciones.visible)
	escena.panel_dialogo.avanzar_o_cerrar() # pasa a página 2 (con opciones)
	assert(escena.panel_dialogo.fila_opciones.visible, "Última página de visita debe mostrar opciones")
	assert(not escena.panel_dialogo.btn_siguiente.visible)

	var sem_antes: int = int(m.d["inv"]["sem_trigo"])
	escena.panel_dialogo._elegir_opcion(0) # +2 semillas de trigo
	assert(not escena.panel_dialogo.visible)
	assert(int(m.d["inv"]["sem_trigo"]) == sem_antes + 2, "Opción 0 de Luz debe acreditar +2 sem_trigo")
	assert(SistemaRelatos.contar_visitas_pendientes(m.d) == 4)

	# Rechazar doble resolución
	var dup: Dictionary = m.resolver_visita_vecindario("visita_mateada_luz", "agua", t0 + 3200)
	assert(not bool(dup["ok"]), "No debe resolver dos veces la misma visita")

	# Resolver visita regional (Brindis Federal -> +1 yerba_mate)
	var r_br: Dictionary = m.resolver_visita_vecindario("visita_brindis_regional", "yerba", t0 + 3201)
	assert(bool(r_br["ok"]) and int(m.d["inv"]["yerba_mate"]) == 4)
	assert("2/5" in SistemaRelatos.resumen_coleccion(m.d))

	# 7. Persistencia v13
	assert(Guardado.VERSION_ACTUAL >= 13, "Guardado debe ser >= versión 13")
	var ruta_tmp := "user://test_v32_bodega.json"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_tmp))
	var carga: Dictionary = Guardado.cargar(m.agua_max_actual(), ruta_tmp, "user://no_existe_v1.json")
	assert(bool(carga["ok"]) and bool(carga["existe"]))
	var dc: Dictionary = carga["datos"]
	assert(str(dc["relatos"]["visitas_resueltas"].get("visita_mateada_luz", "")) == "semillas")
	assert(str(dc["relatos"]["visitas_resueltas"].get("visita_brindis_regional", "")) == "yerba")
	assert(int(dc["inv"]["vino_malbec"]) == 4)
	assert(int(dc["inv"]["yerba_mate"]) == 4)
	assert(int(dc["relatos"]["regionales_elaborados"]) == 8)

	escena.free()
	print("BODEGA_VISITAS_V32 OK")
	quit(0)
