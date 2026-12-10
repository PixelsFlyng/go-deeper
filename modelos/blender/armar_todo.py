"""Corre dentro de Blender (lo llama construir.py):
blender --factory-startup -b -P armar_todo.py -- --catalogo <json> --salida <dir> --vistas <dir> [--lotes a,b]

Por lote: arma cada modelo, exporta salida/<lote>.fbx y salida/paleta-<lote>.png, la hoja vistas/<lote>.png
y actualiza salida/informe.json. Imprime solo "RESUMEN ..." por lote y "ERROR: ..." si algo falla.
"""
import argparse
import importlib
import json
import os
import sys
import traceback
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

import comun  # noqa: E402
import salida  # noqa: E402


def argumentos():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalogo", required=True)
    ap.add_argument("--salida", required=True)
    ap.add_argument("--vistas", required=True)
    ap.add_argument("--lotes", default="")
    return ap.parse_args(argv)


def armar_lote(lote, catalogo, a, informe):
    nombres = sorted(n for n, e in catalogo.items() if e["lote"] == lote)
    constructores = importlib.import_module("lote_" + lote).MODELOS
    faltan = [n for n in nombres if n not in constructores]
    if faltan:
        print(f"ERROR: {lote}: sin constructor para {', '.join(faltan)}")
        return False
    paleta = comun.Paleta()
    coleccion = bpy.data.collections.new(lote)
    bpy.context.scene.collection.children.link(coleccion)
    modelos = []
    for n in nombres:
        m = comun.Modelo(n, paleta, semilla=zlib.crc32(n.encode()))
        constructores[n](m, catalogo[n])
        modelos.append(m)
    imagen = paleta.imagen("paleta-" + lote, os.path.join(a.salida, f"paleta-{lote}.png"))
    material = salida.material_paleta(lote, imagen)
    objetos, total, ok = [], 0, True
    for m in modelos:
        info = catalogo[m.nombre]
        obj, tris, tam = m.terminar(info["lado"], coleccion, material)
        tope = comun.TOPE_CRIATURA if lote == "criaturas" else comun.TOPE_MODELO
        if tris > tope:
            print(f"ERROR: {m.nombre}: {tris} triangulos (tope {tope})")
            ok = False
        informe[m.nombre] = {"lote": lote, "triangulos": tris, "tam": tam, "origen": "blender"}
        objetos.append(obj)
        total += tris
    salida.exportar_fbx(objetos, os.path.join(a.salida, f"{lote}.fbx"))
    salida.render_vistas(objetos, os.path.join(a.vistas, f"{lote}.png"))
    for o in objetos:  # que no aparezcan en las hojas de los lotes siguientes
        o.hide_render = True
    print(f"RESUMEN {lote}: {len(objetos)} modelos, {total} triangulos, {len(paleta.colores)} colores")
    return ok


def main():
    a = argumentos()
    with open(a.catalogo, encoding="utf-8") as f:
        catalogo = json.load(f)
    lotes = [x for x in a.lotes.split(",") if x] or sorted({e["lote"] for e in catalogo.values()})
    ruta_informe = os.path.join(a.salida, "informe.json")
    informe = {}
    if os.path.exists(ruta_informe):
        with open(ruta_informe, encoding="utf-8") as f:
            informe = json.load(f)
    salida.limpiar_escena()
    ok = True
    for lote in lotes:
        try:
            ok = armar_lote(lote, catalogo, a, informe) and ok
        except Exception:
            print(f"ERROR: {lote}: " + traceback.format_exc().strip().replace("\n", "\n  "))
            ok = False
    informe = {k: informe[k] for k in sorted(informe) if k in catalogo}
    with open(ruta_informe, "w", encoding="utf-8", newline="\n") as f:
        json.dump(informe, f, indent=1, ensure_ascii=False)
        f.write("\n")
    sys.stdout.flush()
    if not ok:
        sys.exit(1)


main()
