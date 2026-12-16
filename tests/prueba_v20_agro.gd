extends SceneTree

## Suite v2.0.0 · Tanda C: Agricultura avanzada (GDD §15).
## Verifica:
## - Tipos de suelo (P1 franco, P2 arenoso) y ahorro -1 agua con compost en suelo arenoso.
## - Colmenar (+1 girasol) + Semilla seleccionada (+1 unidad) = 10 girasoles y frontera estacional/climática.
## - Topes oficiales del GDD §15: máximo +2 unidades de salida, máximo -2 de agua (mínimo 1 agua).
## - Salud vegetal: aviso antes de repetir por 3ª vez sin compost -> rendimiento base; compost restaura salud.

const Chacra = preload("res://chacra.gd")


func _init() -> void:
	var m := Chacra.new()
	m.d["tutorial"] = false
	m.d["pesos"] = 300
	m.d["inv"]["trigo"] = 6
	m.d["inv"]["sem_girasol"] = 4
	m.d["inv"]["sem_arveja"] = 4
	m.d["inv"]["sem_trigo"] = 8
	m.sincronizar_espejos()

	var t0: int = 20000
	# 1. Habilitar Compostera ($R 55) y aplicar compost en P2 (suelo arenoso)
	assert(m.habilitar_compostera(t0))
	assert(int(m.d["agro"]["compost"]) == 1)
	assert(m.producir_compost(t0))
	assert(int(m.d["agro"]["compost"]) == 3)
	assert(m.aplicar_compost_parcela(1, t0)) # P2 arenoso
	var prev_p2: Dictionary = m.prever_siembra(1, "arveja")
	assert(str(prev_p2["suelo"]) == "arenoso")
	assert(bool(prev_p2["ahorro_compost"]))
	assert(int(prev_p2["agua_req"]) == 2) # 3 base - 1 compost arenoso

	# 2. Tope de ahorro de agua (-2 máximo, mínimo 1): goteo + compost arenoso + lluvia
	assert(m.instalar_goteo(1, t0))
	m.d["eventos"]["clima"] = "lluvia"
	var prev_tope_a: Dictionary = m.prever_siembra(1, "girasol")
	# 5 base - 2 tope máximo = 3 (aunque goteo+compost+lluvia sumarían 3 de ahorro)
	assert(int(prev_tope_a["agua_req"]) == 3)
	assert(bool(prev_tope_a["tope_agua_alcanzado"]))
	var prev_min_a: Dictionary = m.prever_siembra(1, "trigo")
	assert(int(prev_min_a["agua_req"]) == 1) # Nunca baja de 1

	# 3. Ejemplo de frontera estacional/climática del GDD §15:
	# Girasol en despejado con Colmenar (+1) y Semilla seleccionada (+1) -> 10 girasoles;
	# si empieza a llover después de confirmar, conserva su agua original y entrega 10.
	m.d["eventos"]["clima"] = "despejado"
	assert(m.habilitar_colmenar(t0))
	assert(m.seleccionar_semilla_vivero("trigo", t0))
	assert(m.alternar_semilla_seleccionada(true))
	var agua_antes: int = int(m.d["agua"])
	assert(m.sembrar_parcela(0, "girasol", t0, false))
	assert(int(m.d["agua"]) == agua_antes - 5) # Consumo original en despejado
	assert(int(m.d["parcelas"][0]["salida"]) == 10) # 8 + 1 colmenar + 1 seleccionada
	m.d["eventos"]["clima"] = "lluvia" # Cambia clima a mitad de cultivo
	m.avanzar(t0 + 7200)
	assert(int(m.d["inv"]["girasol"]) == 10)
	# Próxima siembra sí aprovecha la lluvia (-1 agua)
	var prev_post_lluvia: Dictionary = m.prever_siembra(0, "girasol")
	assert(int(prev_post_lluvia["agua_req"]) == 4)

	# 4. Salud vegetal (GDD §15): 2 cosechas seguidas del mismo cultivo -> aviso en 3ª -> sin bonos
	m.d["eventos"]["clima"] = "despejado"
	var t1: int = t0 + 8000
	assert(m.sembrar_parcela(0, "trigo", t1, false))
	m.avanzar(t1 + 300)
	var t2: int = t1 + 400
	assert(m.sembrar_parcela(0, "trigo", t2, false))
	m.avanzar(t2 + 300)
	var prev_rep3: Dictionary = m.prever_siembra(0, "trigo")
	assert(bool(prev_rep3["aviso_salud"]))
	assert(int(prev_rep3["salida"]) == 4) # Rendimiento base sin bonos
	# Aplicar compost limpia el aviso de salud
	assert(m.aplicar_compost_parcela(0, t2 + 400))
	var prev_comp_ok: Dictionary = m.prever_siembra(0, "trigo")
	assert(not bool(prev_comp_ok["aviso_salud"]))

	# 5. Persistencia v10 conserva compostera, colmenar y repeticiones
	var ruta_t := "user://test_v20_agro.dat"
	assert(Guardado.guardar(m.d, m.agua_max_actual(), ruta_t, ruta_t + ".bak"))
	var c := Guardado.cargar(m.agua_max_actual(), ruta_t, "user://no_v1_v20.dat", ruta_t + ".bak")
	assert(bool(c["ok"]) and bool(c["datos"]["agro"]["compostera"]) and bool(c["datos"]["agro"]["colmenar"]))
	for f in [ruta_t, ruta_t + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

	print("AGRO_V20 OK")
	quit(0)
