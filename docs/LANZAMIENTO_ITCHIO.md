# Kit de publicación en itch.io — Entre Acequias (v3.3.0)

Todo lo que necesitás para subir **Entre Acequias** a [itch.io](https://itch.io) en menos de 10 minutos, con juego directo en el navegador (HTML5) y descargas de escritorio.

---

## 1. Datos básicos del proyecto en itch.io

- **Title:** `Entre Acequias`
- **Project URL:** `entre-acequias`
- **Short description / Tagline (ES):**
  > Gestión rural argentina en pixel art isométrico: sembrá a tu ritmo en el Alto Valle de Río Negro, sin castigos por ausencia.
- **Short description / Tagline (EN):**
  > Cozy Argentine isometric pixel-art farming & rural management in Patagonia — real-time progress with zero punishment for taking breaks.
- **Classification:** `Games`
- **Kind of project:** `HTML` *(permite jugar directo en el navegador + adjuntar los ZIP de Windows, Linux y macOS)*
- **Pricing:** `$0 or donate` (Pay what you want)
- **Genre:** `Simulation`
- **Tags (máx. 10):** `farming`, `pixel-art`, `isometric`, `cozy`, `management`, `argentina`, `relaxing`, `godot`, `singleplayer`, `economy`

---

## 2. Archivos a subir (Uploads)

1. **Web HTML5 (jugable en navegador):**
   - Subí `builds/EntreAcequias-v3.3.0-Web-itchio.zip` *(generado con `python3 tools/empaquetar_itchio.py --version 3.3.0`)*.
   - Marcá: **✔ This file will be played in the browser**.
   - **Viewport dimensions:** `1280` × `720`.
   - **Frame options:** marcá ✔ *Fullscreen button* y ✔ *Click to start* (desbloquea el audio criollo automáticamente en Chrome/Edge/Safari).
   - **SharedArrayBuffer:** **NO hace falta activarlo** (nuestro preset Web es *single-thread*, compatible con todos los navegadores!).
2. **Descargas de escritorio (opcionales pero recomendadas):**
   - `EntreAcequias-Windows.zip` (marcar ✔ Windows)
   - `EntreAcequias-Linux.zip` (marcar ✔ Linux)
   - `EntreAcequias-macOS.zip` (marcar ✔ macOS)
3. **Imágenes de portada y capturas:**
   - **Cover image:** `godot_project/portada.png` (o `docs/media/01-menu-showcase.png`).
   - **Screenshots:** subí las imágenes de `docs/media/` (incluyendo `07-dialogo-dulceria-v31.png`, `09-bodega-visitas-v32.png` y `10-plaza-criolla-atardecer-v33.png`).

---

## 3. Descripción lista para pegar (ES + EN)

```markdown
## 🌾 Bienvenido a La Vuelta (Alto Valle de Río Negro)

**Entre Acequias** es un juego rural argentino de gestión agropecuaria en pixel art isométrico diseñado para acompañar tu día sin apuros ni mecánicas punitivas.

### ✨ Características principales
- **Progreso real sin estrés:** el agua de la acequia, tus cultivos, el molino y el horno avanzan en tiempo real incluso con el juego cerrado. Nunca se pudre la cosecha ni se cobran sueldos durante ausencias.
- **Identidad del Alto Valle:** casa con parra de uvas y mate, monte frutal estacional (manzanos en flor, fruta, otoño dorado e invierno con rocío), juncos en la acequia, bardas patagónicas y guitarra criolla en las 4 estaciones australes.
- **Planificador «¿Cuándo volvés?» y Franja de escritorio:** elegí cultivos según cuánto tiempo te vas (`15 min`, `2 h`, `8 h`, `Mañana`) o minimizá el juego a una franja compacta `720×120` mientras trabajás.
- **Tu equipo con rostro propio:** trabajá junto a **Luz Ferreyra**, **Malena**, **Ramiro** y **Nadia**, cada uno con su retrato pixel art, oficio, energía y descanso con pan de horno de barro.
- **6 Regiones de Argentina + Fauna Silvestre:** expandite hacia Pampa húmeda, Patagonia, Cuyo, Litoral y Noroeste, y completá tu libreta de avistamientos (tero, hornero y choique, sin captura).
- **Economía Conectada D2 (opcional y aislada):** Bolsa de precios con gráfico interactivo, remates de hacienda con anti-sniping y cooperativas con doble aprobación.

### ⌨️ Controles rápidos
- **Clic izquierdo:** elegir parcela / mover protagonista / inspeccionar edificios y fauna.
- **Arrastrar / Rueda:** mover cámara y zoom entero (`1× / 2× / 3×`).
- **`Q` / `G`:** girar vista 90° · **`L`:** cambiar luz del día (Mañana / Mediodía / Atardecer / Noche).
- **`P`:** Planificador · **`T`:** Taller y Equipo · **`M`:** Mapa · **`B`:** Bolsa D2 · **`F`:** Franja · **`F1`:** Logros y Diario.

---

### 🇬🇧 About Entre Acequias (EN)
A cozy Argentine isometric pixel-art farming & rural management game set in Patagonia's Alto Valle de Río Negro. Grow wheat, peas, sunflowers and pumpkins, bake bread in a clay oven, manage shared irrigation water, hire local helpers with hand-crafted pixel portraits, and expand across 6 Argentine regions — all in real time with zero punishment for taking breaks.
```
