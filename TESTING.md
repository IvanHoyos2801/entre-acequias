# Verificación de entrega

Usá `python3 tests/verify.py` desde la raíz. Requiere Python 3.10 o posterior y Godot 4.7.2 estándar con aserciones activas. En Windows podés definir la variable de entorno `GODOT` apuntando a `Godot_v4.7.2-stable_win64.exe`. El verificador usa un perfil de juego con nombre temporal y no altera archivos del proyecto.

- **Catálogo y enlaces**: identificadores, referencias cruzadas, tiempos, productos y vínculos locales en todos los `.md`.
- **Ensayos**: comparación por filas de los cuatro CSV regenerados en una carpeta temporal.
- **Servidor D2 SQLite+HTTP+Auth OK**: persistencia SQLite (`server/servidor_d2.py`), idempotencia tras reinicio, último lote con único ganador, `POST /comando`, `GET /salud` (`version: 1.1.0`) y registro/login PBKDF2-SHA256.
- **PRUEBA OK / DISCO OK / REGRESION OK / GRILLA OK / CAMARA OK / CATALOGO OK / GUARDADO OK** (EA-001 a EA-005 / v8): reloj único, disco, grilla 12×12, zoom entero, BFS por puente, 66 registros JSON estrictos y migración `v1..v7 → v8` con firma y respaldo `.bak`.
- **PRODUCCION OK / MVP OK / AMPLIACION OK / CONECTADO OK** (EA-006 a EA-026): producción local completa, franja lateral, 48 h offline, cría, maquinaria, energía/investigación, automatización y economía conectada D2 aislada.
- **VISUAL_MENU OK / EXPANSION OK / REGIONAL_V05 OK / RELEASE_V10 OK / EVENTOS_V11 OK / PULIDO_V12 OK / ARTE_HITO6_V13 OK**: 39 sprites artesanales, 6 regiones, eventos y clima, login HTTP, ajustes persistentes, atajos, CI/Docker y registrador Hito 6.
- **GUIA_RESPALDO_V14 OK** (v1.4.0): 11 pistas WAV (`sfx_agua.wav` y `sfx_exito.wav` incluidos), progresión real de la guía interactiva (`1/5 → 4/5` y ocultamiento), y restauración segura de copia `.bak` desde `MenuInicio` con doble confirmación.
