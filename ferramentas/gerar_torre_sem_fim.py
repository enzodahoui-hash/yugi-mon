#!/usr/bin/env python3
"""Arte da Torre sem Fim e dos marcos (F8): ícone, estandarte da casa e os dois trajes dos níveis 65 e 75, tingidos dos
trajes do Dragão e Celeste que o dono já aprovou (pele, cabelo e olhos não mudam). Uso: python3 ferramentas/gerar_torre_sem_fim.py"""
import colorsys
from pathlib import Path

import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent / "jogo"
ESC = (22, 16, 38, 255)
P1, P2, P3 = (92, 78, 140, 255), (124, 108, 180, 255), (64, 52, 104, 255)
LUZ, OURO = (255, 226, 130, 255), (242, 193, 78, 255)


def torre(d, x, y0, y1, meia):
    """Torre que afina para cima e some numa nuvem de estrelas."""
    h = y1 - y0
    for y in range(y0, y1):
        w = meia - round((y1 - y) / h * (meia * 0.45))
        d.line([(x - w - 1, y), (x + w, y)], fill=ESC)
        d.line([(x - w, y), (x + w - 1, y)], fill=P1)
        d.line([(x - w, y), (x - w // 2, y)], fill=P2)
        d.line([(x + w // 2, y), (x + w - 1, y)], fill=P3)
        if (y1 - y) % 6 == 0:
            d.line([(x - w - 1, y), (x + w, y)], fill=OURO)


def icone():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    torre(d, 16, 4, 29, 8)
    for y in (9, 15, 21, 26):
        d.rectangle([15, y - 1, 16, y + 1], fill=LUZ)
    d.rectangle([5, 29, 26, 30], fill=ESC)
    d.rectangle([6, 29, 25, 29], fill=P3)
    for px, py in ((5, 6), (26, 9), (3, 15), (28, 18), (22, 2), (10, 1)):
        d.point([(px, py)], fill=LUZ)
    d.polygon([(16, 0), (18, 3), (16, 5), (14, 3)], fill=LUZ, outline=ESC)
    im.resize((128, 128), Image.NEAREST).save(RAIZ / "arte/itens/torre_sem_fim.png")


def estandarte():
    im = Image.new("RGBA", (20, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 1, 19, 3], fill=ESC)
    d.line([(1, 2), (18, 2)], fill=(214, 166, 74, 255))
    d.polygon([(2, 4), (17, 4), (17, 30), (10, 26), (9, 26), (2, 30)], fill=ESC)
    d.polygon([(3, 4), (16, 4), (16, 28), (10, 25), (9, 25), (3, 28)], fill=(38, 34, 84, 255))
    d.rectangle([3, 4, 4, 27], fill=(58, 52, 120, 255))
    torre(d, 10, 8, 22, 4)
    for y in (12, 17):
        d.rectangle([9, y, 10, y + 1], fill=LUZ)
    for p in ((5, 8), (14, 7), (15, 14), (5, 16), (14, 20)):
        d.point([p], fill=LUZ)
    d.point([(9, 6), (10, 6)], fill=LUZ)
    im.save(RAIZ / "arte/mapa/obj_int_torre_estandarte.png")


def tingir(origem, destino, fn):
    for g in ("menino", "menina"):
        base = RAIZ / "arte/mapa" / ("traje_%s_%s" % (origem, g))
        im = np.array(Image.open(str(base) + ".png").convert("RGBA"))
        pele_im = Image.open(str(base) + "_pele.png").convert("L")
        pele = np.array(pele_im) > 40
        perto = ndimage.uniform_filter(pele.astype(float), 5)
        sai = im.copy()
        for y, x in zip(*np.nonzero((im[..., 3] > 40) & ~pele & (perto < 0.42))):  # perto da pele do rosto ficam os olhos
            h, s, v = colorsys.rgb_to_hsv(*(im[y, x, :3] / 255.0))
            r = fn(h, s, v)
            if r:
                sai[y, x, :3] = [int(255 * min(1.0, max(0.0, q))) for q in colorsys.hsv_to_rgb(*r)]
        nome = RAIZ / "arte/mapa" / ("traje_%s_%s" % (destino, g))
        Image.fromarray(sai, "RGBA").save(str(nome) + ".png")
        pele_im.save(str(nome) + "_pele.png")


def abissal(h, s, v):
    if (h > 0.93 or h < 0.03) and s > 0.5 and v > 0.18:  # escamas vermelhas viram azul do fundo do mar
        return 0.53 + (v * 0.04), min(1.0, s * 0.95), min(1.0, v * 1.12)
    return None


def noite(h, s, v):
    if 0.09 < h < 0.2 and s > 0.14:  # auréola e fivelas
        return None
    if s < 0.3 and v > 0.45:  # armadura e penas claras: azul da noite, com o brilho prateado
        return 0.66, 0.62 - 0.35 * max(0.0, v - 0.85) / 0.15, 0.22 + 0.55 * (v - 0.45) / 0.55
    if 0.42 < h < 0.62 and s >= 0.3 and v > 0.4:  # ciano das asas: ouro das estrelas
        return 0.12, min(1.0, s * 1.2), min(1.0, v * 1.02)
    return None


if __name__ == "__main__":
    icone()
    estandarte()
    tingir("dragao", "marco_abissal", abissal)
    tingir("celeste", "marco_noite", noite)
    print("Torre sem Fim: ícone, estandarte e 2 trajes")
