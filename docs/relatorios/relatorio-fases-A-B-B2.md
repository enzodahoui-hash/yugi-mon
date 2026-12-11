# Relatório: Fases A, B e B2 do plano mestre

Feito pelo Claude Code seguindo `docs/briefings/plano-mestre.md` e
`docs/briefings/pedido-mineracao-e-cartas.md`. Tudo testado (`misticos testes` e
`misticos prints`), com os prints conferidos e enviado ao GitHub.

## Commits

| Commit | O quê |
|---|---|
| `1243581` | Fase A, itens 1 e 2: salvamento automático e fim da tela cinza |
| `bc8b099` | Fase A, itens 1 a 3: salva a cada 2 min, aviso "salvando…", fade de entrada, correções do relatório |
| `345cdfd` | Fase A, item 4: primeira batalha guiada (opção "a" escolhida pelo dono) |
| `c475582` | Fase B: efeitos de batalha 2.0 e interface da batalha |
| `04efadf` | Fase B2: mineração (animação, pedra azul, pedreira decorada) |
| `ba88ab2` | Fase B2: cartas de elemento, combos e golpes supremos |

## Fase A: base sólida ✅

- **Salvamento automático**, silencioso, nestes momentos:
  - depois de cada batalha;
  - ao trocar de mapa;
  - ao fechar a janela;
  - a cada 2 minutos explorando;
  - quando a introdução é vista (grava `tutorial_visto`).

  Um aviso discreto "salvando…" aparece acima do minimapa.
- **Tela cinza ao entrar no mundo:** a câmera agora é calculada antes do primeiro desenho, e um fade curto esconde a montagem do mapa.
- **Correções pequenas:**
  - a picareta não atravessa mais a tela;
  - a mochila tem um só botão "Fechar";
  - a dica de mineração fica dentro do painel;
  - o diálogo não cobre mais o minimapa;
  - o inimigo derrotado fica escurecido e tombado, em vez de "meio desfeito".
- **Primeira batalha guiada (opção a):**
  - um painel ensina a usar carta, depois golpe, depois captura;
  - o jogador sempre age primeiro e o selvagem tem nível 3;
  - o Místico do jogador nunca cai e a captura é garantida.

  Só vale na 1ª batalha. O save ganhou `batalha_guiada_feita` (padrão `false`).
- **Opção b NÃO foi aplicada:** a selvagem mais fraca enquanto o time tem menos de 3 continua pendente da sua decisão.

## Fase B: efeitos de batalha 2.0 ✅

- **18 texturas macias de efeito** (brilho, chama, gota, folha, floco, cristal, raios, anel…), geradas por `ferramentas/gerar_efeitos.py`. O `misticos pixelart` também gera essas texturas.
- **Golpe normal:**
  - um projétil com rastro na cor do elemento;
  - impacto em 3 camadas, com partículas no formato do elemento;
  - pausa de impacto e o alvo estourando de luz;
  - tremor proporcional ao dano e recuo do alvo.
- **Golpe especial (poder ≥ 58):** a tela escurece, a câmera aproxima o atacante, a aura cresce, o golpe fica maior e o número aparece grande.
- **Interface:**
  - barra de HP com rastro branco;
  - HP em números;
  - ícones de elemento nos golpes;
  - PM e HP nos botões de troca;
  - log mais legível;
  - círculo de runas no chão de cada criatura;
  - janela de captura com selos animados.

## Fase B2: mineração e cartas ✅

### Mineração
- **Animação de minerar:**
  - o corpo inclina para trás e para a frente;
  - a picareta faz um arco com rastro e dá 3 golpes por batida;
  - em cada golpe saem faíscas, lascas na cor da pedra e poeira, a pedra treme e a tela dá um "tic" leve.
- **Fim da batida:**
  - sobe "+N Aço Negro";
  - os drops raros aparecem em dourado, com estouro de brilho;
  - a pedra encolhe e racha conforme as batidas acabam;
  - pedras azuis e melhores brilham.
- **Pedras do 1º reino:** a 1ª capital tem pedras verdes e azuis.
- **Pedreira do Reino de Ozne:** trilhos, vagonete, lanternas acesas, caixotes de minério, pilhas de pedra e cristais do veio azul. São sprites novos `mina_*.png`, feitos por código.
- **Pedido de arte:** a folha "minerando" está em `docs/arte/pedidos-pendentes.md`.

### Cartas (balanceamento aprovado pelo dono)

| Carta | Elemento | Efeito |
|---|---|---|
| Brasa Viva | Fogo | ATK +25%, crítico de 25%, o inimigo queima 8%/turno |
| Maré Serena | Água | cura 10% agora e mais 10%/turno por 4 turnos |
| Muralha de Basalto | Pedra | escudo que absorve 40% do HP máximo |
| Passo do Vento | Vento | age primeiro e esquiva 30% |
| Toque Glacial | Neve | o inimigo perde a próxima ação |
| Raiz Sedenta | Floresta | os golpes devolvem 35% do dano como HP |
| Névoa Tóxica | Pântano | veneno de 8%/turno e DEF −30% |

- **Combos:**
  - carta do mesmo elemento do Místico: efeito 1,5× mais forte;
  - **corrente arcana:** cartas em turnos seguidos dão +10% por elo, até +30%.
- **Golpes supremos:** custam 8 de mana, só podem ser usados 1 vez por batalha e têm poder 150 mais o efeito do elemento.

  | Elemento | Golpe supremo |
  |---|---|
  | Fogo | Coroa de Brasas Eternas |
  | Água | Dilúvio Primordial |
  | Pedra | Queda da Montanha |
  | Vento | Olho do Ciclone |
  | Neve | Inverno Absoluto |
  | Floresta | Coração da Mata Antiga |
  | Pântano | Abraço do Lodo Ancestral |

- **Animação do supremo:**
  1. a carta sobe e se desfaz em luz;
  2. a tela escurece e a câmera vai no atacante;
  3. aura e raios gigantes;
  4. o golpe atravessa a tela;
  5. o impacto cobre a tela, com câmera lenta de 0,3 s, flash branco, tremor forte, cenário vibrando e número gigante.

  Com "Efeitos: reduzido", a versão é curta.
- **Como conseguir (não estão na loja):**
  - **Envelope de Carta** (pedras vermelha e amarela): abre na hora uma carta de elemento;
  - **Envelope Supremo** (raríssimo): dá um supremo que você ainda não tem.
- **Cura visível:** agora aparece com número verde e a barra sobe na hora. Antes só mudava no golpe seguinte.
- **Estados na tela:** aparecem com a duração (Queimando, Veneno, Escudo, Congelado…).
- **Taxa de vitória (`teste_batalha`, 300 batalhas):**

  | Situação | Vitórias |
  |---|---|
  | Antes das mudanças | 74% |
  | Depois, deck básico | 75% |
  | Depois, com cartas fortes | 77% |

  As cartas ajudam sem tornar a batalha automática. O número varia ±1 a cada rodada, porque o sorteio dos times não é fixo.

## Correções de bastidor
- Os geradores de mapa gravam o JSON em UTF-8 (no Windows o arquivo saía cortado).
- Letras de piso do interior (W, j, e) não viram grama no exterior.
- Os testes com janela ignoram o teclado e o mouse reais (`entrada_real = false`). Antes, usar o PC durante os prints mexia o mago e travava o teste.

## Pendências e avisos
1. **Supremos ainda não dá para conseguir jogando:** só saem de pedras vermelha e amarela, que não existem no 1º reino. Ainda não há chefes, professores nem baús escondidos (Fase C).
2. **Opção b da Fase A** (selvagem mais fraca com time menor que 3) espera a sua decisão.
3. **Folha "minerando":** a arte ainda precisa ser gerada (pedido pronto).
4. **Inimigos magos usando cartas:** previsto para a Fase C.
5. **Teste instável:** uma rodada antiga acusou "1 com problema" e não se repetiu.
6. **Arquivos `.import` dos prints:** foram 27 para o GitHub junto com os prints novos. São inofensivos.

## Próximos passos (plano mestre)
- **C:** chefes, professores e baús (com os supremos como recompensa) e magos NPC usando cartas.
- **D:** som (precisa da sua decisão sobre a fonte das músicas).
- **E, F0, F, G:** conforme `docs/briefings/plano-mestre.md`.

### Prompt sugerido para continuar
```
Leia CLAUDE.md, docs/briefings/plano-mestre.md e docs/relatorios/relatorio-fases-A-B-B2.md.
Faça a Fase C do plano mestre. Inclua chefes/baús/professores dando os golpes supremos e
magos NPC usando cartas. Mesmas regras: plano curto, testes, prints conferidos, ROADMAP,
commit, push e relatório curto em docs/relatorios/. Pare só para decisões minhas.
```
