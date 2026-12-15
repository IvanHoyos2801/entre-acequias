# Catálogo inicial · esquema 1

En godot_project/data cada archivo contiene version e items. Cada registro tiene id estable en su archivo y name para mostrar. null indica valor pendiente o no aplicable, nunca precio cero. No ejecutar contenido incompleto. Los valores son de diseño salvo el subconjunto reproducido en Semilla. Actualizar tests si cambia el esquema.

- rules contiene saldo, semillas iniciales de trigo, capacidad, agua y excepción tutorial. Semilla usa la clave semillas para sem_trigo. La cantidad de parcelas no se deduce de las recetas.
- products.price indica venta al pueblo por unidad en Pesos Rurales. crops.seed_cost es compra de una semilla. crops.seed apunta al producto. El identificador de cultivo coincide con su cosecha.
- recipes.station apunta a buildings. inputs y outputs asocian producto con unidades enteras. water es consumo al inicio, seconds duración real. Las salidas son base previa a rotación. recipes no otorga desbloqueos. Validar grupo de animals antes de ejecutar recetas ganaderas.
- buildings.width y height son huellas en casillas. El costo de parcela corresponde a la tercera. Las dos iniciales del diseño son gratuitas. Las instalaciones iniciales con costo nulo se provisionan al crear la partida.
- workers.wage se cobra por encargo. machinery.wage incluye al operador, fuel se mide por uso, power_cv en CV y capacity en cajones. No duplicar salarios.
- research descuenta inputs y cost al confirmar. missions exige inputs y entrega reward con protección de pago único si once es verdadero. regions.town es un destino ejemplar. events.seconds mide duración.
- En EA-004 cargar con JSON.parse_string y FileAccess desde res://data/. Validar presencia y tipo, convertir números enteros sin truncar fracciones y rechazar referencias desconocidas antes de iniciar. Incluir *.json en la configuración de exportación y probar un ejecutable. No activar todos los sistemas por existir sus registros.
