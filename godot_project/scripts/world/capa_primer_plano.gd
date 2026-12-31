class_name CapaPrimerPlano
extends Node2D

## Capa frontal Y-Sort (v5.0.0 · VIS-01):
## Dibuja encima del Protagonista (z_index = 6 > 5) las estructuras, árboles y personajes
## cuyo anclaje en Y se encuentra más al sur que el protagonista, logrando oclusión 2.5D real.

var terreno: Node2D = null


func _ready() -> void:
	name = "CapaPrimerPlano"
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	if terreno != null and terreno.has_method("dibujar_oclusion_frente_protagonista"):
		terreno.call("dibujar_oclusion_frente_protagonista", self)
