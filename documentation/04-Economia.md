# Entre Acequias · Economía y balance

PC · Edición 1.0 · Diciembre de 2026

## Cómo leer los resultados

Todas las cifras son Pesos Rurales. Diferenciar caja realizada, valor si se vendiera ahora y margen después de costos. Una semilla inicial no reduce la caja. Para comparar planes repetibles imputar el costo de reponerla.

| Control | Resultado de referencia |
|---|---|
| Una parcela y pedido inicial | 20 iniciales + 24 del pedido = 44 en caja si no se compra otra semilla |
| Segunda cosecha delegada desde las semillas iniciales | 44 − 3 = 41 en caja y dos harinas. Si se venden, 61 |
| Recorrido guiado con dos parcelas | 20 − 3 de semilla de arveja + 24 = 41. Es un escenario distinto |
| Gallinero | Seis huevos valen 18 o 23 en el primer pedido. Harina con igual trigo vale 20 |
| Puerto con ocho bolsas | 96 − 4 de comisión − 4 de flete = 88 con resto inicial cero |

## Reproducción

Ejecutar desde simulations los cuatro archivos con Python 3. simular.py calcula siete días, ganaderia.py compara estaciones, mercado.py varía cantidad y precio, y cooperativa.py importa el reparto de mercado.py. Cada ejecución regenera el CSV del mismo tema. La oferta y la demanda de jugadores reales siguen sin medirse.

## 5. Datos iniciales para balance

| Orden | Estación | Insumos | Duración | Salida base | Venta por unidad |
|---|---|---|---|---|---|
| Trigo | Parcela | Semilla de 2 monedas y 2 agua | 5 min | 4 trigos | 2 |
| Arveja | Parcela | Semilla de 3 monedas y 3 agua | 15 min | 3 arvejas | 6 |
| Girasol | Parcela | Semilla de 6 monedas y 5 agua | 2 h | 8 girasoles | 8 |
| Zapallo anco | Parcela | Semilla de 10 monedas y 6 agua | 8 h | 10 calabazas | 14 |
| Zapallo anco de ciclo extendido | Parcela | 2 semillas de 10 monedas y 6 agua | 24 h | 16 calabazas | 14 |
| Harina | Molino | 4 trigos | 10 min | 2 harinas | 10 |
| Aceite | Molino | 4 girasoles | 20 min | 1 aceite | 38 |
| Pan | Horno | 2 harinas y 1 agua | 15 min | 3 panes | 9 |

Precios de venta al pueblo para el prototipo. Familias distintas para girasol y calabaza, ambas fuera del bono inicial. Una semilla por lote salvo la modalidad extendida, que usa dos en una sola parcela. Es una variante de la misma receta y produce el mismo artículo. Tres tandas normales dan 390 de margen frente a 204 por un ciclo extendido. La diferencia remunera dos visitas adicionales. El horno cuesta 90 monedas. Todas las semillas están disponibles desde el inicio. Si faltan fondos y semillas, ofrecer un único lote de recuperación de trigo gratis en una parcela libre, con duración normal y costo normal de agua, sin producir una semilla revendible.

**Cómo comparar opciones.** Cuatro trigos vendidos dejan 6 monedas después de la semilla. Convertidos en harina dejan 18. El molino agrega 12 monedas en 10 minutos. Hacer pan agrega otras 7 en 15 minutos y consume agua. Ante el pedido tutorial, entregar harina por 24 deja 22 netas. Hornear para vender por 27 agrega apenas 3 frente al pedido. Estos cálculos excluyen el costo de oportunidad del agua y la inversión fija.

**Límite real.** Dos parcelas sembradas continuamente con trigo demandan 48 unidades de agua por hora frente a 12 regeneradas. Desde una cisterna llena se pueden iniciar tres tandas dobles a los minutos 0, 5 y 10. Al minuto 15 quedan 3 unidades, suficientes para una sola parcela. Evaluar si esa pausa genera una decisión útil o frustración. Dos calabazas usan toda la reserva a cambio de ocho horas de autonomía.


## 12. Simulación de siete días

**Pregunta.** ¿Cuánto resigna quien abre el juego una vez por día? Se compararon planes fijos de venta directa en dos parcelas, con 100 monedas iniciales, cisterna llena, 40 lugares vacíos y sin tutorial, colas, procesamiento, bonos, contratos ni mejoras. Cada visita vende todo antes de sembrar. Se incluye la liquidación final a las 168 horas, sin contarla como nueva sesión de producción.

| Plan diario | Lotes semanales | Agua usada | Horas libres sumadas de ambas parcelas | Margen semanal |
|---|---:|---:|---:|---:|
| Una visita, calabaza normal | 14 | 84 | 224 | 1.820 |
| Una visita, ciclo extendido | 14 | 84 | 0 | 2.856 |
| Tres visitas, calabaza cada 8 h | 42 | 252 | 0 | 5.460 |
| Nueve visitas, ocho girasoles por parcela cada 2 h y calabaza nocturna | 126 | 644 | 0 | 8.316 |

El ciclo extendido aumenta el margen diario de 260 a 408 monedas, un 57 %. El plan de tres visitas rinde 1,91 veces el extendido. Como objetivo inicial, probar si una ventaja de hasta el doble a cambio de tres visitas se percibe justa. El plan de nueve visitas exige puntualidad durante 16 horas y sirve para explorar un extremo.

**Riesgo económico.** Con dos calabazas normales se ganan 260 monedas en una sola tanda. Alcanza para comprar horno, dos colas, goteo en una parcela y conservar 30 monedas. Si las mejoras se agotan demasiado pronto, probar una segunda versión donde el horno requiera además completar dos pedidos distintos. Medir si la condición enseña nuevas cadenas o solo demora al jugador.

**Riesgo de diseño.** En los cuatro planes la cisterna se llena entre visitas. El goteo importa especialmente en sesiones de cultivos cortos. Para evaluar si la ampliación vale su precio, observar cuántas veces un jugador usa más de 12 de agua en una sesión y qué actividad permitió ese excedente.

**Límite del ensayo.** Los planes parten de una granja con capital para dos ciclos extendidos. En una cuenta nueva solo se puede pagar uno. La prueba mide márgenes bajo horarios exactos. Falta medir la experiencia real, incluyendo horarios irregulares, procesamiento y el efecto de las colas. El cálculo se reproduce ejecutando `python3 simular.py`, que escribe `balance.csv`.


## 24. Economía animal y regreso a la chacra

### Qué hacer con cuatro trigos

Ensayo con trigo ya cosechado, agua disponible, estaciones construidas y sin jornales. Cada valor es el ingreso posible al vender al final. El valor agregado descuenta las ocho monedas que se obtendrían por vender directamente el trigo. El pedido reemplaza la venta de huevos.

| Plan | Tiempo de trabajo | Agua adicional | Ingreso potencial | Valor agregado |
|---|---:|---:|---:|---:|
| Vender trigo | Inmediato | 0 | 8 | 0 |
| Hacer dos harinas | 10 min | 0 | 20 | 12 |
| Vender seis huevos | 60 min | 2 | 18 | 10 |
| Entregar seis huevos al club | 60 min | 2 | 23 | 15 |

Con molino libre, la venta común de huevos queda dos monedas por debajo de la harina. Con el pedido, supera la harina por tres. Si el molino está ocupado y la alternativa es vender trigo, el gallinero recupera sus 70 monedas en siete medias docenas a precio común, sin valorar agua ni cola. Frente a moler siempre, esa recuperación no existe con los precios base.

**Hipótesis de prueba.** Si después del primer pedido todos abandonan el gallinero, comparar dos cambios por separado. En una partida ofrecer pedidos recurrentes de la panadería. En otra incorporar una receta de pastafrola que combine huevos, harina y membrillo. Medir el porcentaje de trigo que va al gallinero y cuántas veces el molino queda libre.

### Qué aparece al volver después de 48 horas

Partida de prueba con 12 trigos, depósito de 40, cisterna llena y colas compradas en molino y gallinero. Ambas estaciones reciben una orden activa y una en espera. Los cuatro trigos de las aves se apartan antes de asignar ocho al molino.

| Minuto | Evento | Acumulado |
|---|---|---|
| 10 | Termina la primera molienda | 2 harinas |
| 20 | Termina la segunda molienda | 4 harinas |
| 30 | Termina la primera tanda de postura | 4 harinas y 3 huevos |
| 60 | Termina la segunda tanda de postura | 4 harinas y 6 huevos |
| 2.880 | El jugador vuelve | Mismos productos, 0 trigos y 12 de agua |

La tarjeta de regreso dice «Se completaron cuatro tandas. El gallinero terminó hace 47 h. Tenés 6 huevos y 4 harinas. ¿Querés preparar otra tanda?». El valor de venta al pueblo es 58 monedas, o 63 si el pedido del club sigue abierto y se entrega. El saldo no cambia hasta confirmar la venta.

**Autonomía avanzada.** Tras investigar automatización, permitir repetir la postura hasta seis veces en total por plan. Con los mismos 12 trigos, sin moliendas y espacio suficiente, son 18 huevos en tres horas. La interfaz muestra las horas cubiertas antes de cerrar. Para una ausencia larga, se pueden mantener cultivos de 24 horas en paralelo. Medir si vale la pena ampliar la autonomía antes de agregar otra mejora.

### Cómo reproducir y verificar el ensayo

Ejecutar `python3 ganaderia.py` para generar `balance-ganaderia.csv`. El cálculo compara siete planes con reservas suficientes y duraciones fijas. Los planes de seis tandas y tres moliendas suponen automatización desbloqueada. No modela la recarga de agua, otras demandas simultáneas, la cría ni la persistencia del juego. El agua final indicada arriba se deduce de la regla de recarga de la sección 3.

### Pruebas pendientes en el juego

1. Con 40 lugares ocupados, iniciar una tanda avícola debe exigir liberar uno. Dos trigos se sustituyen por tres huevos. No se gasta agua al rechazarla.
2. Con la última plaza reservada, intentar comprar otra ponedora. La compra no debe descontar monedas ni desplazar la futura cría.
3. Cerrar durante la incubación y volver 48 horas después. Debe haber una sola ponedora nueva y una única deducción de insumos.
4. Enviar al molino el mismo trigo ya reservado para el gallinero. Ofrecer solo el excedente y señalar la reserva que impide la operación.
5. Entregar seis huevos al club y reabrir el guardado. Debe quedar un solo pago de 23 monedas y una foto en el tablón.
6. Comparar la tarjeta de regreso de las dos vistas. Ambas deben mostrar cuatro harinas y seis huevos, sin ingresos automáticos.


## 25. El Peso Rural y la primera venta

El Peso Rural ($R) es la moneda ficticia común a todas las regiones. Cada moneda mencionada en las secciones anteriores equivale a $R 1. No cambia el poder de compra inicial. La chacra empieza con $R 20. No hay conversión a dinero real ni ajuste ligado al peso argentino. Los jugadores acuerdan los precios. La estabilidad es un objetivo que habrá que medir.

**Primera experiencia.** Tras completar dos pedidos distintos, Mora te alcanza un remito. «En el puerto pagan doce por bolsa. Antes de cargar la chata, fijate cuánto te queda después del viaje». La pantalla permite comparar la oferta del pueblo con un pedido firme del puerto. Podés cerrar sin gastar. El ejercicio se repite con dos y con ocho bolsas para que descubras por qué conviene juntar carga.

### La libreta de la chacra

Separar el saldo disponible del reservado para compras, remates, fletes y jornales. El saldo total es la suma de ambos. Mostrar aparte el valor estimado de las existencias. Una reserva mueve dinero entre columnas. El gasto se registra cuando se ejecuta la operación.

Ejemplo con $R 100 disponibles. Encargás seis bolsas con un límite de $R 12 cada una. Quedan $R 28 libres y $R 72 reservados. Conseguís cuatro a $R 11. Se pagan $R 44, se liberan $R 4 por mejora de precio y quedan $R 24 reservados para dos bolsas. Si cancelás el resto, recuperás la disponibilidad de $R 56 en total.

El cierre diario muestra cobros, pagos y variación de caja. Para estimar el margen de un producto, descontar de su venta los insumos consumidos, jornales, energía, comisiones y transporte atribuibles. Al comparar destinos para la misma mercadería, alcanza con comparar lo que queda después de comisión y flete.


## 26. Bolsa Nacional de Productos Agropecuarios

### Qué ve el jugador

En el mapa se consulta todo el país. Cada operación se concreta en una plaza determinada. La ficha de cada producto muestra región, unidad, mejor oferta de compra, menor precio de venta, cantidad disponible a ese precio, última operación y antigüedad. El gráfico permite elegir 24 horas, siete días o 28 días. Mostrar mediana de precios y volumen vendido por intervalo. Si falta actividad, dejar el tramo vacío. Se pueden guardar favoritos y recibir un aviso al cruzar un precio elegido.

### Cómo se concreta una venta

1. **Publicar.** Elegir plaza, producto, cantidad entera y precio límite por unidad. La venta inmoviliza existencias ya depositadas en esa plaza. La compra reserva el importe máximo. Si el producto está en otra región, ofrecer cotizar el traslado antes de publicar.
2. **Encontrar contraparte.** Agrupar por plaza, producto y calidad. Una compra toma primero la venta más barata dentro del límite. Una venta toma la oferta de compra más alta. A igual precio gana la orden más antigua y luego el identificador menor. Se usa el precio de la orden que esperaba. Omitir las órdenes propias.
3. **Liquidar.** Permitir entregas parciales. En una única operación actualizar saldos, cantidades, comisión y comprobante. El comprador recibe la mercadería en el depósito de retiro de esa plaza. Trasladarla a su chacra es una decisión aparte.
4. **Cerrar.** La parte pendiente puede cancelarse o vencer a las 48 horas reales. Liberar el dinero o devolver el producto al buzón de retiro local. El buzón solo permite retirar con espacio libre y conserva la ubicación de la carga. Cambiar de precio equivale a cancelar y publicar de nuevo.

### Comisión sin ventaja por fraccionar

Probar un 5 % sobre el bruto del vendedor. Por cada $R 20 vendidos en operaciones alcanzadas se cobra $R 1. Guardar el resto de 0 a 19 por vendedor, entre plazas y sesiones. Con $R 12 de venta inicial no se descuenta nada. Con otros $R 12 se cobra $R 1 y quedan $R 4 de base para el cálculo siguiente. El comprobante incluye la comisión efectiva. Para una publicación futura, mostrar un rango si hay otras ventas abiertas.

Se aplica a Bolsa, remates y pedidos portuarios con comisión. Venta directa al pueblo, contratos locales y aportes cooperativos no pagan esta comisión. Cada contrato de exportación cotiza su tarifa completa por separado. Los ejemplos de las secciones 8 y 16 comienzan con resto cero.


## 29. Transporte y exportación

### ¿Vale la pena ir al puerto?

El viaje de Paso del Molino a Puerto Sauzal admite ocho bolsas de harina y tarda 30 minutos. Para un pedido firme a $R 12, el flete completo cuesta $R 4. El pueblo paga $R 10 sin gastos. Cada fila es independiente y comienza sin resto de comisión.

| Bolsas | Ingreso local | Bruto puerto | Comisión | Neto puerto con flete | Diferencia |
|---|---:|---:|---:|---:|---:|
| 2 | 20 | 24 | 1 | 19 | −1 |
| 3 | 30 | 36 | 1 | 31 | +1 |
| 4 | 40 | 48 | 2 | 42 | +2 |
| 8 | 80 | 96 | 4 | 88 | +8 |

Con un resto previo alto, tres bolsas pueden empatar. A partir de cuatro hay ventaja aun pagando un peso adicional. Para una publicación abierta, mostrar «Precio observado, venta sin confirmar». El jugador puede enviar al depósito del puerto, vender a una orden disponible al llegar o esperar. Si el mercado bajó, la carga sigue siendo suya.

### El primer embarque de peras

Tras dos entregas regionales completas y la apertura del empaque, probar una oferta internacional de 16 cajones de pera Williams a $R 18 por cajón. El exportador exige calibre uniforme. La tarifa de embarque de $R 16 incluye el servicio comercial. Usar dos viajes de ocho cajones a $R 4 cada uno. Todo se liquida en Pesos Rurales.

- Comparar el ingreso de $R 288 menos $R 16 de embarque y $R 8 de flete con la alternativa local de $R 15 por cajón. Quedan $R 264 frente a $R 240, antes del costo de producción. Si el empaque adicional cuesta más de $R 24 en total, conviene la venta local.
- Confirmar solo con mercadería y fondos suficientes. Reservar un turno de embarque por 24 horas. Los cajones permanecen en el puerto hasta reunir la carga. Al zarpar se cobra la tarifa y se fija la llegada para seis horas después.
- Si se pierde el turno, liberar la tarifa y devolver los cajones al depósito portuario. Mantener los fletes ya realizados. Si el barco zarpó, acreditar el pago al llegar aunque el jugador esté desconectado. No simular pérdida aleatoria de carga en esta etapa.


## 30. simulations y puesta en marcha

**Ensayo reproducible.** Ejecutar `python3 mercado.py`. Genera `balance-mercado.csv` con 48 combinaciones de cantidad y precio. Comprueba 2.000 casos de ventas fraccionadas a $R 12 con distintos restos y dos repartos cooperativos. No simula demanda, competencia, viajes en tiempo real ni operaciones simultáneas.

**Orden de prueba.** Empezar con la comparación de destinos y pedidos simulados. Habilitar después órdenes de compra y venta en una plaza conectada. Añadir cooperativas, remates y exportación cuando los comprobantes y las devoluciones sean confiables.

**Casos de aceptación pendientes**

- Dos compras simultáneas de la última bolsa producen un solo cobro. Repetir el mensaje de confirmación devuelve el comprobante original.
- Cancelar una orden parcial libera únicamente la parte pendiente. Si el cierre coincide con una compra, respetar el orden registrado por el servidor.
- Tras 48 horas de ausencia, distinguir ventas cobradas, productos sin vender, pagos pendientes y envíos en tránsito en las dos vistas.
- Cerrar un remate durante el viaje y reconectar conserva una sola ficha animal. Una plaza reservada para cría nunca puede ofrecerse para remate.
- Comprobar que el total repartido entre cooperativistas coincide con el contrato y que un pedido vencido devuelve los bienes a sus dueños.
- Si vence el turno del puerto antes de llegar el segundo carro, el envío tardío se descarga en el depósito y no se cobra el embarque.

**Seguimiento semanal.** Medir moneda creada por pedidos y ventas al pueblo, moneda retirada por gastos, proporción de publicaciones vendidas en 48 horas, tiempo hasta la primera venta y precios de una canasta de trigo, harina, huevos y leche. Separar falta de oferta de falta de compradores antes de modificar precios. Revisar si una región concentra todas las operaciones o si las comisiones desalientan al pequeño productor.


## 36. Prueba económica y criterios de aceptación

### El pedido y el flete se liquidan por separado

El comprador deposita $R 101 por diez cajones. La cooperativa tiene $R 30 y reserva $R 12 para el flete. El precio del contrato es neto. La tarifa se paga desde la caja común sin descontarla otra vez a los socios. En todos los casos se pueden rastrear los $R 131 iniciales antes de los gastos internos del transportista.

| Cierre | Ana, Beto y Clara | Reintegro comprador | Fletero | Caja final | Cajones devueltos |
|---|---|---:|---:|---:|---:|
| Diez cajones, viaje cumplido | 51 / 30 / 20 | 0 | 12 | 18 | 0 |
| Llegan ocho y vence el plazo | 0 / 0 / 0 | 101 | 12 | 18 | 8 |
| Sin entregas, flete cancelado antes de salir | 0 / 0 / 0 | 101 | 0 | 30 | 0 |
| Diez cajones por medios propios | 51 / 30 / 20 | 0 | 0 | 30 | 0 |

Reproducir con `python3 cooperativa.py` junto a `mercado.py`. Se genera `balance-cooperativa.csv`. Se verifican los repartos de diez cajones entre tres aportantes con cantidades positivas para 101 precios enteros, 3.636 casos. El ensayo cubre aritmética de cierre. No ejecuta viajes, autenticación, permisos, concurrencia ni desconexiones reales.

### Qué implementar primero

1. Probar la sede con tres cuentas, un pedido, una ruta, una caja y un remito. Alguien abandona el grupo después de entregar. Verificar que reciba su parte y pierda acceso al canal privado.
2. Intentar que dos clientes reserven la misma chata en el mismo horario. Solo un contrato se confirma. Reiniciar durante el viaje y comprobar una sola entrega y un solo pago.
3. Retirar a la presidencia y verificar que los contratos sobrevivan y se abra la elección. Denegar transferencias al propio perfil y gastos sin segunda aprobación.
4. Probar un préstamo que se superponga con mantenimiento y una visita sin permiso. Verificar que recursos y posiciones queden intactos.
5. Incorporar el evento y la copa después de validar los cuatro pasos anteriores. Medir tiempo hasta el primer aporte, trabajos sin proveedor, concentración de pagos, abandonos y uso de las herramientas de convivencia.

**Puente hacia la interfaz.** En la siguiente prueba visual, priorizar la pantalla de la sede. Arriba se ve el pedido con cantidad faltante y hora de cierre. En el centro, la carga por origen y la próxima salida. Abajo, tres acciones separadas para aportar, contratar y revisar el reparto. La prueba termina cuando la persona puede explicar quién paga el viaje si falta un cajón.

