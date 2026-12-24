#!/usr/bin/env python3
"""Página com os prompts do lugar sombrio (pedido do dono em 24/12): arte conceitual, paisagens, prédios e folhas de peças.

Gera docs/arte/ermo-flow.html e docs/arte/ermo-flow.md. Cada peça já sai no formato que processar_cenario.py aceita.
Uso: python3 ferramentas/gerar_ermo_doc.py
"""
import base64
import html
import io
import os

from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DOCS = os.path.join(RAIZ, "docs", "arte")
LUGAR = "o Ermo de Umbra"
PALETA = ("Palette: night indigo #1E1B3A, dusk violet #4A3A78, cold stone #6E6A8C, pale stone #A7A3C4, dead bark #3A2F45, "
          "ghost flame turquoise #6FE0D0, ember magenta #D65BA8, bone #DAD2C0.")
CLIMA = ("a dark and beautiful land where one night arrived long ago and never left: violet twilight sky, two broken moons, low mist, "
         "petrified trees, ruins of pale stone, giant dragon bones half buried in the ground, and small turquoise ghost flames that "
         "light the way. Mysterious and majestic, not gory, not horror: no blood, no corpses, no human skulls")
REF = "Match the colors, materials and mood of the attached concept art. "

PREDIO = '''Camera: classic top-down 2D RPG view, seen from high above at about 45 degrees, so the top and the front facade are both visible and the side walls barely show. Walls are straight and vertical, no vanishing point, no isometric diamond angle, no side view. The base is a straight horizontal line and the main entrance sits in the middle of the front facade, touching the base.

The subject is centered and fills about 80% of the image width.

Art style: clean 2D fantasy game art in a cartoon/anime style, bold uniform dark outlines (#1A1428), flat cel shading with at most two shadow tones per color, light coming from the top left, large simple shapes that stay readable when shrunk to small pixel art. Dark theme, but every shape must stand out clearly from the next one. No photorealism, no painterly texture, no noise, no soft gradients, no glow haze.

Background: a completely flat, solid pure green (#00FF00) chroma key background filling the whole image around the subject. No ground, no grass, no path, no cast shadow on the ground, no sky, no scenery, no frame. Keep a clear green margin on every side; nothing touches or is cut by the image edge. No green anywhere in the subject itself.

Entirely original design. Do not include: any text, letters, numbers, logos, watermarks, people, living creatures or loose objects around the subject.'''

BATALHA = '''Style: clean cartoon/anime fantasy background painting, cel shading with at most three tones per color, soft outlines, rich colors, no photorealism. Dark mood, but the ground must be a clearly lighter violet-grey than a black creature, so dark creatures stay visible on top of it.

Composition (fixed, the game places the creatures on top): the horizon line sits at about 45% of the image height. The lower half is flat, open ground with no big rocks or obstacles. Leave two empty flat clearings: one on the right side just below the horizon (enemy spot) and one on the left near the bottom (player spot). Tall elements only in the far background and at the edges. The bottom 22% of the image will be covered by the game interface, so keep only plain ground there. Background slightly lighter and bluer for depth. No characters, no creatures, no people, no text, no UI, no frame, no watermark.'''

FOLHA = '''Camera: classic top-down 2D RPG view at about 45 degrees, every item on a straight horizontal base, no isometric diamond angle.

Art style: clean 2D fantasy game art in a cartoon/anime style, bold uniform dark outlines (#1A1428), flat cel shading with at most two shadow tones per color, light from the top left, large simple shapes that stay readable when shrunk to small pixel art. No photorealism, no texture, no noise, no glow haze.

Background: completely flat, solid pure green (#00FF00), with wide empty green gaps between the items. Items never touch each other or the image edge. No ground, no cast shadow, no grid lines, no frame. No green anywhere in the items.

Entirely original designs. No text, letters, numbers, logos, watermarks, people or living creatures.'''

# id, nome, formato, para que serve no jogo, prompt, comando de conversão
CONCEITO = [
    ("conceito", "Arte conceitual", "16:9", "Define as cores e o clima. Todas as outras partem dela.",
     f"Concept art of a place in a 2D fantasy RPG: {CLIMA}.\n\nOne wide view: in the center a broken cathedral of pale stone, its tower split in two halves "
     "that float apart, with a turquoise ghost flame burning in the gap. On the left, the skull of a gigantic ancient dragon, big as a house, resting on a hill. "
     "On the right, a tall dark lighthouse whose lamp gives out shadow instead of light. A cracked stone path connects them and ends at a gate in the foreground. "
     f"Petrified trees with curled bare branches at the edges.\n\n{PALETA}\n\nStyle: clean cartoon/anime fantasy game illustration, bold simple outlines, flat cel shading with "
     "at most three tones per color, big readable shapes, little fine detail. No photorealism, no characters, no creatures, no text, no UI, no frame, no watermark. Entirely original design.",
     "arte <arquivo> ermo_conceito"),
]
PAISAGENS = [
    ("vista", "Vista da chegada", "16:9", "A imagem que abre quando o mago chega ao lugar.",
     REF + f"Keep the same cathedral, dragon skull, lighthouse and gate.\n\nA large 3D diorama of {CLIMA}. Seen from above at a 3/4 angle like a detailed miniature model on a wide floating "
     "island. It is NOT a city: a wild and lonely place with few buildings. The split cathedral stands at the back center as the biggest landmark, with a ruined staircase. The giant dragon skull "
     "rests on a hill on the left, with its rib bones forming an arched path. The dark lighthouse stands on a cliff on the right. In the middle, a still black lake that reflects stars. Also: a small "
     "graveyard of old stones, a petrified forest, a few abandoned houses, a crypt entrance, and a stone gate at the front where the main path leaves the island. Turquoise ghost flames mark the path.\n\n"
     f"{PALETA}\n\nStyle: stylized low-poly 3D game diorama, soft moonlight from the top left, gentle ambient occlusion, clean cartoon materials, crisp readable shapes, tilt-shift miniature feel, the island "
     "edges show layers of dark soil, bones and rock. Plain soft dark blue background. The island fills about 90% of the image width, but nothing is cut by the image edge.\n\n"
     "No text, no labels, no UI, no characters, no creatures, no logo, no watermark.", "arte <arquivo> vista_ermo"),
    ("campo", "Luta no campo aberto", "16:9", "Fundo das lutas contra fantasmas e criaturas da grama.",
     REF + "\n\nBattle background painting for a 2D creature-battle game: an open field at endless violet twilight, two broken moons in the sky, the split cathedral small and far away in the mist, "
     f"petrified trees with curled branches at the left and right edges, small turquoise ghost flames near the edges, flat smooth violet-grey ground.\n\n{PALETA}\n\n{BATALHA}", "batalha <arquivo> ermo"),
    ("covil", "Luta no covil dos dragões", "16:9", "Fundo das lutas contra dragões e lendárias.",
     REF + "\n\nBattle background painting for a 2D creature-battle game: a huge open cavern under the ground, seen from inside. Colossal dragon ribs rise at the left and right edges like the columns of a "
     "temple. Far in the back, a round opening shows the violet sky and one broken moon, and its pale light falls on the center. Magenta ember crystals glow on the far walls. Flat smooth pale "
     f"stone ground.\n\n{PALETA}\n\n{BATALHA}", "batalha <arquivo> ermo_covil"),
]
PREDIOS = [
    ("portao", "Portão da Meia-Noite", "1:1", "A entrada. Fica no fim da estrada de Brumávia e abre para quem tem nível.",
     "A single structure for a 2D fantasy RPG map: a monumental gate. Two tall pillars of pale stone carved as the long necks of two dragons that lean toward each other and touch foreheads at the top, "
     "forming an arch. Between them, instead of doors, a still curtain of night sky with a few stars. A turquoise ghost flame burns in a stone bowl at the foot of each pillar.", "predio <arquivo> portao_ermo 8 8 --hd"),
    ("catedral", "Catedral Partida", "1:1", "O marco do lugar. É aqui que a lendária da semana aparece.",
     "A single building for a 2D fantasy RPG map: a large cathedral of pale stone, split in two halves from top to bottom. The two halves of its central tower float slightly apart and a tall turquoise ghost "
     "flame burns in the gap. Pointed dark violet roofs, one round window broken in the shape of a crescent, wide stairs in front leading to a tall open doorway, dark inside.", "predio <arquivo> catedral_ermo 14 13 --hd"),
    ("cranio", "Crânio do Primeiro Dragão", "16:9", "Entrada do covil: dentro ficam os dragões mais fortes.",
     "A single landmark for a 2D fantasy RPG map: the skull of a gigantic ancient dragon, big as a house, resting on dark rocks and facing the viewer. Bone colored, with long horns curving back and "
     "outward, moss of dull violet on the forehead, empty eye sockets with a faint magenta light deep inside. The open mouth is a cave entrance in the middle, with steps between the lower teeth.", "predio <arquivo> cranio_ermo 12 8 --hd"),
    ("farol", "Farol Apagado", "9:16", "Descanso: cura o time e mostra no mapa onde há fantasmas.",
     "A single building for a 2D fantasy RPG map: a tall, slightly crooked lighthouse of dark violet stone with pale stone rings. The lamp room on top has a glass dome with a round black flame inside, rimmed "
     "in turquoise. A spiral of small windows goes up the tower, some lit in turquoise. A small arched wooden door at the base and three stone steps.", "predio <arquivo> farol_ermo 6 11 --hd"),
    ("cripta", "Cripta dos Nomes", "1:1", "Porta para o subterrâneo, com os fantasmas em grupo.",
     "A single small building for a 2D fantasy RPG map: a low crypt of pale stone half covered by petrified roots. A sloped slab roof with a stone candle at each corner, each with a turquoise flame. Wide steps "
     "going down into a dark arched doorway in the middle. Smooth blank stone plaques on both sides of the door, with no writing.", "predio <arquivo> cripta_ermo 6 6 --hd"),
    ("abrigo", "Abrigo da Guardiã", "1:1", "A única casa habitada: loja do lugar e conversa.",
     "A single small house for a 2D fantasy RPG map: a cozy shelter built inside one half of a broken giant dragon egg shell, bone colored with violet speckles. A round wooden door in the middle, one round "
     "window with warm orange light, a crooked chimney, a cloth awning in ember magenta and a lantern hanging by the door. It is the only warm and friendly building of a dark land.", "predio <arquivo> abrigo_ermo 6 6 --hd"),
]
FOLHAS = [
    ("casas", "Três casas abandonadas", "16:9", "Ruínas espalhadas pelo mapa.",
     "A sheet with exactly 3 different abandoned houses for a 2D fantasy RPG map, side by side in one row, all the same size:\n1. a pale stone house with half of its violet slate roof fallen in;\n"
     "2. a narrow crooked two-story house with boarded windows and a turquoise ghost flame in the attic;\n3. a round stone house split by a petrified tree growing through its roof.\nEach has its door in the middle of the front.", "casas <arquivo> ermo"),
    ("arvores", "Três árvores de pedra", "16:9", "A floresta do lugar.",
     "A sheet with exactly 3 different petrified trees for a 2D fantasy RPG map, side by side in one row, all the same size:\n1. a wide tree with bare branches that end in tight spirals;\n"
     "2. a tall thin tree leaning to one side, its canopy made of a few flat clouds of dark violet leaves;\n3. a hollow thick tree with turquoise ghost light inside the trunk.\nCold stone and dead bark colors.", "casas <arquivo> ermo_arvore"),
    ("objetos", "Nove objetos", "1:1", "Peças do chão, do cemitério e do caminho.",
     "A sheet with exactly 9 small props for a 2D fantasy RPG map, in a 3x3 grid, one per cell, all similar in size:\nRow 1: a rounded blank tombstone; a stone lantern with a turquoise ghost flame; a small broken statue of a sitting dragon.\n"
     "Row 2: a pile of big dragon bones; a cluster of magenta ember crystals; a bush of dark curled thorns.\nRow 3: a group of three pale violet mushrooms; a broken pillar with an old chain; a piece of broken iron fence.",
     "objetos <arquivo> ermo lapide lanterna estatua ossos cristal espinheiro cogumelo pilar cerca"),
]
GRUPOS = [
    ("comece", "Comece por esta", "Gere, escolha a melhor e me mande. Depois anexe a escolhida em todos os outros pedidos: é ela que mantém o lugar com uma cara só.", CONCEITO),
    ("paisagens", "Paisagens", "Imagens inteiras, sem fundo verde. Anexe a arte conceitual antes de colar.", PAISAGENS),
    ("predios", "Prédios e marcos", "Um por imagem, com fundo verde liso. Anexe a arte conceitual antes de colar.", PREDIOS),
    ("folhas", "Folhas de peças", "Várias peças na mesma imagem, com fundo verde liso. Eu recorto uma por uma.", FOLHAS),
]


def texto(grupo, f):
    if grupo == "predios":
        return f"{REF}\n\n{f[4]}\n\n{PALETA}\n\n{PREDIO}"
    if grupo == "folhas":
        return f"{REF}\n\n{f[4]}\n\n{PALETA}\n\n{FOLHA}"
    return f[4]


def imagem(caminho, larg):
    im = Image.open(os.path.join(RAIZ, "jogo", "arte", caminho)).convert("RGB")
    im.thumbnail((larg, larg))
    b = io.BytesIO()
    im.save(b, "WEBP", quality=80)
    return "data:image/webp;base64," + base64.b64encode(b.getvalue()).decode()


MAPA = [("portao", 300, 372, "Portão"), ("abrigo", 196, 318, "Abrigo"), ("casas", 118, 246, "Casas"), ("cranio", 132, 136, "Crânio"), ("catedral", 300, 84, "Catedral"),
        ("cripta", 424, 208, "Cripta"), ("farol", 498, 110, "Farol"), ("arvores", 470, 314, "Árvores"), ("objetos", 344, 284, "Objetos")]


def mapa():
    ilha = "M70 200C60 110 150 60 300 44C450 34 560 70 556 180C552 300 470 380 300 408C160 400 80 320 70 200Z"
    p = "".join(f'<a href="#{i}"><circle cx="{x}" cy="{y}" r="13"/><text x="{x}" y="{y + 32}">{n}</text></a>' for i, x, y, n in MAPA)
    return (f'<svg class="mapa" viewBox="40 24 540 412" role="img" aria-label="Croqui do lugar com cada peça no seu ponto"><path class="ilha" d="{ilha}"/>'
            '<path class="lago" d="M236 196C262 170 346 172 362 200C372 226 322 244 286 240C250 238 220 222 236 196Z"/>'
            f'<path class="trilha" d="M300 372C286 338 300 316 260 290C200 256 190 216 132 136M260 290C330 262 390 236 424 208C450 180 470 150 498 110M214 232C206 170 236 116 300 84M260 290C262 250 180 250 118 246M282 330C250 334 226 326 196 318M300 350C370 350 420 336 470 314"/>{p}'
            '<text class="agua" x="300" y="212">lago</text></svg>')


def pagina():
    e = html.escape
    corpo = ""
    for gid, titulo, sub, lista in GRUPOS:
        corpo += f'<section aria-labelledby="{gid}"><h2 id="{gid}">{titulo}</h2><p class="sub">{e(sub)}</p>'
        for f in lista:
            corpo += (f'<article id="{f[0]}"><div class="cab"><h3>{e(f[1])}</h3><p>{e(f[3])}</p><p class="fmt">Formato {f[2]}</p>'
                      f'<button data-alvo="p-{f[0]}">Copiar prompt</button></div><pre id="p-{f[0]}" tabindex="0">{e(texto(gid, f))}</pre></article>')
        corpo += "</section>"
    n = sum(len(g[3]) for g in GRUPOS)
    refs = "".join(f'<figure><img src="{imagem(c, 520)}" alt="{a}"><figcaption>{a}</figcaption></figure>'
                   for c, a in (("reinos/vista_pantano.png", "Vista de Brumávia, vizinha do lugar"), ("batalha/pantano.png", "Fundo de luta de Brumávia")))
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ermo de Umbra: prompts do lugar sombrio</title>
<meta name="claude:search" content="{n} prompts prontos para copiar no Google Flow: arte conceitual, paisagens, prédios e peças do lugar sombrio do Místicos, onde vivem fantasmas, dragões e lendárias.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:dark;--fundo:#17142c;--caixa:#221d40;--lin:#4a4178;--txt:#ece8fb;--suave:#b9b1dc;--chama:#6fe0d0;--brasa:#f08cc8}}
*{{box-sizing:border-box}}html{{scroll-behavior:smooth;scroll-padding-top:16px}}
body{{margin:0;background:var(--fundo);color:var(--txt);font:17px/1.55 "Nunito Sans",system-ui,sans-serif}}
main,header{{max-width:1120px;margin:0 auto;padding:0 24px}}header{{padding-top:44px;padding-bottom:26px}}
h1,h2,h3{{font-family:"Baloo 2",system-ui,sans-serif;line-height:1.08;margin:0;text-wrap:balance}}h1{{font-size:clamp(36px,6vw,58px)}}h2{{font-size:32px}}h3{{font-size:24px}}
header p{{max-width:64ch;margin:12px 0 0;color:var(--suave)}}
.ini{{display:grid;grid-template-columns:minmax(0,7fr) minmax(0,5fr);gap:32px;align-items:start}}
.mapa{{width:100%;height:auto;display:block}}.ilha{{fill:var(--caixa);stroke:var(--lin);stroke-width:2}}.lago{{fill:#100d22}}.trilha{{fill:none;stroke:var(--suave);stroke-width:3;stroke-dasharray:2 9;stroke-linecap:round}}
.mapa circle{{fill:var(--fundo);stroke:var(--chama);stroke-width:3}}.mapa text{{fill:var(--txt);font:700 15px "Nunito Sans",sans-serif;text-anchor:middle}}.mapa .agua{{fill:var(--suave);font-weight:400}}
.mapa a:hover circle,.mapa a:focus-visible circle{{fill:var(--chama)}}
ol{{margin:0 0 18px;padding-left:22px}}li{{margin-bottom:10px}}figure{{margin:0 0 14px}}figure img{{width:100%;display:block;border-radius:8px}}figcaption{{font-size:15px;color:var(--suave);margin-top:5px}}
section{{margin-top:54px}}.sub{{max-width:64ch;color:var(--suave);margin:8px 0 18px}}
article{{display:grid;grid-template-columns:minmax(0,4fr) minmax(0,8fr);gap:24px;padding:22px 0;border-top:1px solid var(--lin)}}
.cab p{{margin:8px 0 0;color:var(--suave)}}.cab .fmt{{color:var(--brasa);font-weight:700}}
button{{margin-top:14px;min-height:46px;padding:0 18px;border:0;border-radius:8px;background:var(--chama);color:#10231f;font:700 16px "Nunito Sans",sans-serif;cursor:pointer}}button:hover{{background:#97eee2}}
:focus-visible{{outline:3px solid var(--brasa);outline-offset:3px}}
pre{{margin:0;padding:16px;max-height:300px;overflow:auto;background:var(--caixa);border-radius:8px;font:14px/1.5 ui-monospace,Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere}}
footer{{height:60px}}
@media(max-width:820px){{.ini,article{{grid-template-columns:minmax(0,1fr)}}main,header{{padding-left:16px;padding-right:16px}}article{{gap:14px}}}}
@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}}}
</style></head><body>
<header><h1>Ermo de Umbra</h1><p>Uma noite chegou aqui há muito tempo e não foi embora. É onde vivem os fantasmas, os dragões e a maior parte das lendárias. São {n} imagens para gerar. O nome é uma sugestão: se quiser outro, é só me dizer.</p></header>
<main><div class="ini"><div>{mapa()}</div><div><ol><li>Gere a <a href="#conceito" style="color:var(--chama)">arte conceitual</a> no Flow, em 16:9. Faça três ou quatro e fique com a melhor.</li><li>Anexe a escolhida em cada um dos outros pedidos e use o formato indicado.</li><li>Baixe no tamanho maior e mande aqui na conversa. Pode mandar aos poucos.</li></ol>{refs}</div></div>
{corpo}</main><footer></footer>
<script>
document.querySelectorAll('button[data-alvo]').forEach(b=>b.addEventListener('click',async()=>{{
 const p=document.getElementById(b.dataset.alvo);let ok=true;
 try{{await navigator.clipboard.writeText(p.textContent)}}catch(_){{const s=getSelection(),r=document.createRange();r.selectNodeContents(p);s.removeAllRanges();s.addRange(r);ok=document.execCommand('copy')}}
 b.textContent=ok?'Copiado':'Selecionado: use Ctrl+C';setTimeout(()=>b.textContent='Copiar prompt',1800)}}));
</script></body></html>'''


def documento():
    s = "# Ermo de Umbra (lugar sombrio): prompts\n\nPedido do dono em 24/12. Página: `docs/arte/ermo-flow.html`. Anexar a arte conceitual escolhida em todos os outros pedidos.\n"
    for gid, titulo, sub, lista in GRUPOS:
        s += f"\n## {titulo}\n\n{sub}\n"
        for f in lista:
            s += f"\n### {f[1]} ({f[2]})\n\n{f[3]}\n\nPara converter: `misticos cenario {f[5]}`\n\n```\n{texto(gid, f)}\n```\n"
    return s


if __name__ == "__main__":
    open(os.path.join(DOCS, "ermo-flow.html"), "w", encoding="utf-8").write(pagina())
    open(os.path.join(DOCS, "ermo-flow.md"), "w", encoding="utf-8").write(documento())
    print("ok", os.path.getsize(os.path.join(DOCS, "ermo-flow.html")) // 1024, "KB,", sum(len(g[3]) for g in GRUPOS), "prompts")
