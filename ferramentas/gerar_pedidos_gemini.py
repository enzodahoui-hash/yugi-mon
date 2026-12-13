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
    ("fogo", "raposa-do-campo", [
        ("fagulpe", "Fagulpe", ["fogo"], "incomum",
         "a slender fox-like creature with rust-orange fur, a cream chest and muzzle, big pointed ears, two small backswept horns, "
         "a row of small pale spikes along the back, a long fluffy tail with a dark tip, a small glowing ember gem on the forehead",
         "Corre pelos campos secos deixando fagulhas no capim. Evolui para Asavulpe."),
        ("asavulpe", "Asavulpe", ["fogo", "vento"], "rara",
         "a bigger fox-like dragon with rust-orange fur, a thick cream neck ruff, a crown of pale horn spikes, big leathery rust wings "
         "with clawed tips, pale spikes along the back and tail, fluffy tail, ember gem on the forehead, calm proud pose",
         "Forma final (2 formas): voa sobre os campos em chamas sem se queimar."),
    ]),
    ("fogo", "dinossauro", [
        ("rubrinho", "Rubrinho", ["fogo"], "incomum",
         "a chubby baby theropod dinosaur sitting in a cracked egg shell, rust-red skin with dark charcoal back, cream swirl patterns, "
         "two small horns, big brown eyes, a little ember gem on the forehead",
         "Nasce de ovos enterrados em areia quente de vulcão."),
        ("rubrossauro", "Rubrossauro", ["fogo", "pedra"], "rara",
         "a strong theropod dinosaur with rust-red skin, a dark charcoal back, cream wavy stripes on legs and tail, two short horns, "
         "short clawed arms, powerful legs, long tail, the first small dark rock plates starting along the spine with tiny ember tips, standing ready to charge",
         "Caçador dos desertos de cinza; sua mordida quebra rocha."),
        ("rubroclavo", "Rubroclavo", ["fogo", "pedra"], "epica",
         "a large armored theropod dinosaur with rust-red skin and cream wavy stripes, a thick charcoal rock shell on the back with small flames, "
         "three pale horns on the snout and brow, a heavy rock club at the tail tip burning with fire, powerful clawed legs, fierce stance",
         "Forma final: a clava de rocha em brasa da cauda derruba muralhas."),
    ]),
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
         "a white arctic hare with long ears, a thick scarf of frost and ice around the neck, ice-blue crystal patterns on the legs, small ice ski under one front paw, alert pose",
         "Desliza na neve sobre um esqui de gelo que ela mesma forma."),
        ("lebrevasta", "Lebrevasta", ["neve"], "rara",
         "a large powerful snow hare with thick white fur, long ears with icicle tips, huge armored ice boots on the feet, crystal markings on the chest, determined face",
         "Um chute dela abre fendas em geleiras. Forma final: mesmo poder das linhas de 3 formas."),
    ]),
    ("neve", "morsa", [
        ("morselido", "Morsélido", ["neve", "agua"], "rara",
         "a big round walrus creature with pale gray-blue skin, two long ice tusks, bushy white whiskers, flippers with frost bracelets, sitting proudly",
         "Dorme sobre icebergs e quebra o gelo com as presas."),
        ("morsaglacio", "Morságlacio", ["neve", "agua"], "rara",
         "a huge muscular walrus with gray-blue skin covered in snowflake patterns, enormous glowing ice tusks, frosty whiskers with ice crystals, big ice bracelets on the flippers, stern face",
         "Forma final: um mergulho dele congela a superfície do mar. Mesmo poder das linhas de 3 formas."),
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
         "a large radiant hummingbird keeping the emerald-green back and sky-blue chest of the previous stage, now with golden sunrise tips on the wing and tail feathers, a small flame-shaped crest, a long beak with a glowing golden tip, a long double tail streamer",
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
         "Raro: plana de montanha em montanha sem bater asas. Evolui para Vendarisco."),
        ("vendarisco", "Vendarisco", ["vento"], "rara",
         "a big muscular flying squirrel with huge gliding membranes covered in blue swirl patterns, sky-blue and cream fur, fierce eyes, wind wrapped around its body",
         "Forma final (2 formas): planando, vira um vendaval vivo. Mesmo poder final de uma linha de 3 formas."),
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
    ("heptarion", "Heptárion", ["neutro", "dragon"], "lendaria", None,
     "a colossal legendary dragon whose long body is divided in seven armored segments, each one a different element "
     "(ember-red fire, deep-blue water, leaf-green forest, ice-white snow, moss-olive swamp, sky-blue wind, granite-gray stone), "
     "a crown of seven horns each tipped with its element color, two pairs of huge wings (one pair of flame, one pair of ice crystal), "
     "a long tail ending in a stone blade, golden eyes, a single simple halo ring of seven colored dots behind its head, "
     "imposing rearing pose with open jaws",
     "Lendária suprema: o primeiro dragão, de quando os sete reinos eram um só. Usa golpes dos 7 elementos."),
    ("invictor", "Invictor", ["pedra", "fogo", "fighter"], "lendaria", None,
     "a towering legendary martial-arts titan with two massive arms wearing huge magma-and-granite gauntlets, and two extra "
     "floating elemental fists hovering beside its shoulders (one of crystal ice, one of storm cloud), a long tattered cape "
     "fastened by a ring of seven small element stones, glowing white eyes behind a smooth stone face plate, cloth hand wraps, "
     "stone-gray skin with glowing orange cracks, calm unbeatable stance with one fist forward",
     "Lendária lutadora: o campeão invicto das arenas antigas; ninguém o derrubou em mil anos."),
    ("axolunia", "Axolúnia", ["agua", "neve"], "lendaria", "axolote",
     "a legendary large axolotl floating in the air, pearl-white skin with soft lilac shading, six long feathery gills that glow "
     "like moonlight, a crescent moon mark on the forehead, long elegant tail fin with star dots, serene smiling face",
     "Lendária: surge nas noites de lua cheia e regenera tudo que toca."),
    ("tempestauro", "Tempestauro", ["vento", "fogo"], "lendaria", "touro",
     "a legendary storm bull made of muscle and thunderclouds, dark slate-blue body, a mane of storm clouds, huge curved horns "
     "crackling with simple yellow lightning shapes, glowing ember hooves, nose ring of runic gold, charging pose",
     "Lendária: cada passo é um trovão; quando corre, chove no reino inteiro."),
    ("cervarvore", "Cervárvore", ["floresta", "pedra"], "lendaria", "cervo-do-pantanal",
     "a legendary giant deer whose antlers are a whole living tree with small glowing golden fruits, mossy bark-like fur on the "
     "shoulders, stone hooves, a long flowing mane of leaves, calm ancient eyes, regal standing pose",
     "Lendária: as florestas nascem onde ela dorme."),
    ("brumorfo", "Brumorfo", ["pantano", "vento"], "lendaria", "mariposa",
     "a legendary colossal moth made of swamp mist, four wide dusky violet wings with big eye-spots that glow like lanterns, "
     "a fluffy pale collar, feathery antennae, a mist trail under the wings drawn as two simple shapes, mysterious elegant pose",
     "Lendária: guia os perdidos na névoa dos pântanos, ou os perde para sempre."),
]

# Classe DRAGÃO: raros e poderosos, aparecem em TODOS os reinos e podem usar golpes de qualquer
# elemento (vários estilos de ataque). 8 linhas originais, cada uma com um "papel" diferente
# (referências do dono só para o papel, nunca para o visual) e inspiradas em animais reais.
# 4 linhas têm 3 formas e 4 têm 2 formas: a forma final de TODAS tem o mesmo nível de poder.
DRAGOES = [
    # (papel, animal real, [(id, nome, elementos, raridade, forma, descricao), ...])
    ("dragão gentil e robusto que voa apesar do corpo grande", "capivara", [
        ("capilume", "Capilume", ["agua"], "rara",
         "a small chubby baby dragon inspired by a capybara, round chestnut-brown body, blunt friendly snout, tiny water-lily leaf shaped wings, short stubby tail with a little fin, sleepy happy eyes",
         "Filhote calmo; outros Místicos gostam de dormir encostados nele."),
        ("capidraco", "Capidraco", ["agua"], "rara",
         "a medium dragon inspired by a capybara, sturdy chestnut body with a cream belly, a small water-lily flower on the head, leaf-green wings now able to glide, a fin tail, gentle smile",
         "Plana sobre lagos levando filhotes de outras espécies nas costas."),
        ("capivarao", "Capivarão", ["agua", "vento"], "epica",
         "a big strong gentle dragon inspired by a capybara, massive rounded chestnut body, broad leaf-green wings with water-drop patterns, a crown of lily flowers, small blunt horns, powerful arms, kind wise eyes",
         "Gigante gentil: voa ao redor do mundo resgatando quem se perde no mar."),
    ]),
    ("dragão de várias cabeças que cresce uma cabeça por forma", "moreia", [
        ("moreiel", "Moreiel", ["pantano"], "rara",
         "a small serpent-like baby dragon inspired by a moray eel, one head with a wide toothy grin, yellow-green skin with dark leopard spots, a frilly fin along the back, short stubby legs",
         "Esconde-se em tocas de lama e morde tudo que se mexe."),
        ("bimoreia", "Bimoréia", ["pantano"], "rara",
         "a medium two-headed dragon inspired by a moray eel, one body with two long eel necks and heads, yellow-green spotted skin, frilly back fins, small muddy wings",
         "As duas cabeças discutem o tempo todo, mas atacam juntas."),
        ("trimoreal", "Trimoreal", ["pantano", "agua"], "epica",
         "a large three-headed dragon inspired by a moray eel, a central main head and two eel heads at the ends of long arms, yellow-green skin with dark spots, wide ribbon-like fin wings, glowing green eyes",
         "Três cabeças, três vontades: domina os pântanos mais profundos."),
    ]),
    ("dragão planador fantasmagórico que lança filhotes como projéteis", "arraia-manta", [
        ("arraibo", "Arraibo", ["vento"], "rara",
         "a small floating baby dragon inspired by a manta ray, flat diamond-shaped body, deep indigo back with a white belly, two small cephalic horns, a thin tail, translucent wing edges, big shy eyes",
         "Flutua como uma folha e some quando alguém olha direto para ele."),
        ("arraivento", "Arraivento", ["vento"], "rara",
         "a medium gliding dragon inspired by a manta ray, wide indigo wings with tiny white star spots, translucent misty wing tips, a long whip tail, small horns, calm floating pose",
         "Cuida de um Arraibo nas costas e o protege como um irmão."),
        ("mantarau", "Mantaráu", ["vento", "pantano"], "epica",
         "a large ghostly gliding dragon inspired by a manta ray, huge indigo wings fading into mist at the edges, a starry white spotted pattern, two baby manta dragons resting in grooves on its back ready to be launched, long tail, sharp elegant horns",
         "Lança os filhotes que carrega como flechas de vento; eles voltam sozinhos."),
    ]),
    ("dragão terrestre veloz como um jato, nada pela terra", "tubarão-martelo", [
        ("martelim", "Martelim", ["pedra"], "rara",
         "a small baby land-dragon inspired by a hammerhead shark, a wide hammer-shaped head with eyes on the sides, sand-ochre body with granite-gray plates, a dorsal fin, stubby legs with digging claws",
         "Cava túneis tão rápido que deixa trilhas de areia no ar."),
        ("martelaco", "Martelaço", ["pedra"], "rara",
         "a medium land-dragon inspired by a hammerhead shark, sand-ochre body with granite armor plates, a larger hammer head, fin-shaped arms with sharp edges, a tall dorsal fin, strong digging legs",
         "Atravessa montanhas por dentro, como se fossem água."),
        ("martelorroc", "Martelorroc", ["pedra", "vento"], "epica",
         "a large fierce land-dragon inspired by a hammerhead shark, aerodynamic sand-ochre and granite body, a huge hammer head, blade-like fin wings on the arms for jet speed, a sharp tall dorsal fin, dust trailing behind",
         "Corre mais rápido que o som; o estrondo chega depois dele."),
    ]),
    ("dragão bruto de rocha, cheio de espinhos e muito resistente", "jacaré-açu", [
        ("jacarubro", "Jacarubro", ["fogo"], "rara",
         "a sturdy young dragon inspired by a black caiman, thick black armored scales with ember-orange cracks, a broad toothy snout, rows of rocky back spikes, short powerful legs, small stony wings",
         "Dorme dentro de lava resfriada e acorda de mau humor."),
        ("jacarirrei", "Jacarirrei", ["fogo", "pedra"], "epica",
         "a large brutal dragon inspired by a black caiman, massive black armor with glowing ember cracks, a crown of volcanic rock spikes, heavy clawed arms, thick spiked tail like a club, short strong rocky wings",
         "Rei dos rios de lava: suas escamas param qualquer golpe."),
    ]),
    ("dragão blindado de metal, alto como uma torre", "pangolim", [
        ("pangolito", "Pangolito", ["pedra"], "rara",
         "a small dragon inspired by a pangolin, overlapping polished bronze-copper scales, a long narrow snout, can curl into a ball, big digging claws, a tail covered in plates",
         "Enrola-se como uma bola de metal e rola ladeira abaixo de propósito."),
        ("pangolaco", "Pangolaço", ["pedra", "neve"], "epica",
         "a tall armored dragon standing upright like a tower, inspired by a pangolin, overlapping bronze-copper metallic scales with frosty silver edges, long powerful arms with huge claws, a tall plated crest, a thick plated tail",
         "Sua blindagem é tão fria e dura que rachaduras se fecham sozinhas."),
    ]),
    ("dragão alado clássico de chamas coloridas", "urubu-rei", [
        ("urubraso", "Urubraso", ["fogo"], "rara",
         "a young winged dragon inspired by a king vulture, white and black body, a bare head with bright orange and red patterns, a ring of dark feathers around the neck, small feathered wings, violet flame on the tail tip",
         "Pousa nos vulcões e brinca com as fagulhas violetas."),
        ("urubrasal", "Urubrasal", ["fogo", "vento"], "epica",
         "a large majestic winged dragon inspired by a king vulture, white and black scaled body, a fierce head with bright orange and red patterns, a mane of black feathers on the neck, huge wings edged with violet flames, violet fire breath",
         "Suas chamas violetas são mais quentes que qualquer fogo comum."),
    ]),
    ("lagarto ancestral corredor, guardião antigo", "teiú", [
        ("teiuzim", "Teiuzim", ["floresta"], "rara",
         "a young agile dragon inspired by a tegu lizard, black and white banded scales, a small green feathered crest on the head, a long thin tail, standing on two legs ready to sprint",
         "Corre tão rápido entre as árvores que parece um borrão."),
        ("teiurax", "Teiúrax", ["floresta", "vento"], "epica",
         "a large ancient dragon inspired by a tegu lizard, black and white banded armored scales, a tall crown of long green feathers flowing back like a mane, strong running legs, a long whip tail, small ancient runes glowing on the shoulders",
         "Guardião antigo das matas: carrega viajantes em corridas pelo mundo."),
    ]),
]

# Classe LUTADOR: criaturas imaginárias (não precisam ser bichos reais), artistas marciais com luvas,
# faixas nas mãos, caneleiras, cinturões. Golpes físicos muito fortes. Visual 100% original.
LUTADORES = [
    # (estilo, [(id, nome, elementos, raridade, forma, descricao), ...])
    ("boxeador de magma", [
        ("socalim", "Socalim", ["fogo"], "incomum",
         "a small round imp made of cooled black lava rock with glowing orange cracks, oversized puffy boxing gloves made of red-hot magma, "
         "a tiny flame tuft on the head, big determined eyes, bouncing on its feet ready to punch",
         "Treina socando pedras de vulcão até virarem cascalho."),
        ("socabrasa", "Socabrasa", ["fogo"], "rara",
         "a medium muscular lava-rock fighter with glowing cracks, heavy magma boxing gloves, a short flame mohawk, a cloth belt with an ember knot, "
         "guard stance with fists raised",
         "Cada soco solta uma rajada de faíscas."),
        ("vulcassoco", "Vulcassoco", ["fogo", "pedra"], "epica",
         "a big powerful lava-rock champion fighter, broad shoulders with small volcano-shaped pauldrons that puff smoke, giant magma gauntlets, "
         "a flame mane, a wide belt with a golden ember buckle, battle-ready stance",
         "Seus golpes abrem crateras no chão da arena."),
    ]),
    ("lutador de pedra (agarrão e força)", [
        ("pedrunho", "Pedrunho", ["pedra"], "incomum",
         "a small cheerful stone golem kid with a round pebble body, fists wrapped in white cloth tape, a little moss tuft on top, chunky legs, "
         "flexing one tiny arm",
         "Desafia qualquer um para uma queda de braço."),
        ("rochamurro", "Rochamurro", ["pedra"], "rara",
         "a medium stone golem fighter with blocky granite muscles, cloth-taped fists, a rope belt, moss patches on the shoulders, "
         "cracked knuckles, confident grin",
         "Ergue rochas do tamanho de casas só para treinar."),
        ("titamurro", "Titamurro", ["pedra", "neve"], "epica",
         "a huge stone titan wrestler with massive granite arms, frost-covered shoulder boulders, thick cloth hand wraps, a heavy rune-carved stone belt, "
         "small glowing blue eyes, grappling stance with open arms",
         "Agarra o oponente e não solta: a pedra do seu braço congela tudo."),
    ]),
    ("lutador de chutes giratórios das águas", [
        ("gingota", "Gingota", ["agua"], "incomum",
         "a small living water-drop creature with a translucent blue body, a white headband with two long tails, little wrapped feet, "
         "a playful kicking pose on one leg",
         "Gira o tempo todo como se dançasse uma luta."),
        ("maregolpe", "Marégolpe", ["agua", "vento"], "epica",
         "a tall agile water fighter with a flowing translucent blue body, long legs with coral shin guards, a white headband with long flowing tails, "
         "wave-shaped forearm guards, spinning high-kick pose",
         "Seus chutes giratórios viram redemoinhos de água."),
    ]),
    ("monge da floresta (golpes de palma e equilíbrio)", [
        ("galhito", "Galhito", ["floresta"], "incomum",
         "a small round ACORN-shaped creature: a glossy brown acorn body with its textured cap worn like a little hat, one short leaf sprout on top of the cap, "
         "a cream belly, simple round eyes, tiny stubby arms with fists wrapped in green vines, a tiny leaf belt, balancing on one leg in a calm training pose. "
         "NOT a tree-person: no bark face, no wooden humanoid body",
         "Medita no alto dos galhos e cai em pé de qualquer altura."),
        ("carvalhaco", "Carvalhaço", ["floresta", "pedra"], "epica",
         "a tall strong oak monk with bark skin, a leafy crown, a sleeveless robe of woven bark tied with a thick vine cord, vine-wrapped forearms, "
         "mossy stone knuckle guards, open-palm strike stance",
         "Um golpe de palma dele derruba árvores sem quebrar uma folha."),
    ]),
    ("lutador relâmpago de golpes cortantes do gelo", [
        ("pingelo", "Pingelo", ["neve"], "incomum",
         "a small frost spirit fighter shaped like an icicle with a round face, tiny crystal fingerless gloves, a short scarf, "
         "quick bouncing stance with small fists up",
         "Ataca tão rápido que o adversário só sente o frio depois."),
        ("gelochute", "Gelochute", ["neve", "vento"], "epica",
         "a tall sleek frost fighter with a crystalline ice body, sharp ice-blade forearm guards, fingerless crystal gloves, a long scarf flowing in the wind, "
         "flying kick pose with frost trail drawn as one simple shape",
         "Corta o vento com as canelas de gelo; nunca erra um chute."),
    ]),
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


EL_EN = {"fogo": "FIRE", "agua": "WATER", "floresta": "FOREST", "neve": "SNOW", "pantano": "SWAMP",
         "vento": "WIND", "pedra": "STONE", "neutro": "NEUTRAL"}
ANIMAL_EN = {"arraia-manta": "manta ray", "baleia-jubarte": "humpback whale", "beija-flor": "hummingbird",
             "bicho-preguiça": "sloth", "boto-cor-de-rosa": "pink river dolphin", "capivara": "capybara",
             "caranguejo": "crab", "coruja-das-neves": "snowy owl", "escaravelho": "scarab beetle",
             "esquilo-voador": "flying squirrel", "gavião-real (harpia)": "harpy eagle", "jabuti": "red-footed tortoise",
             "jacaré-açu": "black caiman", "lebre-ártica": "arctic hare", "libélula": "dragonfly",
             "lobo-guará": "maned wolf", "louva-a-deus": "praying mantis", "morcego": "bat", "moreia": "moray eel",
             "morsa": "walrus", "onça-pintada": "jaguar", "pangolim": "pangolin", "sapo-cururu": "cane toad",
             "sucuri": "anaconda", "tamanduá-bandeira": "giant anteater", "tatu-bola": "three-banded armadillo",
             "teiú": "tegu lizard", "axolote": "axolotl", "raposa-do-campo": "hoary fox", "dinossauro": "theropod dinosaur", "touro": "bull",
             "cervo-do-pantanal": "marsh deer", "mariposa": "moth", "tubarão-martelo": "hammerhead shark", "tucano": "toucan",
             "urubu-rei": "king vulture", "vagalume": "firefly", "água-viva": "jellyfish"}


SO_MACHO = {"morcego"}  # linhas sem fêmea, por decisão do dono
INSETOS = {"vagalume", "louva-a-deus", "libélula", "escaravelho"}


def pedido_criatura(nome, elementos, forma, animal, estagio, total):
    animal = ANIMAL_EN.get(animal, animal) if animal else None
    els = " and ".join(EL_EN.get(e, e.upper()) for e in elementos if e != "dragon")
    els = " and ".join(EL_EN.get(e, e.upper()) for e in elementos if e not in ("dragon", "fighter"))
    if "dragon" in elementos:
        els = (els + " " if els else "") + "DRAGON-class (rare, powerful, can use attacks of many elements)"
    if "fighter" in elementos:
        els = (els + " " if els else "") + ("FIGHTER-class (martial artist creature that wears fighting gloves, hand wraps "
                                            "or guards; strong physical punches and kicks; must NOT resemble any existing fighting creature)")
    evo = ""
    if total > 1:
        if estagio == 1:
            evo = f" This is stage 1 of {total} of an evolution line (the youngest, smallest, cutest form)."
        else:
            evo = (f" This is stage {estagio} of {total} of an evolution line: use the ATTACHED image as the "
                   "previous stage and keep the same colors, markings and face features, but bigger, "
                   "stronger and a little more elaborate, at the same level of detail.")
    origem = f"inspired by the real {animal}" if animal else "fully imaginative (not based on any real animal)"
    return (f"Creature design: {nome}, a {els} type creature {origem}. "
            f"Appearance: {forma}.{evo}\n\n{ESTILO}")


MARCA_FEMEA = {
    "fogo": "a small golden ember-shaped marking on the forehead",
    "agua": "a small pearl-like round marking on the forehead",
    "floresta": "a small pink flower on the head",
    "neve": "a small snowflake-shaped marking on the forehead",
    "pantano": "a small water-lily bud on the head",
    "vento": "a small curled feather tuft on the head",
    "pedra": "a small pink crystal on the forehead",
}


def pedido_femea(nome, elementos, animal, estagio, nome_ant):
    """Versão fêmea: mesma espécie, com 2-3 diferenças pequenas e iguais em toda a linha."""
    animal = ANIMAL_EN.get(animal, animal) if animal else None
    marca = MARCA_FEMEA.get(elementos[0], "a small decorative marking on the head")
    ref = (f"the ATTACHED male {nome} for species, body shape, size, pose and design"
           + (f", and the ATTACHED female {nome_ant} for her markings" if nome_ant else ""))
    origem = f"a creature inspired by the real {animal}" if animal else "an original imaginative creature"
    return (f"Female version of {nome}, {origem}. Use {ref}. "
            "Keep her clearly the same creature as the male, with only 2-3 small differences: "
            f"slightly lighter and warmer colors, {marca}, and slightly longer eyelashes. "
            "Same 3/4 view turned to the LEFT, full body, plain flat pure WHITE background, no text, "
            "no shadow. Clean cel shading, thick uniform dark outline, same art style as the male. "
            "Must stay an ORIGINAL design.")


def item_femea(id_, titulo, nome, els, animal, estagio, nome_ant):
    anexe = f"o {nome} macho" + (f" e a {nome_ant} fêmea" if nome_ant else "")
    return {"id": id_ + "_femea", "titulo": f"{titulo} · fêmea",
            "nota": f"Versão fêmea. **Anexe {anexe}** em \"+ ingredientes\" antes de enviar. "
                    "Faça primeiro as formas do macho.",
            "arquivo": f"{id_}_femea.png", "comando": f"misticos sprite imagem.png {id_}_femea",
            "prompt": pedido_femea(nome, [e for e in els if e != "dragon"], animal, estagio, nome_ant)}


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
    nomes_el = {"neutro": "Neutro", "fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "neve": "Neve",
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
                if animal not in SO_MACHO:
                    itens.append(item_femea(id_, titulo, nome, els, animal, i,
                                            estagios[i - 2][1] if i > 1 else None))
                ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": animal,
                              "descricao": desc, "estagio": i, "linha": [s[0] for s in estagios]}
                if i < total:
                    ficha[id_]["evolui_para"] = estagios[i][0]
                if animal in SO_MACHO:
                    ficha[id_]["sexo"] = "so_macho"
                if total == 1 and animal in INSETOS:
                    ficha[id_]["classe"] = "inseto"
                    ficha[id_]["_regra"] = ("Inseto sem evolução: status base acima de uma 1ª forma comum para "
                                            "compensar não evoluir, mas abaixo das formas finais fortes, dos dragões "
                                            "e das lendárias. Nunca está entre os mais fortes do jogo.")
        secoes.append((el, nomes_el[el], f"{len({i['id'].replace('_femea', '') for i in itens})} criaturas (macho e fêmea)", cores[el], itens))
    itens = []
    extra = {"dragon": "Dragão", "fighter": "Lutador"}
    for id_, nome, els, rar, animal, forma, desc in LENDARIAS:
        base = [e for e in els if e not in extra]
        rot = "/".join([nomes_el[e] for e in base] + [extra[e] for e in els if e in extra])
        itens.append({"id": id_, "titulo": f"{nome} ({rot})",
                      "nota": (f"Inspirado em: {animal}. " if animal else "Criatura imaginária. ") + desc,
                      "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                      "prompt": pedido_criatura(nome, els, forma, animal, 1, 1)})
        ficha[id_] = {"nome": nome, "elementos": base, "raridade": rar, "inspiracao": animal or "imaginária",
                      "descricao": desc, "estagio": 1, "linha": [id_], "nivel_minimo_jogador": 50}
        if "dragon" in els:
            ficha[id_].update({"classe": "dragao", "golpes_de": "os 7 elementos",
                               "_regra": "Dragão lendário: o Místico mais forte do jogo; golpes dos 7 elementos."})
        if "fighter" in els:
            ficha[id_].update({"classe": "lutador",
                               "_regra": "Lutador lendário: o maior ATK físico do jogo; campeão das arenas."})
    secoes.append(("lendarias", "Lendárias", f"{len(LENDARIAS)} criaturas (só depois do nível 50)", "#B8860B", itens))
    itens = []
    for estilo, formas in LUTADORES:
        ids = [f[0] for f in formas]
        total = len(formas)
        cadeia = " → ".join(f[1] for f in formas)
        for k, (id_, nome, els, rar, forma, desc) in enumerate(formas):
            rot = "/".join(nomes_el[e] for e in els) + "/Lutador"
            anexe = f" **Anexe a imagem do {formas[k - 1][1]}** antes de enviar." if k else ""
            itens.append({"id": id_, "titulo": f"{nome} ({rot})",
                          "nota": f"Criatura imaginária. Estilo: {estilo}. Linha: {cadeia}. {desc}{anexe}",
                          "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                          "prompt": pedido_criatura(nome, els + ["fighter"], forma, None, k + 1, total)})
            itens.append(item_femea(id_, f"{nome} ({rot})", nome, els, None, k + 1,
                                    formas[k - 1][1] if k else None))
            ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": "imaginária",
                          "descricao": desc, "estagio": k + 1, "linha": ids, "classe": "lutador", "estilo": estilo,
                          "_regra": ("Classe lutador: golpes físicos (socos, chutes, agarrões) com ATK e velocidade altos "
                                     "e defesa especial mais baixa. Aparecem nas arenas e escolas de cada reino. "
                                     "Forma final com o mesmo poder de outras formas finais, tenha a linha 2 ou 3 formas.")}
            if k + 1 < total:
                ficha[id_]["evolui_para"] = ids[k + 1]
    n = sum(len(f) for _, f in LUTADORES)
    secoes.append(("lutadores", "Lutadores", f"{n} criaturas: {len(LUTADORES)} linhas de artistas marciais imaginários (macho e fêmea)", "#B03A2E", itens))
    itens = []
    for papel, animal, formas in DRAGOES:
        ids = [f[0] for f in formas]
        total = len(formas)
        cadeia = " → ".join(f[1] for f in formas)
        for k, (id_, nome, els, rar, forma, desc) in enumerate(formas):
            anexe = f" **Anexe a imagem do {formas[k - 1][1]}** antes de enviar." if k else ""
            itens.append({"id": id_, "titulo": f"{nome} ({'/'.join(nomes_el[e] for e in els)}/Dragão)",
                          "nota": f"Inspirado em: {animal}. Papel: {papel}. Linha: {cadeia}. {desc}{anexe}",
                          "arquivo": f"{id_}.png", "comando": f"misticos sprite imagem.png {id_}",
                          "prompt": pedido_criatura(nome, els + ["dragon"], forma, animal, k + 1, total)})
            ficha[id_] = {"nome": nome, "elementos": els, "raridade": rar, "inspiracao": animal,
                          "descricao": desc, "estagio": k + 1, "linha": ids, "classe": "dragao",
                          "papel": papel, "aparece_em": "todos os reinos", "golpes_de": "qualquer elemento",
                          "sexo": "unico"}
            if k + 1 < total:
                ficha[id_]["evolui_para"] = ids[k + 1]
            else:
                ficha[id_]["_regra"] = ("Forma final de dragão: mesmo nível de poder das outras formas finais de "
                                        "dragão, tenha a linha 2 ou 3 formas. Raro em qualquer reino; aprende golpes "
                                        "de qualquer elemento; não é lendário.")
    n = sum(len(f) for _, _, f in DRAGOES)
    secoes.append(("dragoes", "Dragões", f"{n} criaturas: 8 linhas (4 com 3 formas, 4 com 2), raras, em todos os reinos, versão única (sem macho/fêmea)", "#8E2DE2", itens))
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
    "Serve para o Google Flow ou o Gemini. No Flow: crie um projeto novo para cada linha evolutiva, escolha gerar IMAGEM e o formato QUADRADO (1:1).",
    "Cole o pedido do 1º estágio e gere. Escolha a melhor das opções.",
    "Para o 2º e o 3º estágio: adicione a imagem do estágio anterior como referência (no Flow, o botão + de ingredientes/imagem; no Gemini, anexe) e só então cole o pedido.",
    "Confira: fundo liso (branco nas criaturas, verde nos personagens), corpo inteiro, contorno escuro grosso, cores chapadas, nada de cenário.",
    "Se sair realista ou detalhado demais, gere de novo acrescentando no fim: \"simpler, flat cel shading, thick outline, plain white background\".",
    "Baixe a imagem pelo botão de download (não tire print e não baixe com ela selecionada) e salve com o nome do arquivo indicado.",
    "No PC, na pasta do projeto, rode o comando indicado em cada pedido e depois: misticos importar.",
    "Para as criaturas entrarem no jogo, peça ao Claude do PC: \"coloque as espécies de docs/arte/novas-especies.json em data/especies.json, com golpes, evolução e onde aparecem\".",
]


def gerar_md(secoes):
    out = ["# Novas espécies e personagens: pedidos para o Google Flow e o Gemini", "",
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
<title>Novas espécies e personagens: pedidos para o Flow e o Gemini</title>
<meta name="claude:search" content="Lista de pedidos de arte para gerar no Google Flow ou no Gemini: novas criaturas inspiradas na fauna real, lendárias, uma classe de dragões e personagens do jogo. Cada pedido tem botão de copiar, caixa de feito e barra de progresso, separados em abas por elemento.">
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
<header class="topo"><h1>Novas espécies e personagens para o Flow e o Gemini</h1>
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
