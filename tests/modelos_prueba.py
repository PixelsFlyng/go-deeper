"""Pruebas de la tuberia de modelos: ids.py, descargar.py (sin red), revisar.py y el catalogo.
Se corre solo o desde correr.py."""
import io
import os
import subprocess
import sys
import tempfile
import unittest
import zipfile

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "modelos"))
import catalogo  # noqa: E402
import descargar  # noqa: E402
import ids  # noqa: E402
import revisar  # noqa: E402

MUESTRA = """<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">
  <External>null</External>
  <Item class="Model" referent="RBX0">
    <Properties><string name="Name">criaturas</string></Properties>
    <Item class="MeshPart" referent="RBX1">
      <Properties>
        <string name="Name">criatura-glimmerfish</string>
        <Content name="MeshId"><url>rbxassetid://111</url></Content>
        <Content name="TextureID"><url>rbxassetid://222</url></Content>
      </Properties>
    </Item>
    <Item class="MeshPart" referent="RBX2">
      <Properties>
        <string name="Name">submarino_Node</string>
        <Content name="MeshContent"><uri>rbxassetid://333</uri></Content>
        <Content name="TextureContent"><null></null></Content>
      </Properties>
      <Item class="SurfaceAppearance" referent="RBX3">
        <Properties><Content name="ColorMapContent"><uri>rbxassetid://444</uri></Content></Properties>
      </Item>
    </Item>
    <Item class="MeshPart" referent="RBX4">
      <Properties>
        <string name="Name">farol</string>
        <string name="MeshId">http://www.roblox.com/asset/?id=555</string>
      </Properties>
    </Item>
    <Item class="MeshPart" referent="RBX5">
      <Properties><string name="Name">Cube</string><Content name="MeshId"><url>rbxassetid://9</url></Content></Properties>
    </Item>
    <Item class="MeshPart" referent="RBX6">
      <Properties><string name="Name">boya</string></Properties>
    </Item>
  </Item>
</roblox>
"""
CAT = {"criatura-glimmerfish": {}, "submarino": {}, "farol": {}, "boya": {}}


class Ids(unittest.TestCase):
    def escribir(self, d, nombre, texto):
        ruta = os.path.join(d, nombre)
        with open(ruta, "w", encoding="utf-8") as f:
            f.write(texto)
        return ruta

    def test_dos_formas_de_propiedad_y_node(self):
        with tempfile.TemporaryDirectory() as d:
            leidos = ids.leer_rbxmx(self.escribir(d, "criaturas.rbxmx", MUESTRA))
        self.assertEqual(leidos["criatura-glimmerfish"], (111, 222))
        self.assertEqual(leidos["submarino"], (333, 444))
        self.assertEqual(leidos["farol"], (555, 0))
        self.assertEqual(leidos["boya"], (0, 0))

    def test_recolectar_y_ajenos(self):
        with tempfile.TemporaryDirectory() as d:
            self.escribir(d, "criaturas.rbxmx", MUESTRA)
            self.escribir(d, "notas.txt", "nada")
            encontrados, ajenos = ids.recolectar(d, CAT)
        self.assertEqual(encontrados, {"criatura-glimmerfish": (111, 222), "submarino": (333, 444), "farol": (555, 0)})
        self.assertEqual(ajenos, ["Cube"])
        self.assertEqual(ids.recolectar(os.path.join(d, "no-existe"), CAT), ({}, []))

    def test_luau_compila_y_tiene_los_ids(self):
        texto = ids.luau({"farol": (555, 0), "submarino": (333, 444)})
        self.assertIn('["farol"] = table.freeze({ malla = 555, textura = 0 }),', texto)
        self.assertIn("return table.freeze({\n", texto)
        self.assertIn("return table.freeze({})", ids.luau({}))
        exe = os.path.join(catalogo.APP, "..", "herramientas", "luau", "luau-compile.exe")
        with tempfile.TemporaryDirectory() as d:
            ruta = self.escribir(d, "M.luau", texto)
            r = subprocess.run([exe, "--null", ruta], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_rechaza_binario_doctype_y_xml_roto(self):
        with tempfile.TemporaryDirectory() as d:
            for texto, msg in (("<roblox!xx", "binario"), ('<!DOCTYPE r [<!ENTITY a "b">]><roblox/>', "DOCTYPE"),
                               ("<roblox><Item", "XML")):
                with self.assertRaises(ids.ErrorIds) as cm:
                    ids.leer_rbxmx(self.escribir(d, "x.rbxmx", texto))
                self.assertIn(msg, str(cm.exception))


class Descargar(unittest.TestCase):
    def test_dominio(self):
        p = "https://kenney.nl/assets/pirate-kit"
        self.assertTrue(descargar.dominio_ok("https://kenney.nl/media/x.zip", p))
        self.assertTrue(descargar.dominio_ok("https://cdn.kenney.nl/x.zip", p))
        self.assertFalse(descargar.dominio_ok("http://kenney.nl/x.zip", p))
        self.assertFalse(descargar.dominio_ok("https://kenney.nl.evil.com/x.zip", p))
        self.assertFalse(descargar.dominio_ok("https://evilkenney.nl/x.zip", p))
        self.assertFalse(descargar.dominio_ok("file:///c:/x.zip", p))

    def zip(self, d, archivos):
        ruta = os.path.join(d, "p.zip")
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as z:
            for n in archivos:
                z.writestr(n, b"x")
        with open(ruta, "wb") as f:
            f.write(buf.getvalue())
        return ruta

    def test_extrae_solo_mallas_y_texturas(self):
        with tempfile.TemporaryDirectory() as d:
            z = self.zip(d, ["Models/FBX/boat.fbx", "Models/GLB/boat.glb", "Textures/colormap.png",
                             "install.exe", "script.py", "License.txt"])
            destino = os.path.join(d, "out")
            self.assertEqual(descargar.extraer(z, destino), 3)
            self.assertTrue(os.path.exists(os.path.join(destino, "Models", "FBX", "boat.fbx")))
            self.assertFalse(os.path.exists(os.path.join(destino, "install.exe")))

    def test_zip_que_se_sale(self):
        with tempfile.TemporaryDirectory() as d:
            z = self.zip(d, ["../afuera.png"])
            with self.assertRaises(descargar.ErrorDescarga):
                descargar.extraer(z, os.path.join(d, "out"))
            self.assertFalse(os.path.exists(os.path.join(d, "afuera.png")))

    def test_sin_url_no_baja(self):
        self.assertIn("no encontrado", descargar.procesar({"nombre": "x", "url": None, "estado": "js"}))
        with self.assertRaises(descargar.ErrorDescarga):
            descargar.procesar({"nombre": "x", "url": "https://otro.com/a.zip", "pagina": "https://kenney.nl/a",
                                "licencia": "CC0"})
        with self.assertRaises(descargar.ErrorDescarga):
            descargar.procesar({"nombre": "x", "url": "https://kenney.nl/a.zip", "pagina": "https://kenney.nl/a",
                                "licencia": "CC-BY"})


class Revisar(unittest.TestCase):
    def test_fuentes(self):
        faltas = []
        fuentes = {"paquetes": [
            {"nombre": "a", "pagina": "https://kenney.nl/assets/a", "licencia": "CC0", "sha256": ""},
            {"nombre": "b", "pagina": "https://mirror.com/b", "licencia": "CC-BY"},
        ]}
        revisar.revisar_fuentes(fuentes, "", {"a", "c"}, faltas)
        texto = "\n".join(faltas)
        for esperado in ("a: se usa y no tiene sha256", "a: se usa y no esta en LICENCIAS.md",
                         "b: la pagina no es", "b: licencia distinta", "origen desconocido 'c'"):
            self.assertIn(esperado, texto)
        self.assertEqual(len(faltas), 5)


class Catalogo(unittest.TestCase):
    def test_lee_el_catalogo_de_luau(self):
        cat = catalogo.leer()
        self.assertEqual(len(cat), 55)
        self.assertEqual(cat["submarino"]["lado"], 4.0)
        self.assertEqual(cat["submarino"]["lote"], "combate")
        self.assertEqual(cat["criatura-glimmerfish"]["forma"], "pez")
        self.assertEqual(len(cat["jefe-cangrejo"]["color"]), 3)
        self.assertEqual(set(e["lote"] for e in cat.values()), set(catalogo.LOTES))


if __name__ == "__main__":
    unittest.main()
