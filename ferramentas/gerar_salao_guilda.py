#!/usr/bin/env python3
"""Arte do Salão da Guilda: o fundo da sala, a estrela do piso, dois móveis e os ícones (Brasão, contrato, serviço).

Usa as peças de gerar_predios_ozne.py (pedra a pedra, tábua a tábua, contorno e sombra). O fundo sai com 640x352, a
mesma medida das outras salas grandes: 16 px por casa, 40x22 casas; as portas batem com gerar_interiores_extra.py.
Uso: python ferramentas/gerar_salao_guilda.py [fundo|moveis|icones|pessoas]      Precisa de numpy e scipy.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

import gerar_predios_ozne as P
from gerar_predios_ozne import (AZUL, FERRO, LILAS, LUZ, MADEIRA, NOITE, OURO, REBOCO, S, VINHO, Obra, Rampa, reto)

JOGO = os.path.join(P.RAIZ, "jogo", "arte")
PISO = Rampa("#4a2a1c", "#744428", "#9a6238", "#b87c4a", "#d49c66")
ESCURA = Rampa("#23130f", "#3e231a", "#5c3625", "#7a4c32", "#9c6a48")
PEDRA = Rampa("#3c3448", "#5f556c", "#857a8e", "#aca1ac", "#d2c8c8")
PAPEL = Rampa("#7a5a38", "#b08c5c", "#dcc08c", "#f2e0b4", "#fff6dc")


def _final(o, cores):
    """Reduz a obra para 1 px por unidade, com paleta curta."""
    a = o.al.astype(np.float32)

    def reduz(m):
        h, w = m.shape[0] // S, m.shape[1] // S
        return m.reshape(h, S, w, S, *m.shape[2:]).mean((1, 3))
    al = reduz(a)
    rgb = reduz(o.rgb * a[..., None]) / np.maximum(al, 1e-3)[..., None]
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(cores, Image.Quantize.MEDIANCUT, kmeans=3, dither=Image.Dither.NONE).convert("RGB")
    return im, al


def estrela7(o, x, y, r, rampa=OURO, ry=1.0, contorno=0.9, sombra=0.0):
    """O brasão da Guilda: a estrela de sete pontas, uma por reino."""
    im, d = o.folha()
    p = []
    for i in range(14):
        a = i * math.pi / 7
        k = r if i % 2 == 0 else r * 0.46
        p.append((x + math.sin(a) * k, y - math.cos(a) * k * ry))
    for i in range(0, 14, 2):
        o._enche(d, [(x, y), p[i], p[(i + 1) % 14]], rampa(0.62))
        o._enche(d, [(x, y), p[i], p[i - 1]], rampa(0.96))
    o.por(im, contorno, sombra, 2, 2)


def elipse(o, x, y, rx, ry, cor, larg=0, contorno=0.0, sombra=0.0):
    im, d = o.folha()
    c = [(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S]
    if larg:
        d.ellipse(c, outline=cor, width=int(larg * S))
    else:
        d.ellipse(c, fill=cor)
    o.por(im, contorno, sombra, 1, 2)


def lareira(o, cx, base):
    """Lareira de pedra que vai até o teto, com a estrela no manto."""
    o.por(o.pedras(reto(cx - 30, 0, cx + 30, 40), 5, 5, PEDRA, var=0.07), 1.5, 0.45, 4, 3)
    o.por(o.pedras(reto(cx - 44, 40, cx + 44, base), 6, 7, PEDRA, var=0.08), 1.5, 0.45, 4, 4)
    o.barra(cx - 50, 34, cx + 50, 42, MADEIRA, 1.3, 0.45, 0.55)
    o.arco_pedras(cx, 56, 48, base, 6, LILAS, 9, 0.0, 3)
    im, d = o.folha()
    o._enche(d, o.arco_pts(cx, 56, 48, base), (30, 14, 16))
    o.por(im, 0.8, 0)
    for k, (dx, h) in enumerate(((-13, 17), (-5, 25), (4, 29), (12, 19))):   # chamas
        im, d = o.folha()
        for q, c in ((1, "#d9541c"), (0.72, "#f89a2c"), (0.42, "#ffe88c")):
            o._enche(d, [(cx + dx + a * 8 * q, base - 7 + b * h * q) for a, b in
                         ((-0.8, 0), (-1, -0.35), (-0.4, -0.6), (-0.1, -1), (0.3, -0.66), (0.9, -0.42), (0.75, 0))], P.hexa(c))
        o.por(im, 0.7, 0, tinta=(120, 40, 18))
    o.barra(cx - 19, base - 8, cx + 17, base - 3, MADEIRA, 1.0, 0, 0.42)
    o.barra(cx - 14, base - 11, cx + 20, base - 7, MADEIRA, 1.0, 0, 0.55)
    o.barra(cx - 48, base - 1, cx + 48, base + 6, PEDRA, 1.3, 0.4, 0.62)
    estrela7(o, cx, 19, 13, OURO, 1.0, 1.2, 0.3)


def fundo():
    o = Obra(640, 352, 71)
    # piso de tábuas largas
    o.por(o.pedras(reto(0, 88, 640, 352), 27, 9, PISO, var=0.055), 0, 0)
    # tapete da entrada até a lareira
    im, d = o.folha()
    d.rectangle([292 * S, 102 * S, 348 * S, 352 * S], fill=VINHO(0.42))
    o.por(im, 1.2, 0.3, 2, 2)
    for x in (295, 343):
        im, d = o.folha()
        d.rectangle([x * S, 102 * S, (x + 2) * S, 352 * S], fill=OURO(0.6))
        o.por(im, 0, 0)
    # medalhão no piso
    cx, cy = 320, 210
    elipse(o, cx, cy, 92, 66, ESCURA(0.62), 0, 1.3, 0.25)
    elipse(o, cx, cy, 88, 63, OURO(0.55), 2.4)
    elipse(o, cx, cy, 80, 57, VINHO(0.40), 0, 0.8)
    elipse(o, cx, cy, 76, 54, OURO(0.45), 1.2)
    for i in range(7):    # um losango por reino, na faixa escura
        a = i * 2 * math.pi / 7 + math.pi / 7
        x, y = cx + math.sin(a) * 65, cy - math.cos(a) * 46
        im, d = o.folha()
        cor = ("#e2603a", "#3f8fe0", "#4aa844", "#b89058", "#8ed8c8", "#d8ecff", "#8a5ab8")[i]
        o._enche(d, [(x, y - 5), (x + 5, y), (x, y + 5), (x - 5, y)], P.hexa(cor))
        o.por(im, 1.0, 0)
    estrela7(o, cx, cy, 50, OURO, 0.72, 1.2, 0.0)
    elipse(o, cx, cy, 11, 8, VINHO(0.45), 0, 1.0)
    # parede do fundo: pedra embaixo, reboco com vigas em cima
    im, d = o.folha()
    d.rectangle([0, 0, 640 * S, 92 * S], fill=REBOCO(0.42))
    o.por(im, 0, 0)
    for k in range(260):   # manchas do reboco
        im_x, im_y = o.r.uniform(0, 640), o.r.uniform(8, 60)
        elipse(o, im_x, im_y, o.r.uniform(2, 7), o.r.uniform(1, 2.5), REBOCO(0.42 + o.r.choice((-0.05, 0.05))))
    o.por(o.pedras(reto(0, 62, 640, 92), 3, 40, PEDRA, var=0.08), 1.3, 0.35, 0, 4)
    o.barra(0, 57, 640, 63, MADEIRA, 1.2, 0.35, 0.50)
    o.barra(0, 0, 640, 9, MADEIRA, 1.2, 0.5, 0.42)
    for x in (30, 122, 214, 426, 518, 610):   # postes e escoras
        o.viga(x, 34, x - 18, 10, 5, MADEIRA)
        o.viga(x, 34, x + 18, 10, 5, MADEIRA)
        o.poste(x - 5, 6, x + 5, 94, MADEIRA, 1.4, 0.4, 0.55)
        o.barra(x - 8, 88, x + 8, 95, PEDRA, 1.2, 0.35, 0.7)
    for x in (76, 594):   # janelas com o céu do fim da tarde
        o.janela(x, 18, 30 if x < 320 else 20, 52, LUZ, LILAS, 0.35, 3)
    o.estandarte(168, 16, 28, 40, VINHO, "", 1)
    estrela7(o, 168, 33, 9, OURO, 1.0, 0.8)
    o.estandarte(472, 16, 28, 40, AZUL, "", 1)
    estrela7(o, 472, 33, 9, OURO, 1.0, 0.8)
    lareira(o, 320, 94)
    # porta da Taverna, no canto direito (casas 33 e 34)
    o.arco_pedras(544, 50, 28, 97, 5, LILAS, 9, 0.0, 3)
    im, d = o.folha()
    o._enche(d, o.arco_pts(544, 50, 28, 97), (58, 30, 22))
    o.por(im, 0.8, 0)
    im, d = o.folha()     # a luz quente da taverna
    o._enche(d, o.arco_pts(544, 60, 20, 97), P.hexa("#c97a34"))
    o._enche(d, o.arco_pts(544, 70, 12, 97), P.hexa("#f2b45c"))
    o.por(im, 0, 0)
    for x in (101, 240, 400, 496):
        o.tocha(x, 34)
    # paredes dos lados, vistas de cima
    for x0, x1 in ((0, 26), (614, 640)):
        o.por(o.pedras(reto(x0, 84, x1, 352), 24, 2, PEDRA, var=0.07), 1.4, 0.4, 3 if x0 == 0 else -3, 2)
        m = x1 - 5 if x0 == 0 else x0
        o.poste(m, 84, m + 5, 352, MADEIRA, 1.0, 0.25, 0.5)
    # mureta da frente, aberta no meio
    for x0, x1 in ((0, 288), (352, 640)):
        o.por(o.pedras(reto(x0, 324, x1, 334), 1, 18, PEDRA, lambda u, v=0: 0.82, 0.06), 1.3, 0.35, 0, 3)
        im, d = o.folha()
        d.rectangle([x0 * S, 335 * S, x1 * S, 352 * S], fill=(30, 18, 24))
        o.por(im, 1.0, 0)
    for x in (286, 354):
        o.por(o.pedras(reto(x - 6, 314, x + 6, 340), 3, 1, LILAS, var=0.05), 1.4, 0.4)
        o.bola(x, 312, 5, OURO, 1.2, 0.3)
    # luz: lareira, taverna, janelas no piso
    o.brilho(320, 104, 110, (255, 168, 84), 0.20)
    o.brilho(544, 100, 46, (255, 176, 96), 0.30)
    for x in (76,):
        o.brilho(x + 6, 132, 40, (255, 214, 140), 0.14)
    im, _ = _final(o, 240)
    # escurece os cantos em degraus, como nas outras salas
    a = np.array(im).astype(np.float32)
    yy, xx = np.mgrid[0:352, 0:640]
    d = np.hypot((xx - 320) / 400, (yy - 190) / 260)
    a *= (1 - np.floor(np.clip(d - 0.72, 0, 0.6) * 10) / 10 * 0.62)[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)).quantize(240, Image.Quantize.MEDIANCUT, kmeans=3, dither=Image.Dither.NONE).convert("RGB")
    im.save(os.path.join(JOGO, "interiores", "int_guilda.png"), optimize=True)
    print("ok int_guilda", im.size)


def moveis():
    o = Obra(54, 87, 5)
    o.barra(4, 5, 50, 9, OURO, 1.4, 0, 0.7)
    o.bola(4, 7, 3, OURO)
    o.bola(50, 7, 3, OURO)
    im, d = o.folha()
    o._enche(d, [(9, 10), (45, 10), (45, 66), (27, 81), (9, 66)], OURO(0.62))
    o._enche(d, [(12, 10), (42, 10), (42, 64), (27, 77), (12, 64)], VINHO(0.55))
    o._enche(d, [(31, 10), (42, 10), (42, 64), (31, 74)], VINHO(0.40))
    o.por(im, 1.5, 0.3)
    estrela7(o, 27, 38, 13, OURO, 1.0, 1.2)
    o.salvar("obj_int_guilda_estandarte", 48)
    o = Obra(60, 66, 6)
    o.barra(3, 3, 57, 62, MADEIRA, 1.6, 0.3, 0.55)
    o.barra(8, 8, 52, 57, PAPEL, 1.0, 0, 0.78)
    im, d = o.folha()
    d.rectangle([13 * S, 12 * S, 47 * S, 16 * S], fill=VINHO(0.45))
    d.rectangle([14 * S, 20 * S, 46 * S, 45 * S], fill=PAPEL(0.35))
    d.rectangle([16 * S, 49 * S, 44 * S, 51 * S], fill=PAPEL(0.1))
    o.por(im, 0, 0)
    im, d = o.folha()   # pegada de fera
    for x, y, a, b in ((30, 37, 6.5, 5), (21.5, 31, 2.8, 3.6), (27, 26.5, 2.8, 3.8), (33.5, 26.5, 2.8, 3.8), (39, 31, 2.8, 3.6)):
        d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=ESCURA(0.3))
    o.por(im, 0, 0)
    o.bola(30, 5, 3.4, VINHO, 1.1)
    o.salvar("obj_int_guilda_quadro", 48)


def _uniforme(base, novo, pescoco, rampa, matiz, sat_min=0.12, lenco=None, luz_max=2.0, ate=84):
    """Veste uma folha de personagem com as cores da Guilda: troca o tom da roupa (abaixo do pescoço), sem mexer na pele."""
    from processar_personagem import mascara_pele
    im = Image.open(os.path.join(JOGO, "mapa", base + ".png")).convert("RGBA")
    a = np.array(im).astype(np.float32)
    pele = np.array(mascara_pele(im)) > 40
    rgb, al = a[..., :3] / 255, a[..., 3]
    mx, mn = rgb.max(2), rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    d = np.maximum(mx - mn, 1e-3)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    y = np.arange(im.height)[:, None] % 96
    luz = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    dentro = (h >= matiz[0]) & (h <= matiz[1]) if matiz[0] <= matiz[1] else (h >= matiz[0]) | (h <= matiz[1])
    roupa = (al > 40) & ~pele & (y >= pescoco) & (y < ate) & dentro & (sat >= sat_min) & (mx > 0.16) & (luz < luz_max)
    lo, hi = np.percentile(luz[roupa], (3, 97))
    t = np.clip((luz - lo) / max(hi - lo, 1e-3), 0, 1)
    tons = np.array([rampa(k / 6) for k in range(7)], np.float32)   # poucos tons: continua pixel art
    a[..., :3][roupa] = tons[np.round(t[roupa] * 6).astype(int)]
    if lenco:   # faixa dourada na cintura
        cint = roupa & (y >= lenco[0]) & (y < lenco[1])
        ouro = np.array([OURO(k / 6) for k in range(7)], np.float32)
        a[..., :3][cint] = ouro[np.round(t[cint] * 6).astype(int)]
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
    out.save(os.path.join(JOGO, "mapa", novo + ".png"), optimize=True)
    print("ok", novo)


def pessoas():
    _uniforme("morador_neve_1", "capita_jaciara", 46, VINHO, (0, 60), 0.10, (66, 70))
    _uniforme("morador_neve_5", "escrivao_guilda", 40, VINHO, (0, 360), 0.0, None)
    _uniforme("morador_pedra_2", "intendente_guilda", 44, VINHO, (195, 235), 0.35, None, 0.60, 94)


def _icone(o, nome):
    im, al = _final(o, 96)
    x = np.dstack([np.array(im), np.clip(al * 255, 0, 255).astype(np.uint8)])
    Image.fromarray(x, "RGBA").save(os.path.join(JOGO, "itens", nome + ".png"), optimize=True)
    print("ok", nome, im.size)


def icones():
    # Brasão da Guilda: escudo vinho com a estrela de sete pontas
    o = Obra(128, 128, 1)
    esc = lambda k: [(64 + (x - 64) * k, 64 + (y - 64) * k) for x, y in
                     [(14, 20), (40, 24), (64, 10), (88, 24), (114, 20), (112, 66), (98, 96), (64, 120), (30, 96), (16, 66)]]
    im, d = o.folha()
    o._enche(d, esc(1.0), OURO(0.62))
    o._enche(d, [p for p in esc(1.0) if p[0] <= 64], OURO(0.86))
    o.por(im, 4, 0)
    im, d = o.folha()
    o._enche(d, esc(0.82), VINHO(0.66))
    o._enche(d, [p for p in esc(0.82) if p[0] >= 64], VINHO(0.46))
    o.por(im, 2.4, 0)
    estrela7(o, 64, 62, 34, OURO, 1.0, 3)
    elipse(o, 64, 62, 8, 8, VINHO(0.6), 0, 2.4)
    _icone(o, "brasao_guilda")
    # Contrato: o cartaz de procurado com a pegada e a tachinha
    o = Obra(128, 128, 2)
    im, d = o.folha()
    o._enche(d, [(24, 14), (106, 20), (102, 116), (62, 110), (18, 116)], PAPEL(0.74))
    o._enche(d, [(90, 19), (106, 20), (102, 116), (88, 114)], PAPEL(0.55))
    o.por(im, 4, 0)
    im, d = o.folha()
    d.rectangle([32 * S, 28 * S, 94 * S, 39 * S], fill=VINHO(0.5))
    d.rectangle([32 * S, 99 * S, 82 * S, 103 * S], fill=PAPEL(0.18))
    for x, y, a, b in ((63, 80, 17, 12), (39, 65, 7, 9), (54, 54, 7, 10), (72, 54, 7, 10), (87, 65, 7, 9)):
        d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=ESCURA(0.35))
    o.por(im, 0, 0)
    o.bola(64, 17, 9, VINHO, 3, 0)
    _icone(o, "contrato_guilda")
    # Serviço: a trouxa de viagem no cajado
    o = Obra(128, 128, 3)
    o.viga(20, 116, 104, 22, 9, MADEIRA, 3.4, 0)
    im, d = o.folha()
    d.ellipse([48 * S, 40 * S, 120 * S, 112 * S], fill=AZUL(0.50))
    d.ellipse([52 * S, 42 * S, 104 * S, 98 * S], fill=AZUL(0.72))
    d.ellipse([60 * S, 48 * S, 84 * S, 72 * S], fill=AZUL(0.90))
    o.por(im, 3.6, 0)
    im, d = o.folha()
    o._enche(d, [(84, 44), (62, 24), (80, 20), (92, 36), (108, 20), (118, 34), (98, 48)], AZUL(0.62))
    o.por(im, 3.4, 0)
    o.bola(91, 43, 8, OURO, 3, 0)
    estrela7(o, 86, 80, 15, OURO, 1.0, 2.6)
    _icone(o, "servico_guilda")


if __name__ == "__main__":
    for parte in (sys.argv[1:] or ["fundo", "moveis", "icones", "pessoas"]):
        {"fundo": fundo, "moveis": moveis, "icones": icones, "pessoas": pessoas}[parte]()
