class_name SistemaAutomatizacion
extends RefCounted

## Motor de reglas de automatización con reservas mínimas, prioridad y tope de presupuesto (EA-021).
## Contrato: specifications/automation.md y documentation/01-GDD.md (§20).
## - Ordena por prioridad (menor = más urgente), antigüedad (creada_en) e id.
## - Respeta reservas mínimas protegidas y presupuesto máximo.
## - Rechaza traslados circulares sin transformación.

static func estado_inicial() -> Dictionary:
	return {
		"pausado": false,
		"reservas_minimas": {}, # {"trigo": 4}
		"reglas": [],           # lista de diccionarios de reglas
		"ultimo_motivo": "",
	}


static func validar_nueva_regla(regla: Dictionary, reglas_existentes: Array) -> Dictionary:
	var accion: String = str(regla.get("accion", ""))
	if accion.is_empty():
		return {"ok": false, "motivo": "Acción vacía."}
	var max_rep: int = int(regla.get("max_repeticiones", 0))
	var presup: int = int(regla.get("presupuesto_max", -1))
	if max_rep <= 0:
		return {"ok": false, "motivo": "Debe tener al menos 1 repetición."}
	if presup < 0:
		return {"ok": false, "motivo": "Presupuesto máximo inválido."}

	# Rechazar traslado circular directo o indirecto sin transformación (specifications/automation.md).
	if accion == "traslado":
		var origen: String = str(regla.get("origen", ""))
		var destino: String = str(regla.get("destino", ""))
		var transforma: bool = bool(regla.get("transforma", false))
		if origen.is_empty() or destino.is_empty():
			return {"ok": false, "motivo": "El traslado requiere origen y destino."}
		if not transforma:
			if origen == destino:
				return {"ok": false, "motivo": "Traslado circular sin transformación rechazado."}
			# Detectar ciclo A -> B -> ... -> A en reglas existentes sin transformación.
			var ady: Dictionary = {}
			for r in reglas_existentes:
				if str(r.get("accion", "")) == "traslado" and not bool(r.get("transforma", false)):
					var o: String = str(r.get("origen", ""))
					var dst: String = str(r.get("destino", ""))
					if not ady.has(o):
						ady[o] = []
					(ady[o] as Array).append(dst)
			if _alcanza(ady, destino, origen):
				return {"ok": false, "motivo": "Ciclo de traslado sin transformación rechazado."}

	return {"ok": true, "motivo": ""}


static func _alcanza(ady: Dictionary, inicio: String, objetivo: String) -> bool:
	var visitados: Dictionary = {}
	var cola: Array[String] = [inicio]
	while not cola.is_empty():
		var actual: String = cola.pop_front()
		if actual == objetivo:
			return true
		if visitados.has(actual):
			continue
		visitados[actual] = true
		for vecino in ady.get(actual, []):
			cola.append(str(vecino))
	return false


static func ordenar_reglas(reglas: Array) -> Array:
	var copia: Array = reglas.duplicate()
	copia.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("prioridad", 10))
		var pb: int = int(b.get("prioridad", 10))
		if pa != pb:
			return pa < pb
		var ca: int = int(a.get("creada_en", 0))
		var cb: int = int(b.get("creada_en", 0))
		if ca != cb:
			return ca < cb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return copia


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "automatizacion inválida"}
	var a: Dictionary = raw
	var res_min: Dictionary = {}
	var rm_raw: Variant = a.get("reservas_minimas", {})
	if typeof(rm_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "reservas_minimas inválido"}
	for k in rm_raw:
		var val: int = int(rm_raw[k])
		if val < 0:
			return {"ok": false, "datos": {}, "error": "reserva mínima negativa"}
		res_min[str(k)] = val

	var reglas_raw: Variant = a.get("reglas", [])
	if typeof(reglas_raw) != TYPE_ARRAY:
		return {"ok": false, "datos": {}, "error": "reglas debe ser arreglo"}
	var reglas_ok: Array = []
	for r in reglas_raw:
		if typeof(r) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "regla inválida"}
		reglas_ok.append({
			"id": str(r.get("id", "")),
			"accion": str(r.get("accion", "")),
			"prioridad": int(r.get("prioridad", 10)),
			"creada_en": maxi(0, int(r.get("creada_en", 0))),
			"max_repeticiones": maxi(1, int(r.get("max_repeticiones", 1))),
			"ejecuciones": maxi(0, int(r.get("ejecuciones", 0))),
			"presupuesto_max": maxi(0, int(r.get("presupuesto_max", 0))),
			"gasto_acumulado": maxi(0, int(r.get("gasto_acumulado", 0))),
			"activa": bool(r.get("activa", true)),
			"origen": str(r.get("origen", "")),
			"destino": str(r.get("destino", "")),
			"transforma": bool(r.get("transforma", false)),
		})
	return {
		"ok": true,
		"datos": {
			"pausado": bool(a.get("pausado", false)),
			"reservas_minimas": res_min,
			"reglas": reglas_ok,
			"ultimo_motivo": str(a.get("ultimo_motivo", "")),
		},
		"error": "",
	}
