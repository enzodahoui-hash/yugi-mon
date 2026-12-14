#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) dos interiores: escolas, ginásios, santuário das fendas, lojas e outros prédios.

Gera docs/arte/interiores-flow.md e docs/arte/interiores-flow.html (página com botão de copiar e caixa de feito).
O plano de jogo dos interiores está em docs/briefings/interiores.md.
Rodar: python ferramentas/gerar_interiores_doc.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

SAIDA = g.SAIDA

ESTILO = (
    "Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, "
    "top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), "
    "no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, "
    "2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. "
    "Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details "
    "placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, "
    "characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms "
    "from any existing game.")

CASCA = (
    "EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls "
    "(fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top {parede} tiles of the image; side walls are "
    "thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free "
    "(loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills "
    "the whole image edge to edge, about {w} tiles wide and {h} tiles tall, no outer background, no frame.")

FOLHA = (
    "Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space "
    "between them, each object complete and not touching the others or the edges, all at the SAME pixel scale "
    "(one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), "
    "seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. "
    "Objects, in reading order: {lista}.")

# elemento: (nome, professor, materiais e cores, peças fixas típicas, clima da luz)
ESCOLAS = {
    "fogo": ("Escola do Fogo", "Prof. Brann",
             "black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners",
             "huge forge fireplace, iron braziers on the walls, dragon head statues carved in the wall, arched windows showing a volcano",
             "warm orange light"),
    "agua": ("Escola da Água", "Profa. Maré",
             "white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols",
             "indoor water channels along the walls, a wall fountain, shell-shaped wall lamps, round windows showing the sea, coral decorations",
             "cool aqua light with soft water reflections"),
    "floresta": ("Escola da Floresta", "Prof. Silvo",
                 "living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners",
                 "tree trunk columns with branches across the ceiling, hanging vines, mushroom lamps, greenhouse windows, a small indoor pond",
                 "green sunlight filtered through leaves"),
    "neve": ("Escola da Neve", "Profa. Hela",
             "pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes",
             "fireplace with a cold blue magic flame, crystal chandeliers on the wall, frosted windows showing snowy mountains, icicles on the arches",
             "cold blue light with white highlights"),
    "pantano": ("Escola do Pântano", "Prof. Lodo",
                "dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners",
                "giant roots coming through the walls, green glowing lanterns, a bubbling cauldron niche, windows showing misty mangroves",
                "eerie green light with soft fog"),
    "vento": ("Escola do Vento", "Profa. Brisa",
              "white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners",
              "wind chimes, feather-shaped wall ornaments, a big round window with a compass rose, floating cloth curtains",
              "bright clear daylight"),
    "pedra": ("Escola da Pedra", "Prof. Dorn",
              "carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols",
              "huge carved pillars, rune tablets on the wall, mining rails entering from a side tunnel, amber torches",
              "warm amber torchlight"),
}

SALAS_ESCOLA = [
    ("saguao", "Saguão", 40, 22, 4,
     "the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the "
     "element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall"),
    ("sala", "Sala de aula / biblioteca / laboratório", 26, 15, 3,
     "a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, "
     "wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office)"),
    ("patio", "Pátio de duelos", 40, 22, 3,
     "an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid "
     "painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners "
     "hanging from the back wall, a judge's balcony on the back wall"),
]

ESCOLA_MOVEIS = [
    ("escola_1", "student desk with an open book, student chair, teacher's desk with a crystal ball, tall bookshelf full of books, "
                 "short bookshelf with scrolls, standing rune blackboard on wheels, globe of the seven kingdoms on a stand, "
                 "potted magic plant, wooden bench"),
    ("escola_2", "alchemy table with flasks, bubbling cauldron, shelf of colorful potions, ingredient barrels, herb drying rack, "
                 "pedestal with a floating crystal, bunk bed with a quilt, wooden wardrobe, round rug with a rune pattern"),
    ("escola_3", "mission board with pinned notes, trophy cabinet, armillary sphere, stack of old books, reading lectern with a big book, "
                 "magic lamp post, training dummy made of straw, rack with practice wands, notice stand"),
]

ESCOLA_TEMA = {
    "fogo": "iron brazier with flames, obsidian dragon statue, lava fountain basin, anvil, crimson banner on a pole, brass lantern, "
            "basket of fire crystals, red cushioned chair, burning candle stand",
    "agua": "small round fountain, aquarium tank with tiny fish, coral pot, giant shell seat, blue crystal lamp, water jar, "
            "boat-shaped bookshelf, anchor statue, rain barrel",
    "floresta": "mushroom lamp, hollow log seat, flower pot with glowing flowers, bird house, wooden owl statue, small sapling in a pot, "
                "vine arch, basket of fruits, moss-covered stone",
    "neve": "ice sculpture of an owl, snow-covered barrel, fur armchair, cold blue fire brazier, crystal lamp, sled, "
            "frozen bookshelf, snowman statue, chest with frost",
    "pantano": "lily pad stepping stone, bubbling green cauldron, frog statue, root chair, jar with glowing eels, rope lantern, "
               "rowboat bench, basket of mushrooms, carnivorous plant pot",
    "vento": "wind chime stand, feather fan, kite on a stand, cloud-shaped cushion, weather vane, telescope, "
             "harp of the wind, white bird cage, paper lantern",
    "pedra": "crystal cluster, mine cart with ore, carved stone golem statue, stone table, pickaxe rack, amber lamp, "
             "rune tablet on a stand, boulder seat, chest of gems",
}

ARENA = ("arena", "Ginásio de batalha", 40, 22, 4,
         "the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, "
         "a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, "
         "the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom")

# (id, nome, w, h, parede, descrição da casca, móveis da folha)
OUTROS = [
    ("fendas", "Santuário das Fendas (raids)", 40, 22, 4,
     "the RIFT SANCTUARY where raids start: a circular hall with a huge glowing rune map of the seven kingdoms engraved in the floor "
     "center, a tall stone portal arch on the back wall with a swirling violet rift inside, seven pillars each with an element crystal, "
     "a mural of defeated legendary creatures carved on the back wall (silhouettes only), dark violet and gold palette",
     "raid seal pedestal, apprentice training dummy, treasure chest with gold trim, rune lectern with a rift scroll, crystal brazier, "
     "bench for apprentices, banner stand with a star emblem, stand of capture seals, map table with small flags"),
    ("mercado", "Mercado de selos e itens", 26, 15, 3,
     "a cozy MAGIC SHOP: long wooden counter area against the back wall, shelves with jars and boxes built into the walls, "
     "hanging herbs from the ceiling beams, a shop window by the door",
     "shop counter with a scale, display shelf of capture seals, barrel of potions, crate of berries, glass display case, "
     "hanging sign stand, sack of seeds, cash box, basket of revive feathers"),
    ("ferreiro", "Ferreiro (picaretas e Aço Negro)", 26, 15, 3,
     "a BLACKSMITH workshop: big stone forge with bellows on the back wall, tools hanging on the walls, soot-dark stone floor, "
     "a pile of black steel ore in a corner",
     "anvil, quenching water barrel, pickaxe display rack, grindstone, crate of black steel ore, workbench with hammers, "
     "furnace cart, armor stand, chest of metal ingots"),
    ("alquimista", "Alquimista (poções e frutas)", 26, 15, 3,
     "an ALCHEMIST shop: shelves of glowing bottles on the back wall, a big brewing alcove, dried plants hanging, purple and green light",
     "alchemy still with tubes, cauldron with green brew, fruit basket with rare magic fruits, shelf of potions, mortar and pestle table, "
     "jar with a floating eye plant, ingredient drawer cabinet, potion display rack, round rug with an alchemy symbol"),
    ("cartas", "Casa das Cartas (envelopes e deck)", 26, 15, 3,
     "a CARD HOUSE for magic cards: walls covered in framed giant card art (abstract magic symbols, no text), velvet purple and gold, "
     "a glass case along the back wall",
     "card counter with a card stack, display case of rare cards, deck-building table with cards spread out, booster pack chest, "
     "card album on a lectern, armchair, card shuffling machine, golden card trophy, lamp with a card-shaped shade"),
    ("moveis", "Loja de Móveis (decoração da casa)", 26, 15, 3,
     "a FURNITURE SHOP: showroom with sample corners of different styles along the walls (cozy, royal, nature, crystal), "
     "wallpaper samples on the back wall, wooden floor",
     "royal canopy bed, cozy armchair, crystal chandelier floor lamp, bookcase with plants, aquarium cabinet, trophy shelf, "
     "rug roll display, grandfather clock, fireplace screen"),
    ("joalheria", "Joalheria das Pedras (pedras de evolução)", 26, 15, 3,
     "a GEM SHOP: dark blue velvet walls, glass display niches in the back wall with colored stones, golden lamps",
     "glass case with seven elemental stones, scale for gems, universal evolution stone on a pedestal, jeweler's desk with a lens, "
     "safe box, crystal tree decoration, cushion display with a gem, rack of rings, chest of uncut stones"),
    ("cura", "Santuário de Cura", 26, 15, 3,
     "a HEALING SANCTUARY: a sacred healing fountain built into the back wall, white stone and soft green, stained glass window with a leaf, "
     "calm light",
     "healing bed for creatures, herbal medicine cabinet, revive feather vase, basin of healing water, prayer cushion, "
     "small fountain, potted healing herbs, nurse desk, bandage shelf"),
    ("creche", "Creche dos Místicos (ovos e filhotes)", 26, 15, 3,
     "a CREATURE NURSERY: soft pastel walls with painted clouds, round windows, warm wooden floor, a glass incubator alcove on the back wall",
     "egg incubator with a glowing egg, nest basket, toy ball, feeding trough, soft cushion bed for small creatures, "
     "growth chart board (no text), bottle rack, rocking chair, toy box"),
    ("museu", "Museu das Lendas (troféus e bestiário)", 40, 22, 4,
     "a MUSEUM HALL OF LEGENDS: tall marble columns, display alcoves on the back wall with empty pedestals waiting for statues, "
     "a long red carpet in the middle, skylight windows, golden frames on the walls (abstract art, no text)",
     "empty statue pedestal with a gold plate, glass display case with a fossil, framed creature painting (silhouette), "
     "trophy cup on a stand, velvet rope posts, rare-color creature figurine in a glass dome, ancient book on a stand, "
     "museum bench, giant egg replica"),
    ("observatorio", "Observatório (previsões e céu)", 26, 15, 3,
     "an OBSERVATORY room at the top of a tower: a domed ceiling opening to a starry night sky on the back wall, star maps painted "
     "on the walls, deep blue and silver",
     "giant brass telescope, star globe, astrolabe table, chart desk with scrolls, crystal orb on a stand, "
     "stool, moon phase clock, shelf of star charts, small rift detector with a needle"),
    ("taverna", "Taverna da Guilda (missões e rumores)", 26, 15, 3,
     "a cozy GUILD TAVERN: big stone fireplace on the back wall, wooden beams, a long bar along one side wall, mission notice wall",
     "round tavern table with mugs, wooden stool, bar counter section, barrel tap, card game table with chips, "
     "mission notice board, lute on a stand, hanging lantern, crate of supplies"),
    ("mina", "Mina profunda (andares de mineração)", 40, 22, 3,
     "a DEEP MINE CAVERN floor: rough dark rock walls, wooden support beams, mine rail tracks crossing the floor, "
     "a ladder hole down in one corner, veins of glowing blue and yellow crystals in the walls, very dark with pools of lantern light",
     "small white ore rock, green ore rock, blue ore rock, red ore rock, tall yellow ore rock, mine cart, lantern on a post, "
     "support beam, pile of rubble"),
    ("eclipse", "Covil da Ordem do Eclipse (masmorra)", 40, 22, 4,
     "the hidden LAIR of a dark mage order: black stone halls, violet and crimson banners with an eclipse symbol (a black circle "
     "inside a golden ring), cages built into the walls, a ritual circle in the floor, cold purple torches",
     "ritual altar, dark crystal pylon, locked cage, map table with plans, weapon rack with staffs, "
     "eclipse banner stand, crate of stolen seals, prisoner chain post, dark throne"),
    ("torre_ozne", "Torre de Ozne (batalha final)", 40, 22, 4,
     "the TOP OF THE ARCHMAGE'S TOWER for the final battle: a round open platform under a stormy violet sky, floating broken stone "
     "rings around it, a giant open grimoire carved in the floor as the battle grid, seven broken element pillars, "
     "golden and violet palette",
     "floating spell book, broken pillar piece, golden staff on a stand, star crystal, archmage throne, "
     "magic hourglass, pedestal with the sealed grimoire, violet brazier, ring of floating runes"),
]

# Reino de Ozne (reino inicial): prédios que ainda estão "em breve" por falta de casca
ARCANA = ("Theme: the ARCANE ACADEMY of the capital, neutral to all seven elements. Materials and colors: deep violet and midnight blue "
          "stone, polished gold trims, white marble floor with a seven-pointed star mosaic (one small gem of each element color: red, "
          "turquoise, green, ice blue, olive, sky blue, amber), violet banners with a golden open-book symbol. "
          "Lighting: warm candlelight mixed with soft violet magic crystals. ")

ARCANA_SALAS = [
    ("int_academia_saguao", "Academia Arcana: saguão", 40, 22, 4,
     "the GRAND HALL of the main magic academy of the capital: a very wide hall with a big seven-pointed star rune circle in the floor, "
     "a tall statue niche of a robed archmage holding a book at the center of the back wall, two grand staircases at the back corners, "
     "seven small element alcoves along the back wall (one per kingdom), a director's balcony above the statue, mission board alcove",
     "Abre o prédio da Academia Arcana na Cidade de Ozne. A Diretora Ilvara fica aqui."),
    ("int_biblioteca_arcana", "Biblioteca Arcana", 40, 22, 4,
     "a GREAT MAGIC LIBRARY: two-storey room with tall bookshelves built into every wall, a wooden mezzanine balcony running along the "
     "back wall with a ladder, a huge round stained-glass window in the center of the back wall, floating candles near the ceiling, "
     "a reading area in the middle of the floor left free",
     "Abre a Biblioteca Arcana da Cidade de Ozne."),
]

ARCANA_MOVEIS = ("long reading table with open books, cushioned reading chair, tall bookshelf on wheels, rolling library ladder, "
                 "globe of the world on a stand, lectern with a floating glowing book, pile of old tomes, crystal reading lamp, "
                 "display case with an ancient scroll")

ICONE = ("Art style (follow strictly): game item icons matching a fantasy creature-collecting RPG, clean cel shading "
         "(1 base + at most 2 shadow tones + 1 highlight), thick uniform dark outline (dark brown or navy, never pure black), "
         "big simple readable shapes, each icon still readable at 48x48 pixels, slight 3/4 view, centered in its cell. "
         "Plain flat pure WHITE background, no shadow, no text, no numbers, no frame, no cell borders. "
         "Forbidden: photorealism, 3D render, painterly look, glow bloom, blur. Must be ORIGINAL.")

ICONES = [
    ("selo_cobre", "Selo de Cobre", "a round copper capture seal: a disc with an engraved rune circle and a small keyhole, copper and dark brown"),
    ("selo_prata", "Selo de Prata", "the same round capture seal in polished silver with blue rune lines"),
    ("selo_ouro", "Selo de Ouro", "the same round capture seal in shiny gold with a red gem in the center"),
    ("pedra_elemento", "Pedra Elemental", "a faceted evolution stone with seven colored veins (red, turquoise, green, ice blue, olive, sky blue, amber)"),
    ("troca_habilidade", "Pergaminho do Esquecer", "a rolled parchment scroll tied with a violet ribbon, a faded erased rune on it, a small feather quill"),
    ("carta_aleatoria", "Envelope de Carta", "a sealed paper envelope with a red wax seal shaped like a star, one card corner peeking out"),
    ("carta_suprema", "Envelope Supremo", "a black and gold ornate envelope with a glowing violet wax seal, golden corners"),
    ("trevo_dourado", "Trevo Dourado", "a four-leaf clover made of gold with a tiny sparkle"),
    ("pergaminho_fenda", "Pergaminho de Fenda", "a dark violet scroll with a crack of light running across it, silver rollers"),
    ("jabuticaba_runica", "Jabuticaba Rúnica", "a small cluster of round glossy black-purple berries with a faint glowing rune on the biggest one, two green leaves"),
    ("pitanga_dourada", "Pitanga Dourada", "a ribbed round golden-orange fruit with a small green star-shaped stem, shining"),
    ("caja_gemeo", "Cajá Gêmeo", "two small oval yellow-orange fruits joined by one stem, like twins"),
]

FENDA = ("A single map object for a top-down 3/4 pixel-art RPG world map: a RAID RIFT, a vertical tear in the air about 3 tiles wide and "
         "3 tiles tall (one tile = 16x16 pixels), deep violet and black inside with tiny stars, jagged glowing white-violet edges, "
         "broken floating rocks around it, a round golden summoning seal engraved on the ground below it. "
         "Plain flat pure GREEN background #00FF00 around the object, no other ground, no text.")

COMO_USAR = [
    "Gere no Google Flow, um pedido por vez. As cascas de sala saem em 16:9; as folhas de móveis em 1:1.",
    "Casca = só a sala vazia (chão, paredes, janelas). Os móveis vêm das folhas 3x3 com fundo verde #00FF00, separados, "
    "para o jogo ordenar a profundidade e deixar o jogador andar atrás e na frente deles.",
    "Comece pela Escola do Fogo (saguão, sala e pátio) e pelas 3 folhas de móveis comuns: é o modelo que o Claude do PC monta primeiro.",
    "Para as outras 6 escolas, anexe a casca do Fogo já pronta e peça 'same layout, new theme' para manter a mesma planta.",
    "Me mande as imagens aqui com o nome do pedido; eu converto e envio ao GitHub.",
]


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def casca(desc, w, h, parede, tema=""):
    return f"Pixel-art RPG interior: {desc}. {tema}{CASCA.format(parede=parede, w=w, h=h)}\n\n{ESTILO}"


def faltam():
    """Só o que ainda falta no jogo (o resto já foi gerado e convertido)."""
    itens = []
    for el, sid, nota in [("neve", "sala", "Hoje usa a sala da Água."), ("pantano", "sala", "Hoje usa a sala da Floresta.")]:
        nome, prof, materiais, fixas, luz = ESCOLAS[el]
        tema = (f"Theme: {nome.split(' ', 2)[-1].lower()} element school. Materials and colors: {materiais}. "
                f"Built-in fixtures: {fixas}. Lighting: {luz}. ")
        _, snome, w, h, parede, desc = [x for x in SALAS_ESCOLA if x[0] == sid][0]
        itens.append(item(f"falta_{el}_{sid}", f"{nome}: {snome}", f"Casca {w}x{h}. {nota} Anexe a sala do Fogo e peça o mesmo layout.",
                          f"int_{el}_{sid}.png", f"misticos cenario sala imagem.png int_{el}_{sid} {w} {h}",
                          casca(desc, w, h, parede, tema)))
    nome, prof, materiais, fixas, luz = ESCOLAS["agua"]
    tema = (f"Theme: water element school. Materials and colors: {materiais}. Built-in fixtures: {fixas}. Lighting: {luz}. ")
    aid, anome, w, h, parede, desc = ARENA
    itens.append(item("falta_agua_arena", f"{anome} da Água", f"Casca {w}x{h}. Hoje usa o ginásio da Neve. Anexe o ginásio do Fogo e peça o mesmo layout.",
                      "int_agua_arena.png", f"misticos cenario sala imagem.png int_agua_arena {w} {h}", casca(desc, w, h, parede, tema)))
    nome, prof, materiais, fixas, luz = ESCOLAS["vento"]
    itens.append(item("falta_vento_moveis", "Escola do Vento: móveis do tema", "Folha 3x3, fundo verde. Hoje usa os móveis da Neve.",
                      "obj_int_vento_*.png",
                      "misticos cenario moveis imagem.png vento sino_vento leque_pena pipa almofada_nuvem cata_vento telescopio harpa_vento gaiola lanterna_papel",
                      FOLHA.format(lista=ESCOLA_TEMA["vento"]) + f" Theme colors: {materiais}.\n\n" + ESTILO))
    for id_, titulo, w, h, parede, desc, nota in ARCANA_SALAS:
        itens.append(item(f"falta_{id_}", titulo, f"Casca {w}x{h}. {nota}", f"{id_}.png",
                          f"misticos cenario sala imagem.png {id_} {w} {h}", casca(desc, w, h, parede, ARCANA)))
    itens.append(item("falta_arcana_moveis", "Academia e Biblioteca Arcana: móveis", "Folha 3x3, fundo verde.",
                      "obj_int_arcana_*.png",
                      "misticos cenario moveis imagem.png arcana mesa_leitura poltrona estante_rodas escada globo atril_livro pilha_tomos lampada_cristal vitrine_pergaminho",
                      FOLHA.format(lista=ARCANA_MOVEIS) + " Theme colors: violet, midnight blue and gold.\n\n" + ESTILO))
    lista = "; ".join(f"{i + 1}) {d}" for i, (_, _, d) in enumerate(ICONES))
    ids = " ".join(i for i, _, _ in ICONES)
    itens.append(item("falta_icones", "Ícones: selos, envelopes, pergaminhos e frutas",
                      "12 ícones em 1 folha (4 colunas x 3 linhas), fundo branco. Hoje as frutas são desenhadas por código e o resto é um círculo com a inicial. "
                      "Nomes, na ordem: " + ", ".join(n for _, n, _ in ICONES) + ".",
                      "jogo/arte/itens/<id>.png", f"misticos itens imagem.png 4 3 {ids}",
                      "Item icon sheet: 12 separate icons arranged in a grid of 4 columns and 3 rows, generous empty space between them, "
                      "each icon complete and not touching the others, all at the same size. In reading order: " + lista + ".\n\n" + ICONE))
    itens.append(item("falta_fenda", "Fenda de raid no mapa", "Quadrada 1:1, fundo verde. Hoje é desenhada por código; o Claude do PC troca pelo sprite.",
                      "jogo/arte/mapa/obj_fenda_raid.png", "misticos cenario predio imagem.png obj_fenda_raid 3 3",
                      FENDA + "\n\n" + ESTILO))
    return ("faltam", "O que falta gerar", f"{len(itens)} pedidos: tudo que hoje está provisório ou em breve", "#B8860B", itens)


def montar():
    secoes = [faltam()]
    itens = []
    for id_, lista in ESCOLA_MOVEIS:
        itens.append(item(f"int_{id_}", f"Móveis da escola ({id_[-1]}/3)",
                          "Folha comum a todas as escolas (a cor de madeira e metal fica neutra para servir a todos os reinos).",
                          f"obj_int_{id_}_*.png", f"misticos cenario moveis imagem.png {id_} <9 nomes>",
                          FOLHA.format(lista=lista) + "\n\n" + ESTILO))
    secoes.append(("comuns", "Móveis comuns", "3 folhas de 9 móveis usadas em todas as escolas", "#8B6B3E", itens))

    cores = {"fogo": "#C7432B", "agua": "#1C8AA3", "floresta": "#3B7A3A", "neve": "#4F75AA",
             "pantano": "#56693A", "vento": "#3F7FC4", "pedra": "#7A5F50"}
    for el, (nome, prof, materiais, fixas, luz) in ESCOLAS.items():
        tema = (f"Theme: {nome.split(' ', 2)[-1].lower()} element school. Materials and colors: {materiais}. "
                f"Built-in fixtures: {fixas}. Lighting: {luz}. ")
        anexo = "" if el == "fogo" else " Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'."
        itens = []
        for sid, snome, w, h, parede, desc in SALAS_ESCOLA:
            itens.append(item(f"int_{el}_{sid}", f"{nome}: {snome}",
                              f"Casca {w}x{h} tiles. Professor da escola: {prof}.{anexo}",
                              f"int_{el}_{sid}.png", f"misticos cenario sala imagem.png int_{el}_{sid} {w} {h}",
                              casca(desc, w, h, parede, tema)))
        aid, anome, w, h, parede, desc = ARENA
        itens.append(item(f"int_{el}_{aid}", f"{anome} do reino ({el})",
                          f"Casca {w}x{h} tiles. Onde acontece a Liga do Reino.{anexo}",
                          f"int_{el}_{aid}.png", f"misticos cenario sala imagem.png int_{el}_{aid} {w} {h}",
                          casca(desc, w, h, parede, tema)))
        itens.append(item(f"int_{el}_moveis", f"{nome}: móveis do tema",
                          "Folha 3x3 com fundo verde, só com peças deste elemento.",
                          f"obj_int_{el}_*.png", f"misticos cenario moveis imagem.png {el} <9 nomes>",
                          FOLHA.format(lista=ESCOLA_TEMA[el]) + f" Theme colors: {materiais}.\n\n" + ESTILO))
        secoes.append((el, nome, f"{prof} · saguão, sala, pátio de duelos, ginásio e móveis do tema", cores[el], itens))

    itens = []
    for id_, nome, w, h, parede, desc, moveis in OUTROS:
        itens.append(item(f"int_{id_}", f"{nome}: sala", f"Casca {w}x{h} tiles.",
                          f"int_{id_}.png", f"misticos cenario sala imagem.png int_{id_} {w} {h}", casca(desc, w, h, parede)))
        itens.append(item(f"int_{id_}_moveis", f"{nome}: móveis", "Folha 3x3 com fundo verde.",
                          f"obj_int_{id_}_*.png", f"misticos cenario moveis imagem.png {id_} <9 nomes>",
                          FOLHA.format(lista=moveis) + "\n\n" + ESTILO))
    secoes.append(("outros", "Outros prédios", f"{len(OUTROS)} interiores: raids, lojas, museu, mina, masmorra e a torre final",
                   "#6A4C93", itens))
    return secoes


def main():
    secoes = montar()
    g.COMO_USAR = COMO_USAR
    html = g.gerar_html(secoes)
    html = html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Interiores: pedidos para o Google Flow")
    html = html.replace("Novas espécies e personagens para o Flow e o Gemini", "Interiores dos prédios para o Google Flow")
    html = html.replace("Lista de pedidos de arte para gerar no Google Flow ou no Gemini: novas criaturas inspiradas na fauna real, "
                        "lendárias, uma classe de dragões e personagens do jogo.",
                        "Pedidos de arte para gerar no Google Flow os interiores do jogo: escolas dos 7 reinos, ginásios, "
                        "santuário das raids, lojas, museu, mina, masmorra e a torre final.")
    open(os.path.join(SAIDA, "interiores-flow.html"), "w", encoding="utf-8").write(html)
    out = ["# Interiores: pedidos para o Google Flow", "",
           "Gerado por `ferramentas/gerar_interiores_doc.py`. Plano de jogo: `docs/briefings/interiores.md`.", "",
           "## Como usar", ""]
    out += [f"{i}. {t}" for i, t in enumerate(COMO_USAR, 1)] + [""]
    n = 0
    for _, titulo, sub, _, itens in secoes:
        out += [f"## {titulo}", "", sub, ""]
        for it in itens:
            n += 1
            out += [f"### {it['titulo']}", "", it["nota"], "",
                    f"Arquivo: `{it['arquivo']}` → `{it['comando']}`", "", "```", it["prompt"], "```", ""]
    open(os.path.join(SAIDA, "interiores-flow.md"), "w", encoding="utf-8").write("\n".join(out))
    print(f"{n} pedidos")


if __name__ == "__main__":
    main()
