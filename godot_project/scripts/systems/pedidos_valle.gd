class_name SistemaPedidos
extends RefCounted

## Pedidos opcionales del pueblo renovables cada 6 horas (GDD §8 y §28).
## Muestra 3 pedidos con premio +15% a +30% sobre venta directa (enteros).
## Solo ofrece productos de recetas desbloqueadas; 1 pedido activo por jugador,
## conservado hasta cumplirlo o abandonarlo sin multa.

const PERIODO_RENOVACION_SEG: int = 21600 # 6 horas reales

const CAMISAS_VALIDAS: Array[String] = ["crema", "terracota", "azul", "oliva"]
const SOMBREROS_VALIDOS: Array[String] = ["paja", "boina", "gorra"]

const PLANTILLAS: Array[Dictionary] = [
	{"id": "almacen_trigo", "cliente": "Almacén Paso del Molino", "producto": "trigo", "cantidad": 4, "req_edificio": ""},
	{"id": "feria_arveja", "cliente": "Feria del Valle", "producto": "arveja", "cantidad": 4, "req_edificio": ""},
	{"id": "industria_girasol", "cliente": "Industria Alimenticia", "producto": "girasol", "cantidad": 4, "req_edificio": ""},
	{"id": "super_anco", "cliente": "Supermercado Regional", "producto": "anco", "cantidad": 5, "req_edificio": ""},
	{"id": "panaderia_harina", "cliente": "Panadería del Pueblo", "producto": "harina", "cantidad": 4, "req_edificio": ""},
	{"id": "barda_aceite", "cliente": "Restaurante de La Barda", "producto": "aceite", "cantidad": 2, "req_edificio": ""},
	{"id": "club_huevos_rot", "cliente": "Club Paso del Molino", "producto": "huevo", "cantidad": 6, "req_edificio": "gallinero"},
	{"id": "escuela_pan", "cliente": "Escuela Rural", "producto": "pan", "cantidad": 6, "req_edificio": "horno"},
]


static func estado_inicial() -> Dictionary:
	return {
		"ultimo_ciclo": -1,
		"ofertas": [],
		"activo": {},
		"completados": 0,
	}


static func perfil_granjero_inicial() -> Dictionary:
	return {
		"nombre": "Granjero",
		"camisa": "crema",
		"sombrero": "paja",
	}


static func validar_perfil(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "perfil_granjero inválido"}
	var src: Dictionary = raw
	var nom: String = str(src.get("nombre", "Granjero")).replace("\n", " ").strip_edges()
	if nom.length() > 20:
		nom = nom.substr(0, 20).strip_edges()
	if nom.is_empty():
		nom = "Granjero"
	var cam: String = str(src.get("camisa", "crema"))
	if not CAMISAS_VALIDAS.has(cam):
		cam = "crema"
	var som: String = str(src.get("sombrero", "paja"))
	if not SOMBREROS_VALIDOS.has(som):
		som = "paja"
	return {"ok": true, "datos": {"nombre": nom, "camisa": cam, "sombrero": som}, "error": ""}


static func validar_estado(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "datos": {}, "error": "pedidos_opc debe ser diccionario"}
	var src: Dictionary = raw
	var out: Dictionary = estado_inicial()
	out["ultimo_ciclo"] = int(src.get("ultimo_ciclo", -1))
	out["completados"] = maxi(0, int(src.get("completados", 0)))
	if src.has("ofertas") and typeof(src["ofertas"]) == TYPE_ARRAY:
		var ofs: Array = []
		for item in src["ofertas"]:
			if typeof(item) == TYPE_DICTIONARY:
				ofs.append(_limpiar_pedido(item))
		out["ofertas"] = ofs
	if src.has("activo") and typeof(src["activo"]) == TYPE_DICTIONARY and not (src["activo"] as Dictionary).is_empty():
		out["activo"] = _limpiar_pedido(src["activo"])
	return {"ok": true, "datos": out, "error": ""}


static func _limpiar_pedido(raw: Dictionary) -> Dictionary:
	return {
		"id": str(raw.get("id", "")),
		"cliente": str(raw.get("cliente", "")),
		"producto": str(raw.get("producto", "")),
		"cantidad": maxi(1, int(raw.get("cantidad", 1))),
		"venta_directa": maxi(1, int(raw.get("venta_directa", 1))),
		"premio": maxi(1, int(raw.get("premio", 1))),
		"bono_pct": clampi(int(raw.get("bono_pct", 20)), 15, 30),
		"ciclo": maxi(0, int(raw.get("ciclo", 0))),
	}


static func asegurar_ofertas(
	estado: Dictionary,
	t_actual: int,
	catalogo: Catalogo,
	tiene_gallinero: bool,
	tiene_horno: bool
) -> bool:
	var ciclo: int = maxi(0, int(floor(float(t_actual) / float(PERIODO_RENOVACION_SEG))))
	if int(estado.get("ultimo_ciclo", -1)) == ciclo and not (estado.get("ofertas", []) as Array).is_empty():
		return false

	var elegibles: Array[Dictionary] = []
	for pl in PLANTILLAS:
		var req: String = str(pl["req_edificio"])
		if req == "gallinero" and not tiene_gallinero:
			continue
		if req == "horno" and not tiene_horno:
			continue
		elegibles.append(pl)

	var ofertas: Array = []
	var usados: Dictionary = {}
	for i in range(mini(3, elegibles.size())):
		var idx: int = (ciclo * 3 + i * 2) % elegibles.size()
		while usados.has(idx):
			idx = (idx + 1) % elegibles.size()
		usados[idx] = true
		var pl_sel: Dictionary = elegibles[idx]
		var prod: String = str(pl_sel["producto"])
		var cant: int = int(pl_sel["cantidad"])
		var precio_u: int = int(catalogo.obtener("products", prod).get("price", 2))
		var base_v: int = cant * precio_u
		var pct: int = 15 + ((ciclo * 7 + i * 5) % 16) # 15..30 % exacto (GDD §8)
		var premio: int = int(round(float(base_v) * (1.0 + float(pct) / 100.0)))
		ofertas.append({
			"id": "%s_c%d" % [str(pl_sel["id"]), ciclo],
			"cliente": str(pl_sel["cliente"]),
			"producto": prod,
			"cantidad": cant,
			"venta_directa": base_v,
			"premio": premio,
			"bono_pct": pct,
			"ciclo": ciclo,
		})

	estado["ultimo_ciclo"] = ciclo
	estado["ofertas"] = ofertas
	return true


static func proxima_renovacion_seg(t_actual: int) -> int:
	var ciclo: int = maxi(0, int(floor(float(t_actual) / float(PERIODO_RENOVACION_SEG))))
	return (ciclo + 1) * PERIODO_RENOVACION_SEG - t_actual
