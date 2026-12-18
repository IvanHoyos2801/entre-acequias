# Entre Acequias

![Menú Showcase de Entre Acequias](docs/media/01-menu-showcase.png)

**Entre Acequias** es un videojuego rural argentino de gestión agropecuaria en pixel art isométrico (`2:1`), ambientado en **La Vuelta** (Alto Valle de Río Negro) y expandido hacia las seis regiones productivas de Argentina. Desarrollado en **Godot 4.7.2** (GDScript) + **Python 3** estándar (simulaciones económicas, verificación automatizada y servidor D2 aislado con CORS y SQLite).

## Galería oficial (v3.4.0 · Compañero Pampa, Plaza Criolla y Sabores Regionales)

| Pampa, Sauce Llorón y Canteros (Zoom 2×) | Plaza Criolla al atardecer (faroles, fuente y pérgola) |
|---|---|
| ![Pampa y Sauce](docs/media/11-pampa-sauce-v34.png) | ![Plaza Criolla](docs/media/10-plaza-criolla-atardecer-v33.png) |

| Bodega Regional + Visita interactiva con decisiones | Diálogos ilustrados y Dulcería del Valle |
|---|---|
| ![Bodega y Visitas](docs/media/09-bodega-visitas-v32.png) | ![Diálogo y Dulcería](docs/media/07-dialogo-dulceria-v31.png) |

| Mapa fiel de Argentina | Misiones de Estación del Valle |
|---|---|
| ![Mapa](docs/media/07-mapa-argentina.png) | ![Misiones](docs/media/08-misiones-estacion-v31.png) |

## Características principales (v3.6.0 · Paisaje Sonoro Ambiental Estéreo Argentino + Contenido Completo)

- **Música Ambiental Estéreo Argentina y Mezcla Adaptativa (`v3.6.0`)**:
  - **5 suites ambientales argentinas de `36.0 s` (`32 kHz` estéreo)** inspiradas en el folclore acústico minimalista (ronroco de cuerdas dobles estilo Santaolalla, felt piano cálido, cello drone en *Sides*, bandoneón lejano, quena con espacio negativo, efecto Haas, Mid/Side y reverb sedosa de `2–2.6 s`), con **crossfade suave (`1.45 s`)** entre Menú y Estaciones.
  - **3 paisajes sonoros estéreo con micro-geografía** (`amb_valle_dia` con acequia a la derecha, brisa de álamos a la izquierda y **chingolo/hornero**; `amb_valle_noche` con **grillos patagónicos**; `amb_lluvia` con gotas sobre chapa y agua), **filtro `AudioEffectLowPassFilter` adaptativo** por hora/clima, **ducking automático (`-4.5 dB`)** en diálogos y **13 SFX multicapa** en pool de 6 canales.

- **Compañero Pampa, Plaza Criolla, Libro Contable, Feria, Bodega y Decisiones (`v3.1.0` – `v3.4.0`)**:
  - **Perro Ovejero Criollo «Pampa»**: compañero animado en el patio de La Vuelta con pañuelo celeste, clicable para acariciar (`♥ ¡Guau!`, rebote elástico y relato propio) + **Libro Contable acumulado** en `Diario [F1]` (ingresos totales `\$R`, ventas/entregas, cosechas y caricias).
  - **Decoración libre de la chacra (`1×1`, 6 adornos, hasta 24 piezas, reembolso 100% al retirar)**: **Farol criollo** (luz cálida al atardecer/noche), **Banco de plaza**, **Pérgola con parra**, **Fuente de piedra**, **Sauce llorón con mate** y **Cantero floral**, sumando **Belleza ★N**.
  - **Feria Artesanal de Temporada (`Taller → Plaza y Feria`)**: 3 puestos premium (`+31%..+35%`): *Mesa de Pan Casero* (`+\$R 32`), *Canasta de la Dulcería* (`+\$R 50`) y *Caja Regional Federal* (`+\$R 84`).
  - **Diálogos ilustrados con opciones interactivas** (`PanelDialogo` + `SistemaRelatos`): 14 relatos únicos por hitos y estaciones, charlas contextuales a demanda con Luz, Malena, Ramiro y Nadia, y **5 Visitas del Vecindario con decisiones y regalos sin castigos** (`Visita ★` en HUD).
  - **Bodega y Secadero Regional** (`2×2`, `\$R 140`, **Vino Malbec** `\$R 34` con `+1` bono Cuyo y **Yerba Mate** `\$R 28` con `+1` bono Litoral) y **Dulcería Artesanal** (`2×2`, `\$R 110`, **Dulce de Anco** `\$R 22` y **Galletas del Valle** `\$R 16`).
  - **12 Misiones de Estación** (3 por estación, sin vencimiento punitivo), colección en el Diario (`F1`) y **Guardado v15**.

- **Chacra en tiempo real con progreso offline exacto** (`EA-001` a `EA-021`):
  - Grilla isométrica `12×12`, cámara con zoom entero (`1×/2×/3×`), **giro de vista en 90° (`Q`/`G` y `↶`/`↷`)**, seguimiento con doble clic, reubicación gratuita de edificios libres (**Mover**) y protagonista personalizable (nombre, camisa y sombrero) con navegación BFS.
  - Dos/tres parcelas bajo un reloj único en segundos enteros, riego compartido con prioridad, galpón con reservas y venta parcial, 4 cultivos con rotación (`+1`) y trigo de recuperación gratis.
  - Molino compartido (harina y aceite), horno de barro (pan), gallinero `2×2` con postura, delegación en Luz Ferreyra, colas de espera, cría, maquinaria con CV y mantenimiento, energía/investigación y automatización con reservas mínimas.
  - **Franja lateral de escritorio** (`720×120`) con botón **Fijar** (`always_on_top`), **Planificador «¿Cuándo volvés?»** (`P`), **Pedidos rotativos cada 6 h** (`+15%..+30%`) y botón **Repetir** última siembra.
- **El Equipo de la Chacra y Agricultura Avanzada (GDD §14–15 y §18)**:
  - Energía (`4/4`) y descanso real (`30 min` o `20 min` con 1 Pan del horno), tablón con **Malena** (horticultora), **Ramiro** (molinero hornero) y **Nadia** (transportista), felicidad y foto del club.
  - Suelos (`franco`, `arenoso`, `arcilloso`), **Compostera**, **Colmenar** (`+1 girasol`), **Vivero** (semilla seleccionada), ahorro por lluvia, salud vegetal, **Cartel personalizable** y **Libreta de Fauna Silvestre** (`tero`, `hornero`, `choique` sin captura).
- **6 Regiones Productivas de Argentina y 4 Estaciones Australes**:
  - Valle de los Sauces, Pampa húmeda (Tambo Holando en Colonia La Espiga), Patagonia (Puesto La Jarilla), Cuyo (Vista del Parral), Litoral (Puerto Lapacho) y Noroeste (Quebrada del Molle).
  - Ciclo visual y sonoro de las 4 estaciones (`Primavera`, `Verano`, `Otoño`, `Invierno`) con **124 sprites pixel art artesanales con sel-out, hue-shifting y animaciones fluidas** (prado sereno de bajo ruido, camino continuo de tierra con lajas, alameda variada de álamos, monte frutal estacional, acequia y compuerta animadas, casa con parra/mate/bici, **Dulcería Artesanal**, **Bodega Regional**, **perro ovejero Pampa** y **6 adornos de Plaza Criolla**, leña, fardos, bebedero, protagonista y equipo animados con herramientas, fauna patagónica animada, **5 retratos pixel art** en HUD/Taller/Diálogos, **Mapa fiel de Argentina**, **Menú Showcase sobre la chacra viva**, scrim modal, squash & stretch, partículas de juice, transiciones `Tween` y **shaders 2D Web-safe**) y **21 pistas WAV estéreo 32 kHz** (5 suites ambientales de 36 s + 3 paisajes sonoros día/noche/lluvia + 13 SFX multicapa).
- **Eventos del Valle, Clima Dinámico y Cuaderno de Logros**:
  - **Fiesta de la Acequia** (`7 días`, 3 hitos únicos y medalla del valle), **Copa Nacional de Productores** (`24 h` con récord), selector de clima (`Despejado`, `Brisa`, `Lluvia mansa`, `Helada suave`) y **10 Logros del Valle**.
  - **Guía Interactiva 1/5..5/5**, persistencia independiente de ajustes (`100%/125%/150%`, `movimiento_reducido`, volumen), **restauración segura de respaldo `.bak`** y registrador local offline del Hito 6.
- **Economía Conectada D2 (100% aislada del saldo local · `EA-022` a `EA-026`)**:
  - Bolsa con comisión `divmod/20` y **gráfico interactivo de precios (`24h/7d/28d`)**, fletes offline, **Embarque internacional de peras en Puerto Sauzal**, cooperativas por mayores restos, **Remate de hacienda de Puesto La Jarilla** (extensión anti-sniping `+2 min`), **Sede de Cooperativa con doble aprobación**, **Préstamo de maquinaria cooperativa**, **Contratistas rurales (Fletes El Hornero)**, visitas de solo lectura y feria aislada.
  - Servidor Python puro [server/servidor_d2.py](server/servidor_d2.py) con **SQLite**, **CORS Web-ready**, registro/login **PBKDF2-SHA256**, `GET /salud` + botón **`Probar conexión`** en el juego, soporte **TLS/HTTPS**, [render.yaml](render.yaml) (deploy en 1 clic), [server/fly.toml](server/fly.toml) y [server/Dockerfile](server/Dockerfile).

## Jugar ahora, descargas y kit de lanzamiento

- **Versión Web (HTML5 sin instalación)**: https://ivanhoyos2801.github.io/entre-acequias/
- **Servidor D2 público oficial (Bolsa / Remates / Cooperativa)**: https://entre-acequias-d2.onrender.com/salud *(preconfigurado por defecto en el juego)*
- **Descargas de escritorio (Windows / Linux / macOS)**: https://github.com/IvanHoyos2801/entre-acequias/releases/latest
- **Landing Showcase local/estática**: [docs/index.html](docs/index.html)
- **Publicar en itch.io**: [docs/LANZAMIENTO_ITCHIO.md](docs/LANZAMIENTO_ITCHIO.md) + `python3 tools/empaquetar_itchio.py --version 3.6.0`
- **Kit para 5 testers (Hito 6)**: [docs/KIT_TESTERS_HITO6.md](docs/KIT_TESTERS_HITO6.md)
- **Desplegar Servidor D2 en Render / Fly.io**: [server/README_DEPLOY.md](server/README_DEPLOY.md)

## Verificación automatizada

```bash
python3 tests/verify.py
```

Valida los 12 catálogos JSON (`66` registros), todos los enlaces Markdown, los 4 simuladores económicos CSV, el servidor D2 (`SQLite + HTTP + CORS + Auth PBKDF2 + Remates + Contratistas`) y las **46 suites de pruebas en Godot 4.7.2** dentro de un perfil temporal sin modificar el proyecto.

## Servidor D2 y Empaquetado Release

```bash
# Levantar servidor D2 local con SQLite
python3 server/servidor_d2.py --host 127.0.0.1 --port 8765 --db server/servidor_d2.sqlite

# Empaquetar release Windows reproducible + checksum SHA-256
python3 tools/empaquetar_release.py --version 2.2.0
```

## Documentación clave

- [START_HERE.md](START_HERE.md) · [PROJECT_STATUS.md](PROJECT_STATUS.md) · [CHANGELOG.md](CHANGELOG.md) · [TESTING.md](TESTING.md)
- [GDD](documentation/01-GDD.md) · [Arte](documentation/02-Arte.md) · [TDD](documentation/03-TDD.md) · [Economía](documentation/04-Economia.md) · [Roadmap](documentation/05-Roadmap.md) · [Guía Hito 6](documentation/06-Guia-Prueba-Jugadores.md)
- [Despliegue Servidor D2](server/README_DEPLOY.md)
