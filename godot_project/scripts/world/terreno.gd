class_name Terreno
extends Node2D

## Vista isométrica del terreno de La Vuelta (grilla 12 x 12, baldosas 64 x 32).
## Presenta ambas parcelas activas (4,5) y (7,5), cultivos, molino compartido,
## cisterna, acequia con puente y protagonista. Nunca muta economía ni inventario.

signal parcela_seleccionada(celda: Vector2i, activa: bool)
signal parcela_elegida(indice: int, celda: Vector2i)
signal celda_pulsada(celda: Vector2i)
signal seleccion_limpiada()
signal construccion_celda_cambiada(celda: Vector2i)
signal construccion_rotar_solicitada()
signal cartel_pulsado()
signal fauna_pulsada(especie_id: String)
signal mascota_pulsada()
signal visitante_pulsado()
signal orientacion_cambiada(nueva_orientacion: int)
signal seguir_protagonista_solicitado()

const ORIGEN_GRILLA: Vector2 = Vector2(640.0, 128.0)
const CARTEL_CELDA: Vector2i = Vector2i(2, 7)
const PAMPA_CELDA: Vector2i = Vector2i(3, 2)
const VISITANTE_CELDA: Vector2i = Vector2i(2, 2)
const PARCELA_ACTIVA: Vector2i = Vector2i(4, 5)
const PARCELA_FUTURA: Vector2i = Vector2i(7, 5)
const PARCELA_1: Vector2i = Vector2i(4, 5)
const PARCELA_2: Vector2i = Vector2i(7, 5)
const PARCELAS_CELDAS: Array[Vector2i] = [Vector2i(4, 5), Vector2i(7, 5)]
const ACEQUIA_COLUMNA: int = 9
const PUENTE_CELDA: Vector2i = Vector2i(9, 5)
const CELDA_INICIAL_PROTAGONISTA: Vector2i = Vector2i(3, 6)

const EDIFICIOS: Array[Dictionary] = [
	{"id": "casa", "nombre": "Casa", "inicio": Vector2i(1, 0), "tam": Vector2i(3, 2)},
	{"id": "galpon", "nombre": "Galpón", "inicio": Vector2i(4, 0), "tam": Vector2i(3, 2)},
	{"id": "molino", "nombre": "Molino", "inicio": Vector2i(7, 0), "tam": Vector2i(2, 2)},
	{"id": "cisterna", "nombre": "Cisterna", "inicio": Vector2i(7, 2), "tam": Vector2i(2, 2)},
]

# Paleta oficial de La Vuelta en primavera (documentation/02-Arte.md)
const COLOR_FONDO: Color = Color("5c8d36")
const COLOR_PASTO_A: Color = Color("7cb342")
const COLOR_PASTO_B: Color = Color("73aa3c")
const COLOR_BORDE_GRILLA: Color = Color(0.24, 0.38, 0.14, 0.35)
const COLOR_ACEQUIA: Color = Color("24a8c8")
const COLOR_ACEQUIA_BRILLO: Color = Color("76e0f5")
const COLOR_ORILLA: Color = Color("8c7b65")
const COLOR_PUENTE: Color = Color("a67444")
const COLOR_TIERRA_SECA: Color = Color("8b5e3c")
const COLOR_TIERRA_HUMEDA: Color = Color("5e3c23")
const COLOR_SELECCION: Color = Color("006b60")
const COLOR_RESALTADO: Color = Color("f6b94b")
const COLOR_CREMA: Color = Color("fff1d2")
const COLOR_CARBON: Color = Color("242426")

@onready var camara: CamaraChacra = $Camara
@onready var protagonista: Protagonista = $Protagonista

const ESTACIONES_VALIDAS: Array[String] = ["primavera", "verano", "otono", "invierno"]
const FRANJAS_HORARIAS: Array[String] = ["mediodia", "atardecer", "noche", "manana"]
const NOMBRES_FRANJA: Dictionary = {
	"mediodia": "Mediodía",
	"atardecer": "Atardecer",
	"noche": "Noche",
	"manana": "Mañana",
}
const FONDOS_ESTACION: Dictionary = {
	"primavera": Color("6da638"),
	"verano": Color("5d962e"),
	"otono": Color("918430"),
	"invierno": Color("5f7567"),
}
const ALAMOS_BORDE: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 4),
	Vector2i(10, 0), Vector2i(11, 0), Vector2i(11, 1), Vector2i(11, 3), Vector2i(11, 10), Vector2i(11, 11),
]
const ALAMOS_EXTERIOR: Array[Vector2i] = [
	Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(2, -1), Vector2i(4, -1), Vector2i(6, -1), Vector2i(8, -1),
	Vector2i(-2, 2), Vector2i(-1, 1), Vector2i(-1, 3), Vector2i(-1, 6), Vector2i(-1, 9), Vector2i(-2, 7),
	Vector2i(10, -2), Vector2i(10, -1), Vector2i(11, -2), Vector2i(12, 0), Vector2i(12, 2), Vector2i(12, 5), Vector2i(12, 8), Vector2i(13, 3),
]
const FRUTALES_VALLE: Array[Vector2i] = [
	Vector2i(-2, 0), Vector2i(-1, 4), Vector2i(-2, 5), Vector2i(-1, 7),
	Vector2i(11, 2), Vector2i(12, 4), Vector2i(11, 7), Vector2i(12, 9),
]
const JUNCOS_ACEQUIA: Array[Vector2i] = [
	Vector2i(9, -2), Vector2i(9, 1), Vector2i(9, 3), Vector2i(9, 8), Vector2i(9, 10), Vector2i(9, 13),
]
const CAMINO_LAJAS: Array[Vector2i] = [
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5),
	Vector2i(5, 5), Vector2i(6, 5), Vector2i(8, 5),
]

var celda_hover: Vector2i = Grilla.CELDA_INVALIDA
var celda_seleccionada: Vector2i = Grilla.CELDA_INVALIDA
var anim_tiempo: float = 0.0
var angulo_aspas: float = 0.0
var estacion_actual: String = "primavera"
var clima_actual: String = "despejado"
var _clima_previo: String = "despejado"
var arcoiris_restante: float = 0.0
var franja_horaria: String = "mediodia"
var orientacion_vista: int = 0
var movimiento_reducido: bool = false
var modo_construccion: bool = false
var preview_construccion: Dictionary = {}
var _sprites: Dictionary = {}
var _sprites_hd: Dictionary = {}
var total_texturas_pbr: int = 0
var sol_valle: DirectionalLight2D = null
var luz_farol_valle: PointLight2D = null
var instancias_prado: MultiMeshInstance2D = null
var capa_primer_plano: CapaPrimerPlano = null
var _mat_instancias: ShaderMaterial = null
var textos_flotantes: Array[Dictionary] = []
var particulas_evento: Array[Dictionary] = []
var rebotes_celda: Dictionary = {}
var _cache_fondo_clave: String = ""
var _cache_fondo_p0: Array[Vector2] = []
var _cache_fondo_p2: Array[Vector2] = []
var _cache_fondo_p3: Array[Vector2] = []
var _cache_fondo_agua: Array[Vector2] = []
var _cache_fondo_arb_sombras: Array[Vector2] = []
var _cache_fondo_arb: Array[Vector2] = []
var _cache_fondo_flor: Array[Vector2] = []
var _cache_fondo_lav: Array[Vector2] = []
var _cache_fondo_marg: Array[Vector2] = []
var _cache_fondo_roca: Array[Vector2] = []
const _OVAL_COS: PackedFloat32Array = [1.0, 0.866025, 0.5, 0.0, -0.5, -0.866025, -1.0, -0.866025, -0.5, 0.0, 0.5, 0.866025]
const _OVAL_SIN: PackedFloat32Array = [0.0, 0.5, 0.866025, 1.0, 0.866025, 0.5, 0.0, -0.5, -0.866025, -1.0, -0.866025, -0.5]

var estado_vista: Dictionary = {
	"cosecha_activa": false,
	"cosecha_progreso": 0.0,
	"cosecha_texto": "libre",
	"parcelas": [
		{"estado": "libre", "cultivo": "", "nombre": "", "progreso": 0.0, "texto": "libre", "familia_previa": ""},
		{"estado": "libre", "cultivo": "", "nombre": "", "progreso": 0.0, "texto": "libre", "familia_previa": ""},
	],
	"edificios_extra": [],
	"gallinero_activo": false,
	"gallinero_texto": "libre",
	"horno_activo": false,
	"horno_texto": "libre",
	"espacio_usado": 4,
	"espacio_max": 40,
	"trigo_en_galpon": 0,
	"harina_en_galpon": 0,
	"molino_activo": false,
	"molino_nombre": "",
	"molino_texto": "libre",
	"luz_activa": false,
	"luz_parcela": -1,
	"luz_estado": "libre",
	"agua": 12,
	"agua_max": 12,
	"nombre_chacra": "Chacra La Vuelta",
	"libreta_fauna": {},
	"agro_compostera": false,
	"agro_colmenar": false,
	"equipo_visibles": [],
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cargar_sprites()
	RigPersonaje.asegurar_cargado()
	if not _sprites_hd.is_empty():
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if protagonista:
		protagonista.configurar(CELDA_INICIAL_PROTAGONISTA, ORIGEN_GRILLA)
		protagonista.paso_a_celda.connect(func(_c: Vector2i) -> void:
			queue_redraw()
			if capa_primer_plano:
				capa_primer_plano.queue_redraw()
		)
		protagonista.llego_a_destino.connect(func(_c: Vector2i) -> void:
			queue_redraw()
			if capa_primer_plano:
				capa_primer_plano.queue_redraw()
		)
		if protagonista.has_signal("paso_polvo") and not protagonista.paso_polvo.is_connected(lanzar_polvo_pisada):
			protagonista.paso_polvo.connect(lanzar_polvo_pisada)
	_inicializar_pipeline_25d()
	queue_redraw()


func _cargar_sprites() -> void:
	var nombres: Array[String] = [
		"terrain_grass", "terrain_grass_v2", "terrain_grass_v3",
		"terrain_grass_verano", "terrain_grass_otono", "terrain_grass_invierno",
		"terrain_soil", "terrain_soil_wet", "terrain_water", "terrain_water_2", "terrain_water_3", "terrain_water_4", "terrain_bridge",
		"sluice_gate", "sluice_gate_2", "bush_flowers",
		"shrub_valley", "lavender_clump", "daisy_patch", "rock_valley",
		"reeds_bank", "woodpile_bench", "hay_bales", "water_trough",
		"apple_tree_primavera", "apple_tree_verano", "apple_tree_otono", "apple_tree_invierno",
		"crop_wheat_1", "crop_wheat_2", "crop_wheat_3", "crop_pea", "crop_sunflower", "crop_pumpkin",
		"house_base", "house_roof", "shed", "cistern", "coop_hens", "coop_hens_2", "oven_idle", "oven_lit",
		"jam_house", "jam_house_2", "winery_house", "winery_house_2",
		"decor_lamp", "decor_bench", "decor_pergola", "decor_fountain", "decor_willow", "decor_flowerbox",
		"pet_pampa", "pet_pampa_2", "pet_pampa_3", "pet_pampa_4",
		"worker_luz", "worker_luz_2", "worker_luz_3", "worker_luz_4",
		"worker_malena", "worker_malena_2", "worker_malena_3", "worker_malena_4",
		"worker_ramiro", "worker_ramiro_2", "worker_ramiro_3", "worker_ramiro_4",
		"worker_nadia", "worker_nadia_2", "worker_nadia_3", "worker_nadia_4",
		"tree_primavera", "tree_verano", "tree_otono", "tree_invierno",
		"tree_primavera_b", "tree_verano_b", "tree_otono_b", "tree_invierno_b", "tractor",
		"windmill_base", "composter", "apiary", "sign_post",
		"fauna_tero", "fauna_tero_2", "fauna_hornero", "fauna_hornero_2", "fauna_choique", "fauna_choique_2",
		"fauna_zorro", "fauna_zorro_2", "fauna_carpintero", "fauna_carpintero_2",
		"sparkle_harvest",
	]
	for n in nombres:
		var ruta: String = "res://assets/sprites/%s.png" % n
		if ResourceLoader.exists(ruta):
			_sprites[n] = load(ruta)
	var nombres_hd: Array[String] = [
		"house_hd", "shed_hd", "cistern_hd", "coop_hd", "jam_house_hd", "winery_hd",
		"oven_hd", "oven_lit_hd", "windmill_hd", "tractor_hd", "apiary_hd", "composter_hd", "sign_post_hd",
		"pet_pampa_hd", "worker_luz_hd", "worker_malena_hd", "worker_ramiro_hd", "worker_nadia_hd",
		"crop_wheat_1_hd", "crop_wheat_2_hd", "crop_wheat_3_hd", "crop_pea_hd", "crop_sunflower_hd", "crop_pumpkin_hd",
		"decor_lamp_hd", "decor_bench_hd", "decor_fountain_hd", "decor_flowerbox_hd",
		"tree_primavera_hd", "tree_verano_hd", "tree_otono_hd", "tree_invierno_hd",
		"apple_tree_primavera_hd", "apple_tree_verano_hd", "apple_tree_otono_hd", "apple_tree_invierno_hd",
	]
	total_texturas_pbr = 0
	for nhd in nombres_hd:
		var rhd: String = "res://assets/sprites_hd/%s.png" % nhd
		if ResourceLoader.exists(rhd):
			var tex_dif: Texture2D = load(rhd)
			var r_n: String = "res://assets/sprites_pbr/%s_n.png" % nhd
			var r_s: String = "res://assets/sprites_pbr/%s_s.png" % nhd
			if ResourceLoader.exists(r_n) and ResourceLoader.exists(r_s):
				var ct := CanvasTexture.new()
				ct.diffuse_texture = tex_dif
				ct.normal_texture = load(r_n)
				ct.specular_texture = load(r_s)
				ct.specular_shininess = 0.72
				ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				_sprites_hd[nhd] = ct
				total_texturas_pbr += 1
			else:
				_sprites_hd[nhd] = tex_dif


func _spr(nombre: String) -> Texture2D:
	return _sprites.get(nombre, null)


func _spr_hd(nombre: String) -> Texture2D:
	return _sprites_hd.get(nombre, null)


func _tex_agua_animada() -> Texture2D:
	if movimiento_reducido:
		return _spr("terrain_water")
	var idx_w: int = int(anim_tiempo * 4.8) % 4
	match idx_w:
		1:
			return _spr("terrain_water_2") if _spr("terrain_water_2") else _spr("terrain_water")
		2:
			return _spr("terrain_water_3") if _spr("terrain_water_3") else _spr("terrain_water_2")
		3:
			return _spr("terrain_water_4") if _spr("terrain_water_4") else _spr("terrain_water")
		_:
			return _spr("terrain_water")


func techo_casa_atenuado() -> bool:
	# Atenuar el techo de la casa cuando el protagonista o una selección se sitúa detrás de ella (02-Arte.md).
	var cel_av: Vector2i = protagonista.celda_actual if protagonista else Grilla.CELDA_INVALIDA
	for c in [cel_av, celda_seleccionada]:
		if c.x >= 0 and c.x <= 3 and c.y >= 0 and c.y <= 2:
			return true
	return false


func _process(delta: float) -> void:
	anim_tiempo += delta
	var necesita_redibujo: bool = false
	if estado_vista.get("molino_activo", false):
		angulo_aspas = fmod(angulo_aspas + delta * 2.2, TAU)
		necesita_redibujo = true
	elif not movimiento_reducido:
		var vel_brisa: float = 0.72 if clima_actual == "brisa" else 0.34
		angulo_aspas = fmod(angulo_aspas + delta * vel_brisa, TAU)
	if estado_vista.get("cosecha_activa", false) or estado_vista.get("luz_activa", false):
		necesita_redibujo = true
	if protagonista and protagonista.esta_caminando():
		necesita_redibujo = true
	if not textos_flotantes.is_empty():
		var vivos: Array[Dictionary] = []
		for tf in textos_flotantes:
			tf["edad"] = float(tf["edad"]) + delta
			if float(tf["edad"]) < float(tf["duracion"]):
				vivos.append(tf)
		textos_flotantes = vivos
		necesita_redibujo = true
	if not particulas_evento.is_empty():
		var vivas_p: Array[Dictionary] = []
		for pt in particulas_evento:
			pt["edad"] = float(pt["edad"]) + delta
			if float(pt["edad"]) < float(pt["duracion"]):
				if not movimiento_reducido:
					var vel: Vector2 = pt["vel"]
					pt["pos"] = (pt["pos"] as Vector2) + vel * delta
					vel.y += 110.0 * delta
					pt["vel"] = vel
				vivas_p.append(pt)
		particulas_evento = vivas_p
		necesita_redibujo = true
	if not rebotes_celda.is_empty():
		var borrar_r: Array = []
		for k in rebotes_celda.keys():
			var t_r: float = float(rebotes_celda[k]) + delta
			if t_r >= 0.34:
				borrar_r.append(k)
			else:
				rebotes_celda[k] = t_r
		for kb in borrar_r:
			rebotes_celda.erase(kb)
		necesita_redibujo = true
	if arcoiris_restante > 0.0:
		arcoiris_restante = maxf(0.0, arcoiris_restante - delta)
		necesita_redibujo = true
	if not movimiento_reducido:
		necesita_redibujo = true
	if necesita_redibujo:
		queue_redraw()
		if capa_primer_plano:
			capa_primer_plano.queue_redraw()


func _cm(celda: Vector2i) -> Vector2:
	return Grilla.celda_a_mundo_orientada(celda, ORIGEN_GRILLA, orientacion_vista)


func _rc(celda: Vector2i) -> PackedVector2Array:
	return Grilla.rombo_celda_orientada(celda, ORIGEN_GRILLA, orientacion_vista)


func _rr(ini: Vector2i, w: int, h: int) -> PackedVector2Array:
	return Grilla.rombo_rectangulo_orientado(ini, w, h, ORIGEN_GRILLA, orientacion_vista)


func girar_vista(delta: int) -> int:
	orientacion_vista = posmod(orientacion_vista + delta, 4)
	if protagonista:
		protagonista.sincronizar_orientacion(orientacion_vista)
	_poblar_instancias_prado()
	_sincronizar_pipeline_25d()
	orientacion_cambiada.emit(orientacion_vista)
	queue_redraw()
	return orientacion_vista


func lanzar_texto_flotante(celda: Vector2i, texto: String, color: Color = COLOR_RESALTADO) -> void:
	if texto.is_empty():
		return
	var pos: Vector2 = _cm(celda) + Vector2(0.0, -34.0)
	textos_flotantes.append({
		"pos": pos,
		"texto": texto,
		"color": color,
		"edad": 0.0,
		"duracion": 1.6,
	})
	queue_redraw()


func animar_rebote_celda(celda: Vector2i) -> void:
	if movimiento_reducido or not Grilla.en_limites(celda):
		return
	rebotes_celda[celda] = 0.0
	queue_redraw()


func _escala_rebote(celda: Vector2i) -> Vector2:
	if movimiento_reducido or not rebotes_celda.has(celda):
		return Vector2.ONE
	var u: float = clampf(float(rebotes_celda[celda]) / 0.34, 0.0, 1.0)
	var amp: float = sin(u * PI * 2.0) * (1.0 - u) * 0.14
	return Vector2(1.0 + amp, 1.0 - amp)


func lanzar_polvo_pisada(pos_mundo: Vector2) -> void:
	if movimiento_reducido or particulas_evento.size() > 64:
		return
	for i in range(2):
		particulas_evento.append({
			"pos": pos_mundo + Vector2(float(i * 4 - 2), -1.0),
			"vel": Vector2(float(i * 12 - 6), -14.0 - float(i) * 4.0),
			"color": Color(0.86, 0.78, 0.62, 0.72),
			"radio": 1.6,
			"edad": 0.0,
			"duracion": 0.35,
		})
	queue_redraw()


func lanzar_particulas(celda: Vector2i, tipo: String = "cosecha") -> void:
	# Nivel 5/5 + v3.0: micro-feedback visual liviano al sembrar, regar, cosechar, cobrar o construir
	var base: Vector2 = _cm(celda) + Vector2(0.0, -14.0)
	var paleta: Array[Color] = [Color("ffd94a"), Color("fff5c2"), Color("8de356")]
	match tipo:
		"sembrar":
			paleta = [Color("78b842"), Color("b4e86b"), Color("59dcf2")]
		"agua":
			paleta = [Color("22b0d1"), Color("59dcf2"), Color("d4f9ff")]
		"moneda":
			paleta = [Color("ffd24c"), Color("fff2a6"), Color("f6b94b")]
		"construir":
			paleta = [Color("fff1d2"), Color("f6b94b"), Color("d4c4a1")]
	var total: int = 4 if movimiento_reducido else 12
	for i in range(total):
		var ang: float = -PI * 0.85 + (float(i) / maxf(1.0, float(total - 1))) * (PI * 0.70)
		var spd: float = 34.0 + float((i * 17) % 28)
		particulas_evento.append({
			"pos": base + Vector2(float((i % 3) - 1) * 5.0, 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 16.0),
			"color": paleta[i % paleta.size()],
			"radio": 2.0 + float(i % 2) * 0.8,
			"edad": 0.0,
			"duracion": 0.75 + float(i % 3) * 0.14,
		})
	queue_redraw()


func actualizar_estado(nuevo_estado: Dictionary) -> void:
	estado_vista = nuevo_estado.duplicate(true)
	asegurar_protagonista_fuera_de_obstaculo()
	queue_redraw()


func configurar_preview_construccion(activo: bool, datos: Dictionary = {}) -> void:
	modo_construccion = activo
	preview_construccion = datos.duplicate(true) if activo else {}
	queue_redraw()


func obtener_celda_en_pantalla(pos_pantalla: Vector2) -> Vector2i:
	if camara:
		var punto_mundo: Vector2 = camara.pantalla_a_mundo(pos_pantalla)
		return Grilla.mundo_a_celda_orientada(punto_mundo, ORIGEN_GRILLA, orientacion_vista)
	var inv_transform: Transform2D = get_global_transform_with_canvas().affine_inverse()
	return Grilla.mundo_a_celda_orientada(inv_transform * pos_pantalla, ORIGEN_GRILLA, orientacion_vista)


func obtener_pantalla_de_celda(celda: Vector2i) -> Vector2:
	var punto_mundo: Vector2 = _cm(celda)
	if camara:
		return camara.mundo_a_pantalla(punto_mundo)
	return get_global_transform_with_canvas() * punto_mundo


func mover_protagonista_a(destino: Vector2i) -> bool:
	if not protagonista:
		return false
	var ok: bool = protagonista.ir_a(destino, es_celda_transitable)
	if ok:
		queue_redraw()
	return ok


func acercar_protagonista_a(objetivo: Vector2i) -> bool:
	# v4.6.0: desplazamiento visual natural hacia la parcela, edificio o mascota con la que interactuás (nunca altera relojes).
	if not protagonista:
		return false
	if protagonista.celda_actual == objetivo:
		return true
	if es_celda_transitable(objetivo):
		return mover_protagonista_a(objetivo)
	var mejor_cel := Grilla.CELDA_INVALIDA
	var mejor_dist: int = 999
	var vecinos_ord: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for d_vec in vecinos_ord:
		var cand: Vector2i = objetivo + d_vec
		if es_celda_transitable(cand):
			var dist: int = abs(cand.x - protagonista.celda_actual.x) + abs(cand.y - protagonista.celda_actual.y)
			if dist < mejor_dist:
				mejor_dist = dist
				mejor_cel = cand
	if mejor_cel != Grilla.CELDA_INVALIDA and mejor_cel != protagonista.celda_actual:
		return mover_protagonista_a(mejor_cel)
	return false


func es_acequia(celda: Vector2i) -> bool:
	return celda.x == ACEQUIA_COLUMNA and celda != PUENTE_CELDA


func es_puente(celda: Vector2i) -> bool:
	return celda == PUENTE_CELDA


func indice_parcela_en_celda(celda: Vector2i) -> int:
	var lista: Array = estado_vista.get("parcelas", [])
	for i in range(lista.size()):
		var p: Dictionary = lista[i]
		var cx: int = int(p.get("celda_x", PARCELAS_CELDAS[i].x if i < PARCELAS_CELDAS.size() else -1))
		var cy: int = int(p.get("celda_y", PARCELAS_CELDAS[i].y if i < PARCELAS_CELDAS.size() else -1))
		if celda.x == cx and celda.y == cy:
			return i
	for i in range(PARCELAS_CELDAS.size()):
		if PARCELAS_CELDAS[i] == celda:
			return i
	return -1


func edificio_en_celda(celda: Vector2i) -> String:
	for ed in EDIFICIOS:
		var ini: Vector2i = ed["inicio"]
		var tam: Vector2i = ed["tam"]
		if celda.x >= ini.x and celda.x < ini.x + tam.x and celda.y >= ini.y and celda.y < ini.y + tam.y:
			return ed["id"]
	for ext in estado_vista.get("edificios_extra", []):
		var ex: int = int(ext["x"])
		var ey: int = int(ext["y"])
		var ew: int = int(ext["ancho"])
		var eh: int = int(ext["alto"])
		if celda.x >= ex and celda.x < ex + ew and celda.y >= ey and celda.y < ey + eh:
			return str(ext["id"])
	return ""


func decoracion_en_celda(celda: Vector2i) -> Dictionary:
	for dec in estado_vista.get("decoraciones", []):
		if int((dec as Dictionary).get("x", -1)) == celda.x and int((dec as Dictionary).get("y", -1)) == celda.y:
			return dec
	return {}


func es_celda_transitable(celda: Vector2i) -> bool:
	if not Grilla.en_limites(celda):
		return false
	if es_acequia(celda):
		return false
	if edificio_en_celda(celda) != "":
		return false
	if not decoracion_en_celda(celda).is_empty():
		return false
	if celda == CARTEL_CELDA:
		return false
	if celda == Vector2i(4, 2) or celda == Vector2i(5, 3):
		return false
	if int(estado_vista.get("maquinaria_cantidad", 0)) > 0 and celda == Vector2i(5, 2):
		return false
	if bool(estado_vista.get("agro_compostera", false)) and celda == Vector2i(1, 4):
		return false
	if bool(estado_vista.get("agro_colmenar", false)) and celda == Vector2i(6, 7):
		return false
	return true


func asegurar_protagonista_fuera_de_obstaculo() -> void:
	if not protagonista:
		return
	# Si el protagonista quedó dentro de un edificio recién construido/movido, desplazarlo a la celda libre más cercana
	if not es_celda_transitable(protagonista.celda_actual):
		var origen := protagonista.celda_actual
		var visitadas: Dictionary = {origen: true}
		var cola: Array[Vector2i] = [origen]
		var idx: int = 0
		var destino_seguro := CELDA_INICIAL_PROTAGONISTA
		while idx < cola.size():
			var act: Vector2i = cola[idx]
			idx += 1
			if es_celda_transitable(act):
				destino_seguro = act
				break
			for d_v in Navegacion.DIRECCIONES:
				var vec := act + d_v
				if Grilla.en_limites(vec) and not visitadas.has(vec):
					visitadas[vec] = true
					cola.append(vec)
		protagonista.configurar(destino_seguro, ORIGEN_GRILLA)
	elif protagonista.esta_caminando():
		# Si un edificio nuevo cortó la ruta activa, recalcular o detener antes del obstáculo
		for paso in protagonista.ruta:
			if not es_celda_transitable(paso):
				var dest: Vector2i = protagonista.ruta[protagonista.ruta.size() - 1]
				if not protagonista.ir_a(dest, es_celda_transitable):
					protagonista.ruta.clear()
				break


func seleccionar_celda(celda: Vector2i) -> String:
	if not Grilla.en_limites(celda):
		celda_seleccionada = Grilla.CELDA_INVALIDA
		seleccion_limpiada.emit()
		queue_redraw()
		return "fuera"

	celda_seleccionada = celda
	celda_pulsada.emit(celda)

	var idx_parcela: int = indice_parcela_en_celda(celda)
	if idx_parcela >= 0:
		parcela_seleccionada.emit(celda, idx_parcela == 0)
		parcela_elegida.emit(idx_parcela, celda)
		queue_redraw()
		return "parcela_activa" if idx_parcela == 0 else ("parcela_%d" % (idx_parcela + 1))

	var ed: String = edificio_en_celda(celda)
	if celda == CARTEL_CELDA:
		cartel_pulsado.emit()
		queue_redraw()
		return "cartel"

	if ed == "":
		var dec_c: Dictionary = decoracion_en_celda(celda)
		if not dec_c.is_empty():
			queue_redraw()
			return "decoracion"
		if celda == PAMPA_CELDA:
			animar_rebote_celda(PAMPA_CELDA)
			mascota_pulsada.emit()
			queue_redraw()
			return "mascota"
		if celda == VISITANTE_CELDA and not (estado_vista.get("visitante_pendiente", {}) as Dictionary).is_empty():
			animar_rebote_celda(VISITANTE_CELDA)
			visitante_pulsado.emit()
			queue_redraw()
			return "visitante"
		var esp_fauna: Dictionary = SistemaFauna.especie_en_celda(celda)
		if not esp_fauna.is_empty():
			fauna_pulsada.emit(str(esp_fauna["id"]))
			queue_redraw()
			return "fauna"
		if not es_acequia(celda):
			mover_protagonista_a(celda)
	queue_redraw()
	return "edificio" if ed != "" else ("acequia" if es_acequia(celda) else "suelo")


func procesar_clic_pantalla(pos_pantalla: Vector2) -> Vector2i:
	var celda: Vector2i = obtener_celda_en_pantalla(pos_pantalla)
	seleccionar_celda(celda)
	return celda


func _unhandled_input(event: InputEvent) -> void:
	if modo_construccion and (event.is_action_pressed("ea_rotar_obra") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R)):
		construccion_rotar_solicitada.emit()
		return
	if event is InputEventMouseMotion:
		var vp := get_viewport()
		if vp and vp.gui_get_hovered_control() != null:
			if celda_hover != Grilla.CELDA_INVALIDA:
				celda_hover = Grilla.CELDA_INVALIDA
				queue_redraw()
			return
		var nueva_hover: Vector2i = obtener_celda_en_pantalla(event.position)
		if nueva_hover != celda_hover:
			celda_hover = nueva_hover
			if modo_construccion and Grilla.en_limites(celda_hover):
				construccion_celda_cambiada.emit(celda_hover)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var vp := get_viewport()
		if vp and vp.gui_get_hovered_control() != null:
			return
		if modo_construccion:
			var celda_c: Vector2i = obtener_celda_en_pantalla(event.position)
			if Grilla.en_limites(celda_c):
				construccion_celda_cambiada.emit(celda_c)
			return
		if event.double_click and protagonista:
			var cel_dc: Vector2i = obtener_celda_en_pantalla(event.position)
			if cel_dc == protagonista.celda_actual:
				if camara:
					camara.seguir_a(protagonista)
				seguir_protagonista_solicitado.emit()
				return
		procesar_clic_pantalla(event.position)


func configurar_estacion(estacion: String) -> void:
	if ESTACIONES_VALIDAS.has(estacion):
		estacion_actual = estacion
		_sincronizar_pipeline_25d()
		queue_redraw()


func configurar_clima(clima: String) -> void:
	if SistemaEventos.CLIMAS_VALIDOS.has(clima):
		# v4.7.0: cuando escampa tras una lluvia patagónica, asoma un arcoíris sobre las bardas
		if _clima_previo == "lluvia" and clima != "lluvia":
			arcoiris_restante = 28.0
		elif clima == "lluvia":
			arcoiris_restante = 0.0
		_clima_previo = clima
		clima_actual = clima
		_sincronizar_pipeline_25d()
		queue_redraw()


func activar_arcoiris(duracion: float = 24.0) -> void:
	arcoiris_restante = maxf(0.0, duracion)
	queue_redraw()


func configurar_franja_horaria(franja: String) -> void:
	if FRANJAS_HORARIAS.has(franja):
		franja_horaria = franja
		_sincronizar_pipeline_25d()
		queue_redraw()


func ciclar_franja_horaria() -> String:
	var idx: int = FRANJAS_HORARIAS.find(franja_horaria)
	franja_horaria = FRANJAS_HORARIAS[(idx + 1) % FRANJAS_HORARIAS.size()] if idx >= 0 else "mediodia"
	_sincronizar_pipeline_25d()
	queue_redraw()
	return franja_horaria


func _draw() -> void:
	_dibujar_fondo_valle()
	_dibujar_grilla()
	_dibujar_camino_y_cercos()
	_dibujar_alamos_estacionales()
	_dibujar_juncos_acequia()
	_dibujar_ruta_protagonista()
	_dibujar_edificios()
	_dibujar_props_chacra()
	_dibujar_humo_chimenea()
	_dibujar_maquinaria()
	_dibujar_edificios_extra()
	_dibujar_parcelas()
	_dibujar_instalaciones_agro()
	_dibujar_decoraciones()
	_dibujar_cartel_entrada()
	_dibujar_fauna_silvestre()
	_dibujar_mascota_pampa()
	_dibujar_visitante_galeria()
	_dibujar_equipo_chacra()
	_dibujar_vinculo_luz()
	_dibujar_preview_construccion()
	_dibujar_hover_y_seleccion()
	_dibujar_sombras_nubes()
	_dibujar_fauna_aerea()
	_dibujar_clima_estacional()
	_dibujar_iluminacion_dia()
	_dibujar_particulas_evento()
	_dibujar_textos_flotantes()


func _dibujar_particulas_evento() -> void:
	if particulas_evento.is_empty():
		return
	for pt in particulas_evento:
		var frac: float = clampf(float(pt["edad"]) / maxf(0.1, float(pt["duracion"])), 0.0, 1.0)
		var col: Color = pt["color"]
		var alfa: float = 1.0 - frac * frac
		var pos: Vector2 = pt["pos"]
		draw_circle(pos, float(pt["radio"]) * (1.0 - frac * 0.35), Color(col.r, col.g, col.b, alfa))


func _sombra_dia_datos() -> Dictionary:
	match franja_horaria:
		"manana":
			return {"off": Vector2(-13.0, 5.0), "col": Color(0.11, 0.16, 0.24, 0.21)}
		"atardecer":
			return {"off": Vector2(17.0, 6.0), "col": Color(0.10, 0.13, 0.24, 0.26)}
		"noche":
			return {"off": Vector2(0.0, 4.0), "col": Color(0.03, 0.05, 0.12, 0.14)}
		_:
			return {"off": Vector2(6.0, 6.0), "col": Color(0.09, 0.16, 0.19, 0.22)}


func _dibujar_sombra_proyectada(centro: Vector2, rx: float, ry: float) -> void:
	var sd: Dictionary = _sombra_dia_datos()
	var c_s: Vector2 = centro + (sd["off"] as Vector2)
	var col_s: Color = sd["col"]
	var pts := PackedVector2Array()
	pts.resize(12)
	for k in range(12):
		pts[k] = Vector2(c_s.x + _OVAL_COS[k] * rx, c_s.y + _OVAL_SIN[k] * ry)
	draw_colored_polygon(pts, col_s)


func _celda_en_foco(celda: Vector2i) -> bool:
	return modo_construccion or celda == celda_hover or celda == celda_seleccionada


func _area_en_foco(ini: Vector2i, tam: Vector2i) -> bool:
	if modo_construccion:
		return true
	for c in [celda_hover, celda_seleccionada]:
		if c.x >= ini.x and c.x < ini.x + tam.x and c.y >= ini.y and c.y < ini.y + tam.y:
			return true
	return false


func _dibujar_fauna_aerea() -> void:
	if franja_horaria == "noche" or estacion_actual == "invierno" or clima_actual == "lluvia":
		return
	var t_a: float = 0.0 if movimiento_reducido else anim_tiempo
	# Mariposas suaves sobre prado y parcelas en primavera/verano
	if estacion_actual == "primavera" or estacion_actual == "verano":
		var bases: Array[Vector2] = [
			_cm(Vector2i(3, 4)),
			_cm(Vector2i(6, 6)),
			_cm(Vector2i(8, 3)),
			_cm(Vector2i(4, 8)),
		]
		for bi in range(bases.size()):
			var b0: Vector2 = bases[bi]
			var bx: float = b0.x + sin(t_a * (1.1 + float(bi) * 0.25) + float(bi) * 2.1) * 28.0
			var by: float = b0.y - 16.0 + cos(t_a * (1.6 + float(bi) * 0.2) + float(bi)) * 12.0
			var aleteo: float = 2.2 if movimiento_reducido else (1.0 + absf(sin(t_a * 11.0 + float(bi))) * 2.4)
			var col_m: Color = Color("ffe67a") if bi % 2 == 0 else Color("fff8e6")
			draw_line(Vector2(bx - aleteo, by - 1.5), Vector2(bx, by), col_m, 1.8)
			draw_line(Vector2(bx, by), Vector2(bx + aleteo, by - 1.5), col_m, 1.8)
	# Dos pajaritos planeando alto sobre la chacra
	if not movimiento_reducido:
		for pi in range(2):
			var px: float = ORIGEN_GRILLA.x + fmod(float(pi * 460) + t_a * (34.0 + float(pi) * 9.0), 1200.0) - 600.0
			var py: float = ORIGEN_GRILLA.y + 35.0 + float(pi * 95) + sin(t_a * 2.2 + float(pi)) * 8.0
			var ala: float = sin(t_a * 7.5 + float(pi) * 2.0) * 2.5
			draw_line(Vector2(px - 4.5, py + ala), Vector2(px, py), Color(0.18, 0.20, 0.24, 0.65), 1.4)
			draw_line(Vector2(px, py), Vector2(px + 4.5, py + ala), Color(0.18, 0.20, 0.24, 0.65), 1.4)
		# v4.6.0: libélulas turquesas revoloteando sobre la acequia en primavera y verano
		if estacion_actual == "primavera" or estacion_actual == "verano":
			for li in range(3):
				var base_a: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, 2 + li * 3))
				var lx: float = base_a.x + sin(t_a * (2.6 + float(li) * 0.4) + float(li) * 1.9) * 18.0
				var ly: float = base_a.y - 10.0 + cos(t_a * (3.8 + float(li) * 0.3)) * 8.0
				var ala_l: float = 2.6 + absf(sin(t_a * 22.0 + float(li))) * 1.6
				draw_line(Vector2(lx - 3.5, ly), Vector2(lx + 3.5, ly), Color("28c9db"), 1.8)
				draw_line(Vector2(lx, ly - ala_l), Vector2(lx, ly + ala_l), Color(0.82, 0.98, 1.0, 0.72), 1.2)


func _dibujar_maquinaria() -> void:
	var cant: int = int(estado_vista.get("maquinaria_cantidad", 0))
	if cant <= 0:
		return
	var c_tr: Vector2 = _cm(Vector2i(5, 2))
	_dibujar_sombra_proyectada(c_tr + Vector2(0.0, 5.0), 34.0, 15.0)
	var vib: float = 0.0 if (movimiento_reducido or not bool(estado_vista.get("cosecha_activa", false))) else sin(anim_tiempo * 18.0) * 0.6
	var tex_tr_hd := _spr_hd("tractor_hd")
	if tex_tr_hd:
		draw_texture_rect(tex_tr_hd, Rect2(c_tr - Vector2(46.0, 60.0 - vib), Vector2(92.0, 76.0)), false)
	else:
		var tex_tr := _spr("tractor")
		if tex_tr:
			draw_texture(tex_tr, c_tr - Vector2(32.0, 36.0))
	if _celda_en_foco(Vector2i(5, 2)):
		var nom_m: String = str(estado_vista.get("maquinaria_nombre", "Surco 65"))
		_dibujar_etiqueta_mundo(c_tr + Vector2(0.0, -56.0), nom_m, COLOR_RESALTADO)


func _dibujar_textos_flotantes() -> void:
	var fuente: Font = ThemeDB.fallback_font
	if fuente == null or textos_flotantes.is_empty():
		return
	for tf in textos_flotantes:
		var edad: float = float(tf["edad"])
		var dur: float = maxf(0.1, float(tf["duracion"]))
		var frac: float = clampf(edad / dur, 0.0, 1.0)
		var subir: float = 0.0 if movimiento_reducido else (frac * 32.0)
		var alfa: float = 1.0 - frac * frac
		var pos: Vector2 = (tf["pos"] as Vector2) + Vector2(0.0, -subir)
		var txt: String = str(tf["texto"])
		var col: Color = tf["color"]
		var col_a := Color(col.r, col.g, col.b, alfa)
		var sombra := Color(0.08, 0.08, 0.09, alfa * 0.85)
		var ancho: float = fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var p_txt := Vector2(pos.x - ancho * 0.5, pos.y)
		draw_string(fuente, p_txt + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, sombra)
		draw_string(fuente, p_txt, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col_a)


func _dibujar_iluminacion_dia() -> void:
	match franja_horaria:
		"manana":
			draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), Color(1.0, 0.90, 0.78, 0.08), true)
			draw_circle(ORIGEN_GRILLA + Vector2(-420.0, -160.0), 460.0, Color(1.0, 0.95, 0.80, 0.07))
		"mediodia":
			# Baño cálido de sol patagónico entrando suave desde arriba-izquierda
			draw_circle(ORIGEN_GRILLA + Vector2(-380.0, -170.0), 480.0, Color(1.0, 0.97, 0.86, 0.055))
			draw_circle(ORIGEN_GRILLA + Vector2(-320.0, -110.0), 280.0, Color(1.0, 0.96, 0.82, 0.045))
		"atardecer":
			draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), Color(0.95, 0.48, 0.14, 0.18), true)
			draw_circle(ORIGEN_GRILLA + Vector2(-440.0, -140.0), 520.0, Color(1.0, 0.74, 0.30, 0.12))
			draw_circle(ORIGEN_GRILLA + Vector2(360.0, 220.0), 340.0, Color(0.28, 0.18, 0.42, 0.08))
		"noche":
			draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), Color(0.05, 0.09, 0.22, 0.42), true)
			# Luces cálidas encendidas en la casa, galpón y farol junto al puente de la acequia
			var c_casa: Vector2 = _cm(Vector2i(2, 1))
			var c_galp: Vector2 = _cm(Vector2i(5, 1))
			var c_puente: Vector2 = _cm(PUENTE_CELDA)
			var pulso: float = 1.0 if movimiento_reducido else (0.90 + 0.10 * sin(anim_tiempo * 3.5))
			draw_circle(c_casa + Vector2(-28.0, -24.0), 26.0 * pulso, Color(1.0, 0.80, 0.35, 0.28))
			draw_circle(c_casa + Vector2(-28.0, -24.0), 7.0, Color(1.0, 0.90, 0.55, 0.85))
			draw_circle(c_casa + Vector2(22.0, -12.0), 22.0 * pulso, Color(1.0, 0.78, 0.32, 0.24))
			draw_circle(c_galp + Vector2(20.0, -18.0), 18.0 * pulso, Color(1.0, 0.82, 0.42, 0.22))
			draw_circle(c_puente + Vector2(-10.0, -14.0), 24.0 * pulso, Color(1.0, 0.84, 0.42, 0.26))
			draw_circle(c_puente + Vector2(-10.0, -14.0), 4.5, Color(1.0, 0.95, 0.70, 0.92))
			if not movimiento_reducido:
				for li in range(8):
					var lx: float = c_puente.x + sin(anim_tiempo * (0.9 + float(li) * 0.2) + float(li) * 1.7) * 90.0
					var ly: float = c_puente.y - 20.0 + cos(anim_tiempo * 1.3 + float(li) * 2.1) * 55.0
					draw_circle(Vector2(lx, ly), 2.0, Color(0.95, 1.0, 0.55, 0.65))
	# Baño cálido y bruma sutil del horizonte superior
	var col_bruma: Color = Color(1.0, 0.94, 0.80, 0.06) if franja_horaria == "atardecer" else (Color(0.08, 0.14, 0.30, 0.12) if franja_horaria == "noche" else Color(0.95, 0.98, 0.90, 0.04))
	draw_rect(Rect2(-1600.0, ORIGEN_GRILLA.y - 340.0, 4800.0, 160.0), col_bruma, true)


func _dibujar_horizonte_patagonico() -> void:
	# Bardas mesetarias del Alto Valle de Río Negro en el fondo superior (Nivel 3/5)
	var cielo_col: Color
	var barda_lejana: Color
	var barda_media: Color
	match franja_horaria:
		"manana":
			cielo_col = Color("a9d6e8")
			barda_lejana = Color("c9a892")
			barda_media = Color("a88a68")
		"atardecer":
			cielo_col = Color("e89154")
			barda_lejana = Color("a85942")
			barda_media = Color("7d4134")
		"noche":
			cielo_col = Color("131d38")
			barda_lejana = Color("1f2b4d")
			barda_media = Color("1a263d")
		_:
			cielo_col = Color("89c7e6")
			barda_lejana = Color("c4a682")
			barda_media = Color("968c5e")
	var y_h: float = ORIGEN_GRILLA.y - 38.0
	if clima_actual == "lluvia" and franja_horaria != "noche":
		cielo_col = cielo_col.lerp(Color("687c8e"), 0.52)
		barda_lejana = barda_lejana.lerp(Color("6e747a"), 0.38)
		barda_media = barda_media.lerp(Color("5d6968"), 0.30)
	draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 1200.0 + y_h), cielo_col, true)
	# Sol suave o luna creciente con estrellas
	if franja_horaria == "noche":
		for si in range(32):
			var sx: float = ORIGEN_GRILLA.x - 620.0 + fmod(float(si * 137 + 29) * 19.0, 1240.0)
			var sy: float = y_h - 115.0 + fmod(float(si * 71 + 13) * 11.0, 88.0)
			var br: float = 0.55 if movimiento_reducido else (0.45 + 0.45 * absf(sin(anim_tiempo * 1.4 + float(si))))
			draw_circle(Vector2(sx, sy), 1.3 if si % 3 != 0 else 2.0, Color(0.95, 0.97, 1.0, br))
		draw_circle(Vector2(ORIGEN_GRILLA.x + 290.0, y_h - 68.0), 15.0, Color(0.96, 0.94, 0.80, 0.92))
		draw_circle(Vector2(ORIGEN_GRILLA.x + 297.0, y_h - 72.0), 13.0, cielo_col)
	elif clima_actual != "lluvia":
		if franja_horaria == "atardecer":
			draw_circle(Vector2(ORIGEN_GRILLA.x - 290.0, y_h - 36.0), 54.0, Color(1.0, 0.78, 0.36, 0.28))
			draw_circle(Vector2(ORIGEN_GRILLA.x - 290.0, y_h - 36.0), 21.0, Color(1.0, 0.88, 0.56, 0.82))
		else:
			draw_circle(Vector2(ORIGEN_GRILLA.x - 310.0, y_h - 64.0), 42.0, Color(1.0, 0.98, 0.86, 0.24))
	# v4.7.0: Arcoíris patagónico translúcido sobre las bardas cuando escampa la lluvia
	if arcoiris_restante > 0.0 and franja_horaria != "noche":
		var fade_ar: float = clampf(minf(arcoiris_restante / 3.5, (28.0 - arcoiris_restante) / 1.5 + 0.35), 0.0, 1.0)
		var alfa_ar: float = (0.32 if movimiento_reducido else 0.44) * fade_ar
		var centro_ar := Vector2(ORIGEN_GRILLA.x + 20.0, y_h + 185.0)
		var bandas_ar: Array[Color] = [
			Color(0.96, 0.32, 0.32, alfa_ar),
			Color(0.98, 0.60, 0.24, alfa_ar),
			Color(0.98, 0.88, 0.30, alfa_ar),
			Color(0.36, 0.82, 0.44, alfa_ar),
			Color(0.28, 0.70, 0.96, alfa_ar),
			Color(0.36, 0.44, 0.86, alfa_ar * 0.88),
			Color(0.64, 0.40, 0.84, alfa_ar * 0.78),
		]
		for bi_a in range(bandas_ar.size()):
			var rad_ar: float = 290.0 - float(bi_a) * 4.8
			draw_arc(centro_ar, rad_ar, PI * 1.15, PI * 1.85, 56, bandas_ar[bi_a], 5.0, true)
	# v4.6.0 / v4.7.0: nubes patagónicas volumétricas derivando por el cielo (más densas en lluvia)
	var t_nube: float = 0.0 if movimiento_reducido else anim_tiempo
	var col_nube: Color = Color(1.0, 0.97, 0.92, 0.62)
	if clima_actual == "lluvia":
		col_nube = Color(0.42, 0.49, 0.58, 0.74) if franja_horaria != "noche" else Color(0.18, 0.24, 0.36, 0.48)
	elif franja_horaria == "atardecer":
		col_nube = Color(1.0, 0.76, 0.56, 0.56)
	elif franja_horaria == "noche":
		col_nube = Color(0.28, 0.36, 0.54, 0.26)
	elif franja_horaria == "manana":
		col_nube = Color(1.0, 0.95, 0.88, 0.55)
	var cant_nubes: int = 8 if clima_actual == "lluvia" else 6
	for ni in range(cant_nubes):
		var nx: float = ORIGEN_GRILLA.x - 760.0 + fmod(float(ni * 220) + t_nube * (6.2 + float(ni % 3) * 2.2), 1560.0)
		var ny: float = y_h - 54.0 - float((ni * 19) % 34)
		var esc_n: float = (1.02 if clima_actual == "lluvia" else 0.82) + float(ni % 3) * 0.22
		draw_circle(Vector2(nx - 22.0 * esc_n, ny + 4.0), 14.0 * esc_n, col_nube)
		draw_circle(Vector2(nx, ny - 3.0), 19.0 * esc_n, col_nube)
		draw_circle(Vector2(nx + 24.0 * esc_n, ny + 3.0), 15.0 * esc_n, col_nube)
	# Capa 1: mesetas patagónicas lejanas (perfil horizontal clásico de barda del Alto Valle)
	var poly_b1 := PackedVector2Array([
		Vector2(-1400.0, y_h + 36.0),
		Vector2(-900.0, y_h - 24.0),
		Vector2(-320.0, y_h - 28.0),
		Vector2(-120.0, y_h - 6.0),
		Vector2(180.0, y_h - 32.0),
		Vector2(690.0, y_h - 30.0),
		Vector2(860.0, y_h - 10.0),
		Vector2(1180.0, y_h - 26.0),
		Vector2(2400.0, y_h - 20.0),
		Vector2(2400.0, y_h + 36.0),
	])
	draw_colored_polygon(poly_b1, barda_lejana)
	# Bruma cálida de perspectiva aérea suavizando el plano lejano antes de las terrazas medias
	var col_neblina: Color = Color(1.0, 0.88, 0.72, 0.16) if franja_horaria == "atardecer" else (Color(0.14, 0.22, 0.38, 0.18) if franja_horaria == "noche" else Color(0.92, 0.96, 0.98, 0.15))
	draw_rect(Rect2(-1400.0, y_h - 12.0, 3800.0, 32.0), col_neblina, true)
	# Capa 2: terrazas intermedias suavizando el paso hacia el prado verde
	var poly_b2 := PackedVector2Array([
		Vector2(-1400.0, y_h + 44.0),
		Vector2(-650.0, y_h - 6.0),
		Vector2(-160.0, y_h - 10.0),
		Vector2(40.0, y_h + 6.0),
		Vector2(340.0, y_h - 12.0),
		Vector2(920.0, y_h - 10.0),
		Vector2(1380.0, y_h + 2.0),
		Vector2(2400.0, y_h - 6.0),
		Vector2(2400.0, y_h + 44.0),
	])
	draw_colored_polygon(poly_b2, barda_media)
	# Capa 3 (v2.8.0): Franja orgánica de monte bajo y alameda lejana suavizando el horizonte con el prado
	var col_sil: Color = Color("466b2d") if franja_horaria == "mediodia" else (Color("5c5a2b") if franja_horaria == "manana" else (Color("5c3e26") if franja_horaria == "atardecer" else Color("13222b")))
	var pts_h := PackedVector2Array([Vector2(-1400.0, y_h + 48.0)])
	for k in range(44):
		var hx: float = -1350.0 + float(k) * 86.0
		var onda: float = sin(float(k) * 0.9) * 6.0 + cos(float(k) * 2.1) * 4.0
		pts_h.append(Vector2(hx, y_h + 30.0 + onda))
	pts_h.append(Vector2(2400.0, y_h + 48.0))
	draw_colored_polygon(pts_h, col_sil)
	for ak in range(-14, 24):
		var ax: float = ORIGEN_GRILLA.x + float(ak) * 58.0 + float((ak * 19) % 15)
		var ah: float = 11.0 + float(abs(ak * 7) % 10)
		draw_circle(Vector2(ax, y_h + 26.0 - ah * 0.5), 6.0 + float(abs(ak) % 4), col_sil)
	for ak2 in range(-14, 24):
		var ax2: float = ORIGEN_GRILLA.x + float(ak2) * 58.0 + float((ak2 * 19) % 15)
		var ah2: float = 11.0 + float(abs(ak2 * 7) % 10)
		draw_rect(Rect2(ax2 - 3.5, y_h + 24.0 - ah2 * 0.4, 7.0, ah2 * 0.7), col_sil, true)


func _dibujar_juncos_acequia() -> void:
	var tex_junco := _spr("reeds_bank")
	if not tex_junco:
		return
	var amp: float = 0.0 if movimiento_reducido else (2.0 if clima_actual == "brisa" else 0.7)
	for cel in JUNCOS_ACEQUIA:
		if cel == PUENTE_CELDA or cel == Vector2i(ACEQUIA_COLUMNA, PUENTE_CELDA.y + 1):
			continue
		if edificio_en_celda(Vector2i(cel.x + 1, cel.y)) != "":
			continue
		var c: Vector2 = _cm(cel)
		var v: float = sin(anim_tiempo * 2.5 + float(cel.y) * 1.3) * amp
		draw_texture(tex_junco, c + Vector2(-22.0 + v, -22.0))
		draw_texture(tex_junco, c + Vector2(-4.0 - v * 0.7, -14.0))


func _dibujar_props_chacra() -> void:
	# Props narrativos de vida cotidiana en chacra (Nivel 3/5)
	var cel_lena := Vector2i(4, 2)
	if edificio_en_celda(cel_lena) == "" and indice_parcela_en_celda(cel_lena) < 0:
		var tex_l := _spr("woodpile_bench")
		if tex_l:
			var cl: Vector2 = _cm(cel_lena)
			_dibujar_sombra_proyectada(cl + Vector2(0.0, 2.0), 17.0, 6.5)
			draw_texture(tex_l, cl - Vector2(22.0, 26.0))
	var cel_heno := Vector2i(5, 3)
	if edificio_en_celda(cel_heno) == "" and indice_parcela_en_celda(cel_heno) < 0:
		var tex_h := _spr("hay_bales")
		if tex_h:
			var ch: Vector2 = _cm(cel_heno)
			_dibujar_sombra_proyectada(ch + Vector2(0.0, 2.0), 18.0, 6.5)
			draw_texture(tex_h, ch - Vector2(22.0, 25.0))
	var cel_beb := Vector2i(10, 6)
	if edificio_en_celda(cel_beb) == "" and indice_parcela_en_celda(cel_beb) < 0:
		var tex_b := _spr("water_trough")
		if tex_b:
			var cb: Vector2 = _cm(cel_beb)
			_dibujar_sombra_proyectada(cb + Vector2(0.0, 2.0), 14.0, 5.5)
			draw_texture(tex_b, cb - Vector2(18.0, 19.0))


func _dibujar_clima_estacional() -> void:
	# Partículas climáticas sutiles sobre el valle (congeladas y atenuadas con movimiento_reducido).
	var t_ef: float = 0.0 if movimiento_reducido else anim_tiempo
	var alfa_base: float = 0.35 if movimiento_reducido else 0.72
	for i in range(24):
		var seed_x: float = fmod(float(i * 97 + 41) * 11.3, 820.0) - 410.0
		var seed_y: float = fmod(float(i * 53 + 19) * 7.1, 420.0) - 40.0
		var vel_y: float = 14.0 if estacion_actual == "invierno" else (22.0 if estacion_actual == "otono" else 8.0)
		var vel_x: float = 16.0 if estacion_actual == "otono" else (6.0 if estacion_actual == "invierno" else 10.0)
		var px: float = ORIGEN_GRILLA.x + fmod(seed_x + t_ef * vel_x + sin(t_ef * 1.4 + float(i)) * 12.0 + 410.0, 820.0) - 410.0
		var py: float = ORIGEN_GRILLA.y + fmod(seed_y + t_ef * vel_y + 40.0, 420.0) - 40.0
		match estacion_actual:
			"primavera":
				var col_pet: Color = Color(1.0, 0.84, 0.88, alfa_base * 0.82) if (i % 3 == 0) else Color(1.0, 0.97, 0.86, alfa_base * 0.78)
				draw_circle(Vector2(px, py), 2.1 if (i % 3 == 0) else 1.6, col_pet)
			"verano":
				draw_circle(Vector2(px, py), 1.6, Color(1.0, 0.92, 0.50, alfa_base * 0.58))
			"otono":
				var col_h: Color = Color(0.95, 0.68, 0.20, alfa_base) if (i % 2 == 0) else Color(0.84, 0.44, 0.16, alfa_base)
				draw_set_transform(Vector2(px, py), t_ef * 1.8 + float(i), Vector2.ONE)
				draw_rect(Rect2(-2.2, -1.3, 4.4, 2.6), col_h, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"invierno":
				draw_circle(Vector2(px, py), 2.1, Color(0.92, 0.96, 1.0, alfa_base * 0.88))
	# Efecto climático adicional del día (lluvia patagónica en 2 planos + charquitos / brisa / helada)
	if clima_actual == "lluvia":
		draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), Color(0.30, 0.44, 0.58, 0.11), true)
		for r in range(48):
			var lej: bool = (r % 2 == 0)
			var vx_r: float = -38.0 if lej else -62.0
			var vy_r: float = 135.0 if lej else 210.0
			var rx: float = ORIGEN_GRILLA.x + fmod(float(r * 73) * 13.7 + t_ef * vx_r + 8600.0, 920.0) - 460.0
			var ry: float = ORIGEN_GRILLA.y + fmod(float(r * 41) * 9.3 + t_ef * vy_r, 470.0) - 55.0
			var len_x: float = -3.4 if lej else -5.4
			var len_y: float = 9.5 if lej else 14.5
			var col_g: Color = Color(0.74, 0.90, 1.0, alfa_base * (0.50 if lej else 0.78))
			draw_line(Vector2(rx, ry), Vector2(rx + len_x, ry + len_y), col_g, 1.1 if lej else 1.6)
		# Ondas / salpicaduras concéntricas de lluvia sobre baldosas y acequia
		var charcos: Array[Vector2i] = [
			Vector2i(2, 4), Vector2i(5, 4), Vector2i(3, 7), Vector2i(6, 8), Vector2i(8, 6),
			Vector2i(9, 2), Vector2i(9, 4), Vector2i(9, 6), Vector2i(9, 8), Vector2i(10, 5),
		]
		for ci in range(charcos.size()):
			var pc: Vector2 = _cm(charcos[ci]) + Vector2(float((ci * 7) % 15 - 7), float((ci * 5) % 9 - 4))
			var ph: float = 0.45 if movimiento_reducido else fmod(t_ef * 1.35 + float(ci) * 0.27, 1.0)
			var a_ch: float = (1.0 - ph) * (0.35 if movimiento_reducido else 0.58)
			draw_set_transform(pc, 0.0, Vector2(1.0, 0.48))
			draw_arc(Vector2.ZERO, 2.5 + ph * 10.5, 0.0, TAU, 16, Color(0.80, 0.95, 1.0, a_ch), 1.3)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif clima_actual == "brisa":
		for b in range(10):
			var bx: float = ORIGEN_GRILLA.x + fmod(float(b * 113) + t_ef * 95.0, 840.0) - 420.0
			var by: float = ORIGEN_GRILLA.y + float(b * 38) - 20.0
			draw_line(Vector2(bx, by), Vector2(bx + 26.0, by - 3.0), Color(1.0, 0.98, 0.90, alfa_base * 0.32), 1.2)
	elif clima_actual == "helada":
		draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), Color(0.76, 0.90, 1.0, 0.10), true)


func _dibujar_alamos_estacionales() -> void:
	var tex_arbol_hd := _spr_hd("tree_" + estacion_actual + "_hd")
	var tex_arbol := _spr("tree_" + estacion_actual)
	var tex_arbol_b := _spr("tree_" + estacion_actual + "_b")
	if tex_arbol_b == null:
		tex_arbol_b = tex_arbol
	if not tex_arbol_hd and not tex_arbol:
		return
	var amp_viento: float = 0.0 if movimiento_reducido else (2.4 if clima_actual == "brisa" else 0.75)
	var rects_al_hd: Array[Dictionary] = []
	var pos_a: Array[Vector2] = []
	var pos_b: Array[Vector2] = []
	var rects_frut_hd: Array[Dictionary] = []
	var pos_frut: Array[Vector2] = []
	var pos_frut_cel: Array[Vector2i] = []
	var hojas_otono: Array[Vector2] = []

	# Paso 1: todas las sombras juntas (1 solo batch vectorial)
	for cel in ALAMOS_EXTERIOR:
		var ce: Vector2 = _cm(cel)
		_dibujar_sombra_proyectada(ce + Vector2(0.0, 2.0), 15.0, 6.8)
		var vaiv_e: float = sin(anim_tiempo * 1.9 + float(cel.x * 2 + cel.y)) * amp_viento
		if tex_arbol_hd:
			var sc_h: float = 0.90 + float(posmod(cel.x * 7 + cel.y * 13, 5)) * 0.055
			var tw: float = 34.0 * sc_h
			var th: float = 96.0 * sc_h
			var fl: bool = posmod(cel.x + cel.y, 2) == 1
			rects_al_hd.append({"r": Rect2(ce - Vector2(tw * 0.5 - vaiv_e, th - 6.0), Vector2(tw, th)), "f": fl})
		else:
			var es_b: bool = posmod(cel.x * 7 + cel.y * 13, 2) == 1
			var off_ye: float = 64.0 if (es_b and tex_arbol_b != tex_arbol) else 56.0
			var p_draw := ce - Vector2(16.0 - vaiv_e, off_ye)
			if es_b and tex_arbol_b != tex_arbol:
				pos_b.append(p_draw)
			else:
				pos_a.append(p_draw)

	for cel in ALAMOS_BORDE:
		if edificio_en_celda(cel) != "" or indice_parcela_en_celda(cel) >= 0:
			continue
		var c: Vector2 = _cm(cel)
		_dibujar_sombra_proyectada(c + Vector2(0.0, 2.0), 15.0, 6.8)
		if estacion_actual == "otono":
			hojas_otono.append(c)
		var vaiven: float = sin(anim_tiempo * 2.1 + float(cel.x + cel.y)) * amp_viento
		if tex_arbol_hd:
			var sc_i: float = 0.92 + float(posmod(cel.x * 11 + cel.y * 5, 5)) * 0.05
			var tw2: float = 34.0 * sc_i
			var th2: float = 96.0 * sc_i
			var fl2: bool = posmod(cel.x * 3 + cel.y, 2) == 1
			rects_al_hd.append({"r": Rect2(c - Vector2(tw2 * 0.5 - vaiven, th2 - 6.0), Vector2(tw2, th2)), "f": fl2})
		else:
			var es_b2: bool = posmod(cel.x * 11 + cel.y * 5, 2) == 1
			var off_yi: float = 64.0 if (es_b2 and tex_arbol_b != tex_arbol) else 56.0
			var p_draw2 := c - Vector2(16.0 - vaiven, off_yi)
			if es_b2 and tex_arbol_b != tex_arbol:
				pos_b.append(p_draw2)
			else:
				pos_a.append(p_draw2)

	var tex_frutal_hd := _spr_hd("apple_tree_" + estacion_actual + "_hd")
	var tex_frutal := _spr("apple_tree_" + estacion_actual)
	if tex_frutal_hd or tex_frutal:
		for cel_f in FRUTALES_VALLE:
			if Grilla.en_limites(cel_f) and (edificio_en_celda(cel_f) != "" or indice_parcela_en_celda(cel_f) >= 0):
				continue
			var cf: Vector2 = _cm(cel_f)
			_dibujar_sombra_proyectada(cf + Vector2(0.0, 2.0), 21.0, 8.5)
			if estacion_actual == "otono":
				hojas_otono.append(cf)
			var vf: float = sin(anim_tiempo * 1.7 + float(cel_f.x * 3 + cel_f.y)) * (amp_viento * 0.75)
			if tex_frutal_hd:
				var sc_f: float = 0.92 + float(posmod(cel_f.x + cel_f.y * 3, 4)) * 0.05
				var fw: float = 66.0 * sc_f
				var fh: float = 71.0 * sc_f
				rects_frut_hd.append({"r": Rect2(cf - Vector2(fw * 0.5 - vf, fh - 8.0), Vector2(fw, fh)), "f": posmod(cel_f.x + cel_f.y, 2) == 1})
			else:
				pos_frut.append(cf - Vector2(24.0 - vf, 50.0))
			pos_frut_cel.append(cel_f)

	for ch in hojas_otono:
		draw_circle(ch + Vector2(-7.0, 3.0), 2.0, Color("e68a28"))
		draw_circle(ch + Vector2(7.0, 2.0), 1.8, Color("f6b94b"))

	if tex_arbol_hd:
		for item_a in rects_al_hd:
			var r_a: Rect2 = item_a["r"]
			if bool(item_a["f"]):
				draw_texture_rect(tex_arbol_hd, Rect2(r_a.position.x + r_a.size.x, r_a.position.y, -r_a.size.x, r_a.size.y), false)
			else:
				draw_texture_rect(tex_arbol_hd, r_a, false)
	else:
		for pa in pos_a:
			draw_texture(tex_arbol, pa)
		for pb in pos_b:
			draw_texture(tex_arbol_b, pb)
	if tex_frutal_hd:
		for item_f in rects_frut_hd:
			var r_f: Rect2 = item_f["r"]
			if bool(item_f["f"]):
				draw_texture_rect(tex_frutal_hd, Rect2(r_f.position.x + r_f.size.x, r_f.position.y, -r_f.size.x, r_f.size.y), false)
			else:
				draw_texture_rect(tex_frutal_hd, r_f, false)
	elif tex_frutal:
		for pf in pos_frut:
			draw_texture(tex_frutal, pf)
	if (tex_frutal_hd or tex_frutal) and estacion_actual == "primavera" and not movimiento_reducido:
		var t_p: float = anim_tiempo
		for idx_f in range(pos_frut_cel.size()):
			var cel_f2: Vector2i = pos_frut_cel[idx_f]
			var cf2: Vector2 = _cm(cel_f2)
			for pi in range(2):
				var fp: float = fmod(t_p * 0.45 + float(pi) * 0.5 + float(cel_f2.x + cel_f2.y) * 0.17, 1.0)
				var px: float = cf2.x - 10.0 + float(pi) * 16.0 + sin(fp * 5.0) * 6.0
				var py: float = cf2.y - 38.0 + fp * 38.0
				draw_circle(Vector2(px, py), 1.8, Color(1.0, 0.88, 0.92, (1.0 - fp) * 0.85))


func _dibujar_camino_y_cercos() -> void:
	# v2.8.0: Patio acogedor de tierra apisonada frente a Casa/Galpón y sendero orgánico continuo
	var col_tierra_ext := Color(0.68, 0.56, 0.39, 0.42)
	var col_tierra_int := Color(0.75, 0.64, 0.46, 0.58)
	for cel_pat in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		var cp: Vector2 = _cm(cel_pat)
		var pts_p := PackedVector2Array()
		for k in range(12):
			var a: float = float(k) * TAU / 12.0
			pts_p.append(cp + Vector2(cos(a) * 26.0, sin(a) * 13.0))
		draw_colored_polygon(pts_p, col_tierra_ext)
	var prev_cam: Vector2 = Vector2.ZERO
	var hay_cam: bool = false
	for cel in CAMINO_LAJAS:
		if edificio_en_celda(cel) != "" or indice_parcela_en_celda(cel) >= 0:
			hay_cam = false
			continue
		var c: Vector2 = _cm(cel)
		if hay_cam and prev_cam.distance_to(c) < 60.0:
			draw_line(prev_cam, c, col_tierra_ext, 18.0)
			draw_line(prev_cam, c, col_tierra_int, 11.0)
		var pts_c := PackedVector2Array()
		for k in range(10):
			var a2: float = float(k) * TAU / 10.0
			pts_c.append(c + Vector2(cos(a2) * 18.0, sin(a2) * 9.0))
		draw_colored_polygon(pts_c, col_tierra_int)
		prev_cam = c
		hay_cam = true
		# Lajas de piedra incrustadas en el sendero de tierra
		for ox in [-9.0, 2.0, 11.0]:
			var oy: float = ox * 0.25
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(ox - 4.5, oy),
				c + Vector2(ox, oy - 2.6),
				c + Vector2(ox + 4.5, oy),
				c + Vector2(ox, oy + 2.6),
			]), Color("cfc0a6"))
			draw_polyline(PackedVector2Array([
				c + Vector2(ox - 4.5, oy),
				c + Vector2(ox, oy - 2.6),
				c + Vector2(ox + 4.5, oy),
				c + Vector2(ox, oy + 2.6),
				c + Vector2(ox - 4.5, oy),
			]), Color("8c7d68"), 1.0)

	# Alambrado rural de postes de madera bordeando la acequia (respetando el puente)
	var col_poste: Color = Color("6b4728")
	var col_luz_p: Color = Color("9e6e40")
	var col_alambre: Color = Color(0.86, 0.82, 0.72, 0.58)
	for lado_x in [8, 10]:
		var prev_pos: Vector2 = Vector2.ZERO
		var hay_prev: bool = false
		for y in range(Grilla.ALTO):
			if y == PUENTE_CELDA.y or (lado_x == 8 and y <= 3):
				hay_prev = false
				continue
			var cel_p := Vector2i(lado_x, y)
			if edificio_en_celda(cel_p) != "" or indice_parcela_en_celda(cel_p) >= 0:
				hay_prev = false
				continue
			var off_borde: Vector2 = Vector2(12.0, 6.0) if lado_x == 8 else Vector2(-12.0, -6.0)
			var p_base: Vector2 = _cm(cel_p) + off_borde
			if hay_prev:
				draw_line(prev_pos + Vector2(0.0, -5.0), p_base + Vector2(0.0, -5.0), col_alambre, 1.0)
				draw_line(prev_pos + Vector2(0.0, -9.0), p_base + Vector2(0.0, -9.0), col_alambre, 1.0)
			draw_line(p_base, p_base + Vector2(0.0, -11.0), col_poste, 2.2)
			draw_line(p_base + Vector2(-1.0, 0.0), p_base + Vector2(-1.0, -10.0), col_luz_p, 1.0)
			prev_pos = p_base
			hay_prev = true


func _dibujar_humo_chimenea() -> void:
	# Humito cálido y tranquilo saliendo de la chimenea de la Casa de La Vuelta
	var base_casa: PackedVector2Array = _rr(Vector2i(1, 0), 3, 2)
	var centro_casa: Vector2 = (base_casa[0] + base_casa[2]) * 0.5
	var boca: Vector2 = centro_casa + Vector2(-6.0, -66.0)
	var t_h: float = 0.0 if movimiento_reducido else anim_tiempo
	for i in range(4):
		var fase: float = fmod(t_h * 0.42 + float(i) * 0.25, 1.0)
		var pos_h: Vector2 = boca + Vector2(fase * 16.0 + sin(fase * 4.0) * 3.0, -fase * 28.0)
		var rad: float = 2.5 + fase * 5.0
		var alfa: float = (1.0 - fase) * 0.42
		draw_circle(pos_h, rad, Color(0.98, 0.96, 0.92, alfa))


func _dibujar_sombras_nubes() -> void:
	# Sombras suaves de nubes cruzando el valle lentamente (respetando movimiento_reducido)
	if movimiento_reducido or franja_horaria == "noche":
		return
	for ni in range(3):
		var nx: float = ORIGEN_GRILLA.x + fmod(float(ni * 390) + anim_tiempo * 14.0, 1400.0) - 700.0
		var ny: float = ORIGEN_GRILLA.y + 80.0 + float(ni * 110)
		draw_circle(Vector2(nx, ny), 85.0, Color(0.10, 0.20, 0.25, 0.055))
		draw_circle(Vector2(nx + 60.0, ny + 14.0), 62.0, Color(0.10, 0.20, 0.25, 0.050))


func _dibujar_ruta_protagonista() -> void:
	if not protagonista or not protagonista.esta_caminando():
		return
	var previo: Vector2 = protagonista.position
	for paso in protagonista.ruta:
		var punto: Vector2 = _cm(paso)
		draw_dashed_line(previo, punto, Color(1.0, 0.95, 0.82, 0.72), 2.0, 5.0)
		draw_circle(punto, 3.0, COLOR_CREMA)
		previo = punto


func _reconstruir_cache_fondo() -> void:
	var clave: String = "%s|%d" % [estacion_actual, orientacion_vista]
	if clave == _cache_fondo_clave:
		return
	_cache_fondo_clave = clave
	_cache_fondo_p0.clear()
	_cache_fondo_p2.clear()
	_cache_fondo_p3.clear()
	_cache_fondo_agua.clear()
	_cache_fondo_arb_sombras.clear()
	_cache_fondo_arb.clear()
	_cache_fondo_flor.clear()
	_cache_fondo_lav.clear()
	_cache_fondo_marg.clear()
	_cache_fondo_roca.clear()
	# Radio óptimo (-14..26): cubre incluso zoom mínimo 0.65 y 21:9 sin desperdiciar 1,500 celdas fuera de pantalla
	for y in range(-14, Grilla.ALTO + 14):
		for x in range(-14, Grilla.ANCHO + 14):
			if x >= 0 and x < Grilla.ANCHO and y >= 0 and y < Grilla.ALTO:
				continue
			var c: Vector2 = _cm(Vector2i(x, y))
			if x == ACEQUIA_COLUMNA:
				_cache_fondo_agua.append(c - Vector2(32.0, 16.0))
			else:
				var p_tile := c - Vector2(32.0, 16.0)
				if estacion_actual == "primavera":
					var hv: int = posmod(x * 19 + y * 31, 7)
					if hv == 0:
						_cache_fondo_p2.append(p_tile)
					elif hv == 3:
						_cache_fondo_p3.append(p_tile)
					else:
						_cache_fondo_p0.append(p_tile)
				else:
					_cache_fondo_p0.append(p_tile)
				var hf: int = posmod(x * 43 + y * 17 + 5, 29)
				if hf == 0 and estacion_actual != "invierno":
					_cache_fondo_arb_sombras.append(c + Vector2(0.0, 2.0))
					_cache_fondo_arb.append(c - Vector2(18.0, 26.0))
				elif hf == 4 and estacion_actual != "invierno":
					_cache_fondo_flor.append(c - Vector2(16.0, 18.0))
				elif hf == 9 and (estacion_actual == "primavera" or estacion_actual == "verano"):
					_cache_fondo_lav.append(c - Vector2(14.0, 27.0))
				elif hf == 15 and estacion_actual != "invierno":
					_cache_fondo_marg.append(c - Vector2(16.0, 18.0))
				elif hf == 22:
					_cache_fondo_roca.append(c - Vector2(16.0, 18.0))


func _dibujar_fondo_valle() -> void:
	_reconstruir_cache_fondo()
	var col_fondo: Color = FONDOS_ESTACION.get(estacion_actual, COLOR_FONDO)
	draw_rect(Rect2(-1600.0, -1200.0, 4800.0, 3200.0), col_fondo, true)
	# Prado continuo agrupado por textura (batching GPU: < 10 draw calls en lugar de ~2,600!)
	var clave_pasto: String = "terrain_grass" if estacion_actual == "primavera" else ("terrain_grass_" + estacion_actual)
	var tex_p0 := _spr(clave_pasto)
	var tex_p2 := _spr("terrain_grass_v2") if estacion_actual == "primavera" else tex_p0
	var tex_p3 := _spr("terrain_grass_v3") if estacion_actual == "primavera" else tex_p0
	var tex_agua := _tex_agua_animada()
	if tex_p0:
		for p0 in _cache_fondo_p0:
			draw_texture(tex_p0, p0)
	if tex_p2 and not _cache_fondo_p2.is_empty():
		for p2 in _cache_fondo_p2:
			draw_texture(tex_p2, p2)
	if tex_p3 and not _cache_fondo_p3.is_empty():
		for p3 in _cache_fondo_p3:
			draw_texture(tex_p3, p3)
	if tex_agua:
		for pa in _cache_fondo_agua:
			draw_texture(tex_agua, pa)
	# Sombras juntas en un solo batch vectorial antes de los sprites de flora
	for ps in _cache_fondo_arb_sombras:
		_dibujar_sombra_proyectada(ps, 13.0, 5.5)
	var tex_arb := _spr("shrub_valley")
	if tex_arb:
		for p_arb in _cache_fondo_arb:
			draw_texture(tex_arb, p_arb)
	var tex_flor := _spr("bush_flowers")
	if tex_flor:
		for p_fl in _cache_fondo_flor:
			draw_texture(tex_flor, p_fl)
	var tex_lav := _spr("lavender_clump")
	if tex_lav:
		for p_lv in _cache_fondo_lav:
			draw_texture(tex_lav, p_lv)
	var tex_marg := _spr("daisy_patch")
	if tex_marg:
		for p_mg in _cache_fondo_marg:
			draw_texture(tex_marg, p_mg)
	var tex_roca := _spr("rock_valley")
	if tex_roca:
		for p_rc in _cache_fondo_roca:
			draw_texture(tex_roca, p_rc)
	_dibujar_horizonte_patagonico()
	# Sutil marco perimetral orgánico únicamente al construir
	if modo_construccion:
		var contorno: PackedVector2Array = _rr(Vector2i(0, 0), Grilla.ANCHO, Grilla.ALTO)
		draw_polyline(_cerrar_poligono(contorno), Color(1.0, 0.94, 0.72, 0.55), 2.0)


func _dibujar_grilla() -> void:
	var clave_pasto: String = "terrain_grass" if estacion_actual == "primavera" else ("terrain_grass_" + estacion_actual)
	var tex_pasto := _spr(clave_pasto)
	if tex_pasto == null:
		tex_pasto = _spr("terrain_grass")
	var tex_p2 := _spr("terrain_grass_v2") if estacion_actual == "primavera" else tex_pasto
	var tex_p3 := _spr("terrain_grass_v3") if estacion_actual == "primavera" else tex_pasto
	var frame_comp: bool = not movimiento_reducido and (int(anim_tiempo * 3.2) % 2 == 1)
	var tex_compuerta := _spr("sluice_gate_2") if (frame_comp and _spr("sluice_gate_2")) else _spr("sluice_gate")

	# Agrupar baldosas interiores por textura para mantener batching GPU mínimo
	var pasto_0: Array[Vector2] = []
	var pasto_2: Array[Vector2] = []
	var pasto_3: Array[Vector2] = []
	var celdas_pasto: Array[Vector2i] = []
	var celdas_agua: Array[Vector2i] = []
	var celdas_puente: Array[Vector2i] = []

	for y in range(Grilla.ALTO):
		for x in range(Grilla.ANCHO):
			var celda := Vector2i(x, y)
			if es_acequia(celda):
				celdas_agua.append(celda)
			elif es_puente(celda):
				celdas_agua.append(celda)
				celdas_puente.append(celda)
			else:
				celdas_pasto.append(celda)
				if tex_pasto:
					var p_t: Vector2 = _cm(celda) - Vector2(32.0, 16.0)
					if estacion_actual == "primavera":
						var hv: int = posmod(x * 17 + y * 29, 9)
						if hv == 1:
							pasto_2.append(p_t)
						elif hv == 5:
							pasto_3.append(p_t)
						else:
							pasto_0.append(p_t)
					else:
						pasto_0.append(p_t)

	if tex_pasto:
		for p0 in pasto_0:
			draw_texture(tex_pasto, p0)
		if tex_p2 and not pasto_2.is_empty():
			for p2 in pasto_2:
				draw_texture(tex_p2, p2)
		if tex_p3 and not pasto_3.is_empty():
			for p3 in pasto_3:
				draw_texture(tex_p3, p3)
	else:
		for cp in celdas_pasto:
			var tono: Color = COLOR_PASTO_A if ((cp.x + cp.y) % 2 == 0) else COLOR_PASTO_B
			draw_colored_polygon(_rc(cp), tono)

	if modo_construccion:
		for cp2 in celdas_pasto:
			draw_polyline(_cerrar_poligono(_rc(cp2)), Color(1.0, 0.96, 0.84, 0.28), 1.0)

	# Agua agrupada (primero sprites, luego reflejos vectoriales, luego puente y compuerta)
	var tex_agua := _tex_agua_animada()
	if tex_agua:
		for ca in celdas_agua:
			draw_texture(tex_agua, _cm(ca) - Vector2(32.0, 16.0))
	for ca2 in celdas_agua:
		_dibujar_reflejos_acequia(ca2, _rc(ca2), tex_agua != null)
	_dibujar_reflejos_planares_acequia()
	_dibujar_acequia_estacional(celdas_agua)
	for c_p in celdas_puente:
		_dibujar_puente(c_p)
	var cel_comp := Vector2i(ACEQUIA_COLUMNA, PUENTE_CELDA.y + 1)
	if tex_compuerta:
		var cc: Vector2 = _cm(cel_comp)
		draw_texture(tex_compuerta, cc - Vector2(32.0, 32.0))
		if not movimiento_reducido:
			var sp: float = fmod(anim_tiempo * 3.0, 1.0)
			draw_circle(cc + Vector2(-4.0 - sp * 4.0, 2.0 + sp * 3.0), 2.2, Color(0.90, 0.98, 1.0, (1.0 - sp) * 0.85))
			draw_circle(cc + Vector2(2.0 - sp * 3.0, 5.0 + sp * 3.0), 1.8, Color(1.0, 1.0, 1.0, (1.0 - sp) * 0.80))

	# Detalles interiores de pasto agrupados por textura
	_dibujar_detalles_pasto_batched(celdas_pasto)


func _dibujar_reflejos_acequia(celda: Vector2i, poly: PackedVector2Array, ya_dibujo_tex: bool) -> void:
	var c: Vector2 = _cm(celda)
	if not ya_dibujo_tex:
		draw_colored_polygon(poly, COLOR_ORILLA)
		var agua := PackedVector2Array([
			c + Vector2(0.0, -12.0),
			c + Vector2(24.0, 0.0),
			c + Vector2(0.0, 12.0),
			c + Vector2(-24.0, 0.0),
		])
		draw_colored_polygon(agua, COLOR_ACEQUIA)
	var fase: float = 0.0 if movimiento_reducido else fmod(anim_tiempo * 14.0 + float(celda.y) * 5.0, 16.0)
	var fase2: float = 0.0 if movimiento_reducido else fmod(anim_tiempo * 14.0 + float(celda.y) * 5.0 + 8.0, 16.0)
	var col_ref: Color = COLOR_ACEQUIA_BRILLO
	if franja_horaria == "atardecer":
		col_ref = Color("ffcb75")
	elif franja_horaria == "noche":
		col_ref = Color("a6c8eb")
	elif franja_horaria == "manana":
		col_ref = Color("b8f0ff")
	draw_line(
		c + Vector2(-8.0 - fase * 0.45, -5.0 + fase * 0.25),
		c + Vector2(2.0 - fase * 0.45, 0.0 + fase * 0.25),
		col_ref,
		1.5
	)
	draw_line(
		c + Vector2(4.0 - fase2 * 0.45, -2.0 + fase2 * 0.25),
		c + Vector2(12.0 - fase2 * 0.45, 2.0 + fase2 * 0.25),
		Color(col_ref.r, col_ref.g, col_ref.b, 0.72),
		1.2
	)
	# GDD §37: la lluvia dibuja ondas sobre la acequia
	if clima_actual == "lluvia":
		var ciclo_o: float = 0.45 if movimiento_reducido else fmod(anim_tiempo * 1.4 + float(celda.y) * 0.37, 1.0)
		var rx: float = 4.0 + ciclo_o * 11.0
		var ry: float = rx * 0.5
		var alfa_o: float = (1.0 - ciclo_o) * 0.78
		var pts := PackedVector2Array()
		pts.resize(13)
		for k in range(12):
			pts[k] = Vector2(c.x + _OVAL_COS[k] * rx, c.y + _OVAL_SIN[k] * ry)
		pts[12] = pts[0]
		draw_polyline(pts, Color(0.84, 0.96, 1.0, alfa_o), 1.3)


func _dibujar_acequia_estacional(celdas_agua: Array[Vector2i]) -> void:
	# v4.8.0: Acequia viva adaptada a cada estación (pétalos en primavera, destellos solares en verano,
	# hojas doradas flotando río abajo en otoño, y orillas escarchadas con placas de hielo en invierno).
	var t_ac: float = 0.0 if movimiento_reducido else anim_tiempo
	match estacion_actual:
		"primavera":
			# 7 pétalos rosados y blancos flotando río abajo por la acequia (col ACEQUIA_COLUMNA)
			var p_ini: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, -1))
			var p_fin: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, Grilla.ALTO + 1))
			for pi in range(7):
				var u: float = fmod(float(pi) / 7.0 + t_ac * 0.075, 1.0)
				var pos_p: Vector2 = p_ini.lerp(p_fin, u) + Vector2(sin(t_ac * 2.4 + float(pi) * 1.9) * 5.5, cos(t_ac * 2.0 + float(pi)) * 2.2)
				var col_p: Color = Color(1.0, 0.80, 0.88, 0.88) if (pi % 2 == 0) else Color(1.0, 0.97, 0.90, 0.86)
				draw_circle(pos_p, 2.2, col_p)
				draw_circle(pos_p + Vector2(1.4, -0.8), 1.3, Color(1.0, 0.95, 0.98, 0.75))
		"verano":
			# Destellos solares chispeantes sobre el agua cristalina (o reflejos lunares de noche)
			var col_ch: Color = Color(0.84, 0.93, 1.0, 0.72) if franja_horaria == "noche" else (Color(1.0, 0.86, 0.50, 0.82) if franja_horaria == "atardecer" else Color(1.0, 0.99, 0.84, 0.88))
			for ca in celdas_agua:
				if ca == PUENTE_CELDA:
					continue
				var cv: Vector2 = _cm(ca)
				var br: float = 0.75 if movimiento_reducido else maxf(0.0, sin(t_ac * 4.4 + float(ca.y) * 1.7))
				if br > 0.35:
					var r_c: float = 2.6 * br
					var ox: float = float(((ca.y * 11) % 13) - 6)
					var oy: float = float(((ca.y * 7) % 7) - 3)
					var p_br := cv + Vector2(ox, oy)
					draw_line(p_br + Vector2(-r_c, 0.0), p_br + Vector2(r_c, 0.0), col_ch, 1.3)
					draw_line(p_br + Vector2(0.0, -r_c * 0.7), p_br + Vector2(0.0, r_c * 0.7), col_ch, 1.2)
		"otono":
			# 7 hojas doradas y cobrizas flotando río abajo y rotando con la corriente
			var o_ini: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, -1))
			var o_fin: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, Grilla.ALTO + 1))
			for oi in range(7):
				var uo: float = fmod(float(oi) / 7.0 + t_ac * 0.068, 1.0)
				var pos_o: Vector2 = o_ini.lerp(o_fin, uo) + Vector2(sin(t_ac * 1.9 + float(oi) * 2.2) * 5.0, cos(t_ac * 1.7 + float(oi)) * 2.0)
				var col_o: Color = Color("f0a629") if (oi % 2 == 0) else Color("c95a22")
				draw_set_transform(pos_o, t_ac * 1.6 + float(oi), Vector2.ONE)
				draw_rect(Rect2(-2.6, -1.4, 5.2, 2.8), Color(col_o.r, col_o.g, col_o.b, 0.90), true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"invierno":
			# Orillas escarchadas y finas placas translúcidas de hielo en los bordes de la acequia
			for cai in celdas_agua:
				if cai == PUENTE_CELDA:
					continue
				var ci: Vector2 = _cm(cai)
				var placa_izq := PackedVector2Array([
					ci + Vector2(-22.0, -1.0),
					ci + Vector2(-7.0, -9.0),
					ci + Vector2(-1.0, -6.0),
					ci + Vector2(-14.0, 2.0),
				])
				var placa_der := PackedVector2Array([
					ci + Vector2(22.0, 1.0),
					ci + Vector2(7.0, 9.0),
					ci + Vector2(2.0, 6.0),
					ci + Vector2(15.0, -2.0),
				])
				draw_colored_polygon(placa_izq, Color(0.84, 0.94, 1.0, 0.58))
				draw_colored_polygon(placa_der, Color(0.80, 0.92, 1.0, 0.52))
				draw_polyline(placa_izq, Color(0.95, 0.99, 1.0, 0.72), 1.0)


func _dibujar_detalles_pasto_batched(celdas_pasto: Array[Vector2i]) -> void:
	var p_flor: Array[Vector2] = []
	var p_marg: Array[Vector2] = []
	var p_lav: Array[Vector2] = []
	var p_arb_s: Array[Vector2] = []
	var p_arb: Array[Vector2] = []
	var p_roca: Array[Vector2] = []
	for celda in celdas_pasto:
		if indice_parcela_en_celda(celda) >= 0 or edificio_en_celda(celda) != "" or CAMINO_LAJAS.has(celda):
			continue
		if celda == CARTEL_CELDA or not SistemaFauna.especie_en_celda(celda).is_empty():
			continue
		if celda == Vector2i(1, 4) or celda == Vector2i(6, 7) or celda == Vector2i(5, 2):
			continue
		var hash_v: int = posmod(celda.x * 37 + celda.y * 17, 23)
		var c: Vector2 = _cm(celda)
		if hash_v == 0 and estacion_actual != "invierno":
			p_flor.append(c - Vector2(16.0, 18.0))
		elif hash_v == 4 and estacion_actual != "invierno":
			p_marg.append(c - Vector2(16.0, 18.0))
		elif hash_v == 9 and (estacion_actual == "primavera" or estacion_actual == "verano") and (celda.y >= 8 or celda.x <= 1 or celda.x >= 10):
			p_lav.append(c - Vector2(14.0, 27.0))
		elif hash_v == 14 and estacion_actual != "invierno" and (celda.y >= 9 or celda.x == 0 or celda.x == 11):
			p_arb_s.append(c + Vector2(0.0, 2.0))
			p_arb.append(c - Vector2(18.0, 26.0))
		elif hash_v == 19 and (celda.x >= 10 or celda.y >= 9):
			p_roca.append(c - Vector2(16.0, 18.0))
	for ps in p_arb_s:
		_dibujar_sombra_proyectada(ps, 12.0, 5.0)
	var tex_flor := _spr("bush_flowers")
	if tex_flor:
		for pf in p_flor: draw_texture(tex_flor, pf)
	var tex_marg := _spr("daisy_patch")
	if tex_marg:
		for pm in p_marg: draw_texture(tex_marg, pm)
	var tex_lav := _spr("lavender_clump")
	if tex_lav:
		for pl in p_lav: draw_texture(tex_lav, pl)
	var tex_arb := _spr("shrub_valley")
	if tex_arb:
		for pa in p_arb: draw_texture(tex_arb, pa)
	var tex_roca := _spr("rock_valley")
	if tex_roca:
		for pr in p_roca: draw_texture(tex_roca, pr)


func _dibujar_puente(celda: Vector2i) -> void:
	var c: Vector2 = _cm(celda)
	var tex_puente := _spr("terrain_bridge")
	if tex_puente:
		draw_texture(tex_puente, c - Vector2(32.0, 16.0))
		return
	var tabla := PackedVector2Array([
		c + Vector2(-14.0, -7.0),
		c + Vector2(14.0, 7.0),
		c + Vector2(4.0, 12.0),
		c + Vector2(-24.0, -2.0),
	])
	draw_colored_polygon(tabla, COLOR_PUENTE)
	draw_polyline(_cerrar_poligono(tabla), Color("5b3b1e"), 1.5)


func _dibujar_edificios() -> void:
	for ed in EDIFICIOS:
		var ini: Vector2i = ed["inicio"]
		var tam: Vector2i = ed["tam"]
		var base: PackedVector2Array = _rr(ini, tam.x, tam.y)
		var centro: Vector2 = (base[0] + base[2]) * 0.5
		match ed["id"]:
			"casa":
				_dibujar_sombra_proyectada(centro + Vector2(0.0, 10.0), 72.0, 30.0)
				var tex_casa_hd := _spr_hd("house_hd")
				if tex_casa_hd:
					var alfa_c: float = 0.72 if techo_casa_atenuado() else 1.0
					draw_texture_rect(tex_casa_hd, Rect2(centro - Vector2(96.0, 114.0), Vector2(192.0, 160.0)), false, Color(1.0, 1.0, 1.0, alfa_c))
				else:
					var tex_base := _spr("house_base")
					var tex_techo := _spr("house_roof")
					if tex_base and tex_techo:
						var pos_c := centro - Vector2(96.0, 72.0)
						draw_texture(tex_base, pos_c)
						var alfa_techo: float = 0.45 if techo_casa_atenuado() else 1.0
						draw_texture(tex_techo, pos_c, Color(1.0, 1.0, 1.0, alfa_techo))
					else:
						_dibujar_bloque_iso(base, 26.0, Color("efe3c8"), Color("d7c7a7"), Color("c84b31"), Color("8f2d1b"))
				if _area_en_foco(ini, tam):
					_dibujar_etiqueta_mundo(centro + Vector2(0.0, -78.0), "Casa", COLOR_CREMA)
			"galpon":
				_dibujar_sombra_proyectada(centro + Vector2(0.0, 10.0), 68.0, 28.0)
				var tex_galp_hd := _spr_hd("shed_hd")
				if tex_galp_hd:
					draw_texture_rect(tex_galp_hd, Rect2(centro - Vector2(88.0, 102.0), Vector2(176.0, 161.0)), false)
					var p_farol: float = 0.22 if movimiento_reducido else (0.18 + 0.08 * sin(anim_tiempo * 4.2))
					draw_circle(centro + Vector2(-8.0, -2.0), 12.0, Color(1.0, 0.80, 0.36, p_farol))
				else:
					var tex_galp := _spr("shed")
					if tex_galp:
						draw_texture(tex_galp, centro - Vector2(96.0, 68.0))
					else:
						_dibujar_bloque_iso(base, 22.0, Color("8a6544"), Color("6c4d32"), Color("737e86"), Color("495259"))
				var usado: int = int(estado_vista.get("espacio_usado", 0))
				var cap: int = int(estado_vista.get("espacio_max", 40))
				if _area_en_foco(ini, tam) or usado >= cap - 4:
					_dibujar_etiqueta_mundo(centro + Vector2(-12.0, -48.0), "Galpón %d/%d" % [usado, cap], COLOR_CREMA)
			"molino":
				_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 26.0, 12.0)
				_dibujar_molino(base, centro, ini, tam)
			"cisterna":
				_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 28.0, 13.0)
				_dibujar_cisterna(base, centro, ini, tam)


func _dibujar_bloque_iso(
	base: PackedVector2Array,
	altura: float,
	pared_izq: Color,
	pared_der: Color,
	techo: Color,
	borde: Color
) -> void:
	var techo_poly := PackedVector2Array([
		base[0] + Vector2(0.0, -altura),
		base[1] + Vector2(0.0, -altura),
		base[2] + Vector2(0.0, -altura),
		base[3] + Vector2(0.0, -altura),
	])
	var cara_izq := PackedVector2Array([base[3], base[2], techo_poly[2], techo_poly[3]])
	var cara_der := PackedVector2Array([base[2], base[1], techo_poly[1], techo_poly[2]])
	draw_colored_polygon(cara_izq, pared_izq)
	draw_colored_polygon(cara_der, pared_der)
	draw_colored_polygon(techo_poly, techo)
	draw_polyline(_cerrar_poligono(cara_izq), borde, 1.2)
	draw_polyline(_cerrar_poligono(cara_der), borde, 1.2)
	draw_polyline(_cerrar_poligono(techo_poly), borde, 1.5)


func _dibujar_molino(base: PackedVector2Array, centro: Vector2, ini: Vector2i = Vector2i(7, 0), tam: Vector2i = Vector2i(2, 2)) -> void:
	var tex_wm_hd := _spr_hd("windmill_hd")
	var cima := centro + Vector2(0.0, -44.0)
	var radio_rueda: float = 17.5
	if tex_wm_hd:
		# Torre metálica galvanizada HD con base de piedra y bebedero (68x176)
		draw_texture_rect(tex_wm_hd, Rect2(centro - Vector2(34.0, 144.0), Vector2(68.0, 176.0)), false)
		cima = centro + Vector2(-13.5, -123.5)
		radio_rueda = 23.0
	else:
		var tex_wm := _spr("windmill_base")
		if tex_wm:
			draw_texture(tex_wm, centro - Vector2(32.0, 62.0))
		else:
			draw_colored_polygon(base, Color("688f38"))
			var pie_izq := centro + Vector2(-14.0, 6.0)
			var pie_der := centro + Vector2(14.0, 6.0)
			draw_line(pie_izq, cima, Color("5a4e44"), 3.0)
			draw_line(pie_der, cima, Color("5a4e44"), 3.0)
	var activo: bool = bool(estado_vista.get("molino_activo", false))
	var col_pala: Color = Color("f6c86a") if activo else Color("c8d0d6")
	var col_sombra: Color = Color("8f6324") if activo else Color("5c6870")
	var col_aro: Color = Color("e39d3b") if activo else Color("859199")
	# Rueda multipala argentina clásica (12 palas sombreadas con perspectiva isométrica + doble aro)
	var num_palas: int = 12 if tex_wm_hd else 8
	var escala_iso_x: float = 0.72 if tex_wm_hd else 1.0
	for i in range(num_palas):
		var ang: float = angulo_aspas + float(i) * (TAU / float(num_palas))
		var ang_b: float = ang + 0.22
		var p_in := cima + Vector2(cos(ang) * radio_rueda * 0.24 * escala_iso_x, sin(ang) * radio_rueda * 0.24)
		var p_out1 := cima + Vector2(cos(ang) * radio_rueda * escala_iso_x, sin(ang) * radio_rueda)
		var p_out2 := cima + Vector2(cos(ang_b) * radio_rueda * 0.96 * escala_iso_x, sin(ang_b) * radio_rueda * 0.96)
		var p_in2 := cima + Vector2(cos(ang_b) * radio_rueda * 0.24 * escala_iso_x, sin(ang_b) * radio_rueda * 0.24)
		draw_colored_polygon(PackedVector2Array([p_in, p_out1, p_out2, p_in2]), col_pala if (i % 2 == 0) else col_pala.darkened(0.12))
		draw_line(p_in, p_out1, col_sombra, 1.1)
	for fac_aro in [0.58, 0.98]:
		var pts_aro := PackedVector2Array()
		for k in range(21):
			var a_k: float = float(k) * TAU / 20.0
			pts_aro.append(cima + Vector2(cos(a_k) * radio_rueda * fac_aro * escala_iso_x, sin(a_k) * radio_rueda * fac_aro))
		draw_polyline(pts_aro, col_aro, 1.5 if fac_aro > 0.8 else 1.1)
	draw_circle(cima, 4.4 if tex_wm_hd else 3.8, Color("3c332c"))
	draw_circle(cima, 2.8 if tex_wm_hd else 2.2, Color("d45435") if activo else Color("adb6bd"))
	if activo or _area_en_foco(ini, tam):
		var nombre_m: String = str(estado_vista.get("molino_nombre", ""))
		var texto_m: String = "Molino · %s %s" % [nombre_m, str(estado_vista.get("molino_texto", ""))] if activo else "Molino · libre"
		_dibujar_etiqueta_mundo(cima + Vector2(18.0, -30.0), texto_m.strip_edges(), COLOR_RESALTADO if activo else COLOR_CREMA)


func _dibujar_cisterna(base: PackedVector2Array, centro: Vector2, ini: Vector2i = Vector2i(7, 2), tam: Vector2i = Vector2i(2, 2)) -> void:
	var tex_cis_hd := _spr_hd("cistern_hd")
	if tex_cis_hd:
		draw_texture_rect(tex_cis_hd, Rect2(centro - Vector2(36.0, 106.0), Vector2(72.0, 138.0)), false)
	else:
		var tex_cis := _spr("cistern")
		if tex_cis:
			draw_texture(tex_cis, centro - Vector2(64.0, 74.0))
		else:
			draw_colored_polygon(base, Color("688f38"))
			draw_line(centro + Vector2(-12.0, 6.0), centro + Vector2(-9.0, -14.0), Color("704c2e"), 2.5)
			draw_line(centro + Vector2(12.0, 6.0), centro + Vector2(9.0, -14.0), Color("704c2e"), 2.5)
	var agua_actual: int = int(estado_vista.get("agua", 12))
	var agua_max: int = maxi(1, int(estado_vista.get("agua_max", 12)))
	var ratio: float = clampf(float(agua_actual) / float(agua_max), 0.0, 1.0)
	# Indicador sutil de nivel de agua integrado al lateral de la cisterna
	draw_rect(Rect2(centro.x - 18.0, centro.y - 49.0, 4.0, 22.0), Color(0.10, 0.14, 0.18, 0.85), true)
	var alto_n: float = 20.0 * ratio
	draw_rect(Rect2(centro.x - 17.0, centro.y - 28.0 - alto_n, 2.0, alto_n), Color("4ed4ed"), true)
	if _area_en_foco(ini, tam) or agua_actual <= 2:
		_dibujar_etiqueta_mundo(centro + Vector2(0.0, -58.0), "Agua %d/%d" % [agua_actual, agua_max], Color("bfefff"))


func _dibujar_parcelas() -> void:
	var lista: Array = estado_vista.get("parcelas", [])
	var total: int = maxi(PARCELAS_CELDAS.size(), lista.size())
	for idx in range(total):
		var info: Dictionary = lista[idx] if idx < lista.size() else {"estado": "libre", "cultivo": "", "nombre": "", "progreso": 0.0, "texto": "libre"}
		var celda: Vector2i = Vector2i(
			int(info.get("celda_x", PARCELAS_CELDAS[idx].x if idx < PARCELAS_CELDAS.size() else 4)),
			int(info.get("celda_y", PARCELAS_CELDAS[idx].y if idx < PARCELAS_CELDAS.size() else 8))
		)
		_dibujar_parcela_individual(idx, celda, info)


func _dibujar_parcela_individual(idx: int, celda: Vector2i, info: Dictionary) -> void:
	var poly: PackedVector2Array = _rc(celda)
	var c: Vector2 = _cm(celda)
	var est: String = str(info.get("estado", "libre"))
	var cultivo: String = str(info.get("cultivo", ""))
	var nombre: String = str(info.get("nombre", cultivo.capitalize()))
	var progreso: float = clampf(float(info.get("progreso", 0.0)), 0.0, 1.0)
	var texto: String = str(info.get("texto", "libre"))

	var tex_tierra := _spr("terrain_soil_wet" if est == "activa" else "terrain_soil")
	if tex_tierra:
		draw_texture(tex_tierra, c - Vector2(32.0, 16.0))
	else:
		draw_colored_polygon(poly, COLOR_TIERRA_HUMEDA if est == "activa" else COLOR_TIERRA_SECA)
	# Borde rústico sutil de tierra/madera que enmarca la parcela sobre el prado
	draw_polyline(_cerrar_poligono(poly), Color(0.32, 0.20, 0.10, 0.65), 1.6)

	if est == "activa":
		_dibujar_cultivo_parcela(c, cultivo, progreso, _escala_rebote(celda))
		if progreso >= 0.85 and not movimiento_reducido:
			var tex_sp := _spr("sparkle_harvest")
			for di in range(3):
				var fd: float = fmod(anim_tiempo * 1.1 + float(di) * 0.33, 1.0)
				var dp := c + Vector2(-12.0 + float(di) * 12.0, -10.0 - fd * 20.0)
				if tex_sp and di == 1:
					draw_texture(tex_sp, dp - Vector2(8.0, 8.0), Color(1.0, 1.0, 1.0, (1.0 - fd) * 0.95))
				else:
					draw_circle(dp, 1.8 * (1.0 - fd * 0.5), Color(1.0, 0.92, 0.48, (1.0 - fd) * 0.90))
		var barra_pos := c + Vector2(-24.0, -26.0)
		draw_rect(Rect2(barra_pos, Vector2(48.0, 6.0)), COLOR_CARBON, true)
		draw_rect(Rect2(barra_pos + Vector2(1.0, 1.0), Vector2(46.0 * progreso, 4.0)), COLOR_RESALTADO, true)
		_dibujar_etiqueta_mundo(c + Vector2(0.0, -34.0), "P%d · %s %s" % [idx + 1, nombre, texto], COLOR_RESALTADO)
	elif est == "esperando_agua":
		for i in range(4):
			draw_dashed_line(poly[i], poly[(i + 1) % 4], COLOR_ACEQUIA_BRILLO, 2.0, 4.0)
		_dibujar_etiqueta_mundo(c + Vector2(0.0, -24.0), "P%d · Espera agua (%s)" % [idx + 1, texto], COLOR_ACEQUIA_BRILLO)
	else:
		var fam: String = str(info.get("familia_previa", ""))
		if _celda_en_foco(celda):
			var sufijo := ""
			if fam == "cereal":
				sufijo = " · +1 arveja"
			elif fam == "legumbre":
				sufijo = " · +1 trigo"
			_dibujar_etiqueta_mundo(c + Vector2(0.0, -24.0), "Parcela %d · Libre%s" % [idx + 1, sufijo], COLOR_CREMA)
		else:
			# Pulso guía sutil en Parcela 1 durante el inicio (cuando aún no sembró nada)
			if idx == 0 and not bool(estado_vista.get("cosecha_activa", false)) and int(estado_vista.get("trigo_en_galpon", 0)) == 0 and int(estado_vista.get("harina_en_galpon", 0)) == 0:
				var p_al: float = 0.65 if movimiento_reducido else (0.45 + 0.40 * absf(sin(anim_tiempo * 2.6)))
				draw_polyline(_cerrar_poligono(poly), Color(COLOR_RESALTADO.r, COLOR_RESALTADO.g, COLOR_RESALTADO.b, p_al), 2.2)
			# Marcador sutil sobre el borde sin tapar el terreno
			var fuente_m: Font = ThemeDB.fallback_font
			if fuente_m:
				var m_txt: String = "P%d" % (idx + 1)
				draw_string(fuente_m, c + Vector2(-6.0, 4.0), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.96, 0.85, 0.78))


func _dibujar_cultivo_parcela(c: Vector2, cultivo: String, progreso: float, escala: Vector2 = Vector2.ONE) -> void:
	var clave := "crop_wheat_1"
	var es_trigo: bool = false
	match cultivo:
		"arveja":
			clave = "crop_pea"
		"girasol":
			clave = "crop_sunflower"
		"anco":
			clave = "crop_pumpkin"
		_:
			es_trigo = true
			clave = "crop_wheat_1" if progreso < 0.33 else ("crop_wheat_2" if progreso < 0.85 else "crop_wheat_3")
	var tex_hd := _spr_hd(clave + "_hd")
	var tex := tex_hd if tex_hd else _spr(clave)
	if tex:
		# Crecimiento progresivo visible en todos los cultivos (0.58x brote -> 1.0x maduro)
		var fac_crec: float = 1.0 if es_trigo else lerpf(0.58, 1.04, clampf(progreso, 0.0, 1.0))
		var fase_v: float = anim_tiempo * 2.3 + c.x * 0.05 + c.y * 0.03
		var brisa_ang: float = 0.0 if movimiento_reducido else sin(fase_v) * (0.055 if clima_actual == "brisa" else 0.022)
		var base_tam: float = 68.0 if tex_hd else 64.0
		var tam := Vector2(base_tam * escala.x * fac_crec, base_tam * escala.y * fac_crec)
		draw_set_transform(c + Vector2(0.0, 14.0), brisa_ang, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-tam.x * 0.5, -tam.y + 4.0, tam.x, tam.y), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var alto: float = 5.0 if progreso < 0.33 else (10.0 if progreso < 0.85 else 14.0)
	draw_line(c, c + Vector2(0.0, -alto), Color("f4c44e"), 2.5)


func _dibujar_edificios_extra() -> void:
	for ext in estado_vista.get("edificios_extra", []):
		var id_ext: String = str(ext.get("id", ""))
		var ini := Vector2i(int(ext["x"]), int(ext["y"]))
		var w: int = int(ext["ancho"])
		var h: int = int(ext["alto"])
		var base: PackedVector2Array = _rr(ini, w, h)
		var centro: Vector2 = (base[0] + base[2]) * 0.5
		var esc_e: Vector2 = _escala_rebote(ini)
		if id_ext == "gallinero":
			_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 46.0, 20.0)
			var activo_g: bool = bool(estado_vista.get("gallinero_activo", false))
			var tex_coop_hd := _spr_hd("coop_hd")
			if tex_coop_hd:
				var resp_g: float = 1.0 if (movimiento_reducido or not activo_g) else (1.0 + sin(anim_tiempo * 3.8) * 0.018)
				var tam_cg := Vector2(132.0 * esc_e.x, 128.0 * esc_e.y * resp_g)
				draw_texture_rect(tex_coop_hd, Rect2(centro + Vector2(-tam_cg.x * 0.5, 34.0 - tam_cg.y), tam_cg), false)
			else:
				var vel_g: float = 2.6 if activo_g else 1.4
				var frame_co: bool = not movimiento_reducido and (int(anim_tiempo * vel_g) % 2 == 1)
				var tex_coop := _spr("coop_hens_2") if (frame_co and _spr("coop_hens_2")) else _spr("coop_hens")
				if tex_coop:
					var tam_c := Vector2(128.0 * esc_e.x, 96.0 * esc_e.y)
					draw_texture_rect(tex_coop, Rect2(centro + Vector2(-tam_c.x * 0.5, 30.0 - tam_c.y), tam_c), false)
				else:
					draw_colored_polygon(base, Color("8a9d4a"))
					draw_polyline(_cerrar_poligono(base), Color("6e4d30"), 2.0)
			if activo_g or _area_en_foco(ini, Vector2i(w, h)):
				var txt_g: String = "Gallinero · %s" % (str(estado_vista.get("gallinero_texto", "")) if activo_g else "libre")
				_dibujar_etiqueta_mundo(centro + Vector2(0.0, -44.0), txt_g, COLOR_RESALTADO if activo_g else COLOR_CREMA)
		elif id_ext == "horno":
			_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 42.0, 18.0)
			var activo_h: bool = bool(estado_vista.get("horno_activo", false))
			var tex_ov_hd := _spr_hd("oven_lit_hd" if activo_h else "oven_hd")
			if tex_ov_hd:
				var tam_oh := Vector2(124.0 * esc_e.x, 135.0 * esc_e.y)
				draw_texture_rect(tex_ov_hd, Rect2(centro + Vector2(-tam_oh.x * 0.5, 34.0 - tam_oh.y), tam_oh), false)
			else:
				var tex_ov := _spr("oven_lit" if activo_h else "oven_idle")
				if tex_ov:
					var tam_o := Vector2(128.0 * esc_e.x, 96.0 * esc_e.y)
					draw_texture_rect(tex_ov, Rect2(centro + Vector2(-tam_o.x * 0.5, 30.0 - tam_o.y), tam_o), false)
				else:
					draw_colored_polygon(base, Color("9a8873"))
					draw_polyline(_cerrar_poligono(base), Color("5d4d3e"), 2.0)
			if activo_h:
				var pulso_h: float = 0.24 if movimiento_reducido else (0.18 + 0.12 * sin(anim_tiempo * 5.2))
				var boca_off := Vector2(20.0, -34.0) if tex_ov_hd else Vector2(-8.0, -10.0)
				var chim_off := Vector2(18.0, -96.0) if tex_ov_hd else Vector2(8.0, -46.0)
				draw_circle(centro + boca_off, 16.0, Color(1.0, 0.58, 0.16, pulso_h))
				if not movimiento_reducido:
					for hi in range(3):
						var fh: float = fmod(anim_tiempo * 0.65 + float(hi) * 0.33, 1.0)
						draw_circle(centro + chim_off + Vector2(fh * 10.0, -fh * 24.0), 2.4 + fh * 3.2, Color(0.98, 0.95, 0.90, (1.0 - fh) * 0.48))
						draw_circle(centro + boca_off + Vector2(sin(fh * 6.0) * 5.0, -4.0 - fh * 18.0), 1.6, Color(1.0, 0.78, 0.24, (1.0 - fh) * 0.88))
			if activo_h or _area_en_foco(ini, Vector2i(w, h)):
				var txt_h: String = "Horno · Pan %s" % str(estado_vista.get("horno_texto", "")) if activo_h else "Horno · libre"
				_dibujar_etiqueta_mundo(centro + Vector2(0.0, -68.0 if tex_ov_hd else -44.0), txt_h, COLOR_RESALTADO if activo_h else COLOR_CREMA)
		elif id_ext == "dulceria":
			_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 46.0, 20.0)
			var activo_d: bool = bool(estado_vista.get("dulceria_activo", false))
			var tex_d_hd := _spr_hd("jam_house_hd")
			if tex_d_hd:
				var tam_dh := Vector2(134.0 * esc_e.x, 116.0 * esc_e.y)
				draw_texture_rect(tex_d_hd, Rect2(centro + Vector2(-tam_dh.x * 0.5, 34.0 - tam_dh.y), tam_dh), false)
				if activo_d and not movimiento_reducido:
					for vi in range(3):
						var fv: float = fmod(anim_tiempo * 0.6 + float(vi) * 0.33, 1.0)
						draw_circle(centro + Vector2(36.0 + sin(fv * 5.0) * 3.0, -18.0 - fv * 22.0), 2.4 + fv * 2.8, Color(1.0, 0.96, 0.88, (1.0 - fv) * 0.52))
			else:
				var vel_d: float = 2.4 if activo_d else 1.1
				var frame_d: bool = not movimiento_reducido and (int(anim_tiempo * vel_d) % 2 == 1)
				var tex_d := _spr("jam_house_2") if (frame_d and _spr("jam_house_2")) else _spr("jam_house")
				if tex_d:
					var tam_d := Vector2(128.0 * esc_e.x, 96.0 * esc_e.y)
					draw_texture_rect(tex_d, Rect2(centro + Vector2(-tam_d.x * 0.5, 30.0 - tam_d.y), tam_d), false)
				else:
					draw_colored_polygon(base, Color("d98c4a"))
					draw_polyline(_cerrar_poligono(base), Color("6e3a1d"), 2.0)
			if activo_d or _area_en_foco(ini, Vector2i(w, h)):
				var txt_d: String = "Dulcería · %s" % str(estado_vista.get("dulceria_texto", "")) if activo_d else "Dulcería · libre"
				_dibujar_etiqueta_mundo(centro + Vector2(0.0, -56.0), txt_d, COLOR_RESALTADO if activo_d else COLOR_CREMA)
		elif id_ext == "bodega":
			_dibujar_sombra_proyectada(centro + Vector2(0.0, 6.0), 48.0, 21.0)
			var activo_b: bool = bool(estado_vista.get("bodega_activo", false))
			var tex_b_hd := _spr_hd("winery_hd")
			if tex_b_hd:
				var tam_bh := Vector2(138.0 * esc_e.x, 130.0 * esc_e.y)
				draw_texture_rect(tex_b_hd, Rect2(centro + Vector2(-tam_bh.x * 0.5, 34.0 - tam_bh.y), tam_bh), false)
				if activo_b and not movimiento_reducido:
					for bi in range(3):
						var fb: float = fmod(anim_tiempo * 0.5 + float(bi) * 0.33, 1.0)
						draw_circle(centro + Vector2(6.0 + fb * 8.0, -78.0 - fb * 20.0), 2.5 + fb * 3.0, Color(0.95, 0.92, 0.90, (1.0 - fb) * 0.45))
			else:
				var vel_b: float = 2.2 if activo_b else 1.0
				var frame_b: bool = not movimiento_reducido and (int(anim_tiempo * vel_b) % 2 == 1)
				var tex_b := _spr("winery_house_2") if (frame_b and _spr("winery_house_2")) else _spr("winery_house")
				if tex_b:
					var tam_b := Vector2(128.0 * esc_e.x, 96.0 * esc_e.y)
					draw_texture_rect(tex_b, Rect2(centro + Vector2(-tam_b.x * 0.5, 30.0 - tam_b.y), tam_b), false)
				else:
					draw_colored_polygon(base, Color("b87a52"))
					draw_polyline(_cerrar_poligono(base), Color("5c3520"), 2.0)
			if activo_b or _area_en_foco(ini, Vector2i(w, h)):
				var txt_b: String = "Bodega · %s" % str(estado_vista.get("bodega_texto", "")) if activo_b else "Bodega · libre"
				_dibujar_etiqueta_mundo(centro + Vector2(0.0, -58.0), txt_b, COLOR_RESALTADO if activo_b else COLOR_CREMA)


func _dibujar_preview_construccion() -> void:
	if not modo_construccion or preview_construccion.is_empty():
		return
	var ok: bool = bool(preview_construccion.get("ok", false))
	var celdas: Array = preview_construccion.get("celdas", [])
	var bloqueadas: Array = preview_construccion.get("celdas_bloqueadas", [])
	for c_var in celdas:
		var c: Vector2i = c_var
		var poly: PackedVector2Array = _rc(c)
		var centro_c: Vector2 = _cm(c)
		var esta_bloq: bool = bloqueadas.has(c)
		var col_fill: Color = Color(0.90, 0.24, 0.20, 0.42) if (esta_bloq or not ok) else Color(0.24, 0.88, 0.56, 0.36)
		var col_borde: Color = Color("ff5c5c") if (esta_bloq or not ok) else Color("4bf29c")
		draw_colored_polygon(poly, col_fill)
		draw_polyline(_cerrar_poligono(poly), col_borde, 2.2)
		if esta_bloq:
			draw_line(centro_c + Vector2(-8.0, -5.0), centro_c + Vector2(8.0, 5.0), Color.WHITE, 2.0)
			draw_line(centro_c + Vector2(8.0, -5.0), centro_c + Vector2(-8.0, 5.0), Color.WHITE, 2.0)
	if not celdas.is_empty():
		var c0: Vector2 = _cm(celdas[0])
		var etiqueta_prev: String = "✓ Válido · R: girar" if ok else "✕ %s" % str(preview_construccion.get("motivo", "Bloqueado"))
		_dibujar_etiqueta_mundo(c0 + Vector2(0.0, -24.0), etiqueta_prev, Color("7dffb8") if ok else Color("ff9e9e"))


func _dibujar_instalaciones_agro() -> void:
	# GDD §15: Compostera (1,4) y Colmenar (6,7) con sprites artesanales pixel art
	var t_a: float = 0.0 if movimiento_reducido else anim_tiempo
	if bool(estado_vista.get("agro_compostera", false)):
		var cc: Vector2 = _cm(Vector2i(1, 4))
		_dibujar_sombra_proyectada(cc + Vector2(0.0, 3.0), 19.0, 8.0)
		var tex_cp_hd := _spr_hd("composter_hd")
		if tex_cp_hd:
			draw_texture_rect(tex_cp_hd, Rect2(cc - Vector2(27.0, 44.0), Vector2(54.0, 54.0)), false)
		else:
			var tex_cp := _spr("composter")
			if tex_cp:
				draw_texture(tex_cp, cc - Vector2(24.0, 30.0))
			else:
				draw_rect(Rect2(cc.x - 14.0, cc.y - 16.0, 28.0, 14.0), Color("6e4a2c"), true)
		if _celda_en_foco(Vector2i(1, 4)):
			_dibujar_etiqueta_mundo(cc + Vector2(0.0, -34.0), "Compostera", Color("b5e89a"))
	if bool(estado_vista.get("agro_colmenar", false)):
		var cb: Vector2 = _cm(Vector2i(6, 7))
		_dibujar_sombra_proyectada(cb + Vector2(0.0, 3.0), 22.0, 9.5)
		var tex_ap_hd := _spr_hd("apiary_hd")
		if tex_ap_hd:
			draw_texture_rect(tex_ap_hd, Rect2(cb - Vector2(31.0, 58.0), Vector2(62.0, 69.0)), false)
		else:
			var tex_ap := _spr("apiary")
			if tex_ap:
				draw_texture(tex_ap, cb - Vector2(24.0, 30.0))
			else:
				draw_rect(Rect2(cb.x - 12.0, cb.y - 16.0, 24.0, 13.0), Color("f5ebd2"), true)
		for ai in range(3):
			var ax: float = cb.x + sin(t_a * (3.2 + float(ai)) + float(ai) * 2.0) * 18.0
			var ay: float = cb.y - 34.0 + cos(t_a * 4.5 + float(ai)) * 6.0
			draw_circle(Vector2(ax, ay), 1.7, Color("ffd24c"))
		if _celda_en_foco(Vector2i(6, 7)):
			_dibujar_etiqueta_mundo(cb + Vector2(0.0, -46.0), "Colmenar (+1 girasol)", COLOR_RESALTADO)


func _dibujar_decoraciones() -> void:
	var decs: Array = estado_vista.get("decoraciones", [])
	if decs.is_empty():
		return
	var t_d: float = 0.0 if movimiento_reducido else anim_tiempo
	for item in decs:
		var dec: Dictionary = item
		var did: String = str(dec.get("id", ""))
		var cel := Vector2i(int(dec.get("x", 0)), int(dec.get("y", 0)))
		var c: Vector2 = _cm(cel)
		var esc: Vector2 = _escala_rebote(cel)
		var def_d: Dictionary = SistemaRelatos.DECORACIONES_CATALOGO.get(did, {})
		var clv_spr: String = str(def_d.get("sprite", did))
		var tex_d_hd := _spr_hd(clv_spr + "_hd")
		var tex := tex_d_hd if tex_d_hd else _spr(clv_spr)
		_dibujar_sombra_proyectada(c + Vector2(0.0, 2.0), 16.0, 7.0)
		if tex:
			var fac_hd: float = 0.5 if tex_d_hd else 1.0
			var sz := tex.get_size() * fac_hd * esc
			var off_y: float = 14.0 if did == "decor_willow" else (12.0 if did == "decor_fountain" else (10.0 if did == "decor_pergola" else 8.0))
			draw_texture_rect(tex, Rect2(c + Vector2(-sz.x * 0.5, off_y - sz.y), sz), false)
		if did == "decor_lamp" and (franja_horaria == "atardecer" or franja_horaria == "noche"):
			var pulso_l: float = 0.24 if franja_horaria == "noche" else 0.14
			if not movimiento_reducido:
				pulso_l += sin(t_d * 3.5 + float(cel.x + cel.y)) * 0.03
			draw_circle(c + Vector2(0.0, -36.0), 34.0, Color(1.0, 0.82, 0.34, pulso_l))
			draw_circle(c + Vector2(0.0, -36.0), 14.0, Color(1.0, 0.94, 0.64, pulso_l * 1.4))
		elif did == "decor_fountain" and not movimiento_reducido:
			var f_onda: float = fmod(t_d * 0.9 + float(cel.x) * 0.2, 1.0)
			draw_arc(c + Vector2(0.0, -10.0), 4.0 + f_onda * 10.0, 0.0, TAU, 16, Color(0.76, 0.96, 1.0, (1.0 - f_onda) * 0.65), 1.3)
		if _celda_en_foco(cel):
			_dibujar_etiqueta_mundo(c + Vector2(0.0, -40.0), str(def_d.get("nombre", "Adorno")), COLOR_CREMA)


func _dibujar_cartel_entrada() -> void:
	# GDD §18: Cartel de entrada editable con sprite HD ilustrado
	var c: Vector2 = _cm(CARTEL_CELDA)
	_dibujar_sombra_proyectada(c + Vector2(0.0, 2.0), 16.0, 6.5)
	var tex_sg_hd := _spr_hd("sign_post_hd")
	if tex_sg_hd:
		draw_texture_rect(tex_sg_hd, Rect2(c - Vector2(26.0, 48.0), Vector2(52.0, 56.0)), false)
	else:
		var tex_sg := _spr("sign_post")
		if tex_sg:
			draw_texture(tex_sg, c - Vector2(24.0, 36.0))
		else:
			draw_line(c + Vector2(-11.0, 2.0), c + Vector2(-11.0, -18.0), Color("5b3b1e"), 2.5)
			draw_line(c + Vector2(11.0, 2.0), c + Vector2(11.0, -18.0), Color("5b3b1e"), 2.5)
			draw_rect(Rect2(c.x - 16.0, c.y - 26.0, 32.0, 13.0), Color("8a5a32"), true)
	if _celda_en_foco(CARTEL_CELDA):
		var nom: String = str(estado_vista.get("nombre_chacra", SistemaFauna.NOMBRE_CHACRA_DEFECTO))
		_dibujar_etiqueta_mundo(c + Vector2(0.0, -48.0), nom, COLOR_CREMA)


func _dibujar_fauna_silvestre() -> void:
	# GDD §18 + v4.7.0: Fauna patagónica HD articulada a 60 FPS (5 rigs: Tero, Carpintero, Hornero, Zorro gris y Choique)
	# con nido de barro del Hornero, tocón del Carpintero y micro-comportamientos vivos.
	var libreta: Dictionary = estado_vista.get("libreta_fauna", {})
	var t_f: float = 0.0 if movimiento_reducido else anim_tiempo
	var idx_esp: int = 0
	for esp in SistemaFauna.todas_las_especies():
		idx_esp += 1
		var eid: String = str(esp["id"])
		var cel: Vector2i = esp["celda"]
		if edificio_en_celda(cel) != "" or indice_parcela_en_celda(cel) >= 0:
			continue
		var c: Vector2 = _cm(cel)
		var avistado: bool = bool(libreta.get(eid, false))
		var paso_dx: float = 0.0
		var salto: float = 0.0
		var flip_fa: float = 1.0
		if not movimiento_reducido:
			match eid:
				"tero":
					paso_dx = sin(t_f * 1.1) * 6.5
					flip_fa = 1.0 if cos(t_f * 1.1) >= 0.0 else -1.0
					salto = -absf(sin(t_f * 3.2)) * 2.2
				"zorro":
					flip_fa = 1.0 if fmod(t_f, 9.0) < 4.8 else -1.0

		# Hábitats artesanales: poste + casita de barro del Hornero y tocón de madera del Carpintero
		if eid == "hornero":
			_dibujar_sombra_proyectada(c + Vector2(2.0, 3.0), 13.0, 5.2)
			draw_rect(Rect2(c.x - 3.0, c.y - 24.0, 6.0, 26.0), Color("704a2b"), true)
			draw_rect(Rect2(c.x - 3.0, c.y - 24.0, 2.2, 26.0), Color("96673d"), true)
			# Casita redonda de barro tradicional con abertura lateral
			draw_circle(c + Vector2(-9.0, -25.0), 9.5, Color("b86f42"))
			draw_circle(c + Vector2(-10.5, -27.5), 5.5, Color("d48e5d"))
			draw_circle(c + Vector2(-5.5, -24.5), 3.4, Color("3c2416"))
		elif eid == "carpintero":
			_dibujar_sombra_proyectada(c + Vector2(4.0, 3.0), 13.0, 5.2)
			draw_rect(Rect2(c.x + 6.0, c.y - 34.0, 9.0, 36.0), Color("6b4628"), true)
			draw_rect(Rect2(c.x + 6.0, c.y - 34.0, 3.2, 36.0), Color("92653d"), true)
			draw_ellipse_or_cap_tocon(c + Vector2(10.5, -34.0))
		else:
			_dibujar_sombra_proyectada(c + Vector2(paso_dx, 3.0), 14.0 if eid == "zorro" or eid == "choique" else 11.0, 5.0)

		var rig_f: String = "fauna_" + eid
		var pos_fa := c + Vector2(paso_dx, salto + (2.0 if eid != "hornero" and eid != "carpintero" else 0.0))
		var alto_f: float = 38.0
		match eid:
			"tero":
				alto_f = 34.0
			"carpintero":
				alto_f = 32.0
				pos_fa = c + Vector2(-3.0, -6.0)
			"hornero":
				alto_f = 28.0
				pos_fa = c + Vector2(3.0, -18.0)
			"zorro":
				alto_f = 36.0
			"choique":
				alto_f = 48.0

		if RigPersonaje.tiene_rig(rig_f):
			RigPersonaje.dibujar_fauna(self, rig_f, pos_fa, alto_f, {
				"tiempo": t_f,
				"flip_x": flip_fa,
				"movimiento_reducido": movimiento_reducido,
				"fase_parpadeo": float(idx_esp) * 0.85,
			})
		else:
			var tex_f_hd := _spr_hd(rig_f + "_hd")
			if tex_f_hd:
				var sz_fh: Vector2 = tex_f_hd.get_size()
				var aw_fh: float = alto_f * (sz_fh.x / maxf(1.0, sz_fh.y))
				draw_set_transform(pos_fa, 0.0, Vector2(flip_fa, 1.0))
				draw_texture_rect(tex_f_hd, Rect2(-aw_fh * 0.5, -alto_f, aw_fh, alto_f), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				var tex_f := _spr(rig_f)
				if tex_f:
					draw_texture(tex_f, pos_fa - Vector2(16.0, 26.0))
				else:
					draw_circle(c + Vector2(0.0, -6.0), 5.0, COLOR_CREMA)

		if eid == "hornero" and not movimiento_reducido and fmod(t_f, 4.0) < 1.6:
			var fy_n: float = fmod(t_f * 1.5, 1.0)
			draw_circle(c + Vector2(13.0 + fy_n * 5.0, -40.0 - fy_n * 10.0), 1.9, Color(1.0, 0.92, 0.56, (1.0 - fy_n) * 0.9))
			draw_circle(c + Vector2(18.0 + fy_n * 3.0, -36.0 - fy_n * 12.0), 1.4, Color(1.0, 0.96, 0.72, (1.0 - fy_n) * 0.75))
		elif eid == "carpintero" and not movimiento_reducido and fmod(t_f, 3.6) < 1.35:
			var fa_c: float = fmod(t_f * 3.8, 1.0)
			draw_circle(c + Vector2(7.0 + fa_c * 7.0, -28.0 + fa_c * 11.0), 1.5, Color(0.88, 0.70, 0.44, (1.0 - fa_c) * 0.92))
		var marca_col: Color = Color("7dffb8") if avistado else (Color("80e8ff") if bool(esp.get("rara", false)) else COLOR_RESALTADO)
		var pulso_f: float = 1.0 if (movimiento_reducido or avistado) else (0.75 + 0.25 * sin(t_f * 4.0))
		var marca_y: float = -52.0 if eid == "choique" else (-48.0 if eid == "hornero" else (-42.0 if eid == "carpintero" else -38.0))
		draw_circle(c + Vector2(paso_dx, marca_y), 3.0 * pulso_f, marca_col)


func draw_ellipse_or_cap_tocon(centro: Vector2) -> void:
	draw_set_transform(centro, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 4.8, Color("b88b5a"))
	draw_circle(Vector2.ZERO, 2.4, Color("8a5d34"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dibujar_visitante_galeria() -> void:
	var vis: Dictionary = estado_vista.get("visitante_pendiente", {})
	if vis.is_empty():
		return
	if edificio_en_celda(VISITANTE_CELDA) != "" or not decoracion_en_celda(VISITANTE_CELDA).is_empty():
		return
	var pid: String = str(vis.get("personaje", "luz"))
	var t_v: float = 0.0 if movimiento_reducido else anim_tiempo
	var c_v: Vector2 = _cm(VISITANTE_CELDA)
	var esc_v: Vector2 = _escala_rebote(VISITANTE_CELDA)
	var flote: float = 0.0 if movimiento_reducido else sin(t_v * 3.0) * 2.2
	_dibujar_sombra_proyectada(c_v + Vector2(0.0, 2.0), 12.5, 5.2)
	var rig_vis: String = "worker_" + pid
	if RigPersonaje.tiene_rig(rig_vis):
		RigPersonaje.dibujar_humano(self, rig_vis, c_v + Vector2(0.0, 6.0), 64.0, {
			"tiempo": t_v,
			"caminando": false,
			"oficio": pid,
			"escala_extra": esc_v,
			"movimiento_reducido": movimiento_reducido,
			"fase_parpadeo": 0.9,
		})
	else:
		var tex_v_hd := _spr_hd("worker_" + pid + "_hd")
		if tex_v_hd:
			var alto_vh: float = 64.0
			var sz_vt: Vector2 = tex_v_hd.get_size()
			var ancho_vh: float = alto_vh * (sz_vt.x / maxf(1.0, sz_vt.y))
			draw_texture_rect(tex_v_hd, Rect2(c_v + Vector2(-ancho_vh * 0.5, 6.0 - alto_vh), Vector2(ancho_vh, alto_vh)), false)
		else:
			var tex_v := _spr("worker_" + pid)
			if tex_v:
				draw_texture(tex_v, c_v + Vector2(-tex_v.get_size().x * 0.5, 8.0 - tex_v.get_size().y))
	# Globito flotante dorado indicando que el vecino te visita en la galería
	var g_pos := c_v + Vector2(0.0, -68.0 + flote)
	draw_rect(Rect2(g_pos - Vector2(11.0, 8.0), Vector2(22.0, 14.0)), Color("fff1d2"), true)
	draw_rect(Rect2(g_pos - Vector2(11.0, 8.0), Vector2(22.0, 14.0)), Color("d99426"), false, 1.5)
	for di in range(-1, 2):
		draw_circle(g_pos + Vector2(float(di) * 5.0, -1.0), 1.6, Color("006b60"))
	if _celda_en_foco(VISITANTE_CELDA):
		_dibujar_etiqueta_mundo(c_v + Vector2(0.0, -86.0), "★ %s" % str(vis.get("titulo", "Visita")), COLOR_RESALTADO)


func _tramo_suave(u: float) -> Dictionary:
	var uc: float = clampf(u, 0.0, 1.0)
	var pos_t: float = smoothstep(0.0, 1.0, uc)
	var peso: float = clampf(minf(uc / 0.18, (1.0 - uc) / 0.18), 0.0, 1.0)
	return {"pos_t": pos_t, "peso": peso}


func _dibujar_mascota_pampa() -> void:
	if edificio_en_celda(PAMPA_CELDA) != "" or not decoracion_en_celda(PAMPA_CELDA).is_empty():
		return
	var c_p: Vector2 = _cm(PAMPA_CELDA)
	var esc_p: Vector2 = _escala_rebote(PAMPA_CELDA)
	var feliz_p: bool = rebotes_celda.has(PAMPA_CELDA)
	# Ciclo natural con smoothstep + blend de trote (0 snaps al arrancar/frenar ni al girar!)
	var ciclo_p: float = 0.0 if movimiento_reducido else fmod(anim_tiempo, 14.0)
	var paso_x: float = 0.0
	var mira_der: float = 1.0
	var peso_trote: float = 0.0
	if not movimiento_reducido:
		if ciclo_p < 3.4:
			var tr1: Dictionary = _tramo_suave(ciclo_p / 3.4)
			paso_x = lerpf(-7.5, 7.5, float(tr1["pos_t"]))
			mira_der = 1.0
			peso_trote = float(tr1["peso"])
		elif ciclo_p < 7.0:
			paso_x = 7.5
			mira_der = 1.0 if ciclo_p < 6.4 else -1.0 # Gira tranquilo antes de arrancar la vuelta
			peso_trote = 0.0
		elif ciclo_p < 10.4:
			var tr2: Dictionary = _tramo_suave((ciclo_p - 7.0) / 3.4)
			paso_x = lerpf(7.5, -7.5, float(tr2["pos_t"]))
			mira_der = -1.0
			peso_trote = float(tr2["peso"])
		else:
			paso_x = -7.5
			mira_der = -1.0 if ciclo_p < 13.4 else 1.0
			peso_trote = 0.0
	_dibujar_sombra_proyectada(c_p + Vector2(paso_x, 4.0), 14.0, 5.5)
	if RigPersonaje.tiene_rig("pet_pampa"):
		RigPersonaje.dibujar_pampa(self, c_p + Vector2(paso_x, 8.0), 46.0, {
			"tiempo": anim_tiempo,
			"flip_x": mira_der,
			"trotando": peso_trote > 0.05,
			"peso_trote": peso_trote,
			"feliz": feliz_p,
			"escala_extra": esc_p,
			"movimiento_reducido": movimiento_reducido,
		})
	else:
		var tex_p_hd := _spr_hd("pet_pampa_hd")
		if tex_p_hd:
			draw_texture_rect(tex_p_hd, Rect2(c_p + Vector2(paso_x - 22.0, -37.0), Vector2(44.0, 46.0)), false)
	if _celda_en_foco(PAMPA_CELDA) and textos_flotantes.is_empty():
		_dibujar_etiqueta_mundo(c_p + Vector2(paso_x, -44.0), "Pampa ♥ (clic para acariciar)", Color("ffbad2"))


func _dibujar_equipo_chacra() -> void:
	# v4.5.1: integrantes del equipo con Rig 2D articulado + Blend Tree suave (0 snaps)
	var lista: Array = estado_vista.get("equipo_visibles", [])
	if lista.is_empty():
		return
	var t_e: float = 0.0 if movimiento_reducido else anim_tiempo
	var puestos: Dictionary = {
		"malena": Vector2i(4, 7),
		"ramiro": Vector2i(6, 3),
		"nadia": Vector2i(3, 3),
	}
	for item in lista:
		var tid: String = str(item.get("id", ""))
		if not puestos.has(tid):
			continue
		var cel: Vector2i = puestos[tid]
		if edificio_en_celda(cel) != "" or indice_parcela_en_celda(cel) >= 0:
			continue
		var fase_id: float = 0.0 if tid == "malena" else (2.3 if tid == "ramiro" else 4.7)
		var c: Vector2 = _cm(cel)
		var cic_w: float = 0.0 if movimiento_reducido else fmod(t_e + fase_id, 12.0)
		var dx: float = 0.0
		var peso_cam: float = 0.0
		if not movimiento_reducido:
			if cic_w < 5.5:
				dx = -4.5
				peso_cam = 0.0
			elif cic_w < 7.7:
				var tw1: Dictionary = _tramo_suave((cic_w - 5.5) / 2.2)
				dx = lerpf(-4.5, 4.5, float(tw1["pos_t"]))
				peso_cam = float(tw1["peso"])
			elif cic_w < 9.8:
				dx = 4.5
				peso_cam = 0.0
			else:
				var tw2: Dictionary = _tramo_suave((cic_w - 9.8) / 2.2)
				dx = lerpf(4.5, -4.5, float(tw2["pos_t"]))
				peso_cam = float(tw2["peso"])
		var pos_w: Vector2 = c + Vector2(dx, 0.0)
		_dibujar_sombra_proyectada(pos_w + Vector2(0.0, 3.0), 11.5, 5.0)
		var rig_w: String = "worker_" + tid
		var alto_wh: float = 64.0 if tid == "ramiro" else 61.0
		if RigPersonaje.tiene_rig(rig_w):
			RigPersonaje.dibujar_humano(self, rig_w, pos_w + Vector2(0.0, 5.0), alto_wh, {
				"tiempo": t_e,
				"caminando": peso_cam > 0.05,
				"peso_caminar": peso_cam,
				"fase_paso": (t_e + fase_id) * 8.2,
				"oficio": tid,
				"movimiento_reducido": movimiento_reducido,
				"fase_parpadeo": fase_id,
			})
		else:
			var tex_w_hd := _spr_hd("worker_" + tid + "_hd")
			if tex_w_hd:
				var sz_wt: Vector2 = tex_w_hd.get_size()
				var ancho_wh: float = alto_wh * (sz_wt.x / maxf(1.0, sz_wt.y))
				draw_texture_rect(tex_w_hd, Rect2(pos_w + Vector2(-ancho_wh * 0.5, 5.0 - alto_wh), Vector2(ancho_wh, alto_wh)), false)
		if bool(item.get("feliz", false)):
			var bp: float = 0.0 if movimiento_reducido else sin(t_e * 3.0 + fase_id) * 1.6
			draw_circle(pos_w + Vector2(11.0, -56.0 + bp), 2.3, COLOR_RESALTADO)
		if _celda_en_foco(cel):
			var nom_w: String = str(item.get("nombre", tid.capitalize()))
			var of_w: String = str(item.get("oficio", ""))
			_dibujar_etiqueta_mundo(pos_w + Vector2(0.0, -64.0), "%s · %s" % [nom_w, of_w], COLOR_CREMA)


func _dibujar_vinculo_luz() -> void:
	if not bool(estado_vista.get("luz_activa", false)):
		return
	var idx: int = clampi(int(estado_vista.get("luz_parcela", 0)), 0, PARCELAS_CELDAS.size() - 1)
	var est_luz: String = str(estado_vista.get("luz_estado", "vigilando"))
	var p_origen: Vector2 = _cm(PARCELAS_CELDAS[idx]) + Vector2(0.0, -6.0)
	if est_luz == "esperando_molino":
		p_origen = _cm(Vector2i(5, 1)) + Vector2(0.0, -10.0)
	var p_molino: Vector2 = _cm(Vector2i(7, 1)) + Vector2(0.0, -10.0)
	draw_dashed_line(p_origen, p_molino, COLOR_RESALTADO, 2.2, 6.0)
	var medio: Vector2 = p_origen.lerp(p_molino, 0.5)
	var ciclo_l: float = 0.0 if movimiento_reducido else fmod(anim_tiempo, 8.4)
	var peso_l: float = 0.0
	var off_l: float = 0.0
	if not movimiento_reducido:
		if ciclo_l < 3.0:
			var tl1: Dictionary = _tramo_suave(ciclo_l / 3.0)
			off_l = lerpf(-10.0, 10.0, float(tl1["pos_t"]))
			peso_l = float(tl1["peso"])
		elif ciclo_l < 4.2:
			off_l = 10.0
			peso_l = 0.0
		elif ciclo_l < 7.2:
			var tl2: Dictionary = _tramo_suave((ciclo_l - 4.2) / 3.0)
			off_l = lerpf(10.0, -10.0, float(tl2["pos_t"]))
			peso_l = float(tl2["peso"])
		else:
			off_l = -10.0
			peso_l = 0.0
	var pos_luz: Vector2 = medio + Vector2(off_l, 0.0)
	_dibujar_sombra_proyectada(pos_luz + Vector2(0.0, 4.0), 11.5, 4.8)
	if RigPersonaje.tiene_rig("worker_luz"):
		RigPersonaje.dibujar_humano(self, "worker_luz", pos_luz + Vector2(0.0, 5.0), 61.0, {
			"tiempo": anim_tiempo,
			"caminando": peso_l > 0.05,
			"peso_caminar": peso_l,
			"fase_paso": anim_tiempo * 8.6,
			"oficio": "luz",
			"movimiento_reducido": movimiento_reducido,
			"fase_parpadeo": 1.6,
		})
	else:
		var tex_luz_hd := _spr_hd("worker_luz_hd")
		if tex_luz_hd:
			var alto_lh: float = 61.0
			var sz_lt: Vector2 = tex_luz_hd.get_size()
			var ancho_lh: float = alto_lh * (sz_lt.x / maxf(1.0, sz_lt.y))
			draw_texture_rect(tex_luz_hd, Rect2(pos_luz + Vector2(-ancho_lh * 0.5, 5.0 - alto_lh), Vector2(ancho_lh, alto_lh)), false)
	var txt_luz: String = "Luz · espera molino ($R 3)" if est_luz == "esperando_molino" else "Luz P%d ($R 3)" % (idx + 1)
	_dibujar_etiqueta_mundo(pos_luz + Vector2(0.0, -66.0), txt_luz, COLOR_RESALTADO)


func _texto_tooltip_celda(celda: Vector2i) -> String:
	if not Grilla.en_limites(celda) or modo_construccion:
		return ""
	var p_idx: int = indice_parcela_en_celda(celda)
	if p_idx >= 0:
		var ps: Array = estado_vista.get("parcelas", [])
		if p_idx < ps.size():
			var pi: Dictionary = ps[p_idx]
			if str(pi.get("estado", "libre")) == "libre":
				return "Parcela %d · Clic para elegir y sembrar" % (p_idx + 1)
			return ""
	var ed: String = edificio_en_celda(celda)
	if ed.is_empty():
		var dec_h: Dictionary = decoracion_en_celda(celda)
		if not dec_h.is_empty():
			var d_info: Dictionary = SistemaRelatos.DECORACIONES_CATALOGO.get(str(dec_h.get("id", "")), {})
			return "%s · Clic para inspeccionar o retirar" % str(d_info.get("nombre", "Decoración"))
		if celda == PAMPA_CELDA:
			return "Pampa · Perro ovejero · Clic para acariciar ♥"
		if celda == VISITANTE_CELDA:
			var vis_h: Dictionary = estado_vista.get("visitante_pendiente", {})
			if not vis_h.is_empty():
				return "Visita en la galería: %s · Clic para charlar" % str(vis_h.get("titulo", "Vecino"))
		for esp in SistemaFauna.todas_las_especies():
			if esp["celda"] == celda:
				var av: bool = bool((estado_vista.get("libreta_fauna", {}) as Dictionary).get(str(esp["id"]), false))
				return "%s · %s" % [str(esp["nombre"]), "Ya avistado" if av else "Clic para avistar"]
	if celda == CARTEL_CELDA:
		return "Cartel de entrada · Clic para renombrar"
	match ed:
		"casa":
			return "Casa de La Vuelta · Clic para inspeccionar"
		"galpon":
			return "Galpón (%d/%d) · Clic para ver stock" % [int(estado_vista.get("espacio_usado", 0)), int(estado_vista.get("espacio_max", 40))]
		"molino":
			return "Molino compartido · Harina y aceite"
		"cisterna":
			return "Cisterna · Agua %d/%d" % [int(estado_vista.get("agua", 0)), int(estado_vista.get("agua_max", 12))]
		"gallinero":
			return "Gallinero · Clic para postura o mover"
		"horno":
			return "Horno de barro · Clic para hornear pan"
		"dulceria":
			return "Dulcería del Valle · Dulce de anco y galletas"
		"bodega":
			return "Bodega y Secadero · Vino Malbec y Yerba Mate"
	return ""


func _dibujar_hover_y_seleccion() -> void:
	if Grilla.en_limites(celda_hover) and celda_hover != celda_seleccionada:
		var poly_h: PackedVector2Array = _rc(celda_hover)
		draw_colored_polygon(poly_h, Color(1.0, 0.95, 0.82, 0.16))
		draw_polyline(_cerrar_poligono(poly_h), Color(1.0, 0.95, 0.82, 0.72), 1.6)
		var tip: String = _texto_tooltip_celda(celda_hover)
		if not tip.is_empty():
			_dibujar_etiqueta_mundo(_cm(celda_hover) + Vector2(0.0, -34.0), tip, COLOR_CREMA)

	if Grilla.en_limites(celda_seleccionada):
		var poly_s: PackedVector2Array = _rc(celda_seleccionada)
		var es_parcela: bool = indice_parcela_en_celda(celda_seleccionada) >= 0
		var color_borde: Color = COLOR_RESALTADO if es_parcela else COLOR_SELECCION
		draw_colored_polygon(poly_s, Color(color_borde.r, color_borde.g, color_borde.b, 0.22))
		draw_polyline(_cerrar_poligono(poly_s), color_borde, 2.6)


func _dibujar_etiqueta_mundo(pos: Vector2, texto: String, color_texto: Color) -> void:
	var fuente: Font = ThemeDB.fallback_font
	if fuente == null:
		return
	var z_cam: int = camara.zoom_entero if camara else 1
	var tam: int = 8 if z_cam >= 3 else (9 if z_cam == 2 else 11)
	var pad_x: float = 4.0 if z_cam >= 2 else 6.0
	var alto_c: float = 12.0 if z_cam >= 2 else 16.0
	var off_y: float = 9.0 if z_cam >= 2 else 12.0
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var fondo_rect := Rect2(pos.x - ancho * 0.5 - pad_x, pos.y - off_y, ancho + pad_x * 2.0, alto_c)
	draw_rect(Rect2(fondo_rect.position + Vector2(1.0, 1.5), fondo_rect.size), Color(0.0, 0.0, 0.0, 0.28), true)
	draw_rect(fondo_rect, Color(0.11, 0.11, 0.13, 0.80), true)
	draw_rect(fondo_rect, Color(COLOR_RESALTADO.r, COLOR_RESALTADO.g, COLOR_RESALTADO.b, 0.55), false, 1.0)
	draw_string(fuente, Vector2(pos.x - ancho * 0.5, pos.y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color_texto)


func _cerrar_poligono(poly: PackedVector2Array) -> PackedVector2Array:
	var cerrado := PackedVector2Array(poly)
	if poly.size() > 0:
		cerrado.append(poly[0])
	return cerrado


# --- Pipeline Gráfico 2.5D HD (v5.0.0) ---
# Incorpora: Procedural Instancing GPU (MultiMeshInstance2D), DirectionalLight2D + PointLight2D sobre
# CanvasTexture PBR 2D (normal + specular), Reflejos Planares en acequia y Y-Sort real en CapaPrimerPlano.

func configurar_movimiento_reducido(activo: bool) -> void:
	movimiento_reducido = activo
	_sincronizar_pipeline_25d()
	queue_redraw()


func _inicializar_pipeline_25d() -> void:
	# 1. Luz direccional 2D (reactiva a los 19 mapas normal + specular PBR 2D)
	if sol_valle == null:
		sol_valle = DirectionalLight2D.new()
		sol_valle.name = "SolValle"
		sol_valle.blend_mode = Light2D.BLEND_MODE_ADD
		sol_valle.color = Color(1.0, 0.96, 0.86, 1.0)
		sol_valle.energy = 0.20
		sol_valle.height = 0.52
		sol_valle.rotation_degrees = -34.0
		sol_valle.shadow_enabled = false
		add_child(sol_valle)

	# 2. Luz puntual cálida del farol junto al puente/casa para atardecer y noche
	if luz_farol_valle == null:
		luz_farol_valle = PointLight2D.new()
		luz_farol_valle.name = "LuzFarolValle"
		luz_farol_valle.blend_mode = Light2D.BLEND_MODE_ADD
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1.0, 0.86, 0.52, 1.0), Color(1.0, 0.68, 0.28, 0.45), Color(0.0, 0.0, 0.0, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.width = 160
		gtex.height = 160
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(0.5, 0.0)
		gtex.gradient = grad
		luz_farol_valle.texture = gtex
		luz_farol_valle.texture_scale = 2.6
		luz_farol_valle.height = 0.42
		luz_farol_valle.energy = 0.0
		add_child(luz_farol_valle)

	# 3. Procedural Instancing GPU: 420 ramilletes de pasto patagónico en 1 solo draw call
	if instancias_prado == null:
		instancias_prado = MultiMeshInstance2D.new()
		instancias_prado.name = "InstanciasPrado"
		instancias_prado.z_index = 1
		var mesh_brizna := _crear_malla_ramillete_prado()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh_brizna
		mm.instance_count = 420
		instancias_prado.multimesh = mm
		if ResourceLoader.exists("res://assets/shaders/instancing_prado.gdshader"):
			_mat_instancias = ShaderMaterial.new()
			_mat_instancias.shader = load("res://assets/shaders/instancing_prado.gdshader")
			instancias_prado.material = _mat_instancias
		add_child(instancias_prado)
		_poblar_instancias_prado()

	# 4. Capa de oclusión Y-Sort real frente al protagonista (z_index = 6 > Protagonista z_index = 5)
	if capa_primer_plano == null:
		capa_primer_plano = CapaPrimerPlano.new()
		capa_primer_plano.name = "CapaPrimerPlano"
		capa_primer_plano.terreno = self
		capa_primer_plano.z_index = 6
		add_child(capa_primer_plano)

	_sincronizar_pipeline_25d()


func _crear_malla_ramillete_prado() -> ArrayMesh:
	var am := ArrayMesh.new()
	var verts := PackedVector2Array([
		# Brizna izquierda inclinada
		Vector2(-3.2, 0.0), Vector2(-1.4, 0.0), Vector2(-4.2, -8.5),
		# Brizna central alta
		Vector2(-1.1, 0.0), Vector2(1.1, 0.0), Vector2(0.2, -11.0),
		# Brizna derecha inclinada
		Vector2(1.2, 0.0), Vector2(3.1, 0.0), Vector2(4.1, -7.8),
	])
	var uvs := PackedVector2Array([
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0),
	])
	var cols := PackedColorArray([
		Color(0.75, 0.85, 0.72, 0.88), Color(0.75, 0.85, 0.72, 0.88), Color(1.0, 1.0, 0.92, 0.92),
		Color(0.78, 0.88, 0.74, 0.90), Color(0.78, 0.88, 0.74, 0.90), Color(1.0, 1.0, 0.95, 0.95),
		Color(0.74, 0.84, 0.70, 0.88), Color(0.74, 0.84, 0.70, 0.88), Color(0.98, 0.99, 0.90, 0.90),
	])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _poblar_instancias_prado() -> void:
	if instancias_prado == null or instancias_prado.multimesh == null:
		return
	var mm: MultiMesh = instancias_prado.multimesh
	var total: int = mm.instance_count
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260500 + orientacion_vista * 97
	var colocadas: int = 0
	var intentos: int = 0
	while colocadas < total and intentos < total * 8:
		intentos += 1
		var fx: float = rng.randf_range(-3.4, float(Grilla.ANCHO) + 2.6)
		var fy: float = rng.randf_range(-2.2, float(Grilla.ALTO) + 2.8)
		var cel := Vector2i(int(floor(fx)), int(floor(fy)))
		if cel.x == ACEQUIA_COLUMNA:
			continue
		if Grilla.en_limites(cel):
			if edificio_en_celda(cel) != "" or indice_parcela_en_celda(cel) >= 0 or CAMINO_LAJAS.has(cel):
				continue
			if cel == CARTEL_CELDA or cel == PAMPA_CELDA or cel == VISITANTE_CELDA or cel == Vector2i(4, 2) or cel == Vector2i(5, 2) or cel == Vector2i(5, 3):
				continue
			if cel.y <= 2 and cel.x >= 1 and cel.x <= 8:
				continue
		# Posición isométrica interpolada dentro de la celda
		var base_c: Vector2 = _cm(cel)
		var ox: float = rng.randf_range(-19.0, 19.0)
		var oy: float = rng.randf_range(-8.5, 8.5)
		var pos: Vector2 = base_c + Vector2(ox, oy)
		var esc: float = rng.randf_range(0.68, 1.18)
		var flip_x: float = -1.0 if rng.randf() < 0.5 else 1.0
		var xform := Transform2D(0.0, Vector2(esc * flip_x, esc), 0.0, pos)
		mm.set_instance_transform_2d(colocadas, xform)
		var matiz: float = rng.randf_range(-0.07, 0.08)
		var col_i := Color(0.36 + matiz, 0.62 + matiz * 1.1, 0.22 + matiz * 0.5, 0.78)
		mm.set_instance_color(colocadas, col_i)
		mm.set_instance_custom_data(colocadas, Color(rng.randf(), rng.randf_range(0.65, 1.35), 0.0, 1.0))
		colocadas += 1


func _sincronizar_pipeline_25d() -> void:
	if sol_valle != null:
		var factor_clima: float = 0.45 if clima_actual == "lluvia" else (0.78 if clima_actual == "helada" else 1.0)
		match franja_horaria:
			"manana":
				sol_valle.color = Color(1.0, 0.93, 0.78, 1.0)
				sol_valle.energy = 0.15 * factor_clima
				sol_valle.height = 0.42
				sol_valle.rotation_degrees = -52.0
			"atardecer":
				sol_valle.color = Color(1.0, 0.66, 0.32, 1.0)
				sol_valle.energy = 0.24 * factor_clima
				sol_valle.height = 0.28
				sol_valle.rotation_degrees = 36.0
			"noche":
				sol_valle.color = Color(0.42, 0.60, 0.95, 1.0)
				sol_valle.energy = 0.12
				sol_valle.height = 0.58
				sol_valle.rotation_degrees = 128.0
			_:
				sol_valle.color = Color(1.0, 0.97, 0.88, 1.0)
				sol_valle.energy = 0.13 * factor_clima
				sol_valle.height = 0.55
				sol_valle.rotation_degrees = -28.0

	if luz_farol_valle != null:
		luz_farol_valle.position = _cm(PUENTE_CELDA) + Vector2(-12.0, -18.0)
		match franja_horaria:
			"noche":
				luz_farol_valle.energy = 0.68
				luz_farol_valle.color = Color(1.0, 0.84, 0.44, 1.0)
			"atardecer":
				luz_farol_valle.energy = 0.34
				luz_farol_valle.color = Color(1.0, 0.76, 0.36, 1.0)
			_:
				luz_farol_valle.energy = 0.0

	if _mat_instancias != null:
		var tinte: Color = Color(1.0, 1.0, 1.0, 1.0)
		match estacion_actual:
			"verano":
				tinte = Color(0.95, 1.04, 0.82, 1.0)
			"otono":
				tinte = Color(1.18, 0.92, 0.54, 1.0)
			"invierno":
				tinte = Color(0.76, 0.88, 0.92, 0.85)
		if franja_horaria == "noche":
			tinte = tinte * Color(0.55, 0.64, 0.86, 1.0)
		elif franja_horaria == "atardecer":
			tinte = tinte * Color(1.06, 0.86, 0.68, 1.0)
		_mat_instancias.set_shader_parameter("tinte_estacion", tinte)
		var f_viento: float = 0.0 if movimiento_reducido else (3.6 if clima_actual == "brisa" else (2.4 if clima_actual == "lluvia" else 1.5))
		_mat_instancias.set_shader_parameter("fuerza_viento", f_viento)
		_mat_instancias.set_shader_parameter("velocidad_viento", 0.0 if movimiento_reducido else (2.8 if clima_actual == "brisa" else 1.85))

	if capa_primer_plano != null:
		capa_primer_plano.queue_redraw()


func _dibujar_reflejos_planares_acequia() -> void:
	# Reflejos planares invertidos sobre la lamina de agua (col 9) con ondulacion horizontal
	var t_r: float = 0.0 if movimiento_reducido else anim_tiempo
	var alfa_base: float = 0.19 if franja_horaria == "noche" else (0.28 if franja_horaria == "atardecer" else 0.24)
	var col_tinte: Color = Color(0.72, 0.84, 1.0, alfa_base) if franja_horaria == "noche" else (
		Color(1.0, 0.84, 0.62, alfa_base) if franja_horaria == "atardecer" else Color(0.84, 0.96, 1.0, alfa_base)
	)
	var tex_arbol_hd := _spr_hd("tree_" + estacion_actual + "_hd")
	var reflejos_alamos: Array[Vector2i] = [Vector2i(10, 0), Vector2i(11, 1), Vector2i(11, 3), Vector2i(11, 10)]
	for cel_al in reflejos_alamos:
		var cel_agua := Vector2i(ACEQUIA_COLUMNA, clampi(cel_al.y + 1, 0, Grilla.ALTO - 1))
		if cel_agua == PUENTE_CELDA:
			continue
		var p_ag: Vector2 = _cm(cel_agua)
		var ond: float = sin(t_r * 3.1 + float(cel_agua.y) * 1.6) * 2.2
		if tex_arbol_hd:
			draw_texture_rect(tex_arbol_hd, Rect2(p_ag.x - 13.0 + ond, p_ag.y + 24.0, 26.0, -34.0), false, col_tinte)
		else:
			draw_colored_polygon(PackedVector2Array([
				p_ag + Vector2(-8.0 + ond, -3.0),
				p_ag + Vector2(8.0 + ond, -3.0),
				p_ag + Vector2(3.0 - ond, 14.0),
				p_ag + Vector2(-3.0 - ond, 14.0),
			]), col_tinte)

	# Reflejo planar del molino y cisterna cercanos al canal (col 9, filas 1..3)
	var tex_wm := _spr_hd("windmill_hd")
	if tex_wm:
		var p_wm: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, 2))
		var ond_m: float = sin(t_r * 2.6 + 0.9) * 1.8
		draw_texture_rect(tex_wm, Rect2(p_wm.x - 16.0 + ond_m, p_wm.y + 28.0, 32.0, -44.0), false, Color(col_tinte.r, col_tinte.g, col_tinte.b, alfa_base * 0.85))

	# Reflejo especular planar del cielo / farol nocturno a lo largo del canal
	for y_r in range(Grilla.ALTO):
		if y_r == PUENTE_CELDA.y:
			continue
		var pr: Vector2 = _cm(Vector2i(ACEQUIA_COLUMNA, y_r))
		var w_ond: float = sin(t_r * 3.6 + float(y_r) * 1.1) * 2.5
		if franja_horaria == "noche" or franja_horaria == "atardecer":
			var dist_p: int = abs(y_r - PUENTE_CELDA.y)
			if dist_p <= 2:
				var int_f: float = (0.42 if franja_horaria == "noche" else 0.24) * (1.0 - float(dist_p) * 0.28)
				draw_line(pr + Vector2(-9.0 + w_ond, 0.0), pr + Vector2(9.0 + w_ond, 0.0), Color(1.0, 0.86, 0.44, int_f), 2.4)
				draw_line(pr + Vector2(-5.0 - w_ond, 4.0), pr + Vector2(6.0 - w_ond, 4.0), Color(1.0, 0.92, 0.60, int_f * 0.72), 1.5)
		else:
			draw_line(pr + Vector2(-11.0 + w_ond, -2.0), pr + Vector2(10.0 + w_ond, 2.0), Color(0.74, 0.94, 1.0, 0.16), 3.0)


func dibujar_oclusion_frente_protagonista(canvas: CanvasItem) -> void:
	# Y-Sort 2.5D real: redibuja sobre z_index=6 cualquier estructura u objeto cuyo pie Y sea mayor que el protagonista
	if protagonista == null or canvas == null:
		return
	var py: float = protagonista.position.y
	var px: float = protagonista.position.x

	# 1. Edificios fijos (casa, galpon, molino, cisterna)
	for ed in EDIFICIOS:
		var ini: Vector2i = ed["inicio"]
		var tam: Vector2i = ed["tam"]
		var base: PackedVector2Array = _rr(ini, tam.x, tam.y)
		var centro: Vector2 = (base[0] + base[2]) * 0.5
		var pie_y: float = base[2].y - 6.0
		if py < pie_y and absf(px - centro.x) < 118.0:
			match str(ed["id"]):
				"casa":
					var tc := _spr_hd("house_hd")
					if tc:
						var alfa_c: float = 0.72 if techo_casa_atenuado() else 1.0
						canvas.draw_texture_rect(tc, Rect2(centro - Vector2(96.0, 114.0), Vector2(192.0, 160.0)), false, Color(1.0, 1.0, 1.0, alfa_c))
				"galpon":
					var tg := _spr_hd("shed_hd")
					if tg:
						canvas.draw_texture_rect(tg, Rect2(centro - Vector2(88.0, 102.0), Vector2(176.0, 161.0)), false)
				"molino":
					var tm := _spr_hd("windmill_hd")
					if tm:
						canvas.draw_texture_rect(tm, Rect2(centro - Vector2(34.0, 144.0), Vector2(68.0, 176.0)), false)
				"cisterna":
					var tci := _spr_hd("cistern_hd")
					if tci:
						canvas.draw_texture_rect(tci, Rect2(centro - Vector2(36.0, 106.0), Vector2(72.0, 138.0)), false)

	# 2. Edificios extra construibles (gallinero, horno, dulceria, bodega)
	for ext in estado_vista.get("edificios_extra", []):
		var id_ext: String = str(ext.get("id", ""))
		var ini_e := Vector2i(int(ext["x"]), int(ext["y"]))
		var w_e: int = int(ext["ancho"])
		var h_e: int = int(ext["alto"])
		var base_e: PackedVector2Array = _rr(ini_e, w_e, h_e)
		var centro_e: Vector2 = (base_e[0] + base_e[2]) * 0.5
		if py < base_e[2].y - 6.0 and absf(px - centro_e.x) < 92.0:
			var clave_e := ""
			var tam_e := Vector2(132.0, 128.0)
			match id_ext:
				"gallinero":
					clave_e = "coop_hd"
					tam_e = Vector2(132.0, 128.0)
				"horno":
					clave_e = "oven_lit_hd" if bool(estado_vista.get("horno_activo", false)) else "oven_hd"
					tam_e = Vector2(124.0, 135.0)
				"dulceria":
					clave_e = "jam_house_hd"
					tam_e = Vector2(134.0, 116.0)
				"bodega":
					clave_e = "winery_hd"
					tam_e = Vector2(138.0, 130.0)
			var tex_ex := _spr_hd(clave_e)
			if tex_ex:
				canvas.draw_texture_rect(tex_ex, Rect2(centro_e + Vector2(-tam_e.x * 0.5, 34.0 - tam_e.y), tam_e), false)

	# 3. Álamos interiores cercanos frente al protagonista
	var tex_al := _spr_hd("tree_" + estacion_actual + "_hd")
	if tex_al:
		var amp_v: float = 0.0 if movimiento_reducido else (2.4 if clima_actual == "brisa" else 0.75)
		for cel_a in ALAMOS_BORDE:
			if edificio_en_celda(cel_a) != "" or indice_parcela_en_celda(cel_a) >= 0:
				continue
			var ca: Vector2 = _cm(cel_a)
			if py < ca.y - 3.0 and absf(px - ca.x) < 42.0:
				var vaiv: float = sin(anim_tiempo * 2.1 + float(cel_a.x + cel_a.y)) * amp_v
				var sc_i: float = 0.92 + float(posmod(cel_a.x * 11 + cel_a.y * 5, 5)) * 0.05
				var tw2: float = 34.0 * sc_i
				var th2: float = 96.0 * sc_i
				canvas.draw_texture_rect(tex_al, Rect2(ca - Vector2(tw2 * 0.5 - vaiv, th2 - 6.0), Vector2(tw2, th2)), false)

	# 4. Cartel de entrada y decoraciones frente al protagonista
	var c_cart: Vector2 = _cm(CARTEL_CELDA)
	if py < c_cart.y - 2.0 and absf(px - c_cart.x) < 44.0:
		var t_sg := _spr_hd("sign_post_hd")
		if t_sg:
			canvas.draw_texture_rect(t_sg, Rect2(c_cart - Vector2(26.0, 48.0), Vector2(52.0, 56.0)), false)

	for item_d in estado_vista.get("decoraciones", []):
		var dec_d: Dictionary = item_d
		var cel_d := Vector2i(int(dec_d.get("x", 0)), int(dec_d.get("y", 0)))
		var cd: Vector2 = _cm(cel_d)
		if py < cd.y - 2.0 and absf(px - cd.x) < 48.0:
			var did: String = str(dec_d.get("id", ""))
			var def_d: Dictionary = SistemaRelatos.catalogo_decoraciones().get(did, {})
			var clv_d: String = str(def_d.get("sprite", did))
			var tex_d_hd := _spr_hd(clv_d + "_hd")
			var tex_d := tex_d_hd if tex_d_hd else _spr(clv_d)
			if tex_d:
				var fac_d: float = 0.5 if tex_d_hd else 1.0
				var sz_d := tex_d.get_size() * fac_d
				var off_yd: float = 14.0 if did == "decor_willow" else (12.0 if did == "decor_fountain" else (10.0 if did == "decor_pergola" else 8.0))
				canvas.draw_texture_rect(tex_d, Rect2(cd + Vector2(-sz_d.x * 0.5, off_yd - sz_d.y), sz_d), false)
