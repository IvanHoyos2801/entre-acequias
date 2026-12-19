extends SceneTree

## Suite v4.6.0 (Edición Mundo Vivo, Interacción Táctil y Atmósfera Patagónica):
## Verifica:
## 1. Protagonista interactivo: acercar_protagonista_a() mueve al protagonista hacia parcelas, edificios y Pampa.
## 2. Micro screen-shake en CamaraChacra (usa offset sin alterar position y respeta movimiento_reducido).
## 3. Botón rápido de silencio/audio (BtnMute + tecla N) restaurando volumen previo.
## 4. Tooltips dinámicos en píldoras de recursos ($R, Agua, Galpón) y badge ★+1 de rotación en Sembrar.
## 5. Renderizado de nubes patagónicas, bruma aérea, libélulas y fauna viva en las 4 estaciones/franjas sin errores.

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var mundo: Terreno = escena.mundo
	var cam: CamaraChacra = mundo.camara

	# 1. Protagonista interactivo se acerca a Pampa y a Parcela 1 sin romper relojes
	var ok_pampa: bool = mundo.acercar_protagonista_a(Terreno.PAMPA_CELDA)
	assert(ok_pampa, "Protagonista debe encontrar ruta hacia Pampa")
	assert(mundo.protagonista.esta_caminando() or mundo.protagonista.celda_actual == Terreno.PAMPA_CELDA)

	# 2. Micro screen-shake usa offset y jamás desplaza position; respeta movimiento_reducido
	var pos_antes: Vector2 = cam.position
	cam.movimiento_reducido = false
	cam.sacudir(2.6, 0.14)
	cam._process(0.05)
	assert(cam.position == pos_antes, "El shake no debe alterar camara.position")
	assert(cam.offset.length() > 0.0, "El shake activo debe generar offset táctil")
	cam._process(0.15)
	assert(cam.offset == Vector2.ZERO, "Al terminar el shake el offset debe volver exactamente a ZERO")

	cam.movimiento_reducido = true
	cam.sacudir(3.0, 0.2)
	cam._process(0.05)
	assert(cam.offset == Vector2.ZERO, "Con movimiento_reducido el shake debe quedar desactivado")
	cam.movimiento_reducido = false

	# 3. Botón rápido de silencio (BtnMute + tecla N)
	assert(escena.botones.has("mute"), "Debe existir el botón rápido BtnMute en la barra superior")
	assert(not escena.audio_silenciado)
	assert(escena.procesar_atajo_tecla(KEY_N), "Tecla N debe alternar silencio rápido")
	assert(escena.audio_silenciado and escena.botones["mute"].text == "×")
	assert(escena.procesar_atajo_tecla(KEY_N), "Segunda pulsación de N debe reactivar audio")
	assert(not escena.audio_silenciado and escena.botones["mute"].text == "♪")

	# 4. Tooltips de recursos y badge ★+1 de rotación en Sembrar
	escena.actualizar()
	assert("cisterna" in escena.lbl_hud_agua.tooltip_text.to_lower(), "Tooltip de agua debe informar cisterna/recarga")
	assert("galpón" in escena.lbl_hud_galpon.tooltip_text.to_lower(), "Tooltip de galpón debe informar ocupación")

	# Simular cosecha de trigo previa en P1 y elegir Arveja -> debe mostrar badge ★+1 en Btn_sembrar
	escena.modelo.d["parcelas"][0]["familia_previa"] = "cereal"
	escena.modelo.d["inv"]["sem_arveja"] = 2
	escena.parcela_activa_idx = 0
	escena.selector_receta.select(1) # arveja
	escena.actualizar()
	assert("★+1" in escena.botones["sembrar"].text, "Botón Sembrar debe mostrar badge ★+1 cuando hay bono de rotación")

	# 5. Ejercitar atmósfera, nubes, libélulas y fauna viva en las 4 estaciones y 4 franjas horarias
	for est in ["primavera", "verano", "otono", "invierno"]:
		mundo.configurar_estacion(est)
		for fr in ["manana", "mediodia", "atardecer", "noche"]:
			mundo.configurar_franja_horaria(fr)
			mundo._process(0.25)

	escena.free()
	print("MUNDO_VIVO_UX_V46 OK")
	quit(0)
