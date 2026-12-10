"""Arma los modelos con Blender sin ventana y exporta salida/<lote>.fbx, la paleta y la hoja de vistas.

Uso (desde app/): python modelos/construir.py [--lote criaturas] [--blender <ruta a blender.exe>]
Muestra solo los errores y una linea por lote. Blender corre con --factory-startup: no lee ni toca
sus preferencias.
"""
import argparse
import json
import os
import subprocess
import sys

import catalogo

AQUI = os.path.dirname(os.path.abspath(__file__))
BLENDER = "C:/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--lote", choices=catalogo.LOTES)
    ap.add_argument("--blender", default=BLENDER)
    a = ap.parse_args(argv)
    if not os.path.isfile(a.blender):
        print(f"no encuentro Blender en {a.blender}")
        return 1
    try:
        cat = catalogo.leer()
    except catalogo.ErrorCatalogo as e:
        print(e)
        return 1
    salida = os.path.join(AQUI, "salida")
    vistas = os.path.join(AQUI, "vistas")
    os.makedirs(salida, exist_ok=True)
    os.makedirs(vistas, exist_ok=True)
    ruta_cat = os.path.join(salida, "catalogo.json")
    with open(ruta_cat, "w", encoding="utf-8", newline="\n") as f:
        json.dump(cat, f, indent=1)
        f.write("\n")
    cmd = [a.blender, "--factory-startup", "-b", "--python-exit-code", "1",
           "-P", os.path.join(AQUI, "blender", "armar_todo.py"), "--",
           "--catalogo", ruta_cat, "--salida", salida, "--vistas", vistas]
    if a.lote:
        cmd += ["--lotes", a.lote]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=1800)
    lineas = (r.stdout + r.stderr).splitlines()
    mostrar = False
    for ln in lineas:
        if ln.startswith("RESUMEN "):
            print(ln[len("RESUMEN "):])
            mostrar = False
        elif ln.startswith("ERROR") or "Traceback" in ln or "Error:" in ln:
            print(ln)
            mostrar = True
        elif mostrar and ln.startswith("  "):
            print(ln)
    if r.returncode != 0:
        print(f"Blender salio con codigo {r.returncode}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
