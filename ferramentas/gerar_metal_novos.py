#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) do tipo METAL: 10 linhas de autômatos, cada uma com 1 evolução.

Gera docs/arte/metal-novos.md, docs/arte/metal-novos.html e docs/arte/metal-novos.json (fichas para cadastrar).
Usa o mesmo estilo e os mesmos modelos de pedido de gerar_pedidos_gemini.py.
Rodar: python ferramentas/gerar_metal_novos.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

g.EL_EN["metal"] = "METAL"
g.ANIMAL_EN.setdefault("aranha", "spider")
NOMES_EL = {"neutro": "Neutro", "fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "neve": "Neve",
            "pantano": "Pântano", "vento": "Vento", "pedra": "Pedra", "metal": "Metal"}

# Visual comum a todos: autômatos mágicos (não ficção científica), para caber no mundo de magos.
ROBO = ("a magical clockwork AUTOMATON creature (fantasy, not sci-fi): body built from riveted metal plates, visible brass gears "
        "and bolts, a glowing rune-crystal core in the chest that gives it life, cute expressive glowing eyes; ")

# (inspiração, papel, [(id, nome, elementos, raridade, forma, descrição), (evolução...)])
LINHAS = [
    ("cachorro", "robô cachorro leal, o melhor amigo de um mago-inventor", [
        ("latinho", "Latinho", ["metal"], "incomum",
         "a small puppy robot with a round tin-can body, floppy hinged metal ears, a spring tail that wags, four little piston legs with "
         "rubber paw pads, a glowing blue rune core on the chest, a tiny bolt on the forehead",
         "Late com som de chaleira e abana o rabo de mola."),
        ("mastiferio", "Mastifério", ["metal"], "rara",
         "a large strong guard-dog robot like a steel mastiff, broad armored chest plates, a heavy jaw with a metal muzzle guard, "
         "hinged ears, thick piston legs, a spiked collar made of gears, a bright blue rune core, loyal protective stance",
         "Guarda a oficina do dono sem dormir; nunca abandona quem o consertou."),
    ]),
    ("besouro", "robô inseto que voa zumbindo e trabalha na floresta", [
        ("zumbolt", "Zumbolt", ["metal", "floresta"], "incomum",
         "a small round beetle robot with a shiny green metal shell, two clear glass wing-covers with gold frames, six thin jointed legs, "
         "two antenna made of coiled copper wire, a small leaf-shaped green rune core on its back",
         "Zumbe como um relógio; poliniza flores de metal da oficina."),
        ("besouraco", "Besouraço", ["metal", "floresta"], "rara",
         "a large heavy rhinoceros-beetle robot with a polished emerald-green steel shell, a big drill-like horn, wide glass wings with "
         "bronze veins, six strong piston legs, moss and small vines growing between the plates, a glowing green rune core",
         "Empurra árvores caídas para fora da trilha; a lenda diz que nasceu de um machado mágico."),
    ]),
    ("armadura de cavaleiro", "armadura vazia que ganhou vida, o metal mais puro", [
        ("elmito", "Elmito", ["metal"], "incomum",
         "a small walking knight helmet creature, a round steel helmet as the whole body with two glowing eyes in the visor slit, "
         "tiny gauntlet hands and little armored boots, a short red plume on top",
         "Um elmo que se cansou de ficar parado na parede do castelo."),
        ("armadurao", "Armadurão", ["metal"], "epica",
         "a tall living suit of plate armor with nobody inside, glowing light coming from the visor and the joints, a big kite shield "
         "with an engraved rune, a long red plume and cape, heavy gauntlets, a sword with a gear-shaped guard, noble standing pose",
         "Guarda os portões das escolas; só se curva diante de um mago de coração justo."),
    ]),
    ("locomotiva e touro", "robô a vapor que esquenta como uma fornalha", [
        ("caldeirim", "Caldeirim", ["metal", "fogo"], "incomum",
         "a small calf robot shaped like a little steam boiler on four legs, a round copper belly with a small furnace door showing "
         "orange fire, a tiny smokestack on its head, short curved horn pipes, puffs of steam drawn as two simple clouds",
         "Solta vapor quando fica feliz; o forno da barriga nunca apaga."),
        ("locomotouro", "Locomotouro", ["metal", "fogo"], "rara",
         "a large bull robot built like a steam locomotive, black and red iron body with brass trims, a big front cowcatcher grille "
         "like a beard, two smokestack horns puffing flames, a glowing furnace in the chest, wheel-like joints on the legs, charging pose",
         "Quando corre, parece um trem desgovernado cuspindo fogo."),
    ]),
    ("escafandro e baleia", "robô mergulhador das profundezas", [
        ("escafim", "Escafim", ["metal", "agua"], "incomum",
         "a small round fish robot wearing a brass diving helmet with three round portholes, small fin propellers, rivets on the body, "
         "a little air hose curling from the back, bubbles drawn as 2-3 simple circles, a turquoise rune core",
         "Explora naufrágios atrás de engrenagens perdidas."),
        ("escafandrao", "Escafandrão", ["metal", "agua"], "rara",
         "a large whale robot like a brass submarine, a big round porthole eye, riveted copper and teal plates, a propeller tail, "
         "fin rudders, a periscope on its head, a glowing turquoise rune core in the belly, calm majestic pose",
         "Leva magos pelo fundo do mar dentro da barriga de metal."),
    ]),
    ("hélice e condor", "robô voador movido a hélices", [
        ("helicim", "Helicim", ["metal", "vento"], "incomum",
         "a small round bird robot with a propeller on top of its head, tin wings with rivets, a little pointed beak, spring legs, "
         "goggles on its forehead, a sky-blue rune core",
         "Voa girando a hélice da cabeça; às vezes fica tonto."),
        ("girocondor", "Girocondor", ["metal", "vento"], "rara",
         "a large condor robot with wide wings made of metal feather blades, two spinning rotor propellers on the wings, a steel beak, "
         "aviator goggles, a white cloth scarf flowing in the wind, a glowing sky-blue rune core, soaring pose",
         "Patrulha os céus de Aerília; o vento das hélices derruba pipas a quilômetros."),
    ]),
    ("pinguim e trenó", "robô do gelo que desliza e abre caminho na neve", [
        ("patinox", "Patinox", ["metal", "neve"], "incomum",
         "a small penguin robot made of shiny stainless steel, ice-skate blades under its feet, a round body, flipper wings with rivets, "
         "a tiny knitted blue scarf, frost on the edges, an ice-blue rune core",
         "Patina no gelo melhor que qualquer pinguim de verdade."),
        ("glaciatanque", "Glaciatanque", ["metal", "neve"], "rara",
         "a large penguin robot built like a snow tank, heavy steel body with snowplow blades on the front, caterpillar tracks instead of "
         "feet, flipper arms with ice drills, frost and icicles on the plates, a glowing ice-blue rune core, determined face",
         "Abre as estradas de Nevália depois das nevascas."),
    ]),
    ("caracol", "robô enferrujado do pântano, lento e resistente", [
        ("ferrugim", "Ferrugim", ["metal", "pantano"], "incomum",
         "a small snail robot with a rusty copper spiral shell made of gears, soft olive-green rubbery body, two antenna eyes on springs, "
         "a little moss on the shell, a murky green rune core in the shell center",
         "Ninguém sabe se é ferrugem ou lodo; ele gosta dos dois."),
        ("caracolosso", "Caracolosso", ["metal", "pantano"], "rara",
         "a giant snail robot with a huge spiral shell like a rusty bronze machine full of gears and pipes, a small chimney puffing green "
         "fumes, moss and swamp plants growing on it, a thick olive body, two lantern eyes on long stalks, a glowing green rune core",
         "Carrega uma oficina inteira nas costas e anda 1 metro por hora."),
    ]),
    ("toupeira e broca", "robô escavador das minas", [
        ("brocalim", "Brocalim", ["metal", "pedra"], "incomum",
         "a small mole robot with a pointy drill nose, round dusty bronze body, big shovel-shaped metal hands, miner goggles, "
         "a tiny lantern on its head, an amber rune core",
         "Cava túneis tão rápido que os mineiros o seguem para achar Aço Negro."),
        ("escavatoupa", "Escavatoupa", ["metal", "pedra"], "rara",
         "a large mole robot built like a mining machine, a huge spiral drill nose, armored bronze and iron plates, giant shovel claws, "
         "a mine-cart-like back carrying ore and crystals, a headlamp, a glowing amber rune core, digging pose",
         "Abre minas inteiras numa noite; adora cristais brilhantes."),
    ]),
    ("núcleo de runa", "autômato antigo do laboratório de Ozne", [
        ("orbitom", "Orbitom", ["metal", "neutro"], "rara",
         "a small floating sphere robot made of brass rings orbiting a glowing violet rune crystal, one big round eye in the center, "
         "two tiny floating mechanical hands, small gold runes on the rings",
         "Ozne construiu os primeiros para vigiar a biblioteca; alguns fugiram."),
        ("arcatron", "Arcatron", ["metal", "neutro"], "epica",
         "a tall elegant robot mage made of brass and violet enamel, a robe made of thin metal plates, a floating ring of seven small "
         "element crystals around its shoulders, a big glowing violet rune crystal as its head with one eye, long floating hands holding "
         "a gear staff, wise calm pose",
         "Guarda os segredos do laboratório de Ozne; dizem que se lembra de quem o criou."),
    ]),
]


# Lendárias de Metal (só nível 50+). Originais: o trio dos autômatos antigos que forjaram o próprio tipo Metal.
LENDARIAS = [
    ("forjarca", "Forjarca", ["metal", "fogo"],
     "a colossal legendary four-legged dragon made of dark forge iron and polished silver plates, glowing orange molten seams running "
     "between the plates, a huge anvil-shaped chest plate, a long neck with a crest of sharp silver blades like a crown, two short "
     "chimney vents on the back breathing embers, a thick armored tail ending in a hammer head, standing proud and tall",
     "Lendária: a primeira forja do mundo ganhou vida; todo autômato que existe tem uma faísca dela no núcleo.",
     "Martelo Primordial: golpe de Metal e Fogo que ignora a defesa aumentada do alvo e deixa o campo em Brasa por 3 turnos."),
    ("espelhion", "Espelhion", ["metal", "vento"],
     "a legendary tall bipedal titan dragon made of mirror-polished white steel with sky-blue glowing lines, a long sleek head with a "
     "visor-like face, two huge wing shields shaped like folded mirror panels on the shoulders, a slim waist with gear joints, strong "
     "clawed legs, a long curved tail, a floating ring of small mirror shards around it drawn as simple diamond shapes",
     "Lendária: seus espelhos mostram o reflexo de quem você poderia ser; devolve a luz e os golpes que recebe.",
     "Reflexo Absoluto: no turno em que usa, devolve 60% do dano que o time recebe; depois, ataque de Vento e Metal."),
    ("grilhorn", "Grilhorn", ["metal", "pantano"],
     "a legendary long serpentine dragon made of heavy black iron chains and broken armor plates, glowing violet rivets, a horned "
     "helmet-like head with a single glowing eye slit, two ragged wings made of hanging chains and torn metal sheets, six short "
     "clawed legs along its body, old padlocks hanging from the chains, menacing coiled pose",
     "Lendária: a Ordem do Eclipse a acorrentou no fundo do pântano; cada corrente que se solta a deixa mais forte.",
     "Prisão de Ferro: prende o alvo (não pode trocar nem fugir) por 3 turnos e causa dano de Metal a cada turno."),
]


# Lendária de Inseto (só nível 50+): a única lendária da classe inseto.
LENDARIA_INSETO = ("teiarca", "Teiarca", ["pantano", "vento"],
    "a colossal legendary spider queen, a sleek armored body of glossy black-violet chitin with glowing gold rune patterns, a big "
    "abdomen with a glowing web-shaped emblem, eight long elegant legs with sharp crystal-violet tips, a crown of curved horns on the head, "
    "six glowing amber gem eyes, two small fangs, shining silver-gold silk threads drawn as a few simple lines hanging from her legs, "
    "majestic and dangerous pose, raised front legs",
    "Lendária: tece os fios que ligam os sete reinos; dizem que sente cada passo dado no mundo pela vibração da teia.",
    "Teia Peçonhenta dos Sete Reinos: lança uma teia gigante sobre todos os inimigos: ficam presos por 3 turnos (não trocam nem fogem, "
    "VEL −50%) e envenenados por 4 turnos (perdem 8% do HP máximo a cada rodada).")


def montar():
    itens, ficha = [], {}
    for insp, papel, formas in LINHAS:
        ids = [f[0] for f in formas]
        cadeia = " → ".join(f[1] for f in formas)
        for k, (id_, nome, els, rar, forma, desc) in enumerate(formas):
            rot = "/".join(NOMES_EL[e] for e in els)
            anexe = f" **Anexe a imagem do {formas[k - 1][1]}** antes de enviar." if k else ""
            itens.append({"id": id_, "titulo": f"{nome} ({rot})",
                          "nota": f"Inspirado em: {insp}. Papel: {papel}. Linha: {cadeia}. {desc}{anexe}",
                          "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                          "prompt": g.pedido_criatura(nome, els, ROBO + forma, None, k + 1, len(formas))})
            ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": insp, "descricao": desc,
                          "estagio": k + 1, "linha": ids, "classe": "automato", "papel": papel, "sexo": "unico"}
            if k + 1 < len(formas):
                ficha[id_]["evolui_para"] = ids[k + 1]
    lend = []
    for id_, nome, els, forma, desc, golpe in LENDARIAS:
        lend.append({"id": id_, "titulo": f"{nome} ({'/'.join(NOMES_EL[e] for e in els)}, Lendária)",
                     "nota": f"Criatura imaginária. {desc} Golpe exclusivo: {golpe}", "arquivo": f"{id_}.png",
                     "comando": f"misticos sprite imagem.png {id_}",
                     "prompt": g.pedido_criatura(nome, els, "a LEGENDARY ancient magical automaton (fantasy, not sci-fi), " + forma
                                                 + ", awe-inspiring and powerful", None, 1, 1)})
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": "lendaria", "inspiracao": "imaginária", "descricao": desc,
                      "estagio": 1, "linha": [id_], "classe": "automato", "sexo": "unico", "nivel_minimo_jogador": 50,
                      "golpe_exclusivo": golpe}
    id_, nome, els, forma, desc, golpe = LENDARIA_INSETO
    ins = [{"id": id_, "titulo": f"{nome} ({'/'.join(NOMES_EL[e] for e in els)}, Lendária de Inseto)",
            "nota": f"Inspirada em: aranha. {desc} Golpe exclusivo: {golpe}", "arquivo": f"{id_}.png",
            "comando": f"misticos sprite imagem.png {id_}",
            "prompt": g.pedido_criatura(nome, els, forma + ", awe-inspiring and powerful, INSECT-class legendary", "aranha", 1, 1)}]
    ficha[id_] = {"nome": nome, "elementos": els, "raridade": "lendaria", "inspiracao": "aranha", "descricao": desc,
                  "estagio": 1, "linha": [id_], "classe": "inseto", "sexo": "unico", "nivel_minimo_jogador": 50,
                  "golpe_exclusivo": golpe}
    secoes = [("inseto_lend", "Lendária de Inseto", "1 lendária (só depois do nível 50)", "#556B2F", ins),
              ("metal_lend", "Lendárias de Metal", "3 lendárias (só depois do nível 50), cada uma com golpe exclusivo",
               "#B8860B", lend),
              ("metal", "Tipo Metal: autômatos", f"{len(itens)} criaturas: 10 linhas com 1 evolução cada, versão única (sem macho/fêmea)",
               "#7D8597", itens)]
    return secoes, ficha


def main():
    secoes, ficha = montar()
    html = g.gerar_html(secoes)
    html = html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Tipo Metal e lendárias: pedidos para o Flow")
    html = html.replace("Novas espécies e personagens para o Flow e o Gemini", "Tipo Metal, lendárias de Metal e de Inseto")
    open(os.path.join(g.SAIDA, "metal-novos.html"), "w", encoding="utf-8").write(html)
    out = ["# Tipo Metal: autômatos", "", "Gerado por `ferramentas/gerar_metal_novos.py`.", ""]
    for _, titulo, sub, _, itens in secoes:
        out += [f"## {titulo}", "", sub, ""]
        for it in itens:
            out += [f"### {it['titulo']}", "", it["nota"], "", "```", it["prompt"], "```", "", f"Salvar: `{it['comando']}`", ""]
    open(os.path.join(g.SAIDA, "metal-novos.md"), "w", encoding="utf-8").write("\n".join(out))
    json.dump({"_comentario": "Fichas das 10 linhas do tipo Metal, para cadastrar em especies.json (Fase L).", "especies": ficha},
              open(os.path.join(g.SAIDA, "metal-novos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{sum(len(s[4]) for s in secoes)} pedidos, {len(ficha)} espécies")


if __name__ == "__main__":
    main()
