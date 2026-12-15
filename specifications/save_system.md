# Guardado

GDD · 10. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Estado de semilla y nueva versión.

## Transición y resultado

Conservar semilla_v1.dat y cargar en copia. Para cambios de estructura validar claves, tipos y límites, migrar y guardar temporal antes de reemplazar.

## Límites

No reemplazar el original si no se puede leer o validar. No cargar objetos ejecutables.

## Prueba de aceptación

Dos reaperturas de cosecha vencida mantienen cuatro trigos. Probar además archivo truncado al implementar migración.
