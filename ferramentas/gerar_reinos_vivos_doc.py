#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) da Fase M: casa do jogador em 5 níveis, baús, mais casas e moradores por reino.

Gera docs/arte/reinos-vivos-flow.html (página com botão de copiar).
O plano da fase está em docs/briefings/reinos-vivos-e-casa.md.
Rodar: python ferramentas/gerar_reinos_vivos_doc.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "arte")

ESTILO = (
    "Art style (follow strictly): classic 2D pixel-art RPG, crisp pixel art on a 16x16 pixel tile grid, top-down 3/4 view, "
    "no isometric diamond grid, no vanishing-point perspective, limited palette of 24-32 colors, clean dark outlines, "
    "2-3 shading tones per material, readable textures (planks, tiles, bricks, thatch, slate), small intentional details, "
    "no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, text, letters, numbers, "
    "logos, UI, watermark. Must be an ORIGINAL design, not copied from any existing game.")
VERDE = " Plain flat pure GREEN #00FF00 background around the subject, no ground shadow outside the object."
BRANCO = " Plain flat pure WHITE background, no ground, no shadow."
SEM_GENTE = " No characters, no creatures."

REINOS = [
    ("fogo", "Fogo", "#e8613a", "FIRE (volcanic, basalt, copper, embers, orange roofs)",
     ["a narrow basalt house with a copper chimney", "a blacksmith workshop with a leather awning and an anvil outside",
      "a stepped house with an orange tiled roof"],
     ["a low house with a courtyard and a fire brazier", "a two-story house with a bronze balcony",
      "a small hut with a black tiled roof and glowing embers in a pit by the door"],
     "a blacksmith woman in a leather apron; a boy carrying a coal bucket; a guard in bronze armor; a spice seller woman; "
     "an old man with a pipe; a young forge apprentice with goggles"),
    ("agua", "Água", "#3aa0e8", "WATER (sea, marble, turquoise domes, piers, coral)",
     ["a stilt house over the water with a fishing net hanging", "a marble house with a turquoise dome",
      "a boat shed with a small boat inside"],
     ["a seashell-shaped house with round windows", "a blue two-story house with a balcony over the water",
      "a fisherman's hut with a rack of drying fish"],
     "a fisherman with a straw hat; a girl holding a net; a sailor woman; a fish seller; a lighthouse guard; "
     "an old woman weaving nets"),
    ("floresta", "Floresta", "#4caf50", "FOREST (giant trees, wood, leaves, moss, flowers)",
     ["a house inside a hollow tree trunk", "a wooden cabin with a leaf roof", "a treehouse with a rope ladder"],
     ["a giant mushroom house", "a chalet with a moss roof and a vegetable garden",
      "a house built in the roots of a big tree with hanging lanterns"],
     "a lumberjack with an axe; a gardener woman with a watering can; a boy with a twig slingshot; an herbalist; "
     "a guard in a green cloak; an old man with a root staff"),
    ("neve", "Neve", "#9fd8ff", "SNOW (stone, steep snowy roofs, ice crystals, warm windows)",
     ["a stone house with a steep snowy roof", "a log cabin with a big pile of firewood",
      "a house with a small pointed tower"],
     ["a reinforced snow-brick dome house with a wooden door", "a house with an attached glass greenhouse",
      "a two-story house with a double chimney"],
     "a hunter woman in a fur coat; a boy pulling a sled; a guard in a white cloak; a hot tea seller woman; "
     "an old man with a long scarf; an ice skater girl"),
    ("pantano", "Pântano", "#7a9a3a", "SWAMP (stilts, dark wood, reeds, hanging lanterns, mist)",
     ["a reed stilt house with a hanging lantern", "a crooked cabin of dark wood", "a houseboat moored to a post"],
     ["a house on top of a short willow tree", "a cabin with a thatched roof and a wooden walkway",
      "a healer's hut with bundles of herbs hanging outside"],
     "a boatman with a pole; a healer woman with herbs; a boy with a frog on his shoulder; an eel fisher woman; "
     "a guard holding a lantern; an old storyteller woman"),
    ("vento", "Vento", "#b0c4ff", "WIND (high plateaus, white walls, blue roofs, flags, windmills)",
     ["a house with a small windmill on the roof", "a house with an open porch and colorful flags",
      "a round house with a weather vane"],
     ["a house on a tall pillar with a staircase", "a chalet with kites hanging from the eaves",
      "a house with a roof shaped like a ship sail"],
     "a miller with a flour sack; a girl holding a kite; a guard with a flowing blue cape; a messenger boy; "
     "a cloth seller woman; an old cloud watcher with a spyglass"),
    ("pedra", "Pedra", "#b08a5a", "STONE (canyon, carved rock, terraces, mine carts, crystals)",
     ["a house carved into a rock wall", "a stone house with a mine-cart rail in front",
      "a house with crystals growing on the roof"],
     ["a miner's house with a lantern and pickaxes by the door", "a two-story house of cut stone blocks",
      "a jeweler's workshop with a small display window"],
     "a miner with a helmet lamp; a jeweler woman with a magnifying glass; a boy with a toy mine cart; "
     "a guard in stone armor; a stonemason; an old woman with a crystal necklace"),
]

CASCAS = [
    (1, "Cabana", "a tiny one-room wooden cabin, about 10x7 tiles, plank floor, one small window"),
    (2, "Casinha", "a cozy two-room cottage, about 16x9 tiles, living room and bedroom separated by an inner wall "
                   "with a doorway"),
    (3, "Casa", "a family house, about 22x12 tiles, living room, bedroom, a kitchen corner and a back door to a small "
                "indoor garden patch with soil beds"),
    (4, "Sobrado", "the ground floor of a two-story house, about 24x14 tiles, with a staircase going up, a workshop "
                   "corner with tool racks on the wall and an empty trophy wall with shelves"),
    (5, "Mansão Arcana", "the main hall of an arcane manor, about 28x16 tiles, tall bookshelves built into the walls, "
                         "a spiral staircase to a tower, rune-carved stone floor and big arched windows"),
]

COMO_USAR = [
    "No Google Flow escolha gerar IMAGEM. Formato: paisagem (16:9) para casas, cascas e moradores; quadrado (1:1) para os baús.",
    "Copie o pedido, gere e escolha a melhor. Fundo verde #00FF00 no cenário e nos moradores; branco nos baús.",
    "Baixe pelo botão de download (não tire print) e salve com o nome do arquivo indicado.",
    "Mande a imagem aqui no chat para eu converter, ou rode no PC o comando indicado e depois: misticos importar.",
    "Se sair realista ou borrado, gere de novo acrescentando: \"crisp pixel art, flat colors, thick outline\".",
    "O plano completo (casa em 5 níveis, baús, traçado próprio de cada reino, NPCs com rotina) está em docs/briefings/reinos-vivos-e-casa.md.",
]


def montar():
    secoes = []
    # Casa por fora e por dentro + baús
    itens = [{
        "id": "casa_fora", "titulo": "Casa do jogador por fora: 5 níveis",
        "nota": "Uma imagem com as 5 construções lado a lado, da cabana à mansão. Viram os sprites da casa no mapa.",
        "arquivo": "casa_niveis.png", "comando": "mande no chat: eu converto as 5 figuras",
        "prompt": "Pixel-art sprite sheet of ONE wizard apprentice's home growing in 5 stages, shown side by side from left "
                  "to right, same style and same base materials (warm wood, gray stone, dark-blue slate roof with small star "
                  "ornaments), each stage clearly bigger than the previous: 1) a tiny one-room cabin with a crooked chimney "
                  "and a lantern by the door; 2) a small cottage with a second room and a flower box; 3) a family house with "
                  "a porch, a little vegetable garden and a low fence; 4) a two-story house with a balcony, an attached "
                  "workshop shed and a weather vane; 5) an arcane manor with a slim wizard tower, glowing rune windows, a "
                  "library wing and a small stable on the side. Door always at the bottom center of each building, all "
                  "buildings standing on the same baseline, generous green space between them." + SEM_GENTE + VERDE + " " + ESTILO,
    }]
    for n, nome, desc in CASCAS:
        itens.append({
            "id": f"casa_dentro_{n}", "titulo": f"Casa por dentro, nível {n}: {nome}",
            "nota": "Só paredes e chão (os móveis entram por cima e o jogador decora).",
            "arquivo": f"casa_nivel{n}.png", "comando": f"misticos cenario sala casa_nivel{n}.png int_casa_{n}",
            "prompt": f"Empty interior room shell for a 2D pixel-art RPG, seen top-down 3/4: {desc}. Walls and floor only, "
                      "NO furniture on the floor, entrance gap in the middle of the bottom wall, dark frame around the room."
                      + SEM_GENTE + " " + ESTILO,
        })
    itens.append({
        "id": "baus", "titulo": "Baús: madeira, reforçado e arcano",
        "nota": "Viram os ícones e os objetos dos baús que guardam itens em casa.",
        "arquivo": "baus.png", "comando": "misticos itens baus.png 3 1 bau_madeira bau_reforcado bau_arcano",
        "prompt": "Three treasure chests for a 2D pixel-art RPG, side by side, closed, 3/4 view, same size: 1) a simple wooden "
                  "chest with iron bands; 2) a reinforced chest with steel corners, a heavy lock and riveted plates; 3) an "
                  "arcane chest of dark blue wood with gold trim, a glowing violet rune seal on the lid and a few small "
                  "sparkles attached to it." + BRANCO + " " + ESTILO,
    })
    secoes.append(("casa", "Casa e baús", "A casa começa pequena e cresce em 5 níveis; baús somam espaço de guardar.",
                   "#f2c14e", itens))
    # Casas por reino
    itens = []
    for id_, nome, cor, tema, c1, c2, _m in REINOS:
        for k, casas in ((1, c1), (2, c2)):
            itens.append({
                "id": f"casas_{id_}_{k}", "titulo": f"{nome}: casas {k}",
                "nota": "3 casas novas, cada uma com um detalhe na frente. Nada de fileira de casas iguais.",
                "arquivo": f"casas_{id_}_{k}.png",
                "comando": f"misticos cenario casas casas_{id_}_{k}.png {id_}" + (" --inicio=3" if k == 2 else ""),
                "prompt": f"Pixel-art sprite sheet of three different village houses for a {tema} kingdom, side by side on "
                          f"the same baseline, door at the bottom center of each: 1) {casas[0]}; 2) {casas[1]}; "
                          f"3) {casas[2]}. Each house has its own small front detail (fence, barrel, flower pots, "
                          "clothesline or firewood pile). Generous green space between them." + SEM_GENTE + VERDE + " " + ESTILO,
            })
    secoes.append(("casas", "Casas dos reinos", "6 casas novas por reino, para as cidades não repetirem o mesmo sprite.",
                   "#e8a03a", itens))
    # Moradores
    itens = []
    for id_, nome, cor, tema, _c1, _c2, mor in REINOS:
        itens.append({
            "id": f"moradores_{id_}", "titulo": f"{nome}: 6 moradores",
            "nota": "Folha de 6 moradores em 4 direções. Enchem as ruas com NPCs que andam e conversam.",
            "arquivo": f"moradores_{id_}.png",
            "comando": f"misticos personagem mapa-auto moradores_{id_}.png morador_{id_} --linhas=4",
            "prompt": "Pixel-art character sprite sheet for a top-down 2D RPG: 6 different ORIGINAL villagers of a "
                      f"{tema} kingdom, one per column, each shown in 4 rows: facing down, facing left, facing right, "
                      f"facing up (standing pose). Chibi proportions about 2 heads tall, same scale for all. Villagers: {mor}."
                      " Generous space between figures, no text." + VERDE.replace(" around the subject", "") + " " + ESTILO,
        })
    secoes.append(("moradores", "Moradores", "NPCs novos por reino (o jogo passa de 6 para 15 a 25 por cidade).",
                   "#9b7bff", itens))
    return secoes


def main():
    g.COMO_USAR[:] = COMO_USAR
    secoes = montar()
    page = g.gerar_html(secoes)
    page = (page.replace("<title>Novas espécies e personagens: pedidos para o Flow e o Gemini</title>",
                         "<title>Reinos vivos e casa: pedidos para o Flow</title>")
                .replace("<h1>Novas espécies e personagens para o Flow e o Gemini</h1>",
                         "<h1>Reinos vivos e casa do jogador: pedidos para o Flow</h1>")
                .replace("Criaturas originais inspiradas na fauna real e os personagens que faltam, no estilo do jogo.",
                         "Casa em 5 níveis, baús, casas novas e moradores de cada reino, em pixel art no estilo do jogo.")
                .replace("pedidos-gemini-feitos", "pedidos-reinos-vivos-feitos")
                .replace("Lista de pedidos de arte para gerar no Google Flow ou no Gemini: novas criaturas inspiradas na "
                         "fauna real, lendárias, uma classe de dragões e personagens do jogo.",
                         "Pedidos de arte para o Google Flow: a casa do jogador em 5 níveis por fora e por dentro, baús, "
                         "6 casas novas e 6 moradores para cada um dos 7 reinos."))
    os.makedirs(SAIDA, exist_ok=True)
    open(os.path.join(SAIDA, "reinos-vivos-flow.html"), "w", encoding="utf-8").write(page)
    print(sum(len(s[4]) for s in secoes), "pedidos")


if __name__ == "__main__":
    main()
