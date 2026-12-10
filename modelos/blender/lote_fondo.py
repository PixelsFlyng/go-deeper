"""Lote `fondo`: rocas, algas, corales, ancla, naufragio y cristales para el fondo de cada zona (base en z=0)."""
import math

from comun import aclarar, mezclar, oscurecer

ROCA = (96, 106, 116)
MUSGO = (78, 130, 96)
ACENTO = "#7BF4F4"
VIOLETA = (170, 140, 255)
OXIDO = (116, 84, 66)
MADERA = (104, 76, 54)


def _piedra(m, r, pos, esc, ruido=0.18, sub=2, musgo=True):
    m.ico([ROCA, oscurecer(ROCA, 0.12), aclarar(ROCA, 0.08)], r, pos, esc=esc, sub=sub, ruido=ruido)
    if musgo:
        x, y, z = pos
        m.ico([MUSGO, oscurecer(MUSGO, 0.15)], r * 0.55, (x + r * 0.2, y - r * 0.1, z + r * esc[2] * 0.78),
              esc=(esc[0] * 0.9, esc[1] * 0.9, 0.25), sub=1, ruido=0.1)


def roca_1(m, info):
    _piedra(m, 1.0, (0, 0, 0.55), (1.35, 1.0, 0.75))
    _piedra(m, 0.45, (1.3, -0.5, 0.25), (1, 1, 0.8), musgo=False)
    _piedra(m, 0.3, (-1.2, 0.6, 0.15), (1, 1, 0.7), musgo=False)


def roca_2(m, info):
    for k, (r, z) in enumerate([(0.9, 0.6), (0.75, 1.7), (0.6, 2.7), (0.45, 3.5)]):
        _piedra(m, r, (0.08 * k, -0.05 * k, z), (1, 1, 0.75), musgo=k == 3)
    _piedra(m, 0.4, (0.9, 0.3, 0.3), (1, 1, 0.8), musgo=False)


def roca_3(m, info):
    for x in (-1.4, 1.4):
        for k in range(3):
            _piedra(m, 0.55 - 0.05 * k, (x + 0.05 * k, 0, 0.5 + 0.85 * k), (1, 0.9, 0.8), sub=1, musgo=False)
    _piedra(m, 0.8, (0, 0, 2.6), (2.3, 0.85, 0.5))


def _alga(m, color, x, y, alto, fase, hojas=True, bolas=None):
    pts = [(x + 0.25 * math.sin(fase + t * 2.2), y + 0.15 * math.cos(fase + t * 1.7), t * alto)
           for t in (i / 7 for i in range(8))]
    m.tubo(color, pts, [0.09 - 0.008 * i for i in range(8)], lados=4)
    for i in range(1, 7):
        px, py, pz = pts[i]
        lado = 1 if i % 2 else -1
        if hojas:
            m.aleta(aclarar(color, 0.12), [(0, 0), (lado * 0.5, 0.35), (lado * 0.9, 0.5), (lado * 0.4, 0.1)], 0.03,
                    "XZ", pos=(px, py, pz), rot=(0, 0, fase * 40 + i * 30))
        if bolas is not None and i % 2 == 0:
            m.esfera(bolas, 0.11, (px + lado * 0.15, py, pz), seg=6, anillos=4)


def alga_1(m, info):
    verde = (63, 143, 74)
    for k, (x, y, alto) in enumerate([(0, 0, 5.0), (0.6, 0.3, 4.2), (-0.5, 0.4, 3.6), (0.2, -0.6, 4.6), (-0.7, -0.3, 3.0)]):
        _alga(m, mezclar(verde, (90, 170, 80), 0.2 * (k % 3)), x, y, alto, k * 1.3)
    m.ico(oscurecer(ROCA, 0.2), 0.6, (0, 0, 0.1), esc=(1.3, 1.1, 0.4), sub=1, ruido=0.15)


def alga_2(m, info):
    azul = (70, 120, 170)
    for k, (x, y, alto) in enumerate([(0, 0, 5.0), (0.5, 0.35, 4.5), (-0.45, 0.3, 4.0), (0.15, -0.5, 4.8)]):
        _alga(m, mezclar(azul, (90, 160, 200), 0.25 * (k % 2)), x, y, alto, k * 1.7, hojas=k % 2 == 0,
              bolas=aclarar(ACENTO, 0.3))
    m.ico(oscurecer(ROCA, 0.25), 0.55, (0, 0, 0.1), esc=(1.3, 1.1, 0.4), sub=1, ruido=0.15)


def _rama(m, color, base, direccion, largo, radio, nivel):
    x, y, z = base
    dx, dy, dz = direccion
    punta = (x + dx * largo, y + dy * largo, z + dz * largo)
    m.tubo(color, [base, punta], [radio, radio * 0.7], lados=5)
    if nivel == 0:
        m.esfera(aclarar(color, 0.35), radio * 0.9, punta, seg=6, anillos=4)
        return
    for giro in (-0.6, 0.6):
        nd = (dx + giro * 0.6 * (1 if nivel % 2 else 0.3), dy + giro * 0.5 * (0.3 if nivel % 2 else 1), dz)
        n = math.sqrt(sum(c * c for c in nd))
        _rama(m, color, punta, tuple(c / n for c in nd), largo * 0.72, radio * 0.7, nivel - 1)


def coral_1(m, info):
    rosa = (255, 127, 107)
    for k, d in enumerate([(0, 0, 1), (0.4, 0.1, 0.9), (-0.35, 0.25, 0.9), (0.1, -0.4, 0.9)]):
        n = math.sqrt(sum(c * c for c in d))
        _rama(m, mezclar(rosa, (255, 170, 90), 0.3 * (k % 2)), (0, 0, 0), tuple(c / n for c in d), 1.1, 0.22, 3)


def coral_2(m, info):
    """Coral cerebro: media esfera con surcos que serpentean."""
    base = (230, 170, 90)
    m.ico([base, oscurecer(base, 0.1), aclarar(base, 0.08)], 1.0, (0, 0, 0.35), esc=(1.2, 1.1, 0.75), sub=2,
          ruido=0.04)
    for banda, (t0, n) in enumerate([(20, 5), (38, 9), (56, 12), (72, 14)]):
        for seg in range(n):
            pts = []
            for i in range(5):
                phi = 2 * math.pi * (seg + i / 5.0) / n + banda * 0.4
                th = math.radians(t0 + 6 * math.sin(phi * 3 + banda))
                pts.append((1.25 * math.sin(th) * math.cos(phi), 1.15 * math.sin(th) * math.sin(phi),
                            0.35 + 0.8 * math.cos(th)))
            m.tubo(oscurecer(base, 0.3), pts, 0.05, lados=3)


def coral_3(m, info):
    violeta = (180, 90, 200)
    contorno = [(math.cos(a) * 1.6, 0.25 + math.sin(a) * 1.9) for a in (math.radians(d) for d in range(0, 181, 20))]
    m.aleta([violeta, aclarar(violeta, 0.2)], contorno, 0.08, "XZ")
    for a in range(20, 170, 30):
        r = math.radians(a)
        m.tubo(oscurecer(violeta, 0.3), [(0, -0.06, 0.1), (math.cos(r) * 1.5, -0.06, 0.25 + math.sin(r) * 1.8)],
               [0.07, 0.03], lados=4)
    m.ico(oscurecer(ROCA, 0.2), 0.4, (0, 0, 0.1), esc=(1.3, 1, 0.5), sub=1)


def ancla(m, info):
    m.tubo(OXIDO, [(0, 0, 0.5), (0, 0, 4.2)], 0.22, lados=6)
    m.aro(OXIDO, 0.45, 0.1, pos=(0, 0, 4.6), rot=(90, 0, 0), lados=8)
    m.tubo(oscurecer(OXIDO, 0.15), [(-1.3, 0, 3.7), (1.3, 0, 3.7)], 0.14, lados=6)
    for s in (-1, 1):
        m.esfera(oscurecer(OXIDO, 0.15), 0.2, (s * 1.35, 0, 3.7), seg=6, anillos=4)
    m.aro(OXIDO, 1.5, 0.2, pos=(0, 0, 1.7), rot=(90, 0, 180), lados=10, arco=180)
    for s in (-1, 1):
        m.aleta(aclarar(OXIDO, 0.1), [(0, 0), (s * 0.7, -0.5), (s * 0.2, 0.9)], 0.18, "XZ",
                pos=(s * 1.45, 0, 1.75))
    m.cono(OXIDO, (0, 0, 0.45), (0, 0, -0.1), 0.25)


def naufragio(m, info):
    m.casco(MADERA, 16, 5.0, 3.0, grosor=0.3)
    m.caja(oscurecer(MADERA, 0.2), (4.0, 7.0, 0.2), pos=(0, 2.5, 2.4))
    for k in range(5):  # costillas al aire en la parte rota
        y = -6.5 + 1.3 * k
        m.aro(oscurecer(MADERA, 0.3), 2.2 - 0.15 * k, 0.16, pos=(0, y, 2.6), rot=(90, 0, 180), lados=8, arco=150)
    m.tubo(MADERA, [(0.3, 1.0, 2.4), (1.2, 2.0, 7.0), (1.7, 2.6, 9.0)], [0.3, 0.25, 0.2], lados=6)
    m.tubo(MADERA, [(1.4, 2.3, 8.0), (3.8, 1.5, 7.2)], 0.12, lados=4)
    for (x, y, rot) in [(3.2, -2.0, 25), (-3.0, 4.0, -40), (2.6, 6.5, 70)]:
        m.caja(MADERA, (0.6, 3.0, 0.15), pos=(x, y, 0.1), rot=(0, 0, rot))
    m.loft([(150, 110, 70), (120, 90, 55)], [(0, 0.45, 0.45, 0), (0.5, 0.52, 0.52, 0), (1.0, 0.45, 0.45, 0)],
           lados=8, pos=(-3.0, -2.5, 0.0), rot=(90, 0, 0))
    m.ico([ROCA, MUSGO], 1.2, (2.0, -7.5, 0.3), esc=(1.5, 1.2, 0.5), sub=1, ruido=0.2)


def cristal(m, info):
    caras = [ACENTO, aclarar(ACENTO, 0.4), VIOLETA, mezclar(ACENTO, VIOLETA, 0.5)]
    for k, (x, y, alto, inc, gir) in enumerate([(0, 0, 3.2, 0, 0), (0.6, 0.2, 2.2, 25, 30), (-0.55, 0.3, 2.0, -22, 10),
                                               (0.1, -0.6, 1.7, 28, -80), (-0.2, 0.7, 1.4, 30, 160)]):
        r = 0.42 if k == 0 else 0.3
        secc = [(0, r, r, 0), (alto * 0.8, r, r, 0), (alto, 0.02, 0.02, 0)]
        m.loft(caras[k % 2:] + caras[:k % 2], secc, lados=6, pos=(x, y, 0.1), rot=(90 - inc, 0, gir))
    m.ico(oscurecer(ROCA, 0.3), 0.8, (0, 0, 0.05), esc=(1.3, 1.1, 0.35), sub=1, ruido=0.15)


MODELOS = {
    "roca-1": roca_1, "roca-2": roca_2, "roca-3": roca_3, "alga-1": alga_1, "alga-2": alga_2,
    "coral-1": coral_1, "coral-2": coral_2, "coral-3": coral_3, "ancla": ancla, "naufragio": naufragio,
    "cristal": cristal,
}
