"""Arte da Festa das Pipas (março), toda desenhada aqui: chão florido por reino, ipês e bandeirinhas por cima dos sprites
de fora, o mastro da praça, canteiros, 6 móveis, ícones e o traje Ventania (tingido da Capa de Aprendiz).

Usa as peças da festa de inverno (gerar_neve_festa.py e gerar_arte_festa.py). Nenhuma arte original muda: o jogo soma as
capas enquanto a festa dura. Rode de novo se um mapa ou sprite mudar.
Uso: python3 ferramentas/gerar_festa_pipas.py [chao] [capas] [pecas] [traje]   (sem nada = tudo; precisa de node)
"""
import glob
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

import gerar_neve_festa as nv
from gerar_arte_festa import ITENS, MAPA, RAIZ, desenhar, estrela, hsv, pixelar, rampa, rgb
from gerar_criaturas_festa import K, el, f, p

SAIDA = os.path.join(MAPA, "florada")
REINOS = nv.REINOS + ["reino_neve"]
# do escuro ao claro
AMARELO = ["#b8741a", "#e39a1c", "#ffc62e", "#ffe26a", "#fff6bf"]
ROSA = ["#a83a72", "#d65c96", "#f58cb8", "#ffb9d3", "#ffe6ef"]
LILAS = ["#5f3f9c", "#8559c4", "#ab82e4", "#cdb0f6", "#efe3ff"]
CORES_FITA = ["#e8485c", "#ffc62e", "#3aa3e0", "#5cbf6a", "#ff8a3a", "#ab82e4"]
IPES = [AMARELO, ROSA, LILAS]


def cor(h, a=255):
    return rgb(h) + (a,)


# ================================================================ chão

FLOR = [(0, 0, 4), (1, 0, 3), (-1, 0, 3), (0, 1, 2), (0, -1, 3)]  # (dx, dy, tom); o miolo é trocado depois


def chao(mid):
    m = json.load(open(os.path.join(nv.MAPAS, mid + ".json"), encoding="utf-8"))
    w, h = m["largura"], m["altura"]
    tipo = np.array([[nv.chao_de(m, x, y) for x in range(w)] for y in range(h)])
    im = np.zeros((h * 16, w * 16, 4), np.uint8)
    r = np.random.default_rng(nv.hash_estavel(mid) + 41)
    campo = nv.ruido(h * 16, w * 16, nv.hash_estavel(mid) + 11, [(22, 1.0), (8, 0.5)])
    qual = nv.ruido(h * 16, w * 16, nv.hash_estavel(mid) + 12, [(34, 1.0)])
    for y in range(3, h * 16 - 3):  # tufos de flores na grama; no caminho e no mato só pétalas soltas
        for x in np.nonzero(r.random(w * 16) < 0.03)[0]:
            if x < 3 or x > w * 16 - 4:
                continue
            t = tipo[y // 16, x // 16]
            c = campo[y, x]
            tons = AMARELO if qual[y, x] > 0.45 else (ROSA if qual[y, x] > -0.5 else LILAS)
            if t in ".," and c > 0.55 and r.random() < 0.62 and not im[y - 2:y + 3, x - 2:x + 3, 3].any():
                for dx, dy, k in FLOR:
                    im[y + dy, x + dx] = cor(tons[k])
                im[y, x] = cor("#fff6bf" if tons is not AMARELO else "#c9651a")
                im[y + 2, x] = (24, 58, 36, 120)
                if r.random() < 0.5:
                    im[y + 1, x + 2] = cor("#2f8a48")
            elif t in ".,=:g\"^" and r.random() < (0.10 if c > -0.2 else 0.03):
                im[y, x] = cor(tons[3])
                if r.random() < 0.6:
                    im[y, x + 1] = cor(tons[2])
    return Image.fromarray(im)


# ================================================================ capas (ipês floridos e bandeirinhas)

FOLHAS = {"arvore": (0.60, 0.70), "pinheiro": (0.34, 0.74), "arbusto": (0.36, 0.8), "cerca_viva": (0.34, 0.75)}
VAROES = ("casa_", "sobrado", "fachada_", "escola_", "academia", "salao", "biblioteca", "arena", "barraca")


def florir(nome, a, op, quanto, ate):
    """Copa florida: cachos grandes na cor do ipê, com a luz e a sombra da folha que estava embaixo."""
    h, w = op.shape
    hd = 3 if nome.endswith("_hd") else 1
    raiz = nome.replace("_hd", "")
    sem = nv.hash_estavel(raiz)
    tons = IPES[sem % 3]
    ys = np.where(op.any(axis=1))[0]
    y0, alt = ys[0], max(1, ys[-1] - ys[0])
    rr, gg, bb = a[..., 0], a[..., 1], a[..., 2]
    lum = a[..., :3] @ np.array([0.3, 0.59, 0.11])
    tronco = (rr > gg + 12) & (gg > bb)
    folha = op & ~tronco & (lum > 46) & (np.arange(h)[:, None] < y0 + alt * ate)
    if folha.sum() < 12:
        return None
    ru = nv.ruido(h, w, sem + 5, [(2.6 * hd, 1.0), (1.2 * hd, 0.7)])
    corte = np.quantile(ru[folha], 1.0 - quanto)
    flor = folha & (ru > corte)
    if hd == 3:
        flor = nd.binary_opening(flor, iterations=1)
    lo, hi = np.quantile(lum[folha], [0.04, 0.97])
    v = np.clip((lum - lo) / max(1.0, hi - lo), 0, 0.999)
    im = np.zeros((h, w, 4), np.uint8)
    pal = np.array([cor(t) for t in tons], np.uint8)
    idx = np.clip((0.22 + v * 0.8) * 5, 0, 4).astype(int)
    im[flor] = pal[idx][flor]
    baixo = flor & ~np.roll(flor, -hd, axis=0) & op
    im[baixo] = pal[0]
    return im


def bandeirinhas(nome, a, op):
    """Varal de bandeirinhas na linha do beiral: a primeira altura em que o prédio já tem a largura toda."""
    h, w = op.shape
    hd = 3 if nome.endswith("_hd") else 1
    larg = op.sum(axis=1)
    cheias = np.nonzero(larg >= larg.max() * 0.9)[0]
    if not len(cheias) or w < 24:
        return None
    ys = np.where(op.any(axis=1))[0]
    y = int(max(cheias[0], ys[0] + (ys[-1] - ys[0]) * (0.18 if nome.startswith("barraca") else 0.34)))
    xs = np.nonzero(op[y])[0]
    x0, x1 = int(xs[0]) + hd, int(xs[-1]) - hd
    vaos = max(1, round((x1 - x0) / (34 * hd)))
    im = np.zeros((h, w, 4), np.uint8)
    sem = nv.hash_estavel(nome.replace("_hd", ""))
    lado = 3 * hd          # meia largura da bandeirinha
    n = 0

    def linha(x):
        u = ((x - x0) / max(1, x1 - x0) * vaos) % 1.0
        return y + int(round(4 * hd * 4 * u * (1 - u)))

    def poe(yy, xx, c):
        if 0 <= yy < h and 0 <= xx < w and op[yy, xx]:
            im[yy, xx] = c

    x = x0 + lado
    while x < x1 - lado + 1:
        c = CORES_FITA[(n + sem) % len(CORES_FITA)]
        base = linha(x)
        alto = 5 * hd
        for dy in range(alto):
            meia = lado - 1 if dy < alto * 0.55 else int((lado - 1) * (1 - (dy - alto * 0.55) / (alto * 0.45)))
            for dx in range(-meia, meia + 1):
                escuro = dx > meia * 0.35
                q = rgb(c)
                poe(base + dy, x + dx, tuple(int(v * (0.78 if escuro else 1.0)) for v in q) + (255,))
        for dx in range(-lado + 1, lado):  # sombra curta na parede
            poe(base + alto, x + dx // 2, (30, 18, 44, 70))
        x += 2 * lado + 2 * hd
        n += 1
    for x in range(x0, x1 + 1):
        for k in range(hd if hd == 1 else 2):
            poe(linha(x) - k, x, cor("#4a2f3a"))
    return im


def capa(arq):
    nome = os.path.basename(arq)[:-4]
    if nome.startswith(nv.FORA) and not nome.startswith(("casa_neve", "escola_neve")):
        return None
    pf = next((k for k in FOLHAS if nome.startswith(k)), None)
    va = nome.startswith(VAROES)
    if pf is None and not va:
        return None
    a = np.array(Image.open(arq).convert("RGBA")).astype(int)
    op = a[..., 3] > 120
    if not op.any():
        return None
    im = florir(nome, a, op, *FOLHAS[pf]) if pf else bandeirinhas(nome, a, op)
    return None if im is None or not im[..., 3].any() else Image.fromarray(im)


# ================================================================ mastro, canteiro, móveis e ícones

def florzinha(x, y, r, c, miolo="#fff6bf"):
    return "".join(el(x + math.cos(math.radians(k * 72 - 90)) * r * .62, y + math.sin(math.radians(k * 72 - 90)) * r * .62, r * .5, r * .5, c, 2) for k in range(5)) \
        + el(x, y, r * .36, r * .36, miolo, 1.6)


def pipa(x, y, r, c1, c2, rabiola=True, w=5, ang=0):
    """Pipa de quatro pontas em duas cores, com varetas e rabiola de fitas."""
    s = f'<g transform="translate({x} {y}) rotate({ang})">'
    if rabiola:
        s += p(f"M0 {r * 1.15} C{r * .5} {r * 1.5} {-r * .5} {r * 1.8} 0 {r * 2.2}", "none", K, w * .7)
        for k, c in ((1.4, "#e8485c"), (1.75, "#ffc62e"), (2.1, "#3aa3e0")):
            s += p(f"M0 {r * k} l{-r * .26} {-r * .13} l0 {r * .26} Z M0 {r * k} l{r * .26} {-r * .13} l0 {r * .26} Z", c, w=w * .5)
    s += p(f"M0 {-r} L{r * .78} {-r * .1} L0 {r * 1.15} L{-r * .78} {-r * .1} Z", c1, w=w)
    s += f(f"M0 {-r * .86} L{r * .66} {-r * .1} L0 {-r * .1} Z", c2) + f(f"M0 {-r * .1} L0 {r} L{-r * .66} {-r * .1} Z", c2)
    s += p(f"M0 {-r * .9} L0 {r} M{-r * .7} {-r * .1} L{r * .7} {-r * .1}", "none", K, w * .45)
    return s + "</g>"


def mastro():
    """O mastro das pipas (240x344), e onde cada pipa voa em volta do topo."""
    s = el(120, 326, 104, 17, "#1b224255")
    s += p("M50 302 C50 290 190 290 190 302 L182 328 C160 338 80 338 58 328 Z", "#b98a5a", w=5) + f("M146 296 C176 297 187 299 187 303 L180 326 C168 332 152 334 134 335 Z", "#96683f")
    s += p("M82 303 L86 332 M120 304 L120 335 M156 303 L152 332", "none", "#6b4527", 3)
    s += p("M46 303 C52 288 74 284 88 290 C104 281 136 281 152 290 C166 284 188 288 194 303 C176 313 64 313 46 303 Z", "#4f9e57", w=5)
    for i, (x, y) in enumerate(((60, 298), (78, 292), (96, 299), (114, 291), (134, 299), (150, 292), (168, 297), (184, 301), (70, 306), (106, 308), (146, 308))):
        s += florzinha(x, y, 9, ("#ffc62e", "#f58cb8", "#ab82e4", "#ff8a3a")[i % 4])
    s += p("M112 290 L115 92 L125 92 L128 290 Z", "#f1e4cf", w=5) + f("M121 94 L123 94 L126 288 L119 288 Z", "#cdb592")
    for i in range(8):  # fita em espiral
        y = 270 - i * 23
        s += p(f"M{112.6 + i * .3:.1f} {y} L{127.2 - i * .3:.1f} {y - 13} L{127 - i * .3:.1f} {y - 5} L{112.6 + i * .3:.1f} {y + 8} Z", CORES_FITA[i % 3], w=2.4)
    s += p("M58 104 C78 92 162 92 182 104 C162 114 78 114 58 104 Z", "#e8a33a", w=5) + p("M66 104 C84 98 156 98 174 104", "none", "#ffe08a", 3)
    for i in range(9):  # fitas penduradas da roda
        x = 64 + i * 14
        c = CORES_FITA[i % len(CORES_FITA)]
        b = 1 if i % 2 else -1
        h = 78 + (i * 29) % 34
        s += p(f"M{x} 106 C{x + 9 * b} {106 + h * .35} {x - 7 * b} {106 + h * .7} {x + 5 * b} {106 + h} L{x + 5 * b + 7} {104 + h} C{x - 7 * b + 8} {106 + h * .7} {x + 9 * b + 8} {106 + h * .35} {x + 7} 106 Z", c, w=3)
    s += p("M113 92 C113 80 127 80 127 92 Z", "#ffc62e", w=4) + el(120, 78, 8, 8, "#ffe08a", 4)
    s += pipa(38, 312, 17, "#e8485c", "#ff9a6a", False, 4, -16) + pipa(206, 314, 16, "#3aa3e0", "#a8e0ff", False, 4, 14)
    pontos = []
    for i in range(24):  # três arcos de pipas em volta do topo
        anel = i % 3
        q = (i // 3 + 0.5) / 8.0
        ang = math.radians(-176 + 172 * q + (6 if anel == 1 else 0))
        raio = (84, 122, 158)[anel]
        pontos.append([round(120 + math.cos(ang) * raio * .92, 1), round(84 + math.sin(ang) * raio * .74, 1)])
    ordem = sorted(range(24), key=lambda k: (k * 7) % 24)
    pontos = [pontos[k] for k in ordem] + [[120, -62]]  # a última é a Pipa Rainha, maior que as outras
    return s, pontos


def canteiro():
    s = el(24, 42, 20, 5, "#1b224244") + p("M5 38 C5 30 14 28 24 28 C34 28 43 30 43 38 C38 45 10 45 5 38 Z", "#8a5a34", w=3) + f("M30 30 C38 31 41 34 41 38 C38 42 30 43 25 43 C33 40 35 35 30 30 Z", "#6b4527")
    s += p("M14 32 C10 24 12 18 14 15 M24 32 L24 10 M34 32 C38 25 37 19 35 16", "none", "#2f8a48", 3.4)
    s += p("M14 27 C6 26 5 21 7 19 C12 19 15 23 14 27 Z M34 28 C42 27 43 22 41 20 C36 20 33 24 34 28 Z M24 25 C18 24 17 20 18 18 C22 18 25 21 24 25 Z", "#5cbf6a", w=2.4)
    return s + florzinha(13, 13, 9, "#f58cb8") + florzinha(24, 9, 10, "#ffc62e", "#fff6bf") + florzinha(36, 14, 9, "#ab82e4") + estrela(36, 32, 5, "#ffe08a", 2)


def moveis():
    """id -> (largura px, altura px, desenho em escala 6 px por pixel)."""
    m = {}
    m["quadro"] = (18, 25, pipa(54, 48, 42, "#e8485c", "#ffc62e", True, 6, 0))
    varal = p("M4 14 Q72 48 140 14", "none", "#4a2f3a", 6)
    for i in range(7):
        u = (i + .5) / 7
        x, y = 4 + 136 * u, 14 + 34 * 2 * u * (1 - u)
        varal += p(f"M{x - 9} {y} L{x + 9} {y} L{x + 9} {y + 26} L{x} {y + 18} L{x - 9} {y + 26} Z", CORES_FITA[i % 6], w=5)
    m["varal"] = (24, 12, varal)
    cv = p("M43 60 L53 60 L55 146 L41 146 Z", "#8a5a34", w=6) + p("M24 146 L72 146 L68 160 L28 160 Z", "#b98a5a", w=6)
    for i in range(4):
        cv += f'<g transform="translate(48 46) rotate({i * 90 + 10})">' + p("M0 0 L2 -42 C22 -40 32 -24 28 -12 Z", CORES_FITA[i], w=6) + f("M3 -6 L4 -36 C10 -34 14 -28 14 -20 Z", "#ffffff66") + "</g>"
    m["catavento"] = (18, 28, cv + el(48, 46, 8, 8, "#ffe08a", 5))
    vaso = p("M24 104 L72 104 L66 146 L30 146 Z", "#c9663a", w=6) + f("M56 107 L69 107 L63 143 L52 143 Z", "#9a4626") + p("M18 94 L78 94 L76 108 L20 108 Z", "#e08a52", w=6)
    vaso += p("M46 94 C44 74 50 64 48 44", "none", "#6b4527", 9) + p("M8 44 C4 22 24 6 46 8 C70 2 92 22 88 44 C92 66 70 76 48 70 C26 76 6 64 8 44 Z", "#ffc62e", w=6)
    vaso += f("M66 12 C84 20 88 34 84 48 C82 62 68 70 52 68 C74 58 78 34 66 12 Z", "#e39a1c") + "".join(florzinha(x, y, 9, c) for x, y, c in ((26, 28, "#ffe26a"), (48, 22, "#fff0a0"), (34, 50, "#ffe26a"), (60, 44, "#ffe26a")))
    m["vaso"] = (16, 26, vaso)
    tap = p("M20 10 L268 10 L268 170 L20 170 Z", "#3aa3e0", w=6) + p("M36 26 L252 26 L252 154 L36 154 Z", "#8fd4f2", "#fff6e0", 6)
    tap += "".join(p(f"M{x} {y} L{x + d} {y - 6} L{x + d} {y + 6} Z", c, w=4) for x, d, c in ((20, -16, "#ffc62e"), (268, 16, "#ffc62e")) for y in (30, 62, 94, 126, 154))
    tap += pipa(144, 82, 46, "#e8485c", "#ffc62e", False, 6, 24) + florzinha(68, 58, 16, "#f58cb8") + florzinha(220, 58, 16, "#ffffff", "#ffc62e") + florzinha(68, 122, 16, "#ffffff", "#ffc62e") + florzinha(220, 122, 16, "#f58cb8")
    m["tapete"] = (48, 30, tap)
    rede = p("M10 26 L18 26 L22 134 L8 134 Z M150 26 L142 26 L138 134 L152 134 Z", "#8a5a34", w=6)
    rede += p("M14 38 C40 118 120 118 146 38 C132 60 28 60 14 38 Z", "#f1e4cf", w=6) + p("M34 66 C54 100 106 100 126 66", "none", "#e8485c", 7) + p("M26 54 C52 78 108 78 134 54", "none", "#3aa3e0", 7)
    rede += "".join(p(f"M{x} {y} l0 13", "none", "#cdb592", 5) for x, y in ((46, 90), (60, 97), (74, 100), (88, 100), (102, 97), (116, 89)))
    m["rede"] = (28, 24, rede)
    return m


def icones():
    i = {}
    i["pipa_festa"] = pipa(70, 46, 40, "#e8485c", "#ffc62e", True, 6, 24)
    i["canteiro_festa"] = f'<g transform="scale(2.6) translate(.6 1)">{canteiro()}</g>'
    i["argola_vento"] = el(64, 64, 50, 54, "#8fe0ff", 7) + el(64, 64, 32, 36, "#1f4f8c", 6) + p("M30 34 C38 22 50 18 60 18", "none", "#ffffff", 7) + p("M44 66 C56 54 72 78 86 62 M50 82 C60 74 70 88 80 80", "none", "#c9f2ff", 6)
    nuvem = "M26 74 C8 72 8 46 28 46 C28 24 58 18 66 34 C82 20 108 32 102 50 C122 52 120 76 102 74 Z"
    i["nuvem_trovao"] = p(nuvem, "#5b5378", w=7) + f("M34 44 C36 30 56 26 62 38 C52 36 42 40 40 52 C34 50 30 48 34 44 Z", "#8d85b0") + f("M30 66 C52 72 84 72 108 62 C108 70 104 72 100 71 L28 71 Z", "#443c60")
    i["nuvem_trovao"] += p("M62 66 L82 66 L70 86 L86 86 L52 120 L60 96 L46 96 Z", "#ffd95a", w=5)
    return i


# ================================================================ traje Ventania

CEU = [rgb(x) for x in ("#8a5312", "#c9861c", "#f2b632", "#ffd95a", "#fff0a0")]
MAR = [rgb(x) for x in ("#1a3f6e", "#24588f", "#3577b5", "#5d9fd6", "#a9d4f2")]


def traje():
    """Capa verde vira amarelo de ipê e a calça vira azul de céu; pele, cabelo, camisa e botas ficam."""
    for g in ("menino", "menina"):
        base = os.path.join(MAPA, "traje_capuz_%s" % g)
        im = Image.open(base + ".png").convert("RGBA")
        px = im.load()
        fora = im.getchannel("A").point(lambda a: 255 if a < 100 else 0).filter(ImageFilter.MaxFilter(3)).load()
        lh = im.height // 4
        verde = set()
        for y in range(im.height):
            for x in range(im.width):
                h, s, v = hsv(px[x, y][:3])
                if px[x, y][3] >= 100 and 0.17 < h < 0.40 and s > 0.25 and v > 0.2 and not fora[x, y]:
                    verde.add((x, y))
        # tecido tem vizinhos verdes; ponto verde sozinho é sobra do recorte no contorno
        pano = {(x, y) for x, y in verde if sum((x + i, y + j) in verde for i in (-1, 0, 1) for j in (-1, 0, 1)) >= 5}
        pano |= {(x, y) for x, y in verde if sum((x + i, y + j) in pano for i in (-1, 0, 1) for j in (-1, 0, 1)) >= 2}
        for y in range(im.height):
            yy = (y % lh) / lh
            for x in range(im.width):
                r, gg, b, a = px[x, y]
                if a < 100:
                    continue
                h, s, v = hsv((r, gg, b))
                if fora[x, y]:  # contorno: nunca ganha cor de roupa
                    if 0.12 < h < 0.45 and s > 0.2:
                        px[x, y] = (34, 24, 26, a)
                    continue
                if (x, y) in verde and (x, y) not in pano:
                    px[x, y] = (34, 24, 26, a)
                elif (x, y) in pano:
                    px[x, y] = rampa(min(0.99, 0.1 + v * 1.25), CEU) + (a,)
                elif 0.69 < yy < 0.86 and s > 0.3 and 0.14 < v < 0.52 and (h < 0.12 or h > 0.95):
                    px[x, y] = rampa(min(0.99, v * 1.5), MAR) + (a,)
        im.save(os.path.join(MAPA, "traje_ventania_%s.png" % g), optimize=True)
        Image.open(base + "_pele.png").save(os.path.join(MAPA, "traje_ventania_%s_pele.png" % g))


# ================================================================

def main():
    quer = sys.argv[1:] or ["chao", "capas", "pecas", "traje"]
    os.makedirs(SAIDA, exist_ok=True)
    if "chao" in quer:
        for mid in REINOS:
            chao(mid).quantize(32, method=Image.Quantize.FASTOCTREE).save(os.path.join(SAIDA, "chao_%s.png" % mid), optimize=True)
    if "capas" in quer:
        n = 0
        for arq in sorted(glob.glob(os.path.join(MAPA, "*.png"))):
            im = capa(arq)
            if im is not None:
                im.quantize(32, method=Image.Quantize.FASTOCTREE).save(os.path.join(SAIDA, os.path.basename(arq)), optimize=True)
                n += 1
        print("%d capas" % n)
    if "pecas" in quer:
        s, pontos = mastro()
        lista = [(os.path.join(SAIDA, "mastro.png"), 240, 344, s, 1), (os.path.join(SAIDA, "canteiro.png"), 48, 48, canteiro(), 1)]
        lista += [(os.path.join(ITENS, n + ".png"), 128, 128, d, 1) for n, d in icones().items()]
        mv = moveis()
        lista += [(os.path.join(MAPA, "obj_int_pipas_%s.png" % n), w * 6 + 24, h * 6 + 24, f'<g transform="translate(12 12)">{d}</g>', 2) for n, (w, h, d) in mv.items()]
        desenhar(lista)
        for n, (w, h, d) in mv.items():
            pixelar(os.path.join(MAPA, "obj_int_pipas_%s.png" % n), w, h)
        with open(os.path.join(RAIZ, "jogo", "data", "mastro_pipas.json"), "w", encoding="utf-8") as fh:
            json.dump({"_comentario": "GERADO por ferramentas/gerar_festa_pipas.py: onde cada pipa voa em volta do mastro (px da arte; pode sair dela).", "tamanho": [240, 344], "pontos": pontos}, fh, ensure_ascii=False)
            fh.write("\n")
    if "traje" in quer:
        traje()
    print("Festa das Pipas: %d KB em florada/" % (sum(os.path.getsize(x) for x in glob.glob(os.path.join(SAIDA, "*.png"))) // 1024))


if __name__ == "__main__":
    main()
