#!/usr/bin/env python3
"""Ícones das poções do mago: os frascos originais com o líquido e as pedras em outra cor e um símbolo no vidro,
e a gota do Orvalho Estelar. Saída: jogo/arte/itens/pocao_*.png e orvalho_estelar.png (128x128)."""
import colorsys
import math
import os

from PIL import Image, ImageDraw, ImageFilter

ITENS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "arte", "itens")
E = 4
# nome: (frasco, tom do líquido em graus, saturação, símbolo)
POCOES = {
    "pocao_cintilante": ("super_pocao", 46, 1.0, "estrela"), "pocao_time": ("super_pocao", 172, 0.85, "cruz"),
    "pocao_talento": ("pocao", 208, 0.95, "coroa"), "pocao_faro": ("pocao", 122, 0.8, "olho"),
    "pocao_fartura": ("pocao", 28, 1.0, "dobro"), "pocao_desafio": ("pocao", 278, 0.8, "raio"),
}


def estrela(cx, cy, r, pontas=5, miolo=0.42, giro=-90):
    return [(cx + math.cos(math.radians(giro + i * 180 / pontas)) * r * (1 if i % 2 == 0 else miolo),
             cy + math.sin(math.radians(giro + i * 180 / pontas)) * r * (1 if i % 2 == 0 else miolo)) for i in range(pontas * 2)]


def simbolo(d, qual, cx, cy, cor):
    if qual == "estrela":
        d.polygon(estrela(cx, cy, 72, 4, 0.3), fill=cor)
    elif qual == "cruz":
        d.rounded_rectangle((cx - 16, cy - 46, cx + 16, cy + 46), 8, fill=cor)
        d.rounded_rectangle((cx - 46, cy - 16, cx + 46, cy + 16), 8, fill=cor)
    elif qual == "coroa":
        d.polygon([(cx - 50, cy + 34), (cx - 56, cy - 26), (cx - 26, cy + 2), (cx, cy - 42), (cx + 26, cy + 2), (cx + 56, cy - 26), (cx + 50, cy + 34)], fill=cor)
    elif qual == "olho":
        d.polygon([(cx - 60, cy), (cx - 30, cy - 28), (cx, cy - 36), (cx + 30, cy - 28), (cx + 60, cy), (cx + 30, cy + 28), (cx, cy + 36), (cx - 30, cy + 28)], fill=cor)
        d.ellipse((cx - 18, cy - 18, cx + 18, cy + 18), fill=(20, 70, 30, 255))
    elif qual == "dobro":
        for dx, dy in ((-20, 16), (22, -14)):
            d.polygon([(cx + dx, cy + dy - 38), (cx + dx + 30, cy + dy), (cx + dx, cy + dy + 38), (cx + dx - 30, cy + dy)], fill=cor, outline=(140, 60, 10, 255), width=5)
    elif qual == "raio":
        d.polygon([(cx + 14, cy - 56), (cx - 36, cy + 10), (cx - 6, cy + 10), (cx - 16, cy + 56), (cx + 38, cy - 14), (cx + 6, cy - 14)], fill=cor)


def frasco(nome, molde, tom, sat, qual):
    im = Image.open(os.path.join(ITENS, molde + ".png")).convert("RGBA")
    px = im.load()
    xs, ys = [], []
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a == 0 or y < im.height * 0.27 or not (h > 0.78 or h < 0.045) or s < 0.25 or v < 0.12:
                continue  # ouro, rolha (em cima), vidro e contorno ficam como estão
            if y > im.height * 0.5 and s > 0.6:
                xs.append(x)
                ys.append(y)
            nr, ng, nb = colorsys.hsv_to_rgb(tom / 360, s * sat, min(1.0, v * 1.06))
            px[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
    cx, cy = (min(xs) + max(xs)) / 2 * E, (min(ys) + max(ys)) / 2 * E + 10
    g = im.resize((im.width * E, im.height * E), Image.LANCZOS)
    sombra = Image.new("RGBA", g.size, (0, 0, 0, 0))
    simbolo(ImageDraw.Draw(sombra), qual, cx, cy + 6, (20, 10, 30, 170))
    g.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(5)))
    simbolo(ImageDraw.Draw(g), qual, cx, cy, (255, 252, 236, 255))
    g.resize(im.size, Image.LANCZOS).save(os.path.join(ITENS, nome + ".png"))


def gota():
    n = 128 * E
    masc = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(masc)
    c, base, r = n / 2, n * 0.62, n * 0.27
    pts = [(c, n * 0.08)]
    for i in range(0, 41):  # da direita para a esquerda, por baixo
        a = math.radians(-28 + i * (236 / 40))
        pts.append((c + math.cos(a) * r, base + math.sin(a) * r))
    d.polygon(pts, fill=255)
    borda = masc.filter(ImageFilter.MaxFilter(17))
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    im.paste((22, 26, 74, 255), (0, 0), borda)
    cor = Image.new("RGBA", (n, n))
    p = cor.load()
    for y in range(n):
        for x in range(n):
            t = min(1.0, math.hypot((x - c * 0.86) / r, (y - base * 0.92) / r) / 1.7)
            a, b = ((214, 250, 255), (92, 140, 245)) if t < 0.5 else ((92, 140, 245), (92, 52, 178))
            f = t * 2 if t < 0.5 else t * 2 - 1
            p[x, y] = tuple(round(u + (w - u) * f) for u, w in zip(a, b)) + (255,)
    im.paste(cor, (0, 0), masc)
    luz = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(luz).ellipse((c - 80, base - 80, c + 80, base + 80), fill=(255, 244, 180, 150))
    im.alpha_composite(luz.filter(ImageFilter.GaussianBlur(26)))
    d = ImageDraw.Draw(im)
    d.polygon(estrela(c, base, 74, 4, 0.28), fill=(255, 246, 196, 255))
    d.ellipse((c - 88, base - 66, c - 56, base - 18), fill=(255, 255, 255, 220))
    for x, y, t in ((0.2, 0.3, 26), (0.82, 0.42, 20), (0.76, 0.14, 15)):
        d.polygon(estrela(n * x, n * y, t, 4, 0.26), fill=(210, 240, 255, 255))
    im.resize((128, 128), Image.LANCZOS).save(os.path.join(ITENS, "orvalho_estelar.png"))


if __name__ == "__main__":
    for nome, a in POCOES.items():
        frasco(nome, *a)
    gota()
