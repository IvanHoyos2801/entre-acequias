extends SceneTree

## Suite v3.1.0 (Edición Relatos del Valle):
## Verifica diálogos ilustrados con retratos pixel art (PanelDialogo + SistemaRelatos),
## Dulcería Artesanal del Valle (construcción, 2 recetas, venta, movimiento, tooltip y sprites),
## 12 Misiones de Estación (evaluación, cobro único y recompensa +$R) y persistencia v12.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Sprites nuevos v3.1.0 y total >= 112
	for sp in ["jam_house", "jam_house_2", "icon_jam", "icon_scroll"]:
		var ruta := "res://assets/sprites/%s.png" % sp
		assert(ResourceLoader.exists(ruta), "Falta sprite v3.1.0: " + ruta)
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
	assert(pngs >= 112, "Se esperaban >= 112 sprites PNG, hay %d" % pngs)

	# 2. Catálogo de relatos (12 relatos) y misiones (12 = 3 por estación)
	assert(SistemaRelatos.RELATOS.size() >= 12, "Debe haber al menos 12 relatos ilustrados")
	assert(SistemaRelatos.MISIONES_ESTACION.size() == 12, "Debe haber 12 misiones de estación")
	for est in ["primavera", "verano", "otono", "invierno"]:
		var ms := SistemaRelatos.evaluar_misiones(SistemaRelatos.estado_inicial(), est)
		assert(ms.size() == 3, "Cada estación debe tener 3 misiones (%s)" % est)

	# 3. Escena completa + Dulcería Artesanal
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])
	m.d["pesos"] = 500
	m.d["inv"]["anco"] = 4
	m.d["inv"]["harina"] = 2
	m.d["inv"]["aceite"] = 2
	m.d["agua"] = 6
	escena.actualizar()

	# Construir Dulcería ($R 110) en (2, 8)
	var pesos_pre: int = int(m.d["pesos"])
	escena.iniciar_modo_construccion("dulceria", Vector2i(2, 8))
	assert(escena.confirmar_construccion(), "Debe construir Dulcería en (2,8)")
	assert(m.tiene_edificio("dulceria"), "Dulcería debe figurar construida")
	assert(int(m.d["pesos"]) == pesos_pre - SistemaRelatos.COSTO_DULCERIA, "Debe descontar $R 110")

	# Tooltip y selección de Dulcería
	var tip_d: String = escena.mundo._texto_tooltip_celda(Vector2i(2, 8))
	assert("Dulcería" in tip_d, "Tooltip debe nombrar la Dulcería: " + tip_d)
	assert(escena.mundo.edificio_en_celda(Vector2i(2, 8)) == "dulceria")

	# Elaborar Dulce de Zapallo Anco (2 anco + 1 agua -> 2 dulce_anco en 900 s)
	t0 = int(m.d["ultimo"])
	var r_dul: Dictionary = m.iniciar_dulceria("dulce_anco", t0)
	assert(bool(r_dul["ok"]), "Debe iniciar Dulce de Anco: " + str(r_dul))
	assert(int(m.d["inv"]["anco"]) == 2)
	assert(not escena.iniciar_modo_movimiento("dulceria"), "No debe poder mover Dulcería mientras elabora")

	# Completar tanda al avanzar 900 s
	m.avanzar(t0 + 900)
	assert(not bool(m.d["relatos"]["dulceria_orden"]["activo"]))
	assert(int(m.d["inv"]["dulce_anco"]) == 2, "Debe acreditar 2 frascos de dulce_anco")
	assert(m.precio_venta_producto("dulce_anco") == 22)

	# Vender 1 frasco de dulce_anco (+$R 22)
	var p_antes_v: int = int(m.d["pesos"])
	assert(m.vender_producto("dulce_anco", 1, t0 + 901))
	assert(int(m.d["pesos"]) == p_antes_v + 22)
	assert(int(m.d["inv"]["dulce_anco"]) == 1)

	# Elaborar Galletas del Valle (1 harina + 1 aceite -> 3 galleta_valle en 720 s, $R 16 c/u)
	var r_gal: Dictionary = m.iniciar_dulceria("galleta_valle", t0 + 902)
	assert(bool(r_gal["ok"]), "Debe iniciar Galletas del Valle: " + str(r_gal))
	m.avanzar(t0 + 902 + 720)
	assert(int(m.d["inv"]["galleta_valle"]) == 3)
	assert(m.precio_venta_producto("galleta_valle") == 16)

	# Mover Dulcería libre sin costo
	assert(escena.iniciar_modo_movimiento("dulceria"), "Debe permitir mover Dulcería libre")
	escena.mover_preview_construccion(Vector2i(10, 7))
	assert(escena.confirmar_construccion(), "Debe confirmar reubicación de Dulcería")
	assert(escena.mundo.edificio_en_celda(Vector2i(10, 7)) == "dulceria")

	# 4. PanelDialogo ilustrado + charlas contextuales + persistencia v12
	assert(escena.panel_dialogo != null, "Debe existir PanelDialogo")
	assert(escena.mostrar_relato("dulceria_estreno", true), "Debe abrir relato ilustrado")
	assert(escena.panel_dialogo.visible)
	assert(escena.panel_dialogo.retrato_rect.texture != null, "Debe cargar textura de retrato")
	# Primer avance completa máquina de escribir de pág. 1; segundo pasa a pág. 2; tercero cierra
	escena.panel_dialogo.avanzar_o_cerrar()
	assert(escena.panel_dialogo.visible and escena.panel_dialogo.pagina_idx == 0, "Primer clic completa texto pág 1")
	escena.panel_dialogo.movimiento_reducido = true
	escena.panel_dialogo.avanzar_o_cerrar()
	assert(escena.panel_dialogo.visible and escena.panel_dialogo.pagina_idx == 1, "Segundo clic avanza a pág 2")
	escena.panel_dialogo.avanzar_o_cerrar()
	assert(not escena.panel_dialogo.visible, "Debe cerrarse al terminar la última página")
	assert(m.relato_ya_visto("dulceria_estreno"), "Debe quedar marcado como visto")

	for pid in ["luz", "malena", "ramiro", "nadia"]:
		assert(escena.mostrar_charla_personaje(pid), "Debe abrir charla con " + pid)
		assert(escena.panel_dialogo.visible)
		escena.panel_dialogo.cerrar()
		assert(not escena.panel_dialogo.visible)

	# 5. Misiones de Estación (primavera: m_pri_1 = 2+ semillas o trigo cosechado/stock -> cumplida)
	m.d["regiones"]["estacion"] = "primavera"
	m.d["inv"]["trigo"] = 4
	var eval_m: Array = SistemaRelatos.evaluar_misiones(m.d, "primavera")
	assert(eval_m.size() == 3)
	var m_lista_id: String = ""
	for it in eval_m:
		if bool(it["cumplida"]) and not bool(it["cobrada"]):
			m_lista_id = str(it["id"])
			break
	assert(not m_lista_id.is_empty(), "Debe haber al menos una misión de primavera lista para cobrar")
	var saldo_pre_m: int = int(m.d["pesos"])
	var cob: Dictionary = m.cobrar_mision_estacion(m_lista_id, t0 + 1700)
	assert(bool(cob["ok"]) and int(cob["premio"]) > 0)
	assert(int(m.d["pesos"]) == saldo_pre_m + int(cob["premio"]))
	# Rechazar doble cobro
	var cob2: Dictionary = m.cobrar_mision_estacion(m_lista_id, t0 + 1701)
	assert(not bool(cob2["ok"]), "No debe permitir cobrar dos veces la misma misión")

	# 6. Persistencia v12 (relatos vistos + misiones cobradas + dulces)
	assert(Guardado.VERSION_ACTUAL >= 12, "Guardado debe ser >= versión 12")
	var ruta_tmp := "user://test_v31_relatos.json"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_tmp))
	var carga: Dictionary = Guardado.cargar(m.agua_max_actual(), ruta_tmp, "user://no_existe_v1.json")
	assert(bool(carga["ok"]) and bool(carga["existe"]))
	var dc: Dictionary = carga["datos"]
	assert(bool(dc["relatos"]["vistos"].get("dulceria_estreno", false)))
	assert(bool(dc["relatos"]["misiones_cobradas"].get(m_lista_id, false)))
	assert(int(dc["inv"]["dulce_anco"]) == 1)
	assert(int(dc["inv"]["galleta_valle"]) == 3)

	escena.free()
	print("RELATOS_DULCERIA_V31 OK")
	quit(0)
