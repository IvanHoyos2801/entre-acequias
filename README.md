# Entre Acequias

![Atardecer 2.5D HD con Volumetric Light, Emissive Bloom y PBR en Entre Acequias](docs/media/24-atardecer-volumetric-bloom-v50.png)

**Entre Acequias** es un videojuego rural argentino de gestión agropecuaria isométrica (`2:1`) con **pipeline gráfico 2.5D HD & PBR Web-safe**, ambientado en **La Vuelta** (Alto Valle de Río Negro) y expandido hacia las seis regiones productivas de Argentina. Desarrollado en **Godot 4.7.2** (GDScript) + **Python 3** estándar (simulaciones económicas, verificación automatizada de **60 suites** y servidor cooperativo D2 endurecido con SQLite WAL, CORS y PBKDF2-SHA256).

## Galería oficial (v5.1.0 · Pipeline 2.5D HD & PBR + Lanzamiento Comercial)

| Mediodía 2.5D PBR + Instancing GPU + Reflejos en Acequia | Atardecer con Volumetric Light, Emissive Bloom y Color Grading |
|---|---|
| ![Mediodía 2.5D PBR](docs/media/23-pipeline-25d-pbr-v50.png) | ![Atardecer Volumetric Bloom](docs/media/24-atardecer-volumetric-bloom-v50.png) |

| Noche con PointLight2D, Bloom en faroles y reflejos en agua | Menú Showcase + Ajustes (3 canales de audio y remapeo de teclas) |
|---|---|
| ![Noche Bloom Faroles](docs/media/25-noche-bloom-faroles-v50.png) | ![Menú y Ajustes](docs/media/26-menu-ajustes-remapeo-v50.png) |

| Diálogos expresivos ilustrados y Acequia estacional viva | Fauna Patagónica HD articulada (5 especies) y Arcoíris |
|---|---|
| ![Diálogos expresivos](docs/media/22-dialogo-expresivo-acequia-v48.png) | ![Fauna HD y Arcoíris](docs/media/21-fauna-hd-arcoiris-v47.png) |

## Características principales (v5.1.0 · Bloques A, B y C Comerciales)

- **Pipeline Gráfico 2.5D HD & PBR Web-safe (`v5.0.0`)**:
  - **50 sprites HD ilustrados** + **38 mapas PBR 2D** (`19` pares `*_n.png` normal tangente + `*_s.png` especular en `CanvasTexture`), iluminados por `SolValle` (`DirectionalLight2D`) y `LuzFarolValle` (`PointLight2D` al atardecer y noche).
  - **Procedural Instancing GPU (`MultiMeshInstance2D`)**: `420` ramilletes de prado patagónico animados por `INSTANCE_CUSTOM` en 1 solo draw call.
  - **Reflejos planares** invertidos y ondulantes en la acequia + **Y-Sort 2.5D real** (`CapaPrimerPlano`, `z_index = 6 > 5`) para oclusión natural detrás de edificios, álamos, cartel y adornos.
  - **Post-Process fílmico en `CapaPostProceso` (`layer = 5`, debajo del HUD `layer = 10`)**: Emissive Bloom selectivo, Volumetric Light (god-rays radiales) y Color Grading (Lift-Gamma-Gain, temperatura, saturación, contraste y viñeta), 100% respetuoso de `movimiento_reducido`.
  - **14 rigs esqueletales 2D articulados a 60 FPS (`94` capas PNG)** con Blend Tree suave y parpadeo real (`head_blink`): protagonista en 4 direcciones con retrato HUD 100% coherente, Luz, Malena, Ramiro, Nadia, Pampa y 5 especies de fauna patagónica (Tero, Hornero, Carpintero, Zorro gris y Choique).
- **Paisaje Sonoro Ambiental Estéreo Argentino (`3 canales independientes`)**:
  - **5 suites ambientales argentinas de `36.0 s` (`OGG Vorbis` estéreo)** inspiradas en el folclore acústico minimalista (ronroco de cuerdas dobles, felt piano, cello drone, bandoneón y quena) con crossfade suave (`1.45 s`).
  - **3 paisajes sonoros estéreo** (`amb_valle_dia`, `amb_valle_noche` con grillos patagónicos y `amb_lluvia`), `AudioEffectLowPassFilter` adaptativo por hora/clima, ducking automático (`-4.5 dB`) en diálogos, **13 SFX multicapa WAV** y **3 canales independientes** (Música / Ambiente / Efectos) en Ajustes.
- **Accesibilidad, Controles y Estándar Comercial (`v4.0.0` – `v5.0.0`)**:
  - **UI sin solapamientos ni desbordes en `100%`, `125%` y `150%`** con `ScrollContainer` en todos los modales y foco automático (`grab_focus()`).
  - **Teclado/Mouse + Gamepad (Steam Deck)** sobre `InputMap` (`23` acciones `ea_*`, incluyendo `1/2/3`, `N` silencio, `K` Modo Postal PNG, `R` rotar obra, `Q/G` girar cámara 90°), **UI de remapeo interactivo de teclas con resolución anti-colisión** y botón `Restaurar controles` en Ajustes.
  - **Español (AR) 100%** + selector **English (`Beta · Menu/HUD`)** en vivo con persistencia independiente en `user://ajustes_usuario.cfg`.
- **Chacra Viva, Relatos, 6 Regiones y Progreso Offline Exacto**:
  - Reloj único en segundos enteros con progreso offline real sin castigos ni putrefacción, Planificador «¿Cuándo volvés?» (`P`), Franja lateral de escritorio `720×120` con `Fijar`, **Modo Postal PNG** (`K`) y ciclo de estaciones manual o automático (**Guardado v16** con respaldo `.bak`).
  - 4 cultivos con rotación (`+1`), molino compartido, horno de barro, gallinero + cría, **Dulcería Artesanal** (`Dulce de Anco`, `Galletas`), **Bodega Regional** (`Vino Malbec +1 Cuyo`, `Yerba Mate +1 Litoral`), maquinaria con CV, agroecología (compostera, colmenar, vivero), **Plaza Criolla** (6 adornos `1×1` con reembolso 100%), **Feria Artesanal** (`+31%..+35%`), **Pampa**, **Libro Contable**, **10 Logros**, **14 relatos**, **5 visitas con decisiones** y **12 misiones de estación** alimentados desde `data/comercial_v4.json`.
- **Economía Conectada D2 Endurecida (100% aislada del saldo local)**:
  - Bolsa con comisión `divmod/20` y gráfico `24h/7d/28d`, Puerto Sauzal, Cooperativas, Remates con *escrow* real y anti-sniping `+2 min`, Contratistas rurales y botón GDPR `Eliminar cuenta D2`.
  - [server/servidor_d2.py](server/servidor_d2.py) en Python estándar con SQLite `WAL`, PBKDF2-SHA256, rate limit `HTTP 429` con purga automática, `ENABLE_DEMO_TOKENS=0` + `TRUST_PROXY=1` en [render.yaml](render.yaml), CORS multi-origen y soporte TLS/Docker.

## Jugar ahora, descargas y kit de lanzamiento

- **Versión Web (HTML5 sin instalación)**: https://ivanhoyos2801.github.io/entre-acequias/
- **Servidor D2 público oficial (Bolsa / Remates / Cooperativa)**: https://entre-acequias-d2.onrender.com/salud *(preconfigurado por defecto en el juego)*
- **Descargas de escritorio (Windows / Linux / macOS)**: https://github.com/IvanHoyos2801/entre-acequias/releases/latest
- **Landing Showcase local/estática**: [docs/index.html](docs/index.html)
- **Publicar en itch.io**: [docs/LANZAMIENTO_ITCHIO.md](docs/LANZAMIENTO_ITCHIO.md) + `python3 tools/empaquetar_itchio.py --version 5.1.0`
- **Kit para 5 testers (Hito 6)**: [docs/KIT_TESTERS_HITO6.md](docs/KIT_TESTERS_HITO6.md)
- **Desplegar Servidor D2 en Render / Fly.io**: [server/README_DEPLOY.md](server/README_DEPLOY.md)

## Verificación automatizada

```bash
python3 tests/verify.py
```

Valida los 12 catálogos JSON (`66` registros), todos los enlaces Markdown, los 4 simuladores económicos CSV, el servidor D2 (`SQLite WAL + HTTP + CORS + Auth PBKDF2 + Escrow/Permisos + Rate Limit`) y las **60 suites de pruebas en Godot 4.7.2** dentro de un perfil temporal sin modificar el proyecto.

## Servidor D2 y Empaquetado Release

```bash
# Levantar servidor D2 local con SQLite
python3 server/servidor_d2.py --host 127.0.0.1 --port 8765 --db server/servidor_d2.sqlite

# Empaquetar release Windows reproducible + checksum SHA-256
python3 tools/empaquetar_release.py --version 5.1.0

# Empaquetar build Web HTML5 para itch.io + checksum SHA-256
python3 tools/empaquetar_itchio.py --version 5.1.0
```

## Documentación clave

- [START_HERE.md](START_HERE.md) · [PROJECT_STATUS.md](PROJECT_STATUS.md) · [CHANGELOG.md](CHANGELOG.md) · [TESTING.md](TESTING.md)
- [GDD](documentation/01-GDD.md) · [Arte](documentation/02-Arte.md) · [TDD](documentation/03-TDD.md) · [Economía](documentation/04-Economia.md) · [Roadmap](documentation/05-Roadmap.md) · [Guía Hito 6](documentation/06-Guia-Prueba-Jugadores.md)
- [Despliegue Servidor D2](server/README_DEPLOY.md)
