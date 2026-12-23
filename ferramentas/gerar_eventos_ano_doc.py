"""Pedidos de arte: evoluções do Pinguisino e do Fumarel e as criaturas temáticas do calendário de eventos.

Gera docs/arte/eventos-ano.html (página com botão de copiar) e docs/arte/eventos-ano.md.
Uso: python3 ferramentas/gerar_eventos_ano_doc.py
"""
import base64
import html
import io
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(RAIZ, "docs", "arte")
g.EL_EN.update({"eletrico": "ELECTRIC", "metal": "METAL"})
EL_PT = {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento", "neve": "Neve",
         "pantano": "Pântano", "metal": "Metal", "eletrico": "Elétrico", "neutro": "Neutro"}

# id, nome, elementos, raridade, texto em português, forma em inglês, animal, o que anexar (id, rótulo) ou None, abertura do pedido
AGORA = [
    ("pinguisino", "Pinguisino", ["neve", "agua"], "Incomum", "O mesmo pinguim-sino, agora com arte à altura das suas.",
     "a chubby baby penguin whose round body IS a polished golden bell with an engraved snowflake; navy-blue head, back and "
     "flippers, white face, small orange beak and feet, a soft red winter hat with a white pompom, a small bell clapper showing "
     "under the belly, cheerful waddling pose", "penguin", ("pinguisino", "pinguisino.png"),
     "The ATTACHED image is a rough sketch of this creature: keep the idea, colors and pose, but redraw it as a clean, rich, "
     "finished illustration."),
    ("imperissino", "Imperissino", ["neve", "agua"], "Rara", "Evolução do Pinguisino: um pinguim-imperador que é um carrilhão.",
     "a tall proud emperor penguin, evolved form of the attached creature; the body is a large ornate golden bell with an "
     "engraved snowflake crest and an ice-crystal rim, navy-blue head, back and long flippers edged with ice blades, a royal red "
     "cape with white fur trim, a crown of ice crystals with small golden bells hanging from it, three little bells on each "
     "flipper like a carillon, calm noble pose", "penguin", ("pinguisino", "a arte nova do Pinguisino"),
     "The ATTACHED image is the previous stage: keep the same face, colors and bell body, but bigger, stronger and more elaborate."),
    ("fumareu", "Fumaréu", ["fogo", "vento"], "Épica", "Primeira evolução do Fumarel: o filhote cresceu e aprendeu a girar o fogo.",
     "a young adult dragon, evolved form of the attached creature; red-orange scales, cream belly plates, curved golden horns now "
     "longer, amber eyes, larger dark-grey smoky wings with orange membranes, a spinning ring of fire and wind around the tip of "
     "the tail, a short mane of smoke-shaped spikes along the neck, standing on four strong legs, confident pose", "dragon",
     ("fumarel", "fumarel.png"),
     "The ATTACHED image is the previous stage: keep the same face, colors and markings, but older, taller and stronger."),
    ("tornalha", "Tornalha", ["fogo", "vento"], "Épica", "Forma final do Fumarel: tornado e fornalha no mesmo dragão.",
     "a majestic huge adult dragon, final form of the attached creature; deep red scales with glowing orange cracks on the chest "
     "like a furnace door, cream belly plates, a crown of four golden horns, enormous smoky dark-grey wings with fiery orange "
     "edges, a long tail wrapped in one big spiral tornado of flame, thick swirling smoke mane, four powerful legs with golden "
     "claws, commanding pose", "dragon", ("fumarel", "a arte nova do Fumaréu"),
     "The ATTACHED image is the previous stage: keep the same face, colors and markings, but colossal and imposing."),
]

# nome, quando, cor, cor do texto, ideia do evento, criaturas
EVENTOS = [
    ("Maré das Pérolas", "10 a 24 de janeiro", "#0f8fa8", "#fff", "A maré baixa e as praias dos 7 reinos se enchem de conchas. Cada concha aberta "
     "dá Pérolas, a moeda da festa, e às vezes sai uma criatura de dentro.", [
         ("perolim", "Perolim", ["agua"], "Incomum", "Caranguejinho que mora numa concha e guarda a própria pérola.",
          "a tiny round hermit crab living inside an open pearly-white scallop shell, coral-pink body and claws, hugging one big shiny pearl, curious eyes", "hermit crab"),
         ("guardassol", "Guardassol", ["agua", "pedra"], "Rara", "O casco dele é um guarda-sol listrado de verdade.",
          "a sturdy beach crab whose shell is a big open striped parasol in turquoise and cream made of stone segments, sandy-yellow body, thick claws, one claw holding the parasol pole, relaxed smug look", "crab"),
         ("corcelmar", "Corcelmar", ["agua", "vento"], "Épica", "Corcel de espuma. De quatro patas: dá para montar.",
          "a powerful elegant horse standing on four legs, deep teal body with pale aqua belly, mane and tail made of curling ocean waves with white foam tips, small fins behind the hooves, a pearl on the forehead, seashell-shaped shoulder plates", "horse")]),
    ("Festa das Fitas", "fevereiro, na semana do carnaval", "#c2308a", "#fff", "Confete no chão, música nas praças e um desfile com mini-jogo de ritmo. "
     "As criaturas do seu time desfilam junto.", [
         ("confetim", "Confetim", ["vento"], "Incomum", "Passarinho feito de fitas, com máscara de baile.",
          "a small parrot-like bird made of colorful ribbons and confetti-shaped feathers, festive mask around the eyes, pink, yellow, blue and green", "parrot"),
         ("tamborel", "Tamborel", ["pedra"], "Rara", "Quando se enrola, vira um tambor.",
          "a small armadillo whose shell is a festive drum with a cream drumhead, golden rim and colorful ribbons, tapping it with its tail, joyful pose", "armadillo"),
         ("serpentina", "Serpentina", ["vento", "eletrico"], "Épica", "Serpente de papel que nunca para de dançar.",
          "a long elegant snake whose body is a twisting paper streamer in pink, yellow, blue and green bands, a fan of ribbon plumes on the head like a carnival headdress, sequin-like scales on the cheeks", "snake")]),
    ("Noite dos Ovos Pintados", "duas semanas em volta da Páscoa", "#e8a21c", "#2a1a05", "Ovos pintados ficam escondidos pela cidade, com dicas dos moradores. "
     "Durante a festa, todo ovo choca com metade dos passos.", [
         ("pipovo", "Pipovo", ["neutro"], "Incomum", "Nasceu, gostou da casca e resolveu ficar.",
          "a fluffy yellow chick wearing the lower half of a painted eggshell like trousers and the top half like a hat, shell painted with blue zigzags and pink dots", "chick"),
         ("tintalebre", "Tintalebre", ["floresta", "neutro"], "Rara", "As orelhas são pincéis: é ela quem pinta os ovos.",
          "a slim cream-colored hare whose long ears end in paintbrush tips, one dipped in blue paint and one in pink, splashes of paint on the fur like natural markings, a belt of leaves holding three tiny painted eggs", "hare"),
         ("cacaulobo", "Cacaulobo", ["neutro", "pedra"], "Épica", "Lobo de chocolate com armadura de papel dourado. Dá para montar.",
          "a big noble wolf standing on four strong legs, body of glossy dark and milk chocolate shaped in large smooth tufts, chest and paws with white chocolate drips, crumpled golden foil armor on the shoulders and back, amber eyes", "wolf")]),
    ("Festa da Colheita", "10 a 24 de junho", "#b4531c", "#fff", "Fogueira nas praças, bandeirinhas e fruta em dobro. O Jardim da casa rende mais "
     "e a Cozinha Arcana ganha pratos de milho.", [
         ("milhaco", "Milhaço", ["floresta"], "Incomum", "Espiga de chapéu de palha, sempre de bom humor.",
          "a small creature shaped like a plump corn cob with leaf arms, short root legs and a straw hat, cheerful face", None),
         ("espantalhim", "Espantalhim", ["floresta", "vento"], "Rara", "Devia espantar os pássaros. Virou amigo deles.",
          "a friendly little scarecrow spirit with a round straw head, patched red-checkered clothes, button cheeks and a small tuft of black feathers on the hat", None),
         ("fogueirim", "Fogueirim", ["fogo"], "Épica", "A fogueira que se levantou para dançar.",
          "a sturdy creature made of a cozy campfire: crossed wooden logs as legs and arms, a body of layered orange and yellow flame, tall dancing flame hair, warm confident smile, small paper flags tied around the waist", None)]),
    ("Chuva de Estrelas", "5 a 19 de agosto", "#2b2f86", "#fff", "Toda noite do jogo caem estrelas em lugares diferentes do mapa. Quem chega primeiro "
     "acha Fragmentos de Estrela, e a chance de cintilante sobe.", [
         ("cometim", "Cometim", ["eletrico"], "Incomum", "Esquilo com cauda de cometa. Nunca passa duas vezes no mesmo galho.",
          "a small night-blue squirrel with a huge bright comet-shaped tail in yellow and pale blue, a small star marking on the forehead, crouched ready to dash", "squirrel"),
         ("chinchilua", "Chinchilua", ["neutro", "vento"], "Rara", "As fases da lua passam nas costas dela.",
          "a very round fluffy silver-grey chinchilla with large ears with pale-yellow insides, a glowing crescent-moon shape on the back, small dark spots like moon craters, sleepy gentle eyes", "chinchilla"),
         ("astrauro", "Astrauro", ["eletrico", "pedra"], "Épica", "Touro de rocha estelar com uma estrela entre os chifres. Dá para montar.",
          "a massive bull standing on four strong legs, body of dark indigo star rock with thin golden constellation lines, wide golden crescent horns with one small bright star floating between them, mane like a pale-blue nebula in large flat shapes", "bull")]),
    ("Despertar das Flores", "18 de setembro a 2 de outubro", "#4f9a3a", "#fff", "A primavera cobre os reinos de flores, uma cor em cada um. Juntar as 7 "
     "cores monta um buquê que atrai a criatura épica.", [
         ("petalim", "Petalim", ["floresta"], "Incomum", "Ouriço que floresce quando fica feliz.",
          "a small round hedgehog whose back is covered by large pink and white flower petals instead of spines, light-brown face, a green leaf on the head", "hedgehog"),
         ("zangaflor", "Zangaflor", ["floresta", "vento"], "Rara", "Um besourão de pólen, zangado só na cara.",
          "a chubby bumblebee with a fluffy collar of golden pollen, wings shaped like translucent flower petals, striped brown and yellow body, grumpy but cute eyebrows, a small flower bud as stinger", "bumblebee"),
         ("pavaflor", "Pavaflor", ["floresta", "vento"], "Épica", "Pavão com um jardim inteiro na cauda.",
          "a majestic peacock with emerald and teal body, an open fan tail made of large blooming flowers in pink, yellow, white and violet, a crown of three flower buds, proud pose", "peacock")]),
    ("Noite das Lanternas Ocas", "24 de outubro a 7 de novembro", "#5b2a86", "#fff", "Os reinos ficam de noite, com névoa e abóboras acesas. Cada porta batida dá "
     "um doce ou um susto, que é uma batalha surpresa.", [
         ("abobrasma", "Abobrasma", ["neutro"], "Incomum", "Fantasma tímido que mora numa abóbora.",
          "a cute ghost living inside a carved pumpkin lantern, wispy lavender body floating out of the top, glowing friendly eyes, orange and lavender", None),
         ("morcevela", "Morcevela", ["fogo", "vento"], "Rara", "Leva a própria luz para voar à noite.",
          "a small round purple bat with a lit candle flame on its head, wax drips like a little hat, warm-yellow belly, wings open", "bat"),
         ("gatombra", "Gatombra", ["pantano"], "Épica", "Gato feito de sombra: só os olhos nunca somem.",
          "a tall slim elegant black cat made of soft layered shadow shapes, violet glowing eyes, a tail ending in a golden crescent moon, thin violet rune markings on the legs", "black cat")]),
    ("Festa do Inverno Estrelado", "15 de dezembro a 6 de janeiro, no ar agora", "#2f6fb0", "#fff", "A festa está no jogo, mas estas duas criaturas e o Pinguisino saíram "
     "até você aprovar uma arte para elas.", [
         ("urso_biscoito", "Urso-Biscoito", ["neutro", "neve"], "Rara", "Saiu do forno e decidiu passear.",
          "a chubby bear cub made of baked gingerbread cookie, warm brown body with white icing lines on the paws and ears, three colorful candy buttons on the belly, a small bite missing from one ear, sweet smile", "bear cub"),
         ("renacristal", "Renacristal", ["neve", "vento"], "Épica", "Os chifres de gelo tocam uma nota a cada floco. Dá para montar.",
          "an elegant reindeer standing on four legs, white and icy-blue fur with snowflake spots, large antlers of clear ice crystals, a blue scarf with golden stars, small ice crystals around the hooves", "reindeer")]),
]


def pedido(c):
    base = g.pedido_criatura(c[1], c[2], c[5], c[6] if c[6] != "dragon" else None, 1, 1)
    if c[6] == "dragon":
        base = base.replace("fully imaginative (not based on any real animal)", "an original dragon")
    if len(c) > 7:
        base = c[8] + "\n\n" + base
    return base


def comando(c):
    return f"misticos sprite {c[0]}.png {c[0]}"


def foto(nome, lado):
    im = Image.open(os.path.join(RAIZ, "jogo", "arte", "criaturas", nome + ".png")).convert("RGBA").resize((lado, lado), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "WEBP", quality=88)
    return "data:image/webp;base64," + base64.b64encode(b.getvalue()).decode()


def cartao(c):
    e = html.escape
    anexo = f"<p><b>Anexe:</b> {e(c[7][1])}</p>" if len(c) > 7 else ""
    return (f'<article id="{c[0]}"><h3>{e(c[1])}</h3><small>{" e ".join(EL_PT[x] for x in c[2])}, {c[3].lower()}</small><p>{e(c[4])}</p>{anexo}'
            f'<div class="acao"><button data-alvo="p-{c[0]}">Copiar prompt</button><label><input type="checkbox" id="ok-{c[0]}"> Já gerei</label></div>'
            f'<details><summary>Ler o prompt</summary><pre id="p-{c[0]}">{e(pedido(c))}</pre></details></article>')


def pagina():
    e = html.escape
    total = len(AGORA) + sum(len(v[5]) for v in EVENTOS)
    faixas = ""
    for i, (nome, quando, cor, txt, ideia, cs) in enumerate(EVENTOS):
        faixas += (f'<section class="ev" id="ev{i}" style="background:{cor};color:{txt}"><div class="dentro"><header><h2>{e(nome)}</h2><b>{e(quando)}</b><p>{e(ideia)}</p></header>'
                   f'<div class="cards">{"".join(cartao(c) for c in cs)}</div></div></section>')
    ano = "".join(f'<a href="#ev{i}" style="background:{v[2]};color:{v[3]}"><b>{e(v[0])}</b><span>{e(v[1])}</span></a>' for i, v in enumerate(EVENTOS))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Criaturas dos eventos: prompts</title>
<meta name="claude:search" content="Prompts prontos para copiar e gerar criaturas originais de um RPG de fantasia: duas linhas de evolução e três criaturas para cada evento de um calendário anual. Cada cartão copia o prompt e guarda o que já foi gerado. Faixas de cor cheia, uma por evento.">
<link href="https://fonts.googleapis.com/css2?family=Grandstander:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#fff,#191320);--ink:light-dark(#241a2e,#f4eefa);--card:light-dark(#fff,#221a2c);--mut:light-dark(#5d5268,#c3b7d1);--pre:light-dark(#f4f0f7,#150f1c)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 "Nunito Sans",system-ui,sans-serif;overflow-x:clip}}
h1,h2,h3{{font-family:"Grandstander",system-ui,sans-serif;line-height:1.08;margin:0}}
.dentro{{max-width:1240px;margin:0 auto;padding:0 16px}}
.topo{{background:#c8371f;color:#fff}}
.topo .dentro{{display:grid;grid-template-columns:minmax(0,1.1fr) minmax(0,1fr);gap:20px;align-items:center;padding-block:26px}}
h1{{font-size:clamp(33px,5vw,52px)}}.topo p{{max-width:58ch;margin:12px 0 0}}#conta{{font-weight:700}}
.bichos{{display:grid;grid-template-columns:3fr 2fr;align-items:end}}.bichos img{{width:100%;height:auto;display:block}}
.ano{{display:grid;grid-template-columns:repeat(4,minmax(0,1fr))}}
.ano a{{padding:14px 16px;text-decoration:none;display:flex;flex-direction:column;gap:2px;min-height:44px}}.ano b{{font:700 19px/1.1 "Grandstander",sans-serif}}.ano span{{font-size:14px}}
.agora,.ev{{padding:38px 0}}
h2{{font-size:clamp(28px,4vw,40px)}}
.ev header p,.agora header p{{max-width:68ch;margin:8px 0 0}}
.cards{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,285px),1fr));gap:16px;margin-top:20px;align-items:start}}
article{{background:var(--card);color:var(--ink);border-radius:16px;padding:18px}}.agora article{{background:var(--pre)}}.agora pre{{background:var(--bg)}}
h3{{font-size:26px}}small{{font-size:14px;color:var(--mut)}}article p{{margin:8px 0 0}}
.acao{{display:flex;flex-wrap:wrap;gap:8px 16px;align-items:center;margin-top:14px}}
button{{min-height:44px;padding:0 18px;border:0;border-radius:12px;background:#c8371f;color:#fff;font:700 16px "Nunito Sans",sans-serif;cursor:pointer}}button:hover{{background:#a82a15}}
label{{display:inline-flex;gap:8px;align-items:center;min-height:44px;cursor:pointer}}input{{width:20px;height:20px;accent-color:#c8371f}}
summary{{cursor:pointer;min-height:44px;display:flex;align-items:center;color:var(--mut)}}summary::before{{content:"+";font-weight:700;margin-right:8px}}details[open] summary::before{{content:"−"}}
pre{{margin:0;background:var(--pre);border-radius:10px;padding:12px;white-space:pre-wrap;overflow-wrap:anywhere;font:13px/1.5 ui-monospace,Consolas,monospace}}
button:focus-visible,a:focus-visible,summary:focus-visible,input:focus-visible{{outline:3px solid #ffcf3f;outline-offset:2px}}
@media(max-width:760px){{.ano{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
@media(max-width:600px){{.topo .dentro{{grid-template-columns:minmax(0,1fr)}}.bichos{{max-width:330px}}.ano a{{padding:12px}}.ano b{{font-size:17px}}}}
</style></head><body>
<header class="topo"><div class="dentro"><div><h1>Criaturas para gerar: evoluções e eventos do ano</h1>
<p>Copie o prompt, gere em formato quadrado com fundo branco no Flow ou no ChatGPT e me mande a imagem. Eu cadastro a criatura e monto o evento.</p>
<p id="conta">{total} prompts</p></div>
<div class="bichos"><img src="{foto("fumarel", 420)}" alt="Fumarel"><img src="{foto("pinguisino", 300)}" alt="Pinguisino"></div></div></header>
<nav class="ano">{ano}</nav>
<section class="agora"><div class="dentro"><header><h2>Primeiro: Pinguisino e Fumarel</h2><p>Gere nesta ordem, porque cada forma usa a imagem da anterior. As artes atuais estão no seu PC, em <code>jogo\\arte\\criaturas</code>.</p></header>
<div class="cards">{"".join(cartao(c) for c in AGORA)}</div></div></section>
{faixas}
<script>{{const conta=document.getElementById('conta'),cx=[...document.querySelectorAll('input[type=checkbox]')],K='misticos-eventos-ano';
let g={{}};try{{g=JSON.parse(localStorage.getItem(K)||'{{}}')}}catch{{}}
const ver=()=>conta.textContent=cx.filter(c=>c.checked).length+' de '+cx.length+' artes geradas';
for(const c of cx){{c.checked=!!g[c.id];c.addEventListener('change',()=>{{g[c.id]=c.checked;try{{localStorage.setItem(K,JSON.stringify(g))}}catch{{}}ver()}})}}ver();
for(const b of document.querySelectorAll('button[data-alvo]'))b.addEventListener('click',async()=>{{const p=document.getElementById(b.dataset.alvo);try{{await navigator.clipboard.writeText(p.textContent);b.textContent='Copiado!'}}catch{{p.closest('details').open=true;const r=document.createRange();r.selectNodeContents(p);const s=getSelection();s.removeAllRanges();s.addRange(r);b.textContent='Selecionado: Ctrl+C'}}setTimeout(()=>b.textContent='Copiar prompt',1600)}})}}</script>
</body></html>'''


def documento():
    s = ("# Evoluções e criaturas dos eventos do ano: prompts\n\nGerado por `ferramentas/gerar_eventos_ano_doc.py`. Imagem quadrada, fundo BRANCO. "
         "Quando a arte chegar: converter com o comando, cadastrar a espécie e montar o evento em `jogo/data/eventos.json`.\n")
    for titulo, sub, cs in [("Pinguisino e Fumarel", "Gerar nesta ordem.", AGORA)] + [(v[0], f"{v[1]}. {v[4]}", v[5]) for v in EVENTOS]:
        s += f"\n## {titulo}\n\n{sub}\n"
        for c in cs:
            an = f"Anexar: {c[7][1]}. " if len(c) > 7 else ""
            s += f"\n### {c[1]} ({' e '.join(EL_PT[x] for x in c[2])}, {c[3].lower()})\n\n{c[4]} {an}Comando: `{comando(c)}`\n\n```\n{pedido(c)}\n```\n"
    return s


if __name__ == "__main__":
    import json
    esp = json.load(open(os.path.join(RAIZ, "jogo", "data", "especies.json"), encoding="utf-8"))["especies"]
    nomes = {v["nome"].lower(): k for k, v in esp.items()}
    todas = AGORA + [c for v in EVENTOS for c in v[5]]
    assert len({c[0] for c in todas}) == len(todas), "id repetido"
    for c in todas:
        assert nomes.get(c[1].lower(), c[0]) == c[0], f"nome já usado: {c[1]}"
    open(os.path.join(DOCS, "eventos-ano.html"), "w", encoding="utf-8").write(pagina())
    open(os.path.join(DOCS, "eventos-ano.md"), "w", encoding="utf-8").write(documento())
    print("ok", len(todas), "prompts")
