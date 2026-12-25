"""Página e documento com a contagem das lendárias por tipo e os prompts das novas (pedido do dono em 24/12).

Gera docs/arte/lendarias-novas-flow.html e docs/arte/lendarias-novas.md. Nada aqui entra no jogo: a arte vem do dono,
passa pelo ok dele e só depois a espécie é cadastrada.
Uso: python3 ferramentas/gerar_lendarias_novas_doc.py
"""
import collections
import html
import json
import os
import re

import gerar_formas_finais_doc as base

RAIZ = base.RAIZ
ESTILO = (
    "The ATTACHED images are rare creatures of the same game. Use them ONLY as the reference for the drawing style: "
    "line weight, shading, level of detail and finish. Do NOT copy their bodies, colors or poses.\n\n"
    "MOST IMPORTANT: this is a CREATURE, a beast. It must NOT look human in any way: no human body, no human face, no standing "
    "like a person, no human arms or hands, no clothes, no robes, no hair. It must also NOT look like a normal animal, nor like "
    "an animal wearing decorations. Powerful, fantastic, dragon-like presence, unusual proportions, and one single strange "
    "idea that explains the whole design. Entirely ORIGINAL: do not reproduce, imitate or resemble any character from any "
    "existing game, show or film.\n\n"
    + base.ESTILO.split("\n\n", 1)[1].replace("big expressive eyes with one white highlight", "expressive eyes when the design has eyes"))
CORES = {"dragao": "#c2356f", "fogo": "#c4451f", "agua": "#1f78c1", "floresta": "#2f8547", "pedra": "#86684a", "vento": "#3c8f92", "neve": "#4f7fb8",
         "pantano": "#72508f", "eletrico": "#9c7400", "metal": "#5d6b7a", "neutro": "#6a5a86", "fantasma": "#41386b"}
NOMES = {"dragao": "Dragão", "fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento", "neve": "Neve",
         "pantano": "Pântano", "eletrico": "Elétrico", "metal": "Metal", "neutro": "Neutro", "fantasma": "Fantasma"}

# 24/12: o dono pediu seres místicos e raros, que não pareçam animais comuns (mas não todos no mesmo molde). A primeira leva
# (Trovarraia, Tamandurai, Boreluz...) era de bichos conhecidos e foi descartada por ele, com as três artes já geradas.
# 24/12, segunda rodada: o dono aprovou 7 das 18 (Zenitar, Cumulux, Nevéter, Luamar, Monolux, Cantaíra, Nortelume) e pediu
# as 11 que faltam trocadas: criaturas, nada parecido com gente, inspiradas nos dragões do jogo (mas não só neles),
# e fantasmas fortes para o lugar sombrio.
JEITO = {
    "maelvolt": "leviatã", "lodestorm": "fera sem rosto", "fathomur": "couraçado do fundo", "cryember": "dragão partido ao meio",
    "quickmire": "sem forma fixa", "slumbrax": "dragão que dorme", "lanthrall": "fera-lanterna", "whisperveil": "serpente de véu",
    "hauntyrant": "dragão fantasma", "eldroot": "fera-semente", "nullmaw": "o vazio com dentes",
    "puddlevolt": "evolui para Maelvolt", "lodenub": "evolui para Lodestorm", "fathomite": "evolui para Fathomur",
    "cryspark": "evolui para Cryember", "quickdrop": "evolui para Quickmire", "slumbit": "evolui para Slumbrax",
    "wickwisp": "evolui para Lanthrall", "hushling": "evolui para Whisperveil",
    "marrowpup": "filhote", "marrowyrm": "dragão de ossos", "tarling": "filhote", "tarror": "fera da lama",
    "flickit": "filhote", "candlemourn": "fera de cera",
}

# id, nome, elementos, por que, pedido
NOVAS = [
    ("maelvolt", "Maelvolt", ["agua", "eletrico"], "Engoliu uma tempestade há mil anos. Ela ainda está chovendo lá dentro.",
     "Creature design: Maelvolt, a LEGENDARY WATER and ELECTRIC beast, a colossal sea leviathan with the majesty of a dragon but no "
     "wings. Long heavy body rising in one S-curve, deep navy skin, smooth as polished stone. The throat and chest are translucent "
     "like dark glass, and inside there is a small storm: two grey clouds and one yellow lightning bolt, drawn as clean flat "
     "shapes. Wedge-shaped head with no ears, a long lower jaw and four narrow pale-yellow eyes, two on each side. Instead of legs, "
     "two pairs of wide blade-like fins, the front pair pressed down as if standing on them. A tall crest shaped like a breaking "
     "wave runs from the forehead to the tail and ends in a forked tip. Mood: ancient, slow, thunder far away."),
    ("lodestorm", "Lodestorm", ["metal", "eletrico"], "As placas dele nunca se encostam. É o ímã do peito que segura tudo junto.",
     "Creature design: Lodestorm, a LEGENDARY METAL and ELECTRIC beast standing on four thick legs, massive shoulders and a low, "
     "narrow back end. The body is made of large curved plates of dark blue steel, like a dragon's armour, locked around a core of "
     "bright yellow energy that shows only as thin lines between the plates. It has NO face: the head is one smooth steel wedge, "
     "split down the middle by a single vertical glowing line. Two huge horns shaped like a horseshoe magnet curve forward from "
     "the head, with polished silver tips. The heavy tail is a chain of five steel segments, thicker at the end like a hammer. "
     "Mood: silent, unstoppable, the air humming around it."),
    ("fathomur", "Fathomur", ["agua", "metal"], "Um pedaço do fundo do mar que resolveu subir para ver o que é a luz.",
     "Creature design: Fathomur, a LEGENDARY WATER and METAL beast from the deepest ocean trench. A wide, low, armoured creature "
     "walking on six short pillar legs. The back is one enormous dome of ancient bronze with sea-green patina, cut by three deep "
     "round openings; inside each opening there is still, dark-blue water, held as if behind glass. From under the front of the "
     "dome comes a long, thick, smooth neck in midnight blue, ending in a blunt head with a wide closed mouth and one single large "
     "round eye in pale turquoise. Two long, flat feelers hang from the jaw and curl on the ground. Short broad tail like an "
     "anchor blade. Mood: patient, heavy, older than any map."),
    ("cryember", "Cryember", ["fogo", "neve"], "Metade dela apaga o que a outra metade acende. Ninguém sabe qual vai ganhar.",
     "Creature design: Cryember, a LEGENDARY FIRE and SNOW dragon-like beast with a slender body on four long legs and a proud arched "
     "neck. The design is divided along the spine: the outer shell is clear blue ice in big smooth facets, and through the clean "
     "cracks you see the inner body, made of deep orange ember. One wing is a fan of long ice blades; the other wing is one broad "
     "curved flame, solid and flat in shape, the same size as the ice wing. Narrow head with a smooth pointed snout, no ears, two "
     "swept-back horns, one of ice and one of glowing coal, and calm white eyes. Long tail that ends in a teardrop, half ice, half "
     "fire. Mood: elegant, tense, perfectly balanced."),
    ("quickmire", "Quickmire", ["pantano", "metal"], "Já foi todas as criaturas do pântano. Ainda está escolhendo a próxima.",
     "Creature design: Quickmire, a LEGENDARY SWAMP and METAL beast of living liquid metal. A powerful crouching predator whose front "
     "half is well defined and whose back half melts into one thick, heavy pool-shaped tail of the same metal, connected to the body. "
     "Mirror-like silver surface with purple and dark-green reflections, drawn as simple flat bands. Two strong front legs with "
     "three thick claws. Long smooth head like a drop pulled forward, with no mouth line and three round violet eyes arranged in a "
     "triangle. Along the back rise four curved spikes that look like frozen splashes, bigger near the shoulders. Mood: curious, "
     "hungry, never the same twice."),
    ("slumbrax", "Slumbrax", ["neutro", "vento"], "Dorme desde antes dos reinos. O vento da tarde é ele virando de lado.",
     "Creature design: Slumbrax, a LEGENDARY NEUTRAL and WIND dragon that never wakes up. It floats curled in an almost closed circle, nose near the "
     "tail, eyes gently closed as two thin curved lines. Soft, round, thick body in pale lilac-grey, with a cream belly and no "
     "scales. Two gigantic wings wrap around it like a blanket: outside they are dusty blue, inside they show a calm night "
     "sky with a few big, simple four-pointed stars. Small rounded head, two long soft horns that bend backwards like ribbons, tiny "
     "paws tucked under the chin. The tail ends in a wide tuft shaped like a cloud. Mood: peaceful, enormous, you want to whisper "
     "near it."),
    ("lanthrall", "Lanthrall", ["fantasma", "fogo"], "A chama dele não esquenta. Ela mostra o caminho para quem já se foi.",
     "Creature design: Lanthrall, a LEGENDARY GHOST and FIRE beast that walks on four very long, thin, jointed legs, with the "
     "shoulders much higher than the hips. Body of black smoke turned solid, matte charcoal with dark-violet shadows, ending in "
     "ragged but clean-cut edges under the belly. In place of the head there is a cage of pale bone, shaped like a long dragon "
     "skull with open sides, and inside it burns one single tall flame in cold blue, with two small white eyes inside the flame. "
     "A mane of the same blue fire, short and orderly, follows the neck and the back. The long tail ends in a hook of bone with a "
     "small blue flame held inside it. Mood: solemn, lonely, a guardian of the dark road."),
    ("whisperveil", "Whisperveil", ["fantasma", "vento"], "Quem escuta o nome dela no escuro responde. É assim que ela aprende as vozes.",
     "Creature design: Whisperveil, a LEGENDARY GHOST and WIND beast, a very long flying serpent whose body is a continuous veil: thick "
     "and solid along the spine, thin and semi-transparent at the edges. Colors go from dark teal on the back to pale mist "
     "at the borders. The body draws two wide loops in the air. The head is a smooth, narrow shield of ivory with no mouth, crossed "
     "by three horizontal slits, each one with a soft mint-green light. Behind the head opens a collar of six long, pointed, "
     "leaf-shaped veils, like a silent hood. Two small clawed front limbs folded close to the chest. The tail splits into three "
     "ribbons. Mood: beautiful, unsettling, completely silent."),
]
# 24/12, terceira rodada: o dono quer lendárias que evoluem pedindo centenas de fragmentos (Doce Universal e andar como
# companheira). Cada lendária acima é a forma final de uma destas, pequenas e estranhas.
PEQ = (" This is a tiny LEGENDARY creature, the first form of the big one in the last attached image: keep its main colors and its strange idea, but in a body of "
       "its own, small, simple and mysterious, NOT a baby copy of it. It must look valuable and rare even being small.")
PEQUENAS = [
    ("puddlevolt", "Puddlevolt", ["agua", "eletrico"], "Uma gota que caiu do céu e se recusou a secar. Lá dentro, relampeja.",
     "Creature design: Puddlevolt, a tiny WATER and ELECTRIC being, a round drop of dark translucent water standing on two small flat fins. "
     "Inside the drop floats one small grey cloud with a single yellow lightning bolt, in clean flat shapes. Four tiny pale-yellow eyes, two on "
     "each side of the front. A short curled crest like a small wave on top and a little forked tail. Mood: curious, buzzing, brave."),
    ("lodenub", "Lodenub", ["metal", "eletrico"], "Vive grudando nas panelas da vila. Ninguém imagina no que ele vai virar.",
     "Creature design: Lodenub, a tiny METAL and ELECTRIC being, a smooth dark-blue steel ball split into two halves that never touch, with a bright "
     "yellow core showing in the gap. It has NO face, only one thin vertical glowing line. Two short horseshoe-magnet horns with silver "
     "tips on top, four stubby steel feet, and a small loose ring of steel around the back as its tail, held by a short yellow line of energy that connects it to the body. Mood: "
     "stubborn, funny, always pulled to something."),
    ("fathomite", "Fathomite", ["agua", "metal"], "Parece um sino antigo esquecido na praia. Até ele abrir o olho.",
     "Creature design: Fathomite, a tiny WATER and METAL being, a small bell-shaped shell of old bronze with sea-green patina, walking on four short "
     "midnight-blue legs. One round opening in the front of the shell is full of still dark water, and in the middle of it shines one single big "
     "pale-turquoise eye. Two thin flat feelers come out from under the shell and curl at the tips. Mood: shy, ancient, patient."),
    ("cryspark", "Cryspark", ["fogo", "neve"], "Uma brasa presa num cristal de gelo. As duas se dão bem, por enquanto.",
     "Creature design: Cryspark, a tiny FIRE and SNOW being, a floating-looking teardrop body that stands on one curled tail. The left half is clear blue "
     "ice in big smooth facets, the right half is smooth deep-orange ember, meeting in one clean wavy line. One tiny wing of ice and one tiny wing of solid flat "
     "flame. Two calm white eyes, one on each half, no mouth. Mood: delicate, magical, about to choose a side."),
    ("quickdrop", "Quickdrop", ["pantano", "metal"], "Escorre por baixo de qualquer porta e finge que não foi ela.",
     "Creature design: Quickdrop, a tiny SWAMP and METAL being of living liquid metal, a thick silver drop with purple and dark-green reflections drawn as "
     "flat bands. It stands on a small wide base of the same metal, with one short paw already formed and the other still just a bump. Three round violet eyes "
     "in a triangle, no mouth. Two small frozen-splash spikes on the back. Mood: playful, sneaky, undecided."),
    ("slumbit", "Slumbit", ["neutro", "vento"], "Boceja, vira de lado e a janela do quarto se abre sozinha.",
     "Creature design: Slumbit, a tiny NEUTRAL and WIND being that never wakes up, a round soft pale lilac-grey ball rolled up inside its own two wings, "
     "like a bud. The wings are dusty blue outside, and the one fold that is open shows a night sky with two simple four-pointed stars. A small face with closed eyes "
     "as thin curved lines, two short ribbon-like horns, and a little cloud-shaped tail used as a pillow. Mood: warm, precious, fast asleep."),
    ("wickwisp", "Wickwisp", ["fantasma", "fogo"], "Aparece nas encruzilhadas quando alguém está perdido. Sempre aponta certo.",
     "Creature design: Wickwisp, a tiny GHOST and FIRE being: one cold-blue flame with two small white eyes, living inside a small round cage made of four "
     "curved pale bones. The cage walks on three thin, long, jointed legs of matte charcoal smoke. A short bone hook on top holds a second, very "
     "small blue spark. Mood: gentle, lonely, faithful."),
    ("hushling", "Hushling", ["fantasma", "vento"], "Mora no segundo de silêncio entre duas palavras.",
     "Creature design: Hushling, a tiny GHOST and WIND being, a short curled ribbon of veil, dark teal on the back and pale mist at the edges, folded once "
     "around itself so that it stands like a question mark. The head is a small smooth ivory oval with no mouth and two horizontal slits of soft "
     "mint-green light. Behind the head, three small pointed leaf-shaped veils. The end of the ribbon splits in two. Mood: quiet, elegant, a little eerie."),
]
PEQUENAS = [(i, n, els, ideia, pedido + PEQ) for i, n, els, ideia, pedido in PEQUENAS]
MARCA = (" The mark of the mythic beings: one small four-pointed star of solid gold on the forehead or the center of the chest. "
         "This is a MYTHIC creature, above the legendary ones: the silhouette must be simple to read from far away, solemn and unique.")
MITICAS = [
    ("hauntyrant", "Hauntyrant", ["fantasma"], "O primeiro dragão que morreu não aceitou. O lugar sombrio nasceu da sombra dele.",
     "Creature design: Hauntyrant, the MYTHIC GHOST dragon, lord of the dark land. A tall, thin, majestic dragon with a "
     "long neck and a small, sharp head, standing on two strong back legs with the front claws touching the ground. Body in "
     "deep violet-black, smooth, with the ribs marked as thin curved lines of pale lavender light. The wings are the great idea: "
     "enormous arched fingers of white bone, and between them no skin, only heavy hanging veils of dark purple shadow, "
     "torn at the bottom in long clean points. The head has a smooth bone faceplate, two long horns that curve up and almost "
     "close a circle, and two empty eye sockets, each with one small white light. The tail dissolves into three smoky "
     "tips, still connected to it. Mood: royal, sorrowful, terrifying without moving."),
    ("eldroot", "Eldroot", ["floresta"], "Carrega dentro das costelas a primeira semente do mundo. Por isso a floresta sempre volta.",
     "Creature design: Eldroot, a MYTHIC FOREST beast, gigantic and calm, on four trunk-like legs that end in short roots. The body is an "
     "open cage: big smooth ribs of pale wood close around an empty chest, and in the middle of it rests one "
     "glowing golden-green seed as large as the head, held by two thin roots. The neck is long and arched, the head is narrow, "
     "made of the same smooth wood, with no mouth and four small amber eyes in a row. Instead of horns, a single wide crown of living leaves "
     "opens like a fan, in fresh green that turns to orange at the tips. A long tail of braided roots. "
     "Not a deer, not a horse, not a tree with legs: something older. Mood: sacred, gentle, eternal."),
    ("nullmaw", "Nullmaw", ["neutro", "pantano"], "Onde ele passa sobra um buraco no escuro. E o buraco olha de volta.",
     "Creature design: Nullmaw, a MYTHIC NEUTRAL and SWAMP beast made of emptiness. A huge, broad, crouching creature with powerful front limbs, "
     "low head and high round back. All of its body is one flat window into deep space: midnight blue and violet with a few "
     "large simple stars and one pale ring-shaped nebula on the side, framed by a thick outline in dark purple. Only three "
     "things are solid: the claws, the jaw and a row of seven curved spikes on the back, all in matte bone white. The mouth is a "
     "wide calm line with big blunt teeth. A single round eye in the center of the head, white with a black "
     "vertical slit. Short thick tail that fades into a spiral. Mood: bottomless, quiet, hungry since before time."),
]
MITICAS = [(i, n, els, ideia, pedido + MARCA) for i, n, els, ideia, pedido in MITICAS]

# Fantasmas que não são lendários: povoam o lugar sombrio. Cada família tem filhote e forma final (épica).
FANTASMAS = [
    ("marrowpup", "Marrowpup", ["fantasma", "pedra"], "Filhote de dragão que não percebeu que já é só osso. Continua abanando o rabo.",
     "Creature design: Marrowpup, a small, playful GHOST and STONE dragon pup, first stage of a family. Chubby little body of dark violet shadow with "
     "a rounded skull worn as a natural face, in warm ivory, far too big for the body, with large empty eye sockets where two friendly "
     "mint-green lights shine. Four short legs with stone-grey paws, a row of small round bone bumps on the back, two tiny wings that are only "
     "three little finger bones each, too small to fly. The tail is a chain of small vertebrae that ends in a little green flame. "
     "It sits with the head tilted. Mood: loyal, clumsy, adorable and a bit spooky."),
    ("marrowyrm", "Marrowyrm", ["fantasma", "pedra"], "Forma final do Marrowpup. Os ossos cresceram; a vontade de brincar também.",
     "Creature design: Marrowyrm, a large, powerful GHOST and STONE dragon, the final form of the little pup in the last attached image: keep the same "
     "ivory skull face, mint-green eye lights and violet shadow body, now grown up. Broad chest, four strong legs with cracked "
     "stone claws, thick plates of ivory bone covering shoulders, spine and hips like armour, with the violet shadow glowing dimly "
     "between them. Two big wings with long finger bones and a membrane of dark violet mist with clean edges. Two horns like "
     "broken pillars of grey stone. Long tail of heavy vertebrae with a big green flame at the tip. Mood: noble, "
     "fierce, protective."),
    ("tarling", "Tarling", ["fantasma", "pantano"], "Mora na poça mais funda. Quando some, a poça some junto.",
     "Creature design: Tarling, a small GHOST and SWAMP creature, first stage of a family. A round, soft, drop-shaped body of thick black-purple tar that "
     "stands on its own wide base like a melting candle, with two short stubby front paws. The top of the body ends in one curled "
     "tip that hangs forward and holds a small pale-pink bubble. Two very large, round, moon-yellow eyes, one slightly bigger than the "
     "other, and a wide shy mouth line. Three small lilac mushrooms grow from the back as part of the body. Mood: shy, "
     "mischievous, always hiding."),
    ("tarror", "Tarror", ["fantasma", "pantano"], "Forma final do Tarling. O pântano inteiro prende a respiração quando ele levanta.",
     "Creature design: Tarror, a large GHOST and SWAMP beast, the final form of the little creature in the last attached image: keep the black-purple tar "
     "body, the moon-yellow eyes and the pale-pink bubble. Now a towering hunched beast on two huge front limbs, with "
     "the lower body flowing into one wide heavy base of tar, no back legs. The wide mouth is open and inside it there is a soft violet glow "
     "and no teeth. On the back, a small forest of tall lilac mushrooms and thin dead reeds, growing from the body in one compact "
     "group. The curled tip of the head is now a long lure that hangs in front of the face with the glowing pink bubble. Mood: "
     "deep, slow, impossible to escape."),
    ("flickit", "Flickit", ["fantasma", "fogo"], "Uma vela esquecida que aprendeu a andar para não apagar sozinha.",
     "Creature design: Flickit, a small GHOST and FIRE creature, first stage of a family. A tiny four-legged beast with a body of cream-colored wax, "
     "smooth and rounded, with soft drips frozen around the neck like a collar. The head has a pointed little snout, no ears, and "
     "a black wick that rises from the top with a violet flame, leaning back as if in the wind. Two big, bright violet eyes. The "
     "paws are half melted, wider at the bottom. Short tail that is a second, thinner wick with a tiny violet flame. "
     "Mood: brave, fragile, curious."),
    ("candlemourn", "Candlemourn", ["fantasma", "fogo"], "Forma final do Flickit. Cada chama das costas é uma promessa que ele ainda guarda.",
     "Creature design: Candlemourn, a large, majestic GHOST and FIRE beast, the final form of the little creature in the last attached image: keep the cream "
     "wax body, the violet flames and the violet eyes. Now a tall, long-legged, dragon-like quadruped with an arched neck, long "
     "snout and layers of melted wax that hang from the chest and the legs like heavy armour, with dark purple in the "
     "deepest folds. On the back stand five thick candles in a row, taller in the middle, growing from the body, each one with a "
     "violet flame. The two horns are curved black iron candle-holders. Long tail of wax that ends in one big violet flame. "
     "Mood: solemn, warm, haunted."),
]


# a forma pequena evolui para esta: a arte da grande vai anexada por último
GRANDE = {"puddlevolt": "maelvolt", "lodenub": "lodestorm", "fathomite": "fathomur", "cryspark": "cryember", "quickdrop": "quickmire",
          "slumbit": "slumbrax", "wickwisp": "lanthrall", "hushling": "whisperveil"}


def _tem_arte(i):
    return os.path.exists(os.path.join(RAIZ, "jogo", "arte", "criaturas", i + ".png"))


# a página só mostra o que ainda falta: quem já tem arte no jogo sai sozinho
NOVAS, PEQUENAS, MITICAS, FANTASMAS = ([f for f in l if not _tem_arte(f[0])] for l in (NOVAS, PEQUENAS, MITICAS, FANTASMAS))


def contagem():
    """{raridade: (total, por tipo hoje, por tipo com as novas)}; quem tem dois tipos conta nos dois."""
    esp = json.load(open(os.path.join(RAIZ, "jogo", "data", "especies.json"), encoding="utf-8"))["especies"]
    r = {}
    for rar, lista in (("lendaria", NOVAS), ("mitica", MITICAS)):
        lend = [v for v in esp.values() if v["raridade"] == rar]
        r[rar] = (len(lend), collections.Counter(el for v in lend for el in v["elementos"]),
                  collections.Counter(el for f in lista for el in f[2]))
    return r


def _mais(n, novas):
    return f"{n} +{novas}" if novas else str(n)


def _ordem(c):
    return sorted(CORES, key=lambda k: c["lendaria"][1][k] + c["mitica"][1][k])


def pagina():
    e = html.escape
    c = contagem()
    (nl, hl, vl), (nm, hm, vm) = c["lendaria"], c["mitica"]
    css = re.search(r"<style>(.*?)</style>", base.pagina(), re.S).group(1)
    js = re.search(r"<script>.*?</script>", base.pagina(), re.S).group(0)
    linhas = "".join(
        f'<tr><th scope="row">{NOMES[k]}</th><td>{_mais(hl[k], vl[k])}</td><td>{_mais(hm[k], vm[k])}</td><td><b>{hl[k] + vl[k] + hm[k] + vm[k]}</b></td></tr>'
        for k in _ordem(c))

    def cartao(i, n, els, ideia, pedido):
        fundo = f"linear-gradient(135deg,{CORES[els[0]]} 50%,{CORES[els[-1]]} 50%)"
        g = GRANDE.get(i, "")
        grande = f'<figure class="gr"><img src="{base.imagem(g, 256)}" alt="{g.capitalize()}"><figcaption>Forma grande: <code>{g}.png</code></figcaption></figure>' if g and _tem_arte(g) else ""
        return f'''<article id="{i}"><div class="tipo" style="background:{fundo}"><h3>{e(n)}</h3><p>{" e ".join(NOMES[x] for x in els)} · {JEITO[i]}</p></div>
<div class="txt"><p>{e(ideia)}</p>{grande}<div class="rot"><span>Prompt</span><button data-alvo="p-{i}">Copiar prompt</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre></div></article>'''

    def atalhos(lista):
        return "".join(f'<a href="#{f[0]}">{e(f[1])}</a>' for f in lista)
    refs = "".join(f'<figure><img src="{base.imagem(x, 384)}" alt="{n}"><figcaption>{n}</figcaption><code>{x}.png</code></figure>'
                   for x, n in (("nortelume", "Nortelume"), ("cumulux", "Cumulux"), ("eclipsar", "Eclipsar")))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lendárias e míticas novas: prompts</title>
<meta name="claude:search" content="{len(NOVAS) + len(PEQUENAS) + len(MITICAS) + len(FANTASMAS)} prompts prontos para copiar no Google Flow: criaturas lendárias, míticas e fantasmas originais do Místicos, com a contagem por tipo.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>{css}
.ini{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:26px;margin-bottom:34px;align-items:start}}
table{{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}}caption{{text-align:left;font-weight:700;padding-bottom:6px}}
th,td{{padding:7px 8px;border-bottom:1px solid var(--lin);text-align:right}}th:first-child{{text-align:left}}
.refs{{display:grid;grid-template-columns:1fr 1fr 1fr;gap:10px;background:#2a1f52;color:#fff;border-radius:14px;padding:14px}}
.gr{{display:flex;align-items:center;gap:12px;margin:0 0 12px}}.gr img{{width:112px;height:112px;object-fit:contain;background:#2a1f52;border-radius:12px}}.gr figcaption,.gr code{{color:inherit;text-shadow:none}}
.tipo{{border-radius:14px;padding:26px 20px;color:#fff;text-shadow:0 1px 4px #000c}}.tipo p{{margin:6px 0 0;font-weight:700}}
.tipo h3{{font-family:"Baloo 2",system-ui,sans-serif;font-size:32px;line-height:1.05;margin:0}}
section{{margin-top:38px}}section>p{{max-width:68ch;margin:8px 0 14px}}
.atalhos{{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:22px}}.atalhos a{{display:inline-flex;align-items:center;min-height:44px;padding:0 14px;border:2px solid var(--lin);border-radius:10px;color:inherit;font-weight:700;text-decoration:none}}.atalhos a:hover{{background:var(--pre)}}
@media(max-width:860px){{.ini{{grid-template-columns:minmax(0,1fr)}}}}
</style></head><body>
<header class="topo"><div><h1>Lendárias e míticas que faltam</h1><p>As artes que você aprovou já estão no jogo. Faltam {len(NOVAS) + len(PEQUENAS) + len(MITICAS) + len(FANTASMAS)}: {len(MITICAS)} míticas, {len(NOVAS)} lendária e {len(PEQUENAS)} formas pequenas, que evoluem para as lendárias.</p></div></header>
<main><div class="ini"><table><caption>Por tipo: as de hoje e, com +, as novas daqui. Quem tem dois tipos conta nos dois.</caption><thead><tr><th scope="col">Tipo</th><th scope="col">Lendárias</th><th scope="col">Míticas</th><th scope="col">Total</th></tr></thead><tbody>{linhas}</tbody></table>
<div><ol><li>Anexe estas três imagens, só como referência de traço. As três estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</li><li>Copie o prompt e gere no Flow em formato quadrado (1:1), com fundo branco. Gere três ou quatro e fique com a melhor.</li><li>Mande a escolhida na conversa. Eu recorto, mostro como fica e ela só entra no jogo depois do seu ok.</li></ol><div class="refs">{refs}</div></div></div>
<section><h2>Lendárias</h2><p>Chegam a 4.450 de PM. Aparecem na grama, do nível 30 em diante, e nas raids de 4 e 5 estrelas.</p><nav class="atalhos" aria-label="Lendárias">{atalhos(NOVAS)}</nav>{"".join(cartao(*f) for f in NOVAS)}</section>
<section><h2>Formas pequenas das lendárias</h2><p>Cada uma evolui para uma lendária e pede 400 fragmentos. Eles vêm do Doce Universal e de andar com ela como companheira. Anexe também, por último, a imagem da forma grande que aparece no cartão. A do Fathomite só dá para gerar depois do Fathomur.</p><nav class="atalhos" aria-label="Formas pequenas">{atalhos(PEQUENAS)}</nav>{"".join(cartao(*f) for f in PEQUENAS)}</section>
<section><h2>Míticas</h2><p>As mais fortes do jogo, de 4.600 a 4.800 de PM. Só vêm na Fenda Mítica, uma por semana, do nível 40 em diante. Todas levam uma estrela dourada de quatro pontas.</p><nav class="atalhos" aria-label="Míticas">{atalhos(MITICAS)}</nav>{"".join(cartao(*f) for f in MITICAS)}</section>
</main>
{js}
</body></html>'''


def documento():
    c = contagem()
    s = (f"# Lendárias e míticas novas: contagem e prompts\n\nPedido do dono em 24/12. Hoje são {c['lendaria'][0]} lendárias e {c['mitica'][0]} míticas. "
         "Nenhuma destas entra no jogo sem o ok dele na arte.\n"
         "Página: `docs/arte/lendarias-novas-flow.html`. Anexar só como referência de traço: `nortelume.png`, `cumulux.png` e `eclipsar.png`.\n\n"
         "| Tipo | Lendárias (hoje +novas) | Míticas (hoje +novas) |\n|---|---|---|\n")
    for k in _ordem(c):
        s += f"| {NOMES[k]} | {_mais(c['lendaria'][1][k], c['lendaria'][2][k])} | {_mais(c['mitica'][1][k], c['mitica'][2][k])} |\n"
    for titulo, lista in (("Lendárias", NOVAS), ("Formas pequenas das lendárias", PEQUENAS), ("Míticas", MITICAS), ("Fantasmas", FANTASMAS)):
        if not lista:
            continue
        s += f"\n## {titulo}\n"
        for i, n, els, ideia, pedido in lista:
            s += f"\n### {n} ({' e '.join(NOMES[x] for x in els)}, {JEITO[i]})\n\n{ideia}\n\nPara converter: `misticos sprite <arquivo> {i}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    p = os.path.join(base.DOCS, "lendarias-novas-flow.html")
    open(p, "w", encoding="utf-8").write(pagina())
    open(os.path.join(base.DOCS, "lendarias-novas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(p) // 1024, "KB", contagem())
