"""Revisa la tuberia de modelos: catalogo completo en el informe, tamanos y triangulos dentro de los topes,
archivos exportados y licencias (S13).

Uso (desde app/): python modelos/revisar.py  ->  "OK" o la lista de lo que falta.
"""
import json
import os
import re
import sys
import urllib.parse

import catalogo

AQUI = os.path.dirname(os.path.abspath(__file__))
TOPES = {"criaturas": 5000}
TOPE = 10000
DOMINIOS = ("kenney.nl", "quaternius.com")


def _leer_json(ruta, faltas):
    if not os.path.exists(ruta):
        faltas.append(f"falta {os.path.relpath(ruta, AQUI)}")
        return None
    with open(ruta, encoding="utf-8") as f:
        return json.load(f)


def revisar_fuentes(fuentes, licencias, usados, faltas):
    nombres = set()
    for p in fuentes.get("paquetes", []):
        n = p.get("nombre", "?")
        nombres.add(n)
        host = urllib.parse.urlparse(p.get("pagina") or "").hostname or ""
        if not p.get("pagina", "").startswith("https://") or not any(host == d or host.endswith("." + d)
                                                                     for d in DOMINIOS):
            faltas.append(f"{n}: la pagina no es de un sitio oficial conocido")
        if p.get("licencia") != "CC0":
            faltas.append(f"{n}: licencia distinta de CC0")
        if n in usados:
            if not re.fullmatch(r"[0-9a-f]{64}", p.get("sha256") or ""):
                faltas.append(f"{n}: se usa y no tiene sha256")
            if n not in licencias:
                faltas.append(f"{n}: se usa y no esta en LICENCIAS.md")
    for u in sorted(usados - nombres):
        faltas.append(f"origen desconocido '{u}' (no esta en fuentes.json)")


def main():
    faltas = []
    try:
        cat = catalogo.leer()
    except catalogo.ErrorCatalogo as e:
        print(e)
        return 1
    informe = _leer_json(os.path.join(AQUI, "salida", "informe.json"), faltas) or {}
    fuentes = _leer_json(os.path.join(AQUI, "fuentes.json"), faltas) or {}
    ruta_lic = os.path.join(AQUI, "LICENCIAS.md")
    licencias = open(ruta_lic, encoding="utf-8").read() if os.path.exists(ruta_lic) else ""
    if not licencias:
        faltas.append("falta LICENCIAS.md")
    usados = set()
    for n, e in cat.items():
        d = informe.get(n)
        if d is None:
            faltas.append(f"{n}: no esta en el informe (correr construir.py)")
            continue
        tope = TOPES.get(e["lote"], TOPE)
        if d.get("triangulos", 0) > tope:
            faltas.append(f"{n}: {d['triangulos']} triangulos (tope {tope})")
        mayor = max(d.get("tam") or [0])
        if abs(mayor - e["lado"]) > 0.01 * e["lado"] + 0.01:
            faltas.append(f"{n}: lado mayor {mayor} (catalogo {e['lado']})")
        if d.get("lote") != e["lote"]:
            faltas.append(f"{n}: lote {d.get('lote')} (catalogo {e['lote']})")
        if d.get("origen") != "blender":
            usados.add(d.get("origen"))
    if any(d.get("origen") == "blender" for d in informe.values()) and "Blender" not in licencias:
        faltas.append("LICENCIAS.md no dice que hay modelos hechos con Blender")
    for lote in catalogo.LOTES:
        for ruta in (f"salida/{lote}.fbx", f"salida/paleta-{lote}.png", f"vistas/{lote}.png"):
            if not os.path.exists(os.path.join(AQUI, *ruta.split("/"))):
                faltas.append(f"falta {ruta}")
    revisar_fuentes(fuentes, licencias, usados, faltas)
    if faltas:
        for f in faltas:
            print(f)
        return 1
    print(f"OK ({len(cat)} modelos)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
