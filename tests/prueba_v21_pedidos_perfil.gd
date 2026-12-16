extends SceneTree

## Suite v2.1.0 · Pedidos rotativos 6 h, Repetir orden, Perfil del granjero, 7 sprites y 2 audios nuevos.

const Chacra = preload("res://chacra.gd")
const EscenaInicio = preload("res://Inicio.tscn")


func _init() -> void:
	# 1. Verificar 7 sprites PNG nuevos y 2 audios WAV nuevos
	for spr in ["windmill_base", "composter", "apiary", "sign_post", "fauna_tero", "fauna_hornero", "fauna_choique"]:
		assert(ResourceLoader.exists("res://assets/sprites/%s.png" % spr))
	for sfx in ["sfx_ave", "sfx_lluvia"]:
		assert(ResourceLoader.exists("res://assets/audio/%s.wav" % sfx))

	# 2. Pedidos opcionales cada 6 h (GDD §8): 3 ofertas con +15%..+30%, solo recetas desbloqueadas
	var m := Chacra.new()
	var t0: int = 21600 * 5 + 100
	var ofs: Array = m.refrescar_pedidos_opcionales(t0)
	assert(ofs.size() == 3)
	for of_v in ofs:
		var of_d: Dictionary = of_v
		assert(int(of_d["bono_pct"]) >= 15 and int(of_d["bono_pct"]) <= 30)
		assert(int(of_d["premio"]) > int(of_d["venta_directa"]))
		# Sin gallinero ni horno, no debe ofrecer huevo ni pan
		assert(str(of_d["producto"]) != "huevo" and str(of_d["producto"]) != "pan")

	# Aceptar 1 pedido, impedir segundo simultáneo, abandonar sin multa
	var pesos_ini: int = int(m.d["pesos"])
	var id0: String = str(ofs[0]["id"])
	var id1: String = str(ofs[1]["id"])
	assert(m.aceptar_pedido_opcional(id0, t0))
	assert(not m.aceptar_pedido_opcional(id1, t0))
	assert(m.abandonar_pedido_opcional(t0))
	assert(int(m.d["pesos"]) == pesos_ini) # Sin multa

	# Aceptar de nuevo, avanzar +6 h (renueva ofertas pero conserva el pedido activo) y entregar
	assert(m.aceptar_pedido_opcional(id1, t0))
	var act_prod: String = str(m.d["pedidos_opc"]["activo"]["producto"])
	var act_cant: int = int(m.d["pedidos_opc"]["activo"]["cantidad"])
	var act_premio: int = int(m.d["pedidos_opc"]["activo"]["premio"])
	m.refrescar_pedidos_opcionales(t0 + 21600)
	assert(str(m.d["pedidos_opc"]["activo"]["id"]) == id1)
	assert(str(m.d["pedidos_opc"]["ofertas"][0]["id"]) != id0)
	m.d["inv"][act_prod] = int(m.d["inv"][act_prod]) + act_cant
	m.sincronizar_espejos()
	assert(m.entregar_pedido_opcional(t0 + 21600))
	assert(int(m.d["pesos"]) == pesos_ini + act_premio)
	assert(int(m.d["pedidos_opc"]["completados"]) == 1)
	assert((m.d["pedidos_opc"]["activo"] as Dictionary).is_empty())

	# 3. Perfil del granjero y guardado v11
	var pf: Dictionary = m.configurar_perfil_granjero("Mateo", "terracota", "boina")
	assert(str(pf["nombre"]) == "Mateo" and str(pf["camisa"]) == "terracota" and str(pf["sombrero"]) == "boina")
	var r_v11 := "user://test_v21_perfil.dat"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), r_v11, r_v11 + ".bak"))
	var c11 := Guardado.cargar(m.agua_max_actual(), r_v11, "user://no_v1_v21.dat", r_v11 + ".bak")
	assert(bool(c11["ok"]) and str(c11["datos"]["perfil_granjero"]["nombre"]) == "Mateo")
	assert(int(c11["datos"]["pedidos_opc"]["completados"]) == 1)
	for f in [r_v11, r_v11 + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

	# 4. Escena real: Repetir última orden + reflejo de perfil en Protagonista + pestaña Pedidos 6h
	var a = EscenaInicio.instantiate()
	root.add_child(a)
	await process_frame
	a.modelo.configurar_perfil_granjero("Sofía", "azul", "gorra")
	a.actualizar()
	assert(a.mundo.protagonista.color_camisa == "azul" and a.mundo.protagonista.tipo_sombrero == "gorra")
	a.parcela_activa_idx = 0
	a._pulsar_siembra_ui()
	assert(str(a.modelo.d["parcelas"][0]["estado"]) == "activa")
	a.parcela_activa_idx = 1
	assert(a.repetir_ultima_orden())
	assert(str(a.modelo.d["parcelas"][1]["estado"]) == "activa")
	a.alternar_panel_taller(true)
	a.panel_taller.seleccionar_pestana(1) # Pestaña Pedidos 6h
	assert(a.panel_taller._lbl_pedidos.text.contains("Pedidos opcionales cada 6 h"))
	a.queue_free()
	await process_frame

	print("PEDIDOS_PERFIL_V21 OK")
	quit(0)
