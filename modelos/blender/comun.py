"""Base de los modelos low-poly: paleta por lote, constructor con bmesh y normalizado (salida.py exporta).

Convencion: frente hacia -Y, arriba +Z; 1 unidad = 1 stud despues de normalizar (lado mayor = `lado`).
Cada cara lleva un color; al terminar, sus UV apuntan a su casilla de `paleta-<lote>.png` (una textura por lote).
"""
import math
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

TOPE_CRIATURA = 5000
TOPE_MODELO = 10000
CASILLA = 16  # px por color en la paleta


def rgb(c):
    """'#RRGGBB' o (r, g, b) 0..255 -> tupla de enteros."""
    if isinstance(c, str):
        c = c.lstrip("#")
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(max(0, min(255, int(round(v)))) for v in c)


def mezclar(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def aclarar(c, t):
    return mezclar(c, (255, 255, 255), t)


def oscurecer(c, t):
    return mezclar(c, (0, 0, 0), t)


class Paleta:
    def __init__(self):
        self.colores = []

    def indice(self, c):
        c = rgb(c)
        if c not in self.colores:
            self.colores.append(c)
        return self.colores.index(c)

    def lado(self):
        g = 4
        while g * g < len(self.colores):
            g *= 2
        return g

    def uv(self, i):
        g = self.lado()
        return ((i % g + 0.5) / g, (i // g + 0.5) / g)

    def imagen(self, nombre, ruta):
        g = self.lado()
        px = g * CASILLA
        img = bpy.data.images.new(nombre, px, px, alpha=False)
        gris = (0.5, 0.5, 0.5, 1.0)
        datos = [0.0] * (px * px * 4)
        for y in range(px):
            for x in range(px):
                i = (y // CASILLA) * g + x // CASILLA
                c = self.colores[i] if i < len(self.colores) else None
                v = (c[0] / 255, c[1] / 255, c[2] / 255, 1.0) if c else gris
                k = (y * px + x) * 4
                datos[k:k + 4] = v
        img.pixels[:] = datos
        img.filepath_raw = ruta
        img.file_format = "PNG"
        img.save()
        return img


def matriz(pos=(0, 0, 0), rot=(0, 0, 0), esc=(1, 1, 1)):
    """rot en grados (XYZ)."""
    if isinstance(esc, (int, float)):
        esc = (esc, esc, esc)
    r = Euler(tuple(math.radians(a) for a in rot), "XYZ").to_matrix().to_4x4()
    return Matrix.Translation(Vector(pos)) @ r @ Matrix.Diagonal((esc[0], esc[1], esc[2], 1.0))


class Modelo:
    """Junta primitivas en un solo bmesh; cada cara guarda su color en material_index."""

    def __init__(self, nombre, paleta, semilla=1):
        self.nombre = nombre
        self.paleta = paleta
        self.bm = bmesh.new()
        self.azar = random.Random(semilla)

    # --- interno ---
    def _poner(self, verts, color, mat=None, caras=None):
        if mat is not None:
            bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        if caras is None:
            caras = list({f for v in verts for f in v.link_faces})
            caras.sort(key=lambda f: f.index)
        colores = color if isinstance(color, list) else [color]
        idx = [self.paleta.indice(c) for c in colores]
        for n, f in enumerate(caras):
            f.material_index = idx[n % len(idx)]
        return caras

    # --- primitivas ---
    def caja(self, color, tam, pos=(0, 0, 0), rot=(0, 0, 0)):
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        return self._poner(r["verts"], color, matriz(pos, rot, tam))

    def esfera(self, color, radio, pos=(0, 0, 0), rot=(0, 0, 0), esc=(1, 1, 1), seg=8, anillos=6):
        r = bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=anillos, radius=radio)
        return self._poner(r["verts"], color, matriz(pos, rot, esc))

    def ico(self, color, radio, pos=(0, 0, 0), rot=(0, 0, 0), esc=(1, 1, 1), sub=1, ruido=0.0):
        r = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=radio)
        if ruido:
            for v in r["verts"]:
                v.co *= 1.0 + self.azar.uniform(-ruido, ruido)
        return self._poner(r["verts"], color, matriz(pos, rot, esc))

    def cilindro(self, color, r1, r2, alto, pos=(0, 0, 0), rot=(0, 0, 0), lados=8, esc=(1, 1, 1)):
        """Eje Z, centrado. r1 abajo, r2 arriba (0 = cono)."""
        r = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=lados,
                                  radius1=r1, radius2=r2, depth=alto)
        return self._poner(r["verts"], color, matriz(pos, rot, esc))

    def loft(self, color, secciones, lados=8, pos=(0, 0, 0), rot=(0, 0, 0), abajo=None, giro=0.0):
        """Cuerpo cerrado a lo largo de +Y. secciones = [(y, medio_ancho, medio_alto, dz), ...].
        Con `abajo`, las caras de la mitad inferior van de ese color (panza)."""
        bm = self.bm
        anillos = []
        inferiores = []
        for (y, a, h, dz) in secciones:
            anillo = []
            for i in range(lados):
                t = 2 * math.pi * i / lados + math.radians(giro)
                anillo.append(bm.verts.new((a * math.sin(t), y, dz + h * math.cos(t))))
            anillos.append(anillo)
        caras = []
        for k in range(len(anillos) - 1):
            a0, a1 = anillos[k], anillos[k + 1]
            for i in range(lados):
                j = (i + 1) % lados
                f = bm.faces.new((a0[i], a0[j], a1[j], a1[i]))
                caras.append(f)
                medio = 2 * math.pi * (i + 0.5) / lados + math.radians(giro)
                if math.cos(medio) < -0.2:
                    inferiores.append(f)
        caras.append(bm.faces.new(list(reversed(anillos[0]))))
        caras.append(bm.faces.new(anillos[-1]))
        verts = [v for an in anillos for v in an]
        self._poner(verts, color, matriz(pos, rot), caras)
        if abajo is not None:
            iabajo = self.paleta.indice(abajo)
            for f in inferiores:
                f.material_index = iabajo
        return caras

    def tubo(self, color, puntos, radios, lados=6, tapas=True, aplastar=1.0):
        """Tubo por una polilinea (coordenadas finales). radios: uno o uno por punto."""
        bm = self.bm
        if isinstance(radios, (int, float)):
            radios = [radios] * len(puntos)
        pts = [Vector(p) for p in puntos]
        ref = Vector((0, 0, 1))
        anillos = []
        for k, p in enumerate(pts):
            if k == 0:
                t = pts[1] - pts[0]
            elif k == len(pts) - 1:
                t = pts[-1] - pts[-2]
            else:
                t = (pts[k + 1] - pts[k - 1])
            t.normalize()
            if abs(t.dot(ref)) > 0.95:
                ref = Vector((1, 0, 0))
            n = ref.cross(t).normalized()
            b = t.cross(n).normalized()
            ref = b  # transporte: el siguiente anillo no gira de golpe
            anillo = []
            for i in range(lados):
                a = 2 * math.pi * i / lados
                off = n * math.cos(a) * radios[k] + b * math.sin(a) * radios[k] * aplastar
                anillo.append(bm.verts.new(p + off))
            anillos.append(anillo)
        caras = []
        for k in range(len(anillos) - 1):
            a0, a1 = anillos[k], anillos[k + 1]
            for i in range(lados):
                j = (i + 1) % lados
                caras.append(bm.faces.new((a0[i], a0[j], a1[j], a1[i])))
        if tapas:
            caras.append(bm.faces.new(list(reversed(anillos[0]))))
            caras.append(bm.faces.new(anillos[-1]))
        return self._poner([v for an in anillos for v in an], color, None, caras)

    def aro(self, color, radio, grosor, pos=(0, 0, 0), rot=(0, 0, 0), lados=12, lados_tubo=5, arco=360.0):
        """Toro (o arco) en el plano XY."""
        n = lados if arco >= 360 else lados + 1
        pts = []
        for i in range(n + (1 if arco >= 360 else 0)):
            a = math.radians(arco) * i / lados
            pts.append(Vector((radio * math.cos(a), radio * math.sin(a), 0)))
        m = matriz(pos, rot)
        return self.tubo(color, [m @ p for p in pts], grosor, lados=lados_tubo, tapas=arco < 360)

    def aleta(self, color, contorno, grosor, plano="YZ", pos=(0, 0, 0), rot=(0, 0, 0)):
        """Placa con forma de `contorno` [(u, v), ...] y grosor. plano: YZ (vertical a lo largo),
        XY (horizontal) o XZ (vertical de frente)."""
        bm = self.bm
        g = grosor / 2

        def punto(u, v, s):
            if plano == "YZ":
                return (s * g, u, v)
            if plano == "XY":
                return (u, v, s * g)
            return (u, s * g, v)

        arriba = [bm.verts.new(punto(u, v, 1)) for (u, v) in contorno]
        abajo = [bm.verts.new(punto(u, v, -1)) for (u, v) in contorno]
        caras = [bm.faces.new(arriba), bm.faces.new(list(reversed(abajo)))]
        n = len(contorno)
        for i in range(n):
            j = (i + 1) % n
            caras.append(bm.faces.new((arriba[i], abajo[i], abajo[j], arriba[j])))
        return self._poner(arriba + abajo, color, matriz(pos, rot), caras)

    def cono(self, color, base, punta, radio, lados=4):
        """Cono orientado de `base` a `punta` (dientes, pinchos, garras)."""
        return self.tubo(color, [base, punta], [radio, radio * 0.04], lados=lados)

    def perfil(self, color, secciones, colores=None, pos=(0, 0, 0), rot=(0, 0, 0)):
        """Solido a lo largo de Y con un perfil 2D cerrado por seccion: [(y, [(x, z), ...]), ...].
        Todos los perfiles con la misma cantidad de puntos. colores[i] = color del borde i (opcional)."""
        bm = self.bm
        anillos = [[bm.verts.new((x, y, z)) for (x, z) in pts] for (y, pts) in secciones]
        n = len(anillos[0])
        caras = []
        por_borde = []
        for k in range(len(anillos) - 1):
            a0, a1 = anillos[k], anillos[k + 1]
            for i in range(n):
                j = (i + 1) % n
                caras.append(bm.faces.new((a0[i], a0[j], a1[j], a1[i])))
                por_borde.append(i)
        caras.append(bm.faces.new(list(reversed(anillos[0]))))
        caras.append(bm.faces.new(anillos[-1]))
        self._poner([v for an in anillos for v in an], color, matriz(pos, rot), caras)
        if colores:
            for f, i in zip(caras, por_borde):
                if colores[i] is not None:
                    f.material_index = self.paleta.indice(colores[i])
        return caras

    def casco(self, color, largo, ancho, alto, grosor=0.12, franja=None, popa=0.55, pasos=7):
        """Casco de bote hueco (proa hacia -Y), con borda de `grosor`. Fondo en z=0, borda en z=alto."""
        secciones = []
        n = 6
        for k in range(pasos + 1):
            t = k / pasos  # 0 = proa, 1 = popa
            y = -largo / 2 + largo * t
            w = ancho / 2 * max(0.04, math.sin(math.pi * min(1.0, t * (1 + popa)) / 2) ** 0.8)
            if t > 0.75:
                w *= 1 - (t - 0.75) * 0.5
            h = alto * (1.15 - 0.15 * t) if t < 0.2 else alto
            fondo = alto * (0.55 * (1 - t / 0.25)) if t < 0.25 else 0.0
            fuera, dentro = [], []
            for i in range(n + 1):
                a = math.pi * i / n  # de borda izquierda a borda derecha, por abajo
                fuera.append((-w * math.cos(a), h - (h - fondo) * math.sin(a)))
            wi = max(0.02, w - grosor)
            for i in range(n, -1, -1):
                a = math.pi * i / n
                dentro.append((-wi * math.cos(a), h - (h - fondo - grosor) * math.sin(a) * 0.85))
            secciones.append((y, fuera + dentro))
        colores = None
        if franja:
            colores = [None] * (2 * (n + 1))
            colores[0] = franja
            colores[n - 1] = franja
            colores[n] = oscurecer(color, 0.2)  # canto de la borda
            colores[2 * n + 1] = oscurecer(color, 0.2)
        return self.perfil(color, secciones, colores)

    def ojo(self, pos, radio, mira=(0, -1, 0), blanco=(245, 245, 240), pupila=(15, 15, 25)):
        self.esfera(blanco, radio, pos, seg=6, anillos=4)
        d = Vector(mira).normalized() * radio * 0.55
        self.esfera(pupila, radio * 0.55, tuple(Vector(pos) + d), seg=6, anillos=4)

    # --- cierre ---
    def terminar(self, lado, coleccion, material):
        bm = self.bm
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        minimo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
        maximo = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
        centro = (minimo + maximo) / 2
        mayor = max(maximo - minimo)
        k = lado / mayor
        bmesh.ops.transform(bm, matrix=Matrix.Diagonal((k, k, k, 1)) @ Matrix.Translation(-centro), verts=bm.verts[:])
        capa = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            uv = self.paleta.uv(f.material_index)
            for lp in f.loops:
                lp[capa].uv = uv
            f.material_index = 0
            f.smooth = False
        malla = bpy.data.meshes.new(self.nombre + "_malla")
        bm.to_mesh(malla)
        tris = len(bm.faces)
        bm.free()
        malla.materials.append(material)
        obj = bpy.data.objects.new(self.nombre, malla)
        coleccion.objects.link(obj)
        return obj, tris, [round(d * k, 3) for d in (maximo - minimo)]
