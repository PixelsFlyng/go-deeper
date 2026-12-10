"""Lote `pueblo`: casas de madera con techos de colores y las cuatro tiendas (frente -Y, base en z=0).
Botes, faroles, barriles, redes y pobladores estan en pueblo_cosas.py."""
import math

from comun import oscurecer
from pueblo_cosas import COSAS

TABLON = "#C9A66B"
PILOTE = "#7A5A3A"
PUERTA = (90, 62, 38)
VIDRIO = (159, 216, 232)
MARCO = (240, 236, 225)
CARTEL = "#3B2A1A"
PIEDRA = (128, 124, 120)


def _ventana(m, techo, x, y, z, lado_x=True):
    rot = (0, 0, 0) if lado_x else (0, 0, 90)
    m.caja(MARCO, (1.7, 0.14, 1.5), pos=(x, y, z), rot=rot)
    m.caja(VIDRIO, (1.25, 0.2, 1.05), pos=(x, y, z), rot=rot)
    m.caja(MARCO, (0.12, 0.24, 1.05), pos=(x, y, z), rot=rot)
    if lado_x:
        for s in (-1, 1):
            m.caja(techo, (0.45, 0.12, 1.5), pos=(x + s * 1.1, y, z))


def casa(m, techo, w, d, h, rh, puerta_x=0.0, ventanas=(-3.0, 3.0), laterales=True, chimenea=False):
    """Casa de tablones sobre su piso; devuelve (z del piso, z del alero)."""
    m.caja(PILOTE, (w + 0.8, d + 0.8, 0.4), pos=(0, 0, 0.2))
    z0 = 0.4
    m.caja(TABLON, (w, d, h), pos=(0, 0, z0 + h / 2))
    for k in range(1, int(h / 1.1) + 1):
        m.caja(oscurecer(TABLON, 0.14), (w + 0.06, d + 0.06, 0.08), pos=(0, 0, z0 + k * 1.1 - 0.3))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.caja(PILOTE, (0.42, 0.42, h + 0.1), pos=(sx * w / 2, sy * d / 2, z0 + h / 2))
    zt = z0 + h
    m.aleta(TABLON, [(-d / 2, 0), (0, rh), (d / 2, 0)], w, "YZ", pos=(0, 0, zt))
    alero = 0.8
    ang = math.atan2(rh, d / 2)
    largo = (d / 2 + alero) / math.cos(ang)
    for s in (-1, 1):
        ye, ze = s * (d / 2 + alero), zt - alero * math.tan(ang)
        yc, zc = ye / 2, (ze + zt + rh) / 2
        m.caja(techo, (w + 2 * alero, largo, 0.36), rot=(-s * math.degrees(ang), 0, 0),
               pos=(0, yc + s * math.sin(ang) * 0.18, zc + math.cos(ang) * 0.18))
    m.caja(oscurecer(techo, 0.3), (w + 2 * alero + 0.1, 0.5, 0.42), pos=(0, 0, zt + rh + 0.12))
    m.caja(MARCO, (2.1, 0.12, 3.0), pos=(puerta_x, -d / 2 - 0.02, z0 + 1.5))
    m.caja(PUERTA, (1.6, 0.2, 2.7), pos=(puerta_x, -d / 2 - 0.05, z0 + 1.35))
    m.esfera("#FFC94D", 0.1, (puerta_x + 0.55, -d / 2 - 0.18, z0 + 1.3), seg=6, anillos=4)
    m.caja(PILOTE, (2.4, 0.9, 0.2), pos=(puerta_x, -d / 2 - 0.45, 0.3))
    for x in ventanas:
        _ventana(m, techo, x, -d / 2 - 0.02, z0 + h * 0.55)
    if laterales:
        for s in (-1, 1):
            _ventana(m, techo, s * (w / 2 + 0.02), 0, z0 + h * 0.55, lado_x=False)
    if chimenea:
        alto = rh + 1.6
        m.caja(PIEDRA, (1.1, 1.1, alto), pos=(w * 0.3, d * 0.2, zt + alto / 2))
        m.caja(oscurecer(PIEDRA, 0.3), (1.3, 1.3, 0.3), pos=(w * 0.3, d * 0.2, zt + alto))
    return z0, zt


def casa_1(m, info):
    casa(m, "#D9574A", 10, 8, 5.5, 3.5, chimenea=True)


def casa_2(m, info):
    z0, zt = casa(m, "#4A8FD9", 8, 8, 9, 3.5, ventanas=(-2.4, 2.4))
    for x in (-2.4, 2.4):
        _ventana(m, "#4A8FD9", x, -4.02, z0 + 7.0)
    m.caja(PILOTE, (5.0, 1.4, 0.25), pos=(0, -4.7, z0 + 5.2))
    for x in (-2.4, -1.2, 0, 1.2, 2.4):
        m.caja(PILOTE, (0.14, 0.14, 1.0), pos=(x, -5.3, z0 + 5.8))
    m.caja(PILOTE, (5.0, 0.16, 0.16), pos=(0, -5.3, z0 + 6.3))
    m.caja(MARCO, (1.4, 0.14, 2.2), pos=(0, -4.02, z0 + 6.5))


def casa_3(m, info):
    techo = "#6DBE5A"
    z0, zt = casa(m, techo, 12, 8, 5, 3, puerta_x=-2.0, ventanas=(2.5,))
    m.caja(techo, (12.6, 3.2, 0.28), pos=(0, -5.4, z0 + 4.2), rot=(14, 0, 0))
    for x in (-5.6, 5.6):
        m.caja(PILOTE, (0.32, 0.32, 3.9), pos=(x, -6.6, z0 + 1.9))
    m.caja(PILOTE, (3.0, 0.7, 0.5), pos=(2.6, -5.2, z0 + 0.6))


def casa_4(m, info):
    techo = "#E07A9A"
    z0, zt = casa(m, techo, 9, 9, 6, 4, ventanas=(2.6,), laterales=False)
    m.cilindro(MARCO, 0.85, 0.85, 0.16, pos=(0, -4.55, zt + 1.4), rot=(90, 0, 0), lados=10)
    m.cilindro(VIDRIO, 0.62, 0.62, 0.22, pos=(0, -4.55, zt + 1.4), rot=(90, 0, 0), lados=10)
    m.caja(TABLON, (3.0, 5.0, 3.4), pos=(6.0, 1.0, z0 + 1.7))
    m.caja(techo, (3.8, 5.8, 0.3), pos=(6.1, 1.0, z0 + 3.7), rot=(0, -16, 0))
    _ventana(m, techo, 7.52, 1.0, z0 + 1.8, lado_x=False)


def _cartel(m, d, z):
    m.caja(CARTEL, (6.5, 0.3, 1.7), pos=(0, -d / 2 - 0.35, z))
    m.caja(oscurecer(CARTEL, 0.3), (6.8, 0.2, 0.2), pos=(0, -d / 2 - 0.35, z + 0.95))


def _pez_chico(m, x, y, z, color):
    m.loft(color, [(-0.4, 0.02, 0.02, 0), (-0.25, 0.1, 0.14, 0), (0.15, 0.08, 0.12, 0), (0.35, 0.02, 0.03, 0)],
           lados=5, pos=(x, y, z), rot=(0, 90, 30))
    m.aleta(color, [(0.3, 0), (0.55, 0.15), (0.55, -0.15)], 0.03, "YZ", pos=(x, y, z), rot=(0, 90, 30))


def tienda_mercado(m, info):
    techo = "#FFD36E"
    z0, zt = casa(m, techo, 12, 10, 6, 4, ventanas=(-3.8, 3.8))
    _cartel(m, 10, z0 + 4.4)
    m.caja(oscurecer(TABLON, 0.2), (8.0, 1.4, 1.2), pos=(0, -6.6, z0 + 0.6))
    for k in range(7):
        x = -4.2 + k * 1.4
        m.caja(techo if k % 2 == 0 else MARCO, (1.4, 2.6, 0.12), pos=(x, -6.4, z0 + 3.2), rot=(22, 0, 0))
    for x in (-4.2, 4.2):
        m.caja(PILOTE, (0.25, 0.25, 3.0), pos=(x, -7.5, z0 + 1.5))
    for (x, col) in [(-2.6, (120, 200, 210)), (0.0, (240, 160, 120)), (2.6, (200, 210, 230))]:
        m.caja(TABLON, (1.8, 1.0, 0.5), pos=(x, -6.6, z0 + 1.45))
        for k in range(3):
            _pez_chico(m, x - 0.5 + 0.5 * k, -6.6, z0 + 1.8, col)
    for (x, y) in [(5.2, -6.2), (5.8, -7.4)]:
        m.caja(TABLON, (1.1, 1.1, 1.1), pos=(x, y, z0 + 0.55))


def tienda_taller(m, info):
    techo = "#6EE7FF"
    z0, zt = casa(m, techo, 12, 10, 6, 4, ventanas=(-3.8,), puerta_x=0.5)
    _cartel(m, 10, z0 + 4.4)
    for k, col in enumerate([(150, 160, 170), (90, 170, 190), (200, 170, 90)]):
        x = 3.2 + k * 1.1
        m.cilindro(col, 0.45, 0.45, 2.2, pos=(x, -5.6, z0 + 1.15), rot=(-8, 0, 0), lados=8)
        m.esfera(col, 0.45, (x, -5.75, z0 + 2.25), esc=(1, 1, 0.6), seg=8, anillos=4)
        m.cilindro((60, 60, 70), 0.12, 0.12, 0.3, pos=(x, -5.8, z0 + 2.6), lados=6)
    m.caja(oscurecer(TABLON, 0.25), (3.2, 1.4, 0.2), pos=(-3.6, -6.2, z0 + 1.6))
    for (x, y) in [(-5.0, -5.6), (-2.2, -5.6), (-5.0, -6.8), (-2.2, -6.8)]:
        m.caja(PILOTE, (0.2, 0.2, 1.5), pos=(x, y, z0 + 0.75))
    m.caja((170, 175, 180), (1.2, 0.2, 0.15), pos=(-4.0, -6.0, z0 + 1.8), rot=(0, 0, 30))
    m.caja((200, 80, 70), (0.6, 0.4, 0.4), pos=(-2.9, -6.3, z0 + 1.9))


def tienda_forja(m, info):
    techo = "#FF9A6B"
    z0, zt = casa(m, techo, 12, 10, 6, 4, ventanas=(3.8,), puerta_x=-1.0)
    _cartel(m, 10, z0 + 4.4)
    for k in range(5):  # chimenea de piedra
        m.caja(oscurecer(PIEDRA, 0.08 * (k % 2)), (2.0 - 0.1 * k, 2.0 - 0.1 * k, 2.2),
               pos=(-4.0, 2.5, z0 + 3.0 + 2.1 * k))
    m.caja(oscurecer(PIEDRA, 0.35), (2.2, 2.2, 0.35), pos=(-4.0, 2.5, z0 + 13.6))
    m.caja(PIEDRA, (3.0, 1.6, 1.6), pos=(-4.0, -5.8, z0 + 0.8))
    m.caja((255, 140, 60), (2.0, 0.3, 0.8), pos=(-4.0, -6.62, z0 + 0.9))
    m.cilindro(PILOTE, 0.6, 0.6, 1.0, pos=(2.5, -6.6, z0 + 0.5), lados=8)
    m.caja((60, 62, 68), (1.4, 0.6, 0.35), pos=(2.5, -6.6, z0 + 1.3))
    m.caja((60, 62, 68), (0.6, 0.45, 0.4), pos=(2.5, -6.6, z0 + 1.05))
    m.cono((60, 62, 68), (1.8, -6.6, z0 + 1.35), (1.1, -6.6, z0 + 1.42), 0.16)


def tienda_hangar(m, info):
    techo = "#977BF4"
    z0, zt = casa(m, techo, 12, 10, 7, 4, ventanas=(), laterales=True)
    _cartel(m, 10, z0 + 5.4)
    m.caja(MARCO, (7.6, 0.16, 4.7), pos=(0, -5.04, z0 + 2.3))
    m.caja((30, 28, 36), (7.0, 0.24, 4.4), pos=(0, -5.06, z0 + 2.2))
    m.caja(PILOTE, (6.4, 6.0, 0.4), pos=(0, -7.9, z0 - 0.9), rot=(17, 0, 0))  # rampa al agua
    sub = "#FFC857"
    m.loft(sub, [(-1.0, 0.05, 0.05, 0), (-0.8, 0.35, 0.35, 0), (0.4, 0.4, 0.4, 0), (0.9, 0.12, 0.12, 0)],
           lados=8, pos=(0, -7.6, z0 - 0.35), rot=(17, 0, 0))
    m.esfera("#6EE7FF", 0.3, (0, -7.95, z0 + 0.0), esc=(1, 1.2, 0.85), seg=8, anillos=4)
    m.aleta(oscurecer(sub, 0.25), [(0.5, 0), (0.95, 0.4), (1.0, 0)], 0.05, "YZ", pos=(0, -7.6, z0 - 0.35),
            rot=(17, 0, 0))


MODELOS = {
    "casa-1": casa_1, "casa-2": casa_2, "casa-3": casa_3, "casa-4": casa_4,
    "tienda-mercado": tienda_mercado, "tienda-taller": tienda_taller,
    "tienda-forja": tienda_forja, "tienda-hangar": tienda_hangar,
}
MODELOS.update(COSAS)
