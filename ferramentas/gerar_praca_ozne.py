#!/usr/bin/env python3
"""Peças da praça em versão nítida: fonte, estátuas, poste, barracas, banco, poço, barris e placa.

Usa as mesmas peças e cores de gerar_predios_ozne.py. Salva <nome>_hd.png e <nome>.png (1/3, que diz o tamanho no mapa).
Uso: python ferramentas/gerar_praca_ozne.py [nome...]      Precisa de numpy e scipy.
"""
import math
import sys

from gerar_predios_ozne import (S, AGUA, AREIA, AZUL, BARRO, CEU, CORAL, FERRO, LILAS, LUZ, MADEIRA, MARMORE, OURO, REBOCO, ROSA, ROXO,
                                TEAL, VERDE, VINHO, VIOLETA, Obra, Rampa, cilindro, hexa, luz_redonda, trapezio)

PEDRA = Rampa("#3f3b52", "#67627c", "#918ca2", "#bab5c2", "#e2ddde")


def elipse(o, cx, cy, rx, ry, cor, contorno=1.2, sombra=0.0):
    im, d = o.folha()
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=cor)
    o.por(im, contorno, sombra)


def poli(o, pts, cor, contorno=1.2, sombra=0.3, dobras=(), dx=3, dy=3):
    """Polígono chapado com dobras [(pontos, cor)] por cima, recortadas nele."""
    im, d = o.folha()
    d.polygon([(x * S, y * S) for x, y in pts], fill=cor)
    m = im.getchannel("A")
    for p, c in dobras:
        d.polygon([(x * S, y * S) for x, y in p], fill=c)
    o.recortar(im, m)
    o.por(im, contorno, sombra, dx, dy)


def espelho(o, cx, cy, rx, ry, rampa):
    """Água parada: fundo, claridade e ondinhas."""
    im, d = o.folha()
    E = lambda x, y, a, b, c: d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=c)
    E(cx, cy, rx, ry, rampa(0.22))
    E(cx, cy + ry * 0.12, rx * 0.95, ry * 0.88, rampa(0.42))
    E(cx - rx * 0.06, cy + ry * 0.20, rx * 0.78, ry * 0.66, rampa(0.54))
    m = im.getchannel("A")
    for k in range(max(3, int(rx / 5))):
        a = o.r.uniform(0, 2 * math.pi)
        q = o.r.uniform(0.35, 0.85)
        x, y, w = cx + rx * q * math.cos(a), cy + ry * q * math.sin(a), rx * o.r.uniform(0.08, 0.18)
        d.arc([(x - w) * S, (y - w * 0.4) * S, (x + w) * S, (y + w * 0.4) * S], 200, 340, fill=rampa(0.86), width=S)
    o.recortar(im, m)
    o.por(im, 1.1, 0)


def taca(o, cx, y, rx, ry, fundo, rampa):
    """Bacia suspensa: bojo por baixo, borda e água."""
    im, d = o.folha()
    for i in range(14):
        a, b = i / 14, (i + 1) / 14
        X = lambda u, v: (cx + rx * math.sin((u - 0.5) * math.pi) * math.cos(v * math.pi / 2) ** 0.8, y + ry * 0.4 + fundo * math.sin(v * math.pi / 2) + ry * 0.6 * math.cos((u - 0.5) * math.pi) * (1 - v))
        p = [X(a, k / 6) for k in range(7)] + [X(b, k / 6) for k in range(6, -1, -1)]
        d.polygon([(q[0] * S, q[1] * S) for q in p], fill=rampa(luz_redonda((a + b) / 2) - 0.10 - 0.08 * (i % 2)))
    o.por(im, 1.3, 0.35, 2, 5)
    elipse(o, cx, y, rx + 1.5, ry + 1, rampa(0.92), 1.2)
    espelho(o, cx, y + 0.4, rx - 2.5, ry - 1.8, CEU)


def queda(o, x, y0, y1, w):
    im, d = o.folha()
    d.polygon([(x * S - w * S / 2, y0 * S), (x * S + w * S / 2, y0 * S), ((x + w * 0.8) * S, y1 * S), ((x - w * 0.8) * S, y1 * S)], fill=CEU(0.78))
    d.line([((x - w * 0.15) * S, y0 * S), ((x - w * 0.3) * S, y1 * S)], fill=CEU(1.0), width=int(1.2 * S))
    d.line([((x + w * 0.35) * S, y0 * S), ((x + w * 0.55) * S, y1 * S)], fill=CEU(0.5), width=S)
    o.por(im, 0.7, 0, tinta=(44, 96, 156))
    for k in (-1, 0, 1):
        elipse(o, x + k * w * 0.9, y1 + (0.5 if k else 1.5), w * 0.6, 1.5, CEU(1.0), 0)


def fonte():
    o = Obra(126, 162, 3)
    cx, cy, k = 63, 113, 0.50
    o.por(o.pedras(cilindro(cx, 61.5, cy + 12, 61.5, cy + 17, k - 0.02), 1, 15, PEDRA, luz_redonda, 0.05), 1.4, 0)
    o.por(o.pedras(cilindro(cx, 57, cy - 2, 57, cy + 13, k), 2, 13, PEDRA, luz_redonda, 0.07, musgo=0.4), 1.4, 0.3)
    # borda grossa em blocos
    borda = lambda u, v: (cx + (60 - 9 * v) * math.cos(u * 2 * math.pi), cy - 2 + (30 - 5 * v) * math.sin(u * 2 * math.pi))
    elipse(o, cx, cy - 2, 60, 30, PEDRA(0.8), 1.5, 0.3)
    o.por(o.pedras(borda, 1, 24, PEDRA, lambda u, v=0: 0.88 - 0.16 * max(0, math.cos(u * 2 * math.pi)), 0.05), 0, 0)
    espelho(o, cx, cy - 1, 50, 24, CEU)
    for x, y in ((38, 118), (52, 127), (82, 124), (92, 112), (44, 104)):      # moedas dos desejos
        elipse(o, x, y, 1.5, 0.9, OURO(0.85), 0)
    # coluna e bacias
    elipse(o, cx, cy + 2, 17, 7, PEDRA(0.5), 1.2)
    o.por(o.pedras(cilindro(cx, 10, 70, 13, cy + 1, 0.3), 4, 4, PEDRA, luz_redonda, 0.05), 1.4, 0)
    o.por(o.pedras(cilindro(cx, 12, 84, 12, 88, 0.3), 1, 5, OURO, luz_redonda, 0.04), 1.1, 0.3, 1, 3)
    for x, b in ((39, 108), (87, 108)):
        queda(o, x, 66, b, 4)
    taca(o, cx, 64, 29, 9, 16, PEDRA)
    for x, b in ((48, 126), (78, 126), (63, 129)):
        queda(o, x, 72 if x != 63 else 73, b, 4.4)
    o.por(o.pedras(cilindro(cx, 5, 36, 7, 64, 0.3), 3, 3, PEDRA, luz_redonda, 0.05), 1.3, 0)
    for x in (52, 74):
        queda(o, x, 37, 63, 2.6)
    taca(o, cx, 34, 14, 4.6, 9, PEDRA)
    o.brilho(cx, 18, 22, (150, 220, 255), 0.35)
    o.bola(cx, 31, 4, OURO, 1.1, 0)
    o.cristal(cx, 16, 7.5, CEU, 1.7)
    o.salvar("fonte", 250)


def pedestal(o, cx, y0, y1, w):
    o.barra(cx - w / 2 - 5, y1 - 7, cx + w / 2 + 5, y1, PEDRA, 1.4, 0, 0.62)
    o.barra(cx - w / 2 - 2, y1 - 13, cx + w / 2 + 2, y1 - 7, PEDRA, 1.3, 0.3, 0.68)
    o.por(o.pedras(lambda u, v: (cx - w / 2 + w * u, y0 + 6 + (y1 - 13 - y0 - 6) * v), 2, 4, PEDRA, lambda u, v=0: 0.74 - 0.22 * u, 0.05, 0.1, musgo=0.4), 1.4, 0.3)
    o.barra(cx - w / 2 - 4, y0, cx + w / 2 + 4, y0 + 6.5, PEDRA, 1.4, 0.45, 0.78)
    o.barra(cx - 15, y0 + 11, cx + 15, y0 + 22, OURO, 1.2, 0.3, 0.62)
    for k in (0, 1):
        o.viga(cx - 11 + k * 2, y0 + 14.4 + k * 3.6, cx + 11 - k * 2, y0 + 14.4 + k * 3.6, 1.3, Rampa("#5a3414", "#5a3414"), 0, 0)


def manto(o, cx, topo, base, a, b):
    """Roupa comprida de pedra com dobras; `a` meia largura no ombro, `b` na barra."""
    P = PEDRA
    h = base - topo
    pts = [(cx - a, topo + 3), (cx - a * 0.6, topo), (cx + a * 0.6, topo), (cx + a, topo + 3), (cx + a * 1.02, topo + h * 0.45), (cx + b, base), (cx - b, base), (cx - a * 1.02, topo + h * 0.45)]
    dob = [([(cx + a * 0.25, topo), (cx + a * 1.3, topo), (cx + b * 1.2, base), (cx + b * 0.35, base)], P(0.50)),
           ([(cx + a * 0.75, topo), (cx + a * 1.3, topo), (cx + b * 1.2, base), (cx + b * 0.78, base)], P(0.34))]
    for k, t in ((-0.62, 0.95), (-0.18, 0.46), (0.12, 0.90), (0.52, 0.28)):
        dob.append(([(cx + a * k, topo + h * 0.40), (cx + b * k - 1.4, base), (cx + b * k + 1.8, base)], P(t)))
    poli(o, pts, P(0.74), 1.5, 0.35, dob)


def estatua():
    """O mago fundador, com cajado aceso."""
    o = Obra(96, 156, 7)
    cx, P = 46, PEDRA
    pedestal(o, 48, 108, 155, 64)
    manto(o, cx, 56, 108, 13, 23)
    o.barra(cx - 13, 80, cx + 13, 84, P, 1.0, 0.25, 0.42)
    o.bola(cx, 82, 2.6, OURO, 0.9, 0)
    o.poste(71, 26, 74.6, 108, P, 1.3, 0.35, 0.6)                                     # cajado
    poli(o, [(cx + 9, 58), (cx + 17, 62), (cx + 31, 70), (cx + 31, 78), (cx + 22, 84), (cx + 8, 72)], P(0.60), 1.3, 0.35,
         [([(cx + 8, 72), (cx + 22, 84), (cx + 31, 78), (cx + 20, 74)], P(0.36))])
    o.bola(cx + 27, 72, 3.6, P, 1.0, 0)
    poli(o, [(cx - 9, 58), (cx - 16, 63), (cx - 19, 76), (cx - 8, 84), (cx + 3, 80), (cx + 2, 73), (cx - 7, 72)], P(0.82), 1.3, 0.35,
         [([(cx - 19, 76), (cx - 8, 84), (cx + 3, 80), (cx - 8, 78)], P(0.48))])
    o.bola(cx + 3, 76, 3.2, P, 1.0, 0)
    o.bola(cx, 47, 8.5, P, 1.3, 0.3)                                                  # rosto e barba
    poli(o, [(cx - 8, 48), (cx - 3, 50), (cx + 3, 50), (cx + 8, 48), (cx + 7, 58), (cx + 1, 72), (cx - 5, 60)], P(0.98), 1.2, 0.3,
         [([(cx + 2, 50), (cx + 8, 48), (cx + 7, 58), (cx + 1, 72)], P(0.72)), ([(cx - 3, 54), (cx - 2, 54), (cx, 68)], P(0.6))])
    for x in (-3, 3):
        o.viga(cx + x - 1.2, 46.5, cx + x + 1.2, 46.5, 1.5, Rampa("#3f3b52", "#3f3b52"), 0, 0)
    poli(o, [(cx - 11, 41), (cx - 5, 24), (cx + 2, 12), (cx + 12, 7), (cx + 8, 16), (cx + 9, 26), (cx + 12, 41)], P(0.78), 1.4, 0.3,
         [([(cx + 2, 41), (cx + 4, 14), (cx + 14, 6), (cx + 14, 41)], P(0.46)), ([(cx - 14, 35), (cx + 14, 35), (cx + 14, 41), (cx - 14, 41)], P(0.30))])
    elipse(o, cx, 41, 19, 4.4, P(0.62), 1.4, 0.35)
    elipse(o, cx - 2, 40.2, 15, 2.4, P(0.86), 0)
    o.brilho(73, 18, 26, (130, 210, 255), 0.35)
    for s in (-1, 1):
        o.viga(72.8 + s * 2, 29, 72.8 + s * 6, 20, 2.4, OURO, 1.0, 0)
    o.cristal(72.8, 16, 6, CEU, 1.6)
    o.salvar("estatua", 250)


def estatua_1():
    """A maga dos livros, com coruja no ombro."""
    o = Obra(96, 156, 9)
    cx, P = 46, PEDRA
    escuro = Rampa("#4a4560", "#4a4560")
    pedestal(o, 48, 108, 155, 64)
    # cabelo comprido por trás
    poli(o, [(cx - 6, 16), (cx + 6, 16), (cx + 13, 26), (cx + 15, 50), (cx + 19, 68), (cx + 10, 74), (cx - 10, 74), (cx - 19, 68), (cx - 15, 50), (cx - 13, 26)], P(0.42), 1.4, 0.3,
         [([(cx - 14, 40), (cx - 11, 40), (cx - 13, 72), (cx - 17, 68)], P(0.66)), ([(cx + 11, 30), (cx + 20, 30), (cx + 20, 74), (cx + 13, 74)], P(0.28))])
    manto(o, cx, 46, 108, 12, 25)
    o.barra(cx - 12, 74, cx + 12, 77.5, OURO, 1.0, 0.25, 0.60)
    poli(o, [(cx - 3, 38), (cx + 3, 38), (cx + 4, 48), (cx, 51), (cx - 4, 48)], P(0.62), 1.1, 0)
    # rosto liso, olhos fechados
    poli(o, [(cx - 8.5, 26), (cx - 5, 20), (cx + 5, 20), (cx + 8.5, 26), (cx + 8, 35), (cx + 3.5, 41.5), (cx - 3.5, 41.5), (cx - 8, 35)], P(0.94), 1.3, 0.3,
         [([(cx + 3, 18), (cx + 9, 18), (cx + 9, 42), (cx + 2, 42), (cx + 5, 34)], P(0.76))])
    for s in (-1, 1):
        o.viga(cx + s * 5.6, 31.0, cx + s * 2.2, 32.2, 1.2, escuro, 0, 0)
    o.viga(cx - 1.6, 37.6, cx + 1.8, 37.6, 1.1, escuro, 0, 0)
    # franja repartida e tiara
    for s in (-1, 1):
        poli(o, [(cx, 17), (cx + s * 7, 18), (cx + s * 12, 26), (cx + s * 12.5, 44), (cx + s * 9, 40), (cx + s * 8.5, 30), (cx + s * 4, 25), (cx, 21)], P(0.66 if s < 0 else 0.44), 1.1, 0.25,
             [([(cx + s * 2, 18.5), (cx + s * 7, 20), (cx + s * 10, 27), (cx + s * 5, 23)], P(0.92 if s < 0 else 0.60))])
    o.viga(cx - 10, 23.5, cx, 21, 2.0, OURO, 0.8, 0)
    o.viga(cx, 21, cx + 10, 23.5, 2.0, OURO, 0.8, 0)
    o.cristal(cx, 20.5, 2.6, CEU, 1.3)
    for s in (-1, 1):
        t = 0.84 if s < 0 else 0.54
        poli(o, [(cx + s * 8, 48), (cx + s * 15, 52), (cx + s * 21, 70), (cx + s * 13, 82), (cx + s * 5, 80), (cx + s * 10, 68)], P(t), 1.3, 0.35,
             [([(cx + s * 21, 70), (cx + s * 13, 82), (cx + s * 5, 80), (cx + s * 12, 73)], P(t - 0.28))])
    o.brilho(cx, 64, 26, (190, 130, 255), 0.34)
    o.simbolo("livro", cx, 77, 13.5, OURO, 1.3, 0.35)
    o.cristal(cx, 60, 5, VIOLETA, 1.5)
    # coruja
    poli(o, [(cx + 14, 52), (cx + 13, 38), (cx + 14, 29), (cx + 18, 32.5), (cx + 23, 32.5), (cx + 27, 29), (cx + 28, 38), (cx + 26, 52), (cx + 20.5, 57)], P(0.76), 1.3, 0.35,
         [([(cx + 21, 28), (cx + 29, 28), (cx + 29, 58), (cx + 21, 58)], P(0.54)), ([(cx + 14, 42), (cx + 17, 41), (cx + 18, 52), (cx + 15, 52)], P(0.40)), ([(cx + 27, 42), (cx + 24.5, 41), (cx + 23, 52), (cx + 26, 52)], P(0.30))])
    for x in (17.7, 23.3):
        o.bola(cx + x, 37, 2.2, OURO, 0.8, 0)
    poli(o, [(cx + 19.4, 39), (cx + 21.6, 39), (cx + 20.5, 42)], OURO(0.6), 0.6, 0)
    o.salvar("estatua_1", 250)


def poste():
    o = Obra(48, 114, 5)
    cx = 24
    o.barra(cx - 12, 107, cx + 12, 113, PEDRA, 1.3, 0, 0.66)
    o.barra(cx - 9, 100, cx + 9, 107, PEDRA, 1.3, 0.3, 0.70)
    o.barra(cx - 6, 92, cx + 6, 100, FERRO, 1.2, 0.3, 0.46, 0)
    o.poste(cx - 2.6, 50, cx + 2.6, 93, FERRO, 1.3, 0.3, 0.42)
    for y in (88, 72, 54):
        o.barra(cx - 4.4, y, cx + 4.4, y + 3, OURO, 1.0, 0.3, 0.62)
    for s in (-1, 1):                               # voluta de ferro
        im, d = o.folha()
        x = cx + s * 8.5
        d.arc([(x - 6) * S, 50 * S, (x + 6) * S, 62 * S], 180 if s > 0 else 90, 450 if s > 0 else 360, fill=FERRO(0.5), width=int(1.8 * S))
        o.por(im, 0.8, 0)
    o.brilho(cx, 32, 30, (255, 206, 110), 0.30)
    o.barra(cx - 8, 45, cx + 8, 50, FERRO, 1.3, 0.3, 0.46, 3)
    poli(o, [(cx - 11.5, 20), (cx + 11.5, 20), (cx + 8, 45), (cx - 8, 45)], LUZ(0.55), 1.4, 0,
         [([(cx - 8, 20), (cx + 8, 20), (cx + 5.5, 45), (cx - 5.5, 45)], LUZ(0.72)), ([(cx - 4, 26), (cx, 21), (cx + 4, 26), (cx + 3, 41), (cx - 3, 41)], LUZ(1.0))])
    for a, b in ((-4.2, -3), (4.2, 3)):
        o.viga(cx + a, 20, cx + b, 45, 1.5, FERRO, 0, 0)
    o.viga(cx - 10, 32, cx + 10, 32, 1.3, FERRO, 0, 0)
    poli(o, [(cx - 14, 20), (cx - 5, 11), (cx + 5, 11), (cx + 14, 20)], FERRO(0.46), 1.4, 0.4, [([(cx, 11), (cx + 5, 11), (cx + 14, 20), (cx + 4, 20)], FERRO(0.22)), ([(cx - 11, 19), (cx - 4, 12), (cx - 2, 12), (cx - 8, 19)], FERRO(0.74))])
    o.agulha(cx, 12, 9, OURO, 2.6)
    o.salvar("poste", 250)


def barraca(nome, cor1, cor2, tipo, semente):
    o = Obra(96, 120, semente)
    r = o.r
    # fundo na sombra, prateleira e mercadoria de trás
    poli(o, [(9, 40), (87, 40), (87, 84), (9, 84)], MADEIRA(0.16), 1.3, 0)
    o.barra(11, 63, 85, 66, MADEIRA, 0.8, 0, 0.42)
    for x in range(17, 84, 9):
        if tipo == "pocoes":
            c = r.choice((CORAL, TEAL, VIOLETA, OURO))
            poli(o, [(x - 2.6, 63), (x - 2.6, 57), (x - 1, 54), (x + 1, 54), (x + 2.6, 57), (x + 2.6, 63)], c(0.62), 0.9, 0, [([(x - 2, 62), (x - 2, 57), (x - 1, 57), (x - 1, 62)], c(1.0))])
        elif tipo == "selos":
            poli(o, [(x - 3.4, 63), (x - 3.4, 53), (x + 3.4, 53), (x + 3.4, 63)], r.choice((VINHO, AZUL, ROXO, TEAL))(0.56), 0.9, 0, [([(x - 3.4, 56), (x + 3.4, 56), (x + 3.4, 58), (x - 3.4, 58)], OURO(0.8))])
        else:
            o.bola(x, 60, 3.4, r.choice((BARRO, AREIA)), 0.9, 0)
    for x in (10, 86):
        o.poste(x - 2.4, 30, x + 2.4, 118, MADEIRA, 1.3, 0.3, 0.58)
    # balcão com pano
    o.barra(4, 78, 92, 84, MADEIRA, 1.4, 0.4, 0.80)
    im, d = o.folha()
    for i in range(9):
        a, b = 7 + 82 * i / 9, 7 + 82 * (i + 1) / 9
        t = 0.56 + r.uniform(-0.07, 0.07)
        d.rectangle([a * S, 85 * S, b * S, 117 * S], fill=MADEIRA(t))
        d.line([(a * S, 85 * S), (a * S, 117 * S)], fill=MADEIRA(t - 0.3), width=S)
        d.line([((a + 1.1) * S, 86 * S), ((a + 1.1) * S, 117 * S)], fill=MADEIRA(t + 0.14), width=S)
    o.por(im, 1.4, 0)
    o.barra(6, 111, 90, 117, MADEIRA, 1.1, 0.3, 0.44)
    poli(o, [(24, 83), (72, 83), (72, 97), (66, 103), (60, 97), (54, 103), (48, 97), (42, 103), (36, 97), (30, 103), (24, 97)], cor1(0.62), 1.2, 0.35,
         [([(24, 83), (72, 83), (72, 85.5), (24, 85.5)], cor1(0.34)), ([(60, 83), (72, 83), (72, 104), (60, 104)], cor1(0.48))])
    o.simbolo("estrela", 48, 91, 5)
    # mercadoria da frente
    if tipo == "frutas":
        for x, c in ((16, VINHO), (38, OURO), (60, VERDE), (81, ROXO)):
            for k, (dx, dy) in enumerate(((-6, 0), (0, 0), (6, 0), (-3, -5), (3, -5), (0, -9))):
                o.bola(x + dx, 73 + dy, 3.3, c, 0.9, 0)
            o.barra(x - 10, 73, x + 10, 80, BARRO, 1.2, 0.25, 0.74, 1.5)
    elif tipo == "pocoes":
        for x, c, k in ((14, CORAL, 1.0), (29, TEAL, 1.2), (45, VIOLETA, 0.95), (61, VERDE, 1.15), (78, OURO, 1.05)):
            y = 79
            o.brilho(x, y - 7, 10, c.c[3], 0.25)
            elipse(o, x, y - 6 * k, 6 * k, 6 * k, c(0.55), 1.1, 0.3)
            elipse(o, x - 0.6, y - 5.4 * k, 4.4 * k, 4.2 * k, c(0.74), 0)
            elipse(o, x - 2 * k, y - 8 * k, 1.5 * k, 1.8 * k, c(1.0), 0)
            o.poste(x - 1.9, y - 17 * k, x + 1.9, y - 11 * k, CEU, 0.9, 0, 0.8)
            o.barra(x - 2.6, y - 19.5 * k, x + 2.6, y - 16.5 * k, MADEIRA, 0.9, 0, 0.7)
    else:
        for x, c in ((14, BARRO), (31, FERRO), (48, OURO)):
            o.bola(x, 72, 7, c, 1.2, 0.3)
            elipse(o, x, 72, 4.6, 4.6, c(0.40), 0.6)
            o.simbolo("estrela", x, 72, 4.2, c)
        for x, y, q, c in ((66, 72, 5, VIOLETA), (76, 73, 4.2, CEU), (84, 74, 3.4, ROSA)):
            o.brilho(x, y, 11, c.c[3], 0.25)
            o.cristal(x, y, q, c, 1.6)
    # toldo listrado com babado
    n = 8
    f = trapezio(13, 83, 12, 2, 94, 42)
    im, d = o.folha()
    for i in range(n):
        c, t = (cor1, 0.62) if i % 2 == 0 else (cor2, 0.80)
        t -= 0.16 * i / n
        q = [f(i / n, 0), f((i + 1) / n, 0), f((i + 1) / n, 1), f(i / n, 1)]
        d.polygon([(x * S, y * S) for x, y in q], fill=c(t))
        q2 = [f(i / n, 0), f((i + 1) / n, 0), f((i + 1) / n, 0.25), f(i / n, 0.25)]
        d.polygon([(x * S, y * S) for x, y in q2], fill=c(t + 0.16))
        a, b = f(i / n, 1), f((i + 1) / n, 1)
        w = b[0] - a[0]
        d.rectangle([a[0] * S, 42 * S, b[0] * S, 47 * S], fill=c(t - 0.16))
        d.ellipse([a[0] * S, (47 - w / 2) * S, b[0] * S, (47 + w / 2) * S], fill=c(t - 0.16))
        for u in (i / n,):
            d.line([(f(u, 0)[0] * S, 12 * S), (f(u, 1)[0] * S, 42 * S), (f(u, 1)[0] * S, 48 * S)], fill=c(t - 0.34), width=S)
    d.line([(2 * S, 42 * S), (94 * S, 42 * S)], fill=cor1(0.26), width=S)
    o.por(im, 1.5, 0.55, 1, 7)
    o.barra(11, 8, 85, 13, MADEIRA, 1.3, 0.35, 0.70)
    for x in (11, 85):
        o.bola(x, 10, 3, OURO, 1.0, 0)
    o.lampiao(20, 47)
    o.salvar(nome, 250)


def banco():
    o = Obra(48, 45, 13)
    for x in (6, 42):
        o.poste(x - 1.8, 8, x + 1.8, 44, FERRO, 1.1, 0, 0.42)
    for y in (6, 13):
        o.barra(3, y, 45, y + 5, MADEIRA, 1.2, 0.3, 0.68)
    for x in (6, 42):
        o.bola(x, 5, 2.4, OURO, 0.9, 0)
        o.poste(x - 1.8, 30, x + 1.8, 44, FERRO, 1.1, 0, 0.42)
    poli(o, [(5, 23), (43, 23), (47, 32), (1, 32)], MADEIRA(0.78), 1.3, 0.4, [([(4, 26), (44, 26), (44.6, 27.2), (3.4, 27.2)], MADEIRA(0.36)), ([(5, 23), (43, 23), (43.3, 24), (4.7, 24)], MADEIRA(1.0))])
    o.barra(1, 32, 47, 35.5, MADEIRA, 1.2, 0.35, 0.50)
    for x in (4, 44):
        o.barra(x - 3.5, 18, x + 3.5, 21, FERRO, 1.0, 0.25, 0.5)
    o.salvar("banco", 250)


def poco():
    o = Obra(60, 93, 17)
    cx = 30
    o.por(o.pedras(cilindro(cx, 25, 62, 26, 82, 0.34), 3, 7, PEDRA, luz_redonda, 0.07, musgo=0.5), 1.4, 0)
    elipse(o, cx, 62, 27, 9.5, PEDRA(0.88), 1.4, 0.3)
    elipse(o, cx, 62.5, 20, 6, hexa("#141a34"), 1.1)
    elipse(o, cx, 65, 14, 2.8, CEU(0.34), 0)
    for x in (9, 51):
        o.poste(x - 2.4, 28, x + 2.4, 66, MADEIRA, 1.3, 0.3, 0.62)
    o.barra(8, 38, 52, 42, MADEIRA, 1.1, 0.3, 0.62)
    o.poste(29.2, 42, 30.8, 52, AREIA, 0.7, 0)
    o.por(o.pedras(cilindro(cx, 6, 52, 5, 61, 0.25), 1, 6, MADEIRA, luz_redonda, 0.05), 1.2, 0.3)
    o.barra(cx - 6.5, 56, cx + 6.5, 58, FERRO, 0.6, 0)
    o.por(o.telhas(trapezio(16, 44, 8, 1, 59, 30), 4, 9, CORAL, lambda u, v=0: 0.64 - 0.16 * u), 1.5, 0.5, 1, 6)
    o.barra(14, 5, 46, 9.5, MADEIRA, 1.2, 0.3, 0.66)
    o.hera([(6, 84), (9, 74), (6, 66)], 3)
    o.salvar("poco", 250)


def barris():
    o = Obra(57, 60, 19)
    o.por(o.pedras(cilindro(18, 13, 14, 13, 51, 0.24), 1, 7, MADEIRA, lambda u, v=0: luz_redonda(u) - 0.05, 0.06), 1.4, 0)
    elipse(o, 18, 14, 13, 4.4, MADEIRA(0.92), 1.2)
    elipse(o, 18, 14.6, 10, 2.8, MADEIRA(0.62), 0.6)
    for y in (20, 42):
        f = cilindro(18, 13.6, y, 13.6, y + 4, 0.24)
        o.por(o.pedras(f, 1, 3, FERRO, luz_redonda, 0.02), 0.8, 0.2, 0, 2)
    # caixote com maçãs
    for x, y in ((33, 32), (40, 31), (47, 32), (36.5, 27), (43.5, 27)):
        o.bola(x, y, 4, VINHO, 0.9, 0)
    poli(o, [(26, 33), (54, 33), (54, 58), (26, 58)], MADEIRA(0.60), 1.4, 0.35)
    for y in (33, 41.5, 50):
        o.barra(26, y, 54, y + 7.6, MADEIRA, 0.8, 0.2, 0.72)
    for x in (28.5, 51.5):
        o.poste(x - 2.5, 33, x + 2.5, 58, MADEIRA, 1.0, 0.25, 0.54)
    o.salvar("barris", 250)


def placa():
    o = Obra(48, 54, 21)
    o.poste(21, 24, 27, 52, MADEIRA, 1.3, 0, 0.56)
    poli(o, [(3, 6), (38, 5), (46, 15), (38, 26), (3, 25)], MADEIRA(0.72), 1.5, 0.4,
         [([(3, 5), (46, 4), (46, 7.4), (3, 8.2)], MADEIRA(0.98)), ([(3, 21.5), (46, 22), (46, 28), (3, 28)], MADEIRA(0.48)), ([(3, 15), (44, 14.6), (44, 15.6), (3, 16)], MADEIRA(0.46))])
    tinta = Rampa("#3a1f16", "#3a1f16")
    o.viga(10, 11.5, 34, 11.2, 1.8, tinta, 0, 0)
    o.viga(10, 19, 28, 18.8, 1.8, tinta, 0, 0)
    for x in (6.4, 38.5):
        o.bola(x, 15, 1.4, FERRO, 0.7, 0)
    o.hera([(16, 51), (32, 51)], 2.6)
    o.salvar("placa", 250)


TODOS = {
    "fonte": fonte, "estatua": estatua, "estatua_1": estatua_1, "poste": poste, "banco": banco, "poco": poco, "barris": barris, "placa": placa,
    "barraca_0": lambda: barraca("barraca_0", VINHO, REBOCO, "frutas", 31),
    "barraca_1": lambda: barraca("barraca_1", AZUL, REBOCO, "pocoes", 32),
    "barraca_2": lambda: barraca("barraca_2", TEAL, OURO, "selos", 33),
}

if __name__ == "__main__":
    for n in sys.argv[1:] or TODOS:
        TODOS[n]()
