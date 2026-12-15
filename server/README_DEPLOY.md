# Despliegue del Servidor D2 de Entre Acequias (v1.2.0)

`server/servidor_d2.py` no requiere dependencias externas (`pip`): usa únicamente la biblioteca estándar de Python (`sqlite3`, `http.server`, `hashlib`, `hmac`, `ssl`).

## 1. Ejecución local / LAN

```bash
python3 server/servidor_d2.py --host 127.0.0.1 --port 8765 --db server/servidor_d2.sqlite
```

Verificación de salud:

```bash
curl http://127.0.0.1:8765/salud
```

## 2. Ejecución con Docker

```bash
docker build -t entre-acequias-d2 ./server
docker run -d --name ea-d2 -p 8765:8765 -v ea_d2_data:/data entre-acequias-d2
```

## 3. Producción con HTTPS / TLS nativo

```bash
python3 server/servidor_d2.py \
  --host 0.0.0.0 \
  --port 8443 \
  --db /var/lib/entre-acequias/servidor_d2.sqlite \
  --cert /etc/letsencrypt/live/tu-dominio/fullchain.pem \
  --key /etc/letsencrypt/live/tu-dominio/privkey.pem
```

En el cliente (`EntreAcequias.exe`), abrir **Bolsa D2 → Modo: HTTP**, ingresar `https://tu-dominio:8443`, crear cuenta o iniciar sesión y pulsar **Sincronizar**. El saldo del servidor se mantiene 100% separado de la partida local.
