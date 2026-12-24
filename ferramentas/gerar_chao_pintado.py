#!/usr/bin/env python3
"""Pinta o chão de cada reino como uma imagem só (nada de quadradinho repetido).

O chão montado tile a tile deixava áreas enormes de uma cor só e bordas em degrau. Aqui o mapa inteiro é
pintado de uma vez, na mesma resolução da arte (16 px por tile): manchas de tom na grama, trilhas e margens
arredondadas, água com profundidade, calçamento próprio em cada cidade, sombra embaixo de prédios e árvores.

Saída em jogo/arte/mapa/chao/:
  <mapa>.png         o chão parado
  <mapa>_agua.png    só o que se mexe na água (brilhos e espuma), 4 quadros numa folha 2x2
  <mapa>_mini.png    1 px por tile, para o minimapa
  indice.json        a impressão digital da grade; se o mapa mudar e o chão não, o jogo volta a montar por tiles

    python3 ferramentas/gerar_chao_pintado.py            todos (4 ao mesmo tempo)
    python3 ferramentas/gerar_chao_pintado.py reino_fogo um só
Precisa de numpy e scipy. `misticos mapas` já chama este programa depois de regerar os mapas.
"""
import hashlib
import json
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

try:
    import numpy as np
    from PIL import Image
    from scipy import ndimage as nd
    from scipy.spatial import cKDTree
except ImportError:
    sys.exit("Faltam numpy e scipy: python -m pip install numpy scipy\nSem o chão pintado o jogo usa os tiles antigos nos mapas que mudaram.")

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_chao_reinos as gcr  # noqa: E402
import gerar_pixelart as gp  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPAS = os.path.join(RAIZ, "jogo", "data", "mapas")
SAIDA = os.path.join(RAIZ, "jogo", "arte", "mapa", "chao")
T = 16
CHAO = set(".,\"=:g~_^#")
ARVORES = "TPY"
PORTAS = "Ddmuzjaix2"

# rua: "terra" (trilha batida) ou "pedras" (paralelepípedo); praca: o desenho do calçamento
ESTILO = {
    "": {"rua": "terra", "praca": "corrida", "musgo": 0.5, "pocas": 3},
    "fogo": {"rua": "pedras", "praca": "hexa", "musgo": 0.0, "pocas": 0},
    "agua": {"rua": "pedras", "praca": "ondas", "musgo": 0.0, "pocas": 4},
    "floresta": {"rua": "terra", "praca": "irregular", "musgo": 1.0, "pocas": 2},
    "pantano": {"rua": "terra", "praca": "irregular", "musgo": 0.9, "pocas": 9},
    "vento": {"rua": "terra", "praca": "espinha", "musgo": 0.2, "pocas": 0},
    "pedra": {"rua": "pedras", "praca": "lajes", "musgo": 0.0, "pocas": 0},
    "neve": {"rua": "pedras", "praca": "quadra", "musgo": 0.0, "pocas": 0},
    "ermo": {"rua": "pedras", "praca": "irregular", "musgo": 0.6, "pocas": 5},
}
# centro do medalhão da praça, em tiles (nos reinos é o cruzamento da avenida com a praça)
MEDALHAO = {"reino_inicial": (51.0, 47.0), "ermo_umbra": (36.0, 20.5)}
ACENTO = {"": (150, 110, 220), "fogo": (240, 112, 40), "agua": (32, 132, 176), "floresta": (74, 150, 70),
          "pantano": (134, 92, 190), "vento": (226, 176, 64), "pedra": (196, 142, 70), "neve": (96, 160, 220), "ermo": (84, 214, 190)}


# ------------------------------------------------------------------ ajudantes
def mist(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def semente(s):
    n = 0
    for c in s:
        n = (n * 131 + ord(c)) % 1000003
    return n


def chao_de(m, x, y):
    """Que chão pintar embaixo de cada tile. Quase a regra de Mapa.chao_de, mas uma placa ou árvore encostada
    na praça não puxa o piso para baixo dela (deixava dentes no meio-fio)."""
    g = m["grade"]
    t = g[y][x]
    if t in CHAO or t == "-":
        return t
    if t in (m.get("sobre_agua") or ""):
        return "~"
    if t in "12":
        return "g"
    if t in "34":
        return ":"
    viz = [g[yy][xx] for xx, yy in ((x, y - 1), (x, y + 1), (x - 1, y), (x + 1, y)) if 0 <= xx < m["largura"] and 0 <= yy < m["altura"]]
    viz = [":" if v == "-" else v for v in viz]
    if viz.count(":") >= 2:
        return ":"
    if "g" in viz:
        return "g"
    if viz.count("=") >= 2 or ("=" in viz and t in PORTAS):
        return "="
    return "."


class Pintura:
    def __init__(self, mid):
        self.mid = mid
        self.m = json.load(open(os.path.join(MAPAS, mid + ".json"), encoding="utf-8"))
        self.w, self.h = self.m["largura"], self.m["altura"]
        self.W, self.H = self.w * T, self.h * T
        self.tema = self.m.get("tema") or ""
        self.est = ESTILO[self.tema]
        p = {k: getattr(gp, k) for k in ("GRAMA", "ALTA", "AREIA", "AGUA", "PEDRA", "ROCHA", "FLORES", "MADEIRA")}
        p.update(gcr.PALETAS.get(self.tema, {}))
        self.p = p
        self.sem = semente(mid)
        self.r = np.random.default_rng(self.sem)
        self.im = np.zeros((self.H, self.W, 3), np.uint8)
        self.tipo = np.array([[chao_de(self.m, x, y) for x in range(self.w)] for y in range(self.h)])
        self.letra = np.array([list(l) for l in self.m["grade"]])
        self.yy, self.xx = np.mgrid[0:self.H, 0:self.W]
        self.livre = np.ones((self.H, self.W), bool)  # onde ainda é grama (para os enfeites)

    # ---- campos
    def ruido(self, k, escalas):
        r = np.random.default_rng(self.sem * 7 + k)
        t = np.zeros((self.H, self.W))
        for s, peso in escalas:
            q = max(1, int(s // 4))  # borrão grande é calculado em resolução menor (muito mais rápido)
            hh, ww = self.H // q + 2, self.W // q + 2
            n = nd.gaussian_filter(r.standard_normal((hh, ww)), s / q)
            n = n / n.std()
            if q > 1:
                n = nd.zoom(n, q, order=1)
            t += peso * n[:self.H, :self.W]
        return (t - t.mean()) / t.std()

    def tiles(self, letras, fonte=None):
        return np.isin(self.tipo if fonte is None else fonte, list(letras))

    def macia(self, mt, sigma=4.0, onda=0.10, k=11, corte=0.5):
        """Máscara de tiles -> máscara de pixels com cantos arredondados e beira irregular."""
        g = nd.gaussian_filter(np.kron(mt.astype(float), np.ones((T, T))), sigma, mode="nearest")
        return g + onda * self.ruido(k, [(2.2, 1.0), (6, 0.8)]) > corte

    def cor(self, mask, c):
        self.im[mask] = c

    def escurecer(self, mask, f=0.72):
        a = self.im[mask].astype(float)
        self.im[mask] = np.clip(a * f + np.array([10, 6, 26]) * (1 - f), 0, 255).astype(np.uint8)

    def carimbar(self, desenho, cores, x, y, mask=None):
        """Desenho em texto (cada letra é uma cor, ponto é vazio) com o canto de cima em (x, y)."""
        for j, linha in enumerate(desenho):
            for i, c in enumerate(linha):
                if c == ".":
                    continue
                px, py = x + i, y + j
                if 0 <= px < self.W and 0 <= py < self.H and (mask is None or mask[py, px]):
                    self.im[py, px] = cores[c]

    def sortear(self, mask, por_tile, k, campo=None):
        """Pontos soltos dentro da máscara; `campo` faz os pontos se juntarem em grupos."""
        r = np.random.default_rng(self.sem * 13 + k)
        prob = np.where(mask, por_tile / 256.0, 0.0)
        if campo is not None:
            prob = prob * np.clip(0.35 + campo, 0.0, 3.0)
        ys, xs = np.nonzero(r.random(mask.shape) < prob)
        ordem = np.argsort(ys, kind="stable")
        return list(zip(xs[ordem].tolist(), ys[ordem].tolist())), r

    def voronoi(self, mask, passo, tremor, k, estica=1.0, hexa=False):
        """Pedras irregulares: para cada pixel, o número da pedra e se ele é a junta entre duas."""
        r = np.random.default_rng(self.sem * 17 + k)
        gy = np.arange(-1, self.H / passo + 2)
        gx = np.arange(-1, self.W / (passo * estica) + 2)
        X, Y = np.meshgrid(gx, gy)
        X = X + (Y % 2) * 0.5
        if not hexa:
            X = X + r.uniform(-tremor, tremor, X.shape)
            Y = Y + r.uniform(-tremor, tremor, Y.shape)
        pts = np.stack([X.ravel() * passo, Y.ravel() * passo * (0.8660254 if hexa else 1.0)], 1)
        ys, xs = np.nonzero(mask)
        d, i = cKDTree(pts).query(np.stack([xs / estica, ys], 1), k=2)
        ids = np.zeros(mask.shape, int)
        junta = np.zeros(mask.shape, bool)
        ids[ys, xs] = i[:, 0]
        junta[ys, xs] = (d[:, 1] - d[:, 0]) < 1.15
        return ids, junta, r.random(len(pts))

    def pedras(self, mask, ids, junta, sorte, tons, cor_junta, relevo=True):
        """Pinta pedras: um tom por pedra, junta escura, luz em cima e sombra embaixo de cada uma."""
        s = sorte[ids % len(sorte)]
        n = len(tons)
        for k, c in enumerate(tons):
            self.cor(mask & ~junta & (s >= k / n) & (s < (k + 1) / n), c)
        self.cor(mask & junta, cor_junta)
        if relevo:
            cheia = mask & ~junta
            acima = cheia & ~np.roll(cheia, 1, 0)
            abaixo = cheia & ~np.roll(cheia, -1, 0)
            a = self.im[acima].astype(float)
            self.im[acima] = np.clip(a + (255 - a) * 0.28, 0, 255).astype(np.uint8)
            self.im[abaixo] = (self.im[abaixo] * 0.88).astype(np.uint8)

    # ---- camadas
    def grama(self):
        G = self.p["GRAMA"]
        campo = self.ruido(1, [(46, 1.0), (18, 0.65), (6, 0.3), (2, 0.16)])
        self.im[:] = G[2]
        self.cor(campo > 0.55, mist(G[2], G[3], 0.22))
        self.cor(campo > 1.35, mist(G[2], G[3], 0.42))
        self.cor(campo < -0.5, mist(G[2], G[1], 0.34))
        self.cor(campo < -1.3, mist(G[2], G[1], 0.68))
        # chão de mata: mais escuro e com folhas caídas embaixo das árvores
        mata = self.macia(self.tiles(ARVORES, self.letra), 7.0, 0.13, 21, 0.44)
        self.cor(mata, mist(G[1], G[2], 0.25))
        dentro = nd.binary_erosion(mata, iterations=5)
        self.cor(dentro & (campo < 0.3), G[1])
        self.mata = mata
        r = np.random.default_rng(self.sem + 5)
        s = r.random((self.H, self.W))
        self.cor(s < 0.016, G[1])
        self.cor((s > 0.991) & ~mata, G[3])
        self.cor((s > 0.985) & mata, mist(G[1], self.p["AREIA"][1], 0.55))
        self.campo = campo

    def tufos(self):
        """Capim baixo em tufos, juntos em grupos; onde a mancha é clara há mais luz."""
        G = self.p["GRAMA"]
        cores = {"a": G[1], "b": G[3], "c": mist(G[1], G[0], 0.6), "d": mist(G[2], G[3], 0.5)}
        formas = [["b...b", "a.b.a", ".aaa.", "..c.."], ["b.b", "aba", ".c."], [".b..", "ba.b", ".aa.", ".c.."],
                  ["b..b..b", "ab.a.ba", ".aacaa."], ["d.", "ad", ".a"]]
        grupos = self.ruido(3, [(14, 1.0), (5, 0.5)])
        livre = nd.binary_erosion(self.livre, iterations=3)
        pts, r = self.sortear(livre, 1.15, 31, grupos)
        for x, y in pts:
            self.carimbar(formas[r.integers(len(formas))], cores, x - 2, y - 3, livre)

    def flores(self):
        F, G = self.p["FLORES"], self.p["GRAMA"]
        mt = self.tiles(",")
        zona = self.macia(mt, 5.0, 0.12, 41, 0.42) & self.livre
        # canteiro: a grama clareia um pouco e as flores vêm em grupos da mesma cor
        self.cor(zona & (self.campo > -0.4), mist(G[2], G[3], 0.3))
        tipo_cor = self.ruido(42, [(20, 1.0)])
        formas = [([".f.", "fmf", ".f.", ".h."], 0.45), (["ff", "ff", "h."], 0.25), ([".f.", "fff", ".h.", "hh."], 0.3)]
        folha = mist(G[1], G[0], 0.5)
        if self.tema == "neve":
            folha = mist(G[1], self.p["ALTA"][1], 0.5)
        esparsas = self.livre & ~self.mata & (self.ruido(43, [(9, 1.0)]) > 1.5)
        for mask, dens, k in ((zona, 4.4, 44), (esparsas, 2.6, 45)):
            pts, r = self.sortear(nd.binary_erosion(mask, iterations=2), dens, k)
            for x, y in pts:
                q = int((tipo_cor[y, x] + 2.2) / 4.4 * len(F)) + int(r.random() < 0.22)
                c = F[max(0, min(len(F) - 1, q)) % len(F)]
                desenho = formas[r.choice(3, p=[f[1] for f in formas])][0]
                self.carimbar(desenho, {"f": c, "m": (252, 232, 130) if sum(c) > 300 else (255, 244, 190), "h": folha}, x - 1, y - 2, self.livre)

    def mato_alto(self):
        """O mato onde moram as criaturas: moita fechada, com a beira solta e sombra na frente."""
        A = self.p["ALTA"]
        mt = self.tiles("\"")
        if not mt.any():
            return
        zona = self.macia(mt, 3.6, 0.09, 51) & ~self.ocupado
        self.escurecer(np.roll(zona, 3, 0) & ~zona & self.livre, 0.7)
        self.cor(zona, A[1])
        r = np.random.default_rng(self.sem + 51)
        self.cor(zona & (r.random(zona.shape) < 0.05), A[0])
        luz = self.ruido(52, [(20, 1.0), (7, 0.5)])
        alt = [mist(A[2], A[1], 0.35), A[2], mist(A[2], A[3], 0.35)]
        ponta = [A[2], A[3], mist(A[3], (255, 255, 255), 0.12)]
        for y0 in range(2, self.H + 6, 4):
            x = int(r.integers(-3, 1))
            yb0 = y0
            while x < self.W:
                yb = yb0 + int(r.integers(-1, 2))
                larg = int(r.integers(5, 7))
                cx, cy = x + larg // 2, min(self.H - 1, yb)
                if 0 <= cx < self.W and cy >= 0 and zona[cy, cx]:
                    alto = int(r.integers(5, 8))
                    inc = int(r.integers(-1, 2))
                    n = 0 if luz[cy, cx] < -0.7 else (2 if luz[cy, cx] > 0.9 else 1)
                    meio = (larg - 1) / 2.0
                    for i in range(larg):
                        hh = max(1, round(alto - abs(i - meio) * 1.9))
                        for k in range(hh):
                            c = ponta[n] if k >= hh - 1 and i <= meio else (alt[n] if i <= meio else A[0] if i > meio + 0.6 else A[1])
                            px, py = x + i + round(inc * k / 3.0), yb - k
                            if 0 <= px < self.W and 0 <= py < self.H:
                                self.im[py, px] = c
                x += larg - 1 + int(r.integers(0, 3))
        self.livre &= ~nd.binary_dilation(zona, iterations=2)

    def beira(self, zona, escura, clara):
        """Risco escuro onde a trilha encontra a grama de cima e claro onde encontra a de baixo."""
        cima = zona & ~np.roll(zona, 1, 0)
        baixo = zona & ~np.roll(zona, -1, 0)
        lado = zona & (~np.roll(zona, 1, 1) | ~np.roll(zona, -1, 1))
        self.cor(lado, mist(escura, clara, 0.35))
        self.cor(baixo, mist(escura, clara, 0.6))
        self.cor(cima, escura)
        return cima

    def ruas(self):
        A, G = self.p["AREIA"], self.p["GRAMA"]
        mt = self.tiles("=:-_")
        so = self.tiles("=")
        # a rua entra por baixo da praça e das pontes para não abrir fresta no encontro
        zona = self.macia(mt, 3.4, 0.07, 61) & np.kron(nd.binary_dilation(so, iterations=1), np.ones((T, T), bool))
        if self.est["rua"] == "terra":
            gasto = self.ruido(62, [(12, 1.0), (4, 0.5), (1.5, 0.2)])
            self.cor(zona, A[2])
            self.cor(zona & (gasto > 0.8), mist(A[2], A[3], 0.55))
            self.cor(zona & (gasto < -0.85), mist(A[2], A[1], 0.5))
            miolo = nd.distance_transform_edt(zona)
            r = np.random.default_rng(self.sem + 6)
            s = r.random(zona.shape)
            self.cor(zona & (s < 0.022), A[1])
            self.cor(zona & (s > 0.988), A[3])
            self.cor(zona & (miolo <= 2.5) & (s < 0.5), mist(A[2], A[1], 0.6))
            pts, r2 = self.sortear(nd.binary_erosion(zona, iterations=3), 0.5, 63)
            cores = {"a": A[3], "b": A[1], "c": A[0]}
            for x, y in pts:
                self.carimbar([["ab", "cc"], [".ab", "abb", "ccc"], ["ab.", "bbc", ".cc"]][r2.integers(3)], cores, x, y, zona)
        else:
            ids, junta, sorte = self.voronoi(zona, 5.2, 0.24, 64, 1.35)
            self.pedras(zona, ids, junta, sorte, [mist(A[2], A[1], 0.45), A[2], A[2], mist(A[2], A[3], 0.5)], mist(A[0], A[1], 0.35))
        self.beira(zona, A[0], A[1])
        # capim que avança por cima da beira
        fora = nd.binary_dilation(zona, iterations=1) & ~zona & self.livre
        pts, r3 = self.sortear(fora, 15.0, 65)
        cores = {"a": G[1], "b": G[3]}
        for x, y in pts:
            self.carimbar([["b.b", "aba", ".a."], [".b", "ab", "a."]][r3.integers(2)], cores, x - 1, y - 1)
        self.livre &= ~nd.binary_dilation(zona, iterations=2)
        self.rua = zona

    def cascalho(self):
        mt = self.tiles("g")
        if not mt.any():
            return
        C = [tuple(int(c * 0.82) for c in q) for q in self.p["PEDRA"]] if self.tema else [(120, 108, 100), (150, 138, 124), (176, 164, 148), (200, 190, 176)]
        zona = self.macia(mt | self.tiles("^"), 3.8, 0.1, 71)
        g = self.ruido(72, [(22, 1.0), (7, 0.6), (2, 0.25)])
        self.cor(zona, C[2])
        self.cor(zona & (g > 0.75), mist(C[2], C[3], 0.45))
        self.cor(zona & (g < -0.7), mist(C[2], C[1], 0.55))
        self.cor(zona & (g < -1.5), C[1])
        pts, r = self.sortear(zona, 2.4, 73, g)
        cores = {"a": C[3], "b": C[1], "c": C[0], "d": C[2]}
        formas = [["ab", "bc"], [".aa.", "adbb", "bbbc", ".cc."], ["aab", "dbc"], ["a", "c"], [".a.", "adb", "bcc"]]
        for x, y in pts:
            self.carimbar(formas[r.choice(5, p=[0.32, 0.08, 0.2, 0.28, 0.12])], cores, x, y, zona)
        self.beira(zona, C[0], C[1])
        self.livre &= ~nd.binary_dilation(zona, iterations=1)

    # ---- praça
    def praca(self):
        P, G = self.p["PEDRA"], self.p["GRAMA"]
        mt = self.tiles(":-")
        if not mt.any():
            return
        zona = self.macia(mt, 2.2, 0.0, 81)
        d = nd.distance_transform_edt(np.pad(zona, 1, constant_values=True))[1:-1, 1:-1]
        miolo = zona & (d > 6)
        x, y = self.xx, self.yy
        tons = [mist(P[2], P[1], 0.45), P[2], mist(P[2], P[1], 0.15), mist(P[2], P[3], 0.45)]
        jcor = mist(P[0], P[1], 0.25)
        est = self.est["praca"]
        sorte = np.random.default_rng(self.sem + 82).random(9973)
        if est == "corrida":      # fiadas de laje com a junta sempre desencontrada
            fi = y // 9
            des = (fi * 7919) % 23
            col = (x + des) // 18
            junta = (y % 9 == 8) | ((x + des) % 18 == 17)
            self.pedras(zona, (fi * 131 + col * 17), junta, sorte, tons, jcor)
        elif est == "quadra":     # quadras grandes em dois tons
            fi, col = y // 14, x // 14
            junta = (y % 14 == 13) | (x % 14 == 13)
            par = (fi + col) % 2 == 0
            self.pedras(zona & par, fi * 131 + col * 17, junta, sorte, tons[1:], jcor)
            self.pedras(zona & ~par, fi * 131 + col * 17, junta, sorte, [mist(c, P[1], 0.4) for c in tons[1:]], jcor)
        elif est == "lajes":      # lajes largas, com runas gravadas em algumas
            fi = y // 15
            des = (fi % 2) * 13
            col = (x + des) // 26
            junta = (y % 15 == 14) | ((x + des) % 26 == 25)
            self.pedras(zona, fi * 131 + col * 17, junta, sorte, tons, jcor)
            runas = [["r..r", "rr.r", "r.rr", "r..r"], [".rr.", "r..r", ".rr.", ".rr."], ["rrr.", "r...", "rrr.", "..r."], ["r.r", ".r.", "r.r", ".r."]]
            for fy in range(self.h * T // 15):
                for cx in range(self.w * T // 26):
                    if sorte[(fy * 131 + cx * 17) % 9973] > 0.86:
                        px, py = cx * 26 - (fy % 2) * 13 + 11, fy * 15 + 5
                        self.carimbar(runas[(fy + cx) % 4], {"r": mist(P[1], P[0], 0.4)}, px, py, miolo)
        elif est == "espinha":    # tijolos em espinha de peixe
            u = 6
            i, j = x // u, y // u
            k = (i - j) % 4
            deitado = k < 2
            ids = np.where(deitado, (i - k) * 131 + j * 17, i * 131 + (j + (k == 3)) * 17 + 5)
            fx, fy = x % u, y % u
            junta = np.where(deitado, (fy == u - 1) | ((k == 1) & (fx == u - 1)), (fx == u - 1) | ((k == 2) & (fy == u - 1)))
            self.pedras(zona, ids, junta, sorte, tons, mist(P[1], P[0], 0.5))
        elif est == "hexa":       # colunas de basalto vistas de cima
            ids, junta, so = self.voronoi(zona, 11.5, 0.0, 83, 1.0, True)
            self.pedras(zona, ids, junta, so, tons, P[0])
        elif est == "ondas":      # calçadinha de pedra miúda formando ondas
            ids, junta, so = self.voronoi(zona, 4.0, 0.22, 84, 1.1)
            onda = (y + 5.0 * np.sin(x * 2 * math.pi / 56.0)) % 28.0 < 11.0
            mar = mist(P[2], self.p["AGUA"][0], 0.42)
            self.pedras(zona & ~onda, ids, junta, so, [P[2], mist(P[2], P[3], 0.5), P[3]], P[1], False)
            self.pedras(zona & onda, ids, junta, so, [mar, mist(mar, P[2], 0.18), mist(mar, P[2], 0.32)], mist(mar, self.p["AGUA"][0], 0.35), False)
        else:                     # "irregular": pedras de formas diferentes
            ids, junta, so = self.voronoi(zona, 11.0, 0.33, 85, 1.25)
            self.pedras(zona, ids, junta, so, tons, jcor)
        # musgo e capim nas juntas, em manchas
        if self.est["musgo"] > 0:
            onde = self.ruido(86, [(16, 1.0), (5, 0.6)]) > 1.7 - self.est["musgo"]
            pedra_lisa = np.all(self.im == np.array(jcor), axis=2)
            verde = zona & onde & pedra_lisa
            self.cor(verde, G[1])
            r = np.random.default_rng(self.sem + 87)
            perto = zona & onde & nd.binary_dilation(verde) & (r.random(zona.shape) < 0.22)
            self.cor(perto, G[2])
        # rachaduras
        pts, r = self.sortear(miolo, 0.045, 88)
        for x0, y0 in pts:
            px, py = x0, y0
            for _ in range(int(r.integers(6, 15))):
                if 0 <= px < self.W and 0 <= py < self.H and miolo[py, px]:
                    self.im[py, px] = jcor
                px += int(r.integers(-1, 2))
                py += 1
        # gelo e areia soprados por cima, conforme o reino
        if self.tema in ("neve", "agua", "pedra"):
            po = self.ruido(89, [(18, 1.0), (4, 0.6), (1.4, 0.3)]) + np.clip(1.5 - d / 7.0, 0, 1.5) > 2.1
            self.cor(zona & po, mist(G[2], G[3], 0.35))
        # avenida: tapete de lajotas com barra dos dois lados
        self.avenida(P)
        self.medalhao(miolo, P)
        # meio-fio em volta
        fio = zona & (d <= 6)
        passo = np.where(np.roll(zona, 6, 0) & np.roll(zona, -6, 0), y, x) % 10 == 0
        self.cor(fio, P[1])
        self.cor(fio & (d > 1.2) & (d < 4.6), mist(P[1], P[2], 0.42))
        self.cor(fio & passo, mist(P[0], P[1], 0.4))
        self.cor(fio & (d >= 5.4), P[0])
        self.cor(zona & ~np.roll(zona, 1, 0), mist(P[2], P[3], 0.6))
        self.escurecer(np.roll(zona, 2, 0) & ~zona, 0.68)
        self.livre &= ~nd.binary_dilation(zona, iterations=2)
        self.praca_z = zona

    def avenida(self, P):
        mt = self.tiles("-")
        if not mt.any():
            return
        z = np.kron(mt, np.ones((T, T), bool))
        ys, xs = np.nonzero(mt)
        x0, x1, y0, y1 = xs.min() * T, (xs.max() + 1) * T, ys.min() * T, (ys.max() + 1) * T
        ac = mist(ACENTO[self.tema], P[2], 0.35)
        x, y = self.xx, self.yy
        cx = (x0 + x1) / 2.0 - 0.5
        self.cor(z, mist(P[2], P[3], 0.75))
        self.cor(z & (y % 16 == 0), P[2])
        ladrilho = z & (abs(x - cx) < 11)
        los = abs(x - cx) + abs((y - y0) % 32 - 15.5)
        self.cor(ladrilho & (los < 9.5), mist(ac, P[3], 0.45))
        self.cor(ladrilho & (los < 9.5) & (los > 7.5), ac)
        self.cor(ladrilho & (los < 3), mist(ACENTO[self.tema], (255, 255, 255), 0.25))
        barra = z & (((x - x0) < 4) | ((x1 - 1 - x) < 4))
        self.cor(barra, P[1])
        self.cor(barra & (((x - x0) == 3) | ((x1 - 1 - x) == 3)), ac)
        self.cor(barra & (y % 12 == 0), P[0])

    def medalhao(self, miolo, P):
        """Grande emblema redondo no cruzamento da praça: a estrela de sete pontas dos reinos com a cor do reino."""
        if self.mid in MEDALHAO:
            cx, cy = [v * T for v in MEDALHAO[self.mid]]
        else:
            ys, xs = np.nonzero(self.tiles("-"))
            if not len(xs):
                return
            cx, cy = (xs.min() + xs.max() + 1) / 2.0 * T, (ys.min() + ys.max() + 1) / 2.0 * T
        x, y = self.xx - cx + 0.5, self.yy - cy + 0.5
        d = np.hypot(x, y)
        R = 45.0
        a = np.arctan2(x, -y)
        ac = ACENTO[self.tema]
        z = miolo & (d < R)
        self.emblema = miolo & (d < R + 12)
        self.cor(z, mist(P[2], P[3], 0.6))
        self.cor(z & ((np.floor((a + math.pi) / (2 * math.pi) * 28) % 2) == 0) & (d > 34), P[2])
        self.cor(z & (d > R - 2.2), P[0])
        self.cor(z & (d <= R - 2.2) & (d > R - 4.2), mist(ac, P[2], 0.2))
        self.cor(z & (abs(d - 33.5) < 1.1), P[0])
        # estrela de sete pontas (os sete reinos)
        passo = 2 * math.pi / 7
        f = np.abs(((a + passo / 2) % passo) - passo / 2) / (passo / 2)  # 0 na ponta, 1 no vale
        raio = 31.0 - f * 17.5
        estrela = z & (d < raio)
        self.cor(estrela, mist(ac, P[3], 0.35))
        self.cor(estrela & (((a + passo / 2) % passo) - passo / 2 > 0), mist(ac, P[1], 0.35))
        self.cor(z & (d < raio + 1.3) & (d >= raio), P[0])
        self.cor(z & (d < 9.5), P[0])
        self.cor(z & (d < 8.2), mist(ac, (255, 255, 255), 0.35))
        self.cor(z & (d < 5.0), mist(ac, (255, 255, 255), 0.7))
        # as juntas da pedra continuam por cima, para não parecer adesivo
        self.escurecer(z & (((self.xx % 16) == 0) | ((self.yy % 16) == 0)), 0.86)

    # ---- água e pontes
    def agua(self):
        self.quadros = [np.zeros((self.H, self.W, 4), np.uint8) for _ in range(4)]
        mt = self.tiles("~_")
        if not mt.any():
            self.agua_z = np.zeros((self.H, self.W), bool)
            return
        A, S, R, G = self.p["AGUA"], self.p["AREIA"], self.p["ROCHA"], self.p["GRAMA"]
        zona = self.macia(mt, 4.4, 0.06, 91)
        # nas bordas do mapa a água segue até o fim
        d = nd.distance_transform_edt(np.pad(zona, 24, mode="edge"))[24:-24, 24:-24]
        fora = nd.distance_transform_edt(~zona)
        n = self.ruido(92, [(9, 1.0), (3, 0.5)])
        lava = self.tema == "fogo"
        # margem de areia ou pedra
        larg = 5.5 if self.tema == "agua" else 3.6
        marg = ~zona & (fora < larg + n * 0.8) & ~self.praca_z & ~self.rua
        borda = {"fogo": (R[0], R[1]), "agua": (mist(G[1], G[0], 0.35), mist(G[2], G[1], 0.4)), "neve": (mist(G[2], A[3], 0.5), G[3])}
        c_perto, c_longe = borda.get(self.tema, (R[1], S[2]))
        self.cor(marg, c_longe)
        self.cor(marg & (fora < 2.0), c_perto)
        dd = d + n * 2.2
        if lava:
            self.lava(zona, d, dd, A, R)
        else:
            self.cor(zona, A[1])
            self.cor(zona & (dd < 13), mist(A[1], A[2], 0.45))
            self.cor(zona & (dd < 6.5), A[2])
            self.cor(zona & (dd < 3.0), mist(A[2], A[3], 0.55))
            self.cor(zona & (dd > 30), mist(A[1], A[0], 0.35))
            self.cor(zona & (dd > 52), mist(A[1], A[0], 0.7))
            # barranco: onde a terra está acima da água aparece a parede dela
            for k, c in ((3, mist(A[1], A[0], 0.75)), (2, R[0]), (1, R[1])):
                topo = zona & ~np.roll(zona, k, 0)
                if self.tema != "agua":
                    self.cor(topo, c)
            self.espuma(zona, d, n, A)
        # pedrinhas e juncos na margem
        pts, r = self.sortear(marg, 5.0 if not lava else 7.0, 93)
        ped = {"a": R[2], "b": R[1], "c": R[0]}
        jun = {"a": self.p["ALTA"][1], "b": self.p["ALTA"][3], "c": self.p["ALTA"][0]}
        for x, y in pts:
            if lava or r.random() < 0.55 or self.tema in ("agua", "neve"):
                self.carimbar([["ab", "bc"], [".aa", "abb", "bcc"]][r.integers(2)], ped, x, y)
            else:
                self.carimbar([["b...", "a.b.", "aba.", ".aab", ".cc."], ["b.b", "aba", "aca"]][r.integers(2)], jun, x - 1, y - 3)
        if self.tema in ("floresta", "pantano", "") and not lava:  # folhas boiando
            pts, r = self.sortear(zona & (d > 7) & (d < 26), 0.28 if self.tema != "pantano" else 0.7, 94, n)
            fol = {"a": mist(self.p["ALTA"][2], G[2], 0.5), "b": self.p["ALTA"][1], "f": self.p["FLORES"][r.integers(5)]}
            for x, y in pts:
                self.carimbar([[".aa.", "aaab", "a.bb", ".bb."], [".aaa.", "aafaa", "aaabb", ".bbb."], ["aa", "ab"]][r.integers(3)], fol, x, y, zona)
        self.livre &= ~nd.binary_dilation(zona | marg, iterations=1)
        self.agua_z = zona

    def espuma(self, zona, d, n, A):
        """O que se mexe: linha de espuma que vai e volta na margem e brilhos que passeiam."""
        r = np.random.default_rng(self.sem + 95)
        quebra = self.ruido(96, [(5, 1.0), (2, 0.5)])
        pts, r2 = self.sortear(zona & (d > 5), 0.9, 97)
        for q in range(4):
            o = self.quadros[q]
            s = (0.0, 0.8, 1.5, 0.8)[q]
            linha = zona & (d > 0.9 + s) & (d <= 2.0 + s) & (quebra > -0.5)
            o[linha] = tuple(A[4]) + (225,)
            linha2 = zona & (d > 4.6 + s) & (d <= 5.5 + s) & (quebra > 0.7)
            o[linha2] = tuple(A[3]) + (150,)
        for x, y in pts:
            fase, larg = int(r.integers(4)), int(r.integers(3, 6))
            fundo = d[y, x] > 26
            c = mist(A[2], A[3], 0.5) if fundo else A[3]
            for k in range(3):
                q = (fase + k) % 4
                l2 = larg - (2 if k != 1 else 0)
                xi = x + k
                for i in range(l2):
                    px, py = xi + i, y - (1 if 0 < i < l2 - 1 else 0)
                    if 0 <= px < self.W and 0 <= py < self.H and zona[py, px]:
                        self.quadros[q][py, px] = tuple(c) + (230 if k == 1 else 150,)

    def lava(self, zona, d, dd, A, R):
        """Rio de lava: placas escuras perto da margem, veias acesas no meio."""
        ids, junta, sorte = self.voronoi(zona, 10.0, 0.36, 98, 1.3)
        s = sorte[ids % len(sorte)]
        self.cor(zona, A[1])
        self.cor(zona & (dd > 9), mist(A[1], A[2], 0.45))
        self.cor(zona & (dd > 20), mist(A[1], A[2], 0.8))
        placa = zona & ~junta & (s < np.clip(1.05 - d / 24.0, 0.10, 0.92))
        self.cor(placa, mist(R[0], A[0], 0.35))
        self.cor(placa & ~np.roll(placa, 1, 0), mist(R[1], A[1], 0.35))
        self.cor(zona & junta & (d > 2), mist(A[2], A[3], 0.55))
        self.cor(zona & junta & (d > 12), A[3])
        self.cor(zona & (d < 1.6), A[3])
        pts, _ = self.sortear(zona & (d > 4) & ~placa, 0.9, 99)
        r = np.random.default_rng(self.sem + 99)
        for x, y in pts:
            fase = int(r.integers(4))
            for k, forma in enumerate((["a"], [".a.", "aba", ".a."], ["a.a", "...", "a.a"])):
                self.camada(self.quadros[(fase + k) % 4], forma, {"a": tuple(A[3]) + (230,), "b": tuple(A[4]) + (255,)}, x - k, y - k, zona)
        brilho = self.ruido(100, [(7, 1.0)])
        for q in range(4):
            v = zona & junta & (d > 6) & (np.sin(brilho * 2.2 + q * math.pi / 2) > 0.55)
            self.quadros[q][v] = tuple(A[4]) + (170,)

    def camada(self, o, desenho, cores, x, y, mask):
        for j, linha in enumerate(desenho):
            for i, c in enumerate(linha):
                if c != "." and 0 <= x + i < self.W and 0 <= y + j < self.H and mask[y + j, x + i]:
                    o[y + j, x + i] = cores[c]

    def pontes(self):
        mt = self.tiles("_")
        if not mt.any():
            return
        M = self.p["MADEIRA"]
        if self.tema == "pantano":
            M = [mist(c, (70, 74, 60), 0.45) for c in M]
        elif self.tema == "neve":
            M = [mist(c, (120, 120, 140), 0.25) for c in M]
        r = np.random.default_rng(self.sem + 111)

        def t(x, y):
            return self.tipo[y][x] if 0 <= x < self.w and 0 <= y < self.h else "#"
        for y, x in zip(*np.nonzero(mt)):
            vert = t(x - 1, y) == "~" or t(x + 1, y) == "~"
            horiz = t(x, y - 1) == "~" or t(x, y + 1) == "~"
            anda_v = vert and not horiz  # anda para cima e para baixo: tábuas deitadas
            if vert and horiz:
                anda_v = t(x, y - 1) == "_" or t(x, y + 1) == "_"
            x0, y0 = x * T, y * T
            bl = np.zeros((T, T, 3), np.uint8)
            for k in range(0, T, 4):
                c = [M[2], mist(M[2], M[1], 0.35), mist(M[2], M[3], 0.35)][r.integers(3)]
                fx = np.zeros((T, 4, 3), np.uint8)
                fx[:] = c
                fx[:, 0] = mist(c, M[3], 0.5)
                fx[:, 3] = M[0]
                for q in range(2):
                    fx[r.integers(1, 15), r.integers(1, 3)] = M[1]
                fx[2, 1] = fx[13, 1] = M[0]  # pregos
                bl[:, k:k + 4] = fx
            if anda_v:
                bl = np.transpose(bl, (1, 0, 2))
            self.im[y0:y0 + T, x0:x0 + T] = bl
            for q in self.quadros:
                q[y0:y0 + T, x0:x0 + T] = 0
            # corrimão nos lados que dão para a água, com sombra na água embaixo
            if t(x, y - 1) == "~":
                self.im[y0:y0 + 2, x0:x0 + T] = M[0]
                self.im[y0 + 2, x0:x0 + T] = M[3]
            if t(x, y + 1) == "~":
                self.im[y0 + T - 3, x0:x0 + T] = M[3]
                self.im[y0 + T - 2:y0 + T, x0:x0 + T] = M[0]
                faixa = np.zeros((self.H, self.W), bool)
                faixa[y0 + T:min(self.H, y0 + T + 4), x0:x0 + T] = True
                self.escurecer(faixa, 0.6)
            if t(x - 1, y) == "~":
                self.im[y0:y0 + T, x0:x0 + 2] = M[0]
                self.im[y0:y0 + T, x0 + 2] = M[3]
            if t(x + 1, y) == "~":
                self.im[y0:y0 + T, x0 + T - 2:x0 + T] = M[0]
                self.im[y0:y0 + T, x0 + T - 3] = mist(M[1], M[2], 0.5)
            for (ax, ay) in ((0, 0), (T - 3, 0)) if t(x, y - 1) == "~" or t(x - 1, y) == "~" or t(x + 1, y) == "~" else ():
                if t(x - 1 if ax == 0 else x + 1, y) == "~" or t(x, y - 1) == "~":
                    self.im[y0 + ay:y0 + ay + 3, x0 + ax:x0 + ax + 3] = M[1]
                    self.im[y0 + ay, x0 + ax:x0 + ax + 3] = M[3]

    def penhascos(self):
        mt = self.tiles("^")
        if not mt.any():
            return
        R, G = self.p["ROCHA"], self.p["GRAMA"]
        zona = np.kron(mt, np.ones((T, T), bool))
        # pontas arredondadas nos lados
        zona &= nd.gaussian_filter(np.kron(mt.astype(float), np.ones((T, T))), 2.0, mode="nearest") > 0.36
        topo_t = mt & ~np.roll(mt, 1, 0)
        base_t = mt & ~np.roll(mt, -1, 0)
        n = self.ruido(121, [(10, 1.0), (3, 0.5)])
        fx = (self.yy + (n * 1.6).astype(int)) % 6
        self.escurecer(np.roll(np.roll(zona, 6, 0), 3, 1) & ~zona & ~self.agua_z, 0.66)
        self.cor(zona, R[2])
        ids, junta, sorte = self.voronoi(zona, 8.0, 0.32, 122, 1.7)
        s = sorte[ids % len(sorte)]
        self.cor(zona & (s < 0.3), mist(R[2], R[1], 0.5))
        self.cor(zona & (s > 0.75), mist(R[2], R[3], 0.4))
        self.cor(zona & junta, R[1])
        self.cor(zona & junta & (fx < 2), R[0])
        luz = zona & ~junta & np.roll(junta, 1, 0)
        self.cor(luz, R[3])
        yl = self.yy % T
        fim = np.kron(base_t, np.ones((T, T), bool)) & zona
        self.cor(fim & (yl >= 13), mist(R[1], R[0], 0.4))
        self.cor(fim & (yl == 15), R[0])
        # beirada de cima: a grama cai por cima da pedra
        com = np.kron(topo_t, np.ones((T, T), bool)) & zona
        franja = 3 + ((np.sin(self.xx * 1.9 + n * 1.3) + 1.2) * 1.5).astype(int)
        self.cor(com & (yl <= franja + 1), R[0])
        self.cor(com & (yl <= franja), G[1])
        self.cor(com & (yl < franja), G[2])
        self.cor(com & (yl == 0), G[3])
        lado = zona & (~np.roll(zona, 1, 1) | ~np.roll(zona, -1, 1))
        self.cor(lado & ~(com & (yl <= franja)), R[0])
        self.livre &= ~nd.binary_dilation(zona, iterations=2)

    # ---- acabamento
    def enfeites(self):
        """Miudezas de cada reino espalhadas na grama."""
        G, F, R, A, L = self.p["GRAMA"], self.p["FLORES"], self.p["ROCHA"], self.p["AREIA"], self.p["ALTA"]
        livre = nd.binary_erosion(self.livre, iterations=4)
        ped = {"a": R[3], "b": R[2], "c": R[1], "s": mist(G[1], G[0], 0.7)}
        pedrinhas = [["ab.", "bcc", "sss"], [".ab..", "abbc.", "bbccs", ".sss."], ["a.", "bc", "ss"]]
        trevo = {"a": mist(G[1], L[2], 0.5), "b": mist(G[2], L[3], 0.5), "c": L[1]}
        trevos = [[".b.b.", "babab", ".bab.", "..c.."], ["b.b", "aba", ".c."]]
        galho = {"a": A[1], "b": A[0], "f": mist(F[1], A[2], 0.4)}
        galhos = [["a....", ".ab..", "..abb"], ["..a", ".ab", "ab.", "b.."]]
        listas = {
            "": [(pedrinhas, ped, 0.10), (trevos, trevo, 0.28), (galhos, galho, 0.05)],
            "floresta": [(pedrinhas, ped, 0.05), (trevos, trevo, 0.4), (galhos, galho, 0.16),
                         ([[".ff.", "fmff", ".hh.", ".hh."], ["ff", "hh"]], {"f": F[0], "m": (255, 244, 232), "h": (236, 222, 200)}, 0.07)],
            "vento": [(trevos, trevo, 0.22), (pedrinhas, ped, 0.04), ([["b.b", "bab", ".a.", ".a."], ["b", "b", "a"]], {"a": L[1], "b": L[3]}, 0.3)],
            "agua": [([[".a.", "aba", "bab"], ["aa.", "bab", ".bb"]], {"a": (255, 246, 236), "b": (236, 176, 160)}, 0.10),
                     ([["..a..", "aabaa", ".aba.", ".a.a."]], {"a": (240, 130, 90), "b": (255, 190, 130)}, 0.03), (pedrinhas, ped, 0.06),
                     ([["a...a", ".aaa."], ["aa..", "..aa"]], {"a": mist(G[2], G[1], 0.6)}, 0.5)],
            "fogo": [(pedrinhas, ped, 0.14), ([["a....", ".ab..", "..ba.", "...a."], ["..a.", ".ab.", "a..a"]], {"a": G[0], "b": F[0]}, 0.16),
                     ([[".aa.", "aaaa", ".aa."]], {"a": mist(G[1], (60, 50, 54), 0.5)}, 0.10)],
            "pedra": [(pedrinhas, ped, 0.24), ([["a...", ".a..", ".aa.", "...a"], ["..a", ".a.", "a.."]], {"a": mist(G[1], G[0], 0.6)}, 0.22),
                      ([[".a.", "aba", "cbc"]], {"a": (214, 240, 255), "b": (120, 180, 236), "c": (74, 120, 190)}, 0.02)],
            "neve": [([[".aa..", "aaaab", ".bbbb"], ["aaa.", ".bbb"]], {"a": (255, 255, 255), "b": mist(G[2], G[1], 0.6)}, 0.4), (pedrinhas, ped, 0.05),
                     ([["a.a", ".a.", "a.a"]], {"a": F[0]}, 0.05)],
            "pantano": [(trevos, trevo, 0.3), (galhos, galho, 0.14), (pedrinhas, ped, 0.05),
                        ([[".aa.", "abba", ".cc."]], {"a": F[2], "b": mist(F[2], (255, 255, 255), 0.4), "c": G[0]}, 0.05)],
            "ermo": [(galhos, galho, 0.18), (pedrinhas, ped, 0.12), (trevos, trevo, 0.14),
                     ([["aa.", ".ba", "..a"], ["a.a", ".b."]], {"a": (214, 206, 196), "b": (160, 150, 150)}, 0.05),
                     ([[".a.", "aba", ".c."], ["a", "c"]], {"a": F[0], "b": (232, 255, 246), "c": G[0]}, 0.05)],
        }
        for k, (formas, cores, dens) in enumerate(listas[self.tema]):
            pts, r = self.sortear(livre, dens, 200 + k)
            for x, y in pts:
                self.carimbar(formas[r.integers(len(formas))], cores, x - 1, y - 2)

    def pocas(self):
        """Poças de chuva nas ruas e na praça (e lama no Pântano)."""
        n = self.est["pocas"]
        if not n:
            return
        A = self.p["AGUA"]
        onde = nd.binary_erosion(self.rua | self.praca_z | (self.livre if self.tema == "pantano" else False), iterations=8)
        ys, xs = np.nonzero(onde & ~self.emblema)
        perto = nd.binary_dilation(onde, iterations=6)
        r = np.random.default_rng(self.sem + 131)
        for _ in range(n * 3):
            i = int(r.integers(len(xs)))
            cx, cy, a, b = xs[i], ys[i], r.uniform(6, 11), r.uniform(3, 5)
            q = ((self.xx - cx) / a) ** 2 + ((self.yy - cy) / b) ** 2 + 0.25 * np.sin(self.xx * 0.9 + cy)
            z = (q < 1.0) & perto
            self.escurecer((q < 1.45) & (q >= 1.0) & onde, 0.84)
            # água rasa: o chão continua aparecendo por baixo
            for mask, c, f in ((z, A[1], 0.42), (z & (q < 0.6), A[2], 0.3), (z & (q < 0.8) & (abs(self.xx + self.yy - cx - cy + 3) < 1), A[4], 0.7)):
                self.im[mask] = (self.im[mask] * (1 - f) + np.array(c) * f).astype(np.uint8)

    def frente_das_portas(self):
        """Terra pisada na entrada de cada casa, saindo da porta e abrindo para a rua."""
        A, G = self.p["AREIA"], self.p["GRAMA"]
        portas = list(zip(*np.nonzero(np.isin(self.letra, list(PORTAS)))))
        if not portas:
            return
        c = np.zeros((self.H, self.W))
        for y, x in portas:
            c[min(self.H - 1, y * T + 18), min(self.W - 1, x * T + 8)] = 1.0
        g = nd.gaussian_filter(c, (6, 9)) * 2 * math.pi * 54
        g += 0.18 * self.ruido(141, [(2, 1.0), (5, 0.7)])
        self.cor((g > 0.42) & self.livre, mist(G[2], A[1], 0.45))
        self.cor((g > 0.62) & self.livre, mist(G[1], A[2], 0.75))

    def sombras(self):
        """Sombra de contato: prédios, árvores e objetos deixam de flutuar."""
        g = self.letra
        s = np.zeros((self.H, self.W), bool)
        # árvores e pinheiros: elipse no pé
        for y, x in zip(*np.nonzero(np.isin(g, list(ARVORES)))):
            cx, cy = x * T + 9.5, y * T + 14.5
            y0, y1, x0, x1 = max(0, y * T + 8), min(self.H, y * T + 21), max(0, x * T - 2), min(self.W, x * T + 21)
            q = ((self.xx[y0:y1, x0:x1] - cx) / 8.5) ** 2 + ((self.yy[y0:y1, x0:x1] - cy) / 3.6) ** 2 < 1
            s[y0:y1, x0:x1] |= q
        # objetos pequenos (bancos, postes, enfeites do reino)
        objs = set("rflnqkhsUwRQ") | {c for c in (self.m.get("sprites") or {})} - set(self.m.get("sobre_agua") or "")
        for y, x in zip(*np.nonzero(np.isin(g, list(objs)))):
            y0, x0 = y * T + 11, x * T
            yb, xb = min(self.H, y0 + 7), min(self.W, x0 + 18)
            s[y0:yb, x0:xb] |= ((self.xx[y0:yb, x0:xb] - x0 - 9) / 8.0) ** 2 + ((self.yy[y0:yb, x0:xb] - y0 - 3.5) / 3.2) ** 2 < 1
        # a sombra dos prédios é desenhada pelo jogo, com a silhueta de cada um (mundo._desenhar_sombras)
        s &= ~self.agua_z
        s &= nd.gaussian_filter(s.astype(float), 1.2) > 0.42
        self.escurecer(s, 0.7)

    def pintar(self):
        self.praca_z = np.zeros((self.H, self.W), bool)
        self.rua = self.praca_z.copy()
        self.emblema = self.praca_z.copy()
        self.grama()
        self.ocupado = self.macia(self.tiles("=:-~_^g"), 3.0, 0.0, 12)
        self.cascalho()
        self.ruas()
        self.praca()
        self.agua()
        self.mato_alto()
        self.frente_das_portas()
        self.flores()
        self.tufos()
        self.enfeites()
        self.penhascos()
        self.pontes()
        self.pocas()
        self.sombras()
        return self.im

    def salvar(self):
        os.makedirs(SAIDA, exist_ok=True)
        im = Image.fromarray(self.im)
        im.quantize(192, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(os.path.join(SAIDA, self.mid + ".png"), optimize=True)
        folha = Image.new("RGBA", (self.W * 2, self.H * 2))
        for q in range(4):
            folha.paste(Image.fromarray(self.quadros[q]), ((q % 2) * self.W, (q // 2) * self.H))
        folha.quantize(48, method=Image.Quantize.FASTOCTREE).save(os.path.join(SAIDA, self.mid + "_agua.png"), optimize=True)
        im.resize((self.w, self.h), Image.BOX).save(os.path.join(SAIDA, self.mid + "_mini.png"), optimize=True)
        return hashlib.md5("".join(self.m["grade"]).encode()).hexdigest()


def um(mid):
    p = Pintura(mid)
    p.pintar()
    return mid, p.salvar()


def main():
    ids = sys.argv[1:] or ["reino_inicial"] + ["reino_" + r for r in gcr.PALETAS if r != "ermo"] + ["ermo_umbra"]
    arq = os.path.join(SAIDA, "indice.json")
    indice = json.load(open(arq)) if os.path.exists(arq) else {}
    with ProcessPoolExecutor(4) as ex:
        for mid, h in ex.map(um, ids):
            indice[mid] = h
            print("ok", mid, os.path.getsize(os.path.join(SAIDA, mid + ".png")) // 1024, "KB")
    json.dump(indice, open(arq, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
