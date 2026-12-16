# Próximos pasos tras v2.5.0

La edición **v2.5.0** de **Entre Acequias** completa el **Upgrade Visual Nivel 4 de 5** (shaders 2D Web-safe `luz_valle.gdshader` y `brisa_foliaje.gdshader`, 85 sprites pixel art artesanales, Malena/Ramiro/Nadia visibles y animados en la chacra, 5 retratos pixel art en HUD y `PanelTaller → Equipo` y emblema estacional dinámico), verificada con **34 suites Godot**, empaquetada (`builds/EntreAcequias-v2.5.0-Windows.zip` + `.sha256`) y publicada en GitHub (`main`, tag `v2.5.0`).

Próximas acciones recomendadas:

1. **Upgrade Visual Nivel 5 de 5 (Acabado Showcase Definitivo)**:
   - Menú de inicio sobre la **chacra viva en tiempo real** (cámara suave recorriendo el valle con título ilustrado y tarjeta translúcida de cristal carbón/ámbar), tarjetas ilustradas con sprites/íconos en el Cuaderno de Logros y la Libreta de Fauna, transiciones suaves (`Tween`) al abrir/cerrar paneles (respetando `movimiento_reducido`) y toque final de micro-feedback visual al cosechar/vender/construir.
2. **Prueba observada con 5 jugadores (Hito 6)** y despliegue público del Servidor D2 con [Dockerfile](server/Dockerfile).
