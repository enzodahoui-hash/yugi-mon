"""Ícones da aba Evolução e dos Duelos com Runa: coroa do melhor IV, escudo de duelo, espiral da
evolução e as runas da lua (nova, crescente, plena e duelo livre).

Pixel art original numa grade de 32x32 ampliada 4x (128 px), no mesmo estilo de gerar_icones_ficha.py.
Uso: python ferramentas/gerar_icones_evolucao.py
"""
import math

from gerar_icones_ficha import tons
from gerar_icones_rotina import CONTORNO, estrela, salvar, tela


def coroa():
    im, d = tela()
    base, luz, som = tons((246, 184, 52))
    d.polygon([(2, 9), (9, 15), (16, 4), (23, 15), (30, 9), (27, 27), (5, 27)], fill=CONTORNO)
    d.polygon([(4, 12), (9, 18), (16, 7), (23, 18), (28, 12), (26, 22), (6, 22)], fill=base)
    d.polygon([(4, 12), (9, 18), (10, 22), (6, 22)], fill=luz)
    d.polygon([(16, 7), (12, 14), (14, 22), (16, 22)], fill=luz)
    d.rectangle([6, 22, 26, 25], fill=som)
    d.line([(6, 22), (26, 22)], fill=luz)
    for x, c in ((10, (96, 184, 232, 255)), (16, (224, 65, 79, 255)), (22, (96, 184, 232, 255))):
        d.rectangle([x - 1, 23, x + 1, 24], fill=c)
    for x, y in ((2, 8), (16, 3), (30, 8)):
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=CONTORNO)
        d.point([(x, y), (x - 1, y), (x, y - 1)], fill=(255, 255, 255, 255))
        d.point([(x + 1, y), (x, y + 1)], fill=luz)
    salvar(im, "coroa_iv")


def escudo():
    im, d = tela()
    base, luz, som = tons((86, 150, 226))
    d.polygon([(16, 1), (29, 5), (28, 18), (16, 31), (4, 18), (3, 5)], fill=CONTORNO)
    d.polygon([(16, 3), (27, 6), (26, 17), (16, 29), (6, 17), (5, 6)], fill=(214, 226, 244, 255))
    d.polygon([(16, 6), (24, 8), (23, 16), (16, 25), (9, 16), (8, 8)], fill=base)
    d.polygon([(16, 6), (8, 8), (9, 16), (16, 25)], fill=luz)
    d.polygon([(16, 20), (23, 14), (23, 16), (16, 25)], fill=som)
    d.ellipse([11, 9, 21, 19], fill=(255, 246, 206, 255))  # lua
    d.ellipse([14, 8, 23, 17], fill=base)
    estrela(d, 19, 13, (255, 255, 255, 255), 2)
    salvar(im, "escudo_duelo")


def espiral():
    im, d = tela()
    base, luz, som = tons((92, 214, 150))
    pts = []
    for i in range(60):
        a = i / 60 * math.tau * 1.55 + 2.4
        r = 3 + i / 60 * 10
        pts.append((15 + math.cos(a) * r, 18 + math.sin(a) * r))
    for larg, cor in ((7, CONTORNO), (5, som), (3, base)):
        d.line(pts, fill=cor, width=larg, joint="curve")
    d.line(pts[20:48], fill=luz, width=1)
    x, y = pts[-1]
    d.polygon([(x - 8, y + 1), (x + 1, y - 9), (x + 6, y + 4)], fill=CONTORNO)
    d.polygon([(x - 5, y), (x + 1, y - 6), (x + 4, y + 2)], fill=luz)
    d.ellipse([12, 15, 18, 21], fill=CONTORNO)
    d.ellipse([13, 16, 17, 20], fill=(255, 255, 255, 255))
    estrela(d, 5, 5, (255, 226, 120, 255), 2)
    estrela(d, 27, 28, (255, 226, 120, 255), 2)
    salvar(im, "evolucao_espiral")


def _runa(nome, cor, desenhar):
    im, d = tela()
    base, luz, som = tons(cor)
    d.polygon([(10, 1), (22, 1), (30, 9), (30, 23), (22, 31), (10, 31), (2, 23), (2, 9)], fill=CONTORNO)
    d.polygon([(11, 3), (21, 3), (28, 10), (28, 22), (21, 29), (11, 29), (4, 22), (4, 10)], fill=(96, 92, 122, 255))
    d.polygon([(11, 3), (21, 3), (4, 20), (4, 10)], fill=(132, 128, 162, 255))
    d.polygon([(28, 14), (28, 22), (21, 29), (13, 29)], fill=(68, 64, 92, 255))
    d.ellipse([7, 7, 25, 25], fill=(30, 24, 54, 255))
    desenhar(d, base, luz, som)
    for x, y in ((16, 4), (16, 28), (5, 16), (27, 16)):
        d.point((x, y), fill=luz)
    salvar(im, nome)


def nova(d, base, luz, som):
    d.ellipse([9, 9, 23, 23], outline=luz, width=1)
    d.ellipse([10, 10, 22, 22], fill=(46, 40, 78, 255))
    d.arc([10, 10, 22, 22], 100, 200, fill=base, width=2)
    estrela(d, 19, 13, luz, 2)


def crescente(d, base, luz, som):
    d.ellipse([9, 9, 23, 23], fill=base)
    d.arc([9, 9, 23, 23], 110, 250, fill=luz, width=2)
    d.ellipse([13, 8, 25, 20], fill=(30, 24, 54, 255))
    estrela(d, 20, 13, luz, 2)


def plena(d, base, luz, som):
    d.ellipse([8, 8, 24, 24], fill=som)
    d.ellipse([9, 9, 23, 23], fill=base)
    d.ellipse([10, 10, 18, 18], fill=luz)
    d.ellipse([17, 15, 20, 18], fill=som)
    d.ellipse([12, 18, 14, 20], fill=som)
    d.ellipse([18, 11, 19, 12], fill=som)


def livre(d, base, luz, som):
    d.ellipse([12, 12, 20, 20], fill=base)
    for i in range(8):
        a = i * math.tau / 8
        d.line([(16 + math.cos(a) * 5, 16 + math.sin(a) * 5), (16 + math.cos(a) * 8, 16 + math.sin(a) * 8)], fill=luz, width=2 if i % 2 == 0 else 1)
    d.ellipse([13, 13, 17, 17], fill=luz)


if __name__ == "__main__":
    coroa()
    escudo()
    espiral()
    _runa("runa_nova", (150, 140, 232), nova)
    _runa("runa_crescente", (120, 200, 255), crescente)
    _runa("runa_plena", (255, 214, 96), plena)
    _runa("runa_livre", (255, 132, 74), livre)
