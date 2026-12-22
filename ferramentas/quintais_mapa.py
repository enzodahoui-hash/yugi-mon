"""Quintais das cidades: enche os terrenos vazios com hortas, jardins, pomares e varais.

Usado por gerar_mapa_reino.py (Ozne) e gerar_mapas_reinos.py (7 capitais), sempre por ÚLTIMO, depois dos
moradores, das rotinas e dos totens: só ocupa grama livre e confere, a cada quintal, que nenhum pedaço da cidade
ficou isolado. Os sprites vêm de gerar_quintais.py.
"""
import json
import os
import random

#  letra na grade -> sprites (o jogo sorteia um por célula)
HORTA, CANTEIRO, VARAL, CORREIO, LENHA, ESPANTALHO, COLMEIA, CARRINHO, VASO, BEBEDOURO = "([{]}<>/')"
LETRAS = "([{]}<>/')"
NOMES = {HORTA: "horta", CANTEIRO: "canteiro de flores", VARAL: "varal", CORREIO: "caixa de correio", LENHA: "lenha empilhada",
         ESPANTALHO: "espantalho", COLMEIA: "colmeia", CARRINHO: "carrinho de mão", VASO: "vaso", BEBEDOURO: "bebedouro de pássaros"}
FALAS = {HORTA: ["Uma horta bem cuidada. A terra ainda está úmida."],
         CORREIO: ["Uma caixa de correio. As cartas não são para você."],
         ESPANTALHO: ["Um espantalho de camisa florida. Os passarinhos já fizeram amizade com ele."],
         COLMEIA: ["As abelhas zumbem sem parar. Melhor não encostar."],
         BEBEDOURO: ["Um bebedouro de pássaros. A água está limpa e fresca."]}
CHAO = ".,"
PORTAS = "dixzuajmD"


def sprites(tema):
    t = tema or "ozne"
    r = {HORTA: ["quintal_horta_%s_%d" % (t, v) for v in range(2)], CANTEIRO: ["quintal_canteiro_%s_%d" % (t, v) for v in range(2)],
         VARAL: ["quintal_varal_%d" % v for v in range(4)]}
    for letra, nome in ((CORREIO, "correio"), (LENHA, "lenha"), (ESPANTALHO, "espantalho"), (COLMEIA, "colmeia"),
                        (CARRINHO, "carrinho"), (VASO, "vaso"), (BEBEDOURO, "bebedouro")):
        r[letra] = ["quintal_" + nome]
    return r


# Terrenos: h horta, c canteiro, v varal, l lenha, e espantalho, m colmeia, r carrinho, a vaso, b bebedouro,
# f cerca, n banco, T árvore, "." grama livre. A 1ª e a última linha têm sempre uma passagem.
MODELOS = {
    "horta": [["fffffff", "f.hhhef", "f.hhh.f", "f.hhhrf", "ff.ffff"], ["ffffff", "f.hhhf", "fehhhf", "ff.fff"],
              ["ffffff", "fhhh.f", "ffff.f"], ["hhh.e", "hhh..", "hhh.r"], ["hhh.", "hhhe"], ["hhhh", "r..e"], ["hhh"], ["hh"]],
    "jardim": [["ccc.ccc", "c.....c", "c..b..c", "c.....c", "ccc.ccc"], ["cc.cc", "c.b.c", "cc.cc"], ["c.b.c", "cn.nc"],
               ["cbc"], ["cnc"], ["cc"]],
    "pomar": [["T.T.T", ".....", "T.T.T"], ["T.T.m", "....m", "T.T.."], ["T.T", "...", "T.T"], ["T.T.T"], ["T.T"]],
    "varal": [["v.v.v", ".....", "l.v.a"], ["v.v", "...", "l.v"], ["v.v.l"], ["v.l"], ["v.a"]],
    "colmeia": [["m.m.m", ".....", "cc.cc"], ["m.m", "c.c"], ["m.m"], ["m.c"]],
}
TROCA = {"h": HORTA, "c": CANTEIRO, "v": VARAL, "l": LENHA, "e": ESPANTALHO, "m": COLMEIA, "r": CARRINHO, "a": VASO, "b": BEBEDOURO}


class Quintais:
    def __init__(self, g, inicio, bloqueia, reservado=(), arvore="T"):
        """`g`: lista de listas de caracteres (muda no lugar). `inicio`: célula de onde se mede o alcance.
        `bloqueia`: letras que não deixam passar. `reservado`: células que precisam continuar livres."""
        self.g, self.H, self.W = g, len(g), len(g[0])
        self.inicio, self.bloq = inicio, set(bloqueia) | set(LETRAS)
        self.reservado, self.arvore = set(reservado), arvore
        for y in range(self.H):           # ficam livres: a frente de cada porta e o que o telhado cobre
            for x in range(self.W):
                if g[y][x] in PORTAS:
                    self.reservado |= {(x, y + 1), (x, y + 2)}
                if g[y][x] in "CIGZJVMHE" and y and g[y - 1][x] != g[y][x]:   # o prédio cresce para cima e esconderia
                    self.reservado |= {(x, y - k) for k in range(1, 3 if g[y][x] in "CI" else 4)}
        self.livres = self._alcance()

    def get(self, x, y):
        return self.g[y][x] if 0 <= x < self.W and 0 <= y < self.H else "#"

    def _alcance(self):
        visto, fila = {self.inicio}, [self.inicio]
        while fila:
            x, y = fila.pop()
            for c in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if c not in visto and self.get(*c) not in self.bloq and self.get(*c) != "#":
                    visto.add(c)
                    fila.append(c)
        return visto

    def por(self, itens):
        """Põe [(x, y, letra)] se tudo couber em grama livre e nada mais ficar isolado."""
        cels = {(x, y) for x, y, _ in itens}
        if any(self.get(x, y) not in CHAO or (x, y) in self.reservado for x, y in cels):
            return False
        antes = {c: self.g[c[1]][c[0]] for c in cels}
        for x, y, letra in itens:
            self.g[y][x] = letra
        agora = self._alcance()
        if (self.livres - agora) - cels:
            for (x, y), letra in antes.items():
                self.g[y][x] = letra
            return False
        self.livres = agora
        return True

    def modelo(self, linhas, x0, y0, rng):
        itens, vazias = [], []
        for y, l in enumerate(linhas):
            for x, c in enumerate(l):
                if c == ".":
                    vazias.append((x0 + x, y0 + y))
                else:
                    itens.append((x0 + x, y0 + y, TROCA.get(c, self.arvore if c == "T" else c)))
        if any(self.get(*c) not in CHAO for c in vazias):
            return False
        # folga em volta (2 dos lados, 1 em cima e embaixo): não encosta em placa, gente nem noutro quintal
        w, h = len(linhas[0]), len(linhas)
        for y in range(y0 - 1, y0 + h + 1):
            for x in range(x0 - 2, x0 + w + 2):
                dentro = x0 <= x < x0 + w and y0 <= y < y0 + h
                if not dentro and self.get(x, y) in "sNS@" + LETRAS + "f":
                    return False
        return self.por(itens)


def colocar_quintais(g, areas, inicio, bloqueia, semente, reservado=(), arvore="T", evitar=(), tema=""):
    """`areas`: retângulos [x0, y0, x1, y1] da cidade, com um 5º item opcional: os tipos de quintal permitidos
    ali. `evitar`: retângulos que ficam como estão (praças)."""
    limites = {tuple(a[:4]): (a[4] if len(a) > 4 else list(MODELOS)) for a in areas}
    areas = [tuple(a[:4]) for a in areas]
    rng = random.Random(semente)
    q = Quintais(g, inicio, bloqueia, reservado, arvore)
    fora = {(x, y) for (a, b, c, d) in evitar for y in range(b, d + 1) for x in range(a, c + 1)}
    q.reservado |= fora
    if tema:                               # a cerca viva verde só combina com Ozne: nas capitais vira canteiro do reino
        for linha in g:
            for x, c in enumerate(linha):
                if c == "h":
                    linha[x] = CANTEIRO
    n = 0
    # 1) terrenos vazios, dos maiores para os menores; os tipos se revezam para não repetir na mesma quadra
    tipos = list(MODELOS)
    rng.shuffle(tipos)
    tipos.insert(0, tipos.pop(tipos.index("horta")))
    todos = sorted({len(m) * len(m[0]) for ms in MODELOS.values() for m in ms}, reverse=True)
    feitos = []
    # cada área pode encher até 1/6 da grama livre: o resto é respiro
    vagas = {a: sum(q.get(x, y) in CHAO and (x, y) not in fora for y in range(a[1], a[3] + 1) for x in range(a[0], a[2] + 1)) / 6.0
             for a in areas}
    for area in todos:
        for (x0, y0, x1, y1) in areas:
            a = (x0, y0, x1, y1)
            cels = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if q.get(x, y) in CHAO]
            rng.shuffle(cels)
            for (x, y) in cels:
                if vagas[a] < area * 0.6:
                    break
                for t in list(tipos):
                    if t not in limites[a] or any(ft == t and abs(fx - x) + 2 * abs(fy - y) < 20 for ft, fx, fy in feitos):
                        continue
                    ok = False
                    for m in MODELOS[t]:
                        if len(m) * len(m[0]) == area and x + len(m[0]) - 1 <= x1 and y + len(m) - 1 <= y1 and q.modelo(m, x, y, rng):
                            ok = True
                            break
                    if ok:
                        feitos.append((t, x, y))
                        vagas[a] -= area
                        n += 1
                        tipos.append(tipos.pop(tipos.index(t)))
                        break
    # 2) na frente das casas: correio, vaso ou canteiro encostado na parede, ao lado da porta
    for y in range(q.H - 1):
        for x in range(q.W):
            if g[y][x] in "di" and any(a <= x <= c and b <= y <= d for (a, b, c, d) in areas):
                lados = [c for c in ((x - 1, y + 1), (x + 1, y + 1), (x - 2, y + 1)) if g[y][c[0]] in "CI"]
                rng.shuffle(lados)
                for i, (cx, cy) in enumerate(lados[:2]):
                    if q.get(cx, cy + 1) in CHAO + "=" and rng.random() < 0.7:
                        n += q.por([(cx, cy, rng.choice([CORREIO, VASO, CANTEIRO, CANTEIRO] if i == 0 else [CANTEIRO, VASO, LENHA]))])
                for cx in (x - 3, x + 2):          # vão ao lado da casa
                    if q.get(cx, y) in CHAO and q.get(cx, y - 1) in CHAO and rng.random() < 0.35:
                        n += q.por([(cx, y, rng.choice([LENHA, CORREIO, VASO, CARRINHO]))])
    # 3) ponta de rua que morre na grama ganha um bebedouro ou um banco
    for (x0, y0, x1, y1) in areas:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if q.get(x, y) != "=":
                    continue
                viz = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                if sum(q.get(*c) in "=:_-" + PORTAS for c in viz) == 1:
                    dx, dy = next((x - c[0], y - c[1]) for c in viz if q.get(*c) in "=:_-" + PORTAS)
                    if q.get(x + dx, y + dy) in CHAO:
                        n += q.por([(x + dx, y + dy, BEBEDOURO if (x + y) % 2 else "n")])
    return n


def _procurar(d, chave):
    if isinstance(d, dict):
        for k, v in d.items():
            if k == chave:
                yield v
            yield from _procurar(v, chave)
    elif isinstance(d, list):
        for v in d:
            yield from _procurar(v, chave)


def reservas(mapa_id, passeios=()):
    """Células que o jogo usa e não estão na grade: portas dos interiores, árvore da festa, Pregoeiro e as
    rotas dos moradores que andam."""
    dados = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "data")
    ler = lambda n: json.load(open(os.path.join(dados, n), encoding="utf-8"))
    r = set()

    def folga(x0, y0, w, h, f):
        r.update((x, y) for y in range(y0 - f, y0 + h + f) for x in range(x0 - f, x0 + w + f))
    for k in ler("interiores.json").get("entradas", {}).get(mapa_id, {}):
        x, y = map(int, k.split(","))
        folga(x, y, 1, 3, 0)
    for praca in _procurar(ler("eventos.json"), "praca"):
        if isinstance(praca, dict) and mapa_id in praca:
            folga(*[int(v) for v in praca[mapa_id]], 2)
    p = ler("semana.json").get("pregoeiro", {}).get(mapa_id)
    if p:
        folga(int(p[0]), int(p[1]), 2, 1, 1)
    for pas in passeios:
        pts = pas["pontos"]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            for i in range(max(abs(bx - ax), abs(by - ay)) + 1):
                r.add((ax + ((bx > ax) - (bx < ax)) * i, ay + ((by > ay) - (by < ay)) * i))
    return r
