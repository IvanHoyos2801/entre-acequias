# Estado de entrega

Paquete 1.1 · Diseño 1.0 · Código **Versión 1.4.0 (Guía Interactiva 1/5..5/5 + Restauración Segura de Respaldo .bak + 11 Audios WAV + Arte Artesanal + Hito 6 + CI/Docker)**.

## Alcance completado en v1.4.0

- **MVP Local y Ampliación (EA-001 a EA-021)**: Grilla isométrica 12×12, cámara entera y protagonista BFS, catálogo JSON validado (66 registros), guardado versionado v8 (`v1..v7 → v8`), dos/tres parcelas bajo reloj único, riego con prioridad, inventario/venta parcial, cuatro cultivos con rotación, molino, horno, gallinero, Luz en ambas parcelas, cría, maquinaria con CV, investigación/energía, automatización y franja lateral `720×120` con botón `Fijar`.
- **Economía Conectada D2 + Servidor SQLite/Auth/TLS + Docker (`CONECTADO OK`, `Servidor D2 SQLite+HTTP+Auth OK`)**:
  - `ServicioConectado` + `server/servidor_d2.py` (SQLite, PBKDF2-SHA256 salteado, `GET /salud`, TLS `--cert`/`--key`), [Dockerfile](server/Dockerfile) y [README_DEPLOY.md](server/README_DEPLOY.md).
  - `PanelConectado` con selector `Modo: Local / Modo: HTTP`, URL editable y barra de registro/ingreso con saldo 100% aislado del local.
- **6 Regiones Productivas + Eventos del Valle y Clima (`REGIONAL_V05 OK`, `EVENTOS_V11 OK`)**:
  - Valle de los Sauces, Pampa húmeda (Tambo Holando), Patagonia (La Jarilla), Cuyo (Vista del Parral), Litoral (Puerto Lapacho) y Noroeste (Quebrada del Molle).
  - Eventos oficiales de `events.json` (**Fiesta de la Acequia** 7 días y **Copa Nacional de Productores** 24 h) y selector de clima visual del valle.
- **Experiencia de Jugador, Arte Artesanal y Audio v1.4.0 (`VISUAL_MENU OK`, `EXPANSION OK`, `RELEASE_V10 OK`, `PULIDO_V12 OK`, `ARTE_HITO6_V13 OK`, `GUIA_RESPALDO_V14 OK`)**:
  - **Guía Interactiva contextual** (`Guía 1/5 .. 5/5`) en `inicio.gd`: acompaña sin interrumpir los 5 primeros hitos reales de la chacra y se oculta automáticamente al abrir modales o con el botón `✕`.
  - **Restauración segura de respaldo (`.bak`)** (`Guardado.restaurar_respaldo()` + botón `Restaurar respaldo (.bak)` con doble confirmación en `MenuInicio → Ajustes`), validando integridad/checksum antes de sobrescribir.
  - **11 pistas WAV** (`tools/generar_audio.py` + `AudioValle`): 4 músicas estacionales de guitarra criolla + acequia + 6 SFX (`sembrar`, `moneda`, `construir`, `clic`, `agua`, `exito`).
  - **39 sprites PNG artesanales**, **registrador local Hito 6** (`user://hito6_sesion.json`), **persistencia de ajustes** (`user://ajustes_usuario.cfg`), atajos de teclado globales, ícono oficial, `.gitignore` limpio, workflow CI/CD multiplataforma (`.github/workflows/ci-release.yml`) y paquete distribuible `builds/EntreAcequias-v1.4.0-Windows.zip`.

## Limitaciones vigentes

- La ejecución presencial/observada del Hito 6 con 5 jugadores reales ([06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md)) requiere sesión humana manual.
- Los binarios Linux y macOS quedan automatizados vía `.github/workflows/ci-release.yml` en GitHub Actions.
