#!/usr/bin/env python3
"""Página com os atributos de todas as espécies (docs/arte/tabela-especies.html).

Mostra o base de HP, ATK, DEF e VEL, a soma e quanto cada uma chega no nível 50.
Os números são editáveis na página; o botão "Copiar alterações" gera o texto para mandar ao Claude.
Rodar: python ferramentas/gerar_tabela_especies.py
"""
import json, os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
esp = json.load(open(os.path.join(RAIZ, "jogo/data/especies.json"), encoding="utf-8"))["especies"]
prog = json.load(open(os.path.join(RAIZ, "jogo/data/progressao.json"), encoding="utf-8"))
nmax = int(prog["mistico"]["nivel_max"])

# estágio na linha de evolução
pai = {}
for k, v in esp.items():
    ev = v.get("evolucao")
    if ev and ev.get("para") in esp:
        pai[ev["para"]] = k
def estagio(k):
    n = 1
    while k in pai:
        k = pai[k]; n += 1
    return n
def evolui(k):
    return 1 if esp[k].get("evolucao", {}).get("para") in esp else 0

linhas = []
for k, v in esp.items():
    linhas.append({"id": k, "nome": v["nome"], "el": v.get("elementos", []), "rar": v.get("raridade", ""),
                   "cl": v.get("classe", ""), "est": estagio(k), "evo": evolui(k),
                   "hp": v["hp"], "atk": v["atk"], "def": v["def"], "vel": v.get("vel", 50)})

HTML = r"""<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Místicos: força de cada espécie</title>
<style>
:root{--bg:#17131f;--card:#221c2e;--linha:#2f2740;--txt:#ece6f5;--suave:#a99cc0;--ouro:#e8c25a;--mud:#3d2f12}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--txt);font:14px/1.4 system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
header{padding:16px 16px 8px;max-width:1200px;margin:auto}h1{margin:0 0 4px;font-size:22px}
p.sub{margin:0 0 10px;color:var(--suave)}
.caixa{background:var(--card);border-radius:12px;padding:10px 12px;margin:8px 0;color:var(--suave);font-size:13px}
.caixa b{color:var(--txt)}
.barra{display:flex;flex-wrap:wrap;gap:8px;align-items:center;max-width:1200px;margin:auto;padding:0 16px 10px}
input[type=search],select{background:var(--card);color:var(--txt);border:1px solid var(--linha);border-radius:8px;padding:8px 10px;font-size:14px}
button{background:var(--ouro);color:#1b1408;border:0;border-radius:8px;padding:9px 14px;font-weight:700;font-size:14px;cursor:pointer}
button.sec{background:var(--card);color:var(--txt);border:1px solid var(--linha)}
#conta{color:var(--suave);font-size:13px}
.tab{max-width:1200px;margin:auto;padding:0 8px 80px;overflow-x:auto}
table{border-collapse:collapse;width:100%;min-width:900px}
th,td{padding:6px 8px;border-bottom:1px solid var(--linha);text-align:right;white-space:nowrap}
th{position:sticky;top:0;background:#1d1828;color:var(--suave);font-weight:600;cursor:pointer;user-select:none;font-size:12px}
th.l,td.l{text-align:left}
td.nome{position:sticky;left:0;z-index:1;background:var(--bg);font-weight:600;text-align:left}
th:first-child{left:0;z-index:3}
tr:hover td{background:#1f1a2b}tr:hover td.nome{background:#1f1a2b}
.el{display:inline-block;padding:1px 6px;border-radius:6px;font-size:11px;margin-right:3px;color:#fff}
.r{font-size:11px;padding:1px 6px;border-radius:6px;background:var(--linha)}
input.n{width:54px;background:transparent;color:var(--txt);border:1px solid transparent;border-radius:6px;padding:3px 4px;text-align:right;font:inherit}
input.n:focus{border-color:var(--ouro);outline:none;background:#120f18}
input.n.mud{background:var(--mud);border-color:var(--ouro)}
td.soma{font-weight:700}td.n50{color:var(--suave)}
.bar{height:6px;border-radius:3px;background:linear-gradient(90deg,#6ac1ff,#e8c25a,#ff6a5a);opacity:.85}
#saida{display:none;max-width:1200px;margin:8px auto;padding:0 16px}
#saida textarea{width:100%;height:140px;background:var(--card);color:var(--txt);border:1px solid var(--linha);border-radius:8px;padding:8px;font:13px ui-monospace,monospace}
</style></head><body>
<header>
<h1>Força de cada espécie</h1>
<p class="sub">__N__ espécies, da mais forte para a mais fraca (toque no título da coluna para ordenar; ✓ na Forma = forma final). Toque num número para mudar. As células alteradas ficam douradas; depois toque em <b>Copiar alterações</b> e me mande o texto.</p>
<div class="caixa">
<b>Como funciona o atributo:</b> cada espécie tem um <b>base</b> de HP, ATK, DEF e VEL. Cada indivíduo soma um IV de 0 a 15 (sorteado) ao HP, ATK e DEF.
O valor final é <b>(base + IV) × (1 + (nível − 10) × 0,03)</b>: ×0,73 no nível 1, ×1,0 no 10, ×1,6 no 30 e <b>×2,2 no nível __NMAX__</b> (o máximo dos Místicos).
A coluna <b>Soma</b> (HP+ATK+DEF+VEL) é o "teto" da espécie: quanto maior, mais forte. As colunas <b>no __NMAX__</b> mostram o valor com IV médio (7).
</div>
</header>
<div class="barra">
<input type="search" id="busca" placeholder="Buscar nome ou id">
<select id="fel"><option value="">Todos os elementos</option></select>
<select id="frar"><option value="">Todas as raridades</option></select>
<select id="fcl"><option value="">Todas as classes</option></select>
<select id="fest"><option value="">Todas as formas</option><option value="final">Só formas finais</option><option value="1">1ª forma</option><option value="2">2ª forma</option><option value="3">3ª forma</option></select>
<button id="copiar">Copiar alterações</button><button class="sec" id="desfazer">Desfazer tudo</button>
<span id="conta"></span>
</div>
<div id="saida"><textarea id="txt" readonly></textarea></div>
<div class="tab"><table><thead><tr>
<th class="l" data-k="nome">Espécie</th><th data-k="hp">HP</th><th data-k="atk">ATK</th><th data-k="def">DEF</th><th data-k="vel">VEL</th><th data-k="soma">Soma</th><th class="l">Força</th>
<th class="l" data-k="el">Elementos</th><th class="l" data-k="rar">Raridade</th><th class="l" data-k="cl">Classe</th><th data-k="est">Forma</th>
<th data-k="hp50">HP no __NMAX__</th><th data-k="atk50">ATK no __NMAX__</th><th data-k="def50">DEF no __NMAX__</th>
</tr></thead><tbody id="corpo"></tbody></table></div>
<script>
const D=__DADOS__, NMAX=__NMAX__, F=1+(NMAX-10)*0.03;
const COR={fogo:'#c7432b',agua:'#1c8aa3',floresta:'#3b7a3a',neve:'#4f75aa',pantano:'#56693a',vento:'#3f7fc4',pedra:'#7a5f50',neutro:'#6b6b7a'};
const RAR=['comum','incomum','rara','epica','lendaria','suprema'];
const ORIG={};D.forEach(d=>ORIG[d.id]={hp:d.hp,atk:d.atk,def:d.def,vel:d.vel});
const sel=(id,vals,fmt)=>{const s=document.getElementById(id);vals.forEach(v=>{const o=document.createElement('option');o.value=v;o.textContent=fmt?fmt(v):v;s.appendChild(o)})};
sel('fel',Object.keys(COR));sel('frar',RAR);sel('fcl',['nenhuma','dragao','lutador','inseto']);
let ord={k:'soma',d:-1};
const soma=d=>d.hp+d.atk+d.def+d.vel, v50=b=>Math.round((b+7)*F);
const maxSoma=Math.max(...D.map(soma));
function val(d,k){return k==='soma'?soma(d):k==='hp50'?d.hp:k==='atk50'?d.atk:k==='def50'?d.def:k==='el'?d.el.join():k==='rar'?RAR.indexOf(d.rar):d[k]}
function desenhar(){
 const q=busca.value.toLowerCase(),fe=fel.value,fr=frar.value,fc=fcl.value,fs=fest.value;
 let L=D.filter(d=>(!q||d.nome.toLowerCase().includes(q)||d.id.includes(q))&&(!fe||d.el.includes(fe))&&(!fr||d.rar===fr)
  &&(!fc||(fc==='nenhuma'?!d.cl:d.cl===fc))&&(!fs||(fs==='final'?!d.evo:d.est==+fs)));
 L.sort((a,b)=>{const x=val(a,ord.k),y=val(b,ord.k);return (x>y?1:x<y?-1:0)*ord.d});
 corpo.innerHTML=L.map(d=>{const s=soma(d);
  const inp=k=>`<input class="n${d[k]!==ORIG[d.id][k]?' mud':''}" inputmode="numeric" data-id="${d.id}" data-k="${k}" value="${d[k]}">`;
  return `<tr><td class="nome">${d.nome}</td>
  <td>${inp('hp')}</td><td>${inp('atk')}</td><td>${inp('def')}</td><td>${inp('vel')}</td><td class="soma">${s}</td>
  <td class="l" style="width:110px"><div class="bar" style="width:${Math.round(s/maxSoma*100)}%"></div></td>
  <td class="l">${d.el.map(e=>`<span class="el" style="background:${COR[e]||'#555'}">${e}</span>`).join('')}</td>
  <td class="l"><span class="r">${d.rar}</span></td><td class="l">${d.cl||''}</td><td>${d.est}${d.evo?'':' ✓'}</td>
  <td class="n50">${v50(d.hp)}</td><td class="n50">${v50(d.atk)}</td><td class="n50">${v50(d.def)}</td></tr>`}).join('');
 const m=D.filter(d=>['hp','atk','def','vel'].some(k=>d[k]!==ORIG[d.id][k])).length;
 conta.textContent=`${L.length} mostradas · ${m} alteradas`;
}
corpo.addEventListener('change',e=>{const t=e.target;if(!t.dataset.id)return;const v=parseInt(t.value,10);const d=D.find(x=>x.id===t.dataset.id);
 if(!isNaN(v)&&v>0)d[t.dataset.k]=v;desenhar()});
document.querySelectorAll('th[data-k]').forEach(th=>th.onclick=()=>{const k=th.dataset.k;ord=ord.k===k?{k,d:-ord.d}:{k,d:k==='nome'||k==='el'?1:-1};desenhar()});
[busca,fel,frar,fcl,fest].forEach(x=>x.oninput=desenhar);
copiar.onclick=()=>{const out=[];D.forEach(d=>{const o=ORIG[d.id];const ch=['hp','atk','def','vel'].filter(k=>d[k]!==o[k]).map(k=>`${k.toUpperCase()} ${o[k]}→${d[k]}`);
 if(ch.length)out.push(`${d.nome} (${d.id}): ${ch.join(', ')}`)});
 const t=out.length?'Mudar atributos base das espécies:\n'+out.join('\n'):'Nenhuma alteração.';
 saida.style.display='block';txt.value=t;txt.select();(navigator.clipboard?navigator.clipboard.writeText(t):Promise.reject()).then(()=>copiar.textContent='Copiado!').catch(()=>copiar.textContent='Selecione e copie abaixo');
 setTimeout(()=>copiar.textContent='Copiar alterações',2500)};
desfazer.onclick=()=>{D.forEach(d=>Object.assign(d,ORIG[d.id]));saida.style.display='none';desenhar()};
desenhar();
</script></body></html>"""

html = (HTML.replace("__DADOS__", json.dumps(linhas, ensure_ascii=False))
        .replace("__NMAX__", str(nmax)).replace("__N__", str(len(linhas))))
open(os.path.join(RAIZ, "docs/arte/tabela-especies.html"), "w", encoding="utf-8").write(html)
print(len(linhas), "espécies")
