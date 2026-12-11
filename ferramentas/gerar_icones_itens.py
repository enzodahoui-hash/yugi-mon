"""Ícones de itens feitos por código (pixel art 32x32 ampliada 4x = 128 px, fundo transparente).

Rode:  python ferramentas/gerar_icones_itens.py
Só cria ícones que ainda não têm arte própria; troque pelo PNG definitivo quando houver.
"""
import os

from PIL import Image, ImageDraw

SAIDA = os.path.join(os.path.dirname(__file__), "..", "jogo", "arte", "itens")
CONTORNO = (34, 22, 48, 255)


def ampliar(img, nome):
    img.resize((128, 128), Image.NEAREST).save(os.path.join(SAIDA, nome + ".png"))


def cristal():
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # prisma de cristal com facetas e brilho
    pts = [(16, 2), (25, 11), (22, 27), (10, 27), (7, 11)]
    d.polygon(pts, fill=(92, 214, 255, 255), outline=CONTORNO)
    d.polygon([(16, 2), (16, 27), (10, 27), (7, 11)], fill=(52, 150, 230, 255))
    d.polygon([(16, 2), (25, 11), (16, 13)], fill=(180, 240, 255, 255))
    d.line([(7, 11), (25, 11)], fill=(40, 110, 200, 255))
    d.line([(16, 2), (16, 27)], fill=(140, 225, 255, 255))
    for x, y in ((12, 7), (19, 16), (13, 20)):
        d.point((x, y), fill=(255, 255, 255, 255))
    # setas circulares de "trocar" na base
    d.arc([5, 20, 27, 31], 200, 340, fill=(255, 210, 61, 255), width=2)
    d.polygon([(25, 23), (28, 27), (23, 27)], fill=(255, 210, 61, 255))
    ampliar(img, "cristal_reaprender")


def pergaminho():
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([7, 6, 25, 25], fill=(236, 214, 164, 255), outline=CONTORNO)
    for y in (10, 14, 18):
        d.line([(10, y), (22, y)], fill=(150, 110, 70, 255))
    d.line([(10, 21), (17, 21)], fill=(150, 110, 70, 255))
    # rolos em cima e embaixo
    for y in (3, 24):
        d.rounded_rectangle([4, y, 28, y + 5], radius=2, fill=(200, 160, 100, 255), outline=CONTORNO)
        d.line([(6, y + 1), (26, y + 1)], fill=(235, 200, 140, 255))
    # selo mágico
    d.ellipse([18, 17, 26, 25], fill=(199, 60, 80, 255), outline=CONTORNO)
    d.point((21, 20), fill=(255, 190, 190, 255))
    ampliar(img, "pergaminho")


if __name__ == "__main__":
    cristal()
    pergaminho()
    print("ok: ícones em", os.path.normpath(SAIDA))
