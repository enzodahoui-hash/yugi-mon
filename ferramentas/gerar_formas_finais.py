"""Formas finais das 5 espécies que ainda não tinham desenho (apareciam em sombra, com um "?").

Cada uma nasce da arte que o jogo já tem da forma anterior: partes do próprio desenho são aumentadas e
repetidas (juba, caudas, chifres, orelhas) e as peças novas (placas de pedra, cristais, raios, folhas) são
desenhadas por cima no mesmo traço. Se chegar uma arte pintada, é só usar "misticos sprite": ela entra no
lugar do PNG e este script não precisa mais rodar para aquela espécie.

Uso: python3 ferramentas/gerar_formas_finais.py [id ...]
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(RAIZ, "jogo", "arte", "criaturas")
M = 260   # margem em volta do desenho de 512
Z = 3     # desenha em 3x e reduz (borda lisa)
LADO = 512 + 2 * M


def carregar(nome):
    return Image.open(os.path.join(ARTE, nome + ".png")).convert("RGBA")


def tela():
    return Image.new("RGBA", (LADO * Z, LADO * Z), (0, 0, 0, 0))


def cor(h, a=255):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def colar(t, im, x, y):
    """Cola uma imagem na escala do desenho (512) com o canto em x, y."""
    g = im.resize((round(im.width * Z), round(im.height * Z)), Image.LANCZOS)
    c = tela()
    c.paste(g, (round((x + M) * Z), round((y + M) * Z)))
    t.alpha_composite(c)


def curva(pts, passos=14):
    """Contorno suave (Catmull-Rom) passando pelos pontos. Ponto com terceiro valor 1 = canto vivo."""
    n = len(pts)
    r = []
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


def forma(t, pts, base, traco, larg=5.0, suave=False, sombra=None, luz=None, detalhes=()):
    """Peça com contorno grosso. sombra/luz: [(pontos, cor)] recortados dentro da peça; detalhes: [(pontos, cor, largura)]."""
    p = curva(pts) if suave else [q[:2] for q in pts]
    e = lambda q: ((q[0] + M) * Z, (q[1] + M) * Z)
    masc = Image.new("L", t.size, 0)
    ImageDraw.Draw(masc).polygon([e(q) for q in p], fill=255)
    cheio = Image.new("RGBA", t.size, cor(base))
    d = ImageDraw.Draw(cheio)
    for pares in (sombra or [], luz or []):
        for pp, c in pares:
            d.polygon([e(q) for q in pp], fill=cor(c))
    for pp, c, lg in detalhes:
        d.line([e(q) for q in pp], fill=cor(c), width=round(lg * Z), joint="curve")
    cheio.putalpha(masc)
    borda = tela()
    db = ImageDraw.Draw(borda)
    laco = [e(q) for q in p]
    db.line(laco + laco[:2], fill=cor(traco), width=round(larg * Z), joint="curve")
    r = larg * Z / 2
    if not suave:
        for x, y in laco:
            db.ellipse((x - r, y - r, x + r, y + r), fill=cor(traco))
    t.alpha_composite(cheio)
    t.alpha_composite(borda)


def raio(t, x, y, tam, ang, c, traco, larg=4.0):
    """Raio em zigue-zague com a ponta para cima (ang em graus, sentido horário)."""
    base = [(-10, 62), (6, 12), (-20, 16), (12, -62), (4, -14), (26, -18)]
    a = math.radians(ang)
    k = tam / 100.0
    pts = [(x + (px * math.cos(a) - py * math.sin(a)) * k, y + (px * math.sin(a) + py * math.cos(a)) * k) for px, py in base]
    forma(t, pts, c, traco, larg)


def cristal(t, x, y, comp, larg, ang, cores, traco, borda=4.0):
    """Cristal facetado com a base em x, y, apontando para ang (0 = para cima)."""
    a = math.radians(ang)
    g = lambda px, py: (x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a))
    w = larg / 2
    pts = [g(-w * 0.75, 0), g(-w, -comp * 0.55), g(0, -comp), g(w, -comp * 0.6), g(w * 0.75, 0)]
    forma(t, pts, cores[1], traco, borda,
          sombra=[([g(w * 0.15, 0), g(w * 0.2, -comp * 0.5), g(0, -comp), g(w * 1.3, -comp * 0.6), g(w, 4)], cores[2])],
          luz=[([g(-w * 0.75, 0), g(-w * 1.1, -comp * 0.55), g(0, -comp), g(-w * 0.35, -comp * 0.5), g(-w * 0.3, 0)], cores[0])])


def placa(t, pts, cores, traco, larg=4.5, rachas=()):
    """Placa de pedra: luz em cima à esquerda, sombra embaixo, rachaduras opcionais."""
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    alto = [(cx + (p[0] - cx) * 0.98 - 3, cy + (p[1] - cy) * 0.62 - (max(q[1] for q in pts) - min(q[1] for q in pts)) * 0.2) for p in pts]
    baixo = [(-400, cy + 6), (cx, cy + 14), (900, cy - 6), (900, 900), (-400, 900)]
    forma(t, pts, cores[1], traco, larg, sombra=[(baixo, cores[2])], luz=[(alto, cores[0])], detalhes=rachas)


def recorte(im, pts):
    """Recorta uma parte do desenho por um polígono (coordenadas de 512)."""
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    r = im.copy()
    r.putalpha(ImageChops.multiply(im.getchannel("A"), m))
    return r


def girar_colar(t, im, eixo, ang, escala, desloc=(0, 0), espelha=False):
    """Cola im girada (ang > 0 = anti-horário) e aumentada em volta do ponto eixo."""
    g = Image.new("RGBA", (LADO, LADO), (0, 0, 0, 0))
    g.paste(im, (M, M))
    ex, ey = eixo[0] + M, eixo[1] + M
    a = math.radians(ang)
    ca, sa = math.cos(a) / escala, math.sin(a) / escala
    fx = -1 if espelha else 1
    dx, dy = ex + desloc[0], ey + desloc[1]
    # destino -> origem, já em 3x
    k = 1.0 / Z
    mat = (fx * ca * k, -fx * sa * k, ex - fx * ca * dx + fx * sa * dy,
           sa * k, ca * k, ey - sa * dx - ca * dy)
    t.alpha_composite(g.transform((LADO * Z, LADO * Z), Image.AFFINE, mat, Image.BICUBIC))


def esticar(im, faixas):
    """Estica faixas horizontais: [(y0, y1, fator)]. Alonga pernas e pescoço sem mexer na cabeça."""
    partes, y = [], 0
    for y0, y1, f in faixas:
        partes += [(y, y0, 1.0), (y0, y1, f)]
        y = y1
    partes.append((y, im.height, 1.0))
    alt = sum(round((b - a) * f) for a, b, f in partes)
    r = Image.new("RGBA", (im.width, alt), (0, 0, 0, 0))
    yy = 0
    for a, b, f in partes:
        h = round((b - a) * f)
        if h > 0:
            r.paste(im.crop((0, a, im.width, b)).resize((im.width, h), Image.LANCZOS), (0, yy))
        yy += h
    return r


def tingir(im, fn):
    """Muda as cores pixel a pixel: fn(r, g, b) com listas numpy de 0 a 1."""
    import numpy as np
    a = np.asarray(im).astype("float32") / 255
    r, g, b = fn(a[..., 0], a[..., 1], a[..., 2])
    s = np.stack([np.clip(r, 0, 1), np.clip(g, 0, 1), np.clip(b, 0, 1), a[..., 3]], -1)
    return Image.fromarray((s * 255).astype("uint8"), "RGBA")


def sem_farelo(im, minimo=160):
    """Apaga pedacinhos soltos que sobram dos recortes."""
    import numpy as np
    a = np.asarray(im).copy()
    cheio = a[..., 3] > 24
    h, w = cheio.shape
    visto = np.zeros((h, w), bool)
    for y0, x0 in zip(*np.nonzero(cheio)):
        if visto[y0, x0]:
            continue
        pilha, grupo = [(y0, x0)], []
        visto[y0, x0] = True
        while pilha:
            y, x = pilha.pop()
            grupo.append((y, x))
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < h and 0 <= xx < w and cheio[yy, xx] and not visto[yy, xx]:
                    visto[yy, xx] = True
                    pilha.append((yy, xx))
        if len(grupo) < minimo:
            for y, x in grupo:
                a[y, x] = 0
    a[~cheio] = 0
    return Image.fromarray(a, "RGBA")


def salvar(t, nome):
    t = sem_farelo(t.resize((LADO, LADO), Image.LANCZOS))
    t = t.crop(t.getbbox())
    k = 508 / max(t.size)
    t = t.resize((round(t.width * k), round(t.height * k)), Image.LANCZOS)
    f = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    f.alpha_composite(t, ((512 - t.width) // 2, 512 - t.height))
    f.save(os.path.join(ARTE, nome + ".png"), optimize=True)
    print(nome, "ok")


AM, AZ = "#ffe22e", "#1f97f2"


def rocha(caixa, tom=None, limite=0.70):
    """Tira uma pedra do pelo da Caprocha (mesmo traço do jogo). tom = (r, g, b) multiplica a cor."""
    import numpy as np
    im = carregar("caprocha").crop(caixa)
    a = np.asarray(im).astype("float32") / 255
    lum = a[..., :3].max(-1)
    escuro = (lum < limite) & (a[..., 3] > 0.5)
    h, w = escuro.shape
    visto, melhor = np.zeros((h, w), bool), []
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0, x0] or not escuro[y0, x0]:
                continue
            pilha, grupo = [(y0, x0)], []
            visto[y0, x0] = True
            while pilha:
                y, x = pilha.pop()
                grupo.append((y, x))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and escuro[yy, xx] and not visto[yy, xx]:
                        visto[yy, xx] = True
                        pilha.append((yy, xx))
            if len(grupo) > len(melhor):
                melhor = grupo
    m = np.zeros((h, w), "uint8")
    for y, x in melhor:
        m[y, x] = 255
    # fecha os claros de dentro da pedra: tudo o que o lado de fora não alcança é pedra
    fora = Image.fromarray(np.pad(m, 1)).copy()
    ImageDraw.floodfill(fora, (0, 0), 128)
    m = np.where(np.asarray(fora)[1:-1, 1:-1] == 128, 0, 255).astype("uint8")
    if tom:
        for c in range(3):
            a[..., c] = np.clip(a[..., c] * tom[c], 0, 1)
    r = Image.fromarray((a * 255).astype("uint8"), "RGBA")
    liso = Image.fromarray(m).filter(ImageFilter.GaussianBlur(0.9)).point(lambda v: max(0, min(255, (v - 90) * 2)))
    r.putalpha(ImageChops.multiply(liso, im.getchannel("A")))
    return r.crop(r.getbbox())


def por(t, im, x, y, larg, ang=0.0, espelha=False):
    """Cola uma peça centrada em x, y com a largura dada."""
    if espelha:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    k = larg / im.width
    g = im.resize((round(im.width * k * Z), round(im.height * k * Z)), Image.LANCZOS)
    if ang:
        g = g.rotate(ang, Image.BICUBIC, expand=True)
    c = tela()
    c.paste(g, (round((x + M) * Z - g.width / 2), round((y + M) * Z - g.height / 2)))
    t.alpha_composite(c)


def sem_raios(im, caixas, azuis=False):
    """Apaga raiozinhos soltos dentro das caixas (os amarelos; com azuis=True, também os azuis)."""
    import numpy as np
    a = np.asarray(im).copy()
    for x0, y0, x1, y1 in caixas:
        c = a[y0:y1, x0:x1].astype(int)
        some = (c[..., 0] > 60) & (c[..., 2] < c[..., 0] * 0.8) & (c[..., 1] > c[..., 0] * 0.45)
        if azuis:
            some |= (c[..., 2] > 90) & (c[..., 0] < c[..., 2] * 0.55)
        a[y0:y1, x0:x1][some] = 0
    return Image.fromarray(a, "RGBA")


COSTAS, OVAL = (306, 176, 434, 256), (246, 250, 310, 326)


def trovascao():
    import numpy as np
    nt = "#12123a"
    b = carregar("faiscao")
    for caixa in ((218, 74, 272, 118), (254, 128, 308, 172), (286, 190, 340, 232)):
        b.paste((0, 0, 0, 0), caixa)  # raiozinhos soltos

    def escurece(r, g, bb):  # pelo castanho mais fechado, de tempestade; raios e olhos ficam iguais
        pelo = (r > 0.3) & (g < r * 0.55) & (bb < r * 0.5)
        return r * np.where(pelo, 0.84, 1.0), g * np.where(pelo, 0.74, 1.0), bb * np.where(pelo, 1.05, 1.0)
    b = tingir(b, escurece)
    t = tela()
    # duas caudas de para-raios: a própria cauda ampliada, uma atrás da outra
    cauda = recorte(b, [(330, 262), (352, 300), (392, 306), (512, 170), (512, 120), (440, 150), (380, 190)])
    girar_colar(t, cauda, (345, 280), 30, 1.45, (-8, -6))
    girar_colar(t, cauda, (345, 280), 4, 1.6, (-6, 4))
    # juba de tempestade: três voltas da própria juba, cada vez maiores
    juba = recorte(b, [(40, 190), (30, 120), (60, 80), (170, 70), (250, 110), (286, 190), (275, 250), (200, 270), (120, 200)])
    girar_colar(t, juba, (150, 230), -26, 1.5, (26, -4))
    girar_colar(t, juba, (150, 230), -4, 1.55, (14, -4))
    girar_colar(t, juba, (150, 230), -12, 1.32, (10, -10))
    colar(t, esticar(b, [(385, 455, 1.28)]), 0, 0)
    # armadura de pedra viva nas costas e no ombro, com cristais elétricos saindo dela
    azul = (0.86, 0.93, 1.22)
    costas, oval = rocha(COSTAS, azul), rocha(OVAL, azul)
    ouro = ("#fff7b0", AM, "#e0a51c")
    for x, y, c, l, a in ((262, 214, 74, 30, -4), (300, 218, 60, 26, 16), (336, 236, 46, 22, 34)):
        cristal(t, x, y, c, l, a, ouro, nt, 5)
    por(t, costas, 298, 238, 150, -14)
    por(t, oval, 232, 300, 78, 6)
    por(t, oval, 330, 318, 48, -30)
    # testeira de pedra com cristal azul
    cristal(t, 47, 180, 70, 26, -8, ("#c5ecff", AZ, "#1663b8"), nt, 5)
    por(t, oval, 47, 180, 40, 52)
    # cicatriz do guardião sobre o olho
    d = ImageDraw.Draw(t)
    e = lambda x, y: ((x + M) * Z, (y + M) * Z)
    d.line([e(88, 196), e(97, 212)], fill=cor("#e9a37c"), width=4 * Z)
    d.line([e(103, 236), e(108, 250)], fill=cor("#e9a37c"), width=4 * Z)
    salvar(t, "trovascao")


def voltaguacu():
    nt = "#0e1b45"
    b = sem_raios(carregar("poraquel"), ((312, 0, 412, 62), (348, 128, 428, 190), (380, 196, 448, 264), (316, 300, 390, 350), (128, 186, 188, 252)))
    t = tela()
    ouro = ("#fff3a0", AM, "#dca21a")
    crista = recorte(b, [(180, 108), (176, 60), (200, 0), (320, 0), (360, 110), (352, 150), (330, 140), (300, 100), (240, 84)])
    nad_e = recorte(b, [(246, 208), (236, 262), (140, 322), (138, 300), (200, 222), (236, 200)])
    nad_d = recorte(b, [(312, 200), (420, 300), (412, 340), (330, 262), (322, 230)])
    # nadadeiras viram asas de raio, em leque
    for ang, esc in ((-44, 1.75), (-20, 1.95), (6, 1.8)):
        girar_colar(t, nad_e, (240, 214), ang, esc, (6, 0))
    for ang, esc in ((44, 1.75), (20, 1.95), (-6, 1.8)):
        girar_colar(t, nad_d, (322, 212), ang, esc, (0, 0))
    # crista em três voltas, como um elmo
    girar_colar(t, crista, (262, 108), -30, 1.42, (16, 2))
    girar_colar(t, crista, (262, 108), -8, 1.5, (8, 0))
    colar(t, b, 0, 0)
    # coleira e couraça de placas douradas no peito
    for y, x0, x1 in ((206, 226, 304), (248, 222, 306), (290, 212, 296)):
        m = (x0 + x1) / 2
        forma(t, [(x0, y), (m, y + 12), (x1, y - 2), (x1 + 6, y + 24), (m + 2, y + 44), (x0 - 6, y + 26)], ouro[1], nt, 5,
              sombra=[([(m, y + 12), (x1 + 20, y - 10), (x1 + 20, y + 60), (m + 2, y + 60)], ouro[2])],
              luz=[([(x0, y), (m, y + 12), (m, y + 20), (x0 - 2, y + 9)], ouro[0])])
    cristal(t, 264, 262, 50, 34, 0, ("#d8f6ff", "#25c3ff", "#0b78d0"), nt, 5)
    # chifres de raio na testa
    raio(t, 196, 62, 92, -34, AM, nt, 5)
    raio(t, 236, 44, 104, -14, AM, nt, 5)
    salvar(t, "voltaguacu")


def saguitrao():
    nt = "#241c2c"
    b = carregar("saguim")
    t = tela()
    folha = ("#a6e06a", "#5fb04a", "#2f7a3c")
    orelha_e = recorte(b, [(34, 250), (72, 246), (86, 300), (60, 330), (26, 322), (12, 272), (30, 268)])
    orelha_d = recorte(b, [(150, 330), (156, 262), (234, 256), (238, 284), (262, 288), (262, 326), (222, 334), (212, 360)])
    cauda = recorte(b, [(270, 420), (300, 480), (512, 380), (512, 280), (340, 280), (330, 420)])
    # três caudas em leque
    girar_colar(t, cauda, (292, 450), 40, 1.3, (-20, 0))
    girar_colar(t, cauda, (292, 450), 18, 1.42, (-10, 0))
    girar_colar(t, cauda, (292, 450), -4, 1.2, (0, 0))
    # orelhas enormes com tufos em forma de raio
    girar_colar(t, orelha_e, (76, 318), 8, 1.7, (4, 0))
    girar_colar(t, orelha_d, (166, 322), -4, 1.55, (-4, 0))
    raio(t, -14, 226, 130, -30, AM, nt, 5)
    raio(t, 286, 232, 130, 30, AM, nt, 5)
    # crista de raios no alto da cabeça
    for x, y, tam, ang, c in ((96, 236, 96, -16, AZ), (146, 236, 96, 16, AZ), (121, 222, 124, 0, AM)):
        raio(t, x, y, tam, ang, c, nt, 5)
    corpo = esticar(b, [(440, 478, 1.9)])
    colar(t, corpo, 0, 0)

    def f(x, y, c, l, a, i=1):  # folha
        an = math.radians(a)
        g = lambda px, py: (x + px * math.cos(an) - py * math.sin(an), y + px * math.sin(an) + py * math.cos(an))
        forma(t, [g(0, 0), g(-l / 2, -c * 0.4), (*g(0, -c), 1), g(l / 2, -c * 0.4)], folha[i], nt, 4.5, True,
              sombra=[([g(0, 4), g(0, -c - 4), g(l, -c), g(l, 4)], folha[2])], detalhes=[([g(0, -4), g(0, -c * 0.75)], folha[0], 3)])
    # colar de folhas no peito e braceletes
    for x, y, a in ((78, 392, 214), (178, 396, 146), (100, 402, 198), (156, 404, 162), (128, 406, 180)):
        f(x, y, 52, 32, a)
    cristal(t, 128, 420, 34, 24, 180, ("#fff7b0", AM, "#e0a51c"), nt, 4.5)
    for x, y in ((102, 486), (152, 494), (262, 488)):
        for a in (150, 210, 180):
            f(x, y, 28, 18, a)
    salvar(t, "saguitrao")


def capriforte():
    nt = "#24120c"
    b = carregar("caprocha")
    t = tela()
    vento = ("#e6fffb", "#8fe6dc", "#46b3ad")
    corpo = esticar(b, [(392, 446, 1.45)])
    chifre = recorte(b, [(108, 212), (106, 170), (144, 118), (198, 103), (230, 107), (257, 134), (273, 160), (286, 195), (283, 236), (269, 269), (242, 296), (208, 302), (172, 289), (164, 240), (186, 240), (206, 268), (232, 240), (226, 196), (196, 184), (168, 216)])
    chifre_e = recorte(b, [(30, 160), (60, 110), (120, 106), (134, 140), (112, 186), (72, 210), (40, 196)])
    costas, oval = rocha(COSTAS), rocha(OVAL)
    # espinhaço de granito atrás do corpo
    pedra = ("#cfc9bb", "#9a9182", "#665e52")
    for x, y, c, l, a in ((262, 168, 88, 44, -6), (312, 186, 100, 48, 8), (366, 208, 88, 44, 20), (414, 232, 66, 36, 32)):
        cristal(t, x, y, c, l, a, vento, nt, 6)  # cristais de vento: a ventania mora neles
    girar_colar(t, chifre_e, (100, 190), 10, 1.4, (0, 2))
    colar(t, corpo, 0, 0)
    por(t, costas, 366, 226, 176, -4)
    por(t, oval, 276, 296, 96, 4)
    por(t, oval, 356, 306, 70, -36)
    por(t, oval, 418, 300, 50, 20)
    # chifres enormes em cima de tudo
    girar_colar(t, chifre, (128, 214), 4, 1.34, (0, 0))
    # barba de pedra comprida: a do próprio desenho, ampliada
    girar_colar(t, recorte(b, [(82, 338), (100, 336), (128, 326), (128, 352), (112, 396), (96, 396), (80, 360)]), (104, 338), 0, 1.6, (2, 0))
    # cristal de vento na testa
    cristal(t, 78, 214, 58, 28, -6, vento, nt, 5)
    salvar(t, "capriforte")


def glacivulpe():
    nt = "#16294a"
    b = carregar("nevulpe")
    t = tela()
    gelo = ("#f2fdff", "#9fdcf7", "#4f9fd6")
    cauda = recorte(b, [(256, 290), (300, 272), (420, 300), (512, 310), (512, 400), (420, 480), (330, 440), (280, 350)])
    orelha_e = recorte(b, [(6, 110), (62, 180), (40, 206), (14, 200)])
    orelha_d = recorte(b, [(84, 184), (146, 108), (150, 180), (138, 212)])
    # três caudas abertas em leque, com ponta de gelo
    girar_colar(t, cauda, (272, 306), 62, 1.12, (-6, 6))
    girar_colar(t, cauda, (272, 306), 34, 1.24, (-4, 4))
    # coroa de gelo atrás da cabeça
    for x, y, c, l, a in ((44, 180, 96, 26, -22), (68, 172, 128, 30, -4), (96, 178, 108, 28, 16), (166, 226, 84, 28, 44), (178, 256, 70, 26, 62)):
        cristal(t, x, y, c, l, a, gelo, nt, 5)
    girar_colar(t, orelha_e, (40, 190), 6, 1.35, (0, 2))
    girar_colar(t, orelha_d, (118, 194), -6, 1.35, (0, 2))
    # sem a cauda do desenho original: entra a terceira, maior
    girar_colar(t, cauda, (272, 306), 6, 1.2, (-2, 2))
    colar(t, esticar(b, [(405, 470, 1.4)]), 0, 0)
    # espinhos de gelo no lombo e ombreira
    for x, y, c, l, a in ((196, 300, 56, 24, -4), (224, 298, 66, 26, 8), (252, 302, 52, 22, 22)):
        cristal(t, x, y, c, l, a, gelo, nt, 5)
    for x, y, c, l, a in ((120, 352, 62, 30, 214), (150, 346, 78, 34, 190), (182, 338, 62, 30, 166)):
        cristal(t, x, y, c, l, a, gelo, nt, 5)
    placa(t, [(112, 342), (134, 322), (170, 316), (194, 326), (188, 346), (150, 360), (124, 358)], ("#ffffff", "#cdeefb", "#86c4e8"), nt, 5)
    # joia na testa
    cristal(t, 52, 214, 38, 20, -4, ("#e8d8ff", "#a98bf0", "#6a4fc4"), nt, 4)
    salvar(t, "glacivulpe")


FORMAS = {"trovascao": trovascao, "voltaguacu": voltaguacu, "saguitrao": saguitrao, "capriforte": capriforte, "glacivulpe": glacivulpe}

if __name__ == "__main__":
    for n in sys.argv[1:] or FORMAS:
        FORMAS[n]()
