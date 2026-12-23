"""Montarias do mago (jogo/arte/mapa/montaria_*.png e ícones em arte/itens/).
As duas de carne e osso saem das artes do próprio jogo (Galhadeiro e Guarabraseiro), recoloridas e reduzidas.
O tapete e a vassoura são desenhados aqui, em pixels de 3 (como o resto do mapa). Rode: python ferramentas/gerar_montarias.py"""
import colorsys, math, os
from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte")
MAPA = os.path.join(RAIZ, "mapa")
ITENS = os.path.join(RAIZ, "itens")


def salvar(im, nome):
    im.save(os.path.join(MAPA, "montaria_%s.png" % nome), optimize=True)


def criatura(origem, nome, alt, cor):
    """Recorta, recolore pixel a pixel (h, s, v -> h, s, v) e reduz para `alt` px."""
    im = Image.open(os.path.join(RAIZ, "criaturas", origem + ".png")).convert("RGBA")
    im = im.crop(im.getbbox())
    im = im.resize((round(im.width * 2 * alt / im.height), 2 * alt), Image.LANCZOS)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                h, s, v = cor(h, s, v)
                px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h % 1, min(1, s), min(1, v))) + (a,)
    im = im.resize((im.width // 2, alt), Image.LANCZOS)
    salvar(im, nome)
    return im


def cervo(h, s, v):  # pelagem creme e musgo azulado nos chifres
    if 0.18 < h < 0.45 and s > 0.25:
        return 0.47, s * 0.9, v * 1.15
    if (h < 0.09 or h > 0.93) and s > 0.45:
        return 0.09, s * 0.55, v * 1.12
    return h, s, v


def guara(h, s, v):  # fogo vermelho vira fogo rúnico azul
    if (h < 0.17 or h > 0.9) and s > 0.3:
        fogo = 0.03 < h < 0.17
        return (0.50 if fogo else 0.63), s * (0.75 if fogo else 0.72), v * (1.0 if fogo else 0.95)
    return h, s, v


def grande(im):
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


ROXO, ROXO2, ROXO3 = (96, 58, 168, 255), (128, 84, 206, 255), (62, 36, 116, 255)
OURO, OURO2, LINHA = (242, 193, 78, 255), (190, 132, 44, 255), (28, 18, 48, 255)


def tapete(fase):
    """Losango achatado que ondula, com franja e runas douradas. 46x24 px."""
    im = Image.new("RGBA", (46, 26), (0, 0, 0, 0))
    px = im.load()
    for x in range(3, 43):
        onda = round(1.6 * math.sin(x * 0.32 + fase))
        borda = x in (3, 4, 41, 42)
        for k in range(14):
            y = 5 + onda + k
            u = (x - 23) / 19.0
            w = (k - 6.5) / 6.5
            cor = ROXO
            if k in (0, 13) or borda:
                cor = OURO if k != 13 else OURO2
            elif k in (1, 12):
                cor = ROXO3
            elif abs(abs(u) * 1.1 + abs(w) - 0.72) < 0.10:
                cor = OURO
            elif abs(u) * 1.1 + abs(w) < 0.4:
                cor = ROXO2
            elif (x + k) % 9 == 0:
                cor = ROXO2
            px[x, y] = cor
        px[x, 5 + onda + 14] = ROXO3   # espessura
        px[x, 5 + onda + 15] = LINHA
        px[x, 5 + onda - 1] = LINHA
    for lado in (0, 43):  # franja
        onda = round(1.6 * math.sin((3 if lado == 0 else 42) * 0.32 + fase))
        for k in range(0, 14, 2):
            for d in range(3):
                px[lado + d, 5 + onda + k] = OURO if d % 2 == 0 else OURO2
    return grande(im)


MAD, MAD2, MAD3 = (148, 92, 52, 255), (190, 128, 74, 255), (94, 54, 32, 255)
PAL, PAL2, PAL3 = (242, 206, 110, 255), (214, 160, 66, 255), (150, 100, 40, 255)


def vassoura():
    """De lado, com as cerdas à direita (o mago olha para a esquerda). 50x18 px."""
    im = Image.new("RGBA", (50, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in range(1, 32):
        y = 8 + round(1.4 * math.sin(x * 0.17 + 0.6))
        px = im.load()
        px[x, y - 1], px[x, y], px[x, y + 1], px[x, y + 2] = LINHA, MAD2, MAD, LINHA
    d.rectangle((0, 7, 1, 10), fill=OURO, outline=LINHA)
    for x in range(31, 49):  # cerdas em gota
        u = (x - 31) / 17.0
        m = round(1.5 + 6.2 * math.sin(min(1.0, u * 1.25) * math.pi * 0.62) * (1.0 - max(0.0, u - 0.8) * 1.6))
        for k in range(-m, m + 1):
            y = 9 + k
            if 0 <= y < 18:
                c = PAL if (k * 2 + x) % 5 in (0, 1) else PAL2
                if k > m * 0.45:
                    c = PAL3
                if abs(k) == m:
                    c = LINHA
                im.putpixel((x, y), c)
        if x > 45 and x % 2:
            im.putpixel((x, 9 - m), (0, 0, 0, 0))
    for x in (33, 34, 37):  # amarras de ouro
        for k in range(-3, 4):
            y = 9 + k
            if im.getpixel((x, y))[3]:
                im.putpixel((x, y), (120, 214, 255, 255) if abs(k) < 1 else OURO)
    return grande(im)


def vassoura_frente():
    """De frente: a ponta do cabo vem para a câmera. 14x20 px."""
    im = Image.new("RGBA", (14, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((4, 0, 9, 15), fill=MAD, outline=LINHA)
    d.line((6, 1, 6, 14), fill=MAD2)
    d.ellipse((2, 11, 11, 19), fill=OURO, outline=LINHA)
    d.ellipse((5, 13, 8, 16), fill=MAD3)
    return grande(im)


def vassoura_costas():
    """De costas: as cerdas ficam para a câmera. 24x26 px."""
    im = Image.new("RGBA", (24, 26), (0, 0, 0, 0))
    for y in range(1, 25):
        m = 3 + round(7 * math.sin(min(1.0, y / 17.0) * math.pi * 0.55))
        if y > 20:
            m -= (y - 20)
        for k in range(-m, m + 1):
            x = 12 + k
            c = PAL if (k * 3 + y) % 7 in (0, 1, 2) else PAL2
            if k > m * 0.5:
                c = PAL3
            if abs(k) == m or (y > 21 and (x % 2)):
                c = LINHA
            if y in (4, 5) and abs(k) < m:
                c = OURO if abs(k) > 1 else (120, 214, 255, 255)
            if 0 <= x < 24:
                im.putpixel((x, y), c)
    return grande(im)


def icone(im, nome):
    im = im.crop(im.getbbox())
    e = min(120 / im.width, 120 / im.height)
    im = im.resize((round(im.width * e), round(im.height * e)), Image.LANCZOS if e < 1 else Image.NEAREST)
    f = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    f.alpha_composite(im, ((128 - im.width) // 2, (128 - im.height) // 2))
    f.save(os.path.join(ITENS, "montaria_%s.png" % nome), optimize=True)


if __name__ == "__main__":
    icone(criatura("galhadeiro", "cervo", 126, cervo), "cervo")
    icone(criatura("guarabraseiro", "guara", 104, guara), "guara")
    for i in range(4):
        salvar(tapete(i * math.pi / 2), "tapete_%d" % i)
    icone(tapete(0), "tapete")
    salvar(vassoura(), "vassoura")
    salvar(vassoura_frente(), "vassoura_frente")
    salvar(vassoura_costas(), "vassoura_costas")
    icone(vassoura().rotate(35, expand=True, resample=Image.NEAREST), "vassoura")
    print("montarias prontas")
