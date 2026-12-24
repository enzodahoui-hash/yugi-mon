#!/usr/bin/env python3
"""Ícone do Desafio do Mês: torre de pedra com três andares e uma estrela no topo (pixel art 64x64 ampliada 2x).
Uso, a partir da raiz: python3 ferramentas/gerar_icone_desafio.py"""
import math, os
from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "itens", "desafio_mes.png")
LINHA, ESC, MED, CLA = "#1d1430", "#4a3b7a", "#6d5bb0", "#9a88dd"
OURO, OURO_C, OURO_E = "#f5bd3a", "#ffe58a", "#b8741c"

im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
d = ImageDraw.Draw(im)


def andar(x0, x1, y0, y1):
    d.rectangle([x0 - 1, y0 - 1, x1 + 1, y1 + 1], fill=LINHA)
    d.rectangle([x0, y0, x1, y1], fill=MED)
    d.rectangle([x0, y0, x0 + 3, y1], fill=CLA)
    d.rectangle([x1 - 4, y0, x1, y1], fill=ESC)
    for i, y in enumerate(range(y0 + 4, y1, 5)):  # juntas das pedras
        d.line([x0 + 4, y, x1 - 5, y], fill=ESC)
        for x in range(x0 + 8 + 4 * (i % 2), x1 - 5, 9):
            d.line([x, y - 4, x, y], fill=ESC)


def ameias(x0, x1, y):
    d.rectangle([x0 - 1, y - 1, x1 + 1, y + 4], fill=LINHA)
    d.rectangle([x0, y, x1, y + 3], fill=OURO)
    d.line([x0, y, x1, y], fill=OURO_C)
    d.line([x0, y + 3, x1, y + 3], fill=OURO_E)


andar(12, 51, 46, 61); ameias(9, 54, 43)
andar(17, 46, 31, 42); ameias(14, 49, 28)
andar(22, 41, 20, 27); ameias(20, 43, 17)
d.rectangle([26, 49, 37, 61], fill=LINHA); d.ellipse([26, 45, 37, 55], fill=LINHA)  # porta acesa
d.rectangle([28, 51, 35, 61], fill="#ff9a4a"); d.ellipse([28, 47, 35, 55], fill="#ff9a4a"); d.rectangle([30, 53, 33, 61], fill=OURO_C)
for x in (22, 38):
    d.rectangle([x, 34, x + 3, 39], fill=LINHA); d.rectangle([x + 1, 35, x + 2, 38], fill=OURO_C)


def estrela(cx, cy, r, cor):
    d.polygon([(cx + math.sin(i * math.pi / 5) * (r if i % 2 == 0 else r * .46), cy - math.cos(i * math.pi / 5) * (r if i % 2 == 0 else r * .46)) for i in range(10)], fill=cor)


estrela(32, 10, 11, LINHA); estrela(32, 10, 9, OURO); estrela(31.4, 9.2, 5, OURO_C)
im.resize((128, 128), Image.NEAREST).save(RAIZ, optimize=True)
print("arte/itens/desafio_mes.png")
