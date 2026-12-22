#!/usr/bin/env python3
"""Objetos de quintal das cidades: horta e canteiro na cor de cada reino, varal, caixa de correio, lenha,
espantalho, colmeia, carrinho de mão, vaso e bebedouro de pedra. Saída: jogo/arte/mapa/quintal_*.png (16 px de base).
Quem escolhe onde eles ficam é ferramentas/quintais_mapa.py."""
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_chao_reinos as gcr  # noqa: E402
import gerar_pixelart as gp  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "jogo", "arte", "mapa")

BASE = {"k": (40, 28, 40), "n": (176, 120, 72), "N": (116, 74, 46), "m": (214, 164, 104), "w": (250, 246, 236), "l": (206, 204, 220),
        "s": (164, 162, 178), "S": (112, 110, 130), "r": (222, 78, 78), "R": (152, 42, 56), "y": (252, 210, 92), "Y": (204, 146, 48),
        "b": (92, 160, 232), "B": (54, 100, 176), "g": (104, 184, 92), "G": (50, 120, 70), "o": (244, 150, 64), "c": (150, 224, 246),
        "t": (124, 82, 58), "T": (88, 56, 44), "u": (150, 104, 74), "p": (196, 140, 232)}
# fruto da horta (claro, escuro) e folha (clara, escura) de cada reino
HORTA = {"ozne": ((240, 104, 80), (176, 52, 52), (118, 196, 96), (54, 128, 70)),        # tomate
         "fogo": ((250, 116, 40), (190, 44, 30), (150, 156, 70), (88, 96, 46)),          # pimenta-brasa
         "agua": ((250, 226, 150), (214, 166, 84), (86, 186, 150), (34, 118, 110)),      # abacaxi do mar
         "floresta": ((200, 120, 226), (128, 62, 166), (120, 196, 88), (44, 112, 56)),   # berinjela
         "neve": ((180, 226, 255), (96, 156, 222), (128, 186, 176), (64, 118, 126)),     # repolho de gelo
         "pantano": ((216, 236, 120), (142, 168, 58), (104, 142, 84), (54, 86, 58)),     # cabaça
         "vento": ((255, 220, 96), (222, 156, 42), (140, 206, 98), (70, 142, 68)),       # girassol
         "pedra": ((246, 168, 82), (196, 104, 40), (164, 172, 96), (98, 108, 60))}       # abóbora
TERRA = {"fogo": ((84, 58, 54), (60, 40, 42), (112, 78, 66)), "neve": ((120, 98, 100), (88, 70, 80), (150, 128, 126)),
         "pantano": ((82, 64, 48), (56, 44, 38), (108, 84, 60)), "agua": ((150, 112, 78), (116, 82, 60), (182, 142, 100)),
         "pedra": ((132, 92, 62), (100, 68, 50), (164, 118, 78))}

DESENHOS = {
    "correio": """
................
....kkkkkkkk....
...krrrrrrrRk.y.
..krrrrrrrrRkky.
..krwwwwrrrRkoy.
..krwkkwrrrRk...
..krwwwwrrrRk...
..kRRRRRRRRRk...
..kkkkkkkkkkk...
......knNk......
......knNk......
......knNk......
......knNk......
.....kknNkk.....
.....kGgGgk.....""",
    "lenha": """
.....kkkkkk.....
....kmnkmnNk....
...kknNknNNkk...
..kmnkkkkkkmnk..
.kknNkmnkmnnNkk.
kmnkkknNknNkkmnk
knNkmnkkkkmnknNk
kkkknNkmnknNkkkk
.kNkkkknNkkkkNk.
..kkkkkkkkkkkk..""",
    "espantalho": """
.....kkkkkk.....
....kyyyyyYk....
..kkkyyyyyYkkk..
.kYYYYYYYYYYYYk.
..kkmmmmmmmmkk..
...kmkmmkmmk....
...kmmmmmmmk....
....kmkkkmk.....
.kkkkkmmkkkkkkk.
kyrrrrrrbrrrrRyk
kykrrbrrrrrrRkyk
.kkkrrrrrbrRkkk.
...krrrrrrrRk...
...krbrrrrrRk...
...kRRRRRRRRk...
....kkknNkkk....
......knNk......
......knNk......
......knNk......
.....kkkkkk.....""",
    "colmeia": """
................
......kkkk......
....kkyyyykk....
...kyyyyyyyYk...
...kkkkkkkkkk...
..kyyyyyyyyyYk..
..kyyyyyyyyYYk..
..kkkkkkkkkkkk..
..kyyykkkyyyYk..
..kyyykkkyyYYk..
..kkkkkkkkkkkk..
...kyyyyyyYYk...
...kkkkkkkkkk...
..knnnnnnnnnNk..
..kkkkkkkkkkkk..
...kNk....kNk...""",
    "carrinho": """
................
...kgGk.kgGk....
..kooookroork...
.koooYkrrrrRkk..
kkkkkkkkkkkkknkk
kmnnnnnnnnnNkknk
kmnnnnnnnnnNk.kk
.knnnnnnnnNk....
..kkkkkkkkk.....
..kSsk..kNk.....
.kSkksk.kNk.....
.ksk.Sk.kNk.....
..kSSk..kkk.....
...kk...........""",
    "vaso": """
......kGk.......
...kk.kgk.kk....
..kgGkkgkkgGk...
...kgGkgkgGk....
.kkkkgggggkkkk..
kgggGkgGgkGgggk.
.kkkkkgGgkkkkk..
.....kkkkk......
...kkkkkkkkk....
...kuuuuuuTk....
...kkkkkkkkk....
....kutuutTk....
....ktuuttTk....
....kttttTTk....
.....ktttTk.....
.....kkkkkk.....""",
    "bebedouro": """
................
.......kk.......
......kbck......
......kcbk......
..kkkkkkkkkkkk..
.klcccwccccccsk.
.ksbcccccwccbSk.
.kSbbbbbbbbbBSk.
..kkSSSSSSSSkk..
....kkkkkkkk....
......klSk......
......ksSk......
......ksSk......
....kklssSkk....
...klssssssSk...
...kkkkkkkkkk...""",
}
VARAL = """
.......kk.......
......kmNk......
wwwwwwwkNwwwwwww
.abbak.kN.cddck.
.abbak.kN.cddck.
.abbak.kN.cddck.
.abbak.kN.cddck.
.abbak.kN.cddck.
.kkkkk.kN.cddck.
.......kN.kkkkk.
.......kN.......
.......kN.......
......kmNk......
.....kkkkkk....."""


def desenhar(txt, cores, larg=16):
    ls = txt.strip("\n").split("\n")
    im = Image.new("RGBA", (larg, len(ls)))
    for y, l in enumerate(ls):
        assert len(l) == larg, (y, len(l), l)
        for x, c in enumerate(l):
            if c != ".":
                im.putpixel((x, y), tuple(cores[c]) + (255,))
    return im


def horta(tema, v):
    """Canteiro de terra com duas fileiras de plantas; encosta uma na outra sem emenda na horizontal."""
    fr, fR, fo, fO = HORTA[tema]
    t, T, u = TERRA.get(tema, (BASE["t"], BASE["T"], BASE["u"]))
    r = random.Random("%s%d" % (tema, v))
    im = Image.new("RGBA", (16, 20))
    for y in range(4, 20):
        for x in range(16):
            c = T if y in (4, 11, 12, 19) else u if y in (5, 13) else t
            if c == t and r.random() < 0.10:
                c = T if r.random() < 0.5 else u
            im.putpixel((x, y), c + (255,))
    k = BASE["k"]
    planta = ["..kkk...", ".kaAak..", "kaAaaAk.", "kAafFak.", ".kAFAk..", "..kkk..."]
    vazia = ["........", "...kk...", "..kaAk..", ".kaAaAk.", "..kAAk..", "...kk..."]
    cores = {"k": tuple(int(c * 0.45) for c in fO), "a": fo, "A": fO, "f": fr, "F": fR}
    for j, y0 in enumerate((3, 11)):
        for i, x0 in enumerate((0, 8)):
            d = planta if (i + j + v) % 4 != 3 else vazia
            for y, l in enumerate(d):
                for x, c in enumerate(l):
                    if c != ".":
                        im.putpixel((x0 + x, y0 + y), cores[c] + (255,))
            if d is planta and r.random() < 0.6:  # um segundo fruto
                im.putpixel((x0 + 2, y0 + 3), fr + (255,))
    del k
    return im


def canteiro(tema, v):
    """Floreira de madeira (ou pedra) com flores da cor do reino."""
    p = dict(gcr.PALETAS.get(tema, {}))
    F = p.get("FLORES", gp.FLORES)
    fo, fO = HORTA[tema][2], HORTA[tema][3]
    pedra = tema in ("fogo", "pedra", "neve")
    n, N, m = (BASE["s"], BASE["S"], BASE["l"]) if pedra else (BASE["n"], BASE["N"], BASE["m"])
    k = BASE["k"]
    r = random.Random("c%s%d" % (tema, v))
    im = Image.new("RGBA", (16, 18))
    for x in range(16):
        for y in range(9, 18):
            c = k if y in (9, 17) else m if y == 10 else N if y == 16 or x in (0, 8) else n
            im.putpixel((x, y), tuple(c) + (255,))
    for x in range(16):
        topo = 6 + (x * 7 + v) % 2
        for y in range(topo, 10):
            im.putpixel((x, y), (fO if (x + y) % 3 == 0 else fo) + (255,))
    for i, x0 in enumerate((1, 6, 11)):
        c = F[(i + v * 2 + r.randrange(2)) % len(F)]
        y0 = 2 + (i + v) % 2
        for x, y in ((1, 0), (0, 1), (2, 1), (1, 2)):
            im.putpixel((x0 + x, y0 + y), tuple(c) + (255,))
        im.putpixel((x0 + 1, y0 + 1), (255, 238, 150, 255))
        im.putpixel((x0 + 1, y0 + 3), fO + (255,))
        im.putpixel((x0 + 3, y0 + 4), tuple(F[(i + v + 1) % len(F)]) + (255,))
    return im


def main():
    n = 0
    for nome, txt in DESENHOS.items():
        desenhar(txt, BASE).save(os.path.join(SAIDA, "quintal_%s.png" % nome), optimize=True)
        n += 1
    panos = [("r", "R", "w", "l"), ("b", "B", "y", "Y"), ("w", "l", "g", "G"), ("p", "w", "o", "r")]
    for i, (a, b, c, d) in enumerate(panos):
        cores = dict(BASE, a=BASE[b], b=BASE[a], c=BASE[d], d=BASE[c])
        desenhar(VARAL, cores).save(os.path.join(SAIDA, "quintal_varal_%d.png" % i), optimize=True)
        n += 1
    for tema in HORTA:
        for v in range(2):
            horta(tema, v).save(os.path.join(SAIDA, "quintal_horta_%s_%d.png" % (tema, v)), optimize=True)
            canteiro(tema, v).save(os.path.join(SAIDA, "quintal_canteiro_%s_%d.png" % (tema, v)), optimize=True)
            n += 2
    print("ok", n, "objetos de quintal")


if __name__ == "__main__":
    main()
