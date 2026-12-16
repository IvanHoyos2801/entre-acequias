class_name Grilla
extends RefCounted

## Sistema de coordenadas isométricas 2:1 para la chacra de 12 x 12 casillas.
## Contrato: specifications/world.md

const ANCHO: int = 12
const ALTO: int = 12
const ANCHO_BALDOSA: float = 64.0
const ALTO_BALDOSA: float = 32.0
const MEDIA_ANCHO: float = 32.0
const MEDIA_ALTO: float = 16.0
const CELDA_INVALIDA: Vector2i = Vector2i(-1, -1)


static func en_limites(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.x < ANCHO and celda.y >= 0 and celda.y < ALTO


static func celda_a_mundo(celda: Vector2i, origen: Vector2 = Vector2.ZERO) -> Vector2:
	return Vector2(
		origen.x + MEDIA_ANCHO * float(celda.x - celda.y),
		origen.y + MEDIA_ALTO * float(celda.x + celda.y)
	)


static func mundo_a_celda_cruda(punto: Vector2, origen: Vector2 = Vector2.ZERO) -> Vector2i:
	var dx: float = punto.x - origen.x
	var dy: float = punto.y - origen.y
	var fx: float = dx / ANCHO_BALDOSA + dy / ALTO_BALDOSA
	var fy: float = dy / ALTO_BALDOSA - dx / ANCHO_BALDOSA
	return Vector2i(int(floor(fx + 0.5)), int(floor(fy + 0.5)))


static func mundo_a_celda(punto: Vector2, origen: Vector2 = Vector2.ZERO) -> Vector2i:
	var celda: Vector2i = mundo_a_celda_cruda(punto, origen)
	return celda if en_limites(celda) else CELDA_INVALIDA


static func pantalla_a_celda(
	punto_pantalla: Vector2,
	transform_inversa_canvas: Transform2D,
	origen: Vector2 = Vector2.ZERO
) -> Vector2i:
	var punto_mundo: Vector2 = transform_inversa_canvas * punto_pantalla
	return mundo_a_celda(punto_mundo, origen)


static func rombo_celda(celda: Vector2i, origen: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var c: Vector2 = celda_a_mundo(celda, origen)
	return PackedVector2Array([
		c + Vector2(0.0, -MEDIA_ALTO),
		c + Vector2(MEDIA_ANCHO, 0.0),
		c + Vector2(0.0, MEDIA_ALTO),
		c + Vector2(-MEDIA_ANCHO, 0.0),
	])


static func rombo_rectangulo(
	celda_inicio: Vector2i,
	ancho_celdas: int,
	alto_celdas: int,
	origen: Vector2 = Vector2.ZERO
) -> PackedVector2Array:
	var sup: Vector2 = celda_a_mundo(celda_inicio, origen) + Vector2(0.0, -MEDIA_ALTO)
	var der: Vector2 = celda_a_mundo(celda_inicio + Vector2i(ancho_celdas - 1, 0), origen) + Vector2(MEDIA_ANCHO, 0.0)
	var inf: Vector2 = celda_a_mundo(celda_inicio + Vector2i(ancho_celdas - 1, alto_celdas - 1), origen) + Vector2(0.0, MEDIA_ALTO)
	var izq: Vector2 = celda_a_mundo(celda_inicio + Vector2i(0, alto_celdas - 1), origen) + Vector2(-MEDIA_ANCHO, 0.0)
	return PackedVector2Array([sup, der, inf, izq])


static func rotar_celda_vista(celda: Vector2i, orientacion: int) -> Vector2i:
	match posmod(orientacion, 4):
		1:
			return Vector2i(ALTO - 1 - celda.y, celda.x)
		2:
			return Vector2i(ANCHO - 1 - celda.x, ALTO - 1 - celda.y)
		3:
			return Vector2i(celda.y, ANCHO - 1 - celda.x)
		_:
			return celda


static func desrotar_celda_vista(celda_v: Vector2i, orientacion: int) -> Vector2i:
	var ori: int = posmod(orientacion, 4)
	if ori == 0:
		return celda_v
	return rotar_celda_vista(celda_v, 4 - ori)


static func celda_a_mundo_orientada(celda: Vector2i, origen: Vector2 = Vector2.ZERO, orientacion: int = 0) -> Vector2:
	return celda_a_mundo(rotar_celda_vista(celda, orientacion), origen)


static func mundo_a_celda_orientada(punto: Vector2, origen: Vector2 = Vector2.ZERO, orientacion: int = 0) -> Vector2i:
	var cv: Vector2i = mundo_a_celda(punto, origen)
	if cv == CELDA_INVALIDA:
		return CELDA_INVALIDA
	return desrotar_celda_vista(cv, orientacion)


static func rombo_celda_orientada(celda: Vector2i, origen: Vector2 = Vector2.ZERO, orientacion: int = 0) -> PackedVector2Array:
	return rombo_celda(rotar_celda_vista(celda, orientacion), origen)


static func rombo_rectangulo_orientado(
	celda_inicio: Vector2i,
	ancho_celdas: int,
	alto_celdas: int,
	origen: Vector2 = Vector2.ZERO,
	orientacion: int = 0
) -> PackedVector2Array:
	var min_x: int = 999
	var max_x: int = -999
	var min_y: int = 999
	var max_y: int = -999
	for dy in range(alto_celdas):
		for dx in range(ancho_celdas):
			var r: Vector2i = rotar_celda_vista(celda_inicio + Vector2i(dx, dy), orientacion)
			min_x = mini(min_x, r.x)
			max_x = maxi(max_x, r.x)
			min_y = mini(min_y, r.y)
			max_y = maxi(max_y, r.y)
	return rombo_rectangulo(Vector2i(min_x, min_y), max_x - min_x + 1, max_y - min_y + 1, origen)
