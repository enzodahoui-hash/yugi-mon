#!/usr/bin/env python3
"""Molduras do Álbum de armaduras (E11): ferro, prata, ouro e arcana, para o retrato da Ficha do Mago.

Uso: python3 ferramentas/gerar_molduras_album.py   (grava jogo/arte/ui/moldura_album_<id>.png, 248x240)
Desenhadas em 62x60 e ampliadas 4x, como as do Circuito: chapa rebitada com placas de armadura nos cantos.
"""
from pathlib import Path

from PIL import Image, ImageDraw

SAIDA = Path(__file__).resolve().parent.parent / "jogo" / "arte" / "ui"
ESC = (24, 16, 36, 255)
# escuro, médio, claro, brilho, joia
CORES = {
    "ferro": ((62, 58, 74), (104, 100, 120), (150, 148, 168), (206, 206, 220), (120, 180, 230)),
    "prata": ((84, 96, 122), (142, 160, 190), (196, 212, 234), (246, 250, 255), (90, 210, 190)),
    "ouro": ((122, 72, 20), (198, 134, 38), (246, 196, 80), (255, 240, 176), (226, 62, 66)),
    "arcana": ((58, 28, 110), (112, 62, 196), (176, 122, 250), (236, 216, 255), (255, 214, 92)),
}


def moldura(nome, c):
    im = Image.new("RGBA", (62, 60), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    esc, med, cla, bri, joia = [x + (255,) for x in c]
    d.rectangle([3, 3, 58, 56], outline=ESC)
    d.rectangle([4, 4, 57, 55], outline=cla)
    d.rectangle([5, 5, 56, 54], outline=med)
    d.rectangle([6, 6, 55, 53], outline=esc)
    d.rectangle([7, 7, 54, 52], outline=ESC)
    d.line([4, 55, 57, 55], fill=med)
    d.line([57, 4, 57, 55], fill=med)
    for x in range(17, 46, 7):  # rebites
        for y in (5, 54):
            d.point((x, y), fill=bri)
            d.point((x + 1, y), fill=esc)
    for y in range(17, 46, 7):
        for x in (5, 56):
            d.point((x, y), fill=bri)
            d.point((x, y + 1), fill=esc)
    # placa de ombro em cada canto, espelhada
    p = Image.new("RGBA", (15, 15), (0, 0, 0, 0))
    q = ImageDraw.Draw(p)
    q.polygon([(0, 3), (3, 0), (14, 0), (14, 5), (9, 7), (7, 9), (5, 14), (0, 14)], fill=ESC)
    q.polygon([(1, 4), (4, 1), (13, 1), (13, 4), (8, 6), (6, 8), (4, 13), (1, 13)], fill=med)
    q.line([(1, 4), (4, 1), (13, 1)], fill=bri)
    q.line([(1, 5), (1, 13)], fill=cla)
    q.line([(13, 4), (8, 6), (6, 8), (4, 13)], fill=esc)
    q.rectangle([3, 3, 6, 6], fill=ESC)
    q.rectangle([4, 4, 5, 5], fill=joia)
    q.point((4, 4), fill=(255, 255, 255, 255))
    for x, y, fx, fy in ((0, 0, 0, 0), (47, 0, 1, 0), (0, 45, 0, 1), (47, 45, 1, 1)):
        k = p
        if fx:
            k = k.transpose(Image.FLIP_LEFT_RIGHT)
        if fy:
            k = k.transpose(Image.FLIP_TOP_BOTTOM)
        im.alpha_composite(k, (x, y))
    if nome in ("ouro", "arcana"):  # escudo no alto
        d.polygon([(25, 1), (36, 1), (36, 7), (31, 12), (30, 12), (25, 7)], fill=ESC)
        d.polygon([(26, 2), (35, 2), (35, 7), (31, 11), (30, 11), (26, 7)], fill=med)
        d.line([(26, 2), (35, 2)], fill=bri)
        d.rectangle([29, 4, 32, 7], fill=joia)
        d.point((29, 4), fill=(255, 255, 255, 255))
    if nome == "arcana":  # chamas arcanas dos lados e embaixo
        for x in (14, 20, 41, 47):
            d.polygon([(x - 1, 3), (x, 0), (x + 1, 3)], fill=cla)
        d.polygon([(26, 56), (30, 52), (31, 52), (35, 56), (31, 59), (30, 59)], fill=ESC)
        d.polygon([(28, 56), (30, 54), (31, 54), (33, 56), (31, 58), (30, 58)], fill=joia)
    im.resize((248, 240), Image.NEAREST).save(SAIDA / f"moldura_album_{nome}.png")


if __name__ == "__main__":
    for n, c in CORES.items():
        moldura(n, c)
    print(len(CORES), "molduras do álbum")
