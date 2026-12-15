#!/usr/bin/env python3
"""Página de pedidos de arte da mina aprimorada (andares, veios de minério com 3 estados, objetos,
entrada nova e o ícone da Bênção da Forja). Saída: docs/arte/mina-flow.html e .md"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402

ESCURO = ("Mood: a DARK underground cave, deep shadows around the edges, and the light comes mostly from the ORE CRYSTALS "
          "themselves (drawn as lighter flat pixel areas, not bloom) and from a few lanterns, so the ore is the most "
          "eye-catching thing on screen. ")

ANDARES = [
    ("int_mina_1", "1º andar: Galeria das Lanternas", 3,
     "the first floor of a DEEP MINE: warm brown rock walls with wooden support beams and planks, mine rail tracks crossing the "
     "floor with a curve, a wooden ladder hole going down in one corner, hanging oil lanterns on the beams, a few small white and "
     "green crystal veins in the walls, packed dirt floor with pebbles"),
    ("int_mina_2", "2º andar: Caverna de Cristais", 3,
     "the second floor of a deep mine: a natural cavern of dark blue-grey rock, clusters of glowing BLUE and VIOLET crystals "
     "growing from the walls and the ceiling edges, uneven stone floor with cracks and small puddles reflecting the crystals, "
     "an old wooden walkway, rails partly buried, a descending rock ramp in one corner"),
    ("int_mina_3", "3º andar: Abismo do Aço Negro", 3,
     "the deepest floor of a mine: black basalt rock with thin veins of molten gold in the walls, huge dark violet-black "
     "metallic ore crystals (Black Steel) jutting from the walls, a narrow chasm crossing the room with a sturdy wooden bridge, "
     "iron chains and an old abandoned forge corner, red-orange glow from cracks in the floor"),
]

ESTADOS = "for each ore: FULL (big shiny cluster), CRACKED (same cluster with cracks and some pieces missing), DEPLETED (only the rock base with small stumps, dull)"

VEIOS = [
    ("veios_1", "Veios de minério: Branco, Verde e Azul (3 estados cada)",
     "white ore vein FULL, white ore vein CRACKED, white ore vein DEPLETED, green ore vein FULL, green ore vein CRACKED, "
     "green ore vein DEPLETED, blue ore vein FULL, blue ore vein CRACKED, blue ore vein DEPLETED",
     "branco_cheio branco_meio branco_vazio verde_cheio verde_meio verde_vazio azul_cheio azul_meio azul_vazio"),
    ("veios_2", "Veios de minério: Vermelho, Amarelo e Aço Negro (3 estados cada)",
     "red ore vein FULL, red ore vein CRACKED, red ore vein DEPLETED, tall yellow-gold ore vein FULL, tall yellow-gold ore vein "
     "CRACKED, tall yellow-gold ore vein DEPLETED, rare BLACK STEEL heart vein FULL (black-violet metallic crystals with molten "
     "gold cracks), black steel heart vein CRACKED, black steel heart vein DEPLETED",
     "vermelho_cheio vermelho_meio vermelho_vazio amarelo_cheio amarelo_meio amarelo_vazio aconegro_cheio aconegro_meio aconegro_vazio"),
]
VEIO_FORMA = ("Each ore vein is a CLUSTER OF BIG CRYSTALS growing out of a rough rock base, like a small crystal bush, about 2x2 tiles "
              "(the yellow one 2 tiles wide and 3 tall); bright saturated crystal color with 1 highlight and 2 shadow tones, so it "
              "reads clearly on a dark floor. " + ESTADOS + ". ")

OBJETOS = ("objetos_mina", "Objetos da mina",
           "mine cart full of glowing ore, mine cart empty, wooden support beam arch, post with a crystal lantern, foreman's table "
           "with a map and a pickaxe, crate of tools, pile of mined ore chunks, small campfire with a cooking pot, wooden barrier "
           "with a warning sign shape (no letters)",
           "vagonete_cheio vagonete_vazio arco_viga lanterna_cristal mesa_capataz caixote_ferramentas pilha_minerio fogueira barreira")


def item(id_, titulo, nota, arquivo, comando, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arquivo, "comando": comando, "prompt": prompt}


def montar():
    secoes = []
    itens = []
    for id_, titulo, parede, desc in ANDARES:
        itens.append(item(id_, titulo, "Formato 16:9. É a sala inteira, sem fundo verde. 40x22 tiles.", f"{id_}.png",
                          f"misticos cenario sala {id_}.png {id_} 40 22", gi.casca(desc, 40, 22, parede, ESCURO)))
    secoes.append(("andares", "Andares da mina", "Três andares cada vez mais fundos, escuros e brilhantes.", "#7b5cff", itens))
    itens = []
    for id_, titulo, lista, nomes in VEIOS:
        itens.append(item(id_, titulo, "Formato 16:9, fundo verde. 9 objetos numa grade 3x3: cada linha é um minério em 3 estados.",
                          f"{id_}.png", f"misticos cenario moveis {id_}.png mina {nomes}",
                          VEIO_FORMA + gi.FOLHA.format(lista=lista) + "\n\n" + gi.ESTILO))
    id_, titulo, lista, nomes = OBJETOS
    itens.append(item(id_, titulo, "Formato 16:9, fundo verde. 9 objetos numa grade 3x3.", f"{id_}.png",
                      f"misticos cenario moveis {id_}.png mina {nomes}", gi.FOLHA.format(lista=lista) + "\n\n" + gi.ESTILO))
    secoes.append(("veios", "Veios de minério e objetos", "O minério vira o destaque da tela e muda de aparência conforme você bate.", "#3aa0e8", itens))
    itens = [
        item("mina_entrada", "Entrada da mina no mapa (nova, maior)", "Formato 16:9, fundo verde. Um prédio só, 8x6 tiles.",
             "mina_entrada.png", "misticos cenario predio mina_entrada.png mina_entrada 8 6",
             "A single landmark building for a top-down 3/4 pixel-art RPG world map: the ENTRANCE OF A BIG MINE carved into a rocky "
             "hill, a heavy wooden frame with crossed beams over a dark tunnel mouth, mine rails coming out of the tunnel, a crystal "
             "lantern on each side, a few glowing violet crystals poking out of the rock, a wooden crane with a hanging bucket on "
             "top, about 8 tiles wide and 6 tiles tall (one tile = 16x16 pixels), entrance facing down. No characters. Plain flat "
             "pure GREEN #00FF00 background around the subject, no ground shadow outside the object.\n\n" + gi.ESTILO),
        item("icones_mina", "Ícones: Bênção da Forja, picareta do HUD, Aço Negro", "Formato 16:9, fundo branco. 3 ícones numa linha.",
             "icones_mina.png", "misticos itens icones_mina.png 3 1 bencao_forja picareta_hud aco_negro",
             "Item icon sheet: 3 separate icons in one row, generous empty space between them, same size. In order: "
             "1) FORGE BLESSING: a golden pickaxe tilted diagonally with three bold orange-yellow SPEED LINES trailing behind it "
             "like it is swinging very fast, a small lightning spark at the tip, three tiny black-steel crystals flying off "
             "(this item triples the Black Steel gained while mining); "
             "2) a simple iron pickaxe with a wooden handle, clean and readable, for a HUD button; "
             "3) a small chunk of BLACK STEEL ore: faceted black-violet metallic crystal with molten gold cracks (the game "
             "currency). " + gi.ICONE),
    ]
    secoes.append(("extra", "Entrada da mina e ícones", "A entrada vira um marco do mapa; a Bênção da Forja tem a picareta veloz.", "#e8a13a", itens))
    return secoes


def main():
    secoes = montar()
    g.COMO_USAR[:] = [
        "Serve para o Google Flow ou o Gemini. Andares: 16:9, a imagem inteira é a sala. Veios, objetos e entrada: 16:9, fundo verde. Ícones: 16:9, fundo branco.",
        "Cole o pedido, gere e escolha a melhor opção. Se sair 3D ou realista, acrescente: \"crisp pixel art, flat colors, no bloom\".",
        "Nos veios, confira que cada linha é o MESMO minério em 3 estados (cheio, rachado, esgotado).",
        "Baixe pelo botão de download (não tire print) e me mande aqui, ou rode o comando indicado no PC e depois: misticos importar.",
    ]
    html = g.gerar_html(secoes)
    html = (html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Mina aprimorada: pedidos")
                .replace("Novas espécies e personagens para o Flow e o Gemini", "Mina aprimorada: andares, veios e Bênção da Forja")
                .replace("pedidos-gemini-feitos", "pedidos-mina-feitos"))
    open(os.path.join(g.SAIDA, "mina-flow.html"), "w", encoding="utf-8").write(html)
    md = ["# Mina aprimorada: pedidos para o Google Flow e o Gemini", "", "## Como usar", ""]
    md += [f"{i}. {t}" for i, t in enumerate(g.COMO_USAR, 1)] + [""]
    for _id, nome, sub, _cor, itens in secoes:
        md += [f"## {nome} ({sub})", ""]
        for it in itens:
            md += [f"### {it['titulo']}", "", it["nota"], "", f"Arquivo: `{it['arquivo']}` → `{it['comando']}`",
                   "", "```", it["prompt"], "```", ""]
    open(os.path.join(g.SAIDA, "mina-flow.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok", sum(len(s[4]) for s in secoes), "pedidos")


if __name__ == "__main__":
    main()
