#!/usr/bin/env python3
"""Os cinco prédios próprios do Reino de Ozne, em versão nítida: Guilda, Biblioteca, Santuário, Arena e Torre.

Cada prédio é montado por peças (parede, telhado, coluna, janela...). Toda peça ganha contorno escuro e joga sombra
no que está atrás; pedras e telhas são desenhadas uma a uma, com luz vinda da esquerda. Salva <nome>_hd.png (1 px da
arte = 1 px da tela) e <nome>.png (1/3 do tamanho, que diz ao jogo quanto espaço o prédio ocupa).
Uso: python ferramentas/gerar_predios_ozne.py [nome...]      Precisa de numpy e scipy.
"""
import math
import os
import random
import sys

try:
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter
    from scipy import ndimage as nd
except ImportError:
    sys.exit("Faltam numpy e scipy: python -m pip install numpy scipy")

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(RAIZ, "jogo", "arte", "mapa")
S = 4                       # desenha 4x maior e reduz no fim
TINTA = (38, 24, 30)


def hexa(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


class Rampa:
    """Do escuro ao claro; o tom (0 a 1) cai em degraus, para a cor ficar chapada como nas outras fachadas."""

    def __init__(self, *cores):
        self.c = [hexa(c) for c in cores]

    def __call__(self, t, degraus=9):
        t = round(min(1.0, max(0.0, t)) * degraus) / degraus * (len(self.c) - 1)
        i = min(int(t), len(self.c) - 2)
        return tuple(int(a + (b - a) * (t - i)) for a, b in zip(self.c[i], self.c[i + 1]))


LILAS = Rampa("#4a4258", "#776d86", "#a097a8", "#c6bdc6", "#e6ddd8")
AREIA = Rampa("#4e3a34", "#86694f", "#b8976b", "#dcc191", "#f4e3bb")
MARMORE = Rampa("#6d6a80", "#a3a0b0", "#cfcbd0", "#ece7e2", "#fffaf0")
BARRO = Rampa("#472e2a", "#7c5642", "#ab8059", "#d0a878", "#eccf9f")
NOITE = Rampa("#15101f", "#2b2238", "#43375a", "#5f5078", "#85729e")
AZUL = Rampa("#1a2350", "#2a3d80", "#3d5aa8", "#5a7cc8", "#8caee6")
TEAL = Rampa("#0f3a40", "#1a5c60", "#2a8480", "#48aea0", "#8fdcc6")
CORAL = Rampa("#6e2434", "#a43c48", "#d25c5e", "#ee8a7c", "#ffc0a6")
ROXO = Rampa("#22123c", "#3c2264", "#5a3790", "#7d55b8", "#ae8ade")
OURO = Rampa("#6a3f18", "#a8701f", "#dca23a", "#f7cf68", "#fff2b8")
MADEIRA = Rampa("#2e1a16", "#532f22", "#7d4c30", "#a56c40", "#cc955c")
FERRO = Rampa("#1c1a24", "#34323e", "#555362", "#80808e", "#b4b6c0")
REBOCO = Rampa("#8d7663", "#c0a688", "#e2cda8", "#f5e8cb", "#fff8e6")
VERDE = Rampa("#1c4a1e", "#2f7a2a", "#4ea238", "#7cc646", "#b8e86a")
VINHO = Rampa("#3e0f1c", "#6e1a28", "#a02a34", "#c94a46", "#ec8468")
CEU = Rampa("#1c3f74", "#2f6cab", "#4f9cd6", "#8accf0", "#dcf6ff")
AGUA = Rampa("#0e5260", "#1b8490", "#38b8b8", "#84e2d4", "#e2fff2")
LUZ = Rampa("#a8521a", "#e08c2c", "#fbbf4e", "#ffe28a", "#fffad0")
VIOLETA = Rampa("#4a1c84", "#7a36c4", "#ac66f0", "#d6a6ff", "#f8e8ff")
ROSA = Rampa("#8c1f4c", "#cc3c6c", "#f26c90", "#ffa4b6", "#ffe4e6")


# ------------------------------------------------------------------ mapeamentos (u, v) -> (x, y)

def reto(x0, y0, x1, y1):
    return lambda u, v: (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v)


def trapezio(xa0, xa1, ya, xb0, xb1, yb):
    """Cima (xa0..xa1, ya) e baixo (xb0..xb1, yb)."""
    return lambda u, v: ((xa0 + (xb0 - xa0) * v) * (1 - u) + (xa1 + (xb1 - xa1) * v) * u, ya + (yb - ya) * v)


def cilindro(cx, r0, y0, r1, y1, barriga=0.12):
    """Torre redonda: raio r0 em cima, r1 embaixo; `barriga` curva as fiadas para baixo."""
    def f(u, v):
        s = math.sin((u - 0.5) * math.pi)
        r = r0 + (r1 - r0) * v
        return cx + r * s, y0 + (y1 - y0) * v + r * barriga * math.cos((u - 0.5) * math.pi)
    return f


def cone(cx, y0, r, y1, barriga=0.16, curva=0.0):
    """Telhado de torre; `curva` > 0 abre a aba embaixo."""
    def f(u, v):
        s = math.sin((u - 0.5) * math.pi)
        rr = r * (v * (1 - curva) + curva * v ** 2.6) + 0.6
        return cx + rr * s, y0 + (y1 - y0) * v + rr * barriga * math.cos((u - 0.5) * math.pi)
    return f


def cupula(cx, y1, r, h, barriga=0.14):
    def f(u, v):
        a = v * math.pi / 2
        s = math.sin((u - 0.5) * math.pi)
        rr = r * math.sin(a) + 0.5
        return cx + rr * s, y1 - h * math.cos(a) + rr * barriga * math.cos((u - 0.5) * math.pi)
    return f


def luz_redonda(u, v=0):
    return 0.80 - 1.05 * (u - 0.30) ** 2 - (0.10 if u > 0.8 else 0)


def luz_plana(u, v=0):
    return 0.68


# ------------------------------------------------------------------ a obra

class Obra:
    def __init__(self, w, h, semente):
        self.w, self.h = w, h
        self.rgb = np.zeros((h * S, w * S, 3), np.float32)
        self.al = np.zeros((h * S, w * S), bool)
        self.r = random.Random(semente)

    def folha(self):
        im = Image.new("RGBA", (self.w * S, self.h * S), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def por(self, im, contorno=1.5, sombra=0.34, dx=3, dy=4, tinta=TINTA):
        """Cola a peça: sombra no que já existe, contorno em volta e a peça por cima."""
        cx = im.getchannel("A").getbbox()
        if not cx:
            return
        m = int((max(dx, dy) + contorno + 5) * S)
        x0, y0 = max(0, cx[0] - m), max(0, cx[1] - m)
        x1, y1 = min(self.w * S, cx[2] + m), min(self.h * S, cx[3] + m)
        p = np.array(im.crop((x0, y0, x1, y1)))
        a = p[..., 3] > 127
        rgb, al = self.rgb[y0:y1, x0:x1], self.al[y0:y1, x0:x1]
        if sombra:
            s = nd.shift(a.astype(np.float32), (dy * S, dx * S), order=0)
            s = nd.uniform_filter(s, int(2.0 * S)) * sombra
            rgb *= (1 - s[..., None] * np.array([1.0, 1.05, 0.8], np.float32))
        if contorno:
            borda = (nd.distance_transform_edt(~a) <= contorno * S) & ~a
            rgb[borda] = tinta
            al |= borda
        rgb[a] = p[a][:, :3]
        al |= a

    def recortar(self, im, mascara):
        im.putalpha(Image.fromarray(np.minimum(np.array(im.getchannel("A")), np.array(mascara))))
        return im

    def mascara(self, *polis):
        m = Image.new("L", (self.w * S, self.h * S), 0)
        d = ImageDraw.Draw(m)
        for p in polis:
            d.polygon([(x * S, y * S) for x, y in p], fill=255)
        return m

    def brilho(self, x, y, raio, cor, forca):
        """Luz de tocha, vitral ou cristal batendo no que está em volta."""
        yy, xx = np.mgrid[0:self.h * S, 0:self.w * S]
        d = np.hypot(xx / S - x, (yy / S - y)) / raio
        f = np.floor(np.clip(1 - d, 0, 1) * 5) / 5 * forca
        f = (f * self.al)[..., None].astype(np.float32)
        self.rgb = self.rgb + (255 - self.rgb) * f * (np.array(cor, np.float32) / 255)

    # ---- superfícies de peças pequenas

    def _quad(self, f, u0, v0, u1, v1, n=4):
        c = [f(u0 + (u1 - u0) * i / n, v0) for i in range(n + 1)]
        b = [f(u1 + (u0 - u1) * i / n, v1) for i in range(n + 1)]
        return c, b

    def pedras(self, f, linhas, colunas, rampa, luz=luz_plana, var=0.10, falha=0.0, junta=None, d=None, im=None, musgo=0.0):
        """Fiadas de blocos desencontrados. `falha`: parte dos blocos fica lisa, como reboco gasto."""
        if im is None:
            im, d = self.folha()
        r = self.r
        fundo = self._quad(f, 0, 0, 1, 1, 24)
        lados = [f(1, i / 12) for i in range(13)] + [f(0, 1 - i / 12) for i in range(13)]
        px = lambda ps: [(x * S, y * S) for x, y in ps]
        d.polygon(px(fundo[0] + lados[:13] + fundo[1] + lados[13:]), fill=rampa(luz(0.5) - 0.08))
        for i in range(24):   # fundo já com a luz da curva
            a, b = self._quad(f, i / 24, 0, (i + 1) / 24, 1)
            d.polygon(px(a + b), fill=rampa(luz((i + 0.5) / 24) - 0.05))
        for l in range(linhas):
            v0, v1 = l / linhas, (l + 1) / linhas
            u = -r.random() / colunas
            while u < 1:
                w = (0.72 + r.random() * 0.62) / colunas
                a0, a1 = max(0, u), min(1, u + w)
                u += w
                if a1 - a0 < 0.12 / colunas or r.random() < falha:
                    continue
                meio = (a0 + a1) / 2
                t = luz(meio, (v0 + v1) / 2) + r.uniform(-var, var) - 0.10 * max(0, v1 - 0.86) * 6
                c, b = self._quad(f, a0, v0, a1, v1)
                cor = rampa(t)
                if musgo and r.random() < musgo * (v1 ** 3):
                    cor = tuple(int(x * 0.72 + y * 0.28) for x, y in zip(cor, (96, 140, 74)))
                d.polygon(px(c + b), fill=cor)
                d.line(px(c + b + c[:1]), fill=junta or rampa(t - 0.30), width=S, joint="curve")
                g = lambda q, dy_, dx_=0.0: [(x + dx_, y + dy_) for x, y in q]
                d.line(px(g(c[:-1], 1.3, 1.0)), fill=rampa(t + 0.16), width=S)
                d.line(px(g(b[:-1], -1.3)), fill=rampa(t - 0.12), width=S)
                if r.random() < 0.14:   # lasca
                    x, y = f(a0 + (a1 - a0) * r.uniform(0.25, 0.7), v0 + (v1 - v0) * r.uniform(0.35, 0.65))
                    d.line(px([(x, y), (x + 2, y + 1.5), (x + 3, y + 1)]), fill=rampa(t - 0.24), width=S)
        return im

    def telhas(self, f, linhas, colunas, rampa, luz=luz_plana, var=0.09, bico=0.55):
        """Telhas da beirada para o alto: a de cima cobre a de baixo. A última linha passa da borda, recortada."""
        im, d = self.folha()
        px = lambda ps: [(x * S, y * S) for x, y in ps]
        r = self.r
        a, b = self._quad(f, 0, 0, 1, 1, 24)
        lados = [f(1, i / 16) for i in range(17)], [f(0, 1 - i / 16) for i in range(17)]
        d.polygon(px(a + lados[0] + b + lados[1]), fill=rampa(0.25))
        for l in range(linhas - 1, -1, -1):
            v0, v1 = l / linhas, (l + 1) / linhas
            n = colunas if isinstance(colunas, int) else max(2, int(colunas(v1)))
            des = (l % 2) * 0.5
            for k in range(-1, n + 1):
                a0, a1 = (k + des) / n, (k + 1 + des) / n
                if a1 <= 0.004 or a0 >= 0.996:
                    continue
                a0, a1 = max(0, a0), min(1, a1)
                m = (a0 + a1) / 2
                t = luz(m, v1) + r.uniform(-var, var) + (0.05 if r.random() < 0.1 else 0)
                desce = bico / linhas * r.uniform(0.25, 0.5)
                w = a1 - a0
                p = [f(a0, v0), f(m, v0), f(a1, v0), f(a1, v1), f(a1 - w * 0.16, v1 + desce * 0.75), f(m, v1 + desce),
                     f(a0 + w * 0.16, v1 + desce * 0.75), f(a0, v1)]
                d.polygon(px(p), fill=rampa(t))
                d.line(px(p[3:]), fill=rampa(t - 0.42), width=int(1.3 * S), joint="curve")
                d.line(px([p[2], p[3]]), fill=rampa(t - 0.34), width=S)
                d.line(px([p[7], p[0]]), fill=rampa(t - 0.34), width=S)
                q = [f(a0 + w * 0.24, v1 + desce * 0.1), f(m, v1 + desce * 0.42)]
                d.line(px(q), fill=rampa(t + 0.17), width=S)
            c, _ = self._quad(f, 0, v0, 1, v0, 20)     # sombra da fiada de cima
            if l:
                d.line(px([(x, y + 1) for x, y in c]), fill=rampa(0.18), width=S)
        return im

    # ---- peças prontas

    def barra(self, x0, y0, x1, y1, rampa, contorno=1.3, sombra=0.3, t=0.66, pontas=0):
        im, d = self.folha()
        p = [(x0, y0), (x1, y0), (x1 - pontas, y1), (x0 + pontas, y1)]
        d.polygon([(x * S, y * S) for x, y in p], fill=rampa(t))
        d.rectangle([x0 * S, y0 * S, x1 * S - 1, (y0 + max(1, (y1 - y0) * 0.25)) * S - 1], fill=rampa(t + 0.22))
        d.rectangle([(x0 + pontas) * S, (y1 - max(1, (y1 - y0) * 0.25)) * S, (x1 - pontas) * S - 1, y1 * S - 1], fill=rampa(t - 0.24))
        self.por(im, contorno, sombra)

    def poste(self, x0, y0, x1, y1, rampa, contorno=1.3, sombra=0.3, t=0.66):
        """Barra em pé: luz na esquerda, sombra na direita."""
        im, d = self.folha()
        w = x1 - x0
        d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=rampa(t))
        d.rectangle([x0 * S, y0 * S, (x0 + w * 0.25) * S - 1, y1 * S - 1], fill=rampa(t + 0.2))
        d.rectangle([(x1 - w * 0.3) * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=rampa(t - 0.22))
        self.por(im, contorno, sombra)

    def viga(self, x0, y0, x1, y1, larg, rampa=MADEIRA, contorno=1.0, sombra=0.25):
        im, d = self.folha()
        a = math.atan2(y1 - y0, x1 - x0)
        nx, ny = -math.sin(a) * larg / 2, math.cos(a) * larg / 2
        q = lambda k0, k1: [((x + nx * k) * S, (y + ny * k) * S) for x, y, k in ((x0, y0, k0), (x1, y1, k0), (x1, y1, k1), (x0, y0, k1))]
        d.polygon(q(-1, 1), fill=rampa(0.5))
        d.polygon(q(-1, -0.45), fill=rampa(0.72))
        d.polygon(q(0.5, 1), fill=rampa(0.32))
        self.por(im, contorno, sombra, 2, 2)

    def bola(self, x, y, r, rampa, contorno=1.2, sombra=0.25):
        im, d = self.folha()
        for k, t, o in ((1, 0.45, 0), (0.8, 0.66, 0.14), (0.42, 0.9, 0.34)):
            c = r * k
            d.ellipse([(x - o * r - c) * S, (y - o * r - c) * S, (x - o * r + c) * S, (y - o * r + c) * S], fill=rampa(t))
        self.por(im, contorno, sombra)

    def agulha(self, x, y, h, rampa=OURO, r=3.0):
        """Remate dourado no alto do telhado (y = base)."""
        im, d = self.folha()
        d.polygon([(x * S, (y - h) * S), ((x + r * 0.7) * S, y * S), ((x - r * 0.7) * S, y * S)], fill=rampa(0.6))
        d.polygon([(x * S, (y - h) * S), (x * S, y * S), ((x - r * 0.7) * S, y * S)], fill=rampa(0.9))
        self.por(im, 1.1, 0)
        self.bola(x, y - 1, r, rampa, 1.1, 0)

    def arco_pts(self, cx, y0, w, y1, bicudo=0.0, n=18):
        """Contorno de vão em arco: topo em y0, base em y1. `bicudo` > 0 dá ponta gótica."""
        r = w / 2
        h = r * (1 + bicudo)
        p = []
        for i in range(n + 1):
            a = math.pi - math.pi * i / n
            x, y = math.cos(a), math.sin(a)
            if bicudo:
                y = (1 - abs(x) ** 1.55) ** 0.80
            p.append((cx + r * x, y0 + h - h * y))
        return p + [(cx + r, y1), (cx - r, y1)]

    def _enche(self, d, pts, cor):
        d.polygon([(x * S, y * S) for x, y in pts], fill=cor)

    def janela(self, cx, y0, w, y1, vidro=LUZ, moldura=LILAS, bicudo=0.35, borda=3, peitoril=True, estilo="losango"):
        if moldura:
            im, d = self.folha()
            self._enche(d, self.arco_pts(cx, y0 - borda, w + borda * 2, y1 + 1, bicudo), moldura(0.80))
            self.por(im, 1.2, 0.3, 2, 2)
        im, d = self.folha()
        p = self.arco_pts(cx, y0, w, y1, bicudo)
        self._enche(d, p, vidro(0.55))
        m = im.getchannel("A")
        h = y1 - y0
        for i in range(10):       # vidro mais claro no meio
            k = 1 - i / 10
            d.ellipse([(cx - w * 0.6 * k) * S, (y0 + h * (0.62 - 0.55 * k)) * S, (cx + w * 0.6 * k) * S, (y0 + h * (0.62 + 0.45 * k)) * S], fill=vidro(0.50 + 0.045 * i))
        fio = vidro(0.12)
        if estilo == "losango":
            passo = max(5, w / 3)
            k = -h
            while k < h + w:
                d.line([((cx - w / 2 + k) * S, y0 * S), ((cx - w / 2 + k - h * 0.7) * S, y1 * S)], fill=vidro(0.32), width=S)
                d.line([((cx + w / 2 - k) * S, y0 * S), ((cx + w / 2 - k + h * 0.7) * S, y1 * S)], fill=vidro(0.32), width=S)
                k += passo
        else:
            for k in range(1, int(h / 8) + 1):
                d.line([((cx - w) * S, (y1 - k * 8) * S), ((cx + w) * S, (y1 - k * 8) * S)], fill=vidro(0.25), width=S)
        d.line([(cx * S, y0 * S), (cx * S, y1 * S)], fill=fio, width=int(1.4 * S))
        d.line([((cx - w) * S, (y0 + h * 0.45) * S), ((cx + w) * S, (y0 + h * 0.45) * S)], fill=fio, width=int(1.2 * S))
        self.recortar(im, m)
        self.por(im, 1.2, 0)
        if peitoril and moldura:
            self.barra(cx - w / 2 - borda - 1.5, y1 + 1, cx + w / 2 + borda + 1.5, y1 + 4.5, moldura, 1.1, 0.35)

    def arco_pedras(self, cx, y0, w, y1, esp, rampa, n=11, bicudo=0.0, pes=4):
        """Moldura de aduelas em volta de uma porta."""
        im, d = self.folha()
        fora = self.arco_pts(cx, y0 - esp, w + esp * 2, y1, bicudo, n * 2)[:-2]
        den = self.arco_pts(cx, y0, w, y1, bicudo, n * 2)[:-2]
        for i in range(n):
            q = fora[i * 2:i * 2 + 3] + den[i * 2:i * 2 + 3][::-1]
            t = 0.80 - 0.26 * i / n + self.r.uniform(-0.05, 0.05) + (0.12 if i == n // 2 else 0)
            self._enche(d, q, rampa(t))
            d.line([(x * S, y * S) for x, y in q + q[:1]], fill=rampa(t - 0.36), width=S)
            d.line([(x * S, (y + 1.2) * S) for x, y in q[:3]], fill=rampa(t + 0.18), width=S)
        base = fora[0][1]
        for lado in (0, 1):
            x0 = cx - w / 2 - esp if not lado else cx + w / 2
            for k in range(pes):
                a, b = base + (y1 - base) * k / pes, base + (y1 - base) * (k + 1) / pes
                s = 1.2 if k % 2 else 0
                xa, xb = (x0 - s, x0 + esp) if not lado else (x0, x0 + esp + s)
                t = (0.80 if not lado else 0.56) + self.r.uniform(-0.06, 0.06)
                d.rectangle([xa * S, a * S, xb * S, b * S], fill=rampa(t), outline=rampa(t - 0.36), width=S)
                d.line([((xa + 1) * S, (a + 1.3) * S), ((xb - 1) * S, (a + 1.3) * S)], fill=rampa(t + 0.18), width=S)
        self.por(im, 1.4, 0.35)

    def porta(self, cx, y0, w, y1, rampa, ferragem=FERRO, bicudo=0.0, argola=OURO, duas=True):
        im, d = self.folha()
        self._enche(d, self.arco_pts(cx, y0, w, y1, bicudo), rampa(0.5))
        m = im.getchannel("A")
        n = max(4, int(w / 7))
        for i in range(n):
            a, b = cx - w / 2 + w * i / n, cx - w / 2 + w * (i + 1) / n
            t = 0.56 - 0.12 * i / n + self.r.uniform(-0.07, 0.07)
            d.rectangle([a * S, y0 * S, b * S, y1 * S], fill=rampa(t))
            d.line([(a * S, y0 * S), (a * S, y1 * S)], fill=rampa(t - 0.3), width=S)
            d.line([((a + 1.2) * S, y0 * S), ((a + 1.2) * S, y1 * S)], fill=rampa(t + 0.14), width=S)
        for v in (0.40, 0.78):
            y = y0 + (y1 - y0) * v
            d.rectangle([(cx - w) * S, (y - 2) * S, (cx + w) * S, (y + 2) * S], fill=ferragem(0.5))
            d.line([((cx - w) * S, (y - 1.5) * S), ((cx + w) * S, (y - 1.5) * S)], fill=ferragem(0.85), width=S)
            d.line([((cx - w) * S, (y + 2.4) * S), ((cx + w) * S, (y + 2.4) * S)], fill=rampa(0.05), width=S)
            x = cx - w / 2 + 3.5
            while x < cx + w / 2 - 2:
                d.ellipse([(x - 0.9) * S, (y - 0.9) * S, (x + 0.9) * S, (y + 0.9) * S], fill=ferragem(1.0))
                x += 6
        # sombra do arco no alto da porta
        d.polygon([(x * S, y * S) for x, y in self.arco_pts(cx, y0, w, y0 + w * 0.5, bicudo)[:-2] + self.arco_pts(cx, y0 + 4, w - 4, y0 + w * 0.5, bicudo)[:-2][::-1]], fill=rampa(0.12))
        if duas:
            d.line([(cx * S, y0 * S), (cx * S, y1 * S)], fill=rampa(0.0), width=int(1.8 * S))
        self.recortar(im, m)
        self.por(im, 1.3, 0)
        for x in ((cx - 5.5, cx + 5.5) if duas else (cx + w * 0.3,)):
            im, d = self.folha()
            y = y0 + (y1 - y0) * 0.60
            d.ellipse([(x - 2.4) * S, (y - 2.4) * S, (x + 2.4) * S, (y + 2.4) * S], outline=argola(0.8), width=int(1.3 * S))
            self.por(im, 0.7, 0.3, 1, 1)

    def degraus(self, cx, y0, w, y1, n, rampa, abre=5):
        h = (y1 - y0) / n
        for i in range(n):
            x = w / 2 + abre * i
            im, d = self.folha()
            d.rectangle([(cx - x) * S, (y0 + h * i) * S, (cx + x) * S, (y0 + h * (i + 1)) * S], fill=rampa(0.52))
            d.rectangle([(cx - x) * S, (y0 + h * i) * S, (cx + x) * S, (y0 + h * (i + 0.5)) * S], fill=rampa(0.86))
            k = cx - x + self.r.uniform(8, 20)
            while k < cx + x - 4:
                d.line([(k * S, (y0 + h * (i + 0.5)) * S), (k * S, (y0 + h * (i + 1)) * S)], fill=rampa(0.3), width=S)
                k += self.r.uniform(14, 26)
            self.por(im, 1.1, 0.25, 1, 2)

    def coluna(self, cx, y0, w, y1, rampa, capitel=None):
        im, d = self.folha()
        n = 6
        for i in range(n):
            a, b = cx - w / 2 + w * i / n, cx - w / 2 + w * (i + 1) / n
            t = 0.35 + luz_redonda((i + 0.5) / n) * 0.62
            d.rectangle([a * S, y0 * S, b * S - 1, y1 * S], fill=rampa(t))
            d.line([(a * S, y0 * S), (a * S, y1 * S)], fill=rampa(t - 0.15), width=S)
        self.por(im, 1.4, 0.4, 5, 3)
        c = capitel or rampa
        self.barra(cx - w * 0.78, y0 - 1, cx + w * 0.78, y0 + 3.5, c, 1.2, 0.35, 0.72)
        self.barra(cx - w * 0.62, y0 + 4.5, cx + w * 0.62, y0 + 7, c, 1.0, 0.3, 0.72)
        self.barra(cx - w * 0.62, y1 - 6, cx + w * 0.62, y1 - 3.5, c, 1.0, 0.3, 0.72)
        self.barra(cx - w * 0.80, y1 - 3, cx + w * 0.80, y1 + 2, c, 1.2, 0.3, 0.70)

    def estandarte(self, cx, y0, w, h, rampa, simbolo="estrela", pontas=2):
        im, d = self.folha()
        x0, x1 = cx - w / 2, cx + w / 2
        yb = y0 + h
        p = [(x0, y0), (x1, y0), (x1, yb - w * 0.42), (cx, yb), (x0, yb - w * 0.42)] if pontas == 1 else \
            [(x0, y0), (x1, y0), (x1, yb), (cx, yb - w * 0.42), (x0, yb)]
        self._enche(d, p, OURO(0.7))
        c = lambda k: [(cx + (x - cx) * (1 - k * 2 / w), y + (0 if y == y0 else -k * 1.35)) for x, y in p]
        self._enche(d, c(1.8), rampa(0.58))
        q = c(1.8)
        self._enche(d, [(cx + w * 0.12, y0), q[1], q[2], (cx + w * 0.12, q[3][1])], rampa(0.42))
        d.rectangle([(x0 + 1.8) * S, y0 * S, (x1 - 1.8) * S, (y0 + 3) * S], fill=rampa(0.2))
        self.por(im, 1.2, 0.4, 3, 3)
        self.barra(x0 - 3, y0 - 3, x1 + 3, y0 - 0.2, OURO, 1.1, 0.3)
        self.simbolo(simbolo, cx, y0 + h * 0.42, w * 0.30)

    def simbolo(self, nome, x, y, r, rampa=OURO, contorno=0.0, sombra=0.0):
        im, d = self.folha()
        P = lambda ps, c: d.polygon([((x + a * r) * S, (y + b * r) * S) for a, b in ps], fill=c)
        if nome == "estrela":
            pts = [(math.sin(i * math.pi / 4) * (1.15 if i % 2 == 0 else 0.42), -math.cos(i * math.pi / 4) * (1.15 if i % 2 == 0 else 0.42)) for i in range(8)]
            P(pts, rampa(0.72))
            for i in (0, 2, 4, 6):
                P([(0, 0), pts[i], pts[(i + 7) % 8]], rampa(0.98))
        elif nome == "espadas":
            for s in (-1, 1):
                P([(-1.0 * s, -1.05), (-0.78 * s, -1.05), (0.62 * s, 0.48), (0.46 * s, 0.62), (-1.0 * s, -0.82)], rampa(0.95 if s > 0 else 0.75))
                P([(0.20 * s, 0.62), (0.68 * s, 0.14), (0.80 * s, 0.26), (0.32 * s, 0.74)], OURO(0.7))
                P([(0.58 * s, 0.56), (0.68 * s, 0.46), (1.02 * s, 0.86), (0.90 * s, 0.98)], MADEIRA(0.6))
        elif nome == "livro":
            for s in (-1, 1):
                P([(0, -0.42), (0.35 * s, -0.66), (1.15 * s, -0.56), (1.15 * s, 0.50), (0.35 * s, 0.42), (0, 0.66)], MARMORE(0.95 if s < 0 else 0.78))
                for k in range(3):
                    d.line([((x + 0.25 * s * r) * S, (y + (-0.28 + k * 0.26) * r) * S), ((x + 0.95 * s * r) * S, (y + (-0.32 + k * 0.26) * r) * S)], fill=AREIA(0.35), width=S)
            P([(-1.25, 0.46), (-0.35, 0.52), (0, 0.76), (0.35, 0.52), (1.25, 0.46), (1.25, 0.66), (0.35, 0.72), (0, 0.98), (-0.35, 0.72), (-1.25, 0.66)], rampa(0.7))
        elif nome == "coracao":
            pts = []
            for i in range(40):
                a = i / 40 * 2 * math.pi
                pts.append((math.sin(a) ** 3 * 1.0, -(13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 16.5))
            P(pts, ROSA(0.52))
            P([(0, -0.30), (-0.50, -0.70), (-0.90, -0.38), (-0.72, 0.10), (-0.30, 0.06)], ROSA(0.78))
            P([(0, -0.30), (0.52, -0.70), (0.90, -0.36), (0.40, -0.02)], ROSA(0.62))
            P([(-0.72, -0.44), (-0.46, -0.58), (-0.36, -0.40), (-0.62, -0.20)], ROSA(1.0))
            P([(0, 1.02), (0.70, 0.16), (0.30, 0.10)], ROSA(0.30))
        elif nome == "lua":
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=rampa(0.8))
            a = np.array(im)
            yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            a[np.hypot(xx / S - (x + r * 0.45), yy / S - (y - r * 0.12)) < r * 0.80, 3] = 0
            im = Image.fromarray(a)
        self.por(im, contorno, sombra, 2, 2)

    def tocha(self, x, y):
        self.brilho(x, y - 5, 24, (255, 168, 76), 0.42)
        self.poste(x - 1.6, y + 2, x + 1.6, y + 14, FERRO, 1.0, 0.3)
        self.barra(x - 4, y - 1, x + 4, y + 3, FERRO, 1.0, 0.3, 0.6, 1.5)
        im, d = self.folha()
        for k, c in ((1, "#e0621e"), (0.72, "#fbb03a"), (0.40, "#fff0a8")):
            d.polygon([((x + a * 4.2 * k) * S, (y - 1 + b * 13 * k) * S) for a, b in
                       ((-0.9, -0.1), (-1, -0.36), (-0.45, -0.62), (-0.1, -1.05), (0.25, -0.7), (0.8, -0.55), (1, -0.25), (0.7, 0))], fill=hexa(c))
        self.por(im, 0.8, 0, tinta=(120, 44, 18))

    def lampiao(self, x, y, vidro=LUZ):
        """Lampião pendurado: y é o gancho."""
        self.brilho(x, y + 9, 20, vidro.c[2], 0.35)
        self.poste(x - 0.6, y, x + 0.6, y + 4, FERRO, 0.7, 0)
        im, d = self.folha()
        d.rectangle([(x - 3) * S, (y + 6) * S, (x + 3) * S, (y + 13) * S], fill=vidro(0.7))
        d.rectangle([(x - 1.4) * S, (y + 7) * S, (x + 1.4) * S, (y + 12) * S], fill=vidro(1.0))
        self.por(im, 1.0, 0.3, 2, 2)
        self.barra(x - 4, y + 4, x + 4, y + 6, FERRO, 0.9, 0)
        self.barra(x - 3.6, y + 13, x + 3.6, y + 14.6, FERRO, 0.9, 0)

    def hera(self, pontos, raio=5, rampa=VERDE, flor=None):
        """Folhagem em tufos ao longo de um caminho [(x, y), ...]."""
        im, d = self.folha()
        r = self.r
        for (xa, ya), (xb, yb) in zip(pontos, pontos[1:]):
            n = max(3, int(math.hypot(xb - xa, yb - ya) * 1.5))
            for i in range(n):
                k = i / n
                x, y = xa + (xb - xa) * k + r.gauss(0, raio * 0.5), ya + (yb - ya) * k + r.gauss(0, raio * 0.5)
                q = r.uniform(1.7, 3.0)
                t = r.choice((0.3, 0.45, 0.6, 0.75)) + (0.1 if x < xa else -0.05)
                d.ellipse([(x - q) * S, (y - q * 0.8) * S, (x + q) * S, (y + q * 0.8) * S], fill=rampa(t))
        if flor:
            for (xa, ya), (xb, yb) in zip(pontos, pontos[1:]):
                for i in range(max(2, int(math.hypot(xb - xa, yb - ya) / 5))):
                    k = r.random()
                    x, y = xa + (xb - xa) * k + r.gauss(0, raio * 0.4), ya + (yb - ya) * k + r.gauss(0, raio * 0.4)
                    d.ellipse([(x - 1.5) * S, (y - 1.5) * S, (x + 1.5) * S, (y + 1.5) * S], fill=flor(r.uniform(0.6, 0.95)))
        self.por(im, 0.8, 0.35, 2, 3, (22, 58, 26))

    def floreira(self, x0, x1, y, flor):
        self.barra(x0, y, x1, y + 6, MADEIRA, 1.1, 0.35, 0.6, 1.5)
        self.hera([(x0 + 2, y - 2), (x1 - 2, y - 2)], 3, VERDE, flor)

    def bandeira(self, x, y0, y1, rampa, lado=1, comp=22):
        self.poste(x - 0.9, y0, x + 0.9, y1, MADEIRA, 0.9, 0)
        self.bola(x, y0 - 1, 1.8, OURO, 0.9, 0)
        im, d = self.folha()
        cima = [(x + lado * (1 + comp * k / 8), y0 + 2 + math.sin(k * 0.9) * 1.8 + k * 0.35) for k in range(9)]
        baixo = [(x + lado * (1 + comp * k / 8), y0 + 14 + math.sin(k * 0.9) * 1.8 - k * 0.9) for k in range(9)]
        for k in range(8):
            self._enche(d, [cima[k], cima[k + 1], baixo[k + 1], baixo[k]], rampa((0.62, 0.74, 0.62, 0.46)[k // 2 % 4]))
        self.por(im, 1.0, 0)

    def cristal(self, x, y, r, rampa, h=1.5):
        im, d = self.folha()
        P = lambda ps, t: self._enche(d, [(x + a * r, y + b * r * h) for a, b in ps], rampa(t))
        P([(0, -1), (0.72, -0.3), (0.72, 0.35), (0, 1), (-0.72, 0.35), (-0.72, -0.3)], 0.5)
        P([(0, -1), (-0.72, -0.3), (-0.22, -0.15)], 0.95)
        P([(-0.72, -0.3), (-0.22, -0.15), (-0.22, 0.45), (-0.72, 0.35)], 0.74)
        P([(0, -1), (0.72, -0.3), (0.30, -0.15), (-0.22, -0.15)], 0.82)
        P([(0.72, -0.3), (0.30, -0.15), (0.30, 0.45), (0.72, 0.35)], 0.34)
        P([(0.30, 0.45), (0.72, 0.35), (0, 1)], 0.22)
        self.por(im, 1.1, 0.2)

    # ---- fim

    def salvar(self, nome, cores=120):
        a = self.al.astype(np.float32)
        def reduz(m):
            h, w = m.shape[0] // S, m.shape[1] // S
            return m.reshape(h, S, w, S, *m.shape[2:]).mean((1, 3))
        al = reduz(a)
        rgb = reduz(self.rgb * a[..., None]) / np.maximum(al, 1e-3)[..., None]
        im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(0.8, 70, 0))
        fora = al < 0.5
        x = np.array(im)
        x[fora] = TINTA
        im = Image.fromarray(x).quantize(cores, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        hd = Image.fromarray(np.dstack([np.array(im), np.where(fora, 0, 255).astype(np.uint8)]), "RGBA")
        hd.save(os.path.join(A, nome + "_hd.png"), optimize=True)
        p = np.array(hd.resize((self.w // 3, self.h // 3), Image.BOX))
        p[..., 3] = np.where(p[..., 3] > 127, 255, 0)
        Image.fromarray(p, "RGBA").save(os.path.join(A, nome + ".png"), optimize=True)
        print("ok", nome, hd.size)


# ------------------------------------------------------------------ os prédios

def torre_redonda(o, cx, r, y0, y1, pedra, telha, topo, aba=9, linhas=None, fiadas=None):
    im = o.pedras(cilindro(cx, r, y0, r + 1.5, y1, 0.0), fiadas or int((y1 - y0) / 11), 6, pedra, luz_redonda, 0.07, 0.25, musgo=0.5)
    o.por(im, 1.5, 0.4, 5, 3)
    im = o.pedras(cilindro(cx, r + 4, y0 - 2, r + 4, y0 + 9, 0.10), 1, 8, pedra, lambda u, v=0: luz_redonda(u) + 0.08, 0.05)
    o.por(im, 1.4, 0.45, 2, 5)
    f = cone(cx, topo, r + aba, y0 + 1, 0.15, 0.35)
    im = o.telhas(f, linhas or int((y0 - topo) / 9), 9, telha, lambda u, v=0: luz_redonda(u) - 0.10)
    o.por(im, 1.6, 0.5, 2, 6)
    o.agulha(cx, topo + 3, 14)


def salao_guilda():
    o = Obra(384, 336, 11)
    # chaminés atrás do telhado
    for x in (112, 262):
        o.por(o.pedras(reto(x, 62, x + 18, 120), 6, 2, LILAS, lambda u, v=0: 0.62 - 0.3 * u), 1.5, 0)
        o.barra(x - 3, 58, x + 21, 64, LILAS, 1.4, 0.4, 0.7)
    # corpo: térreo de pedra, andar de cima em enxaimel
    o.por(o.pedras(reto(48, 236, 336, 331), 8, 18, LILAS, lambda u, v=0: 0.70 - 0.10 * u, 0.07, 0.30, musgo=0.6))
    im, d = o.folha()
    d.rectangle([50 * S, 184 * S, 334 * S, 236 * S], fill=REBOCO(0.70))
    d.rectangle([50 * S, 184 * S, 334 * S, 200 * S], fill=REBOCO(0.34))
    o.por(im, 1.4, 0.3)
    for x in (54, 80, 108, 136, 248, 276, 304, 330):
        o.viga(x, 186, x, 234, 6)
    for a, b in ((54, 80), (304, 330)):
        o.viga(a + 3, 232, b - 3, 200, 4.5)
    o.barra(46, 231, 338, 239, MADEIRA, 1.4, 0.45, 0.62)
    for x in (94, 122, 262, 290):
        o.janela(x, 202, 15, 226, LUZ, None, 0.0)
        o.viga(x - 9.5, 228.5, x + 9.5, 228.5, 3.5)
    # telhado
    im = o.telhas(trapezio(66, 318, 96, 36, 348, 190), 11, 30, AZUL, lambda u, v=0: 0.60 - 0.14 * u + 0.06 * v)
    o.por(im, 1.7, 0.55, 2, 8)
    o.barra(62, 91, 322, 98, OURO, 1.4, 0.4)
    for x in (66, 318):
        o.agulha(x, 93, 13)
    # águas-furtadas
    for x in (98, 286):
        im, d = o.folha()
        o._enche(d, [(x - 13, 152), (x, 132), (x + 13, 152), (x + 13, 172), (x - 13, 172)], REBOCO(0.62))
        o.por(im, 1.3, 0.45, 5, 4)
        o.janela(x, 149, 11, 168, LUZ, None, 0.0)
        for s in (-1, 1):
            o.viga(x + s * 19, 157, x, 128, 6, AZUL, 1.2, 0.4)
        o.agulha(x, 129, 8, OURO, 2.2)
    # janelas do térreo
    for x in (84, 114, 270, 300):
        o.janela(x, 256, 17, 296, LUZ, LILAS)
    # frontão central
    o.por(o.pedras(reto(122, 176, 262, 332), 13, 9, LILAS, lambda u, v=0: 0.80 - 0.14 * u, 0.06, 0.32, musgo=0.4), 1.6, 0.5, 6, 3)
    im, d = o.folha()
    o._enche(d, [(192, 84), (268, 180), (116, 180)], REBOCO(0.78))
    o._enche(d, [(192, 84), (268, 180), (246, 180), (188, 100)], REBOCO(0.55))
    o.por(im, 1.5, 0.45, 5, 4)
    o.viga(192, 96, 192, 178, 6)
    for s in (-1, 1):
        o.viga(192 + s * 30, 176, 192 + s * 30, 134, 5)
        o.viga(192 + s * 56, 176, 192 + s * 31, 150, 4.5)
    o.barra(114, 174, 270, 183, MADEIRA, 1.4, 0.5, 0.64)
    # telhado do frontão: duas águas grossas de telha
    for s in (-1, 1):
        f = (lambda s: lambda u, v: (192 + s * (u * 92) * 1.0, 62 + u * 116 + (v - 0.0) * 22))(s)
        im = o.telhas(f, 2, 15, AZUL, lambda u, v=0, s=s: 0.74 if s < 0 else 0.46)
        o.por(im, 1.6, 0.5, 3, 6)
        o.viga(192, 62, 192 + s * 93, 179, 4.5, OURO, 1.2, 0.2)
    o.agulha(192, 64, 26, OURO, 4.5)
    # brasão
    im, d = o.folha()
    esc = lambda k: [(192 + a * 21 * k, 146 + b * 24 * k) for a, b in ((-1, -0.85), (-0.5, -0.92), (0, -1.05), (0.5, -0.92), (1, -0.85), (0.98, 0.1), (0.62, 0.68), (0, 1.12), (-0.62, 0.68), (-0.98, 0.1))]
    o._enche(d, esc(1), OURO(0.72))
    o._enche(d, esc(0.82), ROXO(0.62))
    o._enche(d, [p for p in esc(0.82) if p[0] >= 192], ROXO(0.44))
    o.por(im, 1.5, 0.5, 3, 4)
    o.simbolo("espadas", 192, 148, 14, FERRO)
    o.simbolo("estrela", 192, 141, 7)
    # porta
    o.arco_pedras(192, 232, 62, 322, 11, LILAS, 13, 0, 5)
    o.porta(192, 232, 62, 322, ROXO)
    o.simbolo("estrela", 192, 225, 5, OURO, 0.8)
    for s in (-1, 1):
        o.estandarte(192 + s * 57, 196, 20, 60, ROXO)
        o.tocha(192 + s * 57, 276)
    o.degraus(192, 320, 74, 335, 3, LILAS, 7)
    # torres
    for cx in (32, 352):
        torre_redonda(o, cx, 23, 146, 332, LILAS, AZUL, 34)
        o.janela(cx, 176, 13, 204, LUZ, LILAS)
        o.janela(cx, 246, 13, 276, LUZ, LILAS)
        o.estandarte(cx, 214, 15, 26, ROXO, pontas=1)
    o.hera([(60, 332), (62, 300), (57, 262), (64, 236)], 5)
    o.hera([(326, 332), (322, 306), (329, 284)], 5)
    # vida da taverna: barris e caixote
    for x in (268, 289):
        im = o.pedras(cilindro(x, 8.5, 306, 8.5, 331, 0.1), 1, 6, MADEIRA, luz_redonda, 0.05)
        o.por(im, 1.3, 0.4, 3, 2)
        im, d = o.folha()
        d.ellipse([(x - 8) * S, 304 * S, (x + 8) * S, 309 * S], fill=MADEIRA(0.86))
        o.por(im, 1.0, 0)
        for y in (313, 325):
            o.barra(x - 8.7, y, x + 8.7, y + 2.2, FERRO, 0.6, 0)
    o.salvar("salao_guilda")


def biblioteca():
    o = Obra(288, 288, 23)
    # corpo
    o.por(o.pedras(reto(14, 146, 274, 282), 11, 15, AREIA, lambda u, v=0: 0.72 - 0.12 * u, 0.06, 0.35, musgo=0.5))
    # cúpula do observatório
    o.por(o.pedras(cilindro(144, 50, 70, 52, 108, 0.05), 3, 10, AREIA, luz_redonda, 0.06), 1.5, 0)
    for k in (-0.62, -0.22, 0.22, 0.62):
        o.janela(144 + 50 * k, 78, 9 if abs(k) < 0.5 else 7, 94, CEU, None, 0.0)
    f = cupula(144, 68, 56, 54, 0.08)
    im, d = o.folha()
    n = 12
    for i in range(n):
        for j in range(8):
            c, b = o._quad(f, i / n, j / 8, (i + 1) / n, (j + 1) / 8)
            t = luz_redonda((i + 0.5) / n) - 0.06 + (0.10 if j < 3 and i < 6 else 0) - 0.04 * (j % 2)
            d.polygon([(x * S, y * S) for x, y in c + b], fill=TEAL(t))
    for i in range(n + 1):
        d.line([tuple(k * S for k in f(i / n, j / 12)) for j in range(13)], fill=TEAL(0.14), width=int(1.4 * S))
        d.line([(f(i / n, j / 12)[0] * S + 1.4 * S, f(i / n, j / 12)[1] * S) for j in range(13)], fill=TEAL(luz_redonda(i / n) + 0.12), width=S)
    # fenda aberta para o céu
    fd = [f(0.56 + 0.13 * s, v / 10) for s, vs in ((0, range(1, 11)), (1, range(10, 0, -1))) for v in vs]
    d.polygon([(x * S, y * S) for x, y in fd], fill=hexa("#141c38"))
    for x, y in ((156, 30), (162, 44), (169, 36), (168, 56)):
        d.ellipse([(x - 0.8) * S, (y - 0.8) * S, (x + 0.8) * S, (y + 0.8) * S], fill=(230, 240, 255))
    o.por(im, 1.6, 0.4)
    o.barra(86, 66, 202, 73, OURO, 1.3, 0.4)
    # luneta de latão
    im, d = o.folha()
    ang = math.radians(-38)
    def lun(a, b, w0, w1, cor):
        ca, sa = math.cos(ang), math.sin(ang)
        p = [(158 + a * ca - w * sa, 48 + a * sa + w * ca) for a, w in ((a, -w0), (b, -w1), (b, w1), (a, w0))]
        o._enche(d, p, cor)
    lun(-8, 28, 6, 6, OURO(0.55)); lun(-8, 28, -5.5, -5.5, OURO(0.9)); lun(28, 56, 7.5, 7.5, OURO(0.62))
    ca, sa = math.cos(ang), math.sin(ang)
    for a, b in ((-8, 28), (28, 56)):
        for w, c in ((-3, OURO(0.95)), (4, OURO(0.28))):
            d.line([((158 + k * ca - w * sa) * S, (48 + k * sa + w * ca) * S) for k in (a + 1, b - 1)], fill=c, width=int(2.4 * S))
    lun(24, 29, 9, 9, OURO(0.35)); lun(53, 59, 9.5, 9.5, OURO(0.78)); lun(59, 61, 7.5, 7.5, CEU(0.9))
    o.por(im, 1.5, 0.45, 4, 5)
    o.agulha(144, 15, 12, OURO, 3)
    # telhado
    im = o.telhas(trapezio(30, 258, 98, 4, 284, 156), 7, 26, TEAL, lambda u, v=0: 0.60 - 0.12 * u + 0.05 * v)
    o.por(im, 1.7, 0.55, 2, 8)
    o.barra(27, 94, 261, 100, OURO, 1.3, 0.4)
    # cunhais
    for x in (14, 262):
        for k in range(9):
            y = 164 + k * 13
            o.barra(x - (2 if k % 2 else 0), y, x + 12 + (2 if k % 2 == 0 else 0), y + 12, AREIA, 1.0, 0.25, 0.80)
    # janelas altas com vitral
    for x in (44, 244):
        o.janela(x, 184, 24, 244, CEU, AREIA, 0.45, 4)
        for y, r in ((196, 5.5),):
            o.bola(x, y, r, OURO, 1.0, 0)
            o.simbolo("estrela", x, y, 4, MARMORE)
        o.floreira(x - 15, x + 15, 252, ROSA)
    # pórtico: porta ao fundo, colunas e frontão
    im, d = o.folha()
    d.rectangle([76 * S, 184 * S, 212 * S, 268 * S], fill=AREIA(0.42))
    d.rectangle([76 * S, 184 * S, 212 * S, 200 * S], fill=AREIA(0.22))
    o.por(im, 1.4, 0.3)
    o.arco_pedras(144, 206, 48, 268, 8, AREIA, 11, 0, 4)
    o.porta(144, 206, 48, 268, TEAL)
    for x in (100, 188):
        o.janela(x, 208, 13, 246, LUZ, AREIA, 0.35, 2.5)
    o.degraus(144, 266, 146, 286, 4, MARMORE, 4)
    for x in (80, 112, 176, 208):
        o.coluna(x, 190, 12, 264, MARMORE)
    o.barra(66, 180, 222, 190, MARMORE, 1.5, 0.5, 0.74)
    im, d = o.folha()
    o._enche(d, [(144, 128), (226, 178), (62, 178)], MARMORE(0.80))
    o._enche(d, [(144, 137), (206, 175), (82, 175)], AREIA(0.50))
    o._enche(d, [(144, 137), (206, 175), (198, 175), (140, 141), (90, 172), (82, 175)], AREIA(0.26))
    o.por(im, 1.6, 0.5, 3, 5)
    for s in (-1, 1):
        o.viga(144, 128, 144 + s * 84, 179, 5, MARMORE, 1.2, 0.3)
        o.agulha(144 + s * 80, 176, 11, OURO, 3)
    o.agulha(144, 127, 13, OURO, 3.5)
    o.simbolo("livro", 144, 160, 15, OURO, 1.2, 0.3)
    for x in (96, 192):
        o.lampiao(x, 191)
    o.hera([(18, 282), (20, 256), (15, 226), (21, 200), (18, 176)], 5)
    # pilha de livros na escada
    for i, (r_, w) in enumerate(((VINHO, 18), (AZUL, 15), (OURO, 13))):
        o.barra(238 - w / 2 + i, 277 - i * 5, 238 + w / 2 + i, 281.5 - i * 5, r_, 1.0, 0.3)
    o.salvar("biblioteca")


def santuario():
    o = Obra(288, 264, 31)
    o.por(o.pedras(reto(18, 150, 270, 258), 9, 15, MARMORE, lambda u, v=0: 0.80 - 0.13 * u, 0.05, 0.45, musgo=0.3))
    im = o.telhas(trapezio(40, 248, 98, 6, 282, 162), 8, 27, CORAL, lambda u, v=0: 0.62 - 0.13 * u + 0.05 * v)
    o.por(im, 1.7, 0.5, 2, 8)
    o.barra(37, 94, 251, 100, OURO, 1.3, 0.4)
    # torreão com o cristal da cura
    o.por(o.pedras(cilindro(144, 31, 60, 33, 112, 0.05), 4, 7, MARMORE, luz_redonda, 0.05, 0.3), 1.5, 0.4)
    for k, w in ((-0.66, 7), (0, 13), (0.66, 7)):
        o.janela(144 + 31 * k, 72, w, 96, AGUA, None, 0.2)
    im = o.telhas(cone(144, 14, 43, 61, 0.14, 0.4), 6, 11, CORAL, lambda u, v=0: luz_redonda(u) - 0.08)
    o.por(im, 1.6, 0.5, 2, 6)
    o.agulha(144, 17, 4, OURO, 4)
    o.cristal(144, 8, 5, AGUA, 1.4)
    # pilastras e janelas
    for x in (24, 86, 202, 264):
        o.coluna(x, 168, 9, 254, MARMORE, OURO)
    for x in (55, 233):
        o.janela(x, 184, 26, 226, AGUA, MARMORE, 0.2, 4)
        o.floreira(x - 17, x + 17, 232, ROSA)
    # corpo central com o medalhão
    o.por(o.pedras(reto(100, 140, 188, 259), 10, 6, MARMORE, lambda u, v=0: 0.92 - 0.14 * u, 0.04, 0.45), 1.6, 0.5, 6, 3)
    im, d = o.folha()
    o._enche(d, [(144, 92), (194, 148), (94, 148)], MARMORE(0.86))
    o.por(im, 1.5, 0.4)
    for s in (-1, 1):
        f = (lambda s: lambda u, v: (144 + s * u * 60, 84 + u * 66 + v * 17))(s)
        im = o.telhas(f, 2, 10, CORAL, lambda u, v=0, s=s: 0.76 if s < 0 else 0.50)
        o.por(im, 1.6, 0.45, 3, 5)
        o.viga(144, 84, 144 + s * 61, 151, 4, OURO, 1.1, 0.2)
    o.brilho(144, 145, 34, (255, 176, 190), 0.25)
    o.bola(144, 145, 21, OURO, 1.5, 0.4)
    im, d = o.folha()
    d.ellipse([127 * S, 128 * S, 161 * S, 162 * S], fill=MARMORE(1.0))
    d.chord([127 * S, 128 * S, 161 * S, 162 * S], -20, 110, fill=MARMORE(0.72))
    o.por(im, 1.1, 0)
    o.simbolo("coracao", 144, 145, 12, OURO, 1.0)
    # porta de vidro d'água
    o.brilho(144, 216, 60, (120, 240, 220), 0.22)
    o.arco_pedras(144, 180, 52, 252, 9, MARMORE, 11, 0, 4)
    o.janela(144, 180, 52, 252, AGUA, None, 0.0, estilo="losango")
    im, d = o.folha()
    d.line([(144 * S, 180 * S), (144 * S, 252 * S)], fill=OURO(0.75), width=int(3.4 * S))
    o.por(im, 1.0, 0)
    for s in (-1, 1):
        o.bola(144 + s * 7, 222, 2.3, OURO, 0.9, 0.3)
        o.lampiao(144 + s * 37, 188, AGUA)
    o.degraus(144, 250, 66, 263, 3, MARMORE, 7)
    # bicas de água curativa nos dois lados
    for x in (55, 233):
        o.por(o.pedras(cilindro(x, 14, 250, 11, 262, 0.10), 1, 5, MARMORE, luz_redonda, 0.04), 1.3, 0.4)
        im, d = o.folha()
        d.ellipse([(x - 13) * S, 246.5 * S, (x + 13) * S, 253.5 * S], fill=AGUA(0.6))
        d.ellipse([(x - 8) * S, 248 * S, (x + 3) * S, 251 * S], fill=AGUA(0.95))
        o.por(im, 1.0, 0)
    o.hera([(262, 258), (268, 232), (263, 206), (268, 180), (256, 166)], 5, VERDE, ROSA)
    o.hera([(24, 258), (21, 240), (26, 222)], 4.5, VERDE, ROSA)
    o.salvar("santuario")


def arena():
    o = Obra(480, 336, 47)
    CX, CY, RX, RY = 240, 134, 232, 58
    borda = lambda t: math.sqrt(max(0, 1 - t * t))
    # bandeiras do fundo
    for x, c, l in ((96, VINHO, 1), (168, AZUL, 1), (312, AZUL, -1), (384, VINHO, -1)):
        t = (x - CX) / RX
        o.bandeira(x, 26 + abs(x - 240) * 0.10, CY - RY * borda(t) + 4, c, l, 26)
    # arquibancada e areia
    im, d = o.folha()
    E = lambda rx, ry, cy, cor: d.ellipse([(CX - rx) * S, (cy - ry) * S, (CX + rx) * S, (cy + ry) * S], fill=cor)
    E(RX, RY, CY, BARRO(0.66))
    niveis = 7
    gente = []
    for i in range(niveis):
        k = i / niveis
        rx, ry, cy = RX - 10 - 88 * k, RY - 5 - 26 * k, CY + 1 + 12 * k
        E(rx, ry, cy, BARRO(0.20)); E(rx - 1.5, ry - 1.4, cy + 1.2, BARRO(0.52 - 0.035 * i)); E(rx - 8, ry - 3.0, cy + 2.6, BARRO(0.40 - 0.03 * i))
        n = int(rx / 3.4)
        for j in range(n):
            a = math.pi * (1.02 + 0.96 * j / n)
            if o.r.random() < 0.74:
                gente.append((CX + (rx - 5) * math.cos(a), cy + (ry - 1.2) * math.sin(a), i))
    for x, y, i in gente:
        roupa = o.r.choice((AZUL, VINHO, VERDE, ROXO, OURO, REBOCO, TEAL))(o.r.uniform(0.4, 0.75))
        pele = o.r.choice(("#f0c49a", "#c98d5e", "#8a5a3c", "#5e3c2a"))
        d.ellipse([(x - 2.0) * S, (y - 1.4) * S, (x + 2.0) * S, (y + 3.2) * S], fill=roupa)
        d.ellipse([(x - 1.4) * S, (y - 4.2) * S, (x + 1.4) * S, (y - 1.2) * S], fill=hexa(pele))
    E(134, 27, CY + 15, BARRO(0.10)); E(131, 25, CY + 17, AREIA(0.72)); E(118, 20, CY + 19, AREIA(0.86)); E(112, 18, CY + 20, AREIA(0.80))
    for rx, ry in ((40, 7.5),):
        d.ellipse([(CX - rx) * S, (CY + 20 - ry) * S, (CX + rx) * S, (CY + 20 + ry) * S], outline=MARMORE(0.95), width=int(1.6 * S))
    d.line([(CX * S, (CY + 3) * S), (CX * S, (CY + 38) * S)], fill=MARMORE(0.95), width=int(1.6 * S))
    o.por(im, 1.6, 0)
    # beirada de pedra, metade do fundo
    fundo = lambda u, v: (CX - (RX - 10 * v) * math.cos(u * math.pi), CY - (RY - 6 * v) * math.sin(u * math.pi))
    o.por(o.pedras(fundo, 1, 34, BARRO, lambda u, v=0: 0.86 - 0.22 * u, 0.05), 1.4, 0.5, 2, 5)
    # muralha da frente
    cimo = lambda t: CY + RY * borda(t)
    base = lambda t: 330 - 34 * (1 - borda(t))
    def muro(va, vb):
        def f(u, v):
            t = math.sin((u - 0.5) * math.pi)
            k = va + (vb - va) * v
            return CX + RX * t, cimo(t) * (1 - k) + base(t) * k
        return f
    lz = lambda u, v=0: 0.36 + 0.46 * luz_redonda(u)
    o.por(o.pedras(muro(0, 1), 14, 38, BARRO, lz, 0.05, 0.30, musgo=0.5), 1.7, 0)
    # duas ordens de arcos
    def arcos(va, vb, n, larg, dentro, menos=()):
        for i in range(n):
            if i in menos:      # aqui vai um estandarte
                continue
            u = (i + 0.5) / n
            t = math.sin((u - 0.5) * math.pi)
            if abs(CX + RX * t - 240) < 74 and vb > 0.6 or abs(CX + RX * t - 240) < 64:
                continue
            esc = max(0.16, math.cos((u - 0.5) * math.pi))
            y0, y1 = cimo(t) * (1 - va) + base(t) * va, cimo(t) * (1 - vb) + base(t) * vb
            w = larg * esc
            x = CX + RX * t
            im, d = o.folha()
            o._enche(d, o.arco_pts(x, y0 - 4, w + 7 * esc + 1, y1, 0.0 if w > 12 else 0.6), BARRO(lz(u) + 0.24))
            o.por(im, 1.2, 0.3, 2, 2)
            im, d = o.folha()
            p = o.arco_pts(x, y0, w, y1, 0.0 if w > 12 else 0.6)
            o._enche(d, p, hexa("#3a2024"))
            m = im.getchannel("A")
            d.rectangle([(x - w / 2) * S, y0 * S, (x - w / 2 + w * 0.28) * S, y1 * S], fill=hexa("#1e1018"))
            if dentro:
                d.ellipse([(x - w * 0.35) * S, (y1 - (y1 - y0) * 0.55) * S, (x + w * 0.75) * S, (y1 + 14) * S], fill=hexa("#7c3a22"))
                d.ellipse([(x - w * 0.10) * S, (y1 - (y1 - y0) * 0.30) * S, (x + w * 0.60) * S, (y1 + 10) * S], fill=hexa("#c46a2c"))
            o.recortar(im, m)
            o.por(im, 1.1, 0)
    arcos(0.16, 0.38, 19, 21, False, (4, 6, 12, 14))
    arcos(0.55, 0.90, 15, 28, True)
    # cornijas
    for va, vb, tt in ((-0.02, 0.07, 0.30), (0.43, 0.485, 0.24), (0.94, 1.0, 0.14)):
        o.por(o.pedras(muro(va, vb), 1, 30, BARRO, lambda u, v=0, k=tt: lz(u) + k, 0.04), 1.3, 0.5, 1, 5)
    # estandartes entre os arcos
    for i, c in ((4, VINHO), (6, AZUL), (12, AZUL), (14, VINHO)):
        t = math.sin(((i + 0.5) / 19 - 0.5) * math.pi)
        o.estandarte(CX + RX * t, cimo(t) + 16, 17 if i in (6, 12) else 14, 42, c, "estrela")
    # portão entre duas torres
    for s in (-1, 1):
        x = 240 + s * 52
        o.por(o.pedras(reto(x - 19, 150, x + 19, 332), 14, 3, BARRO, lambda u, v=0: 0.84 - 0.30 * u, 0.05, 0.15, musgo=0.4), 1.7, 0.5, 6, 3)
        o.barra(x - 23, 144, x + 23, 154, BARRO, 1.5, 0.5, 0.74)
        for k in (-1, 0, 1):
            o.barra(x + k * 16 - 6, 131, x + k * 16 + 6, 145, BARRO, 1.4, 0.3, 0.72)
        o.estandarte(x, 170, 24, 74, VINHO, "estrela")
        o.tocha(x, 268)
        o.bandeira(x, 96, 134, VINHO, s, 24)
    o.por(o.pedras(reto(210, 176, 270, 332), 11, 4, BARRO, lambda u, v=0: 0.70, 0.05, 0.2), 1.5, 0.3)
    o.barra(206, 170, 274, 180, BARRO, 1.5, 0.5, 0.78)
    im, d = o.folha()
    o._enche(d, [(240, 142), (276, 172), (204, 172)], BARRO(0.82))
    o._enche(d, [(240, 150), (262, 169), (218, 169)], VINHO(0.46))
    o.por(im, 1.5, 0.4)
    o.agulha(240, 143, 12, OURO, 3.4)
    o.bola(240, 204, 17, OURO, 1.4, 0.4)
    o.bola(240, 204, 13, VINHO, 1.0, 0)
    o.simbolo("espadas", 240, 205, 11, MARMORE, 0.6)
    o.arco_pedras(240, 240, 48, 326, 8, BARRO, 11, 0, 5)
    o.porta(240, 240, 48, 326, VINHO)
    o.degraus(240, 324, 60, 335, 2, BARRO, 7)
    o.salvar("arena")


def torre_ozne():
    o = Obra(192, 384, 59)
    CX = 96
    lz = lambda u, v=0: 0.10 + 0.72 * luz_redonda(u)
    # contrafortes e rochas da base
    for s in (-1, 1):
        im, d = o.folha()
        o._enche(d, [(CX + s * 40, 268), (CX + s * 50, 276), (CX + s * 64, 372), (CX + s * 34, 372)], NOITE(0.58 if s < 0 else 0.34))
        o._enche(d, [(CX + s * 50, 276), (CX + s * 64, 372), (CX + s * 57, 372)], NOITE(0.72 if s < 0 else 0.24))
        o.por(im, 1.5, 0)
    # torrinha pendurada
    o.por(o.pedras(cilindro(146, 15, 204, 15, 248, 0.08), 5, 5, NOITE, lz, 0.06, 0.1), 1.5, 0)
    im = o.pedras(cilindro(146, 15, 248, 3, 272, 0.10), 3, 4, NOITE, lambda u, v=0: lz(u) - 0.12, 0.05)
    o.por(im, 1.4, 0)
    o.por(o.telhas(cone(146, 156, 22, 205, 0.15, 0.4), 6, 7, ROXO, lambda u, v=0: luz_redonda(u) - 0.14), 1.5, 0.45)
    o.agulha(146, 159, 13, OURO, 2.6)
    # corpo
    o.por(o.pedras(cilindro(CX, 37, 176, 47, 372, 0.06), 19, 8, NOITE, lz, 0.07, 0.08, musgo=0.25), 1.7, 0.5, 5, 3)
    for y, r in ((258, 42.5),):
        o.por(o.pedras(cilindro(CX, r + 2, y, r + 2, y + 7, 0.06), 1, 10, NOITE, lambda u, v=0: lz(u) + 0.14, 0.04), 1.3, 0.5, 1, 5)
    # runas subindo em espiral
    r = random.Random(5)
    glifos = (((0, -1), (0, 1)), ((-.7, -1), (.7, 0), (-.7, 1)), ((-.7, 1), (0, -1), (.7, 1)), ((-.7, -.8), (.7, -.8), (0, 1), (-.7, -.8)), ((-.7, 0), (0, -1), (.7, 0), (0, 1), (-.7, 0)))
    for i in range(11):
        u = 0.16 + 0.68 * ((i * 0.19) % 1.0)
        v = 0.94 - i * 0.082
        if 0.62 < v and 0.28 < u < 0.72:
            continue
        x, y = cilindro(CX, 37, 176, 47, 372, 0.06)(u, v)
        g = glifos[r.randrange(len(glifos))]
        esc = math.cos((u - 0.5) * math.pi)
        o.brilho(x, y, 12, (180, 90, 255), 0.40)
        im, d = o.folha()
        d.line([((x + a * 4.6 * esc) * S, (y + b * 6.5) * S) for a, b in g], fill=VIOLETA(0.86), width=int(2.3 * S), joint="curve")
        o.por(im, 0.8, 0, tinta=(74, 28, 132))
    for u, y in ((0.50, 212), (0.30, 280)):
        x = CX + 41 * math.sin((u - 0.5) * math.pi)
        o.brilho(x, y + 12, 26, (170, 90, 255), 0.35)
        o.janela(x, y, 13, y + 28, VIOLETA, NOITE, 0.7, 3)
    # aposento do alto, sobre mísulas
    im = o.pedras(cilindro(CX, 54, 170, 38, 190, 0.10), 2, 9, NOITE, lambda u, v=0: lz(u) - 0.10, 0.04)
    o.por(im, 1.5, 0.5, 2, 6)
    o.por(o.pedras(cilindro(CX, 53, 118, 53, 168, 0.06), 5, 10, NOITE, lz, 0.06, 0.08), 1.7, 0.5, 2, 5)
    for u, w in ((0.14, 7), (0.32, 12), (0.5, 15), (0.68, 12), (0.86, 7)):
        x = CX + 53 * math.sin((u - 0.5) * math.pi)
        o.janela(x, 127, w, 156, VIOLETA, None, 0.7)
    o.brilho(CX, 142, 58, (170, 90, 255), 0.20)
    o.por(o.pedras(cilindro(CX, 57, 164, 57, 171, 0.06), 1, 12, OURO, lambda u, v=0: luz_redonda(u) - 0.08, 0.04), 1.3, 0.5, 1, 5)
    # telhado e lua
    f = cone(CX, 32, 70, 119, 0.13, 0.42)
    o.por(o.telhas(f, 11, 13, ROXO, lambda u, v=0: luz_redonda(u) - 0.12), 1.7, 0.55, 2, 7)
    im, d = o.folha()       # janelinha no telhado
    o._enche(d, [(84, 100), (84, 88), (96, 74), (108, 88), (108, 100)], NOITE(0.62))
    o.por(im, 1.3, 0.45)
    o.janela(96, 84, 10, 98, VIOLETA, None, 0.6)
    for s in (-1, 1):
        o.viga(96 + s * 16, 92, 96, 71, 5, ROXO, 1.2, 0.35)
    o.agulha(CX, 36, 10, OURO, 3.4)
    o.simbolo("lua", CX, 14, 12, OURO, 1.4)
    o.cristal(CX + 4, 13, 3.6, VIOLETA, 1.5)
    # porta
    o.brilho(CX, 340, 40, (255, 190, 90), 0.20)
    o.arco_pedras(CX, 312, 34, 368, 8, OURO, 9, 0.5, 4)
    o.porta(CX, 312, 34, 368, ROXO, FERRO, 0.5, OURO, False)
    o.simbolo("lua", CX, 332, 5.5, OURO, 0.6)
    for s in (-1, 1):
        o.lampiao(CX + s * 33, 318, VIOLETA)
    o.degraus(CX, 366, 48, 383, 3, NOITE, 8)
    # pedras e cristais na base
    for x, y, q, h in ((34, 368, 8, 1.7), (24, 374, 5, 1.5), (160, 370, 7, 1.8), (170, 375, 4.5, 1.5)):
        o.brilho(x, y - 4, 20, (170, 90, 255), 0.30)
        o.cristal(x, y - 3, q, VIOLETA, h)
    o.salvar("torre_ozne")


TODOS = {"salao_guilda": salao_guilda, "biblioteca": biblioteca, "santuario": santuario, "arena": arena, "torre_ozne": torre_ozne}

if __name__ == "__main__":
    for n in sys.argv[1:] or TODOS:
        TODOS[n]()
