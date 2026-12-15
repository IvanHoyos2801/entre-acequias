class_name Catalogo
extends RefCounted

## Cargador y validador estricto del catálogo JSON (esquema 1) desde res://data/.
## Reglas: DATA.md y DECISIONS.md.
## - Valida presencia, tipos, enteros sin truncar fracciones y referencias cruzadas.
## - Conserva null en campos pendientes sin inventar valores por defecto.

const ARCHIVOS: Array[String] = [
	"rules",
	"products",
	"buildings",
	"recipes",
	"crops",
	"animals",
	"workers",
	"missions",
	"regions",
	"events",
	"machinery",
	"research",
]

static var _instancia_defecto: Catalogo = null

var valido: bool = false
var errores: Array[String] = []
var tablas: Dictionary = {}


static func por_defecto() -> Catalogo:
	if _instancia_defecto == null:
		_instancia_defecto = cargar_desde("res://data")
	return _instancia_defecto


static func cargar_desde(ruta_base: String) -> Catalogo:
	var cat := Catalogo.new()
	var crudas: Dictionary = {}
	for nombre in ARCHIVOS:
		var ruta: String = ruta_base.path_join(nombre + ".json")
		if not FileAccess.file_exists(ruta):
			cat.errores.append("Falta archivo de catálogo: %s" % ruta)
			continue
		var texto: String = FileAccess.get_file_as_string(ruta)
		var parsed: Variant = JSON.parse_string(texto)
		if typeof(parsed) != TYPE_DICTIONARY:
			cat.errores.append("JSON inválido en %s" % ruta)
			continue
		crudas[nombre] = parsed

	if not cat.errores.is_empty():
		return cat

	cat._validar_y_cargar(crudas)
	return cat


static func desde_diccionarios(crudas: Dictionary) -> Catalogo:
	var cat := Catalogo.new()
	for nombre in ARCHIVOS:
		if not crudas.has(nombre) or typeof(crudas[nombre]) != TYPE_DICTIONARY:
			cat.errores.append("Falta tabla requerida: %s" % nombre)
	if not cat.errores.is_empty():
		return cat
	cat._validar_y_cargar(crudas)
	return cat


func obtener(tabla: String, id: String) -> Dictionary:
	if not tablas.has(tabla):
		return {}
	return tablas[tabla].get(id, {})


func reglas_semilla() -> Dictionary:
	return obtener("rules", "semilla")


func _validar_y_cargar(crudas: Dictionary) -> void:
	var re_id := RegEx.new()
	re_id.compile("^[a-z][a-z0-9_]*$")

	# Primera pasada: versión, items, ids únicos y nombres no vacíos.
	for nombre in ARCHIVOS:
		var doc: Dictionary = crudas[nombre]
		var ver := _a_entero_estricto(doc.get("version", null), 1)
		if not ver.ok or ver.valor != 1:
			errores.append("%s: versión inválida (se esperaba entero 1)" % nombre)
			continue
		var items: Variant = doc.get("items", null)
		if typeof(items) != TYPE_ARRAY or (items as Array).is_empty():
			errores.append("%s: items debe ser un arreglo no vacío" % nombre)
			continue
		var mapa: Dictionary = {}
		for entrada in items:
			if typeof(entrada) != TYPE_DICTIONARY:
				errores.append("%s: registro no es diccionario" % nombre)
				continue
			var id_val: Variant = entrada.get("id", null)
			var name_val: Variant = entrada.get("name", null)
			if typeof(id_val) != TYPE_STRING or re_id.search(id_val) == null:
				errores.append("%s: id inválido (%s)" % [nombre, str(id_val)])
				continue
			if typeof(name_val) != TYPE_STRING or (name_val as String).strip_edges().is_empty():
				errores.append("%s.%s: name vacío o inválido" % [nombre, id_val])
				continue
			if mapa.has(id_val):
				errores.append("%s: id duplicado (%s)" % [nombre, id_val])
				continue
			mapa[id_val] = entrada.duplicate(true)
		tablas[nombre] = mapa

	if not errores.is_empty():
		return

	# Segunda pasada: tipos estrictos, enteros sin truncar y referencias cruzadas.
	_validar_rules()
	_validar_products()
	_validar_buildings()
	_validar_recipes()
	_validar_crops()
	_validar_animals()
	_validar_workers()
	_validar_missions()
	_validar_regions()
	_validar_events()
	_validar_machinery()
	_validar_research()

	valido = errores.is_empty()


func _validar_rules() -> void:
	for id in tablas["rules"]:
		var r: Dictionary = tablas["rules"][id]
		for campo in ["cash", "seeds"]:
			_convertir_campo_entero(r, "rules." + id, campo, 0, false)
		for campo in ["water_max", "refill_seconds", "capacity", "first_wheat_seconds"]:
			_convertir_campo_entero(r, "rules." + id, campo, 1, false)
	if not tablas["rules"].has("semilla"):
		errores.append("rules: falta registro obligatorio 'semilla'")


func _validar_products() -> void:
	for id in tablas["products"]:
		var p: Dictionary = tablas["products"][id]
		_convertir_campo_entero(p, "products." + id, "price", 1, true)


func _validar_buildings() -> void:
	for id in tablas["buildings"]:
		var b: Dictionary = tablas["buildings"][id]
		_convertir_campo_entero(b, "buildings." + id, "width", 1, true)
		_convertir_campo_entero(b, "buildings." + id, "height", 1, true)
		_convertir_campo_entero(b, "buildings." + id, "cost", 1, true)


func _validar_recipes() -> void:
	var edificios: Dictionary = tablas["buildings"]
	for id in tablas["recipes"]:
		var rec: Dictionary = tablas["recipes"][id]
		var est: Variant = rec.get("station", null)
		if typeof(est) != TYPE_STRING or not edificios.has(est):
			errores.append("recipes.%s: estación desconocida (%s)" % [id, str(est)])
		_convertir_campo_entero(rec, "recipes." + id, "water", 0, false)
		_convertir_campo_entero(rec, "recipes." + id, "seconds", 1, false)
		_validar_mapa_productos(rec, "recipes." + id, "inputs", false)
		_validar_mapa_productos(rec, "recipes." + id, "outputs", true)


func _validar_crops() -> void:
	var productos: Dictionary = tablas["products"]
	var recetas: Dictionary = tablas["recipes"]
	for id in tablas["crops"]:
		var c: Dictionary = tablas["crops"][id]
		if typeof(c.get("family", null)) != TYPE_STRING or (c["family"] as String).is_empty():
			errores.append("crops.%s: family inválida" % id)
		var sem: Variant = c.get("seed", null)
		if typeof(sem) != TYPE_STRING or not productos.has(sem):
			errores.append("crops.%s: seed desconocida (%s)" % [id, str(sem)])
		_convertir_campo_entero(c, "crops." + id, "seed_cost", 1, false)
		if not recetas.has(id):
			errores.append("crops.%s: falta receta coincidente '%s'" % [id, id])
		else:
			var outs: Variant = recetas[id].get("outputs", {})
			if typeof(outs) != TYPE_DICTIONARY or not (outs as Dictionary).has(id):
				errores.append("crops.%s: la receta '%s' no produce '%s'" % [id, id, id])


func _validar_animals() -> void:
	var recetas: Dictionary = tablas["recipes"]
	for id in tablas["animals"]:
		var a: Dictionary = tablas["animals"][id]
		_convertir_campo_entero(a, "animals." + id, "group_size", 1, false)
		var rec: Variant = a.get("recipe", null)
		if rec != null and (typeof(rec) != TYPE_STRING or not recetas.has(rec)):
			errores.append("animals.%s: receta desconocida (%s)" % [id, str(rec)])


func _validar_workers() -> void:
	for id in tablas["workers"]:
		var w: Dictionary = tablas["workers"][id]
		if typeof(w.get("job", null)) != TYPE_STRING or (w["job"] as String).is_empty():
			errores.append("workers.%s: job inválido" % id)
		_convertir_campo_entero(w, "workers." + id, "wage", 1, true)


func _validar_missions() -> void:
	for id in tablas["missions"]:
		var m: Dictionary = tablas["missions"][id]
		_validar_mapa_productos(m, "missions." + id, "inputs", true)
		_convertir_campo_entero(m, "missions." + id, "reward", 1, false)
		if typeof(m.get("once", null)) != TYPE_BOOL:
			errores.append("missions.%s: once debe ser booleano" % id)


func _validar_regions() -> void:
	for id in tablas["regions"]:
		var reg: Dictionary = tablas["regions"][id]
		if typeof(reg.get("town", null)) != TYPE_STRING or (reg["town"] as String).is_empty():
			errores.append("regions.%s: town inválido" % id)


func _validar_events() -> void:
	for id in tablas["events"]:
		var ev: Dictionary = tablas["events"][id]
		_convertir_campo_entero(ev, "events." + id, "seconds", 1, false)


func _validar_machinery() -> void:
	for id in tablas["machinery"]:
		var maq: Dictionary = tablas["machinery"][id]
		_convertir_campo_entero(maq, "machinery." + id, "power_cv", 1, false)
		_convertir_campo_entero(maq, "machinery." + id, "fuel", 0, false)
		_convertir_campo_entero(maq, "machinery." + id, "wage", 0, false)
		_convertir_campo_entero(maq, "machinery." + id, "capacity", 1, true)


func _validar_research() -> void:
	for id in tablas["research"]:
		var inv: Dictionary = tablas["research"][id]
		_validar_mapa_productos(inv, "research." + id, "inputs", true)
		_convertir_campo_entero(inv, "research." + id, "cost", 1, false)
		_convertir_campo_entero(inv, "research." + id, "seconds", 1, false)


func _validar_mapa_productos(reg: Dictionary, contexto: String, campo: String, exigir_no_vacio: bool) -> void:
	if not reg.has(campo) or typeof(reg[campo]) != TYPE_DICTIONARY:
		errores.append("%s.%s: se esperaba diccionario" % [contexto, campo])
		return
	var mapa: Dictionary = reg[campo]
	if exigir_no_vacio and mapa.is_empty():
		errores.append("%s.%s: no puede estar vacío" % [contexto, campo])
		return
	var productos: Dictionary = tablas["products"]
	var normalizado: Dictionary = {}
	for prod_id in mapa:
		if typeof(prod_id) != TYPE_STRING or not productos.has(prod_id):
			errores.append("%s.%s: producto desconocido (%s)" % [contexto, campo, str(prod_id)])
			continue
		var conv := _a_entero_estricto(mapa[prod_id], 1)
		if not conv.ok:
			errores.append("%s.%s.%s: cantidad entera inválida (%s)" % [contexto, campo, prod_id, str(mapa[prod_id])])
			continue
		normalizado[prod_id] = conv.valor
	reg[campo] = normalizado


func _convertir_campo_entero(reg: Dictionary, contexto: String, campo: String, minimo: int, permitir_nulo: bool) -> void:
	if not reg.has(campo):
		errores.append("%s: falta campo '%s'" % [contexto, campo])
		return
	var valor: Variant = reg[campo]
	if valor == null:
		if not permitir_nulo:
			errores.append("%s.%s: no puede ser null" % [contexto, campo])
		return
	var conv := _a_entero_estricto(valor, minimo)
	if not conv.ok:
		errores.append("%s.%s: entero inválido (%s)" % [contexto, campo, str(valor)])
		return
	reg[campo] = conv.valor


static func _a_entero_estricto(valor: Variant, minimo: int = 0) -> Dictionary:
	if typeof(valor) == TYPE_INT:
		if int(valor) < minimo:
			return {"ok": false, "valor": 0}
		return {"ok": true, "valor": int(valor)}
	if typeof(valor) == TYPE_FLOAT:
		var f: float = float(valor)
		if is_nan(f) or is_inf(f) or floor(f) != f:
			return {"ok": false, "valor": 0}
		var entero: int = int(f)
		if entero < minimo:
			return {"ok": false, "valor": 0}
		return {"ok": true, "valor": entero}
	return {"ok": false, "valor": 0}
