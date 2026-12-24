#!/usr/bin/env python3
"""Página: quais Místicos aparecem em cada reino e zona (docs/arte/tabela-habitats.html).

Lê as zonas de jogo/data/mapas/*.json e os pesos de raridade de campanha.gd.
Rodar: python ferramentas/gerar_tabela_habitats.py
"""
import json, os, glob

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
esp = json.load(open(os.path.join(RAIZ, "jogo/data/especies.json"), encoding="utf-8"))["especies"]
prog = json.load(open(os.path.join(RAIZ, "jogo/data/progressao.json"), encoding="utf-8"))
enc = prog["encontros"]
PESOS = {"comum": 60.0, "incomum": 28.0, "rara": 9.0, "epica": 2.5, "lendaria": 0.0, "mitica": 0.0, "suprema": 0.0}
ORDEM = ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_neve", "reino_pantano", "reino_vento", "reino_pedra"]
NOMES = {"reino_inicial": "Reino de Ozne"}
reinos = json.load(open(os.path.join(RAIZ, "jogo/data/reinos.json"), encoding="utf-8"))["reinos"]
for k, v in reinos.items():
    NOMES["reino_" + k] = v["nome"]
TEMA = {"reino_inicial": "neutro", "reino_fogo": "fogo", "reino_agua": "agua", "reino_floresta": "floresta",
        "reino_neve": "neve", "reino_pantano": "pantano", "reino_vento": "vento", "reino_pedra": "pedra"}

def peso(i):
    e = esp[i]
    if e.get("na_natureza", True) is False or int(e.get("nivel_minimo_jogador", 0)) > 49:
        return 0.0
    return PESOS.get(e["raridade"], 1.0)

def lutadores_zona(mapa, nome):
    return mapa in enc.get("lutador_mapas", []) or any(p in nome for p in enc.get("lutador_zonas_com", []))

pai = {v["evolucao"]["para"]: k for k, v in esp.items() if v.get("evolucao", {}).get("para") in esp}
def base(i):
    while i in pai:
        i = pai[i]
    return i
dragoes = sorted([k for k, v in esp.items() if v.get("classe") == "dragao" and base(k) == k], key=lambda k: esp[k]["nome"])
lutadores = sorted([k for k, v in esp.items() if v.get("classe") == "lutador" and v["raridade"] != "lendaria" and v.get("evolucao")],
                   key=lambda k: esp[k]["nome"])

dados = []
onde = {}
for mid in ORDEM:
    f = os.path.join(RAIZ, "jogo/data/mapas/%s.json" % mid)
    if not os.path.exists(f):
        continue
    zonas = []
    for z in json.load(open(f, encoding="utf-8")).get("zonas", []):
        if not z.get("especies"):
            continue
        tot = sum(peso(i) for i in z["especies"]) or 1
        lista = []
        for i in z["especies"]:
            p = peso(i) / tot * 100 * (1 - enc.get("chance_dragao", 0))
            lista.append({"id": i, "nome": esp[i]["nome"], "rar": esp[i]["raridade"], "el": esp[i]["elementos"],
                          "cl": esp[i].get("classe", ""), "pct": round(p, 1),
                          "obs": "só nível 50+" if esp[i]["raridade"] in ("lendaria", "mitica", "suprema") else ""})
            onde.setdefault(i, []).append("%s · %s" % (NOMES[mid], z["nome"]))
        lista.sort(key=lambda x: -x["pct"])
        zonas.append({"nome": z["nome"], "esp": lista, "lut": lutadores_zona(mid, z["nome"])})
    dados.append({"id": mid, "nome": NOMES[mid], "tema": TEMA[mid], "zonas": zonas})

especies = []
for k, v in esp.items():
    especies.append({"id": k, "nome": v["nome"], "rar": v["raridade"], "el": v["elementos"], "cl": v.get("classe", ""),
                     "onde": onde.get(k, []), "drag": k in dragoes, "lut": k in lutadores, "base": base(k) == k,
                     "de": esp[pai[k]]["nome"] if k in pai else ""})
especies.sort(key=lambda x: x["nome"])

HTML = r"""<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Místicos: onde cada um aparece</title><style>
:root{--bg:#17131f;--card:#221c2e;--linha:#2f2740;--txt:#ece6f5;--suave:#a99cc0;--ouro:#e8c25a}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--txt);font:14px/1.45 system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
main{max-width:1100px;margin:auto;padding:16px}h1{margin:0 0 4px;font-size:22px}p.sub{margin:0 0 10px;color:var(--suave)}
.caixa{background:var(--card);border-radius:12px;padding:10px 12px;margin:8px 0;color:var(--suave);font-size:13px}.caixa b{color:var(--txt)}
.abas{display:flex;gap:6px;margin:12px 0}.abas button{flex:1;background:var(--card);color:var(--txt);border:1px solid var(--linha);border-radius:10px;padding:10px;font-weight:700;font-size:14px}
.abas button.on{background:var(--ouro);color:#1b1408;border-color:var(--ouro)}
.chips{display:flex;flex-wrap:wrap;gap:6px;margin:6px 0 12px}.chips button{background:var(--card);color:var(--txt);border:1px solid var(--linha);border-radius:999px;padding:6px 12px;font-size:13px}
.chips button.on{border-color:var(--ouro);color:var(--ouro)}
h2{font-size:18px;margin:18px 0 6px;padding:6px 10px;border-radius:8px}
.zona{background:var(--card);border-radius:12px;padding:10px 12px;margin:8px 0}
.zona h3{margin:0 0 8px;font-size:15px}.zona h3 small{color:var(--suave);font-weight:400}
.lin{display:grid;grid-template-columns:1fr auto 70px;gap:8px;align-items:center;padding:4px 0;border-top:1px solid var(--linha)}
.lin:first-of-type{border-top:0}.nm{font-weight:600}.nm small{color:var(--suave);font-weight:400}
.el{display:inline-block;padding:1px 6px;border-radius:6px;font-size:11px;margin-left:4px;color:#fff;font-weight:500}
.r{font-size:11px;padding:1px 7px;border-radius:6px;background:var(--linha)}
.r.comum{color:#cfcfcf}.r.incomum{color:#7fe08a}.r.rara{color:#6ab8ff}.r.epica{color:#c88bff}.r.lendaria{color:#ffcf5a}.r.suprema{color:#ff7a7a}
.pct{text-align:right;font-variant-numeric:tabular-nums}.barra{height:5px;border-radius:3px;background:var(--ouro);margin-top:2px;opacity:.8}
input[type=search]{width:100%;background:var(--card);color:var(--txt);border:1px solid var(--linha);border-radius:8px;padding:9px 10px;font-size:14px;margin:6px 0}
.esp{background:var(--card);border-radius:10px;padding:8px 12px;margin:6px 0}.esp .o{color:var(--suave);font-size:13px;margin-top:2px}
.esp .o b{color:var(--txt);font-weight:500}.alerta{color:#ff9d7a}
</style></head><body><main>
<h1>Onde cada Místico aparece</h1>
<p class="sub">Zonas de natureza de cada reino, com a chance de cada espécie num encontro.</p>
<div class="caixa"><b>Como ler:</b> a % é a chance daquela espécie em cada encontro da zona, para um mago com Percepção 0 e nível abaixo de 50.
O sorteio pesa a raridade: comum 60, incomum 28, rara 9, épica 2,5. Lendárias só entram a partir do nível 50.<br>
<b>Em qualquer zona</b>, __DRAG__% dos encontros viram um <b>dragão</b> (1ª forma de qualquer elemento).
Nas zonas marcadas ⚔, __LUT__% viram um <b>lutador</b> em treinamento.</div>
<div class="abas"><button id="a1" class="on">Por reino</button><button id="a2">Por espécie</button></div>
<div id="v1"><div class="chips" id="chips"></div><div id="reinos"></div></div>
<div id="v2" hidden><input type="search" id="busca" placeholder="Buscar espécie">
<div class="chips" id="filtro"></div><div id="lista"></div></div>
</main><script>
const R=__REINOS__, E=__ESP__, DRAG=__DRAGOES__, LUT=__LUTADORES__;
const COR={fogo:'#c7432b',agua:'#1c8aa3',floresta:'#3b7a3a',neve:'#4f75aa',pantano:'#56693a',vento:'#3f7fc4',pedra:'#7a5f50',neutro:'#6b6b7a'};
const el=l=>l.map(e=>`<span class="el" style="background:${COR[e]||'#555'}">${e}</span>`).join('');
let reinoSel='todos';
function chips(){const c=document.getElementById('chips');c.innerHTML=['todos',...R.map(r=>r.id)].map(id=>`<button data-r="${id}" class="${id===reinoSel?'on':''}">${id==='todos'?'Todos':R.find(r=>r.id===id).nome}</button>`).join('');
 c.querySelectorAll('button').forEach(b=>b.onclick=()=>{reinoSel=b.dataset.r;chips();reinos()})}
function reinos(){document.getElementById('reinos').innerHTML=R.filter(r=>reinoSel==='todos'||r.id===reinoSel).map(r=>{
 const uni=new Set();r.zonas.forEach(z=>z.esp.forEach(s=>uni.add(s.id)));
 return `<h2 style="background:${COR[r.tema]}33;border-left:4px solid ${COR[r.tema]}">${r.nome} <small style="color:var(--suave);font-weight:400;font-size:13px">· ${uni.size} espécies em ${r.zonas.length} zonas</small></h2>`+
 r.zonas.map(z=>`<div class="zona"><h3>${z.nome}${z.lut?' ⚔':''} <small>· ${z.esp.length} espécies</small></h3>`+
 z.esp.map(s=>`<div class="lin"><div class="nm">${s.nome}${el(s.el)}${s.cl?` <small>${s.cl}</small>`:''}${s.obs?` <small class="alerta">${s.obs}</small>`:''}</div><span class="r ${s.rar}">${s.rar}</span>
 <div class="pct">${s.pct.toFixed(1)}%<div class="barra" style="width:${Math.min(100,s.pct*1.6)}%"></div></div></div>`).join('')+`</div>`).join('')}).join('')}
let filt='todas';
const FILT={todas:'Todas',natureza:'Aparecem na natureza',dragao:'Dragões',lutador:'Lutadores',evolucao:'Só por evolução',nunca:'1ª forma que não aparece'};
function filtro(){const c=document.getElementById('filtro');c.innerHTML=Object.entries(FILT).map(([k,v])=>`<button data-f="${k}" class="${k===filt?'on':''}">${v}</button>`).join('');
 c.querySelectorAll('button').forEach(b=>b.onclick=()=>{filt=b.dataset.f;filtro();lista()})}
function lista(){const q=busca.value.toLowerCase();
 const L=E.filter(s=>(!q||s.nome.toLowerCase().includes(q))&&(filt==='todas'||(filt==='natureza'&&s.onde.length)||(filt==='dragao'&&s.cl==='dragao')
  ||(filt==='lutador'&&s.cl==='lutador')||(filt==='evolucao'&&!s.base&&!s.onde.length)||(filt==='nunca'&&s.base&&!s.onde.length&&!s.drag&&!s.lut)));
 document.getElementById('lista').innerHTML=`<p class="sub">${L.length} espécies</p>`+L.map(s=>{let o=[];
  if(s.onde.length)o.push('<b>Natureza:</b> '+s.onde.join(' · '));
  if(s.drag)o.push('<b>Dragão:</b> aparece em qualquer zona de qualquer reino (raro)');
  if(s.lut)o.push('<b>Lutador:</b> aparece nas zonas ⚔');
  if(s.de)o.push('<b>Evolui de</b> '+s.de);
  if(!o.length)o.push('<span class="alerta">Não aparece em nenhum lugar ainda (lendária de raid, chefe ou prêmio)</span>');
  return `<div class="esp"><div class="nm">${s.nome}${el(s.el)} <span class="r ${s.rar}">${s.rar}</span>${s.cl?` <small style="color:var(--suave)">${s.cl}</small>`:''}</div><div class="o">${o.join('<br>')}</div></div>`}).join('')}
a1.onclick=()=>{a1.className='on';a2.className='';v1.hidden=false;v2.hidden=true};
a2.onclick=()=>{a2.className='on';a1.className='';v2.hidden=false;v1.hidden=true};
busca.oninput=lista;chips();reinos();filtro();lista();
</script></body></html>"""

html = (HTML.replace("__REINOS__", json.dumps(dados, ensure_ascii=False)).replace("__ESP__", json.dumps(especies, ensure_ascii=False))
        .replace("__DRAGOES__", json.dumps(dragoes)).replace("__LUTADORES__", json.dumps(lutadores))
        .replace("__DRAG__", str(round(enc.get("chance_dragao", 0) * 100, 1)).replace(".0", ""))
        .replace("__LUT__", str(round(enc.get("chance_lutador", 0) * 100, 1)).replace(".", ",")))
open(os.path.join(RAIZ, "docs/arte/tabela-habitats.html"), "w", encoding="utf-8").write(html)
sem = [s["nome"] for s in especies if s["base"] and not s["onde"] and not s["drag"] and not s["lut"]]
print(len(dados), "reinos;", sum(len(r["zonas"]) for r in dados), "zonas; 1ª forma sem lugar:", sem)
