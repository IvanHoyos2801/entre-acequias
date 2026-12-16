# Próximos pasos tras v2.1.0

La edición **v2.1.0** de **Entre Acequias** completa el diseño del GDD ([01-GDD.md](documentation/01-GDD.md)) más los 4 bloques de pulido de producto (47 sprites pixel art artesanales, 13 pistas WAV, pedidos rotativos cada 6 h, giro de cámara 90°, reubicación gratuita de edificios, embarque internacional de peras, préstamo de maquinaria cooperativa y gráfico de precios de la Bolsa), verificada con **30 suites Godot**, empaquetada (`builds/EntreAcequias-v2.1.0-Windows.zip` + `.sha256`) y publicada en GitHub (`main`, tag `v2.1.0`).

Próximas acciones recomendadas:

1. **Prueba observada con 5 jugadores (Hito 6)**:
   - Ejecutar la sesión usando [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) y recopilar los informes con `F1` / `?` → **Exportar Hito 6**.
2. **Despliegue público del Servidor D2**:
   - Subir [Dockerfile](server/Dockerfile) a Fly.io / Railway / Render siguiendo [README_DEPLOY.md](server/README_DEPLOY.md) con TLS/HTTPS.
3. **Ajustes de balance basados en pruebas reales**:
   - Calibrar tiempos y recompensas en `godot_project/data/` únicamente con datos medidos en el Hito 6.
