# Próximos pasos tras v2.6.0 (Edición Showcase · Nivel 5 de 5)

La edición **v2.6.0** de **Entre Acequias** completa los **5 niveles de upgrade visual** sobre el GDD completo (**91 sprites pixel art artesanales**, shaders 2D Web-safe de haces solares y viñeta, Menú Showcase sobre la chacra viva con paneo panorámico y escudo oficial, vitrina ilustrada de logros y tarjetas de fauna, equipo animado con retratos pixel art, partículas de juice y transiciones suaves `Tween`), verificada con **35 suites Godot**, empaquetada (`builds/EntreAcequias-v2.6.0-Windows.zip` + `.sha256`) y publicada en GitHub (`main`, tag `v2.6.0`).

Próximas acciones recomendadas para lanzamiento público:

1. **Prueba observada con 5 jugadores reales (Hito 6)**:
   - Ejecutar la sesión siguiendo [06-Guia-Prueba-Jugadores.md](documentation/06-Guia-Prueba-Jugadores.md) y recopilar los informes con `F1` / `?` → **Exportar Hito 6**.
2. **Despliegue público del Servidor D2**:
   - Publicar [Dockerfile](server/Dockerfile) en Fly.io / Railway / Render con TLS/HTTPS siguiendo [README_DEPLOY.md](server/README_DEPLOY.md) para habilitar Bolsa, Remates y Cooperativa en línea para todos los jugadores.
3. **Ajustes finos de balance y distribución (itch.io / Steam / Web)**:
   - Calibrar tiempos y recompensas en `godot_project/data/` únicamente con datos medidos en las pruebas con jugadores.
