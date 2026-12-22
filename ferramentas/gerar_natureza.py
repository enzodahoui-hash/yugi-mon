#!/usr/bin/env python3
"""Árvores, pinheiros, pedras, minérios, arbustos, cerca-viva, cerca, pilares e o Portão Selado em versão nítida.

Usa as peças de gerar_predios_ozne.py. Salva <nome>_hd.png e <nome>.png (1/3, que diz o tamanho no mapa).
Uso: python ferramentas/gerar_natureza.py [nome...]      Precisa de numpy e scipy.
"""
import math
import sys

from gerar_praca_ozne import PEDRA, elipse, poli
from gerar_predios_ozne import S, CORAL, FERRO, MADEIRA, NOITE, OURO, ROSA, VIOLETA, Obra, Rampa, luz_redonda, reto

FOLHA = Rampa("#123c2c", "#1d6036", "#2f8a3c", "#55b446", "#96dc58", "#d4f48a")
FOLHA2 = Rampa("#0f3a38", "#175c4a", "#25865a", "#45b068", "#86d886", "#c8f6b0")
FOLHA3 = Rampa("#26401a", "#3d6a22", "#64962c", "#94c03c", "#c8e258", "#f2f89a")
OUTONO = Rampa("#6a1e1c", "#a03a1e", "#d8642a", "#f29a38", "#ffcc58", "#fff0a0")
OUTONO2 = Rampa("#6a2c14", "#a4581c", "#d88e2a", "#f2be40", "#ffe27a", "#fff8c0")
PINHO = Rampa("#0c2a30", "#124440", "#1c664e", "#2f8c5a", "#5cb46c", "#a4dc90")
PINHO2 = Rampa("#0e2c26", "#174a34", "#28703e", "#46944a", "#7cbc5c", "#bce488")
TRONCO = Rampa("#2c1a1c", "#4e3028", "#7a4e36", "#a67448", "#d0a068")
ESCURO = (16, 34, 34)
RUBRO = (62, 20, 24)


def copa(o, lobos, rampa, tinta=ESCURO, semente=0, folha=2.6):
    """Folhagem em tufos: cada lobo (x, y, r) é um monte de folhas com luz no alto à esquerda. Pinta de trás para a frente."""
    r = o.r
    im, d = o.folha()
    P = lambda x, y, a, b, c: d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=c)
    y0 = min(y - q for _, y, q in lobos)
    y1 = max(y + q for _, y, q in lobos)
    for x, y, q in lobos:
        alto = 1 - (y - y0) / (y1 - y0)                 # quanto mais no alto, mais claro
        t0 = 0.16 + 0.22 * alto
        n = max(9, int(q * 1.5))
        # borda recortada em folhas e sombra embaixo
        P(x, y, q * 0.96, q * 0.92, rampa(t0, 11))
        for i in range(n):
            a = 2 * math.pi * (i + r.random() * 0.5) / n
            k = folha * r.uniform(0.85, 1.35)
            P(x + math.cos(a) * q * 0.93, y + math.sin(a) * q * 0.88, k, k * 0.85, rampa(t0 - 0.05 + 0.07 * (math.sin(a) < 0), 11))
        # três camadas de luz, cada vez menores e mais para cima e para a esquerda
        for k, (raio, dx, dy, t) in enumerate(((0.78, 0.10, 0.12, 0.17), (0.56, 0.20, 0.24, 0.33), (0.30, 0.30, 0.38, 0.52))):
            cx, cy, cr = x - q * dx, y - q * dy, q * raio
            P(cx, cy, cr * 0.92, cr * 0.82, rampa(t0 + t, 11))
            m = max(7, int(cr * 1.4))
            for i in range(m):
                a = 2 * math.pi * (i + r.random() * 0.6) / m
                w = folha * r.uniform(0.7, 1.1)
                P(cx + math.cos(a) * cr * 0.92, cy + math.sin(a) * cr * 0.80, w, w * 0.75, rampa(t0 + t, 11))
        for i in range(int(q * 0.9)):                     # folhas soltas claras e escuras
            a, w = r.uniform(0, 2 * math.pi), q * math.sqrt(r.random()) * 0.86
            px, py = x + math.cos(a) * w, y + math.sin(a) * w
            luz = -(math.cos(a) * 0.6 + math.sin(a) * 0.8) * w / q
            P(px, py, 1.7, 1.1, rampa(t0 + 0.20 + luz * 0.42 + r.choice((-0.10, 0.12)), 11))
        d.arc([(x - q) * S, (y - q) * S, (x + q) * S, (y + q) * S], 20, 120, fill=rampa(t0 - 0.12, 11), width=int(1.6 * S))
    o.por(im, 1.5, 0.45, 1, 6, tinta)


def tronco(o, cx, y0, y1, w, abre=5, rampa=TRONCO, galhos=True):
    pts = [(cx - w * 0.42, y0), (cx + w * 0.42, y0), (cx + w * 0.5, y1 - 9), (cx + w * 0.5 + abre, y1 - 1), (cx + w * 0.3, y1 - 2.5), (cx, y1 + 0.5),
           (cx - w * 0.3, y1 - 2.5), (cx - w * 0.5 - abre, y1 - 1), (cx - w * 0.5, y1 - 9)]
    im, d = o.folha()
    d.polygon([(x * S, y * S) for x, y in pts], fill=rampa(0.52))
    m = im.getchannel("A")
    d.polygon([(x * S, y * S) for x, y in ((cx - w, y0), (cx - w * 0.2, y0), (cx - w * 0.22, y1), (cx - w * 2, y1))], fill=rampa(0.76))
    d.polygon([(x * S, y * S) for x, y in ((cx + w * 0.18, y0), (cx + w, y0), (cx + w * 2, y1), (cx + w * 0.24, y1))], fill=rampa(0.26))
    for k in range(int((y1 - y0) / 4)):
        x, y = cx + o.r.uniform(-w * 0.4, w * 0.4), y0 + 4 * k + o.r.uniform(0, 3)
        d.line([(x * S, y * S), ((x + o.r.uniform(-0.8, 0.8)) * S, (y + 5) * S)], fill=rampa(o.r.choice((0.15, 0.95))), width=S)
    o.recortar(im, m)
    o.por(im, 1.4, 0)
    if galhos:
        for s in (-1, 1):
            o.viga(cx + s * w * 0.2, y0 + 8, cx + s * w * 1.5, y0 - 3, w * 0.42, rampa, 1.1, 0)


def capim(o, xs, y, rampa=FOLHA):
    im, d = o.folha()
    for x in xs:
        for k in (-1, 0, 1):
            h = o.r.uniform(4, 7.5)
            d.polygon([((x + k * 2 - 1) * S, y * S), ((x + k * 2 + 1) * S, y * S), ((x + k * 3.4) * S, (y - h) * S)], fill=rampa(0.55 + 0.18 * (k < 0) - 0.12 * (k > 0)))
    o.por(im, 0.8, 0, tinta=ESCURO)


def arvore(nome, lobos, rampa, semente, tinta=ESCURO, frutas=None, w=9, flores=None):
    o = Obra(96, 120, semente)
    tronco(o, 48, 74, 118, w)
    copa(o, lobos, rampa, tinta)
    r = o.r
    if frutas or flores:
        for i in range(9 if frutas else 26):
            x, y, q = r.choice(lobos)
            a, k = r.uniform(0, 2 * math.pi), q * r.uniform(0.2, 0.75)
            if frutas:
                o.bola(x + math.cos(a) * k, y + math.sin(a) * k, 2.7, frutas, 0.9, 0.35)
            else:
                elipse(o, x + math.cos(a) * k, y + math.sin(a) * k, 1.8, 1.6, flores(r.uniform(0.55, 1.0)), 0)
    capim(o, (33, 63), 118.5)
    o.salvar(nome, 200)


REDONDA = [(48, 66, 24), (26, 60, 19), (70, 60, 19), (18, 44, 15), (78, 44, 15), (34, 32, 19), (63, 32, 18), (48, 46, 23), (47, 20, 16)]
LARGA = [(48, 62, 21), (22, 62, 17), (75, 61, 17), (14, 48, 12), (82, 47, 12), (30, 42, 20), (66, 40, 20), (48, 50, 20), (44, 24, 17), (60, 27, 14)]
ALTA = [(48, 72, 20), (32, 66, 17), (64, 66, 17), (28, 48, 17), (68, 48, 16), (48, 52, 21), (36, 32, 16), (60, 31, 15), (48, 18, 14)]
TORTA = [(44, 68, 20), (24, 64, 17), (66, 62, 18), (80, 52, 13), (18, 48, 14), (56, 44, 21), (34, 40, 19), (68, 34, 14), (44, 22, 15)]


def pinheiro(nome, rampa, semente, alt=0, w=1.0):
    o = Obra(96, 132, semente)
    r = o.r
    tronco(o, 48, 100, 130, 9, 4, galhos=False)
    capim(o, (36, 61), 130.5, FOLHA2)
    n = 6
    for k in range(n):                       # de baixo para cima: cada saia cobre a de baixo
        f = k / (n - 1)
        meia = (40 - 29 * f) * w
        yb = 113 - 80 * f + alt
        yt = yb - 34 + 6 * f
        dentes = int(11 - 5 * f)
        pts = [(48, yt)]
        for i in range(dentes + 1):
            u = i / dentes
            x = 48 + meia * (1 - 2 * u)
            y = yb - abs(1 - 2 * u) * 1.5 + 5 * math.sin(math.pi * u)
            pts.append((x, y + r.uniform(-1, 1)))
            if i < dentes:
                pts.append((48 + meia * (1 - 2 * (u + 0.5 / dentes)), y - 5.5 + r.uniform(-1, 1)))
        im, d = o.folha()
        d.polygon([(x * S, y * S) for x, y in pts], fill=rampa(0.34 + 0.10 * f, 11))
        m = im.getchannel("A")
        d.polygon([(x * S, y * S) for x, y in ((48, yt), (48 - meia * 1.3, yb + 9), (48 - meia * 0.22, yb + 9))], fill=rampa(0.54 + 0.12 * f, 11))
        d.polygon([(x * S, y * S) for x, y in ((48, yt), (48 + meia * 0.40, yb + 9), (48 + meia * 1.3, yb + 9))], fill=rampa(0.20 + 0.08 * f, 11))
        for i in range(int(meia * 0.85)):         # agulhas
            u = r.uniform(-0.92, 0.92)
            v = r.uniform(0.25, 1.0)
            x, y = 48 + meia * u * v, yt + (yb - yt) * v
            t = 0.42 + 0.12 * f - u * 0.30 + r.uniform(-0.05, 0.16)
            d.line([(x * S, y * S), ((x + u * 3.4) * S, (y + 4.6) * S)], fill=rampa(t, 11), width=int(1.4 * S))
        o.recortar(im, m)
        o.por(im, 1.3, 0.5, 0, 7, ESCURO)
    o.salvar(nome, 200)


def facetas(o, partes, rampa, contorno=1.5, sombra=0.35):
    """Pedra lapidada: [(pontos, tom)], tudo num contorno só."""
    im, d = o.folha()
    for pts, t in partes:
        d.polygon([(x * S, y * S) for x, y in pts], fill=rampa(t, 11), outline=rampa(t, 11))
    o.por(im, contorno, sombra)


def bloco(o, cx, base, w, h, rampa):
    P = lambda *q: [(cx + a * w, base - b * h) for a, b in q]
    facetas(o, [
        (P((-0.50, 0.0), (-0.46, 0.42), (-0.24, 0.12), (-0.20, 0.0)), 0.46),
        (P((-0.46, 0.42), (-0.28, 0.80), (-0.06, 0.56), (-0.24, 0.12)), 0.66),
        (P((-0.28, 0.80), (0.02, 1.0), (0.22, 0.84), (-0.06, 0.56)), 0.92),
        (P((-0.24, 0.12), (-0.06, 0.56), (0.18, 0.44), (0.16, 0.0), (-0.20, 0.0)), 0.54),
        (P((-0.06, 0.56), (0.22, 0.84), (0.40, 0.56), (0.18, 0.44)), 0.70),
        (P((0.18, 0.44), (0.40, 0.56), (0.50, 0.22), (0.46, 0.0), (0.16, 0.0)), 0.30)], rampa)


def rocha():
    o = Obra(48, 48, 61)
    bloco(o, 24, 46, 42, 34, PEDRA)
    o.viga(15, 24, 19, 32, 1.1, Rampa("#4a4660", "#4a4660"), 0, 0)
    o.viga(19, 32, 17, 37, 1.1, Rampa("#4a4660", "#4a4660"), 0, 0)
    o.hera([(7, 43), (18, 44.5)], 2.4)
    capim(o, (41,), 46.5)
    o.salvar("rocha")


MINERIO = {
    "branca": Rampa("#6f7a94", "#a4b2c8", "#d4dfec", "#f2f8ff", "#ffffff"),
    "verde": Rampa("#0c4a34", "#168058", "#30bc78", "#7cecA4".lower(), "#e0ffe8"),
    "azul": Rampa("#16327c", "#2a5cc8", "#4a94f4", "#94ceff", "#eaf8ff"),
    "amarela": Rampa("#8a4a10", "#cc821c", "#f8bc38", "#ffe47c", "#fffce0"),
    "vermelha": Rampa("#6a1024", "#b0203c", "#ee4656", "#ff9690", "#ffe8e0"),
}
ROCHA_MINA = Rampa("#241e2e", "#3e3648", "#5e5468", "#847a8c", "#b2a8b4")


def minerio(tipo):
    """Pedra de mineração: quanto mais rara, mais cristais e mais luz."""
    o = Obra(54, 54, 70 + len(tipo))
    c = MINERIO[tipo]
    rara = ("branca", "verde", "azul", "amarela", "vermelha").index(tipo)
    bloco(o, 27, 51, 46, 30, ROCHA_MINA)
    if rara >= 2:
        o.brilho(27, 28, 30, c.c[3], 0.16 + 0.07 * rara)
    pontas = [(27, 24, 6.4), (17, 30, 4.8), (37.5, 30, 5.0), (10.5, 38, 3.4), (45, 38, 3.6), (23, 37, 3.8), (33, 38.5, 3.4)][:3 + rara]
    for x, y, q in sorted(pontas, key=lambda p: p[1]):
        o.cristal(x, y, q, c, 1.9)
    for x, y in ((14, 46), (30, 47), (41, 46)):
        o.cristal(x, y, 1.9, c, 1.0)
    o.salvar("pedra_" + tipo, 200)


def arbusto(nome, frutas):
    o = Obra(54, 51, 81)
    copa(o, [(27, 36, 13), (13, 37, 11), (41, 37, 11), (19, 25, 12), (36, 25, 12), (28, 18, 10)], FOLHA2, folha=2.2)
    if frutas:
        for x, y in ((12, 36), (21, 23), (32, 17), (38, 28), (27, 33), (44, 38), (19, 41), (34, 42)):
            o.bola(x, y, 3.0, CORAL, 0.9, 0.35)
    o.salvar(nome, 200)


def cerca_viva(nome, semente, flor):
    o = Obra(48, 57, semente)
    im, d = o.folha()
    d.rectangle([0, 18 * S, 48 * S, 56 * S], fill=FOLHA(0.16))
    o.por(im, 0, 0, tinta=ESCURO)
    lobos = [(x, y, 9.5) for y in (49, 38, 27) for x in (0 if y != 38 else 6, 12 if y != 38 else 18, 24 if y != 38 else 30, 36 if y != 38 else 42, 48)] + [(x, 17, 9) for x in (2, 13, 25, 36, 46)]
    copa(o, lobos, FOLHA, folha=2.2)
    for i in range(7):
        elipse(o, o.r.uniform(4, 44), o.r.uniform(12, 46), 1.9, 1.8, flor(o.r.uniform(0.6, 1.0)), 0.5)
    o.salvar(nome, 200)


def cerca(liga):
    """Cerca que se liga às vizinhas: 1 cima, 2 direita, 4 baixo, 8 esquerda. O pé do mourão fica no meio da célula."""
    o = Obra(48, 72, 90 + liga)
    cx, pe = 24, 58
    if liga & 1:
        o.poste(cx - 2.6, -2, cx + 2.6, 38, MADEIRA, 1.2, 0.25, 0.74)
    for x0, x1, m in ((-2, cx, 8), (cx, 50, 2)):
        if liga & m:
            for y in (34, 46):
                o.barra(x0, y, x1, y + 5.4, MADEIRA, 1.2, 0.3, 0.70)
    o.poste(cx - 4.6, 29, cx + 4.6, pe, MADEIRA, 1.4, 0.35, 0.58)
    poli(o, [(cx - 5.4, 30), (cx, 23.5), (cx + 5.4, 30), (cx + 5.4, 32), (cx - 5.4, 32)], MADEIRA(0.92), 1.2, 0.25, [([(cx, 22), (cx + 7, 30), (cx + 7, 33), (cx, 33)], MADEIRA(0.62))])
    if liga & 4:
        o.poste(cx - 2.6, 35, cx + 2.6, 74, MADEIRA, 1.2, 0.3, 0.74)
    else:
        capim(o, (cx - 6, cx + 6), pe + 1)
    for y in (36.7, 48.7):
        if liga & 10 and not (liga & 4):
            elipse(o, cx, y, 1.2, 1.2, FERRO(0.8), 0.6)
    o.salvar("cerca_%d" % liga, 120)


def pilar(quebrado):
    o = Obra(54, 102, 95 + quebrado)
    cx, topo = 27, 46 if quebrado else 12
    o.barra(4, 93, 50, 101, PEDRA, 1.4, 0, 0.60)
    o.barra(8, 86, 46, 93, PEDRA, 1.3, 0.3, 0.70)
    im, d = o.folha()
    for i in range(7):
        a, b = 11 + 32 * i / 7, 11 + 32 * (i + 1) / 7
        t = 0.30 + luz_redonda((i + 0.5) / 7) * 0.62
        y0 = topo + ((9, 2, 6, -3, 5, 12, 16)[i] if quebrado else 0)
        d.polygon([(a * S, y0 * S), (b * S - 1, (y0 + (4 if quebrado else 0)) * S), (b * S - 1, 87 * S), (a * S, 87 * S)], fill=PEDRA(t))
        d.line([(a * S, y0 * S), (a * S, 87 * S)], fill=PEDRA(t - 0.24), width=S)
    o.por(im, 1.5, 0.3)
    for pts in (((20, 58), (24, 64), (21, 70)), ((36, 72), (32, 77), (34, 83))):
        for a, b in zip(pts, pts[1:]):
            o.viga(*a, *b, 1.2, Rampa("#4a4660", "#4a4660"), 0, 0)
    if not quebrado:
        o.barra(9, 10, 45, 16, PEDRA, 1.3, 0.4, 0.74)
        o.barra(5, 2, 49, 10, PEDRA, 1.4, 0.4, 0.80)
        o.simbolo("estrela", cx, 28, 5.5, VIOLETA)
        o.hera([(44, 88), (43, 74), (39, 62), (41, 52)], 2.8)
    else:
        bloco(o, 43, 101, 15, 10, PEDRA)
        o.hera([(12, 88), (13, 76), (18, 66)], 3)
    o.hera([(6, 99), (17, 99)], 2.4)
    o.salvar("pilar_quebrado" if quebrado else "pilar")


def portao():
    """O Portão Selado: arco de pedra negra, véu arcano preso por correntes e o selo do Eclipse."""
    o = Obra(120, 156, 99)
    cx, P = 60, NOITE
    o.por(o.pedras(reto(8, 34, 112, 152), 9, 8, PEDRA, lambda u, v=0: 0.44 - 0.14 * u, 0.07, musgo=0.4), 1.6, 0)
    poli(o, [(4, 34), (18, 20), (44, 10), (60, 6), (76, 10), (102, 20), (116, 34)], PEDRA(0.62), 1.6, 0.4, [([(60, 0), (120, 0), (120, 40), (60, 40)], PEDRA(0.44))])
    o.barra(2, 33, 118, 40, PEDRA, 1.4, 0.4, 0.70)
    # véu
    im, d = o.folha()
    pts = o.arco_pts(cx, 52, 60, 150, 0.12)
    d.polygon([(x * S, y * S) for x, y in pts], fill=VIOLETA(0.10))
    m = im.getchannel("A")
    for k, t in enumerate((0.20, 0.34, 0.50, 0.68, 0.88)):
        q = 1 - k * 0.19
        d.ellipse([(cx - 31 * q) * S, (100 - 50 * q) * S, (cx + 31 * q) * S, (100 + 50 * q) * S], fill=VIOLETA(t))
    for k in range(16):
        a = k * 0.72
        w = 6 + k * 2.2
        d.arc([(cx - w) * S, (100 - w * 1.5) * S, (cx + w) * S, (100 + w * 1.5) * S], int(a * 57) % 360, int(a * 57) % 360 + 70, fill=VIOLETA(0.95 if k % 3 == 0 else 0.45), width=int(1.4 * S))
    o.recortar(im, m)
    o.por(im, 1.4, 0)
    o.arco_pedras(cx, 52, 60, 150, 11, P, 13, 0.12, 6)
    o.brilho(cx, 98, 62, (176, 110, 255), 0.30)
    for s in (-1, 1):                                            # colunas com runas acesas
        x = cx + s * 48
        o.poste(x - 7, 44, x + 7, 146, P, 1.4, 0.4, 0.66)
        o.barra(x - 10, 40, x + 10, 48, P, 1.4, 0.35, 0.8)
        o.barra(x - 10, 142, x + 10, 152, P, 1.4, 0.35, 0.8)
        for y, n in ((62, "lua"), (84, "estrela"), (106, "lua"), (128, "estrela")):
            o.simbolo(n, x, y, 4.6, VIOLETA)
    for x0, y0, x1, y1 in ((22, 60, 98, 140), (98, 60, 22, 140)):    # correntes
        n = 17
        for i in range(n):
            x, y = x0 + (x1 - x0) * (i + 0.5) / n, y0 + (y1 - y0) * (i + 0.5) / n + 5 * math.sin(math.pi * i / n)
            im, d = o.folha()
            a, b = (3.6, 2.6) if i % 2 else (2.6, 3.6)
            d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], outline=FERRO(0.86 if i % 2 else 0.62), width=int(1.6 * S))
            o.por(im, 0.7, 0.3, 1, 2)
    o.bola(cx, 103, 14, P, 1.5, 0.5)
    o.bola(cx, 103, 11, OURO, 1.0, 0)
    elipse(o, cx, 103, 8.4, 8.4, P(0.16), 0.8)
    o.simbolo("lua", cx, 103, 6.6, VIOLETA)
    o.cristal(cx, 21, 5.5, VIOLETA, 1.5)
    o.hera([(10, 150), (12, 130), (9, 112)], 3.4)
    o.hera([(108, 36), (112, 52), (109, 66)], 3.2)
    o.barra(1, 149, 119, 155, PEDRA, 1.3, 0.3, 0.60)
    o.salvar("portao")


TODOS = {
    "arvore_0": lambda: arvore("arvore_0", REDONDA, FOLHA, 1),
    "arvore_1": lambda: arvore("arvore_1", LARGA, FOLHA2, 2),
    "arvore_2": lambda: arvore("arvore_2", ALTA, FOLHA3, 3),
    "arvore_3": lambda: arvore("arvore_3", TORTA, FOLHA, 4, frutas=CORAL),
    "arvore_4": lambda: arvore("arvore_4", REDONDA, FOLHA2, 5, flores=ROSA),
    "arvore_outono": lambda: arvore("arvore_outono", LARGA, OUTONO, 6, RUBRO),
    "arvore_outono_1": lambda: arvore("arvore_outono_1", ALTA, OUTONO2, 7, RUBRO),
    "pinheiro_0": lambda: pinheiro("pinheiro_0", PINHO, 11),
    "pinheiro_1": lambda: pinheiro("pinheiro_1", PINHO2, 12, 0, 0.88),
    "pinheiro_2": lambda: pinheiro("pinheiro_2", PINHO, 13, 6, 1.06),
    "rocha": rocha, "arbusto": lambda: arbusto("arbusto", True), "arbusto_vazio": lambda: arbusto("arbusto_vazio", False),
    "cerca_viva_0": lambda: cerca_viva("cerca_viva_0", 40, ROSA), "cerca_viva_1": lambda: cerca_viva("cerca_viva_1", 41, OURO),
    "pilar": lambda: pilar(False), "pilar_quebrado": lambda: pilar(True), "portao": portao,
}
TODOS.update({"pedra_" + t: (lambda t=t: minerio(t)) for t in MINERIO})
TODOS.update({"cerca_%d" % k: (lambda k=k: cerca(k)) for k in range(16)})

if __name__ == "__main__":
    for n in sys.argv[1:] or TODOS:
        TODOS[n]()
