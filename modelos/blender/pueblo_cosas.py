"""Lote `pueblo` (parte 2): botes, farol, barril, cajon, red colgada, boya y pobladores (frente -Y)."""
import math

from comun import oscurecer

TABLON = "#C9A66B"
PILOTE = "#7A5A3A"
BLANCO = (240, 236, 225)
VIDRIO = (159, 216, 232)
HIERRO = (52, 52, 58)
FAROL = "#FFC46B"
DUELA = (154, 106, 58)
ROJO = (200, 69, 58)
AZUL = (62, 124, 177)


def _remos(m, x, z, largo):
    for s in (-1, 1):
        m.tubo(PILOTE, [(s * x, 0.2, z), (s * (x + largo), 0.9, z - 0.7)], 0.06, lados=4)
        m.caja(TABLON, (0.35, 0.9, 0.06), pos=(s * (x + largo + 0.1), 1.25, z - 0.78), rot=(0, s * 15, 0))


def bote_1(m, info):
    m.casco((237, 230, 214), 6, 2.2, 0.9, franja=AZUL)
    m.caja(TABLON, (1.2, 4.0, 0.08), pos=(0, 0.2, 0.22))
    for y in (-0.9, 0.9):
        m.caja(TABLON, (1.9, 0.38, 0.1), pos=(0, y, 0.62))
    _remos(m, 1.0, 0.85, 1.6)
    m.aro(HIERRO, 0.12, 0.03, pos=(0, -3.0, 1.0), rot=(90, 0, 0), lados=6)


def _cabina(m, ancho, largo, alto, y, z, techo):
    m.caja(BLANCO, (ancho, largo, alto), pos=(0, y, z + alto / 2))
    m.caja(techo, (ancho + 0.3, largo + 0.4, 0.2), pos=(0, y, z + alto + 0.1))
    for s in (-1, 1):
        m.caja(VIDRIO, (0.1, largo * 0.55, alto * 0.35), pos=(s * ancho / 2, y, z + alto * 0.65))
    m.caja(VIDRIO, (ancho * 0.7, 0.1, alto * 0.35), pos=(0, y - largo / 2, z + alto * 0.65))


def _salvavidas(m, x, y, z):
    m.aro([ROJO, BLANCO], 0.4, 0.1, pos=(x, y, z), rot=(0, 90, 0), lados=8)


def bote_2(m, info):
    m.casco(ROJO, 8, 3.0, 1.4, franja=BLANCO)
    m.caja(TABLON, (2.4, 6.4, 0.12), pos=(0, 0.3, 1.0))
    _cabina(m, 2.0, 2.2, 1.8, 1.2, 1.06, AZUL)
    _salvavidas(m, 1.06, 1.2, 2.0)
    m.tubo(PILOTE, [(0, -1.5, 1.06), (0, -1.5, 4.6)], 0.08, lados=6)
    m.tubo(PILOTE, [(0, -1.5, 2.2), (0, 0.0, 2.6)], 0.05, lados=4)
    for (x, y) in [(0.7, -2.6), (-0.6, -2.4)]:
        m.esfera((255, 140, 60), 0.22, (x, y, 1.3), seg=6, anillos=4)
    m.ico((110, 120, 70), 0.6, (-0.4, 3.0, 1.25), esc=(1.1, 1, 0.4), sub=1)


def bote_3(m, info):
    m.casco(AZUL, 10, 3.6, 1.8, franja=BLANCO)
    m.caja(TABLON, (3.0, 8.0, 0.14), pos=(0, 0.3, 1.35))
    _cabina(m, 2.6, 3.0, 2.2, 1.8, 1.42, ROJO)
    m.caja(BLANCO, (1.6, 1.6, 1.0), pos=(0, 1.8, 4.1))
    m.caja(ROJO, (1.8, 1.8, 0.15), pos=(0, 1.8, 4.65))
    m.tubo(PILOTE, [(0, -2.0, 1.42), (0, -2.0, 6.4)], 0.1, lados=6)
    m.tubo(PILOTE, [(0, -2.0, 2.6), (0, -0.2, 2.9)], 0.06, lados=4)
    m.cilindro((236, 226, 200), 0.18, 0.18, 1.9, pos=(0, -1.1, 2.95), rot=(90, 0, -0), lados=6)
    m.cilindro(PILOTE, 0.35, 0.35, 0.15, pos=(0, -2.0, 5.6), lados=8)
    m.tubo(HIERRO, [(1.2, -3.2, 1.42), (1.2, -3.2, 3.2), (0.4, -4.4, 3.4)], 0.06, lados=4)
    m.ico((110, 120, 70), 0.8, (-0.6, -3.4, 1.65), esc=(1.1, 1.3, 0.4), sub=1)
    for (x, y) in [(0.9, 4.0), (-0.8, 4.2)]:
        m.caja(TABLON, (0.8, 0.8, 0.8), pos=(x, y, 1.82))
    _salvavidas(m, 1.32, 1.8, 2.6)


def farol(m, info):
    m.caja(PILOTE, (0.8, 0.8, 0.3), pos=(0, 0, 0.15))
    m.tubo(HIERRO, [(0, 0, 0.3), (0, 0, 5.0)], 0.1, lados=6)
    m.tubo(HIERRO, [(0, 0, 4.7), (0.5, 0, 4.95), (0.95, 0, 4.85)], 0.05, lados=4)
    m.caja(HIERRO, (0.7, 0.7, 0.1), pos=(0.95, 0, 4.4))
    m.caja(FAROL, (0.5, 0.5, 0.7), pos=(0.95, 0, 4.0))
    m.caja(HIERRO, (0.62, 0.62, 0.1), pos=(0.95, 0, 3.62))
    m.cilindro(HIERRO, 0.5, 0.02, 0.35, pos=(0.95, 0, 4.6), rot=(0, 0, 45), lados=4)


def barril(m, info):
    secc = [(0, 0.42, 0.42, 0), (0.2, 0.5, 0.5, 0), (0.5, 0.54, 0.54, 0), (0.8, 0.5, 0.5, 0), (1.0, 0.42, 0.42, 0)]
    m.loft([DUELA, oscurecer(DUELA, 0.14)], secc, lados=10, rot=(90, 0, 0))
    for z in (0.16, 0.84):
        m.aro(HIERRO, 0.51, 0.03, pos=(0, 0, z), lados=10, lados_tubo=4)
    m.cilindro(oscurecer(DUELA, 0.3), 0.38, 0.38, 0.03, pos=(0, 0, 1.0), lados=10)


def cajon(m, info):
    m.caja(TABLON, (1, 1, 1), pos=(0, 0, 0.5))
    oscuro = oscurecer(TABLON, 0.3)
    g = 0.12
    for a in (-0.5, 0.5):
        for b in (-0.5, 0.5):
            m.caja(oscuro, (g, g, 1.02), pos=(a, b, 0.5))
            m.caja(oscuro, (1.02, g, g), pos=(0, a, 0.5 + b))
            m.caja(oscuro, (g, 1.02, g), pos=(a, 0, 0.5 + b))
    for (pos, rot) in [((0, -0.52, 0.5), (0, 45, 0)), ((0, 0.52, 0.5), (0, -45, 0)),
                       ((0.52, 0, 0.5), (45, 0, 0)), ((-0.52, 0, 0.5), (-45, 0, 0))]:
        m.caja(oscuro, (1.25 if rot[1] else 0.08, 0.08 if rot[1] else 1.25, 0.1), pos=pos, rot=rot)


def red_colgada(m, info):
    for x in (-2.6, 2.6):
        m.tubo(PILOTE, [(x, 0, 0), (x, 0, 4.8)], 0.14, lados=6)
    m.tubo(PILOTE, [(-2.8, 0, 4.6), (2.8, 0, 4.6)], 0.1, lados=6)
    hilo = (205, 195, 160)
    filas, cols = 5, 8

    def punto(i, j):
        x = -2.4 + 4.8 * i / (cols - 1)
        caida = 0.5 * (1 - (x / 2.4) ** 2)
        return (x, -0.25 * caida, 4.4 - j * 0.65 - caida * (0.4 + 0.3 * j / filas))

    for j in range(filas):
        m.tubo(hilo, [punto(i, j) for i in range(cols)], 0.03, lados=3)
    for i in range(cols):
        m.tubo(hilo, [punto(i, j) for j in range(filas)], 0.03, lados=3)
    for i in range(1, cols - 1, 2):
        m.esfera((255, 140, 60), 0.14, punto(i, 0), seg=6, anillos=4)
    m.ico((90, 150, 160), 0.25, punto(3, 3), esc=(1.6, 0.6, 0.8), sub=0)


def boya(m, info):
    secc = [(0, 0.5, 0.5, 0), (0.3, 0.56, 0.56, 0), (0.6, 0.5, 0.5, 0), (0.95, 0.3, 0.3, 0), (1.3, 0.12, 0.12, 0),
            (1.42, 0.03, 0.03, 0)]
    m.loft([ROJO] * 10 + [BLANCO] * 10, secc, lados=10, rot=(90, 0, 0))
    m.aro(HIERRO, 0.57, 0.04, pos=(0, 0, 0.3), lados=10, lados_tubo=4)
    m.cilindro(HIERRO, 0.3, 0.3, 0.3, pos=(0, 0, -0.15), lados=8)
    m.esfera("#FFE08A", 0.12, (0, 0, 1.5), seg=6, anillos=4)


PIEL = [(232, 180, 138), (198, 140, 100), (140, 96, 66)]


def _persona(m, piel, ropa, pantalon, alto_piernas=2.0, torso=(1.5, 0.8, 1.5), cabeza=0.55, brazo_x=0.95):
    zt = alto_piernas
    for s in (-1, 1):
        m.caja(pantalon, (0.5, 0.55, alto_piernas - 0.3), pos=(s * 0.32, 0, 0.3 + (alto_piernas - 0.3) / 2))
        m.caja(HIERRO, (0.56, 0.75, 0.4), pos=(s * 0.32, -0.08, 0.2))
    m.caja(ropa, torso, pos=(0, 0, zt + torso[2] / 2))
    m.caja(oscurecer(ropa, 0.35), (torso[0] + 0.04, torso[1] + 0.04, 0.18), pos=(0, 0, zt + 0.15))
    hombro = zt + torso[2] - 0.2
    manos = []
    for s in (-1, 1):
        mano = (s * (brazo_x + 0.05), -0.3, zt + 0.1)
        m.tubo(ropa, [(s * brazo_x, 0, hombro), (s * (brazo_x + 0.1), -0.1, zt + 0.6), mano], 0.22, lados=5)
        m.esfera(piel, 0.2, mano, seg=6, anillos=4)
        manos.append(mano)
    zc = zt + torso[2] + cabeza * 0.95
    m.esfera(piel, cabeza, (0, 0, zc), esc=(1, 0.95, 1.05), seg=8, anillos=6)
    for s in (-1, 1):
        m.esfera((30, 25, 30), cabeza * 0.12, (s * cabeza * 0.38, -cabeza * 0.88, zc + cabeza * 0.12), seg=6, anillos=4)
    m.esfera(oscurecer(piel, 0.1), cabeza * 0.14, (0, -cabeza * 0.98, zc - cabeza * 0.08), seg=6, anillos=4)
    return zc, manos


def poblador_1(m, info):
    impermeable = (242, 193, 78)
    zc, manos = _persona(m, PIEL[0], impermeable, (60, 70, 90))
    m.cilindro(impermeable, 0.95, 0.95, 0.08, pos=(0, 0.05, zc + 0.42), lados=10)
    m.esfera(impermeable, 0.55, (0, 0, zc + 0.45), esc=(1, 1, 0.6), seg=8, anillos=4)
    m.caja((180, 180, 185), (0.7, 0.3, 0.45), pos=(0, -0.42, zc - 0.45))
    x, y, z = manos[1]
    m.tubo(PILOTE, [(x, y, z - 0.3), (x + 0.4, y - 1.2, z + 2.2), (x + 0.7, y - 1.8, z + 3.4)], [0.05, 0.04, 0.025],
           lados=4)


def poblador_2(m, info):
    ropa = (60, 140, 150)
    zc, manos = _persona(m, PIEL[1], ropa, ropa, alto_piernas=1.9, torso=(1.3, 0.75, 1.5))
    m.cilindro(ropa, 0.95, 0.62, 1.7, pos=(0, 0, 1.25), lados=8)
    m.caja(BLANCO, (0.9, 0.1, 1.9), pos=(0, -0.55, 2.2), rot=(-8, 0, 0))
    m.esfera(ROJO, 0.6, (0, 0.06, zc + 0.12), esc=(1, 1, 0.9), seg=8, anillos=4)
    m.esfera(ROJO, 0.18, (0, 0.6, zc - 0.25), seg=6, anillos=4)
    x, y, z = manos[0]
    m.cilindro((180, 140, 80), 0.45, 0.55, 0.5, pos=(x - 0.2, y, z - 0.25), lados=8)
    m.aro((150, 110, 60), 0.45, 0.04, pos=(x - 0.2, y, z + 0.2), rot=(90, 0, 0), lados=8, arco=180)
    for k in range(2):
        m.loft((120, 200, 210), [(-0.35, 0.02, 0.02, 0), (-0.1, 0.1, 0.13, 0), (0.3, 0.02, 0.03, 0)], lados=5,
               pos=(x - 0.35 + 0.3 * k, y, z + 0.05), rot=(70, 0, 90))


def poblador_3(m, info):
    vestido = (240, 130, 170)
    zc, manos = _persona(m, PIEL[2], vestido, PIEL[2], alto_piernas=1.4, torso=(1.1, 0.65, 1.1), cabeza=0.62,
                         brazo_x=0.72)
    m.cilindro(vestido, 0.8, 0.5, 1.0, pos=(0, 0, 1.6), lados=8)
    m.esfera((50, 30, 25), 0.64, (0, 0.08, zc + 0.08), esc=(1, 1, 0.95), seg=8, anillos=4)
    for s in (-1, 1):
        m.esfera((50, 30, 25), 0.2, (s * 0.7, 0.1, zc - 0.1), seg=6, anillos=4)
        m.esfera((255, 211, 110), 0.1, (s * 0.62, 0.0, zc + 0.08), seg=6, anillos=4)
    x, y, z = manos[1]
    m.cilindro(AZUL, 0.32, 0.4, 0.55, pos=(x + 0.15, y, z - 0.35), lados=8)
    m.aro(HIERRO, 0.36, 0.03, pos=(x + 0.15, y, z - 0.05), rot=(90, 0, 0), lados=8, arco=180)


COSAS = {
    "bote-1": bote_1, "bote-2": bote_2, "bote-3": bote_3, "farol": farol, "barril": barril, "cajon": cajon,
    "red-colgada": red_colgada, "boya": boya, "poblador-1": poblador_1, "poblador-2": poblador_2,
    "poblador-3": poblador_3,
}
