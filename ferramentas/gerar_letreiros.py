#!/usr/bin/env python3
"""Letreiros das cidades: um símbolo por tipo de lugar, igual em todos os reinos.

Saída em jogo/arte/mapa/:
  lugar_<tipo>.png      o símbolo sozinho, 12x12 (minimapa, Painel da Cidade e faixa com o nome)
  letreiro_<tipo>.png   a plaquinha de madeira com o símbolo, 18x27 (fica ao lado da porta)
  letreiro_<tipo>_hd.png  a mesma placa com 3x mais detalhe (é a que aparece no mapa)
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "jogo", "arte", "mapa")

C = {"k": (38, 26, 52), "w": (255, 250, 236), "l": (214, 206, 222), "s": (150, 150, 172), "d": (92, 92, 116),
     "y": (255, 206, 84), "Y": (206, 142, 40), "r": (232, 76, 84), "R": (160, 40, 62), "o": (255, 150, 66),
     "g": (110, 206, 106), "G": (44, 132, 78), "c": (128, 226, 250), "b": (74, 150, 236), "B": (40, 84, 170),
     "p": (190, 134, 250), "P": (112, 66, 190), "n": (186, 126, 74), "N": (116, 72, 44), "f": (255, 178, 196)}

SIMBOLOS = {
    "escola": ("""
............
.kkkk..kkkk.
kwwwwkkwwwwk
kwllwkkwllwk
kwwwwkkwwwwk
kwllwkkwllwk
kwwwwkkwwwwk
kwllwkkwllwk
kbwwwkkwwwbk
kbbbbkkbbbbk
.kkkkkkkkkk.
............""", "b"),
    "ginasio": ("""
kk........kk
kwk......kwk
kwwk....kwwk
.kwwk..kwwk.
..kwwkkwwk..
...kwwwwk...
....kwwk....
.kkkwwwwkkk.
.kykwkkwkyk.
..kyk..kyk..
.kNkkkkkkNk.
.kk......kk.""", "r"),
    "fendas": ("""
.....kk.....
....kppk....
...kpwwpk...
..kpwccwpk..
.kpwcPPcwpk.
.kpwcPPcwpk.
.kpwcPPcwpk.
.kpwcPPcwpk.
..kpwccwpk..
...kpwwpk...
....kppk....
.....kk.....""", "P"),
    "mercado": ("""
....kkkk....
...kNnnNk...
....kNNk....
...knnnnk...
..knnnnnnk..
.knnnyynnnk.
.knnyyYYnnk.
.knnyYyYnnk.
.knnnYYnnnk.
.knnnnnnnnk.
..kNNNNNNk..
...kkkkkk...""", "g"),
    "ferreiro": ("""
............
kkkkkkkkkk..
kllllllllkk.
kssssssssslk
.kksssssssk.
...kddddkk..
....kddk....
....kddk....
...kddddk...
..kssssssk..
.kddddddddk.
.kkkkkkkkkk.""", "o"),
    "cura": ("""
............
..kkk..kkk..
.kfffkkfffk.
kfwwffffffrk
kfwfffwfffrk
kfffffwfffrk
.kffwwwwwrk.
..kfffwfrk..
...kffwrk...
....kfrk....
.....kk.....
............""", "G"),
    "alquimista": ("""
....kkkk....
....kNnk....
.....kkk....
....klwk....
....klwk....
...klwwlk...
..klgwglwk..
.kggggwgggk.
.kgwggggGgk.
.kgggwgGGGk.
..kGGGGGGk..
...kkkkkk...""", "P"),
    "creche": ("""
............
...kk..kk...
..kwwkkwwk..
..kwwkkwwk..
.kkwwkkwwkk.
kwwkkkkkkwwk
kwwkkwwkkwwk
.kkkwwwwkkk.
..kwwwwwwk..
..kwwffwwk..
..kkwkkwkk..
...kk..kk...""", "y"),
    "observatorio": ("""
.....kk.....
.....yk.....
....kyyk....
....kywk....
kkkkyywykkkk
kyyyywwyyyYk
.kyyywyyyYk.
..kyyyyyYk..
..kyyyyyYk..
.kyyyYYyyYk.
.kyYkkkkyYk.
.kkk....kkk.""", "B"),
    "taverna": ("""
...kkkkk....
..kwwwwwk...
.kwwlwwwwk..
.kwwwwwlwkkk
.kyywyywykyk
.kyyyyyyykyk
.kyoyyoyyk.k
.kyoyyoyykyk
.kyoyyoyykyk
.kYYYYYYYkk.
..kkkkkkk...
............""", "N"),
    "moveis": ("""
..kk........
.knnk.......
.knNk.......
.knNk.......
.knNk.......
.knNkkkkkk..
.knnnnnnnnk.
.krrrrrrrRk.
.kNNNNNNNNk.
.knk....knk.
.knk....knk.
.kk......kk.""", "n"),
    "joalheria": ("""
............
..kkkkkkkk..
.kcwwccbbbk.
kcwwcccbbBBk
kkkkkkkkkkkk
kccwccbbbBBk
.kccwcbbBBk.
..kccwbbBk..
...kccbBk...
....kcBk....
.....kk.....
............""", "p"),
    "cartas": ("""
............
...kkkkkkk..
..kpppppppk.
.kkkkkkkkPk.
.kwwwwwwkPk.
.kwrwwwwkPk.
.kwwrrwwkPk.
.kwrrrrwkPk.
.kwwrrwwkPk.
.kwwwwrwkkk.
.kwwwwwwk...
.kkkkkkkk...""", "r"),
    "museu": ("""
.....kk.....
...kkwwkk...
.kkwwwwwwkk.
kwwwwwwwwwwk
kkkkkkkkkkkk
.kwk.kk.kwk.
.kwkkwwkkwk.
.klkklwkklk.
.klkklwkklk.
.klkklwkklk.
kwwwwwwwwwwk
kkkkkkkkkkkk""", "s"),
    "torre": ("""
.....kk.....
....kppk....
....kpPk....
...kppPPk...
..kpppPPPk..
..kkkkkkkk..
...ksssdk...
...ksykdk...
...ksykdk...
...ksssdk...
..ksssdddk..
..kkkkkkkk..""", "P"),
    "mina": ("""
...kkkkk....
..kccccck...
.kckkkkcck..
.kk..knkcck.
.....knkkck.
....knk.kck.
...knk..kck.
..knk....kk.
.knk........
knk.........
kk..........
............""", "d"),
    "arena": ("""
kkkkkkkkkkkk
kykyyyyyykyk
kykywyyyYkyk
kykywyyyYkyk
.kkywyyyYkk.
..kyyyyYYk..
...kyyYYk...
....kyYk....
....kyYk....
...kyyYYk...
..kNNNNNNk..
..kkkkkkkk..""", "R"),
    "guilda": ("""
.kkkkkkkkkk.
.kbbbbwwwwk.
.kbybbwwpwk.
.kbbbbwwwwk.
.kbbbbwwwwk.
.kwwwwbbbbk.
.kwpwwbbybk.
.kwwwwbbbbk.
..kwwwbbbk..
...kwwbbk...
....kwbk....
.....kk.....""", "B"),
    "biblioteca": ("""
............
..kkkkkkkk..
.kRrrrrrrrk.
.kRryyyyrrk.
.kRryrryrrk.
.kRryyyyrrk.
.kRrrrrrrrk.
.kRrrrrrrrk.
.kRkkkkkkkk.
.kRwwwwwwlk.
..kkkkkkkkk.
............""", "G"),
    "casa": ("""
.....kk.....
....krrk....
...krrrRk...
..krrrrRRk..
.krrrrrRRRk.
kkkkkkkkkkkk
.kwwwwwwwlk.
.kwcckkwwlk.
.kwcckNkwlk.
.kwwwkNkwlk.
.kwwwkNkwlk.
.kkkkkkkkkk.""", "y"),
    "portao": ("""
...kkkkkk...
..kssllssk..
.ksskkkkssk.
.kskppppksk.
kskpwppcpksk
kskppcpppksk
kskpppwppksk
kskcpppppksk
kskppwpcpksk
kskppppppksk
ksskkkkkkssk
kkkkkkkkkkkk""", "P"),
    "covil": ("""
....kkkk....
..kkPPPPkk..
.kPkkkkkkPk.
.kPkkkkkkkk.
kPkkkkkkkkk.
kPkkkkkkkk..
kPkkkkkkkk..
kPPkkkkkkkk.
.kPPkkkkkPk.
.kPPPkkkPPk.
..kkPPPPkk..
....kkkk....""", "r"),
    "totem": ("""
....kkkk....
...kcccck...
...kcwcck...
....kkkk....
...kssssk...
...kscsdk...
...kccsdk...
...kscsdk...
...kssddk...
...ksssdk...
..kssssddk..
..kkkkkkkk..""", "b"),
    "grama": ("""
............
......k.....
.k...kgk..k.
kgk..kgk.kgk
kgGk.kgk.kGk
.kgGkgGkkGk.
.kgGkgGkgGk.
..kgGgGgGk..
..kgGgGgGk..
.kgGgGGgGGk.
.kGGGGGGGGk.
..kkkkkkkk..""", "G"),
}


# Lugares do Ermo de Umbra: só o Abrigo pendura letreiro; os outros usam o símbolo no Painel da Cidade e no minimapa.
SO_SIMBOLO = ("altar", "covil_dragao", "farol", "cripta")
SIMBOLOS.update({
    "abrigo": ("""
............
.....kk.....
....kyyk....
...kyNyk....
...kyNNyk...
..kyNrNNyk..
..kyrrrNyk..
..kyrrrryk..
...kyrryk...
.kkkkkkkkkk.
.kddkddkddk.
.kkkkkkkkkk.""", "r"),
    "altar": ("""
.....kk.....
....kggk....
....kgGk....
...kgGGgk...
...kgwGgk...
....kggk....
.kkkkkkkkkk.
.kssssssssk.
..kssddssk..
..kssddssk..
.kssssssssk.
.kkkkkkkkkk.""", "G"),
    "covil_dragao": ("""
.kk......kk.
kwwk....kwwk
kwwwkkkkwwwk
.kwwwwwwwwk.
.kwkkwwkkwk.
.kwkrwwrkwk.
.kwwwwwwwwk.
..kwwkkwwk..
..kwwwwwwk..
..kwkwwkwk..
...k.kk.k...
............""", "r"),
    "farol": ("""
.....kk.....
....kssk....
...kssssk...
..kkkkkkkk..
yykgwwwwgkyy
yykgwwwwgkyy
..kkkkkkkk..
...kssdk....
...kssddk...
..ksssddk...
..kssssddk..
..kkkkkkkk..""", "y"),
    "cripta": ("""
....kkkk....
..kkwwwwkk..
..kwwwwwwk..
.kwwkwwkwwk.
.kwwkwwkwwk.
.kwwwwwwwwk.
.kwwwkkwwwk.
.kwwwwwwwwk.
.kwwwwwwwwk.
.kwwkwwkwwk.
.kwk.kk.kwk.
..k......k..""", "p"),
})


def simbolo(txt):
    linhas = txt.strip("\n").split("\n")
    assert len(linhas) == 12 and all(len(l) == 12 for l in linhas), [len(l) for l in linhas]
    im = Image.new("RGBA", (12, 12))
    for y, l in enumerate(linhas):
        for x, c in enumerate(l):
            if c != ".":
                im.putpixel((x, y), C[c] + (255,))
    return im


def misturar(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def letreiro(ic, cor):
    """Placa pendurada num poste: moldura de madeira, fundo na cor do lugar e o símbolo no meio."""
    k, N, n = C["k"], C["N"], C["n"]
    claro = misturar(n, C["w"], 0.35)
    fundo, fundo2 = misturar(C[cor], C["k"], 0.52), misturar(C[cor], C["k"], 0.66)
    im = Image.new("RGBA", (18, 27))

    def ret(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                im.putpixel((x, y), c + (255,))
    ret(7, 17, 10, 26, k)          # poste
    ret(8, 17, 9, 25, n)
    ret(9, 17, 9, 25, N)
    ret(5, 25, 12, 26, k)          # pé
    ret(6, 25, 11, 25, N)
    ret(1, 0, 16, 17, k)           # contorno da placa
    ret(0, 1, 17, 16, k)
    ret(1, 1, 16, 16, n)
    ret(1, 1, 16, 1, claro)
    ret(1, 16, 16, 16, N)
    ret(16, 2, 16, 16, N)
    ret(2, 2, 15, 15, fundo)
    ret(2, 10, 15, 15, fundo2)
    for x, y in ((1, 1), (16, 1), (1, 16), (16, 16)):
        im.putpixel((x, y), C["y"] + (255,))
    im.alpha_composite(ic, (3, 3))
    return im


def triplo(im):
    """Scale3x: triplica o desenho arredondando as escadinhas, sem inventar cor."""
    w, h = im.size
    q = lambda x, y: im.getpixel((min(w - 1, max(0, x)), min(h - 1, max(0, y))))
    out = Image.new("RGBA", (w * 3, h * 3))
    for y in range(h):
        for x in range(w):
            a, b, c, d, e, f, g, i, j = [q(x + dx, y + dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
            n = [e] * 9
            if b != i and d != f:
                n = [d if d == b else e, b if (d == b and e != c) or (b == f and e != a) else e, f if b == f else e,
                     d if (d == b and e != g) or (d == i and e != a) else e, e, f if (b == f and e != j) or (i == f and e != c) else e,
                     d if d == i else e, i if (d == i and e != j) or (i == f and e != g) else e, f if i == f else e]
            for k in range(9):
                out.putpixel((x * 3 + k % 3, y * 3 + k // 3), n[k])
    return out


def letreiro_hd(ic, cor):
    """Placa nítida: poste torneado, moldura de tábuas com pregos dourados e o fundo do lugar com luz de cima."""
    from gerar_natureza import capim
    from gerar_predios_ozne import MADEIRA, OURO, S, Obra, Rampa
    hx = lambda c: "#%02x%02x%02x" % c
    f = [misturar(C[cor], C["k"], t) for t in (0.74, 0.62, 0.50, 0.36)]
    fundo = Rampa(*[hx(c) for c in f])
    o = Obra(54, 81, sum(map(ord, cor)))
    o.poste(23.5, 48, 30.5, 78, MADEIRA, 1.3, 0, 0.58)
    o.barra(17, 74.5, 37, 79, MADEIRA, 1.2, 0.2, 0.56)
    capim(o, (15, 39), 79.5)
    im, d = o.folha()
    d.rounded_rectangle([2 * S, 2 * S, 52 * S, 52 * S], 4 * S, fill=MADEIRA(0.62))
    o.por(im, 1.5, 0.3, 0, 4)
    im, d = o.folha()
    d.rectangle([7 * S, 7 * S, 47 * S, 47 * S], fill=fundo(0.35))
    d.rectangle([7 * S, 7 * S, 47 * S, 26 * S], fill=fundo(0.66))
    d.polygon([(7 * S, 7 * S), (30 * S, 7 * S), (12 * S, 47 * S), (7 * S, 47 * S)], fill=fundo(0.86))
    d.polygon([(7 * S, 26 * S), (21.5 * S, 26 * S), (12 * S, 47 * S), (7 * S, 47 * S)], fill=fundo(0.58))
    o.por(im, 1.2, 0)
    o.barra(3, 3, 51, 7.6, MADEIRA, 0.7, 0.35, 0.86)
    o.barra(3, 46.4, 51, 51, MADEIRA, 0.7, 0.2, 0.52)
    o.poste(3, 6, 7.4, 48, MADEIRA, 0.7, 0.2, 0.74)
    o.poste(46.6, 6, 51, 48, MADEIRA, 0.7, 0.2, 0.54)
    for x in (5.4, 48.6):
        for y in (5.4, 48.6):
            o.bola(x, y, 2.0, OURO, 0.8, 0.2)
    return o, triplo(ic)


def main():
    for nome, (txt, cor) in SIMBOLOS.items():
        ic = simbolo(txt)
        ic.save(os.path.join(SAIDA, "lugar_%s.png" % nome), optimize=True)
        if nome in SO_SIMBOLO:
            continue
        o, grande = letreiro_hd(ic, cor)
        o.salvar("letreiro_%s" % nome, 200)
        letreiro(ic, cor).save(os.path.join(SAIDA, "letreiro_%s.png" % nome), optimize=True)
        caminho = os.path.join(SAIDA, "letreiro_%s_hd.png" % nome)
        placa = Image.open(caminho).convert("RGBA")
        sombra = Image.new("RGBA", grande.size, C["k"] + (0,))
        sombra.putalpha(grande.getchannel("A").point(lambda v: 90 if v else 0))
        placa.alpha_composite(sombra, (11, 11))
        placa.alpha_composite(grande, (9, 9))
        placa.save(caminho, optimize=True)
    print("ok", len(SIMBOLOS), "letreiros")


if __name__ == "__main__":
    main()
