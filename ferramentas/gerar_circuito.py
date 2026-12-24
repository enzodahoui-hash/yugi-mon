#!/usr/bin/env python3
"""Emblemas das 7 divisões do Circuito dos Magos (jogo/arte/itens/circuito_<id>.png), desenhados em 32x32 e
ampliados 4x. As cores vêm de jogo/data/circuito.json."""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent / "jogo"
ESC = (26, 18, 40, 255)


def cor(h, f=1.0, claro=0.0):
    c = [int(h[i:i + 2], 16) for i in (1, 3, 5)]
    return tuple(int(min(255, x * f + (255 - x * f) * claro)) for x in c) + (255,)


def escudo(h, nivel):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if nivel >= 3:  # asas a partir do Grimório
        for lado in (0, 1):
            for k in range(min(4, nivel - 1)):
                y = 8 + k * 3
                x0, x1 = (0 + k, 8) if lado == 0 else (23, 31 - k)
                d.rectangle([x0, y, x1, y + 2], fill=cor(h, 0.95 - k * 0.12, 0.35), outline=ESC)
    corpo = [(6, 5), (25, 5), (25, 18), (22, 23), (16, 28), (15, 28), (9, 23), (6, 18)]
    d.polygon(corpo, fill=ESC)
    dentro = [(8, 7), (23, 7), (23, 17), (20, 22), (16, 25), (15, 25), (11, 22), (8, 17)]
    d.polygon(dentro, fill=cor(h, 0.95))
    d.polygon([(10, 9), (21, 9), (21, 16), (19, 20), (16, 23), (15, 23), (12, 20), (10, 16)], fill=cor(h, 0.36))
    d.line([(8, 7), (23, 7)], fill=cor(h, 1.0, 0.6))
    d.line([(8, 7), (8, 16)], fill=cor(h, 1.0, 0.4))
    if nivel >= 5:  # coroa nas duas mais altas
        d.polygon([(10, 5), (10, 0), (13, 3), (15, 0), (16, 0), (18, 3), (21, 0), (21, 5)], fill=(255, 210, 74, 255), outline=ESC)
    return im, d


def simbolo(d, qual, h):
    c, l = cor(h, 1.0, 0.15), cor(h, 1.0, 0.75)
    if qual == "vela":
        d.rectangle([14, 15, 17, 21], fill=(244, 236, 214, 255))
        d.rectangle([14, 15, 14, 21], fill=(206, 190, 160, 255))
        d.polygon([(15, 9), (16, 9), (18, 13), (16, 14), (15, 14), (13, 13)], fill=(255, 190, 70, 255))
        d.rectangle([15, 12, 16, 13], fill=(255, 246, 200, 255))
    elif qual == "lanterna":
        d.rectangle([13, 11, 18, 12], fill=c)
        d.rectangle([12, 13, 19, 19], fill=c)
        d.rectangle([14, 14, 17, 18], fill=(255, 232, 140, 255))
        d.rectangle([13, 20, 18, 20], fill=c)
        d.point([(15, 10), (16, 10)], fill=l)
    elif qual == "runa":
        for p in ([(15, 10), (15, 21)], [(16, 10), (16, 21)], [(16, 11), (19, 14)], [(19, 14), (16, 16)], [(12, 18), (15, 15)]):
            d.line(p, fill=l)
    elif qual == "grimorio":
        d.rectangle([11, 11, 20, 20], fill=c)
        d.rectangle([12, 12, 19, 19], fill=(248, 240, 220, 255))
        d.rectangle([15, 11, 16, 20], fill=cor(h, 0.6))
        for y in (13, 15, 17):
            d.line([(13, y), (14, y)], fill=cor(h, 0.6))
            d.line([(17, y), (18, y)], fill=cor(h, 0.6))
    elif qual == "cristal":
        d.polygon([(15, 9), (16, 9), (20, 14), (16, 22), (15, 22), (11, 14)], fill=c)
        d.polygon([(15, 9), (15, 21), (11, 14)], fill=l)
        d.line([(11, 14), (20, 14)], fill=cor(h, 0.7))
    elif qual == "estrela":
        pts = []
        for i in range(10):
            r = 6.6 if i % 2 == 0 else 2.8
            a = -math.pi / 2 + i * math.pi / 5
            pts.append((15.5 + r * math.cos(a), 15.8 + r * math.sin(a)))
        d.polygon(pts, fill=(255, 224, 110, 255))
        d.rectangle([15, 13, 16, 16], fill=(255, 250, 220, 255))
    else:  # eclipse
        d.ellipse([10, 10, 21, 21], fill=(255, 214, 120, 255))
        d.ellipse([11, 11, 20, 20], fill=c)
        d.ellipse([12, 12, 19, 19], fill=(20, 8, 24, 255))
        d.point([(19, 11), (20, 12)], fill=(255, 255, 255, 255))


def main():
    ds = json.loads((RAIZ / "data" / "circuito.json").read_text(encoding="utf-8"))["divisoes"]
    for i, v in enumerate(ds):
        im, d = escudo(v["cor"], i)
        simbolo(d, v["id"], v["cor"])
        im.resize((128, 128), Image.NEAREST).save(RAIZ / "arte" / "itens" / ("circuito_%s.png" % v["id"]))
    print(len(ds), "emblemas")


if __name__ == "__main__":
    main()
