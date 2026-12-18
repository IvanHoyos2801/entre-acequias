extends SceneTree

## Suite v4.1.0 (Bloque P2 · Edición Postal del Valle y Vida Viva):
## Verifica:
## 1. 5 nuevos sprites pixel art HD (fauna_zorro, fauna_zorro_2, fauna_carpintero, fauna_carpintero_2, icon_camera -> >= 129 PNG).
## 2. Modo Postal / Foto (atajo K, oculta HUD, cicla luz/marco, exporta PNG real, restaura luz al salir y cuenta postales).
## 3. Ciclo automático opcional de estaciones (Manual / Cada 3 cosechas / Cada 7 días reales) + Guardado v16.
## 4. Vecino visitante físico en la galería (2,2) clicable abriendo diálogo ilustrado + Fauna rara patagónica sin captura.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Sprites nuevos v4.1.0 (>= 129 PNG)
	for sp in ["fauna_zorro", "fauna_zorro_2", "fauna_carpintero", "fauna_carpintero_2", "icon_camera"]:
		assert(ResourceLoader.exists("res://assets/sprites/%s.png" % sp), "Falta sprite v4.1.0: " + sp)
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
	assert(pngs >= 129, "Se esperaban >= 129 sprites PNG, hay %d" % pngs)

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()
	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])

	# 2. Modo Postal / Foto de la Chacra
	assert(escena.panel_postal != null and not escena.panel_postal.visible)
	assert(escena.procesar_atajo_tecla(KEY_K), "Atajo K debe activar Modo Postal")
	assert(escena.en_modo_postal and escena.panel_postal.visible and not escena.contenedor_hud_principal.visible)
	var franja_ini: String = escena.mundo.franja_horaria
	escena.panel_postal.luz_cambiada_solicitada.emit()
	assert(escena.mundo.franja_horaria != franja_ini, "Modo Postal debe permitir cambiar luz de la foto")
	assert(escena.panel_postal.ciclar_marco() == "polaroid")
	assert(escena.panel_postal.ciclar_marco() == "ninguno")
	assert(escena.panel_postal.ciclar_marco() == "postal")
	var ruta_test := "user://test_postal_v41.png"
	var res_cap: Dictionary = escena.panel_postal.capturar_postal(ruta_test)
	assert(bool(res_cap["ok"]) and FileAccess.file_exists(ruta_test), "Debe guardar postal PNG real")
	assert(int(m.d["relatos"]["estadisticas"]["postales_tomadas"]) >= 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_test))
	# Salir con Escape restaura HUD y luz previa
	assert(escena.procesar_atajo_tecla(KEY_ESCAPE))
	assert(not escena.en_modo_postal and escena.contenedor_hud_principal.visible)
	assert(escena.mundo.franja_horaria == franja_ini, "Salir de Modo Postal debe restaurar luz previa")

	# 3. Vecino físico en la galería (2,2) clicable
	escena.actualizar()
	assert(not (escena.mundo.estado_vista.get("visitante_pendiente", {}) as Dictionary).is_empty(), "Luz debe esperar en galería")
	assert("Visita en la galería" in escena.mundo._texto_tooltip_celda(Terreno.VISITANTE_CELDA))
	var res_clic_v: String = escena.mundo.seleccionar_celda(Terreno.VISITANTE_CELDA)
	assert(res_clic_v == "visitante", "Clic en (2,2) debe reconocer al visitante físico")
	assert(escena.panel_dialogo.visible, "Clic en visitante debe abrir PanelDialogo ilustrado")
	escena.panel_dialogo.cerrar()

	# 4. Fauna rara patagónica (Zorro gris + Carpintero) sin captura ni impacto económico
	var pesos_pre: int = int(m.d["pesos"])
	var r_z: Dictionary = m.registrar_avistamiento("zorro")
	var r_c: Dictionary = m.registrar_avistamiento("carpintero")
	assert(bool(r_z["ok"]) and bool(r_z["nuevo"]) and bool(r_c["ok"]) and bool(r_c["nuevo"]))
	assert(SistemaFauna.contar_avistados_raros(m.d["libreta_fauna"]) == 2)
	assert(SistemaFauna.contar_avistados(m.d["libreta_fauna"]) == 0, "Fauna rara no debe alterar el contador base 0/3")
	assert(int(m.d["pesos"]) == pesos_pre, "Avistamiento no debe alterar economía")
	assert("Zorro gris" in escena.mundo._texto_tooltip_celda(Vector2i(0, 8)))
	assert("Carpintero" in escena.mundo._texto_tooltip_celda(Vector2i(11, 2)))

	# 5. Ciclo automático opcional de estaciones (cosechas y días) + Guardado v16
	assert(m.configurar_ciclo_estacional("cosechas", t0) == "cosechas")
	assert(str(m.d["regiones"]["estacion"]) == "primavera")
	m.d["inv"]["sem_trigo"] = 6
	m.d["agua"] = 12
	var t_c: int = t0
	for _k in range(3):
		assert(m.sembrar_parcela(0, "trigo", t_c, true))
		t_c += 400
		m.avanzar(t_c)
	assert(str(m.d["regiones"]["estacion"]) == "verano", "Tras 3 cosechas en modo auto debe pasar a verano")

	assert(m.configurar_ciclo_estacional("dias", t_c) == "dias")
	m.avanzar(t_c + 604800)
	assert(str(m.d["regiones"]["estacion"]) == "otono", "Tras 7 días en modo auto debe pasar a otoño")

	# Persistencia Guardado v16
	assert(Guardado.VERSION_ACTUAL >= 16, "Guardado debe ser >= v16")
	var ruta_g := "user://test_v41_guardado.json"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_g))
	var carga: Dictionary = Guardado.cargar(m.agua_max_actual(), ruta_g, "user://no_existe_v1.json")
	assert(bool(carga["ok"]) and bool(carga["existe"]))
	var dc: Dictionary = carga["datos"]
	assert(str(dc["relatos"]["ciclo_estacional"]["modo"]) == "dias")
	assert(int(dc["relatos"]["estadisticas"]["postales_tomadas"]) >= 1)
	assert(bool(dc["libreta_fauna"].get("zorro", false)) and bool(dc["libreta_fauna"].get("carpintero", false)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_g))

	escena.free()
	print("P2_POSTAL_VIDA_V41 OK")
	quit(0)
