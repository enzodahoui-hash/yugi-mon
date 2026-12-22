"""Ícones da Ficha do Mago: os 7 atributos, as 4 medalhas, a conquista secreta e o botão da ficha.

Pixel art original desenhada numa grade de 32x32 e ampliada 4x (128 px), no estilo dos ícones de
item: contorno escuro, 2 a 3 tons por cor, brilho no canto.
Uso: python ferramentas/gerar_icones_ficha.py
"""
import math

from gerar_icones_rotina import CONTORNO, estrela, salvar, tela


def tons(cor):
    r, g, b = cor
    return ((r, g, b, 255), tuple(min(255, int(c + (255 - c) * 0.45)) for c in cor) + (255,),
            tuple(int(c * 0.62) for c in cor) + (255,))


def percepcao():
    im, d = tela()
    base, luz, som = tons((96, 184, 232))
    d.polygon([(2, 16), (8, 9), (16, 6), (24, 9), (30, 16), (24, 23), (16, 26), (8, 23)], fill=CONTORNO)
    d.polygon([(4, 16), (9, 10), (16, 8), (23, 10), (28, 16), (23, 22), (16, 24), (9, 22)], fill=(238, 246, 255, 255))
    d.polygon([(6, 18), (9, 22), (16, 24), (23, 22), (26, 18), (16, 21)], fill=(190, 208, 232, 255))
    d.ellipse([10, 10, 22, 22], fill=CONTORNO)
    d.ellipse([11, 11, 21, 21], fill=base)
    d.pieslice([11, 11, 21, 21], 20, 160, fill=luz)
    d.ellipse([14, 14, 18, 18], fill=CONTORNO)
    d.rectangle([13, 12, 14, 13], fill=(255, 255, 255, 255))
    for x, y in ((4, 6), (16, 2), (28, 6)):
        d.line([(x, y), (16 + (x - 16) * 0.8, y + 2)], fill=som, width=1)
    salvar(im, "atr_percepcao")


def arcano():
    im, d = tela()
    base, luz, som = tons((86, 124, 240))
    d.polygon([(16, 1), (25, 13), (25, 21), (16, 31), (7, 21), (7, 13)], fill=CONTORNO)
    d.polygon([(16, 3), (23, 13), (16, 16), (9, 13)], fill=luz)
    d.polygon([(9, 14), (16, 17), (16, 28), (9, 20)], fill=base)
    d.polygon([(23, 14), (16, 17), (16, 28), (23, 20)], fill=som)
    d.line([(16, 4), (12, 12)], fill=(255, 255, 255, 255))
    estrela(d, 4, 7, (200, 220, 255, 255), 2)
    estrela(d, 28, 25, (200, 220, 255, 255), 2)
    salvar(im, "atr_arcano")


def sabedoria():
    im, d = tela()
    base, luz, som = tons((150, 92, 220))
    d.polygon([(2, 8), (15, 6), (16, 8), (17, 6), (30, 8), (30, 26), (17, 25), (16, 27), (15, 25), (2, 26)], fill=CONTORNO)
    d.polygon([(3, 23), (15, 23), (16, 25), (17, 23), (29, 23), (29, 25), (17, 24), (16, 26), (15, 24), (3, 25)], fill=som)
    d.polygon([(4, 9), (15, 8), (15, 23), (4, 23)], fill=(248, 238, 214, 255))
    d.polygon([(28, 9), (17, 8), (17, 23), (28, 23)], fill=(232, 218, 188, 255))
    for i in range(4):
        d.line([(6, 12 + i * 3), (13, 11 + i * 3)], fill=(176, 156, 122, 255))
    estrela(d, 22, 15, base, 4)
    estrela(d, 22, 15, luz, 2)
    d.rectangle([24, 4, 26, 11], fill=CONTORNO)
    d.rectangle([25, 5, 25, 12], fill=(224, 65, 79, 255))
    salvar(im, "atr_sabedoria")


def _coracao(d, cx, cy, s, cor):
    d.ellipse([cx - 2 * s, cy - s, cx, cy + s], fill=cor)
    d.ellipse([cx, cy - s, cx + 2 * s, cy + s], fill=cor)
    d.polygon([(cx - 2 * s, cy + s * 0.35), (cx + 2 * s, cy + s * 0.35), (cx, cy + 2.6 * s)], fill=cor)


def vinculo():
    im, d = tela()
    base, luz, som = tons((236, 92, 142))
    _coracao(d, 16, 11, 7, CONTORNO)
    _coracao(d, 16, 11, 6, som)
    _coracao(d, 16, 10, 5.4, base)
    d.ellipse([7, 7, 11, 10], fill=luz)
    # pegada de criatura dentro do coração
    d.ellipse([12, 14, 20, 20], fill=(255, 240, 246, 255))
    for x, y in ((11, 11), (15, 9), (19, 11)):
        d.ellipse([x, y, x + 2, y + 3], fill=(255, 240, 246, 255))
    salvar(im, "atr_vinculo")


def vigor():
    im, d = tela()
    base, luz, som = tons((236, 132, 48))
    # bota com asa
    d.polygon([(10, 4), (20, 4), (20, 18), (28, 21), (29, 28), (8, 28), (8, 18)], fill=CONTORNO)
    d.polygon([(11, 6), (18, 6), (18, 19), (26, 22), (27, 24), (10, 24), (10, 18)], fill=base)
    d.rectangle([10, 5, 19, 8], fill=luz)
    d.rectangle([9, 25, 28, 27], fill=som)
    d.line([(13, 10), (13, 21)], fill=luz)
    d.polygon([(10, 11), (1, 7), (3, 11), (1, 12), (4, 15), (3, 17), (10, 17)], fill=CONTORNO)
    d.polygon([(10, 12), (4, 9), (5, 12), (4, 13), (6, 15), (10, 16)], fill=(245, 248, 255, 255))
    salvar(im, "atr_vigor")


def fortuna():
    im, d = tela()
    base, luz, som = tons((86, 190, 92))
    d.line([(17, 17), (21, 29)], fill=CONTORNO, width=4)
    d.line([(17, 17), (21, 28)], fill=som, width=2)
    for cx, cy in ((10, 9), (22, 9), (10, 20), (22, 19)):
        d.ellipse([cx - 7, cy - 6, cx + 7, cy + 6], fill=CONTORNO)
    for cx, cy in ((10, 9), (22, 9), (10, 20), (22, 19)):
        d.ellipse([cx - 6, cy - 5, cx + 6, cy + 5], fill=base)
        d.ellipse([cx - 4, cy - 4, cx + 1, cy], fill=luz)
    d.ellipse([13, 11, 19, 17], fill=(255, 214, 72, 255))
    d.rectangle([15, 12, 16, 13], fill=(255, 248, 200, 255))
    salvar(im, "atr_fortuna")


def lideranca():
    im, d = tela()
    base, luz, som = tons((244, 190, 52))
    d.polygon([(3, 10), (10, 15), (16, 4), (22, 15), (29, 10), (27, 27), (5, 27)], fill=CONTORNO)
    d.polygon([(5, 13), (10, 18), (16, 8), (22, 18), (27, 13), (25, 22), (7, 22)], fill=base)
    d.polygon([(16, 8), (22, 18), (27, 13), (25, 22), (16, 22)], fill=som)
    d.polygon([(16, 8), (18, 13), (16, 20), (12, 18)], fill=luz)
    d.rectangle([7, 23, 25, 25], fill=luz)
    for x, cor in ((10, (224, 65, 79, 255)), (15, (86, 160, 240, 255)), (20, (86, 200, 110, 255))):
        d.rectangle([x, 23, x + 2, 25], fill=cor)
    for x, y in ((3, 9), (16, 4), (29, 9)):
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=CONTORNO)
        d.point([(x, y), (x - 1, y), (x, y - 1)], fill=luz)
    salvar(im, "atr_lideranca")


def medalha(nome, cor, fita, pontas):
    im, d = tela()
    base, luz, som = tons(cor)
    fb, fl, fs = tons(fita)
    d.polygon([(6, 1), (14, 1), (18, 13), (12, 15)], fill=CONTORNO)
    d.polygon([(26, 1), (18, 1), (14, 13), (20, 15)], fill=CONTORNO)
    d.polygon([(8, 2), (13, 2), (16, 12), (13, 13)], fill=fb)
    d.polygon([(24, 2), (19, 2), (16, 12), (19, 13)], fill=fs)
    cx, cy = 16, 20
    pts = []
    for i in range(pontas * 2):  # borda serrilhada (mais pontas = mais nobre)
        r = 11 if i % 2 == 0 else 9.4
        a = math.pi * i / pontas - math.pi / 2
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=CONTORNO)
    d.ellipse([7, 11, 25, 29], fill=som)
    d.ellipse([8, 11, 24, 27], fill=base)
    d.arc([9, 12, 23, 26], 180, 300, fill=luz, width=2)
    # estrela de 4 pontas no meio
    d.polygon([(16, 13), (18, 18), (23, 20), (18, 22), (16, 27), (14, 22), (9, 20), (14, 18)], fill=som)
    d.polygon([(16, 14), (17, 19), (21, 20), (17, 21), (16, 25), (15, 21), (11, 20), (15, 19)], fill=luz)
    d.point((16, 19), fill=(255, 255, 255, 255))
    salvar(im, "medalha_" + nome)


def secreta():
    im, d = tela()
    d.ellipse([3, 3, 28, 28], fill=CONTORNO)
    d.ellipse([4, 4, 27, 27], fill=(78, 58, 116, 255))
    d.ellipse([6, 5, 25, 24], fill=(104, 80, 150, 255))
    cor = (232, 220, 255, 255)
    for x0, y0, x1, y1 in ((12, 9, 19, 10), (11, 10, 13, 13), (18, 10, 20, 14), (16, 14, 18, 16), (15, 16, 17, 19), (15, 21, 17, 23)):
        d.rectangle([x0, y0, x1, y1], fill=cor)
    salvar(im, "atr_secreta")


def ficha():
    im, d = tela()
    # chapéu de mago sobre um pergaminho
    d.rectangle([5, 12, 27, 30], fill=CONTORNO)
    d.rectangle([6, 13, 26, 29], fill=(244, 232, 205, 255))
    d.rectangle([6, 27, 26, 29], fill=(222, 204, 170, 255))
    for i, w in enumerate((10, 14, 8)):
        d.rectangle([9, 20 + i * 3, 9 + w, 20 + i * 3], fill=(176, 150, 110, 255))
    d.polygon([(16, 0), (24, 13), (29, 15), (27, 18), (4, 18), (2, 15), (8, 13)], fill=CONTORNO)
    d.polygon([(16, 2), (22, 13), (10, 13)], fill=(124, 72, 214, 255))
    d.polygon([(16, 2), (18, 8), (14, 13), (10, 13)], fill=(160, 116, 240, 255))
    d.rectangle([4, 15, 27, 16], fill=(96, 52, 176, 255))
    d.rectangle([9, 12, 23, 14], fill=(250, 206, 72, 255))
    estrela(d, 17, 8, (255, 238, 160, 255), 1)
    salvar(im, "ficha_mago")


if __name__ == "__main__":
    percepcao(); arcano(); sabedoria(); vinculo(); vigor(); fortuna(); lideranca()
    medalha("bronze", (206, 134, 74), (120, 72, 200), 8)
    medalha("prata", (184, 198, 220), (70, 130, 220), 10)
    medalha("ouro", (250, 198, 56), (214, 62, 72), 12)
    medalha("platina", (128, 232, 246), (250, 206, 72), 16)
    secreta(); ficha()
