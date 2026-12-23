#!/usr/bin/env python3
"""Arte das Torres (ginásios de rua): uma para cada Ordem e uma sem dono, o casulo de raid em 3 raridades e os ícones
de Lume, Doce de Ânimo e Ginásios. Desenho original, feito com as peças de gerar_predios_ozne.py.
As cores vêm de jogo/data/ginasios.json. O topo da torre é um altar oval: a criatura fica em pé em y = TOPO.
Uso: python ferramentas/gerar_torres.py      Precisa de numpy e scipy.
"""
import json
import math
import os

from PIL import Image, ImageDraw

import gerar_predios_ozne as G
from gerar_predios_ozne import FERRO, LILAS, NOITE, OURO, S, Obra, Rampa, cilindro, luz_redonda

ITENS = os.path.join(G.RAIZ, "jogo", "arte", "itens")
CFG = json.load(open(os.path.join(G.RAIZ, "jogo", "data", "ginasios.json"), encoding="utf-8"))
W, H, TOPO = 144, 216, 46


def mistura(a, b, t):
    a, b = G.hexa(a), G.hexa(b)
    return "#%02x%02x%02x" % tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def rampa_da(cor, clara):
    return Rampa(mistura(cor, "#120a1e", 0.72), mistura(cor, "#120a1e", 0.40), cor, mistura(cor, clara, 0.6), mistura(clara, "#ffffff", 0.35))


def oval(o, cx, cy, rx, ry, rampa, t, contorno=1.4, sombra=0.0):
    im, d = o.folha()
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=rampa(t) + (255,))
    o.por(im, contorno, sombra)


def anel(o, cx, cy, rx, ry, rampa, larg=3.0):
    """Aro visto de cima, mais claro na frente."""
    im, d = o.folha()
    caixa = [(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S]
    d.arc(caixa, 180, 360, fill=rampa(0.45) + (255,), width=int(larg * S))
    d.arc(caixa, 0, 180, fill=rampa(0.85) + (255,), width=int(larg * S))
    o.por(im, 0.8, 0)


def degrau(o, cx, y, r, alt, pedra, fiadas, n):
    """Disco de pedra: a lateral de blocos e o tampo oval."""
    k = 0.30
    o.por(o.pedras(cilindro(cx, r, y, r + 2, y + alt, k / 2), fiadas, n, pedra, lambda u, v=0: luz_redonda(u) - 0.05, 0.07, 0.06), 1.6, 0.4, 2, 5)
    oval(o, cx, y, r, r * k, pedra, 0.80)


def torre(nome, cor, clara, emblema):
    o = Obra(W, H, 7)
    C = rampa_da(cor, clara)
    CX = W // 2
    # base em dois discos com o aro da cor
    degrau(o, CX, 186, 60, 14, LILAS, 2, 12)
    anel(o, CX, 186, 54, 16, C, 3.4)
    degrau(o, CX, 172, 42, 11, LILAS, 1, 9)
    # cristais da cor em volta da base
    for x, y, r, h in ((20, 184, 7, 1.9), (124, 184, 7, 1.9), (32, 196, 4.5, 1.6), (113, 197, 4.5, 1.6)):
        o.cristal(x, y, r, C, h)
    # quatro pés arqueados que seguram o altar, com o cristal grande flutuando no meio
    for s in (-1, 1):
        im, d = o.folha()
        pts = [(CX + s * (15 + 13 * math.sin(math.pi * v)), 168 - 88 * v) for v in [i / 14 for i in range(15)]]
        fora = [(x + s * 7, y) for x, y in pts]
        o._enche(d, pts + fora[::-1], NOITE(0.62 if s < 0 else 0.40))
        o._enche(d, [(x + s * 4.4, y) for x, y in pts] + fora[::-1], NOITE(0.82 if s < 0 else 0.26))
        o.por(im, 1.5, 0.35, 2, 4)
        o.por(o.pedras(cilindro(CX + s * 19, 8, 160, 9, 172, 0.12), 1, 3, OURO, lambda u, v=0: luz_redonda(u) - 0.1, 0.04), 1.2, 0.3, 1, 3)
    o.brilho(CX, 128, 40, G.hexa(cor), 0.35)
    o.cristal(CX, 126, 17, C, 1.75)
    # altar: taça de pedra, friso dourado e tampo na cor da Ordem
    o.por(o.pedras(cilindro(CX, 46, 62, 20, 84, 0.12), 2, 8, LILAS, lambda u, v=0: luz_redonda(u) - 0.16, 0.06), 1.6, 0.5, 2, 5)
    o.por(o.pedras(cilindro(CX, 50, 50, 50, 60, 0.15), 1, 13, OURO, lambda u, v=0: luz_redonda(u) - 0.05, 0.05), 1.5, 0.5, 1, 4)
    oval(o, CX, 48, 50, 15, LILAS, 0.86)
    oval(o, CX, 48, 41, 11.5, C, 0.42, 1.0)
    anel(o, CX, 48, 33, 8.8, C, 1.6)
    oval(o, CX, 48, 21, 5.2, C, 0.70, 0.6)
    # estandarte da Ordem pendurado no altar
    im, d = o.folha()
    o._enche(d, [(CX - 16, 57), (CX + 16, 57), (CX + 16, 95), (CX, 106), (CX - 16, 95)], C(0.44))
    o._enche(d, [(CX - 16, 57), (CX - 11, 57), (CX - 11, 98.5), (CX - 16, 95)], C(0.62))
    o._enche(d, [(CX + 11, 57), (CX + 16, 57), (CX + 16, 95), (CX + 11, 98.5)], C(0.28))
    o.por(im, 1.4, 0.45, 2, 5)
    o.barra(CX - 19, 55, CX + 19, 59, OURO)
    o.salvar(nome, 160)
    if emblema:  # o símbolo do elemento no pano, já no tamanho final
        e = Image.open(os.path.join(ITENS, "tipo_%s.png" % emblema)).convert("RGBA").resize((26, 26), Image.LANCZOS)
        hd = Image.open(os.path.join(G.A, nome + "_hd.png"))
        hd.alpha_composite(e, (CX - 13, 65))
        hd.save(os.path.join(G.A, nome + "_hd.png"), optimize=True)
        p = hd.resize((W // 3, H // 3), Image.BOX)
        p.putalpha(p.getchannel("A").point(lambda v: 255 if v > 127 else 0))
        p.save(os.path.join(G.A, nome + ".png"), optimize=True)


def casulo(nome, cor, clara):
    """Casulo rúnico: casca de pedra escura rachada, com a luz da raridade saindo pelas frestas, num ninho de cristais."""
    o = Obra(84, 102, 11)
    C = rampa_da(cor, clara)
    cx = 42
    for x, y, r, h in ((18, 78, 7, 2.0), (66, 78, 7, 2.0)):
        o.cristal(x, y, r, C, h)

    def casca(u, v):
        a = v * math.pi
        r = 27 * math.sin(a) ** 0.86 * (1 - 0.20 * math.cos(a) * -1 if a > math.pi / 2 else 1 - 0.16 * math.cos(a))
        return cx - math.cos(u * math.pi) * r, 48 - math.cos(a) * 38
    o.por(o.pedras(casca, 7, 7, NOITE, lambda u, v=0: 0.18 + 0.72 * luz_redonda(u) - 0.18 * v, 0.10, 0.0), 1.7, 0.4)
    o.brilho(cx - 4, 46, 26, G.hexa(cor), 0.30)
    for pts in ([(0.30, 0.20), (0.44, 0.34), (0.36, 0.46), (0.52, 0.60), (0.46, 0.76)], [(0.44, 0.34), (0.62, 0.30), (0.72, 0.42)],
                [(0.36, 0.46), (0.20, 0.52)], [(0.52, 0.60), (0.70, 0.64), (0.78, 0.76)]):
        im, d = o.folha()
        d.line([(x * S, y * S) for x, y in (casca(u, v) for u, v in pts)], fill=C(0.96) + (255,), width=int(2.8 * S), joint="curve")
        o.por(im, 1.0, 0, tinta=G.hexa(mistura(cor, "#120a1e", 0.35)))
    o.por(o.pedras(cilindro(cx, 21, 72, 25, 80, 0.2), 1, 9, OURO, lambda u, v=0: luz_redonda(u) - 0.05, 0.04), 1.3, 0.4, 1, 3)
    for x, y, r, h in ((29, 88, 5.5, 1.6), (55, 88, 5.5, 1.6), (42, 90, 6.5, 1.5)):
        o.cristal(x, y, r, C, h)
    o.salvar(nome, 120)


# ------------------------------------------------------------------ ícones de 32x32 ampliados 4x

TINTA = (34, 22, 44, 255)


def icone(nome, fn):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im))
    im.resize((128, 128), Image.NEAREST).save(os.path.join(ITENS, nome + ".png"), optimize=True)
    print("ok", nome)


def lume(d):
    """Moeda-chama: um losango dourado com o miolo aceso."""
    d.polygon([(16, 1), (29, 16), (16, 31), (3, 16)], fill=TINTA)
    d.polygon([(16, 3), (27, 16), (16, 29), (5, 16)], fill=(214, 140, 34, 255))
    d.polygon([(16, 3), (5, 16), (16, 29)], fill=(250, 200, 70, 255))
    d.polygon([(16, 7), (23, 16), (16, 25), (9, 16)], fill=(122, 62, 20, 255))
    d.polygon([(16, 8), (21, 17), (19, 22), (13, 22), (11, 17)], fill=(255, 150, 40, 255))
    d.polygon([(16, 12), (19, 18), (17, 21), (14, 21), (13, 18)], fill=(255, 236, 140, 255))
    d.rectangle([15, 17, 16, 20], fill=(255, 255, 240, 255))
    d.line([(8, 14), (14, 7)], fill=(255, 246, 196, 255))


def doce(d):
    """Bala rúnica embrulhada em papel rosa com uma estrela."""
    for s in (-1, 1):
        d.polygon([(16 + s * 8, 16), (16 + s * 15, 9), (16 + s * 15, 23)], fill=TINTA)
        d.polygon([(16 + s * 9, 16), (16 + s * 14, 11), (16 + s * 14, 21)], fill=(255, 150, 196, 255) if s < 0 else (214, 84, 150, 255))
        d.line([(16 + s * 10, 16), (16 + s * 14, 16)], fill=(150, 46, 110, 255))
    d.ellipse([6, 6, 26, 26], fill=TINTA)
    d.ellipse([7, 7, 25, 25], fill=(222, 74, 148, 255))
    d.ellipse([7, 7, 22, 22], fill=(255, 122, 184, 255))
    d.polygon([(16, 10), (18, 14), (22, 15), (19, 18), (20, 22), (16, 20), (12, 22), (13, 18), (10, 15), (14, 14)], fill=(255, 240, 170, 255))
    d.line([(10, 12), (13, 9)], fill=(255, 226, 240, 255), width=1)


def ginasio(d):
    d.ellipse([5, 24, 27, 31], fill=TINTA)
    d.ellipse([6, 25, 26, 30], fill=(198, 190, 206, 255))
    d.polygon([(11, 27), (13, 12), (19, 12), (21, 27)], fill=TINTA)
    d.polygon([(12, 26), (14, 13), (16, 13), (16, 27)], fill=(133, 114, 158, 255))
    d.polygon([(16, 13), (18, 13), (20, 26), (16, 27)], fill=(84, 68, 112, 255))
    d.ellipse([4, 7, 28, 15], fill=TINTA)
    d.ellipse([5, 8, 27, 14], fill=(247, 207, 104, 255))
    d.ellipse([8, 9, 24, 12], fill=(240, 72, 58, 255))
    d.polygon([(16, 0), (20, 5), (16, 11), (12, 5)], fill=TINTA)
    d.polygon([(16, 1), (19, 5), (16, 10), (13, 5)], fill=(120, 220, 255, 255))
    d.polygon([(16, 1), (13, 5), (16, 10)], fill=(214, 248, 255, 255))
    d.polygon([(12, 14), (20, 14), (20, 21), (16, 24), (12, 21)], fill=TINTA)
    d.polygon([(13, 14), (19, 14), (19, 20), (16, 23), (13, 20)], fill=(47, 125, 240, 255))


if __name__ == "__main__":
    for id_, c in CFG["ordens"].items():
        torre("torre_" + id_, c["cor"], c["cor2"], id_)
    torre("torre_livre", "#8d86a0", "#d8d2e6", "")
    casulo("casulo_1", "#a35cff", "#ecd0ff")
    casulo("casulo_2", "#ff8a2a", "#ffe08a")
    casulo("casulo_3", "#28d0ff", "#e8ffff")
    icone("lume", lume)
    icone("doce_animo", doce)
    icone("ginasio", ginasio)
