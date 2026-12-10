"""Lote `combate`: los tres jefes, el mini submarino, torpedo, arpon, tesoros y la compuerta (frente -Y)."""
import math

from comun import aclarar, mezclar, oscurecer

LUZ = "#FFE08A"
ACENTO = "#7BF4F4"
TESORO = "#FFC94D"
TORPEDO = "#FFB86B"
SUB = "#FFC857"
CUPULA = "#6EE7FF"
BLANCO = (240, 245, 250)
BOCA = (60, 14, 28)
METAL = (120, 130, 140)
MADERA = (138, 90, 43)


def cangrejo(m, info):
    c = tuple(info["color"])
    caparazon = "#B0452C"
    m.ico(caparazon, 1.0, (0, 0, 0.6), esc=(1.55, 1.15, 0.55), sub=2, ruido=0.05)
    m.esfera(aclarar(c, 0.45), 0.95, (0, 0, 0.42), esc=(1.45, 1.05, 0.32), seg=10, anillos=4)
    for k in range(7):  # pinchos del borde
        a = math.radians(200 + k * 20)
        base = (1.45 * math.cos(a), 1.05 * math.sin(a), 0.75)
        m.cono(oscurecer(caparazon, 0.3), base, (1.75 * math.cos(a), 1.3 * math.sin(a), 1.05), 0.12)
    for (x, y) in [(0.5, 0.1), (-0.45, -0.2), (0.0, 0.35), (0.2, -0.45), (-0.6, 0.4)]:
        m.ico(aclarar(caparazon, 0.2), 0.16, (x, y, 1.12), esc=(1, 1, 0.5), sub=0)
    for s in (1, -1):
        m.tubo(c, [(s * 0.32, -0.85, 0.75), (s * 0.4, -1.0, 1.25)], [0.07, 0.06], lados=5)
        m.ojo((s * 0.4, -1.02, 1.35), 0.16, mira=(s * 0.3, -1, 0.2))
        for k in range(3):  # patas
            y = -0.25 + 0.42 * k
            m.tubo(c, [(s * 1.2, y, 0.45), (s * 1.85, y + 0.1, 0.95), (s * 2.3, y + 0.25, -0.25)],
                   [0.14, 0.11, 0.03], lados=5)
            m.esfera(oscurecer(c, 0.2), 0.13, (s * 1.85, y + 0.1, 0.95), seg=6, anillos=4)
        # brazo y pinza gigante
        m.tubo(c, [(s * 0.9, -0.75, 0.5), (s * 1.5, -1.3, 0.65), (s * 1.3, -1.9, 0.8)], [0.2, 0.18, 0.2], lados=6)
        m.esfera(caparazon, 0.55, (s * 1.25, -2.3, 0.85), esc=(0.85, 1.2, 0.75), seg=8, anillos=6)
        m.tubo(caparazon, [(s * 1.25, -2.7, 1.0), (s * 1.15, -3.2, 1.2), (s * 0.95, -3.5, 1.05)],
               [0.22, 0.15, 0.03], lados=5)
        m.tubo(aclarar(caparazon, 0.15), [(s * 1.25, -2.7, 0.62), (s * 1.2, -3.15, 0.45), (s * 1.02, -3.38, 0.62)],
               [0.17, 0.12, 0.03], lados=5)
        for k in range(3):
            m.cono(aclarar(c, 0.6), (s * (1.2 - 0.08 * k), -2.95 - 0.15 * k, 0.98 - 0.05 * k),
                   (s * (1.2 - 0.08 * k), -2.95 - 0.15 * k, 0.8), 0.04)
    m.caja(oscurecer(c, 0.35), (0.6, 0.15, 0.3), pos=(0, -1.0, 0.45))


def anguila(m, info):
    c = tuple(info["color"])
    n = 14
    pts, radios = [], []
    for i in range(n):
        t = i / (n - 1)
        pts.append((0.55 * math.sin(t * 5.0), 0.2 + 5.2 * t, 0.15 * math.sin(t * 4)))
        radios.append(0.58 * (1 - 0.88 * t ** 1.2))
    bandas = [c] * 8 + [oscurecer(c, 0.3)] * 8
    m.tubo(bandas, pts, radios, lados=8, aplastar=1.25)
    # cabeza: mandibula de arriba y de abajo, abierta
    m.loft(c, [(0.4, 0.55, 0.45, 0.12), (-0.5, 0.62, 0.42, 0.22), (-1.4, 0.48, 0.24, 0.28), (-1.85, 0.2, 0.1, 0.25)],
           lados=8, abajo=aclarar(c, 0.4))
    m.loft(aclarar(c, 0.3), [(0.3, 0.5, 0.22, -0.25), (-0.5, 0.52, 0.18, -0.48), (-1.35, 0.38, 0.12, -0.75),
                             (-1.7, 0.14, 0.06, -0.82)], lados=8)
    m.esfera(BOCA, 0.45, (0, -0.6, -0.2), esc=(1.1, 1.6, 0.7), seg=8, anillos=6)
    for k in range(6):
        t = k / 5
        y = -0.3 - 1.3 * t
        for s in (1, -1):
            x = s * (0.48 - 0.3 * t)
            m.cono(BLANCO, (x, y, 0.08 + 0.1 * t), (x * 0.95, y, -0.18 + 0.05 * t), 0.06)
            m.cono(BLANCO, (x * 0.95, y + 0.05, -0.55 - 0.2 * t), (x * 0.9, y + 0.05, -0.3 - 0.2 * t), 0.05)
    for s in (1, -1):
        m.esfera(LUZ, 0.15, (s * 0.45, -0.55, 0.5), seg=8, anillos=6)
        m.caja((30, 10, 20), (0.04, 0.08, 0.2), pos=(s * 0.58, -0.58, 0.5))
        m.aleta(aclarar(c, 0.4), [(0, 0), (s * 0.9, 0.5), (s * 0.7, 1.0), (0, 0.6)], 0.05, "XY",
                pos=(s * 0.45, 0.8, -0.1), rot=(0, s * 25, 0))
    # velo: aleta dorsal continua y alta que sigue el cuerpo
    secciones = []
    for i in range(0, n - 1):
        x, y, z = pts[i]
        base = z + radios[i] * 1.1
        alto = (0.55 + 0.25 * math.sin(i * 1.1)) * (1 - 0.6 * i / n)
        secciones.append((y, [(x - 0.03, base), (x + 0.03, base), (x + 0.03, base + alto), (x - 0.03, base + alto)]))
    m.perfil(mezclar(c, (123, 244, 244), 0.4), secciones)


def pulpo(m, info):
    c = tuple(info["color"])
    m.loft(c, [(0, 0.9, 0.9, 0), (0.5, 1.05, 1.0, 0), (1.2, 1.0, 0.95, 0), (1.8, 0.75, 0.72, 0),
               (2.3, 0.38, 0.36, 0), (2.45, 0.06, 0.06, 0)], lados=10, rot=(72, 0, 0))
    for (x, y, z) in [(0.5, 0.6, 1.5), (-0.4, 0.8, 1.8), (0.2, 1.1, 2.1), (-0.6, 0.3, 1.1)]:
        m.ico(oscurecer(c, 0.35), 0.18, (x, y, z), esc=(1, 1, 0.5), sub=0)
    for s in (1, -1):
        m.esfera(aclarar(LUZ, 0.3), 0.3, (s * 0.55, -0.72, 0.35), seg=8, anillos=6)
        m.esfera((25, 10, 35), 0.12, (s * 0.58, -1.0, 0.35), esc=(1.6, 0.6, 0.6), seg=6, anillos=4)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        frente = math.sin(a) < -0.5  # las dos de adelante se levantan
        rs = [0.6, 1.4, 2.2, 2.8, 3.15, 3.25]
        zs = [-0.3, -0.4, 0.2, 0.9, 1.4, 1.75] if frente else [-0.3, -0.8, -0.95, -0.7, -0.25, 0.1]
        pts = []
        for i, (r, z) in enumerate(zip(rs, zs)):
            giro = 0.25 * i * i / 10  # la punta se enrosca
            pts.append((r * math.cos(a + giro), r * math.sin(a + giro), z))
        radios = [0.34, 0.28, 0.2, 0.13, 0.07, 0.02]
        m.tubo(c, pts, radios, lados=6)
        for i in (1, 2, 3):
            x, y, z = pts[i]
            m.esfera(aclarar(c, 0.6), radios[i] * 0.45, (x, y, z - radios[i] * 0.85), seg=6, anillos=4)
        if frente:
            m.esfera(LUZ, 0.09, pts[-1], seg=6, anillos=4)


def submarino(m, info):
    m.loft(SUB, [(-1.0, 0.06, 0.06, 0), (-0.9, 0.3, 0.3, 0), (-0.6, 0.45, 0.45, 0), (0.3, 0.45, 0.45, 0),
                 (0.8, 0.3, 0.3, 0), (1.05, 0.12, 0.12, 0)], lados=10, abajo=oscurecer(SUB, 0.15))
    m.esfera(CUPULA, 0.3, (0, -0.3, 0.36), esc=(1, 1.25, 0.85), seg=8, anillos=6)
    m.aro(oscurecer(SUB, 0.35), 0.455, 0.035, pos=(0, 0.3, 0), rot=(90, 0, 0), lados=10)
    m.cilindro(LUZ, 0.11, 0.11, 0.08, pos=(0, -1.0, 0), rot=(90, 0, 0), lados=8)
    m.aro((60, 60, 70), 0.12, 0.03, pos=(0, -0.98, 0), rot=(90, 0, 0), lados=8)
    m.esfera(ACENTO, 0.08, (0, 0.15, 0.48), seg=6, anillos=4)
    for s in (1, -1):
        m.cilindro(CUPULA, 0.08, 0.08, 0.04, pos=(s * 0.44, -0.2, 0.05), rot=(0, 90, 0), lados=8)
    m.aleta(oscurecer(SUB, 0.25), [(0.55, 0), (1.05, 0.45), (1.12, 0.0), (1.05, -0.4)], 0.05, "YZ")
    m.aleta(oscurecer(SUB, 0.25), [(-0.48, 1.05), (0, 0.55), (0.48, 1.05), (0, 1.12)], 0.05, "XY")
    m.cilindro((70, 70, 80), 0.07, 0.03, 0.2, pos=(0, 1.15, 0), rot=(-90, 0, 0), lados=6)
    for k in range(3):
        a = 120 * k
        m.caja((70, 70, 80), (0.08, 0.03, 0.3), pos=(0.15 * math.sin(math.radians(a)), 1.22,
                                                   0.15 * math.cos(math.radians(a))), rot=(0, a, 15))


def torpedo(m, info):
    m.loft(TORPEDO, [(-1.0, 0.03, 0.03, 0), (-0.88, 0.12, 0.12, 0), (-0.68, 0.18, 0.18, 0), (0.6, 0.18, 0.18, 0),
                     (0.8, 0.13, 0.13, 0)], lados=8)
    m.aro((200, 70, 70), 0.185, 0.03, pos=(0, -0.55, 0), rot=(90, 0, 0), lados=8)
    m.esfera(oscurecer(TORPEDO, 0.4), 0.06, (0, -0.99, 0), seg=6, anillos=4)
    for rot in ((0, 0, 0), (0, 90, 0)):
        m.aleta(oscurecer(TORPEDO, 0.3), [(0.4, 0.1), (0.85, 0.32), (0.88, -0.32), (0.4, -0.1)], 0.03, "YZ",
                rot=rot)
    m.cilindro((60, 60, 70), 0.06, 0.03, 0.15, pos=(0, 0.88, 0), rot=(-90, 0, 0), lados=6)


def arpon(m, info):
    m.tubo(METAL, [(0, -0.55, 0), (0, 1.0, 0)], 0.045, lados=6)
    m.tubo(MADERA, [(0, 0.2, 0), (0, 0.65, 0)], 0.06, lados=6)
    m.loft(aclarar(METAL, 0.45), [(-1.0, 0.01, 0.01, 0), (-0.75, 0.09, 0.05, 0), (-0.55, 0.05, 0.05, 0)], lados=4)
    for s in (1, -1):
        m.cono(aclarar(METAL, 0.3), (s * 0.04, -0.72, 0), (s * 0.16, -0.55, 0), 0.03)
    for a in (0, 120, 240):
        m.aleta((220, 80, 70), [(0.8, 0), (1.0, 0.13), (1.02, 0)], 0.02, "YZ", rot=(0, a, 0))


def tesoro_cofre(m, info):
    m.caja(MADERA, (1.6, 1.0, 0.8), pos=(0, 0, 0.4))
    m.caja(oscurecer(MADERA, 0.35), (1.5, 0.9, 0.05), pos=(0, 0, 0.78))
    for x in (-0.6, 0.6):
        m.caja(TESORO, (0.12, 1.04, 0.84), pos=(x, 0, 0.42))
    m.caja(TESORO, (0.22, 0.08, 0.26), pos=(0, -0.52, 0.66))
    bisagra = (0, 0.5, 0.8)
    ang = math.radians(-62)
    cy, cz = -0.52, 0.16
    ry, rz = cy * math.cos(ang) - cz * math.sin(ang), cy * math.sin(ang) + cz * math.cos(ang)
    tapa = (0, bisagra[1] + ry, bisagra[2] + rz)
    m.caja(MADERA, (1.62, 1.04, 0.24), pos=tapa, rot=(-62, 0, 0))
    for x in (-0.6, 0.6):
        m.caja(TESORO, (0.12, 1.06, 0.26), pos=(x, tapa[1], tapa[2]), rot=(-62, 0, 0))
    for (x, y, r) in [(-0.4, 0.0, 0.32), (0.3, -0.1, 0.36), (0.0, 0.2, 0.3), (-0.1, -0.2, 0.28), (0.5, 0.2, 0.25)]:
        m.esfera([TESORO, aclarar(TESORO, 0.4)], r, (x, y, 0.82), esc=(1, 1, 0.45), seg=8, anillos=4)
    m.ico((240, 90, 140), 0.14, (0.15, -0.1, 1.0), sub=0)
    m.ico(ACENTO, 0.12, (-0.35, 0.1, 0.98), sub=0)
    for (x, y) in [(-0.95, -0.4), (0.9, -0.45), (0.7, -0.75)]:
        m.cilindro(TESORO, 0.1, 0.1, 0.03, pos=(x, y, 0.02), lados=8)


def tesoro_gema(m, info):
    caras = [TESORO, aclarar(TESORO, 0.45), oscurecer(TESORO, 0.15)]
    m.loft(caras, [(-1.0, 0.02, 0.02, 0), (-0.05, 0.75, 0.75, 0), (0.05, 0.8, 0.8, 0), (0.3, 0.6, 0.6, 0),
                   (0.42, 0.42, 0.42, 0)], lados=8, rot=(90, 0, 0))


def _remache(m, x, y, z, r=0.5):
    m.cilindro(aclarar(METAL, 0.35), r, r * 0.7, 0.35, pos=(x, y, z), lados=6)


def compuerta_panel(m, info):
    placa = (58, 74, 90)
    barra = (88, 104, 120)
    m.caja(placa, (40, 40, 1.2), pos=(0, 0, 0))
    for d in (-19.2, 19.2):
        m.caja(barra, (40, 1.6, 2.0), pos=(0, d, 0.3))
        m.caja(barra, (1.6, 40, 2.0), pos=(d, 0, 0.3))
    for d in (-6.4, 6.4):
        m.caja(oscurecer(barra, 0.1), (38, 1.2, 1.7), pos=(0, d, 0.2))
        m.caja(oscurecer(barra, 0.1), (1.2, 38, 1.7), pos=(d, 0, 0.2))
    for x in (-19.2, -6.4, 6.4, 19.2):
        for y in (-19.2, -6.4, 6.4, 19.2):
            _remache(m, x, y, 1.45)
    for (x, y, w, h) in [(-12, 3, 5, 3), (11, -13, 4, 6), (2, 12, 6, 2.5)]:
        m.caja((120, 78, 50), (w, h, 0.2), pos=(x, y, 0.65))
    m.caja((40, 52, 64), (6, 6, 0.3), pos=(0, 0, 0.7), rot=(0, 0, 45))


def compuerta_trozo(m, info):
    placa = (58, 74, 90)
    m.aleta(placa, [(-3, -2.6), (1.4, -3), (3, -0.8), (2.2, 2.4), (-0.6, 3), (-1.4, 1.2), (-3, 0.6)], 1.2, "XY")
    m.caja((88, 104, 120), (1.4, 5.0, 1.7), pos=(0.6, 0, 0.3), rot=(0, 0, 12))
    _remache(m, 0.7, -1.6, 1.25)
    m.caja((120, 78, 50), (1.8, 1.2, 0.2), pos=(-1.5, 1.0, 0.62))


MODELOS = {
    "jefe-cangrejo": cangrejo,
    "jefe-anguila": anguila,
    "jefe-pulpo": pulpo,
    "submarino": submarino,
    "torpedo": torpedo,
    "arpon": arpon,
    "tesoro-cofre": tesoro_cofre,
    "tesoro-gema": tesoro_gema,
    "compuerta-panel": compuerta_panel,
    "compuerta-trozo": compuerta_trozo,
}
