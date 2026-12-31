# Kit de publicación en itch.io — Entre Acequias (v5.1.0)

Todo lo que necesitás para subir **Entre Acequias** a [itch.io](https://itch.io) en menos de 10 minutos, con juego directo en el navegador (HTML5) y descargas de escritorio.

---

## 1. Datos básicos del proyecto en itch.io

- **Title:** `Entre Acequias`
- **Project URL:** `entre-acequias`
- **Short description / Tagline (ES):**
  > Gestión rural argentina 2.5D HD & PBR: sembrá a tu ritmo en el Alto Valle de Río Negro, sin castigos por ausencia.
- **Short description / Tagline (EN):**
  > Cozy Argentine 2.5D HD isometric farming & rural management in Patagonia — real-time progress with zero punishment for taking breaks.
- **Classification:** `Games`
- **Kind of project:** `HTML` *(permite jugar directo en el navegador + adjuntar los ZIP de Windows, Linux y macOS)*
- **Pricing:** `$0 or donate` (Pay what you want)
- **Genre:** `Simulation`
- **Tags (máx. 10):** `farming`, `isometric`, `cozy`, `management`, `argentina`, `relaxing`, `godot`, `singleplayer`, `economy`, `2-5d`

---

## 2. Archivos a subir (Uploads)

1. **Web HTML5 (jugable en navegador):**
   - Subí `builds/EntreAcequias-v5.1.0-Web-itchio.zip` *(generado con `python3 tools/empaquetar_itchio.py --version 5.1.0`)*.
   - Marcá: **✔ This file will be played in the browser**.
   - **Viewport dimensions:** `1280` × `720`.
   - **Frame options:** marcá ✔ *Fullscreen button* y ✔ *Click to start* (desbloquea el audio ambiental estéreo automáticamente en Chrome/Edge/Safari).
   - **SharedArrayBuffer:** **NO hace falta activarlo** (el preset Web es *single-thread*, compatible con todos los navegadores).
2. **Descargas de escritorio (opcionales pero recomendadas):**
   - `EntreAcequias-v5.1.0-Windows.zip` (marcar ✔ Windows)
   - `EntreAcequias-Linux.zip` (desde GitHub Releases · marcar ✔ Linux)
   - `EntreAcequias-macOS.zip` (desde GitHub Releases · marcar ✔ macOS)
3. **Imágenes de portada y capturas:**
   - **Cover image:** `godot_project/portada.webp` (o `docs/media/24-atardecer-volumetric-bloom-v50.png`).
   - **Screenshots:** subí las capturas HD `1280×720` de `docs/media/`:
     - `24-atardecer-volumetric-bloom-v50.png` (Atardecer Volumetric Light + Emissive Bloom)
     - `23-pipeline-25d-pbr-v50.png` (Mediodía 2.5D PBR + Instancing + Reflejos)
     - `25-noche-bloom-faroles-v50.png` (Noche con faroles y PointLight2D)
     - `26-menu-ajustes-remapeo-v50.png` (Menú Showcase + Ajustes 3 canales + Remapeo)
     - `22-dialogo-expresivo-acequia-v48.png` (Diálogos ilustrados expresivos)
     - `21-fauna-hd-arcoiris-v47.png` (5 especies de fauna patagónica HD + arcoíris)

---

## 3. Descripción lista para pegar (ES + EN)

```markdown
## 🌾 Bienvenido a La Vuelta (Alto Valle de Río Negro)

**Entre Acequias** es un juego rural argentino de gestión agropecuaria isométrica en **2.5D HD & PBR**, diseñado para acompañar tu día sin apuros ni mecánicas punitivas.

### ✨ Características principales
- **Arte 2.5D HD & PBR Web-safe:** 50 sprites ilustrados HD con mapas normales y especulares, iluminación direccional y faroles nocturnos, 420 briznas GPU por instancing, reflejos planares en la acequia, Y-Sort real, Emissive Bloom, Volumetric Light y Color Grading fílmico.
- **Personajes y Fauna Articulados a 60 FPS:** 14 rigs 2D con parpadeo real y oficios vivos: tu granjero personalizable, Luz, Malena, Ramiro, Nadia, el perro ovejero Pampa y 5 especies patagónicas (Tero, Hornero, Carpintero, Zorro gris y Choique) sin captura.
- **Progreso real sin estrés:** el agua de la acequia, cultivos, molino, horno, dulcería y bodega avanzan en tiempo real incluso con el juego cerrado. Nunca se pudre la cosecha ni se cobran salarios durante ausencias.
- **Audio Ambiental Estéreo Argentino:** 5 suites de 36 s con ronroco, felt piano, cello, bandoneón y quena, 3 paisajes sonoros (día, noche con grillos y lluvia en chapa), filtro adaptativo y 3 controles independientes (Música / Ambiente / Efectos).
- **Accesibilidad y Controles Completos:** escala de interfaz `100% / 125% / 150%`, `movimiento_reducido`, soporte de Teclado/Mouse + Gamepad (Steam Deck), UI de remapeo de teclas, Planificador «¿Cuándo volvés?» (`P`), Franja lateral (`F`) y Modo Postal PNG (`K`).
- **6 Regiones de Argentina + Economía D2 Aislada:** expandite hacia Pampa, Patagonia, Cuyo, Litoral y Noroeste, y conectate opcionalmente al servidor D2 endurecido (Bolsa, Remates con anti-sniping y Cooperativa).

### ⌨️ Controles rápidos
- **Clic izquierdo:** elegir parcela / caminar / acariciar a Pampa / charlar / avistar fauna.
- **Arrastrar / Rueda / Stick izq:** cámara y zoom entero (`1× / 2× / 3×`).
- **`1` / `2` / `3`:** seleccionar parcela · **`Enter` / `A`:** acción principal / avanzar diálogo.
- **`Q` / `G` (`LB`/`RB`):** girar vista 90° · **`L`:** cambiar luz del día · **`N`:** silenciar · **`K`:** Modo Postal PNG.
- **`P`:** Planificador · **`T`:** Taller · **`M`:** Mapa · **`E`:** Eventos · **`B`:** Bolsa D2 · **`F`:** Franja · **`F1`:** Diario y Logros.
- *Todos los atajos clave pueden remapearse desde Menú → Ajustes.*

---

### 🇬🇧 About Entre Acequias (EN · Menu & HUD Beta)
A cozy Argentine 2.5D HD isometric farming & rural management game set in Patagonia's Alto Valle de Río Negro. Features 2D PBR normal/specular lighting, GPU instancing, planar canal reflections, selective bloom, volumetric sun rays, filmic color grading, 14 skeletal 60 FPS rigs, stereo Argentine folk ambient music, full Gamepad/Steam Deck support, key remapping, and real-time offline progress with zero punishment for taking breaks. *(Note: Spanish AR is 100% complete; English localization is currently Beta for Menu & HUD.)*
```
