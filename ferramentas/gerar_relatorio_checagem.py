#!/usr/bin/env python3
"""Página do relatório da checagem completa (24/12): o que já foi feito e as mudanças que esperam o ok do dono.
Uso: python3 ferramentas/gerar_relatorio_checagem.py  ->  docs/relatorios/checagem-completa.html
Cada proposta: (id, título, hoje, mudança, o que ganha, opinião). opinião: sim, depois ou nao."""
import base64, io, json, os
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FEITO = [
    ("Mochila única", "Oito abas. Cada item diz o que é, para que serve, onde usar e como conseguir mais, com botão que leva até lá."),
    ("Circuito dos Magos", "Séries de 5 duelos, 7 divisões, temporada de 5 semanas e prêmio pelo número de vitórias."),
    ("Duelo que vale a pena", "Aluno 1.200 de Aço na 1ª vitória do dia, prova 5.000, Liga 15.000. São 63 magos com time, estilo e placar próprios."),
    ("Por que perdi", "Até duas frases dizem o que pesou, com os botões Revanche e Trocar o time."),
    ("Meta da semana", "Nove metas em 3 trilhas e 1 de 3 prêmios no domingo. Sete selos chamam uma criatura rara."),
    ("Defeitos corrigidos", "Fala presa ao entrar em casa, porta da Arena que não abria o duelo, letreiros um por cima do outro, itens com texto errado, Fundir tudo sem perguntar, cartas ilegíveis no Deck, prêmio da raid que sumia no canto, \"Ir até lá\" da Guilda que parava na porta, liga que reduzia o time sem avisar e bônus de espírito que passava para a luta seguinte."),
]

CAP = [
 ("duelos", "Duelos e o futuro PvP", "O jogador de teste simulou cerca de 35 mil duelos com as regras do jogo.", [
  ("D1", "Rival com a mesma inteligência no Auto e na mão", "Quando você desliga o Auto, o rival fica mais esperto. Por isso jogar na mão rende quase o mesmo que o Auto.", "O rival passa a ter um nível fixo: Aluno, Mago ou Mestre. Vencer na mão paga 25% mais Aço.", "Contra o mesmo rival, a vitória na mão sobe de cerca de 50% para 77%. Saber jogar passa a valer.", "sim"),
  ("D2", "Regra igual para os dois lados nas ligas", "Só você começa com 3 de mana, o rival começa com 1. Empate na rodada 15 conta como derrota.", "Os dois começam com 3 de mana, deck de 12 cartas e sem bônus de fora nas ligas de 1.000 e 2.000. No empate vence quem causou mais dano.", "Ninguém do outro lado vai reclamar de regra torta quando houver jogadores de verdade.", "sim"),
  ("D3", "No máximo 1 criatura de cada espécie no time de duelo", "Três Guarabraseiros iguais vencem 95% das lutas.", "Nas ligas e no Circuito, uma de cada espécie.", "Acaba o time imbatível e a coleção ganha valor.", "sim"),
  ("D4", "Cartas supremas que valham a pena", "Custam 8 de mana, saem em média 0,7 vez por luta e rendem menos que o Óleo Arcano, que é incomum.", "Suprema custa 6. Óleo Arcano cura 18% em vez de 25%. No máximo 2 cópias da mesma carta.", "A carta mais rara deixa de decepcionar.", "sim"),
  ("D5", "Metal e Elétrico mais fortes", "Metal vence 36% e Elétrico 40% na liga de 2.000. Os outros ficam entre 50% e 55%.", "Mais 15% de vida para Metal e 8% para Elétrico, medindo de novo depois.", "Todos os elementos perto de 50%.", "sim"),
  ("D6", "Formação que faça diferença", "Tanque na frente vence 54% e atacante na frente 53%: dá no mesmo.", "Quem fica atrás recebe 25% menos dano (hoje 10%). Corpo a corpo na frente bate 20% mais (hoje 10%).", "Arrumar o time vira decisão.", "sim"),
  ("D7", "Enxergar o rival", "Não dá para ver a mana nem as cartas dele, e você só tem 1 carta na mão.", "Mostrar a mana e as cartas que faltam ao rival, um aviso em quem prepara golpe forte e 3 cartas na mão (joga 1 por rodada).", "Dá para prever e responder, que é a graça de lutar contra outra pessoa.", "sim"),
  ("D8", "Criatura criada para a liga pequena", "Uma lendária nível 50 encolhe e entra na liga de 1.000. Não há motivo para criar uma pequena.", "Quem cabe sem encolher ganha 8% de vida e o selo \"No ponto\". No máximo 1 lendária por time.", "Dá uso às centenas de criaturas guardadas.", "depois"),
  ("D9", "Derrota difícil não apaga a sequência", "Perder um duelo de liga zera a sequência de até +50%.", "Derrota em liga, raid de 4 estrelas ou mais e Circuito não mexe na sequência. Na luta comum cai um degrau.", "Você arrisca mais.", "sim"),
  ("D10", "Darian luta com você na rua", "Ele provoca na frente da Arena, mas não aceita duelo. A Treinadora Vela nem aparece ali.", "Vela de pé ao lado da porta e um duelo por dia com o Darian, com o time e o placar dele.", "O rival da história vira rival de verdade.", "sim"),
  ("D11", "Ver uma criatura do próximo rival", "As três criaturas do rival só aparecem quando já não dá para trocar o time.", "Na tela do Circuito, uma das três aparece e as outras ficam em silhueta, ao lado de Trocar o time.", "Uma decisão antes de cada duelo.", "sim"),
 ]),
 ("raids", "Raids, lutas e captura", "A luta da torre foi o que o jogador de teste mais gostou. Estes pontos aproximam o resto dela.", [
  ("R1", "Desviar na raid valer a pena", "Na de 4 estrelas, quem erra todos os desvios vence 35% e quem acerta todos vence 45%.", "Cada desvio perfeito tira 25% do escudo do chefe e dá 1 de mana. O golpe crítico certo vem com 2 perfeitos seguidos, não 3.", "Quem desvia bem passa para perto de 65%.", "sim"),
  ("R2", "Raid de 3 a 5 minutos", "Leva de 5 a 10 minutos na velocidade normal, quase toda assistindo.", "Começa em x2 e volta a x1 na hora do desvio. Limite de 20 rodadas (hoje 30) e chefe com 15% menos vida nas de 3 a 5 estrelas.", "Metade do tempo, com o mesmo prêmio.", "sim"),
  ("R3", "Raid pagando Aço de verdade", "Uma raid de 4 estrelas dá 240 de Aço. As torres já pagam bem em Lumes desde a última mudança.", "Raid paga 800 de Aço por estrela.", "Uma raid de 4 estrelas passa a dar 3.200. Jogar passa a render, sem tirar nada da Vigília.", "sim"),
  ("R4", "Prêmio da captura numa faixa só", "Uma captura no nível 60 solta 14 linhas de texto no canto e 2 letreiros no meio.", "O painel do fim da luta mostra os prêmios em ícone e número. No mapa, no máximo 3 avisos por vez.", "Dá para ver o que você ganhou.", "sim"),
  ("R5", "Luta comum mais curta no fim do jogo", "No nível 45 são 7 turnos em média, e 14% das lutas passam de 10. A vitória é sempre certa.", "Acima do nível 30, selvagem comum ou incomum tem 25% menos vida e 10% mais ataque.", "Cerca de 5 turnos, com um pouco mais de risco.", "sim"),
  ("R6", "Confirmar a Carta de Aprisionamento", "O item de captura garantida é gasto no primeiro toque. A fruta desmarca a cada arremesso.", "A Carta pede um segundo toque. A fruta fica marcada, com o aviso de quantas restam.", "Ninguém perde a carta mais rara sem querer.", "sim"),
 ]),
 ("comeco", "Os primeiros minutos", "Quem não passa daqui não vê o resto do jogo.", [
  ("C1", "Abertura mais curta", "São 12 falas seguidas, com a interface inteira já ligada.", "Oito falas. Rotina, Festa, Criaturas e Mago aparecem depois da 1ª captura. Já está pronto e desligado, esperando você.", "Chega mais rápido à primeira luta, com 4 botões na barra em vez de 7.", "sim"),
  ("C2", "Guardar o mistério do Ozne", "A criação do personagem já diz \"Ozne:\" e depois a menina pergunta quem ele é.", "Nas duas telas de criação, \"Uma voz distante\".", "O \"???\" volta a funcionar.", "sim"),
  ("C3", "Primeira luta sem susto", "A 1ª criatura pode ter vantagem de tipo e deixar a sua com 1 de vida.", "Sortear uma sem vantagem contra a sua, com até 85% do seu PM.", "A primeira luta ensina, não assusta.", "sim"),
  ("C4", "Primeiro duelo jogado por você", "O duelo do Soldado se joga sozinho e acaba na 1ª rodada.", "Só nele o Auto começa desligado, com 3 dicas curtas, e o Soldado traz 2 criaturas.", "A pessoa aprende o duelo onde a história já pede.", "sim"),
  ("C5", "Missão da mina com 6 batidas", "A segunda missão pede 20 batidas: 2 min 20 s olhando uma barra.", "Seis batidas (41 s) e a última sempre solta um item.", "Ensina a mina sem cansar.", "sim"),
  ("C6", "Um sistema novo por vez", "No nível 5, no 10 e no 30 abrem vários sistemas juntos.", "Cada um abre num nível, com uma frase, uma tarefa de menos de 1 minuto e um prêmio. A Árvore passa do 5 para o 7. Save que já passou não perde nada.", "É a resposta para \"imagina quem nunca teve contato\".", "sim"),
 ]),
 ("clareza", "Telas, itens e moedas", "Nota média das telas para quem nunca jogou: 6,3 de 10, antes da Mochila e do Deck novos.", [
  ("T1", "Mercado que explica", "A loja lista nome e preço, sem dizer para que serve, e vende de 1 em 1.", "Uma linha dizendo o que o item faz, botões 1, 10 e máximo, e preço em vermelho quando não dá.", "Comprar 20 selos deixa de ser 20 cliques.", "sim"),
  ("T2", "Menos telas de criaturas", "Time, Estábulo, Coleção, Bestiário e Evolução mostram as mesmas criaturas.", "Duas telas: Criaturas (Time, Todas, Prontas para evoluir) e Bestiário (com o Rastreio dentro). As teclas continuam.", "De 6 botões para 2.", "sim"),
  ("T3", "Nomes que não se confundem", "Há três \"Essências\" e dois \"Fragmentos\".", "Essência Arcana vira Gema Arcana, Essência Mística vira Seiva Arcana, Essência de Retorno vira Pena de Retorno e Fragmento de Minério vira Lasca de Minério.", "Cada nome diz uma coisa só. Só o nome muda, você não perde nada.", "sim"),
  ("T4", "Pedras de elemento saem do jogo", "Sobraram de uma regra antiga e só servem para vender. A Joalheria vende algo que ninguém usa.", "Ao abrir o save, viram Aço (600 cada; a Universal devolve as 6 Essências). A Joalheria passa a vender Lasca de Minério e 1 relíquia comum por dia.", "Somem itens inúteis da Mochila e a loja ganha função.", "sim"),
  ("T5", "Fusão que falha mostrando o que voltou", "Na falha, que é o mais comum, a tela fica vazia.", "Mostra o espírito que voltou e a barra da garantia subindo: \"faltam 5\".", "A falha vira progresso visível.", "sim"),
  ("T6", "Armazém da casa com função", "A Mochila não tem limite, então o baú não resolve nada.", "O que está no baú conta sozinho na forja e na cozinha, e dá aconchego.", "O Baú Extra do Mural passa a valer o preço.", "depois"),
  ("T7", "Só Aço, Selos e Time no topo do mapa", "O painel mostra cinco números.", "Essência e Mística aparecem só nas telas que as gastam.", "Mapa mais limpo.", "depois"),
  ("T8", "Tocar numa moeda abre a explicação dela", "Aparece \"Falta Pó Espiritual\" e a tela não diz onde conseguir.", "Tocar em qualquer preço ou moeda abre a ficha dela na Mochila.", "Toda tela que cobra algo explica o que cobra.", "sim"),
  ("T9", "Estante do dia na Biblioteca de Ozne", "Metade dos pergaminhos de golpe (87 de 172) não sai em lugar nenhum. Metal e Elétrico não têm nenhum à venda.", "Três desses pergaminhos por dia, a 800 de Aço ou 4 Essências, depois de medir se algum é forte demais.", "Oitenta e sete golpes entram no jogo sem arte nova.", "sim"),
  ("T10", "Potencial no lugar de IV", "\"IV 38%\" aparece na Evolução, nos Ovos, na Creche e na captura, e nada explica a sigla.", "Escrever \"Potencial 38%\" em todas as telas, com uma linha na primeira vez: cada criatura nasce com um potencial de 0 a 100%, e ele não muda.", "Quem nunca jogou o gênero entende.", "sim"),
  ("T11", "Neve que não esconde a grama alta", "Na festa, a neve cobre parte da grama alta de Brasária. O jogador andou 20 segundos sem achar criatura.", "Sem neve na grama alta, e Brasária com neve em só 30% do chão.", "Dá para ver onde as criaturas aparecem.", "sim"),
 ]),
 ("prender", "Motivos para voltar", "Ideias que funcionam sem servidor.", [
  ("V1", "Hora da Espécie", "Depois do inverno não há evento pronto: os oito do ano esperam arte.", "Quarta das 18h às 21h e no 2º sábado do mês, uma espécie já aprovada domina os encontros, com mais cintilantes e fragmentos em dobro. Um convite por semana liga 1 hora quando você quiser.", "Evento toda semana sem precisar de arte nova.", "sim"),
  ("V2", "Desafio do Mês", "Depois do Ozne não há prova de habilidade.", "Doze andares que mudam todo mês, cada um com uma regra. Cada criatura luta em até 3 andares. Até 36 estrelas.", "Usa a coleção inteira e tem fim.", "sim"),
  ("V3", "Maestria por espécie", "Depois da 1ª captura, a repetida é só fragmento.", "Cinco graus por espécie (1, 10, 30, 75 e 150 capturas mais um feito). Dá moldura e história no Bestiário, sem ataque.", "Mais de 200 metas pequenas.", "depois"),
  ("V4", "Raid de treino no nível 18", "A parte mais bonita do jogo só aparece no 30.", "Uma fenda guiada de 1 estrela no 18 e uma por semana até o 30.", "Mostra cedo para onde o jogo vai.", "sim"),
  ("V5", "Mina com golpe certeiro", "São 7 segundos por batida sem fazer nada.", "Apertar na hora certa adianta a próxima para 4,5 s. O automático continua igual.", "Quem joga ativo ganha até 1,5 vez mais.", "sim"),
  ("V6", "Volta sem culpa", "Quem some 5 dias só encontra avisos.", "Cada dia fora guarda um descanso (até 3) que dobra o XP de 10 lutas. Depois de 7 dias, uma tela diz onde você parou.", "Voltar fica gostoso.", "depois"),
  ("V7", "Copas temáticas e Torneio mensal", "O Torneio só volta a cada 6 fins de semana.", "Torneio de 8 magos no 1º sábado do mês e uma copa por temporada (só 1ª forma, só incomuns).", "Time novo todo mês.", "depois"),
  ("V8", "Veio disputado", "A mina é solitária.", "Duas vezes por dia um mago chega ao seu veio rico: dividir, duelar ou sair.", "Ensaia a disputa entre jogadores antes do online.", "depois"),
 ]),
 ("ideias", "Ideias para trazer mais gente", "Do jogador de teste. Todas funcionam sem servidor.", [
  ("I1", "Código de Desafio", "Ninguém tem motivo para falar do jogo com um amigo.", "Um botão copia um texto curto com o seu time. O amigo cola na Arena, luta contra ele e manda de volta o resultado.", "É a ideia que cresce sozinha, e ensaia o PvP antes do servidor.", "sim"),
  ("I2", "Cartão do Mago", "O jogo é bonito e nada dele sai da tela.", "O Modo Foto ganha uma moldura com você, seu time, sua divisão e o código do desafio.", "A imagem que vai para o grupo de mensagens.", "sim"),
  ("I3", "Time da Semana", "Quem chega depois só apanha.", "Toda semana o jogo empresta o mesmo time para todos: 5 duelos, e conta o número de rodadas.", "O novato disputa de igual para igual com o veterano.", "sim"),
  ("I4", "Enigma de Duelo", "As regras boas ficam escondidas porque o Auto resolve.", "Uma luta montada por dia: \"vença em 2 rodadas\", sem sorte e com quantas tentativas quiser.", "Dois minutos por dia que ensinam a jogar.", "depois"),
  ("I5", "Duelo Relâmpago", "O melhor combate do jogo só existe contra guardiãs.", "Três contra três, um por vez, 90 segundos, contra um mago que também desvia.", "Ação que se entende só de olhar.", "sim"),
  ("I6", "Sua torre, seu rival", "O mago que toma a sua torre já tem nome, mas some depois disso.", "Ele deixa um recado e vira seu rival. Retomar dele em 24 horas dá 50% mais Lumes.", "Motivo para voltar hoje.", "sim"),
  ("I7", "Grande Caçada da Guilda", "A caçada é a missão com mais clima do jogo e acaba em 3 minutos.", "Um Procurado por semana, em 3 reinos, que foge uma vez. O cartaz dele vai para a parede da sua casa.", "História curta, com começo e fim.", "depois"),
 ]),
 ("cuidado", "Mexe no que você já decidiu", "O estrategista propôs. Aqui a escolha é mais sua do que minha.", [
  ("X1", "Vigília na mina rendendo menos depois de 4 horas", "Doze horas dão 102 mil de Aço no nível 15 e 163 mil no 60.", "Cheia nas 4 primeiras horas e 40% depois.", "A noite do nível 15 cai para cerca de 61 mil. Eu não faria: você disse que a Vigília é o diferencial e que não quer diminuir o ganho. Prefiro o R3, que faz jogar render mais.", "nao"),
  ("X2", "Vigília igual para todos no passe", "O plano deixa a Vigília inteira só para quem paga.", "Todos têm a mesma Vigília. O passe dá visual, relatório mais bonito e times salvos.", "O passe deixa de vender força, que é a maior reclamação nesse tipo de jogo. Pode render menos por pessoa.", "sim"),
  ("X3", "Vigília na grama só a partir do nível 10", "Um novato com selos sobe do nível 4 ao 13 em 1 hora e pula as lições. Com os 24 selos do começo, chega ao 7.", "Abre no nível 10 e soltar repetidas com pouco potencial fica automático, se você ligar.", "O começo não é pulado e o estábulo não enche com mil criaturas numa noite.", "sim"),
 ]),
 ("online", "Online, só quando você disser", "Nada disto entra no jogo antes do seu \"vamos com o online\".", [
  ("O1", "Preparar as regras do duelo", "O código pensa em \"jogador\" e \"inimigo\".", "Virar lado A e lado B, guardar as jogadas de cada luta e provar que 500 lutas repetidas dão o mesmo fim no PC e no navegador.", "Não muda nada na tela, não usa servidor e deixa o PvP pronto para ligar.", "sim"),
  ("O2", "Arena com defesa", "Com pouca gente, duelo ao vivo não acha rival.", "Cada mago deixa um time de defesa que o computador joga. Você ataca quando quiser e pode dar o troco.", "Funciona com 20 jogadores. É por onde eu começaria.", "sim"),
  ("O3", "Duelo ao vivo", "Não existe.", "Mostra 6 criaturas, cada lado veta 1 e escolhe 3. São 30 segundos por vez, em partidas de 4 a 6 minutos.", "Por turnos, não depende de internet rápida.", "depois"),
  ("O4", "Raid em grupo e Guerra das Ordens", "Você enfrenta a raid com aprendizes e as torres não têm efeito para o grupo.", "Convite para a mesma fenda, e uma hora de guerra por semana entre as cores.", "Motivo para chamar amigos. É o mais trabalhoso.", "depois"),
  ("O5", "Baús e fusão nunca por dinheiro", "O plano ainda não diz isso com todas as letras.", "Escrever a regra: baú, ovo e fusão só com o que se ganha jogando.", "A lei brasileira que protege crianças e adolescentes restringe caixa de sorteio paga. Antes de vender algo, vale consultar um advogado.", "sim"),
 ]),
]

# Respostas do dono em 24/12: 35 aprovadas (O2 e O4 só no plano do online). O resto continua esperando.
APROVADAS = {f"D{n}" for n in (1, 2, 3, 4, 5, 6, 7, 8, 10, 11)} | {f"C{n}" for n in range(1, 7)} | {f"T{n}" for n in range(1, 10)} \
    | {f"V{n}" for n in range(1, 7)} | {"X1", "O1", "O2", "O4"}
FEITAS = [(c[1], [(q[0], q[1] + (" (só no plano do online)" if q[0] in ("O2", "O4") else "")) for q in c[3] if q[0] in APROVADAS]) for c in CAP]
CAP = [c[:3] + ([q for q in c[3] if q[0] not in APROVADAS],) for c in CAP]
CAP = [c for c in CAP if c[3]]

ARTE = [
    ("Treinadora Vela", "ilustração. Hoje ela é um boneco do mapa ampliado, e é a primeira rival de liga."),
    ("Ana Brisa, Davi Basalto e Campeã Mangue", "ilustração. Nos duelos eles alternam com magos ilustrados, e o contraste aparece."),
    ("Maga adolescente e maga mestra", "duas folhas do mapa. Enquanto não chegam, o jogo usa a roupa da fase anterior."),
    ("Capriforte, Glacivulpe, Saguitrão, Trovascão e Voltaguaçu", "as cinco formas finais. Os prompts já estão com você."),
]


def foto(nome, larg=1000):
    im = Image.open(f"{RAIZ}/jogo/prints/{nome}.png").convert("RGB")
    im.thumbnail((larg, larg))
    b = io.BytesIO()
    im.save(b, "JPEG", quality=84)
    return "data:image/jpeg;base64," + base64.b64encode(b.getvalue()).decode()


NOTA = {"sim": "Eu faria", "depois": "Pode esperar", "nao": "Eu não faria"}


def item(p):
    i, t, h, m, g, o = p
    bot = "".join(f'<button type="button" data-v="{v}" aria-pressed="false">{v}</button>' for v in ("Sim", "Não", "Depois"))
    return f'''<article id="{i}" data-o="{o}"><div class="tit"><b>{i}</b><h3>{t}</h3><i class="{o}">{NOTA[o]}</i></div>
<dl><dt>Hoje</dt><dd>{h}</dd><dt>Mudança</dt><dd>{m}</dd><dt>Efeito</dt><dd>{g}</dd></dl>
<div class="resp" role="group" aria-label="Resposta para {i}">{bot}</div></article>'''


def main():
    total = sum(len(c[3]) for c in CAP)
    faria = sum(1 for c in CAP for p in c[3] if p[5] == "sim")
    html = f'''<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Checagem do Místicos</title>
<meta name="claude:search" content="Relatório da checagem completa do jogo Místicos: o que já foi feito e {total} mudanças propostas para aprovar. Cada proposta diz como é hoje, o que muda e o efeito, com botões Sim, Não e Depois e um botão que copia as respostas. Fundo roxo escuro, com fotos do jogo.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Alegreya+Sans:wght@400;500;700&family=Alegreya:wght@700&display=swap">
<style>
:root{{color-scheme:dark;--bg:#1b1338;--p:#2a1f55;--f:#120c28;--ink:#f3eeff;--s:#c3b8e6;--a:#6fdcff;--r:#ff8f7a;--v:#8ef0a8}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 "Alegreya Sans",system-ui,sans-serif;overflow-x:clip}}
html{{scroll-padding-top:72px}}
.band{{padding:clamp(28px,4vw,56px) max(5vw,16px)}}.in{{max-width:1160px;margin:auto}}
h1,h2{{font-family:Alegreya,Georgia,serif;line-height:1.08;margin:0;text-wrap:balance}}h1{{font-size:clamp(34px,5vw,50px)}}h2{{font-size:clamp(28px,3.6vw,38px)}}h3{{font-size:20px;line-height:1.2;margin:0;flex:1 1 200px}}
p{{max-width:66ch;margin:12px 0 0}}.sub{{color:var(--s)}}
.topo{{background:var(--f)}}.topo .in{{display:grid;grid-template-columns:minmax(0,5fr) minmax(0,7fr);gap:32px;align-items:center}}
img{{max-width:100%;display:block;border-radius:10px}}figure{{margin:0}}figcaption{{font-size:15px;color:var(--s);margin-top:8px}}
nav{{position:sticky;top:0;z-index:2;background:var(--p);overflow-x:auto;display:flex;gap:4px;padding:6px max(5vw,16px)}}
nav a{{flex:none;color:var(--ink);text-decoration:none;padding:10px 12px;border-radius:8px}}nav a:hover{{background:var(--bg)}}
.feito{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:22px 32px;margin:26px 0 0;padding:0;list-style:none}}.feito b{{display:block;font-size:19px;color:var(--v)}}
.fotos{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr));gap:20px;margin-top:30px}}
article{{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:10px 24px;padding:22px 0;border-top:1px solid #4a3c86}}
.tit{{grid-column:1/-1;display:flex;flex-wrap:wrap;gap:6px 12px;align-items:baseline}}.tit>b{{color:var(--a);font-size:18px}}
.tit i{{font-style:normal;font-size:15px;font-weight:700;color:var(--s)}}.tit i.sim{{color:var(--v)}}.tit i.nao{{color:var(--r)}}
dl{{margin:0;display:grid;grid-template-columns:5.4em minmax(0,66ch);gap:4px 10px}}dt{{color:var(--s)}}dd{{margin:0}}
.resp{{display:flex;gap:6px;align-self:end}}
button{{font:inherit;font-weight:700;min-height:44px;padding:0 16px;border-radius:9px;border:1.5px solid #6a59b0;background:transparent;color:var(--ink);cursor:pointer}}
button:hover{{border-color:var(--a)}}:focus-visible{{outline:3px solid var(--a);outline-offset:2px}}
button[aria-pressed=true]{{background:var(--a);border-color:var(--a);color:#120c28}}
.par{{background:var(--f)}}
.fim{{position:sticky;bottom:0;background:var(--p);display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;padding:10px max(5vw,16px)}}.fim span{{flex:1 1 180px}}
.fim .ok{{background:var(--a);border-color:var(--a);color:#120c28}}
textarea{{width:100%;min-height:120px;font:16px/1.4 inherit;background:var(--f);color:var(--ink);border:1px solid #6a59b0;border-radius:9px;padding:10px;display:none}}
@media(max-width:760px){{.topo .in,article{{grid-template-columns:minmax(0,1fr)}}dl{{grid-template-columns:minmax(0,1fr);gap:0}}dt{{margin-top:6px;font-size:15px}}.resp button{{flex:1}}}}
</style></head><body>
<header class="band topo"><div class="in"><div><h1>As 35 mudanças que você aprovou estão prontas.</h1>
<p>33 já estão no jogo ou no motor dele. As outras duas, Arena com defesa e raid em grupo, estão detalhadas no plano do online, como combinado.</p>
<p>Faltam <strong>{total} propostas</strong> para você decidir. Marque Sim, Não ou Depois e copie as respostas no fim da página.</p></div>
<figure><img src="{foto('desafio_mes_torre')}" alt="Tela do Desafio do Mês com os doze andares da torre"><figcaption>O Desafio do Mês, do nível 25 em diante.</figcaption></figure></div></header>
<nav aria-label="Capítulos"><a href="#feito">Já feito</a>{"".join(f'<a href="#{c[0]}">{c[1]}</a>' for c in CAP)}<a href="#arte">Arte</a></nav>
<section class="band" id="feito"><div class="in"><h2>O que você aprovou</h2><ul class="feito">{"".join(f"<li><b>{a}</b>{chr(59).join(chr(32) + i + chr(32) + t for i, t in l)}</li>" for a, l in FEITAS if l)}</ul><br><h2>O que já tinha entrado antes</h2><ul class="feito">{"".join(f"<li><b>{a}</b>{b}</li>" for a, b in FEITO)}</ul>
<div class="fotos"><figure><img src="{foto('maestria_diario_tatuzim', 760)}" alt="Diário de pesquisa do Tatuzim no Bestiário"><figcaption>Maestria: o diário de cada linha, no Bestiário.</figcaption></figure>
<figure><img src="{foto('meta_semana_domingo', 760)}" alt="Meta da semana com três trilhas e prêmios"><figcaption>Meta da semana, na Rotina.</figcaption></figure>
<figure><img src="{foto('duelo_licao', 760)}" alt="Fim de duelo com o quadro Por que perdi"><figcaption>Por que perdi, no fim do duelo.</figcaption></figure></div></div></section>
{"".join(f'<section class="band{" par" if n % 2 == 0 else ""}" id="{c[0]}"><div class="in"><h2>{c[1]}</h2><p class="sub">{c[2]}</p><br>{"".join(item(p) for p in c[3])}</div></section>' for n, c in enumerate(CAP))}
<section class="band par" id="arte"><div class="in"><h2>Arte que só você pode mandar</h2><p class="sub">Nenhum personagem entra sem o seu ok.</p><ul class="feito">{"".join(f"<li><b>{a}</b>{b}</li>" for a, b in ARTE)}</ul></div></section>
<div class="fim"><span id="conta" aria-live="polite"></span><button type="button" id="tudo">Seguir as sugestões</button><button type="button" id="copiar" class="ok">Copiar respostas</button><textarea id="saida" readonly aria-label="Respostas"></textarea></div>
<script>{{
const K='misticos-checagem-1',its=[...document.querySelectorAll('article')];let r={{}};
try{{r=JSON.parse(localStorage.getItem(K))||{{}}}}catch(e){{}}
const pinta=()=>{{for(const a of its)for(const b of a.querySelectorAll('button'))b.setAttribute('aria-pressed',r[a.id]===b.dataset.v);
const n=its.filter(a=>r[a.id]).length;document.getElementById('conta').textContent=n?`${{n}} de ${{its.length}} respondidas`:'Nenhuma respondida ainda';
try{{localStorage.setItem(K,JSON.stringify(r))}}catch(e){{}}}};
for(const a of its)for(const b of a.querySelectorAll('button'))b.addEventListener('click',()=>{{r[a.id]===b.dataset.v?delete r[a.id]:r[a.id]=b.dataset.v;pinta()}});
document.getElementById('tudo').addEventListener('click',()=>{{const m={{sim:'Sim',depois:'Depois',nao:'Não'}};for(const a of its)r[a.id]??=m[a.dataset.o];pinta()}});
document.getElementById('copiar').addEventListener('click',async e=>{{const t='Respostas da checagem\\n'+['Sim','Não','Depois'].map(v=>v+': '+(its.filter(a=>r[a.id]===v).map(a=>a.id).join(', ')||'nenhuma')).join('\\n');
const s=document.getElementById('saida');s.value=t;
try{{await navigator.clipboard.writeText(t);e.target.textContent='Copiado. Cole no chat'}}catch(_){{s.style.display='block';s.select()}}}});
pinta();
}}</script></body></html>'''
    dest = f"{RAIZ}/docs/relatorios/checagem-completa.html"
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    open(dest, "w", encoding="utf-8").write(html)
    print(dest, len(html) // 1024, "KB", total, "propostas,", faria, "sim")


if __name__ == "__main__":
    main()
