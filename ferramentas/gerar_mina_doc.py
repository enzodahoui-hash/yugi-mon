#!/usr/bin/env python3
"""Página de pedidos de arte da mina aprimorada (andares, pedras de Aço Negro por raridade com 3 estados, objetos,
entrada nova e o ícone da Bênção da Forja). Saída: docs/arte/mina-flow.html e .md"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402

ESCURO = ("Mood: a DARK underground cave, deep shadows around the edges, and the light comes mostly from the glowing veins "
          "of the BLACK STEEL stones (drawn as lighter flat pixel areas, not bloom) and from a few lanterns, so the stones are "
          "the most eye-catching thing on screen. There is only one ore, black steel: dark blue-black metallic rock whose vein "
          "color (white, green, blue, red, golden yellow) shows its rarity. ")

ANDARES = [
    ("int_mina_1", "1º andar: Galeria das Lanternas", 3,
     "the first floor of a DEEP MINE: warm brown rock walls with wooden support beams and planks, mine rail tracks crossing the "
     "floor with a curve, a wooden ladder hole going down in one corner, hanging oil lanterns on the beams, a few small black "
     "steel stones with WHITE and GREEN glowing veins in the walls, packed dirt floor with pebbles"),
    ("int_mina_2", "2º andar: Caverna de Cristais", 3,
     "the second floor of a deep mine: a natural cavern of dark blue-grey rock, black steel stones with glowing BLUE and RED "
     "veins in the walls and the ceiling edges, uneven stone floor with cracks and small puddles reflecting the glow, an old "
     "wooden walkway, rails partly buried, a descending rock ramp in one corner"),
    ("int_mina_3", "3º andar: Abismo do Aço Negro", 3,
     "the deepest floor of a mine: black basalt rock, huge black steel stones with GOLDEN-YELLOW and RED glowing veins jutting "
     "from the walls, a narrow chasm crossing the room with a sturdy wooden bridge, iron chains and an old abandoned forge "
     "corner, red-orange glow from cracks in the floor"),
]

# Só existe UM minério no jogo: o Aço Negro. A cor de cada pedra é a RARIDADE dela (mineracao.json):
# branca < verde < azul < vermelha < amarela. Mais rara = pedra maior, mais batidas e mais Aço por batida.
ESTADOS = ("for each stone: FULL (glowing veins and crystals), CRACKED (same stone with cracks, fewer and smaller crystals, "
           "dimmer glow), DEPLETED (only the dull black rock with empty holes, no glow)")

def _pedra(cor, tam):
    return f"{cor} black steel stone ({tam})"

VEIOS = [
    ("veios_1", "Pedras de Aço Negro: Branca, Verde e Azul (3 estados cada)",
     ", ".join(f"{_pedra(c, t)} {e}" for c, t in [("WHITE-glow", "small, 2x2 tiles"), ("GREEN-glow", "small, 2x2 tiles"),
                                                   ("BLUE-glow", "medium, about 2.5x2.5 tiles")]
               for e in ("FULL", "CRACKED", "DEPLETED")),
     " ".join(f"pedra_{c}_{e}" for c in ("branca", "verde", "azul") for e in ("cheio", "meio", "vazio"))),
    ("veios_2", "Pedras de Aço Negro: Vermelha e Amarela (3 estados cada)",
     ", ".join(f"{_pedra(c, t)} {e}" for c, t in [("RED-glow", "large, 3x3 tiles"), ("GOLDEN-YELLOW-glow", "the largest and tallest, 3 tiles wide and 4 tall")]
               for e in ("FULL", "CRACKED", "DEPLETED")),
     " ".join(f"pedra_{c}_{e}" for c in ("vermelha", "amarela") for e in ("cheio", "meio", "vazio"))),
]
VEIO_FORMA = ("There is only ONE ore in this game: BLACK STEEL. Every stone is a big chunk of dark blue-black METALLIC rock "
              "(faceted, with steel-grey highlights) and its glow color only shows its RARITY: thin glowing veins and small "
              "crystals embedded in the rock face in that color. The black rock stays the main body; the colored crystals are "
              "embedded in it, never a crystal bush covering it. Rarer stones are BIGGER, with more veins and crystals. "
              + ESTADOS + ". ")

OBJETOS = ("objetos_mina", "Objetos da mina",
           "mine cart full of black steel chunks with small glowing veins, mine cart empty, wooden support beam arch, post with a crystal lantern, foreman's table "
           "with a map and a pickaxe, crate of tools, pile of mined black steel chunks, small campfire with a cooking pot, wooden barrier "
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
        itens.append(item(id_, titulo, ("Formato 16:9, fundo verde. Cada linha é uma pedra de Aço Negro em 3 estados (a cor é a raridade)." + (" Folha de 6 objetos." if id_ == "veios_2" else "")),
                          f"{id_}.png", f"misticos cenario moveis {id_}.png mina {nomes}",
                          VEIO_FORMA + (gi.FOLHA if id_ != "veios_2" else gi.FOLHA.replace("9 separate", "6 separate").replace("3x3 grid", "grid of 3 columns and 2 rows")).format(lista=lista) + "\n\n" + gi.ESTILO))
    id_, titulo, lista, nomes = OBJETOS
    itens.append(item(id_, titulo, "Formato 16:9, fundo verde. 9 objetos numa grade 3x3.", f"{id_}.png",
                      f"misticos cenario moveis {id_}.png mina {nomes}", gi.FOLHA.format(lista=lista) + "\n\n" + gi.ESTILO))
    secoes.append(("veios", "Pedras de Aço Negro e objetos", "A cor da pedra é a raridade: quanto mais rara, maior, mais batidas e mais Aço. A pedra muda conforme você bate.", "#3aa0e8", itens))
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
             "3) a small chunk of BLACK STEEL: faceted dark blue-black metallic rock with a few glowing veins (the game "
             "currency). " + gi.ICONE),
    ]
    secoes.append(("extra", "Entrada da mina e ícones", "A entrada vira um marco do mapa; a Bênção da Forja tem a picareta veloz.", "#e8a13a", itens))
    return secoes


def main():
    secoes = montar()
    g.COMO_USAR[:] = [
        "Serve para o Google Flow ou o Gemini. Andares: 16:9, a imagem inteira é a sala. Veios, objetos e entrada: 16:9, fundo verde. Ícones: 16:9, fundo branco.",
        "Cole o pedido, gere e escolha a melhor opção. Se sair 3D ou realista, acrescente: \"crisp pixel art, flat colors, no bloom\".",
        "Nas pedras, confira que cada linha é a MESMA pedra de Aço Negro em 3 estados (cheia, rachada, esgotada). A cor é só a raridade.",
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
