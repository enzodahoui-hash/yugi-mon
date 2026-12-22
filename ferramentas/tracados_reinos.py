# -*- coding: utf-8 -*-
"""Fase M1/M2 (docs/briefings/reinos-vivos-e-casa.md): um traçado próprio para os bairros de cada capital,
o marco do centro, casas variadas (12 a 20, com recuo e enfeite na frente), 2 a 3 casas que abrem por dentro,
moradores (15 a 25 por capital) com papel e rotina, e os pequenos pedidos.

O "núcleo cívico" não muda de lugar em nenhum reino: escola no alto, praça, a fileira de prédios da rua 31
(ginásio, santuário das fendas e as 3 lojas, ligados por gerar_interiores_extra.py nas portas 19, 25, 30, 41 e 46),
a avenida (colunas 35-36) e o Portão dos Reinos no sul. O que muda por reino é tudo da rua 31 para baixo:
forma dos bairros, ruas, água, enfeites e a peça marcante de cada cidade.
"""
import math

AV = (35, 36)
X0, X1 = 4, 67          # largura útil dos bairros
Y0, Y1 = 32, 45         # faixa dos bairros (a rua 31 e as zonas selvagens do sul ficam de fora)
CANAL = (37, 38)        # linhas do canal/rio nos reinos com "canal" ou "mar"

# papéis dos 6 moradores de cada reino (mesma ordem da tabela E do briefing)
PAPEIS_MORADORES = {
    "fogo": ["artesao", "crianca", "guarda", "comerciante", "morador", "aluno"],
    "agua": ["artesao", "crianca", "viajante", "comerciante", "guarda", "morador"],
    "floresta": ["artesao", "morador", "crianca", "comerciante", "guarda", "morador"],
    "neve": ["viajante", "crianca", "guarda", "comerciante", "morador", "morador"],
    "pantano": ["artesao", "comerciante", "crianca", "artesao", "guarda", "morador"],
    "vento": ["artesao", "crianca", "guarda", "viajante", "comerciante", "morador"],
    "pedra": ["artesao", "comerciante", "crianca", "guarda", "artesao", "morador"],
}
# quem fala em cada reino (na ordem de cfg["aldeoes"])
SPRITES_FALANTES = {
    "fogo": ["morador_fogo_1", "morador_fogo_3", "aluna_1", "lojista"],
    "agua": ["morador_agua_1", "morador_agua_3", "aluno_1", "morador_agua_2"],
    "floresta": ["morador_floresta_2", "morador_floresta_1", "aluna_1", "lojista"],
    "neve": ["morador_neve_1", "morador_neve_2", "aluno_1", "morador_neve_4"],
    "pantano": ["morador_pantano_2", "morador_pantano_1", "aluna_1", "lojista"],
    "vento": ["morador_fogo_4", "morador_vento_2", "aluno_1", "morador_vento_5"],
    "pedra": ["morador_pedra_1", "morador_pedra_5", "aluna_1", "lojista"],
}
NOMES_PAPEL = {"artesao": "Artesã", "crianca": "Criança", "guarda": "Guarda", "comerciante": "Comerciante",
               "morador": "Morador", "aluno": "Aluno", "viajante": "Viajante"}
NOME_ARTESAO = {"fogo": "Ferreira", "agua": "Pescador", "floresta": "Lenhador", "neve": "Caçadora",
                "pantano": "Barqueiro", "vento": "Moleiro", "pedra": "Mineiro"}


# ---------------------------------------------------------------- peças em comum

def limpar(G, canal):
    """Apaga a faixa dos bairros (rua 44, casas e enfeites genéricos) para o traçado do reino."""
    for y in range(Y0, Y1 + 1):
        for x in range(X0, X1 + 1):
            if x in AV:
                continue
            if canal and y in CANAL:
                continue
            G.g[y][x] = "."
    for y in range(Y0, Y1 + 1):
        for x in AV:
            if not (canal and y in CANAL):
                G.g[y][x] = "="


def rua(G, x0, y0, x1, y1, c="="):
    """Rua em L (primeiro na horizontal); não pinta por cima de água, prédios ou ponte."""
    passo = 1 if x1 >= x0 else -1
    for x in range(x0, x1 + passo, passo):
        if G.get(x, y0) in ".,\"T" or G.get(x, y0) == c:
            G.put(x, y0, c)
    passo = 1 if y1 >= y0 else -1
    for y in range(y0, y1 + passo, passo):
        if G.get(x1, y) in ".,\"T" or G.get(x1, y) == c:
            G.put(x1, y, c)


def ponte(G, x, ys, c="_"):
    for y in ys:
        G.put(x, y, c)


def casa(G, x, yb, letra="C", livre=".,\"=T"):
    """Casa 4x2 com a porta embaixo (x+2, yb) e 2 linhas livres para o telhado. Retorna a porta ou None."""
    for yy in range(yb - 3, yb + 1):
        for xx in range(x, x + 4):
            if G.get(xx, yy) not in ".,\"T":
                return None
    G.area(x, yb - 3, x + 3, yb - 2, ".")
    G.area(x, yb - 1, x + 3, yb, letra)
    porta = (x + 2, yb)
    G.put(*porta, {"C": "d", "I": "i"}[letra])
    if G.get(porta[0], porta[1] + 1) in ".,\"T":
        G.put(porta[0], porta[1] + 1, ".")
    return porta


def enfeite_frente(G, rng, x, yb, rua_props, tema):
    """Cada casa tem um detalhe diferente na frente (cerca, barril, banco, vaso, varal, lenha...)."""
    opcoes = ["k", "n", "f", "h", "q"] + list(rua_props)
    # só ao lado da casa, nunca na rua nem colado numa passagem (não pode fechar o caminho)
    for lado in rng.sample([x - 1, x + 4], 2):
        if G.get(lado, yb) in ".," and G.get(lado, yb + 1) not in "=_" and G.get(lado, yb - 1) in ".,CI":
            G.put(lado, yb, rng.choice(opcoes))
            return


def fileira(G, rng, xs, yb, rua_y, rua_props, tema, recuo=True, sobrados=()):
    """Fileira de casas com recuo alternado (porta em yb ou yb-1) ligadas à rua rua_y."""
    portas = []
    for i, x in enumerate(xs):
        yy = yb - (1 if recuo and rng.random() < 0.4 else 0)
        letra = "I" if x in sobrados else "C"
        p = casa(G, x, yy, letra)
        if p is None:
            continue
        portas.append(p)
        for y in range(p[1] + 1, rua_y):
            if G.get(p[0], y) in ".,\"":
                G.put(p[0], y, "=")
        enfeite_frente(G, rng, x, yy, rua_props, tema)
    return portas


def arvores_soltas(G, rng, n, chao=".,", letra="T", ret=(X0, Y0, X1, Y1)):
    x0, y0, x1, y1 = ret
    for _ in range(n * 6):
        if n <= 0:
            break
        x, y = rng.randint(x0, x1), rng.randint(y0, y1)
        if G.get(x, y) in chao and all(G.get(x + dx, y + dy) not in "dCIi=" for dx in (-1, 0, 1) for dy in (-1, 0, 1, 2)):
            G.put(x, y, letra)
            n -= 1


# ---------------------------------------------------------------- um traçado por reino

def tracado_fogo(G, rng, ctx):
    """Anéis em volta de uma cratera; bairro dos ferreiros a oeste com casas de basalto coladas; ruas em degraus."""
    rp = ctx["rua"]
    portas = []
    # ferreiros: casas coladas (sem vão) e bigornas na rua de baixo
    portas += fileira(G, rng, [5, 9, 13, 17, 21, 25], 35, 36, [], "fogo", recuo=False)
    rua(G, 4, 36, 34, 36)
    big = ctx["letra"].get("bigorna")
    carv = ctx["letra"].get("barril_carvao")
    for (x, y, l) in [(30, 34, big), (32, 34, big), (31, 33, carv), (33, 35, carv)]:
        if l and G.get(x, y) == ".":
            G.put(x, y, l)          # pátio da forja ao lado das casas dos ferreiros
    # leste do rio: cratera com mureta e casas em anel, em degraus
    cx, cy = 53, 41
    for y in range(39, 46):
        for x in range(42, 66):
            d = ((x - cx) / 7.5) ** 2 + ((y - cy) / 2.2) ** 2
            if d < 1.0:
                G.put(x, y, "~")
            elif d < 1.6 and G.get(x, y) == ".":
                G.put(x, y, "f")
    for x in (44, 61):
        G.put(x, 41, "f")
    portas += fileira(G, rng, [39, 44, 49, 54, 59], 35, 36, rp, "fogo", recuo=True)
    rua(G, 37, 36, 66, 36)
    # sul do rio a oeste: degraus (cada casa uma linha mais baixa)
    for i, x in enumerate([6, 12, 18, 24, 29]):
        p = casa(G, x, 41 + (i % 3), "C")
        if p:
            portas.append(p)
            rua(G, p[0], p[1] + 1, p[0], 45)
            enfeite_frente(G, rng, x, p[1], rp, "fogo")
    rua(G, 4, 45, 34, 45)
    ponte(G, 11, CANAL)
    rua(G, 11, 36, 11, 36)
    rua(G, 11, 39, 11, 40)
    ponte(G, 59, CANAL)
    rua(G, 59, 36, 59, 36)
    rua(G, 59, 39, 59, 39)
    G.put(59, 40, "=") if G.get(59, 40) == "." else None
    return portas


def tracado_agua(G, rng, ctx):
    """Ilhas ligadas por pontes: dois canais cortam os bairros; casas sobre palafitas na beira da água."""
    rp = ctx["rua"]
    portas = []
    for xc in (22, 49):
        for y in range(Y0, Y1 + 1):
            for x in (xc, xc + 1):
                if G.get(x, y) in ".,\"=":
                    G.put(x, y, "~")
    portas += fileira(G, rng, [6, 11, 16], 35, 36, rp, "agua")
    portas += fileira(G, rng, [26, 30], 35, 36, rp, "agua")
    portas += fileira(G, rng, [39, 44], 35, 36, rp, "agua")
    portas += fileira(G, rng, [53, 58, 63], 35, 36, rp, "agua", sobrados=(58,))
    for (a, b) in [(4, 34), (37, 66)]:
        rua(G, a, 36, b, 36)
    for x in (22, 23, 49, 50):
        G.put(x, 36, "_")
    portas += fileira(G, rng, [6, 11, 16], 43, 44, rp, "agua")
    portas += fileira(G, rng, [26, 30], 43, 44, rp, "agua", sobrados=(30,))
    portas += fileira(G, rng, [39, 44], 43, 44, rp, "agua")
    portas += fileira(G, rng, [53, 58, 63], 43, 44, rp, "agua")
    for (a, b) in [(4, 34), (37, 66)]:
        rua(G, a, 44, b, 44)
    for x in (22, 23, 49, 50):
        G.put(x, 44, "_")
    for x in (11, 59):
        ponte(G, x, CANAL)
        rua(G, x, 39, x, 41)
    # barcos atracados nos canais
    for (x, y) in [(22, 33), (50, 41), (23, 40)]:
        if G.get(x, y) == "~":
            G.put(x, y, "5")
    return portas


def tracado_floresta(G, rng, ctx):
    """Vilas em clareiras ligadas por trilhas sinuosas (sem rua reta); árvores densas entre as casas."""
    rp = ctx["rua"]
    portas = []
    # trilha sinuosa de oeste a leste, cruzando a avenida
    pts = []
    for x in range(X0, X1 + 1):
        y = int(round(39 + 2.6 * math.sin(x / 6.0)))
        pts.append((x, y))
    for (x, y) in pts:
        if x not in AV:
            G.put(x, y, "=")
            if G.get(x - 1, y) != "=" and x - 1 >= X0 and (x - 1) not in AV:
                G.put(x, y, "=")
    for i in range(1, len(pts)):
        (xa, ya), (xb, yb) = pts[i - 1], pts[i]
        for y in range(min(ya, yb), max(ya, yb) + 1):
            if xb not in AV:
                G.put(xb, y, "=")
    # clareiras: casas acima e abaixo da trilha, cada uma num recuo diferente
    for x in [5, 10, 16, 23, 28, 39, 45, 51, 57, 62]:
        ytr = int(round(39 + 2.6 * math.sin((x + 2) / 6.0)))
        cima = rng.random() < 0.5 or x in (5, 28, 51)
        yb = ytr - 1 - rng.randint(0, 1) if cima else min(Y1, ytr + 4 + rng.randint(0, 1))
        p = casa(G, x, yb, "C")
        if p:
            portas.append(p)
            if cima:
                rua(G, p[0], p[1] + 1, p[0], ytr)
            else:
                # da frente da porta, contorna a casa pelo lado esquerdo e sobe até a trilha
                rua(G, p[0], p[1] + 1, x - 1, ytr)
            enfeite_frente(G, rng, x, p[1], rp, "floresta")
    # ligações com a rua 31
    for x in (11, 59):
        rua(G, x, 32, x, int(round(39 + 2.6 * math.sin(x / 6.0))))
    arvores_soltas(G, rng, 70)
    return portas


def tracado_neve(G, rng, ctx):
    """Cidade murada e compacta: muralha de pedra em volta dos bairros, ruas estreitas e tortas, casas juntas."""
    rp = ctx["rua"]
    portas = []
    for x in range(X0, X1 + 1):
        if x not in AV and x not in (11, 59):
            G.put(x, Y1, "r")
    for y in range(Y0, Y1 + 1):
        for x in (X0, X1):
            if G.get(x, y) not in "=_~":
                G.put(x, y, "r")
    # ruas tortas: cada trecho muda de linha
    for (a, b, y) in [(5, 14, 36), (15, 22, 37), (23, 34, 36), (37, 46, 37), (47, 55, 36), (56, 66, 37)]:
        rua(G, a, y, b, y)
        rua(G, b, y, b, 36 if y == 37 else 37)
    for (a, b, y) in [(5, 18, 44), (19, 34, 43), (37, 50, 43), (51, 66, 44)]:
        rua(G, a, y, b, y)
        rua(G, b, y, b, 43 if y == 44 else 44)
    portas += fileira(G, rng, [5, 9, 13, 17, 21, 25, 29], 34, 36, rp, "neve", recuo=False, sobrados=(13, 25))
    portas += fileira(G, rng, [38, 42, 46, 50, 54, 58, 62], 34, 37, rp, "neve", recuo=False, sobrados=(46,))
    portas += fileira(G, rng, [5, 10, 15, 20, 25, 29], 41, 43, rp, "neve", recuo=True)
    portas += fileira(G, rng, [38, 43, 48, 53, 58, 63], 41, 44, rp, "neve", recuo=True)
    for x in (11, 59):
        rua(G, x, 32, x, Y1)
    return portas


def tracado_pantano(G, rng, ctx):
    """Palafitas sobre o brejo: poças de água em toda parte e passarelas de madeira no lugar das ruas."""
    rp = ctx["rua"]
    portas = []
    portas += fileira(G, rng, [5, 16, 22, 28], 34, 36, rp, "pantano")
    portas += fileira(G, rng, [39, 45, 51, 62], 34, 36, rp, "pantano", sobrados=(51,))
    portas += fileira(G, rng, [5, 13, 20, 27], 43, 44, rp, "pantano")
    portas += fileira(G, rng, [40, 47, 53, 62], 43, 44, rp, "pantano")
    # o brejo vem depois das casas: poças só onde não encosta em casa, porta ou passagem
    for y in range(Y0, Y1 + 1):
        for x in range(X0, X1 + 1):
            if x in AV or y in CANAL or y in (36, 44) or x in (11, 59):
                continue
            if G.get(x, y) != "." or G.ruido(x * 1.7, y * 1.7, 2.2) <= 0.3:
                continue
            if any(G.get(x + dx, y + dy) in "CIdi=N" for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                continue
            G.put(x, y, "~")
    for y in (36, 44):
        for x in range(X0, X1 + 1):
            if x not in AV and G.get(x, y) in ".~,\"":
                G.put(x, y, "_")        # passarela
    for x in (11, 59):
        for y in range(Y0, Y1 + 1):
            if G.get(x, y) in ".~,\"":
                G.put(x, y, "_")
    for x in (11, 59):
        ponte(G, x, CANAL)
    return portas


def tracado_vento(G, rng, ctx):
    """Platôs em alturas diferentes: escarpas cortam os bairros e só se passa pelas escadas."""
    rp = ctx["rua"]
    portas = []
    for x in range(X0, X1 + 1):
        if x in AV:
            continue
        y = 38 if x < 35 else 39
        G.put(x, y, "^")
        G.put(x, y + 1, "^") if x % 9 == 0 else None
    for x in (11, 23, 48, 59):        # escadas
        for y in (38, 39, 40):
            if G.get(x, y) == "^":
                G.put(x, y, "=")
    portas += fileira(G, rng, [5, 15, 26], 35, 36, rp, "vento", sobrados=(15,))
    portas += fileira(G, rng, [39, 44, 52, 62], 35, 36, rp, "vento")
    rua(G, 4, 36, 34, 36)
    rua(G, 37, 36, 66, 36)
    portas += fileira(G, rng, [5, 13, 18, 27], 43, 44, rp, "vento")
    portas += fileira(G, rng, [40, 50, 55, 62], 43, 44, rp, "vento", sobrados=(50,))
    rua(G, 4, 44, 34, 44)
    rua(G, 37, 44, 66, 44)
    for x in (11, 23, 48, 59):
        rua(G, x, 36, x, 44)
    # moinhos e bandeiras nos platôs
    for (x, y) in [(31, 34), (8, 41), (65, 41), (46, 34)]:
        if G.get(x, y) == ".":
            G.put(x, y, rng.choice(rp) if rp else "f")
    return portas


def tracado_pedra(G, rng, ctx):
    """Cidade num cânion em terraços: cada fileira de casas fica num degrau de pedra; trilhos até a pedreira."""
    rp = ctx["rua"]
    portas = []
    for (x0, x1, y) in [(4, 34, 37), (37, 67, 38), (4, 20, 41), (51, 67, 42)]:
        for x in range(x0, x1 + 1):
            if x not in AV:
                G.put(x, y, "^")
    for x in (11, 27, 44, 59, 16, 55):   # rampas entre os terraços
        for y in range(36, 43):
            if G.get(x, y) == "^":
                G.put(x, y, "=")
    portas += fileira(G, rng, [5, 15, 21, 28], 35, 36, rp, "pedra", sobrados=(21,))
    portas += fileira(G, rng, [39, 46, 52, 62], 36, 37, rp, "pedra")
    rua(G, 4, 36, 34, 36)
    rua(G, 37, 37, 66, 37)
    portas += fileira(G, rng, [22, 28], 39, 40, rp, "pedra")
    rua(G, 21, 40, 34, 40)
    portas += fileira(G, rng, [5, 13, 39, 45], 44, 45, rp, "pedra")
    rua(G, 4, 45, 34, 45)
    rua(G, 37, 45, 50, 45)
    for x in (11, 27, 44, 59, 16, 55):
        rua(G, x, 36, x, 45 if x < 50 else 42)
    rua(G, 55, 42, 59, 42)
    return portas


TRACADOS = {"fogo": tracado_fogo, "agua": tracado_agua, "floresta": tracado_floresta, "neve": tracado_neve,
            "pantano": tracado_pantano, "vento": tracado_vento, "pedra": tracado_pedra}


# ---------------------------------------------------------------- moradores (M2)

def caminho_bfs(G, a, b, passa):
    """Caminho por células passáveis de a até b; devolve só os cantos (o jogo anda em linha reta entre eles)."""
    from collections import deque
    ant = {a: None}
    q = deque([a])
    while q:
        c = q.popleft()
        if c == b:
            break
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n not in ant and G.dentro(*n) and G.get(*n) in passa:
                ant[n] = c
                q.append(n)
    if b not in ant:
        return None
    pts = []
    c = b
    while c is not None:
        pts.append(c)
        c = ant[c]
    pts.reverse()
    cantos = [pts[0]]
    for i in range(1, len(pts) - 1):
        if (pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]) != (pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]):
            cantos.append(pts[i])
    cantos.append(pts[-1])
    return cantos


def rotina(G, rng, pontos, passa):
    """Rotina de 2 a 4 paradas (casa → praça → trabalho...): os cantos do caminho entre elas, ida e volta."""
    trajeto = []
    for i in range(len(pontos) - 1):
        c = caminho_bfs(G, pontos[i], pontos[i + 1], passa)
        if c is None:
            return None
        trajeto += c if not trajeto else c[1:]
    return trajeto


# ---------------------------------------------------------------- falas (data/falas_npc.json) e pedidos

FALAS_GERAIS = {
    "morador": ["Moro aqui desde pequeno. Cada estação os Místicos mudam de lugar, sabia?",
                "Dizem que quem gira os totens todo dia acha mais coisa. Eu nunca tenho paciência.",
                "Se você cansar, a cama de casa cura todo o time. Simples assim.",
                "Minha avó jurava que já viu um Místico brilhando de outra cor. Cintilante, ela dizia."],
    "crianca": ["Quando eu crescer vou ter um Místico enorme! Maior que a escola!",
                "Aposto corrida até a praça! …Ah, você é aprendiz, não vale.",
                "Você já viu um dragão de verdade? Eu vi um no céu. Juro!",
                "Minha mãe disse que não posso entrar na grama alta sozinho."],
    "guarda": ["Tudo calmo por aqui. Fique de olho nas fendas que se abrem perto da cidade.",
               "Aprendiz, mantenha seus Místicos curados antes de sair da cidade.",
               "Ouvi falar de magos de capa escura rondando os reinos. Cuidado."],
    "comerciante": ["Selos e poções na praça e no Mercado. Quem vai longe leva de sobra!",
                    "Preço bom é preço justo. Mas para aprendiz eu faço um desconto… de sorriso.",
                    "Os totens dão selos de graça, mas não dão conselho. Esse eu dou: compre poções."],
    "artesao": ["Trabalho com as mãos e com magia. Uma sem a outra não serve.",
                "Aço Negro bom vem das pedras mais fundas. Bata com paciência."],
    "aluno": ["A prova da escola é difícil, mas a Liga do ginásio é pior!",
              "Estou estudando as fraquezas dos elementos. Tem tanta coisa!"],
    "viajante": ["Já passei por seis reinos. Cada capital tem um jeito de viver.",
                 "O Portão dos Reinos leva longe, mas só se você tiver força para chegar."],
}

FALAS_REINO = {
    "fogo": {"artesao": ["A forja aberta do centro nunca apaga. Nem nas noites de chuva.", "Bigorna boa canta quando o martelo acerta."],
             "crianca": ["Eu levo o carvão da ferreira em troca de um pão quente!"],
             "morador": ["As casas de basalto seguram o calor da cratera. No inverno é uma beleza."],
             "guarda": ["Não chegue perto da mureta da cratera. A lava não perdoa."],
             "comerciante": ["Especiarias de Brasária! Ardem na língua e aquecem o coração."]},
    "agua": {"artesao": ["A maré está boa hoje. As redes voltaram cheias.", "Barco bem amarrado não foge na cheia."],
             "crianca": ["Eu pego conchas embaixo das pontes! Quer uma?"],
             "morador": ["Aqui se anda mais de ponte do que de rua. Você se acostuma."],
             "guarda": ["O farol guia os barcos e os aprendizes perdidos."],
             "comerciante": ["Peixe fresco do cais! Bom para você, melhor ainda para o seu Místico."]},
    "floresta": {"artesao": ["Só corto árvore velha. A floresta dá, a gente agradece.", "As trilhas daqui não são retas: quem manda é a raiz."],
                 "crianca": ["Meu estilingue é de galho de árvore-mãe! Dá sorte!"],
                 "morador": ["A árvore-mãe escuta. Se você falar baixinho, ela responde com o vento."],
                 "guarda": ["Siga as trilhas. Quem sai delas acaba falando com cogumelos."],
                 "comerciante": ["Ervas, raízes e chás! Bons para curar e para pensar."]},
    "neve": {"artesao": ["A caçada é longa no vale. Agasalhe bem seus Místicos.", "Lenha seca vale ouro aqui dentro da muralha."],
             "crianca": ["O lago congelado é o melhor lugar para patinar! Você sabe patinar?"],
             "morador": ["As ruas são tortas para cortar o vento. Funciona, viu?"],
             "guarda": ["A muralha segura o vento e os curiosos. Bem-vindo, aprendiz."],
             "comerciante": ["Chá quente! Esquenta a mão e a coragem."]},
    "pantano": {"artesao": ["Passarela de madeira rangendo é sinal de que está firme.", "Barco de junco não afunda: ele boia por teimosia."],
                "crianca": ["Esse sapo no meu ombro é meu melhor amigo. Ele não fala, mas entende."],
                "morador": ["A névoa daqui esconde muita coisa. Inclusive Místicos raros."],
                "guarda": ["De noite as lanternas penduradas mostram o caminho. Não saia delas."],
                "comerciante": ["Ervas do brejo curam o que a cidade grande nem conhece."]},
    "vento": {"artesao": ["O moinho gira, a farinha sai e eu canto junto.", "Lá em cima do platô o vento é mais forte. E mais bonito."],
              "crianca": ["Minha pipa já chegou mais alto que o moinho gigante!"],
              "morador": ["Aqui se sobe escada o dia inteiro. As pernas agradecem… depois."],
              "guarda": ["Segure o chapéu nas pontes. Já perdi três."],
              "comerciante": ["Tecidos leves que dançam com o vento! Olhe só esse azul."]},
    "pedra": {"artesao": ["Pedra boa avisa antes de rachar. É só escutar.", "O elevador da mina sobe e desce o dia todo. Eu também."],
              "crianca": ["Meu vagonete de brinquedo é o mais rápido do cânion!"],
              "morador": ["Moramos em terraços: cada degrau é uma rua."],
              "guarda": ["Armadura de pedra pesa, mas ninguém passa."],
              "comerciante": ["Joias do cânion! Brilham mais que aço polido."]},
}


def dicas_do_reino(cfg, zonas_finais, nome_especie):
    """Falas úteis: onde aparece tal Místico, totens, fendas e a Liga."""
    d = []
    for nome_z, esp in zonas_finais:
        if esp:
            e = esp[len(nome_z) % len(esp)]
            d.append("Já vi %s lá pelos lados de \"%s\". Vale a pena procurar." % (nome_especie(e), nome_z))
    d.append("Os totens rúnicos de %s giram de novo em 3 minutos. Dá para fazer uma volta pela cidade." % cfg["cidade"])
    d.append("Quando o céu racha perto da cidade é uma fenda de raid. O Santuário das Fendas sabe quais estão abertas.")
    d.append("O Ginásio do Reino tem a Liga de %s: 5 duelos seguidos, sem curar no meio." % cfg["cidade"])
    return d


def pedidos_do_reino(tema, cfg, npcs_pedido, nome_el):
    """3 pequenos pedidos por reino, no sistema de missões (giver = o morador)."""
    el = tema
    modelos = [
        ({"tipo": "capturar", "quantidade": 2, "elemento": el}, "Capture 2 Místicos de %s." % nome_el,
         "Queria ver de perto os Místicos de %s que vivem fora da cidade. Pode capturar 2 para mim?" % nome_el,
         {"aco_negro": 250, "itens": {"selo_prata": 2}}),
        ({"tipo": "vencer", "quantidade": 5, "elemento": el}, "Vença 5 Místicos selvagens de %s." % nome_el,
         "Os selvagens de %s andam agitados perto das casas. Vença 5 deles para acalmar a região?" % nome_el,
         {"aco_negro": 300, "itens": {"super_pocao": 2}}),
        ({"tipo": "coletar", "quantidade": 3}, "Colha 3 vezes nos arbustos de frutas.",
         "Os arbustos dos campos estão carregados e minhas costas não ajudam. Colha 3 vezes para mim?",
         {"aco_negro": 200, "itens": {"jabuticaba_runica": 2}}),
    ]
    r = {}
    for i, (pid, nome_npc, pessoa) in enumerate(npcs_pedido):
        obj, texto, fala, rec = modelos[i % len(modelos)]
        r[pid] = {"titulo": "Pedido: %s" % nome_npc,
                  "giver": "npc_" + pid, "giver_nome": "%s de %s" % (nome_npc, cfg["cidade"]),
                  "texto": texto, "fala": pessoa.get("pede", fala), "agradece": pessoa.get("agradece", "Que ajuda boa! Leve isto, é de coração."),
                  "objetivo": obj, "recompensa": dict(rec, xp_mago=150), "proxima": ""}
    return r
