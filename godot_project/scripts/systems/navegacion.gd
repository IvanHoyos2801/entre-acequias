class_name Navegacion
extends RefCounted

## Búsqueda de ruta ortogonal (BFS) sobre la grilla 12 x 12.
## Garantiza recorridos sin atravesar edificios ni cruzar la acequia fuera del puente.

const DIRECCIONES: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]


static func calcular_ruta(origen: Vector2i, destino: Vector2i, es_transitable: Callable) -> Array[Vector2i]:
	var resultado: Array[Vector2i] = []
	if not Grilla.en_limites(origen) or not Grilla.en_limites(destino):
		return resultado
	if not bool(es_transitable.call(destino)):
		return resultado
	if origen == destino:
		return resultado

	var cola: Array[Vector2i] = [origen]
	var padre: Dictionary = {origen: origen}
	var indice: int = 0
	var encontrado: bool = false

	while indice < cola.size():
		var actual: Vector2i = cola[indice]
		indice += 1
		if actual == destino:
			encontrado = true
			break
		for dir in DIRECCIONES:
			var vecino: Vector2i = actual + dir
			if padre.has(vecino):
				continue
			if not Grilla.en_limites(vecino):
				continue
			if not bool(es_transitable.call(vecino)):
				continue
			padre[vecino] = actual
			cola.append(vecino)

	if not encontrado:
		return resultado

	var paso: Vector2i = destino
	while paso != origen:
		resultado.append(paso)
		paso = padre[paso]
	resultado.reverse()
	return resultado
