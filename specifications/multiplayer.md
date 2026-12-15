# Servicio compartido

GDD · 10, 30. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Cuenta, finca, revisión y solicitud única.

## Transición y resultado

Servidor valida identidad, propiedad, cantidades y hora. Actualizar saldos y reservas en transacción. Persistir comprobante incluso si la respuesta se pierde.

## Límites

Reintento devuelve recibo existente. Revisión antigua pide nueva previsión. Separar partidas locales.

## Prueba de aceptación

Dos compradores simultáneos de la última unidad producen un ganador y un solo cobro.
