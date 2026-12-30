#!/usr/bin/env python3
"""Gera o mapa do Ermo de Umbra (jogo/data/mapas/ermo_umbra.json), o lugar sombrio do nível 40.

Não é um reino: não tem escola nem raids. As três torres (só lendárias) são postas por posicionar_torres.py. Tem o Portão dos Dragões (chegada), o Abrigo do Vigia (descanso e
mercado), a Catedral Partida, o Covil do Crânio, o Farol Apagado e a Cripta. As regras ficam em core/ermo.gd e
data/ermo.json; a arte veio do dono (docs/arte/ermo-flow.md).

Uso:
    python3 ferramentas/gerar_mapa_ermo.py
"""
import json
import os
from collections import deque

from gerar_mapas_reinos import SAIDA, H, W, Grade
from totens_mapa import colocar_totens

LET = {"!": "lapide", "$": "lanterna", "%": "estatua", "&": "ossos", "*": "cristal", "+": "espinheiro", "?": "cogumelo", "|": "pilar", ";": "cerca"}

# nome, retângulo, raridades extras e famílias: só o que combina com o lugar (raras e épicas; dragões e fantasmas vêm do sorteio)
ZONAS = [
    ("Pátio da Catedral", [26, 0, 45, 26], []),
    ("Portão dos Dragões", [28, 40, 43, 59], []),
    ("Campo dos Ossos", [0, 0, 25, 31],
     ["rubrossauro", "rubroclavo", "tamandurocha", "jabutita", "monturrak", "rinotita", "escarabrilho", "caracolosso", "brasoberano", "guarabraseiro", "capriforte", "fornatatu"]),
    ("Costa do Farol", [46, 0, 71, 27],
     ["noctivento", "corujaurora", "faiscao", "trovascao", "cuandoltar", "trovetevi", "voltaguacu", "poraquel", "arcatron", "ciclonarca", "girocondor", "planarisco"]),
    ("Jardim das Lápides", [44, 28, 71, 40],
     ["noctivento", "morcegal", "armadurao", "mastiferio", "corujaurora", "glacivulpe", "lebrevasta", "nevascor", "libelodo"]),
    ("Bosque Torto", [0, 32, 27, 59],
     ["mangrakor", "sucuriao", "musgareu", "cervarboreo", "silvanteon", "leoramado", "mantifolha", "asavulpe", "libelodo", "tucanopla", "cururei", "noctivento"]),
    ("Lago sem Lua", [44, 41, 71, 59],
     ["medusar", "botareu", "glaciomar", "morsaglacio", "ariranhao", "tartalmirante", "carapacal", "arraiovolt", "cururei", "escafandrao", "sucuriao"]),
]


def gerar():
    esp = json.load(open(os.path.join(SAIDA, "..", "especies.json"), encoding="utf-8"))["especies"]
    G = Grade("ermo")
    rng = G.rng
    # borda de árvores tortas, com reentrâncias
    for y in range(H):
        for x in range(W):
            d = min(x, y, W - 1 - x, H - 1 - y)
            if d < 2 or d < 3.2 + G.ruido(x, y, 4.0) * 2.2:
                G.put(x, y, "T")
    # lago escuro a sudeste
    for y in range(41, 57):
        for x in range(47, 70):
            e = ((x - 58.5) / 9.0) ** 2 + ((y - 49.5) / 5.4) ** 2
            if e + G.ruido(x, y, 3.0) * 0.28 < 1.0:
                G.put(x, y, "~")
    # mato alto: manchas grandes em cada zona selvagem
    manchas = [(9, 12, 6, 4), (18, 10, 4, 4), (6, 27, 4, 3), (19, 28, 5, 3), (52, 6, 5, 3), (65, 9, 4, 5), (51, 23, 5, 3), (65, 23, 4, 3),
               (49, 34, 4, 4), (65, 34, 4, 4), (8, 36, 5, 3), (18, 37, 5, 3), (7, 53, 5, 4), (18, 53, 6, 4), (48, 43, 3, 2), (66, 42, 4, 2), (50, 57, 5, 2), (64, 56, 6, 2)]
    for cx, cy, rx, ry in manchas:
        for y in range(cy - ry - 1, cy + ry + 2):
            for x in range(cx - rx - 1, cx + rx + 2):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + G.ruido(x, y, 2.4) * 0.45 < 1.0:
                    G.put(x, y, '"', ".")

    def rua(x0, y0, x1, y1, larg=2, c="="):
        G.area(min(x0, x1), min(y0, y1), max(x0, x1) + larg - 1, max(y0, y1) + larg - 1, c)

    # caminhos: a avenida sobe do portão à catedral; os braços levam a cada lugar
    rua(35, 26, 35, 41)
    rua(29, 41, 41, 41)
    rua(29, 41, 29, 52)
    rua(41, 41, 41, 52)
    rua(11, 24, 11, 32)
    rua(11, 32, 35, 32)
    rua(59, 19, 59, 30)
    rua(36, 30, 59, 30)
    rua(56, 30, 56, 37)
    rua(22, 47, 29, 47)
    rua(9, 41, 9, 47)
    rua(9, 47, 22, 47)
    rua(10, 41, 29, 41)
    rua(42, 39, 56, 39)
    rua(56, 36, 56, 39)
    rua(42, 39, 42, 41)
    # pátio da catedral e largo do portão, em laje
    G.area(27, 15, 44, 25, ":")
    G.area(35, 15, 36, 25, "-")
    G.area(30, 50, 41, 55, ":")
    G.area(8, 24, 15, 26, ":")
    G.area(56, 19, 63, 21, ":")
    G.area(54, 36, 59, 37, ":")
    G.area(20, 47, 25, 48, ":")

    def predio(x, y, w, h, c, porta, portas):
        G.area(x - 1, y - 1, x + w, y + h - 1, ".", 'T"~')
        G.area(x, y, x + w - 1, y + h - 1, c)
        for px, py in portas:
            G.put(px, py, porta)

    predio(29, 4, 14, 11, "E", "x", [(35, 14), (36, 14)])
    predio(6, 18, 12, 6, "1", "2", [(11, 23), (12, 23)])
    predio(57, 11, 6, 8, "3", "4", [(59, 18), (60, 18)])
    predio(54, 32, 6, 4, "Z", "z", [(56, 35), (57, 35)])
    predio(20, 43, 6, 4, "G", "u", [(22, 46), (23, 46)])
    predio(32, 47, 8, 3, "X", "X", [])
    casas = [(7, 37), (14, 37), (13, 43), (4, 43), (47, 24), (64, 26)]
    for x, y in casas:
        G.area(x - 1, y - 1, x + 4, y + 3, ".", 'T"')
        G.area(x, y, x + 3, y + 2, "C")
        G.put(x + 1, y + 2, "d")
    G.put(35, 52, "S")

    # luzes de chama verde beirando os caminhos e enfeites do pátio
    for x, y in [(28, 16), (43, 16), (28, 24), (43, 24), (33, 28), (38, 28), (33, 35), (38, 35), (31, 51), (40, 51), (31, 54), (40, 54),
                 (27, 43), (44, 43), (8, 25), (15, 25), (56, 20), (63, 20), (54, 37), (59, 37), (19, 45), (26, 45), (14, 30), (24, 34), (45, 32), (52, 32)]:
        G.put(x, y, "$", '.:"T,')
    for x, y in [(30, 18), (41, 18), (30, 22), (41, 22)]:
        G.put(x, y, "%", ":")
    for x, y in [(27, 20), (44, 20), (32, 24), (39, 24)]:
        G.put(x, y, "|", ":")
    # lápides em fileira em volta da cripta, com cerca de ferro
    for y in (29, 33, 35):
        for x in list(range(47, 53, 2)) + list(range(62, 69, 2)):
            G.put(x, y, "!", '."')
    for x in range(46, 54):
        G.put(x, 28, ";", '."')
    # placas
    placas = {"34,51": "Ermo de Umbra. Ao norte, a Catedral Partida. A oeste, o Abrigo do Vigia. A leste, o Lago sem Lua.",
              "34,27": "Catedral Partida, em frente.",
              "13,31": "Covil do Crânio, ao norte. Os dragões gostam deste cheiro.",
              "58,31": "Farol Apagado, ao norte. Cripta, logo abaixo.",
              "28,46": "Abrigo do Vigia, a oeste. Lá dentro tem fogo e sopa."}
    for k in placas:
        x, y = map(int, k.split(","))
        G.put(x, y, "s")

    livres = lambda f: [(x, y) for y in range(3, H - 3) for x in range(3, W - 3) if G.get(x, y) in f]

    def espalhar(letra, n, f, zona, dist):
        x0, y0, x1, y1 = zona
        c = [p for p in livres(f) if x0 <= p[0] <= x1 and y0 <= p[1] <= y1]
        rng.shuffle(c)
        postos = []
        for x, y in c:
            if len(postos) >= n:
                break
            viz = [G.get(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]
            if any(v in "=:-xz2u4dXS" for v in viz) or any(abs(x - a) + abs(y - b) < dist for a, b in postos):
                continue
            G.put(x, y, letra)
            postos.append((x, y))

    tudo = [3, 3, W - 4, H - 4]
    espalhar("T", 70, '."', tudo, 3)
    espalhar("&", 14, ".", [2, 4, 25, 31], 4)
    espalhar("*", 9, ".", [2, 4, 25, 31], 6)
    espalhar("*", 8, ".", [44, 3, 69, 58], 8)
    espalhar("+", 26, ".", tudo, 5)
    espalhar("?", 12, ".", [2, 32, 28, 57], 4)
    espalhar("?", 6, ".", [44, 40, 69, 58], 5)
    espalhar("|", 7, ".", tudo, 11)
    espalhar("b", 6, ".", tudo, 14)
    for letra, zona in (("8", [2, 4, 25, 31]), ("9", [2, 4, 25, 31]), ("0", [2, 4, 25, 31]), ("8", [46, 3, 69, 27]), ("9", [46, 3, 69, 27]), ("0", [44, 40, 69, 58]), ("v", [2, 32, 27, 57]), ("w", [44, 28, 69, 40])):
        espalhar(letra, 1, ".", zona, 9)
    for y in range(3, H - 3):
        for x in range(3, W - 3):
            if G.get(x, y) == "." and G.ruido(x + 40, y, 3.2) > 0.62:
                G.put(x, y, ",")

    G.area(56, 55, 59, 57, '"')  # a mancha do canto do lago ganha entrada pelo sul
    G.area(50, 56, 56, 57, ".")
    G.area(50, 54, 52, 56, ".")

    npcs = {
        "26,48": {"nome": "Vigia do Abrigo", "sprite": "explorador", "falas": [
            "Vigia do Abrigo: \"Bem-vindo ao Ermo. Aqui a noite não acaba e quase nada é fraco.\"",
            "Vigia do Abrigo: \"Cada vitória na grama daqui solta uma Chama de Umbra. Leve as chamas ao altar da Catedral e uma lendária responde.\"",
            "Vigia do Abrigo: \"O Covil, o Farol e a Cripta acordam uma vez por dia. Passe em todos antes de ir embora.\"",
            "Vigia do Abrigo: \"As três torres daqui só aceitam criaturas lendárias. Quem vence as guardiãs às vezes volta com uma delas.\""]},
        "37,52": {"nome": "Guarda do Portão", "sprite": "guarda_azul", "falas": [
            "Guarda do Portão: \"O portão funciona dos dois lados. Se o time cansar, é só voltar.\"",
            "Guarda do Portão: \"Fantasmas só chegam perto de quem já ganhou a confiança da família deles. As Sagas contam como.\""]},
        "46,31": {"nome": "Estudiosa das Sombras", "sprite": "guarda_branco", "falas": [
            "Estudiosa das Sombras: \"Só golpes de Fogo e de Elétrico pegam um fantasma de jeito. Anote isso.\"",
            "Estudiosa das Sombras: \"Com o Farol aceso, as lendárias aparecem o dobro. A chama dura pouco, então vá com o time pronto.\""]},
    }
    for k in npcs:
        x, y = map(int, k.split(","))
        G.put(x, y, "N")
    colocar_totens(G.g, 8, 4040, chao=".,", trilha="=:", evitar="dxz24uXSNsC", dist_min=14)

    conferir(G, npcs)
    return {
        "_comentario": "Ermo de Umbra. GERADO por ferramentas/gerar_mapa_ermo.py: edite o gerador.",
        "id": "ermo_umbra", "nome": "Ermo de Umbra", "reino": "", "tema": "ermo", "largura": W, "altura": H, "exterior": True, "chegada": [35, 52],
        "casas": ["casa_ermo_0", "casa_ermo_1", "casa_ermo_2"],
        "sprites": dict({"T": ["casa_ermo_arvore_0", "casa_ermo_arvore_1", "casa_ermo_arvore_0", "casa_ermo_arvore_1", "casa_ermo_arvore_2"]},
                        **{k: ["obj_ermo_" + v] for k, v in LET.items()}),
        "predios": {"E": "catedral_ermo", "1": "cranio_ermo", "3": "farol_ermo", "Z": "cripta_ermo", "G": "abrigo_ermo", "X": "portao_ermo"},
        "passeios": [], "casas_abertas": [], "pedidos": [], "bloqueia": "".join(LET), "sobre_agua": "",
        "legenda": dict({"E": "Catedral Partida", "1": "Covil do Crânio", "3": "Farol Apagado", "Z": "Cripta", "G": "Abrigo do Vigia", "X": "Portão dos Reinos", "C": "casa abandonada",
                         "@": "Totem Rúnico", "8": "pedra de mineração", "9": "pedra de mineração", "0": "pedra de mineração"}, **{k: "objeto: " + v for k, v in LET.items()}),
        "especies_selvagens": sorted({e for _, _, l in ZONAS for e in l}),
        "zonas": [{"nome": n, "ret": r, "especies": [e for e in l if e in esp]} for n, r, l in ZONAS],
        "placas": placas, "npcs": npcs, "portas": {},
        "loja": {"super_pocao": 50, "reviver": 100, "selo_prata": 90, "selo_ouro": 360},
        "falas_portas": {"d": ["A porta está presa por dentro. Ninguém mora aqui há muito tempo."]},
        "grade": ["".join(l) for l in G.g],
    }


def conferir(G, npcs):
    """Tudo que importa tem de ser alcançado a pé a partir da chegada."""
    livre = '.,"=:-S'
    visto = {(35, 52)}
    fila = deque(visto)
    while fila:
        x, y = fila.popleft()
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + a, y + b)
            if p not in visto and G.get(*p) in livre:
                visto.add(p)
                fila.append(p)
    perto = lambda x, y: any((x + a, y + b) in visto for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    falta = [(G.get(x, y), x, y) for y in range(H) for x in range(W) if G.get(x, y) in "xz24udN@890vwbsX" and not perto(x, y)
             and not (G.get(x, y) == "X" and y < 49)]
    mato = [(x, y) for y in range(H) for x in range(W) if G.get(x, y) == '"']
    preso = [p for p in mato if p not in visto]
    print("mato alto: %d casas, %d presas; sem acesso: %s" % (len(mato), len(preso), falta), preso[:8])
    assert not falta and not preso


def main():
    m = gerar()
    json.dump(m, open(os.path.join(SAIDA, "ermo_umbra.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok: ermo_umbra")


if __name__ == "__main__":
    main()
