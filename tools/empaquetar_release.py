"""Empaquetador reproducible de release Windows para Entre Acequias.
Importa el proyecto en una copia temporal (sin dejar .godot/ en godot_project/),
exporta EntreAcequias.exe, valida arranque headless sin errores y genera
builds/EntreAcequias-v<version>-Windows.zip + archivo .sha256.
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
    parser = argparse.ArgumentParser(description="Empaquetar release Windows de Entre Acequias")
    parser.add_argument("--version", required=True, help="Versión semántica, ej: 1.5.0")
    ns = parser.parse_args()

    root = Path(__file__).resolve().parents[1]
    out_dir = root / "builds" / "EntreAcequias-Windows"
    out_dir.mkdir(parents=True, exist_ok=True)
    zip_path = root / "builds" / f"EntreAcequias-v{ns.version}-Windows.zip"
    sha_path = root / "builds" / f"EntreAcequias-v{ns.version}-Windows.zip.sha256"

    godot = os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not godot:
        raise RuntimeError("Definí GODOT apuntando a Godot_v4.7.2-stable_win64.exe")

    with tempfile.TemporaryDirectory() as tmp:
        tdir = Path(tmp)
        g = tdir / "juego"
        stage = tdir / "stage"
        stage.mkdir()
        shutil.copytree(root / "godot_project", g, ignore=shutil.ignore_patterns(".godot"))

        p_imp = subprocess.run([godot, "--headless", "--import"], cwd=g, capture_output=True, text=True, errors="replace", timeout=120)
        if p_imp.returncode != 0:
            raise RuntimeError("Fallo --import:\n" + (p_imp.stdout + p_imp.stderr)[-1500:])

        exe_stage = stage / "EntreAcequias.exe"
        p_exp = subprocess.run(
            [godot, "--headless", "--export-release", "Windows Desktop", str(exe_stage)],
            cwd=g, capture_output=True, text=True, errors="replace", timeout=180,
        )
        if p_exp.returncode != 0 or not exe_stage.is_file():
            raise RuntimeError("Fallo --export-release:\n" + (p_exp.stdout + p_exp.stderr)[-1500:])

        env = dict(os.environ, EA_PRUEBA="1", APPDATA=tmp, LOCALAPPDATA=tmp, HOME=tmp)
        p_run = subprocess.run([str(exe_stage), "--headless", "--quit-after", "5"], cwd=stage, env=env, capture_output=True, text=True, errors="replace", timeout=60)
        out_run = p_run.stdout + p_run.stderr
        if p_run.returncode != 0 or "ERROR:" in out_run:
            raise RuntimeError("Fallo prueba del .exe:\n" + out_run[-1500:])

        for aux in ("LEEME_JUGADOR.txt", "iniciar_servidor_d2.bat"):
            src = out_dir / aux
            if src.is_file():
                shutil.copy2(src, stage / aux)

        with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
            for item in sorted(stage.iterdir()):
                zf.write(item, arcname=f"EntreAcequias-v{ns.version}/{item.name}")

        digest = sha256_archivo(zip_path)
        sha_path.write_text(f"{digest}  {zip_path.name}\n", encoding="utf-8")

        try:
            shutil.copy2(stage / "EntreAcequias.exe", out_dir / "EntreAcequias.exe")
            shutil.copy2(stage / "EntreAcequias.pck", out_dir / "EntreAcequias.pck")
            actualizado = True
        except PermissionError:
            actualizado = False

        print(f"RELEASE OK v{ns.version} | ZIP={zip_path.stat().st_size} bytes | SHA256={digest[:16]}... | MAIN_UPDATED={actualizado}")


if __name__ == "__main__":
    main()
