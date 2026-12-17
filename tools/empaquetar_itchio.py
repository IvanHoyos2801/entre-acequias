"""Empaquetador reproducible Web HTML5 para itch.io (Entre Acequias).
Exporta el preset 'Web' de Godot en una copia temporal (sin dejar .godot/ en godot_project/)
y genera builds/EntreAcequias-v<version>-Web-itchio.zip con index.html en la raíz del ZIP
(formato exacto exigido por itch.io para juegos HTML5) + firma .sha256.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path


def sha256_archivo(ruta: Path) -> str:
    h = hashlib.sha256()
    with ruta.open("rb") as f:
        for bloque in iter(lambda: f.read(1 << 20), b""):
            h.update(bloque)
    return h.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description="Empaquetar build Web HTML5 de Entre Acequias para itch.io")
    parser.add_argument("--version", required=True, help="Versión semántica, ej: 2.7.0")
    ns = parser.parse_args()

    root = Path(__file__).resolve().parents[1]
    builds = root / "builds"
    builds.mkdir(parents=True, exist_ok=True)
    zip_path = builds / f"EntreAcequias-v{ns.version}-Web-itchio.zip"
    sha_path = builds / f"EntreAcequias-v{ns.version}-Web-itchio.zip.sha256"

    godot = os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not godot:
        raise RuntimeError("Definí GODOT apuntando a Godot_v4.7.2-stable_win64.exe")

    with tempfile.TemporaryDirectory() as tmp:
        tdir = Path(tmp)
        g = tdir / "juego"
        stage = tdir / "web_stage"
        stage.mkdir()
        shutil.copytree(root / "godot_project", g, ignore=shutil.ignore_patterns(".godot"))

        p_imp = subprocess.run([godot, "--headless", "--import"], cwd=g, capture_output=True, text=True, errors="replace", timeout=120)
        if p_imp.returncode != 0:
            raise RuntimeError("Fallo --import:\n" + (p_imp.stdout + p_imp.stderr)[-1500:])

        idx_stage = stage / "index.html"
        p_exp = subprocess.run(
            [godot, "--headless", "--export-release", "Web", str(idx_stage)],
            cwd=g, capture_output=True, text=True, errors="replace", timeout=180,
        )
        if p_exp.returncode != 0 or not idx_stage.is_file():
            raise RuntimeError("Fallo --export-release Web:\n" + (p_exp.stdout + p_exp.stderr)[-1500:])

        archivos = [p for p in sorted(stage.iterdir()) if p.is_file()]
        assert any(p.name == "index.html" for p in archivos), "Falta index.html en la raíz del export Web"
        assert any(p.suffix == ".pck" for p in archivos), "Falta archivo .pck en export Web"
        assert any(p.suffix == ".wasm" for p in archivos), "Falta archivo .wasm en export Web"

        with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
            for item in archivos:
                zf.write(item, arcname=item.name)

        digest = sha256_archivo(zip_path)
        sha_path.write_text(f"{digest}  {zip_path.name}\n", encoding="utf-8")
        print(f"ITCHIO WEB OK v{ns.version} | FILES={len(archivos)} | ZIP={zip_path.stat().st_size} bytes | SHA256={digest[:16]}...")


if __name__ == "__main__":
    main()
