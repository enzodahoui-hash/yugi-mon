# Fase M: reinos com identidade própria e casa que evolui

Pedido do dono (14/12): "os reinos estão todos com o mesmo layout, quero algo mais personalizado e diferente,
mais casas, NPCs, algo que deixe mais natural; a casa está muito básica, quero que comece pequena mas que tenha
como evoluir e aumentar; baús para guardar itens". O dono vai mandar mais detalhes: este documento é a base e
recebe os acréscimos.

## Como está hoje (o problema)
- `ferramentas/gerar_mapas_reinos.py` usa **uma única função `gerar()`** para os 7 reinos. Todos têm 72x60, a
  avenida na coluna 35, a escola no alto, a praça no centro, os bosques a oeste e a leste e os campos ao sul.
  Só mudam os tiles, os objetos e o tipo de água (canal, lago, mar, pedreira).
- Cada capital tem **6 NPCs** parados e de 3 a 6 sprites de casa repetidos em ~20 casas.
- A casa do jogador (`data/mapas/casa_jogador.json`) é uma sala de 14x9: cama, baú (abre o estábulo), mesa
  (abre o diário). Não cresce e não guarda itens.

## Regras
- Valem todas as do CLAUDE.md: nada de IP de terceiros, save com padrão, sem botão falso, testes e prints.
- **Não mexer** no que já funciona dentro das cidades: escola, ginásio, santuários, lojas, fendas de raid, pedras
  e zonas de captura continuam existindo em todo reino. Os testes `teste_reinos`, `teste_interiores` e
  `teste_raids` precisam continuar passando, ajustando só as coordenadas que eles conferem.
- Mapas continuam **gerados** pelo Python (edite o gerador, não o JSON).

---

## M1. Um traçado próprio para cada reino
Troque a função única por **uma função de traçado por reino**, com peças em comum (`casa()`, `rua()`,
`praca()`, `ponte()`). O tamanho pode variar entre 72x60 e 90x70. Cada cidade tem **bairros**: centro
(escola, praça, lojas), residencial, trabalho (porto, forja, mina, plantação) e borda selvagem (zonas de
captura).

| Reino | Forma da cidade | Marco do centro | Bairros e detalhes |
|---|---|---|---|
| **Reino de Ozne** (inicial) | Vila acolhedora em cruz, como hoje (é o tutorial) | Fonte e torre | Pode ganhar mais casas e NPCs, mas o traçado fica |
| **Fogo** | Anéis em volta de uma cratera; ruas em degraus que descem | Grande forja aberta com rio de lava | Bairro dos ferreiros cheio de bigornas; casas de basalto coladas umas nas outras; lava cercada por muretas |
| **Água** | Ilhas ligadas por pontes e cais | Farol na ilha central | Casas sobre palafitas, barcos atracados, mercado de peixe no cais, canais em vez de ruas largas |
| **Floresta** | Vilas em clareiras ligadas por trilhas sinuosas (sem avenida reta) | Árvore-mãe gigante | Casas na árvore com escadas, jardins, hortas, ponte de corda |
| **Neve** | Cidade murada e compacta num vale; ruas estreitas e tortas | Lago congelado com patinação | Telhados íngremes, chaminés fumegando, estufa, mercado coberto |
| **Pântano** | Palafitas sobre o brejo com passarelas de madeira | Grande salgueiro com taverna | Vila irregular, barcos de junco, lanternas penduradas, névoa |
| **Vento** | Platôs em alturas diferentes ligados por escadas e pontes suspensas | Moinho gigante | Moinhos, pipas, varandas abertas, bandeiras |
| **Pedra** | Cidade escavada num cânion, em terraços | Entrada da mina com elevador | Casas na rocha, trilhos de vagonete, joalheria e ferraria lado a lado |

- **12 a 20 casas por reino**, em **3 tamanhos** (pequena, média, sobrado) e **pelo menos 6 sprites
  diferentes** por reino. Nenhuma fileira de casas iguais: alterne sprite, recuo e decoração na frente (cerca,
  vaso, varal, lenha, barril, banco).
- Algumas casas de moradores **abrem por dentro** (2 a 3 por reino) com um interior simples e um NPC
  morando (reaproveite as cascas de `int_*` e os móveis do tema). As outras ficam trancadas com uma fala na
  porta ("Ninguém atende.").
- Detalhes que dão vida: canteiros, poços, carroças, varais, pilhas de caixas, placas sem texto, animais de
  cenário (galinhas, gatos, peixes pulando) só como decoração.

## M2. Muito mais NPCs, e mais naturais
- **15 a 25 NPCs por capital**, com papéis: moradores, crianças, comerciantes, guardas, artesãos do reino
  (ferreiro no Fogo, pescador na Água, lenhador na Floresta), viajantes e alunos da escola.
- **Rotina simples:** cada NPC tem 2 a 4 pontos e anda entre eles (casa → praça → trabalho), com pausas. Alguns
  ficam parados no posto (guardas, vendedores). Se o jogo ganhar dia e noite, à noite parte deles entra em
  casa; por enquanto, só a rotina.
- **Falas:** um conjunto de falas por papel e por reino (`data/falas_npc.json`), sorteadas sem repetir seguidas.
  Algumas contam algo útil: onde aparece tal Místico, dica de totem, de fenda ou da Liga.
- **Pequenos pedidos:** 2 a 3 NPCs por reino dão uma tarefa curta ("me traga 3 Escamas de Brasa", "vença meu
  Místico"), usando o sistema de missões que já existe.
- Variedade visual: os sprites de NPC já gerados mais as folhas novas de moradores por reino (prompts abaixo).
  Enquanto as artes não chegam, use variação de cor (paleta) nos sprites que existem.

## M3. A casa do jogador cresce (5 níveis)
A casa começa **pequena** e é ampliada com Aço Negro e nível de mago. A ampliação é feita com um NPC
construtor na Cidade de Ozne, ou por uma placa "Ampliar casa" na porta.

| Nível | Nome | Interior | Requisito | Custo (sugestão) | O que libera |
|---|---|---|---|---|---|
| 1 | Cabana | 1 cômodo, ~10x7 | começo do jogo | — | cama, 1 baú, mesa do diário |
| 2 | Casinha | sala + quarto, ~16x9 | mago nível 10 | 1.500 Aço | +1 baú, área para 6 móveis |
| 3 | Casa | sala, quarto, cozinha e jardim, ~22x12 | nível 20 | 5.000 Aço | +2 baús, jardim (horta de frutas de captura), vitrine de 3 Místicos |
| 4 | Sobrado | 2 andares (escada), oficina, sala de troféus | nível 35 | 15.000 Aço | +2 baús, troféus da Liga e das raids, bancada de alquimia em casa |
| 5 | Mansão Arcana | torre de mago, biblioteca, estábulo anexo | nível 50 | 40.000 Aço | +3 baús, estábulo maior, sala de exibição dos lendários e cintilantes |

- **Por fora também cresce:** a casa no mapa troca de sprite a cada nível (5 sprites, prompts abaixo) e ocupa
  mais tiles. Deixe livre no gerador o terreno do maior tamanho, para a casa não invadir nada quando crescer.
- Os custos são sugestão; antes de fechar, ajuste-os com a economia de Aço Negro e mostre a conta ao dono.
- Os móveis comprados, a decoração e o modo "Decorar" são a Etapa 4 do plano antigo
  (`aprimoramento-completo.md`) e a Loja de Móveis (hoje "em breve"). A casa grande dá mais espaço para eles.
  Implemente a Fase M3 antes, para a Etapa 4 já nascer em cima dos níveis.
- Save: `casa = {nivel: 1, bau: {}, moveis: []}`, com padrão para saves antigos (quem já joga começa no nível 1
  com o baú vazio).

## M4. Baús para guardar itens
- **Armazém da casa:** todos os baús da casa abrem o **mesmo estoque**. Cada baú soma capacidade:

| Baú | Capacidade | Como conseguir |
|---|---|---|
| Baú de Madeira | +50 itens | vem com a casa (nível 1) |
| Baú Reforçado | +100 | Loja de Móveis, 800 Aço |
| Baú Arcano | +200 | Loja de Móveis, 4.000 Aço, ou recompensa de raid 4★+ |

  O número de baús que cabem segue o nível da casa (tabela do M3).
- **Tela:** duas colunas, Mochila ↔ Baú, com filtro por tipo (selos, poções, frutas, materiais, cartas,
  evolução). Clique move 1, Shift ou segurar move tudo, e há o botão "Guardar materiais" (manda todos os
  minérios e fragmentos de uma vez).
- O baú atual da casa abre o estábulo. Separe as duas coisas: o **estábulo** ganha um móvel próprio (cocho ou
  ninho) e o baú passa a guardar itens. Avise isso na primeira vez que o jogador abrir o baú.
- O Baú Arcano pode ter o extra de ser acessado de qualquer Santuário de Cura (decisão do dono).

## Ordem sugerida
M3 (casa nível 1→2 funcionando e o save) → M4 (baús) → M1 (traçados, um reino por vez, começando pelo Fogo) →
M2 (NPCs e falas) → M3 completo (níveis 3 a 5, quando as artes chegarem).
Esta fase entra **depois da Fase L**, a não ser que o dono peça para adiantar.

---

## Artes para gerar no Google Flow
Para cenário use fundo verde **#00FF00**; para itens, fundo branco. Converta com as ferramentas de sempre:
`misticos cenario predio|sala|casas|moveis`, `misticos personagem mapa-auto`, `misticos itens`.

Estilo comum (cole no fim de cada prompt):
> Art style (follow strictly): classic 2D pixel-art RPG, crisp pixel art on a 16x16 pixel tile grid, top-down 3/4
> view, no isometric diamond grid, limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per
> material, readable textures (planks, tiles, bricks, thatch), small intentional details, no noise. Plain flat pure
> GREEN #00FF00 background around the subject, no ground shadow outside the object. Forbidden: 3D render,
> photorealism, painterly look, blur, glow bloom, characters, text, letters, logos, UI, watermark. Must be an
> ORIGINAL design, not copied from any existing game.

### A. Casa do jogador por fora: 5 níveis (1 imagem, 5 construções lado a lado)
> Pixel-art sprite sheet of ONE wizard apprentice's home growing in 5 stages, shown side by side from left to right,
> same style and same base materials (warm wood, gray stone, dark-blue slate roof with small star ornaments), each
> stage clearly bigger: 1) a tiny one-room cabin with a crooked chimney and a lantern by the door; 2) a small cottage
> with a second room and a flower box; 3) a family house with a porch, a little vegetable garden and a fence;
> 4) a two-story house with a balcony, a workshop shed attached and a weather vane; 5) an arcane manor with a slim
> wizard tower, glowing rune windows, a library wing and a small stable on the side. Door always at the bottom
> center of each building, all buildings standing on the same baseline, generous green space between them.

### B. Casa do jogador por dentro: 1 casca por nível (5 imagens)
Gere uma por vez, trocando o texto entre colchetes:
> Empty interior room shell for a 2D pixel-art RPG, seen top-down 3/4: [1: a tiny one-room wooden cabin, 10x7 tiles,
> plank floor, one small window / 2: a cozy two-room cottage, 16x9 tiles, living room and bedroom separated by an
> inner wall with a doorway / 3: a family house, 22x12 tiles, living room, bedroom, kitchen corner and a back door to
> a small indoor garden patch / 4: the ground floor of a two-story house, 24x14 tiles, with a staircase going up, a
> workshop corner with tool racks on the wall and a trophy wall / 5: the main hall of an arcane manor, 28x16 tiles,
> tall bookshelves built into the walls, a spiral staircase to a tower, rune-carved stone floor and big arched
> windows]. Walls and floor only, NO furniture placed on the floor, entrance gap in the middle of the bottom wall,
> dark frame around the room.

### C. Baús (1 imagem, 3 baús, fundo branco)
> Three treasure chests for a 2D pixel-art RPG, side by side, closed, 3/4 view: 1) a simple wooden chest with iron
> bands; 2) a reinforced chest with steel corners, a heavy lock and riveted plates; 3) an arcane chest of dark
> blue wood with gold trim, a glowing violet rune seal on the lid and small floating sparkles attached to it.
> Plain flat pure WHITE background, same size, no text.

Converta com `misticos itens <folha> 3 1 bau_madeira bau_reforcado bau_arcano` (ícones). Para o objeto no
mapa, gere também com fundo verde e use `misticos cenario moveis`.

### D. Mais casas por reino (2 imagens por reino, 3 casas cada = 6 casas novas)
Use a linha do reino no lugar de [CASAS]:
> Pixel-art sprite sheet of three different village houses for the [REINO] kingdom, side by side on the same
> baseline, door at the bottom center of each: [CASAS]. Each house has its own small front detail (fence, barrel,
> flower pots, clothesline, firewood pile). Generous green space between them.

| Reino | Imagem 1 | Imagem 2 |
|---|---|---|
| Fogo | casa estreita de basalto com chaminé de cobre; oficina de ferreiro com toldo; casa em degrau com telhado laranja | casa baixa com pátio e braseiro; sobrado com varanda de bronze; casebre com telhado de telhas pretas e brasas |
| Água | casa sobre palafitas com rede de pesca; casa de mármore com cúpula turquesa; galpão de barcos | casa de concha com janelas redondas; sobrado azul com varanda sobre a água; cabana de pescador com varal de peixes |
| Floresta | casa num tronco oco; cabana de madeira com teto de folhas; casa na árvore com escada | casa de cogumelo gigante; chalé com teto de musgo e horta; casa nas raízes com lanternas |
| Neve | casa de pedra com telhado íngreme nevado; cabana de troncos com muita lenha; casa com torrinha pontuda | iglu reforçado com porta de madeira; casa com estufa de vidro; sobrado com chaminé dupla soltando fumaça |
| Pântano | palafita de junco com lanterna; cabana torta de madeira escura; casa-barco atracada | casa em cima de um salgueiro baixo; cabana com telhado de palha e passarela; casa do curandeiro com ervas penduradas |
| Vento | casa com moinho no telhado; casa de varanda aberta com bandeiras; casa redonda com cata-vento | casa sobre pilar alto com escada; chalé com pipas penduradas; casa com telhado em vela de barco |
| Pedra | casa escavada na rocha; casa de pedra com trilho de vagonete na frente; casa com cristais no telhado | casa de mineiro com lanterna e picaretas; sobrado de pedra talhada; oficina de joalheiro com vitrine |

Converta cada imagem com `misticos cenario casas <imagem> <reino>` (a 2ª imagem com `--inicio=3`).

### E. Moradores por reino (1 folha por reino)
> Pixel-art character sprite sheet for a top-down 2D RPG, 6 different ORIGINAL villagers of the [REINO] kingdom,
> one per column, each shown in 4 rows: facing down, facing left, facing right, facing up (standing pose).
> Chibi proportions about 2 heads tall, same scale for all, clean dark outline, limited palette. Villagers:
> [MORADORES]. Plain flat pure GREEN #00FF00 background, generous space between figures, no text.

| Reino | Moradores |
|---|---|
| Fogo | ferreira de avental de couro; menino com balde de carvão; guarda de armadura de bronze; vendedora de especiarias; velho com cachimbo; aprendiz de forja |
| Água | pescador de chapéu de palha; menina com rede; marinheira; vendedor de peixe; guarda do farol; velha tecendo redes |
| Floresta | lenhador; jardineira com regador; menino com estilingue de galho; herborista; guarda de manto verde; velho com cajado de raiz |
| Neve | caçadora com casaco de pele; menino com trenó; guarda de manto branco; vendedora de chá quente; velho com cachecol; patinadora |
| Pântano | barqueiro; curandeira com ervas; menino com sapo no ombro; pescadora de enguias; guarda com lanterna; velha contadora de histórias |
| Vento | moleiro; menina com pipa; guarda de capa azul esvoaçante; mensageiro; vendedora de tecidos; velho observador de nuvens |
| Pedra | mineiro de capacete com lanterna; joalheira com lupa; menino com vagonete de brinquedo; guarda de armadura de pedra; pedreiro; velha com cristal no colar |

Converta com `misticos personagem mapa-auto <imagem> morador_<reino> --linhas=4`.

---

## Acréscimos do dono
### 14/12: o que o jogador não tem aparece só como sombra
"Os que eu não tiver só ficam a sombra, para dar um mistério."
- **Bestiário (`ui/tela_bestiario.gd`), tela de coleção (K8) e Mapa de Rastreio (L4):** espécie que o jogador
  ainda não capturou aparece como **silhueta escura** (a arte da criatura pintada de uma cor só, com a borda
  levemente clara) e o nome vira **"???"**.
  - **Nunca vista:** sombra, "???", sem elemento, sem status e sem local.
  - **Vista e não capturada:** sombra com o nome e o elemento, e "Vista em: <reino/zona>".
  - **Capturada:** arte completa e todos os dados, como hoje.
  - **Cintilante:** a cor especial só aparece depois de capturar um cintilante da espécie. Antes disso, mesmo
    com a espécie capturada, o espaço do cintilante é uma sombra dourada com "???".
- Lendárias e o Grimórix nunca vistos: sombra com um brilho fraco em volta, para chamar a atenção.
- Ao capturar pela primeira vez: a sombra "revela" a criatura (clarão curto e a arte aparece), e então o nome.
- Use um shader simples (ou modulate preto com contorno) na mesma textura: **nenhuma arte nova é necessária**.
- A mesma ideia vale para os **móveis e baús ainda não comprados** na Loja de Móveis (sombra e preço) e para as
  **casas dos níveis seguintes** na tela de ampliar (sombra da próxima casa com o requisito).
- As galerias de teste (prints) continuam mostrando tudo revelado, com uma opção só para o teste.

### 14/12: artes que já chegaram (convertidas e no repositório)
- **Casas novas dos 7 reinos:** `arte/mapa/casa_<reino>_6..11` (Fogo: `casa_fogo_3..8`), 64x64 como as antigas.
  O gerador `gerar_mapas_reinos.py` já pega todas as `casa_<reino>_*`, e os mapas foram regerados: cada capital
  sorteia entre 9 a 12 desenhos em vez de 3 a 6. O traçado ainda é o mesmo (M1 continua por fazer).
- **Casa do jogador por fora:** `arte/mapa/casa_jogador_1..5.png` (64x80, 80x80, 128x96, 96x112, 112x144, com a
  mesma escala: a porta tem o mesmo tamanho em todas). O nível 3 ainda tem uma etiqueta do Flow
  ("Wooden house with garden") desenhada em cima; o dono vai baixar de novo sem a seleção.
- **Casa por dentro:** `arte/interiores/int_casa_1` (12x9 tiles), `int_casa_2` (17x12), `int_casa_3` (23x14),
  `int_casa_5` (29x16). **Falta a do nível 4** (sobrado). Os tamanhos seguem a proporção da arte (o mapa de cada
  nível deve usar esses tamanhos).
- **Baús:** ícones `arte/itens/bau_madeira|bau_reforcado|bau_arcano.png` (128 px) e objetos do mapa
  `arte/mapa/obj_int_casa_bau_*.png` (24x24).
- **Moradores:** `arte/mapa/morador_<reino>_1..6.png`, 42 folhas no formato dos NPCs (192x384: 3 colunas x 4 linhas,
  baixo, esquerda, direita, cima). As folhas trazem só uma pose por direção, então as 3 colunas são iguais: o
  NPC anda sem balançar as pernas. Para dar vida, use um leve sobe e desce no passo. Ordem de cada reino, igual
  à tabela E acima (1 = primeiro da lista).

(espaço para os próximos detalhes que o dono mandar)

### 14/12: Mansão Arcana especial, decoração livre e o Místico companheiro
Pedido do dono: a mansão tem que ser **especial e muito grande**, caber **muitos baús e itens**, e a casa toda
tem que ser **personalizável de verdade**. Além disso, um **Místico companheiro** vive na casa.
Artes: página `docs/arte/mansao-flow.html` (gerada por `ferramentas/gerar_mansao_doc.py`).

**M5. A Mansão Arcana (nível 5) é um lugar à parte**
- Por fora: sprite próprio bem maior que os outros níveis (~14x11 tiles), com torre, estufa, escadaria e jardim
  com fonte. Reserve esse terreno no gerador do mapa.
- Por dentro: **7 cômodos** ligados por portas, cada um é um interior próprio (mesmo esquema das salas das
  escolas): Grande Salão (34x20, a entrada, com a escadaria), Quarto principal (22x14), Biblioteca da torre
  (20x18), Galeria dos Lendários (30x14), Cofre dos Baús (24x16), Jardim de inverno / estufa (26x16) e Sala do
  Companheiro (18x12). O Salão liga a todos; um mapinha da mansão no canto mostra onde o jogador está.
- **Baús:** na mansão cabem até **12 baús** (o Cofre aceita 8, os outros cômodos 1 cada). Entra o **Baú
  Lendário** (+500 itens, 20.000 Aço ou recompensa de raid 5★). Capacidade total possível ≈ 3.000 itens.
- **Galeria dos Lendários:** pedestais onde o jogador expõe Místicos lendários, cintilantes e troféus.
  Mostra a arte da criatura em cima do pedestal, com o nome e a data da captura.
- **Estufa:** canteiros de frutas de captura maiores que a horta do nível 3 (a colheita sai a cada 24 h reais).
- A mansão vem com alguns móveis já colocados, mas **todos** podem ser tirados, trocados de lugar ou vendidos.

**M6. Modo Decorar completo (vale para todos os níveis da casa)**
- Botão "Decorar" dentro de casa. Abre a grade do chão; o jogador pega um móvel, arrasta e solta. Teclas: R gira
  (quando o móvel tiver mais de uma vista; senão só espelha), Del guarda no inventário de móveis.
- **Nada é fixo:** os móveis que vêm com a casa também entram no inventário de móveis quando tirados.
  Só as paredes, as portas e a escada não saem.
- Regras: móvel não fica em cima de porta nem bloqueia o caminho até ela (testar com o caminho do `Mapa`);
  objetos de parede (quadros, prateleiras) só na faixa da parede de trás; tapetes ficam por baixo dos outros.
- **Inventário de móveis** separado da mochila, com filtro por categoria e contador.
- **Loja de Móveis** (hoje "Em breve") na Cidade de Ozne e um **Catálogo Arcano** dentro da mansão (compra sem
  sair de casa). 10 categorias e 90 móveis (página da mansão); preço de 30 a 40.000 Aço. Vender devolve 50%.
- **Móveis com bônus** (categoria "Arcano de luxo", os caros). Sugestões para o dono aprovar, todas pequenas e
  só valendo com o móvel colocado em casa:
  Fonte de Mana (cura o time inteiro ao entrar em casa), Relógio Astral (mostra a hora das raids e a próxima
  recarga dos totens), Árvore de Cristal (1 fragmento de evolução por dia), Bigorna Encantada (melhorar
  equipamento em casa), Altar Elemental (+10% de XP para Místicos do elemento escolhido do dia), Telescópio
  Dourado (mostra no Mapa de Rastreio 1 espécie rara do dia), Ovo de Dragão (enfeite raro de raid, sem bônus).
- **Conjuntos:** 5 móveis do mesmo conjunto na mesma casa dão um título ao jogador ("Colecionador Arcano") e
  entram no Registro. Só cosmético.
- Save: `casa.moveis = [{id, comodo, x, y, giro}]` e `casa.inventario_moveis = {id: qtd}`, ambos com padrão vazio.
  Quem já tem casa recebe os móveis atuais como colocados.

**M7. O Místico companheiro**
- O jogador escolhe **1 Místico** do time ou do estábulo para morar em casa como companheiro. Pode trocar quando
  quiser (a amizade de cada Místico fica guardada nele, não se perde ao trocar).
- **Missão de abertura** "Um lar para alguém" (dada pela Diretora Ilvara ou por Ozne, depois de comprar a
  Casinha, nível 10): escolher o companheiro, comprar a caminha e o comedouro na Loja de Móveis, e dar a primeira
  fruta. Recompensa: Coleira Estelar (acessório só visual) e 200 Aço.
- **Amizade de 0 a 10** (Desconhecido → Conhecido → Amigo → Parceiro → Inseparável). Sobe com: batalhas
  vencidas juntos, capturas em que ele lutou, passos andados no time, fruta dada (1 por dia), carinho em casa
  (1 por dia), dias seguidos voltando para casa. Não cai com derrota.
- **Diário do companheiro** (tela própria): retrato, nível de amizade, dias juntos, batalhas, vitórias, golpe
  mais usado, maior dano, capturas ajudadas, reinos visitados juntos e marcos com data ("primeira vitória",
  "evoluiu em Brasarion", "venceu a raid de ..."). Entra também no Registro geral do jogo.
- **Vida em casa (o principal):** o companheiro aparece **andando pela casa** com a arte da criatura em tamanho
  pequeno (~40 px, com sombra, balanço e pulinho ao andar, espelhando conforme a direção). Rotina simples por
  estados, trocando a cada 6-15 s: passear até um móvel, dormir na caminha (Zz), comer no comedouro, brincar com
  a bola, olhar pela janela, seguir o jogador quando ele chega perto, e tarefas da casa conforme o elemento:
  Fogo acende a lareira, Água rega a horta, Floresta cuida das plantas, Pedra arruma os baús, Vento espana as
  estantes voando, Neve gela as frutas da cozinha, Pântano cuida da estufa, Metal conserta o relógio.
  É só animação e balão de fala/ícone; o jogador não precisa fazer nada.
- **Benefícios pequenos por amizade** (sugestão para o dono aprovar): 3 → traz 1 fruta da horta por dia;
  5 → deixa 1 item comum na porta por dia; 7 → +5% de XP para ele mesmo; 10 → título "Inseparável" e o
  companheiro aparece do lado do jogador no mapa (seguindo atrás, só visual).
- Móveis do companheiro: caminha, comedouro, bola e novelo, poleiro (voadores), aquário (água), toca de pedra
  com fogo (fogo), ninho de gelo (neve), arranhador e caixa de brinquedos. Ele prefere os do seu elemento.
- Save: `companheiro = {uid: "", amizade: {}, diario: {}}`, com padrão vazio. A amizade fica por `uid` do Místico.
- Testes: escolher/trocar companheiro mantendo a amizade; subir amizade com batalha e fruta (1 por dia);
  rotina em casa sem travar e sem atravessar móveis; prints da casa com o companheiro em 3 estados.

**Ordem:** M3 → M4 → M6 (Decorar) → M7 (companheiro) → M5 (mansão, quando as artes chegarem) → M1 → M2.
