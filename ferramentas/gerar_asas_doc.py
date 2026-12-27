#!/usr/bin/env python3
"""Página com os prompts das 5 asas do mago (M5, aprovado em 26/12). Gera docs/arte/asas-flow.html e docs/arte/asas-flow.md.
O desenho aprovado entra com `python3 ferramentas/preparar_asas.py <imagem> <id>`.
Uso: python3 ferramentas/gerar_asas_doc.py
"""
import base64
import html
import io
import os

from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DOCS = os.path.join(RAIZ, "docs", "arte")

BASE = """Composition: only the pair of wings, open and spread wide, seen straight from behind, perfectly symmetrical left and right. The two wings meet at a small joint in the exact center. No body, no person, no creature, no harness, no straps. The pair is wider than tall (about 3 to 2) and fills about 80% of the image width.

Art style: clean 2D fantasy game art in a cartoon/anime style, bold uniform dark outlines (#1A1428), flat cel shading with at most two shadow tones per color, light from the top left. Each wing is made of few, large, simple shapes: it will be shrunk to about 100 pixels wide and must stay readable at that size. No thin loose lines, no tiny particles, no soft glow around the wings.

Background: completely flat, solid pure green (#00FF00) filling the whole image. No shadow, no floor, no frame. No green anywhere in the wings.

Entirely original design. No text, letters, logos or watermarks."""

# id, nome, nível, ideia em português, descrição em inglês
ASAS = [
    ("asas_folha", "Asas de Folha", 45, "Folhas de outono em leque, presas por galhos finos. A primeira e a mais simples.",
     "A pair of magical wings made of large autumn leaves. Each wing is a curved dark wooden branch that holds six broad overlapping leaves like a fan, from copper red at the joint to warm golden amber at the tips. A small round acorn-like seed closes the center joint. Friendly, light and natural."),
    ("asas_brasa", "Asas de Brasa", 55, "Rocha escura rachada com fogo por dentro e pontas em chama.",
     "A pair of magical wings made of dark volcanic stone. Each wing has five thick, blade-shaped stone feathers, almost black, split by wide cracks that shine orange from the inside. The tip of each feather turns into one solid, simple flame shape, orange with a yellow core. Strong and heavy."),
    ("asas_cristal", "Asas de Cristal", 65, "Lascas grandes de cristal azul-gelo, facetadas como joia.",
     "A pair of magical wings made of large cut crystal shards. Each wing has seven long faceted shards that open like a hand fan, the top ones longest, in icy blue and pale lavender with flat white highlights on the facets. The shards float slightly apart from each other and are held by a small silver crescent at the center joint. Elegant and sharp."),
    ("asas_tempestade", "Asas da Tempestade", 70, "Nuvem de trovoada enrolada em espirais, com raios grossos fazendo o osso da asa.",
     "A pair of magical wings made of storm clouds. The bone of each wing is one thick zigzag lightning bolt, bright yellow with a white core. From it hang four big rolled cloud shapes with spiral ends, deep indigo on top and slate blue below, each one ending in a small pointed bolt. Wild and full of energy."),
    ("asas_eclipse", "Asas do Eclipse", 75, "A mais rara: penas de noite com borda dourada e um eclipse no centro.",
     "A pair of majestic magical wings made of night sky. Each wing has two layers of long, wide feathers in deep violet to near-black, every feather with a thick golden rim. Three simple four-pointed golden stars sit on each wing. At the center joint there is a small eclipse: a black disc with a bright golden ring. The grandest of all, regal and mysterious."),
]


def prompt(a):
    return f"{a[4]}\n\n{BASE}"


def mago():
    im = Image.open(os.path.join(RAIZ, "jogo", "arte", "mapa", "protagonista_menino_adolescente.png")).convert("RGBA")
    w, h = im.width // 3, im.height // 4
    q = im.crop((0, 3 * h, w, 4 * h)).resize((w * 4, h * 4), Image.NEAREST)  # de costas
    b = io.BytesIO()
    q.save(b, "PNG")
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode(), w, h


def pagina():
    e = html.escape
    fig, w, h = mago()
    corpo = "".join(
        f'<article id="{a[0]}"><div><p class="nv">Nível {a[2]}</p><h2>{a[1]}</h2><p>{e(a[3])}</p>'
        f'<button data-alvo="p-{a[0]}">Copiar prompt</button></div><pre id="p-{a[0]}" tabindex="0">{e(prompt(a))}</pre></article>' for a in ASAS)
    # o mago tem ~72 px no jogo e a asa 108: a mesma proporção aqui
    alt = 220
    larg = alt * w / h
    asa = "M150 128C122 78 74 46 14 48C20 66 26 74 38 82C30 84 26 86 20 90C34 104 46 108 58 110C54 114 50 118 48 124C78 140 116 146 150 142Z"
    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Asas do mago: cinco prompts</title>
<meta name="claude:search" content="Cinco prompts prontos para gerar as asas do mago do Místicos, prêmio visual dos níveis 45, 55, 65, 70 e 75.">
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@700;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light;--fundo:#f3f6fb;--txt:#1d2440;--suave:#535d80;--lin:#cbd5e8;--azul:#2f56c9;--ouro:#8a5a00;--caixa:#fff}}
*{{box-sizing:border-box}}html{{scroll-behavior:smooth;scroll-padding-top:16px}}
body{{margin:0;background:var(--fundo);color:var(--txt);font:17px/1.55 "Nunito Sans",system-ui,sans-serif}}
header,main{{max-width:1080px;margin:0 auto;padding:0 24px}}
header{{display:grid;grid-template-columns:minmax(0,7fr) minmax(0,5fr);gap:32px;align-items:center;padding-top:36px;padding-bottom:36px}}
h1,h2{{font-family:"Baloo 2",system-ui,sans-serif;line-height:1.08;margin:0;text-wrap:balance}}h1{{font-size:clamp(36px,6vw,56px)}}h2{{font-size:28px}}
header p,ol{{max-width:58ch}}header p{{margin:12px 0 0;color:var(--suave)}}ol{{margin:16px 0 0;padding-left:22px}}li{{margin-bottom:8px}}
figure{{margin:0}}svg{{width:100%;height:auto;display:block}}figcaption{{font-size:15px;color:var(--suave)}}
article{{display:grid;grid-template-columns:minmax(0,4fr) minmax(0,8fr);gap:24px;padding:24px 0;border-top:1px solid var(--lin)}}
article p{{margin:8px 0 0;color:var(--suave)}}article .nv{{margin:0 0 2px;color:var(--ouro);font-weight:700}}
button{{margin-top:14px;min-height:46px;padding:0 18px;border:0;border-radius:8px;background:var(--azul);color:#fff;font:700 16px "Nunito Sans",sans-serif;cursor:pointer}}button:hover{{background:#23429f}}
:focus-visible{{outline:3px solid var(--ouro);outline-offset:3px}}
pre{{margin:0;padding:16px;max-height:280px;overflow:auto;background:var(--caixa);border:1px solid var(--lin);border-radius:8px;font:14px/1.5 ui-monospace,Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere}}
footer{{height:48px}}
@media(max-width:820px){{header,article{{grid-template-columns:minmax(0,1fr)}}header,main{{padding-left:16px;padding-right:16px}}article{{gap:14px}}}}
@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}}}
</style></head><body>
<header><div><h1>Asas do mago</h1><p>São cinco asas, uma para cada marco de nível. Elas só enfeitam: não mudam a força do mago. Nenhuma aparece no jogo antes de você aprovar o desenho.</p>
<ol><li>Copie o prompt e gere em formato 1:1. Faça três ou quatro versões.</li><li>Escolha a que continua bonita quando a imagem fica pequena.</li><li>Me mande a escolhida e diga qual é. Eu recorto e coloco no mago.</li></ol></div>
<figure><svg viewBox="0 0 300 260" role="img" aria-label="O mago de costas com o contorno do lugar onde a asa vai ficar"><g fill="none" stroke="#2f56c9" stroke-width="2.5" stroke-dasharray="7 6" stroke-linejoin="round"><path d="{asa}"/><path d="{asa}" transform="matrix(-1 0 0 1 300 0)"/></g>
<image href="{fig}" x="{150 - larg / 2:.0f}" y="26" width="{larg:.0f}" height="{alt}" style="image-rendering:pixelated"/></svg><figcaption>O tracejado é o espaço da asa no jogo. De costas ela fica por cima do mago, e de frente, por trás.</figcaption></figure></header>
<main>{corpo}</main><footer></footer>
<script>
document.querySelectorAll('button[data-alvo]').forEach(b=>b.addEventListener('click',async()=>{{
 const p=document.getElementById(b.dataset.alvo);let ok=true;
 try{{await navigator.clipboard.writeText(p.textContent)}}catch(_){{const s=getSelection(),r=document.createRange();r.selectNodeContents(p);s.removeAllRanges();s.addRange(r);ok=document.execCommand('copy')}}
 b.textContent=ok?'Copiado':'Selecionado: use Ctrl+C';setTimeout(()=>b.textContent='Copiar prompt',1800)}}));
</script></body></html>'''


def documento():
    s = "# Asas do mago: prompts\n\nAprovado em 26/12 (M5). Página: `docs/arte/asas-flow.html`. Formato 1:1.\n"
    for a in ASAS:
        s += f"\n## {a[1]} (nível {a[2]})\n\n{a[3]}\n\nPara colocar no jogo: `python3 ferramentas/preparar_asas.py <imagem> {a[0]}`\n\n```\n{prompt(a)}\n```\n"
    return s


if __name__ == "__main__":
    open(os.path.join(DOCS, "asas-flow.html"), "w", encoding="utf-8").write(pagina())
    open(os.path.join(DOCS, "asas-flow.md"), "w", encoding="utf-8").write(documento())
    print("ok", len(ASAS), "prompts")
