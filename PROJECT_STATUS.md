# Estado de entrega

Paquete 1.1 · Diseño 1.0 · Código **Versión 5.1.0 (Bloque C · Lanzamiento Público Real, Vidriera Comercial Sincronizada + Pipeline 2.5D HD & PBR + Blindaje P0/P1/P2 · 60 suites Godot)**.

## Alcance completado hasta v5.1.0

- **Pipeline Gráfico 2.5D HD & PBR Web-safe (`v4.2.0` – `v5.0.0`)**:
  - **50 sprites HD ilustrados** + **38 mapas PBR 2D** (`19` pares `*_n.png` normal tangente + `*_s.png` especular en `CanvasTexture`), iluminados con `DirectionalLight2D` (`SolValle`) y `PointLight2D` (`LuzFarolValle`).
  - **Procedural Instancing GPU** (`MultiMeshInstance2D` · 420 briznas), **reflejos planares** en la acequia, **Y-Sort 2.5D real** (`CapaPrimerPlano`, `z_index = 6 > 5`) y **Post-Process fílmico** en `CapaPostProceso` (`layer = 5`, debajo de `Interfaz` `layer = 10`: Emissive Bloom + Volumetric Light + Color Grading).
  - **14 rigs esqueletales 2D a 60 FPS (`94` capas PNG)** con Blend Tree continuo y parpadeo real (`head_blink`): protagonista en 4 direcciones (con retrato HUD 100% coherente), Luz, Malena, Ramiro, Nadia, Pampa y 5 especies de fauna patagónica (Tero, Hornero, Carpintero, Zorro gris y Choique).
- **Audio Ambiental Estéreo Argentino (`v3.5.0` – `v5.0.0`)**:
  - **5 suites ambientales OGG Vorbis de 36 s** + **3 paisajes sonoros estéreo OGG** (día, noche con grillos, lluvia) + **13 SFX multicapa WAV** + `AudioEffectLowPassFilter` adaptativo + ducking (`-4.5 dB`) + **3 canales independientes** (Música / Ambiente / Efectos) con persistencia en `user://ajustes_usuario.cfg`.
- **MVP Local, Ampliación, 6 Regiones, Relatos y Plaza Criolla (`EA-001` a `EA-021` + `v2.0` – `v5.0`)**:
  - Grilla isométrica `12×12`, cámara entera (`1×/2×/3×`), giro 90°, protagonista BFS, catálogo JSON validado (`66` registros) + `data/comercial_v4.json` conectado como fuente única viva, **Guardado v16** (`v1..v15 → v16`) con respaldo `.bak`.
  - 2/3 parcelas bajo reloj único en segundos enteros, 4 cultivos con rotación, molino, horno, gallinero + cría, Dulcería Artesanal, Bodega Regional, maquinaria con CV, agroecología, automatización, Planificador `P`, Franja `720×120`, Modo Postal PNG `K`, 6 regiones, 10 logros, 14 relatos, 5 visitas con decisiones, 12 misiones, Pampa, Libro Contable y 6 adornos de Plaza Criolla.
- **Accesibilidad, Controles y Blindaje Comercial (`v4.0.0`, `v4.9.0`, `v5.0.0`)**:
  - **0 solapamientos ni desbordes UI** en `100%/125%/150%` con `ScrollContainer` en todos los modales y `grab_focus()` automático.
  - Teclado/Mouse + Gamepad (Steam Deck) sobre `23` acciones `ea_*`, UI interactiva de remapeo anti-colisión + `Restaurar controles`, Español (AR) 100% + English (`Beta · Menu/HUD`).
- **Economía Conectada D2 Endurecida (`EA-022` a `EA-026` + `v4.9.0`)**:
  - [server/servidor_d2.py](server/servidor_d2.py) con SQLite `WAL`, PBKDF2-SHA256, `ENABLE_DEMO_TOKENS=0` y `TRUST_PROXY=1` en [render.yaml](render.yaml), permisos y *escrow* real en remates/contratistas, rate limit `HTTP 429` con purga automática, `eliminar_cuenta` GDPR y `ClienteHttpD2` con manejo real de `429/4xx`.
- **Vidriera Pública y Distribución (`v5.1.0`)**:
  - [README.md](README.md), [docs/index.html](docs/index.html), [docs/LANZAMIENTO_ITCHIO.md](docs/LANZAMIENTO_ITCHIO.md) y [docs/KIT_TESTERS_HITO6.md](docs/KIT_TESTERS_HITO6.md) 100% sincronizados con `v5.1.0` y galería HD/PBR (`docs/media/21..26-*.png`).
  - CI/CD multiplataforma en `.github/workflows/ci-release.yml` (verificación 60 suites + GitHub Pages HTML5 + Releases Windows/Linux/macOS) y builds reproducibles locales con `tools/empaquetar_release.py` y `tools/empaquetar_itchio.py`.

## Limitaciones vigentes

- La ejecución presencial/observada del Hito 6 con 5 jugadores reales ([06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md)) requiere sesión humana manual.
- La localización al inglés cubre Menú, HUD, Pestañas de Taller y Guía (`Beta · Menu/HUD`); los 14 relatos literarios del Alto Valle y charlas siguen en Español (AR).
