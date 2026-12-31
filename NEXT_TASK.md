# Próximos pasos tras v4.9.0 (Bloque A · Blindaje P0 Completado)

**Entre Acequias v4.9.0** cierra el **Bloque A completo** de la auditoría integral: **0 solapamientos ni desbordes UI** en `100%/125%/150%`, protección real de colisiones para Pampa/Visitante/Tractor/Equipo/props, **Servidor D2 endurecido** (sin tokens demo en producción, permisos y *escrow* real en remates/contratistas, `eliminar_cuenta` sin crash, rate limit con purga), `ClienteHttpD2` con manejo real de `429/4xx`, `ea_mute`/`ea_rotar_obra` en `ControlesValle`, fix de volumen en crossfade y repo limpio (**58 suites Godot en verde**).

Próximos pasos por bloque:
1. **Bloque B (Pulido Comercial Jugable)**:
   - Unificar `portrait_granjero_hd.png` con el sprite joven del protagonista (`ART-01`).
   - Implementar **Y-sort real** en `Terreno` para que el protagonista pase detrás/delante de edificios, árboles y equipo (`VIS-01`).
   - Navegación completa con Gamepad (`grab_focus()`, `ea_parcela_3`, acción principal), UI de remapeo de teclas en Ajustes (`CTRL-02`/`03`) y 3 sliders independientes de audio (Música / Ambiente / SFX, `AUD-02`).
   - Conectar `data/comercial_v4.json` como fuente real única de datos (`DATA-01`/`02`).
2. **Bloque C (Lanzamiento Público Real)**:
   - Decisión y cierre de localización ES/EN (`I18N-01`) y actualización de `README.md`, `docs/index.html`, `docs/LANZAMIENTO_ITCHIO.md` y `PROJECT_STATUS.md` (`REPO-02`).
