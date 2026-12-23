#!/usr/bin/env python3
"""A arena de dentro das torres (ginásios): arquibancada de pedra com magos torcendo, estandartes e o piso de runas.

Sai em camadas de 1280x720, com o céu transparente para a paisagem do reino aparecer atrás:
  arena_fundo.png              arquibancada, colunas e arcos
  arena_publico_a.png / _b.png a torcida em dois grupos (o jogo balança um de cada vez)
  arena_frente.png             a mureta e o piso, com os desenhos em pedra
  arena_cor.png                panos, frisos e runas em tons de cinza: o jogo pinta na cor da Ordem
O jogo monta tudo em ui/arena_ginasio.gd. Uso: python ferramentas/gerar_arena_ginasio.py     Precisa de numpy.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(RAIZ, "jogo", "arte", "batalha")
W, H, S = 1280, 720, 2
TINTA = (30, 20, 38, 255)
MURETA = 318      # topo da mureta (no meio)
PISO = 372        # onde o piso começa
CENTRO = (640, 560)
random.seed(11)


def tela():
    return Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))


def esc(p):
    return [(x * S, y * S) for x, y in p]


def poli(d, pts, cor, linha=TINTA, larg=3):
    p = esc(pts)
    d.polygon(p, fill=cor)
    if linha:
        d.line(p + [p[0], p[1]], fill=linha, width=larg * S // 2, joint="curve")


def mistura(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a[:3], b[:3])) + (255,)


def curva(x, y, fundo=26):
    """A arena é redonda: tudo que está longe do meio desce um pouco na direção de quem olha."""
    k = (x - 640) / 640.0
    return y + fundo * k * k


def faixa(d, y0, y1, cor, fundo=26, linha=TINTA, passo=16):
    xs = list(range(-20, W + 21, passo))
    poli(d, [(x, curva(x, y0, fundo)) for x in xs] + [(x, curva(x, y1, fundo)) for x in reversed(xs)], cor, linha)


PEDRA = [(58, 50, 78), (88, 78, 110), (122, 110, 142), (160, 148, 174), (200, 190, 208)]


def fundo():
    im = tela()
    d = ImageDraw.Draw(im)
    # degraus da arquibancada, do alto para baixo
    for i in range(4):
        y = 196 + i * 32
        faixa(d, y, y + 12, PEDRA[3] + (255,), 40 - i * 4)
        faixa(d, y + 12, y + 34, PEDRA[1 if i % 2 else 0] + (255,), 40 - i * 4)
        for x in range(-10, W + 10, 52):
            xx = x + (i % 2) * 26
            d.line(esc([(xx, curva(xx, y + 13, 40 - i * 4)), (xx, curva(xx, y + 33, 40 - i * 4))]), fill=(44, 37, 62, 255), width=S)
    # colunas com arcos no alto
    cols = [70, 260, 450, 830, 1020, 1210]
    for a, b in ((0, 1), (1, 2), (3, 4), (4, 5)):
        x0, x1 = cols[a], cols[b]
        m, r = (x0 + x1) / 2, (x1 - x0) / 2
        y = curva(m, 118, 40)
        fora = [(m + math.cos(t) * (r + 13), y - math.sin(t) * 62) for t in np.linspace(math.pi, 0, 28)]
        dentro = [(m + math.cos(t) * (r - 13), y - math.sin(t) * 40) for t in np.linspace(0, math.pi, 28)]
        poli(d, fora + dentro, PEDRA[2] + (255,))
        for t in np.linspace(math.pi * 0.92, math.pi * 0.08, 9):
            d.line(esc([(m + math.cos(t) * (r + 11), y - math.sin(t) * 60), (m + math.cos(t) * (r - 11), y - math.sin(t) * 42)]), fill=PEDRA[1] + (255,), width=S)
        d.line(esc([(px, py + 5) for px, py in fora[3:-3]]), fill=PEDRA[4] + (255,), width=2 * S)
    for x in cols:
        t0, t1 = curva(x, 108, 40), curva(x, 226, 40)
        poli(d, [(x - 15, t0), (x + 15, t0), (x + 17, t1), (x - 17, t1)], PEDRA[2] + (255,))
        poli(d, [(x - 13, t0 + 2), (x - 5, t0 + 2), (x - 6, t1 - 2), (x - 15, t1 - 2)], PEDRA[4] + (255,), None)
        poli(d, [(x + 7, t0 + 2), (x + 13, t0 + 2), (x + 15, t1 - 2), (x + 8, t1 - 2)], PEDRA[1] + (255,), None)
        for k in range(1, 4):
            y = t0 + (t1 - t0) * k / 4
            d.line(esc([(x - 15, y), (x + 15, y)]), fill=PEDRA[0] + (255,), width=S)
        poli(d, [(x - 23, t0 - 12), (x + 23, t0 - 12), (x + 19, t0 + 4), (x - 19, t0 + 4)], PEDRA[3] + (255,))
        poli(d, [(x - 23, t1 - 6), (x + 23, t1 - 6), (x + 25, t1 + 8), (x - 25, t1 + 8)], PEDRA[3] + (255,))
        # braseiro
        poli(d, [(x - 14, t0 - 28), (x + 14, t0 - 28), (x + 7, t0 - 12), (x - 7, t0 - 12)], (92, 62, 40, 255))
        d.line(esc([(x - 12, t0 - 25), (x + 12, t0 - 25)]), fill=(236, 178, 84, 255), width=2 * S)
    return im


ROUPAS = [(92, 66, 150), (52, 98, 150), (160, 62, 70), (60, 126, 84), (176, 126, 54), (74, 70, 96), (150, 82, 140), (54, 132, 136)]
PELES = [(255, 214, 176), (226, 170, 124), (170, 112, 76), (112, 70, 50)]
CABELOS = [(60, 36, 30), (120, 70, 36), (34, 28, 40), (214, 162, 74), (180, 74, 42), (206, 200, 210)]


def mago(d, x, y, e, r):
    """Um torcedor pequeno: capa, rosto, chapéu ou cabelo, e às vezes os braços para o alto."""
    c = r.choice(ROUPAS)
    pele = r.choice(PELES)
    esc_ = mistura(c, (20, 12, 30), 0.35)
    if r.random() < 0.5:
        for s in ((-1, 1) if r.random() < 0.6 else (r.choice((-1, 1)),)):
            d.line(esc([(x + s * 6 * e, y - 12 * e), (x + s * 11 * e, y - 25 * e)]), fill=TINTA, width=int(7 * e * S))
            d.line(esc([(x + s * 6 * e, y - 12 * e), (x + s * 11 * e, y - 25 * e)]), fill=c + (255,), width=int(4.5 * e * S))
            q = (x + s * 11 * e, y - 26 * e)
            d.ellipse(esc([(q[0] - 2.8 * e, q[1] - 2.8 * e), (q[0] + 2.8 * e, q[1] + 2.8 * e)]), fill=pele + (255,), outline=TINTA)
    poli(d, [(x - 6 * e, y - 15 * e), (x + 6 * e, y - 15 * e), (x + 10 * e, y + 4 * e), (x - 10 * e, y + 4 * e)], c + (255,), TINTA, 2)
    poli(d, [(x + 1 * e, y - 14 * e), (x + 5 * e, y - 14 * e), (x + 9 * e, y + 3 * e), (x + 3 * e, y + 3 * e)], esc_, None)
    cb = r.choice(CABELOS)
    d.ellipse(esc([(x - 7.4 * e, y - 29 * e), (x + 7.4 * e, y - 14 * e)]), fill=cb + (255,), outline=TINTA, width=S)
    d.ellipse(esc([(x - 5.4 * e, y - 25.5 * e), (x + 5.4 * e, y - 14.6 * e)]), fill=pele + (255,))
    for s in (-1, 1):
        d.ellipse(esc([(x + s * 2.4 * e - 0.9, y - 21 * e - 1.1), (x + s * 2.4 * e + 0.9, y - 21 * e + 1.1)]), fill=TINTA)
    if r.random() < 0.55:
        d.arc(esc([(x - 2.4 * e, y - 20.5 * e), (x + 2.4 * e, y - 16.4 * e)]), 10, 170, fill=(120, 40, 50, 255), width=S)
    if r.random() < 0.45:  # chapéu de mago
        ch = r.choice(ROUPAS)
        poli(d, [(x - 10 * e, y - 25 * e), (x + 10 * e, y - 25 * e), (x + 4 * e, y - 29 * e), (x + 5 * e, y - 42 * e), (x - 4 * e, y - 29 * e)], ch + (255,), TINTA, 2)
        d.line(esc([(x - 4 * e, y - 28.5 * e), (x + 4 * e, y - 28.5 * e)]), fill=(240, 196, 92, 255), width=2 * S)


def publico():
    a, b = tela(), tela()
    da, db = ImageDraw.Draw(a), ImageDraw.Draw(b)
    r = random.Random(5)
    for i in range(4):
        y = 210 + i * 32
        x = -6 + (i % 2) * 15
        while x < W + 10:
            if r.random() < 0.9:
                mago(da if r.random() < 0.5 else db, x + r.uniform(-4, 4), curva(x, y, 40 - i * 4), 0.92 + i * 0.07, r)
            x += 29 + i * 1.5
    # quem está no alto fica na sombra
    for im in (a, b):
        n = np.asarray(im).astype(np.float32).copy()
        k = np.clip((np.arange(H * S) / S - 150) / 190.0, 0, 1)[:, None, None]
        n[..., :3] = n[..., :3] * (0.58 + 0.34 * k) + np.array([34, 24, 58]) * (0.42 - 0.34 * k) * 0.6
        im.paste(Image.fromarray(np.clip(n, 0, 255).astype(np.uint8), "RGBA"))
    return a, b


def frente():
    im = tela()
    d = ImageDraw.Draw(im)
    # piso: pedras em anéis, maiores perto de quem olha
    ys = np.arange(H * S) / S
    xs = np.arange(W * S) / S
    X, Y = np.meshgrid(xs, ys)
    borda = PISO + 26 * ((X - 640) / 640.0) ** 2
    dx, dy = (X - CENTRO[0]) / 3.1, (Y - CENTRO[1])
    raio = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)
    anel = np.floor(raio / 26.0)
    n = np.maximum(8, 8 + anel * 4)
    setor = np.floor((ang / (2 * math.pi) + 0.5 + (anel % 2) * 0.5 / n) * n)
    sorte = np.modf(np.abs(np.sin(anel * 12.98 + setor * 78.23) * 4375.85))[0]
    luz = 0.42 + 0.30 * np.clip((Y - PISO) / 348.0, 0, 1) + (sorte - 0.5) * 0.10
    luz += 0.16 * np.exp(-(raio / 120.0) ** 2)
    luz *= 1.0 - 0.34 * np.clip((np.abs(X - 640) - 380) / 300.0, 0, 1)
    fr = np.modf(raio / 26.0)[0] * 26.0
    fs = np.modf((ang / (2 * math.pi) + 0.5 + (anel % 2) * 0.5 / n) * n)[0]
    junta = (fr < 1.6) | (fs * 2 * math.pi * np.maximum(raio, 4) / n < 1.5)
    claro = (fr >= 1.6) & (fr < 3.4)
    luz = np.where(junta, luz - 0.17, np.where(claro, luz + 0.07, luz))
    r1, r2 = np.array([48, 40, 66.0]), np.array([184, 170, 192.0])
    arr = np.asarray(im).copy()
    dentro = Y >= borda
    for c in range(3):
        arr[..., c] = np.where(dentro, np.clip(r1[c] + (r2[c] - r1[c]) * luz, 0, 255), 0)
    arr[..., 3] = np.where(dentro, 255, 0)
    im = Image.fromarray(arr.astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(im)
    # mureta
    faixa(d, MURETA + 10, PISO, PEDRA[1] + (255,))
    faixa(d, MURETA + 10, MURETA + 20, PEDRA[0] + (255,), linha=None)
    for x in range(0, W + 1, 64):
        d.line(esc([(x, curva(x, MURETA + 20)), (x, curva(x, PISO))]), fill=PEDRA[0] + (255,), width=S)
    faixa(d, MURETA, MURETA + 11, PEDRA[3] + (255,))
    faixa(d, MURETA + 1, MURETA + 4, PEDRA[4] + (255,), linha=None)
    faixa(d, PISO - 8, PISO + 2, PEDRA[2] + (255,))
    # sombra da mureta no piso
    s = tela()
    faixa(ImageDraw.Draw(s), PISO + 2, PISO + 22, (20, 12, 34, 120), linha=None)
    im.alpha_composite(s.filter(ImageFilter.GaussianBlur(5 * S)))
    return im


def cor():
    im = tela()
    d = ImageDraw.Draw(im)

    def cz(v, a=255):
        return (v, v, v, a)
    # friso da mureta e panos pendurados nela
    faixa(d, MURETA + 24, MURETA + 32, cz(236), linha=None)
    for x in list(range(96, 560, 128)) + list(range(720, 1230, 128)):
        y = curva(x, MURETA + 8)
        poli(d, [(x - 25, y), (x + 25, y), (x + 25, y + 34), (x, y + 48), (x - 25, y + 34)], cz(205))
        poli(d, [(x - 21, y + 2), (x - 11, y + 2), (x - 11, y + 37), (x - 21, y + 32)], cz(250), None)
        poli(d, [(x, y + 10), (x + 9, y + 20), (x, y + 32), (x - 9, y + 20)], cz(255), TINTA, 2)
    # estandartes compridos nas colunas
    for x in (70, 260, 450, 830, 1020, 1210):
        y = curva(x, 124, 40)
        poli(d, [(x - 17, y), (x + 17, y), (x + 17, y + 70), (x, y + 86), (x - 17, y + 70)], cz(214))
        poli(d, [(x - 14, y + 2), (x - 6, y + 2), (x - 6, y + 76), (x - 14, y + 70)], cz(250), None)
        poli(d, [(x, y + 20), (x + 9, y + 34), (x, y + 50), (x - 9, y + 34)], cz(255), TINTA, 2)
        d.line(esc([(x - 21, y), (x + 21, y)]), fill=TINTA, width=5 * S)
    # runas do piso: três anéis, raios e losangos
    g = tela()
    e = ImageDraw.Draw(g)

    def aro(rx, larg, a):
        ry = rx / 3.1
        e.ellipse(esc([(640 - rx, CENTRO[1] - ry), (640 + rx, CENTRO[1] + ry)]), outline=cz(255, a), width=larg * S)
    aro(456, 7, 235)
    aro(428, 3, 170)
    aro(212, 5, 215)
    for k in range(16):
        a = k * math.pi / 8
        p = [(640 + math.cos(a + da) * rr, CENTRO[1] + math.sin(a + da) * rr / 3.1) for rr, da in ((398, 0), (352, 0.075), (300, 0), (352, -0.075))]
        e.polygon(esc(p), fill=cz(255, 200 if k % 2 == 0 else 110))
    est = []
    for k in range(16):
        a = k * math.pi / 8
        rr = 186 if k % 2 == 0 else 84
        est.append((640 + math.cos(a) * rr, CENTRO[1] + math.sin(a) * rr / 3.1))
    e.line(esc(est + est[:2]), fill=cz(255, 205), width=4 * S, joint="curve")
    im.alpha_composite(g)
    return im


def salvar(im, nome):
    im = im.resize((W, H), Image.LANCZOS)
    im.save(os.path.join(B, nome + ".png"), optimize=True)
    return im


if __name__ == "__main__":
    salvar(fundo(), "arena_fundo")
    a, b = publico()
    salvar(a, "arena_publico_a")
    salvar(b, "arena_publico_b")
    salvar(frente(), "arena_frente")
    salvar(cor(), "arena_cor")
    print("arena do ginásio: 5 camadas")
