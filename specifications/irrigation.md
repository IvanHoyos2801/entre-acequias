# Riego

GDD · 3, 6. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Agua, capacidad, recarga, hora de inicio.

## Transición y resultado

Sumar una unidad cada 300 s hasta 12. Conservar fracción parcial mientras no se alcance el máximo. Al llenarse descartar sobrante.

## Límites

Si falta agua, mostrar próxima hora. En colas, prioridad a la orden elegible más antigua.

## Prueba de aceptación

Desde 12, sembrar dos trigos simultáneos deja 8. A los 600 s quedan 10.
