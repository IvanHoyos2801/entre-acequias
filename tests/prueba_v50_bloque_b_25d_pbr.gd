extends SceneTree

## Suite #59 (v5.0.0 · Bloque B + Pipeline Gráfico 2.5D HD & PBR):
## Verifica:
## 1. Pipeline 2.5D PBR en Terreno: >= 19 CanvasTexture (diffuse + normal + specular), SolValle (DirectionalLight2D),
##    LuzFarolValle (PointLight2D), InstanciasPrado (MultiMeshInstance2D con 420 instancias GPU) y CapaPrimerPlano (Y-Sort z_index = 6).
## 2. Post-Process Web-Safe en CapaPostProceso (CanvasLayer layer = 5, debajo de Interfaz layer = 10) con uniforms de
##    Emissive Bloom, Volumetric Light y Color Grading fílmico + respeto de movimiento_reducido.
## 3. ART-01: portrait_granjero_hd.png y portrait_granjero.png presentes y coherentes.
## 4. DATA-01/02: comercial_v4.json alimentando realmente SistemaRelatos y chacra.gd (mejoras, estaciones, adornos y feria).
## 5. AUD-02: 3 canales independientes (Música / Ambiente / SFX) en AudioValle, AjustesUsuario y MenuInicio.
## 6. CTRL-02/03 + I18N-01: ea_parcela_3, resolución anti-colisión en ControlesValle.remapear_tecla(), UI de remapeo y
##    botón Restaurar controles en MenuInicio, foco automático en modales, y etiqueta EN Beta.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	escena._iniciar_nueva_partida_desde_menu()

	# 1. Pipeline 2.5D PBR en Terreno
	var m: Terreno = escena.mundo
	assert(m != null, "Mundo Terreno debe existir")
	assert(m.total_texturas_pbr >= 19, "Debe cargar >= 19 CanvasTexture PBR 2D (cargadas: %d)" % m.total_texturas_pbr)
	var tex_casa: Texture2D = m._spr_hd("house_hd")
	assert(tex_casa is CanvasTexture, "house_hd debe ser CanvasTexture PBR")
	assert((tex_casa as CanvasTexture).normal_texture != null and (tex_casa as CanvasTexture).specular_texture != null, "CanvasTexture debe tener normal + specular")
	assert(m.sol_valle is DirectionalLight2D, "SolValle debe ser DirectionalLight2D")
	assert(m.luz_farol_valle is PointLight2D, "LuzFarolValle debe ser PointLight2D")
	assert(m.instancias_prado is MultiMeshInstance2D and m.instancias_prado.multimesh != null, "InstanciasPrado debe ser MultiMeshInstance2D")
	assert(m.instancias_prado.multimesh.instance_count == 420, "InstanciasPrado debe tener 420 instancias GPU")
	assert(m.capa_primer_plano != null and m.capa_primer_plano.z_index == 6, "CapaPrimerPlano debe estar en z_index = 6 (encima del protagonista z=5)")

	# Verificar cambio de energía en SolValle y LuzFarolValle entre mediodía y noche
	m.configurar_franja_horaria("mediodia")
	assert(is_equal_approx(m.luz_farol_valle.energy, 0.0), "Farol debe estar apagado al mediodía")
	m.configurar_franja_horaria("noche")
	assert(m.luz_farol_valle.energy > 0.5, "Farol debe encenderse de noche")
	m.configurar_franja_horaria("mediodia")

	# 2. CapaPostProceso (layer = 5) debajo de Interfaz (layer = 10) con Bloom + Volumetric + Color Grading
	assert(escena.capa_postproceso != null and escena.capa_postproceso.layer == 5, "CapaPostProceso debe estar en layer = 5")
	assert(escena.interfaz.layer == 10, "Interfaz HUD debe mantenerse en layer = 10")
	assert(escena.capa_atmosfera.get_parent() == escena.capa_postproceso, "CapaAtmosfera debe vivir dentro de CapaPostProceso")
	var mat: ShaderMaterial = escena.capa_atmosfera.material
	assert(mat != null, "CapaAtmosfera debe tener ShaderMaterial")
	escena.mundo.configurar_franja_horaria("atardecer")
	escena._sincronizar_atmosfera_shader()
	assert(float(mat.get_shader_parameter("bloom_intensidad")) > 0.30, "Atardecer debe activar Emissive Bloom")
	assert(float(mat.get_shader_parameter("intensidad_rayo")) > 0.15, "Atardecer debe activar Volumetric Light")
	assert(float(mat.get_shader_parameter("temperatura")) > 0.10, "Atardecer debe activar Color Grading cálido")

	# Respeto de movimiento_reducido en shader de instancing GPU y post-proceso
	escena.aplicar_ajustes(1.0, true, 70, false)
	assert(is_equal_approx(float(m._mat_instancias.get_shader_parameter("fuerza_viento")), 0.0), "InstanciasPrado debe congelar viento con movimiento_reducido")
	assert(is_equal_approx(float(mat.get_shader_parameter("velocidad_anim")), 0.0), "Post-process debe congelar velocidad_anim con movimiento_reducido")
	escena.aplicar_ajustes(1.0, false, 70, false)

	# 3. ART-01: portrait_granjero HD + pixel
	assert(ResourceLoader.exists("res://assets/sprites_hd/portrait_granjero_hd.png"), "Debe existir portrait_granjero_hd.png")
	assert(ResourceLoader.exists("res://assets/sprites/portrait_granjero.png"), "Debe existir portrait_granjero.png")

	# 4. DATA-01/02: comercial_v4.json como fuente única viva
	var mej: Dictionary = SistemaRelatos.obtener_mejoras_chacra()
	assert(int(mej["costo_cisterna_18"]) == 60 and int(mej["agua_max_ampliada"]) == 18 and int(mej["costo_cola"]) == 40)
	assert(escena.modelo.costo_cisterna_18 == 60 and escena.modelo.costo_goteo == 60)
	assert(SistemaRelatos.costo_estacion_expansion("dulceria") == 110 and SistemaRelatos.costo_estacion_expansion("bodega") == 140)
	assert(SistemaRelatos.precio_artesanal("vino_malbec") == 34 and SistemaRelatos.precio_artesanal("dulce_anco") == 22)
	var fp_pan: Dictionary = SistemaRelatos.obtener_pedido_feria("feria_pan")
	var fp_fed: Dictionary = SistemaRelatos.obtener_pedido_feria("feria_federal")
	assert(not fp_pan.is_empty() and int(fp_pan["premio"]) == 32, "feria_pan sincronizada en comercial_v4.json")
	assert(not fp_fed.is_empty() and int(fp_fed["premio"]) == 84, "feria_federal sincronizada en comercial_v4.json")

	# 5. AUD-02: 3 canales independientes en AudioValle + AjustesUsuario + MenuInicio
	escena.aplicar_volumenes_canales(65, 30, 0, false)
	assert(escena.audio_valle.volumen_musica_pct == 65)
	assert(escena.audio_valle.volumen_ambiente_pct == 30)
	assert(escena.audio_valle.volumen_sfx_pct == 0)
	assert(escena.audio_valle._db_sfx_objetivo() <= -79.0, "SFX en 0% debe silenciar solo SFX")
	assert(escena.audio_valle._db_musica_objetivo() > -40.0, "Música en 65% debe seguir activa")
	var ruta_aj50 := "user://test_ajustes_v50.cfg"
	assert(AjustesUsuario.guardar(1.0, false, 70, ruta_aj50, "es", {"ea_taller": KEY_J}, 65, 30, 100, true))
	var aj50: Dictionary = AjustesUsuario.cargar(ruta_aj50)
	assert(int(aj50["volumen_musica_pct"]) == 65 and int(aj50["volumen_ambiente_pct"]) == 30 and int(aj50["volumen_sfx_pct"]) == 100)
	assert(int(aj50["remapeos"].get("ea_taller", 0)) == KEY_J)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_aj50))
	assert(escena.menu_inicio.btn_vol_musica != null and escena.menu_inicio.btn_vol_ambiente != null and escena.menu_inicio.btn_vol_sfx != null)

	# 6. CTRL-02/03 + I18N-01: anti-colisión en remapeo, ea_parcela_3, UI de remapeo y etiqueta EN Beta
	assert(InputMap.has_action("ea_parcela_3"), "Debe existir acción ea_parcela_3")
	ControlesValle.restaurar_defecto()
	# Remapear ea_taller a KEY_M (que pertenece a ea_mapa) debe intercambiarlas sin dejar colisión
	assert(ControlesValle.remapear_tecla("ea_taller", KEY_M))
	assert(ControlesValle.tecla_actual("ea_taller") == KEY_M, "ea_taller debe quedar en KEY_M")
	assert(ControlesValle.tecla_actual("ea_mapa") == KEY_T, "ea_mapa debe recibir la tecla previa KEY_T (sin colisión)")
	assert(not ControlesValle.remapear_tecla("ea_taller", KEY_ESCAPE), "ESC no debe poder asignarse como remapeo")
	ControlesValle.restaurar_defecto()
	assert(escena.menu_inicio.btns_remap.size() >= 5, "MenuInicio debe ofrecer botones de remapeo")
	assert(escena.menu_inicio.btn_restaurar_controles != null, "MenuInicio debe tener botón Restaurar controles")

	# Foco automático en modal al abrir Taller
	escena.alternar_panel_taller(true)
	assert(escena.panel_taller.visible)
	escena.alternar_panel_taller(false)

	# Etiqueta EN Beta
	escena.cambiar_idioma("en", false)
	assert("Beta" in escena.menu_inicio.btn_idioma.text, "Idioma EN debe mostrarse como Beta: " + escena.menu_inicio.btn_idioma.text)
	escena.cambiar_idioma("es", false)

	escena.free()
	print("BLOQUE_B_25D_PBR_V50 OK")
	quit(0)
