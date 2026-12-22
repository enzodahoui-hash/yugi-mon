#!/usr/bin/env python3
"""Objetos de quintal das cidades em versão nítida: horta e canteiro na cor de cada reino, varal, caixa de correio, lenha,
espantalho, colmeia, carrinho de mão, vaso e bebedouro de pedra. Saída: jogo/arte/mapa/quintal_*.png e quintal_*_hd.png.
Quem escolhe onde eles ficam é ferramentas/quintais_mapa.py. Usa as peças de gerar_predios_ozne.py (numpy e scipy)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_chao_reinos as gcr  # noqa: E402
import gerar_pixelart as gp  # noqa: E402
from gerar_natureza import capim  # noqa: E402
from gerar_praca_ozne import PEDRA, elipse, espelho, poli  # noqa: E402
from gerar_predios_ozne import (BARRO, CEU, FERRO, MADEIRA, OURO, REBOCO, S, VERDE, VINHO, Obra, Rampa, cilindro,  # noqa: E402
                                luz_redonda)

PALHA = Rampa("#7a5420", "#b98a34", "#e6bf5c", "#f8e08e", "#fff6c8")
BASE_T = ((124, 82, 58), (88, 56, 44), (150, 104, 74))
# fruto da horta (claro, escuro) e folha (clara, escura) de cada reino
HORTA = {"ozne": ((240, 104, 80), (176, 52, 52), (118, 196, 96), (54, 128, 70)),        # tomate
         "fogo": ((250, 116, 40), (190, 44, 30), (150, 156, 70), (88, 96, 46)),          # pimenta-brasa
         "agua": ((250, 226, 150), (214, 166, 84), (86, 186, 150), (34, 118, 110)),      # abacaxi do mar
         "floresta": ((200, 120, 226), (128, 62, 166), (120, 196, 88), (44, 112, 56)),   # berinjela
         "neve": ((180, 226, 255), (96, 156, 222), (128, 186, 176), (64, 118, 126)),     # repolho de gelo
         "pantano": ((216, 236, 120), (142, 168, 58), (104, 142, 84), (54, 86, 58)),     # cabaça
         "vento": ((255, 220, 96), (222, 156, 42), (140, 206, 98), (70, 142, 68)),       # girassol
         "pedra": ((246, 168, 82), (196, 104, 40), (164, 172, 96), (98, 108, 60))}       # abóbora
TERRA = {"fogo": ((84, 58, 54), (60, 40, 42), (112, 78, 66)), "neve": ((120, 98, 100), (88, 70, 80), (150, 128, 126)),
         "pantano": ((82, 64, 48), (56, 44, 38), (108, 84, 60)), "agua": ((150, 112, 78), (116, 82, 60), (182, 142, 100)),
         "pedra": ((132, 92, 62), (100, 68, 50), (164, 118, 78))}



def hx(c, k=1.0, b=0.0):
    return "#%02x%02x%02x" % tuple(int(max(0, min(255, v * k + (255 - v * k) * b))) for v in c)


def rampa(claro, escuro):
    return Rampa(hx(escuro, 0.62), hx(escuro), hx([(a + b) // 2 for a, b in zip(claro, escuro)]), hx(claro), hx(claro, 1, 0.55))


def folhas(o, x, y, r, cor, n=7, fase=0.0):
    """Pé de planta visto de cima: folhas abertas em roda, as de trás mais escuras."""
    for i in sorted(range(n), key=lambda i: math.sin(2 * math.pi * i / n + fase)):
        a = 2 * math.pi * i / n + fase
        px, py = x + math.cos(a) * r, y + math.sin(a) * r * 0.62 - 1
        nx, ny = -math.sin(a) * r * 0.36, math.cos(a) * r * 0.30
        t = 0.50 - 0.16 * math.sin(a) - 0.14 * math.cos(a)
        mx, my = (x * 0.45 + px * 0.55), (y * 0.45 + py * 0.55)
        poli(o, [(x, y), (mx + nx, my + ny), (px, py), (mx - nx, my - ny)], cor(t), 0.8, 0.12, [([(x, y), (px, py), (mx - nx, my - ny)], cor(t - 0.16))], 1, 1)


def horta(tema, v):
    """Terra arada com duas fileiras; encosta uma na outra sem emenda na horizontal."""
    fr, fR, fo, fO = HORTA[tema]
    terra = TERRA.get(tema, BASE_T)
    T = Rampa(hx(terra[1], 0.7), hx(terra[1]), hx(terra[0]), hx(terra[2]), hx(terra[2], 1, 0.25))
    F, L = rampa(fr, fR), rampa(fo, fO)
    o = Obra(48, 60, sum(map(ord, tema)) * 7 + v)
    r = o.r
    im, d = o.folha()
    d.rectangle([0, 12 * S, 48 * S, 58 * S], fill=T(0.30))
    for y0 in (12, 35):          # dois camalhões, com o sulco escuro entre eles
        for k, (a, b, t) in enumerate(((1, 21, 0.44), (2, 17, 0.56), (3, 9, 0.70))):
            d.rectangle([0, (y0 + a) * S, 48 * S, (y0 + b) * S], fill=T(t))
        for _ in range(26):
            x, y, q = r.uniform(3, 45), r.uniform(y0 + 3, y0 + 20), r.uniform(0.6, 1.5)
            d.ellipse([(x - q) * S, (y - q * 0.6) * S, (x + q) * S, (y + q * 0.6) * S], fill=T(r.choice((0.28, 0.40, 0.84))))
    o.por(im, 1.3, 0)
    for j, y in enumerate((23, 46)):
        for i, x in enumerate((12, 36)):
            novo = (i + j + v) % 4 == 3
            if novo:
                folhas(o, x, y, 5.5, L, 5, 0.4)
                continue
            if tema == "neve":                # repolho de gelo
                folhas(o, x, y + 1, 10, L, 8, r.random())
                o.bola(x, y - 2, 6.2, F, 1.0, 0.2)
                o.viga(x - 2, y - 6, x - 1, y + 2, 0.9, F, 0, 0)
            elif tema == "vento":             # girassol
                folhas(o, x, y + 3, 8.5, L, 6, 0.3)
                for k in range(11):
                    a = 2 * math.pi * k / 11
                    elipse(o, x + math.cos(a) * 5.2, y - 6 + math.sin(a) * 4.8, 2.3, 2.1, F(0.62 + 0.2 * (math.sin(a) < 0)), 0.7)
                elipse(o, x, y - 6, 3.8, 3.4, MADEIRA(0.42), 0.6)
                elipse(o, x - 0.8, y - 6.8, 1.6, 1.3, MADEIRA(0.72), 0)
            elif tema in ("pedra", "pantano"):  # abóbora e cabaça, no chão
                folhas(o, x + 1, y - 3, 9.5, L, 7, r.random())
                for dx, q, t in ((-4, 4.0, 0), (4, 4.0, 0), (0, 5.0, 0)):
                    o.bola(x - 1 + dx, y + 2, q, F, 0.9, 0.12)
                o.viga(x - 1, y - 2, x + 1, y - 6, 1.8, L, 0.7, 0)
            else:                             # pé com frutos pendurados
                folhas(o, x, y + 1, 10.5, L, 8, r.random())
                folhas(o, x, y - 3, 6.5, Rampa(hx(fO), hx(fo), hx(fo, 1, 0.2), hx(fo, 1, 0.4)), 6, r.random())
                for dx, dy in ((-5, 1.5), (4.5, 3), (0.5, -4))[:2 + (i + v) % 2]:
                    o.bola(x + dx, y + dy, 2.7 if tema != "agua" else 3.2, F, 0.9, 0.25)
    o.salvar("quintal_horta_%s_%d" % (tema, v), 160)


def canteiro(tema, v):
    """Floreira de madeira (ou pedra) cheia de flores da cor do reino; também emenda na horizontal."""
    cores = dict(gcr.PALETAS.get(tema, {})).get("FLORES", gp.FLORES)
    L = rampa(HORTA[tema][2], HORTA[tema][3])
    o = Obra(48, 54, sum(map(ord, tema)) * 5 + v)
    r = o.r
    im, d = o.folha()
    for t, y0 in ((0.24, 17), (0.42, 20), (0.60, 24)):      # folhagem em três camadas
        for i in range(34):
            x, y, q = r.uniform(-1, 49), y0 + r.uniform(-2, 5), r.uniform(2.0, 3.6)
            d.ellipse([(x - q) * S, (y - q * 0.8) * S, (x + q) * S, (y + q * 0.8) * S], fill=L(t + r.uniform(-0.05, 0.1)))
    d.rectangle([0, 22 * S, 48 * S, 32 * S], fill=L(0.30))
    o.por(im, 1.2, 0)
    capim(o, (5, 17, 29, 41), 24, L)
    for i, x in enumerate((6, 15, 24, 33, 42)):
        c = tuple(cores[(i + v * 2) % len(cores)])
        F = rampa(c, tuple(int(q * 0.62) for q in c))
        x, y, q = x + r.uniform(-1.5, 1.5), (9, 15)[(i + v) % 2] + r.uniform(-1, 1), r.uniform(2.1, 2.7)
        o.viga(x, y, x + r.uniform(-1, 1), 24, 1.2, L, 0.6, 0)
        for k in range(5):
            a = 2 * math.pi * k / 5 - math.pi / 2
            elipse(o, x + math.cos(a) * q * 1.15, y + math.sin(a) * q * 1.05, q, q * 0.92, F(0.60 + 0.25 * (math.sin(a) < 0.1)), 0.7)
        elipse(o, x, y, q * 0.62, q * 0.58, OURO(0.86), 0)
    if tema in ("fogo", "pedra", "neve"):
        o.por(o.pedras(lambda u, w: (-6 + 60 * u, 27 + 25 * w), 2, 5, PEDRA, var=0.08), 1.3, 0.3, 0, 3)
        o.barra(-4, 25, 52, 30, PEDRA, 1.1, 0.3, 0.80)
    else:
        for y in (28, 40):
            o.barra(-4, y, 52, y + 12, MADEIRA, 1.0, 0.25, 0.66)
        for x in (1, 25):
            o.poste(x - 2.5, 27, x + 2.5, 52, MADEIRA, 0.9, 0.25, 0.50)
        o.barra(-4, 25.5, 52, 29.5, MADEIRA, 1.1, 0.3, 0.84)
    o.salvar("quintal_canteiro_%s_%d" % (tema, v), 200)


def correio():
    o = Obra(48, 45, 41)
    o.poste(20, 22, 26, 43, MADEIRA, 1.2, 0, 0.6)
    capim(o, (15, 30), 43.5)
    poli(o, [(6, 27), (6, 13), (8, 7), (13, 4), (31, 4), (38, 9), (40, 15), (40, 27)], VINHO(0.66), 1.4, 0.35,
         [([(6, 3), (42, 3), (42, 8), (10, 8), (6, 14)], VINHO(0.92)), ([(4, 23), (42, 23), (42, 30), (4, 30)], VINHO(0.42)), ([(25, 3), (42, 3), (42, 30), (25, 30)], VINHO(0.50))])
    poli(o, [(6, 27), (6, 13), (8, 7), (13, 4), (19, 7), (23, 13), (23, 27)], VINHO(0.76), 0.9, 0.15, [([(4, 23), (24, 23), (24, 29), (4, 29)], VINHO(0.54))], 1, 1)
    poli(o, [(9, 13), (19, 13), (19, 20), (9, 20)], REBOCO(0.92), 0.9, 0.2, [([(9, 13), (14, 17), (19, 13), (19, 14.2), (14, 18.4), (9, 14.2)], REBOCO(0.3))], 1, 1)
    o.bola(20.5, 23, 1.3, OURO, 0.7, 0)
    o.viga(35, 19, 35, 5, 1.8, FERRO, 0.8, 0.2)
    poli(o, [(35, 3), (44, 5), (44, 10), (35, 10)], OURO(0.76), 1.0, 0.2, [([(35, 7.5), (45, 7.5), (45, 11), (35, 11)], OURO(0.5))], 1, 1)
    o.salvar("quintal_correio", 160)


def lenha():
    o = Obra(48, 30, 42)
    for y, xs in ((9, (18, 27.5)), (16, (13, 22.5, 32)), (23, (7.5, 17.5, 27.5, 37.5))):
        for x in xs:
            q = o.r.uniform(4.2, 4.8)
            poli(o, [(x, y - q), (x + 5, y - q - 1), (x + 5 + q * 0.7, y - 1), (x + 5, y + q - 1), (x, y + q)], MADEIRA(0.30), 1.1, 0.25, [([(x, y - q - 1), (x + 8, y - q - 2), (x + 9, y - 2), (x, y - 1.5)], MADEIRA(0.46))], 1, 2)
            elipse(o, x, y, q, q, MADEIRA(0.44), 1.0, 0.1)
            elipse(o, x - 0.3, y - 0.3, q * 0.80, q * 0.80, MADEIRA(0.92), 0)
            for k in (0.54, 0.26):
                elipse(o, x - 0.3, y - 0.3, q * k + 0.35, q * k + 0.35, MADEIRA(0.66), 0)
                elipse(o, x - 0.3, y - 0.3, q * k - 0.35, q * k - 0.35, MADEIRA(0.92), 0)
    o.salvar("quintal_lenha", 120)


def espantalho():
    o = Obra(48, 60, 43)
    o.poste(22, 34, 26.5, 58, MADEIRA, 1.2, 0, 0.56)
    capim(o, (17, 31), 58.5)
    o.viga(4, 30, 44, 30, 3.2, MADEIRA, 1.0, 0.2)
    for x, s_ in ((4, -1), (44, 1)):       # palha saindo das mangas
        for k in (-2, 0, 2):
            o.viga(x - s_ * 3, 30 + k * 0.6, x + s_ * 2.2, 30 + k * 1.6, 1.6, PALHA, 0.7, 0)
    for k in range(-3, 4):
        o.viga(24 + k * 2.4, 46, 24 + k * 3.2, 52, 2.0, PALHA, 0.7, 0)
    poli(o, [(8, 26), (40, 26), (41, 34), (33, 35), (34, 48), (14, 48), (15, 35), (7, 34)], VINHO(0.66), 1.4, 0.35,
         [([(7, 31), (42, 31), (42, 36), (7, 36)], VINHO(0.46)), ([(28, 30), (36, 30), (36, 50), (28, 50)], VINHO(0.46)), ([(12, 44), (36, 44), (36, 50), (12, 50)], VINHO(0.42))])
    poli(o, [(17, 38), (24, 37.4), (24.6, 43.6), (17.6, 44)], Rampa("#28508c", "#5a92d8")(0.7), 0.8, 0.15, (), 1, 1)
    for a in ((18, 37), (21, 37), (18, 45), (21, 45)):
        o.viga(a[0], a[1], a[0], a[1] + 1.8, 0.7, REBOCO, 0, 0)
    elipse(o, 24, 18.5, 8.6, 8.2, REBOCO(0.52), 1.3, 0.3)       # cabeça de saco
    elipse(o, 23, 17.4, 7.2, 6.6, REBOCO(0.74), 0)
    for x in (20.4, 27.2):
        elipse(o, x, 17.6, 1.4, 1.7, MADEIRA(0.05), 0)
    for x0, y0, x1, y1 in ((20, 21, 22, 22.6), (22, 22.6, 26, 22.6), (26, 22.6, 28, 21)):
        o.viga(x0, y0, x1, y1, 0.9, MADEIRA, 0, 0)
    poli(o, [(14, 25.5), (34, 25.5), (31, 29), (17, 29)], OURO(0.7), 1.0, 0.25, [([(14, 27.5), (34, 27.5), (31, 30), (17, 30)], OURO(0.45))])
    elipse(o, 24, 12, 16, 4.0, PALHA(0.48), 1.3, 0.2)
    elipse(o, 23.4, 11.3, 14.6, 3.0, PALHA(0.68), 0)
    poli(o, [(16, 11), (18, 4), (22, 1.8), (27, 2.2), (30.5, 5), (32, 11)], PALHA(0.72), 1.3, 0.1, [([(26, 1), (33, 4), (33, 12), (28, 12)], PALHA(0.48)), ([(15, 7.8), (33, 7.8), (33, 11.4), (15, 11.4)], VINHO(0.52))])
    o.salvar("quintal_espantalho", 200)


def colmeia():
    o = Obra(48, 48, 44)
    for x in (12, 36):
        o.poste(x - 2, 41, x + 2, 47, MADEIRA, 1.1, 0, 0.5)
    o.barra(6, 37.5, 42, 42.5, MADEIRA, 1.2, 0.2, 0.7)
    for y, a in ((33, 13.5), (26.5, 14.5), (20, 13), (14, 10.5), (9, 6.5)):     # rolos de palha trançada
        elipse(o, 24, y, a, 4.8, PALHA(0.42), 1.2, 0.12)
        elipse(o, 23.3, y - 0.8, a - 1.5, 3.3, PALHA(0.62), 0)
        elipse(o, 21, y - 1.6, a * 0.62, 1.7, PALHA(0.82), 0)
        for k in range(-3, 4):
            x = 24 + a * 0.86 * math.sin(k * 0.42)
            o.viga(x + 1, y - 3.2, x - 1, y + 3.2, 0.8, PALHA, 0, 0)
    elipse(o, 24, 29.5, 4.2, 4.0, MADEIRA(0.02), 1.0)
    for x, y in ((37, 13), (9, 21), (31, 36)):         # abelhas
        elipse(o, x + 0.6, y - 1.7, 1.7, 1.2, CEU(0.95), 0.5)
        elipse(o, x, y, 2.1, 1.5, OURO(0.82), 0.6)
        o.viga(x, y - 1.4, x, y + 1.4, 0.8, FERRO, 0, 0)
    o.salvar("quintal_colmeia", 160)


def carrinho():
    o = Obra(48, 42, 45)
    o.viga(30, 24, 46, 17, 2.6, MADEIRA, 1.0, 0.1)
    o.viga(32, 26, 33, 40, 3.0, MADEIRA, 1.0, 0.1)
    for x, y, q, c in ((11, 11, 4.4, VERDE), (18, 8.5, 5, VINHO), (26, 10, 4.8, OURO), (32, 12, 4, VERDE), (14, 15, 4.4, Rampa("#8a3c14", "#e07a28", "#ffc078")), (22, 14, 4.6, VINHO), (29, 15, 4, VERDE)):
        o.bola(x, y, q, c, 1.0, 0.2)
        o.viga(x, y - q + 0.6, x + 1, y - q - 1.8, 1.0, VERDE, 0.4, 0)
    poli(o, [(4, 16), (38, 16), (33, 30), (11, 30)], MADEIRA(0.62), 1.4, 0.3, [([(3, 15), (40, 15), (40, 19), (3, 19)], MADEIRA(0.90)), ([(3, 27), (40, 27), (40, 31), (3, 31)], MADEIRA(0.40)), ([(3, 22.6), (40, 22.6), (40, 23.6), (3, 23.6)], MADEIRA(0.36))])
    for x in (14, 28):
        o.viga(x, 17, x + (1 if x < 20 else -1), 30, 2.4, FERRO, 0.8, 0.15)
    elipse(o, 11, 33.5, 7, 7, MADEIRA(0.26), 1.2, 0.3)
    elipse(o, 11, 33.5, 5, 5, MADEIRA(0.74), 0)
    elipse(o, 11, 33.5, 4, 4, MADEIRA(0.10), 0)
    for k in range(3):
        a = math.pi * k / 3 + 0.3
        o.viga(11 - math.cos(a) * 4.6, 33.5 - math.sin(a) * 4.6, 11 + math.cos(a) * 4.6, 33.5 + math.sin(a) * 4.6, 1.3, MADEIRA, 0, 0)
    o.bola(11, 33.5, 1.7, FERRO, 0.6, 0)
    o.salvar("quintal_carrinho", 200)


def vaso():
    o = Obra(48, 48, 46)
    for k in range(9):          # folhas compridas em leque
        a = math.pi * (0.06 + 0.88 * k / 8)
        c = 17 if k % 2 else 21
        x, y = 24 - math.cos(a) * c, 26 - math.sin(a) * (c + 2)
        mx, my = 24 - math.cos(a) * c * 0.5, 24 - math.sin(a) * (c + 6) * 0.62
        t = 0.48 + 0.24 * (k < 4)
        poli(o, [(23, 28), (mx - 2.2, my), (x, y), (mx + 2.2, my + 1.4), (25, 28)], VERDE(t), 0.9, 0.12, [([(25, 28), (x, y), (mx + 3, my + 2)], VERDE(t - 0.2))], 1, 1)
    o.por(o.pedras(cilindro(24, 11, 30, 8, 45, 0.16), 1, 1, BARRO, lambda u, v=0: luz_redonda(u) + 0.02, 0.0), 1.3, 0.3, 1, 3)
    elipse(o, 24, 45.5, 8, 1.4, BARRO(0.3), 0)
    o.por(o.pedras(cilindro(24, 13, 25.5, 13, 31, 0.14), 1, 1, BARRO, lambda u, v=0: luz_redonda(u) + 0.12, 0.0), 1.2, 0.3, 0, 3)
    o.viga(16, 37, 32, 37, 1.4, OURO, 0, 0)
    o.salvar("quintal_vaso", 160)


def bebedouro():
    o = Obra(48, 48, 47)
    o.por(o.pedras(cilindro(24, 9, 41, 12, 46, 0.12), 1, 4, PEDRA, luz_redonda, 0.05), 1.3, 0)
    o.por(o.pedras(cilindro(24, 4.5, 22, 5.5, 42, 0.10), 4, 3, PEDRA, luz_redonda, 0.06), 1.2, 0.25, 0, 2)
    o.por(o.pedras(cilindro(24, 19, 16, 7, 27, 0.20), 1, 7, PEDRA, lambda u, v=0: luz_redonda(u) - 0.04, 0.05), 1.3, 0.35, 0, 3)
    elipse(o, 24, 16, 19.5, 5.4, PEDRA(0.92), 1.2)
    espelho(o, 24, 16.2, 16.4, 3.8, CEU)
    azul = Rampa("#1f4a8c", "#3d7ed0", "#7ab8f2", "#c8e6ff")           # passarinho na beirada
    poli(o, [(33, 9), (41, 7), (39, 11)], azul(0.3), 0.8, 0)
    elipse(o, 31, 9.4, 4.6, 3.6, azul(0.6), 0.9, 0.2)
    elipse(o, 30, 10.8, 2.8, 1.8, REBOCO(0.9), 0)
    elipse(o, 27, 6, 2.8, 2.6, azul(0.72), 0.9)
    poli(o, [(24.6, 5.6), (21.8, 6.8), (24.8, 7.4)], OURO(0.7), 0.6, 0)
    elipse(o, 26.4, 5.4, 0.7, 0.7, FERRO(0), 0)
    o.salvar("quintal_bebedouro", 160)


PANOS = {"r": VINHO, "w": REBOCO, "b": Rampa("#1f3f7c", "#3a6cc0", "#6ea6ee", "#b4d8ff"), "y": OURO, "g": VERDE,
         "p": Rampa("#5a3a86", "#9466c8", "#c49ae8", "#ecd6ff"), "o": Rampa("#8a3c14", "#d06c24", "#f69c48", "#ffd29a")}


def varal(i, a, b, extra):
    o = Obra(48, 42, 50 + i)
    o.poste(21.5, 3, 26.5, 40, MADEIRA, 1.2, 0, 0.6)
    capim(o, (18, 30), 40.5)
    o.viga(16, 6, 32, 6, 2.8, MADEIRA, 1.0, 0.2)
    o.viga(-3, 8.6, 51, 8.6, 1.3, REBOCO, 0.6, 0.2)
    ra, rb, rc = PANOS[a], PANOS[b], PANOS[extra]
    # camisa de um lado, lençol do outro
    poli(o, [(1, 11), (5, 9), (8, 10.6), (11, 9), (17, 11), (19, 17), (15.4, 18.4), (15, 28), (4, 28), (3.6, 18.4), (0, 17)][:-1] + [(0.6, 17)], ra(0.68), 1.2, 0.3,
         [([(11, 8), (20, 8), (20, 30), (12, 30)], ra(0.48)), ([(2, 24.4), (17, 24.4), (17, 26), (2, 26)], rc(0.86)), ([(6, 9), (8, 13), (10.4, 9)], rc(0.40))])
    poli(o, [(29, 9), (46, 9), (46.6, 31), (42, 32.4), (37, 30.8), (33, 32.4), (28.6, 31)], rb(0.76), 1.2, 0.3,
         [([(33, 9), (35.5, 9), (36, 33), (33, 33)], rb(0.58)), ([(41, 9), (47, 9), (47, 33), (42.5, 33)], rb(0.54)), ([(28, 25), (48, 25), (48, 27.6), (28, 27.6)], rc(0.62))])
    for x in (4, 14, 30, 45):
        o.poste(x - 0.9, 7, x + 0.9, 11, MADEIRA, 0.5, 0, 0.9)
    o.salvar("quintal_varal_%d" % i, 200)


TODOS = {"correio": correio, "lenha": lenha, "espantalho": espantalho, "colmeia": colmeia, "carrinho": carrinho, "vaso": vaso,
         "bebedouro": bebedouro,
         "varais": lambda: [varal(i, *c) for i, c in enumerate(("rwy", "byw", "wgb", "pow"))],
         "hortas": lambda: [horta(t, v) for t in HORTA for v in range(2)],
         "canteiros": lambda: [canteiro(t, v) for t in HORTA for v in range(2)]}

if __name__ == "__main__":
    for nome in sys.argv[1:] or TODOS:
        TODOS[nome]()
