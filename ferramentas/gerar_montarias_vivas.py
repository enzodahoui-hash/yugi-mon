"""Cervo Rúnico e Guará Rúnico em movimento (jogo/arte/mapa/montaria_<id>_<vista>.png).
Cada folha tem 10 quadros lado a lado: 0 a 3 parado (respira, chama e cauda se mexem) e 4 a 9 correndo.
De lado: a pintura do próprio jogo, com as pernas separadas em coxa e canela para correr de verdade.
De frente e de costas: desenhados aqui, com as mesmas cores. Precisa de numpy. Rode: python ferramentas/gerar_montarias_vivas.py"""
import colorsys, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from gerar_montarias import RAIZ, F, AURO, AURO2, AURO3, tela, e4, fio, cristal, estrela, contorno, fechar, salvar, icone, cervo, guara

PARADO, CORRE = 4, 6
MARGEM = 70  # folga em volta da pintura para as pernas esticarem

RIG = {
    "cervo": {
        "arte": "galhadeiro", "cor": cervo, "alt": 126, "passada": 30, "dobra": 52, "pingente": (104, 332, 13),
        # perna: (camada, atraso, quadril, joelho, raio do quadril, raio do joelho, coxa, canela)
        "pernas": [
            ("tras", 1.0, (117, 366), (118, 421), 15, 11, [(96, 361), (110, 368), (124, 377), (133, 376), (132, 426), (103, 426)], [(103, 416), (132, 416), (132, 505), (86, 505), (100, 460)]),
            ("tras", 1.0 + math.pi, (214, 360), (228, 394), 18, 13, [(188, 364), (206, 362), (229, 346), (236, 366), (246, 390), (242, 404), (212, 408)], [(211, 388), (247, 384), (240, 470), (218, 488), (184, 488), (196, 452)]),
            ("frente", math.pi * 0.96, (262, 326), (284, 388), 21, 14, [(238, 330), (281, 324), (281, 358), (300, 382), (299, 398), (268, 402), (246, 378), (236, 354)], [(267, 384), (300, 378), (306, 500), (264, 500), (275, 440)]),
            ("frente", 0.0, (161, 340), (163, 424), 20, 13, [(140, 338), (180, 338), (182, 366), (179, 400), (177, 430), (147, 430), (146, 398), (143, 372)], [(147, 418), (178, 418), (182, 512), (140, 512), (150, 460)]),
        ],
        "corte": [[(90, 361), (110, 368), (124, 379), (136, 377), (143, 368), (182, 366), (190, 366), (206, 364), (228, 348), (237, 354), (260, 362), (283, 352), (330, 352), (330, 520), (60, 520), (80, 380)]],
    },
    "guara": {
        "arte": "guarabraseiro", "cor": guara, "alt": 104, "passada": 33, "dobra": 50, "pingente": (72, 262, 12),
        "pernas": [
            ("tras", 1.0, (105, 284), (105, 346), 17, 14, [(84, 296), (100, 302), (126, 301), (125, 325), (119, 354), (90, 354), (86, 320)], [(88, 338), (121, 338), (121, 400), (108, 431), (58, 431), (62, 412), (84, 404)]),
            ("tras", 1.0 + math.pi, (243, 278), (270, 336), 22, 14, [(217, 283), (230, 274), (262, 268), (270, 285), (268, 305), (286, 338), (280, 348), (256, 348), (240, 324), (226, 312)], [(254, 330), (286, 328), (272, 395), (262, 416), (219, 416), (222, 398), (247, 390)]),
            ("frente", math.pi * 0.96, (298, 256), (343, 338), 24, 15, [(272, 258), (322, 252), (330, 285), (334, 305), (358, 334), (356, 350), (330, 352), (315, 332), (285, 312), (272, 288)], [(326, 336), (358, 328), (371, 431), (327, 431), (330, 408), (342, 396), (342, 370)]),
            ("frente", 0.0, (168, 262), (178, 346), 24, 15, [(146, 258), (190, 262), (204, 300), (196, 320), (194, 354), (163, 354), (160, 325), (150, 300)], [(162, 338), (195, 338), (196, 395), (190, 431), (143, 431), (155, 415), (164, 400)]),
        ],
        "corte": [[(60, 290), (84, 298), (100, 303), (126, 303), (150, 300), (176, 306), (203, 300), (218, 284), (232, 272), (262, 268), (272, 284), (300, 296), (328, 284), (334, 303), (368, 340), (372, 440), (40, 440)]],
    },
}


def girar(x, y, a):
    c, s = math.cos(a), math.sin(a)
    return x * c - y * s, x * s + y * c


def pintura(r):
    im = Image.open(os.path.join(RAIZ, "criaturas", r["arte"] + ".png")).convert("RGBA")
    im = im.crop(im.getbbox())
    v = np.array(im)
    # recolore cada cor uma vez só
    unicas, volta = np.unique(v.reshape(-1, 4), axis=0, return_inverse=True)
    novas = unicas.copy()
    for i, (R, G, B, A) in enumerate(unicas):
        if A:
            h, s, x = r["cor"](*colorsys.rgb_to_hsv(R / 255, G / 255, B / 255))
            novas[i, :3] = [round(c * 255) for c in colorsys.hsv_to_rgb(h % 1, min(1, s), min(1, x))]
    im = Image.fromarray(novas[volta.reshape(-1)].reshape(v.shape).astype(np.uint8), "RGBA")
    f = Image.new("RGBA", (im.width + 2 * MARGEM, im.height + 2 * MARGEM), (0, 0, 0, 0))
    f.alpha_composite(im, (MARGEM, MARGEM))
    return f


def recorte(im, poli):
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon([(x + MARGEM, y + MARGEM) for x, y in poli], fill=255)
    f = Image.new("RGBA", im.size, (0, 0, 0, 0))
    f.paste(im, (0, 0), Image.composite(im.getchannel("A"), Image.new("L", im.size, 0), m))
    return f


def disco(im, ponto, raio, cor):
    d = ImageDraw.Draw(im)
    x, y = ponto[0] + MARGEM, ponto[1] + MARGEM
    d.ellipse((x - raio, y - raio, x + raio, y + raio), fill=cor)


def mover(im, eixo, a, dx=0.0, dy=0.0):
    """Gira `a` rad em volta do eixo (positivo = pé para a frente, à esquerda) e desloca."""
    return im.rotate(-math.degrees(a), Image.BICUBIC, center=(eixo[0] + MARGEM, eixo[1] + MARGEM), translate=(dx, dy))


def ondular(im, id_, fase, forca):
    """Chama, juba, musgo e cauda balançam: desloca os pixels com peso por região."""
    v = np.array(im)
    yy, xx = np.mgrid[0:v.shape[0], 0:v.shape[1]].astype(np.float32)
    x, y = xx - MARGEM, yy - MARGEM
    if id_ == "guara":
        w = np.clip((128 - y) / 128, 0, 1) * np.clip((x - 95) / 170, 0, 1.2)
        t = np.clip((x - 345) / 165, 0, 1)
        dx = np.sin(y * 0.075 + x * 0.02 + fase) * 9 * w + np.sin(y * 0.07 + fase) * 6 * t
        dy = np.sin(x * 0.045 - fase) * 9 * w + np.sin(x * 0.022 - fase) * 13 * t * forca
    else:
        t = np.clip((x - 262) / 45, 0, 1) * np.clip((300 - y) / 40, 0, 1) * np.clip((y - 200) / 20, 0, 1)
        dx = np.sin(fase) * 5 * t
        dy = np.sin(fase + 0.8) * 8 * t * forca
    sx = np.clip(np.rint(xx + dx), 0, v.shape[1] - 1).astype(int)
    sy = np.clip(np.rint(yy + dy), 0, v.shape[0] - 1).astype(int)
    return Image.fromarray(v[sy, sx], "RGBA")


def lado(id_):
    r = RIG[id_]
    im = pintura(r)
    corpo = im.copy()
    m = Image.new("L", im.size, 255)
    for poli in r["corte"]:
        ImageDraw.Draw(m).polygon([(x + MARGEM, y + MARGEM) for x, y in poli], fill=0)
    if id_ == "guara":  # a cauda desce até a altura das pernas: não entra no corte
        ImageDraw.Draw(m).rectangle((372 + MARGEM, 0, im.width, im.height), fill=255)
    corpo.putalpha(Image.fromarray(np.minimum(np.array(im.getchannel("A")), np.array(m))))
    # contorno na barriga, onde o corte tirou o traço
    alfa = np.array(corpo.getchannel("A")) > 90
    perto = np.array(Image.fromarray((~np.array(m, bool)).astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(9))) > 0
    a = np.array(corpo)
    a[alfa & perto] = (34, 20, 40, 255)
    corpo = Image.fromarray(a, "RGBA")
    px, py, pr = r["pingente"]
    pecas = []
    for camada, atraso, quadril, joelho, rq, rj, coxa, canela in r["pernas"]:
        c, b = recorte(im, coxa), recorte(im, canela)
        cq = im.getpixel((quadril[0] + MARGEM, quadril[1] + MARGEM))
        base = Image.new("RGBA", im.size, (0, 0, 0, 0))
        if camada == "tras":
            disco(base, quadril, rq, cq)
        base.alpha_composite(c)
        cj = im.getpixel((joelho[0] + MARGEM, joelho[1] + MARGEM + 12))
        bj = Image.new("RGBA", im.size, (0, 0, 0, 0))
        disco(bj, joelho, rj, cj)
        bj.alpha_composite(b)
        if id_ == "guara" and max(p[1] for p in canela) == 431:  # a pintura termina no meio da pata
            xs = [p[0] for p in canela if p[1] == 431]
            d = ImageDraw.Draw(bj)
            d.rounded_rectangle((min(xs) + MARGEM, 418 + MARGEM, max(xs) + MARGEM - 2, 441 + MARGEM), 11, fill=(28, 20, 44, 255))
            d.rounded_rectangle((min(xs) + 5 + MARGEM, 416 + MARGEM, max(xs) + MARGEM - 7, 436 + MARGEM), 9, fill=cj)
        pecas.append((camada, atraso, quadril, joelho, base, bj))
    quadros = []
    for q in range(PARADO + CORRE):
        corre = q >= PARADO
        fase = (q - PARADO) / CORRE * math.tau if corre else q / PARADO * math.tau
        inclina = math.radians(3.2) * math.sin(fase + 0.6) if corre else 0.0
        sobe = -11 * abs(math.sin(fase / 1.0 + 0.4)) if corre else 1.5 * math.sin(fase)
        camadas = {"tras": [], "frente": []}
        for camada, atraso, quadril, joelho, coxa, canela in pecas:
            if corre:
                a1 = math.radians(r["passada"]) * math.sin(fase + atraso) + math.radians(3)
                a2 = a1 - math.radians(r["dobra"]) * max(0.0, math.cos(fase + atraso)) ** 1.2
            else:
                a1 = a2 = 0.0
            vx, vy = joelho[0] - quadril[0], joelho[1] - quadril[1]
            nx, ny = girar(vx, vy, a1)
            f = mover(canela, joelho, a2, nx - vx, ny - vy)
            f.alpha_composite(mover(coxa, quadril, a1))
            camadas[camada].append(f)
        t = Image.new("RGBA", im.size, (0, 0, 0, 0))
        for f in camadas["tras"]:
            t.alpha_composite(f)
        t.alpha_composite(ondular(corpo, id_, fase, 1.0 if corre else 0.45))
        d = ImageDraw.Draw(t)  # pingente rúnico no peito
        X, Y = px + MARGEM, py + MARGEM
        d.ellipse((X - pr, Y - pr, X + pr, Y + pr), fill=(34, 20, 40, 255))
        d.ellipse((X - pr + 3, Y - pr + 3, X + pr - 3, Y + pr - 3), fill=AURO)
        cristal(d, X / F, Y / F, (pr - 6) / F * 1.05)
        for f in camadas["frente"]:
            t.alpha_composite(f)
        centro = ((im.width - 2 * MARGEM) / 2, 300)
        quadros.append(mover(t, centro, inclina, 0, sobe))
    k = r["alt"] / (im.height - 2 * MARGEM)
    # tudo no mesmo corte, com os pés na linha de baixo
    folga = 10 if id_ == "guara" else 0
    return folha([q.crop((0, 20, q.width, q.height - MARGEM + folga + 4)).resize((round(q.width * k), round((q.height - MARGEM + folga - 16) * k)), Image.LANCZOS) for q in quadros])


def folha(quadros):
    l, a = quadros[0].size
    f = Image.new("RGBA", (l * len(quadros), a), (0, 0, 0, 0))
    for i, q in enumerate(quadros):
        f.alpha_composite(q, (i * l, 0))
    return f


# ---------------------------------------------------------------- frente e costas
CREME, CREME2, CREME3 = (188, 150, 102), (214, 180, 132), (138, 100, 66)
CLARO, CLARO2 = (250, 232, 198), (222, 194, 152)
MEIA, MEIA2, CASCO = (40, 38, 46), (66, 62, 74), (84, 58, 52)
MUSGO, MUSGO2, MUSGO3 = (44, 122, 112), (92, 178, 156), (24, 78, 78)
GALHO, GALHO2 = (124, 88, 62), (170, 130, 92)
AZUL, AZUL2, AZUL3 = (76, 96, 186), (110, 134, 222), (48, 58, 134)
FOGO = [(64, 116, 234), (84, 188, 252), (150, 238, 255), (240, 255, 255)]


def curva(pts, n=10):
    """Contorno macio (Catmull-Rom fechada) pelos pontos."""
    r, t = [], len(pts)
    for i in range(t):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % t], pts[(i + 2) % t]
        for k in range(n):
            u = k / n
            r.append(tuple(0.5 * (2 * p1[c] + (p2[c] - p0[c]) * u + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * u * u + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * u ** 3) for c in (0, 1)))
    return r


def forma(d, pts, cor):
    d.polygon(e4(curva(pts)), fill=cor)


def espelho(c, meia):
    """Fecha uma forma simétrica: `meia` = [(afastamento do centro, y)] de cima para baixo."""
    return [(c + x, y) for x, y in meia] + [(c - x, y) for x, y in meia[::-1]]


def elipse(d, x, y, rx, ry, cor):
    d.ellipse(((x - rx) * F, (y - ry) * F, (x + rx) * F, (y + ry) * F), fill=cor)


def tufos(d, x, y, rx, ry, n, cor, comp=5.0, giro=0.0):
    """Anel de folhas ou pelos pontudos."""
    p = []
    for i in range(n * 2):
        a = i / (n * 2) * math.tau + giro
        k = 1.0 if i % 2 else 1.0 + comp / max(rx, ry)
        p.append((x + math.cos(a) * rx * k, y + math.sin(a) * ry * k))
    d.polygon(e4(p), fill=cor)


def perna(d, x, y0, y1, larg, pelo, meia, casco, sobe, pata=False):
    """Perna vista de frente; `sobe` encurta (joelho dobrado)."""
    y1 -= sobe
    meio = y0 + (y1 - y0) * 0.42
    fio(d, [(x, y0), (x, meio + 2)], lambda u: larg * (1.25 - 0.3 * u), pelo)
    fio(d, [(x, meio - 1), (x, y1 - 3)], lambda u: larg * (0.95 - 0.12 * u), meia)
    fio(d, [(x - larg * 0.2, meio + 2), (x - larg * 0.2, y1 - 5)], lambda u: larg * 0.26, MEIA2)
    d.polygon(e4([(x - larg * 0.48, meio + 1), (x - larg * 0.2, meio - 4), (x, meio), (x + larg * 0.22, meio - 5), (x + larg * 0.48, meio + 1)]), fill=meia)
    if pata:
        elipse(d, x, y1 - 1.5, larg * 0.78, 3.6, meia)
        for k in (-0.3, 0.3):
            d.line(e4([(x + larg * k, y1 - 1), (x + larg * k, y1 + 1.6)]), fill=(20, 16, 30), width=3)
    else:
        d.polygon(e4([(x - larg * 0.42, y1 - 5), (x + larg * 0.42, y1 - 5), (x + larg * 0.62, y1 + 1.5), (x - larg * 0.62, y1 + 1.5)]), fill=casco)
        d.line(e4([(x, y1 - 3), (x, y1 + 1.5)]), fill=(34, 22, 30), width=3)


def galhada(d, c, y, fase, sent=1.0):
    """Chifres com musgo e pontas de luz rúnica."""
    for s in (-1, 1):
        def p(x, yy):
            return (c + s * x, y - yy)
        fio(d, [p(4, 0), p(10, 9), p(18, 16), p(25, 26), p(28, 38)], lambda u: 5.4 * (1 - u) + 1.6, GALHO)
        fio(d, [p(9, 8), p(9, 16), p(11, 23)], lambda u: 4.0 * (1 - u) + 1.4, GALHO)
        fio(d, [p(18, 16), p(18, 25), p(19, 33)], lambda u: 3.8 * (1 - u) + 1.4, GALHO)
        fio(d, [p(23, 23), p(31, 26), p(36, 32)], lambda u: 3.4 * (1 - u) + 1.4, GALHO)
        fio(d, [p(4.4, 1.5), p(10, 10.5), p(17.6, 17.4), p(24, 27)], lambda u: 1.6, GALHO2)
        for x, yy, r in ((14, 12, 4.4), (22, 21, 4.6), (30, 25, 3.4)):
            b = 0.7 * math.sin(fase + x)
            tufos(d, c + s * x + b, y - yy + 2, r, r * 0.8, 6, MUSGO3, 1.6, 0.3)
            tufos(d, c + s * x + b, y - yy + 1, r * 0.8, r * 0.62, 6, MUSGO, 1.4)
            fio(d, [(c + s * x + b, y - yy + 3), (c + s * x + b * 2, y - yy + 9)], lambda u: 3.2 * (1 - u) + 0.6, MUSGO)
            elipse(d, c + s * x + b - 1, y - yy - 0.4, r * 0.34, r * 0.28, MUSGO2)


def orelha(d, x, y, s, comp, larg, cor, dentro, ang):
    a = math.radians(ang)
    px, py = x + s * comp * math.cos(a), y - comp * math.sin(a)
    nx, ny = math.sin(a) * larg, math.cos(a) * larg
    forma(d, [(x, y - larg * 0.4), (x + s * comp * 0.5 * math.cos(a) - s * nx * 0.5, y - comp * 0.5 * math.sin(a) - ny * 0.6), (px, py), (x + s * comp * 0.5 * math.cos(a) + s * nx * 0.6, y - comp * 0.5 * math.sin(a) + ny * 0.7), (x, y + larg * 0.5)], cor)
    fio(d, [(x + s * comp * 0.2 * math.cos(a), y - comp * 0.2 * math.sin(a)), (x + s * comp * 0.8 * math.cos(a), y - comp * 0.8 * math.sin(a))], lambda u: larg * 0.75 * math.sin((0.15 + 0.8 * u) * math.pi), dentro)


def olho(d, x, y, r, iris=(70, 40, 34)):
    elipse(d, x, y, r, r * 1.22, (24, 16, 26))
    elipse(d, x, y + r * 0.3, r * 0.66, r * 0.72, iris)
    elipse(d, x - r * 0.3, y - r * 0.45, r * 0.42, r * 0.46, (255, 255, 255))


def ritmo(q):
    corre = q >= PARADO
    fase = (q - PARADO) / CORRE * math.tau if corre else q / PARADO * math.tau
    return corre, fase


def chama(d, x, y, larg, alt, fase, n=5, sent=0.0):
    """Labareda para cima em 4 cores."""
    for k, cor in enumerate(FOGO):
        e = 1.0 - k * 0.24
        for i in range(n):
            v = (i / (n - 1) * 2 - 1) if n > 1 else 0
            h = alt * e * (1 - 0.42 * abs(v) + 0.12 * math.sin(i * 2.3 + fase))
            pts = [(x + v * larg * e * (1 - 0.35 * u) + math.sin(u * 4.6 - fase + i) * 3.2 * u + sent * u * u, y - h * u) for u in [j / 10 for j in range(11)]]
            fio(d, pts, lambda u: larg * 0.9 * e * (1 - u) ** 0.8 * min(1, 0.5 + 2 * u), cor)


def cervo_frente(q):
    corre, fase = ritmo(q)
    pulo = 2.6 * abs(math.sin(fase)) if corre else 0.5 * math.sin(fase)
    e, dd = (max(0, math.sin(fase)) * 11, max(0, -math.sin(fase)) * 11) if corre else (0, 0)
    im, d = tela(100, 132)
    c, y = 50, -pulo
    for s, l in ((-1, dd), (1, e)):  # pernas de trás, ao fundo
        perna(d, c + s * 13, 92 + y, 122, 7, CREME3, (28, 26, 34), (60, 42, 42), l * 0.8)
    forma(d, espelho(c, [(9, 66 + y), (18, 78 + y), (19, 94 + y), (12, 107 + y)]), CREME3)
    for s, l in ((-1, e), (1, dd)):
        perna(d, c + s * 9, 96 + y, 129, 8.4, CREME, MEIA, CASCO, l)
    forma(d, espelho(c, [(8, 70 + y), (15, 82 + y), (14, 97 + y), (6, 106 + y)]), CREME)
    tufos(d, c, 93 + y, 9, 9, 9, CLARO2, 4, 0.2)
    tufos(d, c, 91 + y, 7.6, 8, 9, CLARO, 3.4, 0.2)
    tufos(d, c, 80 + y, 20, 11, 15, MUSGO3, 6, 0.1)
    tufos(d, c, 78.5 + y, 17.6, 9, 14, MUSGO, 5)
    tufos(d, c - 4, 76.5 + y, 10, 5, 9, MUSGO2, 4, 0.2)
    galhada(d, c, 47 + y, fase)
    # cabeça
    for s in (-1, 1):
        orelha(d, c + s * 9, 53 + y, s, 17, 6.4, CREME, CLARO2, 14 + (4 * math.sin(fase) if not corre else 0))
    forma(d, espelho(c, [(6, 43 + y), (12, 50 + y), (12.4, 58 + y), (8, 67 + y), (6.4, 74 + y), (3, 77.5 + y)]), CREME)
    forma(d, espelho(c, [(2.6, 44 + y), (4.4, 52 + y), (3.4, 62 + y)]), CREME2)
    for s in (-1, 1):
        elipse(d, c + s * 8, 58 + y, 4.8, 5.4, CLARO)
        olho(d, c + s * 7.8, 58 + y, 3.3)
    forma(d, espelho(c, [(4.6, 66 + y), (6.4, 71 + y), (5, 76 + y), (2, 77.6 + y)]), CLARO)
    forma(d, espelho(c, [(3.6, 68.6 + y), (3.8, 71 + y), (1, 73.4 + y)]), (38, 28, 34))
    d.line(e4([(c, 73 + y), (c, 75 + y)]), fill=(60, 36, 36), width=4)
    cristal(d, c, 49.5 + y, 2.8)
    elipse(d, c, 90 + y, 4.8, 4.8, AURO3)
    elipse(d, c, 89.6 + y, 4.2, 4.2, AURO)
    cristal(d, c, 89.6 + y, 2.6)
    luz = [(c + s * 28, 47 + y - 38, 2.6 + 1.2 * math.sin(fase + s)) for s in (-1, 1)]
    return fechar(contorno(im, 1.25), Image.new("RGBA", im.size, (0, 0, 0, 0)), 0, luz)


def cervo_costas(q):
    corre, fase = ritmo(q)
    pulo = 2.6 * abs(math.sin(fase)) if corre else 0.5 * math.sin(fase)
    e, dd = (max(0, math.sin(fase)) * 12, max(0, -math.sin(fase)) * 12) if corre else (0, 0)
    im, d = tela(100, 132)
    c, y = 50, -pulo
    galhada(d, c, 44 + y, fase)
    for s in (-1, 1):
        orelha(d, c + s * 8, 50 + y, s, 16, 6, CREME3, CREME, 16)
    forma(d, espelho(c, [(6, 40 + y), (11, 48 + y), (10, 60 + y), (8, 72 + y)]), CREME)
    for s, l in ((-1, dd), (1, e)):
        perna(d, c + s * 7, 98 + y, 122, 7, CREME3, (28, 26, 34), (60, 42, 42), l * 0.8)
    tufos(d, c, 70 + y, 19, 9, 14, MUSGO, 5)
    forma(d, espelho(c, [(10, 68 + y), (19, 78 + y), (21, 92 + y), (17, 106 + y), (6, 109 + y)]), CREME)
    for s, l in ((-1, e), (1, dd)):
        forma(d, [(c + s * 4, 92 + y), (c + s * 18, 86 + y), (c + s * 20, 100 + y), (c + s * 15, 113 + y - l * 0.3), (c + s * 7, 112 + y - l * 0.3)], CREME)
        perna(d, c + s * 11.5, 104 + y, 129, 8.6, CREME, MEIA, CASCO, l)
    for x, yy, r in ((-13, 80, 2.4), (-8, 74, 1.9), (12, 78, 2.4), (15, 87, 2), (-16, 90, 2), (8, 73, 1.8), (-11, 97, 1.8), (12, 97, 1.8)):
        elipse(d, c + x, yy + y, r, r * 0.8, CLARO)
    b = (4 if corre else 2.5) * math.sin(fase)  # rabo
    forma(d, espelho(c, [(5, 88 + y), (8.6, 97 + y), (6, 107 + y), (2, 111 + y)]), CLARO)
    forma(d, [(c - 3.6, 86 + y), (c + 3.6, 86 + y), (c + 5 + b, 95 + y), (c + b * 1.4, 104 + y), (c - 5 + b, 95 + y)], (56, 42, 48))
    forma(d, [(c - 1.6, 87 + y), (c + 2, 87 + y), (c + 2 + b * 0.8, 94 + y), (c - 1.6 + b * 0.8, 94 + y)], CREME3)
    return fechar(contorno(im, 1.25), Image.new("RGBA", im.size, (0, 0, 0, 0)), 0, [(c + s * 28, 44 + y - 38, 2.6 + 1.2 * math.sin(fase + s)) for s in (-1, 1)])


def halo(im_l, im_a, pinta):
    b, db = tela(im_l, im_a)
    pinta(db)
    return b


def guara_frente(q):
    corre, fase = ritmo(q)
    pulo = 2.4 * abs(math.sin(fase)) if corre else 0.5 * math.sin(fase)
    e, dd = (max(0, math.sin(fase)) * 10, max(0, -math.sin(fase)) * 10) if corre else (0, 0)
    im, d = tela(100, 132)
    c, y = 50, -pulo

    def fogos(dq):
        chama(dq, c + 30, 98 + y, 7, 32, fase + 1, 3, 5 * math.sin(fase))
    fio(d, [(c + 10, 92 + y), (c + 22, 98 + y), (c + 31, 95 + y)], lambda u: 10 - 3 * u, AZUL3)
    fogos(d)
    for s, l in ((-1, dd), (1, e)):
        perna(d, c + s * 10, 94 + y, 121, 6.6, AZUL3, (26, 24, 42), MEIA, l * 0.8, True)
    forma(d, espelho(c, [(9, 66 + y), (19, 78 + y), (19, 94 + y), (12, 106 + y)]), AZUL3)
    for s, l in ((-1, e), (1, dd)):
        perna(d, c + s * 8.6, 96 + y, 129, 8.6, AZUL, MEIA, MEIA, l, True)
        for k in (0, 1):
            yy = 116 - l + k * 5.5
            d.polygon(e4([(c + s * 8.6 - 2, yy + 2.6), (c + s * 8.6 + 0.5, yy - 2), (c + s * 8.6 + 2, yy + 0.6)]), fill=FOGO[2])
    tufos(d, c, 86 + y, 17, 17, 15, AZUL, 5, 0.15)
    tufos(d, c, 88 + y, 10, 13, 11, AZUL2, 5, 0.1)
    tufos(d, c, 68 + y, 20, 13, 15, AZUL3, 6)
    tufos(d, c, 67 + y, 17.6, 11, 14, AZUL, 5, 0.2)
    for s in (-1, 1):
        orelha(d, c + s * 8, 52 + y, s, 21, 8, AZUL, (206, 226, 255), 64 + (4 * math.sin(fase) if not corre else 0))
    forma(d, espelho(c, [(6, 47 + y), (13, 53 + y), (15, 61 + y), (9, 69 + y), (5.6, 76 + y), (2.6, 79 + y)]), AZUL)
    for s in (-1, 1):
        d.polygon(e4([(c + s * 13, 58 + y), (c + s * 21, 64 + y), (c + s * 14, 65 + y), (c + s * 17, 70 + y), (c + s * 9, 69 + y)]), fill=AZUL)
        d.polygon(e4([(c + s * 3.4, 60 + y), (c + s * 11, 55.4 + y), (c + s * 11.6, 60 + y), (c + s * 6.6, 62.4 + y)]), fill=(255, 255, 255))
        olho(d, c + s * 7.8, 59.4 + y, 2.6, (40, 150, 230))
        d.line(e4([(c + s * 2.6, 58.4 + y), (c + s * 12, 53.6 + y)]), fill=(26, 24, 58), width=6)
        d.polygon(e4([(c + s * 13, 62 + y), (c + s * 17, 60 + y), (c + s * 12.6, 66 + y)]), fill=FOGO[2])
        d.polygon(e4([(c + s * 4, 52 + y), (c + s * 7, 48.6 + y), (c + s * 7.6, 52 + y)]), fill=FOGO[2])
    d.polygon(e4([(c, 46 + y), (c + 2.4, 51 + y), (c, 56 + y), (c - 2.4, 51 + y)]), fill=FOGO[3])
    forma(d, espelho(c, [(3.4, 63 + y), (5.6, 71 + y), (4.6, 77 + y), (1.8, 79 + y)]), AZUL2)
    forma(d, espelho(c, [(4.8, 74.6 + y), (4, 78 + y), (1.6, 79.6 + y)]), (40, 38, 62))
    forma(d, espelho(c, [(3.4, 70 + y), (3.6, 72.4 + y), (1, 75 + y)]), (24, 20, 34))
    elipse(d, c - 1.2, 71.2 + y, 1.1, 0.7, (190, 200, 230))
    elipse(d, c, 90 + y, 4.8, 4.8, AURO3)
    elipse(d, c, 89.6 + y, 4.2, 4.2, AURO)
    cristal(d, c, 89.6 + y, 2.6)
    return fechar(contorno(im, 1.25), halo(100, 132, fogos), 0.7)


def guara_juba(q):
    """A juba de fogo vista de frente: fica atrás de quem monta."""
    corre, fase = ritmo(q)
    y = -2.4 * abs(math.sin(fase)) if corre else -0.5 * math.sin(fase)
    im, d = tela(100, 132)

    def fogos(dq):
        chama(dq, 50, 66 + y, 26, 62, fase, 8)
    fogos(d)
    return fechar(contorno(im, 1.25), halo(100, 132, fogos), 0.7)


def guara_costas(q):
    corre, fase = ritmo(q)
    pulo = 2.4 * abs(math.sin(fase)) if corre else 0.5 * math.sin(fase)
    e, dd = (max(0, math.sin(fase)) * 11, max(0, -math.sin(fase)) * 11) if corre else (0, 0)
    im, d = tela(100, 132)
    c, y = 50, -pulo
    b = (5 if corre else 3) * math.sin(fase)

    def fogos(dq):
        chama(dq, c, 62 + y, 25, 58, fase, 8)

    def rabo(dq):
        chama(dq, c + 27 + b, 112 + y, 6.5, 30, fase + 1, 3, 3)
    for s in (-1, 1):
        orelha(d, c + s * 8, 52 + y, s, 21, 8, AZUL3, AZUL, 64)
    fogos(d)
    forma(d, espelho(c, [(6, 48 + y), (13, 56 + y), (15, 68 + y)]), AZUL)
    for s, l in ((-1, dd), (1, e)):
        perna(d, c + s * 7, 98 + y, 122, 7.4, AZUL3, (26, 24, 42), MEIA, l * 0.8, True)
    tufos(d, c, 72 + y, 20, 13, 15, AZUL3, 6)
    tufos(d, c, 71 + y, 17, 11, 13, AZUL, 5, 0.2)
    forma(d, espelho(c, [(10, 72 + y), (17, 80 + y), (19, 93 + y), (15, 107 + y), (5, 109 + y)]), AZUL)
    for s, l in ((-1, e), (1, dd)):
        forma(d, [(c + s * 4, 92 + y), (c + s * 16, 86 + y), (c + s * 18, 100 + y), (c + s * 14, 113 + y - l * 0.3), (c + s * 7, 112 + y - l * 0.3)], AZUL)
        perna(d, c + s * 11, 104 + y, 129, 8.6, AZUL, MEIA, MEIA, l, True)
        for k in (0, 1):
            yy = 118 - l + k * 5
            d.polygon(e4([(c + s * 11 - 2, yy + 2.6), (c + s * 11 + 0.5, yy - 2), (c + s * 11 + 2, yy + 0.6)]), fill=FOGO[2])
    rabo(d)
    cauda = [(c, 88 + y), (c + 3 + b * 0.2, 98 + y), (c + 11 + b * 0.6, 108 + y), (c + 22 + b, 112 + y), (c + 29 + b, 108 + y)]
    fio(d, cauda, lambda u: 7 + 6 * math.sin(u * math.pi), AZUL3)
    fio(d, [(x - 0.6, yy - 1.4) for x, yy in cauda], lambda u: 5 + 4.4 * math.sin(u * math.pi), AZUL2)

    def tudo(dq):
        fogos(dq)
        rabo(dq)
    return fechar(contorno(im, 1.25), halo(100, 132, tudo), 0.7)


if __name__ == "__main__":
    for nome, fr, co in (("cervo", cervo_frente, cervo_costas), ("guara", guara_frente, guara_costas)):
        f = lado(nome)
        salvar(f, nome + "_lado")
        l = f.width // (PARADO + CORRE)
        icone(f.crop((0, 0, l, f.height)), nome)
        salvar(folha([fr(q) for q in range(PARADO + CORRE)]), nome + "_frente")
        salvar(folha([co(q) for q in range(PARADO + CORRE)]), nome + "_costas")
        if nome == "guara":
            salvar(folha([guara_juba(q) for q in range(PARADO + CORRE)]), "guara_juba")
        print(nome, "quadro de lado:", l, f.height)
