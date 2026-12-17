# Fase N: Essência Mística, Árvore Arcana, Espíritos e a Bênção da Forja

Pedido do dono (15/12): capturar criaturas deve render uma **essência** que evolui uma **árvore de talentos do mago**.
A árvore precisa ter muitas habilidades: dano por tipo, dano geral, uma área inteira de mineração (mais Aço Negro e
mineração mais longa). No **nível 15** o mago ganha o primeiro **espírito**, que dá bônus. Os espíritos vão dos
básicos (um tipo de criatura) aos avançados (mineração, velocidade, ganho de Aço) e aos **lendários**, muito raros e
muito fortes. Também foi pedido um item que **triplica o Aço Negro**, com preço decidido pela conta.

Tudo é original: nomes, desenhos e efeitos.

---

## 1. Bênção da Forja: o item que triplica o Aço Negro

### A conta (dados atuais de `jogo/data/mineracao.json`)
Uma batida dura 7 s. Aço por minuto **minerando sem parar**:

| Pedra | Batidas | Aço/batida | Aço total | Tempo para esgotar | Aço por minuto |
|---|---|---|---|---|---|
| Branca | 60 | 1 | 60 | 7 min | **8,6** |
| Verde | 90 | 2 | 180 | 10,5 min | **17** |
| Azul | 125 | 4 | 500 | 14,6 min | **34** |
| Vermelha | 190 | 7 | 1.330 | 22 min | **60** |
| Amarela | 340 | 12 | 4.080 | 40 min | **103** |

Com o Aço triplicado durante **30 minutos de mineração**, o jogador ganha a mais (2 × aço/min × 30):
branca +514, verde +1.029, azul +2.057, vermelha +3.600, amarela +6.170.

### Decisão
- **Efeito:** o Aço Negro de cada batida vale **×3** (soma +200% ao multiplicador, veja a fórmula no item 5).
- **Duração:** 30 minutos **de mineração ativa**. O relógio só anda enquanto o mago está batendo numa pedra,
  assim o jogador não perde o item se parar para batalhar.
- **Preço:** **2.500 Aço Negro**, no máximo **1 por dia** na loja (Ferreiro e Mercado).
  Pela conta, só compensa a partir da **Pedra Vermelha** (+1.100 de lucro). Na Amarela o lucro é de +3.670.
  Isso incentiva a minerar e a subir de pedra, sem virar dinheiro infinito: na Branca ou na Verde o jogador perde Aço.
- **Outras fontes, de graça:** recompensa semanal de missão (1), raid 3★ ou mais (5%), totem (0,5%), baú do Coração
  da Montanha (talento, item 3.3).
- Não acumula duas ao mesmo tempo. Usar outra só **renova** os 30 minutos.
- Ícone: `bencao_forja` (ver a página de artes).

---

## 2. Essência Mística

A nova moeda da árvore. Aparece no HUD ao lado do Aço Negro, com ícone próprio (`essencia_mistica`).

| Como ganhar | Essência |
|---|---|
| Capturar comum / incomum / rara / épica / lendária | 3 / 5 / 10 / 20 / 60 |
| **Primeira captura da espécie** (entrada nova no Bestiário) | ×3 do valor acima |
| Criatura **cintilante** | ×5 (soma com a primeira captura) |
| Capturar uma forma de 2º / 3º estágio | +50% / +100% |
| Evoluir uma criatura | +10 |
| Libertar uma criatura repetida | +2 (e 1 Pó Espiritual) |
| Primeira captura do dia | +15 |
| Completar uma página de reino no Bestiário (todas as espécies daquele reino) | +300 |
| Expedição (Fase K) | 1 por criatura trazida |

Ritmo esperado: cerca de **300 a 400 por hora** jogando normalmente no começo, por causa das primeiras capturas.
Depois cai para cerca de 150 por hora, quando o jogador já tem quase tudo. Por isso completar o Bestiário é o caminho
mais rápido, que é exatamente o que o dono quer.

---

## 3. A Árvore Arcana (talentos do mago)

Abre no **nível 5** (missão curta com a Diretora Ilvara: "A semente da árvore"). É uma tela própria, acessada pelo menu
do mago, com **5 ramos** saindo de um tronco central. Cada ramo tem nós pequenos e **3 marcos** (nós grandes que
desbloqueiam uma habilidade nova). Quatro ramos têm 12 nós pequenos; o Elemental tem 36 (3 por tipo).
São **93 nós** ao todo (o Elemental usa os 10 tipos que têm golpes: os 9 elementos e Neutro).

- Custo dos nós: camada 1 = **20**, camada 2 = **60**, camada 3 = **150** essência (4 nós por camada).
- Marcos: **300** (exige mago nível 10), **800** (nível 30) e **2.000** (nível 60).
- Para comprar um marco é preciso ter os 4 nós da camada anterior.
- Um ramo comum completo custa **4.020**; o Elemental completo custa **5.860**. A árvore inteira custa
  **21.940**: um objetivo de longo prazo,
  sempre com algo novo para buscar.
- **Pergaminho do Recomeço:** devolve toda a essência gasta. O primeiro é grátis; depois custa 2.000 Aço Negro.

### 3.1 Ramo do Domador (todas as criaturas)
Nós: +2% ataque (×4), +2% vida (×4), +2% defesa (×4), num total de +8% em cada um.
- **Marco 1, Vínculo:** a criatura que entra numa troca ganha +10% de ataque por 2 turnos.
- **Marco 2, Último Fôlego:** uma vez por batalha, a primeira criatura que levaria um golpe fatal fica com 1 de vida.
- **Marco 3, Comando do Mestre:** uma vez por batalha, a primeira carta jogada não gasta a ação do turno.

### 3.2 Ramo Elemental (dano por tipo)
São 12 trilhas curtas, uma para cada tipo: Fogo, Água, Floresta, Pedra, Vento, Neve, Pântano, Metal, Elétrico,
Dragão, Inseto e Lutador. Cada tipo tem 3 nós (custo 20, 60 e 150), cada um com +4% de dano aos golpes daquele
tipo, até +12%. O jogador escolhe onde investir; os marcos exigem 4 nós quaisquer do ramo na camada anterior.
- **Marco 1, Afinidade:** golpe com vantagem de tipo passa de ×2,0 para ×2,2.
- **Marco 2, Pele Elemental:** golpe com desvantagem de tipo recebido passa de ×2,0 para ×1,8.
- **Marco 3, Mestre dos Elementos:** golpe do mesmo tipo da criatura ganha mais +10%.

### 3.3 Ramo do Minerador (Aço Negro e mineração)
Nós: +5% Aço por batida (×4, total +20%), batida 4% mais rápida (×4, total −16% no tempo),
pedras recarregam 5% mais rápido (×4, total −20%).
- **Marco 1, Veio Duplo:** 6% de chance de a batida render Aço em dobro, com um brilho dourado na pedra.
- **Marco 2, Turno Longo:** as pedras têm +25% de batidas antes de esgotar, ou seja, mais Aço e mais tempo
  minerando cada pedra.
- **Marco 3, Coração da Montanha:** uma vez por dia aparece na sua casa um **veio de Pedra Amarela pessoal**,
  que só você minera, e o primeiro esgotamento do dia dá 1 baú com chance de Bênção da Forja.

### 3.4 Ramo do Colecionador (captura, essência, raridade)
Nós: +2% captura (×4), +5% essência (×4), +0,5% de chance de encontro raro (×4).
- **Marco 1, Olhar Atento:** no mapa, as criaturas raras e cintilantes têm um brilho de longe.
- **Marco 2, Mão Leve:** quando a captura falha, há 10% de chance de não gastar o item de captura.
- **Marco 3, Rastro Lendário:** o Mapa de Rastreio mostra onde há chance de lendária errante naquele dia,
  e ganha +1 tentativa de captura em raid lendária.

### 3.5 Ramo Arcano (cartas e espíritos)
Nós: cartas +5% de efeito (×4), espíritos +5% de efeito (×4), +3% de XP do mago (×4).
- **Marco 1, Elo Espiritual:** os espíritos equipados ganham mais +25% de efeito.
- **Marco 2, Mão Estendida:** começa a batalha com +1 carta na mão.
- **Marco 3, Quarto Espírito:** abre o **4º espaço de espírito** (exige nível 75).

---

## 4. Espíritos

Um espírito é um companheiro invisível na batalha, que aparece flutuando ao lado do mago no mapa. Ele dá **bônus
passivos** o tempo todo, e os lendários têm também **um poder ativo por batalha**.

- **Espaços:** 1 no **nível 15** (missão do Ozne, "O sussurro do outro lado": o primeiro espírito é um básico do
  elemento do inicial do jogador), 2 no nível 35, 3 no nível 60 e 4 pelo marco 3.5.
- **Estrelas (1 a 5):** sobem com essência e **Pó Espiritual** (que vem de libertar criaturas repetidas e de
  totens). Cada estrela aumenta o efeito em +25% do valor base. Custo por estrela: 50/150/400/1.000 essência
  mais 5/15/40/100 pó.
- **Onde ver:** tela "Espíritos" no menu do mago, com a arte grande, as estrelas e os bônus. Os espíritos que o
  jogador ainda não tem aparecem **em sombra**, como no Bestiário.

### 4.1 Básicos (um por tipo): +8% ataque e +5% defesa às criaturas do tipo (1★)
Fontes: missões de cada escola, totens (1%), mineração de Pedra Azul ou acima (0,3%).

| id | Nome | Tipo | Aparência |
|---|---|---|---|
| fagulhim | Fagulhim | Fogo | chama redonda com olhinhos e duas brasas como mãos |
| gotelim | Gotelim | Água | gota de água viva com cauda de onda |
| brotelim | Brotelim | Floresta | semente flutuante com duas folhas como asas |
| seixim | Seixim | Pedra | seixo liso com runas e cristais pequenos em volta |
| sopralim | Sopralim | Vento | redemoinho com rosto e caudas de vento |
| floquim | Floquim | Neve | floco de neve gordinho com cachecol de gelo |
| brumim | Brumim | Pântano | bolha de névoa verde com olhos de vagalume |
| rebitim | Rebitim | Metal | esfera de engrenagem com olho de runa azul |
| faiscolim | Faiscolim | Elétrico | faísca em zigue-zague com orelhas pontudas |

### 4.2 Avançados
Fontes: raids 3★ (2%), a Sala do Cofre da Mansão (baú semanal), recompensa de marcos de campanha, ou o
**Altar dos Espíritos** (cidade de Ozne), que troca 10 **Fragmentos Espirituais** por um avançado à escolha.

| id | Nome | Efeito (1★) |
|---|---|---|
| forjador | Forjador Ancião | +20% Aço Negro por batida e batida 15% mais rápida |
| ventolesto | Vento Lesto | +25% velocidade andando no mapa e totens recarregam 20% mais rápido |
| trevoso | Trevo Antigo | +30% de chance de drops na mineração e nos totens |
| olhocacador | Olho do Caçador | +10% captura; criaturas fogem 25% menos |
| guardiao | Guardião Sereno | +6% ataque, vida e defesa a **todas** as criaturas |
| corujasabia | Coruja Sábia | +20% XP para as criaturas e o mago |
| cintila | Cintila | chance de cintilante ×1,5 |
| elo | Elo da Essência | +25% Essência Mística |

### 4.3 Lendários (raríssimos)
Fontes: **raid 5★ lendária: 1%**, um à escolha ao **vencer o Ozne** (a batalha final), e o Altar dos Espíritos
trocando **25 Fragmentos Lendários** (0,5% em raids 5★). O jogador comum deve ter 1 ou 2 no fim do jogo.
Só **1 lendário equipado** por vez.

| id | Nome | Passivo (1★) | Poder (1 vez por batalha) |
|---|---|---|---|
| aurelion | Aurélion, Coroa dos Sete Céus | +15% ataque, vida e defesa de todas as criaturas; +10% XP do mago | **Aurora:** cura 30% da vida do time |
| maeforja | Mãe-Forja Ancestral | +60% Aço Negro, batida 30% mais rápida, pedras recarregam 30% mais rápido, Veio Duplo 10% | **Martelo do Núcleo:** o próximo golpe ignora a defesa |
| vigiaestelar | Vigia Estelar | +25% captura, cintilante ×2, mostra raros no mapa | **Olhar Fixo:** a criatura selvagem não foge nesta batalha |
| onirion | Onírion, Dragão do Sonho | criaturas Dragão +25% dano; golpes supremos carregam 1 turno antes | **Sono Profundo:** o inimigo perde o próximo turno |
| umbravel | Umbravel, Sentinela do Eclipse | +10% defesa de todas; resiste a efeitos de status 1 vez por criatura | **Véu:** o time fica imune a dano por 1 turno |
| raizeterna | Raizeterna, a Raiz do Mundo | regenera 4% da vida por turno; +20% essência | **Florescer:** revive a criatura caída com 50% de vida |

---

### 4.4 Tela dos Espíritos (referência visual do dono, 15/12)
Referência: uma tela de coleção de espíritos com o espírito grande num pedestal à esquerda e uma grade de cartas
à direita. O layout é nosso; só a ideia geral vem da referência.

- **Fundo:** `jogo/arte/ui/espiritos_fundo.png` (salão escuro com runas; pedido na página de artes). Sem a arte,
  use um gradiente azul-noite com o tema do jogo.
- **Esquerda e centro (2/3 da tela):** o espírito selecionado **grande**, flutuando sobre um **pedestal de pedra
  rúnica** (`espiritos_pedestal.png`), balançando devagar para cima e para baixo. Acima dele, o nome e o tier
  (Básico, Avançado ou Lendário, com a cor do tier) e as estrelas de 1 a 5.
  - À esquerda do pedestal, uma coluna de ícones: efeitos passivos (com o valor de cada um na estrela atual e na
    próxima) e o poder ativo, se for lendário.
  - Abaixo do pedestal, o botão **"Fortalecer"**, com o custo em essência e pó, desativado se faltar recurso.
- **Direita (1/3):** um painel com duas abas, **"Espíritos"** e **"Fragmentos"** (o Altar). Embaixo das abas,
  os **espaços equipados** (1 a 4; os bloqueados mostram um cadeado e o nível que abre). Depois, a **grade** de
  cartas pequenas com a borda na cor do tier: os que o jogador tem aparecem coloridos com as estrelas, os que não
  tem aparecem **em sombra** com um "?". Filtros: todos, por tier, por tipo.
- **Rodapé:** os botões **"Equipar"** e **"Remover"**. O lendário só entra se não houver outro lendário equipado;
  se houver, aparece o aviso "Só 1 lendário por vez".
- **Topo:** a essência, o pó espiritual e os fragmentos que o jogador tem.
- Clicar numa carta troca o espírito grande com uma transição curta (some, aparece com um brilho).
- Testes e prints: tela vazia (só o primeiro espírito), tela com vários e um lendário, e os espaços bloqueados.

### 4.5 Relíquias: os itens ao lado do espírito (pedido do dono, 15/12)
Quanto **mais forte o espírito, mais encaixes de relíquia** ele tem (pedido do dono, com referência de tela de um
espírito vermelho e de um lendário amarelo). Cada relíquia dá um **bônus próprio**, e relíquias do mesmo
**conjunto** dão bônus extra. Só contam as relíquias dos espíritos **equipados**.

**Encaixes por classe do espírito** (abrem com as estrelas):

| Raridade (cor da moldura) | Encaixes | Abrem em | Ícones de efeito à esquerda |
|---|---|---|---|
| Incomum (verde): os básicos | 1 | 1★ | 2 |
| Raro (azul): os avançados | 2 | 1★ e 3★ | 2 |
| Épico (vermelho) | 3 | 1★, 2★ e 4★ | 3 |
| Lendário (amarelo) | 3 + 1 | 1★, 2★, 3★ e o 4º na Transcendência II | 4 (passivos e o poder ativo) |

- **Layout (das referências):** os ícones de efeito ficam numa coluna em arco à **esquerda** do espírito; os
  encaixes de relíquia ficam numa coluna em arco à **direita**, um embaixo do outro. Encaixe que a classe não tem
  não aparece; encaixe ainda fechado aparece com cadeado e a estrela que abre.
- **Os 4 tipos de peça:** Amuleto (ataque), Anel (vida e defesa), Cristal (dano de um tipo) e Selo (economia: Aço,
  captura, XP ou essência). Qualquer peça cabe em qualquer encaixe, mas o mesmo tipo de peça não se repete no mesmo
  espírito. Por isso só o lendário transcendido fecha um conjunto de 4 peças; raros e épicos chegam no bônus de 2 peças.
- **Raridade e valor base:** comum, rara, épica e lendária. Amuleto: +2/+4/+6/+9% de ataque. Anel: +2/+4/+6/+9% de
  vida e defesa. Cristal: +3/+6/+9/+13% de dano do tipo do conjunto. Selo: +3/+6/+10/+15% no seu recurso.
- **Nível 1 a 10:** cada nível soma +10% do valor base. Sobe com **Aço Negro**: o nível n custa 150 × n, multiplicado
  por 1/2/3/4 conforme a raridade. Uma lendária até o nível 10 custa 33.000 de Aço, o que dá destino ao Aço no
  fim do jogo.
- **Relíquia presa ao espírito:** ao equipar, a relíquia fica presa àquele espírito. Pôr outra no mesmo encaixe
  **destrói** a anterior (a tela avisa e pede confirmação). Para tirar inteira, use a **Pinça Arcana** (loja do
  Altar, 1.000 de Aço, ou baú de raid).
- **Aprimoramento Rúnico (só épica e lendária, +1 a +7):** depois do nível 10, cada + soma +5% no valor da peça.
  Chance: +1 90%, +2 80%, +3 70%, +4 55%, +5 40%, +6 30%, +7 20%. Custa Pó Espiritual (10 × o +) e Aço
  (2.000 × o +). Se falhar, **o + atual fica**; só gasta o material.
- **Desmontar** uma relíquia (não equipada) devolve Pó Espiritual (1/3/8/20 conforme a raridade) e metade do Aço investido.
- **Teto:** os bônus das relíquias entram na soma da seção 5 e respeitam os mesmos tetos.

**Os 6 conjuntos (4 peças cada, 24 relíquias):**

| Conjunto | Peças (Amuleto, Anel, Cristal, Selo) | 2 peças | 4 peças | Onde cai |
|---|---|---|---|---|
| Brasa Eterna | Amuleto da Brasa, Anel de Magma, Cristal Ígneo, Selo do Fogo-Fátuo | +10% dano de Fogo | golpes de Fogo têm 15% de chance de queimar | raids e revanche de ginásio do Fogo |
| Maré Antiga | Amuleto da Concha, Anel da Corrente, Cristal Abissal, Selo da Pérola | +10% dano de Água e Elétrico | criaturas de Água curam 5% da vida por turno | raids de Água, expedição na costa |
| Bosque Vivo | Amuleto da Semente, Anel de Raiz, Cristal de Seiva, Selo do Musgo | +10% dano de Floresta e Pântano | 10% do dano recebido volta para o atacante | raids de Floresta e Pântano |
| Pico Gelado | Amuleto da Geada, Anel do Vento Norte, Cristal Glacial, Selo da Nevasca | +10% dano de Neve e Vento | +10% de velocidade das criaturas | raids de Neve e Vento |
| Forja Profunda | Amuleto do Minerador, Anel da Picareta, Cristal do Veio, Selo do Capataz | +15% Aço Negro | batida 15% mais rápida e +5% de chance de Veio Duplo | mineração (Pedra Vermelha ou acima, 0,4%) e o Coração da Montanha |
| Caçador de Estrelas | Amuleto da Bússola, Anel da Rede, Cristal Estelar, Selo do Colecionador | +10% captura | cintilante ×1,3 e +15% essência | totens (0,5%), expedições e primeira captura de espécie lendária |

Raridade de cada queda: comum 60%, rara 28%, épica 10%, lendária 2% (raid 5★: rara 50%, épica 35%, lendária 15%).
Pedra, Metal, Dragão, Inseto e Lutador ficam para um segundo lote de conjuntos (anote no ROADMAP).

**Na tela dos Espíritos:** os encaixes aparecem como círculos com moldura à direita do pedestal; vazios mostram a
silhueta do tipo de peça, bloqueados mostram o cadeado e a estrela que abre. Clicar num encaixe abre a aba
**"Relíquias"** do painel direito, já filtrada pelo tipo da peça, com comparação (setas verdes e vermelhas) contra a
peça equipada. Botões "Equipar", "Fortalecer (Aço)" e "Desmontar". Os bônus de conjunto ativos aparecem abaixo do
nome do espírito. Abas do painel: **Espíritos, Relíquias, Fragmentos**.

**Save:** `"reliquias": []` (cada uma `{"uid", "id", "raridade", "nivel"}`) e, em cada espírito,
`"reliquias": ["", "", "", ""]` (uid por encaixe). **Dados:** `jogo/data/reliquias.json`. **Arte:** ícones em
`jogo/arte/itens/rel_<id>.png`; a cor da moldura mostra a raridade (a arte é a mesma para todas as raridades).
**Testes:** encaixes por estrela, bônus de conjunto com 2 e 4 peças, custo de nível, desmontar, teto da soma.

### 4.6 Mais sobre os espíritos (pedido do dono, 15/12)
Ideias de mecânica de jogos de mascote que o dono trouxe, com nomes e números nossos.

**Quatro raridades com cor:** Incomum (verde, os 9 básicos), Raro (azul, os 8 avançados), **Épico (vermelho, 6
novos)** e Lendário (amarelo, os 6 lendários). A moldura das cartas, o nome na tela e o brilho do pedestal usam a cor.

**Épicos (novos, cada um cuida de 2 tipos):** +12% ataque e +8% defesa às criaturas dos dois tipos (1★), mais um
efeito próprio. Fontes: raid 4★ (1%), Fusão de raros, Guardiões Ocultos.

| id | Nome | Tipos | Efeito próprio |
|---|---|---|---|
| leaobrasa | Leão de Brasa | Fogo e Pedra | golpes de Fogo e Pedra têm 8% de chance de crítico extra |
| serpemare | Serpe da Maré | Água e Elétrico | +10% velocidade das criaturas desses tipos |
| cervomata | Cervo da Mata | Floresta e Pântano | cura 3% da vida por turno às criaturas desses tipos |
| lobopico | Lobo do Pico | Neve e Vento | +15% de chance de esquiva no primeiro turno |
| sentinelaferro | Sentinela de Ferro | Metal e Lutador | reduz em 10% o dano de golpes supremos recebidos |
| mariposalunar | Mariposa Lunar | Dragão e Inseto | +10% de dano dos combos de espécie e de classe |

**Mais espaços de espírito:** 7 no total. Abrem nos níveis 15, 25, 35, 45, 60 e 75 do mago (os três últimos também
custam 40, 80 e 160 de Pó Espiritual) e mais 1 pelo marco "Quarto Espírito" da Árvore Arcana. Continua valendo:
**1 lendário equipado por vez**. Os tetos da seção 5 seguram o total.

**Formações (decks):** até **5 formações salvas** (sugestão de nome: Batalha, Mineração, Captura, XP e Raid), cada
uma com seus espíritos. O botão **"Trocar formação"** fica no canto do pedestal; trocar é grátis fora de batalha.
Na mina, a formação Mineração pode ser posta sozinha ao entrar (opção, desligada por padrão).

**Pedras de Espírito (invocação):** espíritos chegam como **Pedra de Espírito** (ícone na cor da raridade). Usar a
pedra **invoca** o espírito. Pedra repetida serve para três coisas:
1. **Registrar no Livro dos Espíritos** (abaixo);
2. **Fusão**;
3. **Transcendência**, se for lendária.

**Livro dos Espíritos (códice):** cada espírito registrado dá um bônus **permanente**, equipado ou não: +0,5%
(incomum), +1% (raro), +2% (épico) e +3% (lendário) em ataque, vida ou defesa, de um em um. Completar uma página
(todos os espíritos de um tipo, ou todos de uma raridade) dá um bônus extra e um título. O livro mostra os que faltam
**em sombra**.

**Fusão (aba "Fusão", no Altar):** junte **4 pedras da mesma raridade** para tentar uma da raridade de cima.
- Incomum para Raro: 100%.
- Raro para Épico: 60%. Se falhar, devolve 1 pedra rara à toa e 5 de pó.
- Épico para Lendário: 12%. Se falhar, devolve 1 pedra épica e 3 Fragmentos Lendários.

A tela mostra a chance antes de confirmar, com uma animação de 4 pedras girando e se juntando.

**Transcendência (só lendários, I a IV):** gasta uma **pedra repetida do mesmo lendário** (ou 25 Fragmentos
Lendários no lugar dela), Fragmentos de Relíquia Lendária e Aço Negro (10.000 / 20.000 / 40.000 / 80.000).

| Nível | Chance | Ganho |
|---|---|---|
| I | 100% | passivos +10% |
| II | 70% | abre o 4º encaixe de relíquia |
| III | 50% | o poder ativo sobe 1 nível (efeito +30%) |
| IV | 30% | passivos +20% e aura dourada no pedestal e no mapa |

Se falhar, **o nível atual fica**; perde só o Aço e metade dos fragmentos, e a pedra volta.

**Guardiões Ocultos (de onde vêm pedras e relíquias):**
- **Guardiões Ocultos** são chefes raros, com aura, que aparecem **de noite** nas áreas selvagens dos reinos (1 por
  reino por noite, em lugar sorteado) e no andar 3 da mina. Vencer dá um baú com pedra de espírito ou relíquia.
- Também dão pedras e relíquias: expedições, raids e o baú semanal da Mansão.
- O **Altar dos Espíritos** troca Pó e Fragmentos por pedras e relíquias comuns e raras (estoque muda toda semana).

**Novos espíritos (dono, 15/12: "vamos gerar mais espíritos"):** 13 a mais, total **42**.

| Raridade | id | Nome | Efeito (1★) |
|---|---|---|---|
| Incomum | escamim | Escamim | +8% ataque, +5% defesa às criaturas Dragão |
| Incomum | zumbim | Zumbim | o mesmo para Inseto |
| Incomum | punhim | Punhim | o mesmo para Lutador |
| Raro | lanterneiro | Lanterneiro | a mina fica mais clara, veios raros brilham de longe, +15% batidas antes de cansar |
| Raro | jardineira | Jardineira | +30% frutas dos totens e 10% de chance de não gastar a fruta na captura |
| Raro | mensageiro | Mensageiro Alado | +20% recompensa de missões e expedições voltam 20% mais rápido |
| Raro | tesoureiro | Tesoureiro | +12% Aço Negro de todas as fontes e 5% de desconto nas lojas |
| Raro | treinador | Mestre de Treino | +25% XP das criaturas reservas (fora do time) |
| Épico | tartarunas | Tartaruna | Água e Pedra; as criaturas desses tipos começam a batalha com um escudo de 10% da vida |
| Épico | falcaosol | Falcão do Sol Poente | Fogo e Vento; o primeiro golpe da batalha tem +25% de dano |
| Épico | golemcristal | Golem de Cristal | Pedra e Elétrico; +12% de defesa contra golpes supremos |
| Lendário | celestria | Celéstria, a Baleia das Nuvens | +15% vida de todas e viagem rápida grátis entre reinos. **Poder:** Chuva Mansa (cura 20% e tira efeitos ruins do time) |
| Lendário | fenixarcana | Fênix Arcana | +12% dano das cartas do mago e +1 carga para golpes supremos. **Poder:** Renascer (a primeira criatura que cair volta com 40%) |

**Poder Espiritual (dono, 15/12: "eles somam um poder que vai aumentar o poder do principal e das criaturas"):**
todo espírito que o jogador **possui** soma pontos num número só, o **Poder Espiritual**. Ele aparece grande no
canto da tela dos Espíritos (como o número 4.630 na referência) e no perfil do mago. Assim, colecionar espíritos
fortalece mesmo os que não estão equipados.
- Pontos por espírito: Incomum 100, Raro 250, Épico 600, Lendário 1.500.
  - Multiplica por (1 + 0,25 por estrela acima de 1) e por (1 + 0,2 por nível de Transcendência).
  - Espírito **equipado** soma **o dobro**.
- **Efeito:** a cada **1.000 pontos**, as criaturas do time ganham +1% em ataque, vida e defesa, e o **mago**
  ganha +1% na força das cartas e +1% de XP. O teto é **+25%**, que também entra na soma da seção 5.
  - Conta de referência: a coleção inteira (42) em 1★ e sem equipar dá cerca de 21.850 pontos, ou +21%.
  - Com estrelas e transcendência passa do teto, mas só no fim do jogo.
  - No começo, com 1 ou 2 espíritos, fica perto de +0,2% a +0,5%: sobe devagar.
- Ao ganhar espírito, estrela ou transcendência, aparece uma animação curta: o número sobe e brilha, e mostra
  "+1% de poder" quando passa de mais um milhar.
- Save: nada novo. O número é **calculado** dos espíritos que o jogador tem; teste em `teste_espiritos`.

**Save (campos novos, todos com padrão):** `formacoes: [[], [], [], [], []]`, `formacao_ativa: 0`,
`pedras_espirito: {}`, `livro_espiritos: []`, `espiritos[id].transcendencia: 0`,
`fragmentos_reliquia_lendaria: 0`, `reliquias[].mais: 0`.
**Testes:** fusão (chance com semente fixa), transcendência (falha mantém o nível), livro (bônus mesmo sem
equipar), formações (trocar não perde nada), relíquia destruída ao substituir e salva com a Pinça.
**Ordem:** entra como N8 (raridades, épicos, os 13 novos e o Poder Espiritual), N9 (pedras, livro e fusão), N10 (formações), N11 (transcendência,
aprimoramento rúnico e Guardiões Ocultos).

## 5. Como os bônus se somam (regra única, vale para Aço, captura, XP e dano)

`valor_final = base × (1 + soma de todos os bônus percentuais)`

Os bônus **somam entre si, não multiplicam**. Exemplo de Aço Negro no fim do jogo:
talentos +20%, Mãe-Forja 5★ +60%×2 = +120%, Bênção da Forja +200%.
Total: base × 4,4. Pedra Amarela: cerca de 450 Aço por minuto durante a bênção.

Tetos de segurança (anote se precisar mudar): Aço até ×5, captura até +60%, dano por tipo até +60%,
XP até +100%. Isso impede que a economia exploda e mantém os preços da loja (trajes até 80.000, Baú Lendário 20.000)
com sentido.

## 6. Save (campos novos, todos com padrão)
```
"essencia": 0,
"po_espiritual": 0,
"fragmentos_espirito": 0,
"fragmentos_lendarios": 0,
"talentos": {},                  // id_do_no -> true
"recomecos_usados": 0,
"espiritos": {},                 // id -> {"estrelas": 1}
"espiritos_equipados": [],       // até 4 ids, no máximo 1 lendário
"bencao_forja": {"segundos_restantes": 0, "comprada_em": ""}
```

## 7. Dados e arquivos
- `jogo/data/talentos.json`: os 93 nós (id, ramo, camada, custo, nível mínimo, efeito, valor).
- `jogo/data/espiritos.json`: os 23 espíritos (id, nome, tier, efeitos por estrela, poder ativo, fontes).
- Arte: `jogo/arte/espiritos/<id>.png` (512 px, fundo transparente). Enquanto a arte não chegar, a tela mostra
  a sombra e o nome, sem botão falso.
- Ícones: `essencia_mistica`, `po_espiritual`, `fragmento_espiritual`, `fragmento_lendario`, `bencao_forja`,
  `pergaminho_recomeco` em `jogo/arte/itens/`.

## 8. Ordem de implementação
N1 Essência (ganho, HUD, save) → N2 Árvore Arcana (dados, tela, efeitos) → N3 Bênção da Forja e o ramo do
Minerador → N4 Espíritos básicos e a missão do nível 15 → N5 Avançados, Altar e Pó Espiritual → N6 Lendários e
os poderes ativos → N7 Relíquias e conjuntos → N8 a N11 (seção 4.6).
Em cada etapa: rodar a simulação de vitória e a de economia (Aço por hora de jogo) antes e depois e anotar os números
no ROADMAP.

## 9. Testes
- `teste_talentos`: comprar nós respeita custo, nível e ordem; o recomeço devolve tudo; o save antigo abre com padrões.
- `teste_espiritos`: espaços por nível, no máximo 1 lendário, estrelas aumentam o efeito, poder ativo 1 vez.
- `teste_mineracao`: Bênção ×3 só durante a mineração ativa; soma de bônus respeita o teto.
- Prints: tela da árvore, tela dos espíritos (com sombras), HUD com essência, mineração com a bênção ativa.
