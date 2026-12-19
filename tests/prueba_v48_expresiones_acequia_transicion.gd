extends SceneTree

## Suite v4.8.0 — Expresiones en Diálogos Ilustrados, Acequia Estacional Viva y Transiciones Suaves:
## 1. Verifica la inferencia y aplicación de las 4 emociones en PanelDialogo (alegre, sorprendido, pensativo, calido),
##    badge visual, animación orgánica del retrato al hablar y respeto a movimiento_reducido.
## 2. Verifica el renderizado de la acequia estacional viva en las 4 estaciones (primavera: pétalos, verano: destellos,
##    otoño: hojas flotantes, invierno: placas de hielo/escarcha) sin errores.
## 3. Verifica CapaTransicion (MOUSE_FILTER_IGNORE) y BannerEstacionValle (placa poética no bloqueante al cambiar estación).

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	# 1. Pruebas determinísticas de inferencia de emociones
	assert(PanelDialogo.inferir_emocion("¡Buen día! Qué alegría verte.") == "alegre")
	assert(PanelDialogo.inferir_emocion("¡Impecable esta harina!") == "sorprendido")
	assert(PanelDialogo.inferir_emocion("¿Te conviene sembrar arvejas después del trigo?") == "pensativo")
	assert(PanelDialogo.inferir_emocion("Mate tranquilo en la galería.") == "calido")
	assert(PanelDialogo.inferir_emocion("Texto neutro", {"emociones": ["sorprendido"]}, 0) == "sorprendido")

	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()

	var pd: PanelDialogo = escena.panel_dialogo
	assert(pd != null and pd.badge_emocion != null and pd.lbl_emocion != null, "PanelDialogo debe incluir badge y etiqueta emocional")

	# Mostrar relato multi-página con emociones distintas y ejercitar animación del retrato
	pd.mostrar_relato({
		"id": "prueba_emo_v48",
		"nombre": "Malena",
		"oficio": "Horticultora",
		"retrato": "portrait_malena",
		"titulo": "Charla de estación",
		"emociones": ["alegre", "pensativo"],
		"paginas": [
			"¡Qué lindos brotes asomaron hoy en La Vuelta!",
			"¿Probamos rotar con arveja para sumar +1 unidad?",
		],
	})
	assert(pd.visible and pd.emocion_actual == "alegre", "Página 1 debe activar emoción alegre")
	assert(pd.badge_emocion.text == "✦", "Badge de alegre debe ser ✦")
	pd._process(0.18)
	pd.avanzar_o_cerrar() # completa tipeo
	pd.avanzar_o_cerrar() # pasa a página 2
	assert(pd.emocion_actual == "pensativo" and pd.badge_emocion.text == "···", "Página 2 debe cambiar a pensativo")

	# Verificar respeto estricto a movimiento_reducido
	pd.movimiento_reducido = true
	pd._process(0.25)
	assert(is_equal_approx(pd.retrato_rect.rotation, 0.0) and pd.retrato_rect.scale == Vector2.ONE, "Con movimiento_reducido el retrato queda firme")
	pd.cerrar()

	# 2. Ejercitar acequia estacional viva en las 4 estaciones + placa poética no bloqueante
	var mundo: Terreno = escena.mundo
	assert(escena.capa_transicion != null and escena.capa_transicion.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(escena.banner_estacion != null and escena.banner_estacion.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	for est in ["primavera", "verano", "otono", "invierno"]:
		mundo.configurar_estacion(est)
		escena.mostrar_banner_estacion(est, 1.5)
		assert(escena.banner_estacion.visible and not escena.lbl_banner_estacion.text.is_empty(), "Banner de estación debe mostrarse para " + est)
		mundo._process(0.4)
		escena._process(0.3)

	# Verificar que el banner se oculte automáticamente al agotarse su duración
	escena._process(2.0)
	assert(not escena.banner_estacion.visible, "Banner de estación debe desvanecerse automáticamente")

	# Transición suave con movimiento_reducido desactivado y activado
	escena.movimiento_reducido_actual = false
	escena.reproducir_transicion_suave(0.20)
	assert(escena.capa_transicion.visible, "Debe iniciar transición suave cuando movimiento_reducido=false")
	escena.movimiento_reducido_actual = true
	escena.reproducir_transicion_suave(0.20)
	assert(not escena.capa_transicion.visible, "Con movimiento_reducido=true la transición no debe flashear")

	escena.free()
	print("EXPRESIONES_ACEQUIA_TRANSICION_V48 OK")
	quit(0)
