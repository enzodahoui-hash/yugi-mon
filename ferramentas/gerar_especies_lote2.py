#!/usr/bin/env python3
"""Pedidos de arte (Google Flow) do lote 2 de espécies (14/12):
- tipo ELÉTRICO novo (9 linhas);
- trio de felinos errantes (tigre Elétrico, leão de Fogo, pantera de Pântano);
- 18 linhas comuns para os elementos com pouca variedade, várias de 3 formas que terminam
  num guerreiro de pé (a "vibe" de inicial forte que o dono pediu, com desenho 100% original).
Gera docs/arte/especies-lote2.html, .md e .json (fichas para cadastrar em especies.json).
Rodar: python ferramentas/gerar_especies_lote2.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

g.EL_EN["eletrico"] = "ELECTRIC"
g.EL_EN["metal"] = "METAL"
NOMES_EL = {"neutro": "Neutro", "fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "neve": "Neve",
            "pantano": "Pântano", "vento": "Vento", "pedra": "Pedra", "metal": "Metal", "eletrico": "Elétrico"}

ELETRICO = ("crackling ELECTRIC creature: bright yellow and electric-blue accents, small lightning-bolt shaped markings, "
            "simple zigzag sparks drawn as 2-3 clear shapes attached to the body; ")

# (inspiração (pt), animal em inglês ou None, papel, [(id, nome, elementos, raridade, aparência, descrição)])
LINHAS_ELETRICO = [
    ("enguia-elétrica (poraquê)", "electric eel", "inicial-forte do Elétrico: termina como guerreiro de pé", [
        ("faiscui", "Faiscuí", ["eletrico"], "incomum",
         "a tiny round baby eel with a big head, dark olive body with a yellow belly, two short fins like little arms, "
         "a glowing yellow line along the back, curious big eyes", "Dá choquinhos quando fica feliz."),
        ("poraquel", "Poraquel", ["eletrico", "agua"], "rara",
         "a longer eel creature standing up on a coiled tail, two fin-arms with yellow glowing tips, a fin crest on the head "
         "like a mohawk, yellow battery-like rings along the body", "Mora em rios escuros e acende a água à noite."),
        ("voltaguacu", "Voltaguaçu", ["eletrico", "agua"], "epica",
         "a tall powerful bipedal eel warrior standing on two strong legs, broad armored chest with yellow plates, long "
         "fin-blades on the forearms crackling with electricity, a long tail ending in a glowing fork, a fin crest like a helmet, "
         "confident fighting stance", "Um golpe dele ilumina o rio inteiro; os pescadores rezam para não encontrá-lo."),
    ]),
    ("cachorro-vinagre", "bush dog", "linha de 3 formas: filhote ágil que vira um guardião do trovão", [
        ("faisquim", "Faisquim", ["eletrico"], "incomum",
         "a small stocky reddish-brown puppy with short legs, round ears, a yellow lightning-shaped patch on the chest and "
         "a stubby tail with a spark at the tip", "Corre em círculos até soltar faíscas."),
        ("faiscao", "Faiscão", ["eletrico"], "rara",
         "a bigger agile dog with a reddish-brown coat, yellow zigzag stripes on the legs, a spiky mane of fur that stands up "
         "with static, a tail like a lightning rod", "Caça em matilha; os relâmpagos mostram o caminho."),
        ("trovascao", "Trovascão", ["eletrico", "pedra"], "epica",
         "a tall muscular dog warrior standing on two legs, reddish-brown fur, bronze bracers on the wrists with yellow glowing "
         "coils, a thick spiky mane crackling with sparks, a scar over one eye, a long tail like a lightning rod, guardian pose",
         "Guarda as montanhas durante as tempestades; diz-se que nunca foi derrubado por um raio."),
    ]),
    ("vaga-lume", "firefly", "inseto elétrico pequeno e brilhante", [
        ("pirilume", "Pirilume", ["eletrico"], "comum",
         "a small round firefly with a black body, a big glowing yellow lantern abdomen, tiny clear wings, two curly antennae, "
         "sleepy smile", "Ilumina trilhas à noite; dezenas deles parecem um céu estrelado."),
        ("fulgurela", "Fulgurela", ["eletrico", "vento"], "rara",
         "an elegant firefly fairy-like insect with four long glowing wings, a slim body, a lantern abdomen that shines "
         "yellow-white, antennae like little lightning bolts", "Dança nas tempestades; o brilho dela atrai raios."),
    ]),
    ("ouriço-cacheiro (cuandu)", "brazilian porcupine", "defensor espinhudo", [
        ("cuandeco", "Cuandeco", ["eletrico"], "comum",
         "a small round porcupine with soft yellow-tipped quills, a pink nose, tiny paws holding its own tail, sleepy eyes",
         "Os espinhos ficam arrepiados de estática."),
        ("cuandoltar", "Cuandoltar", ["eletrico"], "rara",
         "a big porcupine with long quills shaped like lightning rods glowing at the tips, a thick prehensile tail wrapped "
         "around a branch, sparks jumping between the quills", "Quem encosta leva um choque que arrepia até a alma."),
    ]),
    ("bem-te-vi", "great kiskadee", "passarinho barulhento que vira ave da tempestade", [
        ("tevim", "Tevim", ["eletrico", "vento"], "comum",
         "a small round bird with a yellow belly, a brown back, a black and white striped head and a short beak, "
         "a tiny lightning spark on the crest", "Grita tão alto que o trovão responde."),
        ("trovetevi", "Trovetevi", ["eletrico", "vento"], "rara",
         "a large storm bird with a bright yellow chest, dark brown wings with yellow zigzag edges, a black and white "
         "striped crest like a crown that crackles, a sharp beak", "Anuncia as tempestades sobre os campos."),
    ]),
    ("sagui", "marmoset", "macaquinho elétrico que vive nas árvores", [
        ("saguim", "Saguim", ["eletrico"], "comum",
         "a tiny marmoset with grey fur, white tufts on the ears that crackle with sparks, a long striped tail, big round eyes",
         "Rouba frutas e deixa um choquinho de troco."),
        ("saguitrao", "Saguitrão", ["eletrico", "floresta"], "incomum",
         "a bigger marmoset with long fluffy white ear tufts shaped like lightning, a ringed tail with a glowing tip, "
         "leaf bracelets, acrobatic pose hanging by the tail", "Salta de galho em galho em zigue-zague, rápido como um raio."),
    ]),
    ("raia de água doce", "freshwater stingray", "arraia que solta descargas no fundo do rio", [
        ("raiolim", "Raiolim", ["eletrico", "agua"], "incomum",
         "a small flat round stingray with brown spots and yellow ring markings, a short tail with a small spark, cute eyes on top",
         "Fica escondida na areia e assusta quem pisa nela."),
        ("arraiovolt", "Arraiovolt", ["eletrico", "agua"], "rara",
         "a large wide stingray with dark brown skin, glowing yellow ring patterns all over the wings, a long whip tail ending "
         "in a lightning-shaped tip, gliding pose", "Suas manchas acendem uma por uma antes da descarga."),
    ]),
    ("calango", "lizard", "lagartixa veloz, sem evolução", [
        ("calanfaisca", "Calanfaísca", ["eletrico"], "incomum",
         "a slim fast lizard with a green-yellow body, a blue tail with a glowing yellow tip, a small frill on the neck "
         "that sparks, running pose", "Sem evolução, mas é dos mais rápidos do jogo; some num estalo."),
    ]),
    ("grilo", "cricket", "inseto elétrico (classe inseto), sem evolução", [
        ("grilovolt", "Grilovolt", ["eletrico"], "rara",
         "a strong armored cricket with a glossy black and yellow body, long jumping legs with spring-like joints, wings that "
         "rub together making sparks, long antennae like antennas of a radio",
         "Classe inseto: sem evolução, mas com poder base maior. O cricrilar dele derruba pássaros do céu."),
    ]),
]

# Trio dos felinos errantes: mesma família, um tipo cada. Vagam entre os reinos (nível 40+).
FELINOS = [
    ("tigrovolt", "Tigrovolt", ["eletrico"], "tiger",
     "a majestic legendary tiger with deep indigo fur and bright yellow zigzag stripes that glow, a thick white ruff of fur "
     "around the neck that crackles with static, two short horns of yellow crystal on the forehead, copper bracers with "
     "glowing rune coils on the front legs, a long tail with three glowing rings, powerful stalking pose",
     "Errante: aparece nos reinos quando cai uma tempestade. Ruge e o céu responde com um raio.",
     "Garra do Relâmpago: ataque Elétrico rápido que sempre age primeiro e pode paralisar (30%)."),
    ("solionte", "Solionte", ["fogo"], "lion",
     "a majestic legendary lion with golden-orange fur, a huge mane made of living flames shaped in big clear tongues, "
     "a sun-disc emblem of gold on the forehead, golden bracelets on the paws, a tail tip burning like a torch, "
     "proud standing pose with the head raised",
     "Errante: aparece ao meio-dia nos reinos quentes. Dizem que a juba nunca apaga.",
     "Rugido Solar: ataque de Fogo em todos os inimigos que baixa a defesa deles por 2 turnos."),
    ("nevoanter", "Névoanter", ["pantano"], "black panther",
     "a majestic legendary black panther with glossy dark fur, faint violet and green glowing rosette spots, long whiskers, "
     "piercing bright yellow eyes, wisps of swamp mist trailing from the paws drawn as 2-3 simple shapes, a slim long tail, "
     "crouching ready-to-pounce pose",
     "Errante: aparece à noite nos pântanos e nas florestas. Ninguém a ouve chegar.",
     "Bote da Névoa: some na névoa por 1 turno (não pode ser atingida) e volta com um golpe de Pântano que envenena."),
]

# Linhas comuns novas, para os elementos com pouca variedade.
LINHAS_COMUNS = [
    ("mico-leão-dourado", "golden lion tamarin", "floresta", [
        ("micofolha", "Micofolha", ["floresta"], "comum",
         "a tiny golden-orange monkey with a mane of small green leaves around the face, a long tail with a leaf tip", "Mora no alto das copas."),
        ("micorama", "Micorama", ["floresta"], "incomum",
         "a bigger agile monkey with golden fur and a full mane of leaves and small flowers, vine bracelets, a leafy tail", "Usa cipós como chicote."),
        ("leoramado", "Leoramado", ["floresta", "vento"], "rara",
         "a tall bipedal monkey warrior with golden fur, a huge lion-like mane of leaves and orange flowers, wooden arm guards, "
         "a staff made of a twisted branch, a long leafy tail, heroic stance", "Protege a mata como um rei protege o reino."),
    ]),
    ("cervo-do-pantanal", "marsh deer", "floresta", [
        ("cervinho", "Cervinho", ["floresta"], "comum",
         "a small fawn with reddish fur, white spots, tiny sprouting antlers with two little leaves", "Pisa tão leve que não amassa a grama."),
        ("galhadeiro", "Galhadeiro", ["floresta"], "incomum",
         "a young deer with branching wooden antlers covered in moss and small leaves, a reddish coat, black legs", "Os chifres dão frutos na primavera."),
        ("cervarboreo", "Cervárboreo", ["floresta"], "rara",
         "a large majestic stag with huge antlers that are real tree branches full of leaves, flowers and tiny birds nests, "
         "reddish fur with a white chest, glowing green eyes", "Onde ele dorme, nasce uma clareira."),
    ]),
    ("quati", "coati", "floresta", [
        ("quatifolha", "Quatifolha", ["floresta"], "comum",
         "a small coati with a long nose, a ringed tail with leaf rings, brown fur with a mask", "Fuça tudo atrás de frutas."),
        ("quatimato", "Quatimato", ["floresta"], "incomum",
         "a bigger coati with a long ringed tail of leaves, a bandana of leaves, strong claws for climbing, a cheeky grin", "Lidera bandos de dezenas."),
    ]),
    ("rinoceronte", "rhinoceros", "pedra", [
        ("rinorrocha", "Rinorrocha", ["pedra"], "comum",
         "a small chubby baby rhino with grey stone-like skin, a little round stone horn, stubby legs", "Dá cabeçadas em pedras para brincar."),
        ("rinomonte", "Rinomonte", ["pedra"], "incomum",
         "a heavy rhino with rocky plates on the back, a big sharp stone horn, crystals growing on the shoulders", "Atravessa paredes de rocha."),
        ("rinotita", "Rinotitã", ["pedra", "metal"], "rara",
         "a giant bipedal rhino warrior standing on two legs, rock-armor plates and iron bands, a huge crystal horn, "
         "massive fists like boulders, a cracked stone cape on the back, unstoppable stance", "Um só passo dele faz o chão tremer."),
    ]),
    ("pangolim", "pangolin", "pedra", [
        ("pangolinho", "Pangolinho", ["pedra"], "comum",
         "a small pangolin with overlapping round stone scales, a long nose, curling into a half ball shyly", "Vira uma bola de pedra quando tem medo."),
        ("pangolasca", "Pangolasca", ["pedra"], "incomum",
         "a big armored pangolin with sharp stone-plate scales like roof tiles, a heavy tail like a club, big digging claws", "Rola morro abaixo como uma rocha."),
    ]),
    ("cabra-montesa", "mountain goat", "pedra", [
        ("caprito", "Caprito", ["pedra"], "comum",
         "a tiny white goat kid with small stone horns and a pebble beard, hooves like little rocks", "Escala qualquer pedra."),
        ("caprocha", "Caprocha", ["pedra"], "incomum",
         "a sturdy mountain goat with curled stone horns, a shaggy white coat with rocky patches", "Pula entre penhascos sem medo."),
        ("capriforte", "Capriforte", ["pedra", "vento"], "rara",
         "a tall bipedal goat warrior with huge spiral horns of granite, a shaggy white coat, stone shoulder guards, "
         "a long braided beard, a heavy stone mace, stern stance", "Guarda as passagens das montanhas."),
    ]),
    ("ariranha", "giant otter", "pantano", [
        ("lontrinha", "Lontrinha", ["pantano"], "comum",
         "a small playful otter with dark brown fur, a cream throat patch, webbed paws, a little lily pad on its head", "Brinca na lama o dia inteiro."),
        ("ariranho", "Ariranho", ["pantano", "agua"], "incomum",
         "a bigger strong otter with sleek dark fur, a cream throat patch with mud spots, a reed in the mouth, swimming pose", "Caça em família pelos igarapés."),
        ("ariranhao", "Ariranhão", ["pantano", "agua"], "rara",
         "a tall bipedal otter warrior with dark sleek fur, a cream chest with mud war paint, a spear of reed and bone, "
         "a cape of lily pads, webbed feet, fierce stance", "O terror dos jacarés."),
    ]),
    ("mata-mata", "mata mata turtle", "pantano", [
        ("matinha", "Matinha", ["pantano"], "comum",
         "a small flat turtle with a bumpy leaf-like shell, a long snout and frilly skin flaps on the head", "Parece uma folha caída."),
        ("matamatao", "Matamatão", ["pantano"], "incomum",
         "a big flat turtle with a rugged shell covered in moss and mud, a long snorkel snout, leafy skin flaps", "Espera imóvel por dias."),
    ]),
    ("piranha", "piranha", "pantano", [
        ("piranim", "Piranim", ["pantano", "agua"], "comum",
         "a small round fish with a red belly, silver-grey body, a big underbite with tiny triangle teeth", "Sozinha é fofa; em bando, não."),
        ("piranhal", "Piranhal", ["pantano", "agua"], "incomum",
         "a big fierce fish with a red belly, dark scales with mud spots, a huge jaw full of sharp teeth, spiky fins", "Some com um peixe inteiro num segundo."),
    ]),
    ("urubu", "black vulture", "pantano", [
        ("urubinho", "Urubinho", ["pantano", "vento"], "comum",
         "a small black chick with a grey wrinkled head, big eyes, fluffy black down", "Acha tudo que está perdido."),
        ("urubruma", "Urubruma", ["pantano", "vento"], "incomum",
         "a large black vulture with wide ragged wings, a grey head, a mist trail behind the wings", "Voa em círculos sobre o pântano."),
    ]),
    ("tartaruga-marinha", "sea turtle", "agua", [
        ("casquim", "Casquim", ["agua"], "comum",
         "a tiny baby sea turtle with a teal shell with a wave pattern, flipper arms, big eyes", "Corre para o mar logo que nasce."),
        ("tartaroa", "Tartaroa", ["agua"], "incomum",
         "a bigger sea turtle standing on its back flippers, a teal shell with coral growing on it, a sailor scarf", "Navega grandes correntes."),
        ("tartalmirante", "Tartalmirante", ["agua"], "rara",
         "a tall bipedal sea turtle commander with a huge armored teal shell with two water cannon spouts on the shoulders, "
         "a navy captain hat, coral epaulettes, strong flipper arms, commanding stance", "Comanda as tartarugas dos sete mares."),
    ]),
    ("peixe-boi", "manatee", "agua", [
        ("manatim", "Manatim", ["agua"], "comum",
         "a small chubby grey-blue manatee calf with a round tail, whiskers and a seaweed tuft", "Dorme boiando de barriga para cima."),
        ("manatao", "Manatão", ["agua"], "incomum",
         "a huge gentle manatee with a sea-grass mane, barnacles on the back, a calm smile", "Cura outros Místicos com cantos."),
    ]),
    ("polvo", "octopus", "agua", [
        ("polvinho", "Polvinho", ["agua"], "comum",
         "a small round purple octopus with eight short curly tentacles and a bubble on its head", "Solta tinta quando se assusta."),
        ("polvarca", "Polvarca", ["agua"], "incomum",
         "a large deep-purple octopus with long tentacles holding pearls, glowing spots, clever eyes", "Coleciona tesouros de naufrágios."),
    ]),
    ("arara-azul", "hyacinth macaw", "vento", [
        ("ararinha", "Ararinha", ["vento"], "comum",
         "a small round blue macaw chick with a big curved black beak and a yellow eye ring", "Repete tudo que ouve."),
        ("araraul", "Araraul", ["vento"], "incomum",
         "a bright blue macaw with long tail feathers and wind swirls on the wings", "Voa em pares para sempre."),
        ("arazulao", "Arazulão", ["vento", "floresta"], "rara",
         "a large majestic bipedal macaw warrior with deep blue feathers, wing-arms with feather blades, a golden mask, "
         "a long flowing tail like a cape, a feather crown", "Guarda os céus das florestas."),
    ]),
    ("carcará", "southern caracara", "vento", [
        ("carcaraz", "Carcaraz", ["vento"], "comum",
         "a young caracara with a black crest cap, a cream neck and an orange face", "Esperto: rouba comida de bichos maiores."),
        ("carcarao", "Carcarão", ["vento"], "incomum",
         "a strong caracara with a black crest like a helmet, wide brown wings with white tips, sharp yellow legs", "Desce como uma flecha."),
    ]),
    ("raposa-do-ártico", "arctic fox", "neve", [
        ("flocolpe", "Flocolpe", ["neve"], "comum",
         "a tiny fluffy white fox kit with a snowball tail and blue ear tips", "Some na neve quando fica parada."),
        ("nevulpe", "Nevulpe", ["neve"], "incomum",
         "a slender white fox with a long frosty tail, ice-crystal ear tips and a blue scarf of frost", "Corre por cima da neve sem afundar."),
        ("glacivulpe", "Glacivulpe", ["neve"], "rara",
         "a tall elegant bipedal fox warrior with white fur, an ice-crystal armor on the chest and shoulders, a long sword of ice, "
         "three flowing frosty tails, calm stance", "Dizem que nunca perdeu um duelo no inverno."),
    ]),
    ("urso-polar", "polar bear", "neve", [
        ("gelursinho", "Gelursinho", ["neve"], "comum",
         "a small chubby white bear cub with an ice crystal on its back and blue paws", "Desliza de barriga no gelo."),
        ("ursoglacial", "Ursoglacial", ["neve"], "incomum",
         "a huge white bear with ice armor plates growing on the shoulders and back, frosty breath", "Quebra icebergs com uma patada."),
    ]),
    ("iaque", "yak", "neve", [
        ("iaquito", "Iaquito", ["neve"], "comum",
         "a small shaggy yak calf with long white-grey fur, tiny curved horns and a bell on its neck", "Aguenta qualquer nevasca."),
        ("iaquemonte", "Iaquemonte", ["neve", "pedra"], "incomum",
         "a huge shaggy yak with long frosty fur, big curved icy horns, saddle bags, a snow-capped back", "Carrega viajantes pelas montanhas."),
    ]),
]

COMO_USAR = [
    "No Google Flow escolha gerar IMAGEM, formato 1:1, fundo branco.",
    "Gere a 1ª forma; na 2ª e 3ª forma, ANEXE a imagem da forma anterior antes de enviar o pedido.",
    "Baixe pelo botão de download (não tire print e não baixe com ela selecionada).",
    "Mande as imagens aqui no chat: eu converto e cadastro.",
    "Se sair realista ou borrado, gere de novo acrescentando: \"flat cel shading, thick outline, simpler\".",
]


def item(id_, titulo, nota, prompt):
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": f"{id_}.png",
            "comando": f"misticos sprite imagem.png {id_}", "prompt": prompt}


def linha(insp, animal, papel, formas, extra, ficha, classe=None):
    itens = []
    ids = [f[0] for f in formas]
    cadeia = " → ".join(f[1] for f in formas)
    for k, (id_, nome, els, rar, forma, desc) in enumerate(formas):
        rot = "/".join(NOMES_EL[e] for e in els)
        anexe = f" Anexe a imagem do {formas[k - 1][1]}." if k else ""
        itens.append(item(id_, f"{nome} ({rot})", f"Inspirado em: {insp}. {papel}. Linha: {cadeia}. {desc}{anexe}",
                          g.pedido_criatura(nome, els, extra(els) + forma, animal, k + 1, len(formas))))
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": insp, "descricao": desc,
                      "estagio": k + 1, "linha": ids}
        if classe:
            ficha[id_]["classe"] = classe
        if k + 1 < len(formas):
            ficha[id_]["evolui_para"] = ids[k + 1]
    return itens


def montar():
    ficha = {}
    sem = lambda els: ""  # noqa: E731
    ele = lambda els: ELETRICO if "eletrico" in els else ""  # noqa: E731
    secoes = []
    it = []
    for insp, animal, papel, formas in LINHAS_ELETRICO:
        it += linha(insp, animal, papel[0].upper() + papel[1:], formas, ele, ficha,
                    "inseto" if insp in ("grilo",) else None)
    secoes.append(("eletrico", "Tipo Elétrico", f"{len(it)} criaturas em 9 linhas. Forte contra Água, Pântano e Floresta; "
                   "fraco contra Fogo e Neve.", "#E8C21A", it))
    it = []
    for id_, nome, els, animal, forma, desc, golpe in FELINOS:
        it.append(item(id_, f"{nome} ({NOMES_EL[els[0]]}, Fera Errante)", f"Trio dos felinos. {desc} Golpe exclusivo: {golpe}",
                       g.pedido_criatura(nome, els, ele(els) + forma + ", awe-inspiring and powerful, a LEGENDARY big cat; "
                                         "must NOT resemble any existing legendary beast", animal, 1, 1)))
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": "lendaria", "inspiracao": animal, "descricao": desc,
                      "estagio": 1, "linha": [id_], "sexo": "unico", "nivel_minimo_jogador": 40, "errante": True,
                      "familia": "felinos", "golpe_exclusivo": golpe}
    secoes.append(("felinos", "Trio dos Felinos", "Tigre Elétrico, leão de Fogo e pantera de Pântano: a mesma família, "
                   "um tipo cada.", "#C0392B", it))
    por_el = {}
    for insp, animal, el, formas in LINHAS_COMUNS:
        por_el.setdefault(el, []).extend(linha(insp, animal, "Linha comum nova", formas, sem, ficha))
    cores = {"floresta": "#4CAF50", "pedra": "#A0522D", "pantano": "#6B8E23", "agua": "#2E86C1", "vento": "#7FB3D5",
             "neve": "#AED6F1"}
    for el, it in por_el.items():
        secoes.append((el, NOMES_EL[el], f"{len(it)} criaturas novas", cores[el], it))
    return secoes, ficha


def main():
    g.COMO_USAR[:] = COMO_USAR
    secoes, ficha = montar()
    html = g.gerar_html(secoes)
    html = (html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Espécies lote 2: pedidos para o Flow")
                .replace("Novas espécies e personagens para o Flow e o Gemini", "Espécies lote 2: Elétrico, felinos e linhas novas")
                .replace("pedidos-gemini-feitos", "pedidos-lote2-feitos"))
    open(os.path.join(g.SAIDA, "especies-lote2.html"), "w", encoding="utf-8").write(html)
    out = ["# Espécies lote 2", "", "Gerado por `ferramentas/gerar_especies_lote2.py`.", ""]
    for _, titulo, sub, _, itens in secoes:
        out += [f"## {titulo}", "", sub, ""]
        for i in itens:
            out += [f"### {i['titulo']}", "", i["nota"], "", "```", i["prompt"], "```", ""]
    open(os.path.join(g.SAIDA, "especies-lote2.md"), "w", encoding="utf-8").write("\n".join(out))
    json.dump({"_comentario": "Fichas do lote 2 (Elétrico, felinos, linhas comuns) para cadastrar em especies.json.",
               "especies": ficha}, open(os.path.join(g.SAIDA, "especies-lote2.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print(f"{sum(len(s[4]) for s in secoes)} pedidos, {len(ficha)} espécies")


if __name__ == "__main__":
    main()
