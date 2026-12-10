#!/usr/bin/env python3
"""Gera docs/arte/reinos-google-flow.html a partir de docs/arte/reinos-google-flow.md:
uma página com todos os prompts do Google Flow, botões de copiar e marcação de feito."""
import json
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MD = os.path.join(RAIZ, "docs", "arte", "reinos-google-flow.md")
HTML = os.path.join(RAIZ, "docs", "arte", "reinos-google-flow.html")

CORES = {"inicial": "#3E5BA8", "fogo": "#C7432B", "agua": "#1C8AA3", "floresta": "#3B7A3A",
         "neve": "#4F75AA", "pantano": "#56693A", "vento": "#3F7FC4", "pedra": "#7A5F50"}


def ler():
    txt = open(MD, encoding="utf-8").read()
    reinos, fixes = [], []
    for linha in txt.splitlines():
        m = re.match(r"\| (.+?) \| `(.+)` \|$", linha)
        if m:
            fixes.append({"p": m.group(1), "t": m.group(2)})
    partes = re.split(r"^## ", txt, flags=re.M)
    for parte in partes[1:]:
        cab, _, corpo = parte.partition("\n")
        if cab.startswith("Reino inicial"):
            id_, nome, sub = "inicial", "Reino inicial", "Peças que faltam na cidade da Academia Arcana"
        elif cab.startswith("Reino de"):
            m = re.search(r"Reino de (\S+)\s+\(elemento: (\w+)\)", cab)
            nome, id_ = "Reino de " + m.group(1), m.group(2)
            sub = corpo.strip().splitlines()[0]
        else:
            continue
        itens = []
        for it in re.split(r"^### ", corpo, flags=re.M)[1:]:
            titulo, _, resto = it.partition("\n")
            m = re.search(r"```\n(.*?)\n```", resto, flags=re.S)
            if not m:
                continue
            fmt = re.search(r"Formato(?: no Flow)?: \*\*(.+?)\*\*", resto)
            arq = re.search(r"Arquivo: `(.+?)`", resto)
            ref = "anexe" in titulo.lower()
            titulo = re.sub(r"\s*\(.*?\)", "", titulo).strip()
            titulo = re.sub(r"^\d+\.\s*", "", titulo)
            itens.append({"t": titulo, "p": m.group(1), "f": fmt.group(1) if fmt else "",
                          "a": arq.group(1) if arq else "", "r": ref})
        reinos.append({"id": id_, "n": nome, "s": sub, "c": CORES.get(id_, "#555"), "i": itens})
    return reinos, fixes


PAGINA = r"""<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Reinos no Google Flow</title>
<meta name="claude:search" content="Caderno de prompts para gerar no Google Flow as artes dos reinos de um jogo 2D de fantasia: arte conceitual, escolas, casas, objetos e fundos de batalha. Cada reino tem sua aba colorida, cada prompt tem botão de copiar e uma marcação de feito. Parece um atlas de reinos com fichas de pedido.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@600;800&family=Nunito+Sans:wght@400;700&display=swap" rel="stylesheet">
<style>
/* VOICE: caderno de trabalho de um artista de jogo, alegre e direto.
   IDEA: atlas de reinos: cada reino é uma aba com a sua cor, cada pedido é uma ficha.
   PICTURE: a faixa do reino escolhido, com o brasão desenhado e o progresso, em cima das fichas.
   COLOUR and TYPE: fundo claro, faixa chapada na cor do reino; Baloo 2 nos títulos, Nunito Sans no texto.
   LAYOUT: abas no topo, faixa do reino, fichas em coluna; no celular tudo empilha. */
:root{color-scheme:light dark;--bg:light-dark(#f6f5f2,#16151b);--card:light-dark(#fff,#211f29);--ink:light-dark(#1d1b24,#ece9f3);--mut:light-dark(#615d6e,#aaa4b8);--line:light-dark(#e2dfe8,#34313f);--k:#3E5BA8}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 "Nunito Sans",system-ui,sans-serif;overflow-x:clip}
h1,h2,h3{font-family:"Baloo 2",system-ui,sans-serif;line-height:1.05;margin:0;text-wrap:balance}
.top{background:var(--card);border-bottom:1px solid var(--line);padding:14px max(5vw,16px) 0}
.top h1{font-size:28px}
.top p{margin:4px 0 12px;color:var(--mut);font-size:15px}
.tabs{display:flex;gap:6px;overflow-x:auto;padding-bottom:10px;scrollbar-width:thin}
.tabs a{flex:none;display:flex;align-items:center;gap:8px;padding:9px 14px;border-radius:999px;text-decoration:none;color:var(--ink);border:1px solid var(--line);font-weight:700;font-size:15px;min-height:44px}
.tabs a i{width:12px;height:12px;border-radius:50%;background:var(--c)}
.tabs a[aria-current]{background:var(--c);color:#fff;border-color:var(--c)}
.tabs a[aria-current] i{background:#fff}
.hero{background:var(--k);color:#fff;padding:clamp(24px,4vw,48px) max(5vw,16px);display:grid;grid-template-columns:minmax(0,1fr) 180px;gap:24px;align-items:center}
.hero h2{font-size:clamp(32px,5vw,52px)}
.hero p{margin:8px 0 0;max-width:62ch;opacity:.92}
.bar{margin-top:18px;height:12px;background:rgba(255,255,255,.25);border-radius:6px;overflow:hidden;max-width:420px}
.bar b{display:block;height:100%;background:#fff;border-radius:6px;transition:width .4s}
.cnt{margin-top:6px;font-weight:700;font-size:15px}
.hero svg{width:180px;height:180px}
main{max-width:1000px;margin:0 auto;padding:clamp(20px,3vw,36px) max(5vw,16px) 64px}
.card{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:18px 20px;margin-bottom:18px}
.card.feito{opacity:.62}
.ch{display:flex;flex-wrap:wrap;align-items:center;gap:10px}
.ch h3{font-size:24px;flex:1 1 240px}
.pill{font-size:13px;font-weight:700;padding:4px 10px;border-radius:999px;background:light-dark(#efedf3,#2d2a38);white-space:nowrap}
.pill.k{background:var(--k);color:#fff}
.ref{margin:10px 0 0;font-size:15px;color:var(--mut)}
.ref b{color:var(--ink)}
pre{margin:12px 0 0;white-space:pre-wrap;font:14px/1.55 ui-monospace,Menlo,Consolas,monospace;background:light-dark(#f4f2f8,#1a1822);border-radius:10px;padding:14px;max-height:9.6em;overflow:hidden;position:relative;transition:max-height .3s}
pre.aberto{max-height:none}
.acoes{display:flex;flex-wrap:wrap;gap:8px;margin-top:12px;align-items:center}
button{font:700 15px "Nunito Sans",system-ui,sans-serif;min-height:44px;padding:0 16px;border-radius:10px;border:1px solid var(--line);background:var(--card);color:var(--ink);cursor:pointer}
button.pri{background:var(--k);border-color:var(--k);color:#fff}
button:focus-visible,.tabs a:focus-visible,input:focus-visible{outline:3px solid var(--k);outline-offset:2px}
label.ok{display:flex;align-items:center;gap:8px;margin-left:auto;font-weight:700;min-height:44px;cursor:pointer}
label.ok input{width:22px;height:22px;accent-color:var(--k)}
.guia{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,280px),1fr));gap:14px}
.guia ol{margin:8px 0 0;padding-left:20px}.guia li{margin-bottom:6px}
.fix{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:10px;align-items:center;padding:10px 0;border-top:1px solid var(--line)}
.fix code{font-size:14px;color:var(--mut)}
.toast{position:fixed;left:50%;bottom:22px;transform:translateX(-50%) translateY(80px);background:var(--ink);color:var(--bg);padding:10px 18px;border-radius:999px;font-weight:700;transition:transform .25s}
.toast.on{transform:translateX(-50%) translateY(0)}
@media(max-width:600px){.hero{grid-template-columns:1fr}.hero svg{width:110px;height:110px;order:-1}.top h1{font-size:24px}label.ok{margin-left:0}}
@media(prefers-reduced-motion:reduce){*{transition:none!important}}
</style></head><body>
<header class="top"><h1>Reinos no Google Flow</h1>
<p>Prompts prontos para gerar as artes de cada reino. Copie, cole no Flow, baixe e me mande com o nome do arquivo.</p>
<nav class="tabs" id="tabs" aria-label="Reinos"></nav></header>
<section class="hero" id="hero" aria-live="polite"></section>
<main id="main"></main>
<div class="toast" id="toast" role="status"></div>
<script>
{
const R = __DADOS__;
const FIX = __FIX__;
const $ = s => document.querySelector(s);
const esc = s => String(s).replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
let feito = {};
try { feito = JSON.parse(localStorage.getItem("flow-feito") || "{}"); } catch (e) {}
const salvar = () => { try { localStorage.setItem("flow-feito", JSON.stringify(feito)); } catch (e) {} };
const chave = (r, i) => r.id + ":" + r.i[i].a;
const ABAS = [{id: "guia", n: "Como usar", c: "#5b5670"}].concat(R);

function brasao(id) {
  const f = {
    inicial: '<path d="M90 30 L104 70 L146 70 L112 94 L125 134 L90 110 L55 134 L68 94 L34 70 L76 70Z" fill="#F2C14E"/>',
    fogo: '<path d="M90 28 C120 62 132 84 122 112 C116 132 100 144 90 144 C66 144 52 124 56 102 C60 84 74 78 72 60 C86 70 90 82 88 92 C100 80 98 54 90 28Z" fill="#F4C45A"/>',
    agua: '<path d="M90 30 C110 64 128 86 128 108 C128 130 111 146 90 146 C69 146 52 130 52 108 C52 86 70 64 90 30Z" fill="#7FD6E0"/>',
    floresta: '<path d="M90 30 C126 44 140 86 120 118 C108 136 96 142 90 146 C84 142 72 136 60 118 C40 86 54 44 90 30Z" fill="#A7D46F"/><path d="M90 52 V140" stroke="#3B7A3A" stroke-width="6"/>',
    neve: '<g stroke="#EEF4FA" stroke-width="9" stroke-linecap="round"><path d="M90 32V148M40 61L140 119M40 119L140 61"/></g>',
    pantano: '<ellipse cx="90" cy="104" rx="52" ry="30" fill="#B6E36A"/><circle cx="72" cy="72" r="12" fill="none" stroke="#B6E36A" stroke-width="6"/><circle cx="108" cy="58" r="8" fill="none" stroke="#B6E36A" stroke-width="5"/>',
    vento: '<g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round"><path d="M36 70 H112 C130 70 132 44 114 44"/><path d="M36 96 H132 C152 96 152 126 132 126"/><path d="M50 120 H90"/></g>',
    pedra: '<path d="M44 132 L66 58 L98 40 L134 74 L140 132Z" fill="#C9A24A"/><path d="M80 80 L90 110 L104 84" fill="none" stroke="#7A5F50" stroke-width="6"/>',
    guia: '<rect x="44" y="34" width="92" height="112" rx="10" fill="#fff"/><path d="M60 62H120M60 84H120M60 106H104" stroke="#5b5670" stroke-width="7" stroke-linecap="round"/>'
  };
  return '<svg viewBox="0 0 180 180" aria-hidden="true"><circle cx="90" cy="90" r="84" fill="rgba(0,0,0,.18)"/><circle cx="90" cy="90" r="72" fill="rgba(255,255,255,.12)"/>' + (f[id] || "") + "</svg>";
}

function abas(atual) {
  $("#tabs").innerHTML = ABAS.map(a => '<a href="#' + a.id + '" style="--c:' + a.c + '"' + (a.id === atual ? ' aria-current="page"' : "") + "><i></i>" + esc(a.n) + "</a>").join("");
  const at = $("#tabs [aria-current]"); if (at) at.scrollIntoView({block: "nearest", inline: "nearest"});
}

function progresso(r) {
  const n = r.i.length, f = r.i.filter((_, k) => feito[chave(r, k)]).length;
  return {n, f, p: n ? Math.round(f / n * 100) : 0};
}

function guia() {
  document.documentElement.style.setProperty("--k", "#5b5670");
  $("#hero").innerHTML = '<div><h2>Como usar</h2><p>Um projeto no Flow por reino. A arte conceitual vem primeiro e vira referência das outras imagens do mesmo reino.</p></div>' + brasao("guia");
  $("#main").innerHTML =
    '<div class="guia"><div class="card"><h3>Passo a passo</h3><ol>' +
    "<li>No Flow, escolha geração de <b>imagem</b>.</li>" +
    "<li>Ajuste o <b>formato</b> que aparece na ficha (16:9, 1:1 ou 9:16).</li>" +
    "<li>Nas fichas marcadas <b>com referência</b>, adicione a arte conceitual do reino como imagem antes de colar o prompt.</li>" +
    "<li>Gere 2 a 4 variações e fique com a melhor.</li>" +
    "<li><b>Baixe</b> pelo botão de download, no maior tamanho. Não tire print.</li>" +
    "<li>Me mande com o <b>nome do arquivo</b> da ficha.</li></ol></div>" +
    '<div class="card"><h3>Ordem recomendada</h3><ol>' +
    "<li><b>Reino inicial:</b> Academia Arcana primeiro, para os professores ganharem a escola.</li>" +
    "<li><b>Fundos de batalha</b> dos reinos: a maior melhora visual por imagem.</li>" +
    "<li>Um reino por vez: conceito, escola, casas, objetos.</li></ol>" +
    '<p class="ref">O chão (grama, areia, neve) não precisa: o jogo gera sozinho com as cores de cada reino.</p></div></div>' +
    '<div class="card"><h3>Se algo sair errado</h3><p class="ref">Anexe a imagem que saiu errada e cole o pedido de correção.</p>' +
    FIX.map((x, k) => '<div class="fix"><div><b>' + esc(x.p) + "</b><br><code>" + esc(x.t) + '</code></div><button data-fix="' + k + '">Copiar</button></div>').join("") + "</div>";
}

function reino(r) {
  document.documentElement.style.setProperty("--k", r.c);
  const g = progresso(r);
  $("#hero").innerHTML = "<div><h2>" + esc(r.n) + "</h2><p>" + esc(r.s) + '</p><div class="bar"><b style="width:' + g.p + '%"></b></div><div class="cnt">' + g.f + " de " + g.n + " imagens feitas</div></div>" + brasao(r.id);
  $("#main").innerHTML = r.i.map((it, k) => {
    const ok = !!feito[chave(r, k)];
    return '<article class="card' + (ok ? " feito" : "") + '"><div class="ch"><h3>' + esc(it.t) + "</h3>" +
      (it.f ? '<span class="pill k">' + esc(it.f) + "</span>" : "") +
      (it.a ? '<span class="pill">' + esc(it.a) + "</span>" : "") + "</div>" +
      (it.r ? '<p class="ref"><b>Com referência:</b> adicione a arte conceitual deste reino antes de colar.</p>' : "") +
      '<pre id="p' + k + '"></pre><div class="acoes"><button class="pri" data-cp="' + k + '">Copiar prompt</button>' +
      '<button data-ver="' + k + '">Ver tudo</button>' +
      (it.a ? '<button data-arq="' + k + '">Copiar nome do arquivo</button>' : "") +
      '<label class="ok"><input type="checkbox" data-ok="' + k + '"' + (ok ? " checked" : "") + "> Feito</label></div></article>";
  }).join("");
  r.i.forEach((it, k) => { $("#p" + k).textContent = it.p; });
}

let atual = null;
function rota() {
  const id = (location.hash || "#guia").slice(1);
  atual = R.find(r => r.id === id) || null;
  abas(atual ? atual.id : "guia");
  atual ? reino(atual) : guia();
}

function aviso(t) { const e = $("#toast"); e.textContent = t; e.classList.add("on"); clearTimeout(aviso.t); aviso.t = setTimeout(() => e.classList.remove("on"), 1600); }
async function copiar(t, msg) {
  try { await navigator.clipboard.writeText(t); aviso(msg); }
  catch (e) { aviso("Não deu para copiar: selecione o texto e use Ctrl+C"); }
}

document.addEventListener("click", ev => {
  const b = ev.target.closest("button"); if (!b) return;
  if (b.dataset.fix) return copiar(FIX[+b.dataset.fix].t, "Correção copiada");
  if (!atual) return;
  const it = atual.i[+(b.dataset.cp || b.dataset.ver || b.dataset.arq)];
  if (b.dataset.cp) copiar(it.p, "Prompt copiado");
  else if (b.dataset.arq) copiar(it.a, "Nome do arquivo copiado");
  else if (b.dataset.ver) { const p = $("#p" + b.dataset.ver); p.classList.toggle("aberto"); b.textContent = p.classList.contains("aberto") ? "Recolher" : "Ver tudo"; }
});
document.addEventListener("change", ev => {
  const c = ev.target.closest("[data-ok]"); if (!c || !atual) return;
  const k = chave(atual, +c.dataset.ok);
  if (c.checked) feito[k] = Date.now(); else delete feito[k];
  salvar();
  c.closest(".card").classList.toggle("feito", c.checked);
  const g = progresso(atual);
  $("#hero .bar b").style.width = g.p + "%";
  $("#hero .cnt").textContent = g.f + " de " + g.n + " imagens feitas";
});
addEventListener("hashchange", rota);
rota();
}
</script></body></html>
"""


def main():
    reinos, fixes = ler()
    j = lambda o: json.dumps(o, ensure_ascii=False).replace("</", "<\\/")
    html = PAGINA.replace("__DADOS__", j(reinos)).replace("__FIX__", j(fixes))
    open(HTML, "w", encoding="utf-8").write(html)
    print("ok", HTML, sum(len(r["i"]) for r in reinos), "prompts,", len(reinos), "reinos,", len(fixes), "correções")


if __name__ == "__main__":
    main()
