# Próximos pasos tras v1.5.0

La edición **v1.5.0** de **Entre Acequias** está completa, verificada (`tests/verify.py` con 20 suites Godot + servidor SQLite/HTTP/Auth + 4 simuladores + catálogo), empaquetada (`builds/EntreAcequias-v1.5.0-Windows.zip` + `.sha256`) y versionada en Git (`main`, tag `v1.5.0`).

Próximas acciones recomendadas en etapa de publicación y pruebas humanas:

1. **Subir a GitHub y disparar CI multiplataforma**:
   - `git remote add origin https://github.com/<tu-usuario>/entre-acequias.git && git push -u origin main --tags` para generar automáticamente los paquetes Windows, Linux y macOS en `.github/workflows/ci-release.yml`.
2. **Prueba observada con 5 jugadores (Hito 6)**:
   - Usar [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) junto con el botón **Exportar Hito 6** (`F1` / `?`).
3. **Despliegue público del Servidor D2**:
   - Seguir [README_DEPLOY.md](server/README_DEPLOY.md) para desplegar `server/Dockerfile` o `servidor_d2.py` con TLS/HTTPS.
