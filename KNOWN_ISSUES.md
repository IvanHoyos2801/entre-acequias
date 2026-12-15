# Riesgos abiertos

- La prueba observada de comprensión con cinco participantes reales (Hito 6 del Roadmap, protocolo listo en [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) y telemetría local exportable en `user://hito6_sesion.json`) requiere sesión presencial con jugadores humanos antes de abrir servidores públicos.
- El servidor `server/servidor_d2.py` incluye SQLite, autenticación PBKDF2-SHA256, `/salud`, TLS (`--cert`/`--key`) y [Dockerfile](server/Dockerfile); para cientos de usuarios simultáneos en producción conviene migrar la capa de persistencia a PostgreSQL detrás de un balanceador.
- Las 9 pistas WAV actuales son sintetizadas en Python; pueden sustituirse directamente por grabaciones de estudio en `godot_project/assets/audio/` conservando los mismos nombres.
- Los binarios Linux y macOS quedan configurados en `export_presets.cfg` y `.github/workflows/ci-release.yml` para generarse automáticamente en GitHub Actions.
- Los ensayos económicos no miden demanda real de jugadores y la ubicación de rutas del mapa regional es orientativa.
