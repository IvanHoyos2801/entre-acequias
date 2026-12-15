class_name SistemaLogros
extends RefCounted

## Cuaderno de Logros del Valle (10 hitos determinísticos derivados del estado de la chacra).
## No modifica la economía ni requiere cambiar el esquema de guardado v8.

const DEFINICIONES: Array[Dictionary] = [
	{"id": "primera_espiga", "titulo": "Primera Espiga", "desc": "Sembrá tu primer trigo en La Vuelta."},
	{"id": "panadero_club", "titulo": "Panadero del Club", "desc": "Entregá 2 harinas al club de la colonia."},
	{"id": "corral_marcha", "titulo": "Corral en Marcha", "desc": "Construí el gallinero (2×2)."},
	{"id": "pastafrolas", "titulo": "Pastafrolas de la Colonia", "desc": "Cumplí el pedido de 6 huevos."},
	{"id": "horno_barro", "titulo": "Horno de Barro", "desc": "Construí el horno criollo."},
	{"id": "chacra_mejorada", "titulo": "Chacra Mejorada", "desc": "Ampliá cisterna, galpón o goteo."},
	{"id": "lechero_espiga", "titulo": "Lechero de La Espiga", "desc": "Habilitá el Tambo Holando Argentino."},
	{"id": "rutas_federales", "titulo": "Rutas Federales", "desc": "Habilitá un puesto en Patagonia, Cuyo, Litoral o NOA."},
	{"id": "corazon_valle", "titulo": "Corazón del Valle", "desc": "Ganás una medalla de Acequia o cerrás una Copa."},
	{"id": "patron_estancia", "titulo": "Patrón de Estancia", "desc": "Alcanzá $R 500 o habilitá la 3ª parcela."},
]


static func evaluar(d: Dictionary) -> Dictionary:
	var cumplidos: Dictionary = {}
	var parcelas: Array = d.get("parcelas", [])
	var entregas: Dictionary = d.get("entregas", {})
	var ed_extra: Array = d.get("edificios_extra", [])
	var mejoras: Dictionary = d.get("mejoras", {})
	var reg: Dictionary = d.get("regiones", {})
	var puestos: Dictionary = reg.get("puestos", {})
	var ev: Dictionary = d.get("eventos", {})

	var tiene_gallinero := false
	var tiene_horno := false
	for ed in ed_extra:
		var eid := str(ed.get("id", ""))
		if eid == "gallinero":
			tiene_gallinero = true
		elif eid == "horno":
			tiene_horno = true

	var algun_puesto := false
	for pid in ["patagonia", "cuyo", "litoral", "noa"]:
		if bool(puestos.get(pid, {}).get("habilitado", false)):
			algun_puesto = true
			break

	var alguna_mejora: bool = (
		bool(mejoras.get("cisterna_ampliada", false))
		or int(mejoras.get("galpon_ampliaciones", 0)) > 0
		or not (mejoras.get("goteo_parcelas", {}) as Dictionary).is_empty()
	)

	cumplidos["primera_espiga"] = (not bool(d.get("tutorial", true))) or (not parcelas.is_empty() and str(parcelas[0].get("estado", "libre")) != "libre")
	cumplidos["panadero_club"] = bool(entregas.get("club_pan", false)) or (not bool(d.get("pedido", true)))
	cumplidos["corral_marcha"] = tiene_gallinero
	cumplidos["pastafrolas"] = bool(entregas.get("club_huevos", false))
	cumplidos["horno_barro"] = tiene_horno
	cumplidos["chacra_mejorada"] = alguna_mejora
	cumplidos["lechero_espiga"] = bool(reg.get("tambo_habilitado", false))
	cumplidos["rutas_federales"] = algun_puesto
	cumplidos["corazon_valle"] = int(ev.get("medallas_acequia", 0)) > 0 or int(ev.get("copa_rondas", 0)) > 0
	cumplidos["patron_estancia"] = int(d.get("pesos", 0)) >= 500 or parcelas.size() >= 3

	var total_ok: int = 0
	for k in cumplidos:
		if bool(cumplidos[k]):
			total_ok += 1

	return {
		"cumplidos": cumplidos,
		"total_ok": total_ok,
		"total": DEFINICIONES.size(),
	}


static func resumen_compacto(d: Dictionary) -> String:
	var ev := evaluar(d)
	var cum: Dictionary = ev["cumplidos"]
	var lineas: Array[String] = ["LOGROS DEL VALLE (%d/%d)" % [int(ev["total_ok"]), int(ev["total"])]]
	var fila := ""
	for i in range(DEFINICIONES.size()):
		var item: Dictionary = DEFINICIONES[i]
		var marca: String = "✓" if bool(cum.get(item["id"], false)) else "○"
		var bloque := "%s %s" % [marca, str(item["titulo"])]
		if fila.is_empty():
			fila = bloque
		else:
			lineas.append(fila + "   ·   " + bloque)
			fila = ""
	if not fila.is_empty():
		lineas.append(fila)
	return "\n".join(lineas)
