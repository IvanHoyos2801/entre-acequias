# Entre Acequias · Diseño técnico

PC · Edición 1.0 · Diciembre de 2026

## Frontera del prototipo

Godot 4.7.2 y GDScript en PC. En el directorio Godot, Inicio.tscn carga inicio.gd. La vista muestra saldos y tiempos y comprueba la disponibilidad de cada acción sobre una copia. chacra.gd mantiene el estado y recibe la hora como argumento. No depende de los fotogramas ni de la existencia de una ventana. La portada es una ilustración estática.

## Estado y reglas de actualización

| Campos de la prueba | Regla |
|---|---|
| ultimo, recarga | Segundos Unix enteros. Un reloj atrasado nunca deshace eventos. Al llegar al máximo se elimina la recarga pendiente. |
| pesos, luz | Disponible = saldo menos tres si hay encargo. Cancelar antes de cosechar libera los tres. |
| semillas, trigo, harina | El depósito reserva además cuatro lugares por cosecha y dos por molienda. |
| cosecha, molino | Cero significa libre. Un valor positivo señala el final absoluto. |
| tutorial, pedido | Dos marcas independientes. Una protege el tiempo reducido y otra el pago único. |

Al actuar, actualizar hasta la hora actual, comprobar las precondiciones y modificar el estado. Si Luz inicia la molienda mientras la aplicación está cerrada, su hora de inicio es la de cosecha. Confrontar luego el final del molino con la hora de regreso. Para dos parcelas y colas, sustituir esta secuencia acotada por una lista ordenada de eventos con hora, prioridad e identificador. En coincidencias resolver recargas, finalizaciones e inicios en ese orden. Conservar una sola simulación para ambas ventanas.

## Persistencia y recuperación

La prueba usa user://semilla_v1.dat, serialización de variantes sin objetos y reemplazo desde un temporal en el mismo directorio. Guarda tras las acciones y los cambios de inventario o agua. Un archivo ilegible o con claves ausentes bloquea las acciones y conserva el original. Falta validar tipos y rangos, implementar migraciones y recuperar una copia anterior. No adelantar el reloj de sistema en pruebas. Usar el valor de tiempo inyectado.

## Del juego local al servicio compartido

Introducir una interfaz de comandos con id de solicitud, finca, revisión esperada, acción y argumentos. En local la procesa el modelo. En línea, el servidor autentica al dueño, usa hora propia, bloquea inventario y saldo dentro de la misma transacción, registra movimientos y devuelve revisión y comprobante. Una solicitud repetida devuelve el recibo previo. Ante una revisión obsoleta, refrescar la previsión antes de volver a confirmar. La partida local queda separada de la economía compartida.

| Entidad futura | Identidad y controles |
|---|---|
| Finca y estación | dueño, revisión, nivel y posición única por casilla ocupada |
| Orden y reserva | receta versionada, inicio, fin, estado y recursos apartados |
| Movimiento | solicitud, motivo, cantidad, origen y destino. Impedir doble acreditación |
| Publicación y viaje | plaza, capacidad, cantidad pendiente e identificador de remito |

## Verificación reproducible

Desde godot_project/ ejecutar godot --headless --import y luego godot --headless -s prueba.gd en compilación de depuración. La marca PRUEBA OK comprueba transiciones, cancelación, pago y equivalencia temporal. Para prueba_disco.gd usar un directorio de usuario temporal vacío y EA_PRUEBA=1. DISCO OK comprueba el guardado y dos recargas con cosecha vencida. El ensayo de disco modifica el plazo solo dentro de la partida de prueba.

Próximas pruebas de integración

## 13. Pruebas de aceptación de la primera versión

| Prueba | Resultado verificable |
|---|---|
| Cerrar a mitad del tutorial y abrir al minuto 1 | Hay cuatro trigos por la primera parcela y la excepción de 30 segundos queda consumida. |
| Alternar trigo, arveja y trigo en la misma parcela | Se reciben 4, 4 y 5 unidades respectivamente. |
| Encadenar dos calabazas normales en cada parcela con 40 lugares disponibles | A las 16 horas hay 40 calabazas, cero espacios libres y cuatro lotes completados. |
| Volver a las 23 h 59 min de dos ciclos extendidos | Ambas parcelas muestran un minuto restante. Al cumplirse las 24 horas se acreditan 32 unidades en total. |
| Abrir dos veces ese mismo guardado ya actualizado | Se mantienen las 32 unidades. |
| Comparar 60 actualizaciones de un minuto con una de una hora | Coinciden agua, lotes, inventario, saldo y tiempos restantes. |
| Cancelar una segunda siembra antes del inicio | Se libera su semilla y el espacio reservado. El agua permanece igual. |

**Prueba con jugadores.** Dar una consigna sin explicar los botones. «Vas a salir de casa y volvés en ocho horas. Dejá la granja preparada y contame qué esperás encontrar». Registrar la elección, el tiempo hasta confirmar, los recursos que anticipa y lo que le sorprende al volver. Si menos de cuatro de cinco entienden el resultado, revisar la tarjeta de previsión antes de cambiar los precios.

### Casos adicionales de la segunda prueba

- Sembrá trigo normal y delegá con 20 monedas iniciales y compra inmediata de semilla. Quedan 15 disponibles y 3 reservadas. Al minuto 15, con molino libre desde el inicio, hay dos harinas y 15 monedas. La venta deja 35.
- Cancelá la delegación al minuto cuatro. Deben quedar 18 monedas y la cosecha sigue activa.
- Alterná ambas vistas diez veces y cerrá durante la molienda. Volvé al minuto 16. Debe haber un solo pago y un único lote de harina.
- Intentá mover la parcela comprometida o construir sobre el canal. La posición y el saldo deben permanecer intactos.
- En D2, dos granjeros intentan comprar el último lote. Solo uno recibe la mercadería y el otro conserva el saldo íntegro.

