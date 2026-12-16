class_name SistemaFauna
extends RefCounted

## Fauna silvestre observable para la Libreta de campo y cartel editable de la chacra (GDD §18).
## Regla estricta del GDD §18: la fauna silvestre es solo observación para la libreta de campo,
## sin captura ni producción económica.

const NOMBRE_CHACRA_DEFECTO: String = "Chacra La Vuelta"
const MAX_LARGO_NOMBRE_CHACRA: int = 28

const ESPECIES: Array[Dictionary] = [
	{
		"id": "tero",
		"nombre": "Tero del camino",
		"celda": Vector2i(1, 9),
		"zona": "Camino de ripio",
		"nota": "Protesta cerca del camino de entrada y avisa antes que nadie cuando se acerca una visita.",
	},
	{
		"id": "hornero",
		"nombre": "Pareja de horneros",
		"celda": Vector2i(10, 2),
		"zona": "Poste junto a la acequia",
		"nota": "Arman su nido de barro y paja sobre el poste esquinero mirando al sol de la mañana.",
	},
	{
		"id": "choique",
		"nombre": "Choiques en la barda",
		"celda": Vector2i(11, 9),
		"zona": "Borde del monte seco",
		"nota": "Asoman a distancia entre las jarillas de la barda patagónica. Observación pura, sin captura.",
	},
]


static func normalizar_nombre_chacra(raw: String) -> String:
	var limpio: String = raw.replace("\n", " ").replace("\r", " ").strip_edges()
	while limpio.contains("  "):
		limpio = limpio.replace("  ", " ")
	if limpio.length() > MAX_LARGO_NOMBRE_CHACRA:
		limpio = limpio.substr(0, MAX_LARGO_NOMBRE_CHACRA).strip_edges()
	if limpio.is_empty():
		return NOMBRE_CHACRA_DEFECTO
	return limpio


static func obtener_especie(especie_id: String) -> Dictionary:
	for e in ESPECIES:
		if str(e["id"]) == especie_id:
			return e
	return {}


static func especie_en_celda(celda: Vector2i) -> Dictionary:
	for e in ESPECIES:
		if (e["celda"] as Vector2i) == celda:
			return e
	return {}


static func validar_libreta(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "libreta_fauna debe ser diccionario"}
	var limpio: Dictionary = {}
	for k in raw:
		var id_str: String = str(k)
		if obtener_especie(id_str).is_empty():
			return {"ok": false, "datos": {}, "error": "especie de fauna desconocida: %s" % id_str}
		if typeof(raw[k]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "libreta_fauna.%s debe ser booleano" % id_str}
		if bool(raw[k]):
			limpio[id_str] = true
	return {"ok": true, "datos": limpio, "error": ""}


static func contar_avistados(libreta: Dictionary) -> int:
	var n: int = 0
	for e in ESPECIES:
		if bool(libreta.get(str(e["id"]), false)):
			n += 1
	return n


static func resumen_libreta(libreta: Dictionary) -> String:
	var total: int = ESPECIES.size()
	var n: int = contar_avistados(libreta)
	var items: Array[String] = []
	for e in ESPECIES:
		var eid: String = str(e["id"])
		var ok: bool = bool(libreta.get(eid, false))
		var pref: String = "✓" if ok else "○"
		items.append("%s %s (%s)" % [pref, str(e["nombre"]), str(e["zona"])])
	return "LIBRETA DE CAMPO · FAUNA SILVESTRE (%d/%d) — sin captura:\n%s" % [n, total, "  ·  ".join(items)]
