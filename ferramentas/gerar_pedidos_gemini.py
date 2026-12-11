#!/usr/bin/env python3
"""Gera os pedidos de arte para o Gemini: novas espécies (inspiradas na fauna real) e os
personagens que ainda faltam. Saídas:
  docs/arte/novas-especies-e-npcs-gemini.md    documento com todos os pedidos
  docs/arte/novas-especies-e-npcs-gemini.html  página com botões de copiar e "feito"
  docs/arte/novas-especies.json                ficha das espécies para entrar em data/especies.json
Uso: python ferramentas/gerar_pedidos_gemini.py
"""
import html
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "docs", "arte")

ESTILO = (
    "Art style (follow strictly): original 2D creature for a fantasy creature-collecting game, "
    "clean cel shading (flat colors, 1 base + at most 2 shadow tones + 1 highlight per area), "
    "thick uniform dark outline (dark brown or dark navy, never pure black), limited palette of "
    "12-16 colors, big simple readable shapes (fur, feathers, scales and leaves as a few large "
    "tufts or plates, never strand by strand), big expressive eyes with one white highlight, "
    "clear silhouette that still reads at 128x128 pixels. Elemental effects only attached to the "
    "body and simple (2-3 shapes max), no loose particles. "
    "Composition: square 1:1 image, full body, centered, filling about 80% of the image, "
    "3/4 view turned slightly to the LEFT, feet visible. Plain flat pure WHITE background, no "
    "ground, no shadow, no scenery, no text, no frame, no signature. "
    "Forbidden: photorealism, 3D render, painterly or watercolor look, cinematic lighting, "
    "strong glow or bloom, blur, tiny noisy details. "
    "Must be an ORIGINAL design: do not resemble any existing creature from any game, anime or "
    "franchise."
)

# Cada linha: elemento principal, animal real de referência e os estágios.
# Estágio: (id, nome, elementos, raridade, forma em inglês, descrição curta em português)
LINHAS = [
    # ---------------------------------------------------------------- FOGO
    ("fogo", "tatu-bola", [
        ("tatuzim", "Tatuzim", ["fogo"], "comum",
         "a tiny round baby armadillo with three warm orange armor bands that glow like embers at the seams, cream belly, stubby legs, a little flame puff on the tail tip, curious face",
         "Tatu filhote com placas que brilham como brasa nas juntas."),
        ("tatubrasa", "Tatubrasa", ["fogo"], "incomum",
         "a medium armadillo with dark charcoal armor plates whose seams glow orange like cooling lava, small flames along the spine ridge, strong claws, can curl into a burning ball, confident expression",
         "Rola em bola incandescente pelas encostas vulcânicas."),
        ("fornatatu", "Fornatatu", ["fogo", "pedra"], "rara",
         "a large heavy armadillo whose shell is a volcanic rock dome with a small glowing crater on top puffing a short flame, basalt-gray plates with molten orange cracks, thick armored tail like a club, calm powerful face",
         "Carrega um pequeno vulcão nas costas; aquece vilas inteiras no inverno."),
    ]),
    ("fogo", "lobo-guará", [
        ("guarafagulha", "Guarafagulha", ["fogo"], "comum",
         "a lanky puppy maned wolf with very long thin legs, big ears, reddish-orange fur, black socks, a small mane of three flame-shaped tufts on the neck, playful",
         "Filhote de pernas longas que solta fagulhas quando se assusta."),
        ("guarachama", "Guarachama", ["fogo"], "incomum",
         "a tall slender maned wolf with red-orange fur, black long legs, a flowing mane made of real flames along the neck and back, golden eyes, elegant alert pose",
         "Corre pelo cerrado deixando um rastro de brasas."),
        ("guarabraseiro", "Guarabraseiro", ["fogo", "vento"], "rara",
         "a majestic large maned wolf with crimson fur, black legs with ember markings, a tall blazing mane swept back by wind like a torch, tail ending in a swirling flame, noble stance",
         "Uiva ao entardecer e o vento quente atravessa o vale."),
    ]),
    ("fogo", "vagalume", [
        ("lumefogo", "Lumefogo", ["fogo"], "rara",
         "a chubby round firefly creature the size of a lantern, amber glowing abdomen with a flame inside like a lamp, small translucent wings, tiny legs, soft antennae with ember tips, gentle face",
         "Raro: ilumina trilhas e guia viajantes perdidos. Não evolui."),
    ]),
    # ---------------------------------------------------------------- ÁGUA
    ("agua", "boto-cor-de-rosa", [
        ("botinho", "Botinho", ["agua"], "comum",
         "a small cute pink river dolphin calf with a long thin snout, rounded forehead, tiny flippers used like little feet, light blue water ring around its tail, happy expression",
         "Filhote de boto que brinca nas margens dos rios."),
        ("botoral", "Botoral", ["agua"], "incomum",
         "a medium pink river dolphin with a long snout, rosy skin with lighter belly, flippers shaped like hands, a flowing water ribbon around its body like a sash, curious smile",
         "Dizem que encanta pescadores com cantos sob a lua."),
        ("botareu", "Botaréu", ["agua"], "rara",
         "a large graceful pink river dolphin standing upright on its tail, deep rose skin with pale swirling markings, long snout, a crown-like fin, water streams orbiting its body as two simple rings, wise mysterious face",
         "Guardião dos rios; ergue ondas com um giro da cauda."),
    ]),
    ("agua", "caranguejo", [
        ("patinguejo", "Patinguejo", ["agua"], "comum",
         "a small round crab with a teal shell, one claw a little bigger than the other, big eyes on stalks, blowing one bubble, cheerful",
         "Caranguejinho que sopra bolhas para se defender."),
        ("garrolho", "Garrolho", ["agua"], "incomum",
         "a medium crab with a deep blue shell with coral-orange spots, one huge claw that holds water like a cannon, stalk eyes, brave stance",
         "Dispara jatos de água pela garra gigante."),
        ("carapacal", "Carapaçal", ["agua", "pedra"], "rara",
         "a large armored crab whose shell is a reef rock covered with simple coral shapes and barnacles, two massive stone-like claws, navy and coral palette, stoic face",
         "Sua carapaça é um recife vivo; resiste ao mar bravo."),
    ]),
    ("agua", "água-viva", [
        ("medusar", "Medusar", ["agua", "vento"], "rara",
         "a floating jellyfish creature with a translucent light-blue bell shaped like a parasol, cute face on the bell, four ribbon tentacles with small glowing tips, drifting on air",
         "Rara: flutua no ar úmido antes das tempestades. Não evolui."),
    ]),
    # ---------------------------------------------------------------- FLORESTA
    ("floresta", "bicho-preguiça", [
        ("preguilho", "Preguilho", ["floresta"], "comum",
         "a small baby sloth with soft beige fur, sleepy happy face with dark eye mask, long curved claws, a little leaf sprout on its head, hugging a twig",
         "Dorme o dia todo; onde cochila, brotam folhas."),
        ("preguical", "Preguiçal", ["floresta"], "incomum",
         "a medium sloth with green moss patches growing on its fur, small ferns on the back, long claws, a relaxed smile, hanging pose with one arm raised",
         "O musgo das costas abriga pequenos insetos amigos."),
        ("musgareu", "Musgaréu", ["floresta"], "rara",
         "a large sloth covered in thick moss like a living hill, flowers and a small tree growing on its back, long claws with vine bracelets, ancient gentle eyes",
         "Tão lento que a floresta cresce sobre ele."),
    ]),
    ("floresta", "tucano", [
        ("bicolor", "Bicolor", ["floresta"], "comum",
         "a round baby toucan with black body, white chest, and a big oversized beak striped like ripe fruit (orange, yellow, green), tiny wings",
         "Filhote de tucano com bico que cheira a fruta madura."),
        ("tucafruto", "Tucafruto", ["floresta"], "incomum",
         "a medium toucan with glossy black feathers, yellow chest, a huge bright beak with fruit-like segments, a small vine with berries wrapped on its leg, proud pose",
         "Planta sementes por onde voa."),
        ("tucanopla", "Tucanopla", ["floresta", "vento"], "rara",
         "a large majestic toucan with wide leaf-patterned wings, black and emerald feathers, an enormous beak glowing with tropical colors, tail feathers shaped like big leaves, soaring pose",
         "Bate as asas e espalha uma chuva de folhas e sementes."),
    ]),
    ("floresta", "louva-a-deus", [
        ("mantifolha", "Mantífolha", ["floresta"], "rara",
         "an elegant praying mantis creature in bright leaf green, forearms shaped like leaf blades, body with leaf vein patterns, triangular head with big calm eyes, poised fighting stance",
         "Rara: uma folha que se move. Corta como lâmina. Não evolui."),
    ]),
    # ---------------------------------------------------------------- NEVE
    ("neve", "coruja-das-neves", [
        ("corujito", "Corujito", ["neve"], "comum",
         "a fluffy round baby snowy owl, white with tiny light-blue speckles, big round golden eyes, a tiny ice crystal on its forehead, stubby wings",
         "Bola de penas que pia e faz cair neve fininha."),
        ("plumagelo", "Plumagelo", ["neve"], "incomum",
         "a medium snowy owl with white feathers tipped in icy blue, frosty eyebrows, wings with crystal-like primary feathers, calm watchful stance",
         "Vigia as noites de inverno sem fazer um ruído."),
        ("corujaurora", "Corujaurora", ["neve", "vento"], "rara",
         "a large majestic snowy owl with wide wings whose feather tips shimmer like an aurora (teal, violet), an ice crown of three crystals, piercing golden eyes",
         "Quando abre as asas, o céu noturno ganha uma aurora."),
    ]),
    ("neve", "lebre-ártica", [
        ("lebrisco", "Lebrisco", ["neve"], "comum",
         "a tiny white arctic hare kit with long ears tipped in pale blue, huge fluffy feet like snowshoes, a frosty cheek blush, bouncy pose",
         "Salta tão leve que não deixa pegadas na neve."),
        ("lebrigeada", "Lebrigeada", ["neve"], "incomum",
         "a medium white hare with long ears, ice-blue markings like frost on the legs, oversized snowshoe feet, a scarf-like ring of snow around the neck, ready to sprint",
         "A geada se forma onde ela pisa."),
        ("lebrevasta", "Lebrevasta", ["neve"], "rara",
         "a large powerful snow hare with thick white fur, long ears with icicle tips, huge armored ice boots on the feet, crystal markings on the chest, determined face",
         "Um chute dela abre fendas em geleiras."),
    ]),
    ("neve", "morsa", [
        ("morselido", "Morsélido", ["neve", "agua"], "rara",
         "a big round walrus creature with pale gray-blue skin, two long ice tusks, bushy white whiskers, flippers with frost bracelets, sitting proudly",
         "Rara: dorme sobre icebergs e quebra o gelo com as presas. Não evolui."),
    ]),
    # ---------------------------------------------------------------- PÂNTANO
    ("pantano", "sapo-cururu", [
        ("cururinho", "Cururinho", ["pantano"], "comum",
         "a small chubby toad with olive-brown bumpy skin drawn as a few simple round warts, big golden eyes, wide happy mouth, a mud bubble on its back",
         "Coaxa bolhas de lama quando está contente."),
        ("cururao", "Cururão", ["pantano"], "incomum",
         "a medium round toad with dark olive skin, glowing green spots on the back, puffed cheeks, a lily pad hat, sturdy legs",
         "As manchas verdes brilham nas noites de chuva."),
        ("cururei", "Cururei", ["pantano", "agua"], "rara",
         "a huge regal toad sitting like a king on a throne pose, mossy green crown made of lily pads and a flower, swamp-green skin with golden spots, wise sleepy eyes",
         "O rei do brejo; ao coaxar, a chuva vem."),
    ]),
    ("pantano", "sucuri", [
        ("sucurilo", "Sucurilo", ["pantano"], "comum",
         "a small cute snake hatchling with olive-green scales and big dark oval spots, coiled in an S shape, round head, curious big eyes",
         "Filhote de sucuri que se enrola nos galhos do mangue."),
        ("sucurana", "Sucurana", ["pantano"], "incomum",
         "a medium thick snake with olive scales and black oval spots, coiled ready to strike, swamp water dripping as two simple drops, focused eyes",
         "Some na água escura e reaparece onde ninguém espera."),
        ("sucuriao", "Sucurião", ["pantano"], "rara",
         "a giant coiled anaconda with dark olive scales, a mossy hood-like frill around the head, glowing yellow eyes, a crown of mangrove roots, intimidating but noble",
         "A lenda do pântano; seu abraço é inescapável."),
    ]),
    ("pantano", "libélula", [
        ("libelodo", "Libelodo", ["pantano", "vento"], "rara",
         "a slender dragonfly creature with four long translucent wings with swamp-green veins, iridescent teal body, big round compound eyes drawn simply, hovering",
         "Rara: voa sobre o brejo mais rápido que o olho vê. Não evolui."),
    ]),
    # ---------------------------------------------------------------- VENTO
    ("vento", "beija-flor", [
        ("colibrisa", "Colibrisa", ["vento"], "comum",
         "a tiny hummingbird chick, round body, iridescent teal and violet feathers, very long thin beak, small blurred wings drawn as two simple arcs, cheerful",
         "Bate as asas tão rápido que assobia."),
        ("beijavento", "Beijavento", ["vento"], "incomum",
         "a medium hummingbird with emerald and sky-blue feathers, long sharp beak, wings trailing two small wind swirls, forked tail, agile pose",
         "Deixa pequenos redemoinhos por onde passa."),
        ("colibrelio", "Colibrélio", ["vento", "fogo"], "rara",
         "a large radiant hummingbird with sunset-colored feathers (gold, orange, violet), long glowing beak like a needle of light, a long double tail streamer, wings with a sun-like sheen",
         "Dizem que carrega o primeiro raio de sol de cada manhã."),
    ]),
    ("vento", "morcego", [
        ("morceguim", "Morceguim", ["vento"], "comum",
         "a small round fruit bat pup with dark purple fur, huge ears, tiny fangs, wings wrapped like a cape, sleepy cute face",
         "Dorme de cabeça para baixo e acorda com a brisa da noite."),
        ("morcegal", "Morcegal", ["vento"], "incomum",
         "a medium bat with purple-gray fur, big ears with sound-wave rings, wide membranous wings, a cream chest tuft, alert pose",
         "Enxerga com o som; seus gritos cortam o ar."),
        ("noctivento", "Noctivento", ["vento", "pantano"], "rara",
         "a large night bat lord with deep indigo fur, huge wings with star-like freckles, tall ears, a crescent moon mark on the forehead, glowing pale eyes",
         "Comanda os ventos da madrugada."),
    ]),
    ("vento", "esquilo-voador", [
        ("planarisco", "Planarisco", ["vento"], "rara",
         "a flying squirrel creature gliding with a wide skin membrane like a kite, fluffy tail like a rudder, sky-blue and cream fur, goggles-like eye rings, joyful",
         "Raro: plana de montanha em montanha sem bater asas. Não evolui."),
    ]),
    # ---------------------------------------------------------------- PEDRA
    ("pedra", "jabuti", [
        ("jabutito", "Jabutito", ["pedra"], "comum",
         "a small baby tortoise with a high-domed shell made of simple rock tiles, yellow-orange spots on the legs, small pebble on top of the shell, sleepy smile",
         "Carrega uma pedrinha da sorte no casco."),
        ("jabutanha", "Jabutanha", ["pedra"], "incomum",
         "a medium tortoise with a shell shaped like a small rocky hill with ridges, orange-spotted legs, a strong beak, steady determined face",
         "Seu casco é tão firme que serve de ponte."),
        ("jabutita", "Jabutitã", ["pedra", "floresta"], "rara",
         "a giant ancient tortoise whose shell is a mountain with a small tree and moss on top, cliff-like plates, thick pillar legs with orange spots, wise old eyes",
         "Uma montanha que anda; vive mais que os reinos."),
    ]),
    ("pedra", "tamanduá-bandeira", [
        ("tamanduri", "Tamanduri", ["pedra"], "comum",
         "a small anteater pup with gray-brown fur and the black-and-white diagonal band, long snout, big bushy tail, small rock-hard claws",
         "Fareja minérios escondidos no chão."),
        ("tamandureza", "Tamandureza", ["pedra"], "incomum",
         "a medium anteater with a long snout, diagonal black band, stone plates on the forearms, huge digging claws like pickaxes, bushy tail",
         "Cava túneis em rocha sólida com as garras."),
        ("tamandurocha", "Tamandurocha", ["pedra"], "rara",
         "a large anteater warrior with granite armor along the back like a ridge of rocks, massive crystal claws, long snout, a tail like a banner of stiff fur, proud stance",
         "Os mineiros o seguem: onde ele cava, há Aço Negro."),
    ]),
    ("pedra", "escaravelho", [
        ("escarabrilho", "Escarabrilho", ["pedra", "fogo"], "rara",
         "a sturdy scarab beetle creature with a gemstone shell (deep red and gold), small horn, six short legs, tiny glowing core under the shell edges",
         "Raro: guarda gemas no casco e brilha no escuro das minas. Não evolui."),
    ]),
]

# Lendárias (só depois do nível 50, aparecem em qualquer lugar). Sem evolução.
LENDARIAS = [
    ("jaguaraz", "Jaguaraz", ["fogo", "floresta"], "lendaria", "onça-pintada",
     "a legendary majestic jaguar with golden fur whose rosettes glow like constellations, a mane of soft flames and leaves, green-gold eyes, an aura ring behind its head drawn as one simple circle, powerful regal pose",
     "Lendária: a onça das estrelas, protetora das matas."),
    ("harpionte", "Harpionte", ["vento", "pedra"], "lendaria", "gavião-real (harpia)",
     "a legendary harpy eagle with a huge double crest like a crown, slate-gray and white feathers, wings with stone-like armored edges, massive talons, fierce noble gaze",
     "Lendária: senhora dos picos, seu grito racha montanhas."),
    ("abissalena", "Abissalena", ["agua", "neve"], "lendaria", "baleia-jubarte",
     "a legendary humpback whale floating in the air, deep blue skin with pale icy grooves on the belly, long pectoral fins like wings, small glowing runes along the back, ancient calm eyes",
     "Lendária: canta sob o gelo e acalma os mares."),
]

# Classe DRAGÃO: raros e poderosos, aparecem em TODOS os reinos e podem usar golpes de qualquer
# elemento (vários estilos de ataque). Um filhote único que evolui em 7 ramos, conforme a pedra
# de elemento usada; cada ramo tem uma forma final. Inspirados em lagartos reais.
DRAGAO_FILHOTE = ("dracolim", "Dracolim", ["neutro"], "rara", "lagartos (forma de filhote)",
    "a small baby dragon with a round body, soft pearl-white scales with a faint rainbow sheen on the belly plates, two stubby horns, tiny wings too small to fly, a short tail with a small diamond tip, seven tiny colored gems along its back (red, blue, green, light-blue, olive, sky-blue, brown), big curious eyes",
    "Filhote raro de dragão que surge em qualquer reino. Evolui em 7 formas, conforme a pedra de elemento usada.")
DRAGOES = [
    # (elemento, lagarto real, jovem (id, nome, forma, desc), adulto (id, nome, elementos, forma, desc))
    ("fogo", "dragão-de-komodo",
     ("dracobrasa", "Dracobrasa", "a young heavy-set fire dragon inspired by a komodo dragon, thick red-orange scales, a powerful long neck, flames leaking from the mouth corners, small horned crest, short wings",
      "Jovem dragão de fogo; morde e queima ao mesmo tempo."),
     ("komodrakar", "Komodrakar", ["fogo", "pedra"], "a large mighty fire dragon inspired by a komodo dragon, massive muscular body with ember-red and charcoal armored scales, a molten glowing chest, wide strong wings, curved horns, a heavy tail with rock spikes",
      "Senhor dos vulcões; seu sopro derrete rocha.")),
    ("agua", "iguana-marinha",
     ("dracomare", "Dracomaré", "a young sea dragon inspired by a marine iguana, blue-black scales with teal spines along the back, webbed claws, fin-like small wings, salt-white markings on the head, playful",
      "Jovem dragão do mar; nada contra qualquer correnteza."),
     ("iguanabisso", "Iguanabisso", ["agua", "neve"], "a large elegant sea dragon inspired by a marine iguana, deep blue scales with glowing teal spines, long fin wings like sails, a crest like crashing waves, pearl-white belly, calm powerful gaze",
      "Ergue maremotos com um bater de asas.")),
    ("floresta", "camaleão",
     ("dracofolha", "Dracofolha", "a young forest dragon inspired by a chameleon, leaf-green scales that shift to yellow on the belly, a curled tail, swiveling round eyes, a small leaf crest, gripping feet",
      "Jovem dragão que se camufla entre as folhas."),
     ("camalaurel", "Camaláurel", ["floresta", "vento"], "a large graceful forest dragon inspired by a chameleon, emerald scales with flowing color stripes, a crown of leaves and flowers, broad leaf-membrane wings, a long curled vine-like tail, wise swiveling eyes",
      "Muda de cor para se fundir à mata; ninguém o vê chegar.")),
    ("neve", "diabo-espinhoso (lagarto)",
     ("dracogeada", "Dracogeada", "a young ice dragon inspired by a thorny devil lizard, pale blue body covered with small ice-crystal spikes, a little horned head, short crystal wings, frosty breath puff",
      "Jovem dragão de gelo coberto de espinhos de cristal."),
     ("espinevasto", "Espinevasto", ["neve", "pedra"], "a large fearsome ice dragon inspired by a thorny devil lizard, body covered with big translucent ice spikes, frost-white and glacier-blue scales, jagged crystal wings, a crown of icicles",
      "Onde pousa, o chão congela por dias.")),
    ("pantano", "basilisco (lagarto)",
     ("dracolodo", "Dracolodo", "a young swamp dragon inspired by a basilisk lizard, olive-green scales, a tall sail crest on the head and back, long toes for running on water, mud drip on the tail",
      "Jovem dragão que corre sobre a água do brejo."),
     ("basilodo", "Basilodo", ["pantano", "agua"], "a large swamp dragon inspired by a basilisk lizard, dark olive and teal scales, a huge sail crest along the back like a fin, glowing toxic-green eyes, long webbed toes, mossy wings",
      "Seu olhar paralisa; seu rastro vira pântano.")),
    ("vento", "dragão-voador (lagarto Draco)",
     ("dracoplana", "Dracoplana", "a young wind dragon inspired by a Draco flying lizard, slim sky-blue body, wide rib-supported gliding wings with yellow and orange stripes, a throat flap, light agile pose",
      "Jovem dragão que plana de árvore em árvore."),
     ("dracovendaval", "Dracovendaval", ["vento", "fogo"], "a large swift wind dragon inspired by a Draco flying lizard, sleek blue-white body, enormous striped gliding wings like kites, a long throat fan, trailing wind ribbons from the tail",
      "Atravessa os céus de reino a reino em uma só tarde.")),
    ("pedra", "lagarto-de-gola",
     ("dracorocha", "Dracorocha", "a young rock dragon inspired by a frilled lizard, sandy-brown stone scales, a big frill around the neck made of flat rock plates, stubby horns, sturdy stance",
      "Jovem dragão que abre a gola de pedra para assustar."),
     ("golamonte", "Golamonte", ["pedra", "pantano"], "a massive rock dragon inspired by a frilled lizard, granite-gray armored body with glowing amber cracks, an enormous frill of stone plates like a crown of cliffs, short heavy wings, a tail like a boulder club",
      "Quando abre a gola, a montanha inteira treme.")),
]

# Personagens que ainda faltam (sprites do mapa; alguns com retratos).
PERSONAGENS = [
    ("mascate_moveis", "Mascate de móveis (loja da casa)", True,
     "a cheerful plump traveling merchant in his 50s, curly gray beard, round spectacles, patchwork violet coat with many pockets, a big backpack full of tiny furniture and lamps, a feathered hat"),
    ("curandeira", "Curandeira (centro de cura)", True,
     "a kind woman in her 30s, dark skin, short curly hair with a white flower, soft green healer robes with a white apron, a satchel of herbs and potion vials"),
    ("ferreira", "Ferreira", True,
     "a sturdy female blacksmith in her 40s, short red hair tied back, leather apron over a rust-colored shirt, thick gloves, a small hammer on her belt"),
    ("lojista", "Lojista do mercado", True,
     "a friendly shopkeeper in his 30s, tan skin, neat black mustache, a teal vest over a cream shirt, a ledger book under his arm and a coin pouch"),
    ("alquimista", "Alquimista idoso", False,
     "an old alchemist with a long white braid beard, round goggles on his forehead, purple robes with stained sleeves, a bubbling flask in hand"),
    ("guarda", "Guarda da cidade", False,
     "a city guard with a steel helmet with a blue plume, blue tabard with a golden star emblem over chainmail, a spear and a round shield"),
    ("agricultor", "Agricultor", False,
     "a young farmer with a straw hat, freckles, rolled-up sleeves, brown overalls, carrying a basket of glowing magic vegetables"),
    ("crianca_menino", "Criança (menino)", False,
     "a playful boy around 8 years old, messy brown hair, oversized blue scarf, shorts and boots, holding a wooden toy wand"),
    ("crianca_menina", "Criança (menina)", False,
     "a cheerful girl around 8 years old, two puffy black pigtails, yellow raincoat, red boots, holding a small paper kite"),
    ("idosa", "Idosa da vila", False,
     "a sweet elderly woman with a white bun, shawl with knitted patterns, a cane with a small crystal on top, warm smile"),
    ("aluno_1", "Aluno da escola", False,
     "a teenage student mage, short black hair, apprentice robe in navy with the school crest, a book bag across the chest"),
    ("aluna_1", "Aluna da escola", False,
     "a teenage student mage girl, long auburn hair with a headband, apprentice robe in navy with the school crest, holding a stack of books"),
    ("explorador", "Explorador", False,
     "a rugged explorer in his 30s, wide-brim hat, olive jacket with a map case, rope on the shoulder, a compass on a chain"),
    ("eclipse_elite", "Ordem do Eclipse: mago de elite", True,
     "a sinister elite renegade mage in a long black and deep purple coat, a silver half-mask, a dark eclipse sun emblem on the chest, glowing violet runes on the gloves"),
]


def pedido_criatura(nome, elementos, forma, animal, estagio, total):
    els = " and ".join(e.upper() for e in elementos if e != "dragon")
    if "dragon" in elementos:
        els = (els + " " if els else "") + "DRAGON-class (rare, powerful, can use attacks of many elements)"
    evo = ""
    if total > 1:
        if estagio == 1:
            evo = f" This is stage 1 of {total} of an evolution line (the youngest, smallest, cutest form)."
        else:
            evo = (f" This is stage {estagio} of {total} of an evolution line: use the ATTACHED image as the "
                   "previous stage and keep the same colors, markings and face features, but bigger, "
                   "stronger and a little more elaborate, at the same level of detail.")
    return (f"Creature design: {nome}, a {els} type creature inspired by the real {animal}. "
            f"Appearance: {forma}.{evo}\n\n{ESTILO}")


def pedido_personagem_mapa(desc):
    return (
        "Sprite sheet for a 2D top-down fantasy RPG: one ORIGINAL character, " + desc + ". "
        "Drawn as a walking cycle in a grid of 3 columns by 4 rows: row 1 walking down (facing the "
        "viewer), row 2 walking left, row 3 walking right, row 4 walking up (back view); column 1 "
        "standing, columns 2 and 3 the two walking steps. All frames the same size, character centered "
        "in each cell, full body visible, feet on the same baseline, generous empty space between cells. "
        "Chibi proportions (head about one third of the height), readable silhouette. "
        "Plain flat pure green #00FF00 background, no ground, no shadow, no text, no grid lines. "
        "Art style: clean 2D anime/cartoon game art, bold uniform dark outline (#2B1D1A), flat cel "
        "shading with two shadow tones, light from the top left.")


def pedido_personagem_retratos(desc):
    return (
        "Character portrait sheet for a 2D fantasy RPG dialogue box: one ORIGINAL character, " + desc + ". "
        "A grid of 2 columns by 2 rows with the SAME character, head and shoulders, facing slightly to "
        "the left, four expressions: top-left neutral, top-right happy, bottom-left surprised, "
        "bottom-right serious. Same size and framing in all four. Plain flat pure green #00FF00 "
        "background, no text, no grid lines, generous empty space between portraits. "
        "Art style: clean 2D anime game art, bold uniform dark outline (#2B1D1A), flat cel shading "
        "with two shadow tones, light from the top left.")


def montar():
    secoes = []   # (id, titulo, subtitulo, cor, itens)
    ficha = {}
    cores = {"fogo": "#C7432B", "agua": "#1C8AA3", "floresta": "#3B7A3A", "neve": "#4F75AA",
             "pantano": "#56693A", "vento": "#3F7FC4", "pedra": "#7A5F50"}
    nomes_el = {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "neve": "Neve",
                "pantano": "Pântano", "vento": "Vento", "pedra": "Pedra"}
    por_el = {}
    for el, animal, estagios in LINHAS:
        por_el.setdefault(el, []).append((animal, estagios))
    for el in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
        itens = []
        for animal, estagios in por_el[el]:
            total = len(estagios)
            for i, (id_, nome, els, rar, forma, desc) in enumerate(estagios, 1):
                titulo = f"{nome} ({'/'.join(nomes_el[e] for e in els)})"
                linha = " → ".join(s[1] for s in estagios) if total > 1 else "sem evolução"
                nota = f"Inspirado em: {animal}. Linha: {linha}. {desc}"
                if i > 1:
                    nota += f" **Anexe a imagem de {estagios[i - 2][1]}** antes de enviar."
                itens.append({"id": id_, "titulo": titulo, "nota": nota, "arquivo": f"{id_}.png",
                              "comando": f"misticos sprite imagem.png {id_}",
                              "prompt": pedido_criatura(nome, els, forma, animal, i, total)})
                ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": animal,
                              "descricao": desc, "estagio": i, "linha": [s[0] for s in estagios]}
                if i < total:
                    ficha[id_]["evolui_para"] = estagios[i][0]
        secoes.append((el, nomes_el[el], f"{len(itens)} criaturas", cores[el], itens))
    itens = []
    for id_, nome, els, rar, animal, forma, desc in LENDARIAS:
        itens.append({"id": id_, "titulo": f"{nome} ({'/'.join(nomes_el[e] for e in els)})",
                      "nota": f"Inspirado em: {animal}. {desc}", "arquivo": f"{id_}.png",
                      "comando": f"misticos sprite imagem.png {id_}",
                      "prompt": pedido_criatura(nome, els, forma, animal, 1, 1)})
        ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": animal,
                      "descricao": desc, "estagio": 1, "linha": [id_], "nivel_minimo_jogador": 50}
    secoes.append(("lendarias", "Lendárias", "3 criaturas (só depois do nível 50)", "#B8860B", itens))
    itens = []
    fid, fnome, fels, frar, fanimal, fforma, fdesc = DRAGAO_FILHOTE
    itens.append({"id": fid, "titulo": f"{fnome} (filhote de dragão)", "nota": f"Inspirado em: {fanimal}. {fdesc}",
                  "arquivo": f"{fid}.png", "comando": f"misticos sprite imagem.png {fid}",
                  "prompt": pedido_criatura(fnome, ["dragon"], fforma, "lizards", 1, 3)})
    ramos = {}
    for el, lagarto, (jid, jnome, jforma, jdesc), (aid, anome, aels, aforma, adesc) in DRAGOES:
        itens.append({"id": jid, "titulo": f"{jnome} ({nomes_el[el]}/Dragão)",
                      "nota": f"Inspirado em: {lagarto}. Ramo de {nomes_el[el]}: Dracolim → {jnome} → {anome}. {jdesc} **Anexe a imagem do Dracolim** antes de enviar.",
                      "arquivo": f"{jid}.png", "comando": f"misticos sprite imagem.png {jid}",
                      "prompt": pedido_criatura(jnome, [el, "dragon"], jforma, lagarto, 2, 3)})
        itens.append({"id": aid, "titulo": f"{anome} ({'/'.join(nomes_el[x] for x in aels)}/Dragão)",
                      "nota": f"Inspirado em: {lagarto}. Forma final do ramo de {nomes_el[el]}. {adesc} **Anexe a imagem do {jnome}** antes de enviar.",
                      "arquivo": f"{aid}.png", "comando": f"misticos sprite imagem.png {aid}",
                      "prompt": pedido_criatura(anome, aels + ["dragon"], aforma, lagarto, 3, 3)})
        ramos[el] = jid
        base = {"classe": "dragao", "aparece_em": "todos os reinos", "golpes_de": "qualquer elemento"}
        ficha[jid] = dict(base, nome=jnome, elementos=[el], raridade="rara", inspiracao=lagarto, descricao=jdesc,
                          estagio=2, linha=["dracolim", jid, aid], evolui_para=aid)
        ficha[aid] = dict(base, nome=anome, elementos=aels, raridade="epica", inspiracao=lagarto, descricao=adesc,
                          estagio=3, linha=["dracolim", jid, aid])
    ficha[fid] = {"nome": fnome, "elementos": [], "raridade": "rara", "inspiracao": fanimal, "descricao": fdesc,
                  "classe": "dragao", "aparece_em": "todos os reinos", "golpes_de": "qualquer elemento",
                  "estagio": 1, "evolui_para_por_pedra": ramos,
                  "_regra": "Raro em qualquer reino. Evolui com a pedra do elemento escolhido (7 ramos). "
                            "Dragões podem aprender golpes de QUALQUER elemento (vários estilos de ataque) "
                            "e têm atributos altos; são raros, não lendários."}
    secoes.append(("dragoes", "Dragões", "15 criaturas: filhote + 7 ramos (classe rara, em todos os reinos)", "#8E2DE2", itens))
    itens = []
    for id_, nome, retratos, desc in PERSONAGENS:
        itens.append({"id": id_ + "_mapa", "titulo": f"{nome}: sprites do mapa",
                      "nota": "Folha 3x4 de caminhada, fundo verde.", "arquivo": f"{id_}.png",
                      "comando": f"misticos personagem mapa-auto imagem.png {id_}",
                      "prompt": pedido_personagem_mapa(desc)})
        if retratos:
            itens.append({"id": id_ + "_ret", "titulo": f"{nome}: retratos",
                          "nota": "4 expressões (neutro, feliz, surpreso, sério), fundo verde.",
                          "arquivo": f"{id_}_<expressão>.png",
                          "comando": f"misticos personagem retratos-auto imagem.png {id_} neutro feliz surpreso serio",
                          "prompt": pedido_personagem_retratos(desc)})
    secoes.append(("personagens", "Personagens", f"{len(PERSONAGENS)} moradores e NPCs", "#6B4FA0", itens))
    return secoes, ficha


COMO_USAR = [
    "Abra um chat novo no Gemini para cada linha evolutiva (as 3 formas no mesmo chat ficam mais parecidas entre si).",
    "Cole o pedido do 1º estágio. Para o 2º e o 3º estágio, ANEXE a imagem do estágio anterior antes de colar o pedido.",
    "Confira: fundo liso (branco nas criaturas, verde nos personagens), corpo inteiro, contorno escuro grosso, cores chapadas, nada de cenário.",
    "Se sair realista ou detalhado demais, peça: \"refaça mais simples, com cel shading chapado, contorno grosso e fundo branco liso\".",
    "Baixe a imagem original (não tire print) e salve com o nome do arquivo indicado.",
    "No PC, na pasta do projeto, rode o comando indicado em cada pedido e depois: misticos importar.",
    "Para as criaturas entrarem no jogo, peça ao Claude do PC: \"coloque as espécies de docs/arte/novas-especies.json em data/especies.json, com golpes, evolução e onde aparecem\".",
]


def gerar_md(secoes):
    out = ["# Novas espécies e personagens: pedidos para o Gemini", "",
           "Gerado por `ferramentas/gerar_pedidos_gemini.py`. Criaturas ORIGINAIS inspiradas na fauna real "
           "(principalmente brasileira), no mesmo estilo das 22 que já estão no jogo.", "", "## Como usar", ""]
    out += [f"{i}. {t}" for i, t in enumerate(COMO_USAR, 1)] + [""]
    for _id, nome, sub, _cor, itens in secoes:
        out += [f"## {nome} ({sub})", ""]
        for it in itens:
            out += [f"### {it['titulo']}", "", it["nota"], "",
                    f"Arquivo: `{it['arquivo']}` → `{it['comando']}`", "", "```", it["prompt"], "```", ""]
    open(os.path.join(SAIDA, "novas-especies-e-npcs-gemini.md"), "w", encoding="utf-8").write("\n".join(out))


def gerar_html(secoes):
    e = html.escape
    abas, paineis = [], []
    total = sum(len(s[4]) for s in secoes)
    for k, (id_, nome, sub, cor, itens) in enumerate(secoes):
        abas.append(f'<button class="aba{" ativa" if k == 0 else ""}" data-alvo="{id_}" style="--c:{cor}">{e(nome)} '
                    f'<span class="cont" data-sec="{id_}">0/{len(itens)}</span></button>')
        cards = []
        for it in itens:
            cards.append(
                f'<article class="card" data-id="{e(it["id"])}" data-sec="{id_}">'
                f'<header><h3>{e(it["titulo"])}</h3>'
                f'<label class="feito"><input type="checkbox"> Feito</label></header>'
                f'<p class="nota">{e(it["nota"]).replace("**", "")}</p>'
                f'<p class="arq">Arquivo <code>{e(it["arquivo"])}</code> · comando <code>{e(it["comando"])}</code></p>'
                f'<pre>{e(it["prompt"])}</pre>'
                f'<button class="copiar">Copiar pedido</button></article>')
        paineis.append(f'<section class="painel{" ativo" if k == 0 else ""}" id="{id_}" style="--c:{cor}">'
                       f'<p class="sub">{e(sub)}</p>{"".join(cards)}</section>')
    passos = "".join(f"<li>{e(t)}</li>" for t in COMO_USAR)
    return f"""<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Novas espécies e personagens: pedidos para o Gemini</title>
<meta name="claude:search" content="Lista de pedidos de arte para gerar no Gemini: novas criaturas inspiradas na fauna real, lendárias, uma classe de dragões e personagens do jogo. Cada pedido tem botão de copiar, caixa de feito e barra de progresso, separados em abas por elemento.">
<style>
:root{{--fundo:#16131f;--cartao:#221d30;--texto:#eee8ff;--suave:#b7add0;--ouro:#f2c14e}}
*{{box-sizing:border-box}}
body{{margin:0;font-family:system-ui,-apple-system,"Segoe UI",sans-serif;background:var(--fundo);color:var(--texto);line-height:1.5}}
header.topo{{padding:24px 20px 8px;max-width:1100px;margin:auto}}
h1{{margin:0 0 4px;font-size:1.6rem}}
.topo p{{margin:0;color:var(--suave)}}
.barra{{height:8px;background:#2f2842;border-radius:8px;margin:14px 0 4px;overflow:hidden}}
.barra div{{height:100%;width:0;background:var(--ouro);transition:width .3s}}
details{{max-width:1100px;margin:8px auto;padding:0 20px}}
details summary{{cursor:pointer;color:var(--ouro);font-weight:600}}
nav{{position:sticky;top:0;background:var(--fundo);display:flex;gap:6px;flex-wrap:wrap;padding:10px 20px;max-width:1100px;margin:auto;z-index:2}}
.aba{{border:1px solid var(--c);background:transparent;color:var(--texto);padding:6px 12px;border-radius:999px;cursor:pointer;font-size:.9rem}}
.aba.ativa{{background:var(--c)}}
.cont{{opacity:.8;font-size:.8rem}}
main{{max-width:1100px;margin:auto;padding:0 20px 60px}}
.painel{{display:none}} .painel.ativo{{display:block}}
.sub{{color:var(--suave)}}
.card{{background:var(--cartao);border-left:4px solid var(--c);border-radius:10px;padding:14px 16px;margin:12px 0}}
.card.ok{{opacity:.55}}
.card header{{display:flex;justify-content:space-between;align-items:center;gap:10px}}
.card h3{{margin:0;font-size:1.05rem}}
.nota{{margin:6px 0;color:var(--suave)}}
.arq{{margin:6px 0;font-size:.85rem;color:var(--suave)}}
code{{background:#2f2842;padding:1px 5px;border-radius:4px;color:var(--texto)}}
pre{{white-space:pre-wrap;background:#120f1a;border-radius:8px;padding:10px;font-size:.82rem;max-height:180px;overflow:auto;margin:8px 0}}
.copiar{{background:var(--ouro);color:#1a1405;border:0;border-radius:8px;padding:8px 14px;font-weight:700;cursor:pointer}}
.copiar.feito{{background:#6fe39a}}
.feito{{font-size:.85rem;color:var(--suave);white-space:nowrap}}
</style></head><body>
<header class="topo"><h1>Novas espécies e personagens para o Gemini</h1>
<p>Criaturas originais inspiradas na fauna real e os personagens que faltam, no estilo do jogo. {total} pedidos.</p>
<div class="barra"><div id="prog"></div></div><p id="prog-txt" class="sub"></p></header>
<details open><summary>Como usar</summary><ol>{passos}</ol></details>
<nav>{"".join(abas)}</nav>
<main>{"".join(paineis)}</main>
<script>
const CH='pedidos-gemini-feitos';
let feitos={{}};try{{feitos=JSON.parse(localStorage.getItem(CH)||'{{}}')}}catch(e){{}}
function salvar(){{try{{localStorage.setItem(CH,JSON.stringify(feitos))}}catch(e){{}}}}
function atualizar(){{const cs=[...document.querySelectorAll('.card')];let n=0;const por={{}};
cs.forEach(c=>{{const ok=!!feitos[c.dataset.id];c.classList.toggle('ok',ok);c.querySelector('input').checked=ok;
por[c.dataset.sec]=por[c.dataset.sec]||[0,0];por[c.dataset.sec][1]++;if(ok){{n++;por[c.dataset.sec][0]++}}}});
document.querySelectorAll('.cont').forEach(s=>{{const p=por[s.dataset.sec]||[0,0];s.textContent=p[0]+'/'+p[1]}});
document.getElementById('prog').style.width=(100*n/cs.length)+'%';
document.getElementById('prog-txt').textContent=n+' de '+cs.length+' pedidos feitos'}}
document.querySelectorAll('.aba').forEach(b=>b.onclick=()=>{{document.querySelectorAll('.aba').forEach(x=>x.classList.remove('ativa'));
document.querySelectorAll('.painel').forEach(x=>x.classList.remove('ativo'));b.classList.add('ativa');
document.getElementById(b.dataset.alvo).classList.add('ativo');window.scrollTo({{top:0}})}});
document.querySelectorAll('.card').forEach(c=>{{c.querySelector('input').onchange=e=>{{feitos[c.dataset.id]=e.target.checked;salvar();atualizar()}};
const b=c.querySelector('.copiar');b.onclick=async()=>{{const t=c.querySelector('pre').textContent;
try{{await navigator.clipboard.writeText(t)}}catch(e){{const a=document.createElement('textarea');a.value=t;document.body.appendChild(a);a.select();document.execCommand('copy');a.remove()}}
b.textContent='Copiado!';b.classList.add('feito');setTimeout(()=>{{b.textContent='Copiar pedido';b.classList.remove('feito')}},1500)}}}});
atualizar();
</script></body></html>"""


def main():
    secoes, ficha = montar()
    gerar_md(secoes)
    open(os.path.join(SAIDA, "novas-especies-e-npcs-gemini.html"), "w", encoding="utf-8").write(gerar_html(secoes))
    json.dump({"_comentario": "Proposta de novas espécies (gerada por ferramentas/gerar_pedidos_gemini.py). "
                              "Falta definir hp/atk/def, golpes e onde aparecem ao entrar em data/especies.json.",
               "especies": ficha}, open(os.path.join(SAIDA, "novas-especies.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    n = sum(len(s[4]) for s in secoes)
    print(f"{n} pedidos, {len(ficha)} espécies novas")


if __name__ == "__main__":
    main()
