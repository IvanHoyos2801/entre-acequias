class_name SistemaCria
extends RefCounted

## Gestión de cría y recambio del plantel avícola (EA-018).
## Contrato: specifications/breeding.md y documentation/01-GDD.md (§23).
## - Ampliación de gallinero: 3 -> 6 plazas por $R 80.
## - Ciclo de cría: reservar plaza + huevo fértil ($R 6) + 4 trigos + 2 agua.
##   Fase 1: incubación 8 h (28800 s) -> libera incubadora y conserva reserva_id.
##   Fase 2: recría 16 h (57600 s) -> incorpora 1 ponedora adulta (24 h totales).
## - Sin repetición autónoma y sin ofrecer plazas de cría en remate.

const COSTO_AMPLIACION_PLAZAS: int = 80
const COSTO_HUEVO_FERTIL: int = 6
const COSTO_ADULTA_FERIA: int = 22
const TRIGO_CRIA: int = 4
const AGUA_CRIA: int = 2
const SEG_INCUBACION: int = 28800 # 8 horas
const SEG_RECRIA: int = 57600     # 16 horas
const PLAZAS_BASE: int = 3
const PLAZAS_AMPLIADO: int = 6


static func estado_inicial() -> Dictionary:
	return {
		"ampliado": false,
		"plazas_max": PLAZAS_BASE,
		"adultas": PLAZAS_BASE,
		"ciclos": [], # [{"reserva_id": int, "fase": "incubando"|"criando", "inicio": int, "fin_fase": int, "rematable": false}]
	}


static func plazas_libres(estado_cria: Dictionary) -> int:
	var ocupadas: int = int(estado_cria.get("adultas", PLAZAS_BASE)) + (estado_cria.get("ciclos", []) as Array).size()
	return maxi(0, int(estado_cria.get("plazas_max", PLAZAS_BASE)) - ocupadas)


static func incubadora_libre(estado_cria: Dictionary) -> bool:
	for ciclo in estado_cria.get("ciclos", []):
		if str(ciclo.get("fase", "")) == "incubando":
			return false
	return true


static func puede_ofrecer_en_remate(estado_cria: Dictionary, reserva_id: int) -> bool:
	# Una plaza de cría nunca puede ofrecerse en remate (specifications/breeding.md).
	for ciclo in estado_cria.get("ciclos", []):
		if int(ciclo.get("reserva_id", -1)) == reserva_id:
			return false
	return true


static func siguiente_evento(estado_cria: Dictionary, limite_t: int) -> int:
	var mejor: int = -1
	for ciclo in estado_cria.get("ciclos", []):
		var fin: int = int(ciclo.get("fin_fase", 0))
		if fin > 0 and fin <= limite_t:
			if mejor < 0 or fin < mejor:
				mejor = fin
	return mejor


static func procesar_en_instante(estado_cria: Dictionary, t_actual: int) -> int:
	# Devuelve cuántas ponedoras adultas nuevas se incorporaron en t_actual.
	var nuevas_adultas: int = 0
	var ciclos: Array = estado_cria.get("ciclos", [])
	var restantes: Array = []

	for ciclo in ciclos:
		var fin: int = int(ciclo.get("fin_fase", 0))
		if fin == t_actual:
			if str(ciclo.get("fase", "")) == "incubando":
				# Pasa a pollito en recría (16 h), conservando el mismo reserva_id y liberando incubadora.
				var siguiente: Dictionary = ciclo.duplicate(true)
				siguiente["fase"] = "criando"
				siguiente["inicio"] = t_actual
				siguiente["fin_fase"] = t_actual + SEG_RECRIA
				restantes.append(siguiente)
			elif str(ciclo.get("fase", "")) == "criando":
				# Incorpora una sola ponedora adulta sin superar plazas_max ni repetir automáticamente.
				var max_p: int = int(estado_cria.get("plazas_max", PLAZAS_BASE))
				if int(estado_cria.get("adultas", PLAZAS_BASE)) < max_p:
					estado_cria["adultas"] = int(estado_cria["adultas"]) + 1
					nuevas_adultas += 1
		else:
			restantes.append(ciclo)

	estado_cria["ciclos"] = restantes
	return nuevas_adultas


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "cria inválida"}
	var c: Dictionary = raw
	if typeof(c.get("ampliado", false)) != TYPE_BOOL:
		return {"ok": false, "datos": {}, "error": "cria.ampliado inválido"}
	var plazas: int = int(c.get("plazas_max", PLAZAS_BASE))
	var adultas: int = int(c.get("adultas", PLAZAS_BASE))
	if plazas < PLAZAS_BASE or plazas > PLAZAS_AMPLIADO or adultas < 0 or adultas > plazas:
		return {"ok": false, "datos": {}, "error": "plazas o adultas fuera de rango"}
	var ciclos_raw: Variant = c.get("ciclos", [])
	if typeof(ciclos_raw) != TYPE_ARRAY:
		return {"ok": false, "datos": {}, "error": "cria.ciclos debe ser arreglo"}
	var ciclos_ok: Array = []
	for item in ciclos_raw:
		if typeof(item) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "ciclo de cría inválido"}
		var fase: Variant = item.get("fase", "")
		if fase != "incubando" and fase != "criando":
			return {"ok": false, "datos": {}, "error": "fase de cría inválida"}
		ciclos_ok.append({
			"reserva_id": int(item.get("reserva_id", 0)),
			"fase": str(fase),
			"inicio": maxi(0, int(item.get("inicio", 0))),
			"fin_fase": maxi(0, int(item.get("fin_fase", 0))),
			"rematable": false,
		})
	if adultas + ciclos_ok.size() > plazas:
		return {"ok": false, "datos": {}, "error": "exceso de plazas ocupadas en cría"}
	return {
		"ok": true,
		"datos": {
			"ampliado": bool(c.get("ampliado", false)),
			"plazas_max": plazas,
			"adultas": adultas,
			"ciclos": ciclos_ok,
		},
		"error": "",
	}
