extends SceneTree


func _initialize() -> void:
	# Validar PanelConectado con botón Probar conexión (GET /salud) y cliente HTTP Web-ready
	var esc: PackedScene = load("res://Inicio.tscn")
	assert(esc != null, "No se pudo cargar Inicio.tscn")
	var raiz: Node = esc.instantiate()
	root.add_child(raiz)
	await process_frame

	var pc: PanelConectado = raiz.panel_conectado
	assert(pc != null, "PanelConectado debe existir")
	assert(pc._btn_probar != null and pc._btn_probar.name == "BtnProbarD2", "Debe existir botón Probar conexión en PanelConectado")
	assert(not pc._btn_probar.visible, "Botón Probar conexión debe ocultarse en modo Local")

	pc.configurar_modo_remoto(true, "https://entre-acequias-d2.onrender.com")
	assert(pc._btn_probar.visible, "Botón Probar conexión debe mostrarse en modo HTTP")
	assert(pc.cliente_http.url_base == "https://entre-acequias-d2.onrender.com", "URL HTTPS debe configurarse limpia sin barra final")

	# Simular respuesta de /salud con CORS Web OK y sin conexión
	pc._al_recibir_http({"ok": true, "_es_salud": true, "version": "1.1.0", "cuentas": 3, "cors": true})
	assert(pc._lbl_log.text.contains("Conexión OK") and pc._lbl_log.text.contains("CORS Web OK"), "Log debe confirmar CORS Web OK")

	pc._al_recibir_http({"ok": false, "_es_salud": true, "codigo": "SIN_CONEXION"})
	assert(pc._lbl_log.text.contains("Sin respuesta"), "Log debe avisar claramente cuando no responde /salud")

	pc.configurar_modo_remoto(false)
	assert(not pc._btn_probar.visible, "Al volver a Local debe ocultarse Probar conexión")

	raiz.queue_free()
	await process_frame
	print("LANZAMIENTO_V27 OK")
	quit(0)
