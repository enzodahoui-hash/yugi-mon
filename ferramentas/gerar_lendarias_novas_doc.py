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
    "The ATTACHED images are two legendary creatures of the same game. Use them ONLY as the reference for the drawing style: "
    "line weight, shading, level of detail and finish. Do NOT copy their animals, colors or poses.\n\n"
    + base.ESTILO.split("\n\n", 1)[1])
CORES = {"fogo": "#c4451f", "agua": "#1f78c1", "floresta": "#2f8547", "pedra": "#86684a", "vento": "#3c8f92", "neve": "#4f7fb8",
         "pantano": "#72508f", "eletrico": "#9c7400", "metal": "#5d6b7a", "neutro": "#6a5a86"}
NOMES = {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento", "neve": "Neve",
         "pantano": "Pântano", "eletrico": "Elétrico", "metal": "Metal", "neutro": "Neutro"}

# id, nome, elementos, por que, pedido
NOVAS = [
    ("trovarraia", "Trovarraia", ["agua", "eletrico"], "A arraia que voa por dentro da tempestade. Primeira de Água sem Neve.",
     "Creature design: Trovarraia, a LEGENDARY WATER and ELECTRIC creature, inspired by the giant manta ray. A colossal ray "
     "gliding in the air as if the sky were the sea, body tilted, both wide wing-fins curved upward, their trailing edges torn "
     "like storm clouds. Deep navy back with a pattern of golden lightning veins that branch from the spine to the wing tips, "
     "pearl-white belly with gill lines in bright yellow. Two curled horn-like fins at the front of the head, calm wise amber "
     "eyes set wide apart. A very long whip tail, thin and segmented, ending in a forked golden spark-shaped fin. Three short "
     "ribbons of clear stylised water trail from each wing, attached to the body. Mood: silent, immense, electric."),
    ("tamandurai", "Tamandurai", ["eletrico", "metal"], "O tamanduá-bandeira com cauda de fios de cobre: a silhueta mais diferente da lista.",
     "Creature design: Tamandurai, a LEGENDARY ELECTRIC and METAL creature, inspired by the Brazilian giant anteater. A tall, "
     "powerful anteater standing on its hind legs, very long curved snout covered by a polished steel mask with one thin yellow "
     "line. Charcoal and silver fur, a bold diagonal black band edged in white across the chest. Huge forearms with three long "
     "curved claws of bright steel. Its enormous fan tail is made of thick strands of copper wire and dark fur, spread open like a "
     "banner, with yellow electric arcs drawn as clean solid shapes between the strands. Narrow glowing yellow eyes. Pose: arms "
     "open, claws ready, the tail as a huge fan behind the body."),
    ("boreluz", "Boreluz", ["neve", "eletrico"], "A coruja da aurora boreal: as asas abertas são o céu do norte.",
     "Creature design: Boreluz, a LEGENDARY SNOW and ELECTRIC creature, inspired by a great snowy owl. A majestic owl in a "
     "frontal 3/4 landing pose with both wings wide open. Snow-white body with pale blue shadows, heart-shaped face, two large "
     "round eyes in electric yellow. The inside of the wings shows an aurora: clean flat bands of teal, green and violet that "
     "follow the feathers, each long feather ending in an ice tip. Two brow tufts shaped like icicles. Strong feathered legs with "
     "dark blue talons. A long tail of ribbon feathers in the same aurora bands. Mood: silent, noble, unreal."),
    ("sucuriara", "Sucuriara", ["agua", "floresta"], "A sucuri-mãe dos rios: uma mata inteira cresce nas costas dela.",
     "Creature design: Sucuriara, a LEGENDARY WATER and FOREST creature, inspired by the giant anaconda. An immense, very thick "
     "serpent coiled in two wide loops, head raised high. Olive-green scales with dark oval patches that look like still river "
     "pools, belly in light aqua. A small living rainforest grows along its back: ferns, moss, broad leaves and three giant "
     "water-lily pads with one pink flower behind the head. Two streams of clear stylised water fall from the coils like short "
     "waterfalls, drawn as solid clean shapes attached to the body. Calm emerald eyes, short bone whiskers. Mood: motherly, "
     "ancient, dangerous when woken."),
    ("araucarion", "Araucarion", ["neve", "floresta"], "A preguiça-gigante da era do gelo, com araucárias nevadas nas costas.",
     "Creature design: Araucarion, a LEGENDARY SNOW and FOREST creature, inspired by the extinct giant ground sloth. A towering, "
     "heavy ground sloth standing upright, long arms resting forward, huge curved claws of dark wood. Thick shaggy fur in warm "
     "brown at the bottom fading to frosted white on the shoulders. Three Brazilian araucaria pines, with flat umbrella-shaped "
     "crowns covered in snow, grow from its back and shoulders like a mountain ridge. Pine cones and green moss hang in the fur of "
     "the forearms. Kind, sleepy face with small bright ice-blue eyes and a frost-covered beard. Mood: slow, gentle giant, as old "
     "as the mountain."),
    ("manguezor", "Manguezor", ["agua", "metal"], "O caranguejo colossal que veste os navios que afundou.",
     "Creature design: Manguezor, a LEGENDARY WATER and METAL creature, inspired by the Brazilian mangrove crab. A colossal crab "
     "whose shell is armored with riveted plates of dark bronze and sea-green patina, taken from sunken ships. One giant claw is "
     "shaped like a ship's anchor in polished steel, the other is smaller and sharp. Blue-teal legs, thick and jointed, planted "
     "wide. On top of the shell there is one round ship porthole that glows turquoise, and mangrove roots hold the plates "
     "together. Two short eye stalks with stern orange eyes, a beard of small dark barnacles. Pose: the anchor claw raised, body "
     "low and unmovable."),
    ("uirapura", "Uirapurã", ["floresta", "vento"], "O pássaro que faz a mata calar para ouvir. Pequeno na lenda, imenso aqui.",
     "Creature design: Uirapurã, a LEGENDARY FOREST and WIND creature, inspired by the uirapuru, the singing bird of the Amazon "
     "rainforest. An elegant bird as tall as a horse, singing with the beak open and head thrown back. Ember-orange head and "
     "chest, dark green body, wings half open whose feathers turn into real leaves near the tips. A very long tail of flowing "
     "feathers and vines that curls around the body in one spiral, like a musical ribbon carried by the wind. Pale teal wind "
     "patterns engraved on the wings. A small crest of three young leaves. Mood: joyful, sacred, weightless."),
]


# Míticas novas: uma para cada tipo que ficou sem depois de 24/12 (Forjarca, Invictor, Infinarco, Heptárion e Grimórix subiram).
MARCA = (" The mark of the mythic creatures: one single thin ring of solid gold, with a clean outline, floating behind the head "
         "and partly covered by it. This is a MYTHIC creature, above the legendary ones: the silhouette must be simple to read "
         "from far away, grand and unique.")
MITICAS = [
    ("nautiluar", "Nautiluar", ["agua", "neutro"], "O náutilo que carrega a lua na concha e puxa as marés do mundo.",
     "Creature design: Nautiluar, a MYTHIC WATER creature, inspired by the nautilus. A colossal nautilus floating upright, seen from "
     "the side. Its huge round spiral shell looks like a full moon: pearl-white with soft grey-blue craters, and a deep-blue "
     "spiral band where the shell opens. From the opening comes a noble head with one large calm silver eye on the visible side, a "
     "hood of dark navy skin and a beard of ten long curling tentacles, deep blue at the base and turquoise at the tips. A wide ring "
     "of clear stylised sea water, one solid clean shape, circles the shell and touches it, like the tide around the moon. Small "
     "coral branches grow on the lower edge of the shell. Mood: silent, ancient, in command of every sea."),
    ("antauma", "Antaúma", ["floresta"], "A anta que carrega a samaúma, a maior árvore da mata. Onde ela pisa, nasce floresta.",
     "Creature design: Antaúma, a MYTHIC FOREST creature, inspired by the Brazilian tapir and the giant kapok tree. A colossal tapir "
     "standing on four legs like a hill, short flexible trunk raised. Its body is dark brown bark with deep green moss on the back, "
     "and the four legs spread at the bottom into wide flat buttress roots, like the base of a kapok tree. On its back grows one "
     "single enormous round tree crown, dense, in three clean tones of green, with a few golden blossoms. Glowing gold-green lines "
     "run up the bark like sap. Gentle, wise golden eyes, rounded ears edged with leaves, two hanging vines at each side of the "
     "neck. Mood: motherly, unshakable, the forest itself walking."),
    ("pavonevasca", "Pavonevasca", ["neve"], "O pavão branco que abre a cauda e o inverno começa.",
     "Creature design: Pavonevasca, a MYTHIC SNOW creature, inspired by the white peacock. A tall, slender peacock facing the viewer "
     "in 3/4 view with the tail fully open behind the body. The open tail forms one perfect giant six-pointed snowflake: every long "
     "feather is a branch of clear ice, pale blue with white edges, and each tip has a round eye-shaped gem in deep sapphire. "
     "Snow-white body with soft lilac shadows, a long elegant neck with a collar of frost crystals, a crest of five thin ice "
     "needles, cold violet eyes with a calm proud look, silver legs and talons. Mood: beautiful, cold, absolute silence before the "
     "blizzard."),
    ("lacrauna", "Lacraúna", ["pantano"], "A lacraia que mora debaixo de todos os pântanos. As luzes na névoa são as costas dela.",
     "Creature design: Lacraúna, a MYTHIC SWAMP creature, inspired by the giant centipede. An immense armored centipede rising from "
     "one wide coil, the front third of the body lifted high like a cobra. Glossy plates of black and deep purple with moss-green "
     "edges, many short strong legs in dark amber, all clearly separated. Along its back grows one row of large glowing mushrooms in "
     "teal and pale green, like lanterns, bigger near the head. The head has a broad smooth mask-like plate shaped like a crown, two "
     "long curved antennae, two calm glowing green eyes and a pair of rounded mandibles. Two thick curls of stylised violet mist, "
     "solid clean shapes, touch the coil. No gore, no drool. Mood: a queen of the deep mud, slow and sure."),
    ("trombonimbo", "Trombonimbo", ["eletrico", "vento"], "O elefante feito de tempestade: a tromba é um tornado e as orelhas são nuvens de raio.",
     "Creature design: Trombonimbo, a MYTHIC ELECTRIC and WIND creature, inspired by the elephant and the storm cloud. A gigantic "
     "elephant walking forward in 3/4 view, body in dark slate blue with the back rising into dense rounded storm clouds, drawn as "
     "clean solid shapes attached to the body. The two huge open ears are thunderclouds with golden lightning veins inside. The long "
     "raised trunk turns into a small spiral tornado at the end, pale grey-blue, with clear bands. Two long tusks shaped like "
     "polished golden lightning bolts. The four heavy legs end in bright yellow glowing toes that leave short solid sparks. White "
     "glowing eyes under a strong brow. Mood: the storm arriving, powerful, noble, never angry."),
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
        return f'''<article id="{i}"><div class="tipo" style="background:{fundo}"><h3>{e(n)}</h3><p>{" e ".join(NOMES[x] for x in els)}</p></div>
<div class="txt"><p>{e(ideia)}</p><div class="rot"><span>Prompt</span><button data-alvo="p-{i}">Copiar prompt</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre></div></article>'''

    def atalhos(lista):
        return "".join(f'<a href="#{f[0]}">{e(f[1])}</a>' for f in lista)
    refs = "".join(f'<figure><img src="{base.imagem(x, 384)}" alt="{n}"><figcaption>{n}</figcaption><code>{x}.png</code></figure>'
                   for x, n in (("jaguaraz", "Jaguaraz"), ("abissalena", "Abissalena")))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lendárias e míticas novas: prompts</title>
<meta name="claude:search" content="Doze prompts prontos para copiar no Google Flow: sete criaturas lendárias e cinco míticas originais do Místicos, com a contagem por tipo.">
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
<header class="topo"><div><h1>Lendárias e míticas novas</h1><p>O jogo tem {nl} lendárias e {nm} míticas. Aqui estão os prompts de {len(NOVAS)} lendárias, para os tipos que têm poucas, e de {len(MITICAS)} míticas, uma para cada tipo que ainda não tem nenhuma.</p></div></header>
<main><div class="ini"><table><caption>Por tipo: as de hoje e, com +, as novas daqui. Quem tem dois tipos conta nos dois.</caption><thead><tr><th scope="col">Tipo</th><th scope="col">Lendárias</th><th scope="col">Míticas</th><th scope="col">Total</th></tr></thead><tbody>{linhas}</tbody></table>
<div><ol><li>Anexe estas duas imagens, só como referência de traço. Elas estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</li><li>Copie o prompt e gere no Flow em formato quadrado (1:1), com fundo branco. Gere três ou quatro e fique com a melhor.</li><li>Mande a escolhida na conversa. Eu recorto, mostro como fica e ela só entra no jogo depois do seu ok.</li></ol><div class="refs">{refs}</div></div></div>
<section><h2>Lendárias</h2><p>Chegam a 4.450 de PM. Aparecem na grama, do nível 30 em diante, e nas raids de 4 e 5 estrelas.</p><nav class="atalhos" aria-label="Lendárias">{atalhos(NOVAS)}</nav>{"".join(cartao(*f) for f in NOVAS)}</section>
<section><h2>Míticas</h2><p>As mais fortes do jogo, de 4.600 a 4.800 de PM. Só vêm na Fenda Mítica, uma por semana, do nível 40 em diante. As cinco novas levam um aro dourado atrás da cabeça.</p><nav class="atalhos" aria-label="Míticas">{atalhos(MITICAS)}</nav>{"".join(cartao(*f) for f in MITICAS)}</section></main>
{js}
</body></html>'''


def documento():
    c = contagem()
    s = (f"# Lendárias e míticas novas: contagem e prompts\n\nPedido do dono em 24/12. Hoje são {c['lendaria'][0]} lendárias e {c['mitica'][0]} míticas. "
         "Nenhuma destas entra no jogo sem o ok dele na arte.\n"
         "Página: `docs/arte/lendarias-novas-flow.html`. Anexar só como referência de traço: `jaguaraz.png` e `abissalena.png`.\n\n"
         "| Tipo | Lendárias (hoje +novas) | Míticas (hoje +novas) |\n|---|---|---|\n")
    for k in _ordem(c):
        s += f"| {NOMES[k]} | {_mais(c['lendaria'][1][k], c['lendaria'][2][k])} | {_mais(c['mitica'][1][k], c['mitica'][2][k])} |\n"
    for titulo, lista in (("Lendárias", NOVAS), ("Míticas", MITICAS)):
        s += f"\n## {titulo}\n"
        for i, n, els, ideia, pedido in lista:
            s += f"\n### {n} ({' e '.join(NOMES[x] for x in els)})\n\n{ideia}\n\nPara converter: `misticos sprite <arquivo> {i}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    p = os.path.join(base.DOCS, "lendarias-novas-flow.html")
    open(p, "w", encoding="utf-8").write(pagina())
    open(os.path.join(base.DOCS, "lendarias-novas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(p) // 1024, "KB", contagem())
