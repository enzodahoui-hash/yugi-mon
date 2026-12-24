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


def contagem():
    esp = json.load(open(os.path.join(RAIZ, "jogo", "data", "especies.json"), encoding="utf-8"))["especies"]
    lend = {k: v for k, v in esp.items() if v["raridade"] in ("lendaria", "suprema")}
    hoje = collections.Counter(el for v in lend.values() for el in v["elementos"])
    novas = collections.Counter(el for f in NOVAS for el in f[2])
    return len(lend), hoje, novas


def pagina():
    e = html.escape
    total, hoje, novas = contagem()
    css = re.search(r"<style>(.*?)</style>", base.pagina(), re.S).group(1)
    js = re.search(r"<script>.*?</script>", base.pagina(), re.S).group(0)
    linhas = "".join(
        f'<tr><th scope="row">{NOMES[k]}</th><td>{hoje[k]}</td><td>{"+%d" % novas[k] if novas[k] else ""}</td><td><b>{hoje[k] + novas[k]}</b></td></tr>'
        for k in sorted(CORES, key=lambda k: hoje[k]))
    cartoes = ""
    for i, n, els, ideia, pedido in NOVAS:
        fundo = f"linear-gradient(135deg,{CORES[els[0]]} 50%,{CORES[els[1]]} 50%)"
        cartoes += f'''<article id="{i}"><div class="tipo" style="background:{fundo}"><h2>{e(n)}</h2><p>{" e ".join(NOMES[x] for x in els)}</p></div>
<div class="txt"><p>{e(ideia)}</p><div class="rot"><span>Prompt</span><button data-alvo="p-{i}">Copiar prompt</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre></div></article>'''
    refs = "".join(f'<figure><img src="{base.imagem(x, 384)}" alt="{n}"><figcaption>{n}</figcaption><code>{x}.png</code></figure>'
                   for x, n in (("jaguaraz", "Jaguaraz"), ("abissalena", "Abissalena")))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lendárias novas: contagem e prompts</title>
<meta name="claude:search" content="Contagem das lendárias por tipo e sete prompts prontos para copiar no Google Flow ou no ChatGPT, com criaturas lendárias originais para os tipos que têm poucas: Elétrico, Água, Neve, Floresta e Metal.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>{css}
.ini{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:26px;margin-bottom:34px;align-items:start}}
table{{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}}caption{{text-align:left;font-weight:700;padding-bottom:6px}}
th,td{{padding:7px 8px;border-bottom:1px solid var(--lin);text-align:right}}th:first-child{{text-align:left}}
.refs{{display:grid;grid-template-columns:1fr 1fr;gap:10px;background:#2a1f52;color:#fff;border-radius:14px;padding:14px}}
.tipo{{border-radius:14px;padding:26px 20px;color:#fff;text-shadow:0 1px 4px #000c}}.tipo p{{margin:6px 0 0;font-weight:700}}
@media(max-width:860px){{.ini{{grid-template-columns:minmax(0,1fr)}}}}
</style></head><body>
<header class="topo"><div><h1>Mais lendárias, nos tipos que faltam</h1><p>O jogo tem {total} hoje. Elétrico tem só uma, e as duas de Água também são de Neve. Estas sete completam os tipos fracos e nenhuma repete uma dupla de tipos que já existe.</p></div></header>
<main><div class="ini"><table><caption>Lendárias por tipo (cada uma conta nos dois tipos dela)</caption><thead><tr><th scope="col">Tipo</th><th scope="col">Hoje</th><th scope="col">Novas</th><th scope="col">Total</th></tr></thead><tbody>{linhas}</tbody></table>
<div><ol><li>Anexe estas duas imagens, só como referência de traço. Elas estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</li><li>Copie o prompt e gere em formato quadrado, com fundo branco. Gere três ou quatro e fique com a melhor.</li><li>Mande a escolhida na conversa. Eu recorto, mostro como fica e ela só entra no jogo depois do seu ok.</li></ol><div class="refs">{refs}</div></div></div>
{cartoes}</main>
{js}
</body></html>'''


def documento():
    total, hoje, novas = contagem()
    s = (f"# Lendárias novas: contagem e prompts\n\nPedido do dono em 24/12. Hoje são {total}. Nenhuma destas entra no jogo sem o ok dele na arte.\n"
         "Página: `docs/arte/lendarias-novas-flow.html`. Anexar só como referência de traço: `jaguaraz.png` e `abissalena.png`.\n\n"
         "| Tipo | Hoje | Novas |\n|---|---|---|\n")
    for k in sorted(CORES, key=lambda k: hoje[k]):
        s += f"| {NOMES[k]} | {hoje[k]} | {novas[k] or ''} |\n"
    for i, n, els, ideia, pedido in NOVAS:
        s += f"\n## {n} ({' e '.join(NOMES[x] for x in els)})\n\n{ideia}\n\nPara converter: `misticos sprite <arquivo> {i}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    p = os.path.join(base.DOCS, "lendarias-novas-flow.html")
    open(p, "w", encoding="utf-8").write(pagina())
    open(os.path.join(base.DOCS, "lendarias-novas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(p) // 1024, "KB", contagem())
