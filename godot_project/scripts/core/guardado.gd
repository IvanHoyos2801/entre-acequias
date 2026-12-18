class_name Guardado
extends RefCounted

## Persistencia local versionada (esquema 11 · Edición 2.1.0: Pedidos rotativos 6 h y Perfil del granjero).
## Migra automáticamente desde Semilla v1 (semilla_v1.dat) y versiones v2..v10 conservando originales.
## Contrato: specifications/save_system.md

const VERSION_ACTUAL: int = 16
const RUTA_V1: String = "user://semilla_v1.dat"
const RUTA_ACTUAL: String = "user://la_chacra_v2.dat"
const RUTA_RESPALDO: String = "user://la_chacra_v2.bak"

const CLAVES_ENTERAS: Array[String] = [
	"ultimo",
	"pesos",
	"semillas",
	"agua",
	"recarga",
	"trigo",
	"harina",
	"cosecha",
	"molino",
]
const CLAVES_BOOL: Array[String] = [
	"luz",
	"tutorial",
	"pedido",
]
const PRODUCTOS_INVENTARIO: Array[String] = [
	"sem_trigo", "sem_arveja", "sem_girasol", "sem_anco",
	"trigo", "arveja", "girasol", "anco",
	"harina", "aceite", "huevo", "pan", "pera", "fardo", "leche",
	"dulce_anco", "galleta_valle", "vino_malbec", "yerba_mate",
]
const ESTADOS_PARCELA: Array[String] = ["libre", "esperando_agua", "activa"]
const ESTADOS_LUZ: Array[String] = ["libre", "vigilando", "esperando_molino"]


static func cargar(
	agua_max: int = 12,
	ruta_actual: String = RUTA_ACTUAL,
	ruta_v1: String = RUTA_V1,
	ruta_respaldo: String = RUTA_RESPALDO
) -> Dictionary:
	if FileAccess.file_exists(ruta_actual):
		var res_json := _leer_json_versionado(ruta_actual, agua_max)
		if res_json.ok:
			if int(res_json.version_leida) < VERSION_ACTUAL:
				var guardado_ok: bool = guardar(res_json.datos, agua_max, ruta_actual, ruta_respaldo)
				if not guardado_ok:
					return {
						"ok": false,
						"existe": true,
						"datos": {},
						"migrado": false,
						"mensaje": "No se pudo migrar la partida v%d a v%d. Se conserva el archivo original." % [res_json.version_leida, VERSION_ACTUAL],
					}
				return {
					"ok": true,
					"existe": true,
					"datos": res_json.datos,
					"migrado": true,
					"mensaje": "Partida migrada de v%d a v%d (se conserva respaldo anterior)." % [res_json.version_leida, VERSION_ACTUAL],
				}
			return {
				"ok": true,
				"existe": true,
				"datos": res_json.datos,
				"migrado": false,
				"mensaje": "",
			}
		var nota_bak := " Existe una copia anterior disponible." if FileAccess.file_exists(ruta_respaldo) else ""
		return {
			"ok": false,
			"existe": true,
			"datos": {},
			"migrado": false,
			"mensaje": "No se pudo leer la partida (%s). Se conserva el archivo original.%s" % [res_json.error, nota_bak],
		}

	if FileAccess.file_exists(ruta_v1):
		var res_v1 := _leer_v1_seguro(ruta_v1, agua_max)
		if not res_v1.ok:
			return {
				"ok": false,
				"existe": true,
				"datos": {},
				"migrado": false,
				"mensaje": "No se pudo leer la partida anterior de Semilla (%s). Se conserva el archivo original." % res_v1.error,
			}
		var guardado_ok: bool = guardar(res_v1.datos, agua_max, ruta_actual, ruta_respaldo)
		if not guardado_ok:
			return {
				"ok": false,
				"existe": true,
				"datos": {},
				"migrado": false,
				"mensaje": "Se leyó Semilla pero no se pudo escribir la copia migrada. Se conserva el archivo original.",
			}
		return {
			"ok": true,
			"existe": true,
			"datos": res_v1.datos,
			"migrado": true,
			"mensaje": "Partida de Semilla migrada a v%d (se conserva semilla_v1.dat)." % VERSION_ACTUAL,
		}

	return {
		"ok": true,
		"existe": false,
		"datos": {},
		"migrado": false,
		"mensaje": "",
	}


static func guardar(
	estado: Dictionary,
	agua_max: int = 12,
	ruta_actual: String = RUTA_ACTUAL,
	ruta_respaldo: String = RUTA_RESPALDO
) -> bool:
	var val := validar_estado(estado, agua_max)
	if not val.ok:
		return false

	var normalizado: Dictionary = val.datos
	var texto_estado: String = JSON.stringify(normalizado, "", true)
	var paquete: Dictionary = {
		"version": VERSION_ACTUAL,
		"checksum": texto_estado.sha256_text(),
		"estado": normalizado,
	}
	var contenido: String = JSON.stringify(paquete, "  ", true)

	var ruta_tmp: String = ruta_actual + ".tmp"
	var f := FileAccess.open(ruta_tmp, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(contenido)
	f.flush()
	var ok_escritura: bool = f.get_error() == OK
	f.close()
	if not ok_escritura:
		return false

	if FileAccess.file_exists(ruta_actual):
		var previo := _leer_json_versionado(ruta_actual, agua_max)
		if previo.ok:
			var bytes_prev := FileAccess.get_file_as_bytes(ruta_actual)
			var fb := FileAccess.open(ruta_respaldo + ".tmp", FileAccess.WRITE)
			if fb:
				fb.store_buffer(bytes_prev)
				fb.flush()
				var bak_ok := fb.get_error() == OK
				fb.close()
				if bak_ok:
					DirAccess.rename_absolute(
						ProjectSettings.globalize_path(ruta_respaldo + ".tmp"),
						ProjectSettings.globalize_path(ruta_respaldo)
					)

	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(ruta_tmp),
		ProjectSettings.globalize_path(ruta_actual)
	) == OK


static func restaurar_respaldo(
	agua_max: int = 12,
	ruta_actual: String = RUTA_ACTUAL,
	ruta_respaldo: String = RUTA_RESPALDO
) -> Dictionary:
	if not FileAccess.file_exists(ruta_respaldo):
		return {"ok": false, "datos": {}, "mensaje": "No hay ninguna copia de respaldo (.bak) disponible."}
	var res := _leer_json_versionado(ruta_respaldo, agua_max)
	if not res.ok:
		return {"ok": false, "datos": {}, "mensaje": "La copia de respaldo está dañada (%s)." % res.error}
	var bytes_bak := FileAccess.get_file_as_bytes(ruta_respaldo)
	var ruta_tmp: String = ruta_actual + ".restore.tmp"
	var f := FileAccess.open(ruta_tmp, FileAccess.WRITE)
	if not f:
		return {"ok": false, "datos": {}, "mensaje": "No se pudo escribir el archivo restaurado."}
	f.store_buffer(bytes_bak)
	f.flush()
	var ok_w := f.get_error() == OK
	f.close()
	if not ok_w:
		return {"ok": false, "datos": {}, "mensaje": "Error al volcar el respaldo."}
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(ruta_tmp), ProjectSettings.globalize_path(ruta_actual)) != OK:
		return {"ok": false, "datos": {}, "mensaje": "No se pudo reemplazar el archivo actual con el respaldo."}
	return {"ok": true, "datos": res.datos, "mensaje": "Copia de respaldo (.bak) restaurada correctamente."}


static func validar_estado(bruto: Variant, agua_max: int = 12) -> Dictionary:
	if typeof(bruto) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "estructura inválida"}
	var origen: Dictionary = bruto
	var limpio: Dictionary = {}

	for clave in CLAVES_ENTERAS:
		if not origen.has(clave):
			return {"ok": false, "datos": {}, "error": "falta clave '%s'" % clave}
		var conv := _a_entero_no_negativo(origen[clave])
		if not conv.ok:
			return {"ok": false, "datos": {}, "error": "valor inválido en '%s'" % clave}
		limpio[clave] = conv.valor

	for clave in CLAVES_BOOL:
		if not origen.has(clave):
			return {"ok": false, "datos": {}, "error": "falta clave '%s'" % clave}
		if typeof(origen[clave]) != TYPE_BOOL:
			return {"ok": false, "datos": {}, "error": "tipo inválido en '%s'" % clave}
		limpio[clave] = bool(origen[clave])

	var mejoras_limpias: Dictionary = {
		"cisterna_ampliada": false,
		"galpon_ampliaciones": 0,
		"goteo_parcelas": {},
		"colas": {},
		"familias_cosechadas": {},
	}
	if origen.has("mejoras"):
		var vmj := _validar_mejoras(origen["mejoras"])
		if not vmj.ok:
			return vmj
		mejoras_limpias = vmj.datos
	limpio["mejoras"] = mejoras_limpias

	var limite_agua: int = 18 if bool(mejoras_limpias["cisterna_ampliada"]) else agua_max
	if int(limpio["agua"]) > limite_agua:
		return {"ok": false, "datos": {}, "error": "agua fuera de rango"}
	if int(limpio["agua"]) == limite_agua and int(limpio["recarga"]) > 0:
		limpio["recarga"] = 0

	var inv_limpio: Dictionary = {}
	if origen.has("inv"):
		if typeof(origen["inv"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "inv debe ser diccionario"}
		var inv_raw: Dictionary = origen["inv"]
		for prod in PRODUCTOS_INVENTARIO:
			var conv_p := _a_entero_no_negativo(inv_raw.get(prod, 0))
			if not conv_p.ok:
				return {"ok": false, "datos": {}, "error": "inv.%s inválido" % prod}
			inv_limpio[prod] = conv_p.valor
	else:
		for prod in PRODUCTOS_INVENTARIO:
			inv_limpio[prod] = 0
		inv_limpio["sem_trigo"] = int(limpio["semillas"])
		inv_limpio["trigo"] = int(limpio["trigo"])
		inv_limpio["harina"] = int(limpio["harina"])
	limpio["inv"] = inv_limpio

	var parcelas_limpias: Array = []
	if origen.has("parcelas"):
		if typeof(origen["parcelas"]) != TYPE_ARRAY or (origen["parcelas"] as Array).size() < 2 or (origen["parcelas"] as Array).size() > 3:
			return {"ok": false, "datos": {}, "error": "parcelas debe tener entre 2 y 3 estaciones"}
		for i in range((origen["parcelas"] as Array).size()):
			var vp := _validar_parcela(origen["parcelas"][i], i)
			if not vp.ok:
				return vp
			parcelas_limpias.append(vp.datos)
	else:
		var p1 := _parcela_defecto(0)
		var p2 := _parcela_defecto(1)
		if int(limpio["cosecha"]) > 0:
			p1["estado"] = "activa"
			p1["receta"] = "trigo"
			p1["cultivo"] = "trigo"
			p1["semilla_prod"] = "sem_trigo"
			p1["agua_req"] = 2
			p1["duracion"] = 300
			p1["fin"] = int(limpio["cosecha"])
			p1["salida"] = 4
		parcelas_limpias = [p1, p2]
	limpio["parcelas"] = parcelas_limpias

	if origen.has("molino_orden"):
		var vm := _validar_molino(origen["molino_orden"])
		if not vm.ok:
			return vm
		limpio["molino_orden"] = vm.datos
	else:
		var m := {"receta": "", "producto": "", "inicio": 0, "fin": 0, "salida": 0}
		if int(limpio["molino"]) > 0:
			m["receta"] = "harina"
			m["producto"] = "harina"
			m["fin"] = int(limpio["molino"])
			m["salida"] = 2
		limpio["molino_orden"] = m

	if origen.has("horno_orden"):
		var vh := _validar_horno(origen["horno_orden"])
		if not vh.ok:
			return vh
		limpio["horno_orden"] = vh.datos
	else:
		limpio["horno_orden"] = {"activo": false, "inicio": 0, "fin": 0, "salida": 0}

	if origen.has("luz_parcela"):
		var conv_lp := _a_entero_con_minimo(origen["luz_parcela"], -1)
		if not conv_lp.ok or conv_lp.valor >= parcelas_limpias.size():
			return {"ok": false, "datos": {}, "error": "luz_parcela fuera de rango"}
		limpio["luz_parcela"] = conv_lp.valor
	else:
		limpio["luz_parcela"] = 0 if bool(limpio["luz"]) else -1

	if origen.has("luz_estado"):
		var le: Variant = origen["luz_estado"]
		if typeof(le) != TYPE_STRING or not ESTADOS_LUZ.has(le):
			return {"ok": false, "datos": {}, "error": "luz_estado inválido"}
		limpio["luz_estado"] = str(le)
	else:
		limpio["luz_estado"] = "vigilando" if bool(limpio["luz"]) else "libre"

	if origen.has("luz_trigo_res"):
		var conv_tr := _a_entero_no_negativo(origen["luz_trigo_res"])
		if not conv_tr.ok:
			return {"ok": false, "datos": {}, "error": "luz_trigo_res inválido"}
		limpio["luz_trigo_res"] = conv_tr.valor
	else:
		limpio["luz_trigo_res"] = 0

	var extras_limpios: Array = []
	if origen.has("edificios_extra"):
		if typeof(origen["edificios_extra"]) != TYPE_ARRAY:
			return {"ok": false, "datos": {}, "error": "edificios_extra debe ser arreglo"}
		for item in origen["edificios_extra"]:
			var ve := _validar_edificio_extra(item)
			if not ve.ok:
				return ve
			extras_limpios.append(ve.datos)
	limpio["edificios_extra"] = extras_limpios

	if origen.has("gallinero_orden"):
		var vg := _validar_gallinero(origen["gallinero_orden"])
		if not vg.ok:
			return vg
		limpio["gallinero_orden"] = vg.datos
	else:
		limpio["gallinero_orden"] = {"activo": false, "inicio": 0, "fin": 0, "salida": 0, "grupo": 3}

	if origen.has("colas_estacion"):
		var vcol := _validar_colas(origen["colas_estacion"])
		if not vcol.ok:
			return vcol
		limpio["colas_estacion"] = vcol.datos
	else:
		limpio["colas_estacion"] = {"molino": {}, "horno": {}, "gallinero": {}}

	if origen.has("cria"):
		var vcr := SistemaCria.validar_estado(origen["cria"])
		if not vcr.ok:
			return vcr
		limpio["cria"] = vcr.datos
	else:
		limpio["cria"] = SistemaCria.estado_inicial()

	if origen.has("maquinaria"):
		var vmq := SistemaMaquinaria.validar_estado(origen["maquinaria"])
		if not vmq.ok:
			return vmq
		limpio["maquinaria"] = vmq.datos
	else:
		limpio["maquinaria"] = SistemaMaquinaria.estado_inicial(Catalogo.por_defecto())

	if origen.has("investigacion"):
		var vinv := SistemaInvestigacionEnergia.validar_estado(origen["investigacion"])
		if not vinv.ok:
			return vinv
		limpio["investigacion"] = vinv.datos
	else:
		limpio["investigacion"] = SistemaInvestigacionEnergia.estado_inicial()

	if origen.has("automatizacion"):
		var vaut := SistemaAutomatizacion.validar_estado(origen["automatizacion"])
		if not vaut.ok:
			return vaut
		limpio["automatizacion"] = vaut.datos
	else:
		limpio["automatizacion"] = SistemaAutomatizacion.estado_inicial()

	if origen.has("regiones"):
		var vreg := SistemaRegiones.validar_estado(origen["regiones"])
		if not vreg.ok:
			return vreg
		limpio["regiones"] = vreg.datos
	else:
		limpio["regiones"] = SistemaRegiones.estado_inicial()

	if origen.has("eventos"):
		var vev := SistemaEventos.validar_estado(origen["eventos"])
		if not vev.ok:
			return vev
		limpio["eventos"] = vev.datos
	else:
		limpio["eventos"] = SistemaEventos.estado_inicial()

	if origen.has("equipo"):
		var veq := SistemaEquipo.validar_estado(origen["equipo"])
		if not veq.ok:
			return veq
		limpio["equipo"] = veq.datos
	else:
		limpio["equipo"] = SistemaEquipo.estado_inicial()

	if origen.has("agro"):
		var vag := SistemaAgro.validar_estado(origen["agro"])
		if not vag.ok:
			return vag
		limpio["agro"] = vag.datos
	else:
		limpio["agro"] = SistemaAgro.estado_inicial()

	if origen.has("pedidos_opc"):
		var vpo := SistemaPedidos.validar_estado(origen["pedidos_opc"])
		if not vpo.ok:
			return vpo
		limpio["pedidos_opc"] = vpo.datos
	else:
		limpio["pedidos_opc"] = SistemaPedidos.estado_inicial()

	if origen.has("perfil_granjero"):
		var vpf := SistemaPedidos.validar_perfil(origen["perfil_granjero"])
		if not vpf.ok:
			return vpf
		limpio["perfil_granjero"] = vpf.datos
	else:
		limpio["perfil_granjero"] = SistemaPedidos.perfil_granjero_inicial()

	if origen.has("nombre_chacra"):
		if typeof(origen["nombre_chacra"]) != TYPE_STRING:
			return {"ok": false, "datos": {}, "error": "nombre_chacra inválido"}
		limpio["nombre_chacra"] = SistemaFauna.normalizar_nombre_chacra(str(origen["nombre_chacra"]))
	else:
		limpio["nombre_chacra"] = SistemaFauna.NOMBRE_CHACRA_DEFECTO

	if origen.has("libreta_fauna"):
		var vf := SistemaFauna.validar_libreta(origen["libreta_fauna"])
		if not vf.ok:
			return vf
		limpio["libreta_fauna"] = vf.datos
	else:
		limpio["libreta_fauna"] = {}

	if origen.has("relatos"):
		var vrel := SistemaRelatos.validar_estado(origen["relatos"])
		if not vrel.ok:
			return vrel
		limpio["relatos"] = vrel.datos
	else:
		limpio["relatos"] = SistemaRelatos.estado_inicial()

	if origen.has("seq"):
		var conv_seq := _a_entero_no_negativo(origen["seq"])
		if not conv_seq.ok:
			return {"ok": false, "datos": {}, "error": "seq inválido"}
		limpio["seq"] = conv_seq.valor
	else:
		limpio["seq"] = 0

	var entregas_limpias: Dictionary = {}
	if origen.has("entregas"):
		if typeof(origen["entregas"]) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "entregas debe ser diccionario"}
		for k in origen["entregas"]:
			if typeof(k) != TYPE_STRING or typeof(origen["entregas"][k]) != TYPE_BOOL:
				return {"ok": false, "datos": {}, "error": "entregas.%s inválido" % str(k)}
			entregas_limpias[k] = bool(origen["entregas"][k])
	else:
		if not bool(limpio["pedido"]):
			entregas_limpias["club_pan"] = true
	limpio["entregas"] = entregas_limpias

	limpio["semillas"] = int(inv_limpio["sem_trigo"])
	limpio["trigo"] = int(inv_limpio["trigo"])
	limpio["harina"] = int(inv_limpio["harina"])
	limpio["cosecha"] = int(parcelas_limpias[0]["fin"]) if parcelas_limpias[0]["estado"] == "activa" else 0
	limpio["molino"] = int(limpio["molino_orden"]["fin"])
	limpio["pedido"] = not bool(entregas_limpias.get("club_pan", false))

	return {"ok": true, "datos": limpio, "error": ""}


static func _parcela_defecto(idx: int) -> Dictionary:
	return {
		"id": "parcela_%d" % (idx + 1),
		"celda_x": 4 if idx == 0 else (7 if idx == 1 else 4),
		"celda_y": 5 if idx < 2 else 8,
		"estado": "libre",
		"receta": "",
		"cultivo": "",
		"semilla_prod": "",
		"semillas_res": 0,
		"agua_req": 0,
		"duracion": 0,
		"inicio": 0,
		"fin": 0,
		"salida": 0,
		"familia_previa": "",
		"confirmada_en": 0,
		"orden_seq": 0,
	}


static func _validar_mejoras(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "mejoras debe ser diccionario"}
	var m: Dictionary = raw
	if typeof(m.get("cisterna_ampliada", false)) != TYPE_BOOL:
		return {"ok": false, "datos": {}, "error": "cisterna_ampliada inválido"}
	var galp := _a_entero_no_negativo(m.get("galpon_ampliaciones", 0))
	if not galp.ok:
		return {"ok": false, "datos": {}, "error": "galpon_ampliaciones inválido"}
	var out := {
		"cisterna_ampliada": bool(m.get("cisterna_ampliada", false)),
		"galpon_ampliaciones": galp.valor,
		"goteo_parcelas": {},
		"colas": {},
		"familias_cosechadas": {},
	}
	for clave_dic in ["goteo_parcelas", "colas", "familias_cosechadas"]:
		var sub: Variant = m.get(clave_dic, {})
		if typeof(sub) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "mejoras.%s inválido" % clave_dic}
		for k in sub:
			out[clave_dic][str(k)] = bool(sub[k])
	return {"ok": true, "datos": out, "error": ""}


static func _validar_colas(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "colas_estacion inválido"}
	var out := {"molino": {}, "horno": {}, "gallinero": {}}
	for est in ["molino", "horno", "gallinero"]:
		var q: Variant = (raw as Dictionary).get(est, {})
		if typeof(q) != TYPE_DICTIONARY:
			return {"ok": false, "datos": {}, "error": "cola.%s inválida" % est}
		if not (q as Dictionary).is_empty():
			out[est] = _normalizar_enteros_json(q)
	return {"ok": true, "datos": out, "error": ""}


static func _validar_parcela(raw: Variant, idx: int) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "parcela %d inválida" % idx}
	var p: Dictionary = raw
	var estado_str: Variant = p.get("estado", "")
	if typeof(estado_str) != TYPE_STRING or not ESTADOS_PARCELA.has(estado_str):
		return {"ok": false, "datos": {}, "error": "estado de parcela %d inválido" % idx}

	var out := _parcela_defecto(idx)
	out["estado"] = estado_str
	for k_str in ["id", "receta", "cultivo", "semilla_prod", "familia_previa"]:
		if p.has(k_str):
			if typeof(p[k_str]) != TYPE_STRING:
				return {"ok": false, "datos": {}, "error": "parcela.%s debe ser texto" % k_str}
			out[k_str] = str(p[k_str])

	for k_int in ["celda_x", "celda_y", "semillas_res", "agua_req", "duracion", "inicio", "fin", "salida", "confirmada_en", "orden_seq"]:
		if p.has(k_int):
			var c := _a_entero_no_negativo(p[k_int])
			if not c.ok:
				return {"ok": false, "datos": {}, "error": "parcela.%s inválido" % k_int}
			out[k_int] = c.valor
	if p.has("uso_compost"):
		out["uso_compost"] = bool(p["uso_compost"])
	if p.has("uso_seleccionada"):
		out["uso_seleccionada"] = bool(p["uso_seleccionada"])
	return {"ok": true, "datos": out, "error": ""}


static func _validar_molino(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "molino_orden inválido"}
	var m: Dictionary = raw
	var out := {"receta": "", "producto": "", "inicio": 0, "fin": 0, "salida": 0}
	for k_str in ["receta", "producto"]:
		if m.has(k_str):
			if typeof(m[k_str]) != TYPE_STRING:
				return {"ok": false, "datos": {}, "error": "molino.%s debe ser texto" % k_str}
			out[k_str] = str(m[k_str])
	for k_int in ["inicio", "fin", "salida"]:
		if m.has(k_int):
			var c := _a_entero_no_negativo(m[k_int])
			if not c.ok:
				return {"ok": false, "datos": {}, "error": "molino.%s inválido" % k_int}
			out[k_int] = c.valor
	return {"ok": true, "datos": out, "error": ""}


static func _validar_horno(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "horno_orden inválido"}
	var h: Dictionary = raw
	if typeof(h.get("activo", false)) != TYPE_BOOL:
		return {"ok": false, "datos": {}, "error": "horno.activo inválido"}
	var out := {"activo": bool(h.get("activo", false)), "inicio": 0, "fin": 0, "salida": 0}
	for k in ["inicio", "fin", "salida"]:
		if h.has(k):
			var c := _a_entero_no_negativo(h[k])
			if not c.ok:
				return {"ok": false, "datos": {}, "error": "horno.%s inválido" % k}
			out[k] = c.valor
	return {"ok": true, "datos": out, "error": ""}


static func _validar_edificio_extra(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "edificio extra inválido"}
	var ed: Dictionary = raw
	var id_ed: Variant = ed.get("id", "")
	if typeof(id_ed) != TYPE_STRING or (id_ed as String).is_empty():
		return {"ok": false, "datos": {}, "error": "edificio extra sin id"}
	var cx := _a_entero_no_negativo(ed.get("x", -1))
	var cy := _a_entero_no_negativo(ed.get("y", -1))
	var w := _a_entero_con_minimo(ed.get("ancho", 0), 1)
	var h := _a_entero_con_minimo(ed.get("alto", 0), 1)
	var rot := _a_entero_no_negativo(ed.get("rotacion", 0))
	if not (cx.ok and cy.ok and w.ok and h.ok and rot.ok):
		return {"ok": false, "datos": {}, "error": "geometría inválida en edificio %s" % id_ed}
	if cx.valor + w.valor > 12 or cy.valor + h.valor > 12 or rot.valor > 3:
		return {"ok": false, "datos": {}, "error": "edificio %s fuera de mapa o rotación inválida" % id_ed}
	return {
		"ok": true,
		"datos": {"id": str(id_ed), "x": cx.valor, "y": cy.valor, "ancho": w.valor, "alto": h.valor, "rotacion": rot.valor},
		"error": "",
	}


static func _validar_gallinero(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "gallinero_orden inválido"}
	var g: Dictionary = raw
	if typeof(g.get("activo", false)) != TYPE_BOOL:
		return {"ok": false, "datos": {}, "error": "gallinero.activo inválido"}
	var out := {"activo": bool(g.get("activo", false)), "inicio": 0, "fin": 0, "salida": 0, "grupo": 3}
	for k in ["inicio", "fin", "salida", "grupo"]:
		if g.has(k):
			var c := _a_entero_no_negativo(g[k])
			if not c.ok:
				return {"ok": false, "datos": {}, "error": "gallinero.%s inválido" % k}
			out[k] = c.valor
	return {"ok": true, "datos": out, "error": ""}


static func _leer_json_versionado(ruta: String, agua_max: int) -> Dictionary:
	var texto: String = FileAccess.get_file_as_string(ruta)
	if texto.strip_edges().is_empty():
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "archivo vacío o truncado"}

	var json := JSON.new()
	if json.parse(texto) != OK:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "JSON truncado o dañado"}

	var raiz: Variant = json.data
	if typeof(raiz) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "raíz inválida"}
	var doc: Dictionary = raiz

	var ver := _a_entero_no_negativo(doc.get("version", -1))
	if not ver.ok or ver.valor < 2 or ver.valor > VERSION_ACTUAL:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "versión no soportada"}

	var estado_bruto: Variant = doc.get("estado", null)
	if typeof(estado_bruto) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "estado inválido"}

	var checksum_guardado: Variant = doc.get("checksum", "")
	if typeof(checksum_guardado) != TYPE_STRING or (checksum_guardado as String).is_empty():
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "falta firma de integridad"}

	var normalizado_chk: Dictionary = _normalizar_enteros_json(estado_bruto)
	var esperado: String = JSON.stringify(normalizado_chk, "", true).sha256_text()
	if checksum_guardado != esperado:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": "integridad alterada"}

	var val := validar_estado(estado_bruto, agua_max)
	if not val.ok:
		return {"ok": false, "datos": {}, "version_leida": 0, "error": val.error}

	return {"ok": true, "datos": val.datos, "version_leida": ver.valor, "error": ""}


static func _normalizar_enteros_json(v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT:
		var f: float = float(v)
		if not is_nan(f) and not is_inf(f) and floor(f) == f:
			return int(f)
		return f
	if typeof(v) == TYPE_DICTIONARY:
		var out: Dictionary = {}
		for k in v:
			out[k] = _normalizar_enteros_json(v[k])
		return out
	if typeof(v) == TYPE_ARRAY:
		var arr: Array = []
		for item in v:
			arr.append(_normalizar_enteros_json(item))
		return arr
	return v


static func _leer_v2(ruta: String, agua_max: int) -> Dictionary:
	return _leer_json_versionado(ruta, agua_max)


static func _leer_v1_seguro(ruta: String, agua_max: int) -> Dictionary:
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(ruta)
	if raw.size() < 8:
		return {"ok": false, "datos": {}, "error": "archivo v1 truncado"}
	var largo: int = int(raw.decode_u32(0))
	if largo < 4 or 4 + largo != raw.size():
		return {"ok": false, "datos": {}, "error": "longitud v1 inconsistente o truncada"}
	var encabezado_tipo: int = int(raw.decode_u32(4)) & 0xFFFF
	if encabezado_tipo != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "tipo raíz v1 inválido"}
	var payload: PackedByteArray = raw.slice(4)
	var decodificado: Variant = bytes_to_var(payload)
	if typeof(decodificado) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "no se pudo decodificar diccionario v1"}
	return validar_estado(decodificado, agua_max)


static func _a_entero_no_negativo(valor: Variant) -> Dictionary:
	return _a_entero_con_minimo(valor, 0)


static func _a_entero_con_minimo(valor: Variant, minimo: int) -> Dictionary:
	if typeof(valor) == TYPE_INT:
		if int(valor) < minimo:
			return {"ok": false, "valor": 0}
		return {"ok": true, "valor": int(valor)}
	if typeof(valor) == TYPE_FLOAT:
		var f: float = float(valor)
		if is_nan(f) or is_inf(f) or floor(f) != f or int(f) < minimo:
			return {"ok": false, "valor": 0}
		return {"ok": true, "valor": int(f)}
	return {"ok": false, "valor": 0}
