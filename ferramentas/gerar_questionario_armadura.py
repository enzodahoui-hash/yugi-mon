"""Página do questionário de MMORPG: armadura e equipamento do mago, para o dono aprovar.
Uso: python3 ferramentas/gerar_questionario_armadura.py  →  docs/relatorios/armadura-do-mago.html"""
import base64
import html
import io
import re
from pathlib import Path
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
velha = (RAIZ / "docs/relatorios/o-que-falta.html").read_text(encoding="utf-8")
css = velha[velha.index("<style>") + 7:velha.index("</style>")]
e = html.escape

ESCOLHAS = [
    ("P1", "Quantas peças o mago veste?", "Hoje o traje é um desenho só, sem efeito nas lutas.",
     [("3 peças", "Cajado, manto e botas. Simples, mas acaba rápido."), ("5 peças", "Chapéu, manto, luvas, botas e cajado. Dá conjunto e cabe numa tela."), ("8 ou mais", "Entram brincos, cinto e capa. Muita coisa para cuidar junto com as criaturas.")], 1),
    ("P2", "Quanto a armadura ajuda nas lutas?", "É o ganho com as 5 peças no máximo. Hoje os bônus do mago param em +60% de ataque, defesa e vida.",
     [("Leve, até +10%", "A criatura continua mandando na luta."), ("Média, até +20%", "Dá para sentir. Raids e torres precisam ficar mais fortes."), ("Forte, até +35%", "Vira jogo de armadura. Todas as lutas precisam de conta nova.")], 0),
    ("P3", "O que acontece quando o reforço falha?", "Vale do +6 para cima. Até o +5 o reforço nunca falha.",
     [("Só gasta o material", "Cada falha aumenta a chance seguinte, até ficar garantido."), ("Desce um nível", "Mais tensão, mais raiva."), ("Pode quebrar a peça", "Como no Lineage antigo. Dá medo de tentar e perde-se semanas num clique.")], 0),
    ("P4", "A armadura muda o desenho do mago?", "O jogo tem 34 trajes, e 6 já são armaduras.",
     [("Não, o traje é a aparência", "Você veste o traje que gosta e a peça dá a força. Não precisa de arte nova."), ("Sim, cada peça aparece", "Precisa de arte sua para cada peça, no menino e na menina, em 4 direções.")], 0),
    ("P5", "Ela vale no Circuito dos Magos?", "Os espíritos já valem nos duelos.",
     [("Não vale", "No Circuito ganha quem monta e joga melhor."), ("Vale", "Quem tem mais tempo de jogo leva vantagem.")], 0),
]

P = [
    ("vestir", "Vestir e fortalecer", "O coração da ideia. Sem a E1, as outras não existem.", [
        ("E1", "Peças que o mago veste", "sim", "O mago tem atributos, Árvore Arcana, espíritos e relíquias, mas nada no corpo dele.", "Uma tela com o mago no meio e as peças em volta. Cada peça cuida de uma coisa só, como na figura do topo. Raridades: comum, rara, épica e lendária.", "Um motivo novo para olhar o seu mago, sem mexer nas criaturas."),
        ("E2", "Reforço de +1 a +10", "sim", "As relíquias sobem de nível, mas nada que o mago veste sobe.", "Reforçar gasta Aço e minério na Forja da casa. O +7, o +9 e o +10 acendem a aura que você já aprovou.", "Um destino caro para o Aço, com nível à vista."),
        ("E3", "Trocar sem perder o reforço", "sim", "Não existe ainda.", "Achou uma peça melhor? O reforço passa para ela, pagando Aço.", "Ninguém fica com medo de gastar cedo."),
        ("E4", "Conjunto de reino", "sim", "As relíquias dão bônus com 2 do mesmo conjunto.", "Cada reino tem o seu conjunto. Com 3 peças, as criaturas daquele tipo batem mais. Com todas, ganham também defesa.", "Times de um tipo só viram um plano de verdade."),
        ("E5", "Linha extra sorteada", "sim", "Duas peças iguais seriam sempre iguais.", "Peça rara vem com 1 linha extra, épica com 2 e lendária com 3: captura, Aço, XP, mana. Dá para sortear uma linha de novo com Pó Espiritual.", "Sempre pode cair uma melhor. É o “excelente” do MU, com menos linhas."),
    ]),
    ("conseguir", "Onde conseguir e como usar", "Para a peça ser um objetivo, e não só sorte.", [
        ("E6", "Cada atividade solta uma peça", "sim", "Os prêmios se repetem: baú, Aço e selo.", "Raid solta cajado. Ginásio, manto. Mina, luvas. Invasão Dourada, botas. Cerco de Domingo e Torre sem Fim, chapéu.", "Você escolhe o que jogar pelo que falta."),
        ("E7", "Peça lendária montada", "sim", "O melhor item costuma vir só da sorte.", "Um modelo mostra as 3 partes da peça, cada uma de um lugar: raid, cerco e torre. Juntou, forjou.", "Uma meta de semanas que sempre anda."),
        ("E8", "Três conjuntos salvos", "sim", "Só os espíritos têm conjuntos salvos.", "Captura, Luta e Mina. Um toque troca armadura e espíritos juntos.", "Ninguém troca peça por peça."),
        ("E9", "Poder do Mago", "sim", "Nada diz se o mago está forte ou fraco para o nível.", "Um número só na Ficha, somando tudo, e uma lista curta do que sobe mais fácil agora.", "Você sempre sabe o que melhorar. O MIR4 faz isso."),
        ("E10", "Carta do cajado", "sim", "Você começa a luta só com as cartas do deck.", "Cajado épico ou lendário dá uma carta própria no começo da luta, usada uma vez.", "O mago aparece na luta, e não só o bônus dele."),
        ("E11", "Álbum de armaduras", "depois", "Já existem conquistas e Maestria para colecionar.", "Cada peça diferente que você achar fica registrada e dá moldura e título, sem força.", "Coleção para quem gosta. Pode vir quando houver muitas peças."),
    ]),
    ("cuidar", "Para se preocupar", "Aqui o mago passa a correr risco. Dá mais clima de MMORPG, mas também mais trabalho.", [
        ("E12", "Armadura que perde o brilho", "depois", "Nada se gasta no mago.", "Só derrota em raid, torre e cerco tira brilho. Com brilho zero, a armadura ajuda metade. Consertar custa Aço, e ela nunca quebra.", "Perder pesa um pouco. Conserto demais é das coisas que mais cansam em MMORPG, por isso eu esperaria."),
        ("E13", "Chefe de raid que mira no mago", "depois", "O chefe só ataca as criaturas.", "O mago ganha fôlego na raid. Alguns golpes vão nele, e o manto segura. Sem fôlego, você fica alguns segundos sem jogar cartas.", "Raid com mais tensão. Muda o equilíbrio de todas as raids."),
        ("E14", "Lugares que pedem a peça certa", "depois", "O Ermo de Umbra só pede nível 40.", "No Ermo e nos lugares extremos, a sombra, o calor ou o frio cansam o time aos poucos. A peça certa protege.", "Preparar a viagem vira parte do jogo."),
    ]),
    ("fora", "Eu deixaria de fora", "São comuns em MMORPG, mas aqui atrapalham. Se quiser alguma, marque Sim.", [
        ("E15", "Peso na mochila", "nao", "A mochila não tem limite de peso.", "Itens pesados deixariam o mago lento.", "Só faz a pessoa parar de jogar para arrumar a bolsa."),
        ("E16", "Encaixe de pedras na armadura", "nao", "As relíquias já se encaixam nos espíritos.", "Pedras presas em cada peça da armadura.", "Seria o mesmo sistema duas vezes."),
        ("E17", "Classes fixas", "nao", "A Árvore Arcana já deixa escolher um caminho e refazer.", "Escolher guerreiro, arqueiro ou mago no começo.", "Prende o jogador numa escolha feita sem conhecer o jogo."),
        ("E18", "Comprar força com dinheiro", "nao", "Loja e passe estão guardados para o online.", "Vender peça ou reforço por dinheiro de verdade.", "Quem não paga perde a vontade de competir. Aparência paga, sim. Força, não."),
    ]),
]

FONTES = [("Lineage 2: reforço seguro até +3 ou +4", "https://www.ludo.guide/guide/lineage-ii/enchanting-augmenting/enchanting-upgrading-equipment"),
          ("Lineage 2: bônus do conjunto +6", "https://forums.lineage2.com/topic/10478-set-6-how-much-parts-from-the-set"),
          ("MU Online: itens excelentes, até 6 linhas", "https://muonlinefanz.com/guide/items/excellent"),
          ("Por que o desgaste cansa e quando funciona", "https://www.tentonhammer.com/articles/why-mmo-gear-durability-still-matters-a-lot-today"),
          ("Ultima Forever tirou o desgaste das lutas", "https://ultimacodex.com/2013/11/ultima-forever-equipment-will-no-longer-degrade-due-to-combat-damage/")]

ROT = {"sim": "Eu faria", "depois": "Pode esperar", "nao": "Eu não faria"}


def escolha(c):
    k, t, hoje, ops, rec = c
    b = "".join(f'<button type="button" data-v="{e(n)}" aria-pressed="false"><b>{e(n)}{" <i>eu faria</i>" if i == rec else ""}</b><span>{e(d)}</span></button>' for i, (n, d) in enumerate(ops))
    return f'<article class="esc" id="{k}" data-o="{e(ops[rec][0])}"><div class="tit"><b>{k}</b><h3>{e(t)}</h3></div><p class="sub">{e(hoje)}</p><div class="ops" role="group" aria-label="Resposta para {k}">{b}</div></article>'


def ideia(c):
    k, t, o, h, m, g = c
    b = "".join(f'<button type="button" data-v="{v}" aria-pressed="false">{v}</button>' for v in ("Sim", "Não", "Depois"))
    return (f'<article class="ide" id="{k}" data-o="{dict(sim="Sim", depois="Depois", nao="Não")[o]}"><div class="tit"><b>{k}</b><h3>{e(t)}</h3><i class="{o}">{ROT[o]}</i></div>'
            f'<dl><dt>Hoje</dt><dd>{e(h)}</dd><dt>Muda</dt><dd>{e(m)}</dd><dt>{"Porquê" if o == "nao" else "Ganho"}</dt><dd>{e(g)}</dd></dl>'
            f'<div class="resp" role="group" aria-label="Resposta para {k}">{b}</div></article>')


def arte():
    im = Image.open(RAIZ / "jogo/arte/personagens/protagonista_menino_adolescente_frente.png").convert("RGBA")
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def figura():
    """O mago do jogo com as 5 peças apontadas."""
    s = ['<svg viewBox="0 0 400 450" role="img" aria-label="O mago com as cinco peças: chapéu, manto, luvas, botas e cajado">',
         '<ellipse cx="200" cy="436" rx="86" ry="11" fill="#0008"/>',
         '<path d="M292 60V430" stroke="#5b3b22" stroke-width="9" stroke-linecap="round"/><path d="M290 62V428" stroke="#a8763c" stroke-width="3"/><path d="M292 18l17 25-17 25-17-25z" fill="#6fdcff" stroke="#120c28" stroke-width="3"/><path d="M292 24v38l-11-19z" fill="#d6f6ff"/>',
         f'<image href="{arte()}" x="130" y="6" width="140" height="432"/>']
    for nome, l1, l2, x, y, px, py, lado in (("Chapéu", "captura e", "encontros", 6, 34, 196, 40, "start"), ("Luvas", "mina e", "Aço Negro", 6, 268, 134, 262, "start"),
                                            ("Manto", "vida e defesa", "do time", 6, 142, 146, 170, "start"), ("Cajado", "ataque", "e cartas", 394, 104, 298, 92, "end"), ("Botas", "andar e", "chocar ovos", 394, 372, 252, 392, "end")):
        fim = x + 74 if lado == "start" else x - 66
        s.append(f'<path d="M{fim} {y - 6}L{px} {py}" stroke="#6fdcff" stroke-width="2"/><circle cx="{px}" cy="{py}" r="5" fill="#6fdcff" stroke="#120c28" stroke-width="2"/>'
                 f'<text x="{x}" y="{y}" text-anchor="{lado}" class="n">{nome}</text><text x="{x}" y="{y + 19}" text-anchor="{lado}">{l1}</text><text x="{x}" y="{y + 36}" text-anchor="{lado}">{l2}</text>')
    return "".join(s) + "</svg>"


n = sum(len(s[3]) for s in P)
sec = "".join(f'<section class="band{" par" if i % 2 else ""}" id="{s[0]}"><div class="in"><h2>{s[1]}</h2><p class="sub">{s[2]}</p><br>{"".join(map(ideia, s[3]))}</div></section>' for i, s in enumerate(P))
desc = f"Questionário do jogo Místicos sobre armadura e equipamento do mago, com ideias de MMORPG como Lineage e MU: 5 escolhas de regra e {n} ideias para aprovar. Cada ideia diz como é hoje, o que muda e o ganho, com botões Sim, Não e Depois e um botão que copia as respostas. Fundo roxo escuro, com o mago e as peças apontadas."
extra = """
.topo .in{grid-template-columns:minmax(0,6fr) minmax(0,6fr)}svg{display:block;width:100%;max-width:520px;margin:auto}svg text{fill:#c3b8e6;font-size:15.5px}svg .n{fill:#f3eeff;font-size:20px;font-weight:700}
.esc{grid-template-columns:minmax(0,1fr)}.esc p{margin:0}.ops{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr));gap:10px}
.ops button{text-align:start;padding:12px 14px;font-weight:400;display:grid;align-content:start;gap:4px}.ops b{font-size:18px}.ops i{font-style:normal;font-size:14px;color:var(--v);margin-inline-start:6px}.ops span{color:var(--s);font-size:16px;line-height:1.35}
.ops button[aria-pressed=true] span,.ops button[aria-pressed=true] i{color:#120c28}
.fontes a{color:var(--a)}.fontes li{margin:6px 0}
@media(max-width:760px){.topo .in{grid-template-columns:minmax(0,1fr)}.fim span{flex-basis:100%}.fim button{flex:1}}
"""
js = """{
const K='misticos-armadura-1',its=[...document.querySelectorAll('article')];let r={};
try{r=JSON.parse(localStorage.getItem(K))||{}}catch(e){}
const pinta=()=>{for(const a of its)for(const b of a.querySelectorAll('button'))b.setAttribute('aria-pressed',r[a.id]===b.dataset.v);
const n=its.filter(a=>r[a.id]).length;document.getElementById('conta').textContent=n?`${n} de ${its.length} respondidas`:'Nenhuma respondida ainda';
try{localStorage.setItem(K,JSON.stringify(r))}catch(e){}};
for(const a of its)for(const b of a.querySelectorAll('button'))b.addEventListener('click',()=>{r[a.id]===b.dataset.v?delete r[a.id]:r[a.id]=b.dataset.v;pinta()});
document.getElementById('tudo').addEventListener('click',()=>{for(const a of its)r[a.id]??=a.dataset.o;pinta()});
document.getElementById('copiar').addEventListener('click',async e=>{const bt=e.target,esc=its.filter(a=>a.classList.contains('esc')),ide=its.filter(a=>a.classList.contains('ide'));
const t='Respostas da armadura\\n'+esc.map(a=>a.id+': '+(r[a.id]||'sem resposta')).join('\\n')+'\\n'+['Sim','Não','Depois'].map(v=>v+': '+(ide.filter(a=>r[a.id]===v).map(a=>a.id).join(', ')||'nenhuma')).join('\\n');
const s=document.getElementById('saida');s.value=t;
try{await navigator.clipboard.writeText(t);bt.textContent='Copiado. Cole no chat'}catch(_){s.style.display='block';s.select()}});
pinta();
}"""
fim = re.search(r'<div class="fim">.*?</div>', velha, re.S).group(0)
pg = f"""<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Armadura do mago</title>
<meta name="claude:search" content="{e(desc)}">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Alegreya+Sans:wght@400;500;700&family=Alegreya:wght@700&display=swap">
<style>{css}{extra}</style></head><body>
<header class="band topo"><div class="in"><div><h1>Dá para vestir o mago sem tirar o lugar das criaturas</h1>
<p>Hoje o traje é só aparência. A proposta é dar 5 peças ao mago, cada uma com uma função, reforçadas na Forja da sua casa.</p>
<p>São <strong>{len(ESCOLHAS)} escolhas</strong> de regra e <strong>{n} ideias</strong>. Marque, copie as respostas no fim da página e cole no chat. Nada disso está no jogo ainda: só entra o que você aprovar.</p></div>
<figure>{figura()}</figure></div></header>
<nav aria-label="Partes da página"><a href="#regras">Escolhas</a>{"".join(f'<a href="#{s[0]}">{s[1]}</a>' for s in P)}</nav>
<section class="band par" id="regras"><div class="in"><h2>Primeiro, as regras</h2><p class="sub">Estas respostas mudam todas as outras.</p><br>{"".join(map(escolha, ESCOLHAS))}</div></section>
{sec}
<section class="band"><div class="in fontes"><h2>De onde veio</h2><p class="sub">Só as ideias. Nomes, desenhos e números do Místicos são próprios.</p><ul>{"".join(f'<li><a href="{u}">{e(t)}</a></li>' for t, u in FONTES)}</ul></div></section>
{fim}<script>{js}</script></body></html>"""
(RAIZ / "docs/relatorios/armadura-do-mago.html").write_text(pg, encoding="utf-8")
print(len(pg), n)
