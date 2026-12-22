#!/usr/bin/env python3
"""Casas da vila de Ozne e a casa do jogador (5 níveis) em versão nítida.

Usa as peças de gerar_predios_ozne.py. Salva <nome>_hd.png e <nome>.png (1/3, que diz o tamanho no mapa).
A porta tem que cair em cima da célula 'd'/'i'/'D' do mapa: nas casas de 4 células é a terceira (24 px à direita do meio);
nas do jogador depende de "porta" e "regiao" em data/casa.json.
Uso: python ferramentas/gerar_casas_ozne.py [nome...]      Precisa de numpy e scipy.
"""
import sys

from gerar_natureza import TRONCO, capim
from gerar_praca_ozne import PEDRA, poli
from gerar_predios_ozne import (AREIA, AZUL, BARRO, CEU, CORAL, FERRO, LUZ, MADEIRA, OURO, REBOCO, ROSA, ROXO, TEAL, VERDE, VINHO, VIOLETA, Obra, Rampa,
                                cilindro, cone, luz_redonda, reto, trapezio)

PALHA = Rampa("#5c3c1c", "#8e6428", "#c4943c", "#e6c05e", "#fbe698")
MUSGO = Rampa("#1c3a2a", "#2e5c3c", "#478450", "#6eac62", "#a4d48a")
VIDRO = Rampa("#24406c", "#3a6ca4", "#6aa8d8", "#a8dcf4", "#f0fcff")


def parede(o, x0, y0, x1, y1, montantes=(), diag=(), meio=None, rampa=REBOCO, luz=0.74):
    """Reboco claro com vigas aparentes."""
    im, d = o.folha()
    S4 = im.width / o.w
    q = lambda a, b, c, e, cor: d.rectangle([a * S4, b * S4, c * S4 - 1, e * S4 - 1], fill=cor)
    q(x0, y0, x1, y1, rampa(luz))
    q(x0 + (x1 - x0) * 0.62, y0, x1, y1, rampa(luz - 0.12))
    q(x0, y0, x1, y0 + 7, rampa(luz - 0.30))
    for _ in range(int((x1 - x0) * (y1 - y0) / 260)):
        x, y = o.r.uniform(x0 + 2, x1 - 8), o.r.uniform(y0 + 8, y1 - 3)
        q(x, y, x + o.r.uniform(3, 7), y + 1, rampa(luz - 0.2))
    o.por(im, 1.5, 0)
    for a, b, c, e in diag:
        o.viga(a, b, c, e, 5, MADEIRA, 1.0, 0.2)
    if meio:
        o.barra(x0, meio - 2.8, x1, meio + 2.8, MADEIRA, 1.1, 0.3, 0.52)
    for x in (x0 + 2.8, *montantes, x1 - 2.8):
        o.poste(x - 2.8, y0, x + 2.8, y1, MADEIRA, 1.1, 0.25, 0.52)
    o.barra(x0, y0, x1, y0 + 5, MADEIRA, 1.1, 0.3, 0.46)


def base_pedra(o, x0, x1, y0, y1, n=None):
    o.por(o.pedras(reto(x0, y0, x1, y1), max(1, round((y1 - y0) / 9)), n or max(3, int((x1 - x0) / 17)), PEDRA, lambda u, v=0: 0.68 - 0.20 * u, 0.09, musgo=0.5), 1.4, 0.25)


def telhado(o, x0, x1, y0, y1, recuo, cor, linhas=None, larg=11):
    """Água de telhado vista de frente, com cumeeira e beiral."""
    linhas = linhas or max(3, round((y1 - y0) / 11))
    f = trapezio(x0 + recuo, x1 - recuo, y0, x0, x1, y1)
    o.por(o.telhas(f, linhas, max(5, int((x1 - x0) / larg)), cor, lambda u, v=0: 0.70 - 0.24 * u, 0.08), 1.6, 0.5, 2, 9)
    o.barra(x0 + recuo - 3, y0 - 4, x1 - recuo + 3, y0 + 3, cor, 1.4, 0.35, 0.80)


def empena(o, cx, topo, meia, base, cor, janela=True, vidro=LUZ, flecha=None):
    """Frontão triangular com telhado de duas águas (água-furtada ou frente da casa)."""
    h = base - topo
    poli(o, [(cx, topo + 4), (cx + meia - 5, base), (cx - meia + 5, base)], REBOCO(0.76), 1.5, 0.35, [([(cx, topo), (cx + meia, base), (cx + 4, base)], REBOCO(0.60))])
    o.barra(cx - meia + 6, base - 5, cx + meia - 6, base, MADEIRA, 1.0, 0.2, 0.52)
    o.poste(cx - 2, topo + 8, cx + 2, base - h * 0.52, MADEIRA, 0.9, 0.2, 0.52)
    if janela:
        w = min(20, meia * 0.56)
        venezianas(o, cx, base - h * 0.50, w, base - 9, vidro, None)
    for s in (-1, 1):                       # abas com telhas
        esp = 13
        n = max(3, int(meia / 7))
        im, d = o.folha()
        k4 = im.width / o.w
        for i in range(n):
            a, b = i / n, (i + 1) / n + 0.02
            p = lambda t, e: ((cx + s * (meia + 5) * t) * k4, (topo - 5 + (h + 6) * t + e) * k4)
            t = (0.74 if s < 0 else 0.46) + o.r.uniform(-0.07, 0.07)
            q = [p(a, 0), p(b, 0), p(b, esp), p(a, esp)]
            d.polygon(q, fill=cor(t))
            d.line([q[1], q[2]], fill=cor(t - 0.36), width=int(k4))
            d.line([q[0], q[1]], fill=cor(t + 0.2), width=int(1.4 * k4))
        o.por(im, 1.5, 0.42, 2, 6)
    o.agulha(cx, topo - 5, flecha or 10, OURO, 2.8)


def venezianas(o, cx, y0, w, y1, vidro=VIDRO, folha=TEAL, flor=None):
    o.janela(cx, y0, w, y1, vidro, MADEIRA, 0.0 if w < 13 else 0.12, 2.4, True, "grade")
    if folha:
        for s in (-1, 1):
            x = cx + s * (w / 2 + 6.6)
            o.barra(x - 3.6, y0 - 1, x + 3.6, y1 + 1, folha, 1.1, 0.3, 0.62)
            for k in range(3):
                y = y0 + 3 + (y1 - y0 - 6) * k / 2
                o.viga(x - 2, y, x + 2, y, 1.0, Rampa("#20303a", "#20303a"), 0, 0)
    if flor:
        o.floreira(cx - w / 2 - 5, cx + w / 2 + 5, y1 + 3, flor)


def chamine(o, x, y0, y1, w=17):
    o.por(o.pedras(reto(x - w / 2, y0, x + w / 2, y1), max(2, int((y1 - y0) / 8)), 2, BARRO, lambda u, v=0: 0.66 - 0.26 * u, 0.09), 1.4, 0.3)
    o.barra(x - w / 2 - 3, y0 - 4, x + w / 2 + 3, y0 + 2, PEDRA, 1.3, 0.35, 0.7)


def entrada(o, cx, y0, y1, w, cor, toldo=None, degrau=6, bicudo=0.15, lampada=True):
    o.arco_pedras(cx, y0, w, y1 - degrau, 5, PEDRA, 9, bicudo, 4)
    o.porta(cx, y0, w, y1 - degrau, cor, FERRO, bicudo, OURO, w > 26)
    o.degraus(cx, y1 - degrau, w + 8, y1, 2 if degrau > 7 else 1, PEDRA, 4)
    if toldo:
        o.por(o.telhas(trapezio(cx - w * 0.62, cx + w * 0.62, y0 - 17, cx - w * 0.98, cx + w * 0.98, y0 - 3), 2, 5, toldo, lambda u, v=0: 0.72 - 0.22 * u), 1.4, 0.5, 1, 6)
        for s in (-1, 1):
            o.viga(cx + s * w * 0.60, y0 + 9, cx + s * w * 0.88, y0 - 1, 3, MADEIRA, 1.0, 0.2)
    if lampada:
        o.lampiao(cx + w / 2 + 11, y0 + 1)


def jardim(o, x0, x1, y, flor):
    o.hera([(x0, y - 4), (x1, y - 4)], 4, VERDE, flor)


def casa(nome, cor, folha, porta, flor, semente, furtada=None):
    """Casa de um andar com água-furtada."""
    o = Obra(216, 216, semente)
    B = 214
    chamine(o, 168 if furtada != "dir" else 46, 18, 80)
    parede(o, 16, 112, 200, B - 14, (82, 158), ((20, B - 18, 40, 122),) if semente % 2 else ((196, B - 18, 176, 122),))
    base_pedra(o, 14, 202, B - 18, B)
    telhado(o, 4, 212, 40, 122, 18, cor)
    empena(o, 62 if furtada != "dir" else 146, 46, 36, 112, cor)
    venezianas(o, 50, 140, 22, 170, VIDRO, folha, flor)
    venezianas(o, 180, 142, 15, 168, VIDRO, None, None)
    entrada(o, 132, 146, B, 27, porta, cor)
    o.hera([(196, 206), (203, 180), (199, 152), (190, 128), (196, 116)], 4.4, VERDE, flor)
    jardim(o, 20, 96, B, flor)
    o.salvar(nome, 200)


def sobrado(nome, cor, folha, porta, flor, semente):
    """Dois andares: o de cima avança sobre o de baixo, com sacada florida."""
    o = Obra(210, 276, semente)
    B = 274
    chamine(o, 40, 14, 70)
    parede(o, 18, 186, 192, B - 14, (80,), ((188, B - 18, 170, 200),))
    base_pedra(o, 16, 194, B - 20, B)
    o.barra(8, 182, 202, 190, MADEIRA, 1.4, 0.5, 0.60)
    parede(o, 10, 104, 200, 184, (72, 138), ((14, 180, 32, 116), (196, 180, 178, 116)))
    telhado(o, 2, 208, 34, 112, 16, cor)
    empena(o, 105, 36, 40, 106, cor)
    for x in (44, 166):
        venezianas(o, x, 126, 17, 156, VIDRO, folha, flor)
    o.janela(105, 122, 24, 166, LUZ, MADEIRA, 0.2, 3, False, "grade")
    # sacada
    o.barra(76, 172, 134, 180, MADEIRA, 1.3, 0.5, 0.74)
    for x in range(80, 134, 7):
        o.poste(x - 1.3, 156, x + 1.3, 173, MADEIRA, 0.9, 0.2, 0.7)
    o.barra(75, 152, 135, 157, MADEIRA, 1.2, 0.35, 0.80)
    o.hera([(80, 153), (130, 153)], 3, VERDE, flor)
    venezianas(o, 48, 212, 22, 238, VIDRO, folha, flor)
    entrada(o, 129, 206, B, 29, porta, None)
    o.estandarte(172, 198, 18, 34, folha, "estrela")
    o.hera([(18, 268), (14, 236), (17, 204), (12, 176), (15, 150)], 4.4, VERDE, flor)
    o.salvar(nome, 200)


# ------------------------------------------------------------------ a casa do jogador: telhado azul-noite e roxo, do barraco à mansão

TETO = Rampa("#1c1e48", "#303880", "#4c58ac", "#7484d0", "#a8b8f0")


def lar_1():
    """Cabana de toras com teto de palha."""
    o = Obra(210, 210, 201)
    B = 208
    chamine(o, 158, 34, 96, 19)
    im, d = o.folha()
    o.por(o.pedras(reto(28, 112, 184, B - 12), 8, 2, TRONCO, lambda u, v=0: 0.70 - 0.24 * u, 0.09), 1.5, 0)
    for x in (30, 182):
        for y in range(118, B - 14, 11):
            o.bola(x, y + 1, 5.4, TRONCO, 1.2, 0.2)
    base_pedra(o, 24, 188, B - 16, B)
    o.por(o.telhas(trapezio(40, 172, 46, 10, 202, 122), 5, 26, PALHA, lambda u, v=0: 0.74 - 0.22 * u, 0.13, 0.9), 1.6, 0.5, 2, 9)
    o.barra(38, 41, 174, 50, PALHA, 1.5, 0.4, 0.86)
    for x in (52, 80, 106, 132, 160):
        o.viga(x - 4, 42, x + 4, 52, 2.2, TRONCO, 0.8, 0)
    venezianas(o, 62, 142, 24, 168, LUZ, TEAL, ROSA)
    entrada(o, 129, 142, B, 28, MADEIRA, None)
    jardim(o, 34, 96, B, OURO)
    for x, y in ((166, B - 6), (177, B - 6), (171.5, B - 15)):
        o.bola(x, y, 6, TRONCO, 1.2, 0.3)
    o.salvar("casa_jogador_1", 200)


def lar_2():
    """Casinha de madeira e pedra com frente em empena."""
    o = Obra(288, 246, 202)
    B = 244
    chamine(o, 236, 40, 104, 20)
    parede(o, 118, 142, 268, B - 14, (190,), ((264, B - 20, 246, 152),))
    telhado(o, 104, 282, 70, 152, 14, TETO)
    parede(o, 26, 134, 132, B - 14, (), ((30, 228, 48, 146), (128, 228, 112, 146)))
    base_pedra(o, 20, 272, B - 22, B)
    empena(o, 79, 40, 66, 140, TETO, True, LUZ, 13)
    entrada(o, 168, 172, B, 30, ROXO, TETO)
    venezianas(o, 79, 166, 28, 198, LUZ, ROXO, ROSA)
    venezianas(o, 232, 172, 20, 200, VIDRO, ROXO, OURO)
    o.hera([(24, 238), (20, 206), (25, 176), (20, 150)], 5, VERDE, VIOLETA)
    jardim(o, 34, 120, B, ROSA)
    o.salvar("casa_jogador_2", 200)


def corpo_alto(o, x0, x1, topo, meio, B, janelas_cima, enfeite=True):
    """Dois andares da casa do jogador: reboco com vigas em cima, pedra e reboco embaixo."""
    parede(o, x0 + 6, meio, x1 - 6, B - 14, ())
    base_pedra(o, x0 + 4, x1 - 4, B - 24, B)
    o.barra(x0 - 2, meio - 4, x1 + 2, meio + 5, MADEIRA, 1.4, 0.5, 0.60)
    parede(o, x0, topo, x1, meio - 2, tuple(x0 + (x1 - x0) * k for k in (0.36, 0.64)), ((x0 + 4, meio - 6, x0 + 20, topo + 10), (x1 - 4, meio - 6, x1 - 20, topo + 10)))


def lar_3():
    """Casa de dois andares com horta e alpendre."""
    o = Obra(384, 318, 203)     # a porta (x=192) fica no meio do desenho
    B = 316
    chamine(o, 214, 26, 90, 20)
    # alpendre da oficina, à direita
    parede(o, 236, 214, 322, B - 14, ())
    telhado(o, 228, 332, 168, 222, 10, TETO)
    base_pedra(o, 232, 326, B - 22, B)
    venezianas(o, 288, 244, 22, 274, LUZ, None, OURO)
    corpo_alto(o, 40, 246, 118, 210, B, None)
    telhado(o, 28, 258, 48, 126, 18, TETO)
    empena(o, 92, 46, 44, 124, TETO, True, LUZ, 13)
    empena(o, 196, 62, 32, 122, TETO, True, VIDRO, 10)
    for x in (74, 143, 212):
        venezianas(o, x, 144, 20, 180, VIDRO if x != 143 else LUZ, ROXO, ROSA if x != 143 else VIOLETA)
    entrada(o, 192, 240, B, 32, ROXO, TETO, 8)
    venezianas(o, 94, 236, 34, 270, LUZ, ROXO, ROSA)
    o.estandarte(146, 226, 20, 44, ROXO, "estrela")
    o.hera([(44, 310), (38, 270), (44, 226), (36, 190), (42, 150)], 5.4, VERDE, VIOLETA)
    jardim(o, 56, 160, B, ROSA)
    o.salvar("casa_jogador_3", 220)


def torre(o, cx, r, y0, y1, topo, cor=TETO):
    o.por(o.pedras(cilindro(cx, r, y0, r + 1, y1 - 6, 0.12), int((y1 - y0) / 11), 7, PEDRA, luz_redonda, 0.08, musgo=0.5), 1.6, 0.35)
    o.por(o.pedras(cilindro(cx, r + 4, y0 - 2, r + 4, y0 + 7, 0.12), 1, 8, PEDRA, luz_redonda, 0.05), 1.4, 0.4)
    o.por(o.telhas(cone(cx, topo, r + 11, y0 + 4, 0.16, 0.3), 8, lambda v: 4 + 8 * v, cor, luz_redonda, 0.08), 1.6, 0.5, 2, 8)
    o.agulha(cx, topo + 2, 16, OURO, 3.4)


def lar_4():
    """Casarão com torre de estudo."""
    o = Obra(384, 366, 204)
    B = 364
    chamine(o, 270, 46, 110, 22)
    parede(o, 278, 254, 366, B - 14, ())
    telhado(o, 268, 378, 204, 262, 10, TETO)
    base_pedra(o, 274, 370, B - 24, B)
    venezianas(o, 324, 284, 26, 316, LUZ, ROXO, OURO)
    corpo_alto(o, 74, 292, 146, 250, B, None)
    telhado(o, 62, 304, 66, 154, 18, TETO)
    empena(o, 228, 70, 48, 152, TETO, True, LUZ, 14)
    torre(o, 58, 36, 122, B, 26)
    o.janela(58, 152, 17, 184, LUZ, PEDRA, 0.4, 3, True)
    o.janela(58, 222, 17, 254, LUZ, PEDRA, 0.4, 3, True)
    o.simbolo("lua", 58, 288, 8, OURO, 1.1, 0.3)
    for x in (128, 183, 246):
        venezianas(o, x, 176, 21, 214, VIDRO if x != 183 else LUZ, ROXO, ROSA)
    entrada(o, 192, 286, B, 36, ROXO, TETO, 10)
    venezianas(o, 128, 280, 28, 316, LUZ, ROXO, ROSA)
    o.estandarte(252, 268, 20, 46, ROXO, "estrela")
    o.hera([(98, 358), (92, 314), (98, 262), (94, 220)], 5.4, VERDE, VIOLETA)
    jardim(o, 104, 180, B, ROSA)
    o.salvar("casa_jogador_4", 230)


def lar_5():
    """Mansão arcana: duas torres, sacada, vitral e cristal no alto."""
    o = Obra(480, 426, 205)
    B = 424
    chamine(o, 320, 70, 130, 24)
    chamine(o, 158, 70, 130, 24)
    corpo_alto(o, 84, 396, 168, 288, B, None)
    telhado(o, 72, 408, 84, 178, 22, TETO, None, 12)
    # corpo central avançado
    parede(o, 166, 158, 314, 290, (), ((170, 284, 190, 172), (310, 284, 290, 172)))
    empena(o, 240, 52, 92, 166, TETO, False, LUZ, 18)
    o.brilho(240, 122, 40, (190, 130, 255), 0.30)
    o.janela(240, 98, 34, 148, VIOLETA, MADEIRA, 0.3, 4, True)
    for s in (-1, 1):
        cx = 240 + s * 190
        torre(o, cx, 38, 142, B, 30 if s < 0 else 44)
        for y in (176, 250):
            o.janela(cx, y, 19, y + 36, LUZ, PEDRA, 0.4, 3.4, True)
        o.simbolo("lua" if s < 0 else "estrela", cx, 324, 9, OURO, 1.1, 0.3)
    for x in (122, 358):
        venezianas(o, x, 202, 24, 246, VIDRO, ROXO, ROSA)
        venezianas(o, x, 322, 30, 366, LUZ, ROXO, ROSA)
    # portas da sacada
    for x in (212, 268):
        o.janela(x, 196, 26, 262, LUZ, MADEIRA, 0.2, 3.4, False, "grade")
    o.simbolo("estrela", 240, 206, 9, OURO, 1.1, 0.3)
    o.barra(168, 274, 312, 284, PEDRA, 1.4, 0.6, 0.74)
    for x in range(174, 312, 9):
        o.poste(x - 1.8, 254, x + 1.8, 274, PEDRA, 1.0, 0.25, 0.8)
    o.barra(166, 249, 314, 255, PEDRA, 1.3, 0.4, 0.86)
    o.hera([(172, 252), (206, 250), (240, 252), (274, 250), (308, 252)], 3.6, VERDE, VIOLETA)
    for x in (190, 290):
        o.coluna(x, 288, 15, B - 12, PEDRA, OURO)
    entrada(o, 240, 330, B, 44, ROXO, None, 14, 0.2, False)
    for x in (206, 274):
        o.lampiao(x, 300, VIOLETA)
    o.hera([(94, 418), (88, 370), (96, 318), (90, 270), (98, 220)], 6, VERDE, VIOLETA)
    o.hera([(390, 418), (394, 380), (386, 340)], 6, VERDE, VIOLETA)
    jardim(o, 100, 168, B, ROSA)
    jardim(o, 312, 380, B, ROSA)
    o.salvar("casa_jogador_5", 240)


TODOS = {
    "casa_vermelha": lambda: casa("casa_vermelha", CORAL, TEAL, MADEIRA, OURO, 101),
    "casa_verde": lambda: casa("casa_verde", MUSGO, VINHO, VINHO, ROSA, 102, "dir"),
    "casa_azul": lambda: casa("casa_azul", AZUL, CORAL, TEAL, ROSA, 103),
    "sobrado_0": lambda: sobrado("sobrado_0", CORAL, AZUL, AZUL, ROSA, 111),
    "sobrado_1": lambda: sobrado("sobrado_1", AZUL, VINHO, VINHO, OURO, 112),
    "casa_jogador_1": lar_1, "casa_jogador_2": lar_2, "casa_jogador_3": lar_3, "casa_jogador_4": lar_4, "casa_jogador_5": lar_5,
}

if __name__ == "__main__":
    for n in sys.argv[1:] or TODOS:
        TODOS[n]()
