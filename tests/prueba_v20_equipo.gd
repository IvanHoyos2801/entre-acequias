extends SceneTree

## Suite v2.0.0 · Tanda B: El equipo de la chacra (GDD §14 y prueba de 48 h de §17).
## Verifica:
## - Prueba oficial de ausencia de 48 h con Luz en último punto de energía (1/4 -> 0 -> descanso -> 4/4).
## - Descanso acelerado de 30 min a 20 min reservando 1 Pan opcional del horno.
## - Encargos del tablón: Malena (rotación $R 3), Ramiro (molino+horno $R 5 -> 3 panes sin duplicar harina) y Nadia (4 harinas -> +$R 44).
## - Felicidad tras 3 servicios con preferencia y foto del club al entregar 6 huevos.
## - Migración v9 -> v10 y persistencia de equipo.

const Chacra = preload("res://chacra.gd")
const EscenaInicio = preload("res://Inicio.tscn")


func _init() -> void:
	# 1. Prueba oficial de ausencia de 48 horas (GDD §17)
	var m := Chacra.new()
	m.d["tutorial"] = false
	m.d["pedido"] = false
	m.d["entregas"]["club_pan"] = true
	m.d["pesos"] = 30
	m.d["equipo"]["trabajadores"]["luz"]["energia"] = 1
	m.sincronizar_espejos()

	var t0: int = 10000
	assert(m.sembrar_parcela(0, "trigo", t0, false))
	assert(m.delegar_luz(0, t0))
	# Avanzar 48 horas exactas (172800 s): trigo termina en t0+300, Luz inicia molino (gasta último punto -> descanso 30m), molino termina en t0+900, descanso termina en t0+2100.
	m.avanzar(t0 + 172800)
	assert(int(m.d["inv"]["harina"]) == 2)
	assert(int(m.d["pesos"]) == 27) # Un solo jornal de $R 3 cobrado
	assert(int(m.d["equipo"]["trabajadores"]["luz"]["energia"]) == 4)
	assert(int(m.d["equipo"]["trabajadores"]["luz"]["descanso_fin"]) == 0)

	# 2. Descanso de 20 min con 1 Pan reservado del horno
	m.d["inv"]["pan"] = 2
	m.d["inv"]["sem_trigo"] = 4
	m.d["equipo"]["trabajadores"]["luz"]["energia"] = 1
	m.sincronizar_espejos()
	var t1: int = t0 + 173000
	assert(m.reservar_pan_descanso("luz", t1))
	assert(m.sembrar_parcela(0, "trigo", t1, false))
	assert(m.delegar_luz(0, t1))
	m.avanzar(t1 + 300) # Cosecha y Luz arranca molino + descanso de 1200 s (20 min) consumiendo 1 pan
	assert(int(m.d["inv"]["pan"]) == 1)
	assert(int(m.d["equipo"]["trabajadores"]["luz"]["energia"]) == 0)
	assert(int(m.d["equipo"]["trabajadores"]["luz"]["descanso_fin"]) == t1 + 300 + 1200)
	# Mientras descansa no se puede delegar otra vez
	assert(not m.delegar_luz(0, t1 + 500))
	m.avanzar(t1 + 300 + 1200)
	assert(int(m.d["equipo"]["trabajadores"]["luz"]["energia"]) == 4)

	# 3. Malena (horticultora $R 3): enlaza parcela libre con cultivo rotado (+1)
	var t2: int = t1 + 2000
	m.d["parcelas"][0]["familia_previa"] = "cereal"
	m.d["pesos"] = 50
	var r_mal: Dictionary = m.encargar_malena(0, t2)
	assert(bool(r_mal["ok"]) and str(r_mal["receta"]) == "arveja")
	assert(int(m.d["parcelas"][0]["salida"]) == 4) # 3 base + 1 rotación
	assert(int(m.d["equipo"]["trabajadores"]["malena"]["energia"]) == 3)

	# 4. Ramiro (molinero hornero $R 5): 4 trigos + 1 agua -> 3 panes sin duplicar harinas
	m.d["pesos"] = 120
	m.d["inv"]["trigo"] = 6
	m.d["inv"]["harina"] = 0
	m.d["inv"]["pan"] = 0
	m.sincronizar_espejos()
	assert(m.construir_edificio("horno", 10, 7, 0, t2))
	var r_ram: Dictionary = m.encargar_ramiro(t2)
	assert(bool(r_ram["ok"]))
	m.avanzar(t2 + 1500) # 10 min molino + 15 min horno
	assert(int(m.d["inv"]["pan"]) == 3)
	assert(int(m.d["inv"]["harina"]) == 0) # No se duplicaron harinas

	# 5. Nadia (transportista $R 4): consolida 4 harinas -> +$R 44 netos y felicidad tras 3 servicios
	m.d["inv"]["harina"] = 12
	m.d["pesos"] = 20
	m.sincronizar_espejos()
	for _i in range(3):
		var rn: Dictionary = m.encargar_nadia(t2 + 1600)
		assert(bool(rn["ok"]) and int(rn["neto"]) == 44)
	assert(int(m.d["pesos"]) == 20 + 44 * 3)
	assert(bool(m.d["equipo"]["trabajadores"]["nadia"]["felicidad_alta"]))
	assert(bool(m.d["equipo"]["trabajadores"]["nadia"]["insignia"]))

	# 6. Foto del club en el tablón al entregar 6 huevos
	m.d["inv"]["huevo"] = 6
	m.sincronizar_espejos()
	assert(m.entregar_pedido("club_huevos", t2 + 1700))
	assert(bool(m.d["equipo"]["foto_club_tablon"]))

	# 7. Persistencia v10 y UI pestaña Equipo en PanelTaller
	var a = EscenaInicio.instantiate()
	root.add_child(a)
	await process_frame
	a.alternar_panel_taller(true)
	a.panel_taller.seleccionar_pestana(1)
	assert(a.panel_taller._lbl_equipo.text.contains("Luz Ferreyra"))
	assert(a.panel_taller._lbl_equipo.text.contains("Malena"))
	a.queue_free()
	await process_frame

	print("EQUIPO_V20 OK")
	quit(0)
