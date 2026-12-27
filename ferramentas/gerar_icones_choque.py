#!/usr/bin/env python3
"""Selos do Choque de Magos: um medalhão por escolha (atacar, carregar, contra, supremo, trocar) e o verso rúnico.
Tudo desenhado aqui, em 4x e reduzido. Uso: python3 ferramentas/gerar_icones_choque.py"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(__file__), '..', 'jogo', 'arte', 'ui', 'choque')
L = 1024
C = L // 2
CORES = {'atacar': ((255, 122, 84), (150, 24, 34)), 'carregar': ((255, 221, 110), (176, 92, 12)),
         'contra': ((120, 205, 255), (26, 66, 168)), 'supremo': ((240, 150, 255), (96, 22, 150)),
         'trocar': ((140, 240, 176), (18, 110, 84)), 'verso': ((132, 108, 190), (38, 24, 76))}
CLARO = (255, 252, 240, 255)
ESCURO = (28, 14, 44, 255)


def pol(ang, r, cx=C, cy=C):
    a = math.radians(ang)
    return (cx + math.cos(a) * r, cy + math.sin(a) * r)


def medalhao(clara, escura):
    im = Image.new('RGBA', (L, L))
    d = ImageDraw.Draw(im)
    d.ellipse((14, 14, L - 14, L - 14), fill=ESCURO)
    d.ellipse((34, 34, L - 34, L - 34), fill=(255, 226, 150, 255))
    d.ellipse((50, 58, L - 42, L - 34), fill=(176, 116, 44, 255))
    d.ellipse((74, 74, L - 74, L - 74), fill=ESCURO)
    for i in range(12):  # cravos do aro
        x, y = pol(i * 30, 452)
        d.ellipse((x - 15, y - 15, x + 15, y + 15), fill=(255, 246, 210, 255), outline=ESCURO, width=5)
    fundo = Image.new('RGBA', (L, L))
    f = ImageDraw.Draw(fundo)
    for i in range(60):  # luz de cima para baixo
        k = i / 59
        r = 424 * (1 - k)
        cor = tuple(round(e + (c - e) * k ** 1.2) for c, e in zip(clara, escura)) + (255,)
        f.ellipse((C - r, C - r - 70 * k, C + r, C + r - 70 * k), fill=cor)
    m = Image.new('L', (L, L))
    ImageDraw.Draw(m).ellipse((88, 88, L - 88, L - 88), fill=255)
    im.paste(fundo, (0, 0), m)
    return im


def por(im, desenha):
    """Desenha a figura clara com contorno escuro e sombra."""
    fig = Image.new('RGBA', (L, L))
    desenha(ImageDraw.Draw(fig))
    a = fig.getchannel('A')
    contorno = a.filter(ImageFilter.GaussianBlur(9)).point(lambda v: 255 if v > 22 else 0).filter(ImageFilter.GaussianBlur(2))
    im.paste(ESCURO, (0, 14), contorno)
    im.paste(ESCURO, (0, 0), contorno)
    im.alpha_composite(fig)
    return im


def girado(pts, ang):
    a = math.radians(ang)
    return [(C + (x - C) * math.cos(a) - (y - C) * math.sin(a), C + (x - C) * math.sin(a) + (y - C) * math.cos(a)) for x, y in pts]


def atacar(d):
    for ang in (-42, 42):
        d.polygon(girado([(C - 40, 250), (C, 178), (C + 40, 250), (C + 34, 650), (C - 34, 650)], ang), fill=CLARO)
        d.polygon(girado([(C, 178), (C + 40, 250), (C + 34, 650), (C, 650)], ang), fill=(214, 206, 226, 255))
        d.polygon(girado([(C - 118, 650), (C + 118, 650), (C + 118, 700), (C - 118, 700)], ang), fill=(255, 206, 92, 255))
        d.polygon(girado([(C - 26, 700), (C + 26, 700), (C + 26, 816), (C - 26, 816)], ang), fill=(134, 74, 44, 255))


def raio(d, dx=0, k=1.0, cor=CLARO):
    pts = [(60, -330), (-190, 50), (-30, 50), (-80, 330), (190, -70), (24, -70), (130, -330)]
    d.polygon([(C + dx + x * k, C + y * k) for x, y in pts], fill=cor)


def carregar(d):
    for r0, larg in ((330, 26), (270, 18)):
        for i in range(3):
            d.arc((C - r0, C - r0, C + r0, C + r0), i * 120 + 10, i * 120 + 78, fill=(255, 240, 180, 255), width=larg)
    raio(d, k=0.86)


def contra(d):
    esc = [(C, 214), (C + 230, 296), (C + 218, 560), (C + 120, 716), (C, 806), (C - 120, 716), (C - 218, 560), (C - 230, 296)]
    d.polygon(esc, fill=CLARO)
    d.polygon([(C, 214), (C + 230, 296), (C + 218, 560), (C + 120, 716), (C, 806)], fill=(206, 216, 240, 255))
    # a seta que volta
    azul = (38, 84, 190, 255)
    d.arc((C - 118, 392, C + 118, 628), 180, 60, fill=azul, width=46)
    d.polygon([(C - 184, 512), (C - 8, 512), (C - 96, 628)], fill=azul)


def supremo(d):
    pts = [pol(-90 + i * 22.5, 372 if i % 4 == 0 else (250 if i % 2 == 0 else 150)) for i in range(16)]
    d.polygon(pts, fill=CLARO)
    pts = [pol(-90 + i * 45, 200 if i % 2 == 0 else 84) for i in range(8)]
    d.polygon(pts, fill=(200, 74, 236, 255))
    d.ellipse((C - 52, C - 52, C + 52, C + 52), fill=CLARO)


def trocar(d):
    for s in (1, -1):
        y = C - s * 118
        d.polygon([(C - s * 300, y - 46), (C + s * 90, y - 46), (C + s * 90, y - 130), (C + s * 310, y), (C + s * 90, y + 130), (C + s * 90, y + 46), (C - s * 300, y + 46)],
                  fill=CLARO if s > 0 else (190, 240, 212, 255))


def verso(d):
    cor = (232, 214, 255, 255)
    d.ellipse((C - 300, C - 300, C + 300, C + 300), outline=cor, width=20)
    for k in (0, 45):
        p = [pol(-90 + k + i * 90, 296) for i in range(4)]
        d.line(p + [p[0], p[1]], fill=cor, width=18)
    d.ellipse((C - 96, C - 96, C + 96, C + 96), fill=cor)
    d.ellipse((C - 40, C - 78, C + 40, C + 78), fill=(74, 46, 134, 255))


if __name__ == '__main__':
    os.makedirs(SAIDA, exist_ok=True)
    for nome, fn in (('atacar', atacar), ('carregar', carregar), ('contra', contra), ('supremo', supremo), ('trocar', trocar), ('verso', verso)):
        im = por(medalhao(*CORES[nome]), fn).resize((256, 256), Image.LANCZOS)
        im.save(os.path.join(SAIDA, nome + '.png'), optimize=True)
        print(nome, im.size)
