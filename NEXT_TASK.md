# Próximos pasos tras v2.0.0

La edición mayor **v2.0.0** de **Entre Acequias** completa todas las tandas del documento maestro [01-GDD.md](documentation/01-GDD.md) (Tandas A, B, C y D), verificada con **27 suites Godot**, servidor D2 SQLite/HTTP/Auth (con Remates y Contratistas), 4 simuladores económicos CSV y catálogo de 66 registros, empaquetada (`builds/EntreAcequias-v2.0.0-Windows.zip` + `.sha256`) y publicada en GitHub (`main`, tag `v2.0.0`).

Próximas acciones recomendadas en etapa de validación con jugadores y operación:

1. **Prueba observada con 5 jugadores (Hito 6)**:
   - Usar [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) junto con el registrador local (`F1` / `?` → **Exportar Hito 6**) sobre la versión Web o el ejecutable Windows `v2.0.0`.
2. **Despliegue público del Servidor D2**:
   - Desplegar [Dockerfile](server/Dockerfile) siguiendo [README_DEPLOY.md](server/README_DEPLOY.md) con TLS/HTTPS para partidas conectadas entre varios jugadores reales.
3. **Ajuste de balance tras feedback humano**:
   - Revisar telemetría local del Hito 6 y tiempos de sesión antes de ajustar precios o duraciones en `godot_project/data/`.
