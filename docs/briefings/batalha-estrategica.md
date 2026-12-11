# Batalha estratégica 3 contra 3 (proposta do dono, para implementar)

O dono pediu: os 3 Místicos em campo ao mesmo tempo, com sinergia entre eles, cartas que dão buffs
e curas, ataques que combinam, e cartas que fundem o ataque dos três num golpe supremo diferente para
cada combinação, com animação própria e mudança no clima da arena.

Esta mudança de regra está **aprovada pelo dono**. As regras de sempre continuam: save compatível,
nada de IP de terceiros, testes e prints antes de dizer que terminou.

## 1. Campo de batalha
- Arena com dois lados. Cada lado tem 3 posições: **frente, meio e trás**.
  - Frente: recebe mais golpes corpo a corpo e dá +10% de dano físico.
  - Trás: só pode ser atingida por golpes "à distância" enquanto houver alguém na frente; −10% de dano recebido.
  - Antes da luta, o jogador arrasta os 3 Místicos para as posições. Durante a luta, trocar de posição gasta a ação.
- Os 3 Místicos do jogador ficam visíveis e animados o tempo todo; o desmaiado some com efeito.
- **DECISÃO DO DONO: os dois sistemas convivem.**
  - **Encontro com Místico selvagem (captura): continua EXATAMENTE como está hoje** (a batalha atual, 3 contra 1, com captura).
    Não mexer nessa tela nem nas regras dela, além de correções de bug.
  - **Todas as outras lutas usam a batalha estratégica nova:** magos, rivais (Darian), professores e provas das escolas,
    Ordem do Eclipse, chefes e todos os modos de jogo abaixo. Nelas, 3 contra 3 de verdade, e os inimigos também usam cartas.

## 2. Turno
- Ordem pela velocidade de todos os 6 (barra de ordem no topo, com retratos).
- Na vez de cada Místico: escolher golpe e alvo (o jogo mostra a efetividade sobre cada inimigo).
- Mana do mago continua por turno da rodada; 1 carta por rodada, como hoje (ajustar se ficar fraco).

## 3. Sinergia
- **Sinergia de elementos:** pares no time dão um bônus passivo, mostrado na tela antes da luta.
  Exemplos: Fogo+Vento "Brasa ao vento" (+15% dano de fogo); Água+Floresta "Chuva fértil" (cura 3% por turno);
  Pedra+Neve "Permafrost" (+15% defesa); Pântano+Água "Lodaçal" (inimigo −10% velocidade). Uma tabela para os 28 pares em `data/sinergias.json`.
- **Ataque combinado:** se dois Místicos atacam o mesmo alvo na mesma rodada com elementos que combinam,
  o segundo golpe vira um **combo** (+25%, nome do combo na tela, efeito misturando as duas cores).
- **Medidor de Sinergia** (0 a 100): sobe com combos, golpes super efetivos e cartas; é o que libera a Convergência.

## 4. Cartas novas
- Cartas de time: cura em área, escudo para os 3, troca instantânea de posição, "Ordem de ataque" (um aliado age de novo).
- **Cartas de Convergência:** só com o medidor cheio e os 3 de pé. Os 3 Místicos juntam o poder num **golpe supremo de equipe**,
  que depende dos 3 elementos do time.
  - 84 combinações possíveis (7 elementos, 3 Místicos, repetição permitida).
  - Cada combinação tem nome, cor, efeito e animação montados por camadas (uma camada por elemento + uma forma final pelo tipo de combinação),
    então todas são diferentes sem desenhar 84 à mão.
  - **12 combinações "assinatura"** com animação feita à mão, as mais épicas (ex.: Fogo+Fogo+Fogo "Sol Nascente", Água+Neve+Vento "Inverno Eterno",
    Floresta+Pedra+Pântano "Despertar da Terra").
  - Tabela em `data/convergencias.json` (nome, elementos, dano, efeito, clima que deixa).

## 5. Clima da arena
- Toda Convergência muda o clima da arena por 3 rodadas, e algumas cartas também.
- 7 climas: Calor (fogo +20%, neve −20%), Chuva (água +20%, fogo −20%), Floresta viva (cura de floresta), Nevasca (chance de congelar),
  Névoa tóxica (veneno leve em todos), Ventania (velocidade +, golpes à distância +), Tempestade de areia (pedra +, precisão −).
- O fundo da arena, a luz e as partículas mudam de verdade (chuva caindo, neve, areia, névoa...).

## 6. Animações
- Golpe normal, combo, carta, Convergência e mudança de clima com efeitos claramente diferentes em tamanho e duração.
- Convergência: os 3 Místicos brilham, linhas de energia ligam os três, câmera abre a arena, o golpe ocupa a tela, depois vem o clima novo.
- Opção "Efeitos: reduzido" encurta tudo.

## 6b. Referência visual do dono (princípios, sem copiar nada)
O dono mostrou um jogo de luta por turnos em equipe como referência. Usar só estes princípios; personagens,
nomes, símbolos, fundos e interface do jogo de referência **não** entram:
- **Visão lateral em diagonal:** time do jogador à esquerda, inimigos à direita, cada lado em **formação 3x3**
  (até 3 colunas × 3 linhas em diagonal, perspectiva de palco). Os Místicos ocupam boa parte da altura da tela.
- **O atacante corre até o alvo**, golpeia no meio da arena e volta para a posição (com nuvens de poeira na saída e na volta).
- **Barra pequena em cima de cada criatura:** vida verde, ícone do elemento e nível, sempre seguindo a criatura.
- **Faixa "VS" no topo:** nome do jogador à esquerda (azul), adversário/fase à direita (vermelho), e **"Rodada 1/15"** logo abaixo.
- **Chefe gigante ao fundo**, ocupando a arena inteira atrás dos lutadores, nas batalhas de chefe (Eclipse, lendárias).
- **Botões grandes e redondos** no canto de baixo: velocidade (×1, ×2) e o botão das cartas.
- **Efeito do golpe grande e brilhante** no ponto de impacto (anel de energia girando, faíscas), maior que as criaturas.
- Fundo da arena escuro e com profundidade, para os efeitos brilharem.

O mapa 3x3 de posições fica assim: a coluna da frente é a "frente", a do meio o "meio", a de trás o "trás"
(regras do item 1). Na luta 3 contra 3, cada Místico ocupa uma casa; casas vazias aparecem como círculos rúnicos apagados.

## 6c. Preparar para vários modos de jogo
O dono vai criar vários modos em cima desta batalha. Então a batalha não pode ter regras fixas no código:
- Tudo que muda entre modos vem de um **"modo de batalha"** em `data/modos_batalha.json`: tamanho dos times (1 a 9 por lado),
  número máximo de rodadas, se pode usar cartas, se pode capturar, se pode fugir, clima inicial, regras extras
  (ex.: "sem cura", "só um elemento"), recompensas e se o resultado conta para o Bestiário/estatísticas.
- A tela de batalha recebe o modo e se adapta (formação, botões, faixa do topo).
- Começar só com os modos que já existem (selvagem e mago). Modos novos entram depois, só com dados e, quando
  preciso, um script pequeno de regra extra. Não criar botões de modos que ainda não existem.

## 6d. Modos de jogo aprovados pelo dono
Todos usam a batalha estratégica e são definidos em `data/modos_batalha.json`. Cada um ganha uma entrada no
mundo (prédio, NPC ou placa) só quando estiver pronto e testado; antes disso, "Em breve".
1. **Torre do Mago:** andares seguidos, sem cura entre as lutas, cada vez mais difíceis; recompensa a cada 5 andares e recorde salvo.
2. **Desafio de elemento:** só Místicos de um elemento, contra o time de um reino inteiro; dá insígnia/troféu para a casa.
3. **Caçada ao chefe:** um chefe gigante (ao fundo da arena) contra até 9 Místicos do jogador, revezando em equipes de 3.
4. **Arena de clima:** cada luta começa com um clima sorteado que muda as forças dos elementos.
5. **Duelo de magos:** os dois lados com a mesma mana e cartas sorteadas do mesmo baralho (puro raciocínio).
6. **Treino com o companheiro:** 1 contra 1 com o buddy, para ele ganhar XP e aumentar a amizade.

## 7. Ordem de implementação
1. Arena 3x3, ordem por velocidade, alvo, posições (sem cartas novas). Testes e prints.
2. Sinergias e combos.
3. Medidor, Convergências (as 84 por camadas) e clima.
4. As 12 assinaturas com animação própria.
5. Inimigos (magos/professores) usando a mesma lógica; simular 300 batalhas e ajustar o equilíbrio.
6. Os 6 modos de jogo, um por vez, cada um com teste e print.
