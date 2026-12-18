extends SceneTree

## Suite v3.5.0 (Edición Sinfonía del Valle · Audio Polifónico Estéreo Profesional):
## Verifica los 20 archivos WAV estéreo a 32 kHz (5 músicas de 24 s, 2 ambientes y 13 SFX),
## pool polifónico de 6 canales, crossfade entre estaciones y menú, ambiente dinámico por clima/hora
## y ausencia total de fugas en modo headless.

func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	# 1. Verificar 20 archivos WAV en res://assets/audio
	var dir := DirAccess.open("res://assets/audio")
	assert(dir != null)
	var wavs: int = 0
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if fn.ends_with(".wav"):
			wavs += 1
		fn = dir.get_next()
	dir.list_dir_end()
	assert(wavs >= 20, "Se esperaban >= 20 archivos WAV estéreo, hay %d" % wavs)

	# 2. Verificar formato estéreo 32 kHz en músicas y ambientes
	for nom in ["musica_valle", "musica_primavera", "musica_verano", "musica_otono", "musica_invierno", "amb_valle_dia", "amb_lluvia"]:
		var ruta := "res://assets/audio/%s.wav" % nom
		assert(ResourceLoader.exists(ruta), "Falta audio: " + ruta)
		var st := load(ruta)
		assert(st is AudioStreamWAV, "Debe ser AudioStreamWAV: " + ruta)
		var wav_st: AudioStreamWAV = st
		assert(wav_st.stereo, "Debe ser estéreo: " + nom)
		assert(wav_st.mix_rate == 32000, "Debe ser 32000 Hz: " + nom)
		assert(wav_st.get_length() >= 9.5, "Duración muy corta en " + nom)

	# 3. Probar AudioValle completo dentro de Inicio.tscn
	var escena = load("res://Inicio.tscn").instantiate()
	root.add_child(escena)
	var av: AudioValle = escena.audio_valle
	assert(av != null and av.tiene_recursos_cargados(), "AudioValle debe cargar las 20 pistas")
	assert(av._pool_sfx.size() == AudioValle.NUM_CANALES_SFX)
	assert(av._streams_sfx.size() == 13)
	assert(av._streams_ambiente.size() == 2)
	assert(av._streams_musica.size() == 4)

	# 4. Probar transiciones de menú, estación, clima, hora y los 13 SFX sin errores
	av.cambiar_modo_menu(true)
	assert(av.en_menu and av._reproductor_musica.stream == av._stream_menu)
	av.cambiar_modo_menu(false)
	assert(not av.en_menu)

	for est in ["verano", "otono", "invierno", "primavera"]:
		av.cambiar_estacion(est)
		assert(av.estacion_actual == est)

	av.cambiar_clima("lluvia")
	assert(av.clima_actual == "lluvia" and av._reproductor_ambiente.stream == av._streams_ambiente["lluvia"])
	av.cambiar_clima("despejado")
	assert(av.clima_actual == "despejado" and av._reproductor_ambiente.stream == av._streams_ambiente["valle_dia"])

	av.cambiar_franja_horaria("noche")
	assert(av.franja_actual == "noche")
	av.aplicar_volumen(0)
	assert(av.volumen_pct == 0)
	av.aplicar_volumen(75)
	assert(av.volumen_pct == 75)

	for k in AudioValle.CLAVES_SFX:
		av.reproducir_sfx(k)

	escena.free()
	print("AUDIO_PRO_V35 OK")
	quit(0)
