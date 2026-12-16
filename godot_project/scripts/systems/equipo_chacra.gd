class_name SistemaEquipo
extends RefCounted

## Sistema del Equipo de la Chacra (GDD §14 y prueba de 48 h de §17).
## Gestiona energía (4 puntos), descanso real (30 min o 20 min con pan opcional),
## tablón de postulantes (Malena, Ramiro, Nadia), felicidad y foto del club.
## Regla clave: nunca cobra salarios durante inactividad ni castiga ausencias.

const ENERGIA_MAX: int = 4
const DESCANSO_NORMAL_SEG: int = 1800   # 30 minutos reales
const DESCANSO_CON_PAN_SEG: int = 1200  # 20 minutos reales al reservar 1 pan

const DEFINICIONES: Array[Dictionary] = [
	{
		"id": "luz",
		"nombre": "Luz Ferreyra",
		"oficio": "Molinera del club",
		"jornal": 3,
		"preferencia": "Moler trigo recién cosechado",
		"ventaja": "Vigila una parcela de trigo y lleva 4 trigos al molino.",
		"dialogo_feliz": "«Con este ritmo el molino nunca se frena. Te dejé el tablero impecable.»",
	},
	{
		"id": "malena",
		"nombre": "Malena",
		"oficio": "Horticultora",
		"jornal": 3,
		"preferencia": "Alternar cultivos",
		"ventaja": "Enlaza la parcela libre con la siembra rotada de otra familia (+1 rendimiento).",
		"dialogo_feliz": "«Alternar cereal y legumbre deja la tierra viva. Ya te preparé un adorno para el tablón.»",
	},
	{
		"id": "ramiro",
		"nombre": "Ramiro",
		"oficio": "Molinero hornero",
		"jornal": 5,
		"preferencia": "Trabajar con cereales",
		"ventaja": "Encadena molienda de harina con el horno disponible en un solo encargo.",
		"dialogo_feliz": "«Harina tibia y horno prendido: así rinde el doble la mañana en el valle.»",
	},
	{
		"id": "nadia",
		"nombre": "Nadia",
		"oficio": "Transportista",
		"jornal": 4,
		"preferencia": "Rutas cortas",
		"ventaja": "Agrupa 4 harinas en un despacho consolidado (+$R 8 sobre venta suelta antes de jornal).",
		"dialogo_feliz": "«Cuando juntás carga en un solo viaje se nota enseguida en la libreta.»",
	},
]


static func estado_inicial() -> Dictionary:
	var trabs: Dictionary = {}
	for def_t in DEFINICIONES:
		var tid: String = str(def_t["id"])
		trabs[tid] = _trabajador_defecto(tid)
	return {
		"trabajadores": trabs,
		"foto_club_tablon": false,
		"ultimos_descansos": [],
	}


static func _trabajador_defecto(tid: String) -> Dictionary:
	return {
		"id": tid,
		"energia": ENERGIA_MAX,
		"descanso_fin": 0,
		"pan_reservado": false,
		"servicios_totales": 0,
		"historial_pref": [],
		"felicidad_alta": false,
		"insignia": false,
	}


static func obtener_definicion(tid: String) -> Dictionary:
	for d in DEFINICIONES:
		if str(d["id"]) == tid:
			return d
	return {}


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "equipo debe ser diccionario"}
	var origen: Dictionary = raw
	var out: Dictionary = estado_inicial()
	if origen.has("foto_club_tablon"):
		if typeof(origen["foto_club_tablon"]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "equipo.foto_club_tablon inválido"}
		out["foto_club_tablon"] = bool(origen["foto_club_tablon"])
	if origen.has("trabajadores"):
		if typeof(origen["trabajadores"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "equipo.trabajadores inválido"}
		var tr_in: Dictionary = origen["trabajadores"]
		for def_t in DEFINICIONES:
			var tid: String = str(def_t["id"])
			if not tr_in.has(tid):
				continue
			if typeof(tr_in[tid]) != TYPE_DICTIONARY:
				return {"ok": false, "datos": {}, "error": "trabajador %s inválido" % tid}
			var src: Dictionary = tr_in[tid]
			var limpio: Dictionary = _trabajador_defecto(tid)
			var en_v: int = int(src.get("energia", ENERGIA_MAX))
			if en_v < 0 or en_v > ENERGIA_MAX:
				return {"ok": false, "datos": {}, "error": "energía fuera de rango en %s" % tid}
			limpio["energia"] = en_v
			limpio["descanso_fin"] = maxi(0, int(src.get("descanso_fin", 0)))
			limpio["pan_reservado"] = bool(src.get("pan_reservado", false))
			limpio["servicios_totales"] = maxi(0, int(src.get("servicios_totales", 0)))
			var hist_out: Array = []
			if src.has("historial_pref") and typeof(src["historial_pref"]) == TYPE_ARRAY:
				for item in src["historial_pref"]:
					hist_out.append(bool(item))
				if hist_out.size() > 3:
					hist_out = hist_out.slice(hist_out.size() - 3, hist_out.size())
			limpio["historial_pref"] = hist_out
			limpio["felicidad_alta"] = bool(src.get("felicidad_alta", false))
			limpio["insignia"] = bool(src.get("insignia", false))
			out["trabajadores"][tid] = limpio
	if origen.has("ultimos_descansos") and typeof(origen["ultimos_descansos"]) == TYPE_ARRAY:
		var ud: Array = []
		for s in origen["ultimos_descansos"]:
			ud.append(str(s))
		if ud.size() > 6:
			ud = ud.slice(ud.size() - 6, ud.size())
		out["ultimos_descansos"] = ud
	return {"ok": true, "datos": out, "error": ""}


static func esta_descansando(equipo: Dictionary, tid: String, ahora: int) -> bool:
	var t: Dictionary = equipo.get("trabajadores", {}).get(tid, {})
	if t.is_empty():
		return false
	return int(t.get("descanso_fin", 0)) > ahora


static func puede_trabajar(equipo: Dictionary, tid: String, ahora: int) -> bool:
	var t: Dictionary = equipo.get("trabajadores", {}).get(tid, {})
	if t.is_empty():
		return false
	if int(t.get("descanso_fin", 0)) > ahora:
		return false
	return int(t.get("energia", 0)) > 0


static func consumir_servicio(
	equipo: Dictionary,
	tid: String,
	cumplio_preferencia: bool,
	t_actual: int,
	pan_disponible: int
) -> Dictionary:
	var trabs: Dictionary = equipo["trabajadores"]
	var t: Dictionary = trabs[tid]
	t["energia"] = maxi(0, int(t["energia"]) - 1)
	t["servicios_totales"] = int(t["servicios_totales"]) + 1

	var hist: Array = t["historial_pref"]
	hist.append(cumplio_preferencia)
	while hist.size() > 3:
		hist.pop_front()
	t["historial_pref"] = hist
	var pref_ok: int = 0
	for h in hist:
		if bool(h):
			pref_ok += 1
	if int(t["servicios_totales"]) >= 3 and pref_ok >= 2:
		t["felicidad_alta"] = true
		t["insignia"] = true

	var pan_consumido: int = 0
	var inicio_descanso: bool = false
	var dur_descanso: int = 0
	if int(t["energia"]) <= 0:
		inicio_descanso = true
		if bool(t["pan_reservado"]) and pan_disponible >= 1:
			pan_consumido = 1
			t["pan_reservado"] = false
			dur_descanso = DESCANSO_CON_PAN_SEG
		else:
			t["pan_reservado"] = false
			dur_descanso = DESCANSO_NORMAL_SEG
		t["descanso_fin"] = t_actual + dur_descanso

	return {
		"energia_restante": int(t["energia"]),
		"inicio_descanso": inicio_descanso,
		"descanso_fin": int(t["descanso_fin"]),
		"duracion_descanso": dur_descanso,
		"pan_consumido": pan_consumido,
		"felicidad_alta": bool(t["felicidad_alta"]),
	}


static func siguiente_evento(equipo: Dictionary, limite_t: int) -> int:
	var mejor: int = -1
	var trabs: Dictionary = equipo.get("trabajadores", {})
	for tid in trabs:
		var fin: int = int(trabs[tid].get("descanso_fin", 0))
		if fin > 0 and fin <= limite_t:
			if mejor < 0 or fin < mejor:
				mejor = fin
	return mejor


static func finalizar_eventos(equipo: Dictionary, t_actual: int) -> void:
	var trabs: Dictionary = equipo.get("trabajadores", {})
	for tid in trabs:
		var tr: Dictionary = trabs[tid]
		var fin: int = int(tr.get("descanso_fin", 0))
		if fin > 0 and t_actual >= fin:
			tr["descanso_fin"] = 0
			tr["energia"] = ENERGIA_MAX
			var def_t: Dictionary = obtener_definicion(str(tid))
			var nom: String = str(def_t.get("nombre", str(tid)))
			var ud: Array = equipo.get("ultimos_descansos", [])
			ud.append("%s descansó y recuperó 4/4 energía." % nom)
			if ud.size() > 6:
				ud = ud.slice(ud.size() - 6, ud.size())
			equipo["ultimos_descansos"] = ud


static func hay_descanso_activo(equipo: Dictionary) -> bool:
	var trabs: Dictionary = equipo.get("trabajadores", {})
	for tid in trabs:
		if int(trabs[tid].get("descanso_fin", 0)) > 0:
			return true
	return false
