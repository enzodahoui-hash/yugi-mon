"""Página e documento com os prompts para refazer as 5 formas finais que nasceram por código.

Gera docs/arte/formas-finais-flow.html (página com as imagens dentro) e docs/arte/faltam-5-criaturas.md.
Uso: python3 ferramentas/gerar_formas_finais_doc.py
"""
import base64
import html
import io
import os

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(RAIZ, "jogo", "arte", "criaturas")
DOCS = os.path.join(RAIZ, "docs", "arte")

ESTILO = (
    "The ATTACHED image is the previous stage of this creature. Use it as the reference for the drawing style, the species, "
    "the face and the base colors, so both look like the same family drawn by the same artist. Do NOT copy its pose and do "
    "NOT simply enlarge it: this is the FINAL form, older, bigger, with a new silhouette.\n\n"
    "Art style (follow strictly): original 2D creature for a fantasy creature-collecting game, polished official-artwork "
    "quality, clean cel shading (1 base color + 2 shadow tones + 1 highlight per area), thick smooth dark outline (dark brown "
    "or dark navy, never pure black) that closes every shape, limited palette of 14-18 colors, confident anatomy with "
    "believable weight, big expressive eyes with one white highlight. Rich detail in 2 or 3 focal areas only and calm surfaces "
    "elsewhere, so it still reads at 128x128 pixels. Every part must grow naturally from the body: no floating pieces, no "
    "pasted or repeated parts, no cut edges. Highest resolution available, sharp lines.\n\n"
    "Framing: square 1:1 image, one single creature, full body inside the frame with a small margin on every side (horns, "
    "tails and fins complete), centered, filling about 85% of the image, 3/4 view turned to the LEFT. Plain flat pure WHITE "
    "background, no ground, no cast shadow, no scenery, no loose particles, no text, no frame, no signature. Forbidden: "
    "photorealism, 3D render, painterly look, glow bloom, blur. Must be ORIGINAL, not resembling any existing game or show.")

# id, nome, id anterior, nome anterior, elementos, cor do painel, a ideia em português, pedido
FORMAS = [
    ("trovascao", "Trovascão", "faiscao", "Faiscão", "Elétrico e Pedra", "#e3b01c",
     "O cão-montanha que segura a tempestade: a juba virou nuvem carregada e a pedra nasce do próprio corpo, como serra.",
     "Creature design: Trovascão, an ELECTRIC and STONE creature, final stage of 3, inspired by the Brazilian bush dog. A "
     "massive, low and heavy guardian dog, broad chest, thick neck, short strong legs planted wide apart, big paws with stone "
     "claws. Dark russet fur, tan muzzle and paws, small round ears, bright blue eyes, an old scar crossing one eyebrow. Its "
     "mane is a rolling storm cloud of charcoal and russet fur, swept backwards, with jagged yellow and electric-blue streaks "
     "running through the locks. Slate rock grows out of its shoulders and spine like a small mountain ridge, embedded in the "
     "fur, with yellow quartz veins that look like lightning frozen in stone. One single thick tail, ending in a forked "
     "lightning-rod shape of yellow quartz. Pose: standing on guard, head low and forward, calm and unshakable."),
    ("voltaguacu", "Voltaguaçu", "poraquel", "Poraquel", "Elétrico e Água", "#1686d9",
     "O senhor do rio: um poraquê gigante, com uma nadadeira contínua que acende como a correnteza à noite.",
     "Creature design: Voltaguaçu, an ELECTRIC and WATER creature, final stage of 3, inspired by the Amazonian electric eel. A "
     "colossal river serpent with a long, thick, muscular body making one wide loop and rising in an S, broad flat head with a "
     "heavy jaw and stern eyes. Deep blue back, cream belly with wide plates. One continuous ribbon fin runs from the forehead "
     "to the tip of the tail, tall like a sail behind the head, cyan with yellow edges and clear ribs. Along each side of the "
     "body, a row of round electric organs in golden yellow, from big near the neck to small at the tail, joined by a thin "
     "zigzag line. Two pairs of short strong side fins with yellow tips, held half open. Two long whiskers curling like water. "
     "A natural golden bone ridge on the brow, shaped like a simple crown. Pose: body coiled, head raised and looking down, "
     "majestic and dangerous."),
    ("saguitrao", "Saguitrão", "saguim", "Saguim", "Elétrico e Floresta", "#3f9d54",
     "O sagui adulto e acrobata: corpo comprido, uma cauda enorme em espiral de mola e folhas vivas no pelo.",
     "Creature design: Saguitrão, an ELECTRIC and FOREST creature, final stage of 2, inspired by the Brazilian marmoset. An "
     "agile adult monkey with long arms, long legs and clever hands, much taller and leaner than the previous stage. Grey fur "
     "with a lighter face mask, huge bright eyes, a mischievous half smile, small yellow bolt marks on the cheeks. Big white "
     "fan-shaped ear tufts with zigzag yellow tips, a swept-back crest of navy and blue fur. ONE enormous tail, thicker than "
     "its body, ringed in grey, navy and electric blue, coiled in a spiral like a charged spring behind it. A mantle of living "
     "green leaves grows from its shoulders and forearms like feathers, with one small yellow flower bud on the chest. Pose: "
     "crouched on feet and one hand, the other hand raised with open fingers, body twisted, ready to leap."),
    ("capriforte", "Capriforte", "caprocha", "Caprocha", "Pedra e Vento", "#8a6a4e",
     "A cabra que virou montanha: chifres de granito esculpidos pelo vento e a pelagem soprada para um lado só.",
     "Creature design: Capriforte, a STONE and WIND creature, final stage of 3, inspired by the mountain goat. A towering, "
     "powerful ibex with a deep chest, arched neck and strong legs on split stone hooves. Two gigantic horns of layered "
     "granite sweep up and back in a wide open curve, carved by the wind with spiral grooves and one natural hole through each "
     "horn. Long shaggy cream-white coat blown to one side as if a gale never stops, ending in curled wind-shaped tips with "
     "pale teal shadows. Granite plates cover the brow, shoulders and knees like worn cliff rock, with a few small teal "
     "crystals in the cracks. A long braided beard of fur ending in a grey stone. Amber eyes, wise and stern. Pose: front "
     "hooves up on one small rock that is part of the creature's own stone, chest out, head high, looking over a valley."),
    ("glacivulpe", "Glacivulpe", "nevulpe", "Nevulpe", "Neve", "#5d8fc4",
     "A raposa duelista do inverno: uma cauda única em meia-lua de geleira e um manto de neve jogado no ombro.",
     "Creature design: Glacivulpe, a SNOW creature, final stage of 3, inspired by the arctic fox. A tall, slender, noble fox "
     "with long legs and a proud neck, like a winter duelist. White fur with pale blue shadows, steel-blue lower legs like "
     "boots, narrow calm eyes in deep violet, thin blue frost markings on the face. A heavy asymmetrical mantle of snow-white "
     "fur is thrown over one shoulder and falls in thick pointed locks, held by one curved clasp of clear ice. ONE huge tail "
     "that rises behind the body in a crescent-moon shape: soft fur at the base turning into layered glacier ice at the outer "
     "edge, with clean facets in three blues. Ears long and pointed with ice tips. No crown, no gems. Pose: one front paw "
     "lifted, chin up, head slightly turned, serene and unbeaten."),
]


def imagem(nome, lado):
    im = Image.open(os.path.join(ARTE, nome + ".png")).convert("RGBA").resize((lado, lado), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "WEBP", quality=90)
    return "data:image/webp;base64," + base64.b64encode(b.getvalue()).decode()


def pagina():
    e = html.escape
    fotos = {x: imagem(x, 512) for f in FORMAS for x in (f[0], f[2])}
    cartoes = ""
    for i, n, a, an, el, c, mudou, pedido in FORMAS:
        cartoes += f'''<article id="{i}"><div class="par" style="background:{c}">
<figure><img src="{fotos[a]}" alt="{e(an)}"><figcaption>Anexe esta: {e(an)}</figcaption><code>{a}.png</code></figure>
<figure><img class="hoje" src="{fotos[i]}" alt="{e(n)}"><figcaption>Hoje no jogo: vai sair</figcaption></figure></div>
<div class="txt"><h2>{e(n)}</h2><p>{e(mudou)}</p>
<div class="rot"><span>Prompt</span><button data-alvo="p-{i}">Copiar prompt</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre></div></article>'''
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Formas finais: prompts novos</title>
<meta name="claude:search" content="Cinco prompts novos, prontos para copiar no Google Flow ou no ChatGPT, para refazer as formas finais de cinco criaturas originais de um RPG de fantasia. Cada uma traz a imagem da forma anterior para anexar, o desenho atual que vai sair e o texto do pedido. Painéis coloridos por elemento sobre violeta escuro.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#fff8ea,#17112e);--ink:light-dark(#22183a,#f1ebff);--mut:light-dark(#5a4f70,#bdb2da);--pre:light-dark(#f3e8cf,#0f0a22);--lin:light-dark(#dccba4,#40336f)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}html{{scroll-behavior:smooth}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 "Nunito Sans",system-ui,sans-serif;overflow-x:clip}}
.topo{{background:#1b1338;color:#f3ecff;padding:34px 16px 26px}}
.topo div,main{{max-width:1240px;margin:0 auto}}
h1,h2{{font-family:"Baloo 2",system-ui,sans-serif;line-height:1.05;margin:0}}
h1{{font-size:clamp(34px,6vw,52px);color:#ffd66b}}
.topo p{{max-width:66ch;margin:12px 0 0;color:#d9d0f3}}
main{{padding:30px 16px 56px}}
ol{{margin:0 0 30px;padding-left:22px;max-width:70ch}}li{{margin:5px 0}}
article{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:26px;padding:28px 0;border-top:2px solid var(--lin);align-items:start}}
.par{{display:grid;grid-template-columns:1fr 1fr;border-radius:14px;padding:16px 10px;color:#fff}}
figure{{margin:0;text-align:center}}figure img{{width:100%;height:auto}}
figcaption{{font-size:14px;font-weight:700;text-shadow:0 1px 3px #000a}}.hoje{{opacity:.55}}figure code{{font-size:14px}}
h2{{font-size:32px}}.txt p{{margin:8px 0 6px;max-width:68ch}}
.rot{{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;margin:12px 0 6px;color:var(--mut);font-size:15px}}
pre{{margin:0;background:var(--pre);border-radius:10px;padding:14px;white-space:pre-wrap;overflow-wrap:anywhere;font:14px/1.5 ui-monospace,Consolas,monospace}}
button{{min-height:44px;padding:0 16px;border:0;border-radius:10px;background:#4a2f9c;color:#fff;font:700 15px "Nunito Sans",sans-serif;cursor:pointer}}
button:hover{{background:#5d3fbd}}button:focus-visible,a:focus-visible{{outline:3px solid #ffd66b;outline-offset:2px}}code{{overflow-wrap:anywhere}}
@media(max-width:860px){{article{{grid-template-columns:minmax(0,1fr);gap:16px}}}}
@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}}}
</style></head><body>
<header class="topo"><div><h1>As cinco formas finais, refeitas</h1><p>As que estão no jogo hoje foram montadas por código com pedaços da forma anterior, e dá para ver a colagem. Estes prompts são novos: cada criatura ganhou uma ideia própria e outra silhueta.</p></div></header>
<main><ol><li>Anexe no Flow ou no ChatGPT a imagem da forma anterior. Ela está na conversa e no seu PC, em <code>jogo\\arte\\criaturas</code>. Não anexe o desenho de hoje.</li><li>Copie o prompt e gere em formato quadrado, com fundo branco. Vale gerar três ou quatro e ficar com a melhor.</li><li>Mande a escolhida na conversa. Eu recorto, mostro como fica no jogo e só troco depois do seu ok.</li></ol>
{cartoes}</main>
<script>{{for(const b of document.querySelectorAll('button[data-alvo]'))b.addEventListener('click',async()=>{{const p=document.getElementById(b.dataset.alvo),t=b.textContent;try{{await navigator.clipboard.writeText(p.textContent);b.textContent='Copiado!'}}catch{{const r=document.createRange();r.selectNodeContents(p);const s=getSelection();s.removeAllRanges();s.addRange(r);b.textContent='Selecionado: Ctrl+C'}}setTimeout(()=>b.textContent=t,1600)}})}}</script>
</body></html>'''


def documento():
    s = ("# Formas finais: prompts para refazer as 5\n\nPedido do dono em 23/12: as cinco foram montadas por `ferramentas/gerar_formas_finais.py` com pedaços da\n"
         "forma anterior e vão ser trocadas. Anexe só a forma anterior (`jogo/arte/criaturas/`), gere quadrado com fundo BRANCO e\n"
         "mande na conversa; a arte só entra depois do ok dele. Página: `docs/arte/formas-finais-flow.html`.\n")
    for i, n, a, an, el, _c, ideia, pedido in FORMAS:
        s += f"\n## {n} ({el})\n\n{ideia}\n\nAnexar: `{a}.png` ({an}). Para converter: `misticos sprite <arquivo> {i}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    open(os.path.join(DOCS, "formas-finais-flow.html"), "w", encoding="utf-8").write(pagina())
    open(os.path.join(DOCS, "faltam-5-criaturas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(os.path.join(DOCS, "formas-finais-flow.html")) // 1024, "KB")
