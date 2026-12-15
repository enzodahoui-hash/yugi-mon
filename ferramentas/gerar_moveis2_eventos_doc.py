#!/usr/bin/env python3
"""Pedidos de arte da Fase O: móveis 2 (funções e conjuntos), festas (criaturas e trajes) e ícones de
eventos, conquistas e ofícios. Gera docs/arte/moveis2-eventos.html e .md.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402
import gerar_trajes_doc as gt  # noqa: E402
import gerar_doc_personagens as dp  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FUNCAO = [
    ("funcao_1", "Móveis com função (1)", "casa", [
        ("fogao_arcano", "a cast-iron stove with glowing blue rune burners and a copper pot on top, 2 tiles wide"),
        ("bigorna_runica", "a heavy black anvil on a stump with glowing orange runes and a hammer leaning on it"),
        ("canteiro", "a raised wooden garden bed with soil and three small sprouts, 2 tiles wide"),
        ("aquario_vivo", "a large round glass aquarium on a carved wooden stand, water plants and bubbles (no fish), 2 tiles wide"),
        ("poleiro", "a tall wooden bird perch with a small water bowl and feathers at the base"),
        ("lareira", "a stone fireplace with a warm fire, a mantel with candles, 3 tiles wide"),
        ("piano_encantado", "a small upright piano with floating music notes carved on it and a candelabra, 2 tiles wide"),
        ("parede_trofeus", "a wall-mounted wooden trophy board with empty medal hooks and a small shelf, 3 tiles wide"),
        ("estante_espiritos", "a tall glass display cabinet with small empty glowing pedestals on each shelf, 2 tiles wide"),
    ]),
    ("funcao_2", "Móveis com função (2) e decoração especial", "casa", [
        ("mesa_duelo", "a round duel table with a rune circle and two card slots carved on top, 2 tiles wide"),
        ("telescopio", "a brass telescope on a wooden tripod pointing up, with a small star map"),
        ("banheira", "a clawfoot bathtub with bubbles and a rubber-duck-like wooden toy, 2 tiles wide"),
        ("mesa_alquimia", "an alchemy table with colorful flasks, a small cauldron and a mortar, 2 tiles wide"),
        ("relogio_arcano", "a tall grandfather clock with moon and sun phases on the face"),
        ("caixa_musica", "a small ornate music box on a little round side table, lid open"),
        ("espelho_magico", "a tall standing mirror with a carved golden frame and a faint violet shimmer"),
        ("bau_grande", "a large reinforced treasure chest with iron bands and a rune lock, 2 tiles wide"),
        ("tapete_voador", "a richly patterned rolled-out flying carpet floating slightly above the floor, 2 tiles wide"),
    ]),
]

CONJUNTOS = [
    ("rustico", "Rústico", "rough pine wood, wool blankets, iron nails, warm browns and red-checkered cloth"),
    ("real", "Real", "polished dark wood, red velvet, gold trims and crown motifs"),
    ("floresta_encantada", "Floresta Encantada", "living wood with leaves, mushrooms, moss cushions and glowing flowers"),
    ("gelo_eterno", "Gelo Eterno", "carved ice and frosted glass, white fur, pale blue crystals"),
    ("vulcanico", "Vulcânico", "black basalt stone with orange lava cracks, red cushions, brass"),
    ("fundo_mar", "Fundo do Mar", "coral, sea shells, driftwood, pearls, aqua and teal fabrics"),
    ("oficina_automatos", "Oficina de Autômatos", "riveted steel, brass gears, blue rune lights, leather"),
    ("festa_lanternas", "Festa das Lanternas Ocas (sazonal)", "carved pumpkins as lanterns, purple and orange fabric, cute bats and candles"),
    ("festa_inverno", "Festa do Inverno Estrelado (sazonal)", "red and white fabric, pine garlands, gold stars, gift boxes, candy-cane-like stripes"),
]
PECAS = ["cama", "mesa", "cadeira", "sofa", "armario", "estante", "luminaria", "tapete", "decoracao"]
PECAS_EN = ("1) a bed, 2 tiles wide; 2) a table, 2 tiles wide; 3) a chair; 4) a sofa, 2 tiles wide; 5) a wardrobe, 2 tiles "
            "wide and 3 tall; 6) a bookshelf, 2 tiles wide and 3 tall; 7) a standing lamp; 8) a rug lying flat, 3x2 tiles; "
            "9) a signature decoration object of the set")

FESTAS_CRIATURAS = [
    ("abobrasma", "Abobrasma", ["neutro"], "a cute ghost living inside a carved pumpkin lantern, wispy body floating out of the top, glowing friendly eyes, orange and lavender", None),
    ("morcevela", "Morcevela", ["fogo"], "a small round bat with a lit candle flame on its head, wax drips like a little hat, purple and warm yellow", "bat"),
    ("gatombra", "Gatombra", ["pantano"], "a slim black cat made of soft shadow with violet glowing eyes and a crescent-moon tail tip", "black cat"),
    ("renacristal", "Renacristal", ["neve"], "a young reindeer with antlers of clear ice crystals and a scarf, snowflake spots, white and icy blue", "reindeer"),
    ("pinguisino", "Pinguisino", ["agua"], "a round penguin with a little golden bell on its chest and a red winter hat", "penguin"),
    ("ursoboto", "Urso-Biscoito", ["pedra"], "a chubby bear cub that looks like a gingerbread cookie with icing patterns and candy buttons", "bear cub"),
    ("confetim", "Confetim", ["vento"], "a small parrot-like bird made of colorful ribbons and confetti feathers, festive mask around the eyes", "parrot"),
    ("tamborel", "Tamborel", ["pedra"], "a small armadillo whose rolled shell looks like a festive drum with colorful ribbons", "armadillo"),
    ("serpentina", "Serpentina", ["vento"], "a long playful snake made of twisting streamer paper in many colors", None),
    ("milhaco", "Milhaço", ["floresta"], "a small creature shaped like a corn cob with leaf arms and a straw hat, cheerful face", None),
    ("espantalhim", "Espantalhim", ["floresta"], "a friendly little scarecrow spirit with a pumpkin-shaped straw head, patched clothes and crows-feather tuft", None),
    ("fogueirim", "Fogueirim", ["fogo"], "a small creature made of a cozy campfire with log legs and dancing flame hair, warm smile", None),
]

TRAJES_FESTA = [
    ("bruxo", "Traje de Bruxo (Lanternas Ocas)", "roupa de bruxo roxa e laranja com chapéu pontudo torto, capa curta com estrelas e uma abobrinha-lanterna pendurada no cinto",
     "roxo #5A3A8A, laranja #F08A2A, preto #22222A"),
    ("esqueleto", "Fantasia de Esqueleto (Lanternas Ocas)", "macacão preto com ossos brancos desenhados, capuz com caveirinha simpática",
     "preto #22222A, branco #F4F1E8"),
    ("inverno", "Roupa de Inverno Estrelado", "casaco vermelho com borda branca felpuda, gorro com pompom, cachecol verde com estrelas douradas",
     "vermelho #C04A4A, branco #F4F1E8, verde #3B7A3A, dourado #E8B84A"),
    ("fitas", "Fantasia das Fitas (carnaval)", "roupa colorida de festa com fitas penduradas, máscara de olhos com plumas e lantejoulas",
     "rosa #E07AB0, amarelo #F2D03A, azul #3FA7FF, verde #5FAF4A"),
    ("caipira", "Roupa da Colheita", "camisa xadrez, calça com remendos, chapéu de palha com flor, lenço no pescoço",
     "xadrez vermelho #C04A4A, palha #E8D07A, jeans #4A6A9A"),
]

ICONES = [
    ("icones_conquistas", "Medalhas, troféu, ficha da festa, presente e calendário", 4, 2,
     [("medalha_bronze", "a round bronze medal with a ribbon and a star"), ("medalha_prata", "the same medal in silver"),
      ("medalha_ouro", "the same medal in gold"), ("medalha_platina", "the same medal in platinum with a small blue gem"),
      ("trofeu", "a golden trophy cup with two handles and a rune"), ("ficha_festa", "a round festival token coin with a lantern symbol, purple and orange"),
      ("presente", "a gift box with a red ribbon bow"), ("calendario_login", "a small desk calendar with a golden star on one day")]),
    ("icones_ingredientes", "Ingredientes da cozinha", 4, 3,
     [("mel_inseto", "a small jar of golden honey with a dipper"), ("leite_nuvem", "a glass bottle of fluffy cloud-white milk"),
      ("sal_pedra", "a small pile of pink rock salt crystals"), ("trigo", "a bundle of wheat"),
      ("pimenta_fogo", "a red chili pepper with a tiny flame tip"), ("alga_mare", "a curled green-blue seaweed"),
      ("cogumelo_bosque", "a plump red-capped mushroom with white dots"), ("menta_gelo", "frosty mint leaves with ice crystals"),
      ("raiz_brejo", "a knobby purple root"), ("flor_vento", "a light feathery white-blue flower"),
      ("cristal_sal", "an amber spice crystal"), ("semente", "a small glowing green seed")]),
    ("icones_pratos", "Pratos da Cozinha Arcana", 4, 2,
     [("torta_frutas", "a berry pie with a lattice top"), ("ensopado_brasa", "a bowl of red stew with a small flame above it"),
      ("cha_nevoa", "a teacup with misty blue steam"), ("pao_minerador", "a round loaf of bread with a small pickaxe mark"),
      ("banquete_mago", "a festive platter with roast, fruits and a candle"), ("doce_cintilante", "a sparkling star-shaped candy"),
      ("biscoito_estrelado", "a star-shaped cookie with white icing"), ("torta_abobora", "a pumpkin pie slice")]),
    ("icones_forja", "Forja: pedaços de veio e ferramentas", 4, 2,
     [("pedaco_branco", "a white ore chunk"), ("pedaco_verde", "a green ore chunk"), ("pedaco_azul", "a blue ore chunk"),
      ("pedaco_vermelho", "a red ore chunk"), ("pedaco_amarelo", "a glowing golden-yellow ore chunk"),
      ("picareta_ferro", "an iron pickaxe"), ("picareta_aco", "a black-steel pickaxe with violet runes"),
      ("orbe_forjado", "a capture orb with a riveted metal band and glowing runes")]),
]

COMO_USAR = [
    "Móveis e conjuntos: Google Flow, formato 16:9, fundo verde #00FF00. Mande a imagem aqui que eu converto.",
    "Criaturas das festas: fundo branco, quadrado 1:1 (como as outras criaturas).",
    "Trajes das festas: ChatGPT ou Gemini, ANEXANDO a folha de referência do protagonista adolescente do mesmo gênero.",
    "Ícones: fundo branco, na grade indicada (colunas x linhas).",
]


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def montar():
    secoes = []
    itens = []
    for fid, titulo, grupo, lista in FUNCAO:
        desc = "; ".join(f"{i + 1}) {d}" for i, (_, d) in enumerate(lista))
        nomes = " ".join(n for n, _ in lista)
        itens.append(item(fid, titulo, "Folha 3x3, fundo verde.", f"obj_int_{grupo}_*.png",
                          f"misticos cenario moveis imagem.png {grupo} {nomes}",
                          gi.FOLHA.format(lista=desc) + " Cozy magical home style, warm wood and soft rune glows.\n\n" + gi.ESTILO))
    secoes.append(("funcao", "Móveis com função", "Fogão, bigorna, jardim, aquário, lareira, troféus...", "#c08a3a", itens))

    itens = []
    for cid, nome, mat in CONJUNTOS:
        nomes = " ".join(f"{cid}_{p}" for p in PECAS)
        itens.append(item(f"conj_{cid}", f"Conjunto {nome}", "Folha 3x3, fundo verde. As 9 peças combinam entre si.",
                          f"obj_int_moveis2_{cid}_*.png", f"misticos cenario moveis imagem.png moveis2 {nomes}",
                          gi.FOLHA.format(lista=PECAS_EN) + f" All 9 objects belong to ONE matching furniture set. Materials and colors: {mat}.\n\n" + gi.ESTILO))
    itens.append(item("pisos_paredes", "Papéis de parede e pisos", "Folha 3x3, fundo verde. Cada quadro é uma amostra quadrada que repete sem emenda.",
                      "obj_int_decor_*.png",
                      "misticos cenario moveis imagem.png decor parede_listras parede_floral parede_runas parede_pedra piso_tabuas piso_xadrez piso_marmore piso_grama piso_tapete",
                      "Sheet of 9 separate square seamless tiling texture swatches for a top-down 3/4 pixel-art RPG house, 3x3 grid with "
                      "empty space between them, each swatch 32x32 pixels scaled up, plain flat pure GREEN background #00FF00, no text. "
                      "In order: 1) striped cream and green wallpaper; 2) floral blue wallpaper; 3) violet wallpaper with small gold runes; "
                      "4) grey stone brick wall; 5) warm wooden floor planks; 6) black and white checkered floor; 7) white marble floor; "
                      "8) indoor soft grass floor with tiny flowers; 9) red patterned carpet floor.\n\n" + gi.ESTILO))
    secoes.append(("conjuntos", "Conjuntos de móveis", f"{len(CONJUNTOS)} conjuntos de 9 peças, mais pisos e paredes", "#8B6B3E", itens))

    itens = []
    for id_, nome, els, forma, animal in FESTAS_CRIATURAS:
        itens.append(item(id_, nome, "Quadrado 1:1, fundo branco. Só aparece na festa.", f"{id_}.png",
                          f"misticos sprite imagem.png {id_}", g.pedido_criatura(nome, els, forma, animal, 1, 1)))
    secoes.append(("festas", "Criaturas das festas", "3 por festa: Lanternas Ocas, Inverno Estrelado, Fitas e Colheita", "#e07ab0", itens))

    itens = []
    for id_, nome, roupa, paleta in TRAJES_FESTA:
        for gen in ("menino", "menina"):
            dna = gt.BASE[gen] + ". VESTE: " + roupa + ". Mesmo rosto e cabelo da folha anexada; só a roupa muda."
            itens.append(item(f"traje_{id_}_{gen}", f"{nome} ({gen})", "Prêmio ou loja da festa.", f"traje_{id_}_{gen}.png",
                              f"misticos personagem mapa-auto imagem.png traje_{id_}_{gen}",
                              dp.pedido("SPRITES DE ANDAR NO MAPA do personagem da folha de referência anexada, com uma ROUPA NOVA.",
                                        f"protagonista {gen}", dna, "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, " + paleta,
                                        dp.diagrama_mapa(dp.ALTURA["adolescente"][1]))))
    secoes.append(("trajes_festa", "Trajes das festas", f"{len(TRAJES_FESTA)} trajes, menino e menina", "#6A4AB8", itens))

    itens = []
    for fid, titulo, c, l, lista in ICONES:
        desc = "; ".join(f"{i + 1}) {d}" for i, (_, d) in enumerate(lista))
        ids = " ".join(n for n, _ in lista)
        itens.append(item(fid, titulo, f"Fundo branco, {c} colunas x {l} linhas.", "jogo/arte/itens/<id>.png",
                          f"misticos itens imagem.png {c} {l} {ids}",
                          f"Item icon sheet: {len(lista)} separate icons in a {c}x{l} grid ({c} per row), generous empty space between "
                          f"them, all the same size. In reading order: {desc}. " + gi.ICONE))
    secoes.append(("icones", "Ícones: conquistas, eventos e ofícios", "Medalhas, ingredientes, pratos e forja", "#4f8fd1", itens))
    return secoes


def main():
    secoes = montar()
    g.COMO_USAR[:] = COMO_USAR
    html = g.gerar_html(secoes)
    html = html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Móveis 2, festas e ofícios: pedidos")
    html = html.replace("Novas espécies e personagens para o Flow e o Gemini", "Móveis 2, festas e ofícios")
    html = html.replace("pedidos-gemini-feitos", "pedidos-moveis2-feitos")
    open(os.path.join(RAIZ, "docs", "arte", "moveis2-eventos.html"), "w", encoding="utf-8").write(html)
    md = ["# Móveis 2, festas e ofícios: pedidos\n"] + ["- " + c for c in COMO_USAR] + [""]
    n = 0
    for _, titulo, sub, _, itens in secoes:
        md.append(f"## {titulo}\n{sub}\n")
        for it in itens:
            n += 1
            md.append(f"### {it['titulo']}\n{it['nota']}\n\nComando: `{it['comando']}`\n\n```\n{it['prompt']}\n```\n")
    open(os.path.join(RAIZ, "docs", "arte", "moveis2-eventos.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok", n, "pedidos")


if __name__ == "__main__":
    main()
