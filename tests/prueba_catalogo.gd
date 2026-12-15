extends SceneTree

## Prueba automatizada de EA-004 (Catálogo en Godot):
## - Carga y validación estricta de los 12 archivos JSON desde res://data/.
## - Conversión a enteros sin truncar fracciones y preservación de campos pendientes null.
## - Rechazo de fracciones ilegales, referencias desconocidas e ids duplicados/inválidos.
## - Integración en chacra.gd conservando los tiempos y balance de Semilla.

const CatalogoScript = preload("res://scripts/core/catalogo.gd")


func _initialize() -> void:
	call_deferred("probar")


func probar() -> void:
	var cat = CatalogoScript.cargar_desde("res://data")
	assert(cat.valido and cat.errores.is_empty())

	var total := 0
	for nombre in CatalogoScript.ARCHIVOS:
		assert(cat.tablas.has(nombre))
		total += cat.tablas[nombre].size()
	assert(total == 66)

	# Enteros convertidos estrictamente a TYPE_INT.
	var reglas: Dictionary = cat.reglas_semilla()
	assert(typeof(reglas["cash"]) == TYPE_INT and reglas["cash"] == 20)
	assert(typeof(reglas["first_wheat_seconds"]) == TYPE_INT and reglas["first_wheat_seconds"] == 30)
	assert(typeof(cat.obtener("recipes", "trigo")["seconds"]) == TYPE_INT and cat.obtener("recipes", "trigo")["seconds"] == 300)
	assert(typeof(cat.obtener("recipes", "harina")["seconds"]) == TYPE_INT and cat.obtener("recipes", "harina")["seconds"] == 600)

	# Campos pendientes permanecen null (no se inventan valores por defecto).
	assert(cat.obtener("products", "sem_trigo")["price"] == null)
	assert(cat.obtener("workers", "ines")["wage"] == null)
	assert(cat.obtener("buildings", "tambo")["cost"] == null)
	assert(cat.obtener("animals", "merino")["recipe"] == null)

	# Helper para clonar las tablas crudas válidas desde disco.
	var crudas_base: Dictionary = _leer_crudas_validas()

	# 1. Rechazar fracción sin truncar (seed_cost = 2.5).
	var con_fraccion: Dictionary = crudas_base.duplicate(true)
	con_fraccion["crops"]["items"][0]["seed_cost"] = 2.5
	var cat_frac = CatalogoScript.desde_diccionarios(con_fraccion)
	assert(not cat_frac.valido and not cat_frac.errores.is_empty())

	# 2. Rechazar referencia desconocida (estación inexistente en receta).
	var con_ref_rota: Dictionary = crudas_base.duplicate(true)
	con_ref_rota["recipes"]["items"][0]["station"] = "estacion_inexistente"
	var cat_ref = CatalogoScript.desde_diccionarios(con_ref_rota)
	assert(not cat_ref.valido and not cat_ref.errores.is_empty())

	# 3. Rechazar producto desconocido en salida de receta.
	var con_prod_roto: Dictionary = crudas_base.duplicate(true)
	con_prod_roto["recipes"]["items"][5]["outputs"] = {"producto_fantasma": 2}
	var cat_prod = CatalogoScript.desde_diccionarios(con_prod_roto)
	assert(not cat_prod.valido and not cat_prod.errores.is_empty())

	# 4. Rechazar id duplicado.
	var con_dup: Dictionary = crudas_base.duplicate(true)
	con_dup["events"]["items"].append({"id": "acequia", "name": "Duplicado", "seconds": 60})
	var cat_dup = CatalogoScript.desde_diccionarios(con_dup)
	assert(not cat_dup.valido and not cat_dup.errores.is_empty())

	# 5. Integración en chacra.gd: tiempos de Semilla idénticos al catálogo.
	var modelo = preload("res://chacra.gd").new(cat)
	assert(modelo.d.pesos == 20 and modelo.d.semillas == 4 and modelo.d.agua == 12)
	assert(modelo.actuar("sembrar", 1000))
	assert(modelo.d.cosecha == 1030) # Primer trigo 30 s
	assert(modelo.actuar("sembrar", 1030))
	assert(modelo.d.cosecha == 1330) # Segundo trigo 300 s
	assert(modelo.actuar("moler", 1330))
	assert(modelo.d.molino == 1930) # Harina 600 s

	print("CATALOGO OK")
	quit()


func _leer_crudas_validas() -> Dictionary:
	var out: Dictionary = {}
	for nombre in CatalogoScript.ARCHIVOS:
		var ruta: String = "res://data".path_join(nombre + ".json")
		out[nombre] = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return out
