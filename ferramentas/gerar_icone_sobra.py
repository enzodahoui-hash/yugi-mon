#!/usr/bin/env python3
"""Ícone das Sobras de fragmentos (moeda da Banca de Frutas): o cristal partido em verde.
Saída: jogo/arte/itens/fragmento_sobra.png (128x128)."""
import colorsys
import os

from PIL import Image

ITENS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "arte", "itens")

im = Image.open(os.path.join(ITENS, "fragmento_espiritual.png")).convert("RGBA")
px = im.load()
for y in range(im.height):
    for x in range(im.width):
        r, g, b, a = px[x, y]
        if a:
            _h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(0.30 + 0.06 * (1 - v), min(1, s * 1.15), v)) + (a,)
im.save(os.path.join(ITENS, "fragmento_sobra.png"))
