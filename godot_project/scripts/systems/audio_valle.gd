class_name AudioValle
extends Node

## Gestor profesional de audio ambiental estéreo para Entre Acequias (v3.6.0 · Paisaje Sonoro del Alto Valle):
## - 5 suites ambientales argentinas de 36 s con crossfade suave (1.4 s) entre Menú y Estaciones.
## - Bus dedicado "MusicaValleBus" con AudioEffectLowPassFilter adaptativo (Mañana/Atardecer/Noche/Lluvia).
## - Ducking inteligente (-4.5 dB) durante diálogos ilustrados para lectura íntima.
## - 3 paisajes sonoros estéreo con micro-geografía (Día, Noche con grillos y Lluvia en chapa/acequia) con crossfade.
## - Pool polifónico de 6 canales para 13 SFX multicapa con variación sutil de pitch.
## - Permanece en silencio y sin fugas en modo headless.

const BUS_MUSICA: String = "MusicaValleBus"
const CLAVES_SFX: Array[String] = [
	"sembrar", "moneda", "construir", "clic", "agua", "exito",
	"ave", "lluvia", "cosecha", "dialogo", "pampa", "pagina", "logro",
]
const SFX_CON_VARIACION_PITCH: Array[String] = ["clic", "sembrar", "cosecha", "moneda", "agua", "pampa", "dialogo"]
const NUM_CANALES_SFX: int = 6
const DURACION_CROSSFADE_MUSICA: float = 1.45
const DURACION_CROSSFADE_AMB: float = 1.60

var volumen_pct: int = 70
var volumen_musica_pct: int = 100
var volumen_ambiente_pct: int = 100
var volumen_sfx_pct: int = 100
var estacion_actual: String = "primavera"
var clima_actual: String = "despejado"
var franja_actual: String = "mediodia"
var en_menu: bool = false
var en_dialogo: bool = false
var ambiente_clave_actual: String = "valle_dia"
var cutoff_actual_hz: float = 15000.0

var _reproductor_musica: AudioStreamPlayer
var _reproductor_musica_b: AudioStreamPlayer
var _reproductor_ambiente: AudioStreamPlayer
var _reproductor_ambiente_b: AudioStreamPlayer
var _reproductor_sfx: AudioStreamPlayer
var _pool_sfx: Array[AudioStreamPlayer] = []
var _idx_sfx: int = 0

var _streams_musica: Dictionary = {}
var _stream_menu: AudioStream = null
var _streams_ambiente: Dictionary = {}
var _streams_sfx: Dictionary = {}
var _filtro_lp: AudioEffectLowPassFilter = null
var _tween_fade: Tween = null
var _tween_amb: Tween = null
var _tween_duck: Tween = null
var _tween_lp: Tween = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260360
	_asegurar_bus_musica()

	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.name = "MusicaValleA"
	_reproductor_musica.bus = BUS_MUSICA
	_reproductor_musica.finished.connect(func() -> void: _repetir_en(_reproductor_musica))
	add_child(_reproductor_musica)

	_reproductor_musica_b = AudioStreamPlayer.new()
	_reproductor_musica_b.name = "MusicaValleB"
	_reproductor_musica_b.bus = BUS_MUSICA
	_reproductor_musica_b.volume_db = -80.0
	_reproductor_musica_b.finished.connect(func() -> void: _repetir_en(_reproductor_musica_b))
	add_child(_reproductor_musica_b)

	_reproductor_ambiente = AudioStreamPlayer.new()
	_reproductor_ambiente.name = "AmbienteValleA"
	_reproductor_ambiente.finished.connect(func() -> void: _repetir_en(_reproductor_ambiente))
	add_child(_reproductor_ambiente)

	_reproductor_ambiente_b = AudioStreamPlayer.new()
	_reproductor_ambiente_b.name = "AmbienteValleB"
	_reproductor_ambiente_b.volume_db = -80.0
	_reproductor_ambiente_b.finished.connect(func() -> void: _repetir_en(_reproductor_ambiente_b))
	add_child(_reproductor_ambiente_b)

	for i in range(NUM_CANALES_SFX):
		var p := AudioStreamPlayer.new()
		p.name = "EfectosValle_%d" % i
		add_child(p)
		_pool_sfx.append(p)
	_reproductor_sfx = _pool_sfx[0]

	_stream_menu = _cargar_pista_preferida("musica_valle")
	for est in ["primavera", "verano", "otono", "invierno"]:
		var st_e: AudioStream = _cargar_pista_preferida("musica_%s" % est)
		_streams_musica[est] = st_e if st_e != null else _stream_menu
	_reproductor_musica.stream = _streams_musica.get(estacion_actual, _stream_menu)

	for amb_k in ["valle_dia", "valle_noche", "lluvia"]:
		var st_a: AudioStream = _cargar_pista_preferida("amb_%s" % amb_k)
		if st_a != null:
			_streams_ambiente[amb_k] = st_a
	_reproductor_ambiente.stream = _streams_ambiente.get("valle_dia", null)

	for clave in CLAVES_SFX:
		var ruta: String = "res://assets/audio/sfx_%s.wav" % clave
		if ResourceLoader.exists(ruta):
			_streams_sfx[clave] = load(ruta)

	aplicar_volumen(volumen_pct)
	_actualizar_filtro_adaptativo(true)
	if not _es_headless() and volumen_pct > 0:
		if _reproductor_musica.stream != null:
			_reproductor_musica.play()
		if _reproductor_ambiente.stream != null:
			_reproductor_ambiente.play()


func _cargar_pista_preferida(nombre_base: String) -> AudioStream:
	var r_ogg: String = "res://assets/audio/%s.ogg" % nombre_base
	if ResourceLoader.exists(r_ogg):
		return load(r_ogg)
	var r_wav: String = "res://assets/audio/%s.wav" % nombre_base
	if ResourceLoader.exists(r_wav):
		return load(r_wav)
	return null


func _asegurar_bus_musica() -> void:
	var idx: int = AudioServer.get_bus_index(BUS_MUSICA)
	if idx < 0:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_MUSICA)
		AudioServer.set_bus_send(idx, "Master")
	_filtro_lp = null
	for ei in range(AudioServer.get_bus_effect_count(idx)):
		var ef := AudioServer.get_bus_effect(idx, ei)
		if ef is AudioEffectLowPassFilter:
			_filtro_lp = ef
			break
	if _filtro_lp == null:
		_filtro_lp = AudioEffectLowPassFilter.new()
		_filtro_lp.cutoff_hz = 15000.0
		_filtro_lp.resonance = 0.55
		AudioServer.add_bus_effect(idx, _filtro_lp)


func _exit_tree() -> void:
	for tw in [_tween_fade, _tween_amb, _tween_duck, _tween_lp]:
		if tw and tw.is_valid():
			tw.kill()
	for p in [_reproductor_musica, _reproductor_musica_b, _reproductor_ambiente, _reproductor_ambiente_b]:
		if p:
			p.stop()
			p.stream = null
	for ps in _pool_sfx:
		if ps:
			ps.stop()
			ps.stream = null
	_pool_sfx.clear()
	_streams_musica.clear()
	_streams_ambiente.clear()
	_streams_sfx.clear()


func _es_headless() -> bool:
	return OS.has_feature("headless") or DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"


func _db_musica_objetivo() -> float:
	if volumen_pct <= 0 or volumen_musica_pct <= 0:
		return -80.0
	var lin: float = (float(volumen_pct) / 100.0) * (float(volumen_musica_pct) / 100.0)
	var base_db: float = linear_to_db(lin * 0.46)
	if en_dialogo:
		base_db -= 4.5
	return base_db


func _db_ambiente_objetivo() -> float:
	if volumen_pct <= 0 or volumen_ambiente_pct <= 0:
		return -80.0
	var lin: float = (float(volumen_pct) / 100.0) * (float(volumen_ambiente_pct) / 100.0)
	var factor: float = 0.30 if ambiente_clave_actual == "lluvia" else (0.24 if ambiente_clave_actual == "valle_noche" else 0.22)
	return linear_to_db(lin * factor)


func _db_sfx_objetivo() -> float:
	if volumen_pct <= 0 or volumen_sfx_pct <= 0:
		return -80.0
	var lin: float = (float(volumen_pct) / 100.0) * (float(volumen_sfx_pct) / 100.0)
	return linear_to_db(lin * 0.80)


func _cutoff_objetivo_hz() -> float:
	if clima_actual == "lluvia":
		return 3400.0
	match franja_actual:
		"noche":
			return 2800.0
		"atardecer":
			return 7600.0
		_:
			return 15000.0


func _actualizar_filtro_adaptativo(instantaneo: bool = false) -> void:
	var meta: float = _cutoff_objetivo_hz()
	cutoff_actual_hz = meta
	if _filtro_lp == null:
		return
	if instantaneo or _es_headless() or not is_inside_tree():
		_filtro_lp.cutoff_hz = meta
		return
	if _tween_lp and _tween_lp.is_valid():
		_tween_lp.kill()
	_tween_lp = create_tween()
	_tween_lp.tween_property(_filtro_lp, "cutoff_hz", meta, 1.2).set_ease(Tween.EASE_IN_OUT)


func _clave_ambiente_deseada() -> String:
	if clima_actual == "lluvia":
		return "lluvia"
	if franja_actual == "noche":
		return "valle_noche"
	return "valle_dia"


func _sincronizar_ambiente() -> void:
	var deseada: String = _clave_ambiente_deseada()
	var st_amb: AudioStream = _streams_ambiente.get(deseada, _streams_ambiente.get("valle_dia", null))
	if st_amb == null or _reproductor_ambiente == null:
		return
	if deseada == ambiente_clave_actual and _reproductor_ambiente.stream == st_amb:
		_reproductor_ambiente.volume_db = _db_ambiente_objetivo()
		return
	ambiente_clave_actual = deseada
	if _es_headless() or volumen_pct <= 0 or not is_inside_tree():
		_reproductor_ambiente.stop()
		_reproductor_ambiente.stream = st_amb
		return
	if _tween_amb and _tween_amb.is_valid():
		_tween_amb.kill()
	var sal: AudioStreamPlayer = _reproductor_ambiente
	var ent: AudioStreamPlayer = _reproductor_ambiente_b
	_reproductor_ambiente = ent
	_reproductor_ambiente_b = sal

	ent.stop()
	ent.stream = st_amb
	ent.volume_db = -42.0
	ent.play()

	var db_m: float = _db_ambiente_objetivo()
	_tween_amb = create_tween()
	_tween_amb.set_parallel(true)
	_tween_amb.tween_property(ent, "volume_db", db_m, DURACION_CROSSFADE_AMB).set_ease(Tween.EASE_OUT)
	_tween_amb.tween_property(sal, "volume_db", -50.0, DURACION_CROSSFADE_AMB).set_ease(Tween.EASE_IN)
	_tween_amb.chain().tween_callback(func() -> void:
		if is_instance_valid(sal):
			sal.stop()
	)


func _transicionar_musica_a(nuevo: AudioStream) -> void:
	if nuevo == null or _reproductor_musica == null:
		return
	if _reproductor_musica.stream == nuevo:
		if not _es_headless() and volumen_pct > 0 and not _reproductor_musica.playing:
			_reproductor_musica.play()
		return
	if _es_headless() or volumen_pct <= 0 or not is_inside_tree():
		_reproductor_musica.stop()
		_reproductor_musica.stream = nuevo
		return
	if _tween_fade and _tween_fade.is_valid():
		_tween_fade.kill()
	var saliente: AudioStreamPlayer = _reproductor_musica
	var entrante: AudioStreamPlayer = _reproductor_musica_b
	_reproductor_musica = entrante
	_reproductor_musica_b = saliente

	entrante.stop()
	entrante.stream = nuevo
	entrante.volume_db = -42.0
	entrante.play()

	var db_meta: float = _db_musica_objetivo()
	_tween_fade = create_tween()
	_tween_fade.set_parallel(true)
	_tween_fade.tween_property(entrante, "volume_db", db_meta, DURACION_CROSSFADE_MUSICA).set_ease(Tween.EASE_OUT)
	_tween_fade.tween_property(saliente, "volume_db", -50.0, DURACION_CROSSFADE_MUSICA).set_ease(Tween.EASE_IN)
	_tween_fade.chain().tween_callback(func() -> void:
		if is_instance_valid(saliente):
			saliente.stop()
	)


func cambiar_modo_menu(activo: bool) -> void:
	if en_menu == activo:
		return
	en_menu = activo
	var destino: AudioStream = _stream_menu if en_menu else _streams_musica.get(estacion_actual, _stream_menu)
	_transicionar_musica_a(destino)


func cambiar_estacion(estacion: String) -> void:
	if not _streams_musica.has(estacion) or estacion == estacion_actual:
		return
	estacion_actual = estacion
	if not en_menu:
		_transicionar_musica_a(_streams_musica.get(estacion, _stream_menu))


func cambiar_clima(clima: String) -> void:
	if clima == clima_actual:
		return
	clima_actual = clima
	_sincronizar_ambiente()
	_actualizar_filtro_adaptativo()


func cambiar_franja_horaria(franja: String) -> void:
	if franja == franja_actual:
		return
	franja_actual = franja
	_sincronizar_ambiente()
	_actualizar_filtro_adaptativo()


func establecer_ducking_dialogo(activo: bool) -> void:
	if en_dialogo == activo:
		return
	en_dialogo = activo
	if _reproductor_musica == null or volumen_pct <= 0:
		return
	var meta: float = _db_musica_objetivo()
	if _es_headless() or not is_inside_tree():
		_reproductor_musica.volume_db = meta
		return
	if _tween_duck and _tween_duck.is_valid():
		_tween_duck.kill()
	_tween_duck = create_tween()
	_tween_duck.tween_property(_reproductor_musica, "volume_db", meta, 0.38).set_ease(Tween.EASE_OUT)


func aplicar_volumenes_canales(musica_pct: int, ambiente_pct: int, sfx_pct: int) -> void:
	volumen_musica_pct = clampi(musica_pct, 0, 100)
	volumen_ambiente_pct = clampi(ambiente_pct, 0, 100)
	volumen_sfx_pct = clampi(sfx_pct, 0, 100)
	aplicar_volumen(volumen_pct)


func aplicar_volumen(porcentaje: int) -> void:
	volumen_pct = clampi(porcentaje, 0, 100)
	if volumen_pct == 0:
		for tw in [_tween_fade, _tween_amb, _tween_duck]:
			if tw and tw.is_valid():
				tw.kill()
		for p in [_reproductor_musica, _reproductor_musica_b, _reproductor_ambiente, _reproductor_ambiente_b]:
			if p:
				p.volume_db = -80.0
				if p.playing:
					p.stop()
		for ps in _pool_sfx:
			if ps:
				ps.volume_db = -80.0
	else:
		# v4.9.0 (AUD-01) + v5.0.0 (AUD-02): cancelar crossfades y respetar canales independientes
		for tw_act in [_tween_fade, _tween_amb, _tween_duck]:
			if tw_act and tw_act.is_valid():
				tw_act.kill()
		if _reproductor_musica_b:
			_reproductor_musica_b.stop()
			_reproductor_musica_b.volume_db = -80.0
		if _reproductor_ambiente_b:
			_reproductor_ambiente_b.stop()
			_reproductor_ambiente_b.volume_db = -80.0
		if _reproductor_musica:
			_reproductor_musica.volume_db = _db_musica_objetivo()
			if volumen_musica_pct <= 0:
				_reproductor_musica.stop()
			elif not _es_headless() and _reproductor_musica.stream != null and not _reproductor_musica.playing:
				_reproductor_musica.play()
		if _reproductor_ambiente:
			_reproductor_ambiente.volume_db = _db_ambiente_objetivo()
			if volumen_ambiente_pct <= 0:
				_reproductor_ambiente.stop()
			elif not _es_headless() and _reproductor_ambiente.stream != null and not _reproductor_ambiente.playing:
				_reproductor_ambiente.play()
		var db_s: float = _db_sfx_objetivo()
		for ps in _pool_sfx:
			if ps:
				ps.volume_db = db_s


func reproducir_sfx(clave: String) -> void:
	if _es_headless() or volumen_pct <= 0 or volumen_sfx_pct <= 0 or _pool_sfx.is_empty():
		return
	var st: AudioStream = _streams_sfx.get(clave, null)
	if st == null:
		return
	var canal: AudioStreamPlayer = null
	for i in range(_pool_sfx.size()):
		var cand: AudioStreamPlayer = _pool_sfx[(_idx_sfx + i) % _pool_sfx.size()]
		if not cand.playing:
			canal = cand
			_idx_sfx = (_idx_sfx + i + 1) % _pool_sfx.size()
			break
	if canal == null:
		canal = _pool_sfx[_idx_sfx]
		_idx_sfx = (_idx_sfx + 1) % _pool_sfx.size()
	canal.stream = st
	canal.volume_db = _db_sfx_objetivo()
	if SFX_CON_VARIACION_PITCH.has(clave):
		canal.pitch_scale = _rng.randf_range(0.96, 1.04)
	else:
		canal.pitch_scale = 1.0
	canal.play()


func tiene_recursos_cargados() -> bool:
	return (
		_reproductor_musica != null
		and _reproductor_musica.stream != null
		and _streams_sfx.size() >= 13
		and _streams_musica.size() == 4
		and _streams_ambiente.size() >= 3
	)


func _repetir_en(reproductor: AudioStreamPlayer) -> void:
	if _es_headless() or volumen_pct <= 0 or reproductor == null or reproductor.stream == null:
		return
	if reproductor == _reproductor_musica or reproductor == _reproductor_ambiente:
		reproductor.play()
