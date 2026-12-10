"""Corre todo: compilacion, analisis, patrones prohibidos, armar_prueba.py, modelos_prueba.py y los tests de Luau.

Uso (desde app/): python tests/correr.py [--solo <texto>] [--rapido]
Imprime solo las fallas y una linea de resumen; sale con 1 si algo falla.
"""
import argparse
import os
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(AQUI)
LUAU = os.path.join(APP, "..", "herramientas", "luau")
EXE = {n: os.path.join(LUAU, n + ".exe") for n in ("luau", "luau-analyze", "luau-compile")}

# (patron, mensaje, archivos donde SI se permite, como fragmentos de ruta)
PROHIBIDOS = [
    (r"\bErrorMessageChanged\b", "ErrorMessageChanged (cuelga el cliente)", ()),
    (r"\bloadstring\b", "loadstring", ()),
    (r"\bgetfenv\b", "getfenv", ()),
    (r"\bsetfenv\b", "setfenv", ()),
    (r"\brequire\s*\(\s*[0-9]", "require con un numero", ()),
    (r"\bInsertService\b", "InsertService", ()),
    (r"\bTextBox\b", "TextBox", ()),
    (r"\bHttpService\b", "HttpService", ()),
    (r"\bPromptGamePassPurchase\b|\bPromptProductPurchase\b", "prompt de compra fuera de PanelTienda",
     ("Paneles/PanelTienda.luau",)),
    (r"\bSimularCompra\b", "SimularCompra fuera de Protocolo/Remotos/Compras/Red/PanelTienda",
     ("Compartido/Protocolo.luau", "Servidor/Remotos.luau", "Servidor/Compras.luau",
      "Cliente/Red.luau", "Paneles/PanelTienda.luau")),
]


def archivos(base, sufijo=".luau"):
    for raiz, dirs, nombres in os.walk(base):
        dirs.sort()
        for n in sorted(nombres):
            if n.endswith(sufijo):
                yield os.path.join(raiz, n)


def rel(p):
    return os.path.relpath(p, APP).replace(os.sep, "/")


def es_puro(p):
    r = rel(p)
    return "/Compartido/" in "/" + r or "/Servidor/Puro/" in "/" + r or r.startswith("sim/")


def correr(cmd, **kw):
    return subprocess.run(cmd, cwd=APP, capture_output=True, text=True, encoding="utf-8", errors="replace", **kw)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--solo", default="")
    ap.add_argument("--rapido", action="store_true")
    a = ap.parse_args()

    fallas = []
    for n, p in EXE.items():
        if not os.path.exists(p):
            print(f"falta {p}")
            return 1

    todos = [p for d in ("src", "sim", "tests") if os.path.isdir(os.path.join(APP, d))
             for p in archivos(os.path.join(APP, d))]

    # (1) compilacion
    if todos:
        r = correr([EXE["luau-compile"], "--null"] + todos)
        if r.returncode != 0:
            fallas.append("compilacion:\n" + (r.stdout + r.stderr).strip())

    # (2) analisis de lo puro: errores fallan, avisos solo se cuentan
    puros = [p for p in todos if es_puro(p) and not p.endswith(".test.luau")]
    avisos = 0
    if puros and not a.rapido:
        r = correr([EXE["luau-analyze"]] + puros)
        vistos = set()
        for ln in (r.stdout + r.stderr).splitlines():
            if ln in vistos or not ln.strip():
                continue
            vistos.add(ln)
            if "Error:" in ln or "Error " in ln:
                fallas.append("analisis: " + ln)
            else:
                avisos += 1
        if r.returncode != 0 and not any(f.startswith("analisis") for f in fallas):
            fallas.append("analisis: salio con codigo " + str(r.returncode))

    # (3) patrones prohibidos en src/
    for p in archivos(os.path.join(APP, "src")):
        with open(p, encoding="utf-8") as f:
            texto = f.read()
        texto = re.sub(r"--\[(=*)\[.*?\]\1\]", "", texto, flags=re.S)
        for n, ln in enumerate(texto.split("\n"), 1):
            if ln.lstrip().startswith("--"):
                continue
            ln = ln.split(" -- ")[0]
            for patron, msg, permitido in PROHIBIDOS:
                if re.search(patron, ln) and not any(rel(p).endswith(x) for x in permitido):
                    fallas.append(f"prohibido ({msg}): {rel(p)}:{n}")

    # (4) armar.py y la tuberia de modelos (unittest de Python)
    for prueba in ("armar_prueba", "modelos_prueba"):
        if not a.solo or a.solo in prueba:
            r = correr([sys.executable, "-I", os.path.join(AQUI, prueba + ".py")])
            if r.returncode != 0:
                fallas.append(prueba + ".py:\n" + "\n".join((r.stdout + r.stderr).strip().splitlines()[-15:]))

    # (5) tests de Luau
    pasaron = fallaron = cuantos = 0
    for p in archivos(os.path.join(AQUI), ".test.luau"):
        if a.solo and a.solo not in os.path.basename(p):
            continue
        cuantos += 1
        r = correr([EXE["luau"], p])
        salida = (r.stdout + r.stderr).strip().splitlines()
        m = None
        for ln in salida:
            m = re.match(r"RESUMEN (\d+) (\d+)", ln) or m
        if m:
            pasaron += int(m.group(1))
            fallaron += int(m.group(2))
        if r.returncode != 0 or not m:
            util = [ln for ln in salida if not ln.startswith("RESUMEN")]
            fallas.append(f"{os.path.basename(p)}:\n" + "\n".join(util[:15]))

    for f in fallas:
        print(f)
    print(f"tests: {cuantos} archivos, {pasaron + fallaron} pruebas, {len(fallas)} fallas"
          + (f" ({avisos} avisos de analisis)" if avisos else ""))
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())
