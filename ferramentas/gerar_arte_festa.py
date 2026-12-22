"""Arte da Festa do Inverno Estrelado, toda desenhada aqui (vetor próprio e recoloração das folhas do próprio jogo).

Gera: a árvore grande da praça (e os pontos onde as estrelas acendem), monte de neve, bonecos da Guerra de Neve,
8 móveis de inverno, ícones, a guardiã Nívea, o Téo e o traje Inverno Estrelado (menino e menina).
Precisa do Chromium do Playwright (node). Uso: python3 ferramentas/gerar_arte_festa.py
"""
import json
import math
import os
import subprocess
import tempfile

from PIL import Image

import processar_personagem as pp
from gerar_criaturas_festa import K, el, estrela, f, p

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPA = os.path.join(RAIZ, "jogo", "arte", "mapa")
ITENS = os.path.join(RAIZ, "jogo", "arte", "itens")
FESTA = os.path.join(MAPA, "neve")
NEVE, NEVE2, NEVE3 = "#fbfeff", "#dcebfa", "#b4cdec"


def caixa(x, y, w, h, cor, som, fita, laco=True):
    """Presente: caixa com tampa, fita e laço."""
    s = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="3" fill="{cor}" stroke="{K}" stroke-width="4"/>'
    s += f'<rect x="{x + w * .66}" y="{y + 2}" width="{w * .34 - 2}" height="{h - 4}" fill="{som}"/>'
    s += f'<rect x="{x - 3}" y="{y - 7}" width="{w + 6}" height="11" rx="3" fill="{cor}" stroke="{K}" stroke-width="4"/>'
    s += f'<rect x="{x + w / 2 - 4}" y="{y - 5}" width="8" height="{h + 3}" fill="{fita}"/>'
    if laco:
        c = x + w / 2
        s += p(f"M{c} {y - 7} C{c - 16} {y - 24} {c - 22} {y - 8} {c} {y - 7} C{c + 16} {y - 24} {c + 22} {y - 8} {c} {y - 7} Z", fita, w=3.5)
    return s


def floco(x, y, r, cor, w=5):
    return "".join(f'<path d="M0 {-r} L0 {r} M{-r * .3} {-r * .72} L0 {-r * .42} L{r * .3} {-r * .72} M{-r * .3} {r * .72} L0 {r * .42} L{r * .3} {r * .72}" '
                   f'transform="translate({x} {y}) rotate({a})" stroke="{cor}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" fill="none"/>' for a in (0, 60, 120))


def camada(cx, topo, base, meia, dentes):
    """Contorno de um andar da árvore: lados curvos e a barra com pontas arredondadas."""
    d = f"M{cx} {topo} C{cx + meia * .28} {topo + (base - topo) * .45} {cx + meia * .62} {topo + (base - topo) * .8} {cx + meia} {base - 6}"
    passo = 2 * meia / dentes
    x = cx + meia
    for i in range(dentes):
        q = abs((x - passo / 2 - cx) / meia)
        fundo = base + 13 * (1 - q * q)
        d += f" Q{x - passo * .28:.1f} {fundo + 9:.1f} {x - passo / 2:.1f} {fundo + 5:.1f} Q{x - passo * .8:.1f} {fundo + 4:.1f} {x - passo:.1f} {base - 6 + 9 * (1 - ((x - passo - cx) / meia) ** 2):.1f}"
        x -= passo
    return d + f" C{cx - meia * .62} {topo + (base - topo) * .8} {cx - meia * .28} {topo + (base - topo) * .45} {cx} {topo} Z"


ANDARES = [(196, 296, 108, 9), (150, 244, 90, 7), (106, 194, 71, 6), (66, 146, 52, 5), (30, 98, 33, 3)]


def arvore():
    s = el(120, 326, 104, 17, "#1b224255")
    s += p("M104 280 L136 280 L140 318 L100 318 Z", "#7a4a2c", w=5)
    # canteiro de pedra com neve
    s += p("M52 300 C52 290 188 290 188 300 L180 328 C160 338 80 338 60 328 Z", "#8d8ba3", w=5) + f("M140 296 C172 296 186 298 186 302 L178 326 C166 332 150 334 132 335 Z", "#6d6a86")
    s += p("M84 304 L88 332 M120 304 L120 335 M154 304 L150 332", w=3) + p("M48 300 C46 288 70 284 82 290 C96 282 120 284 128 290 C146 282 172 284 176 290 C192 288 196 300 188 304 C170 312 152 302 138 308 C118 314 104 304 88 308 C70 312 54 308 48 300 Z", NEVE, w=4)
    pontos = []
    for n, (t, b, m, d) in enumerate(ANDARES):
        c = camada(120, t, b, m, d)
        s += p(c, "#1f7356", w=5.5)
        s += f'<clipPath id="a{n}"><path d="{c}"/></clipPath><g clip-path="url(#a{n})">'
        s += f(f"M120 {t} C{120 + m * .2} {t + 40} {120 + m * .3} {b - 10} {120 + m * .1} {b + 30} L{120 + m + 30} {b + 30} L{120 + m + 30} {t} Z", "#155244")
        s += f(f"M116 {t} C{120 - m * .5} {t + (b - t) * .5} {120 - m * .8} {b - 20} {120 - m} {b} L{120 - m * .62} {b + 4} C{120 - m * .5} {b - 22} {120 - m * .2} {t + 40} 116 {t} Z", "#37a077")
        for i in range(int(m / 9)):   # agulhas
            x = 120 - m * .8 + i * 1.6 * m / int(m / 9)
            y = t + (b - t) * (.45 + .4 * ((i * 37) % 10) / 10)
            s += f'<path d="M{x:.0f} {y:.0f} l5 8 l5 -8" stroke="#0f3f38" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
        s += "</g>"
        # neve nas pontas de cada andar
        passo = 2 * m / d
        for i in range(d):
            x = 120 + m - passo * (i + .5)
            q = abs((x - 120) / m)
            y = b + 11 * (1 - q * q) - 3
            s += p(f"M{x - passo * .42:.1f} {y - 3:.1f} C{x - passo * .4:.1f} {y - 13:.1f} {x + passo * .36:.1f} {y - 14:.1f} {x + passo * .42:.1f} {y - 4:.1f} C{x + passo * .28:.1f} {y + 7:.1f} {x + passo * .1:.1f} {y + 1:.1f} {x:.1f} {y + 7:.1f} C{x - passo * .16:.1f} {y + 2:.1f} {x - passo * .3:.1f} {y + 6:.1f} {x - passo * .42:.1f} {y - 3:.1f} Z", NEVE, w=2.6)
            s += f(f"M{x + passo * .1:.1f} {y - 6:.1f} C{x + passo * .3:.1f} {y - 6:.1f} {x + passo * .38:.1f} {y - 3:.1f} {x + passo * .3:.1f} {y + 1:.1f} C{x + passo * .2:.1f} {y + 1:.1f} {x + passo * .12:.1f} {y - 1:.1f} {x + passo * .1:.1f} {y - 6:.1f} Z", NEVE3)
        # cordão dourado e as bolas de vidro (apagadas; o jogo acende)
        yg = t + (b - t) * .62
        larg = m * .60
        s += p(f"M{120 - larg} {yg - 8} Q120 {yg + 22} {120 + larg} {yg - 12}", "none", "#5b3b12", 6.5) + p(f"M{120 - larg} {yg - 8} Q120 {yg + 22} {120 + larg} {yg - 12}", "none", "#f4c95a", 3.6)
        qt = [11, 10, 8, 6, 4][n]
        for i in range(qt):
            u = (i + .5) / qt
            if i % 2 == 0:
                x = 120 - larg + 2 * larg * u
                y = (1 - u) ** 2 * (yg - 8) + 2 * u * (1 - u) * (yg + 22) + u * u * (yg - 12) + 5
            else:
                x = 120 - m * .74 + 2 * m * .74 * u
                y = yg + (b - yg) * .55 + 5 * (1 - (2 * u - 1) ** 2)
            pontos.append([round(x, 1), round(y, 1)])
    # a última é a estrela do topo
    pontos = pontos[:39]
    for x, y in pontos:
        s += el(x, y, 5.2, 5.2, "#4a6a8c", 2.4) + el(x - 1.6, y - 1.8, 1.5, 1.5, "#cfe4f6")
    s += estrela(120, 26, 23, "#b9c9dd", 5) + estrela(117, 23, 10, "#eaf3fb")
    # presentes no pé
    s += caixa(20, 306, 34, 26, "#d8485f", "#a92f4b", "#ffe08a") + caixa(186, 308, 32, 24, "#4f86cc", "#3a62a8", "#fbfeff") + caixa(160, 314, 26, 20, "#f2b632", "#c9861c", "#d8485f") + caixa(52, 316, 24, 18, "#5cb98a", "#3b8d67", "#ffe08a")
    pontos.append([120, 26])
    return s, pontos


def monte(brilho=True):
    s = el(24, 41, 21, 5, "#1b224244") + p("M4 40 C4 26 12 24 15 17 C19 8 30 8 33 17 C36 24 45 26 44 40 C36 45 12 45 4 40 Z", NEVE, w=3)
    s += f("M30 12 C36 20 34 34 24 42 C34 43 41 42 43 39 C44 28 36 24 33 17 Z", NEVE2) + f("M36 28 C42 32 43 36 42 39 C38 42 32 42 28 42 C34 38 37 34 36 28 Z", NEVE3)
    s += p("M12 32 C15 30 18 30 20 32", "none", NEVE3, 2.4)
    if brilho:
        s += estrela(26, 25, 8, "#ffd24a", 2.4) + estrela(25, 24, 3.4, "#fff6c8")
    return s


def boneco(chapeu="#3a62bd", cachecol="#d8485f"):
    """Boneco de neve da Guerra (100x130)."""
    s = el(50, 122, 36, 7, "#1b224244") + p("M12 92 C12 70 30 60 50 60 C72 60 88 72 88 92 C88 114 74 122 50 122 C26 122 12 114 12 92 Z", NEVE, w=5)
    s += f("M70 66 C82 74 84 104 56 119 C76 119 85 110 85 92 C85 80 80 70 70 66 Z", NEVE2) + p("M20 42 C20 24 34 16 50 16 C68 16 80 26 80 42 C80 60 68 68 50 68 C32 68 20 60 20 42 Z", NEVE, w=5) + f("M66 22 C78 32 76 54 56 65 C70 64 77 54 77 42 C77 32 72 26 66 22 Z", NEVE2)
    s += p("M14 86 L-2 72 M4 77 L0 84 M86 84 L102 68 M95 75 L100 80", "none", "#7a4a2c", 5)
    s += el(38, 40, 4, 5, "#1b2242") + el(58, 40, 4, 5, "#1b2242") + p("M46 46 L24 52 L46 54 Z", "#f28a2e", w=3) + p("M44 60 C50 63 56 62 60 58", w=3)
    s += p("M22 58 C38 70 62 70 78 57 C82 62 82 68 78 71 C60 80 38 80 23 71 C18 68 18 62 22 58 Z", cachecol, w=4) + p("M64 70 C72 78 74 90 72 98 L58 96 C60 88 58 80 54 76 Z", cachecol, w=4)
    s += p("M24 24 C24 8 38 0 52 1 C68 2 78 12 77 25 C60 17 40 17 24 24 Z", chapeu, w=4) + p("M20 28 C36 18 64 18 80 28 C82 33 80 36 76 35 C60 27 40 27 24 35 C20 36 18 33 20 28 Z", NEVE, w=4) + el(50, 0, 7, 7, NEVE, 4)
    return s


def movel():
    """id -> (largura px, altura px, desenho em escala 6 px por pixel)."""
    m = {}
    a = "".join(p(camada(48, t, b, w, d), c, w=6) for t, b, w, d, c in ((66, 136, 42, 5, "#1f7356"), (38, 100, 32, 4, "#26845f"), (12, 64, 21, 3, "#2f9a6c")))
    m["arvorezinha"] = (16, 30, p("M42 130 L54 130 L56 150 L40 150 Z", "#7a4a2c", w=6) + p("M24 146 L72 146 L66 176 L30 176 Z", "#c9485f", w=6) + f("M56 149 L69 149 L63 173 L54 173 Z", "#9a2f4a") + a
                        + "".join(el(x, y, 5, 5, c, 3) for x, y, c in ((30, 122, "#ffd24a"), (52, 128, "#ff7a8a"), (70, 118, "#7fd0ff"), (36, 88, "#ff7a8a"), (58, 86, "#ffd24a"), (48, 52, "#7fd0ff"))) + estrela(48, 12, 14, "#ffd24a", 5))
    m["globo"] = (16, 21, el(48, 48, 40, 40, "#bfe6ff", 6) + f("M12 62 C24 50 40 58 50 54 C64 50 76 54 84 62 C78 80 64 88 48 88 C32 88 18 80 12 62 Z", NEVE) + p(camada(48, 22, 58, 19, 3), "#1f7356", w=4) + estrela(48, 22, 8, "#ffd24a", 3)
                  + "".join(el(x, y, 2.6, 2.6, "#ffffff") for x, y in ((26, 34), (70, 40), (64, 22), (32, 52), (74, 56), (22, 48))) + p("M24 22 C30 14 38 12 42 12", "none", "#ffffff", 6)
                  + p("M22 86 L74 86 L82 116 L14 116 Z", "#8a5a34", w=6) + p("M24 100 L72 100", "none", "#f4c95a", 6))
    m["presentes"] = (20, 21, caixa(8, 66, 60, 52, "#d8485f", "#a92f4b", "#ffe08a", False) + caixa(66, 80, 46, 38, "#4f86cc", "#3a62a8", "#fbfeff") + caixa(26, 28, 44, 32, "#5cb98a", "#3b8d67", "#ffe08a"))
    m["poltrona"] = (26, 27, p("M26 40 C24 14 50 6 78 6 C106 6 132 14 130 40 L128 110 L28 110 Z", "#3558a8", w=6) + f("M98 12 C120 18 128 30 126 44 L124 106 L104 106 C108 70 108 40 98 12 Z", "#26407f") + estrela(78, 46, 18, "#ffd24a", 4)
                     + p("M36 84 C56 76 100 76 120 84 L122 128 L34 128 Z", "#4f78cf", w=6) + p("M10 74 C10 58 36 58 38 74 L38 136 L10 136 Z", "#3558a8", w=6) + p("M118 74 C118 58 146 58 146 74 L146 136 L118 136 Z", "#26407f", w=6)
                     + p("M6 72 C8 54 38 54 42 70 C36 82 14 84 6 72 Z", NEVE, w=5) + p("M114 70 C118 54 148 54 150 72 C142 84 120 82 114 70 Z", NEVE, w=5) + p("M30 18 C44 0 112 0 126 18 C118 28 104 20 94 24 C78 30 66 20 54 24 C44 28 34 28 30 18 Z", NEVE, w=5) + p("M16 138 L16 152 M140 138 L140 152", w=9))
    m["tapete"] = (48, 30, p("M20 10 L268 10 L268 170 L20 170 Z", "#27407f", w=6) + p("M36 26 L252 26 L252 154 L36 154 Z", "none", "#f4c95a", 6) + p("M20 22 L6 22 M20 46 L6 46 M20 70 L6 70 M20 94 L6 94 M20 118 L6 118 M20 142 L6 142 M20 162 L6 162 M268 22 L282 22 M268 46 L282 46 M268 70 L282 70 M268 94 L282 94 M268 118 L282 118 M268 142 L282 142 M268 162 L282 162", "none", "#fbfeff", 6)
                   + estrela(144, 92, 46, "#ffd24a", 5) + estrela(144, 92, 22, "#fff3b8") + floco(78, 60, 18, "#bfe0ff", 6) + floco(210, 60, 18, "#bfe0ff", 6) + floco(78, 122, 18, "#bfe0ff", 6) + floco(210, 122, 18, "#bfe0ff", 6))
    m["boneco"] = (18, 23, '<g transform="translate(4 8)">' + boneco() + "</g>")
    m["lanterna"] = (12, 24, p("M36 6 C24 6 24 22 36 22 C48 22 48 6 36 6 Z", "none", K, 6) + p("M12 40 L36 20 L60 40 Z", "#5a7fc4", w=6) + p("M14 40 L58 40 L56 118 L16 118 Z", "#cdeeff", w=6) + f("M24 48 L48 48 L46 112 L26 112 Z", "#fff2b0") + p("M36 104 C24 96 28 82 36 72 C44 82 48 96 36 104 Z", "#ff9a3c", w=4) + p("M6 118 L66 118 L62 136 L10 136 Z", "#5a7fc4", w=6) + p("M8 42 C16 32 26 30 36 24 C46 30 56 34 64 42 C54 48 44 40 36 44 C26 48 18 46 8 42 Z", NEVE, w=4))
    g = "".join(el(48 + math.cos(math.radians(i * 30)) * 30, 46 + math.sin(math.radians(i * 30)) * 30, 15, 13, ("#1f7356", "#2f9a6c")[i % 2], 5) for i in range(12))
    m["guirlanda"] = (16, 18, g + "".join(el(48 + math.cos(math.radians(a)) * 30, 46 + math.sin(math.radians(a)) * 30, 5, 5, c, 3) for a, c in ((200, "#ffd24a"), (260, "#ff7a8a"), (320, "#7fd0ff"), (20, "#ffd24a"), (150, "#ff7a8a")))
                      + p("M48 78 C28 62 16 72 24 86 C30 92 40 88 48 78 C56 88 66 92 72 86 C80 72 68 62 48 78 Z", "#d8485f", w=5) + p("M46 82 L36 104 M50 82 L60 104", "none", "#d8485f", 9))
    return m


def icones():
    i = {}
    i["ficha_festa"] = el(64, 66, 52, 52, "#c9861c", 7) + el(64, 60, 52, 52, "#ffcf4a", 7) + el(64, 60, 39, 39, "#4f86cc", 5) + f("M86 32 C104 50 100 82 72 97 C92 92 101 76 101 60 C101 48 95 38 86 32 Z", "#3a62a8") + floco(64, 60, 25, "#f4fbff", 6.5) + p("M24 44 C28 30 40 20 52 16", "none", "#fff3b8", 6)
    i["monte_neve"] = f'<g transform="scale(2.6) translate(.6 0)">{monte()}</g>'
    i["bola_neve"] = el(56, 74, 42, 42, NEVE, 7) + f("M80 42 C100 66 88 104 52 113 C80 116 96 96 95 74 C95 60 90 48 80 42 Z", NEVE2) + f("M90 82 C86 102 70 112 54 113 C74 116 92 104 94 80 Z", NEVE3) + p("M30 64 C34 52 42 48 50 46", "none", NEVE3, 5) + p("M96 22 L110 10 M104 40 L122 34 M80 16 L84 4", "none", "#8fd0f5", 7)
    i["floco_estrela"] = estrela(64, 66, 54, "#8fd8ff", 7) + estrela(64, 66, 34, "#d8f3ff") + floco(64, 66, 24, "#3a78c4", 6)
    i["presente_festa"] = caixa(20, 52, 88, 62, "#d8485f", "#a92f4b", "#ffe08a").replace('stroke-width="4"', 'stroke-width="7"') + estrela(64, 84, 15, "#fff3b8", 4)
    i["guerra_neve"] = f'<g transform="translate(20 6) scale(.9)">{boneco()}</g>' + el(100, 34, 17, 17, NEVE, 6) + f("M108 22 C118 34 112 48 98 49 C110 50 115 42 115 34 C115 28 112 24 108 22 Z", NEVE3)
    return i


def desenhar(lista):
    """lista de (arquivo, largura do desenho, altura, svg, escala de saída)."""
    with tempfile.TemporaryDirectory() as t:
        js = ["const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage();"]
        for n, (arq, w, h, s, k) in enumerate(lista):
            a = os.path.join(t, "%d.html" % n)
            with open(a, "w", encoding="utf-8") as fh:
                fh.write(f'<body style="margin:0;background:transparent"><svg style="display:block" xmlns="http://www.w3.org/2000/svg" width="{round(w * k)}" height="{round(h * k)}" viewBox="0 0 {w} {h}">{s}</svg></body>')
            js.append(f"await p.setViewportSize({{width:{round(w * k)},height:{round(h * k)}}});await p.goto('file://{a}');await p.screenshot({{path:{json.dumps(arq)},omitBackground:true}});")
        js.append("await b.close()})()")
        with open(os.path.join(t, "r.js"), "w") as fh:
            fh.write("".join(js))
        subprocess.run(["node", os.path.join(t, "r.js")], check=True)


def pixelar(arq, w, h, cores=26):
    """Reduz o desenho grande para o tamanho de pixel art do jogo, com borda dura."""
    im = Image.open(arq).convert("RGBA")
    c = im.getchannel("A").getbbox()
    im = im.crop(c)
    k = min(w / im.width, h / im.height)
    tam = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    pre = im.convert("RGBa").resize(tam, Image.BOX).convert("RGBA")
    alfa = pre.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    cor = pre.convert("RGB").quantize(cores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cor.putalpha(alfa)
    s.alpha_composite(cor, ((w - tam[0]) // 2, h - tam[1]))
    s.save(arq, optimize=True)


# ---------------------------------------------------------------- personagens (recoloração das folhas do jogo)

def hsv(c):
    import colorsys
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)


def rampa(v, tons):
    """Escolhe o tom pela luminosidade (0 a 1), do escuro ao claro."""
    return tons[max(0, min(len(tons) - 1, int(v * len(tons))))]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


GELO = [rgb(x) for x in ("#2b4a86", "#4a78bd", "#7fb0e2", "#b7dcf6", "#e6f6ff")]
NOITE = [rgb(x) for x in ("#16204a", "#22327a", "#324cab", "#4a6fd0", "#7ea2ee")]
VERDE = [rgb(x) for x in ("#174a3c", "#1f7356", "#2f9a6c", "#62c495", "#b6efd0")]


def guardia():
    im = Image.open(os.path.join(MAPA, "astronoma.png")).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 100:
                continue
            h, s, v = hsv((r, g, b))
            if 0.55 < h < 0.75 and s > 0.28 and v > 0.13:   # o manto azul-marinho vira gelo claro
                px[x, y] = rampa(min(0.99, (v - 0.13) * 2.1 + 0.22), GELO) + (a,)
    pp.por_cima(im, tiara).save(os.path.join(MAPA, "guardia_estrela.png"), optimize=True)


def tiara(im):
    px = im.load()
    # faixa dourada e estrela na testa, olhando para a frente e para os lados
    for l in range(4):
        for c in range(3):
            x0, y0 = c * 32, l * 48
            col = [(x, y) for y in range(y0, y0 + 48) for x in range(x0, x0 + 32) if px[x, y][3] > 100]
            topo = min(y for _, y in col)
            meio = [x for x, y in col if y == topo + 4]
            for x in range(min(meio) + 1, max(meio)):
                if px[x, topo + 5][3] > 100:
                    px[x, topo + 5] = rgb("#f4c95a") + (255,)
            if l != 3:
                cx = (min(meio) + max(meio)) // 2 + (0 if l == 0 else (-3 if l == 1 else 3))
                for dx, dy in ((0, -1), (-1, 0), (0, 0), (1, 0), (0, 1)):
                    px[cx + dx, topo + 4 + dy] = rgb("#fff3b8" if (dx, dy) == (0, 0) else "#ffd24a") + (255,)
    return im


def gorro(im, tons, pompom, linhas=7):
    """Gorro de lã com barra branca por cima do cabelo, em cada pose da folha."""
    px = im.load()
    lw, lh = im.width // 3, im.height // 4
    for l in range(4):
        for c in range(3):
            x0, y0 = c * lw, l * lh
            linha = {}
            for y in range(y0, y0 + lh):
                xs = [x for x in range(x0, x0 + lw) if px[x, y][3] > 100]
                if xs:
                    linha[y] = (min(xs), max(xs))
            topo = next(y for y in sorted(linha) if linha[y][1] - linha[y][0] >= 7)
            for y in range(min(linha), topo):            # tufos soltos acima da cabeça
                for x in range(linha.get(y, (0, -1))[0], linha.get(y, (0, -1))[1] + 1):
                    px[x, y] = (0, 0, 0, 0)
            for y in range(topo, topo + linhas):
                a, b = linha[y]
                for x in range(a, b + 1):
                    if y == topo or x in (a, b):
                        px[x, y] = rgb(K) + (255,)
                    else:
                        q = 1 - (x - a) / (b - a)
                        px[x, y] = rampa(0.18 + q * 0.62, tons) + (255,)
            for y in (topo + linhas, topo + linhas + 1):
                a, b = linha[y]
                for x in range(a, b + 1):
                    px[x, y] = (rgb(K) if x in (a, b) else (rgb(NEVE) if y == topo + linhas else rgb(NEVE3))) + (255,)
            cx = (linha[topo][0] + linha[topo][1]) // 2
            for dx, dy, cor in ((0, -3, K), (-1, -2, K), (0, -2, pompom), (1, -2, K), (-2, -1, K), (-1, -1, pompom), (0, -1, "#fffbe0"), (1, -1, pompom), (2, -1, K), (0, 0, pompom), (-1, 0, pompom), (1, 0, pompom)):
                if topo + dy >= y0:
                    px[cx + dx, topo + dy] = rgb(cor) + (255,)
    return im


def roupa(im, tons, de=30, barra=True):
    """Troca as cores da roupa (tons quentes escuros e verdes) abaixo do rosto; pele e contorno ficam."""
    px = im.load()
    lh = im.height // 4
    k = lh // 48                                         # 1 na folha antiga, 2 na nítida
    for y in range(im.height):
        yy = y % lh // k
        if yy < de:
            continue
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 100:
                continue
            h, s, v = hsv((r, g, b))
            pele = v > 0.72 and 0.02 < h < 0.13 and 0.12 < s < 0.62
            if pele or v < 0.17:
                continue
            if s > 0.55 and (h < 0.03 or h > 0.93):      # cachecol vermelho fica vermelho vivo
                px[x, y] = rampa(v, [rgb("#8f2440"), rgb("#b8344f"), rgb("#e0566c")]) + (a,)
                continue
            px[x, y] = rampa(min(0.99, 0.1 + v * 0.95), tons) + (a,)
    if barra:                                            # barra de pele branca na roupa e nas botas
        lw = im.width // 3
        for l in range(4):
            for c in range(3):
                for yy, cor in [(41 * k + i, NEVE) for i in range(k)] + [(42 * k + i, NEVE3) for i in range(k)]:
                    y = l * lh + yy
                    xs = [x for x in range(c * lw, c * lw + lw) if px[x, y][3] > 100]
                    for x in xs[1:-1]:
                        if hsv(px[x, y][:3])[2] > 0.17:
                            px[x, y] = rgb(cor) + (255,)
    return im


def personagens():
    guardia()
    teo = Image.open(os.path.join(MAPA, "crianca_menino.png")).convert("RGBA")
    pp.por_cima(teo, lambda q: gorro(q, VERDE, "#ff9aa8", 5)).save(os.path.join(MAPA, "teo_neve.png"), optimize=True)
    for g in ("menino", "menina"):
        im = Image.open(os.path.join(MAPA, "traje_viajante_%s.png" % g)).convert("RGBA")
        pp.por_cima(roupa(im, NOITE), lambda q: gorro(q, NOITE, "#ffd24a")).save(os.path.join(MAPA, "traje_inverno_estrelado_%s.png" % g), optimize=True)


def main():
    os.makedirs(FESTA, exist_ok=True)
    s, pontos = arvore()
    lista = [(os.path.join(FESTA, "arvore_festa.png"), 240, 344, s, 1), (os.path.join(FESTA, "monte.png"), 48, 48, monte(), 1),
             (os.path.join(FESTA, "boneco_alvo.png"), 112, 136, f'<g transform="translate(6 9)">{boneco()}</g>', 1.5),
             (os.path.join(FESTA, "boneco_alvo2.png"), 112, 136, f'<g transform="translate(6 9)">{boneco("#2f9a6c", "#f2b632")}</g>', 1.5),
             (os.path.join(FESTA, "estrela_alvo.png"), 96, 96, estrela(48, 50, 42, "#ffd24a", 6) + estrela(45, 46, 18, "#fff6c8"), 1.5)]
    for n, d in icones().items():
        lista.append((os.path.join(ITENS, n + ".png"), 128, 128, d, 1))
    mv = movel()
    for n, (w, h, d) in mv.items():
        lista.append((os.path.join(MAPA, "obj_int_inverno_%s.png" % n), w * 6 + 24, h * 6 + 24, f'<g transform="translate(12 12)">{d}</g>', 2))
    desenhar(lista)
    for n, (w, h, d) in mv.items():
        pixelar(os.path.join(MAPA, "obj_int_inverno_%s.png" % n), w, h)
    with open(os.path.join(RAIZ, "jogo", "data", "arvore_festa.json"), "w", encoding="utf-8") as fh:
        json.dump({"_comentario": "GERADO por ferramentas/gerar_arte_festa.py: onde cada estrela acende na arte da árvore (px).", "tamanho": [240, 344], "pontos": pontos}, fh, ensure_ascii=False)
        fh.write("\n")
    personagens()
    print("ok: árvore com %d estrelas, %d móveis, %d ícones" % (len(pontos), len(mv), len(icones())))


if __name__ == "__main__":
    main()
