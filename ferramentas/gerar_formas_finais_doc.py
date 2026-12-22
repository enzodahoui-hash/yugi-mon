"""Página e documento com a prévia e os pedidos de arte pintada das 5 formas finais.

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
    "Two images are ATTACHED. Image 1 is the previous stage of this creature: keep its face, colors and markings. "
    "Image 2 is a rough sketch of the final stage: keep its pose, silhouette and new body parts, but redraw everything "
    "as one clean finished illustration, with natural joins between the parts and no repeated or pasted pieces.\n\n"
    "Art style (follow strictly): original 2D creature for a fantasy creature-collecting game, clean cel shading (flat "
    "colors, 1 base + at most 2 shadow tones + 1 highlight per area), thick uniform dark outline (dark brown or dark navy, "
    "never pure black), limited palette of 12-16 colors, big simple readable shapes, big expressive eyes with one white "
    "highlight, clear silhouette that still reads at 128x128 pixels. Elemental effects attached to the body, no loose "
    "particles. Square 1:1 image, full body inside the frame, centered, filling about 85% of the image, 3/4 view turned to "
    "the LEFT, all feet visible. Plain flat pure WHITE background, no ground, no shadow, no scenery, no text, no frame, no "
    "signature. Forbidden: photorealism, 3D render, painterly look, glow bloom, blur. Must be ORIGINAL, not resembling any "
    "existing game or show.")

# id, nome, id anterior, nome anterior, elementos, cor do painel, o que mudou, pedido, opção do comando
FORMAS = [
    ("trovascao", "Trovascão", "faiscao", "Faiscão", "Elétrico e Pedra", "#e3b01c",
     "Juba tripla de tempestade, duas caudas de para-raios, armadura de pedra viva com cristais e a cicatriz de guardião.",
     "Creature design: Trovascão, an ELECTRIC and STONE creature, final stage of 3, inspired by the bush dog. A powerful "
     "adult beast on four strong legs: dark russet fur, tan muzzle and paws, small round ears with blue insides, bright blue "
     "eyes, a scar crossing one eyebrow. A huge storm mane in three layers of spikes with yellow and electric-blue tips. Two "
     "long thick tails, each ending in a big jagged yellow and blue bolt shape. Slate-grey rock armor over the shoulder, back "
     "and hip with yellow crystals growing out of it, and a small rock plate with one blue crystal on the forehead. Calm "
     "guardian pose.", "--buracos-abaixo=0.6"),
    ("voltaguacu", "Voltaguaçu", "poraquel", "Poraquel", "Elétrico e Água", "#1686d9",
     "Nadadeiras abertas em leque como asas, crista de elmo, chifres de raio e couraça dourada no peito.",
     "Creature design: Voltaguaçu, an ELECTRIC and WATER creature, final stage of 3, inspired by the electric eel. A "
     "majestic river serpent rising in an S shape on its coiled tail: deep blue body, cream belly, stern eyes. A tall crest "
     "like a helmet with three layers of cyan and yellow blades, two yellow zigzag horns on the forehead, two big fans of "
     "blue fins with yellow tips opened to the sides like wings, a golden chest armor of three V-shaped plates with one cyan "
     "crystal, a cyan ribbed fin running down the back. Proud commanding pose.", "--buracos-abaixo=0.6"),
    ("saguitrao", "Saguitrão", "saguim", "Saguim", "Elétrico e Floresta", "#3f9d54",
     "Orelhas enormes, crista de raios, três caudas listradas, colar e braceletes de folhas.",
     "Creature design: Saguitrão, an ELECTRIC and FOREST creature, final stage of 2, inspired by the marmoset. A bigger, "
     "longer-legged marmoset on four legs: grey fur, lighter face mask, big bright eyes, small yellow bolt marks on the "
     "cheeks. Very large ears with fluffy white tufts and a yellow zigzag tip on each one, a crest of three zigzag spikes "
     "(one yellow in the middle, two blue) on the head. Three long fluffy tails ringed in grey, navy and blue, opened like a "
     "fan. A collar of green leaves with one yellow crystal, and small leaf bracelets on the legs. Playful, quick pose.",
     "--buracos-abaixo=0.6"),
    ("capriforte", "Capriforte", "caprocha", "Caprocha", "Pedra e Vento", "#8a6a4e",
     "Chifres de granito gigantes, placas de rocha no corpo, cristais de vento nas costas e barba de pedra.",
     "Creature design: Capriforte, a STONE and WIND creature, final stage of 3, inspired by the mountain goat. A massive "
     "goat on four strong legs: shaggy cream-white coat, amber eyes, stern look, grey split hooves. Gigantic spiral horns "
     "made of segmented granite, bigger than the head. Granite plates over the shoulders, back and hip, three tall teal wind "
     "crystals growing along the spine, one small teal crystal on the forehead, a long pointed beard made of rock. Immovable "
     "mountain-guardian pose.", ""),
    ("glacivulpe", "Glacivulpe", "nevulpe", "Nevulpe", "Neve", "#5d8fc4",
     "Coroa e ombreira de gelo, espinhos no lombo, três caudas de neve e uma joia violeta na testa.",
     "Creature design: Glacivulpe, a SNOW creature, final stage of 3, inspired by the arctic fox. A tall elegant fox on four "
     "long slender legs: pure white fur with pale blue shadows, steel-blue lower legs, dark calm eyes, a swirling collar of "
     "snow around the neck. A crown of tall ice crystals behind the ears, a small violet gem on the forehead, an ice shoulder "
     "guard with hanging crystals, short ice spikes along the back, three huge flowing white tails with feathery ice-blue "
     "tips opened like a fan. Serene noble pose.", ""),
]


def imagem(nome, lado):
    im = Image.open(os.path.join(ARTE, nome + ".png")).convert("RGBA").resize((lado, lado), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "WEBP", quality=90)
    return "data:image/webp;base64," + base64.b64encode(b.getvalue()).decode()


def pagina():
    e = html.escape
    fotos = {x: imagem(x, 512) for f in FORMAS for x in (f[0], f[2])}
    vitrine = "".join(
        f'<a href="#{i}" style="background:{c}"><img src="{fotos[i]}" alt="{e(n)}"><b>{e(n)}</b><span>{e(el)}</span></a>'
        for i, n, _a, _an, el, c, *_ in FORMAS)
    cartoes = ""
    for i, n, a, an, el, c, mudou, pedido, op in FORMAS:
        arq = i + "_pintado.png"
        cmd = f"misticos sprite {arq} {i} {op}".strip()
        cartoes += f'''<article id="{i}"><div class="par" style="background:{c}">
<figure><img src="{fotos[a]}" alt="{e(an)}"><figcaption>Imagem 1: {e(an)}<code>{a}.png</code></figcaption></figure>
<figure><img src="{fotos[i]}" alt="{e(n)}"><figcaption>Imagem 2: {e(n)} hoje no jogo<code>{i}.png</code></figcaption></figure></div>
<div class="txt"><h2>{e(n)}</h2><p>{e(mudou)}</p>
<div class="rot"><span>Pedido para o Flow</span><button data-alvo="p-{i}">Copiar pedido</button></div><pre id="p-{i}">{e(pedido + chr(10) * 2 + ESTILO)}</pre>
<div class="rot"><span>Salve como <code>{arq}</code> e rode</span><button data-alvo="c-{i}">Copiar comando</button></div><pre id="c-{i}">{e(cmd)}</pre></div></article>'''
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Formas finais: prévia e pedidos</title>
<meta name="claude:search" content="Prévia de cinco criaturas originais em forma final para um RPG de fantasia e os pedidos de arte prontos para copiar no Google Flow. Cada criatura mostra a forma anterior, o desenho atual, o texto do pedido e o comando que põe a imagem no jogo. Painéis coloridos por elemento sobre violeta escuro.">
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
.vit{{display:grid;grid-template-columns:repeat(5,minmax(0,1fr))}}
.vit a{{color:#fff;text-decoration:none;text-align:center;padding:14px 8px 16px;display:flex;flex-direction:column;align-items:center;text-shadow:0 1px 3px #0009}}
.vit img{{width:min(100%,250px);height:auto;transition:transform .2s}}.vit a:hover img{{transform:translateY(-6px)}}
.vit b{{font:700 23px "Baloo 2",system-ui,sans-serif}}.vit span{{font-size:15px}}
main{{padding:30px 16px 56px}}
ol{{margin:0 0 30px;padding-left:22px;max-width:70ch}}li{{margin:5px 0}}
article{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:26px;padding:28px 0;border-top:2px solid var(--lin);align-items:start}}
.par{{display:grid;grid-template-columns:1fr 1fr;border-radius:14px;padding:16px 10px;color:#fff}}
figure{{margin:0;text-align:center}}figure img{{width:100%;height:auto}}
figcaption{{font-size:14px;font-weight:700;text-shadow:0 1px 3px #000a}}figcaption code{{display:block;font-weight:400}}
h2{{font-size:32px}}.txt p{{margin:8px 0 6px;max-width:68ch}}
.rot{{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;margin:12px 0 6px;color:var(--mut);font-size:15px}}
pre{{margin:0;background:var(--pre);border-radius:10px;padding:14px;white-space:pre-wrap;overflow-wrap:anywhere;font:14px/1.5 ui-monospace,Consolas,monospace}}
button{{min-height:44px;padding:0 16px;border:0;border-radius:10px;background:#4a2f9c;color:#fff;font:700 15px "Nunito Sans",sans-serif;cursor:pointer}}
button:hover{{background:#5d3fbd}}button:focus-visible,a:focus-visible{{outline:3px solid #ffd66b;outline-offset:2px}}code{{overflow-wrap:anywhere}}
@media(max-width:860px){{article{{grid-template-columns:minmax(0,1fr);gap:16px}}}}
@media(max-width:620px){{.vit{{grid-template-columns:repeat(6,minmax(0,1fr))}}.vit a{{grid-column:span 2}}.vit a:nth-child(-n+2){{grid-column:span 3}}.vit b{{font-size:19px}}}}
@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}.vit img{{transition:none}}}}
</style></head><body>
<header class="topo"><div><h1>As cinco formas finais</h1><p>Elas apareciam em sombra com um “?” porque não tinham desenho. Já têm: é assim que estão no jogo agora, montadas a partir da arte da forma anterior. Se quiser uma versão pintada, os pedidos estão prontos embaixo.</p></div></header>
<section class="vit">{vitrine}</section>
<main><ol><li>No Flow, anexe as duas imagens do cartão. Elas estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</li><li>Cole o pedido e gere em formato quadrado, com fundo branco.</li><li>Me mande a imagem aqui, ou salve na pasta do projeto, rode o comando e depois <code>misticos importar</code>.</li></ol>
{cartoes}</main>
<script>{{for(const b of document.querySelectorAll('button[data-alvo]'))b.addEventListener('click',async()=>{{const p=document.getElementById(b.dataset.alvo),t=b.textContent;try{{await navigator.clipboard.writeText(p.textContent);b.textContent='Copiado!'}}catch{{const r=document.createRange();r.selectNodeContents(p);const s=getSelection();s.removeAllRanges();s.addRange(r);b.textContent='Selecionado: Ctrl+C'}}setTimeout(()=>b.textContent=t,1600)}})}}</script>
</body></html>'''


def documento():
    s = ("# Formas finais: pedidos de arte pintada\n\nDesde 22/12 as 5 já têm desenho no jogo (antes apareciam em sombra com um \"?\"), montado por\n"
         "`ferramentas/gerar_formas_finais.py` a partir da arte da forma anterior. Estes pedidos servem para trocar por uma arte\n"
         "pintada. Anexe as duas imagens indicadas (`jogo/arte/criaturas/`), gere quadrado com fundo BRANCO e mande aqui.\n"
         "A página com a prévia é `docs/arte/formas-finais-flow.html`.\n")
    for i, n, a, an, el, _c, _m, pedido, op in FORMAS:
        s += f"\n## {n} ({el})\n\nAnexar: `{a}.png` ({an}) e `{i}.png`. Comando: `{f'misticos sprite {i}_pintado.png {i} {op}'.strip()}`\n\n```\n{pedido}\n\n{ESTILO}\n```\n"
    return s


if __name__ == "__main__":
    open(os.path.join(DOCS, "formas-finais-flow.html"), "w", encoding="utf-8").write(pagina())
    open(os.path.join(DOCS, "faltam-5-criaturas.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(os.path.join(DOCS, "formas-finais-flow.html")) // 1024, "KB")
