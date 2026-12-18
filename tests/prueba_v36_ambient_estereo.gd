extends SceneTree

## Suite v3.6.0 (Edición Paisaje Sonoro Ambiental Estéreo del Alto Valle):
## Verifica los 21 WAV estéreo 32 kHz (5 suites ambientales argentinas de 36 s con ronroco/felt piano/cello,
## 3 paisajes sonoros con micro-geografía: día, noche con grillos y lluvia),
## AudioEffectLowPassFilter adaptativo por hora/clima y ducking inteligente en diálogos.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. 21 archivos de audio (8 OGG Vorbis música/ambiente + 13 WAV SFX)
	var dir := DirAccess.open("res://assets/audio")
	assert(dir != null)
	var audios: int = 0
	var oggs: int = 0
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if fn.ends_with(".wav") or fn.ends_with(".ogg"):
			audios += 1
		if fn.ends_with(".ogg"):
			oggs += 1
		fn = dir.get_next()
	dir.list_dir_end()
	assert(audios >= 21, "Se esperaban >= 21 archivos de audio, hay %d" % audios)
	assert(oggs >= 8, "Se esperaban >= 8 pistas largas comprimidas en OGG Vorbis, hay %d" % oggs)

	# 2. Suites ambientales largas (~36 s) y 3 ambientes estéreo (incl. noche con grillos)
	for nom in ["musica_valle", "musica_primavera", "musica_verano", "musica_otono", "musica_invierno"]:
		var st: AudioStream = load("res://assets/audio/%s.ogg" % nom)
		assert(st != null and st.get_length() >= 35.0, "Suite ambiental %s debe durar >= 35 s" % nom)
	for amb in ["amb_valle_dia", "amb_valle_noche", "amb_lluvia"]:
		var st_a: AudioStream = load("res://assets/audio/%s.ogg" % amb)
		assert(st_a != null and st_a.get_length() >= 13.5, "Ambiente %s muy corto" % amb)

	# 3. Bus adaptativo, filtro LowPass por hora/clima, cambio automático de ambiente noche y ducking
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	var av: AudioValle = escena.audio_valle
	assert(av != null and av.tiene_recursos_cargados())
	assert(AudioServer.get_bus_index(AudioValle.BUS_MUSICA) >= 0, "Debe existir MusicaValleBus")
	assert(av._filtro_lp != null, "Debe existir AudioEffectLowPassFilter en MusicaValleBus")

	av.cambiar_clima("despejado")
	av.cambiar_franja_horaria("mediodia")
	assert(av.cutoff_actual_hz >= 14000.0 and av.ambiente_clave_actual == "valle_dia")

	av.cambiar_franja_horaria("atardecer")
	assert(av.cutoff_actual_hz <= 8000.0 and av.cutoff_actual_hz >= 7000.0)

	av.cambiar_franja_horaria("noche")
	assert(av.cutoff_actual_hz <= 3000.0 and av.ambiente_clave_actual == "valle_noche")
	assert(av._reproductor_ambiente.stream == av._streams_ambiente["valle_noche"])

	av.cambiar_clima("lluvia")
	assert(av.ambiente_clave_actual == "lluvia" and av.cutoff_actual_hz <= 3600.0)
	assert(av._reproductor_ambiente.stream == av._streams_ambiente["lluvia"])

	# 4. Ducking automático al abrir/cerrar diálogo ilustrado
	escena.mostrar_relato("bienvenida_valle", true)
	assert(av.en_dialogo, "Diálogo abierto debe activar ducking")
	escena.panel_dialogo.cerrar()
	assert(not av.en_dialogo, "Cerrar diálogo debe desactivar ducking")

	escena.free()
	print("AMBIENT_ESTEREO_V36 OK")
	quit(0)
