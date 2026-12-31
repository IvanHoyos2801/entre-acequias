class_name ClienteHttpD2
extends Node

## Cliente HTTP+JSON ligero para conectar opcionalmente con server/servidor_d2.py.
## Envía comandos idempotentes con token, request_id y expected_revision sin bloquear la partida local.

signal respuesta_recibida(respuesta: Dictionary)

var url_base: String = "https://entre-acequias-d2.onrender.com"
var _http: HTTPRequest
var _ultima_es_salud: bool = false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	_http.request_completed.connect(_al_completar)
	add_child(_http)


func _exit_tree() -> void:
	if _http:
		_http.cancel_request()


func esta_ocupado() -> bool:
	return _http != null and _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED


func _url_normalizada() -> String:
	return url_base.strip_edges().trim_suffix("/")


func enviar_comando(
	token: String,
	request_id: String,
	expected_revision: int,
	action: String,
	args: Dictionary = {}
) -> int:
	if _http == null:
		return ERR_UNCONFIGURED
	if esta_ocupado():
		return ERR_BUSY
	_ultima_es_salud = false
	var payload := {
		"token": token,
		"request_id": request_id,
		"expected_revision": expected_revision,
		"action": action,
		"args": args,
	}
	var headers := PackedStringArray(["Content-Type: application/json"])
	return _http.request(_url_normalizada() + "/comando", headers, HTTPClient.METHOD_POST, JSON.stringify(payload))


func consultar_salud() -> int:
	if _http == null:
		return ERR_UNCONFIGURED
	if esta_ocupado():
		return ERR_BUSY
	_ultima_es_salud = true
	return _http.request(_url_normalizada() + "/salud", PackedStringArray(), HTTPClient.METHOD_GET)


func _al_completar(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var era_salud: bool = _ultima_es_salud
	_ultima_es_salud = false
	if result != HTTPRequest.RESULT_SUCCESS:
		respuesta_recibida.emit({"ok": false, "_es_salud": era_salud, "codigo": "SIN_CONEXION", "mensaje": "Servidor D2 no disponible en %s." % _url_normalizada()})
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response_code != 200:
		if typeof(parsed) == TYPE_DICTIONARY:
			var err_d: Dictionary = parsed
			err_d["ok"] = false
			err_d["_es_salud"] = era_salud
			err_d["http_status"] = response_code
			respuesta_recibida.emit(err_d)
			return
		respuesta_recibida.emit({"ok": false, "_es_salud": era_salud, "http_status": response_code, "codigo": "HTTP_%d" % response_code, "mensaje": "El servidor respondió HTTP %d." % response_code})
		return
	if typeof(parsed) != TYPE_DICTIONARY:
		respuesta_recibida.emit({"ok": false, "_es_salud": era_salud, "codigo": "RESPUESTA_INVALIDA", "mensaje": "Respuesta JSON inválida."})
		return
	if era_salud:
		parsed["_es_salud"] = true
	respuesta_recibida.emit(parsed)
