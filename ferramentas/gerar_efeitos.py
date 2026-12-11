#!/usr/bin/env python3
"""Gera as texturas MACIAS dos efeitos de batalha em jogo/arte/efeitos/.

Os efeitos acompanham a arte pintada das criaturas e dos fundos: formas grandes, bordas
suaves (desenho em 4x e redução com filtro) e brilho. Tudo em tons de cinza com alfa: a cor
de cada elemento entra no jogo pela rampa de cores das partículas (modulate). No Godot estas
texturas usam filtro LINEAR (não são pixel art).

Rode:  python ferramentas/gerar_efeitos.py   (ou `misticos pixelart`, que também reimporta)
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RAIZ = os.path.join(os.path.dirname(__file__), "..", "jogo", "arte", "efeitos")
os.makedirs(RAIZ, exist_ok=True)
SS = 4  # superamostragem para bordas antialias


def tela(tam):
    return Image.new("L", (tam * SS, tam * SS), 0)


def finalizar(alfa, tam, brilho=None, desfoque=0.0):
    """alfa: máscara L em 4x. brilho: máscara L em 4x com a luminância (padrão branco)."""
    alfa = alfa.resize((tam, tam), Image.LANCZOS)
    if desfoque:
        alfa = alfa.filter(ImageFilter.GaussianBlur(desfoque))
    lum = Image.new("L", (tam, tam), 255) if brilho is None else brilho.resize((tam, tam), Image.LANCZOS)
    img = Image.merge("RGBA", (lum, lum, lum, alfa))
    return img


def radial(tam, expoente=2.0, nucleo=0.0):
    """Gradiente radial: 255 no centro e 0 na borda."""
    img = Image.new("L", (tam, tam), 0)
    px = img.load()
    c = (tam - 1) / 2
    for y in range(tam):
        for x in range(tam):
            d = math.hypot(x - c, y - c) / c
            v = 0.0 if d >= 1 else (1 - max(0.0, d - nucleo) / (1 - nucleo)) ** expoente
            px[x, y] = int(255 * v)
    return img


def salvar(nome, img):
    img.save(os.path.join(RAIZ, nome + ".png"))
    print("  efeitos/%s.png" % nome)


# ------------------------------------------------------------------ formas

def brilho():
    tam = 128
    a = radial(tam, 2.2)
    salvar("brilho", Image.merge("RGBA", (Image.new("L", (tam, tam), 255),) * 3 + (a,)))


def nucleo():
    """Brilho com miolo forte (núcleo do golpe, em blend aditivo)."""
    tam = 128
    a = ImageChops.lighter(radial(tam, 3.0), radial(tam, 6.0).point(lambda v: min(255, v * 2)))
    salvar("nucleo", Image.merge("RGBA", (Image.new("L", (tam, tam), 255),) * 3 + (a,)))


def anel():
    tam = 256
    a = tela(tam)
    d = ImageDraw.Draw(a)
    s = tam * SS
    m = int(s * 0.08)
    d.ellipse([m, m, s - m, s - m], outline=255, width=int(s * 0.035))
    a = a.filter(ImageFilter.GaussianBlur(SS * 3))
    a2 = tela(tam)
    ImageDraw.Draw(a2).ellipse([m, m, s - m, s - m], outline=255, width=int(s * 0.012))
    a = ImageChops.lighter(a.point(lambda v: min(255, int(v * 1.6))), a2)
    salvar("anel", finalizar(a, tam))


def raios():
    """Estouro de raios de luz (impacto e golpe especial)."""
    tam = 256
    a = tela(tam)
    d = ImageDraw.Draw(a)
    s = tam * SS
    c = s / 2
    rnd = random.Random(11)
    for i in range(18):
        ang = i / 18 * math.tau + rnd.uniform(-0.08, 0.08)
        comp = c * rnd.uniform(0.55, 0.98)
        larg = rnd.uniform(0.05, 0.09)
        pts = [(c + math.cos(ang - larg) * c * 0.08, c + math.sin(ang - larg) * c * 0.08),
               (c + math.cos(ang) * comp, c + math.sin(ang) * comp),
               (c + math.cos(ang + larg) * c * 0.08, c + math.sin(ang + larg) * c * 0.08)]
        d.polygon(pts, fill=rnd.randint(150, 255))
    a = a.filter(ImageFilter.GaussianBlur(SS * 2))
    a = ImageChops.multiply(a, radial(s, 0.5)).point(lambda v: min(255, int(v * 2.2)))
    a = ImageChops.lighter(a, radial(s, 9.0))
    salvar("raios", finalizar(a, tam))


def _perfil(s, larg, ponta=0.06, base=0.92, curva=1.6, onda=0.0):
    """Polígono vertical: ponta fina em cima, barriga redonda embaixo."""
    esq, dir_ = [], []
    n = 90
    for i in range(n + 1):
        u = i / n  # 0 = ponta, 1 = base
        y = s * (ponta + (base - ponta) * u)
        w = larg * s * (math.sin(min(1.0, u * 1.18) * math.pi * 0.5) ** curva) * (1 - max(0.0, u - 0.85) / 0.15 * 0.0)
        if u > 0.8:
            w *= math.sqrt(max(0.0, 1 - ((u - 0.8) / 0.2) ** 2))
        w *= 1 + onda * math.sin(u * 14)
        esq.append((s / 2 - w, y))
        dir_.append((s / 2 + w, y))
    return esq + dir_[::-1]


def chama():
    """Língua de fogo: ponta ondulada em cima, base redonda, miolo claro embaixo."""
    tam = 128
    s = tam * SS
    a = tela(tam)
    ImageDraw.Draw(a).polygon(_perfil(s, 0.3, 0.04, 0.94, 2.2, 0.08), fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 2.5))
    lum = Image.new("L", (s, s), 140)
    ImageDraw.Draw(lum).ellipse([s * 0.32, s * 0.48, s * 0.68, s * 0.9], fill=255)
    lum = lum.filter(ImageFilter.GaussianBlur(SS * 8))
    salvar("chama", finalizar(a, tam, lum))


def gota():
    tam = 96
    s = tam * SS
    a = tela(tam)
    ImageDraw.Draw(a).polygon(_perfil(s, 0.27, 0.06, 0.94, 1.3), fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 1.0))
    lum = Image.new("L", (s, s), 185)
    ImageDraw.Draw(lum).ellipse([s * 0.36, s * 0.56, s * 0.47, s * 0.72], fill=255)
    lum = lum.filter(ImageFilter.GaussianBlur(SS * 3))
    salvar("gota", finalizar(a, tam, lum))


def folha():
    tam = 96
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    pts = []
    for i in range(60):
        t = i / 59 * math.pi
        pts.append((s * 0.12 + t / math.pi * s * 0.76, s / 2 - math.sin(t) * s * 0.2))
    for i in range(60):
        t = (1 - i / 59) * math.pi
        pts.append((s * 0.12 + t / math.pi * s * 0.76, s / 2 + math.sin(t) * s * 0.2))
    d.polygon(pts, fill=255)
    a = a.rotate(35, resample=Image.BICUBIC)
    a = a.filter(ImageFilter.GaussianBlur(SS * 0.8))
    lum = Image.new("L", (s, s), 205)
    dl = ImageDraw.Draw(lum)
    dl.line([(s * 0.12, s / 2), (s * 0.88, s / 2)], fill=255, width=SS * 3)
    for k in range(1, 5):
        x = s * (0.12 + k * 0.15)
        dl.line([(x, s / 2), (x + s * 0.08, s / 2 - s * 0.1)], fill=240, width=SS * 2)
        dl.line([(x, s / 2), (x + s * 0.08, s / 2 + s * 0.1)], fill=170, width=SS * 2)
    lum = lum.rotate(35, resample=Image.BICUBIC, fillcolor=205)
    salvar("folha", finalizar(a, tam, lum))


def floco():
    tam = 128
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    c = s / 2
    for i in range(6):
        ang = i / 6 * math.tau
        fim = (c + math.cos(ang) * c * 0.85, c + math.sin(ang) * c * 0.85)
        d.line([(c, c), fim], fill=255, width=SS * 6)
        for f in (0.45, 0.68):
            p = (c + math.cos(ang) * c * f, c + math.sin(ang) * c * f)
            for sgn in (-1, 1):
                a2 = ang + sgn * 0.7
                d.line([p, (p[0] + math.cos(a2) * c * 0.22, p[1] + math.sin(a2) * c * 0.22)], fill=255, width=SS * 4)
    glow = a.filter(ImageFilter.GaussianBlur(SS * 5)).point(lambda v: int(v * 0.8))
    a = ImageChops.lighter(a.filter(ImageFilter.GaussianBlur(SS * 0.8)), glow)
    salvar("floco", finalizar(a, tam))


def cristal():
    tam = 96
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    pts = [(s * 0.5, s * 0.05), (s * 0.68, s * 0.45), (s * 0.5, s * 0.95), (s * 0.32, s * 0.45)]
    d.polygon(pts, fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 0.8))
    lum = Image.new("L", (s, s), 170)
    ImageDraw.Draw(lum).polygon([(s * 0.5, s * 0.05), (s * 0.68, s * 0.45), (s * 0.5, s * 0.5)], fill=255)
    ImageDraw.Draw(lum).polygon([(s * 0.32, s * 0.45), (s * 0.5, s * 0.5), (s * 0.5, s * 0.95)], fill=215)
    salvar("cristal", finalizar(a, tam, lum))


def bolha():
    tam = 96
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    m = s * 0.12
    d.ellipse([m, m, s - m, s - m], outline=255, width=SS * 5)
    d.ellipse([m, m, s - m, s - m], fill=60)
    d.ellipse([m, m, s - m, s - m], outline=255, width=SS * 5)
    d.ellipse([s * 0.3, s * 0.26, s * 0.44, s * 0.38], fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 1.0))
    salvar("bolha", finalizar(a, tam))


def espiral():
    tam = 192
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    c = s / 2
    for k in range(3):
        pts = []
        for i in range(120):
            u = i / 119
            ang = u * math.tau * 1.2 + k * math.tau / 3
            r = c * (0.08 + u * 0.85)
            pts.append((c + math.cos(ang) * r, c + math.sin(ang) * r))
        for i in range(len(pts) - 1):
            w = int(SS * (2 + 9 * math.sin(i / 119 * math.pi)))
            d.line([pts[i], pts[i + 1]], fill=int(120 + 135 * math.sin(i / 119 * math.pi)), width=w)
    a = ImageChops.lighter(a.filter(ImageFilter.GaussianBlur(SS * 1.2)), a.filter(ImageFilter.GaussianBlur(SS * 6)))
    salvar("espiral", finalizar(a, tam))


def corte():
    """Meia-lua de vento (lâmina de ar)."""
    tam = 192
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    d.ellipse([s * 0.08, s * 0.2, s * 0.92, s * 0.8], fill=255)
    d.ellipse([s * 0.08, s * 0.3, s * 0.92, s * 0.95], fill=0)
    a = a.filter(ImageFilter.GaussianBlur(SS * 2))
    glow = a.filter(ImageFilter.GaussianBlur(SS * 8))
    a = ImageChops.lighter(a, glow)
    salvar("corte", finalizar(a, tam))


def lasca():
    tam = 96
    s = tam * SS
    rnd = random.Random(5)
    a = tela(tam)
    d = ImageDraw.Draw(a)
    pts = []
    for i in range(7):
        ang = i / 7 * math.tau + rnd.uniform(-0.25, 0.25)
        r = s * rnd.uniform(0.28, 0.44)
        pts.append((s / 2 + math.cos(ang) * r, s / 2 + math.sin(ang) * r * 0.8))
    d.polygon(pts, fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 0.7))
    lum = Image.new("L", (s, s), 120)
    dl = ImageDraw.Draw(lum)
    dl.polygon(pts[:4] + [(s / 2, s / 2)], fill=230)
    dl.polygon(pts[3:6] + [(s / 2, s / 2)], fill=170)
    lum = lum.filter(ImageFilter.GaussianBlur(SS * 1.5))
    salvar("lasca", finalizar(a, tam, lum))


def fumaca():
    tam = 128
    s = tam
    rnd = random.Random(3)
    a = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(a)
    for _ in range(14):
        r = rnd.uniform(0.14, 0.26) * s
        x = s / 2 + rnd.uniform(-0.18, 0.18) * s
        y = s / 2 + rnd.uniform(-0.15, 0.15) * s
        d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.randint(90, 170))
    a = a.filter(ImageFilter.GaussianBlur(9))
    a = ImageChops.multiply(a, radial(s, 0.8)).point(lambda v: min(255, int(v * 1.5)))
    lum = Image.new("L", (s, s), 230)
    salvar("fumaca", Image.merge("RGBA", (lum, lum, lum, a)))


def faisca():
    """Estrela de 4 pontas macia com brilho."""
    tam = 96
    s = tam * SS
    a = tela(tam)
    d = ImageDraw.Draw(a)
    c = s / 2
    for ang in (0, math.pi / 2):
        for sgn in (1, -1):
            pts = [(c + math.cos(ang + math.pi / 2) * s * 0.06, c + math.sin(ang + math.pi / 2) * s * 0.06),
                   (c + sgn * math.cos(ang) * s * 0.48, c + sgn * math.sin(ang) * s * 0.48),
                   (c - math.cos(ang + math.pi / 2) * s * 0.06, c - math.sin(ang + math.pi / 2) * s * 0.06)]
            d.polygon(pts, fill=255)
    a = ImageChops.lighter(a.filter(ImageFilter.GaussianBlur(SS)), radial(s, 3.0))
    salvar("faisca", finalizar(a, tam))


def lodo():
    tam = 96
    s = tam * SS
    rnd = random.Random(9)
    a = tela(tam)
    d = ImageDraw.Draw(a)
    d.ellipse([s * 0.25, s * 0.25, s * 0.75, s * 0.75], fill=255)
    for _ in range(7):
        ang = rnd.uniform(0, math.tau)
        r = s * rnd.uniform(0.06, 0.12)
        dist = s * rnd.uniform(0.25, 0.36)
        x, y = s / 2 + math.cos(ang) * dist, s / 2 + math.sin(ang) * dist
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS * 2)).point(lambda v: 255 if v > 120 else int(v * 2.1))
    a = a.filter(ImageFilter.GaussianBlur(SS * 0.8))
    lum = Image.new("L", (s, s), 175)
    ImageDraw.Draw(lum).ellipse([s * 0.34, s * 0.3, s * 0.5, s * 0.42], fill=255)
    lum = lum.filter(ImageFilter.GaussianBlur(SS * 3))
    salvar("lodo", finalizar(a, tam, lum))


def petala():
    tam = 64
    s = tam * SS
    a = tela(tam)
    ImageDraw.Draw(a).ellipse([s * 0.3, s * 0.1, s * 0.7, s * 0.9], fill=255)
    a = a.filter(ImageFilter.GaussianBlur(SS))
    lum = Image.new("L", (s, s), 230)
    ImageDraw.Draw(lum).ellipse([s * 0.42, s * 0.15, s * 0.58, s * 0.5], fill=255)
    salvar("petala", finalizar(a, tam, lum.filter(ImageFilter.GaussianBlur(SS * 2))))


def risco():
    """Linha de velocidade / rastro: alongada e macia nas pontas."""
    w, h = 256, 32
    a = Image.new("L", (w, h), 0)
    px = a.load()
    for y in range(h):
        for x in range(w):
            u = x / (w - 1)
            v = abs(y - (h - 1) / 2) / ((h - 1) / 2)
            px[x, y] = int(255 * max(0.0, 1 - v) ** 1.6 * math.sin(u * math.pi) ** 0.7)
    lum = Image.new("L", (w, h), 255)
    salvar("risco", Image.merge("RGBA", (lum, lum, lum, a)))


def icones_tipo():
    """Ícones dos TIPOS de golpe (botões da batalha e ficha): silhuetas brancas de 64 px."""
    T = 64 * SS
    def novo():
        return Image.new("L", (T, T), 0)
    def fim(nome, a):
        salvar("tipo_" + nome, finalizar(a, 64))
    u = T / 64.0
    # projétil: bola com cauda
    a = novo(); d = ImageDraw.Draw(a)
    d.polygon([(8 * u, 40 * u), (34 * u, 22 * u), (40 * u, 34 * u)], fill=150)
    d.ellipse([34 * u, 14 * u, 58 * u, 38 * u], fill=255)
    fim("projetil", a)
    # raio contínuo: feixe em zigue-zague
    a = novo(); d = ImageDraw.Draw(a)
    d.line([(6 * u, 50 * u), (24 * u, 30 * u), (36 * u, 40 * u), (58 * u, 14 * u)], fill=255, width=int(9 * u), joint="curve")
    d.ellipse([50 * u, 6 * u, 62 * u, 18 * u], fill=255)
    fim("raio", a)
    # corpo a corpo: três garras
    a = novo(); d = ImageDraw.Draw(a)
    for i in range(3):
        x = 14 * u + i * 13 * u
        d.polygon([(x, 56 * u), (x + 8 * u, 56 * u), (x + 20 * u, 8 * u), (x + 14 * u, 8 * u)], fill=255)
    fim("corpo", a)
    # área no chão: elipses concêntricas
    a = novo(); d = ImageDraw.Draw(a)
    for i, r in enumerate((28, 19, 10)):
        d.ellipse([32 * u - r * u, 40 * u - r * 0.45 * u, 32 * u + r * u, 40 * u + r * 0.45 * u], outline=255, width=int(5 * u))
    d.polygon([(32 * u, 8 * u), (26 * u, 24 * u), (38 * u, 24 * u)], fill=255)
    fim("area", a)
    # chuva do céu: três traços caindo
    a = novo(); d = ImageDraw.Draw(a)
    for x, y in ((14, 8), (30, 18), (46, 6)):
        d.line([(x * u, y * u), ((x + 8) * u, (y + 30) * u)], fill=255, width=int(7 * u))
        d.ellipse([(x + 4) * u, (y + 26) * u, (x + 14) * u, (y + 36) * u], fill=255)
    fim("chuva", a)
    # irrompe do chão: espinhos subindo
    a = novo(); d = ImageDraw.Draw(a)
    for x, h in ((10, 30), (24, 46), (40, 38), (54, 24)):
        d.polygon([((x - 7) * u, 58 * u), ((x + 7) * u, 58 * u), (x * u, (58 - h) * u)], fill=255)
    d.rectangle([2 * u, 56 * u, 62 * u, 62 * u], fill=200)
    fim("chao", a)
    # sequência: três setas
    a = novo(); d = ImageDraw.Draw(a)
    for i in range(3):
        x = 6 * u + i * 17 * u
        d.polygon([(x, 14 * u), (x + 10 * u, 14 * u), (x + 24 * u, 32 * u), (x + 10 * u, 50 * u), (x, 50 * u), (x + 14 * u, 32 * u)], fill=255 - i * 40)
    fim("sequencia", a)
    # carga: estrela de energia com anel
    a = novo(); d = ImageDraw.Draw(a)
    d.ellipse([6 * u, 6 * u, 58 * u, 58 * u], outline=180, width=int(4 * u))
    pts = []
    for i in range(16):
        r = (24 if i % 2 == 0 else 9) * u
        ang = math.pi * 2 * i / 16 - math.pi / 2
        pts.append((32 * u + math.cos(ang) * r, 32 * u + math.sin(ang) * r))
    d.polygon(pts, fill=255)
    fim("carga", a)


if __name__ == "__main__":
    print("Gerando texturas de efeito em jogo/arte/efeitos/")
    for f in (brilho, nucleo, anel, raios, chama, gota, folha, floco, cristal, bolha, espiral, corte,
              lasca, fumaca, faisca, lodo, petala, risco):
        f()
    icones_tipo()
