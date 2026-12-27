"""Ícones das peças da armadura do mago: 5 peças nas cores dos 7 reinos (jogo/arte/itens/arm_<peça>_<reino>.png).
Desenho próprio em SVG, passado para PNG pelo Chromium do Playwright (só na máquina de quem gera; o jogo usa os PNG).
Uso: python3 ferramentas/gerar_icones_armadura.py"""
import json, subprocess, tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "jogo/arte/itens"
# claro, cor, escuro, metal claro, metal escuro, brilho
CORES = {
    "fogo": ("#ff9a5c", "#c8402a", "#5e1420", "#ffd98a", "#a8641e", "#ffb13d"),
    "agua": ("#7cc8ff", "#2b6fc4", "#142c6b", "#e6f4ff", "#6f93b8", "#5fe0ff"),
    "pedra": ("#d9b98c", "#8a6440", "#3f2a1e", "#d6d3cc", "#6d6a70", "#ffcf6b"),
    "vento": ("#b9f5e4", "#4aa99a", "#1b4d56", "#f4f0d0", "#a8a070", "#d6fff2"),
    "neve": ("#ffffff", "#9cc3e6", "#4a6a9e", "#e3f3ff", "#7f9cc4", "#bff0ff"),
    "floresta": ("#a4dc7a", "#3f8b46", "#1a4326", "#e8c07a", "#7b5326", "#d8ff8a"),
    "pantano": ("#c7a0f0", "#6d48a8", "#2c1a52", "#b9d68a", "#5a6e34", "#a8ff7a"),
}
# símbolo de cada reino, num quadro de 20x20 com centro em 0,0
SIMBOLO = {
    "fogo": "M0,-10 C6,-4 8,0 7,4 C6,9 2,10 0,10 C-3,10 -7,8 -7,3 C-7,0 -4,-2 -4,-5 C-2,-4 -1,-3 -1,-1 C1,-4 1,-7 0,-10Z",
    "agua": "M0,-10 C5,-3 8,1 8,4 A8,7 0 0 1 -8,4 C-8,1 -5,-3 0,-10Z",
    "pedra": "M0,-9 L8,-4 L8,5 L0,10 L-8,5 L-8,-4Z",
    "vento": "M-9,-3 C-4,-9 7,-9 8,-2 C8,3 1,4 0,0 C2,1 4,0 3,-2 C1,-5 -5,-4 -9,-3Z M-8,3 C-3,1 0,4 3,6 C6,8 9,6 9,3 C9,10 2,11 -1,8 C-4,5 -6,4 -8,3Z",
    "neve": "M-1.2,-10H1.2V-5L5,-8L6.5,-6L2,-1.2H10V1.2H2L6.5,6L5,8L1.2,5V10H-1.2V5L-5,8L-6.5,6L-2,1.2H-10V-1.2H-2L-6.5,-6L-5,-8L-1.2,-5Z",
    "floresta": "M8,-9 C9,2 4,9 -5,8 L-8,10 L-7,6 C-9,-3 -2,-8 8,-9Z",
    "pantano": "M0,-9 C7,-9 10,-3 9,1 H3 V7 C3,10 -3,10 -3,7 V1 H-9 C-10,-3 -7,-9 0,-9Z",
}


def simbolo(el, x, y, k, cor, ct="none", cl=0):
    return f'<path d="{SIMBOLO[el]}" transform="translate({x},{y}) scale({k})" fill="{cor}" stroke="{ct}" stroke-width="{cl}"/>'


def chapeu(e):
    return f'''
<path d="M10,96 C14,84 44,78 66,78 C92,78 116,86 119,95 C121,104 92,113 64,113 C36,113 8,106 10,96Z" fill="url(#pano)" {T}/>
<path d="M22,98 C38,105 92,105 108,96 C104,103 84,108 64,108 C44,108 28,105 22,98Z" fill="{D}" opacity=".55"/>
<path d="M33,92 C36,66 44,44 57,28 C66,17 82,10 101,15 C108,17 109,24 103,26 C93,27 87,31 86,38 C88,56 95,76 98,91 C82,100 48,101 33,92Z" fill="url(#pano)" {T}/>
<path d="M57,28 C66,17 82,10 101,15 C92,17 74,24 68,38 C60,56 57,78 58,97 C49,97 39,96 33,92 C36,66 44,44 57,28Z" fill="{C}" opacity=".35"/>
<path d="M86,38 C80,42 74,44 70,42 M88,52 C82,58 76,60 72,58" fill="none" stroke="{D}" stroke-width="2.5" stroke-linecap="round" opacity=".7"/>
<path d="M33,92 C34,87 35,82 36,78 C54,85 78,85 95,77 C96,82 97,87 98,91 C82,100 48,101 33,92Z" fill="url(#metal)" {T}/>
<circle cx="66" cy="88" r="13" fill="{D}" {T}/><circle cx="66" cy="88" r="10.5" fill="url(#gema)"/>{simbolo(e,66,88,.72,"#fff")}
<circle cx="103" cy="21" r="6" fill="url(#gema)" {T}/>'''


def manto(e):
    return f'''
<path d="M44,24 C30,30 22,42 18,60 C13,82 10,100 9,114 C24,121 42,112 50,117 C60,123 70,123 79,117 C88,112 105,121 119,114 C118,100 115,82 110,60 C106,42 98,30 84,24Z" fill="url(#pano)" {T}/>
<path d="M50,40 C46,66 42,92 40,114 C44,114 47,115 50,117 C60,123 70,123 79,117 C82,115 85,114 88,114 C86,92 82,66 78,40Z" fill="{D}" opacity=".8"/>
<path d="M34,40 C28,62 24,88 23,115 M94,40 C100,62 104,88 105,115" fill="none" stroke="{D}" stroke-width="3" stroke-linecap="round" opacity=".6"/>
<path d="M27,46 C22,66 18,88 16,108" fill="none" stroke="{C}" stroke-width="4" stroke-linecap="round" opacity=".7"/>
<path d="M9,114 C24,121 42,112 50,117 C60,123 70,123 79,117 C88,112 105,121 119,114 L118,107 C104,113 88,105 79,110 C70,115 60,115 50,110 C42,105 26,113 10,107Z" fill="url(#metal)" stroke="{D}" stroke-width="1.5"/>
<path d="M38,14 C32,22 34,34 44,42 C52,47 76,47 84,42 C94,34 96,22 90,14 C86,24 78,29 64,29 C50,29 42,24 38,14Z" fill="url(#pano)" {T}/>
<path d="M40,18 C44,28 52,33 64,33 C76,33 84,28 88,18" fill="none" stroke="{M}" stroke-width="3" stroke-linecap="round"/>
<circle cx="64" cy="45" r="14" fill="url(#metal)" {T}/><circle cx="64" cy="45" r="10" fill="url(#gema)"/>{simbolo(e,64,45,.7,"#fff")}'''


def luvas(e):
    uma = f'''<path d="M22,62 C18,56 16,44 20,41 C25,38 28,46 31,53 L30,26 C30,19 39,19 40,26 L42,46 L43,19 C44,12 53,13 53,20 L53,46 L56,23 C57,16 66,18 65,25 L63,50 L67,34 C69,28 77,30 75,37 L69,70 C67,80 62,84 60,88 L30,88 C29,78 26,69 22,62Z" fill="url(#pano)" {T}/>
<path d="M36,52 L37,28 M48,48 L48,22 M59,50 L60,27" stroke="{C}" stroke-width="3" stroke-linecap="round" opacity=".6"/>
<path d="M32,66 C40,60 56,60 66,64" fill="none" stroke="{D}" stroke-width="2.5" opacity=".55"/>
<path d="M27,86 L63,86 L68,112 C54,118 36,118 22,112Z" fill="url(#pano)" {T}/>
<path d="M27,84 L63,84 L65,94 C52,98 38,98 25,94Z" fill="url(#metal)" {T}/>
<circle cx="46" cy="72" r="9" fill="url(#metal)" stroke="{D}" stroke-width="2"/><circle cx="46" cy="72" r="6.5" fill="url(#gema)"/>{simbolo(e,46,72,.46,"#fff")}'''
    return f'<g transform="translate(128,6) scale(-.86,.86) rotate(-8 64 64)">{uma}</g><g transform="translate(-3,10) scale(.94) rotate(-6 64 64)">{uma}</g>'


def botas(e):
    uma = f'''<path d="M34,16 L70,16 L69,68 C76,78 100,80 106,92 C109,98 108,104 107,108 L34,108 C31,92 35,76 35,62Z" fill="url(#pano)" {T}/>
<path d="M40,24 L42,64 C42,78 39,90 40,102" fill="none" stroke="{C}" stroke-width="5" stroke-linecap="round" opacity=".55"/>
<path d="M68,68 C62,74 54,76 47,75 M71,75 C65,82 57,85 50,84" fill="none" stroke="{D}" stroke-width="2.5" stroke-linecap="round" opacity=".7"/>
<path d="M33,104 L108,104 C109,110 108,115 106,117 L76,117 L72,112 L58,117 L34,117 C31,113 32,108 33,104Z" fill="{D}" {T}/>
<path d="M30,13 C42,8 62,8 74,13 L73,30 C62,35 42,35 31,30Z" fill="url(#metal)" {T}/>
<circle cx="52" cy="22" r="9" fill="url(#gema)" stroke="{D}" stroke-width="2"/>{simbolo(e,52,22,.6,"#fff")}
<path d="M86,83 C96,86 104,91 106,99 L92,99 C91,92 89,87 86,83Z" fill="url(#metal)" stroke="{D}" stroke-width="2"/>'''
    return f'<g transform="translate(28,-2) scale(.88)"><g opacity=".96">{uma}</g></g><g transform="translate(-14,10) scale(.95)">{uma}</g>'


def cajado(e):
    return f'''
<g transform="translate(-4,6) scale(.95) rotate(38 64 64)">
<path d="M60,50 C57,72 66,86 61,104 C59,116 62,126 64,134 C68,126 69,116 68,104 C72,86 64,72 68,50Z" fill="url(#madeira)" {T}/>
<path d="M63,58 C61,74 69,88 64,106" fill="none" stroke="#fff" stroke-width="1.6" opacity=".35"/>
<path d="M57,72 L70,69 L71,77 L58,80Z M58,98 L70,95 L71,103 L59,106Z" fill="url(#metal)" stroke="{D}" stroke-width="2"/>
<path d="M41,-14 C22,8 30,44 56,52 L58,60 L70,60 L72,52 C98,44 106,8 87,-14 C94,8 88,34 72,40 C66,42 62,42 56,40 C40,34 34,8 41,-14Z" fill="url(#metal)" {T}/>
<circle cx="64" cy="13" r="23" fill="{B}" opacity=".3"/>
<circle cx="64" cy="13" r="17" fill="url(#gema)" {T}/>
</g>
<g transform="translate(86.6,28.6)">{simbolo(e,0,0,1.05,"#fff")}</g>
<path d="M104,8 l2,5 5,2 -5,2 -2,5 -2,-5 -5,-2 5,-2Z M72,8 l1.4,3.5 3.6,1.5 -3.6,1.5 -1.4,3.5 -1.4,-3.5 -3.6,-1.5 3.6,-1.5Z" fill="#fff"/>'''


T = 'stroke="#1c1228" stroke-width="3.2" stroke-linejoin="round"'
itens = []
for el, (C, P, D, M, N, B) in CORES.items():
    defs = f'''<defs><linearGradient id="pano" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{C}"/><stop offset=".45" stop-color="{P}"/><stop offset="1" stop-color="{D}"/></linearGradient>
<linearGradient id="metal" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".3" stop-color="{M}"/><stop offset="1" stop-color="{N}"/></linearGradient>
<linearGradient id="madeira" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#b98350"/><stop offset="1" stop-color="#4c2c1c"/></linearGradient>
<radialGradient id="gema" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="{B}"/><stop offset="1" stop-color="{D}"/></radialGradient></defs>'''
    for nome, f in (("chapeu", chapeu), ("manto", manto), ("luvas", luvas), ("botas", botas), ("cajado", cajado)):
        itens.append({"arq": str(SAIDA / f"arm_{nome}_{el}.png"),
                      "html": f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-2 -2 132 132">{defs}{f(el)}</svg></body>'})
with tempfile.TemporaryDirectory() as d:
    (Path(d) / "i.json").write_text(json.dumps(itens))
    js = '''const {chromium}=require('playwright');(async()=>{const l=JSON.parse(require('fs').readFileSync(process.argv[1]));const b=await chromium.launch();
const p=await b.newPage({viewport:{width:128,height:128}});for(const i of l){await p.setContent(i.html);await p.screenshot({path:i.arq,omitBackground:true});}await b.close();})();'''
    subprocess.run(["node", "-e", js, str(Path(d) / "i.json")], check=True)
print(len(itens), "ícones")
