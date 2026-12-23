"""Baús Espirituais (o comum, roxo e prata, e o Dourado, azul-noite e ouro) e o ícone da Essência Arcana.

Pedido do dono (23/12): os baús antigos eram "muito básicos". Cada baú sai em camadas para a abertura
(ui/abertura_bau.gd): _corpo (a caixa), _tampa (fechada) e _aberta (a tampa de pé, vista por dentro, e a boca).
As três têm 512x512 e o mesmo encaixe; o ícone da mochila é a soma de corpo e tampa em 128x128.
Uso: python ferramentas/gerar_baus_espirituais.py
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "itens")
L = 384        # o desenho é pensado em 384 unidades
Z = 4          # desenhado em 4x e reduzido
N = L * Z
CX = 192

TEMAS = {
    "bau_espiritual": {
        "contorno": "#1a0f38", "esmalte": ["#2b1a66", "#40288f", "#5a3cb8", "#7b5ada"],
        "metal": ["#5c5a86", "#a6a5cf", "#dcdcf6", "#ffffff"], "luz": "#6ff2ff", "luz2": "#d9fdff",
        "forro": ["#1b0c40", "#371a78", "#5b30b0"], "asas": False},
    "bau_espiritual_dourado": {
        "contorno": "#24102a", "esmalte": ["#141a4e", "#1f2c78", "#2f44a6", "#4a66d2"],
        "metal": ["#8f4f0c", "#e09a1e", "#ffd45a", "#fff6c8"], "luz": "#ffcf4a", "luz2": "#fffbe0",
        "forro": ["#3c0b2a", "#7a1540", "#b82a50"], "asas": True},
}


def cor(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (a,)


def nova():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))


def masc(pts=None, elipse=None, ret=None, raio=0):
    m = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(m)
    if pts:
        d.polygon([(x * Z, y * Z) for x, y in pts], fill=255)
    if elipse:
        d.ellipse([v * Z for v in elipse], fill=255)
    if ret:
        d.rounded_rectangle([v * Z for v in ret], radius=raio * Z, fill=255)
    return m


def e(*ms):
    r = ms[0]
    for m in ms[1:]:
        r = ImageChops.darker(r, m)
    return r


def ou(*ms):
    r = ms[0]
    for m in ms[1:]:
        r = ImageChops.lighter(r, m)
    return r


def menos(a, b):
    return ImageChops.subtract(a, b)


def mover(m, dx, dy):
    r = Image.new("L", (N, N), 0)
    r.paste(m, (round(dx * Z), round(dy * Z)))
    return r


def engordar(m, px):
    return m.filter(ImageFilter.GaussianBlur(px * Z * 0.62)).point(lambda v: 255 if v > 26 else 0)


def emagrecer(m, px):
    return ImageChops.invert(engordar(ImageChops.invert(m), px))


def por(im, m, c):
    im.paste(Image.new("RGBA", (N, N), c), (0, 0), m)


def peca(im, m, tons, contorno, esp=3.2, luz=2.6, sombra=3.4, dentro=None):
    """Uma peça com contorno, cor de base, fio de luz em cima à esquerda e sombra embaixo à direita."""
    if esp:
        por(im, engordar(m, esp), contorno)
    por(im, m, tons[1])
    if sombra:
        por(im, menos(m, mover(m, -sombra * 0.55, -sombra)), tons[0])
    if luz:
        por(im, menos(m, mover(m, luz * 0.55, luz)), tons[2])
    if dentro:
        por(im, e(m, dentro), tons[3])


def curva(pts, passos=16):
    n, r = len(pts), []
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        if len(p1) > 2:
            p0 = p1
        if len(p2) > 2:
            p3 = p2
        for k in range(passos):
            t = k / passos
            r.append(tuple(0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t
                                  + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
    return r


def chama(cx, cy, s, vira=1):
    """Fogo-espírito: gota com a ponta enrolada. cy é o meio da parte redonda."""
    p = [(0, -2.35, 1), (0.62, -1.25), (1.0, -0.15), (0.78, 0.72), (0, 1.0), (-0.78, 0.72), (-1.0, -0.1), (-0.55, -0.85), (-0.5, -1.4)]
    return curva([(cx + vira * q[0] * s, cy + q[1] * s) + tuple(q[2:]) for q in p])


def lua(cx, cy, r, abre=0.0):
    """Lua crescente deitada, de pontas para cima."""
    fora = masc(elipse=(cx - r, cy - r, cx + r, cy + r))
    d = r * (0.80 - abre)
    return menos(fora, masc(elipse=(cx - d, cy - r * 0.42 - d, cx + d, cy - r * 0.42 + d)))


def brilho(im, m, c, raio, forca=0.9):
    """Luz macia só em volta da marca acesa (runa, joia)."""
    g = m.filter(ImageFilter.GaussianBlur(raio * Z)).point(lambda v: min(255, int(v * forca * 1.6)))
    por(im, e(g, im.getchannel("A")), c)


def linha(pts, larg):
    m = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(m)
    q = [(x * Z, y * Z) for x, y in pts]
    d.line(q, fill=255, width=round(larg * Z), joint="curve")
    for x, y in (q[0], q[-1]):
        r = larg * Z / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m


def voluta(cx, cy, r, vira, giro=0.0, voltas=1.45):
    pts = []
    for k in range(60):
        f = k / 59
        a = giro + f * voltas * math.tau
        q = r * (1 - f * 0.86)
        pts.append((cx + vira * q * math.cos(a), cy + q * math.sin(a)))
    return pts


def domo(topo, base, meia, reto=26):
    """Tampa em arco: laterais retas embaixo e curva em cima."""
    pts = [(CX - meia, base)]
    ry = base - reto - topo
    for k in range(61):
        a = math.pi - math.pi * k / 60
        pts.append((CX + meia * math.copysign(abs(math.cos(a)) ** 0.86, math.cos(a)), base - reto - ry * math.sin(a) ** 0.92))
    pts.append((CX + meia, base))
    return masc(pts)


def rebites(im, pontos, t, r=3.6):
    for x, y in pontos:
        peca(im, masc(elipse=(x - r, y - r, x + r, y + r)), t["m"], t["c"], 1.6, 1.4, 1.4)


def esmalte(im, m, t, y0, y1):
    """Fundo esmaltado em faixas chapadas: claro em cima, fundo embaixo."""
    cs = t["e"]
    por(im, m, cs[1])
    h = y1 - y0
    por(im, e(m, masc(ret=(0, y0, L, y0 + h * 0.30))), cs[2])
    por(im, e(m, masc(ret=(0, y0 + h * 0.74, L, y1 + 40))), cs[0])
    for x in (CX - 104, CX + 30):  # reflexos do esmalte
        por(im, e(m, masc([(x, y0 - 10), (x + 16, y0 - 10), (x - 30, y1 + 10), (x - 46, y1 + 10)])), cs[2])
        por(im, e(m, masc([(x + 24, y0 - 10), (x + 29, y0 - 10), (x - 17, y1 + 10), (x - 22, y1 + 10)])), cs[2])


def acesa(im, m, t, raio=5):
    brilho(im, m, t["l"], raio, 0.55)
    por(im, m, t["l"])
    por(im, emagrecer(m, 0.9), t["l2"])


def corpo(t):
    im = nova()
    c = t["c"]
    topo, base = 212, 338
    m = masc([(CX - 138, topo), (CX + 138, topo), (CX + 126, base), (CX - 126, base)])
    por(im, engordar(m, 5), c)
    esmalte(im, m, t, topo, base)
    por(im, e(m, masc(ret=(0, topo, L, topo + 15))), t["e"][0])  # sombra da tampa
    # volutas de vento-espírito acesas nos dois painéis
    for v in (-1, 1):
        x = CX + v * 57
        acesa(im, e(m, linha(voluta(x, 278, 18, v, 0.6), 4)), t)
        acesa(im, e(m, linha(curva([(x - v * 19, 304, 1), (x - v * 7, 311), (x + v * 6, 309), (x + v * 17, 301, 1)])[:49], 3.4)), t, 4)
        for px, py in ((x + v * 14, 249), (x - v * 1, 252)):
            acesa(im, masc([(px, py - 6), (px + 3.6, py), (px, py + 6), (px - 3.6, py)]), t, 4)
    # colunas de metal
    for v in (-1, 1):
        a, b = CX + v * 96, CX + v * 90
        peca(im, masc([(a - 11, topo - 2), (a + 11, topo - 2), (b + 11, base + 2), (b - 11, base + 2)]), t["m"], c)
        por(im, masc([(a - 2.4, topo + 26), (a + 2.4, topo + 26), (b + 2.4, base - 26), (b - 2.4, base - 26)]), t["m"][0])
        rebites(im, [(a - v * 0.6, topo + 13), (b + v * 0.5, base - 11)], t)
    # cantoneiras em garra
    for v in (-1, 1):
        x, xb = CX + v * 139, CX + v * 127
        peca(im, masc(curva([(x + v * 3, topo - 3, 1), (x + v * 3 - v * 32, topo - 3, 1), (x - v * 18, topo + 18), (x - v * 13, topo + 44, 1), (x - v * 1, topo + 40, 1)])), t["m"], c)
        peca(im, masc(curva([(xb + v * 5, base + 4, 1), (xb - v * 32, base + 4, 1), (xb - v * 20, base - 18), (xb - v * 11, base - 46, 1), (xb + v * 7, base - 40, 1)])), t["m"], c)
    # rodapé e pés
    for v in (-1, 1):
        x = CX + v * 112
        peca(im, masc(curva([(x - 18, base + 2, 1), (x + 18, base + 2, 1), (x + 20 + v * 5, base + 18), (x + 9 + v * 6, base + 27), (x - 9 + v * 6, base + 27), (x - 20 + v * 5, base + 18)])), t["m"], c)
        for k in (-5, 5):
            por(im, linha([(x + k + v * 5, base + 17), (x + k + v * 6, base + 26)], 2.2), c)
    peca(im, masc(ret=(CX - 134, base - 5, CX + 134, base + 9), raio=5), t["m"], c)
    for k in range(-4, 5):
        if k:
            por(im, masc([(CX + k * 24, base - 2), (CX + k * 24 + 5, base + 2), (CX + k * 24, base + 6), (CX + k * 24 - 5, base + 2)]), t["m"][0])
    # boca: régua de metal onde a tampa encosta
    peca(im, masc(ret=(CX - 144, topo - 9, CX + 144, topo + 6), raio=5), t["m"], c)
    return im


def fecho(im, t, cy=222):
    """Escudo do fecho com a joia que guarda o fogo-espírito."""
    c = t["c"]
    esc = masc(curva([(CX - 34, cy - 36, 1), (CX - 14, cy - 41), (CX, cy - 47, 1), (CX + 14, cy - 41), (CX + 34, cy - 36, 1), (CX + 35, cy + 4), (CX + 20, cy + 32), (CX, cy + 47, 1), (CX - 20, cy + 32), (CX - 35, cy + 4)]))
    peca(im, esc, t["m"], c, 4, 3.2, 4)
    por(im, menos(emagrecer(esc, 5.5), emagrecer(esc, 7.5)), t["m"][0])
    r = 21
    por(im, masc(elipse=(CX - r - 4, cy - r - 6, CX + r + 4, cy + r + 2)), c)
    j = masc(elipse=(CX - r, cy - r - 2, CX + r, cy + r - 2))
    por(im, j, t["e"][0])
    por(im, e(j, masc(elipse=(CX - r - 4, cy - r + 8, CX + r + 4, cy + r + 14))), t["e"][1])
    f = masc(chama(CX, cy + 5, 9.5))
    brilho(im, f, t["l"], 5, 0.8)
    por(im, f, t["l"])
    por(im, masc(chama(CX, cy + 8, 5)), t["l2"])
    por(im, masc(elipse=(CX - 15, cy - 17, CX - 7, cy - 10)), cor("#ffffff", 255))


def asas(im, t):
    """Asas de ouro do baú Dourado, presas nas quinas da tampa."""
    for v in (-1, 1):
        ox, oy = CX + v * 128, 186
        for k, (ang, comp, larg) in enumerate(((-18, 50, 13), (-40, 60, 14), (-62, 66, 14), (-84, 58, 12))):
            a = math.radians(ang)
            dx, dy = v * math.cos(a), math.sin(a)
            nx, ny = -dy, dx
            p = [(ox - nx * larg * 0.45, oy - ny * larg * 0.45), (ox + dx * comp * 0.55 - nx * larg * 0.75, oy + dy * comp * 0.55 - ny * larg * 0.75),
                 (ox + dx * comp, oy + dy * comp, 1), (ox + dx * comp * 0.6 + nx * larg * 0.55, oy + dy * comp * 0.6 + ny * larg * 0.55), (ox + nx * larg * 0.45, oy + ny * larg * 0.45)]
            peca(im, masc(curva(p)), t["m"], t["c"], 3, 2.4, 3)


def tampa(t):
    im = nova()
    c = t["c"]
    topo, base = 92, 208
    if t["asas"]:
        asas(im, t)
    m = domo(topo, base, 144)
    por(im, engordar(m, 5), c)
    esmalte(im, m, t, topo, base)
    # nervuras que acompanham a curva
    for v in (-1, 1):
        lado = []
        for k in range(21):
            f = k / 20
            lado.append((CX + v * (97 - 26 * (1 - f) ** 2.2), topo - 4 + (base - topo + 4) * f))
        faixa = e(m, masc([(x - 11, y) for x, y in lado] + [(x + 11, y) for x, y in reversed(lado)]))
        peca(im, faixa, t["m"], c)
        por(im, e(m, linha(lado[5:17], 4.4)), t["m"][0])
        rebites(im, [(CX + v * 96.5, base - 24)], t)
    # aro grosso do arco e régua de baixo
    aro = menos(m, emagrecer(m, 13))
    por(im, e(m, engordar(aro, 2.6)), c)
    peca(im, aro, t["m"], c, 0, 3, 4)
    peca(im, masc(ret=(CX - 147, base - 14, CX + 147, base + 4), raio=6), t["m"], c)
    # brasão: a lua que embala o fogo-espírito
    lu = lua(CX, 146, 30)
    peca(im, lu, t["m"], c, 3.4, 2.4, 3)
    f = masc(chama(CX, 143, 12))
    por(im, engordar(f, 2.6), c)
    brilho(im, f, t["l"], 6, 0.6)
    por(im, f, t["l"])
    por(im, masc(chama(CX, 147, 6.5)), t["l2"])
    for v in (-1, 1):  # estrelas ao lado
        for x, y, s in ((CX + v * 48, 128, 7), (CX + v * 51, 160, 5)):
            acesa(im, e(m, masc([(x, y - s), (x + s * 0.3, y - s * 0.3), (x + s, y), (x + s * 0.3, y + s * 0.3), (x, y + s), (x - s * 0.3, y + s * 0.3), (x - s, y), (x - s * 0.3, y - s * 0.3)])), t, 4)
    # ponta do arco
    peca(im, masc(curva([(CX - 20, topo + 12, 1), (CX - 11, topo - 2), (CX, topo - 21, 1), (CX + 11, topo - 2), (CX + 20, topo + 12, 1), (CX, topo + 17)])), t["m"], c, 4)
    j = masc(elipse=(CX - 5.5, topo - 5, CX + 5.5, topo + 7))
    por(im, engordar(j, 1.8), c)
    acesa(im, j, t, 4)
    fecho(im, t)
    return im


def aberta(t):
    """Tampa de pé, vista por dentro, com a boca acesa do baú."""
    im = nova()
    c = t["c"]
    topo, base = 58, 204
    if t["asas"]:
        a = nova()
        asas(a, t)
        im.alpha_composite(a, (0, 0))
    m = domo(topo, base, 142)
    por(im, engordar(m, 5), c)
    por(im, m, t["m"][1])
    aro = menos(m, emagrecer(m, 13))
    peca(im, aro, t["m"], c, 0, 3, 4)
    dentro = emagrecer(m, 13)
    por(im, dentro, c)
    dentro = emagrecer(m, 16)
    por(im, dentro, t["f"][0])
    for k, (r, tom) in enumerate(((118, t["f"][1]), (86, t["f"][2]))):
        por(im, e(dentro, masc(elipse=(CX - r * 1.12, base - r, CX + r * 1.12, base + r))), tom)
    for v in (-1, 0, 1):  # capitonê do forro
        for y in (104, 136):
            x = CX + v * 52 + (26 if y == 136 and v < 1 else 0)
            if y == 136 and v == 1:
                continue
            por(im, e(dentro, masc(elipse=(x - 3.4, y - 3.4, x + 3.4, y + 3.4))), t["m"][2])
    # a boca: luz subindo do fundo
    boca = masc([(CX - 134, 206), (CX - 118, 184), (CX + 118, 184), (CX + 134, 206), (CX + 134, 220), (CX - 134, 220)])
    por(im, engordar(boca, 3), c)
    por(im, boca, t["l"])
    por(im, e(boca, masc(elipse=(CX - 112, 184, CX + 112, 236))), t["l2"])
    # fogo-espírito espiando para fora
    for x, s, v in ((CX - 84, 13, -1), (CX - 44, 18, 1), (CX + 46, 17, -1), (CX + 86, 12, 1), (CX, 24, 1)):
        por(im, masc(chama(x, 200 - s * 0.3, s, v)), t["l"])
        por(im, masc(chama(x, 203 - s * 0.1, s * 0.6, v)), t["l2"])
    return im


def essencia():
    """Essência Arcana: fogo violeta preso numa redoma com aro de ouro."""
    im = nova()
    c = cor("#1d0b38")
    ouro = [cor(x) for x in ("#8f4f0c", "#e09a1e", "#ffd45a", "#fff6c8")]
    peca(im, masc(curva([(CX - 78, 300, 1), (CX + 78, 300, 1), (CX + 96, 346, 1), (CX - 96, 346, 1)])), ouro, c, 8, 6, 8)
    vid = masc(elipse=(CX - 122, 62, CX + 122, 306))
    por(im, engordar(vid, 9), c)
    por(im, vid, cor("#2f1466"))
    por(im, e(vid, masc(elipse=(CX - 104, 104, CX + 104, 330))), cor("#4a2196"))
    por(im, masc(chama(CX + 2, 214, 62)), cor("#a64dff"))
    por(im, masc(chama(CX + 2, 228, 42, -1)), cor("#dc8cff"))
    por(im, masc(chama(CX + 2, 240, 22)), cor("#fff0ff"))
    por(im, e(vid, menos(masc(elipse=(CX - 110, 74, CX + 110, 294)), masc(elipse=(CX - 90, 84, CX + 134, 312)))), cor("#b9a2ff"))
    por(im, masc(elipse=(CX - 74, 98, CX - 40, 126)), cor("#ffffff"))
    peca(im, masc(ret=(CX - 88, 288, CX + 88, 312), raio=10), ouro, c, 7, 5, 6)
    peca(im, masc(ret=(CX - 26, 42, CX + 26, 72), raio=10), ouro, c, 7, 5, 6)
    return im


def espirito(tom, estrelas):
    """Ícone de "espírito da raridade": fogo-espírito num medalhão, com as pontas de estrela do grau."""
    im = nova()
    c = cor("#170c30")
    claro = tuple(round(v + (255 - v) * 0.55) for v in cor(tom)[:3]) + (255,)
    escuro = tuple(round(v * 0.38) for v in cor(tom)[:3]) + (255,)
    medio = tuple(round(v * 0.62) for v in cor(tom)[:3]) + (255,)
    aro = [medio, cor(tom), claro, (255, 255, 255, 255)]
    peca(im, masc(elipse=(CX - 140, 52, CX + 140, 332)), aro, c, 9, 7, 9)
    dentro = masc(elipse=(CX - 114, 78, CX + 114, 306))
    por(im, engordar(dentro, 6), c)
    por(im, dentro, escuro)
    por(im, e(dentro, masc(elipse=(CX - 96, 150, CX + 96, 342))), medio)
    f = masc(chama(CX, 214, 56))
    por(im, engordar(f, 6), c)
    por(im, f, cor(tom))
    por(im, masc(chama(CX, 228, 38, -1)), claro)
    por(im, masc(chama(CX, 240, 21)), (255, 255, 255, 255))
    for k in range(estrelas):
        x, y, s = CX + (k - (estrelas - 1) / 2) * 62, 334, 32
        pts = [(x + (s if q % 2 == 0 else s * 0.46) * math.sin(q * math.pi / 5), y - (s if q % 2 == 0 else s * 0.46) * math.cos(q * math.pi / 5)) for q in range(10)]
        peca(im, masc(pts), [cor("#e09a1e"), cor("#ffd45a"), cor("#fff6c8"), cor("#ffffff")], c, 7, 4, 5)
    return im


def reliquia(tom, estrelas):
    """Ícone de "relíquia da raridade": amuleto com pedra lapidada e as estrelas do grau."""
    im = nova()
    c = cor("#170c30")
    mistura = lambda k, alvo: tuple(round(v + (alvo - v) * k) for v in cor(tom)[:3]) + (255,)
    ouro = [cor("#8a5a1c"), cor("#d99a35"), cor("#ffd98a"), cor("#fff7dc")]
    aro = masc(elipse=(CX - 40, 18, CX + 40, 98))
    por(im, engordar(aro, 6), c)
    por(im, aro, ouro[1])
    por(im, masc(elipse=(CX - 22, 36, CX + 22, 80)), c)
    oito = lambda r: [(CX + r * math.sin(math.pi / 8 + q * math.pi / 4), 204 - r * math.cos(math.pi / 8 + q * math.pi / 4)) for q in range(8)]
    peca(im, masc(oito(140)), ouro, c, 9, 8, 10)
    por(im, masc(oito(112)), c)
    fora, dentro = oito(104), oito(56)
    for q in range(8):  # facetas: claras em cima à esquerda, escuras embaixo à direita
        a, b = q, (q + 1) % 8
        luz = math.cos((q + 1) * math.pi / 4 + math.pi / 4)
        por(im, masc([fora[a], fora[b], dentro[b], dentro[a]]), mistura(0.42 * luz, 255) if luz > 0 else mistura(-0.55 * luz, 0))
    por(im, masc(dentro), mistura(0.3, 255))
    por(im, masc([(CX - 34, 196), (CX - 12, 160), (CX + 6, 160), (CX - 26, 214)]), (255, 255, 255, 255))
    for k in range(estrelas):
        x, y, s = CX + (k - (estrelas - 1) / 2) * 62, 344, 32
        pts = [(x + (s if q % 2 == 0 else s * 0.46) * math.sin(q * math.pi / 5), y - (s if q % 2 == 0 else s * 0.46) * math.cos(q * math.pi / 5)) for q in range(10)]
        peca(im, masc(pts), [cor("#e09a1e"), cor("#ffd45a"), cor("#fff6c8"), cor("#ffffff")], c, 7, 4, 5)
    return im


def salvar_icone(im, nome):
    x0, y0, x1, y1 = im.getbbox()
    lado = max(x1 - x0, y1 - y0) + 8 * Z
    q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    q.paste(im.crop((x0, y0, x1, y1)), ((lado - (x1 - x0)) // 2, (lado - (y1 - y0)) // 2))
    q.resize((128, 128), Image.LANCZOS).save(os.path.join(SAIDA, nome + ".png"))
    print(nome)


if __name__ == "__main__":
    for nome, tm in TEMAS.items():
        t = {"c": cor(tm["contorno"]), "e": [cor(x) for x in tm["esmalte"]], "m": [cor(x) for x in tm["metal"]],
             "l": cor(tm["luz"]), "l2": cor(tm["luz2"]), "f": [cor(x) for x in tm["forro"]], "asas": tm["asas"]}
        partes = {"_corpo": corpo(t), "_tampa": tampa(t), "_aberta": aberta(t)}
        for k, im in partes.items():
            im.resize((512, 512), Image.LANCZOS).save(os.path.join(SAIDA, nome + k + ".png"), optimize=True)
        junto = partes["_corpo"].copy()
        junto.alpha_composite(partes["_tampa"])
        salvar_icone(junto, nome)
    salvar_icone(essencia(), "essencia_arcana")
    for n, (rar, tom) in enumerate((("incomum", "#5fcf6a"), ("raro", "#4f9dff"), ("epico", "#ff5a5a"), ("lendario", "#ffcc33"))):
        salvar_icone(espirito(tom, n + 1), "espirito_" + rar)
    for n, (rar, tom) in enumerate((("comum", "#b9b9c9"), ("rara", "#4f9dff"), ("epica", "#ff5a5a"), ("lendaria", "#ffcc33"))):
        salvar_icone(reliquia(tom, n + 1), "reliquia_" + rar)
