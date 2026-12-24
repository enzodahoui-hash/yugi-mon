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
    "The ATTACHED images are two rare creatures of the same game. Use them ONLY as the reference for the drawing style: "
    "line weight, shading, level of detail and finish. Do NOT copy their bodies, colors or poses.\n\n"
    "MOST IMPORTANT: this is a rare, mystical being and must NOT look like a normal animal, nor like an animal wearing "
    "decorations. Nobody should be able to say which animal it is. Smooth and simple body, unusual proportions, an "
    "intelligent and calm presence, and one single strange idea that explains the whole design. Entirely ORIGINAL: do not "
    "reproduce, imitate or resemble any character from any existing game, show or film.\n\n"
    + base.ESTILO.split("\n\n", 1)[1].replace("big expressive eyes with one white highlight", "expressive eyes when the design has eyes"))
CORES = {"fogo": "#c4451f", "agua": "#1f78c1", "floresta": "#2f8547", "pedra": "#86684a", "vento": "#3c8f92", "neve": "#4f7fb8",
         "pantano": "#72508f", "eletrico": "#9c7400", "metal": "#5d6b7a", "neutro": "#6a5a86"}
NOMES = {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento", "neve": "Neve",
         "pantano": "Pântano", "eletrico": "Elétrico", "metal": "Metal", "neutro": "Neutro"}

# 24/12: o dono pediu seres místicos e raros, que não pareçam animais comuns (mas não todos no mesmo molde). A primeira leva
# (Trovarraia, Tamandurai, Boreluz...) era de bichos conhecidos e foi descartada por ele, com as três artes já geradas.
JEITO = {
    "marulume": "pequeno e flutuante", "imantor": "alto e silencioso", "nortelume": "fera impossível", "igapora": "guardião sereno",
    "pinhalva": "pequeno e curioso", "astromar": "entidade", "cantaira": "pequeno e leve",
    "luamar": "pequeno e poderoso", "ibirael": "alto e antigo", "neveter": "entidade", "fatualia": "espírito", "cumulux": "fera impossível",
    "onirel": "pequeno e adormecido", "monolux": "entidade", "fogelia": "alta e solene", "mercurea": "sem forma fixa",
    "nuliria": "silhueta do vazio", "zenitar": "pequeno e colossal",
}

# id, nome, elementos, por que, pedido
NOVAS = [
    ("marulume", "Marulume", ["agua", "eletrico"], "Uma gota do primeiro mar que nunca caiu. Dentro dela ainda chove.",
     "Creature design: Marulume, a LEGENDARY WATER and ELECTRIC being, small as a child, floating upright. The body is one smooth "
     "drop of deep-blue sea, wide at the shoulders and ending below in a single slow swirl of water instead of legs. Through the "
     "translucent chest you can see a tiny storm: one dark cloud with a yellow lightning bolt, drawn as clean flat shapes. Smooth "
     "round head joined to the body with no neck, no mouth, two tall oval eyes in pale yellow. From the top of the head flows one "
     "long wave-shaped crest that curls backwards like a breaking wave. Two thin arms with three rounded fingers, hands held one above "
     "the other with a small electric arc between them, touching both palms. Mood: innocent, curious, immensely powerful."),
    ("imantor", "Imantor", ["eletrico", "metal"], "Areia de ferro que aprendeu a ficar de pé. O campo magnético é a alma dela.",
     "Creature design: Imantor, a LEGENDARY ELECTRIC and METAL being. A tall, very slender figure standing perfectly still, twice the "
     "height of a person. The body is black iron sand held in shape by magnetism: smooth at the chest, and at the elbows, back and "
     "knees it rises in rows of short sharp spikes, all following the same curved lines. The face is one smooth oval plate of "
     "polished steel, with no mouth and no nose, only one vertical slit of bright yellow light. Two broad steel rings pass around the "
     "torso like an orbit, one at the shoulders and one at the waist, each touching the body. Long arms that end in four pointed "
     "fingers, one open hand pulling a small stream of iron sand upwards, attached to the palm. Legs taper to two single points. Mood: "
     "cold, silent, watching, never angry."),
    ("nortelume", "Nortelume", ["neve", "eletrico"], "O rastro que a aurora deixa quando resolve andar pela neve.",
     "Creature design: Nortelume, a LEGENDARY SNOW and ELECTRIC being, a beast that matches no real animal. A long, light body with "
     "four extremely long thin legs that end in clear ice points, walking as if it had no weight. The skin is smooth and "
     "midnight-blue, with no fur. It has no mane and no ears: along the neck and the back opens one tall continuous veil of aurora, "
     "in clean flat bands of teal, green and violet, like a sail in the wind, which also becomes the tail. The head is small and "
     "narrow, a smooth white mask with a single curved line of electric-yellow light from side to side in place of the eyes. One thin "
     "arch of ice joins the two sides of the head above it, like a door. Mood: a vision seen once in a lifetime."),
    ("igapora", "Igapora", ["agua", "floresta"], "Quem mora no fundo do igapó. A mata alagada pede licença a ela antes de crescer.",
     "Creature design: Igapora, a LEGENDARY WATER and FOREST being, a serene guardian of the flooded Amazon forest. It sits "
     "cross-legged on one giant round water-lily pad with raised edges. The body is made of dark, clear river water, broad and calm, "
     "with smooth shoulders and four arms: two rest on the knees and two are joined in front of the chest around a glowing green seed. "
     "The face is a carved wooden mask, round, with two closed eyes and one simple vertical line of green paint, no animal features. "
     "Long hair of roots and thin vines falls over the back down to the lily pad, with three pink flowers. Drops of light green run "
     "inside the water of the arms like veins. Mood: ancient, patient, sacred."),
    ("pinhalva", "Pinhalva", ["neve", "floresta"], "Nasce uma só por inverno. Se a capa abrir inteira, a primavera chega na hora.",
     "Creature design: Pinhalva, a LEGENDARY SNOW and FOREST being, small and curious. It wears its own body as a cloak: large wooden "
     "scales, like an open pine cone, cover it from the head to the ground, dark brown with a thick edge of snow on each scale. The "
     "scales are half open at the front, and inside glows a soft pale-green light where a slim white figure is hiding. The face is "
     "snow-white, smooth and round, with two very large ice-blue eyes and no mouth, under a hood that ends in one tall curved "
     "sprout with two small green leaves. Two very long, thin white arms come out of the cloak, one of them touching the ground with "
     "the tip of one finger, where a tiny fern is born, attached to the finger. Mood: shy, tender, older than the forest."),
    ("astromar", "Astromar", ["agua", "metal"], "O instrumento que ensinou as estrelas aos navegadores ganhou vontade própria.",
     "Creature design: Astromar, a LEGENDARY WATER and METAL being, a living instrument and not an animal. The body is one large sphere of "
     "deep turquoise sea water with a small white wave inside it. Three wide bronze rings of different sizes, engraved with "
     "simple navigation marks and touched by green patina, cross each other around the sphere and hold it, touching at the poles. On "
     "the front of the sphere opens one single large calm eye, with an iris like a compass rose in gold and white. From the lower ring "
     "come six curved bronze arms, thin and jointed, that end in points, spread below like the legs of a compass. On top stands one "
     "small bronze star-shaped crown. Mood: precise, wise, a clock older than mankind."),
    ("cantaira", "Cantaíra", ["floresta", "vento"], "O vento passa por dentro dela e sai música. A mata toda para para ouvir.",
     "Creature design: Cantaíra, a LEGENDARY FOREST and WIND being, small, slim and weightless, dancing in the air on the tip of one "
     "foot. The body is smooth pale-green wood, hollow like a flute, with five round holes in a line from the chest to the waist, "
     "and one ribbon of teal wind enters by the back and leaves by the holes in clean curved bands attached to the body. The face "
     "is a smooth seed shape, cream-colored, with two slanted amber eyes and a tiny smile. In place of hair, one very large curved "
     "leaf sweeps backwards from the forehead, longer than the body. Long arms open into thin leaf-like sleeves, ember-orange at the "
     "edges. Mood: joyful, playful, sacred, made of music."),
    ("onirel", "Onirel", ["neutro", "vento"], "Dorme desde antes do mundo. Dizem que o mundo é o sonho dele, então ninguém o acorda.",
     "Creature design: Onirel, a LEGENDARY NEUTRAL and WIND being, small as a child, asleep in the air. It is wrapped in one single "
     "long cloth of night sky, dark indigo with a few simple golden stars, that turns around the body like a cocoon, leaves only "
     "the face and one arm outside, and ends far below in a thin curled tip. The face is smooth, pale lilac and round, with two "
     "closed eyes drawn as soft curved lines and no mouth. Two long flat tassels of the same cloth fall from the sides of the head. "
     "The free arm hangs down, thin, with three fingers, and holds by a short thread one pale-teal bubble with a tiny cloud inside, "
     "attached to the thread. Mood: deep peace, a secret nobody should wake."),
    ("monolux", "Monolux", ["pedra", "eletrico"], "Três pedras negras que caíram do céu na mesma noite e nunca mais se separaram.",
     "Creature design: Monolux, a LEGENDARY ROCK and ELECTRIC being, a living monument and not an animal. The body is made of three "
     "tall blocks of polished black stone with clean straight edges, stacked slightly out of line and joined by thick bands of solid "
     "golden-yellow energy, so that no block is loose. The top block is a tall triangle, and in its center there is one single "
     "round eye of yellow light with a square pupil. Thin geometric lines, like an unknown writing, run down the stones and shine in "
     "pale yellow. From the middle block come two huge simple arms of the same black stone, with flat hands and no fingers, one "
     "pointing at the ground and one raised. Mood: silent, absolute, a message that nobody could read."),
    ("fogelia", "Fogélia", ["fogo", "neve"], "A chama que se apaixonou pelo inverno. Ela queima, ele não derrete.",
     "Creature design: Fogélia, a LEGENDARY FIRE and SNOW being, tall, slim and solemn. The body is clear pale-blue ice, smooth like "
     "glass, in the shape of an elegant figure with a long closed skirt of ice that touches the ground and has no legs. Inside the "
     "ice, from the waist to the throat, burns one tall still flame, orange with a white center, clearly visible. The face is a smooth "
     "white plate with two narrow orange eyes and no mouth. The hair is one large flame of light blue fire that rises and "
     "bends back in a single curve, with clean solid edges. Two thin arms with long fingers, one hand covered with frost, the other "
     "with small orange embers at the fingertips. Mood: impossible, melancholic, very noble."),
    ("mercurea", "Mercúrea", ["pantano", "metal"], "Metal vivo que subiu do fundo do brejo. Tem a forma de quem olha, mas nunca acerta.",
     "Creature design: Mercúrea, a LEGENDARY SWAMP and METAL being, made of living liquid metal. A graceful figure rises from one round "
     "thick puddle of the same metal, which is part of its body and replaces the legs. The surface is mirror silver with clean flat "
     "reflections in violet and moss green, like oil over water. One shoulder is much bigger than the other and ends in a large "
     "smooth wave-shaped arm; the other arm is thin with four long fingers. The head is a drop turned upside down, with no mouth, and "
     "it has three eyes of different sizes in a diagonal line, all bright green. Two thick drops stretch from the back like short "
     "wings, still attached to the body. Mood: fluid, curious, unsettling, never the same twice."),
]


# Míticas novas: uma para cada tipo que ficou sem depois de 24/12 (Forjarca, Invictor, Infinarco, Heptárion e Grimórix subiram).
MARCA = (" The mark of the mythic beings: one small four-pointed star of solid gold on the forehead or the center of the face. "
         "This is a MYTHIC being, above the legendary ones: the silhouette must be simple to read from far away, solemn and unique.")
MITICAS = [
    ("luamar", "Luamar", ["agua", "neutro"], "A menor de todas as míticas. Ela segura a lua, e o mar inteiro obedece.",
     "Creature design: Luamar, a MYTHIC WATER being, the smallest of the mythic ones and the most powerful. A delicate figure the size "
     "of a child, sitting upright on the crest of one single frozen-in-time wave, which is part of its body and replaces the legs. "
     "Skin like pearl, white with soft blue reflections. With both arms it embraces a full moon as big as its own torso, pale "
     "silver with few craters. The head is smooth and slightly wide, with no ears and no mouth, two large eyes in dark blue "
     "with a thin silver crescent inside each one. From the back of the head flow two very long wide ribbons of sea water that "
     "circle the moon and join each other behind it. Mood: gentle, sleepless, the whole sea holding its breath."),
    ("ibirael", "Ibirael", ["floresta"], "A primeira semente do mundo ainda está no peito dele. É por isso que as florestas voltam.",
     "Creature design: Ibirael, a MYTHIC FOREST being, tall, thin and ancient, standing with long arms open at the sides. The body "
     "is smooth pale wood that twists upwards like two trunks grown together, narrow waist, legs that end in fine roots. The chest is "
     "an open hollow, and in it floats, held by thin vines, one glowing golden-green seed: the brightest point of the design. The head "
     "is a long smooth oval of white wood with no mouth, two thin horizontal eyes of green light, and from it rise two "
     "wide symmetrical branches that curve and almost touch above, forming a circle, with small young leaves on one side and dry "
     "golden leaves on the other. Moss covers the shoulders like a short cape. Mood: solemn, kind, the beginning and the end of the "
     "forest."),
    ("neveter", "Nevéter", ["neve"], "O silêncio antes da nevasca tem corpo. Quem o viu diz que o mundo ficou sem som.",
     "Creature design: Nevéter, a MYTHIC SNOW being, an entity and not an animal. A tall floating figure shaped like a bell: a long "
     "robe made of large layered plates of clear ice, pale blue with white edges, opening wide at the bottom, with nothing below it. "
     "There are no legs. Two pairs of slender white arms come from under the plates: the upper pair crossed over the chest, the lower "
     "pair open with the palms up. The face is a perfect smooth white oval with two closed eyelids drawn as thin violet lines, no nose "
     "and no mouth. Behind the head, and touching it, opens one giant six-pointed snowflake of ice, as wide as the robe, simple "
     "and symmetrical. Inside the ice of the robe there is a deep violet glow. Mood: absolute silence, beautiful and frightening."),
    ("fatualia", "Fatuália", ["pantano"], "As luzes que perdem os viajantes no brejo são os dedos dela, chamando.",
     "Creature design: Fatuália, a MYTHIC SWAMP being, a spirit of the lights that appear over the marsh at night. A tall bent figure "
     "of dense violet mist, drawn as solid clean curls, with a narrow waist and a long body that dissolves below into three thick "
     "tails of mist. In the middle of the chest there is a cage of thin black roots with one large teal flame inside, the heart of the "
     "design. The face is a smooth porcelain mask, pale green, with one crack repaired by moss, two round empty eyes with a small teal "
     "light in each, and a serene closed smile. A wide hood of dark lily leaves covers the head. Very long thin arms, with five "
     "fingers, and at each fingertip of the raised hand burns a small teal flame attached to it. No gore. Mood: hypnotic, elegant, "
     "dangerous to follow."),
    ("cumulux", "Cumulux", ["eletrico", "vento"], "Não tem rosto de bicho nem de gente. É a tempestade decidindo que forma vai ter.",
     "Creature design: Cumulux, a MYTHIC ELECTRIC and WIND being, a beast that matches no real animal, running on the air. Powerful "
     "chest, thin waist, two strong front limbs with four long fingers and two back limbs that end in points of golden light. The "
     "skin is smooth and dark slate-blue, almost black, with no fur. Over the shoulders and the back it carries one great mantle of dense "
     "white and grey storm cloud, in clean rounded solid shapes, attached to the body and trailing behind. The head is a smooth "
     "wedge with no mouth and no ears, two narrow white eyes and two long horns shaped like golden lightning bolts that sweep "
     "backwards. In the center of the chest there is a round spiral like the eye of a hurricane, teal and white. Mood: "
     "unstoppable, noble, the sky coming down."),
    ("nuliria", "Nulíria", ["neutro", "pantano"], "O pedaço de noite que sobrou quando as estrelas foram distribuídas.",
     "Creature design: Nulíria, a MYTHIC NEUTRAL and SWAMP being, a being of pure emptiness. A tall, wide cloaked silhouette whose body "
     "is a window to outer space: flat deep black-violet, with a few small white stars and one single violet nebula across the "
     "chest, always inside a clean, thin, pale lilac outline. The cloak opens at the bottom in five long pointed tips. There "
     "are no legs. Two thin arms of the same night come out of the cloak and hold, in front of the chest, one thin silver ring, with "
     "nothing inside it. The face is one smooth mask the color of bone, long and narrow, with two vertical closed slits for eyes and no "
     "mouth. Two tall curved points rise from the hood like a new moon. Mood: endless, calm, not evil, only older than light."),
    ("zenitar", "Zenitar", ["fogo", "eletrico"], "Pequeno como uma criança, com as mãos que penduraram a primeira estrela no céu.",
     "Creature design: Zenitar, a MYTHIC FIRE and ELECTRIC being, tiny and colossal at the same time. In the middle sits a small slim "
     "figure with smooth deep-red skin and crossed legs, eyes closed, with a calm smooth face with no mouth. From its shoulders "
     "grow two thin arms that become, at the end, two gigantic open hands of black volcanic rock with glowing orange cracks, each hand "
     "bigger than the whole body. The hands are turned up at both sides, and between them, right above the head and touching the "
     "fingertips, shines one round star of solid yellow-white light with eight short rays. A long tail of clean orange flame "
     "leaves the back and curls around the seat of the figure. Mood: humble, cosmic, the one who lights the sky."),
]
MITICAS = [(i, n, els, ideia, pedido + MARCA) for i, n, els, ideia, pedido in MITICAS]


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
        return f'''<article id="{i}"><div class="tipo" style="background:{fundo}"><h3>{e(n)}</h3><p>{" e ".join(NOMES[x] for x in els)} · {JEITO[i]}</p></div>
<div class="txt"><p>{e(ideia)}</p><div class="rot"><span>Prompt</span><button data-alvo="p-{i}">Copiar prompt</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre></div></article>'''

    def atalhos(lista):
        return "".join(f'<a href="#{f[0]}">{e(f[1])}</a>' for f in lista)
    refs = "".join(f'<figure><img src="{base.imagem(x, 384)}" alt="{n}"><figcaption>{n}</figcaption><code>{x}.png</code></figure>'
                   for x, n in (("infinarco", "Infinarco"), ("brumorfo", "Brumorfo")))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lendárias e míticas novas: prompts</title>
<meta name="claude:search" content="{len(NOVAS) + len(MITICAS)} prompts prontos para copiar no Google Flow: criaturas lendárias e míticas originais do Místicos, com a contagem por tipo.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>{css}
.ini{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:26px;margin-bottom:34px;align-items:start}}
table{{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}}caption{{text-align:left;font-weight:700;padding-bottom:6px}}
th,td{{padding:7px 8px;border-bottom:1px solid var(--lin);text-align:right}}th:first-child{{text-align:left}}
.refs{{display:grid;grid-template-columns:1fr 1fr;gap:10px;background:#2a1f52;color:#fff;border-radius:14px;padding:14px}}
.tipo{{border-radius:14px;padding:26px 20px;color:#fff;text-shadow:0 1px 4px #000c}}.tipo p{{margin:6px 0 0;font-weight:700}}
.tipo h3{{font-family:"Baloo 2",system-ui,sans-serif;font-size:32px;line-height:1.05;margin:0}}
section{{margin-top:38px}}section>p{{max-width:68ch;margin:8px 0 14px}}
.atalhos{{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:22px}}.atalhos a{{display:inline-flex;align-items:center;min-height:44px;padding:0 14px;border:2px solid var(--lin);border-radius:10px;color:inherit;font-weight:700;text-decoration:none}}.atalhos a:hover{{background:var(--pre)}}
@media(max-width:860px){{.ini{{grid-template-columns:minmax(0,1fr)}}}}
</style></head><body>
<header class="topo"><div><h1>Lendárias e míticas novas</h1><p>O jogo tem {nl} lendárias e {nm} míticas. Aqui estão os prompts de {len(NOVAS)} lendárias, para os tipos que têm poucas, e de {len(MITICAS)} míticas, para que nenhum tipo fique sem a sua. Todas são seres raros e originais, que ninguém confunde com um bicho comum: umas pequenas, outras altas, outras nem corpo de criatura têm.</p></div></header>
<main><div class="ini"><table><caption>Por tipo: as de hoje e, com +, as novas daqui. Quem tem dois tipos conta nos dois.</caption><thead><tr><th scope="col">Tipo</th><th scope="col">Lendárias</th><th scope="col">Míticas</th><th scope="col">Total</th></tr></thead><tbody>{linhas}</tbody></table>
<div><ol><li>Anexe estas duas imagens, só como referência de traço. Elas estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</li><li>Copie o prompt e gere no Flow em formato quadrado (1:1), com fundo branco. Gere três ou quatro e fique com a melhor.</li><li>Mande a escolhida na conversa. Eu recorto, mostro como fica e ela só entra no jogo depois do seu ok.</li></ol><div class="refs">{refs}</div></div></div>
<section><h2>Lendárias</h2><p>Chegam a 4.450 de PM. Aparecem na grama, do nível 30 em diante, e nas raids de 4 e 5 estrelas.</p><nav class="atalhos" aria-label="Lendárias">{atalhos(NOVAS)}</nav>{"".join(cartao(*f) for f in NOVAS)}</section>
<section><h2>Míticas</h2><p>As mais fortes do jogo, de 4.600 a 4.800 de PM. Só vêm na Fenda Mítica, uma por semana, do nível 40 em diante. As novas levam uma estrela dourada de quatro pontas no rosto.</p><nav class="atalhos" aria-label="Míticas">{atalhos(MITICAS)}</nav>{"".join(cartao(*f) for f in MITICAS)}</section></main>
{js}
</body></html>'''


def documento():
    c = contagem()
    s = (f"# Lendárias e míticas novas: contagem e prompts\n\nPedido do dono em 24/12. Hoje são {c['lendaria'][0]} lendárias e {c['mitica'][0]} míticas. "
         "Nenhuma destas entra no jogo sem o ok dele na arte.\n"
         "Página: `docs/arte/lendarias-novas-flow.html`. Anexar só como referência de traço: `infinarco.png` e `brumorfo.png`.\n\n"
         "| Tipo | Lendárias (hoje +novas) | Míticas (hoje +novas) |\n|---|---|---|\n")
    for k in _ordem(c):
        s += f"| {NOMES[k]} | {_mais(c['lendaria'][1][k], c['lendaria'][2][k])} | {_mais(c['mitica'][1][k], c['mitica'][2][k])} |\n"
    for titulo, lista in (("Lendárias", NOVAS), ("Míticas", MITICAS)):
        s += f"\n## {titulo}\n"
        for i, n, els, ideia, pedido in lista:
            s += f"\n### {n} ({' e '.join(NOMES[x] for x in els)}, {JEITO[i]})\n\n{ideia}\n\nPara converter: `misticos sprite <arquivo> {i}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    p = os.path.join(base.DOCS, "lendarias-novas-flow.html")
    open(p, "w", encoding="utf-8").write(pagina())
    open(os.path.join(base.DOCS, "lendarias-novas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(p) // 1024, "KB", contagem())
