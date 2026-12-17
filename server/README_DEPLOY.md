# Despliegue del Servidor D2 de Entre Acequias (Web-Ready + CORS + HTTPS)

El servidor [servidor_d2.py](servidor_d2.py) implementa la economía conectada D2 (Bolsa, Fletes, Cooperativas con doble aprobación, Remates con anti-sniping y Contratistas rurales) en Python 3 estándar con **SQLite**, **PBKDF2-SHA256**, **CORS** (compatible con Web HTML5 en GitHub Pages e itch.io) y **TLS opcional**. Nunca importa saldos locales.

## Opción 1 (más rápida y gratis): Render.com en 1 clic

1. Entrá a https://dashboard.render.com → **New** → **Blueprint**.
2. Conectá el repositorio `IvanHoyos2801/entre-acequias` — Render detectará automáticamente [../render.yaml](../render.yaml).
3. Hacé clic en **Apply**. En ~1 minuto te dará una URL pública HTTPS (ej.: `https://entre-acequias-d2.onrender.com`).
4. Verificá abriendo `https://entre-acequias-d2.onrender.com/salud` (debe responder `{"ok": true, "cors": true, ...}`).
5. Dentro del juego: abrí **Bolsa (B)** → **Modo: Remoto HTTP**, pegá tu URL HTTPS y pulsá **Probar conexión**.

> Nota: En el plan gratuito de Render el contenedor se duerme tras 15 min sin uso y usa `/tmp/servidor_d2.sqlite`. Si querés persistencia permanente entre reinicios, agregá un Disk montado en `/data` y cambiá `DB_PATH=/data/servidor_d2.sqlite` (o usá Fly.io abajo).

## Opción 2 (persistencia SQLite en disco en Sudamérica `gru`): Fly.io

```bash
cd server
fly launch --no-deploy --copy-config
fly volumes create ea_d2_data --size 1 --region gru
fly deploy
```

Fly.io provee HTTPS automático con certificado TLS gestionado y monta el volumen SQLite persistente en `/data/servidor_d2.sqlite`.

## Opción 3: Docker local o VPS propio

```bash
docker build -t entre-acequias-d2 ./server
docker run -d --name ea-d2 -p 8765:8765 -v ea_d2_data:/data entre-acequias-d2
curl http://127.0.0.1:8765/salud
```

## Variables de entorno soportadas

| Variable | Defecto | Descripción |
|---|---|---|
| `HOST` | `127.0.0.1` (`0.0.0.0` en Docker) | Interfaz de escucha |
| `PORT` | `8765` | Puerto HTTP/HTTPS |
| `DB_PATH` | memoria (`/data/servidor_d2.sqlite` en Docker) | Ruta del archivo SQLite |
| `CORS_ORIGIN` | `*` | Origen permitido para clientes Web HTML5 |
| `TLS_CERT` / `TLS_KEY` | vacío | Certificados PEM si terminás TLS directo en Python |
