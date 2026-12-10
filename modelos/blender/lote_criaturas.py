"""Lote `criaturas`: peces, medusas, rayas, calamar y anguilas, con el color de sus datos (frente -Y)."""
import math

from comun import aclarar, mezclar, oscurecer

LUZ = "#FFE08A"
ACENTO = "#7BF4F4"
BLANCO = (240, 245, 250)
BOCA = (40, 12, 30)


def _color(info):
    return tuple(info["color"])


def _pez(m, c, secc, cola, dorsal, ojo, ventral=None, lomo=None, pectoral=0.35):
    lomo = lomo or c
    m.loft(lomo, secc, lados=8, abajo=aclarar(c, 0.5))
    m.aleta(oscurecer(c, 0.15), cola, 0.05, "YZ")
    m.aleta(oscurecer(c, 0.1), dorsal, 0.04, "YZ")
    if ventral:
        m.aleta(oscurecer(c, 0.1), ventral, 0.04, "YZ")
    for s in (1, -1):
        x0 = ojo[0] * 0.9
        m.aleta(aclarar(c, 0.25), [(0, 0), (s * pectoral, 0.18), (s * pectoral * 0.8, 0.4)], 0.03, "XY",
                pos=(s * x0, ojo[1] + 0.35, ojo[2] - 0.15), rot=(0, s * 20, 0))
        m.ojo((s * ojo[0], ojo[1], ojo[2]), ojo[3], mira=(s, -0.5, 0))


def glimmerfish(m, info):
    c = _color(info)
    secc = [(-1.0, 0.03, 0.03, 0), (-0.85, 0.17, 0.2, 0), (-0.55, 0.25, 0.32, 0.02), (-0.1, 0.25, 0.33, 0.03),
            (0.35, 0.17, 0.24, 0.02), (0.75, 0.07, 0.1, 0), (0.9, 0.05, 0.06, 0)]
    _pez(m, c, secc, [(0.85, 0), (1.35, 0.4), (1.2, 0), (1.35, -0.4)],
         [(-0.35, 0.28), (-0.05, 0.6), (0.3, 0.26)], (0.19, -0.62, 0.1, 0.075),
         ventral=[(0.2, -0.2), (0.45, -0.38), (0.55, -0.14)], lomo=oscurecer(c, 0.2))
    for s in (1, -1):
        for y in (-0.35, -0.05, 0.25):
            m.esfera(LUZ, 0.045, (s * 0.24, y, 0.02), seg=6, anillos=4)


def moonscale(m, info):
    c = _color(info)
    secc = [(-1.0, 0.04, 0.05, 0), (-0.85, 0.2, 0.35, 0), (-0.5, 0.3, 0.6, 0.02), (0, 0.3, 0.65, 0.02),
            (0.45, 0.2, 0.42, 0), (0.8, 0.08, 0.14, 0), (0.92, 0.06, 0.08, 0)]
    _pez(m, c, secc, [(0.85, 0), (1.55, 0.65), (1.3, 0), (1.55, -0.65)],
         [(-0.4, 0.55), (0.05, 1.05), (0.5, 0.38)], (0.24, -0.65, 0.15, 0.09),
         ventral=[(-0.1, -0.55), (0.3, -0.98), (0.48, -0.38)], lomo=mezclar(c, (120, 160, 230), 0.35),
         pectoral=0.45)
    for s in (1, -1):
        m.aro(LUZ, 0.17, 0.04, pos=(s * 0.31, -0.15, 0.1), rot=(0, 90, 0), lados=8, arco=220)


def gloomangler(m, info):
    c = _color(info)
    cuerpo = oscurecer(c, 0.45)
    secc = [(-1.0, 0.34, 0.3, -0.05), (-0.8, 0.44, 0.46, 0), (-0.4, 0.46, 0.5, 0.03), (0.1, 0.32, 0.36, 0.03),
            (0.55, 0.16, 0.18, 0), (0.8, 0.07, 0.08, 0)]
    m.loft(cuerpo, secc, lados=8, abajo=oscurecer(c, 0.2))
    m.aleta(oscurecer(c, 0.55), [(0.75, 0), (1.2, 0.35), (1.25, -0.3)], 0.05, "YZ")
    m.esfera(BOCA, 0.3, (0, -0.99, -0.06), esc=(1.15, 0.3, 0.7), seg=8, anillos=4)
    for i in range(6):
        x = -0.27 + i * 0.108
        m.cono(BLANCO, (x, -1.02, 0.12), (x, -1.06, -0.04), 0.035)
        m.cono(BLANCO, (x + 0.05, -1.0, -0.26), (x + 0.05, -1.05, -0.12), 0.03)
    m.tubo(oscurecer(c, 0.3), [(0, -0.55, 0.48), (0, -0.72, 0.9), (0, -1.1, 1.0), (0, -1.35, 0.78)],
           [0.035, 0.03, 0.025, 0.02], lados=4)
    m.esfera(LUZ, 0.12, (0, -1.38, 0.68), seg=8, anillos=6)
    for k in range(4):
        y = -0.3 + k * 0.22
        m.cono(oscurecer(c, 0.6), (0, y, 0.45 - k * 0.07), (0, y + 0.12, 0.72 - k * 0.09), 0.04)
    for s in (1, -1):
        m.ojo((s * 0.3, -0.72, 0.28), 0.07, mira=(s, -0.5, 0.2), pupila=LUZ)
        m.aleta(oscurecer(c, 0.3), [(0, 0), (s * 0.4, 0.15), (s * 0.3, 0.38)], 0.03, "XY",
                pos=(s * 0.4, -0.25, -0.2), rot=(0, s * 20, 0))


def starmaw(m, info):
    c = _color(info)
    secc = [(-1.0, 0.36, 0.42, 0), (-0.75, 0.42, 0.5, 0), (-0.3, 0.39, 0.46, 0.02), (0.2, 0.27, 0.3, 0),
            (0.6, 0.12, 0.14, 0), (0.85, 0.06, 0.07, 0)]
    m.loft(oscurecer(c, 0.25), secc, lados=8, abajo=aclarar(c, 0.35))
    m.esfera(BOCA, 0.36, (0, -0.99, 0), esc=(0.95, 0.25, 1.05), seg=8, anillos=4)
    for k in range(10):  # boca de cunas
        a = 2 * math.pi * k / 10
        base = (0.33 * math.cos(a), -1.0, 0.4 * math.sin(a))
        punta = (0.12 * math.cos(a), -1.12, 0.15 * math.sin(a))
        m.cono(BLANCO, base, punta, 0.07)
    m.aleta(oscurecer(c, 0.4), [(0.8, 0), (1.3, 0.45), (1.2, 0), (1.3, -0.45)], 0.05, "YZ")
    for k in range(5):
        y = -0.55 + k * 0.25
        m.cono(oscurecer(c, 0.5), (0, y, 0.42 - k * 0.05), (0, y + 0.15, 0.8 - k * 0.08), 0.06)
    for k, (s, y, z) in enumerate([(1, -0.4, 0.3), (-1, -0.2, 0.35), (1, 0.05, 0.25), (-1, 0.25, 0.2),
                                   (1, -0.65, 0.4), (-1, -0.6, 0.4)]):
        m.esfera(LUZ, 0.05, (s * (0.36 - 0.1 * (k % 2)), y, z), seg=6, anillos=4)
    for s in (1, -1):
        m.ojo((s * 0.33, -0.7, 0.3), 0.08, mira=(s, -0.4, 0.2))
        m.aleta(c, [(0, 0), (s * 0.4, 0.2), (s * 0.3, 0.42)], 0.03, "XY", pos=(s * 0.35, -0.2, -0.15),
                rot=(0, s * 25, 0))


def _campana(m, c, lados, colores, alto=1.0):
    secc = [(0, 1.0, 1.0, 0), (0.25 * alto, 0.97, 0.97, 0), (0.5 * alto, 0.85, 0.85, 0),
            (0.75 * alto, 0.6, 0.6, 0), (0.92 * alto, 0.3, 0.3, 0), (alto, 0.05, 0.05, 0)]
    m.loft(colores, secc, lados=lados, rot=(90, 0, 0))
    m.cilindro(oscurecer(c, 0.15), 0.85, 0.85, 0.06, pos=(0, 0, -0.01), lados=lados)


def _tentaculos(m, c, n, largo, radio, fase=0.0, desde=0.8):
    for k in range(n):
        a = 2 * math.pi * k / n + fase
        pts = []
        for i in range(6):
            t = i / 5
            r = desde + 0.08 * math.sin(t * 6 + k)
            pts.append((r * math.cos(a) + 0.08 * math.sin(t * 7 + k), r * math.sin(a), -t * largo))
        m.tubo(c, pts, [radio * (1 - 0.7 * i / 5) for i in range(6)], lados=4)


def bubblejelly(m, info):
    c = _color(info)
    _campana(m, c, 10, [c, aclarar(c, 0.35)])
    for k in range(10):
        a = 2 * math.pi * k / 10
        m.esfera(aclarar(c, 0.5), 0.1, (math.cos(a) * 0.98, math.sin(a) * 0.98, 0.02), seg=6, anillos=4)
    _tentaculos(m, aclarar(c, 0.3), 8, 1.6, 0.04)
    for k in range(4):
        a = math.pi / 2 * k + 0.4
        m.tubo(c, [(0.15 * math.cos(a), 0.15 * math.sin(a), 0), (0.25 * math.cos(a), 0.25 * math.sin(a), -0.5),
                   (0.2 * math.cos(a) + 0.1, 0.2 * math.sin(a), -1.0)], [0.1, 0.08, 0.03], lados=5)
    for (x, y, z, r) in [(0.1, -0.15, 1.15, 0.12), (-0.25, 0.1, 1.32, 0.09), (0.15, 0.2, 1.45, 0.06)]:
        m.esfera(BLANCO, r, (x, y, z), seg=6, anillos=4)


def prismjelly(m, info):
    c = _color(info)
    _campana(m, c, 6, [c, aclarar(c, 0.4), mezclar(c, (120, 220, 255), 0.45)], alto=1.2)
    m.ico(LUZ, 0.25, (0, 0, -0.35), esc=(1, 1, 1.4), sub=0)
    _tentaculos(m, mezclar(c, (120, 220, 255), 0.3), 6, 1.8, 0.035, fase=0.5, desde=0.7)
    for k in range(6):
        a = 2 * math.pi * k / 6
        m.esfera(LUZ, 0.06, (math.cos(a) * 0.86, math.sin(a) * 0.86, 0.0), seg=6, anillos=4)


def _alas(m, c, ancho, grosor, panza, pos=(0, 0, 0), rot=(0, 0, 0), nariz=-1.0, fin=0.55, puntas=-0.15):
    """Cuerpo de raya: rombo grueso en el medio y fino en las puntas (que caen un poco)."""
    secciones = []
    pasos = 8
    for k in range(pasos + 1):
        y = nariz + (fin - nariz) * k / pasos
        if y < -0.05:
            w = ancho * ((y - nariz) / (-0.05 - nariz)) ** 0.75
        else:
            w = ancho * (1 - (y + 0.05) / (fin + 0.05)) ** 1.1
        w = max(0.04, w)
        th = grosor * (0.35 + 0.65 * w / ancho)
        caida = puntas * w / ancho
        secciones.append((y, [(-w, caida), (-w * 0.55, th * 0.4), (-w * 0.18, th), (w * 0.18, th),
                              (w * 0.55, th * 0.4), (w, caida), (w * 0.45, -th * 0.35), (-w * 0.45, -th * 0.35)]))
    m.perfil(c, secciones, colores=[c] * 5 + [panza] * 3, pos=pos, rot=rot)


def _raya(m, c, ancho, cola_largo, ojo_y=-0.62):
    _alas(m, c, ancho, 0.2, aclarar(c, 0.55))
    m.tubo(oscurecer(c, 0.2), [(0, 0.45, 0), (0, 0.45 + cola_largo * 0.5, 0.05), (0, 0.45 + cola_largo, 0.12)],
           [0.06, 0.035, 0.012], lados=4)
    for s in (1, -1):
        m.ojo((s * 0.16, ojo_y, 0.17), 0.065, mira=(s * 0.3, -0.4, 1))
        m.aleta(oscurecer(c, 0.15), [(0, 0), (s * 0.12, -0.28), (s * 0.02, -0.3)], 0.04, "XY",
                pos=(s * 0.12, -0.9, 0.0))


def lanternray(m, info):
    c = _color(info)
    _raya(m, mezclar(c, (200, 140, 60), 0.35), 1.25, 1.4)
    m.esfera(LUZ, 0.13, (0, 1.85, 0.12), seg=8, anillos=6)
    m.aro(aclarar(c, 0.4), 0.16, 0.025, pos=(0, 1.85, 0.12), rot=(90, 0, 0), lados=8)
    for (x, y) in [(0.55, -0.1), (0.85, -0.05), (0.4, 0.15), (0.6, -0.3)]:
        for s in (1, -1):
            m.esfera(aclarar(c, 0.6), 0.045, (s * x, y, 0.1 - 0.06 * x), seg=6, anillos=4)


def abyssseraph(m, info):
    c = _color(info)
    _raya(m, c, 1.45, 1.6)
    # segundo par de alas, mas arriba y hacia atras, y un tercero abajo: seis alas en total
    _alas(m, aclarar(c, 0.3), 1.05, 0.08, aclarar(c, 0.6), pos=(0, 0.25, 0.16), rot=(-8, 0, 0), nariz=-0.5,
          fin=0.45, puntas=0.25)
    _alas(m, mezclar(c, (255, 150, 90), 0.35), 0.85, 0.06, aclarar(c, 0.5), pos=(0, 0.45, -0.12), nariz=-0.2,
          fin=0.5, puntas=-0.2)
    for s in (1, -1):
        for k in range(3):
            m.esfera(LUZ, 0.06, (s * (0.45 + 0.3 * k), -0.12, 0.13 - 0.05 * k), seg=6, anillos=4)
    m.aro(LUZ, 0.32, 0.04, pos=(0, -0.2, 0.6), lados=12)
    for k in range(3):
        m.esfera(LUZ, 0.08 - 0.015 * k, (0, 1.2 + 0.4 * k, 0.07 + 0.02 * k), seg=6, anillos=4)


def dusksquid(m, info):
    c = _color(info)
    secc = [(-1.0, 0.02, 0.02, 0), (-0.8, 0.14, 0.14, 0), (-0.4, 0.24, 0.24, 0), (0.1, 0.27, 0.27, 0),
            (0.3, 0.24, 0.24, 0)]
    m.loft(c, secc, lados=8, abajo=aclarar(c, 0.35))
    m.aleta(oscurecer(c, 0.15), [(0, -1.02), (0.42, -0.62), (0, -0.42), (-0.42, -0.62)], 0.04, "XY",
            pos=(0, 0, 0.05))
    m.esfera(aclarar(c, 0.15), 0.23, (0, 0.45, 0), esc=(1.1, 1, 0.95), seg=8, anillos=6)
    for s in (1, -1):
        m.ojo((s * 0.21, 0.42, 0.06), 0.1, mira=(s, 0, 0.2))
    for k in range(8):
        a = 2 * math.pi * k / 8
        x0, z0 = 0.14 * math.cos(a), 0.14 * math.sin(a)
        largo = 1.0 + 0.1 * (k % 2)
        pts = [(x0, 0.6, z0), (x0 * 1.5, 0.6 + largo * 0.4, z0 * 1.5 + 0.04 * math.sin(k)),
               (x0 * 1.7 + 0.05 * math.cos(k), 0.6 + largo * 0.75, z0 * 1.6), (x0 * 1.5, 0.6 + largo, z0 * 1.3)]
        m.tubo(c, pts, [0.05, 0.04, 0.025, 0.01], lados=4)
    for s in (1, -1):
        m.tubo(aclarar(c, 0.2), [(s * 0.06, 0.62, 0), (s * 0.12, 1.3, -0.05), (s * 0.1, 1.85, 0)],
               [0.03, 0.022, 0.018], lados=4)
        m.esfera(aclarar(c, 0.2), 0.06, (s * 0.1, 1.92, 0), esc=(1, 1.6, 0.6), seg=6, anillos=4)
    for (x, y, z) in [(0.15, -0.3, 0.18), (-0.12, -0.05, 0.22), (0.05, -0.6, 0.12), (-0.18, 0.15, -0.1)]:
        m.esfera(oscurecer(c, 0.4), 0.05, (x, y, z), seg=6, anillos=4)


def _anguila(m, c, largo, ancho, bandas, aleta_c, sierra=False):
    n = 12
    pts, radios = [], []
    for i in range(n):
        t = i / (n - 1)
        y = -largo / 2 + largo * t
        pts.append((0.22 * largo / 3 * math.sin(t * 5.0), y, 0.05 * math.sin(t * 3)))
        radios.append(ancho * (1 - 0.85 * t ** 1.3))
    lados = 6
    colores = []
    for col in bandas:
        colores += [col] * lados
    m.tubo(colores, pts, radios, lados=lados, aplastar=1.35)
    x0, y0, z0 = pts[0]
    m.esfera(bandas[0], ancho * 1.1, (x0, y0 - ancho * 0.6, z0), esc=(0.9, 1.4, 0.95), seg=8, anillos=6)
    m.caja(BOCA, (ancho * 1.4, ancho * 0.9, 0.03), pos=(x0, y0 - ancho * 1.3, z0 - ancho * 0.25))
    for s in (1, -1):
        m.ojo((x0 + s * ancho * 0.6, y0 - ancho * 0.9, z0 + ancho * 0.35), ancho * 0.3, mira=(s, -0.5, 0.3))
    # aleta dorsal continua (y ventral desde la mitad) que sigue la curva del cuerpo
    g = 0.02
    secciones, abajo = [], []
    for i in range(1, n):
        x, y, z = pts[i]
        base = z + radios[i] * 1.2
        alto = 0.12 + 0.05 * math.sin(i * 1.3) if not sierra else (0.22 if i % 2 else 0.06)
        alto *= 1 - 0.5 * i / n
        secciones.append((y, [(x - g, base), (x + g, base), (x + g, base + alto), (x - g, base + alto)]))
        if i >= n // 2:
            fondo = z - radios[i] * 1.2
            abajo.append((y, [(x - g, fondo - alto * 0.7), (x + g, fondo - alto * 0.7), (x + g, fondo),
                              (x - g, fondo)]))
    m.perfil(aleta_c, secciones)
    m.perfil(aleta_c, abajo)


def echoeel(m, info):
    c = _color(info)
    _anguila(m, c, 3.2, 0.2, [c, aclarar(c, 0.45)], aclarar(c, 0.5))
    for k, y in enumerate((-0.6, 0.2)):
        m.aro(ACENTO, 0.3 - 0.06 * k, 0.025, pos=(0.0, y, 0.0), rot=(90, 0, 0), lados=10)


def voideel(m, info):
    c = _color(info)
    oscuro = oscurecer(c, 0.5)
    _anguila(m, c, 3.6, 0.22, [oscuro, oscuro, oscurecer(c, 0.3)], oscurecer(c, 0.15), sierra=True)
    for i in range(7):
        t = (i + 1) / 9
        y = -1.8 + 3.6 * t
        x = 0.22 * 3.6 / 3 * math.sin(t * 5.0)
        for s in (1, -1):
            m.esfera(LUZ if i % 2 else ACENTO, 0.04, (x + s * 0.2 * (1 - 0.8 * t), y, 0.02), seg=6, anillos=4)


MODELOS = {
    "criatura-glimmerfish": glimmerfish,
    "criatura-bubblejelly": bubblejelly,
    "criatura-lanternray": lanternray,
    "criatura-dusksquid": dusksquid,
    "criatura-echoeel": echoeel,
    "criatura-prismjelly": prismjelly,
    "criatura-moonscale": moonscale,
    "criatura-gloomangler": gloomangler,
    "criatura-voideel": voideel,
    "criatura-starmaw": starmaw,
    "criatura-abyssseraph": abyssseraph,
}
