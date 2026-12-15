# Entre Acequias · Documento maestro

PC · Edición 1.0 · Diciembre de 2026

## La decisión que sostiene el juego

Antes de salir de casa tenés cuatro trigos y un pedido del club. Podés venderlos por $R 8, molerlos para conseguir $R 20 o entregar dos harinas por $R 24. Cuando conozcas a Luz, también podrás reservarle la próxima cosecha por $R 3. El momento en que pensás volver importa tanto como el precio.

**Versión del diseño.** La numeración 1.0 fija una base para producir y evaluar el juego. La implementación adjunta es una prueba inicial de una parcela. Las reglas siguientes describen el producto previsto. Los costos se revisarán tras pruebas con jugadores.

## Qué entra en cada entrega

| Entrega | Qué se puede comprobar |
|---|---|
| Semilla · incluida | Una parcela, trigo, agua, depósito, molino, pedido de harina, venta, Luz y guardado local. Interfaz de botones. |
| Primer prototipo completo | Recorrer la chacra, desplazar y acercar la cámara, administrar dos parcelas y cuatro cultivos, comprar semillas, producir harina y aceite, construir gallinero, cumplir pedidos, contratar a Luz, salir y volver, usar la franja lateral. |
| Ampliación local | Horno, colas por estación, mejoras de riego, giro de cámara, calendario, nuevos oficios y automatización. |
| Prueba conectada | Cuentas verificadas, comercio en una plaza, un flete y una cooperativa. |
| Expansión | Mapa nacional, industrias, remates, territorios compartidos y competencias, condicionados al resultado de las pruebas. |

Para resolver diferencias de alcance, usar esta tabla y la hoja de ruta. Las etapas históricas del capítulo 11 explican la secuencia de exploración. El prototipo usa el pedido de harina para desbloquear a Luz. El pedido de huevos llega después. El molino funciona por sí mismo al recibir cuatro trigos. Luz permite encadenarlo a una cosecha futura. Las siete recetas iniciales del diseño agrícola incluyen el horno previsto en la ampliación. El anco extendido es una variante.

**Criterio para seguir invirtiendo.** En una sesión observada, cuatro de cinco personas deben poder explicar qué reservaron, a qué hora terminará y qué cobrarán al vender. Verificar que una segunda apertura no duplique resultados antes de añadir comercio.

## Dirección acordada

| Eje | Decisión |
|---|---|
| A3 · Presentación | Pixel art isométrico para distribuir la finca y vista lateral para acompañar otras actividades en el escritorio. |
| B3 · Personajes | Un granjero protagonista y trabajadores con encargos individuales. |
| C3 · Economía | Profundidad económica gradual. Primero aprendés a producir, después a delegar y finalmente a comerciar y administrar costos. |
| D2 · Mundo | Cada jugador conserva su granja y participa en una economía compartida. D3 queda como evolución posible hacia infraestructura y territorios comunes. |
| E4 · Ambientación | Campo contemporáneo, acogedor y caricaturesco. |

**Progresión prevista.** Los trabajadores generados conviven con personajes escritos a mano. Incorporamos necesidades y relaciones laborales gradualmente. La producción transcurre en tiempo real, con iluminación acelerada y estaciones configurables. La agricultura avanzada incluye suelo, variedades y polinización. La finca se conecta con pueblos, ciudades y propiedades de otras regiones.

**Una tarde en la chacra.** Antes de salir, sembrás trigo y le pedís a Luz que lo muela cuando esté listo. Al pasar a la vista lateral ves los brotes y el molino quieto. Cinco minutos después, Luz lleva un saco al molino y las aspas arrancan. Cuando volvés, te esperan dos bolsas de harina y el detalle del jornal. Decidís si entregarlas al pueblo o reservarlas para el horno.

**Objetivo de diseño.** El jugador organiza la granja según cuándo piensa volver. La cosecha más conveniente depende también del agua disponible, de los pedidos y del espacio libre. Queremos que alguien pueda armar un buen plan en menos de dos minutos y entender al volver cómo resultó.

**Alcance de la primera prueba.** Una partida local con dos parcelas, cuatro cultivos, molino, horno, agua, inventario, venta al pueblo, contratos y mejoras. Los oficios avanzados, las cooperativas y el mercado entre jugadores quedan para etapas posteriores. La segunda prueba local incorpora una trabajadora y ambas vistas antes de conectar el mercado. La prueba busca validar el uso del tiempo antes de invertir en servidores.

**Guía de lectura.** Las secciones 3 a 6 definen la partida. Las secciones 7 a 10 separan progresión, economía, interfaz y tecnología. Las secciones 11 a 13 reúnen las pruebas iniciales. Las secciones 14 a 17 desarrollan los trabajadores, el calendario, la agricultura avanzada y el mapa regional. Las secciones 18 a 21 presentan la identidad argentina, maquinaria, energía, logística, investigación y automatización. Las secciones 22 a 24 describen ganadería, cría y balance avícola. Las secciones 25 a 30 cubren el Peso Rural, la Bolsa, los remates, los contratos, las cooperativas, los fletes y las exportaciones. Las secciones 31 a 36 definen cooperativas, propiedades comunes, contratistas, vida social, eventos y competencias. Las secciones 37 y 38 reúnen arte, cámara e interfaz. La sección 39 presenta el atlas visual y la 40 registra decisiones pendientes.

## 1. Qué aprender de Guildlands

[Steam · descripción y preguntas de acceso anticipado](https://store.steampowered.com/app/5545970/Guildlands/) · Consulta del 14 de diciembre de 2026. Steam anuncia el acceso anticipado para el 14 de enero de 2027 y ofrece un playtest. Se analizó la ficha pública. Falta validar la experiencia jugando.

| Sistema anunciado | Función probable en el diseño | Aplicación agrícola |
|---|---|---|
| Órdenes en tiempo real, sin aceleración, incluso con el juego cerrado | Premiar planificación y facilitar sesiones cortas | Programar lotes según la próxima visita |
| Misiones y expediciones resueltas con atributos reales | Hacer que la preparación afecte el resultado | Prever rendimiento según suelo, agua y rotación |
| 16 clases, 6 razas, habilidades, gemas y árbol pasivo | Dar identidad y admitir estrategias distintas | Especialidades combinables y equipo intercambiable |
| Cinco rarezas y hasta cinco modificadores por pieza | Sostener la búsqueda de mejoras | Elegir maquinaria por capacidad, consumo y uso del espacio |
| Equipo visible por capas, tintes, casa ampliable y mascotas | Mostrar progreso y personalización | Cambios visibles en parcelas, galpones y canales |
| 19 profesiones de 100 niveles, extracción, transformación y fabricación | Conectar oficios y generar demanda entre jugadores | Cadenas que admiten vender en varias etapas |
| Mundo compartido, mercado en oro y precios decididos por jugadores | Dar valor a la especialización | Mercado regional y pedidos de abastecimiento |
| Clanes, honor, misiones semanales, mazmorras grupales, jefe diario y castillo disputado | Coordinar grupos en varios plazos | Obras de riego, entregas conjuntas y feria semanal |
| Duelos, Coliseo y The Depths | Ofrecer desafíos paralelos | Concursos con recursos iniciales iguales |
| Franja de escritorio, estado y registro al pasar el mouse | Mantener visible el progreso sin exigir atención | Miniatura opcional con próximo lote y alertas |
| Juego gratuito, compras, clases adicionales y paquete fundador | Financiar actualizaciones | Evaluar cosméticos tras validar retención y costos |

La ficha presenta las guerras de clanes como futuras. No detalla las reglas del Coliseo ni de The Depths, los límites offline, las colas, las tasas de obtención, las comisiones, el funcionamiento del Market Pass ni las fórmulas económicas. Tampoco demuestra qué sistemas retienen jugadores.

## 2. Promesa y público

Administrá una chacra en un valle de riego. Cada vez que volvés, decidís qué hacer con la cosecha, dónde mandar el agua y qué compromisos asumir con el pueblo. Apunta a quienes disfrutan optimizar producción en pausas breves y dedicar sesiones más largas a rediseñar la granja. La acequia recorre la finca en diagonal y ayuda a ubicar las parcelas desde la cámara isométrica.

Tres criterios para aprobar una función nueva

- Debe generar una elección entre al menos dos usos de un recurso.
- El jugador debe entender el resultado antes de comprometer insumos.
- Ausentarse puede dejar maquinaria ociosa. Nunca destruye lo ya obtenido.

## 3. Mecánica propia · Los turnos de riego

Cada lote consume agua al comenzar. La cisterna inicial almacena 12 unidades y recupera una cada 5 minutos, incluso desconectado, hasta el máximo. Dos parcelas comparten esa reserva. El molino funciona en paralelo sin agua. Cada parcela recuerda la última familia cosechada. Alternar cereal y legumbre suma una unidad al rendimiento del nuevo lote. El primer cultivo da el rendimiento base. La interfaz explica el bono y muestra la cosecha final.

Al ampliar la granja, elegís entre instalar una cisterna de 18 unidades para preparar tandas grandes o un sistema de goteo que ahorra una unidad por lote en una parcela, con mínimo de una. Cada mejora cuesta 60 monedas. Ampliar la cisterna conserva el agua actual y la tasa de recarga. Podés conseguir los dos. Si el agua jamás limita decisiones en las pruebas, revisar primero la recuperación y el consumo.

Más adelante, cada semana se vota el destino del excedente comunitario de agua. Un huerto público genera pedidos de fruta y un vivero entrega variedades decorativas. La reserva personal queda protegida. La obra elegida transforma el paisaje común durante la semana.

## 4. Primeros minutos y ritmo

Inicio con dos parcelas, cisterna llena, molino, depósito de 40 unidades, 20 monedas y cuatro semillas de trigo. Las semillas ocupan espacio. El agua y el dinero tienen contadores propios.

1. Elegí una parcela y sembrá trigo. Una primera cosecha tutorial dura 30 segundos y se identifica como excepción única.
2. Mientras crece, compará la venta de cuatro trigos con un pedido de dos harinas. Programá trigo normal en la segunda parcela.
3. Al completar el primer lote, mandá cuatro trigos al molino. El tablero informa cuándo habrá harina.
4. Comprá una semilla de arveja y alterná en la primera parcela. La previsión pasa de tres a cuatro arvejas.
5. Entregá las dos harinas por 24 monedas. Elegí entre invertir, guardar o preparar la próxima tanda.

La decisión inicial debe llegar antes del primer minuto. Después, apuntar a visitas de 2 a 5 minutos. Para una jornada de trabajo, ofrecer cultivos de 2, 8 y 24 horas desde temprano. No exigir conexión a una hora exacta.

### La primera decisión de inversión

Si seguís el recorrido guiado y dejás las dos cosechas secundarias en la granja, al minuto 10 y 30 segundos tenés 41 monedas (20 − 3 + 24), dos semillas de trigo, cuatro trigos y una parcela de arvejas todavía activa. El agua llegó a 7 unidades (12 − 2 − 2 − 3 + 2). Las cifras suponen que iniciaste ambos trigos al abrir la partida y la arveja a los 30 segundos.

Podés gastar 40 en una cola y quedarte con una moneda, o guardar capital para sembrar dos calabazas cuando se liberen las parcelas. Mostrar siempre el saldo posterior. Si vendiste la harina antes de entregarla, el pedido sigue abierto y el molino ofrece repetir la receta. El tutorial se completa al entregar, sin bloquear el resto del juego.

### Planificar la próxima visita

Al tocar **¿Cuándo volvés?**, elegí 15 minutos, 2 horas, 8 horas o mañana. La granja compara las opciones que terminan a tiempo, primero por margen directo y luego por agua sobrante. Considera la rotación y las reservas actuales. Si ninguna llega a tiempo, indica la primera finalización posible. El jugador confirma cada orden. La elección de horario es orientativa y nunca activa una alarma por sí sola.

Ejemplo para una parcela libre con seis unidades de agua y 20 monedas, sin pedidos ni cola

| Si volvés en… | Opción | Margen al vender | Agua que queda al sembrar |
|---|---|---:|---:|
| 15 minutos | Arveja sin bono | 15 | 3 |
| 2 horas | Girasol | 58 | 1 |
| 8 horas | Zapallo anco | 130 | 0 |
| 24 horas | Zapallo anco de ciclo extendido | 204 | 0 |

Estas sugerencias comparan un solo lote. Un pedido de harina puede volver más atractivo el trigo. En ese caso la tarjeta muestra también «Tu pedido necesita 4 trigos». Si volvés antes, podés trabajar en las demás estaciones y preparar la cola. La orden activa mantiene su hora de fin.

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

## 6. Órdenes, almacenamiento y regreso

- Cada estación inicia con una orden activa. Una mejora de 40 monedas habilita una orden en espera por estación mejorada. La cola admite recetas con insumos ya existentes. En la segunda prueba, un trabajador podrá vincular una cosecha futura con una estación mediante la regla de la sección 7.
- Al confirmar, reservar insumos y espacio para la producción prevista. Consumir insumos al iniciar. En espera, se puede cancelar y liberar reservas. Una orden activa queda comprometida. Mostrar esta condición antes de confirmar.
- El agua se descuenta al inicio efectivo. Si falta, mostrar la próxima hora posible. Atender primero la orden pendiente más antigua, con desempate por identificador. Indicar si esa prioridad bloquea otra parcela.
- Al finalizar, depositar automáticamente y registrar el evento. Si falta espacio al programar, ofrecer vender o ampliar. La ampliación cuesta 50 monedas por 20 lugares. No cobrar dos veces ni descartar excedentes.
- Al volver, procesar cronológicamente recargas, finalizaciones e inicios, en ese orden cuando coincidan. Conservar minutos parciales de recarga hasta que se llene el tanque. Detener la simulación al agotarse las órdenes y calcular el agua restante de una vez. Sin límite artificial de ausencia.
- El resumen separa producción, consumos, tareas pendientes y horas ociosas. Ejemplo de prueba con dos calabazas, sin cola ni bono, al volver luego de 10 horas deben aparecer 20 calabazas, 12 de agua y dos parcelas libres desde hace 2 horas.

### Reglas para evitar pérdidas y bloqueos

| Situación | Respuesta del juego |
|---|---|
| Dos parcelas piden agua al mismo tiempo | Atender primero la confirmación más antigua. Una orden en espera detrás de otra activa todavía no compite por agua. |
| Queda una unidad de agua y la primera orden requiere tres | Reservar prioridad hasta reunir tres. Mostrar la hora estimada y permitir cancelar mientras espera. |
| La parcela tiene trigo activo y encolás arvejas | Prever cuatro arvejas porque el trigo termina primero. Guardar la previsión al confirmar. |
| Faltan lugares para la salida | No descontar nada. Indicar cuántos lugares faltan y ofrecer venta de existencias libres. |
| Hay 40 lugares ocupados y querés moler 4 trigos propios | Aceptar. Se liberan cuatro lugares y se reservan dos, con ocupación comprometida de 38. |
| Querés vender material reservado | Permitir vender solo la cantidad libre. Mostrar qué orden tiene el resto. |
| Se cierra el juego durante el cobro | Guardar juntos el consumo, el pago y el identificador de entrega. Reabrir restaura la operación completa o el estado previo. |

Cada unidad ocupa un lugar. Para una orden que espera, mantener los insumos en el depósito y reservar solo el exceso de unidades de salida sobre las entradas. Al comenzar, sustituir entradas y reserva parcial por la reserva completa de salida. Al finalizar, convertirla en existencias. Una semilla comprada desde la pantalla de siembra se consume en la misma operación si la tarea arranca de inmediato.

## 7. Desarrollo de la granja

| Etapa | Objetivo | Decisión nueva |
|---|---|---|
| Primera sesión | Cumplir el pedido de harina | Vender o procesar |
| Primer día | Conseguir la primera mejora | Capacidad, autonomía o ahorro |
| Primera semana | Abrir horno y dominar dos cadenas | Especializarse o diversificar |
| Largo plazo | Abastecer el valle y completar colecciones | Coordinar producción y personalizar la finca |

Probar tres oficios con cinco rangos cada uno, agricultura, elaboración y logística. Dar experiencia por lotes completados o contratos entregados, nunca por cancelar o revender. Probar un beneficio elegible por oficio al rango 3. En elaboración, elegir entre lotes dobles que duran el doble o una ranura de espera adicional. Permitir cambiarlo entre órdenes. Evitar multiplicadores acumulativos sin límite.

Segunda etapa de contenido, una vez probado el núcleo. Gallinas consumen cereal para producir huevos, que compiten con la harina por el trigo. Restos vegetales alimentan una compostera. Sin alimento se pausa la producción animal. Ningún animal muere por ausencia. Introducir estaciones con demanda prevista para la semana siguiente y mantener disponibles los cultivos básicos.

### Terreno y construcción

Probar una grilla isométrica de 12 × 12 casillas con un frente sobre el camino rural. La casa y la cisterna identifican el acceso. Las parcelas y los talleres se pueden reubicar sin costo cuando están libres de órdenes y reservas. La distancia es visual durante la primera prueba. Los costos de flete aparecerán con el comercio regional.

| Elemento | Huella | Acceso y función |
|---|---|---|
| Casa | 3 × 2 | Inicial. Personalización del protagonista y contratación. |
| Parcela | 3 × 3 | Dos iniciales. La tercera cuesta 180 monedas tras cosechar dos familias distintas. Comparte la misma cisterna. |
| Cisterna | 2 × 2 | Inicial. La ampliación aumenta capacidad sin ocupar más terreno. |
| Galpón | 3 × 2 | Inicial. Aloja el inventario y muestra el espacio comprometido. |
| Molino | 2 × 2 | Inicial. Elegir entre harina y aceite ocupa la misma máquina. |
| Horno | 2 × 2 | Tras el pedido tutorial, construir por 90 monedas para elaborar pan. |

Al construir, elegir lugar, rotar en cuartos de vuelta y confirmar precio. Toda la huella debe quedar libre dentro de la finca, fuera del agua y del camino. Mostrar la causa del bloqueo con texto e icono. Cancelar conserva el saldo. Mover conserva identidad, nivel y rotación agrícola. La primera ampliación suma una franja de 4 × 12 por 300 monedas una vez instalada la tercera parcela. Permite separar la zona de trabajo del jardín y preparar espacio para animales.

### El granjero y su primera contratación

El protagonista ejecuta las órdenes directas y puede iniciar varias en estaciones diferentes. Se desplaza al hacer clic en el suelo. Su recorrido ilustra la actividad y nunca demora el reloj de producción. Desde la casa se personalizan nombre, ropa y aspecto. El jugador conserva todas las acciones manuales al contratar.

Tras entregar el pedido tutorial, Luz Ferreyra, la molinera, ofrece trabajar por encargo. En su ficha se ven retrato, oficio, tarea, origen del material, destino, pago máximo y hora estimada. Puede vigilar una sola cosecha a la vez. El primer encargo disponible es llevar cuatro trigos de una parcela al molino para elaborar dos harinas. Si la cosecha da cinco, el sobrante queda libre.

1. Elegí la parcela en producción y pulsá **Delegar al molino**. El juego comprueba el rendimiento previsto y reserva tres monedas del saldo disponible.
2. Al cosechar, separá automáticamente cuatro trigos para Luz. La reserva de la cosecha ya garantiza lugar para las dos harinas. Si el molino está ocupado, Luz espera detrás de las órdenes confirmadas previamente. Los encargos posteriores respetan su turno una vez disponible el trigo.
3. Al comenzar la molienda se pagan las tres monedas. El encargo termina y Luz queda libre. El molino trabaja diez minutos con sus reglas habituales.
4. Hasta el inicio podés cancelar y recuperar la reserva del jornal. Si el trigo ya se cosechó, vuelve a estar disponible. No se renueva el encargo ni se cobran salarios durante la inactividad.

La cola de 40 monedas ordena insumos existentes en una estación. Luz permite planificar con una cosecha que todavía está creciendo. Así las dos inversiones resuelven problemas diferentes.

### Cuándo conviene delegar

Comparación desde una parcela libre sin bono, con semilla de dos monedas, agua suficiente y molino libre. Se valora la producción terminada al precio del pueblo. El pedido tutorial ya está cumplido.

| Plan | Intervención requerida | Resultado al minuto 15 | Margen si vendés |
|---|---|---|---:|
| Vender grano | Ninguna tras sembrar | 4 trigos | 6 |
| Moler en persona | Volver al minuto 5 | 2 harinas | 18 |
| Encargar a Luz | Delegar al sembrar | 2 harinas | 15 |

Si podés volver a los cinco minutos, ahorrás tres monedas. Si vas a estar ausente, Luz agrega nueve frente a vender el trigo. La comparación vale para quien ya eligió trigo. Una arveja sin bono también deja 15 en ese intervalo, usa una unidad más de agua y deja el molino libre. Esa alternativa debe figurar junto al encargo.

## 8. Economía, contratos y comunidad

### Cómo aparece la complejidad

- **Primera cosecha.** Mostrar duración, agua y venta. El detalle de costos queda disponible al desplegar la tarjeta.
- **Primer procesamiento.** Comparar el valor de los insumos con el del producto. Indicar cuánto tiempo queda ocupada la máquina.
- **Primera contratación.** Mostrar jornal, saldo reservado y margen después de pagar. El libro diario separa ventas realizadas de inventario sin vender.
- **Primer intercambio.** Desbloquear la plaza tras dos pedidos distintos en la versión conectada. Mostrar la alternativa del pueblo junto al precio neto del mercado.
- **Logística regional.** Probar fletes por envío al abrir una segunda región. Comparar margen por envío, por hora de máquina y por unidad de agua en un informe opcional.

Ejemplo de venta de dos harinas elaboradas por Luz. A 12 monedas cada una, el comprador paga 24. Descontando una de comisión, dos de semilla y tres de jornal quedan 18 de margen. Con un flete de cuatro quedarían 14. Conviene vender al pueblo por 15 de margen o consolidar el envío.

### Del mercado común a las obras compartidas

En D2 cada finca tiene un dueño. El servidor procesa las órdenes durante la ausencia. Para emitir órdenes nuevas y operar en el mercado se propone conexión activa. Una visita a otra finca sería de solo lectura. Las cooperativas pueden financiar obras del valle sin acceso directo a inventarios personales.

Si las pruebas muestran interés sostenido en gestionar proyectos juntos, ensayar D3 en un único terreno comunitario separado. El grupo vota qué construir, los responsables asignan tareas y cada aporte queda registrado. Salir del grupo conserva la finca personal. Antes de extender el sistema, probar qué sucede al abandonar el administrador y cómo se reasignan permisos.

**Prototipo individual.** El pueblo compra excedentes a precio base. Mostrar tres pedidos opcionales con recompensa entre 15 y 30 % sobre la venta directa, redondeada a monedas enteras. Renovar cada 6 horas. Al aceptar uno, se conserva hasta cumplirlo o abandonarlo sin multa. Un pedido activo por jugador. Solo ofrecer recetas ya desbloqueadas. El pedido tutorial se entrega una vez.

**Economía conectada.** Abrir el mercado cuando haya suficiente oferta y demanda. Comenzar con publicaciones de venta a precio fijo por unidad. Inmovilizar mercancía, admitir compras parciales y cobrar al vendedor una comisión inicial del 5 % sobre el bruto acumulado, conservando fracciones según la sección 26. Devolver sobrantes a un buzón al vencer en 48 horas. Mostrar mediana de ventas reales, volumen y mejor oferta. Impedir compras propias. Medir operaciones entre cuentas relacionadas. La compra garantizada del pueblo fija un piso y crea moneda. Probar cuotas para productos avanzados si la emisión supera los gastos.

**Flujos monetarios.** Ventas al pueblo y pedidos crean dinero. Ventas entre jugadores lo transfieren. Semillas, edificios, ampliaciones, decoración y comisiones lo retiran. Registrar los totales diarios por fuente y destino. Si todos fabrican harina, comparar primero su ganancia por minuto de molino con aceite y revisar qué pedidos faltan.

**Cooperativas.** Probar grupos de hasta 12 personas. Una obra semanal recibe materiales en etapas visibles. Escalar el objetivo según miembros activos al inicio. Aceptar aportes pequeños y otorgar un premio personal por la primera entrega útil. La recompensa colectiva puede ser un molino restaurado en la plaza. Nadie retira materiales aportados. La feria competitiva usa un presupuesto y terreno idénticos para todos. Premiar variedad y eficiencia hídrica con decoración. Sin saqueo de granjas.

## 9. Interfaz y dirección audiovisual

Pantalla principal con monedas, agua y depósito arriba. Parcelas y edificios en el centro. A la derecha, pedidos y próximas finalizaciones. Abajo, accesos a producción, inventario y mejoras. Al seleccionar una receta, mostrar costo, cantidad disponible y reservada, hora de finalización, valor de venta y alternativa de procesamiento. Permitir repetir la última orden.

La granja cambia con cada mejora. Los surcos húmedos, los brotes y las aspas del molino comunican actividad. Usar texto e iconos además de color. Incluir escala de interfaz, reducción de movimiento, sonidos de trabajo regulables y avisos optativos. La vista lateral se activa a pedido y recuerda su posición.

### Dos vistas de la misma granja

**Vista isométrica.** Probar baldosas de 64 × 32 píxeles, cámara desplazable y zoom entero. Atenuar techos cuando ocultan una parcela seleccionada. Usar tejas terracota, paredes crema, verdes de huerta y agua azul clara. Un tractor pequeño de formas redondeadas y cajones de plástico sitúan la escena en el campo actual.

**Vista lateral.** Probar una franja redimensionable de 720 × 120 píxeles lógicos. A la izquierda aparece la parcela seguida, al centro el camino y a la derecha el taller vinculado. Una línea fija informa agua, siguiente evento y hora. El jugador puede fijar otra parcela, silenciar avisos o volver al edificio con doble clic. La superposición sobre otras ventanas es opcional.

| Momento | Vista isométrica | Vista lateral |
|---|---|---|
| Al delegar | Parcela y molino enlazados al seleccionarlos | Luz espera junto al camino. Se lee «Trigo en 5 min». |
| Si el molino está ocupado | Icono de reserva sobre el galpón | «4 trigos reservados · molino ocupado». |
| Al iniciar | Aspas en movimiento y jornal registrado | Luz entrega el saco. Se lee «Harina en 10 min». |
| Al terminar | Dos harinas disponibles en el galpón | «2 harinas listas». Abrir enfoca el galpón. |

Ambas vistas leen el mismo reloj y registro de órdenes. Cambiar de cámara no crea eventos económicos. Con movimiento reducido se sustituyen recorridos por poses estáticas e indicadores de estado.

## 10. Implementación y pruebas

Para un equipo chico, evaluar Godot 4 para PC con datos de recetas externos y guardado local versionado. Separar simulación y presentación. El prototipo local solo usa bienes de prueba. Antes de habilitar comercio, pasar tiempo, saldos, inventario y órdenes al servidor. Iniciar la economía compartida con saldos verificados.

Entidades mínimas

- Granja con propietario, saldo, capacidad, agua y última actualización.
- Estación con tipo, nivel, familia previa y cola.
- Receta con versión, entradas, duración, salida y requisito.
- Orden con identificador, versión de receta, reservas, inicio, fin y estado.
- Movimiento de inventario o dinero con motivo e identificador único.
- Contrato con requisitos, premio y estado. En línea agregar publicación, compraventa, grupo y aporte.

Las ventas y entregas se confirman en una transacción única. Reintentar una solicitud devuelve el resultado anterior. Conservar las condiciones originales de órdenes ya iniciadas al cambiar recetas. Probar cierre durante una entrega, doble clic, reloj atrasado, depósito lleno, falta de fondos, dos colas que compiten por agua, desconexión larga y dos compradores para la última unidad.

## 11. Alcance y validación

1. **Simulación.** Comparar una visita diaria, tres visitas y juego frecuente durante siete días. Registrar monedas, uso del agua, producción y momentos sin opciones. Usar reloj acelerado solo en desarrollo.
2. **Prototipo jugable.** Dos parcelas, cuatro cultivos, molino, horno, siete recetas en total, pedidos, mejoras, guardado y resumen offline. Sin cuentas ni integración de Steam.
3. **Segunda prueba local con cinco personas.** Incorporar el encargo de Luz, la construcción en grilla y el cambio de vista. Observar sin explicar. Meta inicial de cuatro personas que inicien una siembra en un minuto y puedan explicar por qué vender o procesar. Volver al día siguiente y preguntar qué esperaban encontrar. Cinco pruebas sirven para detectar problemas de comprensión.
4. **Prueba conectada.** Incorporar cuentas, mercado y una obra semanal. Medir tiempo de venta, concentración de riqueza, aportes por persona y saldos creados frente a retirados.
5. **Expansión.** Añadir oficios avanzados, animales y ferias según resultados. Decidir modelo comercial antes de operar servidores públicos. Para una versión individual evaluar compra única. Para servicio continuo estimar costos mensuales y probar decoración opcional sin ventajas productivas.

Registrar inicio y fin de órdenes, bloqueos por recurso, ventas, mejoras, abandono de contratos y retorno tras ausencia. Revisar retención al día siguiente y a la semana por separado. Una sesión corta puede ser exitosa si el jugador dejó un plan que le interesa revisar.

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

## 14. El equipo de la chacra

Luz sigue siendo la molinera del tutorial, con historia y retrato propios. Después del primer encargo, el tablón de la casa presenta tres postulantes generados para esa partida. Cada ficha conserva nombre, apariencia, oficio, habilidad, preferencia, rasgo de trato y jornal por encargo. Al guardar se persiste la ficha completa. Volver a abrir la partida mantiene las mismas ofertas.

### Una contratación con consecuencias visibles

| Postulante de ejemplo | Ventaja | Preferencia | Jornal |
|---|---|---|---:|
| Malena, horticultora | Puede enlazar una cosecha con la siguiente siembra de otra familia | Alternar cultivos | 3 |
| Ramiro, molinero | Encadena una molienda con el horno disponible | Trabajar con cereales | 5 |
| Nadia, transportista | Agrupa dos entregas compatibles en un viaje | Rutas cortas | 4 |

Cada fila representa un encargo completo. El jornal de Nadia se suma al costo del viaje. La ficha distingue el ahorro de flete del pago a la trabajadora. El tablón solo ofrece oficios para los que ya haya una tarea posible. Los personajes especiales conservan sus diálogos y siguen las mismas reglas de cobro.

### Necesidades sin castigar la ausencia

| Sistema | Cuándo aparece | Qué cambia |
|---|---|---|
| Salario | Al delegar por primera vez | Reservar el importe al confirmar y cobrar una vez al empezar el servicio. |
| Energía y descanso | Al programar turnos | Cada persona comienza con 4 puntos. Un servicio usa 1. Tras cuatro servicios descansa 30 minutos reales y recupera los 4. |
| Alimentación | Al abrir el comedor | Reservar un pan opcional reduce el próximo descanso a 20 minutos. Se consume al comenzar el descanso. |
| Vivienda | Al contratar personal residente | Cada habitación permite alojar a una persona y guardar su horario habitual. Los jornaleros siguen disponibles sin casa. |
| Felicidad | Al completar tres encargos | De los últimos tres servicios, cumplir dos preferencias habilita una conversación y progreso hacia una decoración personal. |
| Relaciones | Al contar con dos trabajadores | Tres entregas consecutivas entre la misma pareja habilitan una rutina compartida que se puede guardar y repetir con confirmación. |

Esperar una cosecha no gasta energía. Reservar un turno muestra cualquier descanso previsto. Si Luz inicia su cuarta molienda, puede descansar mientras la máquina termina. Al agotarse las órdenes, no hay consumo recurrente de comida, salarios ni pérdida de ánimo. En cualquier pausa el jugador puede operar la estación libre por cuenta propia.

## 15. Tiempo, estaciones y agricultura avanzada

### Tres relojes que el jugador puede distinguir

- **Producción real.** Un lote de ocho horas tarda ocho horas, incluso al cerrar. Las tarjetas muestran hora local de finalización y tiempo restante.
- **Luz ambiental.** Probar un día de 40 minutos, con amanecer, tarde y noche. La vista lateral y la isométrica comparten fase. Se puede fijar luz diurna para facilitar la lectura sin alterar cultivos ni turnos.
- **Estación regional.** Probar siete días reales por estación y un año de 28 días. La duración es configurable por partida local o por el operador del mundo compartido. Anunciar cambios con una estación de anticipación y aplicarlos al siguiente año. El mapa muestra la próxima demanda y la fecha exacta del cambio.

Al confirmar una orden se guardan precio de insumos, agua requerida, duración, rendimiento y modificadores previstos. Un cambio de clima o de estación solo modifica las ofertas de siembra nuevas. Los precios futuros del mercado siguen abiertos. El juego distingue una cosecha garantizada de una cotización estimada.

### Aprender una variable por vez

| Hito | Sistema | Decisión ofrecida |
|---|---|---|
| Primera alternancia | Fertilidad | Conservar el bono de rotación de la sección 3 o repetir para completar un pedido. |
| Primera compostera | Suelo y fertilizante | La ficha distingue suelo arenoso, franco y arcilloso. Probar un ahorro de 1 de agua con compost en suelo arenoso, respetando el mínimo de 1. |
| Primera estación nueva | Clima y calidad de semilla | La lluvia ahorra 1 de agua en siembras nuevas al aire libre. Una semilla seleccionada aporta una unidad extra a la cosecha. |
| Primer colmenar | Polinización | Un girasol a una casilla del colmenar recibe una unidad adicional. La previsualización marca las parcelas alcanzadas. |
| Dos lotes repetidos | Salud vegetal | Aparece un aviso de enfermedad antes de repetir por tercera vez. Rotar o gastar compost conserva los bonos. Si se ignora, el siguiente lote entrega el rendimiento base. |
| Vivero regional | Variedades y genética | Combinar dos semillas de la misma especie para conservar un rasgo de rendimiento o ahorro hídrico. Se elige uno al confirmar y se obtiene una semilla. |

Para el primer ensayo avanzado, limitar el aumento total a dos unidades por lote y el ahorro a dos de agua, con consumo mínimo de una. Mostrar el cálculo antes de consumir recursos. Si un bono ya alcanzó su límite, advertirlo antes de gastar compost o semilla especial. Las enfermedades son estados del juego que solo avanzan al cultivar. No aparecen por días de ausencia.

**Ejemplo de frontera estacional.** A las 22 h del domingo confirmás un girasol de dos horas con semilla seleccionada y colmenar cercano. Se reservan diez lugares por las ocho unidades base y dos adicionales. A medianoche cambia la estación y comienza a llover. Recibís diez girasoles. La próxima siembra puede aprovechar la lluvia. La anterior conserva su consumo original.

## 16. Mapa regional y rutas

Desde el camino de entrada se abre un mapa con destinos, terrenos adquiribles y cotizaciones. Al seleccionar una ruta se muestran el tiempo de viaje, la capacidad, el flete, la comisión y el margen comparado con vender en casa. Los encargos regionales con precio pactado se distinguen de las publicaciones abiertas, que pueden quedar sin comprador.

| Destino | Paisaje y lugar visitable | Motivo para viajar |
|---|---|---|
| Colonia Paso del Molino | Valle irrigado, plaza y feria | Vender excedentes, contratar y conocer a Luz. |
| Paraje La Barda | Laderas secas, vivero y apiarios | Obtener variedades, probar polinización y comprar una huerta de suelo arenoso. |
| Puerto Sauzal | Humedal, ciudad y terminal de cargas | Consolidar envíos de alimentos y comparar pedidos mayoristas. |

Tras dos pedidos distintos se abre la plaza. La primera venta regional habilita visitar el vivero. Antes de comprar otra finca, el mapa presenta suelo, agua inicial, precio único y tiempo de transporte. En D2 las parcelas adquiribles son privadas y cada jugador puede acceder a una equivalente. Solo se comparte la economía. Una obra territorial común queda para una prueba futura de D3.

### Cuándo conviene llenar el carro

Probar la ruta al puerto con 30 minutos de viaje, capacidad de ocho harinas y cuatro monedas de flete por carro. Para comparar, usar pedidos garantizados a 12 por harina con comisión del 5 % acumulada por vendedor según la sección 26. El pueblo paga 10 por unidad sin gastos. Ambos destinos reciben el mismo producto, por lo que la tabla compara ingresos después del transporte y la comisión, antes de costos de producción.

| Harinas | Pueblo | Puerto | Diferencia |
|---|---:|---:|---:|
| 2 | 20 | 24 − 1 − 4 = 19 | −1 |
| 4 | 40 | 48 − 2 − 4 = 42 | +2 |
| 8 | 80 | 96 − 4 − 4 = 88 | +8 |

Dos pedidos separados de cuatro harinas dejan 84 en dos carros. Si Nadia los agrupa, dejan 96 menos dos comisiones de dos, un flete de cuatro y su jornal de cuatro. Empatan en 84 y se libera un viaje. La tarjeta debe explicar esa ventaja de tiempo. Un pedido único de ocho puede enviarse sin contratarla.

Al confirmar un pedido de transporte, reservar mercadería y fondos. Al partir, descontar el flete y transferir la carga al viaje. Al llegar, acreditar una sola vez el ingreso menos comisión. Cancelar antes de partir libera las reservas. Si se corta la conexión en ruta, el servidor conserva la hora de llegada y entrega el comprobante al volver.

## 17. Orden de implementación y pruebas

1. **Prototipo local.** Mantener las dos parcelas, Luz, molino, horno, cuatro cultivos y las dos vistas de la versión anterior. Probar el ciclo visual acelerado con un interruptor de iluminación fija.
2. **Prueba de personal.** Introducir el tablón y el descanso. Observar si el jugador entiende por qué una tarea espera y cuánto queda reservado. Incorporar después comedor, vivienda, preferencias y vínculos.
3. **Prueba agrícola.** Simular una transición de estación con una orden activa y otra en espera. Comparar la previsión guardada con la cosecha final. Introducir suelo, clima, polinización, salud y vivero de a una variable por prueba.
4. **Prueba regional.** Usar pedidos simulados del puerto antes de habilitar comercio real. Pedir a cinco personas que elijan destino para dos y ocho harinas. Meta provisional de cuatro que puedan explicar ambas elecciones y distinguir ingreso de ganancia.
5. **Prueba conectada.** Validar que un viaje completado durante una desconexión no duplique pagos y que dos compradores de fincas equivalentes nunca compartan permisos.

**Prueba de ausencia de 48 horas.** Con Luz en su último punto de energía, una molienda delegada, molino libre y ningún otro encargo, cerrar tras sembrar trigo normal. Al volver deben aparecer dos harinas, un solo jornal cobrado y cuatro puntos recuperados. El informe muestra cuándo terminó el descanso y cuánto tiempo estuvo libre el molino. La felicidad conserva el mismo historial salvo el encargo realizado.

## 18. La chacra argentina

### Un lugar para empezar

La primera partida transcurre en el Valle de los Sauces, una comarca ficticia inspirada en el valle inferior del río Negro, en el norte de la Patagonia argentina. Desde la costa del río hasta la barda se ven chacras bajo riego, cortinas de álamos, cuadros de cebolla y caminos de ripio. Más allá aparece el monte seco. El puerto del estuario conecta la producción local con otras regiones.

El cartel de entrada dice **Chacra La Vuelta**. Al tocarlo podés pintarlo y ponerle el nombre que quieras. La casa tiene galería, parra y una mesa con termo y mate. En el galpón hay cajones de fruta con el sello de la chacra. Ese mismo sello aparece en la mercadería que otros jugadores reciben.

**Primera escena.** Se escucha la corredera de una compuerta. El agua avanza por la acequia hasta la primera parcela. Luz Ferreyra llega en bici y deja un pedido de la panadería del club. «¿Cómo andás? El sábado hay partido y me encargaron el pan. Con cuatro de trigo sacás las dos bolsas de harina que necesito. ¿Te muestro cómo anda el molino?» Al elegir la parcela aparecen las acciones **Sembrar**, **Ver riego** y **Dejar para después**. El partido ambienta el pedido tutorial y no impone un vencimiento.

### Localidades y vecinos

| Lugar | A quién conocés | Primer encargo y decisión |
|---|---|---|
| Colonia Paso del Molino | Luz Ferreyra, molinera del club | Entregá dos harinas por 24 monedas. Después elegí entre seguir moliendo o abrir el horno. |
| Paraje La Barda | Inés Martínez, viverista | Probá dos cuadros de anco con distinto consumo de agua y elegí dónde instalar el goteo. |
| Puerto Sauzal | Mora Quiroga, fletera | Compará dos remitos de cuatro harinas con una carga completa. El comprobante separa flete y jornal. |
| Estación Los Álamos | Teo Funes, molinero de la cooperativa | Desbloqueá el galpón de empaque al completar un pedido de peras clasificadas a mano. |
| Puesto La Jarilla | Celina Vera, criancera | Llevá alfalfa al puesto. Elegí entre cobrar el viaje o llevar quesos de cabra a la feria. |

Los primeros tres destinos corresponden a las rutas de la sección 16. Los otros dos se habilitan al introducir fruticultura y ganadería. Son localidades y personajes de ficción. Los nombres del tablón procedural se arman con listas regionales, sin ligar apellidos, aspecto o procedencia a habilidades.

### Qué se produce en cada región

| Región de inspiración | Localidad ficticia | Cultivos y especialidades | Animales y productos |
|---|---|---|---|
| Valle inferior del río Negro | Colonia Paso del Molino | Cebolla, zapallo anco, trigo, girasol, arveja y alfalfa | Gallinas de campo y abejas. Huevos y miel. |
| Valles frutícolas norpatagónicos | Estación Los Álamos | Pera Williams y manzana Red Delicious | Colmenas para polinización. Fruta empacada, jugo y dulce. |
| Meseta patagónica | Puesto La Jarilla | Forraje comprado a las chacras de riego | Oveja Merino y cabra criolla. Lana y queso de cabra. |
| Pampa húmeda | Colonia La Espiga | Maíz, trigo, soja y alfalfa | Vaca Holando Argentino y caballo Criollo. Tambo, quesos y dulce de leche. |
| Cuyo | Vista del Parral | Uva Malbec, ajo y aceituna Arauco | Cabras y abejas. Mosto, pasas y aceite de oliva. |
| Litoral y nordeste | Puerto Lapacho | Yerba mate, mandioca y naranja | Gallinas y abejas. Huevos, miel de azahar y chipá con queso de otra cuenca. |
| Noroeste | Quebrada del Molle | Maíz capia, papa andina y pimentón en distintos pisos de altura | Llamas en zonas altas. Fibra, tejidos y harina de maíz. |

Las tres primeras filas forman el arco patagónico. Las otras son expansiones comerciales posibles. El mapa simplifica distancias. Los productos regionales se pueden comprar antes de adquirir tierras allí. El anco ocupa la receta de calabaza de las versiones previas, con idénticos costos y tiempos.

### Los animales también cuentan dónde estamos

- **Primer gallinero.** Un lote de dos trigos y un agua produce tres huevos en 30 minutos. Con cuatro trigos elegís entre seis huevos en dos tandas y dos harinas en diez minutos. Probar tres monedas por huevo. El gallinero deja libre el molino.
- **Corral y tambo.** Alfalfa y agua sostienen encargos de ordeñe. La leche puede ir a la quesería o a la paila de dulce de leche con azúcar traída del norte. El resumen indica cuántos encargos cubre la reserva de forraje.
- **Majada.** La esquila genera vellones para el acopio. Agruparlos con los de otros productores permite completar un pedido de la cooperativa. El caballo Criollo acompaña el recorrido de los potreros.
- **Fauna silvestre.** Un tero protesta cerca del camino y una pareja de horneros arma su nido sobre un poste. En el monte aparecen choiques a distancia. Son observaciones para la libreta de campo, sin captura ni producción.

### Calendario, lenguaje y sonido

Usar estaciones australes. En primavera florecen los frutales, en verano se preparan los primeros envíos de peras, en otoño hay feria de manzanas y en invierno se podan los montes frutales. La fiesta anual de la acequia reúne materiales para arreglar la compuerta y deja una placa con el nombre de la cooperativa. Los eventos vuelven cada año del juego.

Escribir con voseo y frases breves. Usar «Elegí el lote», «Mandá al galpón» y «Te faltan dos cajones». En la primera aparición, explicar «remito» como detalle de la entrega y «chata» como camioneta. Para reducir ambigüedad, la interfaz llama **parcela** al terreno y **tanda** a una orden de producción.

En la vista lateral, el movimiento de los álamos, el agua y el traqueteo del acoplado indican actividad. La música del valle alterna guitarra criolla y silencios. Cada expansión tendrá su propio paisaje sonoro. Validar el vocabulario con jugadores de las regiones representadas.

## 19. Máquinas, energía y logística

### Del galpón al primer tractor

Los modelos son ficticios. La potencia se expresa en CV para comparar compatibilidades. El consumo usa unidades de juego por servicio. El catálogo muestra qué trabajos permite cada combinación antes de comprar.

| Equipo | Accesorio y operador | Costo de uso propuesto | Ventaja |
|---|---|---|---|
| Tractor Surco 65, 65 CV | Sembradora de 55 CV mínimos y tractorista | 2 de gasoil y 4 monedas de jornal | Programa hasta tres parcelas en una pasada. Cada una conserva su costo de semilla y agua. |
| Tractor Barda 95, 95 CV | Enfardadora de 80 CV mínimos y tractorista | 3 de gasoil y 5 de jornal | Convierte alfalfa en fardos que ocupan menos espacio de carga. |
| Chata Vuelta 4×2, 110 CV | Caja para ocho bultos y chofer | 2 de gasoil y 3 de jornal | Permite programar repartos propios entre depósitos. |

El trabajo mecánico agrupa operaciones. El crecimiento del cultivo mantiene su duración. Cada servicio terminado suma un uso. A los diez usos se programa una revisión de 20 minutos por ocho monedas antes del siguiente trabajo. El tablero calcula el costo por uso incluyendo 0,8 de mantenimiento estimado. El cobro real ocurre una sola vez al iniciar la revisión autorizada. Ante falta de fondos, ofrecer tarea manual o flete contratado.

### Energía y continuidad

La infraestructura inicial funciona sin administrar electricidad. Al instalar el primer empaque se abre el medidor. Probar ciclos horarios con generación solar de día, aerogenerador según pronóstico, batería de 12 unidades y red de respaldo a dos monedas por unidad. La generación depende del reloj regional de producción, independiente del ciclo visual de 40 minutos.

Cada tanda asegura su energía antes de comenzar. Primero usa generación disponible, después batería y por último red si el presupuesto lo permite. El excedente carga la batería hasta el máximo. Por ejemplo, si el empaque pide seis, hay dos solares y tres almacenadas, falta una de red por dos monedas. Con tope cero, la tanda espera sin consumir insumos. El gasoil se lleva en una cuenta aparte.

### De un inventario común a depósitos físicos

Al abrir el segundo establecimiento, el galpón inicial conserva todas las existencias. El jugador habilita rutas entre galpón, silo, cámara de frío y muelle. El inventario general distingue disponible en destino, reservado y en viaje. La carga solo se consume donde está físicamente depositada.

Para despachar, reservar en origen, asegurar espacio en destino, asignar chofer y vehículo y mostrar hora de llegada. Si falta espacio, no sale el viaje. En ruta se conserva un solo registro de carga. Al llegar se libera el vehículo y se acredita el contenido una vez. Los trayectos internos de la primera chacra siguen siendo visuales. El flete de cuatro monedas de la sección 16 es una tarifa externa completa. Para vehículo propio se suman gasoil, jornal y mantenimiento sin cobrar además esa tarifa.

## 20. Investigación y automatización

La estación experimental de la cooperativa abre después de la primera entrega regional. Un investigador trabaja en un proyecto a la vez. Al confirmar se descuentan materiales y honorarios, y el reloj avanza aunque se cierre el juego. Cada primer proyecto se puede elegir independientemente.

| Rama | Proyecto inicial | Insumos y honorarios | Tiempo real | Resultado |
|---|---|---|---|---|
| Agricultura | Riego por sectores | 4 arvejas y 30 monedas | 1 h | Prioridad de agua entre cuadros |
| Ganadería | Reserva de forraje | 6 trigos y 30 monedas | 1 h | Apartar alimento antes de vender |
| Industria | Empaque por calibre | 8 peras y 50 monedas | 2 h | Clasificar dos destinos en una tanda |
| Logística | Remito conjunto | 4 harinas y 40 monedas | 2 h | Agrupar envíos compatibles |
| Automatización | Tablero de órdenes | 2 harinas y 40 monedas | 2 h | Guardar dos reglas y simularlas antes de activarlas |

### Un plan para dejar la chacra trabajando

Cada regla tiene disparador, condición, acción, prioridad, límite de repeticiones y presupuesto. Mostrar una vista previa con la primera acción, el recurso limitante y el saldo mínimo. La modalidad inicial termina al cumplir el número de tandas elegido. El jugador puede pausar futuras órdenes sin perder tareas activas.

1. **Proteger el gallinero.** Reservar cuatro trigos en el galpón. Ninguna venta ni molienda automática puede tocarlos.
2. **Abastecer el molino.** Cuando esté libre y queden al menos cuatro trigos fuera de la reserva, pedirle a Luz una molienda. Límite de dos tandas y seis monedas de jornales.
3. **Despachar al club.** Como mejora posterior, agregar una tercera regla para entregar cuatro harinas si hay pedido aceptado. Nunca publicar por debajo del precio mínimo autorizado.

Con 12 trigos, cero harinas, Luz descansada y molino libre, las dos primeras reglas producen cuatro harinas en 20 minutos. Quedan cuatro trigos protegidos y se gastan seis monedas. Si solo hay tres monedas, se produce una tanda y el registro indica «Faltan 3 monedas para el próximo jornal».

Evaluar reglas al cambiar existencias, liberar una estación o alcanzar una hora programada. Ante empate, aplicar prioridad y luego antigüedad. Reservar antes de evaluar la siguiente acción. Rechazar rutas circulares que devuelvan la misma carga al origen sin transformación. Los límites de gasto y repeticiones también rigen durante la desconexión.

## 21. Prueba integrada de la versión 0.5

- Mantener la primera prueba pequeña. Producir el cartel de La Vuelta, la acequia, el pedido del club, cuatro cultivos y Luz en las dos vistas. El resto se habilita por etapas.
- En la segunda prueba, verificar que un tractor de 65 CV no acepte la enfardadora de 80 CV y que el décimo servicio termine antes de la revisión.
- Simular dos horas sin red eléctrica. Verificar que el empaque sin energía preserve sus insumos y que el molino inicial siga funcionando.
- Repetir el ejemplo de los 12 trigos conectado y tras ocho horas de ausencia. Comparar harina, reservas, jornal y cantidad de encargos.
- Cerrar a mitad de un envío y abrir dos veces tras la llegada. Verificar una sola acreditación en destino y ninguna copia en origen.
- Preguntar a cinco jugadores qué región les recordó la escena y qué detalles reconocieron antes de mostrar el nombre del valle. Registrar también las palabras que necesitaron explicación.

## 22. De la primera gallina a la majada

### La primera media docena

Después de entregar la harina del tutorial, Luz te deja una nota en la tranquera. «El domingo hacemos pastafrolas para juntar plata para las camisetas. ¿Me guardás media docena de huevos?». El club de Colonia Paso del Molino ofrece 23 monedas. La fecha es narrativa. Podés guardar el pedido hasta tener los huevos.

El gallinero de 2 × 2 cuesta 70 monedas e incluye tres ponedoras de campo. Antes de construir, comparar la inversión con el horno de 90 y el riego por goteo de 60. Si aceptaste el pedido y todavía no tenés gallinero, podés abandonarlo sin multa. El pedido vuelve a estar disponible hasta completarlo una vez. Después, la receta entra en la rotación normal de pedidos.

1. Elegí un lugar y poneles nombre a las primeras gallinas. La propuesta inicial es Pinta, Canela y Pepa. Los nombres se pueden cambiar sin costo.
2. Cargá dos trigos y usá una unidad de agua para iniciar una tanda de 30 minutos. El lote completo entrega tres huevos. El rendimiento es una abstracción de juego.
3. Podés volver a iniciar a mano o comprar la cola de 40 monedas de la sección 6 para dejar una segunda tanda. La tarjeta indica «6 huevos en 1 h · 4 trigos comprometidos · 2 de agua previstos».
4. Al entregar los seis huevos, recibís 23 monedas y se agrega una foto del equipo del club al tablón de la casa. La siguiente decisión es reservar trigo para el gallinero o dejarlo libre para el molino.

### La ficha de cada animal

Cada animal conserva identificador, nombre, especie, raza o variedad, establecimiento, fecha de llegada, etapa de vida, parentesco y un rasgo visible. Desde el corral se ve el grupo completo y se puede abrir una ficha individual. Las aves se distinguen por plumaje y silueta. Las ovejas llevan caravanas numeradas. Los nombres se pueden repetir sin mezclar historiales.

La alimentación que administra el jugador corresponde al trabajo productivo. El establecimiento cubre el cuidado básico durante las pausas. Si falta agua o alimento, el cartel indica qué hace falta para retomar. No hay pérdida de animales, deuda acumulada ni producción retroactiva al reponer insumos.

### Expansión por regiones

| Instalación | Animales | Tanda propuesta | Decisión |
|---|---|---|---|
| Gallinero del valle | 3 ponedoras de campo | 2 trigos y 1 agua → 3 huevos en 30 min | Molino o pedido del club |
| Corral de La Jarilla | 2 cabras criollas | 2 fardos y 2 agua → 4 leches de cabra en 2 h | Vender en la feria o elaborar queso |
| Puesto de esquila | 3 ovejas Merino | 3 fardos y 2 agua → 3 vellones en 8 h | Vender al acopio o reunir un envío cooperativo |
| Tambo de La Espiga | 2 vacas Holando Argentino | 4 fardos y 4 agua → 8 leches vacunas en 4 h | Queso cremoso o dulce de leche |

Cada fila supone un grupo adulto completo. No se multiplica el resultado por la cantidad de animales. Un grupo adicional habilita otra línea al ampliar la instalación. Los tiempos representan tandas económicas comprimidas. La primera prueba incluye únicamente el gallinero.

La cooperativa vende fardos desde el primer viaje a La Jarilla. Con tierra de riego podés cultivar alfalfa, obtener ocho unidades por tanda de dos horas con cuatro de agua y convertir cada cuatro unidades en un fardo. El enfardado manual ocupa 30 minutos por fardo. La enfardadora admite dos fardos en una pasada de 20 minutos con los costos de la sección 19.

La quesería usa cuatro leches de cabra para dos quesos en una hora. El tambo permite destinar ocho leches vacunas a dos quesos cremosos en dos horas o combinarlas con dos azúcares para cuatro frascos de dulce de leche en tres horas. La cooperativa ofrece azúcar antes de habilitar la ruta al norte. Los precios de estas expansiones se fijarán después de medir fletes y consumo de agua.

## 23. Cría y recambio del plantel

La cría se habilita al ampliar el gallinero de tres a seis plazas por 80 monedas. Celina presenta la libreta de cría en la feria. El jugador elige entre ampliar el plantel con animales de la cooperativa o criar en su chacra.

### Primer ciclo de cría

- **Origen.** La cooperativa vende un huevo fértil por 6 monedas. Los huevos comunes siguen destinados a cocina y venta. Para probar cría propia, un reproductor de la cooperativa puede aportar una línea paterna registrada en la libreta.
- **Confirmación.** Elegí una plaza adulta libre y una incubadora disponible. Reservá la plaza, cuatro trigos y dos unidades de agua. El juego muestra el momento previsto de incorporación y el costo total antes de aceptar.
- **Incubación.** Al empezar se consume el huevo fértil. Tras 8 horas se registra un pollito con el mismo identificador de reserva. La incubadora queda libre.
- **Crecimiento.** La recría consume los insumos apartados y dura 16 horas. A las 24 horas la nueva ponedora ocupa la plaza reservada. Para el prototipo, cada huevo de la cooperativa garantiza una ponedora. El proceso continúa sin conexión.
- **Integración.** Las aves jóvenes aparecen en el patio. Al reunir tres adultas adicionales se habilita una segunda línea. El primer grupo sigue trabajando durante la ampliación. La pantalla avisa «Te faltan dos ponedoras para abrir otra línea» tras la primera incorporación.

Para comparar, una ponedora adulta cuesta 22 monedas en la feria. Criarla con huevo comprado y cuatro trigos valorados a dos monedas cuesta 14 más el agua y el uso de la incubadora. Con una incubadora, empezar tres ciclos a las horas 0, 8 y 16 completa el segundo grupo a la hora 40. Comprar las tres adultas habilita la línea de inmediato por 66 monedas. La ampliación es común a ambos planes.

### Rasgos y límites

En la fase de cría propia, mostrar los progenitores antes de confirmar. Impedir cruces entre ascendientes directos o con progenitor compartido. Ofrecer siempre una línea externa en la cooperativa. El primer rasgo heredable es el plumaje. Probar más adelante una preferencia productiva por maíz o trigo de valor equivalente. Los descendientes no acumulan multiplicadores de rendimiento.

Los corrales de mamíferos se habilitan después de validar las reservas de plazas y el cuidado offline en aves. Comparten libreta y control de capacidad. La duración y el costo de cada especie quedan pendientes de balance. La cría nunca se repite sola.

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

## 27. Remate de hacienda de Puesto La Jarilla

Celina presenta el primer remate. La ficha del animal muestra edad de juego, establecimiento, raza, genealogía, rasgos heredables e historial productivo con cantidad de tandas observadas. Una cría sin historial figura como tal. El comprador compara animales de la misma especie y etapa.

- El vendedor fija una base y una duración de 24 horas. Solo se admiten animales sin trabajo ni cría en curso. Mostrar si retirarlo deja un grupo productivo incompleto. El animal queda apartado y conserva su plaza de origen hasta el cierre.
- Para ofertar, reservar lugar compatible, importe de la postura y flete cotizado al destino. La primera postura puede igualar la base. Luego exigir al menos $R 1 más. Al ser superado se liberan las tres reservas. El dueño no puede ofertar.
- Una postura en los últimos dos minutos extiende el cierre hasta dos minutos después de esa oferta, con un máximo acumulado de diez minutos extra. Mostrar la hora exacta. El vendedor solo puede retirar el lote antes de recibir ofertas.
- Al cierre, si nadie ofertó, devolver el animal a su grupo. Si hay ganador, cobrar una vez, descontar la comisión al vendedor, iniciar el viaje y conservar la plaza de destino hasta la llegada. La ficha mantiene el identificador y registra el cambio de establecimiento.

**Prueba.** Con base de $R 40, una oferta de $R 45 y una segunda de $R 52, la primera persona recupera su reserva. Con flete de $R 4, la ganadora paga $R 56. Sin resto anterior, el vendedor recibe $R 50. Reabrir el remate cerrado no genera otro animal ni otro cobro.

## 28. Contratos comerciales y cooperativas

### Elegir entre precio y compromiso

| Cliente | Encargo de prueba | Condición |
|---|---|---|
| Club de Paso del Molino | 6 huevos por $R 23 | Pedido personal sin vencimiento tras aceptarlo |
| Panadería del pueblo | 4 harinas por $R 48 | Alternativa al mercado abierto, premio fijo |
| Escuela rural | 12 panes para una jornada | Pedido cooperativo con entregas acumulables |
| Restaurante de La Barda | Quesos de cabra | Tandas programadas con precio visible por entrega |
| Supermercado regional | Cajones de peras | Exige calibre y destino especificados |
| Industria alimenticia | Girasol para aceite | Reúne cargas de varias chacras |
| Exportador de Puerto Sauzal | Fruta empacada | Reserva de embarque y tarifa integral |

Los pedidos personales mantienen el límite de uno activo y las reglas de la sección 8. Un contrato colectivo ocupa una plaza de la cooperativa, independiente de la personal. Para encargos entre jugadores, el comprador deposita el pago antes de abrir el pedido. Los contratos del pueblo generan moneda al cumplirse. Separar ambas fuentes en los informes.

### El primer pedido conjunto

La cooperativa recibe un pedido de diez cajones iguales por $R 101 netos. Hay 72 horas para reunirlos en el punto acordado. Los miembros eligen cuánto aportar y ven cantidad faltante, costos de viaje y recompensa estimada. Solo cuenta lo recibido antes del cierre. Rechazar excedentes y devolver al remitente todo envío que llegue tarde.

Al completar la cantidad, repartir el pago en proporción a los cajones aceptados. Primero asignar pesos enteros y después entregar los pesos sobrantes a las mayores fracciones. En empate, priorizar el primer aporte registrado. Cinco, tres y dos cajones reciben $R 51, $R 30 y $R 20. El tesorero puede consultar el reparto pero no modificarlo.

Si el pedido vence incompleto, recuperar la mercadería en el punto de entrega y liberar el dinero del comprador. Los viajes ya realizados conservan su costo. Advertirlo al aportar. Si alguien se va de la cooperativa, su aporte mantiene la titularidad y el derecho al pago o devolución.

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

## 31. La primera cooperativa

**La Unión de los Sauces** es el nombre de ejemplo para la prueba. Después de dos pedidos distintos, el tablón del club ofrece fundar una cooperativa, buscar una por región o seguir trabajando en solitario. Una persona puede pertenecer a un grupo a la vez y prestar servicios en otras localidades. Los contratos individuales y la Bolsa siguen abiertos para todos.

### Una tarde de cosecha

El galpón de Estación Los Álamos pide diez cajones de peras por $R 101. Ana tiene cinco, Beto tres y Clara dos. Los primeros ocho están en La Barda y necesitan un flete. Clara ya tiene los suyos en destino. Desde la sede, Ana propone pagar $R 12 de la caja común por transportar ocho cajones. Beto confirma el gasto. Clara puede entregar sus dos cajones antes de cerrar el juego.

Al volver, los tres ven un remito con el aporte de cada persona, lo que cobró el fletero y cuánto le quedó a la cooperativa. Si Clara se fue del grupo después de entregar, conserva su pago. La introducción termina cuando el jugador puede explicar dónde fue cada peso.

### Gobierno y caja común

Probar hasta 12 integrantes, nombre, escudo, localidad y descripción. El fundador asume la presidencia inicial. Una solicitud de ingreso muestra alias, región y oficio elegido. La aceptación habilita los canales del grupo y la consulta de cuentas.

| Rol | Puede hacer | Límite |
|---|---|---|
| Socio | Aportar, votar, consultar movimientos y reservar equipo | Solo compromete recursos propios |
| Coordinación | Proponer contratos y turnos, aceptar postulaciones | No modifica pagos ni accede a chacras privadas |
| Tesorería | Preparar presupuestos y autorizar gastos ajenos | No aprueba su propia propuesta |
| Presidencia | Convocar elecciones, asignar roles y presentar obras | No retira dinero ni cambia la fórmula de reparto |

Cualquier socio puede proponer un gasto. Una segunda persona con autoridad de tesorería o presidencia debe aprobarlo. Nadie puede aprobar un gasto del que es proveedor. Si no hay dos personas habilitadas, el grupo puede cumplir pedidos con medios propios. El saldo proviene de donaciones voluntarias confirmadas. Registrar alias, fecha, concepto, importe y comprobante. Los pagos van directamente al proveedor o a la obra elegida.

La presidencia se elige por 28 días. Si queda vacante o pasan siete días sin actividad de quien preside, abrir votación durante 48 horas. Cada persona tiene un voto. Gana quien reúna más votos y, en empate, quien tenga más antigüedad entre quienes aceptaron postularse. Sin candidatos, se conservan los compromisos vigentes y se repite el llamado. Si se va el último miembro, cerrar nuevas altas y gastos, liquidar compromisos, devolver bienes en custodia y archivar el grupo. Avisar antes de confirmar la última baja que las donaciones remanentes no se reintegran.

## 32. Sede, maquinaria y propiedades comunes

La sede se visita desde la plaza. En la primera etapa se comparten instalaciones y turnos en una pantalla de gestión. El terreno comunitario editable de la sección 8 sigue siendo una ampliación posible.

| Progreso | Hito propuesto | Acceso |
|---|---|---|
| 1 · Comisión fundadora | Crear el grupo | Tablón, libro de caja y un pedido común |
| 2 · Galpón | Completar dos pedidos | Depósito con identificación del dueño y calendario de préstamos |
| 3 · Acopio | Completar la primera obra | Silo, balanza y una investigación compartida a la vez |
| 4 · Producción | Despachar a dos regiones | Votar entre molino industrial y planta láctea |
| 5 · Red regional | Participar en tres obras distintas | Proponer estación de cargas, central eléctrica, frigorífico o terminal |

**Primer proyecto.** Reparar la balanza del galpón. Por cada socio activo al comienzo de la semana se piden dos tablas y $R 5. Con seis activos hacen falta doce tablas y $R 30. En la prueba, la feria provee tablas hasta que exista el aserradero. Si termina la semana queda el progreso acumulado y se conserva el objetivo original. La balanza permite preparar un remito conjunto. La primera investigación reduce el tiempo de clasificación de una tanda de prueba de 30 a 25 minutos. Mostrar su costo antes de votar.

**Tres destinos para un cajón.** Guardarlo en depósito conserva la propiedad. Aportarlo a un contrato lo inmoviliza hasta el cierre y mantiene el derecho a pago o devolución. Donarlo a una obra lo consume permanentemente. Cada acción usa un botón distinto con un resumen previo.

**Préstamo de maquinaria.** El dueño publica una franja disponible, los implementos autorizados y el máximo de usos. El socio aporta combustible y operador. El calendario bloquea cualquier superposición, incluido el tiempo de regreso. Si la revisión vence antes del último uso, se ofrece acortar el préstamo. La máquina vuelve automáticamente al terminar, aun si un participante se desconecta o sale del grupo. Los trabajos activos terminan y no se agregan nuevos tras la baja. La propiedad nunca cambia.

## 33. Contratistas rurales

Un productor puede ofrecer un servicio sin afiliarse. La primera prueba ofrece fletes. Más adelante se suman siembra, cosecha, enfardado y esquila. El cliente elige entre equipo propio, préstamo, transporte externo de tarifa fija y contratista según costo total y hora de terminación.

### Publicación de ejemplo

**Fletes El Hornero · Paraje La Barda → Estación Los Álamos**

Chata de ocho cajones, salida a las 15 h, llegada a las 16 h. Precio cerrado de $R 12 por viaje. Incluye chofer, gasoil y regreso del equipo. La tarjeta muestra trabajos entregados y valoraciones verificadas. Es una ruta distinta del carro de $R 4 a Puerto Sauzal.

| Estado | Qué ocurre | Quién puede cambiarlo |
|---|---|---|
| Ofrecido | El proveedor indica precio, ruta, ventana horaria y capacidad | Puede editarlo hasta que se reserve |
| Reservado | Se inmovilizan tarifa, carga, espacio en destino, vehículo, chofer y combustible | Cualquiera de las partes puede cancelar antes de salir sin cobro |
| En viaje | Se consume combustible y la carga sale del depósito con un único remito | El servidor avanza aunque ambos cierren el juego |
| Entregado | La carga se registra en destino y se paga el servicio una vez | Se habilita una valoración por contrato completado |
| Devuelto | Al regresar el equipo se libera su calendario | El proveedor puede reasignarlo |

Los servicios se limitan al lote, ruta y recursos del remito. No otorgan control general sobre la granja del cliente. Si se pierde la conexión al confirmar, consultar el comprobante antes de repetir. Si el sistema no puede iniciar el viaje, liberar todas las reservas y avisar a ambas partes. Si llega después del cierre comercial, la carga queda a nombre de sus dueños en destino. Un flete realizado se paga aunque el pedido colectivo no se complete.

**Economía del fletero.** Para el ensayo, dos unidades de gasoil a $R 2 más $R 3 de jornal dejan $R 5 de caja sobre una tarifa de $R 12. Descontar además $R 0,80 de desgaste estimado deja $R 4,20 de margen previsto. El desgaste se paga al hacer la revisión. La primera prueba no aplica comisión de Bolsa a los servicios. Verificar si aun así hay suficientes ofertas en rutas poco transitadas.

## 34. Vida social y visitas

| Función | Comportamiento inicial |
|---|---|
| Perfil y logros | Alias, insignias y rubros elegidos. Saldos, órdenes y horarios de actividad quedan privados. |
| Amistades | Solicitud y aceptación mutua. Las invitaciones se pueden desactivar. |
| Visitas | Solo con permiso. El visitante observa, consulta el cartel de la chacra y puede dejar una reacción. No mueve objetos ni recoge producción. |
| Canales | Chat regional optativo, chat de cooperativa y mensajes privados entre amistades. Contratistas pueden coordinar mediante mensajes predeterminados del remito. |
| Regalos | Ensayar un adorno por día a una amistad. Sin reventa ni conversión a dinero. |
| Convivencia | Silenciar, bloquear y denunciar desde el mensaje o perfil. Bloquear corta contacto e invitaciones y conserva comprobantes de contratos activos. |

La vista lateral muestra solo un aviso discreto de actividad. Los mensajes privados nunca aparecen sobre otras aplicaciones. La sede incluye un resumen de novedades desde la última visita. Los avisos de chat y competición se pueden apagar por separado de los comerciales.

## 35. Eventos nacionales y competencias

### Fiesta de la Acequia

Durante siete días las regiones colaboran en reparar compuertas. El evento se divide en limpieza del canal, reparación y apertura. Cada etapa cambia el paisaje y habilita entregas de trabajo, materiales o transporte. Arrancar con un objetivo de diez puntos por participante activo de la semana anterior y congelar la meta al abrir. Un participante activo es una cuenta que completó al menos una tarea productiva en ese período. En una comunidad nueva, usar un mínimo de diez puntos.

Cada tabla aportada vale un punto y cada viaje de evento completado vale dos. El tablero identifica qué falta para avanzar. Un mismo remito no puede acreditarse dos veces. La primera acción útil entrega una insignia personal. Completar el objetivo inaugura un mural público. Si queda incompleto, se conserva la etapa alcanzada y la siguiente edición permite terminarlo. Las contribuciones donadas no vuelven al inventario.

### Copa Nacional de Productores

Cada cooperativa inscribe hasta tres personas. Para el ensayo, cada una recibe dos parcelas, 12 de agua sin recarga y las mismas semillas en una finca temporal durante 24 horas. Se puede programar todo al entrar. Puntuar con diez puntos por familia diferente cosechada y uno por unidad de agua sin gastar. Exigir al menos una cosecha para clasificar. Con trigo, arveja y girasol se gastan diez de agua y se obtienen 32 puntos. Dentro de la copa, el goteo y el clima no modifican consumos.

La clasificación nacional usa el promedio de las participaciones inscriptas, contando como cero un intento sin cosecha. A igualdad de puntos se comparte puesto. Otorgar escudos y carteles decorativos. El inventario temporal se descarta al cierre. No se exportan bienes a la Bolsa.

Alternar después con la Exposición Rural, la feria de maquinaria, concursos de genética, producción láctea y diseño de estancias. Cada disciplina necesita reglas propias antes de puntuar. Probar primero si la copa premia siempre la misma combinación de cultivos.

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

## 37. Dirección de arte · La Vuelta

La chacra se reconoce por la diagonal turquesa del agua, el techo de chapa colorado, los álamos y la mesa bajo la parra. Conservar estos puntos de referencia al ampliar la propiedad. La primera vista con horizonte sirve para presentar el valle. La referencia de construcción define el ángulo de juego. Las láminas son conceptos estáticos y sus proporciones se ajustarán a la grilla durante la producción.

### A3 y D3 · Construcción y cámara

![La Vuelta en primavera. Vista previa del primer gallinero.](../concept_art/arte-v09/01-construccion.png){width=5.8in}

Baldosas de 64 × 32 píxeles lógicos en proyección 2:1. Dibujar a escala entera y probar zoom de 1×, 2× y 3×. Arrastrar con botón central o usar WASD. Girar con Q y E en pasos de 90 grados alrededor del objeto elegido. R rota la pieza antes de colocarla. Doble clic sobre una persona o vehículo para seguirlo. Al desplazar la cámara se libera el seguimiento. Ofrecer botones equivalentes y teclas reasignables.

La grilla aparece solo al construir. El gallinero ocupa 2 × 2. Una ubicación válida muestra tilde y borde continuo. Si invade la acequia, tachar las casillas afectadas, desactivar Construir y explicar el motivo. Con $R 90 y precio de $R 70, agregar «Te quedan $R 20» antes de confirmar. Cancelar no descuenta dinero. Durante un giro conservar las casillas elegidas y los accesos al camino.

### E3 · Una propiedad que cambia

![Estancia en otoño. Referencia de densidad y organización productiva.](../concept_art/arte-v09/02-estancia.png){width=5.8in}

La vista de otoño propone separar vivienda, empaque, silos, frutales y corrales por caminos claros. Su trazado frontal sirve para estudiar distribución. En el mapa jugable todas las construcciones siguen los mismos ejes isométricos. Al alejar la cámara, ocultar partículas pequeñas y priorizar alertas de trabajo sobre adornos.

Primavera trae flores claras, verano sombras cortas, otoño álamos dorados e invierno ramas desnudas. Usar nieve solo en zonas y épocas compatibles. El viento mueve las copas y la lluvia dibuja ondas en la acequia. Limitar la niebla al fondo. Las tormentas admiten desactivar destellos. Una luz cálida en el galpón indica actividad nocturna. Mantener los contornos interactivos legibles en todo clima. El reloj de la sección 15 determina la fase ambiental.

### B3 · Siluetas y movimiento

![Vecinos del valle y estudios de sus figuras a escala de mapa.](../concept_art/arte-v09/03-personajes.png){width=5.8in}

Luz se reconoce por el pañuelo, Inés por la trenza y el plantín, Mora por la gorra y la campera ocre, Teo por la boina y la barba. En el mapa probar figuras de 48 píxeles de alto. En diálogo se puede ampliar la expresión y mostrar manos y herramientas. Para el protagonista separar pelo, sombrero, camisa, pantalón y calzado. Conservar puntos de anclaje comunes para cada dirección.

Primera prueba de animación con Luz en reposo, caminando, levantando un saco y entregándolo. Probar cuatro direcciones antes de multiplicar vestuarios. La carga siempre sigue al personaje. Las poses muestran el trabajo ya registrado por la simulación.

## 38. Interfaz, comercio y escritorio

### C3 · Una libreta que se pueda leer

![Ocho bolsas de harina para Puerto Sauzal.](../concept_art/arte-v09/04-mercado.png){width=5.8in}

Paneles carbón #242426, papel crema #FFF1D2, selección verde petróleo #006B60 y resaltado ámbar #F6B94B. Reservar la tipografía de píxel para títulos e iconos. Usar cifras tabulares y texto escalable en los listados. Las etiquetas y los precios se dibujan en la interfaz y se pueden traducir.

En la vista principal, ubicar nombre y estación arriba a la izquierda, dinero disponible, agua y depósito a la derecha. Abajo, accesos a siembra, tareas, edificios, libreta y mapa. Al seleccionar una parcela mostrar progreso real y tiempo restante. Si restan 4 min 32 s de un trigo de cinco minutos, la barra debe marcar aproximadamente 9 %.

En la Bolsa, elegir producto a la izquierda y revisar el remito a la derecha. En este ejemplo hay un pedido firme, con resto inicial cero. Ocho bolsas a $R 12 dejan $R 88 después de $R 4 de comisión y $R 4 de viaje. Agregar al gráfico unidad, período y precio al pasar el cursor. Incluir «Vender acá por $R 80», «Llegada en 30 min» y una salida sin confirmar. Para una publicación abierta cambiar el texto a «Neto estimado» y avisar que no hay comprador confirmado.

### F3 · La chacra sobre el escritorio

![Dos momentos de la misma franja lateral, de día y al atardecer.](../concept_art/arte-v09/05-escritorio.png){width=5.8in}

Cada fila representa una ventana independiente en el tiempo. El fondo oscuro de la lámina es de presentación. La ventana real deberá permitir transparencia fuera de las siluetas, ajustar tamaño y posición y desactivar la superposición. Ofrecer fondo sólido si el sistema no admite transparencia. Al activar el paso de clics, conservar una vía de retorno desde la bandeja del sistema.

Con poco ancho, priorizar siguiente tarea y Abrir. Al ampliar, sumar agua, trabajador, animales y maquinaria. Pulsar una tarea enfoca su estación. Repetir una orden muestra insumos y saldo antes de confirmar. Abrir vuelve a la cámara y selección guardadas. No mostrar mensajes privados. Probar modo de bajo consumo y movimiento reducido con poses estáticas y el mismo reloj.

### Criterios para el primer prototipo visual

- A 1280 × 720 y 1920 × 1080, probar texto al 100 % y 150 %. Ninguna cifra de dinero, hora o acción de confirmación debe quedar cortada.
- Rotar cuatro veces con una parcela elegida y comprobar que se recuperan ubicación y selección. Verificar las oclusiones detrás de cada techo.
- Distinguir la validez de una construcción en escala de grises y completar una venta solo con teclado.
- Cambiar de ventana cuando termina una molienda. Debe aparecer un único lote y la misma cantidad de harina en las dos vistas.
- Antes de producir todo el catálogo, validar una casa y un gallinero desde cuatro orientaciones, un personaje y una estación con lluvia. El mayor costo artístico previsto es sostener todas las orientaciones y la vista lateral.

## 39. Atlas visual de Entre Acequias

La primera serie queda como referencia de dirección artística. Esta segunda serie explora ocho situaciones de juego. Las reglas y cifras de las secciones anteriores prevalecen ante diferencias con las ilustraciones. Las imágenes son estáticas y no contienen controles funcionales.

### Volver a La Vuelta

![](../concept_art/arte-v091/inicio.png){width=5.8in}

El agua guía la mirada desde el puente hasta la casa. Continuar recupera la última cámara. En una partida nueva, enfocar Nueva partida y dejar Ajustes disponible antes de entrar.

### Rutas de Argentina

![](../concept_art/arte-v091/mapa.png){width=5.8in}

Mapa de navegación esquemático. Las distancias y los marcadores son ilustrativos. Elegí una región para comparar producción, tiempo de viaje y flete. Validar la ubicación de las rutas antes de usar esta lámina como mapa jugable.

### Paso del Molino

![](../concept_art/arte-v091/pueblo.png){width=5.8in}

La plaza organiza los recorridos. El club ofrece el encargo de huevos, el almacén compra excedentes, el taller revisa maquinaria y la cooperativa reúne los pedidos regionales.

### Delegar en Luz

![](../concept_art/arte-v091/equipo.png){width=5.8in}

Antes de confirmar la molienda, mostrar la parcela de origen, las cuatro unidades de trigo y el jornal de $R 3. El aviso de diez minutos corresponde al molino. La espera de cosecha se informa aparte.

### Un tambo en La Espiga

![](../concept_art/arte-v091/tambo.png){width=5.8in}

La ficha representa un grupo de dos vacas. La lámina resalta una sola. En el juego, marcar ambas y rotular «2 seleccionadas» para distinguirlas del resto del rodeo. En cuatro horas, cuatro fardos y cuatro unidades de agua producen ocho unidades de leche en total. Seleccionar una vaca abre su historial individual.

### El primer equipo propio

![](../concept_art/arte-v091/maquinaria.png){width=5.8in}

Al comparar el Surco 65 y el Barda 95, resaltar los implementos compatibles y el costo por uso. En la Vuelta 4×2, mostrar los ocho cajones de capacidad y ofrecer comparar con un flete.

### La Unión de los Sauces

![](../concept_art/arte-v091/cooperativa.png){width=5.8in}

Con ocho cajones recibidos, faltan dos. Mostrar los $R 12 del flete separados del pago a los productores. El botón de contratación se desactiva al reservar ese mismo viaje.

### El año en la chacra

![](../concept_art/arte-v091/estaciones.png){width=5.8in}

Usar la casa, la acequia y el molino como puntos fijos. Al producir los recursos del juego, cambiar follaje, cultivos y luz sobre una misma grilla. El cambio de estación conserva el progreso y las reservas.

## 40. Decisiones pendientes antes de producción

- ¿Qué funciones de consulta se mantienen disponibles si se corta la conexión durante una partida D2?
- ¿Cuánto tiempo debería poder planificarse con una visita? Ajustar duración, colas y agua en conjunto.
- ¿El atractivo principal es optimizar márgenes, diseñar la finca o colaborar? Medir a qué vuelven los primeros jugadores.
- ¿Cuántas personas producen arte, código, economía y soporte? Recién con esa información estimar calendario y presupuesto.
