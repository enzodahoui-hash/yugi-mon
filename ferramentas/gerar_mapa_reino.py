#!/usr/bin/env python3
"""Gera o mapa do primeiro reino (100x70) e o interior da casa do jogador.

O mapa é uma grade de caracteres (legenda no JSON). Dá para editar o JSON à mão
depois; rodar o script de novo sobrescreve. Uso:
    python3 ferramentas/gerar_mapa_reino.py
"""
import json
import math
import os
import random

SAIDA = os.path.join(os.path.dirname(__file__), "..", "jogo", "data", "mapas")
W, H = 100, 70
rng = random.Random(2026)
g = [["." for _ in range(W)] for _ in range(H)]

LEGENDA = {
    ".": "grama", ",": "flores", '"': "grama alta (encontros)", "=": "caminho de terra",
    ":": "piso de pedra", "g": "cascalho", "~": "água", "_": "ponte", "^": "penhasco",
    "T": "árvore", "P": "pinheiro", "Y": "árvore de outono", "r": "rocha", "f": "cerca",
    "s": "placa", "l": "poste de luz", "R": "pilar antigo", "Q": "pilar quebrado",
    "b": "arbusto de coleta", "w": "pedra de mineração branca", "v": "pedra de mineração verde", "8": "pedra de mineração azul",
    "H": "casa do jogador", "D": "porta da casa do jogador", "C": "casa da vila", "d": "porta de casa da vila",
    "M": "Torre de Ozne", "m": "porta da torre", "F": "fonte", "X": "Portão Selado",
    "O": "Ozne", "N": "aldeão", "S": "início",
    "G": "Salão da Guilda", "u": "porta da Guilda", "Z": "Biblioteca Arcana", "z": "porta da Biblioteca",
    "J": "Santuário de Cura", "j": "porta do Santuário (cura o time)", "V": "Arena de Duelos", "a": "portão da Arena",
    "I": "sobrado", "i": "porta de sobrado", "K": "barraca do mercado (loja)", "U": "estátua", "n": "banco",
    "q": "poço", "k": "barris e caixas", "h": "cerca viva",
    "E": "Academia Arcana", "x": "porta da Academia", "1": "Entrada das Minas", "2": "boca da mina",
    "3": "Templo em ruínas", "4": "porta do templo",
    "5": "barco a remo", "6": "redes e boias", "7": "âncora",
    "o": "trilho (vertical)", "y": "trilho (horizontal)", "W": "vagonete de minério", "p": "lanterna da mina",
    "B": "caixote de minério", "A": "pilha de pedras", "e": "cristais do veio azul",
}


def dentro(x, y):
    return 0 <= x < W and 0 <= y < H


def put(x, y, c, so_em=None):
    if dentro(x, y) and (so_em is None or g[y][x] in so_em):
        g[y][x] = c


def area(x0, y0, x1, y1, c, so_em=None):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, c, so_em)


def ruido(x, y, s=0.0):
    return (math.sin(x * 0.37 + s) + math.sin(y * 0.29 + s * 1.7) + math.sin((x + y) * 0.21 + s * 0.6)) / 3.0


def arvore():
    return rng.choice("TTP") if rng.random() < 0.8 else "P"


# ------------------------------------------------------------------ bordas e florestas
for y in range(H):
    for x in range(W):
        borda = min(x, y, W - 1 - x, H - 1 - y)
        if borda < 2 or (borda < 4 and ruido(x, y, 3) > -0.1):
            g[y][x] = arvore()

# Floresta Sussurrante (oeste)
for y in range(12, 52):
    for x in range(3, 34):
        n = ruido(x, y, 1.0)
        if n > 0.05 and rng.random() < 0.85:
            g[y][x] = "P" if rng.random() < 0.6 else "T"
        elif n < -0.35 and rng.random() < 0.8:
            g[y][x] = '"'

# Campo das Flores (sudoeste)
for y in range(53, 67):
    for x in range(4, 37):
        if g[y][x] == ".":
            r = rng.random()
            if ruido(x, y, 5) > 0.25:
                g[y][x] = '"'
            elif r < 0.45:
                g[y][x] = ","
            elif r < 0.48:
                g[y][x] = "Y"

# Ruínas Antigas (norte)
area(36, 4, 60, 18, ".", so_em="TP")
for y in range(5, 18):
    for x in range(37, 60):
        if ruido(x, y, 7) > 0.2 and rng.random() < 0.7:
            g[y][x] = ":"
        elif rng.random() < 0.18:
            g[y][x] = '"'
for x in range(40, 58, 3):
    for y in (7, 13):
        g[y][x] = "R" if rng.random() < 0.55 else "Q"
area(45, 9, 52, 11, ":")

# Rota do Norte (vila -> ruínas): grama alta dos lados
for y in range(20, 36):
    for x in range(38, 62):
        if g[y][x] == "." and ruido(x, y, 9) > 0.15:
            g[y][x] = '"'
        elif g[y][x] == "." and rng.random() < 0.06:
            g[y][x] = rng.choice("TTr")

# ------------------------------------------------------------------ lago e rio
for y in range(3, 31):
    for x in range(62, 98):
        dx, dy = (x - 80) / 15.0, (y - 15) / 10.0
        if dx * dx + dy * dy + ruido(x, y, 2) * 0.35 < 1.0:
            g[y][x] = "~"
# ilhota
area(84, 12, 86, 14, ".")
put(85, 13, "T")
# rio descendo do lago até a lagoa leste da vila
x = 72
for y in range(24, 44):
    for k in range(2):
        put(x + k, y, "~")
    if y % 5 == 0:
        x += rng.choice([-1, 0, 1])
        x = max(66, min(74, x))
# margens do lago com pinheiros
for y in range(2, 33):
    for x in range(60, 99):
        if g[y][x] == "." and rng.random() < 0.08:
            g[y][x] = rng.choice("PPT")

# ------------------------------------------------------------------ Pedreira (leste)
area(76, 36, 96, 62, "g")
for x in range(76, 97):
    put(x, 36, "^"); put(x, 37, "^"); put(x, 62, "^")
for y in range(36, 63):
    put(76, y, "^"); put(77, y, "^"); put(96, y, "^")
# entrada oeste
area(76, 45, 77, 47, "g")
for (x, y) in [(80, 40), (84, 39), (90, 41), (82, 44), (88, 45), (93, 49), (80, 52), (85, 55), (91, 57), (79, 58)]:
    put(x, y, "w")
for (x, y) in [(86, 50), (92, 53), (83, 59), (94, 40), (89, 60)]:
    put(x, y, "v")
# veio azul: pedras azuis desde o começo, para o jogador sentir uma pedra melhor
for (x, y) in [(85, 42), (91, 43)]:
    put(x, y, "8")
for _ in range(12):
    put(rng.randrange(79, 95), rng.randrange(39, 61), "r", so_em="g")

# ------------------------------------------------------------------ caminhos
def caminho_h(y, x0, x1, larg=1):
    for x in range(min(x0, x1), max(x0, x1) + 1):
        for k in range(larg):
            c = g[y + k][x]
            g[y + k][x] = "_" if c == "~" else ("=" if c not in ":g_" else c)


def caminho_v(x, y0, y1, larg=1):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        for k in range(larg):
            c = g[y][x + k]
            g[y][x + k] = "_" if c == "~" else ("=" if c not in ":g_" else c)


caminho_v(50, 10, 44, 2)          # norte: vila -> ruínas
caminho_h(46, 5, 49, 2)           # oeste: vila -> floresta
caminho_h(46, 52, 77, 2)          # leste: vila -> ponte -> pedreira
caminho_v(50, 50, 64, 2)          # sul: vila -> campo
caminho_h(63, 12, 49, 2)          # campo
caminho_v(12, 30, 63, 2)          # trilha da floresta
caminho_h(30, 12, 30, 1)
caminho_v(30, 30, 46, 1)
caminho_h(46, 78, 95, 2)          # dentro da pedreira até o portão
# clareiras com arbustos
for (x, y) in [(16, 28), (24, 36), (8, 40), (20, 20), (28, 50), (18, 58), (30, 60), (44, 24), (57, 28), (64, 34)]:
    area(x - 1, y - 1, x + 1, y + 1, ".", so_em="TP\"")
    put(x, y, "b")

# ------------------------------------------------------------------ Cidade de Ozne
area(29, 33, 70, 62, ".", so_em="TP\",Yr")
area(44, 42, 57, 51, ":")                      # praça
# caminhos das portas até a praça/estradas
caminho_v(45, 40, 41)                          # casa do jogador
caminho_v(55, 39, 41)                          # torre
caminho_h(40, 56, 62)                          # biblioteca
caminho_v(57, 40, 41)
caminho_v(35, 40, 45, 1)                       # guilda -> estrada oeste (M3: a guilda foi 2 tiles para oeste)
caminho_v(33, 44, 45)                          # casa oeste
caminho_h(53, 35, 49)                          # santuário -> estrada sul
caminho_h(57, 52, 63)                          # arena -> estrada sul
caminho_v(61, 45, 45)                          # sobrado leste
caminho_h(59, 42, 49)                          # sobrado sul
area(50, 46, 51, 47, "F")                      # fonte


def predio(x, y, w, h, c, portas):
    area(x, y, x + w - 1, y + h - 1, c)
    for (px_, py_) in portas:
        put(px_, py_, {"H": "D", "M": "m", "C": "d", "E": "x", "1": "2", "3": "4"}.get(c, c.lower()))


# M3: terreno reservado para a casa do jogador crescer até a Mansão Arcana (11x11, colunas 39-49, linhas 29-39);
# o jogo marca a casa do nível atual por cima (Casa.aplicar_exterior)
area(39, 29, 49, 39, ".")
predio(31, 37, 8, 3, "G", [(34, 39), (35, 39)])   # Salão da Guilda
for p in [(34, 39), (35, 39)]:
    put(*p, "u")
predio(43, 38, 4, 2, "H", [(45, 39)])             # sua casa
predio(54, 37, 3, 2, "M", [(55, 38)])             # Torre de Ozne
predio(59, 37, 6, 3, "Z", [(61, 39), (62, 39)])   # Biblioteca Arcana
predio(33, 50, 6, 3, "J", [(35, 52), (36, 52)])   # Santuário de Cura
predio(58, 53, 10, 4, "V", [(62, 56), (63, 56)])  # Arena de Duelos
for p in [(62, 56), (63, 56)]:
    put(*p, "a")
predio(31, 42, 4, 2, "C", [(33, 43)])             # casa oeste
predio(59, 43, 4, 2, "I", [(61, 44)])             # sobrado leste
predio(40, 57, 4, 2, "I", [(42, 58)])             # sobrado sul
# mercado (barracas 2x1) na borda sul da praça
for x in (45, 47, 53, 55):
    area(x, 50, x + 1, 50, "K")
for p in [(47, 43), (53, 43)]:                    # estátuas
    area(p[0], p[1], p[0] + 1, p[1], "U")
for p in [(46, 45), (55, 45), (46, 48), (55, 48)]:
    put(*p, "n")
for p in [(44, 42), (57, 42), (44, 51), (57, 51), (49, 41), (52, 41), (40, 44), (60, 48)]:
    put(*p, "l")
put(42, 48, "q")                                  # poço
for p in [(44, 49), (57, 49), (39, 44), (63, 52)]:
    put(*p, "k")
for x in (47, 48):
    put(x, 40, "h")
for x in (52, 53):
    put(x, 40, "h")
# horta cercada a sudoeste
for x in range(30, 38):
    put(x, 56, "f"); put(x, 61, "f")
for y in range(56, 62):
    put(30, y, "f"); put(37, y, "f")
area(31, 57, 36, 60, ",")
put(37, 58, ".")                                  # portãozinho
# árvores e cercas vivas emoldurando a cidade
for p in [(30, 48), (30, 51), (65, 50), (68, 52), (68, 58), (44, 61), (56, 61), (66, 61), (58, 35)]:  # M3: sem árvores no terreno da casa e na guilda
    put(*p, "T" if (p[0] + p[1]) % 3 else "Y")
for x in range(64, 69):
    put(x, 47, "h", so_em=".")
# placas
PLACAS = {
    (42, 45): "Cidade de Ozne. Guilda, Biblioteca, Santuário, Mercado e Arena.",
    (51, 35): "↑ Academia Arcana · Rota do Norte · Ruínas Antigas",
    (28, 45): "← Floresta Sussurrante",
    (69, 45): "→ Pedreira do Aço Negro · Portão Selado",
    (52, 60): "↓ Campo das Flores",
    (78, 44): "Pedreira do Aço Negro. Pedras brancas e verdes: boas para iniciantes.",
    (47, 19): "Ruínas Antigas. Ninguém lembra quem as construiu.",
}
for (x, y) in PLACAS:
    put(x, y, "s")
put(56, 41, "O")


def limpar(x0, y0, x1, y1, c="."):
    """Abre espaço (sem mexer em água) para um prédio grande e o que ele cobre."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if dentro(x, y) and g[y][x] != "~":
                g[y][x] = c


# Academia Arcana ao norte da cidade, à direita da estrada (sprite 14x11 tiles)
limpar(52, 14, 66, 30)
predio(53, 23, 14, 3, "E", [(59, 25), (60, 25)])
area(59, 26, 60, 26, "=")
area(52, 26, 58, 26, "=")
# Entrada das Minas no paredão norte da pedreira (sprite 8x6 tiles)
predio(84, 38, 8, 2, "1", [(87, 39), (88, 39)])
# área de mineração: trilhos saindo da mina, vagonete, lanternas, caixotes de minério,
# pilhas de pedras e o "veio azul" (cristais brilhando perto das pedras azuis)
for y in range(40, 49):
    put(89, y, "o", so_em="gr")
for x in range(90, 95):
    put(x, 48, "y", so_em="gr")
put(89, 43, "W", so_em="go")
for (x, y) in [(83, 40), (92, 40), (79, 47)]:
    put(x, y, "p", so_em="g")
for (x, y) in [(86, 40), (93, 44), (95, 49)]:
    put(x, y, "B", so_em="g")
for (x, y) in [(80, 43), (95, 52), (78, 56)]:
    put(x, y, "A", so_em="g")
for (x, y) in [(84, 43), (86, 43), (92, 42), (90, 44), (85, 41)]:
    put(x, y, "e", so_em="g")
# Templo em ruínas no meio das Ruínas Antigas (sprite 8x7 tiles)
limpar(41, 4, 48, 11, ":")
predio(41, 10, 8, 2, "3", [(44, 11), (45, 11)])
area(44, 12, 49, 12, "=")
# cantinho da Pescadora, na beira do rio
put(71, 33, "5"); put(69, 35, "6"); put(68, 34, "7")
NPCS = {
    (48, 48): {"nome": "Lia", "sprite": "morador_neve_6", "falas": ["Lia: \"A fonte da praça nunca congela, nem no inverno. Dizem que foi Ozne quem a encantou.\""]},
    (54, 54): {"nome": "Bento", "sprite": "morador_pedra_1", "falas": ["Bento: \"Fui minerar na pedreira e voltei com Aço Negro no bolso. Cada batida rende sempre a mesma coisa... mas às vezes cai algo raro!\""]},
    (63, 45): {"nome": "Iara", "sprite": "morador_pantano_2", "falas": ["Iara: \"Na grama alta os Místicos sentem a sua presença. Quanto maior sua Percepção, mais deles aparecem.\"", "Iara: \"Se o seu time cair, o Santuário de Cura ou a sua cama resolvem.\""]},
    (51, 49): {"nome": "Mercadora", "sprite": "morador_fogo_4", "falas": ["Mercadora: \"As barracas aceitam Aço Negro! Selos, poções e reviver para a sua jornada.\""]},
    (38, 41): {"nome": "Guarda", "sprite": "guarda", "falas": ["Guarda: \"O Salão da Guilda só abre as portas para magos de classe Iniciado ou acima.\""]},
    (20, 46): {"nome": "Caçador", "sprite": "explorador", "falas": ["Caçador: \"Esta floresta sussurra à noite. Os Místicos de Floresta e Pântano adoram a umidade daqui.\""]},
    (70, 34): {"nome": "Pescadora", "sprite": "morador_agua_2", "falas": ["Pescadora: \"O Lago Espelhado reflete o céu de um jeito estranho... como se houvesse outro mundo embaixo.\""]},
    # personagens da história (arte em jogo/arte/mapa e retratos em jogo/arte/personagens)
    (62, 26): {"nome": "Diretora Ilvara", "sprite": "diretora_ilvara", "falas": [
        "{neutro}Diretora Ilvara: \"Então você é o novo aprendiz de Ozne. Sou Ilvara, diretora da Academia Arcana.\"",
        "{aprovacao}Diretora Ilvara: \"Mostre disciplina e um vínculo forte com seus Místicos, e as portas da Academia se abrirão.\"",
        "{preocupada}Diretora Ilvara: \"...E tome cuidado com quem você confia. Nem todo mestre ensina por bondade.\""]},
    (65, 57): {"nome": "Darian", "sprite": "darian", "falas": [
        "{arrogante}Darian: \"Você? Aprendiz do Ozne? Hah. Meu Místico derrotaria o seu antes do primeiro turno.\"",
        "{irritado}Darian: \"Quando a Arena abrir, eu vou provar quem é o melhor da turma.\""]},
    (59, 49): {"nome": "Lina", "sprite": "lina", "falas": [
        "{feliz}Lina: \"Oi! Você é novo por aqui? Eu sou a Lina! Vamos ser da mesma turma na Academia!\"",
        "{corajosa}Lina: \"Se o Darian implicar com você, me chama. Eu não tenho medo dele!\""]},
    (60, 49): {"nome": "Tobi", "sprite": "tobi", "falas": [
        "{neutro}Tobi: \"A-ah, oi... Eu sou o Tobi. Estou estudando a roda dos elementos.\"",
        "{pensativo}Tobi: \"Cada elemento vence os dois seguintes na roda: Fogo vence Floresta e Neve, Floresta vence Neve e Pântano...\""]},
    (39, 40): {"nome": "Prof. Brann", "sprite": "prof_brann", "falas": [
        "{neutro}Prof. Brann: \"Sou Brann, professor de Fogo da Academia. Vim à cidade buscar Aço Negro para a forja.\"",
        "{explicando}Prof. Brann: \"Uma dica: Místicos de Fogo queimam Floresta e Neve, mas sofrem contra Água e Pedra.\"",
        "{orgulhoso}Prof. Brann: \"Treine bastante. Quero ver você na minha turma!\""]},
    # professores na frente da Academia Arcana
    (54, 28): {"nome": "Profa. Maré", "sprite": "profa_mare", "falas": [
        "{neutro}Profa. Maré: \"Sou Maré, professora de Água. A água sempre encontra um caminho.\"",
        "{explicando}Profa. Maré: \"Água vence Pedra e Fogo. Mas cuidado com Pântano e Vento: eles nos vencem.\""]},
    (56, 28): {"nome": "Prof. Silvo", "sprite": "prof_silvo", "falas": [
        "{neutro}Prof. Silvo: \"Silvo, professor de Floresta. Escute as árvores: elas lembram de tudo.\"",
        "{explicando}Prof. Silvo: \"Floresta vence Neve e Pântano, mas teme Fogo e Pedra.\""]},
    (58, 29): {"nome": "Profa. Hela", "sprite": "profa_hela", "falas": [
        "{neutro}Profa. Hela: \"Hela, de Neve. Paciência e frieza vencem mais batalhas que a pressa.\"",
        "{explicando}Profa. Hela: \"Neve congela Pântano e Vento. Fogo e Floresta são o nosso problema.\""]},
    (61, 29): {"nome": "Prof. Lodo", "sprite": "prof_lodo", "falas": [
        "{neutro}Prof. Lodo: \"Lodo, de Pântano. Hehe, nem tudo que borbulha é perigoso... quase nada.\"",
        "{explicando}Prof. Lodo: \"Pântano vence Vento e Água. Fuja de Floresta e Neve.\""]},
    (63, 28): {"nome": "Profa. Brisa", "sprite": "profa_brisa", "falas": [
        "{neutro}Profa. Brisa: \"Brisa, de Vento. Leve e rápida, sempre um passo à frente.\"",
        "{explicando}Profa. Brisa: \"Vento vence Água e Pedra, mas sofre contra Neve e Pântano.\""]},
    (65, 28): {"nome": "Prof. Dorn", "sprite": "prof_dorn", "falas": [
        "{neutro}Prof. Dorn: \"Dorn, de Pedra. As runas nos meus braços contam cada batalha que venci.\"",
        "{explicando}Prof. Dorn: \"Pedra vence Fogo e Floresta. Água e Vento nos desgastam.\"",
        "{orgulhoso}Prof. Dorn: \"Volte forte, aprendiz, e eu te ensino a forjar Aço Negro.\""]},
}
for (x, y) in NPCS:
    put(x, y, "N")
put(45, 41, "S")
# portão selado (2x2) no extremo leste da pedreira
area(94, 45, 95, 46, "X")
area(96, 44, 96, 48, "^")

# ------------------------------------------------------------------ zonas
ZONAS = [
    {"nome": "Cidade de Ozne", "ret": [29, 33, 70, 62], "especies": []},
    {"nome": "Rota do Norte", "ret": [36, 19, 63, 35], "especies": ["brasalim", "ramagal", "ventrilho", "granitor", "gelino"]},
    {"nome": "Ruínas Antigas", "ret": [34, 3, 61, 18], "especies": ["ventrilho", "gelino", "granitor", "fumarel"]},
    {"nome": "Floresta Sussurrante", "ret": [2, 10, 35, 52], "especies": ["ramagal", "lodrako", "ventrilho"]},
    {"nome": "Campo das Flores", "ret": [2, 53, 37, 67], "especies": ["ramagal", "ventrilho", "brasalim", "marevoa"]},
    {"nome": "Lago Espelhado", "ret": [60, 2, 98, 33], "especies": ["marevoa", "gelino", "lodrako"]},
    {"nome": "Pedreira do Aço Negro", "ret": [75, 35, 97, 63], "especies": ["granitor", "brasalim", "fumarel"]},
]


def variedade_ozne(zonas):
    """Fase L2: Ozne com 15+ espécies (só 1ª formas comuns e incomuns dos 7 elementos, por ser o começo).

    Cada zona recebe as 1ª formas dos elementos que combinam com ela até 8 a 12 espécies; os autômatos de
    Metal puro (Latinho, Elmito) e o Orbitom ficam nas Ruínas Antigas.
    """
    esp = json.load(open(os.path.join(SAIDA, "..", "especies.json"), encoding="utf-8"))["especies"]
    pai = {o["evolucao"]["para"]: k for k, o in esp.items() if o.get("evolucao")}
    por_el = {}
    for k, e in esp.items():
        if k in pai or e.get("classe") in ("dragao", "lutador", "automato") or e["raridade"] not in ("comum", "incomum") \
                or e.get("na_natureza") is False or "descricao" not in e:
            continue
        els = [x for x in e["elementos"] if x != "neutro"] or ["pedra"]
        por_el.setdefault(els[0], []).append(k)
    afinidade = {"Rota do Norte": ["vento", "fogo", "pedra"], "Ruínas Antigas": ["pedra", "neve", "vento"],
                 "Floresta Sussurrante": ["floresta", "pantano", "vento"], "Campo das Flores": ["floresta", "vento", "fogo"],
                 "Lago Espelhado": ["agua", "neve", "pantano"], "Pedreira do Aço Negro": ["pedra", "fogo"]}
    for z in zonas:
        if z["nome"] == "Ruínas Antigas":
            for k in ("latinho", "elmito", "orbitom"):
                if k in esp and k not in z["especies"]:
                    z["especies"].append(k)
        els = afinidade.get(z["nome"], [])
        i = 0
        while els and len(z["especies"]) < 9 and i < 40:
            lista = sorted(por_el.get(els[i % len(els)], []))
            k = lista[(i // len(els)) % len(lista)] if lista else None
            if k and k not in z["especies"]:
                z["especies"].append(k)
            i += 1
    return zonas


ZONAS = variedade_ozne(ZONAS)
# grama alta para encontros no lago e perto da pedreira
for y in range(26, 34):
    for x in range(60, 72):
        if g[y][x] == "." and ruido(x, y, 4) > 0.1:
            g[y][x] = '"'
# frente da Academia sem grama alta
for y in range(26, 31):
    for x in range(52, 67):
        if g[y][x] == '"':
            g[y][x] = "."

# Fase K1: totens rúnicos ao lado das trilhas (letra '@')
from totens_mapa import colocar_totens
for _y in range(29, 40):          # o terreno da casa (M3) fica fora do sorteio dos totens
    for _x in range(39, 50):
        if g[_y][_x] == ".":
            g[_y][_x] = "R"
colocar_totens(g, 6, 4242, chao=".,", trilha="=:g", dist_min=16)
for _y in range(29, 40):
    for _x in range(39, 50):
        if g[_y][_x] == "R":
            g[_y][_x] = "."
LEGENDA["@"] = "Totem Rúnico (coleta: gira a cada 3 min)"

# quintais nos terrenos vazios da cidade, por último (não mexe em rota, porta nem totem)
import quintais_mapa as QM
reservado = QM.reservas("reino_inicial") | {(64, 34)}       # (64, 34): arbusto secreto da campanha
reservado |= {(x, y) for y in range(28, 41) for x in range(38, 51)}   # terreno da casa do jogador (cresce)
QM.colocar_quintais(g, [[30, 40, 69, 62], [51, 30, 70, 41]], (45, 41),
                    "@#~^TPYrfslRQbwvHCMFXONGuZzJjVaKUnqkhIidmWBtcApLEx1234567890", 77, reservado,
                    evitar=[[44, 41, 58, 51]])
LEGENDA.update(QM.NOMES)

grade = ["".join(l) for l in g]
k = lambda t: "%d,%d" % t
mapa = {
    "_comentario": "Reino inicial. Gerado por ferramentas/gerar_mapa_reino.py; editável à mão.",
    "id": "reino_inicial",
    "nome": "Reino de Ozne",
    "largura": W,
    "altura": H,
    "exterior": True,
    "chegada": [93, 45],
    "legenda": LEGENDA,
    "especies_selvagens": ["brasalim", "marevoa", "ramagal", "granitor", "ventrilho", "gelino", "lodrako", "fumarel"],
    "zonas": ZONAS,
    "placas": {k(p): t for p, t in PLACAS.items()},
    "npcs": {k(p): n for p, n in NPCS.items()},
    "portas": {"45,39": {"mapa": "casa_jogador_1", "x": 5, "y": 7}},  # M3: o jogo troca pela casa do nível atual (Casa.aplicar_exterior)
    "loja": {"pocao": 10, "super_pocao": 50, "reviver": 100, "selo_cobre": 8, "selo_prata": 45, "selo_ouro": 120, "cristal_reaprender": {"essencia": 8}},
    "falas_portas": {
        "u": ["O Salão da Guilda dos Magos. Um selo na porta diz: \"Apenas Iniciados e acima.\"", "(Alcance o nível 10 de mago para entrar. Em breve.)"],
        "z": ["Biblioteca Arcana. Pelas janelas, livros flutuam sozinhos entre as estantes.", "(Em breve: pesquise cartas e a história do mundo.)"],
        "a": ["Arena de Duelos. Gritos e luzes mágicas vêm lá de dentro.", "(Em breve: duelos contra magos e rankings.)"],
        "d": ["A porta está trancada. Alguém lá dentro murmura: \"Volte mais tarde, aprendiz.\""],
        "i": ["Um sobrado bem cuidado. Cheiro de pão quente vem da janela.", "(Ninguém atende.)"],
        "m": ["A Torre de Ozne. A porta não tem fechadura... nem maçaneta.", "Ozne: \"Ainda não, jovem mago. Ainda não.\""],
        "U": ["Estátua do Primeiro Arquimago. A placa está apagada pelo tempo... só se lê \"O...e\"."],
        "q": ["Um poço antigo. Lá no fundo, algo brilha por um instante."],
        "n": ["Você se senta um pouco e observa a cidade."],
        "x": ["Academia Arcana. No salão, alunos praticam feitiços com seus Místicos.", "(Em breve: aulas, quadro de missões e provas de classe.)"],
        **QM.FALAS,
        "2": ["Minas de Aço Negro. Um vento frio sai lá de dentro, com cheiro de metal.", "(Em breve: as galerias profundas, com pedras vermelhas e amarelas.)"],
        "4": ["O templo está em silêncio. No altar, um cristal roxo pulsa fraco quando você se aproxima...", "Por um instante, você jura ouvir a voz de Ozne."]
    },
    "casas_trancadas": "A porta está trancada. Alguém lá dentro murmura: \"Volte mais tarde, aprendiz.\"",
    # objetos da área de mineração (letra -> sprites); trilhos e cristais ficam no chão
    "bloqueia": QM.LETRAS,
    "sprites": {**QM.sprites(""), "o": ["mina_trilho_v"], "y": ["mina_trilho_h"], "W": ["mina_vagonete"], "p": ["mina_lanterna"],
                "B": ["mina_caixote"], "A": ["mina_pilha"], "e": ["mina_cristal_0", "mina_cristal_1", "mina_cristal_2"]},
    "no_chao": "goye",
    "grade": grade,
}
json.dump(mapa, open(os.path.join(SAIDA, "reino_inicial.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ------------------------------------------------------------------ interior da casa
CASA = [
    "##############",
    "#WWjWWWWWWjWW#",
    "#BB.tt..c.Akp#",
    "#............#",
    "#..ggg.......#",
    "#L.ggg.....p.#",
    "#L...........#",
    "#.....e......#",
    "######E#######",
]
casa_mapa = {
    "_comentario": "Interior da casa do jogador (escritório de mago).",
    "id": "casa_jogador",
    "nome": "Sua casa",
    "largura": len(CASA[0]),
    "altura": len(CASA),
    "exterior": False,
    "legenda": {"#": "borda", "W": "parede", "j": "janela", ".": "piso de madeira", "B": "estante",
                "t": "mesa (diário)", "c": "cristais", "A": "baú (estábulo)", "k": "caldeirão",
                "p": "vaso", "g": "tapete rúnico", "L": "cama (cura e salva)", "e": "capacho", "E": "saída"},
    "especies_selvagens": [],
    "zonas": [],
    "placas": {},
    "npcs": {},
    "portas": {"6,8": {"mapa": "reino_inicial", "x": 45, "y": 40}},
    "grade": CASA,
}
json.dump(casa_mapa, open(os.path.join(SAIDA, "casa_jogador.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("\n".join(grade))
