# Estado de entrega

Paquete 1.1 · Diseño 1.0 · Código **Versión 4.3.0 (Edición Arte HD Completo · 33 Sprites HD Ilustrados —Todos los Edificios Heroicos, Horno Encendido, Torre del Molino + Rueda Multipala 12 Palas, Tractor Surco 65, Colmenar, 5 Retratos 160×160, Protagonista en 4 Direcciones, Equipo Completo Cuerpo Entero y Pampa HD + 8 Árboles Estacionales— + 144 Sprites Base Multi-Frame + Filtrado Sedoso LINEAR y Animaciones Procedurales Fluidas · 51 suites Godot)**.

## Alcance completado en v1.5.0

- **MVP Local y Ampliación (EA-001 a EA-021)**: Grilla isométrica 12×12, cámara entera y protagonista BFS, catálogo JSON validado (66 registros), guardado versionado v8 (`v1..v7 → v8`) con restauración segura `.bak`, dos/tres parcelas bajo reloj único, riego con prioridad, inventario/venta parcial, cuatro cultivos con rotación, molino, horno, gallinero, Luz en ambas parcelas, cría, maquinaria con CV, investigación/energía, automatización y franja lateral `720×120` con botón `Fijar`.
- **Economía Conectada D2 + Servidor SQLite/Auth/TLS + Docker (`CONECTADO OK`, `Servidor D2 SQLite+HTTP+Auth OK`)**:
  - `ServicioConectado` + `server/servidor_d2.py` (SQLite, PBKDF2-SHA256 salteado, `GET /salud`, TLS `--cert`/`--key`), [Dockerfile](server/Dockerfile) y [README_DEPLOY.md](server/README_DEPLOY.md).
  - `PanelConectado` con selector `Modo: Local / Modo: HTTP`, URL editable y barra de registro/ingreso con saldo 100% aislado del local.
- **6 Regiones Productivas + Eventos del Valle y Clima (`REGIONAL_V05 OK`, `EVENTOS_V11 OK`)**:
  - Valle de los Sauces, Pampa húmeda (Tambo Holando), Patagonia (La Jarilla), Cuyo (Vista del Parral), Litoral (Puerto Lapacho) y Noroeste (Quebrada del Molle).
  - Eventos oficiales de `events.json` (**Fiesta de la Acequia** 7 días y **Copa Nacional de Productores** 24 h) y selector de clima visual del valle.
- **Experiencia de Jugador, Arte, Audio y Publicación v1.5.0 (`VISUAL_MENU OK` .. `LOGROS_RELEASE_V15 OK`)**:
  - **Cuaderno de 10 Logros del Valle** (`scripts/systems/logros_valle.gd`) determinísticos e integrados en `PanelAyudaDiario` (`F1` o `?`).
  - **Guía Interactiva 1/5..5/5**, **restauración segura `.bak`**, **persistencia de ajustes** (`user://ajustes_usuario.cfg`), **registrador local Hito 6** (`user://hito6_sesion.json`), **39 sprites PNG artesanales**, **11 pistas WAV** y atajos globales.
  - **Repositorio Git inicializado** en `main` con `.gitignore`, `.gitattributes`, [README.md](README.md), workflow CI/CD multiplataforma (`.github/workflows/ci-release.yml`) y empaquetador reproducible `tools/empaquetar_release.py` generando `builds/EntreAcequias-v1.5.0-Windows.zip` + `.sha256`.

## Limitaciones vigentes

- La ejecución presencial/observada del Hito 6 con 5 jugadores reales ([06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md)) requiere sesión humana manual.
- Los binarios Linux y macOS quedan automatizados vía `.github/workflows/ci-release.yml` en GitHub Actions al subir un tag `v*`.
