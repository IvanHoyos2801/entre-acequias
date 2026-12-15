class_name SistemaInvestigacionEnergia
extends RefCounted

## Gestión de investigación cooperativa (1 proyecto simultáneo) y energía de empaque (EA-020).
## Contrato: specifications/research.md y documentation/01-GDD.md (§19 y §20).
## - Energía: prioridad generación -> batería (máx 12) -> red autorizada ($R 2 por unidad).
##   Si el presupuesto no alcanza, mantiene insumos y batería sin consumo parcial.
## - Investigación: descuenta inputs y honorarios al confirmar; persiste al finalizar.

const BATERIA_MAX: int = 12
const COSTO_RED_UNIDAD: int = 2


static func estado_inicial() -> Dictionary:
	return {
		"proyecto_activo": "",
		"inicio": 0,
		"fin": 0,
		"completadas": {}, # {"riego": true, ...}
		"energia": {
			"generacion": 2,
			"bateria": 3,
			"bateria_max": BATERIA_MAX,
			"tope_red_pesos": 4,
		},
	}


static func evaluar_energia(
	demanda: int,
	generacion: int,
	bateria: int,
	tope_red_pesos: int,
	saldo_disponible: int
) -> Dictionary:
	if demanda <= 0:
		return {
			"ok": true,
			"usa_generacion": 0,
			"usa_bateria": 0,
			"usa_red": 0,
			"costo_red": 0,
			"bateria_restante": bateria,
			"motivo": "",
		}
	var usa_gen: int = mini(demanda, maxi(0, generacion))
	var restante: int = demanda - usa_gen
	var usa_bat: int = mini(restante, maxi(0, bateria))
	restante -= usa_bat
	var usa_red: int = restante
	var costo_red: int = usa_red * COSTO_RED_UNIDAD

	if costo_red > maxi(0, tope_red_pesos):
		return {
			"ok": false,
			"usa_generacion": usa_gen,
			"usa_bateria": usa_bat,
			"usa_red": usa_red,
			"costo_red": costo_red,
			"bateria_restante": bateria,
			"motivo": "Tope de red insuficiente (requiere $R %d, tope $R %d)." % [costo_red, tope_red_pesos],
		}
	if costo_red > saldo_disponible:
		return {
			"ok": false,
			"usa_generacion": usa_gen,
			"usa_bateria": usa_bat,
			"usa_red": usa_red,
			"costo_red": costo_red,
			"bateria_restante": bateria,
			"motivo": "Saldo insuficiente para red eléctrica (requiere $R %d)." % costo_red,
		}

	var excedente_gen: int = maxi(0, generacion - usa_gen)
	var bat_final: int = mini(BATERIA_MAX, bateria - usa_bat + excedente_gen)
	return {
		"ok": true,
		"usa_generacion": usa_gen,
		"usa_bateria": usa_bat,
		"usa_red": usa_red,
		"costo_red": costo_red,
		"bateria_restante": bat_final,
		"motivo": "",
	}


static func siguiente_evento(estado_inv: Dictionary, limite_t: int) -> int:
	var fin: int = int(estado_inv.get("fin", 0))
	if not str(estado_inv.get("proyecto_activo", "")).is_empty() and fin > 0 and fin <= limite_t:
		return fin
	return -1


static func procesar_en_instante(estado_inv: Dictionary, t_actual: int) -> String:
	var activo: String = str(estado_inv.get("proyecto_activo", ""))
	if not activo.is_empty() and int(estado_inv.get("fin", 0)) == t_actual and t_actual > 0:
		estado_inv["completadas"][activo] = true
		estado_inv["proyecto_activo"] = ""
		estado_inv["inicio"] = 0
		estado_inv["fin"] = 0
		return activo
	return ""


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "investigacion inválida"}
	var r: Dictionary = raw
	var comp_out: Dictionary = {}
	var comp_raw: Variant = r.get("completadas", {})
	if typeof(comp_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "investigacion.completadas inválido"}
	for k in comp_raw:
		comp_out[str(k)] = bool(comp_raw[k])

	var en_raw: Variant = r.get("energia", {})
	if typeof(en_raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "investigacion.energia inválido"}
	var bat_max: int = maxi(1, int(en_raw.get("bateria_max", BATERIA_MAX)))
	var bat: int = clampi(int(en_raw.get("bateria", 0)), 0, bat_max)
	return {
		"ok": true,
		"datos": {
			"proyecto_activo": str(r.get("proyecto_activo", "")),
			"inicio": maxi(0, int(r.get("inicio", 0))),
			"fin": maxi(0, int(r.get("fin", 0))),
			"completadas": comp_out,
			"energia": {
				"generacion": maxi(0, int(en_raw.get("generacion", 2))),
				"bateria": bat,
				"bateria_max": bat_max,
				"tope_red_pesos": maxi(0, int(en_raw.get("tope_red_pesos", 4))),
			},
		},
		"error": "",
	}
