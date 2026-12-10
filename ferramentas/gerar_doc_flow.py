#!/usr/bin/env python3
"""Gera docs/arte/reinos-google-flow.md: os pedidos de mapa e reinos reescritos para o
Google Flow (modelo de imagem do Gemini). Prompts em inglês, linguagem natural,
estilo travado e uso da arte conceitual como imagem de referência."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "docs", "arte", "reinos-google-flow.md")

STYLE = (
    "Art style: clean 2D fantasy game art in a cartoon/anime style, bold uniform dark "
    "brown outlines (#2B1D1A), flat cel shading with at most two shadow tones per color, "
    "light coming from the top left, vivid but harmonious colors, large simple shapes "
    "that stay readable when shrunk to small pixel art. No photorealism, no painterly "
    "texture, no noise, no soft gradients, no glow haze.")

CAMERA = (
    "Camera: classic top-down 2D RPG view, seen from high above at about 45 degrees, so "
    "the roof and the front facade are both visible and the side walls barely show. "
    "Walls are straight and vertical, no vanishing point, no isometric diamond angle, "
    "no side view. The base of the building is a straight horizontal line and the main "
    "door sits in the middle of the front facade, touching the base.")

GREEN = (
    "Background: a completely flat, solid pure green (#00FF00) chroma key background "
    "filling the whole image around the subject. No ground, no grass, no path, no cast "
    "shadow on the ground, no sky, no scenery, no frame. Keep a clear green margin on "
    "every side; nothing touches or is cut by the image edge.")

AVOID = (
    "Do not include: any text, letters, numbers, signs with writing, logos, watermarks, "
    "people, creatures, trees or loose objects around the subject.")

BATTLE = (
    "Composition (fixed, the game places the creatures on top): the horizon line sits at "
    "about 45% of the image height. The lower half is flat, open ground with no big rocks "
    "or obstacles. Leave two empty flat clearings: one on the right side just below the "
    "horizon (enemy spot) and one on the left near the bottom (player spot). Tall elements "
    "(trees, towers, mountains) only in the far background and at the edges. The bottom "
    "22% of the image will be covered by the game interface, so keep only plain ground "
    "there. Background slightly lighter and bluer for depth. No characters, no creatures, "
    "no people, no text, no UI, no frame, no watermark.")

# id, nome PT, kingdom name, capital, school, look, palette, houses, props, battle, concept
KINGDOMS = [
    ("fogo", "Reino de Brasária", "Brasaria", "Pyre Heights", "School of the Eternal Flame",
     "a volcanic city built on terraces of dark basalt, red and orange clay tile roofs, "
     "ember lanterns, bronze details, lava rivers in the distance",
     "basalt #2E2A2F, warm stone #5A3A32, roof tile red #B8452E, orange #E87A2C, "
     "ember gold #F4C45A, wood #8C5A3C, warm light #FFE3A3",
     ["a small basalt house with a red roof and a smoking chimney",
      "a medium warm-stone house with a bronze balcony and an ember lantern",
      "a two-story house with a stepped orange roof"],
     ["a lit bronze brazier", "an ember lantern on a post", "a volcanic rock",
      "a small glowing lava crack in the ground seen from above", "a barrel of coal",
      "a small salamander statue", "an anvil", "a dry reddish bush", "an orange fire crystal"],
     "a volcanic plateau at sunset, a smoking volcano in the far background, distant lava "
     "rivers, dark rocky ground with glowing cracks only near the edges",
     "the terraced city climbing the slope of a volcano, with the school on the summit"),
    ("agua", "Reino de Maréolis", "Mareolis", "Sky Harbor", "Academy of the Tides",
     "a city of canals and bridges, white marble, turquoise dome roofs, coral and seashell "
     "details, boat sails",
     "marble #F2EEE6, turquoise #2FA7B8, deep blue #1C5D8C, light water #7FD6E0, "
     "coral #F08C7A, golden sand #D9B26A, shadow #3B3F5A",
     ["a small marble house with a turquoise dome", "a medium house over the water with a pier",
      "a two-story house with a coral balcony and a dome roof"],
     ["a seashell lantern on a post", "a rowboat seen from above", "a pile of nets and buoys",
      "a seashell fountain", "pink coral", "a wet treasure chest", "a marble pillar",
      "a vase with seaweed", "an anchor"],
     "a light sand beach with a calm turquoise sea, ruined marble arches in the far "
     "background, clear sky, flat sandy ground",
     "the canal city seen from the top of the harbor, with the academy on a central island"),
    ("floresta", "Reino de Silvânia", "Silvania", "Rootvale", "College of the Ancient Oak",
     "a village among giant trees, wooden houses with leaf and moss roofs, rope bridges, "
     "big mushrooms, firefly lanterns",
     "dark leaf #3E6B3A, leaf #6FAE5F, sprout #A7D46F, wood #7A5234, trunk #4A3426, "
     "firefly light #E8D48A, mushroom red #C9645A",
     ["a small house inside a hollow trunk", "a medium wooden house with a leaf roof",
      "a two-story house in the roots of a giant tree, with a ladder"],
     ["a giant red mushroom", "a fallen mossy log", "a tree stump", "a firefly lantern",
      "a berry bush", "a mossy rock", "a giant flower", "a twig fence", "a beehive"],
     "a magical forest clearing with giant trees in the background, rays of light, flat "
     "short grass, small flowers only at the edges",
     "colossal trees holding houses and bridges, with the college inside the largest oak"),
    ("neve", "Reino de Nevália", "Nevalia", "High Frost", "Institute of the Frozen Aurora",
     "a city of blue-gray stone, steep snow-covered roofs, blue ice crystals, smoking "
     "chimneys, an aurora in the sky",
     "snow #EEF4FA, snow shadow #C9D6E6, cold stone #7E93B0, dark stone #4A5A78, "
     "ice crystal #6FD0F0, wood #9E5A3A, lit window #F2C66B",
     ["a small stone house with a snowy roof", "a medium house with ice crystals on the roof",
      "a two-story house with a pointed snowy tower"],
     ["a snowman", "a snowy pine tree", "a large ice crystal", "a sled", "an ice lantern",
      "a woodpile", "a snow-covered rock", "a post with a blue cloth banner", "a campfire"],
     "an open snowfield, icy mountains in the background, a green and purple aurora in the "
     "sky, flat smooth snow on the ground",
     "a snowy city in a valley between mountains, with the institute's crystal towers"),
    ("pantano", "Reino de Brumávia", "Brumavia", "Deepmire", "School of the Mists",
     "a village on stilts, dark wood, straw and reed roofs, low mist, green firefly "
     "lanterns, mangrove roots",
     "shadow #2C3A2F, moss #4F5F35, mud #6B7A45, reed #8A9A5A, dark wood #5A4430, "
     "green glow #B6E36A, purple flower #7A6A9A",
     ["a small hut on stilts", "a medium wooden house with a reed roof",
      "a two-story house on mangrove roots with a ladder"],
     ["a green lantern on a crooked post", "a log canoe", "a large water lily",
      "a stump with mushrooms", "a bubbling cauldron", "a clump of reeds",
      "a short plank bridge seen from above", "a mossy rock", "a large purple flower"],
     "a misty swamp at dusk, twisted mangrove trees in the background, flat ground of dry "
     "mud and moss, small puddles only at the edges",
     "a stilt village in the middle of the swamp, with the school on a giant root"),
    ("vento", "Reino de Aerília", "Aerilia", "High Sky", "Academy of the High Winds",
     "a city on high plateaus above the clouds, windmills, cloth sails, rope bridges, light "
     "stone, colorful pennants",
     "light stone #F3F0E6, sky #BFD9F0, blue #5E8FC8, tall grass #8CC07A, sail cloth #E8E2C8, "
     "wood #A07A50, banner yellow #F2B84B",
     ["a small light-stone house with a weather vane", "a medium house with a windmill on the roof",
      "a two-story house with cloth sails and a lookout tower"],
     ["a small windmill", "a weather vane", "a kite tied to a post", "a colorful pennant",
      "a small tethered balloon", "a light stone", "a bush bent by the wind", "a wind chime",
      "a crate with ropes"],
     "the top of a plateau above the clouds, open sky, floating islands in the background, "
     "flat short grass",
     "plateaus linked by bridges, with the academy of towers and sails on the highest one"),
    ("pedra", "Reino de Durmont", "Durmont", "Mother Forge", "Forge of Runes",
     "a city carved into a mountain, stone pillars, massive doors, carved golden runes, "
     "forges and ore rails",
     "stone #6A5F58, light stone #8A7A68, shadow #3E3634, rune gold #C9A24A, forge orange #B86A3A, "
     "blue ore #4F6A7A, dust #E8D8B8",
     ["a small stone house with a round door", "a medium house carved into the rock with runes",
      "a two-story stone house with a forge chimney"],
     ["a mine cart with ore", "a pillar with a golden rune", "an anvil", "a pile of stones",
      "a blue crystal", "a barrel", "a small stone guardian statue", "a wall torch",
      "a pickaxe stuck in a rock"],
     "a stone canyon with pillars and golden runes in the background, flat smooth stone "
     "ground, dust in the air",
     "the city carved into the mountain, with the forge of runes at the heart of the rock"),
]

START = [
    ("academia_arcana", "Academia Arcana", "16:9", 14, 11,
     "the Arcane Academy, a large magic school campus: a main building of light stone with "
     "blue and gold roofs, a tall central tower topped by a golden star, two lower side "
     "wings, blue stained-glass windows, a wide staircase in front leading to a double main "
     "door. Palette: stone #E9E2D2, blue roof #3E5BA8, gold #F2C14E, stained glass #7FB3E6, "
     "wood #8C6A4A."),
    ("mina_entrada", "Entrada das Minas de Aço Negro", "1:1", 8, 6,
     "the entrance of a mine carved into a rock face: a dark opening framed by wooden beams, "
     "rails coming out toward the front, hanging lanterns, gray rock with shiny black ore "
     "veins. Palette: rock #5F5A62, black ore #2A2730, wood #9B7A50, lantern #F2C66B."),
    ("templo_ruina", "Templo em ruínas", "1:1", 8, 7,
     "an ancient moss-covered stone temple, broken columns, a central staircase, an altar "
     "holding a dim purple crystal. Palette: worn stone #A8A094, moss #5E8A4A, crystal "
     "#7A5AA8, shadow #4A4450."),
    ("torre_ozne", "Torre do Ozne", "9:16", 5, 10,
     "a narrow, tall tower of dark stone with a pointed violet roof, windows glowing with "
     "purple light, a golden crescent moon on the top. Palette: stone #3A3550, roof "
     "#5B3F8C, light #C9A6F2, gold #F2C14E."),
]


def bloco(t):
    return "```\n" + t.strip() + "\n```\n"


def predio(desc, ar):
    return bloco(
        f"A single building for a 2D fantasy RPG map: {desc}\n\n{CAMERA}\n\n"
        f"The building is centered and fills about 80% of the image width.\n\n"
        f"{STYLE}\n\n{GREEN}\n\n{AVOID}") + f"Formato no Flow: **{ar}**\n"


def ref(nome):
    return ("Match the colors, materials and architecture of the attached reference image "
            f"of {nome}. ")


def kingdom(k):
    (id_, nome_pt, nome, capital, school, look, pal, casas, props, battle, concept) = k
    out = [f"## {nome_pt}  (elemento: {id_})\n",
           f"Capital: {capital} · Escola: {school} (nomes provisórios).\n"]
    out.append("### 1. Arte conceitual do reino (faça primeiro)\n")
    out.append(bloco(
        f"Wide panoramic illustration of a fantasy kingdom for a 2D game: the kingdom of "
        f"{nome}, {concept}. Look: {look}. Main palette: {pal}.\n\n"
        "Style: clean cartoon/anime fantasy illustration like a bright 2D game key art, bold "
        "simple outlines, flat cel shading with at most three tones per color, warm saturated "
        "vivid colors and a clear colorful sky (never gray or muddy), few big readable "
        "buildings instead of hundreds of tiny ones, no fine ink hatching, no photorealism.\n\n"
        "No text, no letters, no logo, no UI, no characters in the foreground."))
    out.append(f"Formato: **16:9** · Arquivo: `{id_}_conceito.png`\n")
    out.append("### 2. Escola do reino (anexe a arte conceitual)\n")
    out.append(bloco(
        ref(nome) + f"\n\nA single building for a 2D fantasy RPG map: the {school}, the magic "
        f"school of {nome} and the largest building of the city, with a central tower, side "
        f"wings and a staircase in front. Look: {look}. Palette: {pal}.\n\n{CAMERA}\n\n"
        "The building is centered and fills about 80% of the image width.\n\n"
        f"{STYLE}\n\n{GREEN}\n\n{AVOID}"))
    out.append("Formato: **16:9**")
    out.append(f"Arquivo: `escola_{id_}.png`\n")
    out.append("### 3. Três casas (anexe a arte conceitual)\n")
    out.append(bloco(
        ref(nome) + "\n\nThree houses for a 2D fantasy RPG map, side by side from left to "
        "right, from the same neighborhood:\n"
        + "\n".join(f"{i + 1}. {c}" for i, c in enumerate(casas)) +
        f"\nLook: {look}. Palette: {pal}.\n\n"
        "Each house sits in its own third of the image with green space between them. All "
        "three at the same scale (the doors are the same size), with their bases on the same "
        f"horizontal line.\n\n{CAMERA}\n\n{STYLE}\n\n{GREEN}\n\n{AVOID}"))
    out.append(f"Formato: **16:9** · Arquivo: `casas_{id_}.png`\n")
    out.append("### 4. Nove objetos (anexe a arte conceitual)\n")
    out.append(bloco(
        ref(nome) + "\n\nA sheet of 9 scenery props for a 2D fantasy RPG map, arranged in "
        "an even 3 by 3 grid, one prop centered in each cell, in this order (left to right, "
        "top to bottom):\n"
        + "\n".join(f"{i + 1}. {o}" for i, o in enumerate(props)) +
        f"\nLook: {look}. Palette: {pal}.\n\n"
        "All props at the same scale, as if standing next to each other on the same map, "
        "each one whole inside its cell with green space around it. Seen from the same "
        "high top-down 3/4 RPG camera.\n\n"
        f"{STYLE}\n\n{GREEN}\n\n{AVOID}"))
    out.append(f"Formato: **1:1** · Arquivo: `objetos_{id_}.png`\n")
    out.append("### 5. Fundo de batalha (anexe a arte conceitual)\n")
    out.append(bloco(
        ref(nome) + "\n\nBattle background painting for a 2D creature-battle game: "
        f"{battle}. Palette: {pal}.\n\n"
        "Style: clean cartoon/anime fantasy background painting, cel shading with at most "
        "three tones per color, soft outlines, vivid colors, no photorealism.\n\n" + BATTLE))
    out.append(f"Formato: **16:9** · Arquivo: `batalha_{id_}.png`\n")
    estilo3d = (
        "Style: stylized low-poly 3D game diorama like a cozy city-builder, soft studio "
        "lighting from the top left, gentle ambient occlusion, clean cartoon materials with "
        "the same bright colors as the reference, crisp readable shapes, tilt-shift miniature "
        "feel, the island edges show layers of soil and rock. Plain soft dark blue background. "
        "The island fills about 90% of the image width, but nothing is cut by the image edge.\n\n"
        "Medieval fantasy setting only: no asphalt, no painted lane markings, no cars, no "
        "modern street lamps, no power lines, no modern buildings.\n\n"
        "No text, no labels, no UI, no characters, no creatures, no logo, no watermark.")
    distritos = (
        "The city is big and dense, organized in clear districts separated by a network of "
        "wide medieval cobblestone avenues and narrow alleys:\n"
        "1. a market square with colorful stalls, awnings, crates and a fountain in the middle;\n"
        "2. two or three residential districts with 20 to 30 of the attached houses in rows and "
        "small blocks, with backyards, gardens, fences and laundry lines;\n"
        "3. a craftsmen street with workshops, a smithy, a tavern and a stable;\n"
        "4. a small park or garden plaza with benches and statues;\n"
        "5. an outer ring with farms, fields and the kingdom's natural landscape: "
        + concept + ";\n"
        "6. a city wall or low stone border with two gates and the main road leaving the island.\n"
        "Scatter the kingdom's props through the streets: " + ", ".join(props) + ".")
    out.append("### 6. Vista do reino em 3D (anexe a arte conceitual, a escola e as casas)\n")
    out.append(bloco(
        f"Use the attached images as the exact designs: the reference of {nome}, its magic "
        f"school ({school}) and its houses. Keep every building identical in shape, colors and "
        "materials.\n\n"
        f"A large 3D isometric diorama of {capital}, the capital of the kingdom of {nome}, seen "
        "from above at a 3/4 angle like a detailed miniature model on a wide floating island. "
        f"The {school} stands at the back center as the biggest landmark, with a wide plaza "
        "and a grand staircase. " + distritos + f"\nLook: {look}. Palette: {pal}.\n\n" + estilo3d))
    out.append(f"Formato: **16:9** · Arquivo: `vista_{id_}.png`\n")
    out.append("### 7. Cidade em 3D, só os bairros (anexe a arte conceitual e as casas)\n")
    out.append(bloco(
        f"Use the attached images as the exact designs: the reference of {nome} and its houses. "
        "Keep every building identical in shape, colors and materials.\n\n"
        f"A large 3D isometric diorama of the city districts of {capital}, in the kingdom of "
        f"{nome}, seen from above at a 3/4 angle like a detailed miniature model on a wide "
        "floating island. There is NO school and no castle: the whole island is city. "
        + distritos + f"\nLook: {look}. Palette: {pal}.\n\n" + estilo3d))
    out.append(f"Formato: **16:9** · Arquivo: `cidade_{id_}.png`\n")
    return "\n".join(out)


def main():
    p = ["# Reinos no Google Flow: pedidos prontos\n",
         "Mesmo esquema dos personagens: cada bloco funciona sozinho. Os prompts estão em "
         "**inglês** porque o modelo de imagem do Google Flow segue o inglês com mais "
         "precisão. As explicações ficam em português.\n",
         "## Como usar no Google Flow\n",
         "1. Abra o Flow, crie um projeto por reino e escolha a geração de **imagem**.\n"
         "2. Antes de gerar, ajuste o **formato** (16:9, 1:1 ou 9:16) indicado embaixo de "
         "cada bloco. Gere 2 a 4 variações e fique com a melhor.\n"
         "3. Comece pela **arte conceitual** do reino. Nos itens 2 a 5, **adicione a arte "
         "conceitual como imagem de referência** (botão de adicionar imagem / ingrediente) "
         "antes de colar o prompt. O prompt já pede para seguir essa referência.\n"
         "4. **Baixe a imagem** pelo botão de download do Flow, no tamanho maior disponível. "
         "Não tire print.\n"
         "5. Me mande com o nome de arquivo indicado. Eu recorto, converto e coloco no jogo.\n",
         "## Se algo sair errado (cole como novo pedido, com a imagem anexada)\n",
         "| Problema | Pedido de correção |\n|---|---|\n"
         "| Chão, grama ou sombra em volta | `Keep the building exactly the same, but replace everything around it with a flat solid pure green #00FF00 background: no ground, no grass, no shadow.` |\n"
         "| Vista isométrica (losango) | `Same building, but seen from a classic top-down 3/4 RPG camera: straight horizontal base, front facade facing the viewer, no diamond isometric angle.` |\n"
         "| Vista 3D cortada na borda | `Zoom out: show the whole island with a clear margin on every side, including the top of the tallest tower or tree. Keep everything else the same.` |\n"
         "| Ruas de asfalto ou coisas modernas na vista 3D | `Keep everything the same, but replace the asphalt roads and lane markings with medieval cobblestone streets, and remove anything modern (cars, modern lamps, wires).` |\n"
         "| Escuro, cinza ou detalhado demais | `Keep the same composition and the same city, but restyle it as a bright 2D cartoon/anime game illustration: warmer and more saturated colors, a vivid sunset sky instead of gray, fewer and bigger buildings, bold simple outlines, flat cel shading with at most three tones per color, much less fine detail and texture.` |\n"
         "| Detalhes demais | `Same design, simplified: bigger shapes, bigger windows, flat cel shading with two shadow tones, no texture.` |\n"
         "| Texto ou placas escritas | `Same image without any text, letters or numbers.` |\n"
         "| Cortado na borda | `Same building, smaller and fully inside the frame, with green margin on every side.` |\n"
         "| Gente no fundo de batalha | `Same background, completely empty: no people and no creatures.` |\n"
         "| Clareiras ocupadas | `Keep the right area just below the horizon and the lower left area empty and flat.` |\n",
         "## O verde pode sair levemente diferente\n",
         "O Flow às vezes faz o verde com pequenas variações de tom. Não tem problema: a "
         "ferramenta aceita. O que atrapalha é **sombra no chão** ou **chão desenhado**, e "
         "para isso use a primeira correção da tabela.\n",
         "---\n",
         "## Reino inicial (já tem a cidade; faltam estas peças)\n"]
    for id_, titulo, ar, w, h, desc in START:
        p.append(f"### {titulo}\n")
        p.append(predio(desc, ar))
        p.append(f"Arquivo: `{id_}.png` · Vira no jogo: {w}x{h} tiles\n")
    p.append("### Fundo de batalha do reino inicial\n")
    p.append(bloco(
        "Battle background painting for a 2D creature-battle game: a green meadow on the "
        "outskirts of a city of mages, the towers of a magic academy small in the far "
        "background, gentle hills, blue sky with a few clouds. Palette: grass #6FAE5F, light "
        "grass #8CCF78, roofs #3E5BA8, stone #E9E2D2, sky #A8D4EE.\n\n"
        "Style: clean cartoon/anime fantasy background painting, cel shading with at most "
        "three tones per color, soft outlines, vivid colors, no photorealism.\n\n" + BATTLE))
    p.append("Formato: **16:9** · Arquivo: `batalha_inicial.png`\n")
    p.append("### Mapa-múndi\n")
    p.append(bloco(
        "Hand-painted fantasy continent map seen from directly above, in the style of a "
        "colorful illustrated game map on parchment. A green central valley with a small "
        "academy of blue towers (the starting kingdom), surrounded by seven clearly different "
        "kingdoms: snowy white mountains and ice crystals to the north; high plateaus above "
        "the clouds to the northeast; coastline, islands and canals to the east; mangroves "
        "and mist to the southeast; a volcano and lava to the south; a mountain range with "
        "mines to the southwest; giant trees to the west.\n\n"
        "Style: clean cartoon fantasy map, visible outlines, vivid colors.\n\n"
        "No text, no names, no letters, no compass letters, no legend: the game adds the "
        "names."))
    p.append("Formato: **16:9** · Arquivo: `mapa_mundi.png`\n")
    p.append("---\n")
    for k in KINGDOMS:
        p.append(kingdom(k))
        p.append("---\n")
    with open(SAIDA, "w", encoding="utf-8") as f:
        f.write("\n".join(p))
    print("ok", SAIDA)


if __name__ == "__main__":
    main()
