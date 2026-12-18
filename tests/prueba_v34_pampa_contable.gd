extends SceneTree

## Suite v3.4.0 (Edición Compañero de la Chacra y Libro Contable):
## Verifica los 4 sprites nuevos (pet_pampa, pet_pampa_2, decor_willow, decor_flowerbox -> 124 PNG),
## interacción y caricias con Pampa en Terreno, los 2 nuevos adornos criollos,
## el Libro Contable acumulado (ingresos, ventas, cosechas, caricias) y Guardado v15.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Sprites nuevos v3.4.0 y total >= 124
	for sp in ["pet_pampa", "pet_pampa_2", "decor_willow", "decor_flowerbox"]:
		var ruta := "res://assets/sprites/%s.png" % sp
		assert(ResourceLoader.exists(ruta), "Falta sprite v3.4.0: " + ruta)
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
	assert(pngs >= 124, "Se esperaban >= 124 sprites PNG, hay %d" % pngs)

	assert(SistemaRelatos.RELATOS.size() >= 14, "Debe haber al menos 14 relatos (incl. pampa_bienvenida)")
	assert(SistemaRelatos.DECORACIONES_CATALOGO.size() >= 6, "Debe haber al menos 6 decoraciones criollas")

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	for sp in ["pet_pampa", "pet_pampa_2", "decor_willow", "decor_flowerbox"]:
		assert(escena.mundo._spr(sp) != null, "Terreno debe cargar sprite " + sp)

	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])
	m.d["pesos"] = 400
	escena.actualizar()

	# 2. Interacción con Pampa (tooltip + clic + contador de caricias)
	assert("Pampa" in escena.mundo._texto_tooltip_celda(Terreno.PAMPA_CELDA))
	assert(escena.mundo.seleccionar_celda(Terreno.PAMPA_CELDA) == "mascota")
	assert(int(m.d["relatos"]["estadisticas"]["caricias_pampa"]) == 1)
	assert(escena.mundo.seleccionar_celda(Terreno.PAMPA_CELDA) == "mascota")
	assert(int(m.d["relatos"]["estadisticas"]["caricias_pampa"]) == 2)

	# 3. Nuevos adornos criollos: Sauce llorón ($R 32, +4★) y Cantero floral ($R 12, +2★)
	assert(m.construir_edificio("decor_willow", 2, 5, 0, t0))
	assert(m.construir_edificio("decor_flowerbox", 3, 5, 0, t0))
	assert(SistemaRelatos.puntos_belleza(m.d) == 6)
	var ret_w: Dictionary = m.retirar_decoracion(2, 5, t0 + 1)
	assert(bool(ret_w["ok"]) and int(ret_w["reembolso"]) == 32)
	assert(SistemaRelatos.puntos_belleza(m.d) == 2)

	# 4. Libro Contable: cosechas, ventas unitarias y Feria Artesanal
	assert(m.sembrar_parcela(0, "trigo", t0 + 2, false))
	m.avanzar(t0 + 2 + 30) # primer trigo 30 s -> 4 trigos cosechados
	assert(int(m.d["relatos"]["estadisticas"]["cosechas_totales"]) == 4)

	assert(m.vender_producto("trigo", 2, t0 + 35)) # +$R 4
	m.d["inv"]["pan"] = 2
	var f_pan: Dictionary = m.entregar_feria_artesanal("feria_pan", t0 + 36) # +$R 32
	assert(bool(f_pan["ok"]))

	var st: Dictionary = m.d["relatos"]["estadisticas"]
	assert(int(st["ingresos_totales"]) == 36, "Ingresos totales esperados 36, obtuvo %d" % int(st["ingresos_totales"]))
	assert(int(st["ventas_totales"]) == 2)
	var txt_cont: String = SistemaRelatos.resumen_contable(m.d)
	assert("$R 36" in txt_cont and "Cosechas: 4 u" in txt_cont and "Caricias a Pampa: 2" in txt_cont, "Resumen contable: " + txt_cont)

	# 5. Guardado v15
	assert(Guardado.VERSION_ACTUAL >= 15, "Guardado debe ser >= versión 15")
	var ruta_tmp := "user://test_v34_pampa.json"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_tmp))
	var carga: Dictionary = Guardado.cargar(m.agua_max_actual(), ruta_tmp, "user://no_existe_v1.json")
	assert(bool(carga["ok"]) and bool(carga["existe"]))
	var dc_st: Dictionary = carga["datos"]["relatos"]["estadisticas"]
	assert(int(dc_st["ingresos_totales"]) == 36)
	assert(int(dc_st["cosechas_totales"]) == 4)
	assert(int(dc_st["ventas_totales"]) == 2)
	assert(int(dc_st["caricias_pampa"]) == 2)

	escena.free()
	print("PAMPA_CONTABLE_V34 OK")
	quit(0)
