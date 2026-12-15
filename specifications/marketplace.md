# Bolsa

GDD · 26, 27. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Plaza, calidad, cantidad, precio límite y vendedor.

## Transición y resultado

Mejor precio, antigüedad e ID. Precio de la orden previa. Comisión y resto por vendedor mediante divmod(bruto+resto,20).

## Límites

Cancelar solo saldo pendiente. Bloquear compra propia. Caducar en 48 h.

## Prueba de aceptación

Dos ventas de 12 generan comisión total 1 y resto 4 desde cero.
