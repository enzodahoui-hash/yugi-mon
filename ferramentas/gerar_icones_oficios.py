"""Ícones dos Ofícios da casa: 14 ingredientes, 8 pacotes de semente, 10 pratos e as fases das plantas.

Pixel art original desenhada numa grade de 32x32 e ampliada 4x (128 px), no estilo dos ícones de item:
contorno escuro, 2 a 3 tons por cor, brilho no canto. Os outros 7 pratos já têm arte pintada.
Uso: python ferramentas/gerar_icones_oficios.py
"""
from PIL import Image

from gerar_icones_ficha import tons
from gerar_icones_rotina import CONTORNO, SAIDA, estrela, salvar, tela

FOLHA = (92, 168, 72)
CAULE = (74, 120, 56, 255)
BRANCO = (255, 255, 255, 255)


def bola(d, cx, cy, r, cor):
    """Fruta redonda com contorno, sombra embaixo e brilho em cima."""
    base, luz, som = tons(cor)
    d.ellipse([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], fill=CONTORNO)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=som)
    d.ellipse([cx - r, cy - r, cx + r - 1, cy + r - 2], fill=base)
    d.rectangle([cx - r // 2 - 1, cy - r // 2 - 1, cx - r // 2, cy - r // 2], fill=luz)


def folha(d, x, y, dx, dy, cor=FOLHA):
    """Folha pontuda de (x, y) até (x+dx, y+dy)."""
    base, luz, som = tons(cor)
    px, py = -dy * 0.32, dx * 0.32
    mx, my = x + dx * 0.45, y + dy * 0.45
    d.polygon([(x, y), (mx + px * 1.35, my + py * 1.35), (x + dx, y + dy), (mx - px * 1.35, my - py * 1.35)], fill=base, outline=CONTORNO)
    d.line([(x, y), (x + dx * 0.8, y + dy * 0.8)], fill=luz, width=1)


# ---------------------------------------------------------------- ingredientes

def trigo_runico():
    im, d = tela()
    base, luz, som = tons((236, 186, 72))
    for tx, ty in ((5, 6), (27, 6), (16, 2)):
        dx, dy = (tx - 16) / 28.0, (ty - 30) / 28.0
        d.line([(16, 30), (tx, ty)], fill=CONTORNO, width=3)
        d.line([(16, 30), (tx, ty)], fill=(176, 142, 60, 255), width=1)
        for i in range(5):  # espiga: grãos aos pares, afinando na ponta
            k = 1.0 - i * 0.115
            x, y = 16 + (tx - 16) * k, 30 + (ty - 30) * k
            r = 1.2 if i == 0 else 2.0
            for lado in (-1, 1):
                cx, cy = x + lado * (-dy) * 2.4, y + lado * dx * 2.4
                d.ellipse([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], fill=CONTORNO)
        for i in range(5):
            k = 1.0 - i * 0.115
            x, y = 16 + (tx - 16) * k, 30 + (ty - 30) * k
            r = 1.0 if i == 0 else 1.6
            for lado in (-1, 1):
                cx, cy = x + lado * (-dy) * 2.4, y + lado * dx * 2.4
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=base if lado < 0 else som)
                d.point((round(cx), round(cy - 1)), fill=luz)
    d.rectangle([12, 22, 20, 26], fill=CONTORNO)
    d.rectangle([13, 23, 19, 25], fill=(140, 92, 220, 255))
    d.point([(15, 23), (16, 24), (17, 24)], fill=(214, 190, 255, 255))
    salvar(im, "trigo_runico")


def frutinhas(nome, cor, brilho):
    im, d = tela()
    d.line([(17, 3), (15, 11)], fill=CONTORNO, width=3)
    d.line([(17, 3), (15, 11)], fill=CAULE, width=1)
    folha(d, 17, 7, 10, -4)
    folha(d, 15, 8, -10, -2)
    for cx, cy in ((10, 15), (21, 15), (15, 18), (9, 23), (21, 23), (15, 26)):
        bola(d, cx, cy, 4, cor)
    for x, y in brilho[1]:
        d.point((x, y), fill=brilho[0])
    salvar(im, nome)


def estrela_fruta():
    im, d = tela()
    base, luz, som = tons((250, 206, 70))
    p = [(16, 3), (20, 12), (29, 12), (22, 18), (25, 28), (16, 22), (7, 28), (10, 18), (3, 12), (12, 12)]
    d.polygon(p, fill=base, outline=CONTORNO)
    d.line(p + [p[0]], fill=CONTORNO, width=2)
    d.polygon([(16, 7), (18, 13), (16, 18), (14, 13)], fill=luz)
    d.polygon([(16, 18), (22, 25), (16, 21), (10, 25)], fill=som)
    d.point([(9, 14), (23, 14)], fill=BRANCO)
    folha(d, 16, 5, 8, -4)
    salvar(im, "estrela_fruta")


def pote(nome, cor, tampa, desenho):
    im, d = tela()
    base, luz, som = tons(cor)
    d.rounded_rectangle([6, 10, 26, 29], 4, fill=CONTORNO)
    d.rounded_rectangle([7, 11, 25, 28], 3, fill=som)
    d.rounded_rectangle([7, 11, 23, 26], 3, fill=base)
    d.rectangle([9, 13, 10, 22], fill=luz)
    d.rectangle([8, 5, 24, 10], fill=CONTORNO)
    t = tons(tampa)
    d.rectangle([9, 6, 23, 9], fill=t[0])
    d.rectangle([9, 6, 23, 6], fill=t[1])
    desenho(d)
    salvar(im, nome)


def _favo(d):
    for x, y in ((14, 16), (19, 16), (16, 20)):
        d.polygon([(x, y - 2), (x + 2, y - 1), (x + 2, y + 1), (x, y + 2), (x - 2, y + 1), (x - 2, y - 1)], fill=(255, 236, 160, 255), outline=(150, 88, 24, 255))


def leite_nuvem():
    im, d = tela()
    d.polygon([(12, 4), (20, 4), (20, 11), (25, 16), (25, 29), (7, 29), (7, 16), (12, 11)], fill=CONTORNO)
    d.polygon([(13, 7), (19, 7), (19, 12), (24, 17), (24, 28), (8, 28), (8, 17), (13, 12)], fill=(214, 236, 250, 255))
    d.rectangle([8, 17, 24, 28], fill=(250, 252, 255, 255))
    d.rectangle([20, 17, 24, 28], fill=(204, 222, 242, 255))
    d.rectangle([12, 3, 20, 6], fill=CONTORNO)
    d.rectangle([13, 4, 19, 5], fill=(196, 148, 92, 255))
    for x, y, r in ((13, 23, 2), (16, 21, 3), (19, 23, 2)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=(150, 196, 238, 255))
    d.rectangle([11, 23, 21, 25], fill=(150, 196, 238, 255))
    salvar(im, "leite_nuvem")


def sal_pedra():
    im, d = tela()
    base, luz, som = tons((236, 206, 214))
    for p, t in (([(5, 27), (4, 18), (9, 12), (14, 17), (15, 28)], som), ([(13, 28), (11, 12), (17, 4), (23, 11), (22, 28)], base), ([(20, 28), (21, 18), (26, 15), (29, 20), (28, 28)], som)):
        d.polygon(p, fill=t, outline=CONTORNO)
    d.polygon([(14, 25), (13, 13), (17, 7), (18, 25)], fill=luz)
    d.line([(7, 18), (7, 25)], fill=base)
    d.line([(25, 19), (25, 26)], fill=base)
    d.point([(15, 11), (15, 12)], fill=BRANCO)
    salvar(im, "sal_pedra")


def pimenta_fogo():
    im, d = tela()
    base, luz, som = tons((226, 56, 40))
    d.polygon([(10, 9), (18, 8), (23, 13), (25, 20), (28, 28), (21, 25), (13, 20), (9, 14)], fill=base, outline=CONTORNO)
    d.line([(12, 11), (18, 18), (23, 23)], fill=luz, width=1)
    d.line([(12, 17), (20, 23), (26, 27)], fill=som, width=1)
    d.polygon([(8, 8), (14, 5), (19, 8), (14, 11)], fill=(92, 168, 72, 255), outline=CONTORNO)
    d.line([(13, 6), (10, 1)], fill=CONTORNO, width=3)
    d.line([(13, 6), (10, 1)], fill=CAULE, width=1)
    d.polygon([(25, 12), (27, 7), (30, 12), (28, 16)], fill=(255, 176, 48, 255), outline=CONTORNO)
    salvar(im, "pimenta_fogo")


def alga_mare():
    im, d = tela()
    base, luz, som = tons((44, 160, 140))
    for x, fase in ((9, 0), (16, 1), (23, 0)):
        pts = [(x + (2 if (i + fase) % 2 else -2), 29 - i * 5) for i in range(6 if x == 16 else 5)]
        d.line(pts, fill=CONTORNO, width=6)
        d.line(pts, fill=base, width=4)
        d.line([(a - 1, b) for a, b in pts], fill=luz, width=1)
    for x, y in ((5, 8), (27, 5), (28, 12)):
        d.ellipse([x - 2, y - 2, x + 2, y + 2], outline=(150, 220, 250, 255))
    salvar(im, "alga_mare")


def canela_bosque():
    im, d = tela()
    base, luz, som = tons((176, 104, 56))
    for dx, dy in ((0, 0), (6, 4), (-1, 9)):
        d.polygon([(4 + dx, 20 + dy), (20 + dx, 3 + dy), (25 + dx, 7 + dy), (9 + dx, 24 + dy)], fill=base, outline=CONTORNO)
        d.line([(6 + dx, 20 + dy), (20 + dx, 5 + dy)], fill=luz)
        d.line([(9 + dx, 22 + dy), (23 + dx, 7 + dy)], fill=som)
    d.line([(11, 12), (22, 23)], fill=CONTORNO, width=4)
    d.line([(11, 12), (22, 23)], fill=(92, 168, 72, 255), width=2)
    salvar(im, "canela_bosque")


def ramo(nome, cor, pares, extra=None):
    im, d = tela()
    d.line([(16, 30), (16, 5)], fill=CONTORNO, width=3)
    d.line([(16, 30), (16, 5)], fill=CAULE, width=1)
    for y, c in pares:
        folha(d, 16, y, c, -5, cor)
        folha(d, 16, y, -c, -5, cor)
    folha(d, 16, 9, 0.1, -8, cor)
    if extra:
        extra(d)
    salvar(im, nome)


def _geada(d):
    for x, y in ((6, 6), (26, 5), (27, 26), (4, 25)):
        d.point([(x, y - 1), (x, y + 1), (x - 1, y), (x + 1, y), (x, y)], fill=(226, 246, 255, 255))


def gengibre_brejo():
    im, d = tela()
    base, luz, som = tons((206, 164, 96))
    for c in ((4, 14, 16, 24), (12, 10, 24, 22), (18, 16, 29, 25), (10, 19, 20, 29), (15, 4, 22, 14)):
        d.ellipse([c[0] - 1, c[1] - 1, c[2] + 1, c[3] + 1], fill=CONTORNO)
    for c in ((4, 14, 16, 24), (12, 10, 24, 22), (18, 16, 29, 25), (10, 19, 20, 29), (15, 4, 22, 14)):
        d.ellipse(c, fill=base)
    for a, b in (((6, 17), (12, 16)), ((14, 13), (20, 12)), ((20, 19), (26, 18)), ((12, 25), (17, 27)), ((17, 7), (20, 7))):
        d.line([a, b], fill=luz)
    for a, b in (((8, 21), (13, 21)), ((22, 23), (26, 22))):
        d.line([a, b], fill=som)
    folha(d, 18, 5, 8, -3, (126, 98, 170))
    salvar(im, "gengibre_brejo")


def anis_vento():
    im, d = tela()
    base, luz, som = tons((150, 92, 62))
    import math
    for i in range(8):
        a = i * math.pi / 4 - math.pi / 2
        x, y = 16 + math.cos(a) * 13, 16 + math.sin(a) * 13
        px, py = -math.sin(a) * 4, math.cos(a) * 4
        m = (16 + math.cos(a) * 8, 16 + math.sin(a) * 8)
        d.polygon([(16, 16), (m[0] + px, m[1] + py), (x, y), (m[0] - px, m[1] - py)], fill=base if i % 2 else som, outline=CONTORNO)
        d.ellipse([m[0] - 1, m[1] - 1, m[0] + 1, m[1] + 1], fill=(226, 246, 232, 255))
    d.ellipse([13, 13, 19, 19], fill=CONTORNO)
    d.ellipse([14, 14, 18, 18], fill=luz)
    salvar(im, "anis_vento")


def cominho_rocha():
    im, d = tela()
    base, luz, som = tons((150, 140, 128))
    d.polygon([(3, 17), (29, 17), (25, 27), (20, 30), (12, 30), (7, 27)], fill=CONTORNO)
    d.polygon([(5, 18), (27, 18), (24, 26), (19, 29), (13, 29), (8, 26)], fill=base)
    d.polygon([(20, 18), (27, 18), (24, 26), (19, 29)], fill=som)
    d.line([(7, 20), (10, 26)], fill=luz)
    d.polygon([(5, 17), (10, 10), (16, 7), (22, 10), (27, 17)], fill=CONTORNO)
    d.polygon([(7, 17), (11, 11), (16, 9), (21, 11), (25, 17)], fill=(190, 142, 72, 255))
    for x, y in ((11, 14), (15, 11), (19, 13), (14, 15), (22, 15), (17, 16)):
        d.line([(x, y), (x + 1, y + 1)], fill=(240, 204, 130, 255))
        d.point((x, y + 1), fill=(112, 76, 36, 255))
    salvar(im, "cominho_rocha")


# ---------------------------------------------------------------- pratos

def tigela(nome, louca, caldo, enfeite, vapor=True):
    im, d = tela()
    b, l, s = tons(louca)
    c, cl, cs = tons(caldo)
    d.pieslice([2, 4, 29, 31], 0, 180, fill=CONTORNO)
    d.pieslice([3, 4, 28, 30], 0, 180, fill=b)
    d.pieslice([3, 4, 28, 30], 0, 60, fill=s)
    d.rectangle([10, 28, 21, 30], fill=CONTORNO)
    d.rectangle([11, 28, 20, 29], fill=s)
    d.ellipse([2, 12, 29, 21], fill=CONTORNO)
    d.ellipse([3, 13, 28, 20], fill=l)
    d.ellipse([5, 14, 26, 19], fill=cs)
    d.ellipse([5, 14, 26, 18], fill=c)
    enfeite(d, cl)
    if vapor:
        for x in (11, 19):
            d.line([(x, 10), (x + 2, 7), (x, 4), (x + 1, 2)], fill=(232, 240, 255, 190), width=1)
    d.line([(7, 23), (9, 26)], fill=l)
    salvar(im, nome)


def _alga(d, luz):
    d.line([(9, 17), (12, 15), (15, 17), (18, 15)], fill=(36, 120, 96, 255), width=2)
    d.rectangle([20, 15, 23, 17], fill=(255, 176, 150, 255))
    d.point([(21, 15)], fill=BRANCO)


def _mingau(d, luz):
    d.ellipse([12, 14, 19, 17], fill=(246, 184, 60, 255))
    d.point([(13, 15), (8, 16), (22, 17)], fill=BRANCO)
    d.line([(21, 14), (24, 15)], fill=(150, 92, 52, 255), width=1)


def _brejo(d, luz):
    for x, y, r in ((9, 16, 1), (15, 15, 2), (21, 17, 1)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=luz)
    d.point([(12, 18), (18, 18), (23, 15)], fill=(226, 180, 90, 255))


def _sopa(d, luz):
    d.ellipse([9, 14, 12, 17], fill=BRANCO)
    d.point((11, 16), fill=CONTORNO)
    d.ellipse([18, 15, 21, 18], fill=BRANCO)
    d.point((19, 16), fill=CONTORNO)
    d.line([(13, 18), (16, 17)], fill=luz)


def marmita_trilha():
    im, d = tela()
    b, l, s = tons((214, 84, 72))
    d.rounded_rectangle([3, 13, 28, 29], 3, fill=CONTORNO)
    d.rounded_rectangle([4, 14, 27, 28], 2, fill=b)
    d.rectangle([4, 24, 27, 27], fill=s)
    d.rectangle([5, 11, 26, 17], fill=CONTORNO)
    d.rectangle([6, 12, 25, 16], fill=(250, 246, 232, 255))
    bola(d, 10, 11, 3, (246, 200, 92))
    bola(d, 17, 10, 3, (200, 70, 90))
    folha(d, 20, 13, 7, -7)
    d.polygon([(8, 20), (24, 20), (16, 27)], fill=l, outline=CONTORNO)
    d.ellipse([14, 18, 18, 22], fill=(255, 240, 200, 255), outline=CONTORNO)
    salvar(im, "marmita_trilha")


def assado_canela():
    im, d = tela()
    b, l, s = tons((190, 118, 60))
    d.ellipse([2, 21, 29, 30], fill=CONTORNO)
    d.ellipse([3, 22, 28, 29], fill=(236, 226, 208, 255))
    d.ellipse([5, 8, 26, 27], fill=CONTORNO)
    d.ellipse([6, 9, 25, 26], fill=b)
    d.pieslice([6, 9, 25, 26], 20, 160, fill=s)
    d.arc([9, 11, 22, 24], 150, 460, fill=l, width=2)
    d.arc([12, 14, 19, 21], 100, 420, fill=(255, 238, 210, 255), width=1)
    d.line([(22, 11), (28, 3)], fill=CONTORNO, width=4)
    d.line([(22, 11), (28, 3)], fill=(140, 80, 44, 255), width=2)
    folha(d, 9, 11, -6, -6)
    salvar(im, "assado_canela")


def sorvete_pico():
    im, d = tela()
    d.polygon([(8, 17), (24, 17), (16, 31)], fill=CONTORNO)
    d.polygon([(10, 18), (22, 18), (16, 29)], fill=(222, 166, 92, 255))
    for a, c in (((12, 18), (17, 27)), ((16, 18), (18, 23)), ((20, 18), (15, 27)), ((15, 18), (13, 23))):
        d.line([a, c], fill=(166, 108, 52, 255))
    bola(d, 11, 14, 5, (120, 132, 226))
    bola(d, 21, 14, 5, (236, 246, 255))
    bola(d, 16, 8, 5, (150, 226, 214))
    folha(d, 18, 5, 8, -3, (110, 204, 150))
    d.point([(14, 5), (9, 11), (19, 11)], fill=BRANCO)
    salvar(im, "sorvete_pico")


def sufle_ventos():
    im, d = tela()
    b, l, s = tons((246, 210, 120))
    d.polygon([(6, 17), (26, 17), (24, 29), (8, 29)], fill=CONTORNO)
    d.polygon([(7, 18), (25, 18), (23, 28), (9, 28)], fill=(238, 240, 250, 255))
    for x in range(9, 24, 3):
        d.line([(x, 19), (x, 27)], fill=(188, 198, 222, 255))
    for x, y, r in ((9, 13, 4), (23, 13, 4), (16, 9, 6), (16, 14, 7)):
        d.ellipse([x - r - 1, y - r - 1, x + r + 1, y + r + 1], fill=CONTORNO)
    for x, y, r in ((9, 13, 4), (23, 13, 4), (16, 9, 6), (16, 14, 7)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=b)
    d.rectangle([7, 16, 25, 18], fill=s)
    d.arc([12, 5, 20, 12], 180, 330, fill=l, width=2)
    d.arc([1, 1, 9, 7], 180, 20, fill=(200, 240, 236, 255), width=1)
    d.arc([23, 2, 31, 8], 160, 360, fill=(200, 240, 236, 255), width=1)
    salvar(im, "sufle_ventos")


def torrao_rocha():
    im, d = tela()
    b, l, s = tons((176, 146, 112))
    d.polygon([(4, 22), (8, 11), (17, 6), (26, 11), (28, 22), (22, 28), (9, 28)], fill=b, outline=CONTORNO)
    d.polygon([(8, 12), (17, 7), (20, 14), (12, 18)], fill=l)
    d.polygon([(20, 14), (26, 12), (27, 22), (22, 27), (18, 22)], fill=s)
    for x, y in ((11, 22), (15, 25), (16, 12), (22, 19), (8, 18)):
        d.rectangle([x, y, x + 1, y + 1], fill=(255, 236, 200, 255))
        d.point((x + 1, y + 1), fill=(120, 80, 48, 255))
    salvar(im, "torrao_rocha")


def _geleia(d):
    d.rectangle([11, 16, 21, 23], fill=(255, 250, 236, 255), outline=(180, 150, 120, 255))
    d.ellipse([12, 18, 15, 21], fill=(226, 64, 84, 255))
    d.ellipse([17, 18, 20, 21], fill=(92, 98, 214, 255))
    d.point([(24, 13), (24, 24), (9, 26)], fill=(255, 220, 255, 255))


# ---------------------------------------------------------------- sementes e fases das plantas

SEMENTES = {"trigo_runico": (232, 184, 72), "amora_brasa": (224, 74, 60), "mirtilo_nevoa": (92, 104, 214), "erva_cura": (92, 178, 80),
            "jabuticaba_runica": (84, 66, 120), "caja_gemeo": (240, 160, 50), "pitanga_dourada": (244, 200, 70), "estrela_fruta": (150, 110, 230)}


def semente(idp, cor):
    """Saquinho com a cor da planta e o desenho do que nasce dela."""
    im, d = tela()
    b, l, s = tons(cor)
    d.polygon([(6, 6), (26, 6), (28, 30), (4, 30)], fill=CONTORNO)
    d.polygon([(7, 7), (25, 7), (27, 29), (5, 29)], fill=(238, 222, 184, 255))
    d.rectangle([5, 25, 27, 29], fill=b)
    d.rectangle([6, 5, 26, 10], fill=CONTORNO)
    d.rectangle([7, 6, 25, 9], fill=b)
    d.rectangle([7, 6, 25, 6], fill=l)
    for x in range(9, 25, 4):
        d.point((x, 8), fill=s)
    d.point([(9, 27), (14, 28), (19, 27), (24, 28)], fill=l)
    grande = im.resize((128, 128), Image.NEAREST)
    fruto = Image.open(SAIDA / f"{idp}.png").convert("RGBA").resize((58, 58), Image.LANCZOS)
    grande.alpha_composite(fruto, (35, 42))
    grande.save(SAIDA / f"semente_{idp}.png")
    print("ok", f"semente_{idp}")


def terra(nome, molhada):
    """Canteiro de terra de 64x40 na grade, para a tela do Jardim."""
    from PIL import ImageDraw
    im = Image.new("RGBA", (64, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b, l, s = tons((96, 62, 44) if molhada else (142, 98, 66))
    m, ml, ms = tons((168, 112, 62))
    d.rounded_rectangle([0, 4, 63, 39], 4, fill=CONTORNO)
    d.rounded_rectangle([1, 5, 62, 38], 3, fill=m)
    d.rectangle([2, 5, 61, 6], fill=ml)
    d.rectangle([2, 34, 61, 37], fill=ms)
    for x in (16, 32, 48):
        d.line([(x, 34), (x, 37)], fill=CONTORNO)
    d.rounded_rectangle([5, 9, 58, 32], 2, fill=CONTORNO)
    d.rectangle([6, 10, 57, 31], fill=b)
    for y in (13, 19, 25):
        d.rectangle([7, y + 3, 56, y + 4], fill=s)
        for x in range(9 + y % 4, 56, 7):
            d.rectangle([x, y, x + 2, y], fill=l)
    if molhada:
        for x, y in ((14, 14), (30, 21), (44, 15), (24, 28), (50, 27)):
            d.rectangle([x, y, x + 1, y], fill=(150, 196, 238, 255))
    im.resize((256, 160), Image.NEAREST).save(SAIDA / f"{nome}.png")
    print("ok", nome)


def fases():
    im, d = tela()  # broto
    d.line([(16, 30), (16, 20)], fill=CONTORNO, width=3)
    d.line([(16, 30), (16, 20)], fill=CAULE, width=1)
    folha(d, 16, 21, 8, -6, (126, 204, 96))
    folha(d, 16, 21, -8, -6, (126, 204, 96))
    salvar(im, "planta_broto")
    im, d = tela()  # muda
    d.line([(16, 30), (16, 8)], fill=CONTORNO, width=3)
    d.line([(16, 30), (16, 8)], fill=CAULE, width=1)
    for y, c in ((25, 9), (18, 10), (12, 8)):
        folha(d, 16, y, c, -5, (104, 186, 84))
        folha(d, 16, y, -c, -5, (104, 186, 84))
    folha(d, 16, 10, 0.1, -8, (126, 204, 96))
    salvar(im, "planta_muda")
    im, d = tela()  # pé pronto (o fruto vai por cima, na tela)
    b, l, s = tons((74, 150, 70))
    for x, y, r in ((9, 17, 7), (23, 17, 7), (16, 11, 8), (16, 20, 9)):
        d.ellipse([x - r - 1, y - r - 1, x + r + 1, y + r + 1], fill=CONTORNO)
    for x, y, r in ((9, 17, 7), (23, 17, 7), (16, 11, 8), (16, 20, 9)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=b)
    for x, y in ((8, 13), (14, 6), (20, 9), (25, 15), (12, 17), (18, 21)):
        d.rectangle([x, y, x + 2, y], fill=l)
    for x, y in ((6, 21), (22, 22), (14, 26), (17, 14)):
        d.rectangle([x, y, x + 2, y], fill=s)
    d.rectangle([14, 28, 18, 31], fill=CONTORNO)
    d.rectangle([15, 28, 17, 31], fill=(126, 84, 50, 255))
    salvar(im, "planta_pe")


def regador():
    im, d = tela()
    b, l, s = tons((96, 160, 214))
    d.arc([14, 3, 28, 19], 180, 60, fill=CONTORNO, width=4)
    d.arc([15, 4, 27, 18], 180, 60, fill=s, width=2)
    d.polygon([(11, 19), (3, 10), (6, 8), (13, 14)], fill=b, outline=CONTORNO)
    d.polygon([(1, 11), (7, 5), (8, 7), (3, 12)], fill=l, outline=CONTORNO)
    d.rectangle([11, 12, 26, 28], fill=CONTORNO)
    d.rectangle([12, 13, 25, 27], fill=b)
    d.rectangle([13, 14, 14, 25], fill=l)
    d.rectangle([22, 13, 25, 27], fill=s)
    for x, y in ((2, 16), (5, 19), (1, 21)):
        d.rectangle([x, y, x, y + 1], fill=(150, 214, 250, 255))
    salvar(im, "regador")


def main():
    trigo_runico()
    frutinhas("amora_brasa", (222, 62, 52), ((255, 190, 70, 255), ((9, 25), (15, 20), (22, 17), (21, 25))))
    frutinhas("mirtilo_nevoa", (86, 100, 208), ((224, 232, 255, 255), ((9, 25), (15, 20), (22, 17), (21, 25))))
    estrela_fruta()
    pote("mel_inseto", (244, 170, 46), (196, 148, 92), _favo)
    leite_nuvem()
    sal_pedra()
    pimenta_fogo()
    alga_mare()
    canela_bosque()
    ramo("hortela_neve", (108, 206, 168), ((26, 10), (19, 11), (12, 8)), _geada)
    gengibre_brejo()
    anis_vento()
    cominho_rocha()
    tigela("caldo_mare", (74, 120, 200), (96, 204, 214), _alga)
    tigela("mingau_sabio", (140, 92, 200), (248, 232, 196), _mingau)
    tigela("guisado_brejo", (120, 96, 72), (122, 138, 62), _brejo)
    tigela("sopa_misteriosa", (96, 88, 118), (150, 90, 170), _sopa)
    marmita_trilha()
    assado_canela()
    sorvete_pico()
    pote("geleia_mistica", (166, 74, 190), (246, 208, 96), _geleia)
    sufle_ventos()
    torrao_rocha()
    for i, c in SEMENTES.items():
        semente(i, c)
    terra("canteiro_seco", False)
    terra("canteiro_molhado", True)
    fases()
    regador()


if __name__ == "__main__":
    main()
