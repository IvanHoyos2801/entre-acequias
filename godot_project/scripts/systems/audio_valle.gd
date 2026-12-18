class_name AudioValle
extends Node

## Gestor profesional de audio estéreo para Entre Acequias (v3.5.0 · Sinfonía del Valle):
## - Doble canal de música polifónica con crossfade suave entre estaciones y menú.
## - Capa dedicada de paisaje sonoro natural (acequia/aves de día y lluvia mansa) modulada por clima/hora.
## - Pool polifónico de 6 canales para 13 SFX multicapa con micro-variación orgánica de pitch.
## - Permanece en silencio y sin fugas en modo headless.

const CLAVES_SFX: Array[String] = [
	"sembrar", "moneda", "construir", "clic", "agua", "exito",
	"ave", "lluvia", "cosecha", "dialogo", "pampa", "pagina", "logro",
]
const SFX_CON_VARIACION_PITCH: Array[String] = ["clic", "sembrar", "cosecha", "moneda", "agua", "pampa", "dialogo"]
const NUM_CANALES_SFX: int = 6
const DURACION_CROSSFADE: float = 1.25

var volumen_pct: int = 70
var estacion_actual: String = "primavera"
var clima_actual: String = "despejado"
var franja_actual: String = "mediodia"
var en_menu: bool = false

var _reproductor_musica: AudioStreamPlayer
var _reproductor_musica_b: AudioStreamPlayer
var _reproductor_ambiente: AudioStreamPlayer
var _reproductor_sfx: AudioStreamPlayer
var _pool_sfx: Array[AudioStreamPlayer] = []
var _idx_sfx: int = 0

var _streams_musica: Dictionary = {}
var _stream_menu: AudioStream = null
var _streams_ambiente: Dictionary = {}
var _streams_sfx: Dictionary = {}
var _tween_fade: Tween = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260350

	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.name = "MusicaValleA"
	_reproductor_musica.finished.connect(func() -> void: _repetir_en(_reproductor_musica))
	add_child(_reproductor_musica)

	_reproductor_musica_b = AudioStreamPlayer.new()
	_reproductor_musica_b.name = "MusicaValleB"
	_reproductor_musica_b.volume_db = -80.0
	_reproductor_musica_b.finished.connect(func() -> void: _repetir_en(_reproductor_musica_b))
	add_child(_reproductor_musica_b)

	_reproductor_ambiente = AudioStreamPlayer.new()
	_reproductor_ambiente.name = "AmbienteValle"
	_reproductor_ambiente.finished.connect(func() -> void: _repetir_en(_reproductor_ambiente))
	add_child(_reproductor_ambiente)

	for i in range(NUM_CANALES_SFX):
		var p := AudioStreamPlayer.new()
		p.name = "EfectosValle_%d" % i
		add_child(p)
		_pool_sfx.append(p)
	_reproductor_sfx = _pool_sfx[0]

	_stream_menu = load("res://assets/audio/musica_valle.wav") if ResourceLoader.exists("res://assets/audio/musica_valle.wav") else null
	for est in ["primavera", "verano", "otono", "invierno"]:
		var r_est: String = "res://assets/audio/musica_%s.wav" % est
		_streams_musica[est] = load(r_est) if ResourceLoader.exists(r_est) else _stream_menu
	_reproductor_musica.stream = _streams_musica.get(estacion_actual, _stream_menu)

	for amb_k in ["valle_dia", "lluvia"]:
		var r_amb: String = "res://assets/audio/amb_%s.wav" % amb_k
		if ResourceLoader.exists(r_amb):
			_streams_ambiente[amb_k] = load(r_amb)
	_reproductor_ambiente.stream = _streams_ambiente.get("valle_dia", null)

	for clave in CLAVES_SFX:
		var ruta: String = "res://assets/audio/sfx_%s.wav" % clave
		if ResourceLoader.exists(ruta):
			_streams_sfx[clave] = load(ruta)

	aplicar_volumen(volumen_pct)
	if not _es_headless() and volumen_pct > 0:
		if _reproductor_musica.stream != null:
			_reproductor_musica.play()
		if _reproductor_ambiente.stream != null:
			_reproductor_ambiente.play()


func _exit_tree() -> void:
	if _tween_fade and _tween_fade.is_valid():
		_tween_fade.kill()
	for p in [_reproductor_musica, _reproductor_musica_b, _reproductor_ambiente]:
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
	if volumen_pct <= 0:
		return -80.0
	var lin: float = float(volumen_pct) / 100.0
	return linear_to_db(lin * 0.44)


func _db_ambiente_objetivo() -> float:
	if volumen_pct <= 0:
		return -80.0
	var lin: float = float(volumen_pct) / 100.0
	var factor_clima: float = 0.28 if clima_actual == "lluvia" else 0.16
	if franja_actual == "noche" and clima_actual != "lluvia":
		factor_clima *= 0.65
	return linear_to_db(lin * factor_clima)


func _db_sfx_objetivo() -> float:
	if volumen_pct <= 0:
		return -80.0
	var lin: float = float(volumen_pct) / 100.0
	return linear_to_db(lin * 0.82)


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
	# Intercambiar reproductor entrante y saliente para crossfade sin saltos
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
	_tween_fade.tween_property(entrante, "volume_db", db_meta, DURACION_CROSSFADE).set_ease(Tween.EASE_OUT)
	_tween_fade.tween_property(saliente, "volume_db", -50.0, DURACION_CROSSFADE).set_ease(Tween.EASE_IN)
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
	if _reproductor_ambiente == null:
		return
	var clave_amb: String = "lluvia" if clima_actual == "lluvia" else "valle_dia"
	var st_amb: AudioStream = _streams_ambiente.get(clave_amb, null)
	if st_amb != null and _reproductor_ambiente.stream != st_amb:
		_reproductor_ambiente.stop()
		_reproductor_ambiente.stream = st_amb
		if not _es_headless() and volumen_pct > 0:
			_reproductor_ambiente.play()
	_reproductor_ambiente.volume_db = _db_ambiente_objetivo()


func cambiar_franja_horaria(franja: String) -> void:
	if franja == franja_actual:
		return
	franja_actual = franja
	if _reproductor_ambiente != null:
		_reproductor_ambiente.volume_db = _db_ambiente_objetivo()


func aplicar_volumen(porcentaje: int) -> void:
	volumen_pct = clampi(porcentaje, 0, 100)
	if volumen_pct == 0:
		if _tween_fade and _tween_fade.is_valid():
			_tween_fade.kill()
		for p in [_reproductor_musica, _reproductor_musica_b, _reproductor_ambiente]:
			if p:
				p.volume_db = -80.0
				if p.playing:
					p.stop()
		for ps in _pool_sfx:
			if ps:
				ps.volume_db = -80.0
	else:
		if _reproductor_musica:
			_reproductor_musica.volume_db = _db_musica_objetivo()
			if not _es_headless() and _reproductor_musica.stream != null and not _reproductor_musica.playing:
				_reproductor_musica.play()
		if _reproductor_ambiente:
			_reproductor_ambiente.volume_db = _db_ambiente_objetivo()
			if not _es_headless() and _reproductor_ambiente.stream != null and not _reproductor_ambiente.playing:
				_reproductor_ambiente.play()
		var db_s: float = _db_sfx_objetivo()
		for ps in _pool_sfx:
			if ps:
				ps.volume_db = db_s


func reproducir_sfx(clave: String) -> void:
	if _es_headless() or volumen_pct <= 0 or _pool_sfx.is_empty():
		return
	var st: AudioStream = _streams_sfx.get(clave, null)
	if st == null:
		return
	# Seleccionar canal libre o rotar en round-robin para polifonía limpia sin cortes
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
		and _streams_ambiente.size() >= 2
	)


func _repetir_en(reproductor: AudioStreamPlayer) -> void:
	if _es_headless() or volumen_pct <= 0 or reproductor == null or reproductor.stream == null:
		return
	if reproductor == _reproductor_musica or reproductor == _reproductor_ambiente:
		reproductor.play()
