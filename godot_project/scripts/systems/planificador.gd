class_name SistemaPlanificador
extends RefCounted

## Planificador "¿Cuándo volvés?" según GDD §4 (Planificar la próxima visita).
## Evalúa horizontes (15 min, 2 h, 8 h, 24 h) sin mutar estado ni activar alarmas:
## compara las opciones que terminan a tiempo por margen directo y luego agua sobrante,
## considerando rotación agrícola, reservas actuales, espacio y pedidos activos.

const HORIZONTES: Array[Dictionary] = [
	{"id": "15m", "etiqueta": "15 min", "segundos": 900},
	{"id": "2h", "etiqueta": "2 horas", "segundos": 7200},
	{"id": "8h", "etiqueta": "8 horas", "segundos": 28800},
	{"id": "24h", "etiqueta": "Mañana (24 h)", "segundos": 86400},
]


static func evaluar_horizonte(modelo: Object, horizonte_seg: int, parcela_preferida: int = -1) -> Dictionary:
	var d: Dictionary = modelo.d
	var parcelas: Array = d.get("parcelas", [])
	var libres: Array[int] = []
	if parcela_preferida >= 0 and parcela_preferida < parcelas.size():
		if str(parcelas[parcela_preferida]["estado"]) == "libre":
			libres.append(parcela_preferida)
	for i in range(parcelas.size()):
		if str(parcelas[i]["estado"]) == "libre" and not libres.has(i):
			libres.append(i)

	var aviso_pedido: String = _obtener_aviso_pedido(modelo)
	if libres.is_empty():
		var prox_fin: int = _proxima_parcela_libre(parcelas, int(d.get("ultimo", 0)))
		return {
			"ok": false,
			"horizonte_seg": horizonte_seg,
			"recomendada": {},
			"alternativas": [],
			"primera_posible": {},
			"aviso_pedido": aviso_pedido,
			"motivo": "No hay parcelas libres ahora. Próxima parcela libre en %s." % _formato_seg(prox_fin) if prox_fin > 0 else "No hay parcelas libres ahora.",
		}

	var idx_objetivo: int = libres[0]
	var agua_actual: int = int(d.get("agua", 0))
	var saldo_disp: int = int(modelo.disponible())
	var espacio_actual: int = int(modelo.espacio())
	var cap_actual: int = int(modelo.capacidad_actual())

	var a_tiempo: Array[Dictionary] = []
	var todas_viables: Array[Dictionary] = []

	for rec_id in modelo.RECETAS_PARCELA:
		var prev: Dictionary = modelo.prever_siembra(idx_objetivo, str(rec_id))
		if not bool(prev.get("ok", false)):
			continue
		var costo_compra: int = int(prev["costo_compra"])
		var es_recup: bool = bool(prev["es_recuperacion"])
		if not es_recup and saldo_disp < costo_compra:
			continue
		var agua_req: int = int(prev["agua_req"])
		var sem_propias_usadas: int = int(prev["semillas_req"]) - int(prev["semillas_a_comprar"])
		var delta_esp: int = maxi(0, int(prev["salida"]) - sem_propias_usadas)
		if espacio_actual + delta_esp > cap_actual:
			continue
		var duracion: int = int(prev["duracion"])
		var espera_agua_seg: int = 0
		if agua_actual < agua_req:
			var t_agua: int = int(modelo.proxima_hora_agua_para(agua_req))
			espera_agua_seg = maxi(0, t_agua - int(d.get("ultimo", 0)))
		var duracion_total: int = duracion + espera_agua_seg
		var rec_info: Dictionary = modelo.catalogo.obtener("recipes", str(rec_id))
		var opcion: Dictionary = {
			"parcela_idx": idx_objetivo,
			"receta": str(rec_id),
			"nombre": str(rec_info.get("name", str(rec_id))),
			"cultivo": str(prev["cultivo"]),
			"duracion": duracion,
			"espera_agua_seg": espera_agua_seg,
			"duracion_total": duracion_total,
			"salida": int(prev["salida"]),
			"bono_rotacion": bool(prev["bono_rotacion"]),
			"valor_venta": int(prev["valor_venta"]),
			"margen": int(prev["margen_bruto"]),
			"costo_compra": costo_compra,
			"saldo_restante": saldo_disp - costo_compra,
			"agua_req": agua_req,
			"agua_sobrante": maxi(0, agua_actual - agua_req),
			"requiere_espera_agua": agua_actual < agua_req,
			"es_recuperacion": es_recup,
		}
		todas_viables.append(opcion)
		if duracion_total <= horizonte_seg and agua_actual >= agua_req:
			a_tiempo.append(opcion)

	if not a_tiempo.is_empty():
		a_tiempo.sort_custom(_comparar_opciones_gdd)
		return {
			"ok": true,
			"horizonte_seg": horizonte_seg,
			"recomendada": a_tiempo[0],
			"alternativas": a_tiempo.slice(1, mini(4, a_tiempo.size())),
			"primera_posible": a_tiempo[0],
			"aviso_pedido": aviso_pedido,
			"motivo": "",
		}

	if not todas_viables.is_empty():
		todas_viables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["duracion_total"]) != int(b["duracion_total"]):
				return int(a["duracion_total"]) < int(b["duracion_total"])
			return _comparar_opciones_gdd(a, b)
		)
		var primera: Dictionary = todas_viables[0]
		return {
			"ok": false,
			"horizonte_seg": horizonte_seg,
			"recomendada": {},
			"alternativas": [],
			"primera_posible": primera,
			"aviso_pedido": aviso_pedido,
			"motivo": "Ninguna opción termina dentro de %s. Primera finalización posible: %s en %s." % [
				_formato_seg(horizonte_seg),
				str(primera["nombre"]),
				_formato_seg(int(primera["duracion_total"])),
			],
		}

	return {
		"ok": false,
		"horizonte_seg": horizonte_seg,
		"recomendada": {},
		"alternativas": [],
		"primera_posible": {},
		"aviso_pedido": aviso_pedido,
		"motivo": "Faltan monedas o espacio libre en el galpón para programar una siembra ahora.",
	}


static func evaluar_todos_los_horizontes(modelo: Object, parcela_preferida: int = -1) -> Array[Dictionary]:
	var tabla: Array[Dictionary] = []
	for h in HORIZONTES:
		var ev: Dictionary = evaluar_horizonte(modelo, int(h["segundos"]), parcela_preferida)
		ev["id"] = str(h["id"])
		ev["etiqueta"] = str(h["etiqueta"])
		tabla.append(ev)
	return tabla


static func _comparar_opciones_gdd(a: Dictionary, b: Dictionary) -> bool:
	# GDD §4: primero por margen directo y luego por agua sobrante.
	if int(a["margen"]) != int(b["margen"]):
		return int(a["margen"]) > int(b["margen"])
	if int(a["agua_sobrante"]) != int(b["agua_sobrante"]):
		return int(a["agua_sobrante"]) > int(b["agua_sobrante"])
	return int(a["duracion"]) < int(b["duracion"])


static func _obtener_aviso_pedido(modelo: Object) -> String:
	var d: Dictionary = modelo.d
	var inv: Dictionary = d.get("inv", {})
	if bool(d.get("pedido", false)):
		var harina: int = int(inv.get("harina", 0))
		var trigo: int = int(inv.get("trigo", 0))
		var mol_fin: int = int(d.get("molino_orden", {}).get("fin", 0))
		if harina < int(modelo.harina_pedido) and trigo < int(modelo.trigo_para_harina) and mol_fin == 0:
			return "Tu pedido necesita 4 trigos."
	elif not bool(d.get("entregas", {}).get("club_huevos", false)):
		if int(inv.get("huevo", 0)) < 6 and int(inv.get("trigo", 0)) < 2:
			return "El pedido del club necesita huevos (2 trigos por tanda en el gallinero)."
	return ""


static func _proxima_parcela_libre(parcelas: Array, ahora: int) -> int:
	var mejor: int = 0
	for p in parcelas:
		var fin: int = int(p.get("fin", 0))
		if fin > ahora:
			var rest: int = fin - ahora
			if mejor == 0 or rest < mejor:
				mejor = rest
	return mejor


static func _formato_seg(seg: int) -> String:
	if seg >= 3600:
		var h: int = int(seg / 3600)
		var m: int = int((seg % 3600) / 60)
		return ("%d h %d min" % [h, m]) if m > 0 else ("%d h" % h)
	if seg >= 60:
		return "%d min" % int(seg / 60)
	return "%d s" % maxi(0, seg)
