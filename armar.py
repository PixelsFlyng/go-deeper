"""Arma el lugar de Roblox (.rbxlx) a partir de src/ (y de cada --incluir).

Uso (desde app/): python armar.py [--salida build/GoDeeper.rbxlx] [--incluir <carpeta>]...

Cada carpeta de primer nivel es un servicio. X.server.luau -> Script, X.client.luau -> LocalScript,
X.luau -> ModuleScript, X.rbxmx -> sus instancias (modelos importados) como hijos de la carpeta.
Los require("...") literales se reescriben a rutas de instancia:
  ./A/B   -> script.Parent:WaitForChild("A"):WaitForChild("B")   ../A -> script.Parent.Parent:WaitForChild("A")
  @game/Servicio/A -> game:GetService("Servicio"):WaitForChild("A")
(WaitForChild en cada paso: en el cliente las carpetas hermanas se copian despues de que arranca el script.)
Solo biblioteca estandar. Si algo esta mal, sale con un error claro y sin escribir nada.
"""
import argparse
import hashlib
import os
import re
import sys
import xml.etree.ElementTree as ET

SERVICIOS = {
    "Workspace", "ReplicatedStorage", "ReplicatedFirst", "ServerScriptService", "ServerStorage",
    "StarterPlayer", "StarterGui", "StarterPack", "Lighting", "SoundService",
}
RE_NOMBRE = re.compile(r"^[A-Z][A-Za-z0-9]*$")
RE_REQUIRE = re.compile(r"\brequire\s*\(")
RE_LITERAL = re.compile(r"\brequire\s*\(\s*([\"'])(.*?)\1\s*\)")
PROHIBIDAS = {"tests", "sim"}
# Clases que puede traer un .rbxmx (S13): mallas y texturas, nunca scripts.
CLASES_MODELO = {"Model", "Folder", "MeshPart", "Part", "SurfaceAppearance", "Decal", "Texture", "Attachment",
                 "WeldConstraint"}
TOPE_RBXMX = 100 * 1024 * 1024
RE_REFERENT = re.compile(r'(\sreferent=")([^"]*)(")')
RE_REF = re.compile(r'(<Ref\s+name="[^"]*">)([^<]*)(</Ref>)')


class ErrorArmado(Exception):
    pass


class Nodo:
    def __init__(self, nombre, clase, fuente=None, ruta=""):
        self.nombre = nombre
        self.clase = clase  # servicio, Folder, Script, LocalScript, ModuleScript
        self.fuente = fuente
        self.ruta = ruta  # ruta de archivo, para los mensajes
        self.hijos = {}
        self.padre = None
        self.modelos = []  # (texto XML de los Item, {md5: SharedString}) de cada .rbxmx

    def camino(self):
        partes, n = [], self
        while n.padre is not None:
            partes.append(n.nombre)
            n = n.padre
        return "/".join(reversed(partes))


def _clase_archivo(nombre):
    if nombre.endswith(".server.luau"):
        return nombre[: -len(".server.luau")], "Script"
    if nombre.endswith(".client.luau"):
        return nombre[: -len(".client.luau")], "LocalScript"
    if nombre.endswith(".luau"):
        return nombre[: -len(".luau")], "ModuleScript"
    return None, None


def _agregar(padre, nodo):
    if nodo.nombre in padre.hijos:
        raise ErrorArmado(f"nombre repetido '{nodo.nombre}' en '{padre.camino() or '<raiz>'}' ({nodo.ruta})")
    nodo.padre = padre
    padre.hijos[nodo.nombre] = nodo


def _leer_carpeta(ruta, nodo):
    for nombre in sorted(os.listdir(ruta)):
        completa = os.path.join(ruta, nombre)
        if nombre.startswith("."):
            continue
        if os.path.isdir(completa):
            if nombre in PROHIBIDAS:
                raise ErrorArmado(f"no puede entrar '{nombre}/': {completa}")
            if not RE_NOMBRE.match(nombre):
                raise ErrorArmado(f"nombre de carpeta no valido '{nombre}' (PascalCase): {completa}")
            if nodo.padre is None:
                if nombre not in SERVICIOS:
                    raise ErrorArmado(f"'{nombre}' no es un servicio conocido: {completa}")
                clase = nombre
            elif nodo.nombre == "StarterPlayer" and nombre == "StarterPlayerScripts":
                clase = "StarterPlayerScripts"
            else:
                clase = "Folder"
            hijo = _buscar_o_crear(nodo, nombre, clase, completa)
            _leer_carpeta(completa, hijo)
        elif nombre.endswith(".rbxm"):
            raise ErrorArmado(f"guardalo como .rbxmx (XML), no binario: {completa}")
        elif nombre.endswith(".rbxmx"):
            if nodo.padre is None:
                raise ErrorArmado(f"los modelos van dentro de un servicio: {completa}")
            nodo.modelos.append(leer_rbxmx(completa, f"{nodo.camino()}/{nombre}"))
        else:
            base, clase = _clase_archivo(nombre)
            if clase is None:
                continue
            if not RE_NOMBRE.match(base):
                raise ErrorArmado(f"nombre de modulo no valido '{base}' (PascalCase): {completa}")
            if nodo.padre is None:
                raise ErrorArmado(f"los scripts van dentro de un servicio: {completa}")
            with open(completa, encoding="utf-8") as f:
                fuente = f.read()
            _agregar(nodo, Nodo(base, clase, fuente, completa))


def leer_rbxmx(ruta, clave):
    """Lee un .rbxmx: valida las clases y devuelve (Items con referentes renombrados, SharedStrings)."""
    if os.path.getsize(ruta) > TOPE_RBXMX:
        raise ErrorArmado(f"modelo de mas de 100 MB: {ruta}")
    with open(ruta, "rb") as f:
        crudo = f.read()
    if crudo.startswith(b"<roblox!"):
        raise ErrorArmado(f"guardalo como .rbxmx (XML), no binario: {ruta}")
    texto = crudo.decode("utf-8-sig")
    if "<!DOCTYPE" in texto or "<!ENTITY" in texto:
        raise ErrorArmado(f"el modelo trae DOCTYPE o ENTITY: {ruta}")
    try:
        raiz = ET.fromstring(texto)
    except ET.ParseError as e:
        raise ErrorArmado(f"XML no valido ({e}): {ruta}") from None
    if raiz.tag != "roblox":
        raise ErrorArmado(f"no es un modelo de Roblox: {ruta}")
    hijos = [h.tag for h in raiz]
    items = [i for i, t in enumerate(hijos) if t == "Item"]
    if not items:
        raise ErrorArmado(f"el modelo no tiene instancias: {ruta}")
    if any(t not in ("Meta", "External", "Item", "SharedStrings") for t in hijos):
        raise ErrorArmado(f"etiqueta desconocida en la raiz: {ruta}")
    if any(t != "Item" for t in hijos[items[0]:items[-1] + 1]) or "SharedStrings" in hijos[:items[0]]:
        raise ErrorArmado(f"las instancias del modelo no estan juntas: {ruta}")
    for item in raiz.iter("Item"):
        clase = item.get("class", "")
        if clase not in CLASES_MODELO:
            raise ErrorArmado(f"clase no permitida '{clase}' en {ruta} (solo mallas y texturas)")
    compartidos = {}
    for tabla in raiz.findall("SharedStrings"):
        for s in tabla.findall("SharedString"):
            compartidos[s.get("md5", "")] = (s.text or "").strip()
    # Recorte del texto original: desde el primer Item de la raiz hasta el cierre del ultimo.
    inicio = texto.find("<Item ")
    fin_items = texto.find("<SharedStrings")
    if fin_items < 0:
        fin_items = texto.rfind("</roblox>")
    fin = texto.rfind("</Item>", 0, fin_items) + len("</Item>")
    bloque = texto[inicio:fin]

    def nuevo(viejo):
        if viejo in ("", "null"):
            return viejo
        return "RBX" + hashlib.blake2b(f"{clave}#{viejo}".encode("utf-8"), digest_size=16).hexdigest().upper()

    bloque = RE_REFERENT.sub(lambda m: m.group(1) + nuevo(m.group(2)) + m.group(3), bloque)
    bloque = RE_REF.sub(lambda m: m.group(1) + nuevo(m.group(2).strip()) + m.group(3), bloque)
    return bloque, compartidos


def _buscar_o_crear(padre, nombre, clase, ruta):
    # Las carpetas de varias raices (src e --incluir) se unen.
    existente = padre.hijos.get(nombre)
    if existente is not None and existente.fuente is None and existente.clase == clase:
        return existente
    nodo = Nodo(nombre, clase, None, ruta)
    _agregar(padre, nodo)
    return nodo


def construir_arbol(raices):
    raiz = Nodo("", "raiz")
    for r in raices:
        if not os.path.isdir(r):
            raise ErrorArmado(f"no existe la carpeta {r}")
        _leer_carpeta(r, raiz)
    return raiz


def _scripts(nodo):
    for h in nodo.hijos.values():
        if h.fuente is not None:
            yield h
        yield from _scripts(h)


def _resolver(archivo, texto):
    """Devuelve (expresion Luau, nodo destino) para un require literal."""
    if texto.startswith("@game/"):
        partes = texto[len("@game/"):].split("/")
        return partes, None
    if not (texto.startswith("./") or texto.startswith("../")):
        raise ErrorArmado(f"{archivo.ruta}: require('{texto}') no es relativo ni @game/")
    # ./ = carpeta del archivo; cada ../ sube una.
    actual = archivo.padre
    resto = texto
    if resto.startswith("./"):
        resto = resto[2:]
    else:
        while resto.startswith("../"):
            actual = actual.padre
            resto = resto[3:]
            if actual is None:
                raise ErrorArmado(f"{archivo.ruta}: require('{texto}') sale del arbol")
    return resto.split("/"), actual


def reescribir(archivo, raiz):
    fuente = archivo.fuente
    # Comentarios de bloque y de linea completa no cuentan.
    sin_bloques = re.sub(r"--\[(=*)\[.*?\]\1\]", lambda m: "\n" * m.group(0).count("\n"), fuente, flags=re.S)
    lineas_vigentes = [ln for ln in sin_bloques.split("\n") if not ln.lstrip().startswith("--")]
    for ln in lineas_vigentes:
        cuantos = len(RE_REQUIRE.findall(ln))
        if cuantos != len(RE_LITERAL.findall(ln)):
            raise ErrorArmado(f"{archivo.ruta}: require que no es un texto literal: {ln.strip()}")

    en_jugador = archivo.camino().startswith("StarterPlayer/")

    def cambiar(m):
        texto = m.group(2)
        partes, base = _resolver(archivo, texto)
        if base is None:  # @game/Servicio/...
            if partes[0] not in SERVICIOS or partes[0] not in raiz.hijos:
                raise ErrorArmado(f"{archivo.ruta}: require('{texto}'): servicio inexistente")
            destino = raiz.hijos[partes[0]]
            for p in partes[1:]:
                destino = destino.hijos.get(p)
                if destino is None:
                    raise ErrorArmado(f"{archivo.ruta}: require('{texto}') apunta a algo que no existe")
            expr = f'game:GetService("{partes[0]}")' + "".join(f':WaitForChild("{p}")' for p in partes[1:])
        else:
            destino = base
            for p in partes:
                if p == "..":
                    raise ErrorArmado(f"{archivo.ruta}: require('{texto}') mal formado")
                destino = destino.hijos.get(p) if destino is not None else None
                if destino is None:
                    raise ErrorArmado(f"{archivo.ruta}: require('{texto}') apunta a algo que no existe")
            subidas = 1 + (texto.count("../") if texto.startswith("../") else 0)
            expr = "script" + ".Parent" * subidas + "".join(f':WaitForChild("{p}")' for p in partes)
            if en_jugador and not destino.camino().startswith("StarterPlayer/StarterPlayerScripts/"):
                raise ErrorArmado(
                    f"{archivo.ruta}: bajo StarterPlayer solo se puede ./ o ../ dentro de StarterPlayerScripts; use @game/")
        if destino.clase != "ModuleScript":
            raise ErrorArmado(f"{archivo.ruta}: require('{texto}') no apunta a un ModuleScript")
        return f"require({expr})"

    salida = []
    for ln, vigente in zip(fuente.split("\n"), sin_bloques.split("\n")):
        if vigente != ln or ln.lstrip().startswith("--"):
            salida.append(ln)
        else:
            salida.append(RE_LITERAL.sub(cambiar, ln))
    return "\n".join(salida)


def _referente(ruta):
    return "RBX" + hashlib.blake2b(ruta.encode("utf-8"), digest_size=16).hexdigest().upper()


def _xml(texto):
    return texto.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def _cdata(texto):
    texto = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f]", "", texto)
    return "<![CDATA[" + texto.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def _emitir(nodo, ruta, fuentes, out, nivel):
    sangria = "  " * nivel
    clase = nodo.clase
    out.append(f'{sangria}<Item class="{clase}" referent="{_referente(ruta)}">')
    out.append(f"{sangria}  <Properties>")
    out.append(f'{sangria}    <string name="Name">{_xml(nodo.nombre)}</string>')
    if nodo.fuente is not None:
        out.append(f'{sangria}    <ProtectedString name="Source">{_cdata(fuentes[id(nodo)])}</ProtectedString>')
    if clase == "Workspace":
        out.append(f'{sangria}    <bool name="StreamingEnabled">false</bool>')
    out.append(f"{sangria}  </Properties>")
    for nombre in sorted(nodo.hijos):
        _emitir(nodo.hijos[nombre], f"{ruta}/{nombre}", fuentes, out, nivel + 1)
    for bloque, _ in nodo.modelos:
        out.append(bloque)
    out.append(f"{sangria}</Item>")


def _nodos(nodo):
    yield nodo
    for h in nodo.hijos.values():
        yield from _nodos(h)


def _compartidos(raiz):
    juntos = {}
    for n in _nodos(raiz):
        for _, comp in n.modelos:
            for k, v in comp.items():
                if juntos.get(k, v) != v:
                    raise ErrorArmado(f"SharedString '{k}' con dos contenidos distintos")
                juntos[k] = v
    return juntos


def armar(raices, salida):
    raiz = construir_arbol(raices)
    if "Workspace" not in raiz.hijos:
        _agregar(raiz, Nodo("Workspace", "Workspace"))
    # ReplicatedStorage.Modelos existe siempre (aunque vacia): asi Malla no espera por ella.
    rs = raiz.hijos.get("ReplicatedStorage")
    if rs is not None and "Modelos" not in rs.hijos:
        _agregar(rs, Nodo("Modelos", "Folder"))
    scripts = list(_scripts(raiz))
    fuentes = {id(s): reescribir(s, raiz) for s in scripts}
    compartidos = _compartidos(raiz)
    n_modelos = sum(len(n.modelos) for n in _nodos(raiz))
    out = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
    ]
    for nombre in sorted(raiz.hijos):
        _emitir(raiz.hijos[nombre], nombre, fuentes, out, 1)
    if compartidos:
        out.append("  <SharedStrings>")
        for k in sorted(compartidos):
            out.append(f'    <SharedString md5="{_xml(k)}">{_xml(compartidos[k])}</SharedString>')
        out.append("  </SharedStrings>")
    out.append("</roblox>")
    carpeta = os.path.dirname(os.path.abspath(salida))
    os.makedirs(carpeta, exist_ok=True)
    with open(salida, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    modulos = sum(1 for s in scripts if s.clase == "ModuleScript")
    return len(scripts) - modulos, modulos, n_modelos


def main(argv=None):
    ap = argparse.ArgumentParser(description="Arma el .rbxlx desde src/")
    aqui = os.path.dirname(os.path.abspath(__file__))
    ap.add_argument("--salida", default=os.path.join(aqui, "build", "GoDeeper.rbxlx"))
    ap.add_argument("--incluir", action="append", default=[])
    a = ap.parse_args(argv)
    raices = [os.path.join(aqui, "src")] + [os.path.abspath(c) for c in a.incluir]
    try:
        n, m, k = armar(raices, a.salida)
    except ErrorArmado as e:
        print(f"error de armado: {e}", file=sys.stderr)
        return 1
    extra = f", {k} archivos de modelos" if k else ""
    print(f"armado: {n} scripts, {m} modulos{extra} -> {a.salida.replace(os.sep, '/')}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
