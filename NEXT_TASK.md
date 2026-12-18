# Próximos pasos tras v4.0.0 (Edición Estándar Comercial · Bloques P0 + P1)

**Entre Acequias v4.0.0** cumple los estándares técnicos y comerciales centrales de los bloques **P0 y P1** con **48 suites Godot en verde** (`P0_COMERCIAL_V37 OK` + `P1_COMERCIAL_V40 OK`), **0 hallazgos geométricos UI en `100%`, `125%` y `150%`**, **`-84%` draw calls en GPU**, **`-83%` peso de assets** (OGG Vorbis + WebP), **localización ES-AR / EN en vivo (`TranslationServer`)**, **soporte Gamepad / Steam Deck + remapeo `InputMap`**, **hardening de Servidor D2 `v1.2.0`** (WAL, Rate Limit `429`, TTL 7 días, GDPR `eliminar_cuenta`, CORS multi-origen) y **builds actualizados Windows + Web (itch.io / GitHub Pages)**.

Acciones sugeridas para la etapa **P2 (Diferenciadores y Lanzamiento Comercial)**:

1. **Integración Steamworks (`GodotSteam`) y página de Steam**:
   - Mapear los 10 Logros del Valle a Steam Achievements, activar Steam Cloud para `la_chacra_v2.dat` y preparar demo jugable para Steam Next Fest.
2. **Base persistente en la nube para Servidor D2**:
   - Al pasar de pruebas gratuitas a lanzamiento público con muchos jugadores, activar el volumen `disk` de `render.yaml` (`/var/data/servidor_d2.sqlite`) o migrar a PostgreSQL gestionado.
3. **Diferenciadores indie P2**:
   - Ciclo de estaciones automático opcional, **Modo Postal / Foto** exportando postales PNG de la chacra y vecinos visitando físicamente la galería durante las Visitas del Vecindario.
