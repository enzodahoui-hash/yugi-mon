#!/usr/bin/env python3
"""Arte da mina aprimorada, desenhada por código (pixel art original, semente fixa).

Gera, nos nomes que o briefing `docs/briefings/mineracao-aprimorada.md` espera:
  jogo/arte/interiores/int_mina_1.png, int_mina_2.png, int_mina_3.png   (40x22 tiles, 640x352)
  jogo/arte/mapa/obj_int_mina_pedra_<raridade>_<cheio|meio|vazio>.png  (pedras de Aço Negro, 32 a 48x64)
  jogo/arte/mapa/obj_int_mina_<objeto>.png                               (vagonete, viga, lanterna...)
  jogo/arte/mapa/mina_entrada_nova.png                                    (8x6 tiles, 128x96)
  jogo/arte/itens/bencao_forja.png, picareta_hud.png                     (128x128)
  jogo/arte/mina_previa.png (só para olhar)

Se o dono mandar artes feitas no Flow com os mesmos nomes, elas substituem estas.
Rodar: python ferramentas/gerar_mina_arte.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(RAIZ, "jogo", "arte")
T = 16
CONTORNO = (22, 16, 26, 255)

# Só existe um minério: o Aço Negro. A cor é a RARIDADE da pedra (jogo/data/mineracao.json):
# quanto mais rara, maior a pedra, mais batidas e mais Aço por batida.
MINERIOS = {  # 5 tons do brilho da raridade: sombra, escuro, base, claro, brilho
    "branca": [(92, 96, 118), (150, 154, 176), (200, 204, 222), (236, 238, 250), (255, 255, 255)],
    "verde": [(18, 70, 48), (32, 120, 74), (60, 178, 104), (130, 232, 150), (220, 255, 220)],
    "azul": [(20, 40, 110), (36, 80, 178), (64, 132, 236), (130, 196, 255), (220, 242, 255)],
    "vermelha": [(80, 14, 28), (150, 30, 46), (214, 60, 72), (250, 130, 120), (255, 222, 210)],
    "amarela": [(110, 70, 10), (176, 124, 20), (236, 188, 44), (255, 230, 110), (255, 252, 214)],
}
# tamanho (px) e quantos cristais por raridade: pequena, pequena, média, grande, alta
PEDRA = {"branca": (32, 32, 3), "verde": (32, 32, 4), "azul": (40, 40, 5), "vermelha": (48, 48, 7), "amarela": (48, 64, 9)}
ACO = [(14, 12, 20), (34, 32, 46), (54, 52, 70), (80, 78, 100), (124, 122, 146)]  # rocha de Aço Negro
ROCHA = [(30, 24, 30), (54, 44, 50), (82, 68, 70), (112, 96, 92), (140, 124, 116)]
MADEIRA = [(52, 32, 20), (92, 58, 34), (132, 88, 50), (170, 122, 72)]
FERRO = [(30, 30, 38), (60, 62, 74), (100, 104, 120), (150, 156, 172)]


def novo(w, h, cor=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), cor)


def contornar(im):
    """Contorno escuro de 1 px em volta do que é opaco."""
    w, h = im.size
    px = im.load()
    marcar = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 200 and px[nx, ny][:3] != CONTORNO[:3]:
                        marcar.append((x, y))
                        break
    for x, y in marcar:
        px[x, y] = CONTORNO
    return im


def elipse(d, x0, y0, x1, y1, cor):
    d.ellipse((x0, y0, x1, y1), fill=cor)


def misturar(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def escurecer(c, f):
    return tuple(int(v * f) for v in c[:3])


# ------------------------------------------------------------------ cristais e veios

def cristal(d, x, base_y, larg, alt, cores, incl=0, rachado=False, r=None):
    """Prisma facetado: face esquerda escura, direita clara, ponta com brilho."""
    topo = (x + incl, base_y - alt)
    esq = (x - larg // 2, base_y)
    dir_ = (x + larg - larg // 2, base_y)
    meio_b = (x, base_y + 1)
    meio_t = (x + incl, base_y - alt + max(2, larg // 2))
    d.polygon([esq, (esq[0], base_y - alt * 0.55), topo, meio_t, meio_b], fill=cores[1])
    d.polygon([meio_b, meio_t, topo, (dir_[0], base_y - alt * 0.55), dir_], fill=cores[3])
    d.line([meio_t, meio_b], fill=cores[2])
    d.line([topo, meio_t], fill=cores[4])
    d.point((topo[0], topo[1] + 1), fill=cores[4])
    if rachado and r:
        cx, cy = x + r.randint(-1, 1), base_y - alt // 2
        d.line([(cx - 2, cy - 1), (cx, cy + 1), (cx + 2, cy)], fill=cores[0])


def base_rocha(d, w, h, r, escuro=1.0):
    c = [escurecer(k, escuro) for k in ROCHA]
    elipse(d, 1, h - 13, w - 2, h - 1, c[1])
    elipse(d, 3, h - 12, w - 6, h - 5, c[2])
    elipse(d, 5, h - 11, w // 2, h - 8, c[3])
    for _ in range(6):
        x, y = r.randint(4, w - 5), r.randint(h - 10, h - 3)
        d.point((x, y), fill=c[0])
        d.point((x + 1, y), fill=c[4] if r.random() < 0.4 else c[0])


def halo(im, cores, forca):
    """Luz suave da cor do minério em volta (pixels translúcidos, sem desfoque)."""
    w, h = im.size
    px = im.load()
    luz = cores[3]
    copia = im.copy().load()
    for y in range(h):
        for x in range(w):
            if copia[x, y][3] == 0:
                perto = 0
                for dx in range(-2, 3):
                    for dy in range(-2, 3):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and copia[nx, ny][3] > 0:
                            perto += 1
                if perto and (x + y) % 2 == 0:
                    px[x, y] = luz + (int(min(1, perto / 10) * forca),)


def bloco_aco(d, w, h, r, f=1.0):
    """Corpo da pedra de Aço Negro: rocha preta-azulada facetada com veios metálicos."""
    c = [escurecer(k, f) for k in ACO]
    base = h - 3
    topo = int(h * 0.30)
    pts = [(2, base), (1, base - h // 4), (w // 5, topo + h // 6), (w // 2 - 2, topo), (w - w // 4, topo + h // 10),
           (w - 2, base - h // 3), (w - 2, base)]
    d.polygon(pts, fill=c[1])
    d.polygon([(w // 5, topo + h // 6), (w // 2 - 2, topo), (w // 2 + 1, base - 2), (4, base - 1)], fill=c[2])
    d.polygon([(w // 5 + 2, topo + h // 6 + 1), (w // 2 - 2, topo + 1), (w // 2 - 3, topo + h // 5)], fill=c[3])
    for _ in range(w // 6):  # riscos de metal
        x, y = r.randint(4, w - 6), r.randint(topo + 4, base - 3)
        d.line([(x, y), (x + r.randint(2, 4), y - r.randint(0, 2))], fill=c[4])
    elipse(d, 0, base - 3, w - 1, h - 1, escurecer(ROCHA[1], f))  # chão em volta
    return topo, base


def veio(nome, estado, seed):
    cores = MINERIOS[nome]
    w, h, qtd = PEDRA[nome]
    r = random.Random(seed)
    im = novo(w, h)
    d = ImageDraw.Draw(im)
    topo, base = bloco_aco(d, w, h, r, 1.0 if estado != "vazio" else 0.8)
    if estado == "vazio":
        apagado = [misturar(c, ACO[2], 0.7) for c in cores]
        for k in range(max(2, qtd // 3)):
            x = 6 + k * (w - 12) // max(1, qtd // 3)
            elipse(d, x, base - 6 - k % 2 * 3, x + 4, base - 3 - k % 2 * 3, ACO[0])  # buracos
            cristal(d, x + 2, base - 4, 3, 3, apagado, 0)
    else:
        # veios brilhantes riscando a rocha (a cor da raridade)
        for _ in range(2 + qtd // 2):
            x, y = r.randint(5, w - 8), r.randint(topo + 5, base - 6)
            pts = [(x, y)]
            for _ in range(r.randint(2, 4)):
                x += r.randint(2, 5)
                y += r.randint(-3, 3)
                pts.append((x, y))
            d.line(pts, fill=cores[2] if estado == "cheio" else cores[1], width=1)
            d.point(pts[0], fill=cores[4])
        # cristais encravados na face da pedra, não por cima dela
        n = qtd if estado == "cheio" else max(2, qtd // 2)
        for k in range(n):
            x = r.randint(6, w - 7)
            by = r.randint(topo + h // 4, base - 1)
            alt = r.randint(4, 4 + h // 6)
            if estado == "meio":
                alt = max(3, alt * 2 // 3)
            cristal(d, x, by, r.randint(3, 5), alt, cores, r.choice([-1, 0, 1]), rachado=(estado == "meio"), r=r)
        for _ in range(qtd):  # pontinhos de brilho na rocha
            d.point((r.randint(4, w - 5), r.randint(topo + 3, base - 2)), fill=cores[3])
        if estado == "meio":
            for _ in range(5):
                d.point((r.randint(3, w - 4), r.randint(base - 1, h - 2)), fill=cores[2])
    contornar(im)
    if estado != "vazio":
        halo(im, cores, (60 + qtd * 8) if estado == "cheio" else 40)
    return im


# ------------------------------------------------------------------ objetos

def vagonete(cheio):
    im = novo(32, 24)
    d = ImageDraw.Draw(im)
    d.polygon([(3, 6), (29, 6), (26, 18), (6, 18)], fill=FERRO[1])
    d.polygon([(4, 7), (28, 7), (26, 9), (6, 9)], fill=FERRO[2])
    for x in (8, 16, 24):
        d.line([(x, 8), (x - (1 if x < 16 else -1 if x > 16 else 0), 17)], fill=FERRO[0])
    d.line([(3, 6), (29, 6)], fill=FERRO[3])
    for cx in (9, 23):
        elipse(d, cx - 3, 16, cx + 3, 22, FERRO[0])
        elipse(d, cx - 1, 18, cx + 1, 20, FERRO[2])
    if cheio:
        r = random.Random(3)
        for _ in range(9):
            nome = r.choice(["azul", "verde", "vermelha", "branca"])
            x = r.randint(7, 24)
            cristal(d, x, 7, 4, r.randint(4, 7), MINERIOS[nome], r.choice([-1, 0, 1]))
        elipse(d, 6, 3, 26, 9, (40, 34, 40))
        for x in range(7, 26, 3):
            cristal(d, x, 7, 4, 5, MINERIOS[["azul", "verde", "vermelha", "branca"][x % 4]], 0)
    return contornar(im)


def arco_viga():
    im = novo(48, 48)
    d = ImageDraw.Draw(im)
    for x0 in (4, 38):
        d.rectangle((x0, 8, x0 + 6, 47), fill=MADEIRA[1])
        d.rectangle((x0 + 1, 8, x0 + 2, 47), fill=MADEIRA[3])
        d.rectangle((x0 + 5, 8, x0 + 6, 47), fill=MADEIRA[0])
    d.rectangle((0, 3, 47, 10), fill=MADEIRA[2])
    d.rectangle((0, 3, 47, 4), fill=MADEIRA[3])
    d.rectangle((0, 9, 47, 10), fill=MADEIRA[0])
    for x in (7, 41):
        d.point((x, 6), fill=FERRO[3])
        d.point((x, 20), fill=FERRO[3])
    d.line([(10, 10), (16, 16)], fill=MADEIRA[1], width=2)
    d.line([(37, 10), (31, 16)], fill=MADEIRA[1], width=2)
    return contornar(im)


def lanterna_cristal():
    im = novo(16, 32)
    d = ImageDraw.Draw(im)
    d.rectangle((7, 10, 8, 31), fill=FERRO[1])
    d.rectangle((4, 29, 11, 31), fill=FERRO[0])
    d.rectangle((3, 2, 12, 12), fill=FERRO[0])
    cristal(d, 8, 11, 6, 8, MINERIOS["azul"], 0)
    d.rectangle((2, 1, 13, 2), fill=FERRO[2])
    contornar(im)
    halo(im, MINERIOS["azul"], 110)
    return im


def mesa_capataz():
    im = novo(32, 24)
    d = ImageDraw.Draw(im)
    d.rectangle((2, 8, 29, 13), fill=MADEIRA[2])
    d.rectangle((2, 8, 29, 9), fill=MADEIRA[3])
    for x in (4, 26):
        d.rectangle((x, 13, x + 2, 23), fill=MADEIRA[1])
    d.rectangle((6, 4, 16, 8), fill=(220, 206, 170))  # mapa
    d.line([(8, 6), (14, 5)], fill=(150, 60, 50))
    d.rectangle((20, 3, 24, 8), fill=(236, 188, 44))  # lampião
    d.point((22, 2), fill=(255, 250, 210))
    return contornar(im)


def caixote():
    im = novo(16, 16)
    d = ImageDraw.Draw(im)
    d.rectangle((1, 3, 14, 15), fill=MADEIRA[2])
    d.rectangle((1, 3, 14, 4), fill=MADEIRA[3])
    d.line([(1, 9), (14, 9)], fill=MADEIRA[0])
    d.line([(2, 4), (13, 14)], fill=MADEIRA[1])
    d.line([(4, 1), (7, 5)], fill=FERRO[2], width=2)  # cabo de picareta
    d.line([(2, 1), (9, 1)], fill=FERRO[3])
    return contornar(im)


def pilha_minerio():
    im = novo(32, 24)
    d = ImageDraw.Draw(im)
    elipse(d, 2, 10, 30, 23, ROCHA[2])
    elipse(d, 6, 8, 24, 18, ROCHA[3])
    r = random.Random(9)
    for i in range(7):
        nome = ["azul", "verde", "branca", "vermelha"][i % 4]
        cristal(d, r.randint(7, 25), r.randint(14, 19), 4, r.randint(4, 7), MINERIOS[nome], r.choice([-1, 1]))
    return contornar(im)


def fogueira():
    im = novo(16, 16)
    d = ImageDraw.Draw(im)
    for a in (-0.5, 0.5):
        d.line([(3, 14), (13, 12)] if a < 0 else [(3, 12), (13, 14)], fill=MADEIRA[1], width=2)
    d.polygon([(5, 12), (8, 2), (11, 12)], fill=(230, 90, 30))
    d.polygon([(6, 12), (8, 5), (10, 12)], fill=(255, 190, 60))
    d.point((8, 8), fill=(255, 250, 210))
    for x in (2, 13):
        elipse(d, x - 1, 12, x + 1, 14, ROCHA[3])
    contornar(im)
    halo(im, [(0, 0, 0), (0, 0, 0), (0, 0, 0), (255, 170, 80)], 80)
    return im


def barreira():
    im = novo(32, 16)
    d = ImageDraw.Draw(im)
    for x in (3, 26):
        d.rectangle((x, 2, x + 3, 15), fill=MADEIRA[1])
    for y, cor in ((4, (236, 188, 44)), (9, (236, 188, 44))):
        d.rectangle((1, y, 30, y + 3), fill=cor)
        for x in range(2, 30, 6):
            d.polygon([(x, y), (x + 3, y), (x + 1, y + 3), (x - 2, y + 3)], fill=(30, 24, 30))
    return contornar(im)


def estalagmite(seed):
    r = random.Random(seed)
    im = novo(16, 24)
    d = ImageDraw.Draw(im)
    d.polygon([(2, 23), (7, r.randint(2, 6)), (13, 23)], fill=ROCHA[2])
    d.polygon([(7, 6), (9, 23), (13, 23)], fill=ROCHA[1])
    d.line([(6, 10), (5, 20)], fill=ROCHA[3])
    return contornar(im)


# ------------------------------------------------------------------ andares (40x22 tiles)

def textura_rocha(im, x0, y0, x1, y1, pal, r, blocos=True):
    d = ImageDraw.Draw(im)
    d.rectangle((x0, y0, x1, y1), fill=pal[1])
    if blocos:
        for y in range(y0, y1, 8):
            off = r.randint(0, 10)
            for x in range(x0 - off, x1, r.randint(10, 16)):
                bw, bh = r.randint(8, 14), r.randint(5, 7)
                d.rectangle((x, y, x + bw, y + bh), fill=pal[2])
                d.line([(x, y), (x + bw, y)], fill=pal[3])
                d.line([(x, y + bh), (x + bw, y + bh)], fill=pal[0])
    for _ in range((x1 - x0) * (y1 - y0) // 40):
        d.point((r.randint(x0, x1), r.randint(y0, y1)), fill=pal[r.choice([0, 3])])


def chao(im, x0, y0, x1, y1, pal, r):
    """Chão de lajes irregulares (células de Voronoi) com borda chanfrada, cascalho e rachaduras."""
    d = ImageDraw.Draw(im)
    px = im.load()
    pontos = [(r.randint(x0, x1), r.randint(y0, y1), r.choice([1, 2, 2, 3])) for _ in range((x1 - x0) * (y1 - y0) // 520)]
    grade = {}
    for p in pontos:
        grade.setdefault((p[0] // 32, p[1] // 32), []).append(p)
    for y in range(y0, y1):
        for x in range(x0, x1):
            gx, gy = x // 32, y // 32
            m1 = m2 = 1e9
            tom = 2
            for ax in (gx - 1, gx, gx + 1):
                for ay in (gy - 1, gy, gy + 1):
                    for (px_, py_, t) in grade.get((ax, ay), ()):
                        dd = (px_ - x) ** 2 + ((py_ - y) * 1.3) ** 2
                        if dd < m1:
                            m2, m1, tom = m1, dd, t
                        elif dd < m2:
                            m2 = dd
            borda = math.sqrt(m2) - math.sqrt(m1)
            base = misturar(pal[2], pal[tom], 0.45)
            if borda < 1.2:
                c = misturar(pal[0], pal[1], 0.5)
            elif borda < 2.4:
                c = misturar(base, pal[1], 0.5)
            else:
                c = base
            px[x, y] = c + (255,)
    for _ in range((x1 - x0) * (y1 - y0) // 30):  # grão
        x, y = r.randint(x0, x1 - 1), r.randint(y0, y1 - 1)
        d.point((x, y), fill=pal[r.choice([0, 1, 3])])
    for _ in range((x1 - x0) * (y1 - y0) // 900):  # montinhos de cascalho
        cx, cy = r.randint(x0 + 4, x1 - 8), r.randint(y0 + 4, y1 - 6)
        for _ in range(r.randint(4, 9)):
            x, y = cx + r.randint(-5, 5), cy + r.randint(-3, 3)
            d.rectangle((x, y, x + 2, y + 1), fill=pal[3])
            d.point((x, y + 2), fill=pal[0])
            d.point((x + 2, y + 2), fill=pal[0])
    for _ in range((x1 - x0) * (y1 - y0) // 6000):  # rachaduras
        x, y = r.randint(x0, x1), r.randint(y0, y1)
        pts = [(x, y)]
        for _ in range(r.randint(3, 6)):
            x += r.randint(-8, 8)
            y += r.randint(2, 7)
            pts.append((x, y))
        d.line(pts, fill=pal[0], width=1)


def parede_irregular(im, y_base, pal, r, W):
    """Borda de rocha recortada caindo da parede do fundo sobre o chão, com pedregulhos."""
    d = ImageDraw.Draw(im)
    x = 0
    while x < W:
        w = r.randint(10, 26)
        h = r.randint(3, 12)
        d.polygon([(x, y_base), (x + w // 3, y_base + h), (x + 2 * w // 3, y_base + h - r.randint(0, 3)), (x + w, y_base)], fill=pal[1])
        d.line([(x, y_base), (x + w // 3, y_base + h), (x + 2 * w // 3, y_base + h - 2)], fill=pal[0])
        d.point((x + w // 3, y_base + 2), fill=pal[3])
        x += w - 2


def pedregulho(d, x, y, w, h, pal):
    elipse(d, x, y, x + w, y + h, pal[0])
    elipse(d, x + 1, y + 1, x + w - 1, y + h - 2, pal[2])
    elipse(d, x + 2, y + 1, x + w // 2, y + h // 2, pal[3])
    d.point((x + 3, y + 2), fill=pal[4] if len(pal) > 4 else pal[3])


def luz(im, cx, cy, raio, cor, forca=0.55):
    """Poça de luz quente/fria somada ao chão."""
    px = im.load()
    W, H = im.size
    for y in range(max(0, cy - raio), min(H, cy + raio)):
        for x in range(max(0, cx - raio), min(W, cx + raio)):
            dd = math.sqrt((x - cx) ** 2 + ((y - cy) * 1.4) ** 2) / raio
            if dd < 1:
                f = forca * (1 - dd) ** 2
                c = px[x, y]
                px[x, y] = tuple(min(255, int(c[k] + (cor[k] - c[k] * 0.3) * f)) for k in range(3)) + (255,)


def vinheta(im, forca=0.75):
    w, h = im.size
    px = im.load()
    for y in range(h):
        for x in range(w):
            dx = (x - w / 2) / (w / 2)
            dy = (y - h / 2) / (h / 2)
            dist = min(1.0, math.sqrt(dx * dx * 0.8 + dy * dy * 1.1))
            f = 1 - forca * max(0, dist - 0.45) / 0.55
            c = px[x, y]
            px[x, y] = (int(c[0] * f), int(c[1] * f), int(c[2] * f), 255)


def colar(im, spr, x, y):
    im.alpha_composite(spr, (int(x), int(y)))


def trilho_h(d, y, x0, x1):
    for x in range(x0, x1, 5):
        d.rectangle((x, y - 1, x + 2, y + 6), fill=MADEIRA[1])
    d.line([(x0, y), (x1, y)], fill=FERRO[3])
    d.line([(x0, y + 5), (x1, y + 5)], fill=FERRO[3])


def andar(n):
    r = random.Random(100 + n)
    W, H = 40 * T, 22 * T
    tema = {
        1: dict(rocha=ROCHA, chao=[(46, 36, 32), (70, 56, 46), (96, 78, 62), (124, 104, 84)], veios=["branca", "verde"]),
        2: dict(rocha=[(20, 22, 40), (36, 40, 70), (56, 62, 100), (84, 92, 140), (120, 130, 180)],
                chao=[(26, 28, 46), (40, 44, 70), (58, 64, 96), (86, 96, 136)], veios=["azul", "verde", "vermelha"]),
        3: dict(rocha=[(10, 8, 14), (24, 18, 30), (40, 30, 50), (62, 48, 78), (90, 70, 110)],
                chao=[(14, 10, 18), (28, 20, 34), (42, 32, 50), (64, 50, 78)], veios=["amarela", "vermelha", "azul"]),
    }[n]
    im = novo(W, H, (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    chao(im, 0, 3 * T, W, H, tema["chao"], r)
    textura_rocha(im, 0, 0, W, 3 * T, tema["rocha"], r)  # parede do fundo
    d.line([(0, 3 * T), (W, 3 * T)], fill=tema["rocha"][0], width=2)
    parede_irregular(im, 3 * T, tema["rocha"], r, W)
    for _ in range(14):  # pedregulhos encostados nas paredes
        lado = r.choice(["esq", "dir", "fundo"])
        if lado == "fundo":
            x, y = r.randint(2, 37) * T, 3 * T + r.randint(4, 14)
        else:
            x, y = (T + r.randint(0, 8)) if lado == "esq" else (W - 2 * T - r.randint(0, 8)), r.randint(4, 19) * T
        pedregulho(d, x, y, r.randint(10, 18), r.randint(7, 11), tema["rocha"])
    textura_rocha(im, 0, 3 * T, T - 1, H, tema["rocha"], r, False)  # laterais
    textura_rocha(im, W - T, 3 * T, W, H, tema["rocha"], r, False)
    # saída centrada embaixo
    d.rectangle((W // 2 - 2 * T, H - T, W // 2 + 2 * T, H), fill=tema["chao"][1])
    textura_rocha(im, 0, H - T, W // 2 - 2 * T - 1, H, tema["rocha"], r, False)
    textura_rocha(im, W // 2 + 2 * T + 1, H - T, W, H, tema["rocha"], r, False)
    # veios na parede do fundo (decorativos)
    for i in range(10):
        nome = r.choice(tema["veios"])
        x = r.randint(1, 38) * T
        cristal(d, x, 3 * T - r.randint(2, 10), r.randint(4, 7), r.randint(7, 14), MINERIOS[nome], r.choice([-1, 0, 1]))
    if n == 1:
        for x in range(2 * T, W - 2 * T, 6 * T):  # vigas e lanternas
            colar(im, arco_viga(), x, 0)
            d.rectangle((x + 20, 14, x + 27, 22), fill=(236, 188, 44))
            d.point((x + 23, 17), fill=(255, 250, 210))
        y = 12 * T
        trilho_h(d, y, T, W - 6 * T)
        for k in range(24):  # curva descendo para a saída
            a = k / 23 * (math.pi / 2)
            cx, cy = W - 6 * T + math.sin(a) * 4 * T, y + (1 - math.cos(a)) * 6 * T
            d.rectangle((cx - 1, cy - 1, cx + 6, cy + 1), fill=MADEIRA[1])
        d.arc((W - 10 * T, y - 6 * T, W - 2 * T, y + 6 * T), 270, 360, fill=FERRO[3])
        d.rectangle((2 * T, 16 * T, 4 * T, 18 * T), fill=(10, 8, 10))  # buraco da escada
        for yy in range(16 * T, 18 * T, 4):
            d.line([(2 * T + 4, yy), (4 * T - 4, yy)], fill=MADEIRA[2])
        d.line([(2 * T + 4, 16 * T), (2 * T + 4, 18 * T)], fill=MADEIRA[1])
        d.line([(4 * T - 4, 16 * T), (4 * T - 4, 18 * T)], fill=MADEIRA[1])
    elif n == 2:
        for _ in range(7):  # poças de cristal no chão
            x, y = r.randint(3, 35) * T, r.randint(6, 18) * T
            elipse(d, x, y, x + 2 * T, y + T, (30, 60, 110))
            elipse(d, x + 4, y + 3, x + 2 * T - 6, y + T - 4, (70, 140, 220))
            d.point((x + 10, y + 5), fill=(220, 242, 255))
        for _ in range(14):
            nome = r.choice(["azul", "verde", "vermelha"])
            cristal(d, r.randint(2, 37) * T, r.randint(5, 20) * T, r.randint(5, 8), r.randint(8, 16), MINERIOS[nome], r.choice([-1, 1]))
    else:
        for _ in range(9):  # rachaduras de lava
            x, y = r.randint(2, 36) * T, r.randint(5, 19) * T
            pts = [(x, y)]
            for _ in range(6):
                x += r.randint(6, 14)
                y += r.randint(-5, 5)
                pts.append((x, y))
            d.line(pts, fill=(200, 70, 30), width=2)
            d.line(pts, fill=(255, 190, 80), width=1)
        for _ in range(10):
            cristal(d, r.randint(2, 37) * T, r.randint(5, 20) * T, r.randint(6, 9), r.randint(10, 18), MINERIOS[r.choice(["amarela", "vermelha"])], r.choice([-1, 1]))
        d.rectangle((W // 2 - 3 * T, 4 * T, W // 2 + 3 * T, 6 * T), fill=(6, 4, 8))  # fenda do abismo
        d.line([(W // 2 - 3 * T, 4 * T), (W // 2 + 3 * T, 4 * T)], fill=(140, 96, 210))
    for _ in range(6):
        colar(im, estalagmite(r.randint(0, 99)), r.choice([T + 2, W - 2 * T - 2]), r.randint(4, 18) * T)
    cor_luz = {1: (255, 190, 90), 2: (110, 170, 255), 3: (190, 110, 255)}[n]
    for x in range(2 * T + 23, W - 2 * T, 6 * T):  # luz das lanternas / cristais
        luz(im, x, 4 * T + 10, 46, cor_luz, 0.35)
    vinheta(im, 0.8 if n > 1 else 0.7)
    return im


# ------------------------------------------------------------------ entrada e ícones

def entrada():
    W, H = 8 * T, 6 * T
    r = random.Random(42)
    im = novo(W, H)
    d = ImageDraw.Draw(im)
    d.polygon([(0, H), (6, 30), (24, 12), (44, 4), (70, 2), (96, 8), (116, 22), (W - 1, 40), (W - 1, H)], fill=ROCHA[2])
    for _ in range(140):
        x, y = r.randint(4, W - 5), r.randint(12, H - 4)
        if im.getpixel((x, y))[3]:
            d.point((x, y), fill=ROCHA[r.choice([1, 3, 4])])
    d.polygon([(10, 40), (30, 18), (50, 30)], fill=ROCHA[3])
    d.polygon([(80, 20), (104, 14), (118, 40)], fill=ROCHA[1])
    # túnel com moldura de madeira
    d.rectangle((40, 44, 88, H - 1), fill=(10, 8, 12))
    for x0 in (36, 86):
        d.rectangle((x0, 40, x0 + 6, H - 1), fill=MADEIRA[1])
        d.rectangle((x0 + 1, 40, x0 + 2, H - 1), fill=MADEIRA[3])
    d.rectangle((32, 36, 96, 43), fill=MADEIRA[2])
    d.rectangle((32, 36, 96, 37), fill=MADEIRA[3])
    trilho_v_x = 58
    for y in range(52, H, 5):
        d.rectangle((trilho_v_x - 2, y, trilho_v_x + 14, y + 2), fill=MADEIRA[1])
    d.line([(trilho_v_x, 50), (trilho_v_x - 2, H)], fill=FERRO[3])
    d.line([(trilho_v_x + 12, 50), (trilho_v_x + 14, H)], fill=FERRO[3])
    for x in (30, 92):  # lanternas
        d.rectangle((x, 30, x + 5, 36), fill=(236, 188, 44))
        d.point((x + 2, 32), fill=(255, 250, 210))
    d.rectangle((50, 24, 78, 33), fill=MADEIRA[2])  # placa sem texto, com picareta
    d.line([(56, 31), (72, 26)], fill=FERRO[3], width=2)
    d.arc((52, 22, 62, 32), 200, 320, fill=FERRO[2])
    for k, nome in enumerate(["azul", "verde", "vermelha", "amarela"]):
        cristal(d, 8 + k * 6, 72 + (k % 2) * 4, 5, 9, MINERIOS[nome], 0)
        cristal(d, 104 + k * 5, 70 + (k % 2) * 5, 4, 8, MINERIOS[nome], 0)
    colar(im, caixote(), 98, H - 18)
    colar(im, vagonete(True).resize((24, 18), Image.NEAREST), 6, H - 20)
    return contornar(im)


def icone(func):
    im = novo(32, 32)
    func(ImageDraw.Draw(im), im)
    contornar(im)
    return im.resize((128, 128), Image.NEAREST)


def _bencao(d, im):
    for i, y in enumerate((8, 13, 18, 23)):  # linhas de velocidade
        d.line([(2 + i, y), (10 + i * 2, y)], fill=(255, 230, 110))
    d.line([(12, 27), (24, 9)], fill=MADEIRA[2], width=3)
    d.line([(12, 27), (24, 9)], fill=MADEIRA[3], width=1)
    d.polygon([(14, 6), (22, 3), (30, 8), (26, 9), (22, 7), (17, 9)], fill=(236, 188, 44))
    d.polygon([(22, 3), (30, 8), (27, 8)], fill=(255, 248, 200))
    d.point((24, 5), fill=(255, 255, 255))
    for x, y in ((27, 15), (29, 13), (8, 4)):
        d.point((x, y), fill=(255, 252, 214))
        d.point((x + 1, y), fill=(255, 230, 110))


def _picareta(d, im):
    d.line([(8, 28), (21, 10)], fill=MADEIRA[2], width=3)
    d.line([(8, 28), (21, 10)], fill=MADEIRA[3], width=1)
    d.polygon([(10, 7), (19, 4), (29, 10), (25, 11), (19, 8), (13, 10)], fill=FERRO[2])
    d.polygon([(19, 4), (29, 10), (26, 10)], fill=FERRO[3])


# ------------------------------------------------------------------ main

def salvar(im, *partes):
    caminho = os.path.join(ARTE, *partes)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho)
    return caminho


def main():
    feitos = []
    for n in (1, 2, 3):
        feitos.append(salvar(andar(n), "interiores", f"int_mina_{n}.png"))
    veios = {}
    for i, nome in enumerate(MINERIOS):
        for j, est in enumerate(("cheio", "meio", "vazio")):
            v = veio(nome, est, i * 10 + j)
            veios[(nome, est)] = v
            feitos.append(salvar(v, "mapa", f"obj_int_mina_pedra_{nome}_{est}.png"))
    objetos = {"vagonete_cheio": vagonete(True), "vagonete_vazio": vagonete(False), "arco_viga": arco_viga(),
               "lanterna_cristal": lanterna_cristal(), "mesa_capataz": mesa_capataz(), "caixote_ferramentas": caixote(),
               "pilha_minerio": pilha_minerio(), "fogueira": fogueira(), "barreira": barreira(),
               "estalagmite": estalagmite(1)}
    for k, v in objetos.items():
        feitos.append(salvar(v, "mapa", f"obj_int_mina_{k}.png"))
    ent = entrada()
    feitos.append(salvar(ent, "mapa", "mina_entrada_nova.png"))
    icones = {"bencao_forja": icone(_bencao), "picareta_hud": icone(_picareta)}  # aco_negro: mantém o ícone do dono
    for k, v in icones.items():
        feitos.append(salvar(v, "itens", f"{k}.png"))

    # prévia (só para conferir; não vai para o jogo)
    E = 2
    prev = novo(640 * E, 352 * E + 360, (20, 16, 24, 255))
    prev.alpha_composite(andar(2).resize((640 * E, 352 * E), Image.NEAREST), (0, 0))
    x = 8
    for (nome, est), v in veios.items():
        big = v.resize((48, 48), Image.NEAREST)
        prev.alpha_composite(big, (x, 352 * E + 8 + (0 if x < 1240 else 0)))
        x += 52
        if x > 640 * E - 52:
            break
    x = 8
    for v in list(objetos.values()) + [ent]:
        big = v.resize((v.width * 2, v.height * 2), Image.NEAREST)
        prev.alpha_composite(big, (x, 352 * E + 70))
        x += big.width + 8
    x2 = 8
    for v in icones.values():
        prev.alpha_composite(v.resize((96, 96), Image.NEAREST), (x2 + 900, 352 * E + 250))
        x2 += 104
    os.makedirs(os.path.join(RAIZ, "docs", "arte", "previas"), exist_ok=True)
    prev.save(os.path.join(RAIZ, "docs", "arte", "previas", "mina_previa.png"))
    print("ok", len(feitos), "arquivos")


if __name__ == "__main__":
    main()
