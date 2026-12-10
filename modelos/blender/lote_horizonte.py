"""Lote `horizonte`: islas, acantilado y faro lejanos (decorado, sin colision; base en z=0)."""
import math

from comun import aclarar, oscurecer

ARENA = (226, 206, 158)
PASTO = (86, 146, 84)
ROCA = (118, 112, 104)
TRONCO = (122, 92, 62)
PALMA = (70, 150, 76)
PINO = (46, 102, 70)
BLANCO = (238, 236, 230)
ROJO = (200, 69, 58)
LUZ = "#FFE08A"


def _palmera(m, x, y, z, alto, giro):
    a = math.radians(giro)
    pts = [(x + math.cos(a) * alto * 0.25 * t * t, y + math.sin(a) * alto * 0.25 * t * t, z + alto * t)
           for t in (i / 4 for i in range(5))]
    m.tubo(TRONCO, pts, [0.9, 0.8, 0.7, 0.6, 0.5], lados=5)
    tx, ty, tz = pts[-1]
    for k in range(6):
        b = 2 * math.pi * k / 6
        m.aleta(PALMA if k % 2 else aclarar(PALMA, 0.15), [(0, 0), (1.5, 0.9), (5.5, -1.2), (1.8, -0.4)], 0.2, "XZ",
                pos=(tx, ty, tz), rot=(0, 0, math.degrees(b)))


def _pino(m, x, y, z, alto):
    m.cilindro(TRONCO, 0.5, 0.4, alto * 0.3, pos=(x, y, z + alto * 0.15), lados=5)
    for k in range(3):
        m.cilindro(oscurecer(PINO, 0.08 * k), alto * (0.32 - 0.07 * k), 0.05, alto * 0.45,
                   pos=(x, y, z + alto * (0.45 + 0.22 * k)), lados=6)


def isla_1(m, info):
    m.ico([ARENA, aclarar(ARENA, 0.08)], 40, (0, 0, 0), esc=(2.0, 1.4, 0.18), sub=2, ruido=0.06)
    m.ico([PASTO, oscurecer(PASTO, 0.12)], 32, (-6, 4, 8), esc=(1.7, 1.1, 0.55), sub=2, ruido=0.1)
    m.ico([PASTO, oscurecer(PASTO, 0.18)], 22, (-16, 8, 22), esc=(1.3, 1.1, 1.1), sub=2, ruido=0.12)
    m.ico([ROCA, oscurecer(ROCA, 0.1)], 9, (-18, 9, 44), esc=(1.2, 1, 0.9), sub=1, ruido=0.2)
    for (x, y, alto, giro) in [(26, -12, 26, 20), (34, 4, 22, 60), (12, -24, 24, -40), (-40, -16, 20, 200),
                               (44, -6, 18, 110)]:
        _palmera(m, x, y, 5, alto, giro)
    for (x, y) in [(52, -18), (-58, 12), (40, 24)]:
        m.ico([ROCA, oscurecer(ROCA, 0.1)], 7, (x, y, 2), esc=(1.2, 1, 0.8), sub=1, ruido=0.2)


def isla_2(m, info):
    m.ico([ROCA, oscurecer(ROCA, 0.12)], 30, (0, 0, 0), esc=(1.8, 1.3, 0.25), sub=2, ruido=0.1)
    for (x, y, r, alto) in [(-10, 0, 14, 2.6), (8, 6, 12, 2.0), (16, -8, 9, 1.6), (-22, 8, 8, 1.4)]:
        m.ico([ROCA, oscurecer(ROCA, 0.15), aclarar(ROCA, 0.08)], r, (x, y, r * alto * 0.5), esc=(1, 1, alto),
              sub=1, ruido=0.18)
        m.ico([PASTO, oscurecer(PASTO, 0.15)], r * 0.8, (x, y, r * alto * 0.95), esc=(1, 1, 0.3), sub=1, ruido=0.1)
    for (x, y, z, alto) in [(-8, -6, 30, 18), (-13, 3, 32, 16), (9, 4, 22, 17), (15, -6, 13, 14), (-24, 6, 10, 12)]:
        _pino(m, x, y, z, alto)


def acantilado(m, info):
    """Pared continua a lo largo de X (300 de largo), con capas de roca y pasto arriba."""
    secciones = []
    for k in range(13):
        y = -150 + 25 * k
        h = 62 + 22 * math.sin(k * 1.3) + 10 * math.cos(k * 2.1)
        frente = 24 + 5 * math.sin(k * 1.9)
        secciones.append((y, [(-26, 0), (frente, 0), (frente - 4, h * 0.45), (frente - 10, h * 0.85),
                              (frente - 18, h), (-12, h * 0.97), (-24, h * 0.6)]))
    franjas = [None, (100, 94, 88), (140, 122, 102), PASTO, PASTO, (100, 94, 88), None]
    m.perfil(ROCA, secciones, colores=franjas, rot=(0, 0, -90))
    for k in range(7):
        m.ico([ROCA, oscurecer(ROCA, 0.2)], 9, (-135 + k * 45, -28 - 4 * math.sin(k), 4), esc=(1.3, 1, 0.8),
              sub=1, ruido=0.25)


def faro(m, info):
    m.ico([ROCA, oscurecer(ROCA, 0.1)], 5, (0, 0, 1.0), esc=(1.4, 1.3, 0.5), sub=1, ruido=0.15)
    secc = [(2.0, 2.4, 2.4, 0), (8.0, 2.1, 2.1, 0), (14.0, 1.85, 1.85, 0), (20.0, 1.6, 1.6, 0), (22.0, 1.55, 1.55, 0)]
    m.loft([BLANCO] * 10 + [ROJO] * 10, secc, lados=10, rot=(90, 0, 0))
    m.cilindro((60, 60, 66), 2.3, 2.3, 0.4, pos=(0, 0, 22.2), lados=10)
    m.cilindro(LUZ, 1.2, 1.2, 2.4, pos=(0, 0, 23.6), lados=8)
    m.cilindro(ROJO, 1.7, 0.1, 2.2, pos=(0, 0, 25.9), lados=8)
    m.esfera((60, 60, 66), 0.35, (0, 0, 27.1), seg=6, anillos=4)
    m.caja(BLANCO, (3.5, 3.0, 2.6), pos=(3.6, 0.5, 3.3))
    m.caja(ROJO, (3.9, 3.4, 0.4), pos=(3.6, 0.5, 4.8))


MODELOS = {"isla-1": isla_1, "isla-2": isla_2, "acantilado": acantilado, "faro": faro}
