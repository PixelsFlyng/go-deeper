"""Lee los modelos importados (src/ReplicatedStorage/Modelos/*.rbxmx) y reescribe C/ModelosIds.luau (C50).

Uso (desde app/): python modelos/ids.py
Por cada MeshPart del catalogo saca el id de la malla (MeshId o MeshContent) y el de la textura (TextureID,
TextureContent o el ColorMap de su SurfaceAppearance). Tolera el sufijo "_Node" que agrega el importador.
Muestra "modelos: N/M con id; faltan: ...".
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

import catalogo

APP = catalogo.APP
CARPETA = os.path.join(APP, "src", "ReplicatedStorage", "Modelos")
DESTINO = os.path.join(APP, "src", "ReplicatedStorage", "Compartido", "ModelosIds.luau")
RE_ID = re.compile(r"(?:rbxassetid://|[?&]id=)(\d{1,20})")
MALLA = ("MeshId", "MeshContent")
TEXTURA = ("TextureID", "TextureContent")
COLOR = ("ColorMap", "ColorMapContent")


class ErrorIds(Exception):
    pass


def _propiedad(item, nombres):
    props = item.find("Properties")
    if props is None:
        return 0
    for p in props:
        if p.get("name") in nombres:
            m = RE_ID.search("".join(p.itertext()))
            if m:
                return int(m.group(1))
    return 0


def _nombre(item):
    props = item.find("Properties")
    if props is None:
        return ""
    for p in props:
        if p.tag == "string" and p.get("name") == "Name":
            return re.sub(r"_Node$", "", (p.text or "").strip())
    return ""


def leer_rbxmx(ruta):
    """{nombre: (malla, textura)} de las MeshPart de un .rbxmx."""
    with open(ruta, "rb") as f:
        crudo = f.read()
    if crudo.startswith(b"<roblox!"):
        raise ErrorIds(f"guardalo como .rbxmx (XML), no binario: {ruta}")
    texto = crudo.decode("utf-8-sig")
    if "<!DOCTYPE" in texto or "<!ENTITY" in texto:
        raise ErrorIds(f"el modelo trae DOCTYPE o ENTITY: {ruta}")
    try:
        raiz = ET.fromstring(texto)
    except ET.ParseError as e:
        raise ErrorIds(f"XML no valido ({e}): {ruta}") from None
    salida = {}
    for item in raiz.iter("Item"):
        if item.get("class") != "MeshPart":
            continue
        malla = _propiedad(item, MALLA)
        textura = _propiedad(item, TEXTURA)
        if not textura:
            for hijo in item.findall("Item"):
                if hijo.get("class") == "SurfaceAppearance":
                    textura = _propiedad(hijo, COLOR)
                    break
        salida[_nombre(item)] = (malla, textura)
    return salida


def recolectar(carpeta, cat):
    ids, ajenos = {}, set()
    if os.path.isdir(carpeta):
        for nombre in sorted(os.listdir(carpeta)):
            if nombre.endswith(".rbxmx"):
                for n, (malla, textura) in leer_rbxmx(os.path.join(carpeta, nombre)).items():
                    if n in cat and malla > 0:
                        ids.setdefault(n, (malla, textura))
                    elif n not in cat:
                        ajenos.add(n)
    return ids, sorted(ajenos)


def luau(ids):
    lineas = [
        "--!nonstrict",
        "-- Ids de los modelos subidos a Roblox (C50). Lo reescribe modelos/ids.py despues de importar: no editar a mano.",
        "-- [nombre del catalogo] = { malla = <id>, textura = <id o 0> }",
    ]
    if not ids:
        return "\n".join(lineas + ["return table.freeze({})", ""])
    lineas.append("return table.freeze({")
    for n in sorted(ids):
        malla, textura = ids[n]
        lineas.append(f'\t["{n}"] = table.freeze({{ malla = {malla}, textura = {textura} }}),')
    lineas.append("})")
    return "\n".join(lineas) + "\n"


def main(argv=None):
    try:
        cat = catalogo.leer()
        ids, ajenos = recolectar(CARPETA, cat)
    except (catalogo.ErrorCatalogo, ErrorIds) as e:
        print(e)
        return 1
    with open(DESTINO, "w", encoding="utf-8", newline="\n") as f:
        f.write(luau(ids))
    faltan = [n for n in cat if n not in ids]
    linea = f"modelos: {len(ids)}/{len(cat)} con id"
    if faltan:
        linea += "; faltan: " + ", ".join(faltan[:12]) + (" ..." if len(faltan) > 12 else "")
    print(linea)
    if ajenos:
        print("sin catalogo (nombre distinto?): " + ", ".join(ajenos[:12]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
