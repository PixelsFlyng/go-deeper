"""Baja los paquetes CC0 de fuentes.json a modelos/descargas/ (fuera de git) y extrae solo mallas y texturas.

Uso (desde app/): python modelos/descargar.py
Una linea por paquete. Solo https y del mismo dominio que la pagina oficial del paquete; tope de 100 MB;
verifica el sha256 (si fuentes.json todavia no lo tiene, lo muestra para anotarlo). Un paquete sin `url`
(no se puede bajar sin cuenta ni JavaScript) se informa como "no encontrado" y sus modelos se hacen en Blender.
"""
import hashlib
import json
import os
import sys
import urllib.parse
import urllib.request
import zipfile

AQUI = os.path.dirname(os.path.abspath(__file__))
DESCARGAS = os.path.join(AQUI, "descargas")
TOPE = 100 * 1024 * 1024
EXTENSIONES = {".fbx", ".glb", ".gltf", ".bin", ".obj", ".mtl", ".png", ".jpg", ".jpeg"}


class ErrorDescarga(Exception):
    pass


def dominio_ok(url, pagina):
    u, p = urllib.parse.urlparse(url), urllib.parse.urlparse(pagina)
    if u.scheme != "https" or p.scheme != "https" or not u.hostname or not p.hostname:
        return False
    return u.hostname == p.hostname or u.hostname.endswith("." + p.hostname)


def bajar(url, destino):
    pedido = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(pedido, timeout=60) as r:
        if not dominio_ok(r.geturl(), url):
            raise ErrorDescarga("la descarga redirige a otro dominio")
        largo = int(r.headers.get("Content-Length") or 0)
        if largo > TOPE:
            raise ErrorDescarga(f"pesa {largo // (1024 * 1024)} MB (tope 100 MB)")
        h, total = hashlib.sha256(), 0
        with open(destino, "wb") as f:
            while True:
                bloque = r.read(1 << 16)
                if not bloque:
                    break
                total += len(bloque)
                if total > TOPE:
                    raise ErrorDescarga("pasa los 100 MB")
                h.update(bloque)
                f.write(bloque)
    return h.hexdigest()


def extraer(zip_ruta, carpeta):
    """Extrae solo mallas y texturas, sin rutas que se salgan de la carpeta. Devuelve cuantos archivos."""
    base = os.path.realpath(carpeta)
    n = 0
    with zipfile.ZipFile(zip_ruta) as z:
        for info in z.infolist():
            nombre = info.filename.replace("\\", "/")
            if info.is_dir() or os.path.splitext(nombre)[1].lower() not in EXTENSIONES:
                continue
            destino = os.path.realpath(os.path.join(carpeta, *[p for p in nombre.split("/") if p not in ("", ".")]))
            if os.path.commonpath([base, destino]) != base:
                raise ErrorDescarga(f"ruta fuera de la carpeta en el zip: {nombre}")
            if info.file_size > TOPE:
                raise ErrorDescarga(f"archivo enorme en el zip: {nombre}")
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            with z.open(info) as src, open(destino, "wb") as dst:
                dst.write(src.read(TOPE + 1)[:TOPE])
            n += 1
    return n


def procesar(p):
    nombre = p["nombre"]
    if not p.get("url"):
        return f"{nombre}: no encontrado ({p.get('estado', 'sin url')})"
    if p.get("licencia") != "CC0":
        raise ErrorDescarga("la licencia no es CC0")
    if not dominio_ok(p["url"], p["pagina"]):
        raise ErrorDescarga("la url no es del dominio de la pagina oficial")
    os.makedirs(DESCARGAS, exist_ok=True)
    zip_ruta = os.path.join(DESCARGAS, nombre + ".zip")
    sha = bajar(p["url"], zip_ruta)
    if p.get("sha256") and p["sha256"] != sha:
        os.remove(zip_ruta)
        raise ErrorDescarga("el sha256 no coincide con fuentes.json")
    n = extraer(zip_ruta, os.path.join(DESCARGAS, nombre))
    nuevo = "" if p.get("sha256") else f" (anotar sha256 {sha})"
    return f"{nombre}: {n} archivos{nuevo}"


def main():
    with open(os.path.join(AQUI, "fuentes.json"), encoding="utf-8") as f:
        fuentes = json.load(f)
    fallas = 0
    for p in fuentes["paquetes"]:
        try:
            print(procesar(p))
        except (ErrorDescarga, OSError, zipfile.BadZipFile) as e:
            print(f"{p.get('nombre', '?')}: error: {e}")
            fallas += 1
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())
