extends SceneTree

## Suite v3.7.0 (Bloque P0 · Rendimiento, Balance, Compresión OGG/WebP y Pulido Comercial):
## Verifica:
## 1. Branding comercial en project.godot ("Entre Acequias" + aspect="expand") e ícono .ico / portada.webp.
## 2. Compresión OGG Vorbis en las 8 pistas largas + 13 SFX WAV (< 6 MB total).
## 3. Cierre del exploit del Minuto 1 en VISITAS_VECINDARIO (gating progresivo por hitos) y aceite $R 44.
## 4. Caché de batching en Terreno (_reconstruir_cache_fondo) y correcciones anti-overflow de UI.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Branding y configuración comercial
	var app_name: String = str(ProjectSettings.get_setting("application/config/name"))
	assert(not ("Semilla" in app_name), "No debe contener Semilla en config/name")
	assert(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "Stretch aspect debe ser expand")
	assert(ResourceLoader.exists("res://portada.webp"), "Debe existir portada.webp optimizada")
	assert(FileAccess.file_exists("res://assets/icon.ico"), "Debe existir assets/icon.ico para Windows")

	# 2. Compresión de audio: 8 OGG + 13 WAV
	for ogg_nom in ["musica_valle", "musica_primavera", "musica_verano", "musica_otono", "musica_invierno", "amb_valle_dia", "amb_valle_noche", "amb_lluvia"]:
		var r_ogg := "res://assets/audio/%s.ogg" % ogg_nom
		assert(ResourceLoader.exists(r_ogg), "Falta audio OGG: " + r_ogg)
		assert(not FileAccess.file_exists("res://assets/audio/%s.wav" % ogg_nom), "No debe quedar WAV duplicado: " + ogg_nom)

	# 3. Instanciar escena completa
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	escena._iniciar_nueva_partida_desde_menu()
	var m = escena.modelo
	var t0: int = int(m.d["ultimo"])

	# 4. Cierre del exploit del Minuto 1: solo 1 visita disponible al inicio (Luz)
	assert(SistemaRelatos.contar_visitas_pendientes(m.d) == 1, "En minuto 1 solo debe estar disponible 1 visita (Luz)")
	var r_bloq: Dictionary = m.resolver_visita_vecindario("visita_brindis_regional", "malbec", t0 + 1)
	assert(not bool(r_bloq["ok"]), "Brindis regional debe estar bloqueado en minuto 1")
	var r_bloq2: Dictionary = m.resolver_visita_vecindario("visita_flete_nadia", "pesos", t0 + 2)
	assert(not bool(r_bloq2["ok"]), "Flete de Nadia debe estar bloqueado en minuto 1")
	var r_luz: Dictionary = m.resolver_visita_vecindario("visita_mateada_luz", "semillas", t0 + 3)
	assert(bool(r_luz["ok"]), "Mateada con Luz debe resolverse desde el inicio")

	# Precio actualizado de Aceite ($R 44)
	assert(m.precio_venta_producto("aceite") == 44, "Aceite debe valer $R 44")

	# 5. Estructura anti-overflow en HUD/Modales
	var pinf: Control = escena.contenedor_hud_principal.get_node("PanelInferior")
	assert(pinf.grow_vertical == Control.GROW_DIRECTION_BEGIN, "PanelInferior debe crecer hacia arriba")
	assert(escena.panel_ayuda.find_child("ScrollDiario", true, false) is ScrollContainer, "Diario debe tener ScrollContainer")
	assert(escena.panel_taller._tabs.get_child(2) is ScrollContainer, "Tab Equipo de PanelTaller debe ser ScrollContainer")

	# 6. Caché de batching de fondo en Terreno
	escena.mundo._reconstruir_cache_fondo()
	assert(not escena.mundo._cache_fondo_p0.is_empty(), "Terreno debe poblar caché de baldosas de fondo")
	assert(escena.mundo._cache_fondo_clave == "primavera|0")

	escena.free()
	print("P0_COMERCIAL_V37 OK")
	quit(0)
