#!/usr/bin/env python3
"""Arte das Torres (ginásios de rua): cada Ordem tem a sua arquitetura (forja, fonte, árvore, dólmen, asas, geleira, cogumelo) e a sem dono é uma ruína; o casulo de raid em 3 raridades e os ícones
de Lume, Doce de Ânimo e Ginásios. Desenho original, feito com as peças de gerar_predios_ozne.py.
As cores vêm de jogo/data/ginasios.json. O topo da torre é um altar oval: a criatura fica em pé em y = TOPO.
Cada torre sai em camadas: _corpo, _nucleo (flutua), _pano (balança) e _luz (pulsa), mais a _hd montada, para as telas.
Quem junta tudo no jogo é ui/torre_viva.gd: mudou NY, PX ou PY aqui, mude lá.
Uso: python ferramentas/gerar_torres.py [ordem...]      Precisa de numpy e scipy.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

import gerar_predios_ozne as G
from gerar_predios_ozne import FERRO, LILAS, NOITE, OURO, S, Obra, Rampa, cilindro, luz_redonda

ITENS = os.path.join(G.RAIZ, "jogo", "arte", "itens")
CFG = json.load(open(os.path.join(G.RAIZ, "jogo", "data", "ginasios.json"), encoding="utf-8"))
W, H, TOPO = 144, 216, 48
REB = G.REBOCO


def mistura(a, b, t):
    a, b = G.hexa(a), G.hexa(b)
    return "#%02x%02x%02x" % tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def rampa_da(cor, clara):
    return Rampa(mistura(cor, "#120a1e", 0.72), mistura(cor, "#120a1e", 0.40), cor, mistura(cor, clara, 0.6), mistura(clara, "#ffffff", 0.35))


def oval(o, cx, cy, rx, ry, rampa, t, contorno=1.4, sombra=0.0):
    im, d = o.folha()
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=rampa(t) + (255,))
    o.por(im, contorno, sombra)


def anel(o, cx, cy, rx, ry, rampa, larg=3.0):
    """Aro visto de cima, mais claro na frente."""
    im, d = o.folha()
    caixa = [(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S]
    d.arc(caixa, 180, 360, fill=rampa(0.45) + (255,), width=int(larg * S))
    d.arc(caixa, 0, 180, fill=rampa(0.85) + (255,), width=int(larg * S))
    o.por(im, 0.8, 0)


def degrau(o, cx, y, r, alt, pedra, fiadas, n, topo=0.80, **k):
    """Disco de pedra: a lateral de blocos e o tampo oval."""
    o.por(o.pedras(cilindro(cx, r, y, r + 2, y + alt, 0.15), fiadas, n, pedra, lambda u, v=0: luz_redonda(u) - 0.05, 0.07, 0.06, **k), 1.6, 0.4, 2, 5)
    oval(o, cx, y, r, r * 0.30, pedra, topo)


class Torre(Obra):
    """Obra que lembra quais pontos são acesos: viram a camada _luz, que pulsa no jogo."""

    def __init__(self, w, h, semente):
        super().__init__(w, h, semente)
        self.luz = np.zeros((h * S, w * S), bool)

    def por(self, im, contorno=1.5, sombra=0.34, dx=3, dy=4, tinta=G.TINTA, luz=False):
        super().por(im, contorno, sombra, dx, dy, tinta)
        self.luz[np.array(im.getchannel("A")) > 127] = luz

    def salvar_luz(self, nome, cor):
        h, w = self.h, self.w
        m = self.luz.reshape(h, S, w, S).mean((1, 3)) > 0.5
        im = np.zeros((h, w, 4), np.uint8)
        im[m] = G.hexa(cor) + (255,)
        Image.fromarray(im, "RGBA").save(os.path.join(G.A, nome + "_luz_hd.png"), optimize=True)


def curva(pts, n=10):
    """Catmull-Rom por cima dos pontos (x, y, largura)."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    r = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            r.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                           for a, b, c, d in zip(p[i - 1], p[i], p[i + 1], p[i + 2])))
    return r + [tuple(float(v) for v in pts[-1])]


def fita(o, pts, rampa, contorno=1.4, sombra=0.32, meio=0.52, forca=0.42, faixas=7, luz=False, veios=0, **kw):
    """Tubo que afina ao longo da curva: raízes, chifres, ondas, cipós."""
    c = curva(pts)
    im, d = o.folha()
    lados = []
    for i, (x, y, w) in enumerate(c):
        a, b = c[max(0, i - 1)], c[min(len(c) - 1, i + 1)]
        L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        nx, ny = -(b[1] - a[1]) / L, (b[0] - a[0]) / L
        lados.append((x, y, nx, ny, w / 2))
    for (x0, y0, nx0, ny0, w0), (x1, y1, nx1, ny1, w1) in zip(lados, lados[1:]):
        for k in range(faixas):
            s0, s1 = -1 + 2 * k / faixas, -1 + 2 * (k + 1) / faixas
            t = meio - forca * ((s0 + s1) / 2) * (nx0 * 0.75 + ny0 * 0.66)
            o._enche(d, [(x0 + nx0 * s0 * w0, y0 + ny0 * s0 * w0), (x1 + nx1 * s0 * w1, y1 + ny1 * s0 * w1),
                         (x1 + nx1 * s1 * w1, y1 + ny1 * s1 * w1), (x0 + nx0 * s1 * w0, y0 + ny0 * s1 * w0)], rampa(t))
    for (x, y, nx, ny, w), vai in ((lados[0], -1), (lados[-1], 1)):   # pontas redondas
        if w > 1.6:
            for k in range(faixas):
                s0, s1 = -1 + 2 * k / faixas, -1 + 2 * (k + 1) / faixas
                q = [(x + nx * a_ * w + ny * vai * -math.sqrt(max(0, 1 - a_ * a_)) * w * -0.7, y + ny * a_ * w + nx * vai * -math.sqrt(max(0, 1 - a_ * a_)) * w * 0.7)
                     for a_ in (s0, (s0 + s1) / 2, s1)]
                o._enche(d, [(x + nx * s0 * w, y + ny * s0 * w)] + q + [(x + nx * s1 * w, y + ny * s1 * w)], rampa(meio - forca * ((s0 + s1) / 2) * (nx * 0.75 + ny * 0.66)))
    for v in range(veios):  # riscos da casca
        s = -0.6 + 1.2 * (v + 0.5) / veios
        for i in range(2 + v * 3, len(lados) - 5, 9):
            q = [(x + nx * s * w, y + ny * s * w) for x, y, nx, ny, w in lados[i:i + 5]]
            d.line([(x * S, y * S) for x, y in q], fill=rampa(meio - 0.34), width=S)
    o.por(im, contorno, sombra, luz=luz, **kw)


def risco(o, pts, cor, larg=1.8, contorno=0.7, tinta=(60, 20, 20), luz=True):
    """Fresta ou runa acesa."""
    im, d = o.folha()
    d.line([(x * S, y * S) for x, y in pts], fill=cor + (255,), width=int(larg * S), joint="curve")
    o.por(im, contorno, 0, tinta=tinta, luz=luz)


def poli(o, pts, cor, contorno=1.2, sombra=0.0, luz=False):
    im, d = o.folha()
    o._enche(d, pts, cor)
    o.por(im, contorno, sombra, luz=luz)


def prisma(o, x, y, w, h, tomba, rampa, corte=0.35, contorno=1.2, sombra=0.3):
    """Coluna de cristal ou basalto em pé: y é a base, `tomba` desloca o alto, `corte` é a ponta."""
    im, d = o.folha()
    c = h - w * corte * 2
    P = lambda k, t: (x + k * w / 2 + tomba * t, y - c * t)
    a, b, e, f = P(-1, 0), P(-0.25, 0), P(0.45, 0), P(1, 0)
    a1, b1, e1, f1 = P(-1, 1), P(-0.25, 1.02), P(0.45, 1.02), P(1, 1)
    alto = (x + tomba * h / c - w * 0.08, y - h)
    for q, t in (([a, b, b1, a1], 0.72), ([b, e, e1, b1], 0.55), ([e, f, f1, e1], 0.28), ([a1, b1, alto], 0.96), ([b1, e1, alto], 0.80), ([e1, f1, alto], 0.46)):
        o._enche(d, q, rampa(t))
    d.line([(b[0] * S, b[1] * S), (b1[0] * S, b1[1] * S)], fill=rampa(0.98), width=S)
    o.por(im, contorno, sombra)


def tampo(o, C, borda, aro=None, miolo=0.42):
    """O altar visto de cima, sempre no mesmo lugar: a criatura fica em pé aqui."""
    oval(o, 72, TOPO, 50, 15, borda, 0.84)
    oval(o, 72, TOPO, 42, 11.8, C, miolo, 1.0)
    anel(o, 72, TOPO, 34, 9.0, aro or C, 1.7)
    oval(o, 72, TOPO, 21, 5.2, C, 0.72, 0.6)


def friso(o, rampa, y=50, alt=9, r=50.5, n=13):
    o.por(o.pedras(cilindro(72, r, y, r - 1, y + alt, 0.15), 1, n, rampa, lambda u, v=0: luz_redonda(u) - 0.05, 0.05), 1.5, 0.5, 1, 4)


def taca(o, rampa, y0=60, r0=45, y1=84, r1=19, fiadas=2, n=8):
    o.por(o.pedras(cilindro(72, r0, y0, r1, y1, 0.12), fiadas, n, rampa, lambda u, v=0: luz_redonda(u) - 0.16, 0.06), 1.6, 0.5, 2, 5)


def chama(o, x, y, h, w=None):
    w = w or h * 0.42
    im, d = o.folha()
    for k, c in ((1, "#d8401c"), (0.74, "#ff9a2e"), (0.42, "#fff0a8")):
        d.polygon([((x + a * w * k) * S, (y + b * h * k) * S) for a, b in
                   ((-0.5, 0.05), (-1, -0.22), (-0.86, -0.5), (-0.4, -0.62), (-0.12, -1.05), (0.24, -0.70), (0.62, -0.82), (0.98, -0.36), (0.6, 0.05))], fill=G.hexa(c))
    o.por(im, 1.0, 0, tinta=(104, 32, 20), luz=True)


def espelhado(f):
    f(-1)
    f(1)


# ------------------------------------------------------------------ o corpo de cada Ordem (sem o coração e sem o pano)

def corpo_fogo(o, C):
    """Forja de vulcão: garras de basalto rachadas de lava, colunas hexagonais e duas piras."""
    B = Rampa("#140c14", "#2c1c26", "#4a3038", "#6e4a4c", "#9a7066")
    L = Rampa("#8a1c10", "#d8401c", "#ff7a24", "#ffb83c", "#fff2a8")
    degrau(o, 72, 187, 61, 14, B, 2, 12, 0.62)
    oval(o, 72, 186, 53, 14, L, 0.55, 1.2)
    for x, y, r in ((30, 189, 7), (112, 190, 8), (50, 195, 6), (94, 196, 5)):
        oval(o, x, y, r, r * 0.28, L, 0.9, 0.0)
    for x, y, w, h, t in ((24, 184, 13, 46, -3), (121, 184, 13, 40, 3), (36, 180, 12, 30, -1), (109, 180, 12, 34, 1)):
        prisma(o, x, y, w, h, t, B, 0.22)
    degrau(o, 72, 176, 32, 13, B, 1, 7, 0.66)

    def garra(s):
        fita(o, [(72 + s * 20, 178, 15), (72 + s * 36, 150, 16), (72 + s * 37, 116, 14), (72 + s * 22, 84, 13)], B, meio=0.50, forca=0.5)
        for x, y, k in ((44, 152, 1), (45, 128, 0.8), (38, 104, 0.7)):   # espinhos
            poli(o, [(72 + s * (x - 3), y - 5 * k), (72 + s * (x + 9 * k), y - 13 * k), (72 + s * (x - 1), y + 5 * k)], B(0.42 if s > 0 else 0.7))
        risco(o, [(72 + s * 28, 172), (72 + s * 33, 160), (72 + s * 31, 150), (72 + s * 37, 138), (72 + s * 34, 124), (72 + s * 36, 112), (72 + s * 30, 100)], L(0.72), 2.2)
        risco(o, [(72 + s * 37, 138), (72 + s * 41, 132)], L(0.72), 1.6)
    espelhado(garra)
    o.brilho(72, 176, 52, G.hexa("#ff7a24"), 0.45)
    taca(o, B, 60, 46, 86, 18)
    for x, y0, y1 in ((40, 66, 76), (50, 70, 82), (94, 70, 82), (104, 66, 76)):
        risco(o, [(x, y0), (x + (72 - x) * 0.12, y1)], L(0.78), 2.6)
    friso(o, OURO)
    for i in range(9):   # dentes da coroa
        u = (i + 0.5) / 9
        x, y = cilindro(72, 50, 60, 49, 61, 0.15)(u, 0)
        poli(o, [(x - 4, y - 1), (x + 4, y - 1), (x, y + 8)], OURO(luz_redonda(u) - 0.12), 1.0, 0.25)
    tampo(o, C, B)

    def pira(s):
        x = 72 + s * 57
        o.brilho(x, 48, 30, G.hexa("#ffa040"), 0.4)
        o.por(o.pedras(cilindro(x, 9, 50, 4, 62, 0.2), 1, 3, FERRO, lambda u, v=0: luz_redonda(u) - 0.1, 0.04), 1.2, 0.3)
        o.viga(x, 61, 72 + s * 44, 68, 4, FERRO, 1.1)
        chama(o, x, 52, 24)
    espelhado(pira)


def corpo_agua(o, C):
    """Fonte do mar: bacia de mármore, duas ondas que se enrolam e uma concha gigante no alto."""
    P = Rampa("#8a5a78", "#c88aa0", "#eeb8bc", "#fbdcd4", "#fff6ee")
    V = Rampa("#123a86", "#1f63c8", "#3c96ea", "#86cbf8", "#eaf9ff")
    degrau(o, 72, 186, 61, 15, G.MARMORE, 2, 13, 0.84)
    oval(o, 72, 185, 54, 14, G.AGUA, 0.45, 1.2)
    for rx, ry in ((46, 11.5), (33, 8), (18, 4.4)):
        anel(o, 72, 185, rx, ry, G.AGUA, 1.4)
    for x, y, h in ((16, 187, 20), (128, 188, 18)):   # corais
        for dx, k in ((-6, 0.75), (0, 1), (6, 0.8)):
            fita(o, [(x, y, 5), (x + dx * 0.7, y - h * 0.5 * k, 4), (x + dx, y - h * k, 3.4)], G.CORAL, 0.9, 0.1, 0.62)

    def onda(s):
        X = lambda x: 72 + s * x
        # três lâminas de água, a de fora mais escura, terminando em caracol
        fita(o, [(X(14), 190, 20), (X(38), 178, 22), (X(50), 152, 17), (X(44), 122, 14), (X(28), 98, 13), (X(14), 82, 12)], V, meio=0.40, forca=0.34)
        fita(o, [(X(16), 187, 9), (X(35), 172, 11), (X(43), 150, 9), (X(38), 124, 7), (X(25), 100, 5), (X(16), 88, 2)], V, 0, 0, 0.62, 0.3)
        fita(o, [(X(20), 184, 2.5), (X(35), 168, 4), (X(41), 150, 3.6), (X(37), 128, 2.4), (X(28), 108, 1)], V, 0, 0, 0.98, 0.1, 3)
        fita(o, [(X(52), 164, 5), (X(59), 146, 10), (X(62), 128, 10), (X(56), 113, 8), (X(47), 112, 6), (X(45), 120, 4.5), (X(50), 124, 2)], V, 1.3, 0.3, 0.52, 0.36)
        fita(o, [(X(57), 146, 2), (X(59.5), 130, 3.4), (X(55), 116.5, 3), (X(49), 115, 1.4)], V, 0, 0, 0.96, 0.1, 3)
        for x, y, r in ((65, 121, 3.0), (62, 112, 3.6), (55, 106, 3.4), (47, 106, 2.8), (66, 131, 2.2), (41, 111, 1.8)):   # crista de espuma
            o.bola(X(x), y, r, G.MARMORE, 0.9, 0)
        for x, y, r in ((12, 195, 4), (21, 198, 5.4), (31, 197, 4.6), (40, 193, 5), (48, 188, 3.6)):
            o.bola(X(x), y, r, G.MARMORE, 0.9, 0.1)
    espelhado(onda)
    G_ = OURO
    # a concha: gomos em leque que se abrem para cima
    im, d = o.folha()
    n = 9
    for i in range(n):
        u0, u1 = i / n, (i + 1) / n
        q = [(72 + (u - 0.5) * 2 * r, y + (1 - abs(u - 0.5) * 2) * k) for (r, y, k) in ((47, 56, 7), (40, 70, 8), (22, 84, 6), (8, 90, 2)) for u in (u0, u1)]
        t = luz_redonda((u0 + u1) / 2)
        o._enche(d, [q[0], q[1], q[3], q[5], q[7], q[6], q[4], q[2]], P(t - 0.14))
        m = lambda a, b: ((a[0] * 2 + b[0]) / 3, (a[1] * 2 + b[1]) / 3)
        o._enche(d, [q[0], m(q[0], q[1]), m(q[2], q[3]), m(q[4], q[5]), q[4], q[2]], P(t + 0.12))
        d.line([(x * S, y * S) for x, y in (q[1], q[3], q[5], q[7])], fill=P(t - 0.42), width=int(1.2 * S))
    o.por(im, 1.6, 0.5, 2, 5)
    friso(o, G_, 50, 7)
    for i in range(7):
        u = (i + 0.5) / 7
        x, y = cilindro(72, 50, 54, 50, 55, 0.15)(u, 0)
        o.bola(x, y, 2.6, G.MARMORE, 0.9, 0)
    tampo(o, C, G.MARMORE, G.CEU, 0.5)
    for s in (-1, 1):   # a água transborda dos dois lados, em fios que se separam
        X = lambda x: 72 + s * x
        for x, y1, w in ((46, 96, 8), (40, 84, 5), (50, 82, 3.4)):
            fita(o, [(X(x - 3), 52, w * 0.8), (X(x), 58, w), (X(x + 1.5), (58 + y1) / 2, w * 0.8), (X(x + 2), y1, 1.4)], G.CEU, 0.9, 0.1, 0.80, 0.25, 5, luz=True, tinta=(30, 84, 130))
        for x, y in ((49, 101), (45, 92), (41, 90)):
            o.bola(X(x), y, 1.5, G.CEU, 0.7, 0)


def corpo_floresta(o, C):
    """Árvore viva: dois troncos que se trançam, raízes no musgo, copa em volta do altar."""
    M = Rampa("#24140f", "#4c2f20", "#775034", "#a27848", "#cfa66c")
    oval(o, 72, 192, 63, 19, G.VERDE, 0.40, 1.6)
    oval(o, 72, 189, 56, 15, G.VERDE, 0.58, 0)
    for s, x, y, w in ((-1, 60, 196, 11), (1, 60, 197, 11), (-1, 40, 206, 10), (1, 42, 206, 10), (-1, 54, 184, 8), (1, 55, 183, 8)):
        fita(o, [(72 + s * 12, 172, w + 5), (72 + s * x * 0.55, y - 13, w), (72 + s * x * 0.82, y - 4, w * 0.62), (72 + s * x, y, 2)], M, veios=2)

    def tronco(s):
        X = lambda x: 72 + s * x
        fita(o, [(X(10), 184, 22), (X(25), 166, 20), (X(33), 134, 17), (X(27), 106, 16), (X(14), 84, 18)], M, veios=3, forca=0.5)
        fita(o, [(X(29), 122, 9), (X(43), 106, 8), (X(47), 84, 7), (X(42), 64, 6)], M, veios=1)
        fita(o, [(X(31), 150, 6), (X(44), 142, 5), (X(52), 146, 2)], M, 1.1)
        o.hera([(X(48), 142), (X(56), 146)], 4)
    espelhado(tronco)
    for s, x, w in ((-1, 40, 11), (1, 38, 11), (-1, 14, 10), (1, 16, 10)):   # raízes da frente
        fita(o, [(72 + s * (12 + x * 0.25), 174, w + 4), (72 + s * (6 + x * 0.7), 188, w), (72 + s * x, 199, w * 0.6), (72 + s * (x + 7), 204, 1.5)], M, veios=1)
    o.hera([(60, 184), (72, 180), (84, 184)], 5)
    o.hera([(98, 166), (104, 150), (106, 134)], 2.4)
    taca(o, M, 60, 45, 86, 20, 1, 9)
    friso(o, M, 50, 9)
    tampo(o, C, Rampa("#6b4526", "#9a6c3c", "#c99a58", "#e8c684", "#fbe8b8"))
    F = Rampa("#143a1a", "#23622a", "#3d8f36", "#74bf48", "#c2ec7c")
    o.hera([(22, 56), (30, 62), (44, 66)], 5, F)
    o.hera([(122, 56), (114, 62), (100, 66)], 5, F)
    for s in (-1, 1):
        X = lambda x: 72 + s * x
        o.hera([(X(47), 40), (X(56), 50), (X(54), 66)], 7, F, G.ROSA if s < 0 else G.LUZ)
        for x, y1 in ((52, 92), (43, 86), (58, 82)):   # cipós
            fita(o, [(X(x), 62, 2.2), (X(x + 1), (62 + y1) / 2, 2), (X(x - 1), y1, 1.6)], F, 0.8, 0, 0.6)
            o.bola(X(x - 1), y1, 2.6, G.LUZ, 0.8, 0)
    for x, y, r, R in ((28, 192, 7, G.CORAL), (38, 200, 5, G.CORAL), (116, 197, 7, G.CORAL), (107, 203, 4.5, G.CORAL)):   # cogumelos
        o.poste(x - r * 0.3, y, x + r * 0.3, y + r * 1.1, REB, 0.9, 0.1)
        im, d = o.folha()
        d.pieslice([(x - r) * S, (y - r * 0.9) * S, (x + r) * S, (y + r * 0.9) * S], 180, 360, fill=R(0.5))
        d.ellipse([(x - r * 0.55) * S, (y - r * 0.62) * S, (x - r * 0.1) * S, (y - r * 0.25) * S], fill=(255, 246, 226))
        d.ellipse([(x + r * 0.2) * S, (y - r * 0.45) * S, (x + r * 0.5) * S, (y - r * 0.2) * S], fill=(255, 246, 226))
        o.por(im, 1.0, 0.1)


def corpo_pedra(o, C):
    """Dólmen rúnico: blocos gigantes empilhados, runas de ouro e geodos brotando da rocha."""
    R = Rampa("#33251f", "#5e473a", "#8c6e56", "#b8997a", "#e0c8a4")
    for x, y, r, h in ((20, 176, 9, 2.6), (32, 172, 7, 2.6), (124, 174, 10, 2.5), (112, 172, 6, 2.6), (12, 186, 6, 1.9), (133, 187, 6, 1.9)):
        o.cristal(x, y, r, C, h)
    degrau(o, 72, 187, 60, 15, R, 1, 7, 0.74, musgo=0.3)
    degrau(o, 72, 178, 45, 11, R, 1, 6, 0.80)

    def bloco(x0, x1, y0, y1, chan=3, t=0.6):
        im, d = o.folha()
        o._enche(d, [(x0 + chan, y0), (x1 - chan, y0), (x1, y0 + chan), (x1, y1 - chan), (x1 - chan, y1), (x0 + chan, y1), (x0, y1 - chan), (x0, y0 + chan)], R(t))
        o._enche(d, [(x0 + chan, y0), (x1 - chan, y0), (x1 - chan - 2, y0 + 4), (x0 + chan + 1, y0 + 4)], R(t + 0.30))
        o._enche(d, [(x0, y0 + chan), (x0 + 4, y0 + 5), (x0 + 4, y1 - 4), (x0, y1 - chan)], R(t + 0.16))
        o._enche(d, [(x1, y0 + chan), (x1 - 5, y0 + 5), (x1 - 5, y1 - 4), (x1, y1 - chan)], R(t - 0.26))
        o._enche(d, [(x0 + chan, y1), (x1 - chan, y1), (x1 - 5, y1 - 4), (x0 + 4, y1 - 4)], R(t - 0.34))
        for _ in range(3):
            x, y = o.r.uniform(x0 + 6, x1 - 9), o.r.uniform(y0 + 7, y1 - 7)
            d.line([(x * S, y * S), ((x + 3) * S, (y + 2) * S), ((x + 4) * S, (y + 5) * S)], fill=R(t - 0.28), width=S)
        o.por(im, 1.6, 0.4, 3, 4)
    runas = (((-4, -6), (4, -1), (-4, 4), (4, 8)), ((0, -7), (0, 8), (5, 3), (0, -1), (-5, 3)), ((-4, 7), (-4, -6), (4, 2), (4, -7)))

    def pilar(s):
        k = 0 if s < 0 else 1
        t = 0.62 if s < 0 else 0.50
        for i, (y0, y1, a, b) in enumerate(((152, 182, 21, 48), (120, 153, 24, 47), (90, 121, 20, 44))):
            xs = sorted((72 + s * a, 72 + s * b))
            bloco(xs[0], xs[1], y0, y1, 4, t)
            m, y = sum(xs) / 2, (y0 + y1) / 2 + 1
            risco(o, [(m + x * 0.9, y + z * 0.9) for x, z in runas[(i + k) % 3]], C(0.92), 2.4, 1.0, (70, 40, 20))
    espelhado(pilar)
    bloco(30, 114, 72, 92, 5, 0.58)
    for x in (40, 48, 96, 104):
        poli(o, [(x, 77), (x + 4, 82), (x, 87), (x - 4, 82)], C(0.86), 0.9, 0, True)
    o.por(o.pedras(cilindro(72, 51, 52, 45, 72, 0.13), 2, 8, R, lambda u, v=0: luz_redonda(u) - 0.1, 0.08), 1.7, 0.5, 2, 5)
    friso(o, OURO, 50, 6)
    tampo(o, C, R)
    for s in (-1, 1):
        o.cristal(72 + s * 53, 58, 6, C, 2.1)
        o.cristal(72 + s * 46, 66, 4, C, 1.8)
    for x, y, r in ((22, 201, 6), (31, 206, 4), (118, 202, 6.5), (108, 207, 3.6)):
        o.bola(x, y, r, R, 1.2, 0.2)


def corpo_vento(o, C):
    """Asas de mármore sobre nuvens, com anéis de ouro girando em volta do coração."""
    N = Rampa("#7f9cc0", "#aecbe0", "#d6e8f2", "#f2fafd", "#ffffff")
    degrau(o, 72, 190, 52, 13, G.MARMORE, 1, 11, 0.9)
    anel(o, 72, 190, 45, 13, C, 2.6)

    def asa(s):
        X = lambda x: 72 + s * x
        # penas em três camadas, de trás para a frente
        for x0, y0, x1, y1, w, t in ((22, 172, 66, 152, 13, 0.42), (26, 160, 69, 134, 13, 0.5), (29, 148, 69, 116, 13, 0.56), (30, 136, 66, 99, 12, 0.62), (29, 124, 60, 84, 11, 0.68)):
            fita(o, [(X(x0), y0, w), (X((x0 + x1) / 2 + 3), (y0 + y1) / 2 + 5, w), (X(x1 - 4), y1 + 4, w * 0.62), (X(x1), y1, 1.5)], N, 1.3, 0.3, t, 0.4)
        for x0, y0, x1, y1 in ((24, 166, 47, 154), (27, 152, 50, 138), (29, 138, 50, 122), (28, 124, 46, 106)):
            fita(o, [(X(x0), y0, 11), (X((x0 + x1) / 2), (y0 + y1) / 2 + 3, 10), (X(x1), y1, 2)], C, 1.1, 0.25, 0.66, 0.36)
        fita(o, [(X(12), 186, 15), (X(26), 168, 14), (X(31), 138, 12), (X(27), 108, 12), (X(14), 86, 14)], G.MARMORE, 1.5, 0.35, 0.72, 0.42)
        for x, y in ((25, 168), (31, 138), (27, 110)):
            o.bola(X(x), y, 3.4, OURO, 1.0, 0.1)
    espelhado(asa)
    for x, y, r in ((22, 194, 11), (38, 200, 10), (122, 194, 11), (106, 200, 10), (54, 204, 8), (90, 204, 8), (10, 200, 8), (134, 200, 8), (72, 206, 7)):
        o.bola(x, y, r, N, 1.3, 0.12)
    taca(o, G.MARMORE, 60, 45, 86, 17, 1, 9)
    for s in (-1, 1):   # arabescos de vento
        X = lambda x: 72 + s * x
        fita(o, [(X(20), 78, 2.4), (X(32), 72, 2.8), (X(41), 66, 2.4), (X(36), 62, 2), (X(32), 66, 1.4)], C, 0.8, 0, 0.7, luz=True)
    friso(o, OURO, 50, 8)
    tampo(o, C, G.MARMORE)
    for s in (-1, 1):
        x = 72 + s * 51
        o.poste(x - 1.4, 28, x + 1.4, 60, OURO, 1.0, 0.1)
        o.bola(x, 60, 2.4, OURO, 0.9, 0)
    v = Torre(26, 26, 2)   # as pás giram no jogo
    for k in range(4):
        a = k * math.pi / 2
        p = [(13 + math.cos(a + d_) * r, 13 + math.sin(a + d_) * r) for d_, r in ((0, 0), (0.0, 11), (0.75, 8))]
        poli(v, p, (C if k % 2 else N)(0.78), 1.0)
    v.bola(13, 13, 2.2, OURO, 0.9, 0)
    v.salvar("torre_vento_pas", 40)
    os.remove(os.path.join(G.A, "torre_vento_pas.png"))


def corpo_neve(o, C):
    """Geleira: prismas de gelo inclinados, estalactites no altar e neve por cima de tudo."""
    I = Rampa("#2c5a94", "#5a94cc", "#94c6ec", "#ccebfb", "#ffffff")
    N = Rampa("#8fb0d8", "#bcd4ee", "#e2effa", "#f8fcff", "#ffffff")
    oval(o, 72, 194, 64, 17, N, 0.42, 1.6)
    oval(o, 72, 190, 58, 14, N, 0.72, 0)

    def gelo(s):
        X = lambda x: 72 + s * x
        for x, y, w, h, t in ((56, 192, 13, 58, 7), (30, 182, 16, 104, 10), (44, 190, 17, 84, 9), (24, 188, 15, 66, 5), (60, 198, 10, 32, 4)):
            prisma(o, X(x), y, w, h, s * t, I if s < 0 else Rampa("#24507f", "#4a84bc", "#84b8e2", "#bfe2f6", "#f4fcff"), 0.55)
        prisma(o, X(23), 182, 13, 92, -s * 3, I, 0.3)
    espelhado(gelo)
    im, d = o.folha()   # monte de neve cobrindo o pé do gelo
    fundo = lambda x: 194 + 17 * math.sqrt(max(0, 1 - ((x - 72) / 64) ** 2))
    alto = lambda x: 184 + 7 * abs(math.sin((x - 8) * 0.098)) ** 0.6 * -1 + 8 * (1 - ((x - 72) / 64) ** 2)
    xs = [8 + i for i in range(129)]
    o._enche(d, [(x, alto(x)) for x in xs] + [(x, fundo(x)) for x in xs[::-1]], N(0.86))
    o._enche(d, [(x, alto(x) + 6 + 2 * math.sin(x * 0.21)) for x in xs[4:-4]] + [(x, fundo(x)) for x in xs[4:-4][::-1]], N(0.62))
    o._enche(d, [(x, fundo(x) - 5 + 1.5 * math.sin(x * 0.17)) for x in xs[8:-8]] + [(x, fundo(x)) for x in xs[8:-8][::-1]], N(0.36))
    for x, y in ((30, 196), (52, 201), (80, 199), (103, 200), (118, 194)):
        d.line([(x * S, y * S), ((x + 5) * S, (y + 1) * S)], fill=N(1.0), width=int(1.4 * S))
    o.por(im, 1.4, 0.2)
    taca(o, I, 60, 45, 84, 21, 2, 7)
    friso(o, I, 50, 11, 50.5, 9)
    for i in range(13):   # estalactites
        u = (i + 0.5) / 13
        x, y = cilindro(72, 49, 60, 49, 61, 0.15)(u, 0)
        c = (20, 11, 16, 9, 13, 8, 0, 8, 13, 9, 17, 11, 21)[i]
        if c:
            poli(o, [(x - 3.4, y - 1), (x + 3.4, y - 1), (x + 0.4, y + c)], I(luz_redonda(u) + 0.08), 1.1, 0.2)
            poli(o, [(x - 1.8, y), (x - 0.4, y), (x + 0.1, y + c * 0.6)], I(1.0), 0)
    tampo(o, Rampa("#4a86c4", "#7ab4e4", "#b4dcf6", "#e0f4fe", "#ffffff"), N, I, 0.35)
    # neve acumulada na borda
    im, d = o.folha()
    for i in range(26):
        u = i / 25
        x, y = cilindro(72, 50, 49, 50, 50, 0.15)(u, 0)
        r = 3.2 + 1.8 * abs(math.sin(i * 1.9))
        d.ellipse([(x - r) * S, (y - r * 0.8) * S, (x + r) * S, (y + r * 0.8) * S], fill=N(0.9 - 0.3 * u))
    o.por(im, 1.0, 0.25, 1, 3)


def corpo_pantano(o, C):
    """Cogumelo colossal sobre raízes retorcidas, num poço de lodo que brilha."""
    M = Rampa("#1c1024", "#3a2444", "#5c3f62", "#86628a", "#b793b0")
    L = Rampa("#1c3a14", "#3a6a1c", "#6aa42a", "#a8dc48", "#ecff9c")
    oval(o, 72, 193, 63, 18, M, 0.35, 1.6)
    oval(o, 72, 191, 55, 14, L, 0.30, 1.0)
    for rx, ry, t in ((44, 10.5, 0.42), (28, 6.5, 0.55)):
        oval(o, 72, 191, rx, ry, L, t, 0)
    for x, y, r in ((30, 194, 9), (113, 196, 8), (92, 202, 6)):   # vitórias-régias
        im, d = o.folha()
        d.pieslice([(x - r) * S, (y - r * 0.4) * S, (x + r) * S, (y + r * 0.4) * S], 300, 265, fill=G.VERDE(0.5))
        o.por(im, 1.0, 0.2, 1, 2)

    def raiz(s):
        X = lambda x: 72 + s * x
        fita(o, [(X(62), 200, 3), (X(50), 180, 9), (X(38), 162, 11), (X(26), 140, 12), (X(16), 112, 13)], M, veios=2)
        fita(o, [(X(38), 206, 3), (X(34), 188, 10), (X(40), 160, 13), (X(34), 128, 13), (X(24), 104, 14), (X(12), 84, 16)], M, veios=3, forca=0.5)
        fita(o, [(X(40), 156, 7), (X(54), 150, 6), (X(61), 138, 5), (X(56), 130, 3)], M, 1.2)
        for x, y, r in ((41, 166, 3.2), (36, 142, 2.6), (30, 116, 3.0)):   # esporos acesos na casca
            im, d = o.folha()
            d.ellipse([(X(x) - r) * S, (y - r) * S, (X(x) + r) * S, (y + r) * S], fill=L(0.86))
            o.por(im, 1.0, 0, tinta=(30, 52, 20), luz=True)
    espelhado(raiz)
    # chapéu: lamelas por baixo, borda grossa com pintas
    im, d = o.folha()
    n = 22
    for i in range(n):
        u0, u1 = i / n, (i + 1) / n
        a, b = cilindro(72, 47, 58, 12, 88, 0.14)(u0, 0), cilindro(72, 47, 58, 12, 88, 0.14)(u1, 0)
        c, e = cilindro(72, 47, 58, 12, 88, 0.14)(u1, 1), cilindro(72, 47, 58, 12, 88, 0.14)(u0, 1)
        t = luz_redonda((u0 + u1) / 2)
        o._enche(d, [a, b, c, e], Rampa("#4a3050", "#8a6484", "#c09ab0", "#e6cad2", "#fdf0ec")(t - (0.42 if i % 2 else 0.12)))
    o.por(im, 1.5, 0.45, 2, 5)
    im, d = o.folha()
    f = cilindro(72, 52, 48, 50, 63, 0.16)
    for i in range(24):
        a, b = o._quad(f, i / 24, 0, (i + 1) / 24, 1)
        o._enche(d, a + b, C(luz_redonda((i + 0.5) / 24) - 0.2))
        o._enche(d, [f(i / 24, 0.1), f((i + 1) / 24, 0.1), f((i + 1) / 24, 0.35), f(i / 24, 0.35)], C(luz_redonda((i + 0.5) / 24) + 0.05))
    o.por(im, 1.6, 0.4, 1, 4)
    for u, r in ((0.10, 2.4), (0.22, 3.6), (0.80, 3.4), (0.91, 2.4)):
        x, y = f(u, 0.55)
        oval(o, x, y, r, r * 0.9, L, 0.95, 0.8)
    tampo(o, C, Rampa("#5c3170", "#8a52a4", "#b880cc", "#dcb0ea", "#f6e0ff"), L)
    for s in (-1, 1):   # musgo pendurado
        for x, c in ((49, 26), (43, 17), (36, 11)):
            fita(o, [(72 + s * x, 63, 4), (72 + s * (x + 1), 63 + c * 0.6, 3), (72 + s * x, 63 + c, 1.2)], L, 0.9, 0.1, 0.45)
    for x, y, r in ((18, 192, 6), (26, 200, 4.4), (126, 193, 6), (119, 201, 4.2), (134, 199, 3.4)):   # cogumelinhos acesos
        o.poste(x - r * 0.3, y, x + r * 0.3, y + r * 1.3, REB, 0.9, 0.1)
        im, d = o.folha()
        d.pieslice([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], 180, 360, fill=L(0.82))
        o.por(im, 1.0, 0.1, tinta=(30, 52, 20), luz=True)


def corpo_livre(o, C):
    """Sem dono: ruína rachada, com hera, esperando alguém."""
    P = Rampa("#3c3648", "#625a70", "#8a8294", "#b2aab6", "#d8d0d4")
    degrau(o, 72, 187, 59, 14, P, 2, 11, 0.70, musgo=0.5)
    degrau(o, 72, 178, 40, 11, P, 1, 8, 0.76, musgo=0.4)
    for s, y0 in ((-1, 92), (1, 92)):
        o.coluna(72 + s * 31, y0, 17, 180, P)
    # rachaduras e um pedaço que caiu
    for pts in ([(38, 118), (43, 126), (40, 134), (46, 142)], [(100, 150), (105, 144), (103, 134), (109, 128)], [(50, 196), (56, 200), (54, 206)], [(92, 194), (88, 199), (93, 205)]):
        risco(o, pts, P(0.02), 1.8, 0, luz=False)
    taca(o, P, 60, 45, 90, 34, 2, 8)
    friso(o, P, 50, 10)
    tampo(o, C, P)
    for pts in ([(40, 42), (50, 46), (47, 51), (58, 55)], [(98, 38), (92, 44), (100, 49)], [(108, 56), (104, 66), (110, 74), (106, 82)]):
        risco(o, pts, P(0.0), 1.8, 0, luz=False)
    o.hera([(24, 54), (30, 70), (36, 92), (34, 116)], 5)
    o.hera([(118, 58), (112, 72)], 4)
    o.hera([(112, 190), (124, 196)], 5, G.VERDE, G.ROSA)
    o.hera([(20, 198), (36, 205)], 4)
    for x, y, r in ((116, 202, 6), (126, 204, 4), (104, 207, 3.4), (30, 186, 4)):
        o.bola(x, y, r, P, 1.2, 0.2)


CORPOS = {"fogo": corpo_fogo, "agua": corpo_agua, "floresta": corpo_floresta, "pedra": corpo_pedra, "vento": corpo_vento,
          "neve": corpo_neve, "pantano": corpo_pantano, "livre": corpo_livre}


# ------------------------------------------------------------------ o coração (flutua e pulsa no jogo) e o pano (balança)

NW, NH, NY = 56, 64, 134      # tamanho do coração e a altura do centro dele na torre
PW, PH, PX, PY = 40, 52, 52, 55   # pano: tamanho e canto de cima dele na torre


def nucleo(ordem, C):
    o = Torre(NW, NH, 5)
    x, y = NW / 2, NH / 2
    if ordem == "fogo":
        chama(o, x, y + 23, 48, 17)
        o.cristal(x, y + 9, 8, G.LUZ, 1.5)
    elif ordem == "agua":
        P = Rampa("#5a78b8", "#94b8e4", "#cfe6f8", "#f6fbff", "#ffffff")
        im, d = o.folha()   # gota
        pts = [(x + math.sin(a) * 17 * (0.5 - 0.5 * math.cos(a)) ** 0.7, y - 4 - math.cos(a) * 25) for a in [i / 40 * 2 * math.pi for i in range(40)]]
        o._enche(d, pts, C(0.62))
        o._enche(d, [(x + (a - x) * 0.72 - 2, y + 4 + (b - y - 4) * 0.72) for a, b in pts], C(0.80))
        o.por(im, 1.4, 0)
        o.bola(x, y + 7, 9.5, P, 1.0, 0)
    elif ordem == "floresta":
        for s in (-1, 1):   # broto de folhas segurando a semente
            for a, b, w in ((20, 4, 11), (15, -14, 10)):
                fita(o, [(x, y + 20, 5), (x + s * a * 0.8, y + 10 + b * 0.4, w), (x + s * a, y + b - 6, 1.2)], G.VERDE, 1.2, 0, 0.62)
        o.bola(x, y + 2, 13, G.LUZ, 1.4, 0)
        o.simbolo("estrela", x, y + 1, 7, G.VERDE)
    elif ordem == "pedra":
        for a, b, r, h in ((-11, 6, 7, 1.9), (11, 7, 7, 1.8), (0, 0, 12, 2.1)):
            o.cristal(x + a, y + b, r, C, h)
    elif ordem == "vento":
        o.bola(x, y, 13, C, 1.4, 0)
        for a in (0.5, -0.5):
            im, d = o.folha()
            q = [(x + math.cos(t) * 24 * math.cos(a) - math.sin(t) * 6 * math.sin(a), y + math.cos(t) * 24 * math.sin(a) + math.sin(t) * 6 * math.cos(a)) for t in [k / 40 * 2 * math.pi for k in range(41)]]
            frente = q[0:21]
            tras = [p for p in q[20:41] if math.hypot(p[0] - x, p[1] - y) > 14.5]
            d.line([(i * S, j * S) for i, j in frente], fill=OURO(0.8) + (255,), width=int(2.4 * S), joint="curve")
            for k in range(20, 40):
                if math.hypot(q[k][0] - x, q[k][1] - y) > 14.5 and math.hypot(q[k + 1][0] - x, q[k + 1][1] - y) > 14.5:
                    d.line([(q[k][0] * S, q[k][1] * S), (q[k + 1][0] * S, q[k + 1][1] * S)], fill=OURO(0.45) + (255,), width=int(2.0 * S))
            o.por(im, 1.0, 0)
    elif ordem == "neve":
        I = Rampa("#3c78b8", "#74b0e0", "#b0dcf6", "#e2f6ff", "#ffffff")
        im, d = o.folha()
        for k in range(6):   # floco
            a = k * math.pi / 3 + math.pi / 6
            c, s = math.cos(a), math.sin(a)
            d.line([(x * S, y * S), ((x + c * 25) * S, (y + s * 25) * S)], fill=I(0.9) + (255,), width=int(4 * S))
            for f, g in ((14, 8), (20, 5)):
                for z in (-0.9, 0.9):
                    d.line([((x + c * f) * S, (y + s * f) * S), ((x + c * f + math.cos(a + z) * g) * S, (y + s * f + math.sin(a + z) * g) * S)], fill=I(0.78) + (255,), width=int(2.8 * S))
        o.por(im, 1.3, 0, tinta=(44, 78, 128))
        o.cristal(x, y, 10, I, 1.1)
    elif ordem == "pantano":
        L = Rampa("#1c3a14", "#3a6a1c", "#6aa42a", "#a8dc48", "#ecff9c")
        o.bola(x, y + 3, 17, C, 1.4, 0)
        o.bola(x + 2, y + 8, 8, L, 0.8, 0)
        for a, b, r in ((-9, -20, 5), (10, -17, 3.6), (1, -26, 3)):
            o.bola(x + a, y + b, r, L, 1.0, 0)
    else:
        o.cristal(x, y + 4, 12, Rampa("#3c3648", "#5a5268", "#7c7488", "#a098aa", "#c4bcc8"), 1.8)
        risco(o, [(x - 3, y - 12), (x + 2, y - 2), (x - 2, y + 6), (x + 3, y + 16)], (52, 44, 62), 1.6, 0, luz=False)
    o.salvar("torre_%s_nucleo" % ordem, 80)


def pano(ordem, C):
    o = Torre(PW, PH, 3)
    c = PW / 2
    im, d = o.folha()
    if ordem == "livre":   # rasgado
        o._enche(d, [(c - 15, 3), (c + 15, 3), (c + 15, 30), (c + 9, 37), (c + 6, 28), (c + 1, 41), (c - 4, 31), (c - 8, 46), (c - 12, 34), (c - 15, 38)], C(0.40))
        o._enche(d, [(c - 15, 3), (c - 11, 3), (c - 11, 35), (c - 15, 38)], C(0.56))
        o.por(im, 1.3, 0)
    else:
        fora = [(c - 16, 3), (c + 16, 3), (c + 16, 38), (c, 50), (c - 16, 38)]
        o._enche(d, fora, OURO(0.72))
        dentro = [(c - 13.6, 3), (c + 13.6, 3), (c + 13.6, 36.8), (c, 47), (c - 13.6, 36.8)]
        o._enche(d, dentro, C(0.46))
        o._enche(d, [(c + 7, 3), (c + 13.6, 3), (c + 13.6, 36.8), (c + 7, 41.7)], C(0.30))
        o._enche(d, [(c - 13.6, 3), (c - 9.5, 3), (c - 9.5, 39.8), (c - 13.6, 36.8)], C(0.62))
        o.por(im, 1.3, 0)
        o.bola(c, 49, 1.8, OURO, 0.8, 0)
    o.barra(c - 18, 0.8, c + 18, 4.6, OURO if ordem != "livre" else FERRO, 1.0, 0)
    nome = "torre_%s_pano" % ordem
    o.salvar(nome, 80)
    if ordem != "livre":
        arq = os.path.join(G.A, nome + "_hd.png")
        im = Image.open(arq)
        im.alpha_composite(Image.open(os.path.join(ITENS, "tipo_%s.png" % ordem)).convert("RGBA").resize((24, 24), Image.LANCZOS), (int(c) - 12, 11))
        im.save(arq, optimize=True)


def torre(ordem, cor, clara):
    """Três camadas (corpo, coração e pano), a luz que pulsa e a torre inteira montada, para as telas."""
    C = rampa_da(cor, clara)
    o = Torre(W, H, 7)
    CORPOS[ordem](o, C)
    if ordem != "livre":
        o.brilho(72, NY, 46, G.hexa(cor), 0.30)
    n = "torre_" + ordem
    o.salvar(n + "_corpo", 200)
    o.salvar_luz(n, mistura(clara, "#ffffff", 0.55))
    nucleo(ordem, C)
    pano(ordem, C)
    t = Image.open(os.path.join(G.A, n + "_corpo_hd.png")).convert("RGBA")
    t.alpha_composite(Image.open(os.path.join(G.A, n + "_nucleo_hd.png")).convert("RGBA"), (72 - NW // 2, NY - NH // 2))
    t.alpha_composite(Image.open(os.path.join(G.A, n + "_pano_hd.png")).convert("RGBA"), (PX, PY))
    if ordem == "vento":
        for x in (21, 123):
            t.alpha_composite(Image.open(os.path.join(G.A, "torre_vento_pas_hd.png")).convert("RGBA"), (x - 13, 15))
    t.save(os.path.join(G.A, n + "_hd.png"), optimize=True)
    p = t.resize((W // 3, H // 3), Image.BOX)
    p.putalpha(p.getchannel("A").point(lambda v: 255 if v > 127 else 0))
    p.save(os.path.join(G.A, n + ".png"), optimize=True)
    for c in ("corpo", "nucleo", "pano"):   # só a versão nítida das camadas é usada
        os.remove(os.path.join(G.A, "%s_%s.png" % (n, c)))


def casulo(nome, cor, clara):
    """Casulo rúnico: casca de pedra escura rachada, com a luz da raridade saindo pelas frestas, num ninho de cristais."""
    o = Obra(84, 102, 11)
    C = rampa_da(cor, clara)
    cx = 42
    for x, y, r, h in ((18, 78, 7, 2.0), (66, 78, 7, 2.0)):
        o.cristal(x, y, r, C, h)

    def casca(u, v):
        a = v * math.pi
        r = 27 * math.sin(a) ** 0.86 * (1 - 0.20 * math.cos(a) * -1 if a > math.pi / 2 else 1 - 0.16 * math.cos(a))
        return cx - math.cos(u * math.pi) * r, 48 - math.cos(a) * 38
    o.por(o.pedras(casca, 7, 7, NOITE, lambda u, v=0: 0.18 + 0.72 * luz_redonda(u) - 0.18 * v, 0.10, 0.0), 1.7, 0.4)
    o.brilho(cx - 4, 46, 26, G.hexa(cor), 0.30)
    for pts in ([(0.30, 0.20), (0.44, 0.34), (0.36, 0.46), (0.52, 0.60), (0.46, 0.76)], [(0.44, 0.34), (0.62, 0.30), (0.72, 0.42)],
                [(0.36, 0.46), (0.20, 0.52)], [(0.52, 0.60), (0.70, 0.64), (0.78, 0.76)]):
        im, d = o.folha()
        d.line([(x * S, y * S) for x, y in (casca(u, v) for u, v in pts)], fill=C(0.96) + (255,), width=int(2.8 * S), joint="curve")
        o.por(im, 1.0, 0, tinta=G.hexa(mistura(cor, "#120a1e", 0.35)))
    o.por(o.pedras(cilindro(cx, 21, 72, 25, 80, 0.2), 1, 9, OURO, lambda u, v=0: luz_redonda(u) - 0.05, 0.04), 1.3, 0.4, 1, 3)
    for x, y, r, h in ((29, 88, 5.5, 1.6), (55, 88, 5.5, 1.6), (42, 90, 6.5, 1.5)):
        o.cristal(x, y, r, C, h)
    o.salvar(nome, 120)


# ------------------------------------------------------------------ ícones de 32x32 ampliados 4x

TINTA = (34, 22, 44, 255)


def icone(nome, fn):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im))
    im.resize((128, 128), Image.NEAREST).save(os.path.join(ITENS, nome + ".png"), optimize=True)
    print("ok", nome)


def lume(d):
    """Moeda-chama: um losango dourado com o miolo aceso."""
    d.polygon([(16, 1), (29, 16), (16, 31), (3, 16)], fill=TINTA)
    d.polygon([(16, 3), (27, 16), (16, 29), (5, 16)], fill=(214, 140, 34, 255))
    d.polygon([(16, 3), (5, 16), (16, 29)], fill=(250, 200, 70, 255))
    d.polygon([(16, 7), (23, 16), (16, 25), (9, 16)], fill=(122, 62, 20, 255))
    d.polygon([(16, 8), (21, 17), (19, 22), (13, 22), (11, 17)], fill=(255, 150, 40, 255))
    d.polygon([(16, 12), (19, 18), (17, 21), (14, 21), (13, 18)], fill=(255, 236, 140, 255))
    d.rectangle([15, 17, 16, 20], fill=(255, 255, 240, 255))
    d.line([(8, 14), (14, 7)], fill=(255, 246, 196, 255))


def doce(d):
    """Bala rúnica embrulhada em papel rosa com uma estrela."""
    for s in (-1, 1):
        d.polygon([(16 + s * 8, 16), (16 + s * 15, 9), (16 + s * 15, 23)], fill=TINTA)
        d.polygon([(16 + s * 9, 16), (16 + s * 14, 11), (16 + s * 14, 21)], fill=(255, 150, 196, 255) if s < 0 else (214, 84, 150, 255))
        d.line([(16 + s * 10, 16), (16 + s * 14, 16)], fill=(150, 46, 110, 255))
    d.ellipse([6, 6, 26, 26], fill=TINTA)
    d.ellipse([7, 7, 25, 25], fill=(222, 74, 148, 255))
    d.ellipse([7, 7, 22, 22], fill=(255, 122, 184, 255))
    d.polygon([(16, 10), (18, 14), (22, 15), (19, 18), (20, 22), (16, 20), (12, 22), (13, 18), (10, 15), (14, 14)], fill=(255, 240, 170, 255))
    d.line([(10, 12), (13, 9)], fill=(255, 226, 240, 255), width=1)


def ginasio(d):
    d.ellipse([5, 24, 27, 31], fill=TINTA)
    d.ellipse([6, 25, 26, 30], fill=(198, 190, 206, 255))
    d.polygon([(11, 27), (13, 12), (19, 12), (21, 27)], fill=TINTA)
    d.polygon([(12, 26), (14, 13), (16, 13), (16, 27)], fill=(133, 114, 158, 255))
    d.polygon([(16, 13), (18, 13), (20, 26), (16, 27)], fill=(84, 68, 112, 255))
    d.ellipse([4, 7, 28, 15], fill=TINTA)
    d.ellipse([5, 8, 27, 14], fill=(247, 207, 104, 255))
    d.ellipse([8, 9, 24, 12], fill=(240, 72, 58, 255))
    d.polygon([(16, 0), (20, 5), (16, 11), (12, 5)], fill=TINTA)
    d.polygon([(16, 1), (19, 5), (16, 10), (13, 5)], fill=(120, 220, 255, 255))
    d.polygon([(16, 1), (13, 5), (16, 10)], fill=(214, 248, 255, 255))
    d.polygon([(12, 14), (20, 14), (20, 21), (16, 24), (12, 21)], fill=TINTA)
    d.polygon([(13, 14), (19, 14), (19, 20), (16, 23), (13, 20)], fill=(47, 125, 240, 255))


if __name__ == "__main__":
    so = sys.argv[1:]
    for id_, c in list(CFG["ordens"].items()) + [("livre", {"cor": "#8d86a0", "cor2": "#d8d2e6"})]:
        if not so or id_ in so:
            torre(id_, c["cor"], c["cor2"])
    if not so:
        casulo("casulo_1", "#a35cff", "#ecd0ff")
        casulo("casulo_2", "#ff8a2a", "#ffe08a")
        casulo("casulo_3", "#28d0ff", "#e8ffff")
        icone("lume", lume)
        icone("doce_animo", doce)
        icone("ginasio", ginasio)
