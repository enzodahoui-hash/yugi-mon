#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) da 2ª leva de dragões e de 3 lendárias novas, num arquivo à parte.

Gera docs/arte/dragoes-novos.md, docs/arte/dragoes-novos.html e docs/arte/dragoes-novos.json.
Usa o mesmo estilo e os mesmos modelos de pedido de gerar_pedidos_gemini.py.
Rodar: python ferramentas/gerar_dragoes_novos.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

NOMES_EL = {"neutro": "Neutro", "fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "neve": "Neve",
            "pantano": "Pântano", "vento": "Vento", "pedra": "Pedra"}

g.ANIMAL_EN.update({"poraquê": "electric eel", "geodo": "crystal geode", "peixe-diabo": "anglerfish",
                    "pipa": "paper kite", "ruína antiga": "ancient temple ruins", "sombra": "living shadow",
                    "jabuti-ampulheta": "tortoise", "lobo-guará": "maned wolf", "boitatá (folclore)": "giant serpent"})

# (papel, inspiração, [(id, nome, elementos, raridade, forma, descricao), ...])
# 3 linhas com 3 formas e 3 com 2 formas; a forma final de todas tem o mesmo poder.
DRAGOES_2 = [
    ("dragão-relâmpago que guarda eletricidade no corpo", "poraquê", [
        ("choquim", "Choquim", ["agua"], "rara",
         "a small baby eel-dragon inspired by an electric eel, long smooth olive body with a yellow belly, a fin running along the back, "
         "tiny paddle legs, little yellow lightning-shaped marks on the sides, big curious eyes",
         "Dá choquinhos em quem tenta fazer carinho."),
        ("poravolt", "Poravolt", ["agua", "vento"], "rara",
         "a medium eel-dragon with a long olive body and yellow belly, glowing yellow lightning stripes along the sides, a long ribbon fin, "
         "small finned wings, short clawed legs, sparks drawn as two simple shapes around the head",
         "Nada contra a correnteza carregando a tempestade no corpo."),
        ("trovaque", "Trovaquê", ["agua", "vento"], "epica",
         "a large majestic storm eel-dragon, long serpentine olive body coiled in the air, bright yellow lightning patterns pulsing along its sides, "
         "wide ribbon-fin wings like storm clouds, a crown of short yellow horn spikes, fierce glowing eyes",
         "Quando ruge, todos os relâmpagos do céu respondem."),
    ]),
    ("dragão de cristal que brilha mais quanto mais forte fica", "geodo", [
        ("gemilho", "Gemilho", ["pedra"], "rara",
         "a small round baby dragon shaped like a cracked rock geode, rough gray stone skin, purple and pink crystals growing out of the cracks "
         "on its back, tiny crystal horns, stubby legs, a happy face",
         "Nasce dentro de uma pedra oca; ninguém sabe quantos anos esperou."),
        ("geodraco", "Geodraco", ["pedra", "neve"], "epica",
         "a large proud dragon whose body is a split geode, gray stone armor outside and glowing amethyst-purple and ice-blue crystal clusters on "
         "the back, chest and tail, crystal blade wings, crystal horns, strong stance",
         "Reflete a luz em raios que cortam como lâminas."),
    ]),
    ("dragão das profundezas com uma lanterna que hipnotiza", "peixe-diabo", [
        ("lanternim", "Lanternim", ["agua"], "rara",
         "a small dark-teal baby dragon inspired by an anglerfish, round body, a big toothy grin, a long antenna on the head ending in a soft glowing "
         "yellow lantern bulb, small fin wings, short stubby tail",
         "Usa a lanterna para brincar de esconde-esconde no escuro."),
        ("abissomante", "Abissomante", ["agua", "pantano"], "epica",
         "a large deep-sea dragon inspired by an anglerfish, dark navy body with small glowing turquoise dots, a huge jaw with needle teeth, "
         "a long antenna with a bright glowing lantern, wide ragged fin wings, a long tail with glowing tip, menacing but elegant pose",
         "Quem olha para a luz dele esquece o caminho de volta."),
    ]),
    ("dragão-pipa que dança no vento com rabiola", "pipa", [
        ("pipim", "Pipim", ["vento"], "rara",
         "a small diamond-shaped baby kite dragon, flat body like a paper kite in red, yellow and blue panels, a cute face on the top tip, "
         "tiny stubby arms, a long string tail with little colorful ribbon bows",
         "Sobe ao céu sozinho em dia de vento e não quer mais descer."),
        ("pipaventa", "Pipaventa", ["vento"], "rara",
         "a medium kite dragon with a diamond-shaped body of colorful panels, two paper-kite wings, a long ribbon tail with bows, small horns, "
         "playful gliding pose",
         "Faz manobras no ar que nenhum pássaro consegue copiar."),
        ("rabiolorde", "Rabiolorde", ["vento", "fogo"], "epica",
         "a large majestic kite dragon, diamond-shaped body with bright red, yellow and blue panels edged in gold, four big kite wings, "
         "an extremely long ribbon tail with flaming bows at the tip, a proud horned head, soaring pose",
         "Senhor dos céus de festa: sua rabiola em chamas corta o vento."),
    ]),
    ("dragão-templo, ruína antiga que acordou", "ruína antiga", [
        ("ruinim", "Ruinim", ["pedra"], "rara",
         "a small baby dragon made of ancient carved stone blocks, moss and tiny flowers in the cracks, glowing teal rune carvings, "
         "a little broken pillar on its back, stubby stone legs, curious glowing eyes",
         "Uma pedra de templo esquecido que começou a andar."),
        ("templodraco", "Templodraco", ["pedra", "floresta"], "epica",
         "a large ancient guardian dragon made of carved temple stones, a small ruined temple with pillars and a stair on its back, vines and "
         "flowers hanging from it, glowing teal runes along its body, stone wings with broken arches, wise glowing eyes",
         "Carrega nas costas o último templo dos magos antigos."),
    ]),
    ("dragão sombrio criado pela Ordem do Eclipse", "sombra", [
        ("umbralim", "Umbralim", ["pantano"], "rara",
         "a small baby shadow dragon with a smoky deep-purple body, a pale crescent-moon mark on the forehead, big glowing violet eyes, "
         "wispy shadow wings, a tail that fades into smoke, shy pose",
         "Nasceu num ritual da Ordem do Eclipse, mas tem medo do escuro."),
        ("penumbral", "Penumbral", ["pantano", "vento"], "rara",
         "a medium shadow dragon with a smoky deep-purple body, a half-moon silver mark on the forehead, sharp violet eyes, "
         "wings made of shadow feathers, a smoky tail, silver claw tips",
         "Some na sombra de qualquer um e aparece atrás dele."),
        ("eclipsar", "Eclipsar", ["pantano", "vento"], "epica",
         "a large imposing shadow dragon with a deep-purple and black body, a black sun ring with a thin silver corona floating behind its head "
         "drawn as one simple circle, huge shadow-feather wings, glowing violet eyes, silver claws and horns",
         "A arma viva da Ordem do Eclipse; se for capturado, pode escolher outro caminho."),
    ]),
]

# (id, nome, elementos, raridade, inspiração, forma, descricao)
LENDARIAS_2 = [
    ("cronocasco", "Cronocasco", ["pedra", "vento"], "lendaria", "jabuti-ampulheta",
     "a legendary ancient giant tortoise whose shell is a huge golden hourglass with glowing sand flowing inside, carved clock-like runes "
     "around the shell rim, long white beard, small gears of stone floating beside it, wise sleepy eyes",
     "Lendária: dizem que o tempo anda mais devagar perto dele."),
    ("constelobo", "Constelobo", ["neve", "vento"], "lendaria", "lobo-guará",
     "a legendary tall long-legged wolf whose dark-blue fur is a night sky full of stars, constellations drawn as small white dots and lines "
     "along its body, a mane of soft aurora colors, glowing silver eyes, howling pose",
     "Lendária: só aparece nas noites mais limpas; cada uiva acende uma estrela."),
    ("boitarel", "Boitarel", ["fogo", "floresta"], "lendaria", "boitatá (folclore)",
     "a legendary giant serpent made of blue-white living fire, huge round glowing eyes, a crown of leaf-shaped flames, the body coiling "
     "through the air with small green leaves inside the flames, protective fierce look",
     "Lendária: guardiã das matas; queima só quem ateia fogo na floresta."),
]


# Lendário SUPREMO: único no jogo, prêmio por vencer Ozne na batalha final. 3 opções para o dono escolher.
# (id, nome, elementos, conceito, forma, golpe exclusivo)
SUPREMO = [
    ("grimorix", "Grimórix", ["neutro", "vento"],
     "A primeira criatura que Ozne criou, feita de magia de livro: cada página do grimório dele virou parte do corpo.",
     "a majestic supreme legendary creature like a winged lion made of living magic, deep violet fur with gold trim patterns like an ancient "
     "spellbook cover, a flowing mane of glowing gold runes, two huge wings made of fanned open book pages with glowing letters, seven small "
     "magic cards floating in a ring around its body (one per element color), a gold keyhole-shaped gem on the chest, wise piercing golden eyes, "
     "regal standing pose",
     "Página Final: as 7 cartas giram e viram um feitiço com o elemento mais forte contra o alvo; nesse turno, o time não gasta mana com cartas."),
    ("infinarco", "Infinarco", ["neutro", "pedra"],
     "O selo vivo que prendia os sete reinos num só. Ozne o guardou escondido; vencendo-o, o selo escolhe o jogador.",
     "a colossal supreme legendary celestial serpent coiled in a perfect ring biting the tip of its own tail, pearl-white and violet scales, "
     "seven glowing orbs embedded along its body (one per element: red, blue, green, white, olive, sky-blue, gray), an ornate gold mask-like "
     "face plate with glowing eyes, long flowing whisker fins like ribbons, a soft starry gradient inside the ring, majestic floating pose",
     "Ciclo Eterno: o anel se fecha sobre a arena; volta o campo ao início do turno anterior (HP e estados do time) e causa dano dos 7 elementos."),
    ("astralio", "Astrálio", ["neutro", "neve"],
     "O guardião que Ozne criou para protegê-lo; quando o mestre cai, ele reconhece o novo mestre.",
     "a tall supreme legendary guardian creature, a noble knight-like beast standing upright, armor made of overlapping violet and gold magic "
     "cards, a long cape that is a starry night sky, a head like a crowned wolf with a glowing star on the forehead, one arm ending in a blade "
     "of pure white light, a floating round shield with the seven element symbols, glowing white eyes, heroic stance",
     "Juramento Estelar: protege o time inteiro (nenhum aliado cai neste turno) e contra-ataca cada golpe recebido com uma lâmina de luz."),
]


def montar():
    secoes, ficha = [], {}
    itens = []
    for papel, insp, formas in DRAGOES_2:
        ids = [f[0] for f in formas]
        total = len(formas)
        cadeia = " → ".join(f[1] for f in formas)
        for k, (id_, nome, els, rar, forma, desc) in enumerate(formas):
            rot = "/".join(NOMES_EL[e] for e in els) + "/Dragão"
            anexe = f" **Anexe a imagem do {formas[k - 1][1]}** antes de enviar." if k else ""
            itens.append({"id": id_, "titulo": f"{nome} ({rot})",
                          "nota": f"Inspirado em: {insp}. Papel: {papel}. Linha: {cadeia}. {desc}{anexe}",
                          "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                          "prompt": g.pedido_criatura(nome, els + ["dragon"], forma, insp, k + 1, total)})
            ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": insp, "descricao": desc,
                          "estagio": k + 1, "linha": ids, "classe": "dragao", "papel": papel,
                          "aparece_em": "todos os reinos", "golpes_de": "qualquer elemento",
                          "sexo": "unico"}
            if k + 1 < total:
                ficha[id_]["evolui_para"] = ids[k + 1]
            else:
                ficha[id_]["_regra"] = ("Forma final de dragão: mesmo poder das outras formas finais de dragão, "
                                        "tenha a linha 2 ou 3 formas.")
    n = sum(len(f) for _, _, f in DRAGOES_2)
    secoes.append(("dragoes2", "Dragões (2ª leva)",
                   f"{n} criaturas: 6 linhas (3 com 3 formas, 3 com 2), versão única (sem macho/fêmea)", "#8E2DE2", itens))
    itens = []
    for id_, nome, els, rar, insp, forma, desc in LENDARIAS_2:
        itens.append({"id": id_, "titulo": f"{nome} ({'/'.join(NOMES_EL[e] for e in els)})",
                      "nota": f"Inspirado em: {insp}. {desc}", "arquivo": f"{id_}.png",
                      "comando": f"misticos sprite imagem.png {id_}",
                      "prompt": g.pedido_criatura(nome, els, forma, insp, 1, 1)})
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": insp, "descricao": desc,
                      "estagio": 1, "linha": [id_], "nivel_minimo_jogador": 50}
    secoes.append(("lendarias2", "Lendárias novas", "3 criaturas (só depois do nível 50)", "#B8860B", itens))
    itens = []
    for k, (id_, nome, els, conceito, forma, golpe) in enumerate(SUPREMO, 1):
        rot = "/".join(NOMES_EL[e] for e in els)
        itens.append({"id": id_, "titulo": f"Opção {k}: {nome} ({rot}, Supremo)",
                      "nota": f"Criatura imaginária. {conceito} Golpe exclusivo: {golpe}",
                      "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                      "prompt": g.pedido_criatura(nome, els, forma + ", the single most powerful creature in the game, "
                                                  "aura ring behind it drawn as one simple circle", None, 1, 1)})
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": "suprema", "inspiracao": "imaginária",
                      "descricao": conceito, "estagio": 1, "linha": [id_], "opcao_supremo": k,
                      "golpe_exclusivo": golpe, "sexo": "unico",
                      "_regra": ("Lendário supremo: único no jogo (1 por save), só ganho ao vencer Ozne na batalha final; "
                                 "status ~10% acima das lendárias; não aparece na natureza, não pode ser trocado nem gerar filhotes. "
                                 "O dono escolhe UMA das 3 opções.")}
    secoes.append(("supremo", "Lendário supremo (escolha 1)",
                   "Prêmio único por vencer Ozne. 3 ideias: gere as 3 e escolha a que ficar melhor", "#6A0DAD", itens))
    return secoes, ficha


def main():
    secoes, ficha = montar()
    html = g.gerar_html(secoes)
    html = html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini",
                        "Dragões novos e lendárias: pedidos para o Flow")
    html = html.replace("Novas espécies e personagens para o Flow e o Gemini", "Dragões novos e lendárias para o Flow")
    open(os.path.join(g.SAIDA, "dragoes-novos.html"), "w", encoding="utf-8").write(html)
    out = ["# Dragões novos (2ª leva) e lendárias", "", "Gerado por `ferramentas/gerar_dragoes_novos.py`.", ""]
    for _, titulo, sub, _, itens in secoes:
        out += [f"## {titulo}", "", sub, ""]
        for it in itens:
            out += [f"### {it['titulo']}", "", it["nota"], "", "```", it["prompt"], "```", "",
                    f"Salvar: `{it['comando']}`", ""]
    open(os.path.join(g.SAIDA, "dragoes-novos.md"), "w", encoding="utf-8").write("\n".join(out))
    json.dump({"_comentario": "Fichas da 2ª leva de dragões e das lendárias novas, para cadastrar em especies.json.",
               "especies": ficha}, open(os.path.join(g.SAIDA, "dragoes-novos.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print(f"{sum(len(s[4]) for s in secoes)} pedidos, {len(ficha)} espécies")


if __name__ == "__main__":
    main()
