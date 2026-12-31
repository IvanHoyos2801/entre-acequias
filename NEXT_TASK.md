# Próximos pasos tras v5.0.0 (Bloque B + Pipeline Gráfico 2.5D HD & PBR Completado)

**Entre Acequias v5.0.0** cierra por completo el **Bloque B** y eleva el apartado visual a un **Pipeline Gráfico 2.5D HD & PBR Web-Safe**:
- **Gráficos 2.5D HD**: `MultiMeshInstance2D` (420 instancias GPU), `DirectionalLight2D` + `PointLight2D`, 19 `CanvasTexture` PBR 2D (normal + specular), reflejos planares en la acequia, Y-Sort real en `CapaPrimerPlano`, y Post-Process fílmico en `CapaPostProceso` (`layer = 5`, Emissive Bloom + Volumetric Light + Color Grading sin afectar el HUD).
- **Pulido Comercial Bloque B**: `portrait_granjero_hd.png` 100% coherente con el protagonista, `comercial_v4.json` como fuente real única, 3 canales independientes de audio (Música / Ambiente / SFX), `ea_parcela_3` + remapeo anti-colisión + UI de remapeo en Ajustes + foco automático en modales, y etiqueta `English (Beta · Menu/HUD)`.
- **Verificación**: **59/59 suites Godot en verde** (`BLOQUE_B_25D_PBR_V50 OK`).

Próximo paso — **Bloque C (Lanzamiento Público Real)**:
1. Sincronizar `README.md`, `docs/index.html`, `docs/LANZAMIENTO_ITCHIO.md` y galería pública con los números, capturas (`23-pipeline-25d-pbr-v50.png`, `24-atardecer-volumetric-bloom-v50.png`) y prestaciones reales de `v5.0.0` (`REPO-02`).
2. Publicar el release `v5.0.0` en itch.io / GitHub Pages y ejecutar la ronda de pruebas humanas del Hito 6 (`documentation/06-Guia-Prueba-Jugadores.md`).
