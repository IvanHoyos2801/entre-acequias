# Próximos pasos tras v1.4.0

La edición **v1.4.0** de **Entre Acequias** está completa, verificada (`tests/verify.py` con 19 suites Godot + servidor SQLite/HTTP/Auth + 4 simuladores + catálogo) y empaquetada en `builds/EntreAcequias-v1.4.0-Windows.zip`.

Próximas acciones recomendadas en etapa de publicación y pruebas humanas:

1. **Prueba observada con 5 jugadores (Hito 6)**:
   - Usar [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) con `builds/EntreAcequias-v1.4.0-Windows.zip` y el botón **Exportar Hito 6** (`F1` / `?`).
2. **Publicación en GitHub y disparo de CI multiplataforma**:
   - Subir el repositorio a GitHub (`.gitignore` ya configurado) y crear el tag `v1.4.0` para disparar `.github/workflows/ci-release.yml` (Windows, Linux y macOS).
3. **Despliegue en servidor público del Servidor D2**:
   - Seguir [README_DEPLOY.md](server/README_DEPLOY.md) para desplegar `server/Dockerfile` o `servidor_d2.py` con TLS/HTTPS.
