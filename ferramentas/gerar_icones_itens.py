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


def pedras_de_elemento():
    """Pedra de Fogo, de Água...: o cristal da Pedra Elemental (arte do dono) na cor de cada elemento."""
    import json
    with open(os.path.join(SAIDA, "..", "..", "data", "elementos.json"), encoding="utf-8") as f:
        elementos = json.load(f)["elementos"]
    base = Image.open(os.path.join(SAIDA, "pedra_elemento.png")).convert("RGBA")
    for el in ("fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"):
        h = elementos[el]["cor"].lstrip("#")
        cor = [int(h[k:k + 2], 16) for k in (0, 2, 4)]
        img = base.copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if not a:
                    continue
                luz = (r * 3 + g * 5 + b * 2) / 2550  # escuro -> cor funda; meio -> a cor; claro -> brilho
                if luz < 0.62:
                    k = 0.25 + 0.75 * luz / 0.62
                    nova = [c * k for c in cor]
                else:
                    k = min(1.0, (luz - 0.62) / 0.38) * 0.8
                    nova = [c + (255 - c) * k for c in cor]
                px[x, y] = tuple(round(v) for v in nova) + (a,)
        img.save(os.path.join(SAIDA, "pedra_%s.png" % el))


def coleira():
    """Coleira Estelar: couro azul com tachas e um pingente de estrela."""
    import math
    z = 4
    img = Image.new("RGBA", (128 * z, 128 * z), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def anel(cx, cy, rx, ry, larg, cor):
        d.ellipse([(cx - rx) * z, (cy - ry) * z, (cx + rx) * z, (cy + ry) * z], outline=cor, width=larg * z)

    anel(64, 46, 54, 36, 20, CONTORNO)
    anel(64, 46, 51, 33, 14, (58, 72, 168, 255))
    anel(64, 45, 49, 31, 4, (112, 132, 232, 255))
    for g in range(20, 161, 28):  # tachas douradas na frente
        a = math.radians(g)
        x, y = 64 + 44 * math.cos(a), 46 + 26 * math.sin(a)
        d.ellipse([(x - 5) * z, (y - 5) * z, (x + 5) * z, (y + 5) * z], fill=CONTORNO)
        d.ellipse([(x - 3.4) * z, (y - 3.4) * z, (x + 3.4) * z, (y + 3.4) * z], fill=(255, 214, 92, 255))
    anel(64, 80, 8, 8, 5, CONTORNO)
    anel(64, 80, 7, 7, 3, (255, 214, 92, 255))

    def estrela(r, cor):
        pts = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            q = r if k % 2 == 0 else r * 0.5
            pts.append(((64 + q * math.cos(a)) * z, (100 + q * math.sin(a)) * z))
        d.polygon(pts, fill=cor)

    estrela(27, CONTORNO)
    estrela(21, (236, 160, 40, 255))
    estrela(16, (255, 226, 120, 255))
    img.resize((128, 128), Image.LANCZOS).save(os.path.join(SAIDA, "coleira_estelar.png"))


if __name__ == "__main__":
    cristal()
    pergaminho()
    pedras_de_elemento()
    coleira()
    print("ok: ícones em", os.path.normpath(SAIDA))
