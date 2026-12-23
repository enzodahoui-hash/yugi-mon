"""Piso, papel de parede e tinta da casa (Fase O, seção 4: possibilidades de decoração).

Gera em jogo/arte/decor/:
  casa_N_piso.png, casa_N_parede.png, casa_N_lado.png   máscaras (branco opaco = onde a estampa entra)
  casa_N_sombra.png                                     preto com transparência: devolve luz e sombra da casa original
  piso_<id>.png, parede_<id>.png                        estampas 32x32 que se repetem
e jogo/data/decoracao.json (nomes e preços). Só Pillow. Uso: python3 ferramentas/gerar_decoracao.py [--previa arquivo.png]
"""
import json
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASCAS = os.path.join(RAIZ, "jogo", "arte", "interiores")
SAIDA = os.path.join(RAIZ, "jogo", "arte", "decor")

# polígonos medidos sobre as cascas: "mais" entra, "menos" sai (portas, janelas, escadas, móveis pintados)
R = lambda x0, y0, x1, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
AREAS = {
    1: {"piso": ([R(7, 44, 183, 122), R(81, 122, 111, 143)], []),
        "parede": ([R(8, 7, 183, 38)], [R(120, 8, 146, 33)]), "lado": ([], [])},
    2: {"piso": ([R(23, 47, 160, 159), R(160, 112, 184, 126), R(160, 112, 165, 159), R(180, 47, 251, 159), R(124, 159, 147, 191)],
                 [R(161, 74, 184, 111), R(118, 151, 153, 158), R(166, 127, 184, 160)]),
        "parede": ([R(23, 10, 158, 44), R(180, 17, 250, 44)], [R(206, 17, 224, 38)]),
        "lado": ([[(12, 20), (20, 10), (20, 159), (12, 159)]], [])},
    3: {"piso": ([R(12, 46, 98, 88), R(45, 88, 65, 128), R(107, 46, 183, 187), R(11, 129, 260, 187), R(184, 109, 260, 187), R(170, 187, 197, 215)],
                 [R(98, 96, 107, 128)]),
        "parede": ([R(12, 9, 95, 30), R(108, 9, 183, 30), R(189, 9, 320, 30), R(11, 98, 38, 114), R(77, 98, 98, 114), R(272, 98, 296, 114), R(317, 98, 356, 114)],
                   [R(296, 93, 317, 116), R(40, 9, 45, 30), R(68, 9, 73, 30)]), "lado": ([], [])},
    4: {"piso": ([[(61, 57), (266, 57), (266, 88), (363, 88), (364, 152), (387, 152), (402, 196), (13, 196)]],
                 [[(18, 120), (35, 74), (47, 74), (53, 103), (39, 143), (25, 148)], [(363, 91), (376, 91), (387, 117), (387, 152), (370, 152), (363, 120)]]),
        "parede": ([R(62, 0, 266, 48)], [R(103, 3, 134, 36), R(164, 8, 206, 44), R(209, 8, 250, 42), [(266, 48), (266, 31), (320, 0), (322, 48)]]),
        "lado": ([[(38, 40), (55, 0), (60, 0), (60, 56), (13, 192), (10, 192), (10, 104)], [(364, 14), (400, 104), (402, 196), (388, 154), (388, 116), (377, 90), (364, 88)]],
                 [[(18, 120), (35, 74), (47, 74), (53, 103), (39, 143), (25, 148)], [(362, 91), (376, 91), (388, 117), (388, 153), (362, 153)]])},
    5: {"piso": ([[(96, 94), (128, 94), (128, 83), (322, 83), (322, 112), (334, 119), (354, 119), (369, 111), (372, 98), (431, 189), (440, 210), (24, 210), (33, 189)],
                  R(202, 196, 263, 255)],
                 [R(128, 78, 143, 88), R(192, 78, 207, 88), R(256, 78, 271, 88), R(185, 196, 201, 255), R(264, 196, 279, 255)]),
        "parede": ([R(129, 6, 320, 77)], [R(127, 4, 143, 80), R(192, 4, 208, 80), R(256, 4, 272, 80)]), "lado": ([], [])},
}
ARCOS5 = [(145, 187), (211, 254), (277, 319)]


def mascara(tam, mais, menos):
    m = Image.new("L", tam, 0)
    d = ImageDraw.Draw(m)
    for a in mais:
        d.polygon(a, fill=255)
    for a in menos:
        d.polygon(a, fill=0)
    return m


def como_alfa(m):
    s = Image.new("RGBA", m.size, (255, 255, 255, 0))
    s.putalpha(m)
    return s


def cascas():
    for n, a in AREAS.items():
        im = Image.open(os.path.join(CASCAS, "int_casa_%d.png" % n)).convert("RGB")
        ms = {k: mascara(im.size, *a[k]) for k in ("piso", "parede", "lado")}
        if n == 5:
            d = ImageDraw.Draw(ms["parede"])
            for x0, x1 in ARCOS5:
                d.pieslice((x0, 11, x1, 62), 180, 360, fill=0)
                d.rectangle((x0, 36, x1, 74), fill=0)
        cinza = im.convert("L")
        sombra = Image.new("L", im.size, 0)
        for k, m in ms.items():
            if not m.getbbox():
                continue
            pts = sorted(v for v, q in zip(cinza.tobytes(), m.tobytes()) if q)
            alto = max(1, pts[int(len(pts) * (0.93 if k != "lado" else 0.9))])
            if k == "lado":  # parede de lado: guarda o desenho dos tijolos, só troca a cor
                base = cinza
            else:            # chão e fundo: só a luz geral, sem as tábuas antigas
                fora = Image.composite(cinza, Image.new("L", im.size, pts[len(pts) // 2]), m)
                base = fora.filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(5))
            alvo = base.point(lambda v: int(max(0, min(150, (1 - v / alto) * 255 * (0.95 if k != "lado" else 0.9)))))
            sombra = Image.composite(alvo, sombra, m)
            como_alfa(m).save(os.path.join(SAIDA, "casa_%d_%s.png" % (n, k)), optimize=True)
        if n == 5:  # a Mansão é de noite: a estampa nova acompanha
            tudo = ImageChops.lighter(ms["piso"], ms["parede"])
            sombra = Image.composite(sombra.point(lambda v: min(170, v + 38)), sombra, tudo)
        # pé da parede: 5 px de sombra no chão, senão a estampa parece colada
        bordo = ImageChops.subtract(ms["piso"], ImageChops.offset(ms["piso"], 0, 5))
        sombra = Image.composite(sombra.point(lambda v: min(190, v + 44)), sombra, bordo)
        s = Image.new("RGBA", im.size, (14, 8, 26, 0))
        s.putalpha(sombra)
        s.save(os.path.join(SAIDA, "casa_%d_sombra.png" % n), optimize=True)


# ---------------------------------------------------------------- estampas

def hexa(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, t):
    a, b = hexa(a), hexa(b)
    return "#%02x%02x%02x" % tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def tela(cor):
    im = Image.new("RGB", (32, 32), cor)
    return im, ImageDraw.Draw(im)


def px(im, x, y, cor):
    im.putpixel((x % 32, y % 32), hexa(cor))


def desenho(im, x, y, linhas, cores):
    """Carimbo em pixel art que dá a volta na borda da estampa."""
    for j, l in enumerate(linhas):
        for i, c in enumerate(l):
            if c in cores:
                px(im, x + i, y + j, cores[c])


def tabuas(claro, medio, linha, semente):
    r = random.Random(semente)
    im, d = tela(medio)
    for f in range(4):
        y = f * 8
        d.rectangle((0, y, 31, y + 6), fill=[medio, mix(medio, claro, .35), mix(medio, linha, .12), medio][f])
        for _ in range(4):
            x, w = r.randrange(32), r.randrange(4, 11)
            for k in range(w):
                px(im, x + k, y + r.choice((1, 3, 5)) if k == 0 else y + 3, mix(medio, claro, .55))
        for _ in range(3):
            x, yy, w = r.randrange(32), y + r.choice((2, 5)), r.randrange(3, 8)
            for k in range(w):
                px(im, x + k, yy, mix(medio, linha, .3))
        d.line((0, y + 7, 31, y + 7), fill=linha)
        x = [5, 21, 12, 28][f]
        d.line((x, y, x, y + 6), fill=linha)
        px(im, x + 2, y + 1, linha)
        px(im, x - 2, y + 1, linha)
    return im


def ladrilho(a, b, n, luz=.35, som=.25):
    im, d = tela(a)
    p = 32 // n
    for j in range(n):
        for i in range(n):
            c = a if (i + j) % 2 == 0 else b
            x, y = i * p, j * p
            d.rectangle((x, y, x + p - 1, y + p - 1), fill=c)
            d.line((x, y, x + p - 1, y), fill=mix(c, "#ffffff", luz))
            d.line((x, y, x, y + p - 1), fill=mix(c, "#ffffff", luz * .6))
            d.line((x, y + p - 1, x + p - 1, y + p - 1), fill=mix(c, "#000000", som))
            d.line((x + p - 1, y, x + p - 1, y + p - 1), fill=mix(c, "#000000", som))
    return im


def lajes(base, claro, junta, semente):
    r = random.Random(semente)
    im, d = tela(junta)
    for x0, y0, x1, y1 in ((0, 0, 14, 9), (16, 0, 30, 14), (0, 11, 8, 30), (10, 11, 14, 14), (10, 16, 22, 30), (24, 16, 30, 23), (24, 25, 30, 30)):
        c = mix(base, claro, r.random() * .45)
        d.rectangle((x0, y0, x1, y1), fill=c)
        d.line((x0, y0, x1, y0), fill=mix(c, "#ffffff", .25))
        d.line((x0, y0, x0, y1), fill=mix(c, "#ffffff", .15))
        for _ in range((x1 - x0) * (y1 - y0) // 26):
            px(im, r.randint(x0 + 1, x1), r.randint(y0 + 1, y1), mix(c, junta, .4))
    return im


def pontilhado(base, tons, n, semente):
    r = random.Random(semente)
    im, _ = tela(base)
    for _ in range(n):
        x, y, c = r.randrange(32), r.randrange(32), r.choice(tons)
        px(im, x, y, c)
        if r.random() < .5:
            px(im, x + 1, y, c)
    return im


RUNAS = [["1.1", "111", ".1.", ".1."], ["11.", "1.1", "11.", "1.."], [".1.", "1.1", "1.1", "111"], ["1..", "11.", "1.1", "1.."], ["111", ".1.", "1.1", "1.1"]]


def pisos():
    p = {}
    p["carvalho"] = tabuas("#f0cf94", "#d3a566", "#8a5c30", 1)
    p["nogueira"] = tabuas("#9a6a4a", "#6d432e", "#371e18", 2)
    p["xadrez"] = ladrilho("#efe6d2", "#3a3346", 2)
    m = ladrilho("#f6f1ea", "#e7dfd8", 2, .5, .06)
    d = ImageDraw.Draw(m)
    for a in (((3, 2), (7, 6), (6, 10), (11, 14)), ((20, 18), (24, 21), (23, 26), (28, 30)), ((19, 5), (24, 7), (29, 4))):
        d.line(a, fill="#cdbfc4")
    d.line((0, 15, 31, 15), fill="#d9b45c"); d.line((15, 0, 15, 31), fill="#d9b45c")
    d.line((0, 31, 31, 31), fill="#d9b45c"); d.line((31, 0, 31, 31), fill="#d9b45c")
    for x, y in ((15, 15), (31, 31), (15, 31), (31, 15)):
        px(m, x, y, "#fff0b0")
    p["marmore"] = m
    p["pedra"] = lajes("#8d8a99", "#aeabb8", "#565265", 3)
    g = pontilhado("#5aa052", ["#6fb85f", "#488a48", "#7fc66a", "#4f9450"], 210, 4)
    for x, y, c in ((5, 6, "#ffd84a"), (21, 13, "#f58ab0"), (12, 24, "#ffffff"), (28, 27, "#ffd84a")):
        desenho(g, x, y, [".a.", "aba", ".a."], {"a": c, "b": "#e8902e"})
    p["relva"] = g
    ge = ladrilho("#bfe6f8", "#a6d7f0", 2, .7, .16)
    d = ImageDraw.Draw(ge)
    d.line((3, 12, 9, 6), fill="#ffffff"); d.line((5, 13, 11, 7), fill="#e9faff"); d.line((20, 27, 27, 20), fill="#ffffff"); d.line((21, 6, 25, 10, 24, 13), fill="#84bfe0")
    p["gelo"] = ge
    b = lajes("#3b3140", "#51424f", "#ff7a2a", 5)
    for x, y in ((9, 3), (15, 12), (4, 10), (23, 20), (9, 22), (28, 24), (15, 31)):
        px(b, x, y, "#ffd45a")
    p["basalto"] = b
    a = pontilhado("#e8d3a2", ["#f5e6c0", "#d8bd86", "#e0c892"], 120, 6)
    desenho(a, 4, 5, ["..a..", "aaaaa", ".aaa.", ".a.a."], {"a": "#ef8a6a"})
    desenho(a, 20, 18, [".aa.", "abba", "aaaa"], {"a": "#f7f0f6", "b": "#dcbcd2"})
    d = ImageDraw.Draw(a)
    for y in (13, 29):
        d.line((0, y, 7, y - 1, 15, y, 23, y + 1, 31, y), fill="#d2b67e")
    p["areia"] = a
    ru = ladrilho("#4a3a78", "#42336c", 2, .2, .3)
    for n, (x, y) in enumerate(((6, 5), (22, 5), (6, 21), (22, 21))):
        desenho(ru, x, y, RUNAS[n], {"1": "#b99aff"})
    p["runas"] = ru
    nu = pontilhado("#dff0ff", ["#edf7ff"], 60, 7)
    for x, y in ((2, 5), (18, 20)):
        desenho(nu, x, y, ["...aaa....", ".aaaaaaa..", "aaaaaaaaaa", ".bbbbbbbb."], {"a": "#ffffff", "b": "#b9d8f2"})
    p["nuvens"] = nu
    pa, d = tela("#d9c37a")
    for y in range(0, 32, 2):
        d.line((0, y, 31, y), fill="#cbb267")
    d.rectangle((0, 0, 31, 1), fill="#4f6b45"); d.rectangle((0, 0, 1, 31), fill="#4f6b45")
    for i in range(0, 32, 4):
        px(pa, i, 0, "#7f9a5e"); px(pa, 0, i, "#7f9a5e")
    p["palha"] = pa
    return p


def paredes():
    p = {}
    c = pontilhado("#f1e4c8", ["#f8efd9", "#e8d8b6"], 34, 11)
    p["creme"] = c
    li, d = tela("#e9eef6")
    for x in (0, 16):
        d.rectangle((x, 0, x + 7, 31), fill="#6f94c8"); d.line((x, 0, x, 31), fill="#8fb0dc"); d.line((x + 11, 0, x + 11, 31), fill="#c3d2e8")
    p["listras"] = li
    fl, _ = tela("#dcecc9")
    for x, y, a, b in ((4, 4, "#ef7fa0", "#ffe07a"), (20, 20, "#f4a24e", "#fff3b8"), (21, 4, "#8f8be0", "#ffe07a"), (5, 21, "#ef7fa0", "#ffe07a")):
        desenho(fl, x, y, [".aa..", "aaaa.", "abbaa", ".aaa.", "..g..", ".gg..", "..g.."], {"a": a, "b": b, "g": "#6aa25a"})
    p["florido"] = fl
    no, _ = tela("#232a5c")
    for x, y in ((3, 3), (14, 9), (27, 5), (8, 18), (22, 16), (30, 24), (17, 28), (4, 28)):
        px(no, x, y, "#8f9be8")
    for x, y in ((24, 26), (9, 8)):
        desenho(no, x, y, ["..a..", "..a..", "aabaa", "..a..", "..a.."], {"a": "#ffd97a", "b": "#ffffff"})
    desenho(no, 19, 2, [".aa.", "aa..", "a...", "aa..", ".aa."], {"a": "#fff0b8"})
    p["estrelas"] = no
    re, _ = tela("#8a1f34")
    dam = ["...a...", "..aba..", ".aabaa.", "aabbbaa", ".aabaa.", "..aba..", "...a..."]
    for x, y in ((4, 4), (20, 20)):
        desenho(re, x, y, dam, {"a": "#c98a3a", "b": "#f0c860"})
    for x, y in ((21, 5), (5, 21)):
        desenho(re, x, y, ["..a..", ".aaa.", "aa.aa", ".aaa.", "..a.."], {"a": "#a83448"})
    p["damasco"] = re
    ti, d = tela("#e6d5c2")
    for j in range(4):
        for i in range(-1, 3):
            x = i * 16 + (8 if j % 2 else 0)
            cor = ["#c9745a", "#b9624c", "#d38468", "#bf6b52"][(i + j * 3) % 4]
            d.rectangle((x, j * 8, x + 14, j * 8 + 6), fill=cor); d.line((x, j * 8, x + 14, j * 8), fill=mix(cor, "#ffffff", .25))
    p["tijolo"] = ti
    fo = pontilhado("#2f6b45", ["#275a3b", "#357a4e"], 80, 12)
    for x, y, c in ((2, 2, "#5fae5c"), (12, 10, "#4b9450"), (22, 3, "#74c268"), (4, 18, "#74c268"), (18, 20, "#5fae5c"), (27, 14, "#4b9450")):
        desenho(fo, x, y, ["..aa", ".aab", "aab.", "ab.."], {"a": c, "b": mix(c, "#123a22", .4)})
    p["folhagem"] = fo
    cr, d = tela("#8cc4e6")
    for x, w, a in ((0, 9, "#a9d9f2"), (9, 6, "#79b2da"), (15, 10, "#bfe6f8"), (25, 7, "#8cc4e6")):
        d.polygon([(x, 0), (x + w, 0), (x + w - 2, 31), (x + 2, 31)], fill=a); d.line((x + 2, 2, x + 3, 29), fill="#eafaff")
    p["cristal"] = cr
    p["vulcao"] = lajes("#4a3840", "#63484c", "#2a1c26", 13)
    for x, y in ((15, 3), (15, 4), (9, 12), (9, 13), (9, 20), (23, 21), (23, 22), (24, 24), (3, 10), (4, 10)):
        px(p["vulcao"], x, y, "#ff8a3a")
    ma, d = tela("#2c7fa8")
    for y, c in ((4, "#5fb6d4"), (15, "#4aa2c6"), (26, "#5fb6d4")):
        for x in range(32):
            k = [0, 0, 1, 2, 3, 3, 2, 1][x % 8]
            px(ma, x, y - k, c); px(ma, x, y - k + 1, mix(c, "#2c7fa8", .5))
    desenho(ma, 6, 8, ["..aa.b", ".aaaab", "acaaab", ".aaaab", "..aa.b"], {"a": "#ffb25a", "b": "#e8863a", "c": "#232a5c"})
    desenho(ma, 21, 19, ["b.aa..", "baaaa.", "baaaca", "baaaa.", "b.aa.."], {"a": "#f58ab0", "b": "#d0608c", "c": "#232a5c"})
    p["mar"] = ma
    ar, _ = tela("#392a66")
    for n, (x, y) in enumerate(((3, 3), (19, 11), (6, 20), (24, 25), (13, 13))):
        desenho(ar, x, y, RUNAS[n], {"1": ["#8fe3ff", "#b99aff", "#ffd97a", "#8fe3ff", "#b99aff"][n]})
    for x, y in ((12, 5), (28, 4), (2, 14), (16, 26), (28, 18)):
        px(ar, x, y, "#6a56a8")
    p["arcana"] = ar
    al, d = tela("#ffd9e6")
    for x in (0, 16):
        d.rectangle((x, 0, x + 7, 31), fill="#ffc2d8")
    for x, y in ((9, 4), (25, 20)):
        desenho(al, x, y, [".a.a.", "aaaaa", "aaaaa", ".aaa.", "..a.."], {"a": "#f58ab0"})
    p["algodao"] = al
    return p


NOMES = {
    "pisos": [("carvalho", "Tábuas de carvalho", 2400), ("nogueira", "Tábuas de nogueira", 2400), ("palha", "Esteira de palha", 3200), ("pedra", "Lajes de pedra", 3600),
              ("xadrez", "Ladrilho xadrez", 4800), ("areia", "Areia do Fundo do Mar", 7200), ("relva", "Relva encantada", 7200), ("gelo", "Gelo de Nevália", 9600),
              ("basalto", "Basalto com brasa", 10400), ("runas", "Chão de runas", 14000), ("nuvens", "Chão de nuvens", 16800), ("marmore", "Mármore com ouro", 24000)],
    "paredes": [("creme", "Creme liso", 2000), ("listras", "Listras azuis", 2800), ("tijolo", "Tijolinho", 3200), ("florido", "Papel florido", 4000),
                ("algodao", "Listras de algodão-doce", 4800), ("folhagem", "Parede de folhas", 7200), ("mar", "Peixinhos", 7200), ("vulcao", "Rocha vulcânica", 9600),
                ("cristal", "Cristal de gelo", 9600), ("estrelas", "Noite estrelada", 12000), ("arcana", "Runas arcanas", 15200), ("damasco", "Damasco real", 24000)],
}
TINTAS = [("", "Original", 0), ("clara", "Madeira clara", 600), ("escura", "Madeira escura", 600), ("branca", "Branca", 1000), ("rubi", "Rubi", 1200),
          ("esmeralda", "Esmeralda", 1200), ("safira", "Safira", 1200), ("ametista", "Ametista", 1200), ("ouro", "Dourada", 3600)]


def media(im):
    c = im.resize((1, 1), Image.BOX).getpixel((0, 0))
    return "#%02x%02x%02x" % c[:3]


def main():
    os.makedirs(SAIDA, exist_ok=True)
    cascas()
    dados = {"_comentario": "GERADO por ferramentas/gerar_decoracao.py. cor = tom médio (pinta as paredes de lado)."}
    for grupo, arq, est in (("pisos", "piso", pisos()), ("paredes", "parede", paredes())):
        dados[grupo] = {}
        for i, nome, preco in NOMES[grupo]:
            est[i].save(os.path.join(SAIDA, "%s_%s.png" % (arq, i)), optimize=True)
            dados[grupo][i] = {"nome": nome, "preco": preco, "cor": media(est[i])}
    dados["tintas"] = {i or "original": {"nome": n, "preco": p} for i, n, p in TINTAS}
    with open(os.path.join(RAIZ, "jogo", "data", "decoracao.json"), "w", encoding="utf-8") as fh:
        json.dump(dados, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    if "--previa" in sys.argv:
        previa(sys.argv[sys.argv.index("--previa") + 1], dados)
    print("ok: %d pisos, %d paredes, 5 casas" % (len(dados["pisos"]), len(dados["paredes"])))


def montar(n, piso, parede, dados):
    """O mesmo que o jogo faz (core/decoracao.gd), para conferir sem abrir o Godot."""
    im = Image.open(os.path.join(CASCAS, "int_casa_%d.png" % n)).convert("RGBA")
    for k, arq in (("piso", "piso_" + piso), ("parede", "parede_" + parede)):
        t = Image.open(os.path.join(SAIDA, arq + ".png"))
        cheio = Image.new("RGBA", im.size)
        for y in range(0, im.height, 32):
            for x in range(0, im.width, 32):
                cheio.paste(t, (x, y))
        m = os.path.join(SAIDA, "casa_%d_%s.png" % (n, k))
        im.paste(cheio, (0, 0), Image.open(m).getchannel("A"))
    lado = os.path.join(SAIDA, "casa_%d_lado.png" % n)
    if os.path.exists(lado):
        im.paste(Image.new("RGBA", im.size, dados["paredes"][parede]["cor"]), (0, 0), Image.open(lado).getchannel("A"))
    im.alpha_composite(Image.open(os.path.join(SAIDA, "casa_%d_sombra.png" % n)))
    return im


def previa(arq, dados):
    ps, qs = list(dados["pisos"]), list(dados["paredes"])
    f = Image.new("RGB", (1440, 1150), (255, 0, 255))
    x = y = h = 0
    for i in range(12):
        im = montar(i % 5 + 1, ps[i], qs[i], dados).convert("RGB")
        if x + im.width > 1440:
            x, y, h = 0, y + h + 4, 0
        f.paste(im, (x, y))
        x += im.width + 4
        h = max(h, im.height)
    f.save(arq)


if __name__ == "__main__":
    main()
