# Próximos pasos tras v4.1.0 (Edición Postal del Valle y Vida Viva · Bloques P0 + P1 + P2 Completos)

**Entre Acequias v4.1.0** completa íntegramente los bloques **P0, P1 y P2** de la auditoría comercial con **49 suites Godot en verde** (`P0_COMERCIAL_V37 OK`, `P1_COMERCIAL_V40 OK`, `P2_POSTAL_VIDA_V41 OK`), **129 sprites PNG HD**, **21 pistas de audio optimizadas** (8 OGG Vorbis + 13 SFX WAV, `.pck` de `~7.4 MB`), **Guardado v16**, **localización ES-AR / EN**, **Gamepad / Steam Deck + remapeo `InputMap`**, **Modo Postal PNG**, **ciclo automático opcional de estaciones**, **vecinos físicos en la galería**, **fauna rara patagónica** y **Servidor D2 `v1.2.0` endurecido**.

Siguientes pasos orientados exclusivamente a publicación comercial externa:

1. **Publicación en itch.io y Steamworks**:
   - Subir `builds/EntreAcequias-v4.1.0-Web-itchio.zip` y `builds/EntreAcequias-v4.1.0-Windows.zip` a itch.io con [docs/LANZAMIENTO_ITCHIO.md](docs/LANZAMIENTO_ITCHIO.md).
   - Para lanzamiento en Steam: crear AppID en Steamworks, conectar `GodotSteam` (Cloud Saves + Achievements + Rich Presence) y preparar Demo gratuita para Steam Next Fest.
2. **Producción persistente del Servidor D2**:
   - Activar disco persistente (`/var/data/servidor_d2.sqlite`) en `render.yaml` o migrar a PostgreSQL gestionado cuando supere tráfico de prueba.
