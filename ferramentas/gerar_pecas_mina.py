#!/usr/bin/env python3
"""Peças nítidas do pátio da mina (trilhos, vagonete, lanterna, caixote, pilha, cristais, placa) e cinco objetos dos reinos
que só existiam em 16 px. Saída: jogo/arte/mapa/<nome>.png e <nome>_hd.png. Usa as peças de gerar_predios_ozne.py."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_natureza import MINERIO, ROCHA_MINA, bloco, capim  # noqa: E402
from gerar_praca_ozne import PEDRA, elipse, poli  # noqa: E402
from gerar_predios_ozne import BARRO, FERRO, MADEIRA, OURO, VERDE, Obra, Rampa  # noqa: E402

AZUL, BRANCA = MINERIO["azul"], MINERIO["branca"]
ACO = Rampa("#3c3a4c", "#6c6a80", "#a2a2b6", "#d4d6e2", "#ffffff")


def trilho(deitado):
    """Encosta no próximo sem emenda: três dormentes por casa e dois trilhos de ponta a ponta."""
    o = Obra(48, 48, 81)
    p = (lambda x, y: (x, y)) if deitado else (lambda x, y: (y, x))
    ret = lambda x0, y0, x1, y1: [p(x0, y0), p(x1, y0), p(x1, y1), p(x0, y1)]
    for x in (8, 24, 40):
        j = o.r.uniform(-0.6, 0.6)
        poli(o, ret(x - 3.4, 3 + j, x + 3.4, 45 + j), MADEIRA(0.52), 1.2, 0, [(ret(x - 4, 0, x - 1.6, 48), MADEIRA(0.74)), (ret(x + 2, 0, x + 4, 48), MADEIRA(0.34)),
             (ret(x - 0.4, 12 + j, x + 0.4, 21), MADEIRA(0.32)), (ret(x + 0.8, 29, x + 1.5, 37 + j), MADEIRA(0.32))])
    for y in (12, 36):
        poli(o, ret(-4, y - 2.6, 52, y + 2.6), ACO(0.52), 1.2, 0.35, [(ret(-4, y - 2.6, 52, y - 0.6), ACO(0.88)), (ret(-4, y + 1.4, 52, y + 3), ACO(0.26))], 1, 2)
        for x in (8, 24, 40):
            for d in (-4.6, 4.6):
                elipse(o, *p(x, y + d), 1.3, 1.3, FERRO(0.62), 0.6)
    o.salvar("mina_trilho_h" if deitado else "mina_trilho_v", 80)


def vagonete():
    o = Obra(48, 48, 82)
    o.brilho(24, 12, 20, AZUL.c[3], 0.2)
    for x, y, q, c in ((11, 15, 5.2, BRANCA), (37, 15, 5.2, AZUL), (24, 9.5, 6.6, AZUL), (17, 14, 5.4, AZUL), (31, 14, 5.4, BRANCA), (24, 17, 4.6, BRANCA)):
        o.cristal(x, y, q, c, 1.35)
    corpo = [(4, 18), (44, 18), (39, 37), (9, 37)]
    poli(o, corpo, MADEIRA(0.60), 1.5, 0.3, [([(0, 18), (48, 18), (48, 24), (0, 24)], MADEIRA(0.80)), ([(0, 31), (48, 31), (48, 38), (0, 38)], MADEIRA(0.40)),
         ([(0, 24), (48, 24), (48, 25), (0, 25)], MADEIRA(0.28)), ([(0, 30.4), (48, 30.4), (48, 31.4), (0, 31.4)], MADEIRA(0.24))])
    o.barra(2.5, 16, 45.5, 20, FERRO, 1.2, 0.3, 0.78)
    for a, b in ((10, 13), (38, 35)):
        o.viga(a, 20, b, 37, 3.0, FERRO, 0.8, 0.2)
        for t in (0.15, 0.85):
            elipse(o, a + (b - a) * t, 20 + 17 * t, 0.9, 0.9, ACO(0.92), 0)
    o.barra(8, 36, 40, 39.5, FERRO, 1.1, 0.2, 0.5)
    for x in (14, 34):
        elipse(o, x, 40.5, 6, 6, FERRO(0.36), 1.3, 0.2)
        elipse(o, x - 0.4, 40.1, 4.4, 4.4, FERRO(0.74), 0)
        elipse(o, x, 40.5, 3.4, 3.4, FERRO(0.18), 0)
        o.viga(x - 3.4, 40.5, x + 3.4, 40.5, 1.1, FERRO, 0, 0)
        o.viga(x, 37.1, x, 43.9, 1.1, FERRO, 0, 0)
        o.bola(x, 40.5, 1.6, ACO, 0.5, 0)
    o.salvar("mina_vagonete", 200)


def lanterna():
    o = Obra(48, 96, 83)
    bloco(o, 17, 94, 22, 10, ROCHA_MINA)
    o.poste(12.5, 12, 18.5, 90, MADEIRA, 1.4, 0.3, 0.62)
    for y in (34, 58, 74):
        o.viga(14, y, 14.6, y + 9, 0.9, Rampa("#4a2c20", "#4a2c20"), 0, 0)
    o.viga(16, 32, 30, 15, 3.4, MADEIRA, 1.2, 0.25)
    o.barra(8, 9, 41, 14.5, MADEIRA, 1.4, 0.35, 0.78)
    for y in (13, 82):
        o.barra(11.4, y + 3, 19.6, y + 6, FERRO, 0.9, 0.2, 0.7)
    o.poste(34.2, 14, 35.8, 21, FERRO, 0.8, 0)
    o.brilho(35, 32, 40, (255, 196, 96), 0.45)
    poli(o, [(28.5, 25), (41.5, 25), (40.5, 40), (29.5, 40)], (255, 196, 84), 1.3, 0.3, [([(31.5, 26), (38.5, 26), (38, 39), (32, 39)], (255, 230, 142)), ([(33.6, 29), (36.4, 29), (36.8, 37), (33.2, 37)], (255, 252, 226))])
    o.poste(34.5, 25, 35.5, 40, FERRO, 0, 0, 0.4)
    poli(o, [(26.5, 25.5), (30, 20), (40, 20), (43.5, 25.5)], FERRO(0.56), 1.2, 0.2, [([(26, 25.5), (30, 19), (35, 19), (33, 25.5)], FERRO(0.84))])
    o.barra(27.6, 40, 42.4, 43, FERRO, 1.1, 0.2, 0.62)
    capim(o, (6, 27), 94.5)
    o.salvar("mina_lanterna", 160)


def caixote():
    o = Obra(48, 48, 84)
    o.brilho(24, 14, 22, AZUL.c[3], 0.2)
    for x, y, q, c in ((12, 15, 5, AZUL), (36, 15, 5, BRANCA), (24, 10, 6.4, BRANCA), (17.5, 15, 5, BRANCA), (30.5, 15, 5.2, AZUL)):
        o.cristal(x, y, q, c, 1.3)
    for y, t in ((18, 0.76), (27, 0.64), (36, 0.52)):
        o.barra(4, y, 44, y + 9, MADEIRA, 1.2, 0.2, t)
        o.viga(14, y + 4.6, 30, y + 5.2, 0.8, Rampa("#5c3826", "#5c3826"), 0, 0)
    o.viga(8, 43, 40, 20, 4.2, MADEIRA, 1.1, 0.3)
    for x in (4, 38.5):
        o.poste(x, 16.5, x + 5.5, 46, MADEIRA, 1.2, 0.3, 0.74)
        for y in (20, 42):
            elipse(o, x + 2.75, y, 1.1, 1.1, ACO(0.8), 0.6)
    o.salvar("mina_caixote", 200)


def pilha():
    o = Obra(48, 42, 85)
    for x, b, w, h in ((24, 24, 24, 20), (12, 31, 21, 17), (36, 31, 21, 17), (24, 34, 20, 15), (9, 40, 17, 13), (39, 40, 17, 13), (24.5, 40.5, 22, 14)):
        bloco(o, x, b, w, h, PEDRA)
    o.cristal(31.5, 29, 2.6, AZUL, 1.4)
    o.cristal(15, 36, 2.2, BRANCA, 1.3)
    o.salvar("mina_pilha", 100)


def cristais(i):
    """Veio azul: três arranjos para não repetir."""
    o = Obra(48, 48, 86 + i)
    bloco(o, 24, 47, (34, 40, 38)[i], 14, ROCHA_MINA)
    o.brilho(24, 38, 26, AZUL.c[3], 0.35)
    for x, y, q, h in (((20, 22, 6.4, 3.0), (30, 28, 5.6, 2.4), (13, 34, 3.8, 2.2), (36, 38, 3.0, 1.8)),
                       ((36, 24, 6.0, 2.9), (13, 28, 5.6, 2.5), (22, 31, 5.0, 2.2), (29, 38, 3.2, 1.8)),
                       ((33, 23, 6.2, 3.0), (16, 30, 5.4, 2.3), (24, 36, 4.2, 1.8), (41, 37, 3.0, 1.9)))[i]:
        o.cristal(x, y, q, AZUL, h)
    o.salvar("mina_cristal_%d" % i, 120)


def placa():
    o = Obra(48, 48, 90)
    o.poste(20.5, 24, 27.5, 46, MADEIRA, 1.4, 0, 0.56)
    capim(o, (14, 33), 46.5)
    o.barra(3, 5, 45, 28, MADEIRA, 1.5, 0.35, 0.72)
    o.viga(4, 16.5, 44, 16.5, 0.9, Rampa("#5c3826", "#5c3826"), 0, 0)
    for x in (6.5, 41.5):
        for y in (8.5, 24.5):
            elipse(o, x, y, 1.2, 1.2, ACO(0.8), 0.6)
    o.viga(17, 24, 29, 11.5, 2.6, BARRO, 1.0, 0.25)
    poli(o, [(17, 9), (24, 8), (31, 11), (35, 17), (35.5, 23), (31, 17), (26, 13.5)], ACO(0.62), 1.0, 0.25, [([(16, 8), (24, 7), (32, 10), (36, 17), (31, 14), (25, 11)], ACO(0.92))])
    o.salvar("mina_placa", 120)


def floresta_lanterna():
    """Tronco velho com um vidro de vaga-lumes."""
    o = Obra(48, 96, 91)
    poli(o, [(13, 94), (16, 80), (15, 60), (17, 40), (16, 20), (18, 10), (23, 13), (27, 7), (30, 14), (29, 32), (31, 52), (30, 72), (32, 84), (37, 94)], MADEIRA(0.42), 1.5, 0,
         [([(10, 96), (15, 80), (14, 60), (16, 40), (15, 8), (20, 8), (21, 40), (19, 62), (20, 82), (17, 96)], MADEIRA(0.66)), ([(27, 6), (34, 6), (34, 60), (36, 96), (28, 96), (26, 70), (27, 40)], MADEIRA(0.24))])
    for x, y, h in ((22, 22, 12), (24, 44, 14), (22, 66, 12), (26, 80, 8)):
        o.viga(x, y, x + 0.8, y + h, 1.0, Rampa("#38201a", "#38201a"), 0, 0)
    elipse(o, 23, 58, 3.2, 4.4, MADEIRA(0.10), 0.9)
    o.viga(28, 26, 40, 20, 3.0, MADEIRA, 1.2, 0.2)
    o.hera([(16, 88), (26, 91), (36, 92)], 3.4)
    o.hera([(17, 14), (24, 12)], 3.0)
    o.poste(37.2, 21, 38.4, 28, FERRO, 0.7, 0)
    o.brilho(38, 38, 36, (206, 255, 130), 0.42)
    poli(o, [(33, 32), (43, 32), (44, 36), (43, 47), (33, 47), (32, 36)], (150, 206, 110), 1.3, 0.2, [([(34.5, 34), (39, 34), (38, 46), (34.5, 46)], (196, 238, 140))])
    for x, y in ((36, 38), (40, 41), (37, 44), (41, 36)):
        elipse(o, x, y, 1.3, 1.3, (255, 255, 206), 0)
    o.barra(32.6, 28.5, 43.4, 32, FERRO, 1.0, 0.1, 0.7)
    o.salvar("obj_floresta_lanterna", 160)


def arbusto_seco():
    o = Obra(48, 42, 92)
    G = Rampa("#2a1614", "#4e2a20", "#7c4630", "#a86a44", "#d09a68")
    for a in (-1.15, -0.8, -0.42, -0.08, 0.3, 0.66, 1.05):
        n = o.r.uniform(20, 28)
        x, y = 24 + math.sin(a) * n * 0.82, 39 - math.cos(a) * n * 1.12
        mx, my = 24 + math.sin(a) * n * 0.42, 39 - math.cos(a) * n * 0.66
        o.viga(24 + a * 3, 39, mx, my, 2.8, G, 1.0, 0.2)
        o.viga(mx, my, x, y, 1.8, G, 0.9, 0.1)
        for s in (-1, 1):
            o.viga(mx, my, mx + s * 5.5 + math.sin(a) * 4, my - 6.5, 1.3, G, 0.8, 0)
        for dx, dy in ((0, 0), (o.r.uniform(-3, 3), 4)):
            elipse(o, x + dx, y + dy, 1.7, 1.5, ((236, 104, 44), (250, 168, 62), (196, 58, 36))[o.r.randrange(3)], 0.8)
    o.bola(17, 39, 3.0, ROCHA_MINA, 1.0, 0.1)
    o.bola(31, 39.4, 2.4, ROCHA_MINA, 1.0, 0.1)
    o.salvar("obj_fogo_arbusto_seco", 100)


def lotus():
    o = Obra(48, 36, 93)
    F = Rampa("#1c4038", "#2c6450", "#46906a", "#74bc80", "#b0e09a")
    P = Rampa("#4e2a6e", "#7e4aa4", "#b47ad0", "#deb0ec", "#fbe6ff")
    for x, y, rx, ry in ((12, 27, 11, 6), (36, 28, 11.5, 6), (24, 30.5, 12, 5)):
        elipse(o, x, y, rx, ry, F(0.46), 1.2, 0.2)
        elipse(o, x - 0.8, y - 0.9, rx * 0.82, ry * 0.72, F(0.64), 0)
        for k in range(5):
            a = math.pi * 2 * k / 5 + 0.4
            o.viga(x, y, x + math.cos(a) * rx * 0.7, y + math.sin(a) * ry * 0.65, 0.8, Rampa(*["#8ccf8c"] * 2), 0, 0)
    for giro, comp, larg, t in ((-1.25, 15, 4.6, 0.42), (1.25, 15, 4.6, 0.36), (-0.7, 17, 5.2, 0.58), (0.7, 17, 5.2, 0.50), (0, 18, 5.6, 0.72), (-1.0, 11, 4.4, 0.74), (1.0, 11, 4.4, 0.64), (-0.45, 11.5, 4.6, 0.88), (0.45, 11.5, 4.6, 0.80)):
        s, c = math.sin(giro), math.cos(giro)
        q = lambda u, v: (24 + s * u + c * v, 25.5 - c * u * 1.02 + s * v)
        poli(o, [q(0, -1.4), q(comp * 0.5, -larg), q(comp, 0), q(comp * 0.5, larg), q(0, 1.4)], P(t), 0.9, 0.12, [([q(0, 0), q(comp * 0.5, 0.4), q(comp, 0), q(comp * 0.5, larg + 1)], P(t - 0.16))], 1, 1)
    elipse(o, 24, 22, 3.2, 2.2, OURO(0.86), 0.8)
    o.salvar("obj_pantano_lotus", 120)


def estatua_pedra():
    """Guardião rúnico de pedra, gasto pelo tempo."""
    o = Obra(48, 48, 94)
    R = Rampa("#3a332e", "#64584c", "#928270", "#bcab92", "#e6d8ba")
    o.barra(7, 40, 41, 46.5, R, 1.4, 0.2, 0.52)
    bloco(o, 12, 41, 12, 18, R)
    bloco(o, 36, 41, 12, 18, R)
    bloco(o, 24, 41.5, 24, 22, R)
    poli(o, [(13, 22), (15, 7), (20, 3), (29, 3), (34, 8), (35, 22), (29, 26), (19, 26)], R(0.58), 1.5, 0.35, [([(12, 22), (14, 6), (20, 2), (25, 2), (21, 12), (19, 27)], R(0.80)), ([(31, 3), (36, 8), (36, 23), (29, 27), (30, 14)], R(0.34)), ([(19, 21), (30, 21), (28, 26), (20, 26)], R(0.42))])
    o.barra(16, 11, 32, 13.6, R, 0.8, 0.3, 0.86)
    luz = Rampa("#1c6a86", "#3cb0cc", "#8cecf4", "#e4ffff")
    for x in (20, 28.5):
        elipse(o, x, 16.4, 2.0, 1.6, luz(0.8), 0.9)
    o.viga(24.2, 14, 24.2, 19.5, 1.5, R, 0.6, 0.2)
    for a, b, c, d in ((24, 28, 24, 37), (24, 29, 28, 31.5), (24, 33, 20, 35.5)):
        o.viga(a, b, c, d, 1.4, luz, 0.5, 0)
    o.brilho(24, 24, 20, (140, 236, 244), 0.14)
    o.hera([(7, 41), (13, 44)], 2.6)
    o.salvar("obj_pedra_estatua", 140)


def tocha_pedra():
    o = Obra(48, 48, 95)
    R = Rampa("#3a332e", "#64584c", "#928270", "#bcab92", "#e6d8ba")
    o.barra(11, 41, 37, 46.5, R, 1.4, 0.2, 0.5)
    o.por(o.pedras(lambda u, v: (15 + 18 * u, 23 + 18 * v), 3, 2, R, var=0.10), 1.4, 0.3)
    poli(o, [(10, 17), (38, 17), (33, 25), (15, 25)], R(0.60), 1.4, 0.35, [([(8, 16), (40, 16), (38, 19.5), (10, 19.5)], R(0.90))])
    elipse(o, 24, 17.5, 11.5, 2.6, (70, 34, 30), 0.8)
    for k, c in ((1, (226, 94, 32)), (0.72, (250, 172, 58)), (0.42, (255, 240, 172))):
        poli(o, [(24 + a * 9 * k, 18.5 + b * 17 * k) for a, b in ((-0.9, -0.1), (-1, -0.36), (-0.5, -0.60), (-0.45, -0.85), (-0.05, -0.68), (0.1, -1.05), (0.4, -0.72), (0.85, -0.62), (1, -0.25), (0.7, 0))], c, 1.0 if k == 1 else 0, 0)
    o.brilho(24, 16, 30, (255, 168, 76), 0.28)
    o.salvar("obj_pedra_tocha", 140)


def main():
    trilho(True)
    trilho(False)
    vagonete()
    lanterna()
    caixote()
    pilha()
    for i in range(3):
        cristais(i)
    placa()
    floresta_lanterna()
    arbusto_seco()
    lotus()
    estatua_pedra()
    tocha_pedra()


if __name__ == "__main__":
    main()
