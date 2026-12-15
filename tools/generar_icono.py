"""Genera el ícono oficial de Entre Acequias en PNG (256x256) e ICO multi-resolución (16/32/48/256).
Usa únicamente biblioteca estándar de Python (struct, zlib).
Salidas:
- godot_project/assets/icon.png
- godot_project/assets/entre_acequias.ico
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[1] / "godot_project" / "assets"


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def encode_png(w: int, h: int, px: bytearray) -> bytes:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = w * 4
    for y in range(h):
        raw.append(0)
        raw.extend(px[y * stride : (y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")


def dibujar_icono_base() -> tuple[int, bytearray]:
    """Dibuja un ícono pixel art 32x32 nítido (luego se escala por vecino más cercano)."""
    w = h = 32
    px = bytearray(w * h * 4)

    def put(x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if 0 <= x < w and 0 <= y < h:
            i = (y * w + x) * 4
            px[i : i + 4] = bytes(col)

    def rect(x0: int, y0: int, rw: int, rh: int, col: tuple[int, int, int, int]) -> None:
        for yy in range(y0, y0 + rh):
            for xx in range(x0, x0 + rw):
                put(xx, yy, col)

    # Fondo redondeado: cielo celeste + valle verde + marco dorado/carbón
    cielo_a = hex_rgba("7ec8e3")
    cielo_b = hex_rgba("a6ddf0")
    pasto_a = hex_rgba("6aa83a")
    pasto_b = hex_rgba("58922f")
    acequia = hex_rgba("24a8c8")
    brillo = hex_rgba("8be7fa")
    marco_ext = hex_rgba("242426")
    marco_oro = hex_rgba("f6b94b")

    for y in range(h):
        for x in range(w):
            # Esquinas recortadas para insignia limpia
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if dx + dy < 3:
                continue
            if x in (0, w - 1) or y in (0, h - 1) or dx + dy == 3:
                put(x, y, marco_ext)
            elif x in (1, w - 2) or y in (1, h - 2) or dx + dy == 4:
                put(x, y, marco_oro)
            elif y < 14:
                put(x, y, cielo_a if y < 9 else cielo_b)
            else:
                put(x, y, pasto_a if (x + y) % 2 == 0 else pasto_b)

    # Sol patagónico cálido arriba a la izquierda
    for y in range(4, 11):
        for x in range(4, 11):
            if (x - 7) ** 2 + (y - 7) ** 2 <= 7:
                put(x, y, hex_rgba("ffd966"))
    put(7, 7, hex_rgba("fff3b0"))

    # Rancho de chapa y adobe a la derecha
    rect(16, 11, 10, 7, hex_rgba("fff1d2"))
    rect(15, 9, 12, 3, hex_rgba("c84b31"))
    rect(17, 7, 8, 2, hex_rgba("b03b23"))
    rect(20, 14, 3, 4, hex_rgba("006b60")) # puerta
    rect(17, 13, 2, 2, hex_rgba("4a8899")) # ventana

    # Acequia turquesa diagonal brillante cruzando la chacra
    for y in range(18, 30):
        cx = 28 - (y - 18) * 2
        for dx in range(-3, 4):
            x = cx + dx
            if 2 <= x <= 29:
                put(x, y, brillo if dx == 0 and y % 2 == 0 else acequia)

    # Espiga dorada de trigo en primer plano a la izquierda
    for y in range(15, 29):
        put(8, y, hex_rgba("d99a26"))
    for gy in (14, 16, 18, 20, 22):
        put(7, gy, hex_rgba("f6c445"))
        put(9, gy - 1, hex_rgba("ffe07d"))
    put(8, 12, hex_rgba("ffe07d"))
    put(8, 13, hex_rgba("f6c445"))

    return w, px


def escalar_nearest(w: int, px: bytearray, destino: int) -> bytearray:
    out = bytearray(destino * destino * 4)
    for y in range(destino):
        sy = (y * w) // destino
        for x in range(destino):
            sx = (x * w) // destino
            si = (sy * w + sx) * 4
            di = (y * destino + x) * 4
            out[di : di + 4] = px[si : si + 4]
    return out


def guardar_ico(ruta: Path, imagenes_png: list[tuple[int, bytes]]) -> None:
    count = len(imagenes_png)
    header = struct.pack("<HHH", 0, 1, count)
    offset = 6 + count * 16
    entries = bytearray()
    body = bytearray()
    for size, png_data in imagenes_png:
        dim = 0 if size >= 256 else size
        entries.extend(struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(png_data), offset))
        body.extend(png_data)
        offset += len(png_data)
    ruta.write_bytes(header + bytes(entries) + bytes(body))


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    w, base = dibujar_icono_base()
    pngs: list[tuple[int, bytes]] = []
    for tam in (16, 32, 48, 256):
        esc = escalar_nearest(w, base, tam)
        png_bytes = encode_png(tam, tam, esc)
        pngs.append((tam, png_bytes))
        if tam == 256:
            (ASSETS / "icon.png").write_bytes(png_bytes)
    guardar_ico(ASSETS / "entre_acequias.ico", pngs)
    print("Icono PNG e ICO generados correctamente.")


if __name__ == "__main__":
    main()
