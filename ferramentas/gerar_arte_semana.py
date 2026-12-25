"""Arte da Semana Temática, toda desenhada aqui (vetor próprio e recoloração das folhas do próprio jogo).

Gera: 9 ícones de tipo, 6 de evento, Medalha do Torneio, carta da semana, quadro de avisos, 4 móveis do Torneio,
o Pregoeiro e o traje Campeão do Torneio (menino e menina).
Precisa do Chromium do Playwright (node). Uso: python3 ferramentas/gerar_arte_semana.py
"""
import json
import math
import os
import shutil

from PIL import Image

from gerar_arte_festa import ITENS, MAPA, RAIZ, desenhar, floco, hsv, pixelar, rampa, rgb
import processar_personagem as pp
from gerar_criaturas_festa import K, el, estrela, f, p

BRANCO, OURO, OURO2, OURO3 = "#fdf8ea", "#ffcf4a", "#d9962a", "#fff0b0"


def _mix(c, alvo, q):
    a, b = rgb(c), rgb(alvo)
    return "#%02x%02x%02x" % tuple(round(a[i] + (b[i] - a[i]) * q) for i in range(3))


def _raio(cx, cy, r, n=8, dente=0.24):
    """Contorno de engrenagem."""
    pts = []
    for i in range(n):
        for k, rr in ((-.34, r * (1 - dente)), (-.2, r), (.2, r), (.34, r * (1 - dente))):
            a = (i + k) * 2 * math.pi / n
            pts.append("%.1f %.1f" % (cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return "M" + " L".join(pts) + " Z"


def _linha(d, cor, w):
    return p(d, "none", K, w + 8) + p(d, "none", cor, w)


GLIFO = {
    "fogo": lambda c: p("M66 24 C70 42 94 52 92 78 C91 96 79 106 64 106 C49 106 36 96 36 78 C36 62 47 58 48 44 C57 50 64 42 66 24 Z", BRANCO, w=5) + f("M65 64 C70 74 80 78 78 90 C77 98 71 102 64 102 C57 102 50 98 50 89 C50 80 60 76 65 64 Z", c),
    "agua": lambda c: p("M64 22 C78 46 92 58 92 77 C92 95 80 106 64 106 C48 106 36 95 36 77 C36 58 50 46 64 22 Z", BRANCO, w=5) + f("M86 72 C90 92 76 103 60 101 C76 96 84 86 86 72 Z", _mix(c, "#ffffff", .45)) + p("M47 78 C48 88 53 93 59 95", "none", _mix(c, "#ffffff", .2), 5),
    "floresta": lambda c: p("M36 96 C22 54 54 28 98 30 C104 74 78 104 42 90 Z", BRANCO, w=5) + p("M32 104 C44 84 60 64 82 46 M54 74 L54 56 M54 74 L74 76 M68 60 L68 46 M68 60 L84 60", "none", _mix(c, "#103018", .25), 5),
    "pedra": lambda c: p("M22 98 L48 44 L62 66 L80 32 L106 98 Z", BRANCO, w=5) + f("M80 38 L101 95 L74 95 L82 70 Z", _mix(c, "#ffffff", .5)) + f("M48 51 L68 95 L48 95 L52 74 Z", _mix(c, "#ffffff", .5)),
    "vento": lambda c: "".join(_linha(d, BRANCO, 9) for d in ("M24 50 L74 50 C92 50 91 28 77 29 C70 30 67 36 70 41", "M22 67 L92 67 C108 67 106 90 91 89 C84 88 82 82 85 77", "M30 84 L60 84 C73 84 71 103 60 101 C55 100 53 96 55 92")),
    "neve": lambda c: floco(64, 64, 40, K, 17) + floco(64, 64, 40, BRANCO, 9),
    "pantano": lambda c: el(56, 74, 27, 27, BRANCO, 5) + el(88, 46, 14, 14, BRANCO, 5) + el(48, 32, 9, 9, BRANCO, 4) + f("M78 66 C84 86 70 100 52 98 C68 94 76 84 78 66 Z", _mix(c, "#ffffff", .5)) + el(47, 64, 6, 5, _mix(c, "#ffffff", .35)) + el(84, 42, 3.5, 3, _mix(c, "#ffffff", .35)),
    "metal": lambda c: p(_raio(64, 64, 42), BRANCO, w=5) + el(64, 64, 15, 15, c, 5),
    "fantasma": lambda c: p("M34 106 L34 62 C34 38 48 24 64 24 C80 24 94 38 94 62 L94 106 L84 96 L74 106 L64 96 L54 106 L44 96 Z", BRANCO, w=5) + el(53, 60, 7, 10, c, 4) + el(76, 60, 7, 10, c, 4),
    # cabeça de dragão de perfil: chifre para trás, focinho, dente e olho
    "dragao": lambda c: p("M20 24 C44 24 60 32 70 44 C88 46 104 58 110 74 C106 84 96 88 84 86 L66 86 C64 96 66 102 72 108 C52 108 36 98 34 80 C33 66 38 56 46 50 C40 38 32 30 20 24 Z", BRANCO, w=5) + f("M44 72 C46 88 54 98 64 103 C56 94 56 84 62 78 C72 82 92 82 104 74 C88 74 70 70 60 62 C54 58 44 62 44 72 Z", _mix(c, "#ffffff", .5)) + p("M70 58 L84 62 L74 67 Z", K, K, 3) + p("M78 87 L83 97 L88 86 Z", BRANCO, w=4),
    "eletrico": lambda c: p("M74 18 L36 70 L58 70 L50 110 L94 54 L70 54 Z", BRANCO, w=5) + f("M71 28 L66 56 L88 57 L56 98 L62 66 L46 66 Z", _mix(c, "#ffffff", .72)),
}


def tipo(el_id, cor):
    s = el(64, 66, 56, 56, _mix(cor, "#100a20", .45), 6) + el(64, 62, 56, 56, cor, 6)
    s += f("M104 26 C122 52 116 96 74 112 C100 98 110 66 104 26 Z", _mix(cor, "#100a20", .22)) + p("M20 48 C26 32 38 22 52 17", "none", _mix(cor, "#ffffff", .55), 6)
    return s + GLIFO[el_id](cor)


def taca(x=0, y=0, k=1.0):
    s = p("M30 26 C8 24 8 58 38 62 M98 26 C120 24 120 58 90 62", "none", K, 17) + p("M30 26 C8 24 8 58 38 62 M98 26 C120 24 120 58 90 62", "none", OURO2, 8)
    s += p("M54 74 L74 74 L78 96 L50 96 Z", OURO2, w=6) + p("M26 14 L102 14 C102 54 90 78 64 80 C38 78 26 54 26 14 Z", OURO, w=6)
    s += f("M84 18 L98 18 C97 50 86 72 66 76 C80 64 85 44 84 18 Z", OURO2) + p("M38 24 C38 40 42 52 48 60", "none", OURO3, 7) + estrela(64, 42, 17, BRANCO, 4)
    s += p("M36 94 L92 94 L98 114 L30 114 Z", "#8a5a34", w=6) + p("M46 104 L82 104", "none", OURO, 6)
    return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'


def medalha(x=0, y=0, k=1.0):
    s = p("M34 8 L62 8 L74 60 L54 66 Z", "#d8485f", w=6) + p("M94 8 L66 8 L54 60 L74 66 Z", "#a92f4b", w=6) + f("M78 12 L88 12 L74 58 L68 56 Z", "#fbeed8")
    s += el(64, 84, 36, 36, OURO2, 6) + el(64, 81, 36, 36, OURO, 6) + el(64, 81, 25, 25, OURO3, 4) + estrela(64, 81, 19, "#d8485f", 4) + p("M38 68 C42 60 48 56 54 54", "none", "#ffffff", 4)
    return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'


def icones(cores):
    i = {"tipo_" + k: tipo(k, cores[k]) for k in GLIFO}
    i["ev_cintilantes"] = el(64, 64, 57, 57, "#2a2f7a", 6) + f("M100 24 C122 60 106 110 56 118 C96 104 108 66 100 24 Z", "#1d2058") + p("M70 24 C48 28 34 46 38 68 C42 92 68 104 90 92 C70 90 56 76 56 58 C56 42 62 32 70 24 Z", OURO, w=5) + estrela(86, 48, 17, OURO3, 5) + estrela(100, 76, 9, BRANCO, 4) + estrela(36, 34, 7, BRANCO, 3)
    lingote = lambda x, y: f'<g transform="translate({x} {y})">' + p("M4 34 L16 6 L62 6 L74 34 L70 48 L8 48 Z", "#2b2f45", w=6) + f("M18 9 L60 9 L69 32 L9 32 Z", "#4a5272") + p("M28 16 L36 26 L46 14 M50 26 L56 18", "none", "#7fe0ff", 5) + "</g>"
    i["ev_aco"] = p("M66 4 C72 22 104 30 104 66 C104 92 86 104 64 104 C42 104 24 92 24 66 C24 46 40 44 42 28 C54 34 64 22 66 4 Z", "#3aa5e8", w=6) + f("M66 40 C72 52 88 58 86 78 C84 92 74 98 64 98 C54 98 44 92 44 78 C44 66 60 58 66 40 Z", "#a8e8ff") + lingote(2, 72) + lingote(52, 72) + lingote(27, 40)
    i["ev_fendas"] = p("M66 4 C96 34 96 92 62 124 C34 96 32 36 66 4 Z", "#5a2fb0", w=6) + f("M66 20 C84 44 84 84 63 108 C46 86 46 44 66 20 Z", "#b06cff") + f("M66 38 C74 54 74 76 64 92 C56 76 56 54 66 38 Z", "#fbeaff") + "".join(p(d, "#d9b0ff", w=5) for d in ("M22 34 L38 44 L26 54 L12 46 Z", "M100 26 L116 36 L106 48 L92 38 Z", "M104 84 L120 90 L112 106 L96 98 Z", "M14 82 L30 78 L32 94 L18 98 Z"))
    dedo = lambda x, y, a: f'<ellipse cx="{x}" cy="{y}" rx="9" ry="13" transform="rotate({a} {x} {y})" fill="{BRANCO}" stroke="{K}" stroke-width="5"/>'
    i["ev_cacada"] = el(64, 64, 57, 57, "#f0703a", 6) + el(64, 64, 45, 45, "#ffd9a8", 5) + el(64, 64, 33, 33, "#d8485f", 5) + dedo(36, 58, -28) + dedo(52, 40, -10) + dedo(76, 40, 10) + dedo(92, 58, 28) + p("M64 58 C80 58 92 76 88 88 C84 98 74 92 64 92 C54 92 44 98 40 88 C36 76 48 58 64 58 Z", BRANCO, w=5)
    i["ev_totens"] = el(64, 118, 40, 7, "#1b224244") + p("M42 60 L86 60 L92 116 L36 116 Z", "#7a8096", w=6) + f("M74 63 L83 63 L88 113 L74 113 Z", "#5a6078") + p("M52 76 L60 88 L52 100 M68 78 L78 78 M68 92 L78 100", "none", "#8ff0b0", 5) + el(64, 40, 34, 34, "#5a6078", 6) + el(64, 40, 24, 24, "#46d98a", 5) + el(64, 40, 13, 13, "#d8ffe8", 0) + estrela(64, 40, 9, "#1f7356", 0) + p("M16 24 L26 30 M14 48 L24 46 M112 24 L102 30 M114 48 L104 46", "none", "#8ff0b0", 6)
    i["ev_torneio"] = taca(2, 4, .97)
    i["medalha_torneio"] = medalha(0, 2, .98)
    i["carta_semana"] = p("M10 32 L118 32 L118 104 L10 104 Z", "#f2dfb4", w=6) + f("M84 60 L115 38 L115 101 L10 101 Z", "#e0c48c") + p("M12 34 L64 76 L116 34", "#fbeed0", w=6) + p("M12 102 L50 66 M116 102 L78 66", "none", K, 5) + el(64, 76, 19, 19, "#c9364f", 5) + estrela(64, 76, 10, "#ffd9a0", 0)
    return i


def objetos():
    """nome do arquivo -> (largura px, altura px, desenho em escala 6 px por pixel)."""
    papel = lambda x, y, w, h, cor, a: f'<g transform="rotate({a} {x} {y})"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{cor}" stroke="{K}" stroke-width="4"/><path d="M{x + 5} {y + 10} L{x + w - 6} {y + 10} M{x + 5} {y + 18} L{x + w - 10} {y + 18}" stroke="#8a6a4a" stroke-width="3"/></g>' + el(x + w / 2, y + 2, 4, 4, "#d8485f", 2)
    o = {}
    o["obj_quadro_avisos"] = (26, 31, p("M26 60 L40 60 L40 182 L26 182 Z M116 60 L130 60 L130 182 L116 182 Z", "#7a4a2c", w=6) + p("M12 44 L144 44 L144 136 L12 136 Z", "#a86f42", w=7) + p("M24 56 L132 56 L132 124 L24 124 Z", "#d3a066", w=4)
                              + papel(32, 62, 30, 34, "#fdf3d8", -4) + papel(70, 64, 26, 26, "#cfe8ff", 5) + papel(102, 62, 24, 40, "#fdf3d8", 2) + papel(62, 96, 34, 22, "#ffe0a0", -2) + p("M4 46 L20 18 L136 18 L152 46 Z", "#8f2440", w=7) + f("M22 24 L134 24 L140 32 L18 32 Z", "#c9485f") + estrela(78, 32, 12, OURO, 4))
    o["obj_int_torneio_taca"] = (16, 21, taca(0, 0, .75) + p("M14 84 L82 84 L86 122 L10 122 Z", "#5d3a24", w=6) + p("M28 96 L68 96 L68 110 L28 110 Z", OURO, w=4))
    v = p("M8 20 L184 20 L184 170 L8 170 Z", "#7a4a2c", w=7) + p("M20 32 L172 32 L172 128 L20 128 Z", "#31406e", w=5) + f("M20 78 L172 78 L172 84 L20 84 Z", "#5d3a24")
    v += "".join(medalha(x, y, .34) for x, y in ((26, 34), (74, 34), (122, 34))) + taca(30, 88, .3) + taca(78, 86, .32) + taca(126, 88, .3)
    v += f("M28 36 L52 36 L30 76 L24 76 Z M66 36 L74 36 L46 124 L38 124 Z", "#ffffff44") + p("M8 136 L184 136 M96 136 L96 170", "none", K, 6) + el(86, 153, 4, 4, OURO, 2) + el(106, 153, 4, 4, OURO, 2) + p("M2 8 L190 8 L190 24 L2 24 Z", "#96613a", w=6)
    o["obj_int_torneio_vitrine"] = (32, 29, v)
    o["obj_int_torneio_estandarte"] = (17, 28, p("M4 12 L98 12", "none", K, 16) + p("M4 12 L98 12", "none", OURO2, 8) + p("M14 16 L88 16 L88 132 L51 160 L14 132 Z", "#b8344f", w=6) + f("M68 19 L85 19 L85 131 L68 143 Z", "#8f2440") + p("M24 26 L78 26 L78 126 L51 146 L24 126 Z", "none", OURO, 5) + estrela(51, 62, 21, OURO, 5) + p("M36 98 L66 98 M40 110 L62 110", "none", OURO3, 6) + el(4, 12, 6, 6, OURO, 4) + el(98, 12, 6, 6, OURO, 4))
    o["obj_int_torneio_boneco"] = (19, 27, el(57, 154, 34, 6, "#1b224244") + p("M50 90 L64 90 L64 152 L50 152 Z", "#7a4a2c", w=6) + p("M30 148 L84 148 L84 158 L30 158 Z", "#5d3a24", w=5) + p("M6 56 L108 56 L108 72 L6 72 Z", "#8a5a34", w=6) + p("M32 46 C28 72 30 98 36 108 L78 108 C84 98 86 72 82 46 Z", "#e6c06a", w=6) + f("M68 50 L79 50 C82 74 80 96 76 104 L66 104 C70 84 71 66 68 50 Z", "#c4973f")
                                    + el(57, 78, 19, 19, "#fdf8ea", 5) + el(57, 78, 12, 12, "#d8485f", 4) + el(57, 78, 4, 4, "#fdf8ea") + p("M34 28 C34 10 44 4 57 4 C70 4 80 10 80 28 C80 42 70 48 57 48 C44 48 34 42 34 28 Z", "#f0d08a", w=6) + p("M44 24 L50 30 M50 24 L44 30 M64 24 L70 30 M70 24 L64 30 M48 39 L66 39", "none", K, 4) + p("M32 48 L82 48 L82 56 L32 56 Z", "#b8344f", w=4))
    return o


VINHO = [rgb(x) for x in ("#3a0f22", "#6e1c36", "#a42c4a", "#cf4a60", "#ee8a86")]
DOURADO = [rgb(x) for x in ("#5a3414", "#a06a1e", "#dc9f34", "#ffd35c", "#fff2b8")]


def pregoeiro():
    im = Image.open(os.path.join(MAPA, "morador_agua_5.png")).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 100:
                continue
            h, s, v = hsv((r, g, b))
            if 0.5 < h < 0.75 and s > 0.25 and v > 0.16:  # a farda azul vira vinho
                px[x, y] = rampa(min(0.99, v * 1.35), VINHO) + (a,)
    pp.por_cima(im, quepe).save(os.path.join(MAPA, "pregoeiro.png"), optimize=True)


def quepe(im):
    px = im.load()
    for l in range(4):  # galão dourado no quepe e pena
        for c in range(3):
            x0, y0 = c * 32, l * 48
            col = [(x, y) for y in range(y0, y0 + 48) for x in range(x0, x0 + 32) if px[x, y][3] > 100]
            topo = min(y for _, y in col)
            faixa = [x for x, y in col if y == topo + 7]
            for x in range(min(faixa) + 1, max(faixa)):
                px[x, topo + 7] = rgb("#ffd35c" if (x - x0) % 3 else "#dc9f34") + (255,)
            pele, sombra = rgb("#f0b98c"), rgb("#c98a63")
            for yy in range(topo + 8, topo + 11):  # aba escura
                for x in range(x0 + 8, x0 + 25):
                    if px[x, yy][3] > 100:
                        px[x, yy] = rgb("#2a1720" if yy < topo + 10 else "#1a0f16") + (255,)
            for yy in range(topo + 11, topo + 16):  # o rosto, que a aba escondia
                for x in range(x0 + 10, x0 + 23):
                    px[x, yy] = (sombra if yy == topo + 11 or x in (x0 + 10, x0 + 22) else pele) + (255,)
            for ex in (x0 + 13, x0 + 19):
                px[ex, topo + 12] = px[ex, topo + 13] = rgb("#241420") + (255,)
            for x in list(range(x0 + 13, x0 + 16)) + list(range(x0 + 17, x0 + 20)):  # bigode
                px[x, topo + 15] = rgb("#4a2a1c") + (255,)
            px0 = max(faixa) - 3
            for dx, dy, cor in ((0, 1, "#fdf8ea"), (0, 0, "#fdf8ea"), (1, -1, "#fdf8ea"), (1, 0, "#dcebfa"), (1, 1, "#dcebfa"), (2, -2, "#fdf8ea"), (2, -1, "#dcebfa"), (2, 0, K), (3, -2, K), (3, -1, K), (2, -3, K), (1, -2, K), (0, -1, K), (-1, 0, K), (2, 1, K), (3, -3, K)):
                xx, yy = px0 + dx, topo + 2 + dy
                if x0 <= xx < x0 + 32 and y0 <= yy:
                    px[xx, yy] = rgb(cor) + (255,)
    return im


def traje():
    """Campeão do Torneio: a cota de malha vira armadura dourada com pano vinho."""
    for g in ("menino", "menina"):
        base = os.path.join(MAPA, "traje_cota_malha_%s" % g)
        im = Image.open(base + ".png").convert("RGBA")
        px = im.load()
        pele = Image.open(base + "_pele.png").convert("RGBA").load()
        for y in range(im.height):
            for x in range(im.width):
                r, gg, b, a = px[x, y]
                if a < 100 or (pele[x, y][0] > 40 and pele[x, y][3] > 100):
                    continue
                h, s, v = hsv((r, gg, b))
                if 0.5 < h < 0.75 and s > 0.38:
                    px[x, y] = rampa(min(0.99, 0.22 + v * 0.75), VINHO) + (a,)
                elif (s < 0.3 or 0.5 < h < 0.75) and v > 0.24:
                    px[x, y] = rampa(min(0.99, (v - 0.24) * 1.35), DOURADO) + (a,)
        im.save(os.path.join(MAPA, "traje_campeao_torneio_%s.png" % g), optimize=True)
        shutil.copy(base + "_pele.png", os.path.join(MAPA, "traje_campeao_torneio_%s_pele.png" % g))


def main():
    with open(os.path.join(RAIZ, "jogo", "data", "elementos.json"), encoding="utf-8") as fh:
        els = json.load(fh)
    els = els.get("elementos", els)
    ic = icones({k: els[k]["cor"] for k in GLIFO})
    lista = [(os.path.join(ITENS, n + ".png"), 128, 128, d, 1) for n, d in ic.items()]
    ob = objetos()
    for n, (w, h, d) in ob.items():
        lista.append((os.path.join(MAPA, n + ".png"), w * 6 + 24, h * 6 + 24, f'<g transform="translate(12 12)">{d}</g>', 2))
    desenhar(lista)
    for n, (w, h, d) in ob.items():
        pixelar(os.path.join(MAPA, n + ".png"), w, h)
    pregoeiro()
    traje()
    print("ok: %d ícones, %d objetos, Pregoeiro e traje" % (len(ic), len(ob)))


if __name__ == "__main__":
    main()
