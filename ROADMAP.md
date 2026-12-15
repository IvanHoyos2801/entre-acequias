# Entre Acequias · Hoja de ruta

PC · Edición 1.0 · Diciembre de 2026

## Punto de partida

La primera entrega Semilla comprueba una cadena de producción en tiempo real. No se ha hecho una prueba visual con jugadores. Estimar calendario y presupuesto tras medir el tiempo de producir la primera escena y conocer la disponibilidad del equipo.

| Hito | Trabajo y dependencia | Prueba de salida |
|---|---|---|
| 0 · Semilla | Modelo local, interfaz de botones, guardado y carga. Incluido | Pruebas de lógica y disco en Godot |
| 1 · Terreno | Tras 0, grilla 12 × 12, protagonista, cámara y selección | Caminar, desplazar, acercar y elegir una parcela detrás de un techo |
| 2 · Producción | Tras 1, dos parcelas, cuatro cultivos, rotación, agua compartida, galpón y compra explícita | Dos ciclos de ocho horas dan 20 ancos con ambas parcelas y una tanda por parcela |
| 3 · Pueblo | Tras 2, harina, aceite, venta por producto, gallinero y pedidos | Entregar harina y huevos una sola vez y conservar el saldo después de reiniciar |
| 4 · Delegación | Tras 3, vincular a Luz con cualquiera de las parcelas | Dos órdenes que disputan el molino esperan sin perder trigo ni cobrar dos veces |
| 5 · Escritorio | Tras 4, ventana lateral y resumen al regresar | Cambiar diez veces de vista y recuperar una partida de 48 horas con resultados idénticos |
| 6 · Prueba observada | Tras 5, cinco participantes y registro de dudas | Revisar previsión, balance y accesibilidad antes de ampliar contenido |

## Primer trabajo de producción

**Tarea de arte.** Exportar pasto, puente, casa y trigo de prueba. Verificar escala de 64 × 32 y anclaje antes de producir estaciones.

**Tarea de programación.** Añadir una escena con una parcela seleccionable y conectar su clic al comando sembrar existente. Mantener la prueba de una parcela para comparar con la nueva escena.

**Tarea de diseño.** Preparar dos situaciones con las mismas cuatro unidades de trigo. En una, volver a los cinco minutos. En otra, salir durante dos horas. Registrar cuándo se decide contratar a Luz.

## Qué medir antes de conectar jugadores

- Tiempo hasta la primera siembra y cantidad de errores al distinguir saldo disponible de dinero reservado.
- Diferencia entre la cosecha esperada y la observada. Cualquier duplicación de inventario o pérdida de saldo bloquea el siguiente ensayo económico.
- Cantidad de visitas voluntarias a la franja lateral. Preguntar si las notificaciones interrumpieron otra actividad.
- Comparar el uso del molino y del gallinero después de completar el pedido del club.

## Después del prototipo

Primero ampliar la oferta local con colas, horno, estaciones y maquinaria. Probar mercado en una sola plaza con cuentas separadas de la partida local. Después sumar fletes y el pedido cooperativo de diez cajones. Reservar expansión nacional, remates y eventos masivos hasta medir tiempos de venta y costos de operación.

## 40. Decisiones pendientes antes de producción

- ¿Qué funciones de consulta se mantienen disponibles si se corta la conexión durante una partida D2?
- ¿Cuánto tiempo debería poder planificarse con una visita? Ajustar duración, colas y agua en conjunto.
- ¿El atractivo principal es optimizar márgenes, diseñar la finca o colaborar? Medir a qué vuelven los primeros jugadores.
- ¿Cuántas personas producen arte, código, economía y soporte? Recién con esa información estimar calendario y presupuesto.
