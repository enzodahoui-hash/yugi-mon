#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) do que ainda falta no jogo em 14/12:
ilustração das 35 cartas, fundo de batalha do Fogo, totem e ícones das Fases K e L,
móveis da casa do jogador, marcos do centro de cada cidade (Fase M) e duas refações.

Gera docs/arte/artes-restantes-flow.html (página com botão de copiar e caixa de feito).
Rodar: python ferramentas/gerar_artes_restantes_doc.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402
import gerar_doc_flow as gf  # noqa: E402
import gerar_reinos_vivos_doc as rv  # noqa: E402

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "arte")

CARTA = (
    "Trading-card illustration for an ORIGINAL fantasy game about young wizards and magical creatures. Only the picture "
    "that goes inside the card frame: no card border, no frame, no text, no letters, no numbers, no symbols of existing "
    "brands or games. Square image (1:1), the subject big and centered, readable when small. "
    "Art style (follow strictly): clean 2D cartoon/anime fantasy illustration, cel shading with at most 3 tones per "
    "color, thick soft dark outlines, vivid saturated colors, simple background that fades to the card's color at the "
    "edges, magic effects drawn as clear shapes (no glow bloom, no blur). Forbidden: photorealism, 3D render, painterly "
    "or watercolor look, people's faces in close-up, existing characters or creatures from any franchise.")

# Cores do fundo de cada elemento (para o jogador reconhecer o elemento da carta)
COR = {
    "": "deep violet and gold (arcane magic, no element)",
    "fogo": "red, orange and ember gold", "agua": "turquoise, deep blue and white foam",
    "pedra": "earth brown, sand and bronze", "vento": "pale sky blue, white and silver",
    "neve": "ice blue, white and lilac", "floresta": "emerald green, moss and golden light",
    "pantano": "murky olive green, violet and lime",
}

# id, nome, elemento, cena
CARTAS = [
    ("furia_arcana", "Fúria Arcana", "",
     "a young wizard's hand raised in a fist wrapped in swirling violet arcane flames, rune sparks bursting around it, "
     "a feeling of sudden power"),
    ("escudo_runas", "Escudo de Runas", "",
     "a round shield made of floating glowing golden runes in a circle, a wizard's open palm behind it, "
     "small arcane sparks bouncing off the shield"),
    ("maldicao", "Maldição da Fraqueza", "",
     "a dark purple chain of curse runes coiling around a shadowy claw that cracks and weakens, drops of dark mist "
     "falling, an eerie green-violet light"),
    ("bencao", "Bênção Restauradora", "",
     "two gentle hands holding a warm golden light shaped like a blooming flower, soft feathers and small hearts of "
     "light floating up"),
    ("reforco", "Chamado de Reforço", "",
     "a glowing summoning circle on the ground with a bright beam rising and the silhouette of a creature leaping out "
     "of it, ready to strike"),
    ("fusao", "Fusão Elemental", "",
     "seven small orbs of different elements (fire, water, stone, wind, ice, leaf, swamp) spiraling together into one "
     "brilliant prismatic star"),
    ("aprisionamento", "Selo de Aprisionamento", "",
     "a large ornate capture seal (a round metal disc with a rune ring and a keyhole) opening and pulling glowing "
     "chains of light toward it"),
    ("brasa_viva", "Brasa Viva", "fogo",
     "a single living ember with a tiny fierce face inside a cupped wizard hand, flames curling up like a crown"),
    ("mare_serena", "Maré Serena", "agua",
     "a calm wave curling into a spiral that holds a glowing water lotus, small droplets shining like pearls"),
    ("muralha_basalto", "Muralha de Basalto", "pedra",
     "a tall wall of dark hexagonal basalt columns rising from the ground with molten orange cracks, small rocks "
     "flying up"),
    ("passo_do_vento", "Passo do Vento", "vento",
     "a light leather boot taking a step in mid-air, trailing white wind ribbons and two small feathers, speed lines"),
    ("toque_glacial", "Toque Glacial", "neve",
     "a fingertip touching a surface that instantly blooms into a big snowflake of ice crystals spreading outward"),
    ("raiz_sedenta", "Raiz Sedenta", "floresta",
     "thick twisting roots rising from the soil and drinking small glowing green motes of energy, leaves sprouting "
     "along them"),
    ("nevoa_toxica", "Névoa Tóxica", "pantano",
     "a cracked swamp flask spilling a thick swirling lime-green mist shaped like grasping hands, bubbles and "
     "toxic drips"),
]
SUPREMOS = {
    "fogo": [("supremo_fogo", "Coroa de Brasas Eternas",
              "a colossal crown made of flames hovering over a volcano, its spikes raining fire down"),
             ("supremo_fogo_2", "Queda do Sol Rubro",
              "a giant blood-red sun falling from the sky toward the ground, the air shimmering with heat"),
             ("supremo_fogo_3", "Erupção do Coração da Terra",
              "the ground splitting open as a pillar of magma erupts straight up from the glowing heart of the earth")],
    "agua": [("supremo_agua", "Dilúvio Primordial",
              "an enormous tidal wave the height of a mountain, with an ancient spiral pattern in its foam"),
             ("supremo_agua_2", "Lágrima do Oceano Celeste",
              "a single gigantic teardrop of ocean water falling from a starry sky, galaxies reflected inside it"),
             ("supremo_agua_3", "Gêiser Abissal",
              "a towering geyser of deep-blue water bursting from an abyss, glowing deep-sea lights inside the column")],
    "pedra": [("supremo_pedra", "Queda da Montanha",
               "a whole mountain peak breaking off and falling down, boulders tumbling around it"),
              ("supremo_pedra_2", "Tremor dos Titãs",
               "two giant stone fists slamming the ground, shockwave rings and cracks spreading outward"),
              ("supremo_pedra_3", "Despertar do Colosso",
               "a gigantic stone colossus waking up from a cliff, its rune eyes lighting up, dust and rocks falling")],
    "vento": [("supremo_vento", "Olho do Ciclone",
               "the calm eye of a huge cyclone seen from above, a bright circle of sky in the middle of spiraling winds"),
              ("supremo_vento_2", "Martelo dos Céus",
               "a hammer made of storm clouds and lightning striking down from the sky"),
              ("supremo_vento_3", "Coluna de Furacão",
               "a vertical column of hurricane winds rising into the clouds, leaves and feathers spinning inside it")],
    "neve": [("supremo_neve", "Inverno Absoluto",
              "a frozen world under a pale moon, a huge snowflake rune glowing in the sky, everything covered in ice"),
             ("supremo_neve_2", "Estrela Glacial Cadente",
              "a shooting star made of ice falling from the night sky, leaving a trail of snow crystals"),
             ("supremo_neve_3", "Catedral de Gelo",
              "a majestic cathedral of ice spikes erupting from the ground, light shining through its crystal walls")],
    "floresta": [("supremo_floresta", "Coração da Mata Antiga",
                  "an ancient giant tree with a glowing green heart in its trunk, roots spreading light across the forest"),
                 ("supremo_floresta_2", "Chuva de Sementes Estelares",
                  "glowing seeds falling from a starry sky like a meteor shower, sprouting into bright plants on impact"),
                 ("supremo_floresta_3", "Vendaval de Pétalas Eternas",
                  "a whirlwind of golden and pink petals spiraling powerfully, sharp as blades")],
    "pantano": [("supremo_pantano", "Abraço do Lodo Ancestral",
                 "huge arms of ancient mud and roots rising from a dark swamp to grab everything, glowing violet eyes "
                 "in the mud"),
                ("supremo_pantano_2", "Dilúvio Pestilento",
                 "a heavy rain of toxic lime-green drops falling from bruised violet clouds over a swamp"),
                ("supremo_pantano_3", "Tempestade de Miasma",
                 "a swirling storm of thick violet and green miasma with lightning inside, over dead swamp trees")],
}
NOME_EL = {"fogo": "Fogo", "agua": "Água", "pedra": "Pedra", "vento": "Vento", "neve": "Neve",
           "floresta": "Floresta", "pantano": "Pântano"}

MOVEIS = [
    ("casa_basico", "Móveis da casa: básicos (níveis 1 e 2)",
     "simple single wooden bed with a patchwork quilt, small round wooden table, wooden stool, small wardrobe, "
     "bedside table with a candle, woven rug, wall shelf with jars, small fireplace with a pot, wooden bench"),
    ("casa_cozinha", "Móveis da casa: cozinha e jardim (nível 3)",
     "kitchen stove with a kettle, kitchen counter with bread and vegetables, dining table with two chairs, "
     "water barrel, garden soil bed with small glowing magic fruit plants, watering can on a crate, "
     "flower pots set, hanging herb rack, display stand with a round glass dome for a small creature"),
    ("casa_luxo", "Móveis da casa: sobrado e mansão (níveis 4 e 5)",
     "large double bed with a starry canopy, grand stone fireplace with rune carvings, tall arcane bookshelf, "
     "trophy shelf with golden cups and medals, alchemy workbench with potions, big glass display case with a "
     "glowing crystal, wizard's armchair, telescope on a stand, magic globe of the seven kingdoms"),
]

MARCOS = [
    ("fogo", "a great open-air FORGE in the center of a volcanic city: a huge stone anvil and forge furnace with a "
             "channel of glowing lava, bronze chimneys and chains, about 6x5 tiles"),
    ("agua", "a tall white LIGHTHOUSE on a small rocky island with a turquoise dome lamp and a little pier, "
             "about 4x7 tiles"),
    ("floresta", "the MOTHER TREE: a gigantic ancient tree with a wide canopy, lanterns hanging from the branches, "
                 "a spiral wooden stair around the trunk, about 7x8 tiles"),
    ("neve", "a round FROZEN LAKE plaza with a small ice-skating rink, a snow statue in the middle and lamp posts "
             "around it, seen from above, about 7x5 tiles"),
    ("pantano", "a huge weeping WILLOW with a tavern built into its roots, lanterns, a wooden deck over the water, "
                "about 7x7 tiles"),
    ("vento", "a GIANT WINDMILL on a stone base with four huge sails and colorful flags, about 5x8 tiles"),
    ("pedra", "the MINE ELEVATOR: a big wooden mine-shaft tower with a pulley wheel, ropes, a cage lift and mine-cart "
              "rails going in, about 5x7 tiles"),
]

COMO_USAR = [
    "No Google Flow escolha gerar IMAGEM. O formato está em cada pedido (1:1 para as cartas, 16:9 para o resto).",
    "Copie o pedido, gere e escolha a melhor opção. Baixe pelo botão de download (não tire print e não baixe com ela selecionada).",
    "Cartas: o desenho entra atrás da moldura que já existe, então não pode ter borda nem texto. A cor do fundo diz o elemento.",
    "Supremos: gere o 1º de cada elemento e anexe-o como referência nos outros dois, para ficarem da mesma família.",
    "Mande as imagens aqui no chat: eu converto e subo para o jogo.",
    "Se sair realista ou borrado, gere de novo acrescentando: \"flat cel shading, thick outline, simpler\" (cartas) ou \"crisp pixel art, flat colors\" (mapa).",
]


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def montar():
    secoes = []
    # 1) Cartas comuns e de elemento
    itens = []
    for id_, nome, el, cena in CARTAS:
        itens.append(item(id_, nome, "Formato 1:1. Cor do fundo: " + COR[el] + ".", f"{id_}.png",
                          f"mande no chat (vira arte/cartas/{id_}.png)",
                          f"{CARTA}\n\nCard: \"{nome}\". Scene: {cena}. Background colors: {COR[el]}."))
    secoes.append(("cartas", "Cartas", "As 14 cartas de magia (7 arcanas e 7 de elemento).", "#9b7bff", itens))
    # 2) Supremos
    itens = []
    for el, lista in SUPREMOS.items():
        for k, (id_, nome, cena) in enumerate(lista):
            nota = ("Formato 1:1. Gere este primeiro e use como referência nos outros 2 do elemento."
                    if k == 0 else "Formato 1:1. Anexe o 1º supremo do elemento como referência.")
            ref = "" if k == 0 else (" Use the ATTACHED image as a style reference: same family of art, same colors "
                                     "and the same epic scale, but a different scene.")
            itens.append(item(id_, f"{NOME_EL[el]}: {nome}", nota, f"{id_}.png",
                              f"mande no chat (vira arte/cartas/{id_}.png)",
                              f"{CARTA}\n\nThis is a SUPREME card, the rarest and most epic in the game: a huge, "
                              f"overwhelming magical event seen from far away, dramatic composition, a thin golden "
                              f"light outlining the main shape. Card: \"{nome}\". Scene: {cena}. Background colors: "
                              f"{COR[el]}.{ref}"))
    secoes.append(("supremos", "Supremos", "21 cartas supremas: 3 por elemento.", "#f2c14e", itens))
    # 3) Fundo de batalha do Fogo + Fases K e L
    fogo = next(k for k in gf.KINGDOMS if k[0] == "fogo")
    itens = [item("batalha_fogo", "Fundo de batalha: Fogo",
                  "Formato 16:9. É o único reino sem fundo próprio. Se puder, anexe a arte conceitual do Fogo.",
                  "batalha_fogo.png", "mande no chat (vira arte/batalha/fogo.png)",
                  "Battle background painting for a 2D creature-battle game: " + fogo[9] + ". Palette: " + fogo[6]
                  + ".\n\nStyle: clean cartoon/anime fantasy background painting, cel shading with at most three tones "
                  "per color, soft outlines, vivid colors, no photorealism.\n\n" + gf.BATTLE)]
    itens.append(item("totem", "Totem Rúnico (pronto)", "Formato 1:1, fundo verde. Ponto de coleta do mapa (Fase K).",
                      "totem.png", "mande no chat (vira obj_totem_runico)",
                      "A single map object for a top-down 3/4 pixel-art RPG world map: a RUNE TOTEM collection point, a "
                      "short carved grey stone pillar about 2 tiles wide and 3 tiles tall (one tile = 16x16 pixels) with a "
                      "round flat stone disk floating above it, the disk engraved with a ring of glowing bright blue runes, "
                      "small blue crystals on the base, moss at the bottom. Plain flat pure GREEN background #00FF00 around "
                      "the object, no ground, no text. Crisp pixel art, limited palette, clean dark outlines, 2-3 shading "
                      "tones, no blur, no glow bloom. Must be ORIGINAL."))
    itens.append(item("totem_usado", "Totem Rúnico (usado)", "Anexe o totem pronto e cole este pedido.",
                      "totem_usado.png", "mande no chat (vira obj_totem_runico_usado)",
                      "Same object as the attached image, same size and position, but the runes are dark violet and "
                      "unlit, the disk rests still and lower, no glow, the crystals are dull. Plain flat pure GREEN "
                      "background #00FF00."))
    icones = [
        ("icones_k", "Ícones: Vela do Laço, Chá do Estudo, Expedição", "vela_laco cha_estudo expedicao",
         "1) a short violet magic candle with a golden rope tied around it in a loop, small lilac flame; "
         "2) a small teacup with steaming green tea and an open book symbol on the cup, golden rim; "
         "3) a leather explorer backpack with a rolled map and a small compass hanging on it"),
        ("icones_l", "Ícones: Bússola de Rastreio, Pedra de Engrenagem, Óleo Arcano", "bussola_rastreio pedra_engrenagem oleo_arcano",
         "1) a brass tracking compass with a glowing paw-print rune on the dial and a blue needle; "
         "2) a round grey evolution stone with a golden gear embedded in it and small rune lines; "
         "3) a small oil can of dark metal with a long spout, a drop of glowing violet oil at the tip"),
    ]
    for id_, titulo, nomes, lista in icones:
        itens.append(item(id_, titulo, "Formato 16:9, fundo branco. Três ícones numa linha.", f"{id_}.png",
                          f"misticos itens {id_}.png 3 1 {nomes}",
                          "Item icon sheet: 3 separate icons in one row, generous empty space between them, same size. "
                          f"In order: {lista}. " + gi.ICONE))
    secoes.append(("mapa", "Batalha, totem e ícones", "Fundo do Fogo e as artes das Fases K e L.", "#e8613a", itens))
    # 4) Casa: móveis + refações
    itens = []
    for id_, titulo, lista in MOVEIS:
        itens.append(item(id_, titulo, "Formato 16:9, fundo verde. 9 móveis separados numa grade 3x3.",
                          f"moveis_{id_}.png", f"misticos cenario moveis moveis_{id_}.png {id_} <9 nomes>",
                          "Theme: the cozy home of a young wizard apprentice, warm wood, grey stone, dark-blue fabric with "
                          "small gold star patterns. " + gi.FOLHA.format(lista=lista) + " " + gi.ESTILO))
    casa = next(it for s in rv.montar() for it in s[4] if it["id"] == "casa_fora")
    itens.append(item("refazer_casa3", "REFAZER: casa do jogador por fora (5 níveis)",
                      "Saiu com a etiqueta \"Wooden house with garden\" desenhada no nível 3. Baixe de novo pelo botão de "
                      "download, sem nenhuma casa selecionada (ou gere de novo).",
                      "casa_niveis.png", "mande no chat", casa["prompt"]))
    casca4 = next(it for s in rv.montar() for it in s[4] if it["id"] == "casa_dentro_4")
    itens.append(item("refazer_casca4", "FALTA: casa por dentro, nível 4 (Sobrado)",
                      "Foi a única casca que não veio.", "casa_nivel4.png", "mande no chat", casca4["prompt"]))
    secoes.append(("casa", "Casa do jogador", "Móveis para decorar e as duas artes que faltaram.", "#4caf50", itens))
    # 5) Marcos das cidades
    itens = []
    for el, desc in MARCOS:
        itens.append(item(f"marco_{el}", f"Marco do centro: {NOME_EL[el]}",
                          "Formato 16:9, fundo verde. O símbolo da cidade no traçado novo (Fase M).",
                          f"marco_{el}.png", f"mande no chat (vira marco_{el})",
                          f"A single large landmark building for a top-down 3/4 pixel-art RPG city map: {desc} "
                          "(one tile = 16x16 pixels). Entrance or front side facing down." + rv.SEM_GENTE + rv.VERDE
                          + " " + rv.ESTILO))
    secoes.append(("marcos", "Marcos das cidades", "O ponto central de cada capital no traçado novo.", "#3aa0e8", itens))
    return secoes


def main():
    g.COMO_USAR[:] = COMO_USAR
    secoes = montar()
    n = sum(len(s[4]) for s in secoes)
    page = g.gerar_html(secoes)
    page = (page.replace("<title>Novas espécies e personagens: pedidos para o Flow e o Gemini</title>",
                         "<title>Artes que faltam: pedidos para o Flow</title>")
                .replace("<h1>Novas espécies e personagens para o Flow e o Gemini</h1>",
                         "<h1>Artes que faltam no jogo: pedidos para o Flow</h1>")
                .replace("Criaturas originais inspiradas na fauna real e os personagens que faltam, no estilo do jogo.",
                         "Cartas, supremos, fundo do Fogo, totem e ícones, móveis da casa e marcos das cidades.")
                .replace("pedidos-gemini-feitos", "pedidos-artes-restantes-feitos")
                .replace("Lista de pedidos de arte para gerar no Google Flow ou no Gemini: novas criaturas inspiradas na "
                         "fauna real, lendárias, uma classe de dragões e personagens do jogo.",
                         "Pedidos de arte para o Google Flow do que ainda falta no jogo: ilustração das 35 cartas (14 "
                         "de magia e 21 supremas), fundo de batalha do Fogo, Totem Rúnico, ícones das Fases K e L, "
                         "móveis da casa do jogador e o marco central de cada capital."))
    os.makedirs(SAIDA, exist_ok=True)
    open(os.path.join(SAIDA, "artes-restantes-flow.html"), "w", encoding="utf-8").write(page)
    print(n, "pedidos")


if __name__ == "__main__":
    main()
