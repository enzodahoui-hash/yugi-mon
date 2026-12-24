#!/usr/bin/env python3
"""Ícone do Selo de Diamante: o molde do Selo de Ouro em metal claro, com um diamante lapidado no meio.
Saída: jogo/arte/itens/selo_diamante.png (128x128)."""
import colorsys
import os

from PIL import Image, ImageDraw

ITENS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "arte", "itens")
E = 4  # desenha maior e reduz


def rampa(v):
    """Do contorno azul-escuro ao branco gelado."""
    pts = [(0.0, (14, 30, 62)), (0.3, (34, 92, 150)), (0.55, (76, 178, 222)), (0.78, (160, 232, 250)), (1.0, (245, 255, 255))]
    for (a, ca), (b, cb) in zip(pts, pts[1:]):
        if v <= b:
            f = (v - a) / (b - a)
            return tuple(round(x + (y - x) * f) for x, y in zip(ca, cb))
    return pts[-1][1]


def main():
    im = Image.open(os.path.join(ITENS, "selo_ouro.png")).convert("RGBA")
    px = im.load()
    xs, ys = [], []
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if (h > 0.92 or h < 0.03) and s > 0.55 and v > 0.4:
                xs.append(x)
                ys.append(y)
            luz = (0.35 * r + 0.55 * g + 0.10 * b) / 255
            px[x, y] = rampa(min(1.0, (luz * 1.08) ** 1.55)) + (a,)
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    g = im.resize((im.width * E, im.height * E), Image.LANCZOS)
    d = ImageDraw.Draw(g)
    P = lambda x, y: ((cx + x) * E, (cy + y) * E)
    borda = (16, 34, 74, 255)
    # diamante visto de lado: mesa, coroa e ponta
    fora = [P(-13, -13), P(13, -13), P(22, -3), P(0, 23), P(-22, -3)]
    d.polygon([P(x * 1.0, y) for x, y in [(-15, -16), (15, -16), (26, -3), (0, 28), (-26, -3)]], fill=borda)
    d.polygon(fora, fill=(120, 214, 246, 255))
    for pts, cor in [([(-13, -13), (-22, -3), (-9, -3)], (176, 240, 255)), ([(-13, -13), (-9, -3), (0, -13)], (232, 253, 255)),
                     ([(0, -13), (-9, -3), (9, -3)], (255, 255, 255)), ([(0, -13), (9, -3), (13, -13)], (190, 244, 255)),
                     ([(13, -13), (9, -3), (22, -3)], (112, 200, 240)), ([(-22, -3), (-9, -3), (0, 23)], (130, 222, 250)),
                     ([(-9, -3), (9, -3), (0, 23)], (208, 248, 255)), ([(9, -3), (22, -3), (0, 23)], (66, 156, 214))]:
        d.polygon([P(*p) for p in pts], fill=cor + (255,))
    for (x, y, t) in [(cx - 30, cy - 34, 11), (cx + 33, cy + 25, 8), (cx + 9, cy - 8, 6)]:
        d.polygon([(x * E, (y - t) * E), ((x + t * .2) * E, (y - t * .2) * E), ((x + t) * E, y * E), ((x + t * .2) * E, (y + t * .2) * E),
                   (x * E, (y + t) * E), ((x - t * .2) * E, (y + t * .2) * E), ((x - t) * E, y * E), ((x - t * .2) * E, (y - t * .2) * E)],
                  fill=(255, 255, 255, 255))
    g.resize(im.size, Image.LANCZOS).save(os.path.join(ITENS, "selo_diamante.png"))


if __name__ == "__main__":
    main()
