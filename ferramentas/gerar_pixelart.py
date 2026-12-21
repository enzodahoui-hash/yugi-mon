#!/usr/bin/env python3
"""Gera a pixel art ORIGINAL do mapa (tiles 16x16 e sprites) em jogo/arte/mapa/.

Tudo é desenhado por código, com uma paleta própria. Rode de novo depois de
mudar cores ou formas:  python3 ferramentas/gerar_pixelart.py

Saídas:
  chao.png + chao.json   atlas de tiles de chão (com variações de borda e 2 quadros de água)
  <objeto>.png           sprites (árvores, casas, torre, pedras, personagens...)
"""
import json
import os
import random
from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(__file__), "..", "jogo", "arte", "mapa")
os.makedirs(RAIZ, exist_ok=True)
T = 16

# ------------------------------------------------------------------ paleta
CONT = (38, 30, 52, 255)
GRAMA = [(70, 140, 70), (92, 166, 82), (114, 190, 96), (150, 214, 118)]
ALTA = [(30, 92, 56), (46, 122, 66), (70, 156, 80), (120, 200, 104)]
AREIA = [(176, 140, 92), (204, 172, 118), (226, 200, 146), (240, 222, 176)]
AGUA = [(44, 92, 176), (60, 120, 210), (88, 152, 232), (150, 202, 250), (226, 242, 255)]
PEDRA = [(98, 96, 116), (132, 130, 148), (166, 164, 180), (204, 202, 214)]
ROCHA = [(92, 64, 52), (128, 90, 66), (164, 120, 84), (196, 156, 110)]
MADEIRA = [(78, 50, 36), (112, 74, 48), (148, 104, 64), (186, 140, 88)]
COPA = [(28, 84, 52), (44, 118, 64), (72, 156, 76), (124, 198, 100), (176, 228, 132)]
PINHO = [(20, 66, 58), (32, 98, 74), (52, 132, 90), (96, 174, 110)]
PAREDE = [(196, 172, 136), (226, 208, 172), (244, 234, 206)]
FLORES = [(236, 84, 92), (250, 210, 80), (246, 246, 255), (176, 120, 236), (255, 150, 190)]


def novo(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), tuple(c) + ((255,) if len(c) == 3 else ()))


def ret(im, x0, y0, x1, y1, c):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=tuple(c))


def elipse(im, x0, y0, x1, y1, c):
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=tuple(c))


def contornar(im, cor=CONT):
    """Contorno de 1px em volta dos pixels opacos (estilo 16-bit)."""
    src = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 0:
                        im.putpixel((x, y), cor)
                        break
    return im


def salvar(im, nome, escala=1):
    if escala != 1:
        im = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
    im.save(os.path.join(RAIZ, nome + ".png"))


# ------------------------------------------------------------------ chão
def t_grama(seed, flores=False):
    r = random.Random(seed)
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, GRAMA[2])
    for _ in range(10):
        x, y = r.randrange(16), r.randrange(16)
        px(im, x, y, GRAMA[1])
    for _ in range(3):  # tufos em "v"
        x, y = r.randrange(1, 14), r.randrange(2, 15)
        px(im, x, y, GRAMA[1]); px(im, x + 2, y, GRAMA[1]); px(im, x + 1, y + 1, GRAMA[1])
        px(im, x, y - 1, GRAMA[3]); px(im, x + 2, y - 1, GRAMA[3])
    for _ in range(4):
        px(im, r.randrange(16), r.randrange(16), GRAMA[3])
    if flores:
        for _ in range(r.randint(3, 5)):
            x, y = r.randrange(1, 14), r.randrange(1, 14)
            c = r.choice(FLORES)
            px(im, x + 1, y, c); px(im, x, y + 1, c); px(im, x + 2, y + 1, c); px(im, x + 1, y + 2, c)
            px(im, x + 1, y + 1, (250, 230, 120))
            px(im, x + 1, y + 3, GRAMA[0])
    return im


def t_grama_alta(seed, so_frente=False):
    """Moitas de capim em tufos soltos: cada semente muda a posição, a altura e a
    inclinação das folhas, para o campo não virar um xadrez repetido."""
    r = random.Random(seed)
    im = novo(T, T)
    if not so_frente:
        ret(im, 0, 0, 15, 15, ALTA[1])
        for _ in range(6):  # sombra e terra entre os tufos
            px(im, r.randrange(16), r.randrange(16), ALTA[0])
    # linhas de base com deslocamento aleatório (sempre cobrindo o tile inteiro)
    bases = [3 + k * 4 + r.choice((-1, 0, 0, 1)) for k in range(4)]
    for y0 in bases:
        if so_frente and y0 < 9:
            continue
        x = r.randrange(-3, 1)
        while x < 16:
            alto = r.choice((5, 6, 6, 7))
            incl = r.choice((-1, 0, 0, 1))
            larg = r.choice((5, 5, 6))
            for i in range(larg):
                meio = (larg - 1) / 2.0
                h = max(1, round(alto - abs(i - meio) * 1.9))
                for k in range(h):
                    dx = round(incl * k / 3.0)
                    if k >= h - 1:
                        c = ALTA[3] if i <= meio else ALTA[2]
                    elif i < meio:
                        c = ALTA[2]
                    elif i > meio:
                        c = ALTA[0]
                    else:
                        c = ALTA[2] if k > 1 else ALTA[1]
                    px(im, x + i + dx, y0 - k + 2, c)
            px(im, x + 1, y0 + 3, ALTA[0])
            if r.random() < 0.15 and not so_frente:  # florzinha ou semente clara
                px(im, x + larg // 2, y0 - alto + 2, ALTA[3])
            x += larg - 1 + r.choice((0, 1, 1, 2))
    return im


def t_areia_mask(seed, mask, base=AREIA, borda_cor=GRAMA):
    """mask: bits N=1 L=2 S=4 O=8 indicam vizinho do MESMO tipo."""
    r = random.Random(seed)
    im = t_grama(seed + 99)
    d = novo(T, T)
    ret(d, 0, 0, 15, 15, base[2])
    for _ in range(9):
        px(d, r.randrange(16), r.randrange(16), base[1])
    for _ in range(5):
        px(d, r.randrange(16), r.randrange(16), base[3])
    # recorta as bordas onde o vizinho não é caminho, com contorno irregular
    for y in range(16):
        for x in range(16):
            onda = (hash((seed, x, y)) % 2)
            dentro = True
            if not mask & 1 and y < 2 + onda:
                dentro = False
            if not mask & 4 and y > 13 - onda:
                dentro = False
            if not mask & 8 and x < 2 + onda:
                dentro = False
            if not mask & 2 and x > 13 - onda:
                dentro = False
            if not dentro:
                d.putpixel((x, y), (0, 0, 0, 0))
    # sombra interna na borda
    src = d.copy()
    for y in range(16):
        for x in range(16):
            if src.getpixel((x, y))[3]:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 16 and 0 <= ny < 16 and src.getpixel((nx, ny))[3] == 0:
                        d.putpixel((x, y), tuple(base[0]) + (255,))
                        break
    im.alpha_composite(d)
    return im


def t_pedra_piso(seed):
    r = random.Random(seed)
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, PEDRA[0])
    for (x0, y0, x1, y1) in ((0, 0, 7, 6), (8, 0, 15, 6), (0, 8, 3, 15), (4, 8, 11, 15), (12, 8, 15, 15)):
        ret(im, x0, y0, x1 - 1, y1 - 1, PEDRA[2])
        ret(im, x0, y0, x1 - 1, y0, PEDRA[3])
        px(im, x0 + r.randrange(1, 4), y0 + r.randrange(2, 5), PEDRA[1])
    return im


def t_piso_var(seed, tipo):
    """Variações do piso da praça, para quebrar a repetição: laje grande, rachada e com musgo."""
    r = random.Random(seed)
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, PEDRA[0])
    if tipo == "grande":
        blocos = ((0, 0, 15, 8), (0, 9, 6, 15), (7, 9, 15, 15))
    else:
        blocos = ((0, 0, 4, 6), (5, 0, 15, 6), (0, 8, 9, 15), (10, 8, 15, 15))
    for (x0, y0, x1, y1) in blocos:
        ret(im, x0, y0, x1 - 1, y1 - 1, PEDRA[2])
        ret(im, x0, y0, x1 - 1, y0, PEDRA[3])
        px(im, x0 + r.randrange(1, 3), y0 + r.randrange(2, 4), PEDRA[1])
    if tipo == "rachada":
        x, y = r.randrange(6, 10), 1
        while y < 14:
            px(im, x, y, PEDRA[0])
            y += 1
            x += r.choice((-1, 0, 1))
            x = max(1, min(14, x))
    if tipo == "musgo":
        for (x, y) in ((4, 7), (5, 7), (10, 7), (11, 6), (9, 15), (0, 12), (15, 3), (6, 14)):
            px(im, x, y, GRAMA[1])
        px(im, 5, 6, GRAMA[2]); px(im, 10, 8, GRAMA[2])
    return im


def t_piso_borda():
    """Meio-fio da praça: pedras escuras e largas em volta do piso."""
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, PEDRA[0])
    for (x0, y0, x1, y1) in ((0, 0, 7, 7), (8, 0, 15, 7), (0, 8, 7, 15), (8, 8, 15, 15)):
        ret(im, x0, y0, x1 - 1, y1 - 1, PEDRA[1])
        ret(im, x0, y0, x1 - 1, y0, PEDRA[2])
    return im


def t_lajota(k):
    """Lajotas decoradas do caminho central (eixo da escola): losango, roseta e faixa."""
    im = novo(T, T)
    clara = PEDRA[3]
    ret(im, 0, 0, 15, 15, PEDRA[1])
    ret(im, 1, 1, 14, 14, clara)
    acento = ROCHA[2]
    if k == 0:  # losango
        for i in range(6):
            px(im, 7 - i, 2 + i, acento); px(im, 8 + i, 2 + i, acento)
            px(im, 7 - i, 13 - i, acento); px(im, 8 + i, 13 - i, acento)
        ret(im, 7, 7, 8, 8, FLORES[1])
    elif k == 1:  # roseta
        for (x, y) in ((7, 3), (8, 3), (7, 12), (8, 12), (3, 7), (3, 8), (12, 7), (12, 8)):
            px(im, x, y, acento)
        ret(im, 6, 6, 9, 9, acento)
        ret(im, 7, 7, 8, 8, FLORES[1])
    else:  # faixa
        ret(im, 1, 6, 14, 9, PEDRA[2])
        ret(im, 1, 6, 14, 6, acento)
        ret(im, 1, 9, 14, 9, acento)
    return im


def t_agua(mask, quadro, var=0):
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, AGUA[1])
    r = random.Random(1000 + mask * 7 + var * 131)
    # manchas mais fundas, em lugares diferentes em cada variação
    for _ in range(r.randint(1, 3)):
        cx, cy = r.randrange(16), r.randrange(16)
        for _ in range(r.randint(4, 9)):
            px(im, (cx + r.randint(-2, 2)) % 16, (cy + r.randint(-1, 1)) % 16, AGUA[0])
    # ondinhas: posição e tamanho variam; no outro quadro elas andam para o lado
    for _ in range(r.randint(2, 4)):
        x, y = r.randrange(0, 13), r.randrange(2, 15)
        x = (x + quadro * 2) % 13
        larg = r.choice((2, 3, 3, 4))
        for i in range(larg):
            px(im, x + i, y - (1 if 0 < i < larg - 1 else 0), AGUA[3])
    if r.random() < 0.5:  # brilho solto
        px(im, r.randrange(16), r.randrange(16), AGUA[4] if len(AGUA) > 4 else AGUA[3])
    # margens
    def borda(xs, ys):
        for x in xs:
            for y in ys:
                px(im, x, y, AREIA[2])
    if not mask & 1:
        ret(im, 0, 0, 15, 2, AREIA[2]); ret(im, 0, 3, 15, 3, ROCHA[1]); ret(im, 0, 4, 15, 4, AGUA[4] if quadro else AGUA[3])
    if not mask & 4:
        ret(im, 0, 15, 15, 15, AREIA[2]); ret(im, 0, 14, 15, 14, ROCHA[1]); ret(im, 0, 13, 15, 13, AGUA[3] if quadro else AGUA[4])
    if not mask & 8:
        ret(im, 0, 0, 1, 15, AREIA[2]); ret(im, 2, 0, 2, 15, ROCHA[1]); ret(im, 3, 0, 3, 15, AGUA[3])
    if not mask & 2:
        ret(im, 14, 0, 15, 15, AREIA[2]); ret(im, 13, 0, 13, 15, ROCHA[1]); ret(im, 12, 0, 12, 15, AGUA[3])
    # cantos limpos
    if not mask & 1 and not mask & 8:
        ret(im, 0, 0, 3, 3, AREIA[2]); px(im, 3, 3, ROCHA[1])
    if not mask & 1 and not mask & 2:
        ret(im, 12, 0, 15, 3, AREIA[2]); px(im, 12, 3, ROCHA[1])
    if not mask & 4 and not mask & 8:
        ret(im, 0, 12, 3, 15, AREIA[2]); px(im, 3, 12, ROCHA[1])
    if not mask & 4 and not mask & 2:
        ret(im, 12, 12, 15, 15, AREIA[2]); px(im, 12, 12, ROCHA[1])
    # margem viva: beira irregular, pedrinhas e juncos (mesma semente nos 2 quadros: não piscam)
    rm = random.Random(5000 + mask * 17 + var * 3)
    lados = []
    if not mask & 1:
        lados.append(lambda t: (t, 3))       # cima: linha da pedra em y=3
    if not mask & 4:
        lados.append(lambda t: (t, 14))
    if not mask & 8:
        lados.append(lambda t: (2, t))
    if not mask & 2:
        lados.append(lambda t: (13, t))
    for lado in lados:
        for t in range(1, 15):
            if rm.random() < 0.28:  # beira entra 1 px na água ou na areia
                x, y = lado(t)
                px(im, x, y, AREIA[2] if rm.random() < 0.5 else ROCHA[0])
        for _ in range(rm.randint(1, 2)):  # pedrinha arredondada
            x, y = lado(rm.randrange(2, 13))
            px(im, x, y, ROCHA[1]); px(im, min(15, x + 1), y, ROCHA[0])
            px(im, x, max(0, y - 1), ROCHA[2] if len(ROCHA) > 2 else ROCHA[1])
        if rm.random() < 0.6:  # tufo de juncos saindo da beira
            x, y = lado(rm.randrange(2, 13))
            for k, alt in enumerate((3, 5, 4)):
                for j in range(alt):
                    px(im, min(15, x + k - 1), max(0, y - j), GRAMA[1] if j < alt - 1 else GRAMA[3])
    return im


def t_penhasco(topo, base, seed):
    r = random.Random(seed)
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, ROCHA[2])
    for y in range(0, 16, 4):  # estratos
        ret(im, 0, y + 3, 15, y + 3, ROCHA[1])
        for _ in range(2):
            x = r.randrange(16)
            px(im, x, y + 1, ROCHA[3])
    for _ in range(3):
        x, y = r.randrange(16), r.randrange(16)
        px(im, x, y, ROCHA[0])
    if topo:
        ret(im, 0, 0, 15, 3, GRAMA[2])
        for x in range(16):
            if (x + seed) % 3 == 0:
                px(im, x, 4, GRAMA[1])
        ret(im, 0, 4 + 1, 15, 5, ROCHA[3])
    if base:
        ret(im, 0, 14, 15, 15, ROCHA[0])
    return im


def t_ponte(seed):
    im = t_agua(5, 0)  # água por baixo
    ret(im, 0, 1, 15, 14, MADEIRA[2])
    for x in range(0, 16, 4):
        ret(im, x, 1, x, 14, MADEIRA[1])
    ret(im, 0, 1, 15, 1, MADEIRA[0]); ret(im, 0, 14, 15, 14, MADEIRA[0])
    ret(im, 0, 2, 15, 2, MADEIRA[3])
    return im


def t_madeira_piso(seed):
    r = random.Random(seed)
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, (150, 104, 70))
    for y in range(0, 16, 4):
        ret(im, 0, y, 15, y, (112, 76, 52))
        corte = (y * 5 + seed) % 16
        px(im, corte, y + 1, (112, 76, 52)); px(im, corte, y + 2, (112, 76, 52))
        ret(im, 0, y + 1, 15, y + 1, (170, 122, 82))
    for _ in range(4):
        px(im, r.randrange(16), r.randrange(16), (132, 92, 62))
    return im


def t_parede_face(seed, janela=False):
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, (74, 52, 84))
    for x in range(0, 16, 4):
        ret(im, x, 2, x, 13, (56, 38, 66))
    ret(im, 0, 0, 15, 1, (120, 92, 70)); ret(im, 0, 14, 15, 15, (100, 72, 54))
    ret(im, 0, 12, 15, 12, (92, 70, 102))
    if janela:
        ret(im, 3, 2, 12, 11, (52, 40, 60))
        ret(im, 4, 3, 11, 10, (90, 150, 220))
        ret(im, 4, 3, 7, 6, (140, 190, 240))
        ret(im, 7, 3, 8, 10, (52, 40, 60)); ret(im, 4, 6, 11, 7, (52, 40, 60))
    return im


def t_borda_interior():
    im = novo(T, T)
    ret(im, 0, 0, 15, 15, (30, 24, 40))
    return im


def gerar_chao():
    tiles = {}
    tiles["grama"] = [t_grama(100 + i) for i in range(4)]
    tiles["flores"] = [t_grama(200 + i, flores=True) for i in range(3)]
    tiles["grama_alta"] = [t_grama_alta(300 + i) for i in range(4)]
    tiles["caminho"] = [t_areia_mask(400 + m, m) for m in range(16)]
    tiles["piso_pedra"] = [t_pedra_piso(500 + i) for i in range(2)]
    tiles["agua0"] = [t_agua(m, 0) for m in range(16)]
    tiles["agua1"] = [t_agua(m, 1) for m in range(16)]
    # água aberta com 3 variações a mais, para o lago não repetir o mesmo desenho
    tiles["agua0_v"] = [t_agua(15, 0, v) for v in range(1, 4)]
    tiles["agua1_v"] = [t_agua(15, 1, v) for v in range(1, 4)]
    tiles["penhasco"] = [t_penhasco(bool(m & 1), bool(m & 2), 600 + m) for m in range(4)]
    tiles["ponte"] = [t_ponte(700)]
    tiles["madeira"] = [t_madeira_piso(800 + i) for i in range(3)]
    tiles["parede"] = [t_parede_face(900), t_parede_face(901, janela=True)]
    tiles["borda"] = [t_borda_interior()]
    tiles["cascalho"] = [t_areia_mask(1000 + i, 15, base=[(120, 108, 100), (150, 138, 124), (176, 164, 148), (200, 190, 176)]) for i in range(3)]
    tiles["piso_var"] = [t_piso_var(1100, "grande"), t_piso_var(1101, "rachada"), t_piso_var(1102, "musgo")]
    tiles["piso_borda"] = [t_piso_borda()]
    tiles["lajota"] = [t_lajota(k) for k in range(3)]
    total = sum(len(v) for v in tiles.values())
    cols = 16
    linhas = (total + cols - 1) // cols
    atlas = novo(cols * T, linhas * T)
    indice = {}
    i = 0
    for nome, lista in tiles.items():
        indice[nome] = []
        for im in lista:
            x, y = (i % cols) * T, (i // cols) * T
            atlas.paste(im, (x, y))
            indice[nome].append([i % cols, i // cols])
            i += 1
    atlas.save(os.path.join(RAIZ, "chao.png"))
    json.dump({"tile": T, "tiles": indice}, open(os.path.join(RAIZ, "chao.json"), "w"), indent=1)
    # frente da grama alta (desenhada por cima dos pés do jogador)
    salvar(t_grama_alta(300, so_frente=True), "grama_alta_frente")


# ------------------------------------------------------------------ objetos
def arvore_redonda(seed, outono=False):
    r = random.Random(seed)
    im = novo(16, 32)
    pal = COPA if not outono else [(110, 52, 40), (168, 84, 48), (214, 132, 60), (240, 182, 90), (250, 222, 140)]
    ret(im, 6, 22, 9, 30, MADEIRA[1]); ret(im, 6, 22, 6, 30, MADEIRA[0]); ret(im, 9, 24, 9, 30, MADEIRA[2])
    ret(im, 5, 30, 10, 31, MADEIRA[0])
    elipse(im, 0, 3, 15, 24, pal[1])
    elipse(im, 1, 2, 13, 18, pal[2])
    elipse(im, 3, 3, 11, 12, pal[3])
    for _ in range(14):
        x, y = r.randrange(2, 14), r.randrange(4, 22)
        if im.getpixel((x, y))[3]:
            px(im, x, y, pal[r.choice([0, 1, 3])])
    elipse(im, 4, 4, 7, 7, pal[4])
    contornar(im)
    return im


def pinheiro(seed):
    r = random.Random(seed)
    im = novo(16, 32)
    ret(im, 7, 25, 8, 31, MADEIRA[1])
    for i, (y0, larg) in enumerate(((1, 3), (6, 5), (11, 7), (16, 8))):
        pts = [(8, y0), (8 - larg, y0 + 9), (8 + larg - 1, y0 + 9)]
        ImageDraw.Draw(im).polygon(pts, fill=PINHO[1])
        ImageDraw.Draw(im).polygon([(8, y0 + 1), (8 - larg + 2, y0 + 8), (8, y0 + 8)], fill=PINHO[2])
        ret(im, 8 - larg + 1, y0 + 9, 8 + larg - 2, y0 + 9, PINHO[0])
        px(im, 6, y0 + 4, PINHO[3])
    for _ in range(6):
        x, y = r.randrange(3, 13), r.randrange(6, 25)
        if im.getpixel((x, y))[3]:
            px(im, x, y, PINHO[3] if r.random() < 0.5 else PINHO[0])
    contornar(im)
    return im


def rocha(seed):
    im = novo(16, 16)
    elipse(im, 1, 4, 14, 15, PEDRA[1])
    elipse(im, 2, 4, 11, 11, PEDRA[2])
    elipse(im, 3, 5, 7, 8, PEDRA[3])
    ret(im, 2, 13, 13, 14, PEDRA[0])
    contornar(im)
    return im


def pedra_mineracao(tipo):
    cores = {
        "branca": [(150, 150, 166), (196, 196, 210), (232, 232, 242), (255, 255, 255)],
        "verde": [(36, 110, 70), (60, 160, 96), (110, 210, 130), (196, 250, 200)],
        "azul": [(36, 70, 150), (60, 110, 210), (110, 170, 250), (200, 230, 255)],
        "vermelha": [(130, 30, 40), (190, 50, 60), (240, 100, 100), (255, 200, 200)],
        "amarela": [(150, 110, 20), (210, 170, 40), (250, 220, 90), (255, 248, 200)],
    }[tipo]
    alto = {"branca": 0, "verde": 2, "azul": 4, "vermelha": 3, "amarela": 10}[tipo]
    h = 16 + alto
    im = novo(16, h)
    # base de rocha
    elipse(im, 0, h - 9, 15, h - 1, ROCHA[1])
    elipse(im, 2, h - 9, 12, h - 4, ROCHA[2])
    # cristais
    ImageDraw.Draw(im).polygon([(4, h - 6), (6, 2), (9, h - 6)], fill=cores[1])
    ImageDraw.Draw(im).polygon([(6, 2), (7, h - 6), (5, h - 6)], fill=cores[2])
    ImageDraw.Draw(im).polygon([(8, h - 5), (11, 6 + alto // 3), (13, h - 5)], fill=cores[0])
    ImageDraw.Draw(im).polygon([(1, h - 5), (2, 8 + alto // 2), (5, h - 5)], fill=cores[0])
    px(im, 6, 4, cores[3]); px(im, 6, 5, cores[3]); px(im, 11, 8 + alto // 3, cores[3])
    contornar(im)
    return im


def arbusto(seed, frutas=True):
    r = random.Random(seed)
    im = novo(16, 16)
    elipse(im, 0, 3, 15, 15, COPA[1])
    elipse(im, 2, 3, 12, 11, COPA[2])
    elipse(im, 4, 4, 8, 7, COPA[3])
    if frutas:
        for (x, y) in ((4, 9), (10, 7), (7, 12), (12, 11)):
            px(im, x, y, (220, 60, 90)); px(im, x + 1, y, (220, 60, 90)); px(im, x, y - 1, (255, 150, 170))
    contornar(im)
    return im


def cerca():
    im = novo(16, 16)
    ret(im, 0, 6, 15, 7, MADEIRA[2]); ret(im, 0, 10, 15, 11, MADEIRA[2])
    ret(im, 0, 8, 15, 8, MADEIRA[1]); ret(im, 0, 12, 15, 12, MADEIRA[1])
    for x in (1, 9):
        ret(im, x, 3, x + 3, 14, MADEIRA[2]); ret(im, x, 3, x, 14, MADEIRA[3]); ret(im, x + 3, 4, x + 3, 14, MADEIRA[1])
    contornar(im)
    return im


def placa():
    im = novo(16, 16)
    ret(im, 7, 8, 8, 15, MADEIRA[1])
    ret(im, 1, 2, 14, 9, MADEIRA[2]); ret(im, 1, 2, 14, 2, MADEIRA[3]); ret(im, 1, 9, 14, 9, MADEIRA[0])
    for y in (4, 6):
        ret(im, 3, y, 12, y, MADEIRA[0])
    contornar(im)
    return im


def poste():
    im = novo(16, 32)
    ret(im, 7, 8, 8, 30, (60, 56, 72)); ret(im, 5, 29, 10, 31, (60, 56, 72))
    ret(im, 4, 2, 11, 9, (60, 56, 72)); ret(im, 5, 3, 10, 8, (255, 214, 120)); ret(im, 6, 4, 7, 6, (255, 250, 210))
    ret(im, 3, 1, 12, 1, (60, 56, 72))
    contornar(im)
    return im


def pilar(quebrado):
    im = novo(16, 32)
    topo = 12 if quebrado else 2
    ret(im, 3, topo, 12, 29, PEDRA[2]); ret(im, 3, topo, 4, 29, PEDRA[3]); ret(im, 11, topo, 12, 29, PEDRA[1])
    for x in (6, 9):
        ret(im, x, topo + 2, x, 27, PEDRA[1])
    ret(im, 1, 28, 14, 31, PEDRA[1]); ret(im, 1, 28, 14, 28, PEDRA[3])
    if quebrado:
        ImageDraw.Draw(im).polygon([(3, topo), (6, topo - 3), (8, topo), (10, topo - 2), (12, topo)], fill=PEDRA[2])
    else:
        ret(im, 1, 1, 14, 4, PEDRA[3]); ret(im, 1, 4, 14, 4, PEDRA[1])
    # musgo
    for (x, y) in ((4, 26), (5, 27), (11, 20), (10, 21)):
        px(im, x, y, GRAMA[1])
    contornar(im)
    return im


def fonte():
    im = novo(32, 32)
    elipse(im, 0, 8, 31, 31, PEDRA[1])
    elipse(im, 2, 10, 29, 27, PEDRA[3])
    elipse(im, 4, 12, 27, 26, AGUA[1])
    elipse(im, 6, 13, 20, 20, AGUA[2])
    ret(im, 13, 4, 18, 20, PEDRA[2]); ret(im, 13, 4, 13, 20, PEDRA[3])
    elipse(im, 10, 1, 21, 7, PEDRA[2])
    # jato d'água mágico
    for (x, y) in ((15, 0), (16, 0), (14, 1), (17, 1), (12, 3), (19, 3), (11, 6), (20, 6)):
        px(im, x, y, AGUA[4])
    contornar(im)
    return im


def janela(im, x, y, w=6, h=5):
    ret(im, x - 1, y - 1, x + w, y + h, (70, 52, 44))
    ret(im, x, y, x + w - 1, y + h - 1, (110, 176, 230))
    ret(im, x, y, x + 1, y + 1, (190, 226, 250))
    ret(im, x + w // 2, y, x + w // 2, y + h - 1, (70, 52, 44))


def casa(telhado, largura=64, altura=60, runa=False, chamine=True):
    """Casa vista de cima/frente: telhado grande, parede com porta na base central."""
    im = novo(largura, altura)
    escuro = tuple(max(0, c - 50) for c in telhado)
    claro = tuple(min(255, c + 45) for c in telhado)
    parede_y = altura - 24
    # parede
    ret(im, 3, parede_y, largura - 4, altura - 1, PAREDE[1])
    ret(im, 3, parede_y, largura - 4, parede_y + 1, PAREDE[0])
    ret(im, 3, altura - 2, largura - 4, altura - 1, PAREDE[0])
    for x in range(3, largura - 3, 8):
        ret(im, x, parede_y + 2, x, altura - 3, PAREDE[0])
    # telhado
    ImageDraw.Draw(im).polygon([(0, parede_y + 1), (8, 6), (largura - 9, 6), (largura - 1, parede_y + 1)], fill=telhado)
    for y in range(9, parede_y, 4):
        ret(im, 6, y, largura - 7, y, escuro)
    ret(im, 8, 6, largura - 9, 8, claro)
    ret(im, 0, parede_y, largura - 1, parede_y + 1, escuro)
    if chamine:
        ret(im, largura - 20, 0, largura - 14, 9, (150, 90, 70)); ret(im, largura - 21, 0, largura - 13, 1, (110, 64, 52))
    if runa:
        cx, cy = largura // 2, 16
        for (dx, dy) in ((0, -4), (0, -3), (0, -2), (0, -1), (0, 0), (0, 1), (0, 2), (-2, -2), (2, -2), (-1, -3), (1, -3), (-3, 1), (3, 1)):
            px(im, cx + dx, cy + dy, (250, 230, 140))
    # porta e janelas
    cx = largura // 2 + 8  # porta centrada no 3º tile
    ret(im, cx - 5, altura - 14, cx + 4, altura - 1, (92, 60, 44)); ret(im, cx - 4, altura - 13, cx + 3, altura - 1, MADEIRA[2])
    px(im, cx + 2, altura - 7, (250, 220, 120))
    ret(im, cx - 6, altura - 1, cx + 5, altura - 1, (70, 50, 40))
    janela(im, 9, parede_y + 6)
    janela(im, largura - 15, parede_y + 6)
    contornar(im)
    return im


def torre():
    im = novo(48, 96)
    # corpo de pedra
    ret(im, 8, 34, 39, 95, PEDRA[2])
    ret(im, 8, 34, 11, 95, PEDRA[3]); ret(im, 36, 34, 39, 95, PEDRA[1])
    for y in range(38, 94, 6):
        ret(im, 8, y, 39, y, PEDRA[1])
        for x in range(12 + (y // 6 % 2) * 4, 36, 8):
            ret(im, x, y + 1, x, y + 5, PEDRA[1])
    # telhado cônico violeta
    ImageDraw.Draw(im).polygon([(24, 0), (2, 38), (45, 38)], fill=(104, 64, 170))
    ImageDraw.Draw(im).polygon([(24, 0), (12, 38), (24, 38)], fill=(140, 100, 210))
    ret(im, 2, 36, 45, 39, (72, 44, 124))
    for (x, y) in ((24, 14), (18, 26), (30, 22)):
        px(im, x, y, (255, 236, 150))
    # janelas com luz mágica
    for y in (46, 62):
        ret(im, 20, y, 27, y + 9, (60, 40, 80)); ret(im, 21, y + 1, 26, y + 9, (150, 230, 255)); ret(im, 21, y + 1, 22, y + 3, (230, 250, 255))
    # porta em arco
    elipse(im, 17, 76, 30, 88, (70, 48, 60))
    ret(im, 17, 82, 30, 95, (70, 48, 60)); ret(im, 19, 82, 28, 95, (126, 82, 160))
    px(im, 26, 88, (255, 220, 120))
    contornar(im)
    return im


def portao():
    im = novo(32, 48)
    ret(im, 0, 6, 5, 47, PEDRA[1]); ret(im, 26, 6, 31, 47, PEDRA[1])
    ret(im, 0, 2, 31, 9, PEDRA[2]); ret(im, 0, 2, 31, 3, PEDRA[3])
    ret(im, 6, 10, 25, 47, (52, 40, 72))
    for x in range(8, 25, 4):
        ret(im, x, 10, x + 1, 47, (90, 80, 110))
    # runas pulsando
    for (x, y) in ((15, 20), (16, 20), (14, 22), (17, 22), (15, 24), (16, 24), (13, 30), (18, 30), (15, 34), (16, 34)):
        px(im, x, y, (180, 140, 255))
    contornar(im)
    return im


def ruina_arco():
    im = novo(48, 40)
    ret(im, 2, 8, 9, 39, PEDRA[2]); ret(im, 38, 14, 45, 39, PEDRA[2])
    ImageDraw.Draw(im).arc([2, 0, 45, 30], 180, 300, fill=PEDRA[2], width=6)
    for (x, y) in ((4, 30), (5, 31), (40, 33), (6, 14)):
        px(im, x, y, GRAMA[1])
    contornar(im)
    return im


# ------------------------------------------------------------------ interior
def estante():
    im = novo(16, 32)
    ret(im, 0, 0, 15, 31, MADEIRA[1]); ret(im, 1, 1, 14, 30, MADEIRA[0])
    cores = [(200, 60, 70), (70, 120, 200), (90, 170, 90), (230, 190, 70), (150, 90, 190), (230, 140, 60)]
    r = random.Random(5)
    for prat in range(4):
        y = 2 + prat * 7
        ret(im, 1, y + 6, 14, y + 6, MADEIRA[2])
        x = 2
        while x < 13:
            w = r.choice([1, 2])
            h = r.choice([4, 5])
            ret(im, x, y + 6 - h, x + w - 1, y + 5, r.choice(cores))
            x += w + (1 if r.random() < 0.3 else 0)
    contornar(im)
    return im


def cama():
    im = novo(16, 32)
    ret(im, 0, 0, 15, 31, MADEIRA[1])
    ret(im, 1, 3, 14, 29, (240, 240, 250))
    ret(im, 2, 4, 13, 9, (255, 255, 255)); ret(im, 2, 9, 13, 9, (210, 210, 225))
    ret(im, 1, 12, 14, 29, (92, 70, 170)); ret(im, 1, 12, 14, 13, (128, 104, 210))
    for (x, y) in ((4, 18), (10, 22), (6, 26)):
        px(im, x, y, (250, 220, 120))
    contornar(im)
    return im


def mesa():
    im = novo(32, 24)
    ret(im, 0, 4, 31, 15, MADEIRA[2]); ret(im, 0, 4, 31, 5, MADEIRA[3]); ret(im, 0, 15, 31, 16, MADEIRA[0])
    ret(im, 2, 16, 4, 23, MADEIRA[0]); ret(im, 27, 16, 29, 23, MADEIRA[0])
    ret(im, 5, 6, 14, 12, (244, 236, 210)); ret(im, 6, 8, 12, 8, (150, 140, 120)); ret(im, 6, 10, 11, 10, (150, 140, 120))
    ret(im, 22, 3, 24, 9, (240, 232, 200)); px(im, 23, 1, (255, 200, 80)); px(im, 23, 2, (255, 240, 160))
    ret(im, 17, 7, 19, 11, (80, 60, 120))
    contornar(im)
    return im


def cristais():
    im = novo(16, 20)
    ImageDraw.Draw(im).polygon([(3, 19), (5, 4), (8, 19)], fill=(150, 90, 230))
    ImageDraw.Draw(im).polygon([(7, 19), (10, 0), (13, 19)], fill=(120, 200, 250))
    ImageDraw.Draw(im).polygon([(10, 0), (11, 19), (9, 19)], fill=(200, 240, 255))
    ImageDraw.Draw(im).polygon([(0, 19), (2, 10), (4, 19)], fill=(230, 120, 220))
    ret(im, 0, 18, 15, 19, (80, 60, 90))
    contornar(im)
    return im


def bau():
    im = novo(16, 16)
    ret(im, 1, 4, 14, 14, MADEIRA[2]); ret(im, 1, 4, 14, 7, MADEIRA[3]); ret(im, 1, 8, 14, 8, MADEIRA[0])
    ret(im, 6, 7, 9, 10, (240, 200, 80)); px(im, 7, 9, (90, 60, 30))
    ret(im, 1, 4, 2, 14, (110, 110, 130)); ret(im, 13, 4, 14, 14, (110, 110, 130))
    contornar(im)
    return im


def caldeirao():
    im = novo(16, 16)
    elipse(im, 1, 4, 14, 15, (50, 46, 60))
    elipse(im, 2, 3, 13, 8, (90, 220, 140))
    px(im, 5, 2, (180, 255, 200)); px(im, 9, 1, (180, 255, 200)); px(im, 7, 4, (220, 255, 230))
    contornar(im)
    return im


def vaso():
    im = novo(16, 20)
    ret(im, 4, 12, 11, 19, (190, 110, 70)); ret(im, 3, 11, 12, 12, (210, 130, 90))
    elipse(im, 1, 0, 14, 12, COPA[2]); elipse(im, 3, 1, 9, 6, COPA[3])
    contornar(im)
    return im


def tapete():
    im = novo(48, 32)
    ret(im, 0, 0, 47, 31, (40, 80, 110)); ret(im, 2, 2, 45, 29, (54, 104, 136))
    ret(im, 2, 2, 45, 2, (220, 200, 140)); ret(im, 2, 29, 45, 29, (220, 200, 140))
    ret(im, 2, 2, 2, 29, (220, 200, 140)); ret(im, 45, 2, 45, 29, (220, 200, 140))
    # runa central (original: olho dentro de losango)
    d = ImageDraw.Draw(im)
    d.polygon([(24, 6), (36, 16), (24, 26), (12, 16)], outline=(230, 214, 160))
    d.ellipse([19, 13, 29, 19], outline=(230, 214, 160))
    px(im, 24, 16, (250, 236, 180))
    for x in (6, 41):
        d.line([(x, 10), (x, 22)], fill=(230, 214, 160))
    return im


def capacho():
    im = novo(16, 16)
    ret(im, 1, 4, 14, 13, (150, 60, 60)); ret(im, 2, 5, 13, 12, (190, 90, 80))
    ret(im, 4, 8, 11, 9, (230, 200, 140))
    return im


# ------------------------------------------------------------------ personagens
def personagem(manto, chapeu, pele=(246, 204, 170), cabelo=(90, 60, 40), barba=False, cajado=False, quadros=3):
    """Folha 16x24: linhas = baixo, esquerda, direita, cima; colunas = parado, passo A, passo B."""
    folha = novo(16 * quadros, 24 * 4)
    escuro = tuple(max(0, c - 45) for c in manto)
    claro = tuple(min(255, c + 40) for c in manto)
    ch_esc = tuple(max(0, c - 45) for c in chapeu)
    for linha, dirc in enumerate(("baixo", "esq", "dir", "cima")):
        for q in range(quadros):
            im = novo(16, 24)
            passo = [0, 1, -1][q]
            # pernas/pés
            if dirc in ("baixo", "cima"):
                ret(im, 5, 20 - max(0, passo), 6, 22 - max(0, passo), (60, 44, 40))
                ret(im, 9, 20 - max(0, -passo), 10, 22 - max(0, -passo), (60, 44, 40))
            else:
                ret(im, 6 + passo, 20, 7 + passo, 22, (60, 44, 40))
                ret(im, 8 - passo, 20, 9 - passo, 22, (60, 44, 40))
            # manto (corpo)
            ImageDraw.Draw(im).polygon([(4, 11), (11, 11), (13, 21), (2, 21)], fill=manto)
            ret(im, 4, 12, 4, 20, claro)
            ret(im, 3, 20, 12, 21, escuro)
            if dirc == "baixo":
                ret(im, 7, 12, 8, 20, escuro)
                px(im, 7, 14, (250, 220, 120))
            # braços
            if dirc in ("baixo", "cima"):
                ret(im, 2, 12 + max(0, passo), 3, 16 + max(0, passo), escuro)
                ret(im, 12, 12 + max(0, -passo), 13, 16 + max(0, -passo), escuro)
                px(im, 2, 17 + max(0, passo), pele); px(im, 13, 17 + max(0, -passo), pele)
            # cabeça
            ret(im, 4, 5, 11, 11, pele)
            if dirc == "cima":
                ret(im, 4, 5, 11, 11, cabelo)
            elif dirc == "baixo":
                px(im, 6, 8, (40, 30, 40)); px(im, 9, 8, (40, 30, 40))
                px(im, 5, 10, (250, 170, 160)); px(im, 10, 10, (250, 170, 160))
                ret(im, 4, 5, 11, 6, cabelo)
            elif dirc == "esq":
                px(im, 5, 8, (40, 30, 40)); ret(im, 8, 5, 11, 9, cabelo)
            else:
                px(im, 10, 8, (40, 30, 40)); ret(im, 4, 5, 7, 9, cabelo)
            if barba:
                if dirc == "baixo":
                    ImageDraw.Draw(im).polygon([(4, 10), (11, 10), (8, 17), (7, 17)], fill=(236, 236, 244))
                elif dirc in ("esq", "dir"):
                    x0 = 4 if dirc == "esq" else 7
                    ret(im, x0, 10, x0 + 4, 14, (236, 236, 244))
            # chapéu pontudo
            ImageDraw.Draw(im).polygon([(2, 6), (13, 6), (9, 0), (7, 0)], fill=chapeu)
            ret(im, 1, 5, 14, 6, ch_esc)
            px(im, 9, 0, ch_esc); px(im, 10, 1, chapeu)
            ret(im, 5, 4, 10, 4, (250, 220, 120))
            if cajado:
                xc = 13 if dirc != "esq" else 2
                ret(im, xc, 6, xc, 22, MADEIRA[1])
                ret(im, xc - 1, 3, xc + 1, 5, (130, 220, 255)); px(im, xc, 2, (230, 250, 255))
            contornar(im)
            folha.paste(im, (q * 16, linha * 24), im)
    return folha


def sombra():
    im = novo(16, 6)
    elipse(im, 2, 0, 13, 5, (0, 0, 0, 70))
    return im


def gerar_objetos():
    for i in range(3):
        salvar(arvore_redonda(10 + i), "arvore_%d" % i)
    salvar(arvore_redonda(20, outono=True), "arvore_outono")
    for i in range(2):
        salvar(pinheiro(30 + i), "pinheiro_%d" % i)
    salvar(rocha(1), "rocha")
    for t in ("branca", "verde", "azul", "vermelha", "amarela"):
        salvar(pedra_mineracao(t), "pedra_" + t)
    salvar(arbusto(1), "arbusto")
    salvar(arbusto(1, frutas=False), "arbusto_vazio")
    salvar(cerca(), "cerca")
    salvar(placa(), "placa")
    salvar(poste(), "poste")
    salvar(pilar(False), "pilar")
    salvar(pilar(True), "pilar_quebrado")
    salvar(fonte(), "fonte")
    salvar(casa((112, 82, 186), runa=True), "casa_jogador")
    salvar(casa((196, 74, 66)), "casa_vermelha")
    salvar(casa((66, 146, 104), chamine=False), "casa_verde")
    salvar(casa((70, 112, 196)), "casa_azul")
    salvar(torre(), "torre")
    salvar(portao(), "portao")
    salvar(ruina_arco(), "ruina_arco")
    salvar(estante(), "estante")
    salvar(cama(), "cama")
    salvar(mesa(), "mesa")
    salvar(cristais(), "cristais")
    salvar(bau(), "bau")
    salvar(caldeirao(), "caldeirao")
    salvar(vaso(), "vaso")
    salvar(tapete(), "tapete")
    salvar(capacho(), "capacho")
    salvar(sombra(), "sombra")
    salvar(personagem((70, 96, 200), (52, 70, 160)), "mago")
    salvar(personagem((120, 72, 180), (92, 52, 150), barba=True, cajado=True), "ozne")
    salvar(personagem((190, 120, 70), (150, 90, 50), cabelo=(60, 40, 30)), "aldeao_0")
    salvar(personagem((80, 150, 110), (60, 110, 80), cabelo=(200, 160, 90)), "aldeao_1")
    salvar(personagem((200, 90, 120), (160, 60, 90), cabelo=(40, 30, 30)), "aldeao_2")



# ------------------------------------------------------------------ área de mineração
AZUL = [(36, 70, 150), (60, 110, 210), (110, 170, 250), (200, 230, 255)]
FERRO = [(70, 70, 84), (110, 110, 126), (160, 160, 178), (210, 210, 224)]


def trilho(vertical=False):
    """Trilho no chão (passa por cima): dormentes de madeira e dois trilhos de ferro."""
    im = novo(16, 16)
    for k in range(0, 16, 5):
        ret(im, 1, k + 1, 14, k + 2, MADEIRA[1])
        ret(im, 1, k + 1, 14, k + 1, MADEIRA[2])
    for x in (3, 12):
        ret(im, x, 0, x + 1, 15, FERRO[1])
        ret(im, x, 0, x, 15, FERRO[3])
    return im.rotate(90) if vertical else im


def vagonete():
    im = novo(16, 16)
    # caçamba de madeira com aro de ferro, cheia de minério azul e cinza
    ImageDraw.Draw(im).polygon([(1, 5), (14, 5), (13, 12), (2, 12)], fill=MADEIRA[2])
    ret(im, 2, 7, 13, 7, MADEIRA[1]); ret(im, 2, 10, 13, 10, MADEIRA[1])
    ret(im, 1, 5, 14, 5, FERRO[2]); ret(im, 2, 12, 13, 12, FERRO[1])
    for (x, y, c) in [(3, 3, FERRO[2]), (5, 2, AZUL[2]), (7, 3, FERRO[1]), (9, 2, AZUL[1]), (11, 3, FERRO[2]), (6, 4, AZUL[3]), (10, 4, FERRO[3])]:
        elipse(im, x - 1, y, x + 1, y + 2, c)
    px(im, 5, 2, AZUL[3]); px(im, 9, 2, AZUL[3])
    for x in (4, 11):
        elipse(im, x - 2, 12, x + 1, 15, FERRO[0]); px(im, x - 1, 13, FERRO[2])
    contornar(im)
    return im


def lanterna_mina():
    """Poste de madeira com lanterna pendurada (acende à noite / brilha)."""
    im = novo(16, 32)
    ret(im, 6, 4, 8, 31, MADEIRA[1]); ret(im, 6, 4, 6, 31, MADEIRA[2])
    ret(im, 6, 4, 13, 5, MADEIRA[1])
    ret(im, 12, 6, 12, 8, FERRO[1])
    ret(im, 10, 9, 14, 15, FERRO[0])
    ret(im, 11, 10, 13, 14, (255, 214, 110)); px(im, 12, 11, (255, 250, 210))
    ret(im, 10, 9, 14, 9, FERRO[2]); ret(im, 11, 16, 13, 16, FERRO[0])
    ret(im, 4, 29, 10, 31, ROCHA[1])
    contornar(im)
    return im


def caixote_minerio():
    im = novo(16, 16)
    ret(im, 1, 6, 14, 15, MADEIRA[2])
    ret(im, 1, 6, 14, 7, MADEIRA[3]); ret(im, 1, 11, 14, 11, MADEIRA[1])
    ret(im, 1, 6, 1, 15, MADEIRA[1]); ret(im, 14, 6, 14, 15, MADEIRA[1])
    for (x, y, c) in [(4, 3, FERRO[2]), (7, 2, AZUL[2]), (10, 3, FERRO[1]), (12, 4, AZUL[1]), (6, 4, FERRO[3])]:
        elipse(im, x - 2, y, x + 1, y + 3, c)
    px(im, 7, 2, AZUL[3])
    contornar(im)
    return im


def pilha_pedras():
    im = novo(16, 16)
    for (x0, y0, x1, y1, c) in [(0, 8, 8, 15, PEDRA[1]), (6, 9, 15, 15, PEDRA[0]), (3, 4, 11, 11, PEDRA[2]), (8, 6, 13, 11, PEDRA[1])]:
        elipse(im, x0, y0, x1, y1, c)
    px(im, 5, 5, PEDRA[3]); px(im, 6, 5, PEDRA[3]); px(im, 9, 7, PEDRA[3]); px(im, 2, 10, PEDRA[2])
    contornar(im)
    return im


def veio_azul(seed):
    """Cristais azuis pequenos saindo do chão, perto das pedras azuis (brilham)."""
    r = random.Random(seed)
    im = novo(16, 16)
    for k in range(r.randint(2, 3)):
        x = r.randint(2, 11)
        h = r.randint(6, 11)
        base = 15
        ImageDraw.Draw(im).polygon([(x, base), (x + 1, base - h), (x + 3, base)], fill=AZUL[1])
        ImageDraw.Draw(im).line([(x + 1, base - h + 1), (x + 1, base - 1)], fill=AZUL[2])
        px(im, x + 1, base - h, AZUL[3])
    contornar(im)
    return im


def placa_mina():
    im = novo(16, 16)
    ret(im, 7, 7, 8, 15, MADEIRA[1])
    ret(im, 1, 2, 14, 8, MADEIRA[2]); ret(im, 1, 2, 14, 2, MADEIRA[3])
    # picareta desenhada na placa
    ImageDraw.Draw(im).line([(5, 7), (10, 3)], fill=MADEIRA[0])
    ImageDraw.Draw(im).line([(7, 3), (9, 3), (11, 5)], fill=FERRO[3])
    contornar(im)
    return im


def gerar_mina():
    salvar(trilho(), "mina_trilho_v")
    salvar(trilho(True), "mina_trilho_h")
    salvar(vagonete(), "mina_vagonete")
    salvar(lanterna_mina(), "mina_lanterna")
    salvar(caixote_minerio(), "mina_caixote")
    salvar(pilha_pedras(), "mina_pilha")
    for i in range(3):
        salvar(veio_azul(70 + i), "mina_cristal_%d" % i)
    salvar(placa_mina(), "mina_placa")


# ------------------------------------------------------------------ cidade (prédios grandes)
def telhado_telhas(im, x0, y0, x1, y1, cor):
    """Telhado em telhas com fileiras e brilho (preenche o retângulo)."""
    esc = tuple(max(0, c - 55) for c in cor)
    cla = tuple(min(255, c + 40) for c in cor)
    ret(im, x0, y0, x1, y1, cor)
    for y in range(y0 + 3, y1 + 1, 4):
        ret(im, x0, y, x1, y, esc)
        off = 0 if (y // 4) % 2 else 3
        for x in range(x0 + off, x1 + 1, 6):
            px(im, x, y - 1, esc)
    ret(im, x0, y0, x1, y0 + 1, cla)


def parede_pedra(im, x0, y0, x1, y1, base=None):
    pal = base or [(150, 142, 160), (182, 176, 192), (210, 206, 220)]
    ret(im, x0, y0, x1, y1, pal[1])
    for y in range(y0 + 4, y1 + 1, 5):
        ret(im, x0, y, x1, y, pal[0])
        off = 0 if (y // 5) % 2 else 5
        for x in range(x0 + off, x1 + 1, 10):
            ret(im, x, y - 4, x, y - 1, pal[0])
    ret(im, x0, y0, x1, y0, pal[2])


def janela_arco(im, x, y, w=8, h=12, vidro=(120, 190, 240)):
    elipse(im, x - 1, y - 1, x + w, y + w, (60, 50, 70))
    ret(im, x - 1, y + w // 2, x + w, y + h, (60, 50, 70))
    elipse(im, x, y, x + w - 1, y + w - 1, vidro)
    ret(im, x, y + w // 2, x + w - 1, y + h - 1, vidro)
    ret(im, x + w // 2 - 1, y + 1, x + w // 2 - 1, y + h - 1, (60, 50, 70))
    px(im, x + 1, y + 2, (230, 246, 255)); px(im, x + 1, y + 3, (230, 246, 255))


def porta_dupla(im, cx, base, w=16, h=22, cor=(110, 70, 140)):
    x0 = cx - w // 2
    elipse(im, x0 - 2, base - h - 2, x0 + w + 1, base - h + w, (70, 56, 60))
    ret(im, x0 - 2, base - h + w // 2, x0 + w + 1, base, (70, 56, 60))
    elipse(im, x0, base - h, x0 + w - 1, base - h + w - 2, cor)
    ret(im, x0, base - h + w // 2 - 1, x0 + w - 1, base, cor)
    ret(im, cx - 1, base - h + 2, cx, base, (60, 40, 70))
    px(im, cx - 3, base - 8, (250, 220, 110)); px(im, cx + 2, base - 8, (250, 220, 110))


def estandarte(im, x, y, cor=(120, 60, 180)):
    ret(im, x, y, x + 5, y + 14, cor)
    ImageDraw.Draw(im).polygon([(x, y + 14), (x + 5, y + 14), (x + 2, y + 18)], fill=cor)
    ret(im, x - 1, y - 1, x + 6, y, (200, 170, 80))
    px(im, x + 2, y + 5, (250, 220, 120)); px(im, x + 3, y + 5, (250, 220, 120)); px(im, x + 2, y + 6, (250, 220, 120)); px(im, x + 3, y + 7, (250, 220, 120))


def salao_guilda():
    W_, H_ = 128, 112
    im = novo(W_, H_)
    corpo_y = 52
    # torres laterais
    for tx in (2, W_ - 26):
        parede_pedra(im, tx, 30, tx + 23, H_ - 1)
        ImageDraw.Draw(im).polygon([(tx - 2, 32), (tx + 11, 2), (tx + 12, 2), (tx + 25, 32)], fill=(64, 82, 150))
        ImageDraw.Draw(im).polygon([(tx + 11, 4), (tx + 2, 31), (tx + 11, 31)], fill=(92, 112, 186))
        ret(im, tx - 2, 31, tx + 25, 33, (44, 56, 110))
        ret(im, tx + 11, 0, tx + 12, 3, (200, 170, 80))
        janela_arco(im, tx + 8, 44, 8, 12)
        janela_arco(im, tx + 8, 72, 8, 12)
    # corpo central
    parede_pedra(im, 24, corpo_y, W_ - 25, H_ - 1)
    telhado_telhas(im, 20, 24, W_ - 21, corpo_y, (70, 90, 160))
    ImageDraw.Draw(im).polygon([(20, corpo_y), (28, 24), (W_ - 29, 24), (W_ - 21, corpo_y)], outline=(44, 56, 110))
    # frontão com emblema
    ImageDraw.Draw(im).polygon([(46, corpo_y + 2), (64, 34), (82, corpo_y + 2)], fill=(196, 188, 206))
    elipse(im, 58, 40, 70, 52, (90, 60, 150)); elipse(im, 61, 43, 67, 49, (250, 220, 120)); px(im, 64, 46, (255, 255, 230))
    ret(im, 20, corpo_y, W_ - 21, corpo_y + 2, (110, 104, 124))
    # janelas e porta
    for x in (34, 48, 74, 88):
        janela_arco(im, x, corpo_y + 10, 8, 12, vidro=(250, 214, 130))
    porta_dupla(im, 64, H_ - 4, w=18, h=26)
    estandarte(im, 50, corpo_y + 24)
    estandarte(im, 72, corpo_y + 24)
    # degraus
    ret(im, 50, H_ - 4, 77, H_ - 3, (200, 196, 210)); ret(im, 48, H_ - 2, 79, H_ - 1, (170, 166, 182))
    contornar(im)
    return im


def biblioteca():
    W_, H_ = 96, 96
    im = novo(W_, H_)
    parede_pedra(im, 6, 40, W_ - 7, H_ - 1, base=[(150, 128, 110), (186, 164, 140), (214, 196, 172)])
    telhado_telhas(im, 2, 14, W_ - 3, 40, (40, 130, 130))
    ImageDraw.Draw(im).polygon([(2, 40), (14, 14), (W_ - 15, 14), (W_ - 3, 40)], outline=(20, 80, 80))
    # cúpula com luneta
    elipse(im, 34, 0, 61, 24, (60, 160, 160)); elipse(im, 38, 2, 50, 12, (110, 200, 196))
    ret(im, 56, 2, 66, 5, (120, 110, 130)); ret(im, 64, 1, 67, 6, (180, 170, 190))
    # rosácea
    elipse(im, 38, 44, 57, 63, (80, 60, 70))
    elipse(im, 40, 46, 55, 61, (120, 170, 240))
    for (dx, dy) in ((0, -5), (0, 5), (-5, 0), (5, 0)):
        elipse(im, 46 + dx, 52 + dy, 49 + dx, 55 + dy, (240, 200, 120))
    px(im, 47, 53, (255, 255, 230))
    # colunas e porta
    for x in (18, 30, 62, 74):
        ret(im, x, 66, x + 4, H_ - 3, (226, 220, 232)); ret(im, x, 66, x, H_ - 3, (255, 255, 255)); ret(im, x - 1, 64, x + 5, 66, (200, 196, 210))
    ret(im, 14, 62, W_ - 15, 64, (200, 196, 210))
    porta_dupla(im, 48, H_ - 3, w=16, h=24, cor=(60, 110, 120))
    ret(im, 36, H_ - 3, 59, H_ - 1, (200, 196, 210))
    # placa com livro
    ret(im, 8, 70, 15, 77, (110, 70, 50)); ret(im, 9, 71, 14, 76, (200, 60, 70)); ret(im, 11, 71, 12, 76, (240, 230, 200))
    contornar(im)
    return im


def santuario():
    W_, H_ = 96, 80
    im = novo(W_, H_)
    ret(im, 6, 34, W_ - 7, H_ - 1, (244, 240, 236))
    for x in range(6, W_ - 6, 8):
        ret(im, x, 36, x, H_ - 2, (220, 214, 212))
    ret(im, 6, H_ - 3, W_ - 7, H_ - 1, (210, 200, 200))
    telhado_telhas(im, 2, 10, W_ - 3, 34, (222, 108, 112))
    ImageDraw.Draw(im).polygon([(2, 34), (14, 10), (W_ - 15, 10), (W_ - 3, 34)], outline=(160, 60, 70))
    # emblema: folha luminosa dentro de círculo
    elipse(im, 38, 0, 57, 19, (255, 255, 255)); elipse(im, 40, 2, 55, 17, (120, 210, 150))
    ImageDraw.Draw(im).polygon([(47, 4), (52, 10), (47, 16), (42, 10)], fill=(230, 255, 230))
    ret(im, 47, 6, 47, 14, (80, 170, 110))
    # janelas e porta de vidro
    for x in (14, 28, 60, 74):
        janela(im, x, 44, 8, 8)
    ret(im, 38, 50, 57, H_ - 1, (90, 70, 80)); ret(im, 40, 52, 55, H_ - 1, (150, 220, 230))
    ret(im, 47, 52, 48, H_ - 1, (90, 70, 80)); ret(im, 41, 53, 43, 58, (220, 250, 255))
    ret(im, 36, 46, 59, 48, (222, 108, 112))
    # canteiros
    for x in (10, 70):
        ret(im, x, H_ - 6, x + 15, H_ - 1, (130, 90, 60))
        for k in range(4):
            px(im, x + 2 + k * 4, H_ - 7, FLORES[k % len(FLORES)]); px(im, x + 3 + k * 4, H_ - 6, GRAMA[1])
    contornar(im)
    return im


def arena():
    W_, H_ = 160, 112
    im = novo(W_, H_)
    # muralha oval
    elipse(im, 0, 8, W_ - 1, H_ + 40, (150, 120, 96))
    elipse(im, 8, 14, W_ - 9, H_ + 26, (196, 164, 126))
    elipse(im, 18, 22, W_ - 19, 70, (220, 196, 150))   # areia vista por cima
    elipse(im, 26, 28, W_ - 27, 64, (232, 212, 168))
    # arquibancada (anel)
    for r_ in range(3):
        ImageDraw.Draw(im).arc([10 + r_ * 4, 16 + r_ * 3, W_ - 11 - r_ * 4, 76 - r_ * 2], 180, 360, fill=(170, 136, 104), width=2)
    # frente da muralha com arcos
    ret(im, 0, 64, W_ - 1, H_ - 1, (168, 136, 106))
    ret(im, 0, 64, W_ - 1, 66, (206, 174, 134))
    for x in range(8, W_ - 8, 16):
        if abs(x + 4 - W_ // 2) < 14:
            continue
        elipse(im, x, 74, x + 9, 83, (70, 52, 46)); ret(im, x, 79, x + 9, 96, (70, 52, 46))
    for y in range(70, H_, 8):
        ret(im, 0, y, W_ - 1, y, (140, 110, 86))
    # portão principal
    porta_dupla(im, W_ // 2, H_ - 1, w=22, h=34, cor=(140, 40, 50))
    # bandeiras
    for x in (14, 44, 112, 142):
        ret(im, x, 0, x, 18, (90, 70, 60))
        ImageDraw.Draw(im).polygon([(x + 1, 1), (x + 11, 5), (x + 1, 9)], fill=(200, 60, 70) if x < 80 else (60, 100, 200))
    estandarte(im, W_ // 2 - 22, 70, cor=(170, 40, 50)); estandarte(im, W_ // 2 + 16, 70, cor=(170, 40, 50))
    contornar(im)
    return im


def barraca(toldo):
    im = novo(32, 32)
    a, b = toldo
    ret(im, 2, 18, 29, 29, MADEIRA[2]); ret(im, 2, 18, 29, 19, MADEIRA[3]); ret(im, 2, 28, 29, 29, MADEIRA[0])
    ret(im, 3, 6, 4, 29, MADEIRA[1]); ret(im, 27, 6, 28, 29, MADEIRA[1])
    for i, x in enumerate(range(0, 32, 4)):
        ret(im, x, 2, x + 3, 10, a if i % 2 == 0 else b)
        ImageDraw.Draw(im).polygon([(x, 10), (x + 3, 10), (x + 1, 13)], fill=a if i % 2 == 0 else b)
    ret(im, 0, 1, 31, 2, tuple(max(0, c - 50) for c in a))
    # mercadorias
    r = random.Random(sum(a))
    for x in range(5, 27, 4):
        c = r.choice([(230, 70, 70), (250, 200, 70), (120, 200, 90), (140, 110, 230), (90, 180, 230)])
        elipse(im, x, 14, x + 3, 17, c)
        px(im, x + 1, 14, (255, 255, 255))
    contornar(im)
    return im


def estatua():
    im = novo(32, 48)
    ret(im, 4, 36, 27, 47, PEDRA[1]); ret(im, 4, 36, 27, 37, PEDRA[3]); ret(im, 6, 40, 25, 41, PEDRA[0])
    # mago de pedra com cajado erguido
    ImageDraw.Draw(im).polygon([(10, 16), (21, 16), (24, 36), (7, 36)], fill=PEDRA[2])
    ret(im, 12, 9, 19, 16, PEDRA[2])
    ImageDraw.Draw(im).polygon([(8, 10), (23, 10), (17, 0), (15, 0)], fill=PEDRA[1])
    ret(im, 23, 4, 24, 30, PEDRA[1]); elipse(im, 21, 0, 26, 5, (150, 220, 255))
    ret(im, 10, 17, 11, 35, PEDRA[3])
    contornar(im)
    return im


def poco():
    im = novo(16, 24)
    ret(im, 1, 12, 14, 23, PEDRA[1]); ret(im, 1, 12, 14, 13, PEDRA[3]); ret(im, 3, 14, 12, 16, (40, 70, 140))
    ret(im, 2, 3, 3, 12, MADEIRA[1]); ret(im, 12, 3, 13, 12, MADEIRA[1])
    ImageDraw.Draw(im).polygon([(0, 4), (8, 0), (15, 4)], fill=(170, 70, 60))
    ret(im, 4, 7, 11, 7, MADEIRA[0]); ret(im, 7, 7, 8, 11, (150, 150, 160))
    contornar(im)
    return im


def barris():
    im = novo(16, 16)
    elipse(im, 0, 3, 8, 15, MADEIRA[2]); ret(im, 0, 6, 8, 6, (110, 110, 120)); ret(im, 0, 11, 8, 11, (110, 110, 120))
    elipse(im, 1, 3, 7, 6, MADEIRA[3])
    ret(im, 8, 7, 15, 15, MADEIRA[2]); ret(im, 8, 7, 15, 8, MADEIRA[3]); ret(im, 8, 7, 8, 15, MADEIRA[1]); ret(im, 11, 9, 12, 13, MADEIRA[1])
    contornar(im)
    return im


def banco():
    im = novo(16, 16)
    ret(im, 1, 4, 14, 6, MADEIRA[2]); ret(im, 1, 9, 14, 11, MADEIRA[2]); ret(im, 1, 9, 14, 9, MADEIRA[3])
    ret(im, 2, 11, 3, 15, (70, 66, 80)); ret(im, 12, 11, 13, 15, (70, 66, 80)); ret(im, 2, 6, 3, 9, (70, 66, 80)); ret(im, 12, 6, 13, 9, (70, 66, 80))
    contornar(im)
    return im


def cerca_viva(seed):
    r = random.Random(seed)
    im = novo(16, 16)
    ret(im, 0, 4, 15, 15, COPA[1]); ret(im, 0, 4, 15, 7, COPA[2]); ret(im, 0, 4, 15, 4, COPA[3])
    for _ in range(8):
        px(im, r.randrange(16), r.randrange(6, 15), COPA[r.choice([0, 2])])
    ret(im, 0, 14, 15, 15, COPA[0])
    return im


def sobrado(telhado):
    """Casa de dois andares (64x80) com varanda."""
    im = novo(64, 80)
    esc = tuple(max(0, c - 55) for c in telhado)
    ret(im, 3, 30, 60, 79, PAREDE[1])
    for x in range(3, 61, 8):
        ret(im, x, 32, x, 78, PAREDE[0])
    ret(im, 3, 52, 60, 54, MADEIRA[1])  # divisão dos andares / varanda
    for x in range(5, 60, 3):
        ret(im, x, 47, x, 52, MADEIRA[2])
    ret(im, 3, 46, 60, 47, MADEIRA[2])
    telhado_telhas(im, 0, 6, 63, 30, telhado)
    ImageDraw.Draw(im).polygon([(0, 30), (8, 6), (55, 6), (63, 30)], outline=esc)
    ret(im, 44, 0, 50, 8, (150, 90, 70))
    for x in (9, 27, 45):
        janela(im, x, 35, 7, 7)
    janela(im, 9, 60, 7, 7)
    cx = 40
    ret(im, cx - 5, 64, cx + 4, 79, (92, 60, 44)); ret(im, cx - 4, 65, cx + 3, 79, MADEIRA[2]); px(im, cx + 2, 72, (250, 220, 120))
    # vasos de flores na varanda
    for x in (20, 52):
        ret(im, x, 43, x + 5, 46, (190, 110, 70)); px(im, x + 1, 42, FLORES[0]); px(im, x + 3, 41, FLORES[1]); px(im, x + 4, 42, FLORES[4])
    contornar(im)
    return im


def gerar_cidade():
    salvar(salao_guilda(), "salao_guilda")
    salvar(biblioteca(), "biblioteca")
    salvar(santuario(), "santuario")
    salvar(arena(), "arena")
    salvar(barraca(((220, 70, 70), (250, 244, 236))), "barraca_0")
    salvar(barraca(((60, 110, 210), (250, 244, 236))), "barraca_1")
    salvar(barraca(((60, 160, 90), (250, 220, 90))), "barraca_2")
    salvar(estatua(), "estatua")
    salvar(poco(), "poco")
    salvar(barris(), "barris")
    salvar(banco(), "banco")
    for i in range(2):
        salvar(cerca_viva(40 + i), "cerca_viva_%d" % i)
    salvar(sobrado((180, 96, 64)), "sobrado_0")
    salvar(sobrado((90, 120, 170)), "sobrado_1")



def gerar_previa():
    """Folha de contato para conferir a arte (ampliada 4x)."""
    nomes = sorted(f for f in os.listdir(RAIZ) if f.endswith(".png") and f not in ("previa.png",))
    ims = [Image.open(os.path.join(RAIZ, n)).convert("RGBA") for n in nomes]
    larg = 1100
    x = y = 8
    alt_linha = 0
    pos = []
    for im in ims:
        w, h = im.width * 3, im.height * 3
        if x + w > larg:
            x = 8
            y += alt_linha + 8
            alt_linha = 0
        pos.append((x, y))
        x += w + 8
        alt_linha = max(alt_linha, h)
    folha = Image.new("RGBA", (larg, y + alt_linha + 8), (34, 30, 48, 255))
    for im, (x, y) in zip(ims, pos):
        folha.alpha_composite(im.resize((im.width * 3, im.height * 3), Image.NEAREST), (x, y))
    folha.save(os.path.join(os.path.dirname(__file__), "..", "jogo", "prints", "pixelart_previa.png"))


if __name__ == "__main__":
    gerar_chao()
    gerar_objetos()
    gerar_mina()
    gerar_cidade()
    gerar_previa()
    print("ok", len(os.listdir(RAIZ)), "arquivos em", os.path.normpath(RAIZ))
