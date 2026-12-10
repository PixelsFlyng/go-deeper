"""Lee el catalogo de modelos de C/Modelos.luau (la unica fuente) corriendo modelos/catalogo.luau."""
import os
import re
import subprocess

MODELOS = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(MODELOS)
LUAU = os.path.join(APP, "..", "herramientas", "luau", "luau.exe")
LOTES = ("criaturas", "combate", "pueblo", "fondo", "horizonte")
RE_NOMBRE = re.compile(r"^[a-z0-9-]{1,40}$")


class ErrorCatalogo(Exception):
    pass


def leer():
    """Devuelve {nombre: {lote, grupo, lado, color, forma}} en orden de nombre."""
    if not os.path.exists(LUAU):
        raise ErrorCatalogo(f"falta el interprete de Luau: {LUAU}")
    r = subprocess.run([LUAU, os.path.join(MODELOS, "catalogo.luau")], cwd=APP, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", timeout=60)
    if r.returncode != 0:
        raise ErrorCatalogo("catalogo.luau fallo:\n" + (r.stdout + r.stderr).strip()[-800:])
    cat = {}
    for ln in r.stdout.splitlines():
        partes = ln.strip().split("|")
        if len(partes) != 6:
            continue
        nombre, lote, grupo, lado, color, forma = partes
        if not RE_NOMBRE.match(nombre) or lote not in LOTES:
            raise ErrorCatalogo(f"linea rara del catalogo: {ln.strip()[:80]}")
        cat[nombre] = {
            "lote": lote, "grupo": grupo, "lado": float(lado),
            "color": [int(x) for x in color.split(",")] if color else None,
            "forma": forma or None,
        }
    if not cat:
        raise ErrorCatalogo("el catalogo salio vacio")
    return cat
