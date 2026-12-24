#!/usr/bin/env python3
"""Gera os mapas jogáveis dos 7 reinos (jogo/data/mapas/reino_<tema>.json).

Cada reino é a capital vista no "mapa 3D" do Flow, montada com as peças que
foram geradas para ele: a escola no alto da cidade, a praça com fonte e
mercado, bairros de casas do reino, objetos do reino espalhados pelas ruas,
canais (Água, Pântano, Fogo de lava) ou lago, campos selvagens com grama alta,
pedras de mineração e o Portão dos Reinos no sul (viagem entre reinos).

Uso:
    python3 ferramentas/gerar_mapas_reinos.py
"""
import json
import math
import os
import random

SAIDA = os.path.join(os.path.dirname(__file__), "..", "jogo", "data", "mapas")
ARTE = os.path.join(os.path.dirname(__file__), "..", "jogo", "arte", "mapa")
W, H = 72, 60
LETRAS = "!$%&*+?|;"   # 9 letras livres para os objetos do reino
AV = (35, 36)          # avenida principal (2 tiles)
# lado do marco na praça de cada capital (-1 esquerda, 1 direita): alterna para as capitais não ficarem iguais
LADO_MARCO = {"fogo": -1, "agua": 1, "floresta": -1, "neve": 1, "pantano": -1, "vento": 1, "pedra": -1}
CX = 35                # centro da cidade (coluna esquerda da avenida)

# ----------------------------------------------------------------- reinos
# props: os 9 objetos do reino, cada um com o papel em que ele aparece:
#   luz (postes nas ruas), praca (enfeite da praça), rua (perto das casas),
#   natureza (campos e bosques), agua (em cima d'água).
REINOS = {
    "fogo": {
        "nome": "Reino de Brasária", "cidade": "Brasária", "escola": "Escola da Chama Eterna",
        "prof": ("prof_brann", "Prof. Brann", [
            "{neutro}Prof. Brann: \"Bem-vindo a Brasária, a cidade sobre o vulcão! Aqui fica a Escola da Chama Eterna.\"",
            "{explicando}Prof. Brann: \"Fogo vence Floresta e Neve, mas sofre contra Água e Pedra. Escolha seu time pensando nisso.\"",
            "{orgulhoso}Prof. Brann: \"Treine nos Campos de Cinza e volte. A escola testa quem tem chama de verdade.\""]),
        "agua": "canal", "nome_agua": "Rio de Lava",
        "arvores": ["arvore_outono", "obj_fogo_rocha_vulcanica", "arvore_outono_1"],
        "props": [("arbusto_seco", "natureza"), ("barril_carvao", "rua"), ("bigorna", "rua"), ("braseiro", "praca"),
                  ("cristal_fogo", "natureza"), ("estatua_salamandra", "praca"), ("fenda_lava", "natureza"),
                  ("lanterna", "luz"), ("rocha_vulcanica", "natureza")],
        "zonas": [("Encosta de Cinzas", ["brasalim", "fumarel", "granitor"]),
                  ("Bosque Chamuscado", ["brasalim", "ramagal", "ventrilho"]),
                  ("Campos de Brasa", ["brasalim", "brasarion", "fumarel"]),
                  ("Margem do Rio de Lava", ["brasarion", "granitor", "brasoberano"])],
        "aldeoes": [
            "Ferreira: \"O Aço Negro daqui sai mais duro: a forja usa o calor do próprio vulcão.\"",
            "Vigia: \"Não encoste no rio de lava. Os Místicos de Fogo atravessam nadando, nós não!\"",
            "Aluna: \"Na Escola da Chama Eterna a primeira prova é acender uma vela só com a vontade.\"",
            "Mercador: \"Selos e poções! Quem vai pros Campos de Brasa precisa de muita cura.\""],
    },
    "agua": {
        "nome": "Reino de Maréolis", "cidade": "Maréolis", "escola": "Academia das Marés",
        "prof": ("profa_mare", "Profa. Maré", [
            "{neutro}Profa. Maré: \"Bem-vindo a Maréolis, o porto entre o céu e o mar. Esta é a Academia das Marés.\"",
            "{explicando}Profa. Maré: \"Água vence Pedra e Fogo. Pântano e Vento, porém, nos dão trabalho.\"",
            "{neutro}Profa. Maré: \"Explore as praias e as margens dos canais. Os Místicos daqui adoram a maré cheia.\""]),
        "agua": "mar", "nome_agua": "Canais de Maréolis",
        "arvores": ["arvore_0", "arvore_1", "arvore_3"],
        "props": [("bau", "rua"), ("chafariz", "praca"), ("coral", "natureza"), ("lanterna", "luz"),
                  ("pilar", "praca"), ("vaso", "rua"), ("vaso_2", "rua"), ("barco", "agua"), ("redes", "rua")],
        "zonas": [("Praia Oeste", ["marevoa", "ventrilho", "lodrako"]),
                  ("Recife Leste", ["marevoa", "ondaris", "gelino"]),
                  ("Dunas do Sul", ["marevoa", "granitor", "ventrilho"]),
                  ("Margem dos Canais", ["ondaris", "glaciomar", "ciclonarca"])],
        "aldeoes": [
            "Pescador: \"A maré traz de tudo: conchas, Místicos perdidos... e às vezes um selo de captura!\"",
            "Marinheira: \"Os canais ligam todos os bairros. Em Maréolis quem não tem barco anda pelas pontes.\"",
            "Aluno: \"A Profa. Maré diz que a água sempre encontra um caminho. Eu só encontro o caminho da cantina.\"",
            "Vendedora: \"Poções fresquinhas, feitas com água do mar encantada!\""],
    },
    "floresta": {
        "nome": "Reino de Silvânia", "cidade": "Silvânia", "escola": "Colégio do Carvalho Ancestral",
        "prof": ("prof_silvo", "Prof. Silvo", [
            "{neutro}Prof. Silvo: \"Bem-vindo a Silvânia. O Colégio do Carvalho Ancestral cresceu junto com a cidade.\"",
            "{explicando}Prof. Silvo: \"Floresta vence Neve e Pântano, mas teme Fogo e Pedra. Cuide bem do seu time.\"",
            "{neutro}Prof. Silvo: \"Escute as árvores do Bosque Antigo. Os Místicos mais raros se escondem entre as raízes.\""]),
        "agua": "lago", "nome_agua": "Lago das Raízes",
        "arvores": ["arvore_0", "arvore_1", "arvore_2", "arvore_3", "arvore_4"],
        "props": [("arbusto_frutas", "natureza"), ("cerca", "rua"), ("cogumelo", "natureza"), ("colmeia", "rua"),
                  ("flor", "praca"), ("lanterna", "luz"), ("rocha_musgo", "natureza"), ("toco", "natureza"),
                  ("tronco", "rua")],
        "zonas": [("Bosque Antigo", ["ramagal", "bosquerval", "lodrako"]),
                  ("Trilha dos Cogumelos", ["ramagal", "ventrilho", "gelino"]),
                  ("Clareira do Sul", ["ramagal", "bosquerval", "marevoa"]),
                  ("Lago das Raízes", ["lodrako", "mangrakor", "silvanteon"])],
        "aldeoes": [
            "Apicultora: \"As colmeias de Silvânia dão o mel que vira poção de cura. Experimente!\"",
            "Lenhador: \"Aqui só se corta tronco caído. As árvores vivas têm nome, sabia?\"",
            "Aluna: \"No Colégio a gente aprende a falar com os Místicos de Floresta. Eles respondem com folhas!\"",
            "Mercador: \"Selos de captura com cheiro de pinho, só aqui!\""],
    },
    "neve": {
        "nome": "Reino de Nevália", "cidade": "Nevália", "escola": "Instituto da Aurora Gelada",
        "prof": ("profa_hela", "Profa. Hela", [
            "{neutro}Profa. Hela: \"Bem-vindo a Nevália. Agasalhe-se: o Instituto da Aurora Gelada não aceita alunos com frio.\"",
            "{explicando}Profa. Hela: \"Neve congela Pântano e Vento. Fogo e Floresta são o nosso problema.\"",
            "{neutro}Profa. Hela: \"Nas noites de aurora, os Místicos mais fortes descem das montanhas. Fique atento.\""]),
        "agua": "lago", "nome_agua": "Lago Congelado",
        "arvores": ["pinheiro_0", "pinheiro_1", "pinheiro_2", "obj_neve_pinheiro"],
        "props": [("bandeira", "praca"), ("boneco_neve", "rua"), ("cristal", "natureza"), ("fogueira", "praca"),
                  ("lanterna", "luz"), ("lenha", "rua"), ("pinheiro", "natureza"), ("rocha", "natureza"),
                  ("treno", "rua")],
        "zonas": [("Pinheiral Branco", ["gelino", "ventrilho", "granitor"]),
                  ("Encosta da Aurora", ["gelino", "gelirao", "marevoa"]),
                  ("Planície Gelada", ["gelino", "gelirao", "ventrilho"]),
                  ("Margem do Lago Congelado", ["gelirao", "glaciomar", "nevascor"])],
        "aldeoes": [
            "Lenhadora: \"Sem lenha não tem fogueira, e sem fogueira não tem Nevália. Simples assim.\"",
            "Criança: \"Fiz um boneco de neve tão bonito que um Gelino ficou com ciúmes!\"",
            "Aluno: \"A Profa. Hela nunca levanta a voz. Ela só olha, e a sala inteira congela.\"",
            "Mercadora: \"Poções quentinhas! Bebe rápido antes que congelem.\""],
    },
    "pantano": {
        "nome": "Reino de Brumávia", "cidade": "Brumávia", "escola": "Escola das Brumas",
        "prof": ("prof_lodo", "Prof. Lodo", [
            "{neutro}Prof. Lodo: \"Hehe, bem-vindo a Brumávia! A Escola das Brumas fica lá no alto, entre as raízes.\"",
            "{explicando}Prof. Lodo: \"Pântano vence Vento e Água. Fuja de Floresta e Neve, que eles nos secam.\"",
            "{neutro}Prof. Lodo: \"Não tenha medo da névoa. Quase nada que borbulha por aqui morde... quase.\""]),
        "agua": "canal", "nome_agua": "Canais de Brumávia",
        "arvores": ["arvore_2", "arvore_1", "obj_pantano_toco"],
        "props": [("caldeirao", "praca"), ("canoa", "agua"), ("lanterna", "luz"), ("lotus", "agua"),
                  ("pier", "agua"), ("rocha_musgo", "natureza"), ("taboa", "natureza"), ("toco", "natureza"),
                  ("vitoria_regia", "agua")],
        "zonas": [("Mangue das Névoas", ["lodrako", "ramagal", "marevoa"]),
                  ("Charco Leste", ["lodrako", "lodrasco", "ventrilho"]),
                  ("Brejo do Sul", ["lodrako", "lodrasco", "gelino"]),
                  ("Margem dos Canais", ["lodrasco", "mangrakor", "monturrak"])],
        "aldeoes": [
            "Herborista: \"Cada caldeirão de Brumávia tem uma receita diferente. O meu cura até tosse de Místico!\"",
            "Barqueiro: \"Canoa é o melhor jeito de cruzar os canais. As pontes rangem, mas aguentam.\"",
            "Aluna: \"Na Escola das Brumas a primeira lição é se perder na névoa... e achar o caminho de volta.\"",
            "Mercador: \"Selos à prova d'água! Indispensáveis no brejo.\""],
    },
    "vento": {
        "nome": "Reino de Aerília", "cidade": "Aerília", "escola": "Academia dos Ventos Altos",
        "prof": ("profa_brisa", "Profa. Brisa", [
            "{neutro}Profa. Brisa: \"Bem-vinda, bem-vindo a Aerília! A Academia dos Ventos Altos fica no penhasco mais alto.\"",
            "{explicando}Profa. Brisa: \"Vento vence Água e Pedra, mas sofre contra Neve e Pântano.\"",
            "{neutro}Profa. Brisa: \"Siga a direção dos cata-ventos. Eles sempre apontam para onde os Místicos estão.\""]),
        "agua": "lago", "nome_agua": "Lago do Céu",
        "arvores": ["arvore_0", "arvore_1", "arvore_4"],
        "props": [("arbusto_vento", "natureza"), ("balao", "praca"), ("bandeiras", "rua"), ("caixotes", "rua"),
                  ("cata_vento", "rua"), ("moinho", "natureza"), ("pipa", "praca"), ("rocha_amarrada", "natureza"),
                  ("sinos", "rua")],
        "luz_generica": True,
        "zonas": [("Penhascos do Oeste", ["ventrilho", "zefireon", "granitor"]),
                  ("Prados Ventosos", ["ventrilho", "ramagal", "fumarel"]),
                  ("Campos de Moinhos", ["ventrilho", "zefireon", "marevoa"]),
                  ("Margem do Lago do Céu", ["zefireon", "ciclonarca", "silvanteon"])],
        "aldeoes": [
            "Moleira: \"Os moinhos de Aerília nunca param. O vento daqui não tira folga!\"",
            "Balonista: \"Do alto do balão dá pra ver os sete reinos de uma vez. Um dia eu te levo!\"",
            "Aluno: \"A Profa. Brisa corre tão rápido que chega na aula antes do sino tocar.\"",
            "Mercadora: \"Selos leves como pena. Não deixe o vento levar!\""],
    },
    "pedra": {
        "nome": "Reino de Durmont", "cidade": "Durmont", "escola": "Forja das Runas",
        "prof": ("prof_dorn", "Prof. Dorn", [
            "{neutro}Prof. Dorn: \"Bem-vindo a Durmont, a cidade dentro da montanha. Esta é a Forja das Runas.\"",
            "{explicando}Prof. Dorn: \"Pedra vence Fogo e Floresta. Água e Vento nos desgastam com o tempo.\"",
            "{orgulhoso}Prof. Dorn: \"As melhores pedras de mineração do mundo ficam na Pedreira Funda. Vá buscar Aço Negro!\""]),
        "agua": "pedreira", "nome_agua": "Pedreira Funda",
        "arvores": ["pinheiro_0", "obj_pedra_rochas_ouro", "pinheiro_1", "pinheiro_2", "rocha"],
        "props": [("barril", "rua"), ("bigorna", "rua"), ("cristal", "natureza"), ("estatua", "praca"),
                  ("picareta", "rua"), ("pilar_runico", "praca"), ("rochas_ouro", "natureza"), ("tocha", "luz"),
                  ("vagonete", "rua")],
        "zonas": [("Encosta Rúnica", ["granitor", "basaltor", "brasalim"]),
                  ("Desfiladeiro Leste", ["granitor", "ventrilho", "ramagal"]),
                  ("Planalto do Sul", ["granitor", "basaltor", "gelino"]),
                  ("Pedreira Funda", ["basaltor", "monturrak", "brasoberano"])],
        "aldeoes": [
            "Mineiro: \"Na Pedreira Funda tem pedra vermelha e até amarela! Leva tempo pra quebrar, mas compensa.\"",
            "Ferreiro: \"Cada runa da Forja foi gravada por um mestre diferente. Algumas ainda brilham sozinhas.\"",
            "Aluna: \"O Prof. Dorn quebrou uma rocha com um soco só. Ou foi o Místico dele? Não vi direito.\"",
            "Mercador: \"Picaretas não vendo, mas selos e poções tenho de sobra!\""],
    },
}


# ----------------------------------------------------------------- utilidades
class Grade:
    def __init__(self, tema):
        self.g = [["." for _ in range(W)] for _ in range(H)]
        self.rng = random.Random(sum(map(ord, tema)) * 131 + 7)
        self.semente = sum(map(ord, tema)) * 17

    def dentro(self, x, y):
        return 0 <= x < W and 0 <= y < H

    def put(self, x, y, c, so_em=None):
        if self.dentro(x, y) and (so_em is None or self.g[y][x] in so_em):
            self.g[y][x] = c

    def get(self, x, y):
        return self.g[y][x] if self.dentro(x, y) else "#"

    def area(self, x0, y0, x1, y1, c, so_em=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c, so_em)

    def ruido(self, x, y, esc=6.0):
        s = self.semente
        return (math.sin((x + s) / esc) * math.cos((y - s) / (esc * 0.8)) +
                math.sin((x * 0.7 + y * 1.3 + s) / (esc * 1.6))) / 2.0

    def livre(self, x, y, chao=".,"):
        return self.dentro(x, y) and self.g[y][x] in chao


CONVERSAS = json.load(open(os.path.join(SAIDA, "..", "conversas.json"), encoding="utf-8"))


def zonas_com_fase_h(tema, zonas):
    """Acrescenta às 4 zonas do reino as espécies da Fase H do mesmo elemento.

    Fauna e insetos: cada linha numa das 3 primeiras zonas (forma final na 4ª, a mais funda).
    Lendárias vão para a 4ª zona (o peso delas é zero até o jogador chegar ao nível 50).
    Dragões não entram aqui: aparecem em qualquer reino por sorteio (Campanha.sortear_encontro).
    Lutadores ficam nas arenas e escolas; o supremo nunca aparece na natureza.
    """
    esp = json.load(open(os.path.join(SAIDA, "..", "especies.json"), encoding="utf-8"))["especies"]
    novas = [[n, list(l)] for n, l in zonas]
    ja = {e for _, l in zonas for e in l}
    destino = {}  # primeira forma da linha -> zona
    linha_i = 0
    for eid, e in esp.items():
        if eid in ja or "descricao" not in e or e.get("classe") in ("dragao", "lutador") \
                or e["raridade"] in ("mitica", "suprema") or e.get("na_natureza") is False or e.get("errante"):
            continue  # errantes (felinos do lote 2) aparecem em qualquer reino pelo sorteio especial
        els = [x for x in e["elementos"] if x != "neutro"] or ["neutro"]
        if els[0] != tema and not (els[0] == "neutro" and tema == "pedra"):
            continue
        if e["raridade"] == "lendaria":
            novas[3][1].append(eid)
            continue
        base = eid
        for k, o in esp.items():  # sobe até a primeira forma da linha
            if o.get("evolucao", {}).get("para") == base:
                base = k
        for k, o in esp.items():
            if o.get("evolucao", {}).get("para") == base:
                base = k
        if base not in destino:
            destino[base] = linha_i % 3
            linha_i += 1
        final = "evolucao" not in e and base != eid
        novas[3 if final else destino[base]][1].append(eid)
    return [(n, l) for n, l in novas]


# Fase L2: elementos "hóspedes" de cada reino (1ª formas de outro elemento que combinam com o lugar).
# Cada elemento é hóspede em 2 reinos, então toda 1ª forma aparece em pelo menos 1 zona de outro reino.
# Lote 2: o Elétrico (sem reino próprio) é hóspede nos reinos de tempestade, rio e mata.
HOSPEDES = {"pantano": ["agua", "floresta"], "fogo": ["pedra", "vento"], "pedra": ["fogo", "neve"],
            "vento": ["floresta", "neve", "eletrico"], "floresta": ["pantano", "vento", "eletrico"],
            "agua": ["neve", "pantano", "eletrico"], "neve": ["agua", "fogo"]}
MIN_ZONA, MAX_ZONA = 8, 12


def _base_de(esp, eid):
    pai = {o["evolucao"]["para"]: k for k, o in esp.items() if o.get("evolucao")}
    while eid in pai:
        eid = pai[eid]
    return eid


def _linha(esp, base):
    r = [base]
    while esp[r[-1]].get("evolucao"):
        r.append(esp[r[-1]]["evolucao"]["para"])
    return r


def _el1(e):
    els = [x for x in e["elementos"] if x not in ("neutro", "metal")]
    return els[0] if els else ("metal" if "metal" in e["elementos"] else "neutro")


def _natural(e):
    return e.get("classe") not in ("dragao", "lutador") and e["raridade"] not in ("mitica", "suprema") \
        and e.get("na_natureza") is not False and not e.get("errante")


def zonas_variedade(tema, zonas):
    """L2: mais espécies por zona (8 a 12) e 25+ por reino.

    - cada 1ª forma do elemento do reino em 2 das 3 primeiras zonas; formas do meio na zona da linha e na 4ª;
    - 1ª formas dos 2 elementos hóspedes (HOSPEDES), uma zona cada; a 2ª forma do 1º hóspede na 4ª zona;
    - autômatos (tipo Metal) cujo 2º elemento é o do reino: 1ª forma nas zonas 2 e 3, a final na 4ª;
    - lendárias continuam na 4ª zona (peso zero antes do nível 50).
    Dragões, lutadores, insetos e autômatos também saem do sorteio especial em toda zona (Campanha.sortear_encontro).
    """
    esp = json.load(open(os.path.join(SAIDA, "..", "especies.json"), encoding="utf-8"))["especies"]
    z = [list(l) for _, l in zonas]

    def por(i, eid):
        if eid not in z[i]:
            z[i].append(eid)

    proprias = sorted({_base_de(esp, k) for k, e in esp.items() if _natural(e) and e["raridade"] != "lendaria"
                       and e.get("classe") != "automato" and _el1(e) == tema})
    for i, b in enumerate(proprias):
        za = next((k for k in range(3) if b in z[k]), i % 3)
        por(za, b)
        por((za + 1) % 3, b)
        linha = _linha(esp, b)
        if len(linha) == 3:
            por(3, linha[1])
    hosp = HOSPEDES.get(tema, [])
    j = 0
    for n, el in enumerate(hosp):
        bases = sorted({_base_de(esp, k) for k, e in esp.items() if _natural(e) and e["raridade"] != "lendaria"
                        and e.get("classe") != "automato" and _el1(e) == el})
        for b in bases:
            por(j % 4, b)
            j += 1
            linha = _linha(esp, b)
            if n == 0 and len(linha) > 1:
                por(3, linha[1])
    for k, e in esp.items():
        if e.get("classe") == "automato" and e["raridade"] != "lendaria" and e["elementos"][-1] == tema:
            if k == _base_de(esp, k):
                por(1, k)
                por(2, k)
            else:
                por(3, k)
        if e.get("classe") == "automato" and e["raridade"] == "lendaria" and e["elementos"][-1] == tema:
            por(3, k)
    if tema == "pantano":
        por(3, "teiarca")
    # 8 a 12 por zona: completa com 1ª formas do reino; corta hóspedes da zona cheia (sem sumir do reino)
    for i in range(4):
        for b in proprias:
            if len(z[i]) >= MIN_ZONA:
                break
            por(i, b)
        while len(z[i]) > MAX_ZONA:
            fora = [e for e in z[i] if _el1(esp[e]) != tema and sum(e in zz for zz in z) > 1] or \
                   [e for e in z[i] if _el1(esp[e]) != tema and e != _base_de(esp, e)
                    and esp[e]["raridade"] != "lendaria" and esp[e].get("classe") != "automato"] or \
                   [e for e in z[i] if sum(e in zz for zz in z) > 1] or \
                   [e for e in z[i] if _el1(esp[e]) not in (tema, "eletrico") and esp[e]["raridade"] != "lendaria"
                    and esp[e].get("classe") != "automato"] or \
                   [e for e in z[i] if _el1(esp[e]) != tema and esp[e]["raridade"] != "lendaria"
                    and esp[e].get("classe") != "automato"]  # hóspede: aparece também em outro reino
            if not fora:
                break
            z[i].remove(fora[-1])
    return [(n, l) for (n, _), l in zip(zonas, z)]


def predio(G, x, y, w, h, c, portas):
    G.area(x, y, x + w - 1, y + h - 1, c)
    for (px_, py_) in portas:
        G.put(px_, py_, {"C": "d", "E": "x", "1": "2"}.get(c, c.lower()))


def gerar(tema, cfg):
    G = Grade(tema)
    rng = G.rng
    letra = {}            # nome do objeto -> letra
    papeis = {}           # papel -> [letras]
    for i, (nome, papel) in enumerate(cfg["props"]):
        letra[nome] = LETRAS[i]
        papeis.setdefault(papel, []).append(LETRAS[i])
    luz = "l" if cfg.get("luz_generica") else papeis["luz"][0]
    arv = "T"

    # ---------------------------------------------------- borda e terreno
    mar = cfg["agua"] == "mar"
    for y in range(H):
        for x in range(W):
            d = min(x, y, W - 1 - x, H - 1 - y)
            n = G.ruido(x, y, 4.5)
            if mar:
                if d < 3 or (d < 6 and n > 0.05 * d - 0.05):
                    G.g[y][x] = "~"
            else:
                if d < 2 or (d < 5 and n > 0.12 * (d - 1)):
                    G.g[y][x] = arv
            if G.g[y][x] == "." and n > 0.55:
                G.g[y][x] = ","

    # ---------------------------------------------------- bosques (oeste e leste) e campos (sul)
    for (x0, y0, x1, y1) in [(2, 3, 21, 25), (50, 3, 69, 25)]:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if G.get(x, y) not in ".,":
                    continue
                n = G.ruido(x * 1.3, y * 1.3, 3.0)
                if rng.random() < (0.30 if n > 0.25 else 0.08):
                    G.g[y][x] = arv
                elif n < -0.05:
                    G.g[y][x] = '"'
    for (x0, y0, x1, y1) in [(2, 46, 32, 57), (39, 46, 69, 57)]:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if G.get(x, y) not in ".,":
                    continue
                n = G.ruido(x, y, 3.5)
                if n > 0.0:
                    G.g[y][x] = '"'
                elif rng.random() < 0.05:
                    G.g[y][x] = arv

    # ---------------------------------------------------- água: canal, lago, mar ou pedreira
    pontes = [AV, (11,), (59,)]
    agua_cels = []
    if cfg["agua"] in ("canal", "mar"):
        for x in range(0, W):
            for y in (37, 38):
                if G.get(x, y) != "~":
                    G.put(x, y, "~")
                agua_cels.append((x, y))
        for p in pontes:
            for x in p:
                G.put(x, 37, "_")
                G.put(x, 38, "_")
    if cfg["agua"] in ("lago", "mar"):
        cx, cy, rx, ry = 55, 51, 9, 5
        for y in range(cy - ry - 2, cy + ry + 3):
            for x in range(cx - rx - 2, cx + rx + 3):
                dd = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + G.ruido(x, y, 2.5) * 0.35
                if dd < 1.0 and G.dentro(x, y):
                    G.g[y][x] = "~"
                    agua_cels.append((x, y))
    pedreira = None
    if cfg["agua"] == "pedreira":
        pedreira = (42, 46, 66, 56)
        x0, y0, x1, y1 = pedreira
        G.area(x0, y0, x1, y1, "g")
        for x in range(x0 - 1, x1 + 2):
            G.put(x, y0 - 1, "^")
        for y in range(y0 - 1, y1 + 1):
            G.put(x0 - 1, y, "^")
            G.put(x1 + 1, y, "^")
        for x in range(x0 + 4, x0 + 7):
            G.put(x, y0 - 1, "g")       # rampa de entrada
        # entrada da mina no fundo da pedreira (sprite 8x6)
        G.area(55, 45, 62, 48, "^")
        predio(G, 55, 49, 8, 2, "1", [(58, 50), (59, 50)])
        for (px_, py_, t) in [(45, 50, "0"), (48, 53, "9"), (52, 50, "9"), (57, 53, "8"), (62, 51, "0"),
                              (44, 54, "8"), (64, 55, "8"), (50, 55, "w"), (60, 55, "v")]:
            G.put(px_, py_, t)

    # ---------------------------------------------------- escola (14x11 tiles) no alto da cidade
    G.area(26, 2, 45, 14, ".")
    predio(G, 29, 3, 14, 11, "E", [(35, 13), (36, 13)])
    for x in range(27, 45):              # árvores emoldurando o fundo da escola
        if G.get(x, 2) == ".":
            G.put(x, 2, arv)
    for y in range(3, 12):
        for x in (27, 44):
            if rng.random() < 0.7:
                G.put(x, y, arv)

    # ---------------------------------------------------- praça de pedra, fonte e mercado
    for y in range(14, 27):
        for x in range(22, 50):
            canto = (x in (22, 49)) and (y in (14, 26))
            if not canto:
                G.g[y][x] = ":"
    # Varredura B: o eixo da porta da escola até a avenida fica livre, com lajotas decoradas; o marco do
    # reino vai para um dos lados (o lado alterna entre as capitais) e o outro lado tem o mercado.
    lado = LADO_MARCO.get(tema, -1)              # -1: marco à esquerda, 1: à direita
    esp = lambda x: x if lado < 0 else 71 - x    # espelha uma coluna (a praça é simétrica em 35/36)
    for y in range(14, 27):
        for x in AV:
            G.g[y][x] = "-"
    mx = esp(26) if lado < 0 else esp(26) - 3
    predio(G, mx, 19, 4, 2, "F", [])                 # M1: marco do reino (sprite marco_<reino>)
    for (cx, cy) in [(esp(24), 16), (esp(30), 16)]:  # canteiros de flores dos dois lados do marco
        G.area(min(cx, cx + 1), cy, max(cx, cx + 1), cy + 1, ",")
    for (cx, cy) in [(esp(46), 16), (esp(46), 22)]:  # canteiros do lado do mercado
        G.area(min(cx, cx + 1), cy, max(cx, cx + 1), cy + 1, ",")
    for (px_, py_) in [(33, 16), (38, 16), (33, 22), (38, 22), (23, 15), (48, 15)]:
        G.put(px_, py_, luz)                       # postes acompanhando o caminho central
    praca = papeis.get("praca", [])
    for i, (px_, py_) in enumerate([(esp(24), 22), (esp(30), 22), (esp(43), 18), (esp(47), 19)]):
        if praca:
            G.put(px_, py_, praca[i % len(praca)])
    for (px_, py_) in [(esp(25), 24), (esp(29), 24), (esp(31), 19)]:
        G.put(px_, py_, "n")                       # bancos virados para o marco
    for x in (40, 42, 44):                         # barracas do mercado (2x1 cada), do lado oposto ao marco
        xx = x if lado < 0 else 71 - x - 1
        G.area(xx, 25, xx + 1, 25, "K")

    # ---------------------------------------------------- avenida, ruas e travessas
    for y in range(27, 55):
        for x in AV:
            if G.get(x, y) != "_":
                G.put(x, y, "=")
    for ry in (31, 44):
        for x in range(4, 68):
            if G.get(x, ry) in ".,\"T" + "".join(LETRAS):
                G.put(x, ry, "=")
    for x in (11, 59):
        for y in range(32, 44):
            if G.get(x, y) != "_":
                G.put(x, y, "=")
    # ligações da praça com as ruas laterais e com os bosques
    for y in range(26, 31):
        for x in (22, 48):
            G.put(x, y, "=")
    for x in range(14, 22):
        G.put(x, 20, "=")
    for x in range(50, 58):
        G.put(x, 20, "=")

    # ---------------------------------------------------- bairros: casas do reino (4x4, pegada 4x2)
    casas_x = [7, 12, 17, 23, 28, 39, 44, 49, 55, 60]
    for ry in (31, 44):
        for x in casas_x:
            y = ry - 2
            if any(G.get(xx, yy) not in ".,\"=:" for xx in range(x, x + 4) for yy in range(y - 2, y + 2)):
                continue
            G.area(x, y - 2, x + 3, y - 1, ".")       # espaço do telhado
            predio(G, x, y, 4, 2, "C", [(x + 2, y + 1)])

    # enfeites: postes ao longo das ruas, objetos de rua entre as casas
    rua = papeis.get("rua", [])
    for ry in (31, 44):
        for x in range(6, 66, 7):
            if G.get(x, ry + 1) in ".,\"" and G.get(x, ry + 2) not in "~_":
                G.put(x, ry + 1, luz)
        for x in range(5, 66):
            if G.get(x, ry - 1) in ".," and G.get(x, ry - 2) in ".," and rng.random() < 0.18 and rua:
                G.put(x, ry - 1, rng.choice(rua))
    for y in (33, 34, 35, 40, 41):
        for x in range(4, 67):
            if G.get(x, y) in ".," and rng.random() < 0.10:
                G.put(x, y, rng.choice(rua + [arv]) if rua else arv)
    # ao lado da avenida, canteiros com árvores
    for y in range(28, 56, 4):
        for x in (33, 38):
            if G.get(x, y) in ".,\"":
                G.put(x, y, arv if (y // 4) % 2 else luz)

    # ---------------------------------------------------- natureza do reino nos campos e bosques
    nat = papeis.get("natureza", [])
    for y in range(3, 58):
        for x in range(2, 70):
            if G.get(x, y) not in ".,\"":
                continue
            fora_cidade = not (21 <= x <= 50 and y <= 27) and not (4 <= x <= 67 and 27 <= y <= 45)
            if fora_cidade and nat and rng.random() < 0.035:
                G.put(x, y, rng.choice(nat))
    # objetos que ficam na água
    ag = papeis.get("agua", [])
    if ag and agua_cels:
        for (x, y) in rng.sample(agua_cels, min(len(agua_cels), 24)):
            if G.get(x, y) == "~" and any(G.get(x + dx, y + dy) not in "~_" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                G.put(x, y, rng.choice(ag))
    if tema == "agua":
        # barco, redes e âncora genéricos da Água (5, 6, 7) na beira do lago
        for (x, y, t) in [(47, 50, "5"), (63, 53, "5"), (46, 54, "6"), (64, 48, "7")]:
            if G.get(x, y) == "~":
                G.put(x, y, t)

    # ---------------------------------------------------- mineração e coleta
    if pedreira is None:
        for (px_, py_, t) in [(6, 50, "w"), (9, 53, "v"), (27, 49, "8"), (30, 54, "w"), (5, 22, "v"),
                              (66, 22, "8"), (19, 6, "9"), (52, 6, "0"), (24, 56, "v")]:
            G.area(px_ - 1, py_ - 1, px_ + 1, py_ + 1, ".", so_em='T"' + "".join(LETRAS))
            G.put(px_, py_, t)
    for (px_, py_) in [(15, 52), (21, 48), (8, 12), (64, 12), (45, 56) if pedreira is None else (40, 50), (16, 22)]:
        G.area(px_ - 1, py_ - 1, px_ + 1, py_ + 1, ".", so_em='T"' + "".join(LETRAS))
        G.put(px_, py_, "b")

    # ---------------------------------------------------- M1: traçado próprio dos bairros do reino
    import tracados_reinos as TR
    canal = cfg["agua"] in ("canal", "mar")
    TR.limpar(G, canal)
    ctx = {"rua": papeis.get("rua", []), "letra": letra, "papeis": papeis}
    portas_casas = TR.TRACADOS[tema](G, rng, ctx)

    # ---------------------------------------------------- portão dos reinos no sul e chegada
    G.area(32, 54, 39, 57, ".", so_em='T",~bwv890' + "".join(LETRAS))
    G.area(33, 54, 38, 56, ".")
    G.area(35, 52, 36, 54, "=")
    G.area(35, 55, 36, 57, "X")          # portão 2x3 (o sprite cobre as 3 linhas)
    for x in range(30, 42):
        for y in (58, 59):
            if not mar:
                G.put(x, y, arv)
    if mar:   # cais de pedra até o portão
        G.area(33, 57, 38, 59, "~")
        G.area(35, 55, 36, 57, "X")
    for x in (34, 37):
        G.put(x, 56, luz)
    chegada = (35, 53)
    G.put(*chegada, "S")

    # ---------------------------------------------------- NPCs e placas
    sprite_prof, nome_prof, falas_prof = cfg["prof"]
    npcs = {(33, 15): {"nome": nome_prof, "sprite": sprite_prof, "falas": falas_prof}}
    pos_aldeoes = [(27, 22), (44, 22), (20, 32), (26, 45)]
    PASSA = ".,\"=:_S-"
    ocupado = set()

    def quem(k):
        return {"nome": CONVERSAS["gente"][tema][k]["nome"], "pessoa": "%s:%s" % (tema, k)}

    def perto(p, chao=".,:"):
        """Célula livre mais próxima de p (os bairros mudam de reino para reino)."""
        for raio in range(0, 8):
            for dy in range(-raio, raio + 1):
                for dx in range(-raio, raio + 1):
                    c = (p[0] + dx, p[1] + dy)
                    if G.get(*c) in chao and c not in ocupado and c != chegada and G.get(c[0], c[1] - 1) not in "dix":
                        ocupado.add(c)
                        return c
        return None
    for i, (p, fala) in enumerate(zip(pos_aldeoes, cfg["aldeoes"])):
        p = perto(p)
        npcs[p] = {"nome": fala.split(":")[0], "sprite": TR.SPRITES_FALANTES[tema][i], "falas": [], "papel": "morador"}
        npcs[p].update(quem("p%d" % (i + 1)))
    # M2: moradores do reino com papel (falas sorteadas de data/falas_npc.json) e pedidos
    mor = ["morador_%s_%d" % (tema, i) for i in range(1, 7)]
    papeis_m = TR.PAPEIS_MORADORES[tema]
    gente = CONVERSAS["gente"][tema]   # nome e história de cada um (data/conversas.json)

    def sprite_de(papel, k=0):
        cands = [mor[i] for i in range(6) if papeis_m[i] == papel and os.path.exists(os.path.join(ARTE, mor[i] + ".png"))]
        extra = {"guarda": ["guarda"], "comerciante": ["lojista"], "aluno": ["aluno_1", "aluna_1"], "viajante": ["explorador"],
                 "crianca": [], "artesao": ["morador_neve_1" if tema == "neve" else "ferreira"], "morador": []}[papel]
        lista = cands + extra or mor
        return lista[k % len(lista)]
    nome_art = TR.NOME_ARTESAO[tema]
    fixos = [("guarda", (12, 32), "Guarda"), ("guarda", (58, 32), "Guarda"), ("comerciante", (26, 25), "Comerciante"),
             ("comerciante", (45, 25), "Comerciante"), ("artesao", (31, 35), nome_art), ("artesao", (52, 36), nome_art),
             ("viajante", (40, 52), "Viajante"), ("morador", (16, 36), "Morador"), ("crianca", (47, 27), "Criança")]
    pedidos = []
    for k, (papel, p, nome) in enumerate(fixos):
        c = perto(p)
        if c is None:
            continue
        n = {"nome": nome, "sprite": sprite_de(papel, k), "falas": [], "papel": papel}
        n.update(quem("p%d" % (k + 5)))
        if papel in ("artesao", "comerciante", "guarda") and len(pedidos) < 3 and (k % 2 == 0):
            n["pedido"] = "p_%s_%d" % (tema, len(pedidos) + 1)
            pedidos.append(n["pedido"])
        npcs[c] = n
    npcs[(38, 54)] = {"nome": "Guardiã do Portão", "sprite": "morador_floresta_4", "falas": [
        "Guardiã do Portão: \"Este é o Portão dos Reinos. Ele leva a todos os reinos que você já tem força para visitar.\"",
        "Guardiã do Portão: \"Fique de frente para o portão e examine-o para viajar.\""]}
    for p in npcs:
        G.put(*p, "N")
    # M1: 2 a 3 casas de moradores que abrem por dentro (gerar_interiores_extra.py cria a sala)
    abertas = []
    so_d = [p for p in portas_casas if G.get(*p) == "d"]
    escolha = [so_d[i] for i in sorted({1, len(so_d) // 2, len(so_d) - 2}) if 0 <= i < len(so_d)] if len(so_d) >= 4 else so_d[:2]
    for i, p in enumerate(escolha[:3]):
        abertas.append({"x": p[0], "y": p[1], "morador": sprite_de("morador", i + 1), "papel": "anfitriao", "i": i + 1, **quem("c%d" % (i + 1))})
    placas = {
        (37, 15): "%s. Bem-vindo à escola do %s." % (cfg["escola"], cfg["nome"]),
        (34, 27): "Praça de %s. Mercado, fonte e a escola logo acima." % cfg["cidade"],
        (33, 53): "↓ Portão dos Reinos",
        (22, 21): "← %s" % cfg["zonas"][0][0],
        (49, 21): "→ %s" % cfg["zonas"][1][0],
        (34, 45): "↙ %s · ↘ %s" % (cfg["zonas"][2][0], cfg["zonas"][3][0]),
    }
    for p in placas:
        G.put(*p, "s")

    # ---------------------------------------------------- zonas (cidade segura + 4 áreas selvagens)
    zn = zonas_variedade(tema, zonas_com_fase_h(tema, cfg["zonas"]))
    zonas = [
        {"nome": cfg["cidade"], "ret": [21, 2, 50, 27], "especies": []},
        {"nome": cfg["cidade"], "ret": [4, 27, 67, 45], "especies": []},
        {"nome": cfg["cidade"], "ret": [31, 46, 40, 59], "especies": []},
        {"nome": zn[0][0], "ret": [0, 0, 20, 26], "especies": zn[0][1]},
        {"nome": zn[1][0], "ret": [51, 0, 71, 26], "especies": zn[1][1]},
        {"nome": zn[2][0], "ret": [0, 46, 30, 59], "especies": zn[2][1]},
        {"nome": zn[3][0], "ret": [41, 46, 71, 59], "especies": zn[3][1]},
    ]
    # sem grama alta dentro da cidade
    for z in zonas[:3]:
        x0, y0, x1, y1 = z["ret"]
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if G.get(x, y) == '"':
                    G.put(x, y, ".")

    # ---------------------------------------------------- casas do reino e sprites
    # casa_pedra_6 fica de fora: a arte é um quadrado de cânion com fundo, não uma casa recortada
    casas = sorted(f[:-4] for f in os.listdir(ARTE) if f.startswith("casa_%s_" % tema) and f.endswith(".png") and not f.endswith("_hd.png") and f != "casa_pedra_6.png")
    escola = "escola_%s" % tema
    if not os.path.exists(os.path.join(ARTE, escola + ".png")):
        escola = "academia_arcana"
    sprites = {"T": cfg["arvores"]}
    for nome, l in letra.items():
        sprites[l] = ["obj_%s_%s" % (tema, nome)]
    sobre_agua = "".join(letra[n] for n, p in cfg["props"] if p == "agua") + ("567" if tema == "agua" else "")

    # Fase K1: 10 totens rúnicos por capital, ao lado das trilhas (letra '@')
    from totens_mapa import colocar_totens
    colocar_totens(G.g, 5, G.semente + 99, chao=".,", trilha="=:", dist_min=16)
    # M2: rotinas (2 a 4 paradas, ida e volta, com pausas): casa → praça → trabalho
    passeios = []
    praca_pts = [(34, 19), (37, 19), (34, 24), (37, 24), (32, 15), (39, 15)]
    trabalho = [(10, 36), (60, 36), (24, 44), (48, 44), (35, 30), (20, 31), (52, 31), (35, 50)]
    papeis_ronda = ["morador", "crianca", "morador", "aluno", "artesao", "crianca", "comerciante", "morador"]
    for i, papel in enumerate(papeis_ronda):
        porta = portas_casas[(i * 3) % len(portas_casas)] if portas_casas else (35, 30)
        inicio = (porta[0], porta[1] + 1)
        paradas = [inicio, praca_pts[i % len(praca_pts)], trabalho[i % len(trabalho)]][: 2 + (i % 2)]
        paradas = [pp if G.get(*pp) in PASSA else (perto(pp, PASSA) or pp) for pp in paradas]
        tr = TR.rotina(G, rng, paradas, PASSA)
        if tr and len(tr) >= 2:
            nome = {"aluno": "Aluno", "crianca": "Criança", "artesao": nome_art}.get(papel, TR.NOMES_PAPEL[papel])
            passeios.append({"sprite": sprite_de(papel, i + 3), "pontos": [list(x) for x in tr], "vaivem": True,
                             "pausa": 2.5, "papel": papel, "nome": nome, **quem("a%d" % (i + 1))})
    # quem se repete na mesma cidade ganha outra roupa (ferramentas/variar_moradores.py)
    vistos = {}
    for n in list(npcs.values()) + passeios + abertas:
        chave = "morador" if "morador" in n else "sprite"
        s = n[chave]
        v = vistos[s] = vistos.get(s, -1) + 1
        while v > 0 and not os.path.exists(os.path.join(ARTE, "%s_v%d.png" % (s, v))):
            v -= 1
        if v > 0:
            n[chave] = "%s_v%d" % (s, v)

    # quintais nos terrenos vazios, por último (não mexe em rota, porta nem totem)
    import quintais_mapa as QM
    mid = "reino_%s" % tema
    reservado = QM.reservas(mid, passeios) | {(x, y) for x in AV for y in range(27, 58)}
    parados = "@#~^TPYrfslRQbwvHCMFXONGuZzJjVaKUnqkhIidmWBtcApLEx1234567890" + "".join(LETRAS)
    QM.colocar_quintais(G.g, [[4, 27, 67, 45], [31, 46, 40, 53, ["jardim", "pomar"]], [22, 3, 49, 13, ["jardim", "pomar"]]], chegada, parados, G.semente + 7, reservado, tema=tema)
    sprites.update({l: s for l, s in QM.sprites(tema).items() if any(l in linha for linha in G.g)})

    k = lambda t: "%d,%d" % t
    especies = sorted({e for _, lista in zn for e in lista})
    return {
        "_comentario": "Capital do %s. Gerado por ferramentas/gerar_mapas_reinos.py; editável à mão." % cfg["nome"],
        "id": "reino_%s" % tema,
        "nome": cfg["nome"],
        "reino": tema,
        "tema": tema,
        "largura": W,
        "altura": H,
        "exterior": True,
        "chegada": list(chegada),
        "casas": casas,
        "sprites": sprites,
        "predios": {"E": escola, "F": "marco_%s" % tema if os.path.exists(os.path.join(ARTE, "marco_%s.png" % tema)) else "fonte"},
        "passeios": passeios,
        "casas_abertas": abertas,
        "pedidos": pedidos,
        "bloqueia": "".join(LETRAS) + QM.LETRAS,
        "sobre_agua": sobre_agua,
        "legenda": {"E": cfg["escola"], "x": "porta da escola", "X": "Portão dos Reinos", "C": "casa", "d": "porta",
                    "K": "barraca do mercado", "F": "fonte", "@": "Totem Rúnico (coleta: gira a cada 3 min)", "8": "pedra de mineração (melhora com a campanha)",
                    "9": "pedra de mineração (melhora com a campanha)", "0": "pedra de mineração (melhora com a campanha)",
                    **{l: "objeto: %s" % n for n, l in letra.items()}, **QM.NOMES},
        "especies_selvagens": especies,
        "zonas": zonas,
        "placas": {k(p): t for p, t in placas.items()},
        "npcs": {k(p): n for p, n in npcs.items()},
        "portas": {},
        "loja": {"pocao": 10, "super_pocao": 50, "reviver": 100, "selo_cobre": 8, "selo_prata": 90, "selo_ouro": 360},
        "falas_portas": {
            "x": ["%s. Lá dentro, alunos treinam com seus Místicos sob o olhar de %s." % (cfg["escola"], nome_prof)],
            "d": ["A porta está trancada. Alguém lá dentro diz: \"Volte mais tarde, aprendiz.\""],
            "i": ["Você bate na porta. Ninguém atende."],
            "n": ["Você se senta um pouco e observa o movimento de %s." % cfg["cidade"]],
            **QM.FALAS,
            "2": ["A boca da mina sopra um ar quente e metálico."],
        },
        "grade": ["".join(l) for l in G.g],
    }


def main():
    import tracados_reinos as TR
    especies = json.load(open(os.path.join(SAIDA, "..", "especies.json"), encoding="utf-8"))
    especies = especies.get("especies", especies)
    elementos = json.load(open(os.path.join(SAIDA, "..", "elementos.json"), encoding="utf-8"))
    elementos = elementos.get("elementos", elementos)
    nome_esp = lambda e: especies.get(e, {}).get("nome", e)
    nome_el = lambda t: elementos.get(t, {}).get("nome", t.capitalize()) if isinstance(elementos.get(t), dict) else t.capitalize()
    falas = {"_comentario": "GERADO por ferramentas/gerar_mapas_reinos.py (textos em tracados_reinos.py). Falas por papel e por reino, sorteadas sem repetir seguidas (core/falas.gd).",
             "geral": TR.FALAS_GERAIS}
    pedidos = {}
    for tema, cfg in REINOS.items():
        mapa = gerar(tema, cfg)
        caminho = os.path.join(SAIDA, "%s.json" % mapa["id"])
        json.dump(mapa, open(caminho, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        casas = sum(l.count("d") + l.count("i") for l in mapa["grade"])
        print("%s: %d casas, %d NPCs + %d em rotina" % (mapa["id"], casas, len(mapa["npcs"]), len(mapa["passeios"])))
        zonas_sel = [(z["nome"], z["especies"]) for z in mapa["zonas"] if z["especies"]]
        f = dict(TR.FALAS_REINO.get(tema, {}))
        f["dicas"] = TR.dicas_do_reino(cfg, zonas_sel, nome_esp)
        falas[tema] = f
        quem = [(n["pedido"], n["nome"], CONVERSAS["gente"][tema][n["pessoa"].split(":")[1]]) for n in mapa["npcs"].values() if "pedido" in n]
        pedidos.update(TR.pedidos_do_reino(tema, cfg, quem, nome_el(tema)))
    json.dump(falas, open(os.path.join(SAIDA, "..", "falas_npc.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    json.dump({"_comentario": "GERADO por ferramentas/gerar_mapas_reinos.py. Pedidos dos moradores (M2); o jogo junta com missoes.json.",
               "pedidos": pedidos}, open(os.path.join(SAIDA, "..", "pedidos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok: falas_npc.json e %d pedidos" % len(pedidos))


if __name__ == "__main__":
    main()
