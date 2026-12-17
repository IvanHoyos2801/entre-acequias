"""Generador determinista de sprites PNG pixel art artesanales (v2.9.0) para Entre Acequias.

Orquesta los módulos de arte pixelado en alta definición (95 sprites PNG):
- pixel_engine.py: contorno selectivo (sel-out), racimos foliares, madera, piedra y pixel_grid
- sprites_terreno_cultivos.py: pasto sereno, tierra, acequia, puente, compuerta y 6 cultivos
- sprites_arquitectura.py: casa (base+techo), galpón, cisterna, gallinero, horno, molino, tractor y props
- sprites_personajes.py: protagonista (13 frames), 4 integrantes del equipo y 5 retratos expresivos
- sprites_naturaleza.py: 8 álamos, 4 manzanos, flora, fauna patagónica e íconos HUD/Showcase

Usa únicamente la biblioteca estándar de Python (math, struct, zlib).
Salida: godot_project/assets/sprites/*.png
"""
from __future__ import annotations

import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from pixel_engine import OUT  # noqa: E402
from sprites_arquitectura import gen_arquitectura  # noqa: E402
from sprites_naturaleza import gen_arboles_y_flora, gen_fauna_patagonica, gen_iconos_y_emblemas  # noqa: E402
from sprites_personajes import gen_personajes_y_retratos  # noqa: E402
from sprites_terreno_cultivos import gen_cultivos, gen_terrenos  # noqa: E402


def generar_todos() -> int:
    gen_terrenos()
    gen_cultivos()
    gen_arquitectura()
    gen_personajes_y_retratos()
    gen_arboles_y_flora()
    gen_fauna_patagonica()
    gen_iconos_y_emblemas()
    return len(list(OUT.glob("*.png")))


if __name__ == "__main__":
    total = generar_todos()
    print("Sprites generados:", total)
