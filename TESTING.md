# Verificación de entrega

Usá `python3 tests/verify.py` desde la raíz. Requiere Python 3.10 o posterior y Godot 4.7.2 estándar con aserciones activas. En Windows podés definir la variable de entorno `GODOT` apuntando a `Godot_v4.7.2-stable_win64.exe`. El verificador usa un perfil de juego con nombre temporal y no altera archivos del proyecto.

- **Catálogo y enlaces**: identificadores, referencias cruzadas, tiempos, productos y vínculos locales en todos los `.md`.
- **Ensayos**: comparación por filas de los cuatro CSV regenerados en una carpeta temporal.
- **Servidor D2 SQLite+HTTP+Auth OK**: persistencia SQLite (`server/servidor_d2.py`), idempotencia tras reinicio, último lote con único ganador, `POST /comando`, `GET /salud` (`version: 1.1.0`) y registro/login PBKDF2-SHA256.
- **PRUEBA OK .. GUARDADO OK** (EA-001 a EA-005 / v8): reloj único, disco, grilla 12×12, zoom entero, BFS por puente, 66 registros JSON estrictos y migración `v1..v7 → v8` con firma y respaldo `.bak`.
- **PRODUCCION OK .. CONECTADO OK** (EA-006 a EA-026): producción local completa, franja lateral, 48 h offline, cría, maquinaria, energía/investigación, automatización y economía conectada D2 aislada.
- **VISUAL_MENU OK .. GUIA_RESPALDO_V14 OK**: 39 sprites artesanales, 11 pistas WAV, 6 regiones, eventos y clima, login HTTP, ajustes persistentes, atajos, CI/Docker, registrador Hito 6, guía `1/5..5/5` y restauración `.bak`.
- **LOGROS_RELEASE_V15 OK** (v1.5.0): evaluación determinística de los 10 Logros del Valle (`0/10 → 1/10 → 10/10`), visualización en `PanelAyudaDiario`, y presencia de `README.md` y `tools/empaquetar_release.py`.
- **AMBIENTE_TOAST_V16 OK** (v1.6.0): ciclo de iluminación del día con tecla `L` (`mediodia → atardecer → noche → manana`), toast no intrusivo (`MOUSE_FILTER_IGNORE`), anuncio automático al desbloquear *Primera Espiga* y expiración por delta.
- **JUICE_WEB_V17 OK** (v1.7.0): preset `Web` single-thread (`variant/thread_support=false`), sprite `tractor.png` visible tras usar `surco`, textos flotantes y limpieza por delta, y resumen exacto de regreso offline (`2 h 15 min`, agua, productos y pesos).
- **MAPA_VISUAL_MACOS_V18 OK** (v1.8.0): configuración `import_etc2_astc=true` para macOS universal, mapa interactivo de Argentina con 6 pines clicables en `PanelMapaRegional` y cálculo exacto de patrimonio económico (`$R 414`, `Puestos: 2/5`) en `PanelAyudaDiario`.
