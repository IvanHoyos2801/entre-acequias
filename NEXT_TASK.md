# Próximos pasos tras v5.1.0 (Bloques A, B y C Completados · Listo para Lanzamiento Público)

**Entre Acequias v5.1.0** completa los **3 bloques de la Auditoría Integral** (**60/60 suites en verde**):
- **Bloque A (`v4.9.0`)**: Blindaje P0 — 0 solapamientos/desbordes UI (`100%/125%/150%`), colisiones de patio/equipo/props, Servidor D2 endurecido (`ENABLE_DEMO_TOKENS=0`, permisos + *escrow* + rate limit + purga), `ClienteHttpD2` 429/4xx, `ea_mute`/`ea_rotar_obra` y repo limpio.
- **Bloque B (`v5.0.0`)**: Pipeline Gráfico 2.5D HD & PBR (`MultiMeshInstance2D` 420 instancias, `DirectionalLight2D` + `PointLight2D`, 19 `CanvasTexture` PBR Normal+Specular, reflejos planares en acequia, Y-Sort real `CapaPrimerPlano`, Emissive Bloom + Volumetric Light + Color Grading en `CapaPostProceso` `layer = 5`), retrato coherente `ART-01`, `comercial_v4.json` como fuente única, 3 canales de audio independientes, UI de remapeo anti-colisión + `ea_parcela_3` + `grab_focus()` y etiqueta EN Beta.
- **Bloque C (`v5.1.0`)**: Vidriera pública y kit de lanzamiento 100% sincronizados (`README.md`, `docs/index.html`, `docs/LANZAMIENTO_ITCHIO.md`, `docs/KIT_TESTERS_HITO6.md`, `PROJECT_STATUS.md`, galería `23..26-*-v50.png`), validados automáticamente en `tests/verify.py` + Suite #60 (`BLOQUE_C_LANZAMIENTO_V51 OK`).

## Acciones externas recomendadas (humanas)
1. **Subir a itch.io** siguiendo [docs/LANZAMIENTO_ITCHIO.md](docs/LANZAMIENTO_ITCHIO.md) con `builds/EntreAcequias-v5.1.0-Web-itchio.zip` y `builds/EntreAcequias-v5.1.0-Windows.zip` (y los binarios Linux/macOS del GitHub Release `v5.1.0`).
2. **Ronda de 5 testers (Hito 6)**: enviar el mensaje listo en [docs/KIT_TESTERS_HITO6.md](docs/KIT_TESTERS_HITO6.md) y recopilar los informes `hito6_sesion.json` para validar balance real en sesiones humanas.
