# Entre Acequias · Guía de arte y experiencia visual

PC · Edición 1.0 · Diciembre de 2026

## Cómo producir la primera escena

Partir de La Vuelta en primavera. Ubicar la casa al noroeste, reservar el borde de la acequia y dejar dos parcelas y un rectángulo libre de 2 × 2 para el gallinero. Probar primero la lectura de esta escena con colores planos. Aplicar texturas y vegetación cuando resulte inequívoco qué casilla recibe el clic.

| Familia | Primer recurso | Verificación |
|---|---|---|
| Terreno | Pasto, tierra, agua y puente en capas separadas | Sin costuras a zoom entero |
| Arquitectura | Casa, molino, galpón y gallinero con base y techo separados | Atenuar el techo al tapar una selección |
| Cultivos | Cuatro especies con suelo sembrado, brote, crecimiento y madurez | Distinguir madurez también por silueta |
| Figuras | Protagonista y Luz con anclaje en los pies | La posición lógica permanece fija al cambiar de pose |
| Interfaz | Iconos de agua, saldo, cajón y reserva | Importes y estados dibujados por el motor |
| Escritorio | Casa lateral, surco, camino, molino y franja inferior | No duplicar entidades ni reloj |

Exportar PNG con transparencia para piezas móviles. Conservar originales editables y anotar tamaño de celda, pivote y cuadros por segundo. Usar nombres como luz_caminar_sur_01.png. En Godot usar muestreo por vecino más cercano para sprites y separar el texto de las imágenes. Las láminas siguientes orientan la producción, con fondos ilustrados que aún necesitan separación en capas.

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

