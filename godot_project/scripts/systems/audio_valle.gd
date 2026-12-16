class_name AudioValle
extends Node

## Gestor de paisaje sonoro rural (guitarra criolla por estación + acequia + efectos táctiles).
## Respeta volumen configurable (0..100 %) y permanece en silencio y sin fugas en modo headless.

var volumen_pct: int = 70
var estacion_actual: String = "primavera"
var _reproductor_musica: AudioStreamPlayer
var _reproductor_sfx: AudioStreamPlayer
var _streams_musica: Dictionary = {}
var _streams_sfx: Dictionary = {}


func _ready() -> void:
	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.name = "MusicaValle"
	_reproductor_musica.finished.connect(_repetir_musica)
	add_child(_reproductor_musica)

	_reproductor_sfx = AudioStreamPlayer.new()
	_reproductor_sfx.name = "EfectosValle"
	add_child(_reproductor_sfx)

	var base_st: AudioStream = load("res://assets/audio/musica_valle.wav") if ResourceLoader.exists("res://assets/audio/musica_valle.wav") else null
	for est in ["primavera", "verano", "otono", "invierno"]:
		var r_est: String = "res://assets/audio/musica_%s.wav" % est
		_streams_musica[est] = load(r_est) if ResourceLoader.exists(r_est) else base_st
	_reproductor_musica.stream = _streams_musica.get(estacion_actual, base_st)

	for clave in ["sembrar", "moneda", "construir", "clic", "agua", "exito", "ave", "lluvia"]:
		var ruta: String = "res://assets/audio/sfx_%s.wav" % clave
		if ResourceLoader.exists(ruta):
			_streams_sfx[clave] = load(ruta)

	aplicar_volumen(volumen_pct)
	if not _es_headless() and _reproductor_musica.stream != null and volumen_pct > 0:
		_reproductor_musica.play()


func _exit_tree() -> void:
	if _reproductor_musica:
		_reproductor_musica.stop()
		_reproductor_musica.stream = null
	if _reproductor_sfx:
		_reproductor_sfx.stop()
		_reproductor_sfx.stream = null
	_streams_musica.clear()
	_streams_sfx.clear()


func _es_headless() -> bool:
	return OS.has_feature("headless") or DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"


func cambiar_estacion(estacion: String) -> void:
	if not _streams_musica.has(estacion) or estacion == estacion_actual:
		return
	estacion_actual = estacion
	var nuevo: AudioStream = _streams_musica.get(estacion, null)
	if nuevo == null or _reproductor_musica == null:
		return
	_reproductor_musica.stop()
	_reproductor_musica.stream = nuevo
	if not _es_headless() and volumen_pct > 0:
		_reproductor_musica.play()


func aplicar_volumen(porcentaje: int) -> void:
	volumen_pct = clampi(porcentaje, 0, 100)
	if volumen_pct == 0:
		_reproductor_musica.volume_db = -80.0
		_reproductor_sfx.volume_db = -80.0
		if _reproductor_musica.playing:
			_reproductor_musica.stop()
	else:
		var lin: float = float(volumen_pct) / 100.0
		_reproductor_musica.volume_db = linear_to_db(lin * 0.45)
		_reproductor_sfx.volume_db = linear_to_db(lin * 0.85)
		if not _es_headless() and _reproductor_musica.stream != null and not _reproductor_musica.playing:
			_reproductor_musica.play()


func reproducir_sfx(clave: String) -> void:
	if _es_headless() or volumen_pct <= 0:
		return
	var st: AudioStream = _streams_sfx.get(clave, null)
	if st != null:
		_reproductor_sfx.stream = st
		_reproductor_sfx.play()


func tiene_recursos_cargados() -> bool:
	return _reproductor_musica.stream != null and _streams_sfx.size() >= 6 and _streams_musica.size() == 4


func _repetir_musica() -> void:
	if not _es_headless() and volumen_pct > 0 and _reproductor_musica.stream != null:
		_reproductor_musica.play()
