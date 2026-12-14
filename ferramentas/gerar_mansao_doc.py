#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) da Mansão Arcana e do Companheiro (Fase M, acréscimo de 14/12):
mansão por fora, 7 cômodos vazios, 9 folhas de móveis (81 móveis) e os móveis do companheiro.

Gera docs/arte/mansao-flow.html (página com botão de copiar e caixa de feito).
Rodar: python ferramentas/gerar_mansao_doc.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402
import gerar_reinos_vivos_doc as rv  # noqa: E402

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "arte")

TEMA = ("Theme: the ARCANE MANOR of a master wizard, the most luxurious home in the game: dark polished wood, "
        "white and grey marble, deep-blue velvet with small gold star patterns, brass details and soft violet "
        "magic crystals.")

CASCA = ("Empty interior room shell for a 2D pixel-art RPG, seen top-down 3/4: {desc}. Walls and floor only, "
         "NO furniture on the floor (the player decorates it), {porta}, dark frame around the room."
         + rv.SEM_GENTE + " " + rv.ESTILO)

# id, nome, tamanho (w h em tiles), descrição, porta
COMODOS = [
    ("mansao_salao", "Grande Salão (entrada)", 34, 20,
     "the GRAND HALL of an arcane manor, about 34x20 tiles, a wide double staircase going up at the back wall, "
     "a checkered white and dark marble floor with a big rune circle in the middle, tall arched windows, "
     "brass chandeliers hanging from the ceiling beams, doors on the left and right walls to other rooms",
     "entrance gap in the middle of the bottom wall"),
    ("mansao_quarto", "Quarto principal", 22, 14,
     "the MASTER BEDROOM of an arcane manor, about 22x14 tiles, dark wood floor, deep-blue walls with gold star "
     "stencils, a big round window showing the night sky, a small balcony door on the right",
     "door gap in the middle of the bottom wall"),
    ("mansao_biblioteca", "Biblioteca da torre", 20, 18,
     "the round TOWER LIBRARY of an arcane manor, about 20x18 tiles, curved walls fully lined with built-in "
     "bookshelves, a spiral stair going up along the wall, a mosaic floor with the seven elements",
     "door gap in the middle of the bottom wall"),
    ("mansao_galeria", "Galeria dos Lendários", 30, 14,
     "the LEGENDARY GALLERY of an arcane manor, a long hall about 30x14 tiles, polished marble floor with a red "
     "carpet runner, empty alcoves with spotlights along the back wall for display pedestals, golden trims",
     "door gap in the middle of the bottom wall"),
    ("mansao_cofre", "Cofre dos Baús (armazém)", 24, 16,
     "the TREASURE VAULT of an arcane manor, about 24x16 tiles, thick stone walls, iron-reinforced pillars, "
     "a big round vault door open on the back wall, warm lamp light, clean stone floor with space for many chests",
     "door gap in the middle of the bottom wall"),
    ("mansao_estufa", "Jardim de inverno (estufa)", 26, 16,
     "the GLASS GREENHOUSE of an arcane manor, about 26x16 tiles, glass walls and roof with a brass frame, "
     "soil beds along the walls, a stone path, a small pond in one corner, sunlight coming through the glass",
     "door gap in the middle of the bottom wall"),
    ("mansao_companheiro", "Sala do Companheiro", 18, 12,
     "a cozy PLAYROOM for the wizard's creature companion inside an arcane manor, about 18x12 tiles, soft green "
     "carpet floor, a round low window, wooden walls with small paw-print and star paintings, a little pet door",
     "door gap in the middle of the bottom wall"),
]

# id, título, preço (faixa), lista dos 9
MOVEIS = [
    ("mansao_quarto", "Quarto", "200 a 1.500 Aço",
     "royal four-poster bed with deep-blue velvet curtains, tall carved wardrobe, vanity table with a round mirror, "
     "small bedside table with a crystal lamp, cushioned bench at the foot of the bed, round star rug, standing "
     "mirror, dresser with drawers, potted moon flower"),
    ("mansao_sala", "Sala de estar", "150 a 1.200 Aço",
     "long velvet sofa, two matching armchairs, low round coffee table with a tea set, big oval rug, floor lamp "
     "with a crystal, tall grandfather clock, side table with a vase of flowers, piano, framed painting of a "
     "landscape on an easel"),
    ("mansao_estudo", "Estudo e biblioteca", "300 a 2.000 Aço",
     "tall bookshelf full of colorful books, rolling library ladder, big writing desk with an open spellbook, "
     "reading armchair with a footstool, map table with a big kingdom map, scroll rack, standing chalkboard with "
     "rune drawings, brass orrery of planets, stack of old books with a candle"),
    ("mansao_decor", "Decoração", "50 a 800 Aço",
     "tall potted plant, hanging fern basket, marble bust statue of a wizard, large framed portrait, wall banner "
     "with a star emblem, standing candelabrum, big decorative vase, small fountain with a stone fish, wall "
     "tapestry of a dragon"),
    ("mansao_cozinha", "Cozinha e jantar", "100 a 1.000 Aço",
     "big iron stove with pots, long dining table with six chairs, pantry shelf with jars and cheese, sink with a "
     "water pump, spice rack, bread oven of bricks, hanging copper pans, barrel of fruits, small round breakfast "
     "table"),
    ("mansao_guarda", "Baús e guarda-volumes", "400 a 6.000 Aço",
     "giant golden legendary chest with gem locks, double iron-banded chest, wall cabinet with many small drawers, "
     "tall storage shelf with labeled boxes, potion rack with bottles, card album cabinet with glass doors, "
     "weapon and staff rack, wardrobe for robes, crate stack"),
    ("mansao_jardim", "Estufa e jardim", "80 a 900 Aço",
     "raised garden bed with glowing magic fruit plants, small fruit tree in a big pot, stone bench, garden fountain "
     "with a statue, bird bath, flower arch, row of cactus pots, watering cans on a shelf, compost barrel"),
    ("mansao_arcano", "Arcano de luxo (com bônus)", "5.000 a 40.000 Aço",
     "mana fountain of white marble with a floating blue sphere, astral clock with moving constellations, crystal "
     "tree with glowing gem fruits, enchanted forge anvil with runes, summoning circle carpet, floating bookcase "
     "with orbiting books, elemental altar with seven colored flames, golden telescope of the observatory, "
     "dragon egg on a velvet cushion"),
    ("mansao_trofeus", "Troféus e exibição", "500 a 3.000 Aço",
     "tall pedestal with a glass dome (empty), wide display podium with three steps, trophy cabinet with golden "
     "cups, wall shelf with medals, framed league certificate, statue of a creature in bronze, banner of the "
     "seven kingdoms, glass case with a shiny crystal, raid trophy of a giant crown"),
    ("companheiro", "Companheiro (cama, comida e brinquedos)", "30 a 600 Aço",
     "round cushioned pet bed with a star blanket, bowl stand with two bowls of food and water, wooden toy ball "
     "and a yarn ball, tall perch tree for flying creatures, small aquarium tub for water creatures, warm stone "
     "den with a little fire for fire creatures, snow nest of ice blocks, scratching post with a rope, toy box "
     "full of toys"),
]

COMO_USAR = [
    "No Google Flow escolha gerar IMAGEM, formato 16:9 em todos os pedidos desta página.",
    "Copie o pedido, gere e escolha a melhor opção. Baixe pelo botão de download (não tire print e não baixe com ela selecionada).",
    "Se aparecer nome escrito embaixo dos móveis, gere de novo acrescentando: \"no labels, no text under the objects\".",
    "Cômodos: só paredes e chão. Os móveis entram por cima e o jogador decora.",
    "Mande as imagens aqui no chat: eu converto e subo para o jogo.",
    "Se sair realista ou borrado, gere de novo acrescentando: \"crisp pixel art, flat colors\".",
]


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def montar():
    secoes = []
    fora = item("mansao_fora", "Mansão Arcana por fora (grande)",
                "Formato 16:9, fundo verde. Substitui o nível 5 da casa no mapa: bem maior que os outros níveis.",
                "mansao_fora.png", "mande no chat (vira casa_jogador_5)",
                "A single very large building for a top-down 3/4 pixel-art RPG world map: the ARCANE MANOR of a master "
                "wizard, the biggest and most special home in the game, about 14x11 tiles (one tile = 16x16 pixels): a "
                "wide two-story main house of dark wood, white stone and a dark-blue slate roof with small gold star "
                "ornaments, a slim wizard tower with glowing violet rune windows on the left, a round glass greenhouse "
                "dome on the right, a grand front stair with two lantern posts, a balcony over the door, a small garden "
                "with a fountain in front. Door at the bottom center." + rv.SEM_GENTE + rv.VERDE + " " + rv.ESTILO)
    itens = [fora]
    for id_, nome, w, h, desc, porta in COMODOS:
        itens.append(item(id_, f"Cômodo: {nome} ({w}x{h})",
                          "Formato 16:9. Só paredes e chão.", f"{id_}.png",
                          f"misticos cenario sala {id_}.png int_{id_} {w} {h}",
                          CASCA.format(desc=desc, porta=porta)))
    secoes.append(("mansao", "Mansão Arcana", "A casa por fora e os 7 cômodos da mansão.", "#9b7bff", itens))
    itens = []
    for id_, titulo, preco, lista in MOVEIS:
        tema = TEMA if id_ != "companheiro" else (
            "Theme: cozy furniture for a magical creature living in a wizard's home, warm wood, soft cushions, "
            "dark-blue fabric with small gold stars.")
        itens.append(item(f"moveis_{id_}", f"Móveis: {titulo}", f"Formato 16:9, fundo verde, grade 3x3. Preço sugerido: {preco}.",
                          f"moveis_{id_}.png", f"misticos cenario moveis moveis_{id_}.png {id_} <9 nomes>",
                          tema + " " + gi.FOLHA.format(lista=lista) + " No labels, no text under the objects. "
                          + gi.ESTILO))
    secoes.append(("moveis", "Móveis", "10 folhas, 90 móveis para comprar e decorar.", "#4caf50", itens))
    return secoes


def main():
    g.COMO_USAR[:] = COMO_USAR
    html = g.gerar_html(montar())
    html = (html.replace("<title>Novas espécies e personagens: pedidos para o Flow e o Gemini</title>",
                         "<title>Mansão Arcana e Companheiro: pedidos para o Flow</title>")
                .replace("<h1>Novas espécies e personagens para o Flow e o Gemini</h1>",
                         "<h1>Mansão Arcana e Companheiro: pedidos para o Flow</h1>")
                .replace("Criaturas originais inspiradas na fauna real e os personagens que faltam, no estilo do jogo.",
                         "A mansão por fora, 7 cômodos e 90 móveis para decorar, incluindo os do Místico companheiro.")
                .replace("pedidos-gemini-feitos", "pedidos-mansao-feitos")
                .replace("Lista de pedidos de arte para gerar no Google Flow ou no Gemini: novas criaturas inspiradas na "
                         "fauna real, lendárias, uma classe de dragões e personagens do jogo.",
                         "Pedidos de arte para o Google Flow da Mansão Arcana: a mansão por fora, 7 cômodos vazios e "
                         "10 folhas de móveis (quarto, sala, estudo, decoração, cozinha, baús, estufa, arcano de luxo, "
                         "troféus e o canto do Místico companheiro)."))
    os.makedirs(SAIDA, exist_ok=True)
    caminho = os.path.join(SAIDA, "mansao-flow.html")
    with open(caminho, "w", encoding="utf-8") as f:
        f.write(html)
    print("ok:", caminho)


if __name__ == "__main__":
    main()
