"""Pruebas de armar.py: arbol, reescritura de require y errores. Se corre solo o desde correr.py."""
import os
import re
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import armar  # noqa: E402


def escribir(raiz, archivos):
    for ruta, texto in archivos.items():
        p = os.path.join(raiz, *ruta.split("/"))
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            f.write(texto)


class Base(unittest.TestCase):
    def armar(self, archivos, extra=None):
        with tempfile.TemporaryDirectory() as d:
            src = os.path.join(d, "src")
            escribir(src, archivos)
            raices = [src]
            if extra:
                inc = os.path.join(d, "inc")
                escribir(inc, extra)
                raices.append(inc)
            salida = os.path.join(d, "out", "x.rbxlx")
            cuenta = armar.armar(raices, salida)
            with open(salida, encoding="utf-8") as f:
                return cuenta, f.read()

    def rechaza(self, archivos, texto, extra=None):
        with tempfile.TemporaryDirectory() as d:
            src = os.path.join(d, "src")
            escribir(src, archivos)
            raices = [src]
            if extra:
                inc = os.path.join(d, "inc")
                escribir(inc, extra)
                raices.append(inc)
            salida = os.path.join(d, "out", "x.rbxlx")
            with self.assertRaises(armar.ErrorArmado) as cm:
                armar.armar(raices, salida)
            self.assertIn(texto, str(cm.exception))
            self.assertFalse(os.path.exists(salida), "no debe escribir nada si falla")


class Armado(Base):
    def test_clases_y_cuenta(self):
        (scripts, modulos, _), xml = self.armar({
            "ReplicatedStorage/Compartido/A.luau": "return 1",
            "ServerScriptService/Arranque.server.luau": "print(1)",
            "StarterPlayer/StarterPlayerScripts/Arranque.client.luau": "print(2)",
        })
        self.assertEqual((scripts, modulos), (2, 1))
        for clase in ("ModuleScript", "Script", "LocalScript", "StarterPlayerScripts", "ReplicatedStorage", "Folder"):
            self.assertIn(f'class="{clase}"', xml)
        self.assertIn('<bool name="StreamingEnabled">false</bool>', xml)

    def test_determinista(self):
        a = {"ReplicatedStorage/Compartido/A.luau": "return 1"}
        self.assertEqual(self.armar(a)[1], self.armar(a)[1])

    def test_require_relativos(self):
        _, xml = self.armar({
            "ReplicatedStorage/Compartido/A.luau": 'local B = require("./Sub/B")\nlocal C = require("../Otro/C")',
            "ReplicatedStorage/Compartido/Sub/B.luau": 'return require("../A")',
            "ReplicatedStorage/Otro/C.luau": "return 1",
        })
        self.assertIn('require(script.Parent:WaitForChild("Sub"):WaitForChild("B"))', xml)
        self.assertIn('require(script.Parent.Parent:WaitForChild("Otro"):WaitForChild("C"))', xml)
        self.assertIn('require(script.Parent.Parent:WaitForChild("A"))', xml)
        # ninguna ruta de require con acceso directo por nombre
        self.assertIsNone(re.search(r"require\([^\n]*?(?:Parent|\))\.(?!Parent\b)[A-Z]", xml))

    def test_require_hasta_la_raiz(self):
        _, xml = self.armar({
            "ReplicatedStorage/Compartido/G.luau": "return 1",
            "ServerScriptService/Servidor/Puro/P.luau": 'return require("../../../ReplicatedStorage/Compartido/G")',
        })
        self.assertIn('require(script.Parent.Parent.Parent.Parent:WaitForChild("ReplicatedStorage")'
                      ':WaitForChild("Compartido"):WaitForChild("G"))', xml)

    def test_require_game(self):
        _, xml = self.armar({
            "ReplicatedStorage/Compartido/A.luau": "return 1",
            "ServerScriptService/S.server.luau": 'local A = require("@game/ReplicatedStorage/Compartido/A")',
        })
        self.assertIn('require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("A"))', xml)

    def test_comentarios_no_se_tocan(self):
        _, xml = self.armar({
            "ReplicatedStorage/Compartido/A.luau": '-- require("./Nada")\n--[[ require(x) ]]\nreturn 1',
        })
        self.assertIn('-- require("./Nada")', xml)

    def test_cdata_partido(self):
        _, xml = self.armar({"ReplicatedStorage/Compartido/A.luau": 'return "]]>"'})
        self.assertIn("]]]]><![CDATA[>", xml)

    def test_incluir_une_carpetas(self):
        (s, m, _), xml = self.armar(
            {"ReplicatedStorage/Compartido/A.luau": "return 1"},
            {"ReplicatedStorage/Compartido/Z.luau": 'return require("./A")',
             "StarterPlayer/StarterPlayerScripts/Abuso.client.luau": "print(1)"})
        self.assertEqual((s, m), (1, 2))
        self.assertEqual(xml.count('class="ReplicatedStorage"'), 1)


class Errores(Base):
    def test_nombre_malo(self):
        self.rechaza({"ReplicatedStorage/Compartido/a_b.luau": "return 1"}, "PascalCase")

    def test_nombre_repetido(self):
        self.rechaza({
            "ServerScriptService/A.luau": "return 1",
            "ServerScriptService/A.server.luau": "print(1)",
        }, "repetido")

    def test_require_no_literal(self):
        self.rechaza({"ReplicatedStorage/Compartido/A.luau": "local n = 'x'\nreturn require(n)"}, "literal")

    def test_require_numero(self):
        self.rechaza({"ReplicatedStorage/Compartido/A.luau": "return require(123)"}, "literal")

    def test_require_inexistente(self):
        self.rechaza({"ReplicatedStorage/Compartido/A.luau": 'return require("./Falta")'}, "no existe")

    def test_require_a_un_script(self):
        self.rechaza({
            "ServerScriptService/S.server.luau": "print(1)",
            "ServerScriptService/M.luau": 'return require("./S")',
        }, "ModuleScript")

    def test_tests_y_sim(self):
        self.rechaza({"ReplicatedStorage/tests/A.luau": "return 1"}, "no puede entrar")
        self.rechaza({"ReplicatedStorage/Compartido/A.luau": "return 1"}, "no puede entrar", extra={"sim/A.luau": "return 1"})

    def test_servicio_desconocido(self):
        self.rechaza({"Cosas/A.luau": "return 1"}, "servicio")

    def test_cliente_no_sale_de_su_carpeta(self):
        self.rechaza({
            "ReplicatedStorage/Compartido/A.luau": "return 1",
            "StarterPlayer/StarterPlayerScripts/Cliente/B.luau": 'return require("../../../../ReplicatedStorage/Compartido/A")',
        }, "StarterPlayerScripts")


RBXMX = """<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <Meta name="ExplicitAutoJoints">true</Meta>
  <External>null</External>
  <External>nil</External>
  <Item class="Model" referent="RBX0">
    <Properties>
      <string name="Name">{nombre}</string>
      <Ref name="PrimaryPart">RBX1</Ref>
    </Properties>
    <Item class="{clase}" referent="RBX1">
      <Properties>
        <string name="Name">farol</string>
        <Content name="MeshId"><url>rbxassetid://123</url></Content>
        <SharedString name="PhysicalConfigData">abc==</SharedString>
      </Properties>
    </Item>
  </Item>
  <SharedStrings>
    <SharedString md5="abc==">ZGF0YQ==</SharedString>
  </SharedStrings>
</roblox>
"""


def muestra(nombre="pueblo", clase="MeshPart"):
    return RBXMX.replace("{nombre}", nombre).replace("{clase}", clase)


class Modelos(Base):
    def test_rbxmx_entra_con_referentes_unicos(self):
        (_, _, k), xml = self.armar({
            "ReplicatedStorage/Compartido/A.luau": "return 1",
            "ReplicatedStorage/Modelos/pueblo.rbxmx": muestra("pueblo"),
            "ReplicatedStorage/Modelos/fondo.rbxmx": muestra("fondo"),
        })
        self.assertEqual(k, 2)
        raiz = ET.fromstring(xml)  # el lugar sigue siendo XML valido
        refs = [i.get("referent") for i in raiz.iter("Item")]
        self.assertEqual(len(refs), len(set(refs)), "referentes repetidos")
        self.assertNotIn("RBX0", refs)
        modelos = [i for i in raiz.iter("Item") if i.find("Properties/string[@name='Name']").text == "Modelos"][0]
        nombres = sorted(i.find("Properties/string[@name='Name']").text for i in modelos.findall("Item"))
        self.assertEqual(nombres, ["fondo", "pueblo"])
        for m in modelos.findall("Item"):
            malla = m.find("Item")
            self.assertEqual(m.find("Properties/Ref[@name='PrimaryPart']").text, malla.get("referent"))
        tabla = raiz.findall("SharedStrings/SharedString")
        self.assertEqual([(s.get("md5"), s.text) for s in tabla], [("abc==", "ZGF0YQ==")])

    def test_carpeta_modelos_siempre(self):
        (_, _, k), xml = self.armar({"ReplicatedStorage/Compartido/A.luau": "return 1"})
        self.assertEqual(k, 0)
        self.assertIn('<string name="Name">Modelos</string>', xml)
        self.assertNotIn("SharedStrings", xml)

    def test_script_adentro_no_arma(self):
        for clase in ("Script", "LocalScript", "ModuleScript", "Tool"):
            self.rechaza({"ReplicatedStorage/Modelos/malo.rbxmx": muestra(clase=clase)}, "clase no permitida")

    def test_binario_y_doctype_no_arman(self):
        self.rechaza({"ReplicatedStorage/Modelos/b.rbxm": "x"}, ".rbxmx")
        self.rechaza({"ReplicatedStorage/Modelos/b.rbxmx": "<roblox!binario"}, "no binario")
        self.rechaza({"ReplicatedStorage/Modelos/d.rbxmx": '<!DOCTYPE x [<!ENTITY a "b">]>' + muestra()}, "DOCTYPE")
        self.rechaza({"ReplicatedStorage/Modelos/v.rbxmx": "<roblox></roblox>"}, "no tiene instancias")
        self.rechaza({"ReplicatedStorage/Modelos/x.rbxmx": "<roblox><Item"}, "XML no valido")

    def test_sharedstring_en_conflicto(self):
        otra = muestra("fondo").replace("ZGF0YQ==", "b3Rybw==")
        self.rechaza({
            "ReplicatedStorage/Modelos/pueblo.rbxmx": muestra("pueblo"),
            "ReplicatedStorage/Modelos/fondo.rbxmx": otra,
        }, "SharedString")


if __name__ == "__main__":
    unittest.main()
