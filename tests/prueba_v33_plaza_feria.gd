extends SceneTree

## Suite v3.3.0 (Edición Plaza Criolla y Ferias Artesanales):
## Verifica los 4 sprites de decoración criolla (120 PNG totales), construcción múltiple 1x1,
## bloqueo de colisión y tránsito, reembolso 100% al retirar, puntaje de Belleza ★N,
## los 3 puestos de Feria Artesanal de Temporada (+31%..+35%) y Guardado v14.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Sprites nuevos v3.3.0 y total >= 120
	for sp in ["decor_lamp", "decor_bench", "decor_pergola", "decor_fountain"]:
		var ruta := "res://assets/sprites/%s.png" % sp
		assert(ResourceLoader.exists(ruta), "Falta sprite v3.3.0: " + ruta)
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
	assert(pngs >= 120, "Se esperaban >= 120 sprites PNG, hay %d" % pngs)

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	for sp in ["decor_lamp", "decor_bench", "decor_pergola", "decor_fountain"]:
		assert(escena.mundo._spr(sp) != null, "Terreno debe cargar sprite " + sp)

	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])
	m.d["pesos"] = 500
	escena.actualizar()

	# 2. Colocar múltiples decoraciones 1x1 (incluso 2 faroles)
	escena.mundo.protagonista.configurar(Vector2i(3, 6), Terreno.ORIGEN_GRILLA)
	escena.iniciar_modo_construccion("decor_lamp", Vector2i(3, 6))
	assert(escena.confirmar_construccion(), "Debe colocar Farol #1 en (3,6)")
	assert(escena.mundo.es_celda_transitable(escena.mundo.protagonista.celda_actual), "Protagonista debe salir de la celda decorada")
	assert(not escena.mundo.es_celda_transitable(Vector2i(3, 6)), "Decoración debe bloquear tránsito")
	assert("Farol" in escena.mundo._texto_tooltip_celda(Vector2i(3, 6)))

	# Segundo farol permitido (múltiples ejemplares) pero bloqueado en celda ocupada
	assert(not bool(m.validar_construccion("decor_lamp", 3, 6, 0, false)["ok"]), "No debe superponerse a otro adorno")
	assert(m.construir_edificio("decor_lamp", 5, 6, 0, t0))
	assert(m.construir_edificio("decor_bench", 4, 6, 0, t0))
	assert(m.construir_edificio("decor_pergola", 2, 6, 0, t0))
	assert(m.construir_edificio("decor_fountain", 5, 7, 0, t0))
	escena.actualizar()

	assert(SistemaRelatos.puntos_belleza(m.d) == 13, "Belleza esperada 2+2+2+3+4=13")
	assert(int(m.d["pesos"]) == 500 - (18 + 18 + 15 + 28 + 35))

	# Seleccionar decoración en terreno y retirarla con reembolso íntegro (100%)
	assert(escena.mundo.seleccionar_celda(Vector2i(5, 6)) == "decoracion")
	assert(escena.botones["retirar_decor"].visible)
	var pesos_pre_ret: int = int(m.d["pesos"])
	escena._pulsar_retirar_decoracion()
	assert(int(m.d["pesos"]) == pesos_pre_ret + 18, "Retirar farol debe devolver $R 18 íntegros")
	assert(escena.mundo.es_celda_transitable(Vector2i(5, 6)), "Celda debe volver a ser transitable tras retirar")
	assert(SistemaRelatos.puntos_belleza(m.d) == 11)

	# 3. Feria Artesanal de Temporada (3 puestos: Pan, Dulcería, Caja Regional Federal)
	var fail_f: Dictionary = m.entregar_feria_artesanal("feria_pan", t0 + 10)
	assert(not bool(fail_f["ok"]), "Debe rechazar entrega sin pan")

	m.d["inv"]["pan"] = 2
	m.d["inv"]["dulce_anco"] = 1
	m.d["inv"]["galleta_valle"] = 1
	m.d["inv"]["vino_malbec"] = 1
	m.d["inv"]["yerba_mate"] = 1
	var p_pre_f: int = int(m.d["pesos"])

	var f1: Dictionary = m.entregar_feria_artesanal("feria_pan", t0 + 11)
	assert(bool(f1["ok"]) and int(f1["premio"]) == 32)
	var f2: Dictionary = m.entregar_feria_artesanal("feria_dulces", t0 + 12)
	assert(bool(f2["ok"]) and int(f2["premio"]) == 50)
	var f3: Dictionary = m.entregar_feria_artesanal("feria_federal", t0 + 13)
	assert(bool(f3["ok"]) and int(f3["premio"]) == 84)
	assert(int(m.d["pesos"]) == p_pre_f + 32 + 50 + 84)
	assert(int(m.d["relatos"]["feria_entregas"]) == 3)
	assert(int(m.d["inv"]["pan"]) == 0 and int(m.d["inv"]["vino_malbec"]) == 0)

	# 4. Guardado v14 y resumen de colección
	assert(Guardado.VERSION_ACTUAL >= 14, "Guardado debe ser >= versión 14")
	var col_txt: String = SistemaRelatos.resumen_coleccion(m.d)
	assert("Belleza ★11" in col_txt and "Feria: 3" in col_txt, "Resumen colección debe incluir Belleza y Feria: " + col_txt)

	var ruta_tmp := "user://test_v33_plaza.json"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_tmp))
	var carga: Dictionary = Guardado.cargar(m.agua_max_actual(), ruta_tmp, "user://no_existe_v1.json")
	assert(bool(carga["ok"]) and bool(carga["existe"]))
	var dc: Dictionary = carga["datos"]
	assert((dc["relatos"]["decoraciones"] as Array).size() == 4)
	assert(int(dc["relatos"]["feria_entregas"]) == 3)

	escena.free()
	print("PLAZA_FERIA_V33 OK")
	quit(0)
