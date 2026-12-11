# Pedido do dono: mineração e cartas (aprovado pelo dono, inclusive as mudanças de balanceamento abaixo)

Faça DEPOIS da Fase B do plano mestre (efeitos de batalha 2.0), porque os golpes supremos usam
a mesma base de efeitos. Mesmas regras de sempre: plano curto, testes, prints conferidos,
ROADMAP, commit, push e relatório curto.

## 1. Mineração
**Já feito (pela sessão na nuvem):** duas pedras AZUIS na pedreira do Reino de Ozne, logo abaixo da
boca da mina, em (85,42) e (91,43) — `ferramentas/gerar_mapa_reino.py`, letra "8". Confira no jogo
que dá para minerar as duas e que o caminho até a mina continua livre.

**A fazer:**
1. Primeira capital da campanha com pelo menos uma pedra azul (hoje a escada de `_tipo_pedra`
   começa em verde no 1º reino). Ajuste para o 1º reino ter verde E azul.
2. Animação do mago minerando (a principal queixa): hoje o boneco fica parado e só a picareta
   aparece. Quero sentir o trabalho:
   - corpo inclinando para trás ao erguer e para a frente ao bater (squash and stretch leve);
   - picareta descrevendo um arco com rastro de movimento, acertando no ritmo da batida (7 s,
     com 2–3 golpes visíveis por batida para não ficar parado);
   - no impacto: faíscas, lascas de pedra na cor da pedra, poeira, a pedra tremendo, um "tic"
     de tela bem leve;
   - ao completar a batida: "+N Aço Negro" subindo, e drops raros com brilho e destaque;
   - pedra perdendo tamanho/rachando conforme as batidas acabam, e brilho especial nas azuis
     (e maiores) para o jogador sentir que é uma pedra melhor;
   - som da picareta quando a Fase D (som) existir.
   Funciona com os 4 visuais do protagonista (criança, adolescente, formado, mestre), menino e
   menina. Se precisar de quadros de animação desenhados, gere provisórios por código e deixe o
   pedido de arte pronto em `docs/arte/pedidos-pendentes.md` (folha "minerando" 4 quadros por direção).
3. Área de mineração mais bonita: trilhos e vagonete, lanternas, caixotes de minério, pilhas de
   pedras, placas, e o "veio azul" com cristais brilhando perto das pedras azuis.

## 2. Cartas mais fortes e interessantes (balanceamento APROVADO pelo dono)
Hoje as cartas são poucas e fracas. Objetivo: cada carta é uma decisão empolgante, e as melhores
viram o momento mais marcante da batalha.
1. Analise `jogo/data/cartas.json` e a regra em `scripts/core/batalha.gd`. Proponha e implemente:
   - buffs mais fortes e com identidade: por elemento (ex.: Fogo aumenta crítico e queima, Água
     cura por turno, Pedra escudo que absorve dano, Vento age primeiro e esquiva, Neve congela o
     inimigo por 1 turno, Floresta drena vida, Pântano envenena e reduz defesa);
   - combos: cartas que ficam mais fortes se a criatura for do mesmo elemento, ou se usadas em
     sequência;
   - debuffs e efeitos de controle com contra-jogo claro (duração curta, mostrados na tela);
   - a carta de fusão de elementos (GDD) bem destacada.
2. **Golpes supremos** (nova categoria, raridade mais alta): os ataques mais fortes do jogo.
   Custam muita mana, só podem ser usados 1 vez por batalha, e dão dano enorme ou um efeito que
   vira a batalha. Um por elemento, com nomes originais.
   Animação LARGA e contundente: a tela escurece, a câmera aproxima o atacante, a carta se
   desfaz em luz, aura gigante, o golpe ocupa a tela INTEIRA (camadas de efeito, raios, ondas de
   choque, partículas grandes e macias), câmera lenta de 0,3 s no impacto, flash branco,
   tremor forte, número de dano gigante, e o cenário vibrando. Opção "Efeitos: reduzido" deixa
   mais curto e mais leve.
3. Como conseguir: golpes supremos e cartas fortes vêm de chefes, professores, baús escondidos e
   drops raros (amarela/vermelha); não da loja comum. O deck inicial continua simples.
4. Equilíbrio: rode o `teste_batalha` (300 batalhas) antes e depois e mostre a taxa de vitória.
   Cartas fortes devem fazer diferença sem tornar a batalha automática. Os inimigos magos NPC
   podem usar cartas também (Fase C).
5. Prints: um print no pico de cada golpe supremo (`prints/supremo_<elemento>.png`) e da tela
   de cartas. Confira se a animação ocupa a tela e parece realmente forte; se não, refaça.
