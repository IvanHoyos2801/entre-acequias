# Caja y pedidos

GDD · 25. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Saldos, orden, existencias y comprobante.

## Transición y resultado

Saldo disponible equivale a total menos fondos reservados. Entregar consume insumos y paga en una sola operación.

## Límites

Un pedido cobrado rechaza nuevos cobros. Nunca cobrar dos veces un jornal.

## Prueba de aceptación

Pedido inicial consume dos harinas y acredita 24 una vez.
