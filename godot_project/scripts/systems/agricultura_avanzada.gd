class_name SistemaAgro
extends RefCounted

## Agricultura avanzada del Valle de los Sauces (GDD §15).
## Suelos (franco, arenoso, arcilloso), Compostera, Colmenar (+1 girasol por polinización),
## Semilla seleccionada del vivero (+1 unidad), ahorro por lluvia (-1 agua) y Salud vegetal.
## Límites oficiales del GDD §15: máximo +2 unidades por lote, máximo -2 de agua (mínimo 1 agua).

const COSTO_COMPOSTERA: int = 55
const COSTO_COLMENAR: int = 65
const COSTO_VIVERO_SELECCION: int = 8
const COSTO_COMPOST_TRIGO: int = 2
const MAX_BONO_SALIDA: int = 2
const MAX_AHORRO_AGUA: int = 2

const SUELOS_PARCELA: Dictionary = {
	"parcela_1": "franco",
	"parcela_2": "arenoso",
	"parcela_3": "arcilloso",
}

const NOMBRES_SUELO: Dictionary = {
	"franco": "Franco (equilibrado)",
	"arenoso": "Arenoso (-1 agua con compost)",
	"arcilloso": "Arcilloso (retiene humedad)",
}


static func estado_inicial() -> Dictionary:
	return {
		"compostera": false,
		"compost": 0,
		"compost_parcelas": {},
		"colmenar": false,
		"semillas_seleccionadas": 0,
		"usar_seleccionada_proxima": false,
		"repeticiones": {},
	}


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "agro debe ser diccionario"}
	var src: Dictionary = raw
	var out: Dictionary = estado_inicial()
	if src.has("compostera"):
		if typeof(src["compostera"]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "agro.compostera inválido"}
		out["compostera"] = bool(src["compostera"])
	if src.has("colmenar"):
		if typeof(src["colmenar"]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "agro.colmenar inválido"}
		out["colmenar"] = bool(src["colmenar"])
	if src.has("usar_seleccionada_proxima"):
		if typeof(src["usar_seleccionada_proxima"]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "agro.usar_seleccionada_proxima inválido"}
		out["usar_seleccionada_proxima"] = bool(src["usar_seleccionada_proxima"])
	for k_int in ["compost", "semillas_seleccionadas"]:
		if src.has(k_int):
			var v: int = int(src[k_int])
			if v < 0:
				return {"ok": false, "datos": {}, "error": "agro.%s negativo" % k_int}
			out[k_int] = v
	if src.has("compost_parcelas"):
		if typeof(src["compost_parcelas"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "agro.compost_parcelas inválido"}
		for pid in src["compost_parcelas"]:
			out["compost_parcelas"][str(pid)] = bool(src["compost_parcelas"][pid])
	if src.has("repeticiones"):
		if typeof(src["repeticiones"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "agro.repeticiones inválido"}
		for pid in src["repeticiones"]:
			var rep_v: Variant = src["repeticiones"][pid]
			if typeof(rep_v) != TYPE_DICTIONARY:
				return {"ok": false, "datos": {}, "error": "agro.repeticiones.%s inválido" % str(pid)}
			out["repeticiones"][str(pid)] = {
				"cultivo": str((rep_v as Dictionary).get("cultivo", "")),
				"seguidas": maxi(0, int((rep_v as Dictionary).get("seguidas", 0))),
			}
	return {"ok": true, "datos": out, "error": ""}


static func suelo_de_parcela(parcela_id: String) -> String:
	return str(SUELOS_PARCELA.get(parcela_id, "franco"))


static func evaluacion_modificadores(
	agro: Dictionary,
	parcela_id: String,
	cultivo_id: String,
	tiene_goteo: bool,
	bono_rotacion: bool,
	clima_actual: String
) -> Dictionary:
	var suelo: String = suelo_de_parcela(parcela_id)
	var tiene_compost: bool = bool(agro.get("compost_parcelas", {}).get(parcela_id, false))
	var rep_info: Dictionary = agro.get("repeticiones", {}).get(parcela_id, {"cultivo": "", "seguidas": 0})
	var seguidas: int = int(rep_info.get("seguidas", 0)) if str(rep_info.get("cultivo", "")) == cultivo_id else 0

	# GDD §15: aviso de salud vegetal antes de repetir por 3.ª vez sin rotar ni usar compost.
	var aviso_salud: bool = (seguidas >= 2 and not tiene_compost)

	var bono_polinizacion: bool = bool(agro.get("colmenar", false)) and cultivo_id == "girasol" and (parcela_id == "parcela_1" or parcela_id == "parcela_2")
	var usa_seleccionada: bool = bool(agro.get("usar_seleccionada_proxima", false)) and int(agro.get("semillas_seleccionadas", 0)) > 0

	var bonos_brutos: int = (1 if bono_rotacion else 0) + (1 if bono_polinizacion else 0) + (1 if usa_seleccionada else 0)
	var bono_salida_efectivo: int = 0 if aviso_salud else mini(MAX_BONO_SALIDA, bonos_brutos)
	var tope_bono_alcanzado: bool = (not aviso_salud and bonos_brutos > MAX_BONO_SALIDA)

	var ahorro_goteo: int = 1 if tiene_goteo else 0
	var ahorro_compost: int = 1 if (tiene_compost and suelo == "arenoso") else 0
	var ahorro_lluvia: int = 1 if clima_actual == "lluvia" else 0
	var ahorro_bruto: int = ahorro_goteo + ahorro_compost + ahorro_lluvia
	var ahorro_agua_efectivo: int = mini(MAX_AHORRO_AGUA, ahorro_bruto)
	var tope_agua_alcanzado: bool = ahorro_bruto > MAX_AHORRO_AGUA

	return {
		"suelo": suelo,
		"tiene_compost": tiene_compost,
		"aviso_salud": aviso_salud,
		"seguidas": seguidas,
		"bono_polinizacion": bono_polinizacion,
		"usa_seleccionada": usa_seleccionada,
		"bono_salida": bono_salida_efectivo,
		"tope_bono_alcanzado": tope_bono_alcanzado,
		"ahorro_agua": ahorro_agua_efectivo,
		"ahorro_lluvia": ahorro_lluvia > 0,
		"ahorro_compost": ahorro_compost > 0,
		"tope_agua_alcanzado": tope_agua_alcanzado,
	}


static func registrar_cosecha(agro: Dictionary, parcela_id: String, cultivo_id: String, uso_compost: bool) -> void:
	var reps: Dictionary = agro["repeticiones"]
	if uso_compost:
		reps[parcela_id] = {"cultivo": cultivo_id, "seguidas": 1}
		return
	var prev: Dictionary = reps.get(parcela_id, {"cultivo": "", "seguidas": 0})
	if str(prev.get("cultivo", "")) == cultivo_id:
		reps[parcela_id] = {"cultivo": cultivo_id, "seguidas": int(prev.get("seguidas", 0)) + 1}
	else:
		reps[parcela_id] = {"cultivo": cultivo_id, "seguidas": 1}
