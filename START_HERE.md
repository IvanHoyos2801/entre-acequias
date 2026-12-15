# Entre Acequias · Entrega para desarrollo 1.1

Abrí esta carpeta completa en tu herramienta de programación. El motor está en godot_project/. La versión jugable es Semilla 0.0.1. El diseño completo figura en documentation/01-GDD.md. El objetivo inmediato es La Chacra 0.0.2.

1. Leé AGENTS.md, PROJECT_STATUS.md y NEXT_TASK.md. Para iniciar una conversación nueva usá MASTER_PROMPT.md.
2. Desde esta carpeta ejecutá `python3 tests/verify.py` con Python 3.10+ y Godot 4.7.2 estándar en PATH. En Windows podés usar `py -3 tests/verify.py`. La variable de entorno GODOT admite la ruta del ejecutable. Sin motor, `python3 tests/verify.py --data-only` verifica datos y simuladores. El informe parcial no comprueba el juego.
3. Para jugar, importá godot_project/project.godot en Godot y pulsá F5. Sembrá trigo, esperá 30 segundos y ordená la molienda. Cerrá y volvé diez minutos después. Entregá la harina. Sembrá otra vez y encargale la cosecha a Luz. El guardado local comparte identidad con Semilla 1.0. Hacé las pruebas en perfil aislado.
4. Seguí BACKLOG.md por dependencias. Para entender la partida leé las secciones 3 a 7 del GDD. Para EA-002 usá specifications/world.md y asset_specifications/INDEX.md.
5. Al cerrar, verificá la partida y dejá documentado el siguiente paso. Nunca supongas que la siguiente IA tiene acceso a este chat.

## Dónde buscar

- documentation contiene los cinco documentos base en Markdown. GDD es diseño. Arte reúne las 13 láminas. TDD explica el modelo. Economía documenta los ensayos. Roadmap describe hitos.
- specifications contiene contratos por sistema con ejemplos de aceptación. El catálogo está en godot_project/data para que el motor pueda acceder mediante res://data. Ver DATA.md.
- simulations contiene cuatro scripts Python con resultados de referencia. tests trabaja en copias temporales.
- DECISIONS.md, KNOWN_ISSUES.md y CHANGELOG.md conservan decisiones, problemas y evolución. Las imágenes originales de concepto se encuentran en concept_art. La entrega no requiere servicios externos, credenciales ni un historial de conversación.
