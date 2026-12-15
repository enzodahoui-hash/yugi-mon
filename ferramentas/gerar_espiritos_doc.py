#!/usr/bin/env python3
"""Página de pedidos de arte da Fase N: os 23 espíritos, ícones e a tela da Árvore Arcana.
Saída: docs/arte/espiritos-flow.html e .md"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402

ESTILO_ESPIRITO = (
    "Art style (follow strictly): original 2D spirit companion for a fantasy creature-collecting game, "
    "clean cel shading (flat colors, 1 base + at most 2 shadow tones + 1 highlight per area), thick uniform dark "
    "outline (dark navy, never pure black), limited palette of 12-16 colors, big simple readable shapes, big "
    "expressive eyes with one white highlight, clear silhouette that still reads at 128x128 pixels. It FLOATS in the "
    "air (no feet on the ground), with a small wispy tail or aura shape at the bottom drawn as 2-3 simple flat shapes. "
    "Composition: square 1:1 image, full body, centered, filling about 75% of the image, 3/4 view turned slightly to "
    "the LEFT. Plain flat pure WHITE background, no ground, no shadow, no scenery, no text, no frame, no signature. "
    "Forbidden: photorealism, 3D render, painterly or watercolor look, cinematic lighting, strong glow or bloom, "
    "blur, loose particles, tiny noisy details. Must be an ORIGINAL design: do not resemble any existing creature "
    "or spirit from any game, anime or franchise."
)

BASICOS = [
    ("fagulhim", "Fagulhim", "Fogo", "a tiny round living flame spirit with big eyes, two small ember hands, orange and yellow"),
    ("gotelim", "Gotelim", "Água", "a tiny living water drop spirit with big eyes and a curled wave-shaped tail, blue and aqua"),
    ("brotelim", "Brotelim", "Floresta", "a tiny floating seed spirit with big eyes and two leaves as wings, green and light brown"),
    ("seixim", "Seixim", "Pedra", "a tiny smooth pebble spirit with big eyes, glowing rune lines and three small crystals orbiting, grey and amber"),
    ("sopralim", "Sopralim", "Vento", "a tiny swirling wind spirit with a cute face in the middle and two ribbon-like wind tails, white and mint"),
    ("floquim", "Floquim", "Neve", "a tiny chubby snowflake spirit with big eyes and a little ice scarf, white and icy blue"),
    ("brumim", "Brumim", "Pântano", "a tiny bubble of green mist with firefly-like glowing eyes and a droopy moss tuft, olive and lime"),
    ("rebitim", "Rebitim", "Metal", "a tiny floating gear-sphere spirit with one big blue rune eye and small rivet details, steel and bronze"),
    ("faiscolim", "Faiscolim", "Elétrico", "a tiny zigzag spark spirit with pointy ears and big eyes, yellow and white with a violet outline"),
    ("escamim", "Escamim", "Dragão", "a tiny round baby-dragon-egg spirit with a cracked shell top, two little horns and stubby wings, teal and gold"),
    ("zumbim", "Zumbim", "Inseto", "a tiny fuzzy bumblebee-like spirit with big eyes, glowing antenna tips and see-through wings, amber and black"),
    ("punhim", "Punhim", "Lutador", "a tiny round spirit with a headband and two oversized fluffy boxing gloves, determined big eyes, red and white"),
]
AVANCADOS = [
    ("forjador", "Forjador Ancião", "an old dwarf-like forge spirit floating cross-legged, long braided beard made of glowing ore, a small hammer, an anvil-shaped amulet, dark iron and warm orange"),
    ("ventolesto", "Vento Lesto", "a slim fast fox-like wind spirit made of curved swooshing shapes, three flowing tails, mint and white"),
    ("trevoso", "Trevo Antigo", "a small wise turtle-like spirit with a big four-leaf clover growing on its shell, a tiny coin hanging from its neck, green and gold"),
    ("olhocacador", "Olho do Caçador", "a hawk-like spirit with one large wise eye on its chest, feathered wings folded like a cloak, brown and teal"),
    ("guardiao", "Guardião Sereno", "a calm armored spirit like a small floating knight made of light, round shield with a rune, white and soft blue"),
    ("corujasabia", "Coruja Sábia", "a round owl spirit wearing tiny round glasses, an open floating book under it, purple and cream"),
    ("cintila", "Cintila", "a small star-shaped spirit with a cat-like face, its body made of faceted gem shapes, pink, gold and white"),
    ("lanterneiro", "Lanterneiro", "a small hooded spirit carrying a big glowing lantern bigger than itself, warm light, deep blue cloak and yellow glow"),
    ("jardineira", "Jardineira", "a small round mole-like spirit with a flower hat and a tiny watering can, berries hanging from its belt, brown, pink and leaf green"),
    ("mensageiro", "Mensageiro Alado", "a small paper-crane-like spirit with a tiny satchel and a rolled letter, folded paper wings with rune marks, cream and red"),
    ("tesoureiro", "Tesoureiro", "a small chubby piggy-bank-like spirit made of polished stone with a coin slot on its back and coins orbiting it, jade and gold"),
    ("treinador", "Mestre de Treino", "a small floating spirit like a tiny monk with a long beard and a training staff, a whistle around its neck, orange robe and white"),
    ("elo", "Elo da Essência", "a spirit made of two interlinked rings with a small creature face in the center, holding a glowing essence orb, violet and cyan"),
]
EPICOS = [
    ("leaobrasa", "Leão de Brasa", "a proud young lion spirit whose mane is made of flames and whose paws and back are covered in cracked glowing rock plates, red, orange and dark stone"),
    ("serpemare", "Serpe da Maré", "a long floating sea serpent spirit with a fin crest crackling with small lightning sparks, wave patterns on its body, deep blue, aqua and electric yellow"),
    ("cervomata", "Cervo da Mata", "a graceful deer spirit with antlers of branches and hanging moss, small mushrooms and lily pads on its back, glowing firefly dots, green, olive and soft brown"),
    ("lobopico", "Lobo do Pico", "a slim wolf spirit made of snow and swirling wind, icy crystal mane, a tail that turns into a wind gust, white, icy blue and mint"),
    ("sentinelaferro", "Sentinela de Ferro", "a sturdy floating guardian spirit of riveted steel plates with big boxing-glove-like fists and a glowing blue rune visor, steel grey, bronze and blue"),
    ("tartarunas", "Tartaruna", "a big calm turtle spirit whose shell is a mossy floating island with a tiny waterfall and rune stones, green, blue and grey"),
    ("falcaosol", "Falcão do Sol Poente", "a fierce falcon spirit with wings of orange-pink sunset feathers and a small sun disk behind its head, orange, pink and gold"),
    ("golemcristal", "Golem de Cristal", "a compact floating golem spirit of violet and pink crystal clusters with a calm glowing face, violet, pink and white"),
    ("mariposalunar", "Mariposa Lunar", "a large elegant moth spirit with dragon-like horns and a tiny dragon tail, wide wings with crescent-moon patterns, lavender, silver and soft violet"),
]
LENDARIOS = [
    ("aurelion", "Aurélion, Coroa dos Sete Céus", "a majestic winged lion-like celestial spirit wearing a crown with seven small gems in the seven element colors, long flowing mane made of light ribbons, white, gold and sky blue"),
    ("maeforja", "Mãe-Forja Ancestral", "a huge motherly forge spirit shaped like a living volcano-golem woman, molten gold veins, a crown of black steel ore crystals, holding a giant hammer, black, gold and orange"),
    ("vigiaestelar", "Vigia Estelar", "a tall serene stag-like spirit whose antlers hold small stars and a crescent moon, a starry night pattern on its body, deep blue, silver and gold"),
    ("onirion", "Onírion, Dragão do Sonho", "a long floating eastern-style dream dragon spirit curled in the air, cloud-like mane, closed sleepy eyes with a third open eye on the forehead, lavender, pink and pearl white"),
    ("umbravel", "Umbravel, Sentinela do Eclipse", "a tall hooded sentinel spirit with a black-sun eclipse halo behind its head, long cloak made of shadow shapes, a glowing golden ring as its only eye, black, deep purple and gold"),
    ("celestria", "Celéstria, a Baleia das Nuvens", "a huge gentle sky-whale spirit swimming through clouds, a small city of light on its back, star freckles, white, pale blue and gold"),
    ("fenixarcana", "Fênix Arcana", "a majestic phoenix spirit with wings of layered rune-covered flame feathers and a long tail of floating magic glyphs, crimson, gold and violet"),
    ("raizeterna", "Raizeterna, a Raiz do Mundo", "an ancient tree spirit shaped like a floating elder deer made of roots and bark, a small glowing tree growing from its back, green moss, brown and soft gold"),
]

ICONES = [
    ("icones_n1", "Ícones: Essência Mística, Pó Espiritual, Fragmento Espiritual", "essencia_mistica po_espiritual fragmento_espiritual",
     "1) a glowing violet-and-cyan crystal droplet holding a tiny swirling creature silhouette (Mystic Essence); "
     "2) a small pouch spilling sparkling pale-blue dust (Spirit Dust); 3) a small broken shard of a translucent blue spirit crystal (Spirit Fragment)"),
    ("icones_n3", "Ícones: 4 Pedras de Espírito, Pinça Arcana, Livro dos Espíritos",
     "pedra_espirito_verde pedra_espirito_azul pedra_espirito_vermelha pedra_espirito_amarela pinca_arcana livro_espiritos",
     "1) a smooth oval spirit stone, GREEN, with a small glowing swirl rune; 2) the same stone in BLUE; 3) the same stone in RED; "
     "4) the same stone in GOLDEN YELLOW with a tiny crown rune; 5) a pair of ornate silver tweezers with a small violet gem (Arcane Pincers); "
     "6) a thick old book with a spirit-swirl emblem on the cover and a ribbon bookmark (Book of Spirits)"),
    ("icones_n2", "Ícones: Fragmento Lendário, Pergaminho do Recomeço", "fragmento_lendario pergaminho_recomeco",
     "1) a golden-white crystal shard with a tiny crown shape inside (Legendary Fragment); 2) a rolled parchment with a green "
     "ribbon and a circular arrow seal (Scroll of Restart)"),
]


# Relíquias: 6 conjuntos x 4 peças (amuleto, anel, cristal, selo). Folhas 4x2 (dois conjuntos por folha).
RELIQUIAS = [
    ("brasa", "Brasa Eterna", [
        ("amuleto_brasa", "a pendant amulet holding a glowing red-orange ember stone in a dark iron frame"),
        ("anel_magma", "a thick ring made of cooled black lava with orange magma cracks"),
        ("cristal_igneo", "a pointed red crystal with a small flame trapped inside"),
        ("selo_fogofatuo", "a round wax seal stamp with a will-o-wisp flame symbol, red wax")]),
    ("mare", "Maré Antiga", [
        ("amuleto_concha", "a pendant made of a spiral sea shell with a pearl, on a blue cord"),
        ("anel_corrente", "a silver ring shaped like a curling wave"),
        ("cristal_abissal", "a deep blue crystal with a tiny swirl of water inside"),
        ("selo_perola", "a round seal with a big pearl set in its center, sea-blue")]),
    ("bosque", "Bosque Vivo", [
        ("amuleto_semente", "a wooden pendant holding a glowing green seed"),
        ("anel_raiz", "a ring made of twisted living roots with a tiny leaf"),
        ("cristal_seiva", "an amber crystal with a small leaf inside"),
        ("selo_musgo", "a round stone seal covered in soft moss with a leaf symbol")]),
    ("gelo", "Pico Gelado", [
        ("amuleto_geada", "a pendant with a snowflake-shaped ice gem"),
        ("anel_vento_norte", "a pale silver ring with a small swirling wind gem"),
        ("cristal_glacial", "a long icy blue-white crystal with frost on it"),
        ("selo_nevasca", "a round seal of frosted glass with a snowstorm symbol")]),
    ("forja", "Forja Profunda", [
        ("amuleto_minerador", "a pendant shaped like a small miner's lamp with a warm light"),
        ("anel_picareta", "a dark steel ring with a tiny pickaxe crest"),
        ("cristal_veio", "a black-violet steel ore crystal with golden cracks"),
        ("selo_capataz", "a heavy bronze seal with an anvil and hammer symbol")]),
    ("estrelas", "Caçador de Estrelas", [
        ("amuleto_bussola", "a pendant compass with a star-shaped needle"),
        ("anel_rede", "a golden ring wrapped in a fine net pattern with a tiny star"),
        ("cristal_estelar", "a pale gold crystal with small stars inside"),
        ("selo_colecionador", "a round violet seal with an open book and a star symbol")]),
]


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def pedido(nome, tier, forma):
    return f"Spirit design: {nome}, a {tier} spirit companion of a young mage. Appearance: {forma}.\n\n{ESTILO_ESPIRITO}"


def montar():
    secoes = []
    for sid, titulo, sub, cor, lista, tier in [
        ("basicos", "Espíritos básicos (um por tipo)", "Pequenos e fofos, do tamanho de um vagalume. Ganha o 1º no nível 15.", "#62b36b", BASICOS, "small basic elemental"),
        ("avancados", "Espíritos avançados", "Mineração, velocidade, captura, XP, cintilantes e essência.", "#4f8fd1", AVANCADOS, "rare advanced"),
        ("epicos", "Espíritos épicos (vermelhos)", "Cada um cuida de 2 tipos. Mais detalhados que os raros.", "#d0453a", EPICOS, "EPIC, strong and striking"),
        ("lendarios", "Espíritos lendários", "Raríssimos e imponentes: mais detalhe, mas o mesmo estilo chapado.", "#e0a72a", LENDARIOS, "LEGENDARY, majestic and powerful"),
    ]:
        itens = []
        for e in lista:
            if len(e) == 4:
                id_, nome, tipo, forma = e
                tit = f"{nome} ({tipo})"
            else:
                id_, nome, forma = e
                tit = nome
            itens.append(item(id_, tit, "Formato quadrado 1:1, fundo branco.", f"espirito_{id_}.png",
                              f"misticos sprite espirito_{id_}.png espirito_{id_}", pedido(nome, tier, forma)))
        secoes.append((sid, titulo, sub, cor, itens))
    itens = []
    for id_, titulo, nomes, lista in ICONES:
        n = len(nomes.split())
        itens.append(item(id_, titulo, f"Formato 16:9, fundo branco. {n} ícones numa linha.", f"{id_}.png",
                          f"misticos itens {id_}.png {n} 1 {nomes}",
                          f"Item icon sheet: {n} separate icons in one row, generous empty space between them, same size. "
                          f"In order: {lista}. " + gi.ICONE))
    itens.append(item("arvore_fundo", "Fundo da tela da Árvore Arcana", "Formato 16:9, sem fundo verde: é a imagem inteira.",
                      "arvore_fundo.png", "misticos cenario arte arvore_fundo.png arvore_fundo",
                      "Background illustration for a game menu screen, 16:9: a huge ancient magical tree seen from the front "
                      "inside a quiet starry library-observatory, five thick branches spreading out (left, upper-left, top, "
                      "upper-right, right), each branch subtly tinted (red-orange, multicolor, dark iron with ore, green, violet), "
                      "glowing rune lines in the bark, the CENTER and the branches left mostly empty and calm so small round "
                      "talent icons can be placed on top later. Original 2D fantasy game art, clean cel shading, soft colors, "
                      "slightly dark so UI is readable. No characters, no text, no UI, no frames, no logos."))
    itens.append(item("espiritos_fundo", "Fundo da tela dos Espíritos", "Formato 16:9, a imagem inteira (sem fundo verde).",
                      "espiritos_fundo.png", "misticos cenario arte espiritos_fundo.png espiritos_fundo",
                      "Background illustration for a game menu screen, 16:9: a quiet underground spirit sanctuary hall at night, dark "
                      "blue-violet stone walls with softly glowing rune circles, floating dust motes drawn as a few simple shapes, the "
                      "LEFT two thirds open and calm (a spirit and a pedestal are placed there later), the RIGHT third darker and plain "
                      "(a UI panel goes there). Original 2D fantasy game art, clean cel shading, slightly dark so UI is readable. "
                      "No characters, no creatures, no text, no UI, no frames, no logos."))
    itens.append(item("espiritos_pedestal", "Pedestal rúnico dos espíritos", "Formato 16:9, fundo verde. Um objeto só.",
                      "espiritos_pedestal.png", "misticos cenario predio espiritos_pedestal.png espiritos_pedestal 6 3",
                      "A single object for a 2D fantasy game menu, front 3/4 view: a round floating stone PEDESTAL for a spirit, "
                      "wide and short, carved runes glowing soft cyan on its rim, a ring of small crystals around the base, a few "
                      "broken stone pieces floating beside it, about 6 tiles wide and 3 tiles tall (one tile = 16x16 pixels). "
                      "Clean cel shading, thick dark outline, 2-3 tones per material, no bloom. Plain flat pure GREEN #00FF00 "
                      "background, no ground shadow, no text."))
    rel = []
    for k in range(0, len(RELIQUIAS), 2):
        par = RELIQUIAS[k:k + 2]
        ids = " ".join("rel_" + pid for _, _, pecas in par for pid, _ in pecas)
        desc = "; ".join(f"{n}) {d}" for n, (_, d) in enumerate([p for _, _, pecas in par for p in pecas], 1))
        nomes = " e ".join(nome for _, nome, _ in par)
        fid = f"reliquias_{k // 2 + 1}"
        rel.append(item(fid, f"Relíquias: {nomes}", "Formato 16:9, fundo branco. 8 ícones em 2 linhas de 4 (uma linha por conjunto).",
                        f"{fid}.png", f"misticos itens {fid}.png 4 2 {ids}",
                        "Item icon sheet: 8 separate magical RELIC icons in a 4x2 grid (4 per row, 2 rows), generous empty space "
                        "between them, all the same size. Each row is one matching set with shared colors and motifs. In reading "
                        f"order: {desc}. " + gi.ICONE))
    secoes.append(("reliquias", "Relíquias dos espíritos", "24 peças em 6 conjuntos: ficam nos encaixes em volta do espírito.", "#d05a8a", rel))
    secoes.append(("icones", "Ícones e a tela da árvore", "Moeda nova, fragmentos, os fundos da Árvore Arcana e da tela dos Espíritos e o pedestal. A Bênção da Forja está na página da mina.", "#9b6bd6", itens))
    return secoes


def main():
    secoes = montar()
    g.COMO_USAR[:] = [
        "Serve para o Google Flow ou o Gemini. Espíritos: imagem QUADRADA (1:1), fundo branco. Ícones e fundo: 16:9.",
        "Cole o pedido, gere e escolha a melhor opção. Se sair brilhante demais, acrescente: \"no glow, flat cel shading, thick outline\".",
        "Baixe pelo botão de download (não tire print) e salve com o nome indicado.",
        "Pode me mandar as imagens aqui, que eu converto e envio para o jogo; ou rode o comando indicado no PC e depois: misticos importar.",
    ]
    html = g.gerar_html(secoes)
    html = (html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Espíritos e Árvore Arcana: pedidos")
                .replace("Novas espécies e personagens para o Flow e o Gemini", "Espíritos, ícones e Árvore Arcana")
                .replace("pedidos-gemini-feitos", "pedidos-espiritos-feitos"))
    open(os.path.join(g.SAIDA, "espiritos-flow.html"), "w", encoding="utf-8").write(html)
    md = ["# Espíritos e Árvore Arcana: pedidos para o Google Flow e o Gemini", "", "## Como usar", ""]
    md += [f"{i}. {t}" for i, t in enumerate(g.COMO_USAR, 1)] + [""]
    for _id, nome, sub, _cor, itens in secoes:
        md += [f"## {nome} ({sub})", ""]
        for it in itens:
            md += [f"### {it['titulo']}", "", it["nota"], "", f"Arquivo: `{it['arquivo']}` → `{it['comando']}`",
                   "", "```", it["prompt"], "```", ""]
    open(os.path.join(g.SAIDA, "espiritos-flow.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok", sum(len(s[4]) for s in secoes), "pedidos")


if __name__ == "__main__":
    main()
