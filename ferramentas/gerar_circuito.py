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


def estandarte(v, i):
    """Pano da divisão com o emblema, para a parede da casa (tamanho dos outros estandartes)."""
    im = Image.new("RGBA", (20, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    h = v["cor"]
    d.rectangle([0, 1, 19, 3], fill=ESC)
    d.line([(1, 2), (18, 2)], fill=(214, 166, 74, 255))
    d.polygon([(2, 4), (17, 4), (17, 28), (10, 33), (9, 33), (2, 28)], fill=ESC)
    d.polygon([(3, 4), (16, 4), (16, 27), (10, 32), (9, 32), (3, 27)], fill=cor(h, 0.5))
    d.rectangle([3, 4, 4, 27], fill=cor(h, 0.72))
    d.rectangle([15, 4, 16, 27], fill=cor(h, 0.36))
    d.line([(4, 25), (9, 29), (10, 29), (15, 25)], fill=(255, 210, 74, 255) if i >= 4 else cor(h, 1.0, 0.3))
    em = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    simbolo(ImageDraw.Draw(em), v["id"], h)
    d2 = em.crop((10, 9, 22, 23))  # só o símbolo: o escudo inteiro não cabe no pano
    im.alpha_composite(d2, (4, 8))
    im.save(RAIZ / "arte" / "mapa" / ("obj_int_circuito_estandarte_%s.png" % v["id"]))


def moldura(v, i):
    """Moldura do retrato na Ficha: aro e cantos na cor da divisão, com mais enfeite nas mais altas. 62x60, ampliada."""
    im = Image.new("RGBA", (62, 60), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    h = v["cor"]
    for k, c in enumerate((ESC, cor(h, 1.0, 0.35), cor(h, 0.8), ESC)):
        d.rectangle([3 + k, 3 + k, 58 - k, 56 - k], outline=c)
    for x, y in ((0, 0), (52, 0), (0, 50), (52, 50)):
        d.rectangle([x, y, x + 9, y + 9], fill=ESC)
        d.rectangle([x + 1, y + 1, x + 8, y + 8], fill=cor(h, 0.6))
        d.polygon([(x + 4, y + 2), (x + 5, y + 2), (x + 7, y + 4), (x + 7, y + 5), (x + 5, y + 7), (x + 4, y + 7), (x + 2, y + 5), (x + 2, y + 4)],
                  fill=(255, 224, 110, 255) if i >= 5 else cor(h, 1.0, 0.7))
    if i >= 4:  # joia no alto
        d.polygon([(26, 4), (30, 0), (31, 0), (35, 4), (31, 8), (30, 8)], fill=ESC)
        d.polygon([(27, 4), (30, 1), (31, 1), (34, 4), (31, 7), (30, 7)], fill=cor(h, 1.0, 0.45))
    if i >= 6:  # raios do Eclipse
        for x in (12, 19, 42, 49):
            d.polygon([(x - 1, 3), (x, 0), (x + 1, 3)], fill=(255, 210, 74, 255))
    im.resize((248, 240), Image.NEAREST).save(RAIZ / "arte" / "ui" / ("moldura_circuito_%s.png" % v["id"]))


# metal e pano (matiz, saturação, brilho) dos trajes das 3 divisões mais altas
TINTA = {"cristal": ((0.48, 0.45, 1.0), (0.60, 0.62, 0.95)), "estrela": ((0.13, 0.10, 1.05), (0.63, 0.78, 0.85)), "eclipse": ((0.78, 0.50, 0.55), (0.94, 0.75, 1.0))}


def traje(id_, genero):
    """Tinge o traje de Campeão do Torneio: a mesma pessoa e a mesma armadura, em outras cores. Pele, cabelo e olhos não mudam."""
    import colorsys
    import numpy as np
    from scipy import ndimage
    base = RAIZ / "arte" / "mapa" / ("traje_campeao_torneio_%s" % genero)
    im = np.array(Image.open(str(base) + ".png").convert("RGBA"))
    pele_im = Image.open(str(base) + "_pele.png").convert("L")
    pele = np.array(pele_im) > 40
    hsv = np.array([colorsys.rgb_to_hsv(*(p / 255.0)) for p in im[..., :3].reshape(-1, 3)]).reshape(im.shape[0], im.shape[1], 3)
    vivo = (im[..., 3] > 40) & ~pele & (hsv[..., 2] > 0.3)
    metal = vivo & (hsv[..., 0] > 0.075) & (hsv[..., 0] < 0.19) & (((hsv[..., 1] > 0.45) & (hsv[..., 2] > 0.42)) | ((hsv[..., 1] > 0.12) & (hsv[..., 2] > 0.85)))
    pano = vivo & ((hsv[..., 0] > 0.88) | (hsv[..., 0] < 0.02)) & (hsv[..., 1] > 0.4)
    perto = ndimage.uniform_filter(pele.astype(float), 7)
    lab, n = ndimage.label(metal, np.ones((3, 3)))
    for k in range(1, n + 1):  # olhos dourados: manchas pequenas cercadas de pele
        c = lab == k
        if (c.sum() < 26 and perto[c].mean() > 0.3) or (c.sum() < 9 and perto[c].mean() > 0.1):
            metal[c] = False
    sai = im.copy()
    for masc, (h, s, b) in ((metal, TINTA[id_][0]), (pano, TINTA[id_][1])):
        for y, x in zip(*np.nonzero(masc)):
            v = min(1.0, hsv[y, x, 2] * b)
            sai[y, x, :3] = [int(255 * q) for q in colorsys.hsv_to_rgb(h, min(1.0, s * (1.25 - 0.5 * hsv[y, x, 2])), v)]
    nome = RAIZ / "arte" / "mapa" / ("traje_circuito_%s_%s" % (id_, genero))
    Image.fromarray(sai, "RGBA").save(str(nome) + ".png")
    pele_im.save(str(nome) + "_pele.png")


def main():
    ds = json.loads((RAIZ / "data" / "circuito.json").read_text(encoding="utf-8"))["divisoes"]
    for i, v in enumerate(ds):
        im, d = escudo(v["cor"], i)
        simbolo(d, v["id"], v["cor"])
        im.resize((128, 128), Image.NEAREST).save(RAIZ / "arte" / "itens" / ("circuito_%s.png" % v["id"]))
        estandarte(v, i)
        if "moldura" in v["premios"]:
            moldura(v, i)
        if "traje" in v["premios"]:
            for g in ("menino", "menina"):
                traje(v["id"], g)
    print(len(ds), "divisões: emblemas, estandartes, molduras e trajes")


if __name__ == "__main__":
    main()
