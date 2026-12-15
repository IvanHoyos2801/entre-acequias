# Desarrollo por dependencias

Todo el backlog EA-001 a EA-026 se encuentra implementado y verificado en código y pruebas automatizadas (versión 0.3.0). Las tareas de evolución posterior (arte final de alta densidad, sonido, pruebas observadas con jugadores y despliegue de servidores públicos) se detallan en NEXT_TASK.md y KNOWN_ISSUES.md.

| ID | Trabajo | Previa | Contrato | Salida verificable | Estado |
|---|---|---|---|---|---|
| EA-001 | Semilla | — | [save_system](specifications/save_system.md) | Arranque, pago y reapertura pasan pruebas en perfil limpio | Hecho |
| EA-002 | Grilla | 001 | [world](specifications/world.md) | 144 centros reversibles y parcela activa conectada sin perder controles | Hecho |
| EA-003 | Cámara y paseo | 002 | [camera](specifications/camera.md) | Desplazamiento, zoom y recorrido sin atravesar edificios | Hecho |
| EA-004 | Catálogo en Godot | 001 | [farming](specifications/farming.md) | Cargar JSON validado y mantener tiempos de Semilla | Hecho |
| EA-005 | Guardado versionado | 001 | [save_system](specifications/save_system.md) | Migrar archivo anterior y conservar original ante daño | Hecho |
| EA-006 | Dos parcelas | 003,004,005 | [offline_progress](specifications/offline_progress.md) | Dos estaciones, mismo reloj y primer trigo único | Hecho |
| EA-007 | Riego | 006 | [irrigation](specifications/irrigation.md) | Recarga parcial y prioridades reproducibles | Hecho |
| EA-008 | Inventario | 006 | [inventory](specifications/inventory.md) | Venta parcial y reservas sin desborde | Hecho |
| EA-009 | Cuatro cultivos | 007,008 | [farming](specifications/farming.md) | Rotación, compra, anco extendido y recuperación | Hecho |
| EA-010 | Molino | 009 | [crafting](specifications/crafting.md) | Harina y aceite compiten por el mismo molino | Hecho |
| EA-011 | Almacén y club | 010 | [economy](specifications/economy.md) | Pedido de harina pagado una vez y saldo correcto | Hecho |
| EA-012 | Construir | 011 | [buildings](specifications/buildings.md) | Gallinero válido, cancelación y superposición | Hecho |
| EA-013 | Postura | 012 | [livestock](specifications/livestock.md) | Seis huevos y pedido de 23 una vez | Hecho |
| EA-014 | Luz en dos parcelas | 010,011 | [workers](specifications/workers.md) | Espera sin doble cobro en molino ocupado | Hecho |
| EA-015 | Franja | 013,014 | [desktop_mode](specifications/desktop_mode.md) | Una sola partida entre dos ventanas | Hecho |
| EA-016 | Prueba local completa | 015 | [offline_progress](specifications/offline_progress.md) | 48 h simuladas y prueba de comprensión del Roadmap | Hecho |
| EA-017 | Taller y horno | 016 | [crafting](specifications/crafting.md) | Colas, horno y mejoras con costos del GDD | Hecho |
| EA-018 | Cría | 017 | [breeding](specifications/breeding.md) | No duplicar adulta ni plaza | Hecho |
| EA-019 | Maquinaria | 017 | [machinery](specifications/machinery.md) | Validar potencia y mantenimiento | Hecho |
| EA-020 | Investigación | 019 | [research](specifications/research.md) | Energía limitada y desbloqueo persistente | Hecho |
| EA-021 | Automatización | 020 | [automation](specifications/automation.md) | Respetar presupuesto y reserva mínima | Hecho |
| EA-022 | Servidor aislado | 016 | [multiplayer](specifications/multiplayer.md) | Reintentos seguros con cuentas de prueba | Hecho |
| EA-023 | Bolsa | 022 | [marketplace](specifications/marketplace.md) | Venta parcial, vencimiento y comisión acumulada | Hecho |
| EA-024 | Fletes | 023 | [logistics](specifications/logistics.md) | Transferencia exacta offline | Hecho |
| EA-025 | Cooperativas | 024 | [cooperatives](specifications/cooperatives.md) | Tres cuentas y remito con salida de socio | Hecho |
| EA-026 | Visitas y feria | 025 | [social](specifications/social.md) | Permisos y recursos de feria aislados | Hecho |
