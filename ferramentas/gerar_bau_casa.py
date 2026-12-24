#!/usr/bin/env python3
"""Arte da tela do baú da casa: o baú aberto visto de frente (madeira, reforçado, arcano e lendário), a mochila de couro aberta
e o chão do quarto. O miolo de cada um fica vazio: a tela (jogo/scripts/ui/tela_bau_casa.gd) põe os lugares por cima.
Miolo: x 62..578 no baú, x 32..548 na mochila, y 122..542 nos dois. Uso: python3 ferramentas/gerar_bau_casa.py"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "jogo", "arte", "ui")
E = 3  # desenha 3x maior e reduz, para a borda sair lisa

BAUS = {
    # madeira clara, média, escura, linha, metal claro, metal, metal escuro, forro, brilho
    "madeira": ((178, 114, 62), (143, 86, 44), (98, 56, 30), (44, 24, 16), (170, 176, 188), (118, 124, 138), (74, 78, 92), (64, 34, 26), None),
    "reforcado": ((150, 90, 54), (116, 66, 40), (78, 42, 28), (34, 18, 14), (208, 214, 226), (150, 158, 174), (92, 98, 114), (58, 26, 34), None),
    "arcano": ((58, 82, 138), (38, 56, 104), (24, 36, 72), (12, 16, 40), (255, 222, 128), (222, 166, 62), (150, 98, 34), (48, 24, 84), (176, 120, 255)),
    "lendario": ((186, 48, 62), (142, 28, 46), (92, 16, 34), (42, 6, 18), (255, 240, 168), (246, 194, 74), (176, 118, 32), (70, 20, 60), (255, 214, 110)),
}


def e(*v):
    return [int(round(x * E)) for x in v]


def tabuas(im, caixa, clara, media, escura, linha, n, semente):
    """Tábuas deitadas com veio, luz em cima e emenda escura."""
    r = random.Random(semente)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = caixa
    alt = (y1 - y0) / n
    for i in range(n):
        a, b = y0 + alt * i, y0 + alt * (i + 1)
        tom = r.uniform(-0.12, 0.12)
        cor = tuple(max(0, min(255, int(c * (1 + tom)))) for c in media)
        d.rectangle(e(x0, a, x1, b), fill=cor)
        d.rectangle(e(x0, a, x1, a + 3), fill=clara)
        d.rectangle(e(x0, b - 4, x1, b), fill=escura)
        for _ in range(int((x1 - x0) / 46)):
            vx, vy, c = r.uniform(x0, x1 - 60), r.uniform(a + 7, b - 8), r.uniform(24, 90)
            d.line(e(vx, vy, min(x1, vx + c), vy + r.uniform(-1, 1)), fill=escura, width=E)
        d.line(e(x0, b, x1, b), fill=linha, width=E)


def rebite(d, x, y, r, claro, meio, linha):
    d.ellipse(e(x - r, y - r, x + r, y + r), fill=meio, outline=linha, width=E)
    d.ellipse(e(x - r * 0.55, y - r * 0.6, x + r * 0.1, y + r * 0.05), fill=claro)


def faixa(d, caixa, claro, meio, escuro, linha, deitada):
    x0, y0, x1, y1 = caixa
    d.rounded_rectangle(e(*caixa), e(4)[0], fill=meio, outline=linha, width=E + 1)
    if deitada:
        d.rectangle(e(x0 + 3, y0 + 3, x1 - 3, y0 + 7), fill=claro)
        d.rectangle(e(x0 + 3, y1 - 7, x1 - 3, y1 - 3), fill=escuro)
    else:
        d.rectangle(e(x0 + 3, y0 + 3, x0 + 7, y1 - 3), fill=claro)
        d.rectangle(e(x1 - 7, y0 + 3, x1 - 3, y1 - 3), fill=escuro)


def miolo(im, caixa, forro, linha):
    """Fundo escuro do miolo, com sombra vinda das bordas."""
    x0, y0, x1, y1 = caixa
    d = ImageDraw.Draw(im)
    d.rounded_rectangle(e(x0 - 8, y0 - 8, x1 + 8, y1 + 8), e(12)[0], fill=linha)
    d.rounded_rectangle(e(x0 - 4, y0 - 4, x1 + 4, y1 + 4), e(10)[0], fill=tuple(int(c * 0.72) for c in forro))
    luz = Image.new("L", im.size, 0)
    ImageDraw.Draw(luz).ellipse(e(x0 + 30, y0 + 20, x1 - 30, y1 - 30), fill=150)
    luz = luz.filter(ImageFilter.GaussianBlur(50 * E))
    masc = Image.new("L", im.size, 0)
    ImageDraw.Draw(masc).rounded_rectangle(e(x0 - 4, y0 - 4, x1 + 4, y1 + 4), e(10)[0], fill=255)
    cor = Image.new("RGBA", im.size, tuple(min(255, int(c * 1.5)) for c in forro) + (255,))
    im.paste(cor, (0, 0), Image.composite(luz, Image.new("L", im.size, 0), masc))


def brilho_de(im, pontos, cor, raio):
    g = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for x, y in pontos:
        d.ellipse(e(x - raio, y - raio, x + raio, y + raio), fill=cor + (150,))
    im.alpha_composite(g.filter(ImageFilter.GaussianBlur(raio * E * 0.7)))


def estrela(d, x, y, r, cor):
    d.polygon([tuple(e(x + math.cos(a) * k, y + math.sin(a) * k)) for i in range(8) for a, k in [(i * math.pi / 4 - math.pi / 2, r if i % 2 == 0 else r * 0.28)]], fill=cor)


def bau(nome):
    clara, media, escura, linha, mc, mm, me, forro, brilho = BAUS[nome]
    im = Image.new("RGBA", (640 * E, 600 * E), (0, 0, 0, 0))
    sombra = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sombra).ellipse(e(30, 560, 610, 598), fill=(0, 0, 0, 150))
    im.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(8 * E)))
    d = ImageDraw.Draw(im)
    # tampa aberta: por dentro, forro acolchoado; por fora, só a borda
    d.rounded_rectangle(e(34, 4, 606, 190), e(64)[0], fill=linha)
    d.rounded_rectangle(e(39, 9, 601, 190), e(60)[0], fill=mm)
    d.rounded_rectangle(e(39, 9, 601, 60), e(26)[0], fill=mc)
    d.rounded_rectangle(e(43, 16, 597, 190), e(56)[0], fill=mm)
    d.rounded_rectangle(e(57, 26, 583, 190), e(46)[0], fill=linha)
    d.rounded_rectangle(e(61, 30, 579, 190), e(43)[0], fill=forro)
    for i in range(7):  # gomos do forro
        x = 61 + i * 74
        d.line(e(x + 37, 34, x + 37, 116), fill=tuple(int(c * 0.7) for c in forro), width=2 * E)
        d.line(e(x + 41, 38, x + 41, 116), fill=tuple(min(255, int(c * 1.35)) for c in forro), width=E)
    if brilho:
        brilho_de(im, [(320, 72)], brilho, 34)
        d = ImageDraw.Draw(im)
        estrela(d, 320, 70, 26, mc)
        estrela(d, 320, 70, 13, (255, 255, 255))
        for x in (190, 450):
            estrela(d, x, 66, 11, brilho)
        for x in (128, 512):
            estrela(d, x, 82, 7, mc)
    # corpo
    d.rounded_rectangle(e(10, 104, 630, 590), e(20)[0], fill=linha)
    corpo = Image.new("RGBA", im.size, (0, 0, 0, 0))
    tabuas(corpo, (16, 110, 624, 584), clara, media, escura, linha, 9, nome)
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle(e(16, 110, 624, 584), e(16)[0], fill=255)
    im.paste(corpo, (0, 0), m)
    d = ImageDraw.Draw(im)
    if nome != "madeira":  # cintas em pé dos lados
        for x in (20, 594):
            faixa(d, (x, 108, x + 26, 586), mc, mm, me, linha, False)
    faixa(d, (8, 100, 632, 116), mc, mm, me, linha, True)
    miolo(im, (62, 122, 578, 542), forro, linha)
    d = ImageDraw.Draw(im)
    faixa(d, (8, 552, 632, 574), mc, mm, me, linha, True)
    for x in (28, 90, 152, 214, 426, 488, 550, 612):
        rebite(d, x, 563, 5, (255, 255, 255), mc, linha)
    for x, s in ((8, 1), (632, -1)):  # cantoneiras
        for y0, y1 in ((96, 150), (534, 592)):
            d.polygon([tuple(e(x, y0)), tuple(e(x + 48 * s, y0)), tuple(e(x + 34 * s, (y0 + y1) / 2)), tuple(e(x + 26 * s, y1)), tuple(e(x, y1))], fill=mm, outline=linha, width=E + 1)
            d.line(e(x + 4 * s, y0 + 5, x + 38 * s, y0 + 5), fill=mc, width=2 * E)
            rebite(d, x + 15 * s, (y0 + y1) / 2, 5, (255, 255, 255), mc, linha)
    # fechadura
    d.rounded_rectangle(e(280, 538, 360, 598), e(14)[0], fill=mm, outline=linha, width=2 * E)
    d.rounded_rectangle(e(287, 543, 353, 551), e(4)[0], fill=mc)
    if brilho:
        brilho_de(im, [(320, 570)], brilho, 13)
        d = ImageDraw.Draw(im)
        d.ellipse(e(307, 557, 333, 583), fill=brilho, outline=linha, width=2 * E)
        d.ellipse(e(312, 561, 321, 569), fill=(255, 255, 255))
    else:
        d.ellipse(e(312, 558, 328, 574), fill=linha)
        d.polygon([tuple(e(316, 568)), tuple(e(324, 568)), tuple(e(328, 588)), tuple(e(312, 588))], fill=linha)
    im.resize((640, 600), Image.LANCZOS).save(os.path.join(SAIDA, "bau_casa_%s.png" % nome))


def mochila():
    clara, media, escura, linha = (196, 132, 78), (158, 98, 56), (112, 64, 38), (50, 26, 18)
    mc, mm, me = (255, 226, 140), (220, 166, 70), (146, 98, 40)
    im = Image.new("RGBA", (580 * E, 600 * E), (0, 0, 0, 0))
    sombra = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sombra).ellipse(e(24, 560, 556, 598), fill=(0, 0, 0, 150))
    im.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(8 * E)))
    d = ImageDraw.Draw(im)
    d.arc(e(210, 0, 370, 96), 180, 360, fill=linha, width=20 * E)  # alça
    d.arc(e(214, 4, 366, 92), 182, 358, fill=media, width=12 * E)
    d.rounded_rectangle(e(26, 36, 554, 200), e(48)[0], fill=linha)  # aba aberta
    d.rounded_rectangle(e(32, 42, 548, 200), e(43)[0], fill=escura)
    d.rounded_rectangle(e(32, 42, 548, 74), e(30)[0], fill=media)
    d.rounded_rectangle(e(38, 50, 542, 200), e(38)[0], fill=escura)
    for x in range(58, 530, 16):  # costura
        d.line(e(x, 60, x + 8, 60), fill=clara, width=2 * E)
    d.rounded_rectangle(e(4, 96, 576, 592), e(44)[0], fill=linha)
    d.rounded_rectangle(e(10, 102, 570, 586), e(39)[0], fill=media)
    d.rounded_rectangle(e(10, 102, 570, 130), e(24)[0], fill=clara)
    d.rounded_rectangle(e(14, 110, 566, 586), e(36)[0], fill=media)
    d.rounded_rectangle(e(10, 552, 570, 586), e(30)[0], fill=escura)
    d.rounded_rectangle(e(12, 540, 568, 576), e(26)[0], fill=media)
    miolo(im, (32, 122, 548, 542), (74, 46, 40), linha)
    d = ImageDraw.Draw(im)
    for x in range(40, 540, 16):
        d.line(e(x, 562, x + 8, 562), fill=clara, width=2 * E)
    for x in (140, 440):  # tiras com fivela
        d.rounded_rectangle(e(x - 17, 546, x + 17, 597), e(7)[0], fill=escura, outline=linha, width=2 * E)
        d.rounded_rectangle(e(x - 23, 556, x + 23, 584), e(6)[0], fill=mm, outline=linha, width=2 * E)
        d.rounded_rectangle(e(x - 14, 563, x + 14, 577), e(3)[0], fill=linha)
        d.line(e(x - 18, 560, x + 18, 560), fill=mc, width=2 * E)
        d.line(e(x, 560, x, 580), fill=mc, width=3 * E)
    im.resize((580, 600), Image.LANCZOS).save(os.path.join(SAIDA, "bau_casa_mochila.png"))


def quarto():
    im = Image.new("RGBA", (1280 * 2, 720 * 2), (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    r = random.Random(7)
    y = 0
    while y < 1440:  # assoalho
        a = 96
        x = -r.randint(0, 400)
        while x < 2560:
            c = r.randint(420, 760)
            t = r.uniform(0.86, 1.08)
            d.rectangle((x, y, x + c, y + a), fill=tuple(int(v * t) for v in (70, 44, 40)) + (255,))
            d.line((x, y + 3, x + c, y + 3), fill=(92, 60, 52, 255), width=4)
            for _ in range(5):
                vx, vy = x + r.randint(10, max(11, c - 120)), y + r.randint(16, a - 14)
                d.line((vx, vy, vx + r.randint(40, 110), vy), fill=(54, 32, 32, 255), width=3)
            d.rectangle((x + c - 4, y, x + c, y + a), fill=(34, 20, 24, 255))
            x += c
        d.rectangle((0, y + a - 5, 2560, y + a), fill=(34, 20, 24, 255))
        y += a
    im = im.resize((1280, 720), Image.LANCZOS)
    luz = Image.new("L", im.size, 60)
    ImageDraw.Draw(luz).ellipse((140, 40, 1140, 690), fill=255)
    luz = luz.filter(ImageFilter.GaussianBlur(130))
    Image.composite(im, Image.new("RGBA", im.size, (14, 9, 20, 255)), luz).convert("RGB").save(os.path.join(SAIDA, "bau_casa_fundo.png"))


if __name__ == "__main__":
    for n in BAUS:
        bau(n)
    mochila()
    quarto()
    print("ok")
