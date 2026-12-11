# Estado atual do jogo: relatório para revisão

Data: 10/12/2026 · Godot 4.8 · branch `main` · último commit da sessão: `f49df86` (Etapa 1).

Como este relatório foi feito:
- rodei todos os testes (`misticos testes`) e a rodada completa de prints (`misticos prints`), e olhei cada print;
- refiz o caminho real de entrar no jogo (menu → novo jogo, menu → continuar), inclusive com uma **cópia** do seu save real;
- medi o tempo de quadro de cada mapa, sem trava de 60 FPS;
- simulei 300 primeiras batalhas para cada Místico inicial.

Nada do jogo foi alterado para este relatório.

---

## 1. O que foi feito nesta sessão

### Etapa 1 do plano: efeitos visuais nas batalhas (concluída)
- **Golpe por elemento:** um rastro viaja do atacante até o alvo e explode lá.
  - Fogo: brasas e fumaça.
  - Água: jato, respingos e ondas.
  - Floresta: folhas e espinhos.
  - Neve: cristais, névoa e flocos.
  - Pântano: lama e bolhas.
  - Vento: redemoinho e linhas de velocidade.
  - Pedra: estilhaços e poeira.
- **Super efetivo:** pausa de impacto de 80 ms, tremor de tela, número grande e dourado e o texto "Super efetivo!".
- **Pouco efetivo:** número menor e cinza e o texto "Pouco efetivo…".
- **Carta usada:** voa até o centro, brilha na cor da raridade e solta o efeito. Fortalecer sobe numa aura, enfraquecer desce sobre o inimigo, a fusão mistura as duas cores, e reforço e prisão têm efeito próprio.
- **Entrada da criatura:** sai de um círculo rúnico no chão.
- **Desmaio:** a criatura se dissolve em blocos de pixel (shader).
- **Captura:** o selo voa até o inimigo, puxa a criatura, balança com faíscas e estoura em estrelas, ou racha se ela escapar.
- **Fundo vivo:** parallax leve e partículas de ambiente do elemento.
- **Tela de Opções real:** abre pelo menu principal e pelo HUD, com "Efeitos: completo / reduzido". A escolha fica em `user://config.cfg`, fora do save.
- **Regras:** nenhuma mudou. A batalha só ganhou o aviso `golpe_elemento`, que diz à tela a cor do golpe.

**Arquivos principais**
- Novos:
  - `jogo/scripts/ui/efeitos_batalha.gd`
  - `jogo/scripts/ui/tela_opcoes.gd`
  - `jogo/scripts/core/config.gd`
  - `jogo/tests/teste_efeitos.gd`
- Alterados:
  - `tela_batalha.gd`, `batalha.gd`
  - `menu.gd` e `mundo.gd` (botão Opções)
  - `ferramentas/misticos.py` (teste novo na lista)
  - `ROADMAP.md`, `CLAUDE.md`

**Artes novas:** nenhum PNG. As texturas das partículas (pixels de 2 a 8 px com contorno escuro) e o shader de dissolução são gerados por código. Os prints novos são `jogo/prints/efeito_<nome>.png` (7 elementos, mais entrada, carta, desmaio e captura).

**Desempenho dos efeitos:** a batalha passou de 0,88 para 0,94 ms por quadro (sem trava de FPS). O orçamento para 60 FPS é de 16,7 ms, então a diferença é irrelevante.

**O que ficou pela metade ou sem fazer**
- Etapas 2 a 5 do plano: não começadas.
- O fundo vivo só tem parallax quando há pintura de fundo. As 7 pinturas existem, então hoje funciona em todos os elementos.
- O efeito de carta da **prisão** reaproveita o círculo rúnico, e o **reforço** reaproveita o golpe normal. Funcionam, mas são simples.

**Git:** o trabalho foi primeiro preparado, mas não salvo em commit, porque este PC não tinha autor do Git configurado. Agora está no commit `f49df86`, com o mesmo autor dos commits anteriores do repositório ("Claude"). O push não tinha sido feito: veja o fim deste relatório.

---

## 2. Testes

| Teste | Resultado | Tempo | Erros / avisos no console |
|---|---|---|---|
| teste_sistemas | OK | 1 s | nenhum |
| teste_batalha | OK | 0 s | nenhum |
| teste_reinos | OK (7 capitais: 20 casas, 6 NPCs, 9 pedras cada) | 8 s | nenhum |
| teste_mundo | OK | 9 s | nenhum (veja a observação abaixo) |
| teste_tela | OK (captura em 4 turnos) | 6 s | nenhum |
| teste_tela_criatura | OK | 0 s | nenhum |
| teste_menu | OK | 1 s | nenhum |
| teste_efeitos (novo) | OK | 27 s | nenhum |
| galeria, galeria_cartas, galeria_evolucoes | OK | 1 s cada | nenhum |

Com janela (`misticos prints`) também deu "Tudo certo.". Procurei por erro, aviso, vazamento de memória e "orphan" nos logs de cada teste, e não apareceu nada.

**Observação:** no `teste_mundo`, a batalha automática terminou em **DERROTA no 1º turno**. O teste passa, porque só confere que a batalha abre e fecha, mas isso é um sintoma do problema de dificuldade da seção 5.

**Limites dos testes:** eles chamam funções internas e "apertam" botões por código. Não testam clique de verdade, redimensionar a janela, tela cheia, salvar e carregar a partir do menu, nem jogar por muito tempo.

---

## 3. Problemas conhecidos

### 3.1 Tela cinza ao entrar no jogo (reproduzido)
- **Onde:** ao entrar no mundo, tanto pelo "Continuar" quanto pelo "Novo jogo".
- **Como reproduzir:**
  1. Feche o jogo sem salvar no meio do primeiro diálogo.
  2. Abra de novo e clique em "Continuar".
  3. O primeiro quadro do mundo sai **cinza-escuro**: só a névoa e a silhueta de árvores, sem o personagem. Com o seu save real (cópia), o quadro 0 saiu assim, e o mundo só apareceu cerca de 210 ms depois.
- **Causa:**
  - A câmera só é calculada em `_process` (`jogo/scripts/ui/mundo.gd:640-655`). No primeiro desenho ela ainda está em (0,0), o canto do mapa, que está coberto pela névoa (o seu save tem `revelado` vazio).
  - Junto disso, a troca de cena trava de 80 a 210 ms montando o chão e os objetos.
  - Num PC mais lento, na primeira abertura (quando o Godot compila os shaders) ou com o editor aberto, esse cinza pode durar bem mais e parecer que o jogo travou.
- **Correção sugerida (pequena):**
  - calcular a câmera dentro de `_entrar_mapa`, antes do primeiro desenho;
  - cobrir a entrada com uma tela de transição curta (isso já é a Etapa 2 do plano).
- **Ressalva:** se a tela cinza que você viu dura vários segundos ou não passa nunca, é outro problema. Nesse caso, me diga em que momento acontece, se é pelo `misticos jogar` ou pelo editor, e se aparece algo no console.

### 3.2 O jogo não salva sozinho (grave para o jogador)
- **Onde:** `mundo.gd`. Só há `salvar()` ao dormir na cama (linha 849), ao viajar pelo Portão (linha 1487) e no botão Salvar.
- **Como reproduzir:** capture um Místico, feche a janela e abra de novo. A captura sumiu.
- **Causa:** não há salvamento automático depois da batalha, ao trocar de mapa nem ao fechar a janela (não existe tratamento de `NOTIFICATION_WM_CLOSE_REQUEST`).
- **Esforço:** pequeno.

### 3.3 A introdução de Ozne se repete
- **Onde:** `mundo.gd:78-81`.
- **Como reproduzir:** comece um jogo novo, passe a introdução sem clicar em Salvar, volte ao menu e clique em "Continuar". A introdução aparece de novo.
- **Causa:** `tutorial_visto` é marcado só na memória e nunca é gravado.
- **Evidência:** o seu save real está exatamente nesse estado: `tutorial_visto: false`, posição (-1, -1), nível 1.
- **Esforço:** pequeno. Some junto com a correção do 3.2.

### 3.4 A primeira batalha é perdida na maioria das vezes
- **Onde:** começo do jogo, na grama alta do Reino de Ozne.
- **Simulação:** 300 batalhas por inicial, jogador sempre usando o golpe mais forte e sem cartas.

  | Inicial | Vitórias |
  |---|---|
  | Pedra | 52% |
  | Floresta | 37% |
  | Fogo | 36% |
  | Água | 35% |
  | Pântano | 33% |
  | Vento | 30% |
  | Neve | 27% |

- **Causa provável:** o jogador começa com **1** Místico, mas a criatura selvagem é ajustada para um sistema "3 contra 1" (HP ×2,8 e ATK ×1,4 em `cartas.json`, "selvagem"). O próprio comentário do JSON fala de ~17% de derrota "com time aleatório" de 3.
- **Não mexi:** é balanceamento, e por regra só muda com o seu pedido.

### 3.5 Problemas menores encontrados nos prints
- **Picareta gigante no print de mineração:** uma linha marrom atravessa a praça. Só acontece porque o teste minera uma pedra longe. No jogo a mineração é sempre na pedra vizinha, mas o desenho (`mundo.gd:1670`) não normaliza a direção.
- **Fechar duplicado na Mochila:** "[Esc] fechar" dentro do painel e "Fechar [Esc]" fora.
- **Barra de mineração:** o texto "Minerando… (ande para parar)" fica por cima da barra.
- **Diálogo sobre o minimapa:** a caixa de diálogo cobre metade do minimapa.
- **Escolha do modo de teste da batalha:** os nomes das criaturas ficam por cima da arte. Só aparece no modo de teste (F6).
- **Inimigo desmaiado:** meio dissolvido, ele parece um defeito gráfico ("glitch") em vez de "enfraquecido".
- **Arquivos `.import`:** 523 aparecem como modificados no `git status`, mas a diferença é só de fim de linha (LF/CRLF), sem mudança de conteúdo. É ruído da troca para o Godot 4.8. Não entram em commit porque não há o que salvar.

---

## 4. Avaliação visual tela por tela

| Tela | Nota | Por quê |
|---|---|---|
| Menu principal | 6 | Limpo, o título dourado lê bem e o Brasalim é bonito. Mas é vazio: um céu escuro liso, botões pequenos no meio, nenhuma ilustração de fundo ou logo desenhado. Parece um placeholder bem-feito. |
| Criação do personagem | 7 | Retrato grande, expressão no retrato e tom de pele funcionando: bonito. Destoa o boneco "no mapa", minúsculo e com cara de outro jogo. |
| Escolha do Místico | 7 | Os cartões das 7 criaturas são o ponto alto, e o texto da campanha ajuda. O painel de baixo é um bloco de texto denso. |
| Reino de Ozne | 6 | Tem iluminação (halos dos postes), NPCs com sprites próprios e bons prédios grandes (academia, torre, templo). Mas há grandes áreas de grama lisa e uma praça que é um retângulo de pedra uniforme, as casas pequenas se repetem (azul, verde, vermelha), a névoa de guerra tem bordas quadradas pretas e duras, e os NPCs da academia ficam enfileirados como figurantes em volta do jogador. |
| As 7 capitais | 5 | A identidade de cada uma está nos tiles e objetos (canal de lava em Brasária, casas na árvore em Silvânia, palafitas em Brumávia, neve em Nevália), e as escolas no alto são lindas. Mas **as 7 têm a mesma planta**: escola no topo, a mesma praça com a mesma fonte azul e os mesmos bancos, as mesmas barracas, casas em fileira com espaçamento idêntico, o mesmo desenho de minimapa. As praças são grandes e vazias, e a de Maréolis, quase branca, perde contraste. Brasária tem só 3 modelos de casa (as outras têm 6). |
| Casa do jogador | 3 | Um cômodo pequeno no meio de uma tela preta: cerca de 15% da tela usada, poucos móveis, sem janela de luz nem aconchego. É a tela mais fraca do jogo. |
| Batalha | 7,5 | Os fundos pintados e a arte das criaturas são de nível profissional. A interface é genérica (retângulos arredondados lisos), o HP do inimigo não tem números, o registro translúcido fica sobre o cenário, os botões desabilitados quase somem e a barra de baixo é apertada. |
| Efeitos de batalha | 7 | Cada elemento é reconhecível, a carta voando ficou ótima e o selo de captura é bonito. Mas os pixels de 4 px das partículas sobre arte pintada em alta resolução criam um contraste de estilo, e o impacto às vezes vira um "bolo" quadriculado no primeiro instante. |
| Captura | 6 | A animação é boa. A janela de escolha do selo é uma caixa simples com 4 botões de texto, sem ícone do selo e sem a criatura. |
| Ficha da criatura | 6,5 | Completa e com o arco de PM bonito. Destoa: um cartão **branco** sobre degradê laranja, fora do tema roxo-escuro do resto. Texto pequeno e denso, com jargão ("Avaliação de IV · 20% · Fraco"). |
| Mochila | 5 | Funcional, mas com **ícones provisórios**: círculos com "F" para fragmentos e "S" para selos. Não mostra descrição nem tem botão de usar, e os itens ficam espremidos. |
| Loja | 5 | Uma lista correta e honesta, mas parece planilha: os selos usam o ícone "S" provisório e não há descrição do item, quantidade para comprar, venda nem vendedor. |
| HUD | 5 | Faz o trabalho, mas ainda não tem a cara "premium" pedida no briefing: o nível não tem emblema, os recursos são só texto ("Essência 0 · Selos 10"), os botões de baixo não têm ícone, o minimapa é pequeno e o painel de missão cobre parte do mapa. |
| Cartas (álbum e visual) | 8 | A melhor peça de interface: moldura dourada e roxa, ícone, raridade e custo claros. |
| Portão dos Reinos | 8 | As vistas 3D dos reinos dão vontade de viajar, e os reinos bloqueados mostram o nível. |

**Resumo visual:** a arte das criaturas, os retratos, as cartas e os fundos de batalha estão num nível alto. O mapa em pixel art está em nível médio, e a interface (HUD, mochila, loja, ficha) está em nível de protótipo. O maior choque de estilo é entre a arte pintada (criaturas e fundos) e a interface plana e genérica.

---

## 5. Jogabilidade

**O que é gostoso**
- A entrada na batalha pela grama alta, com a transição.
- Escolher uma carta antes do golpe dá uma decisão a cada turno.
- A captura mostra a chance de cada selo, o que é claro e justo.
- Ver a vista 3D do reino ao viajar.
- A evolução, com a ficha mostrando o que falta.

**O que é chato ou lento**
- Perder a primeira batalha em cerca de 2 de cada 3 vezes (seção 3.4) e "acordar em casa" logo no começo é o pior primeiro minuto possível.
- Mineração: a Pedra Branca pede 60 batidas parado para render 60 de Aço. Uma Poção custa 20 e um Selo de Ouro custa 120. Parece trabalho.
- Os reinos abrem nos níveis 16, 23, 31 e 40 de mago, e só há 22 espécies e 5 missões para preencher esse caminho. Vai haver muito "grind" sem novidade.
- **Não há som nem música.** Nenhum arquivo de áudio é carregado, e isso faz o jogo parecer muito mais vazio do que é.

**O que confunde**
- Jargão sem explicação: PM, IV, Essência, Fragmentos, Pó Arcano.
- O sistema é "3 contra 1", mas você começa com 1 Místico. A primeira missão manda capturar, mas o jogo não ensina como enfraquecer sem perder.
- Não fica claro que é preciso clicar em Salvar (e esquecer perde a captura).

**O que falta para prender o jogador**
- Uma vitória garantida no começo (o primeiro selvagem mais fraco, ou um tutorial guiado de batalha).
- Salvamento automático.
- Batalhas contra magos NPC.
- Interior das escolas e as provas.
- Mais espécies por região.
- Recompensas visíveis a cada 5 minutos.
- Som.

---

## 6. Desempenho

Medido na janela 1280x720, sem trava de 60 FPS, neste PC (AMD Radeon integrada, GL Compatibility). "Troca" é quanto o jogo trava ao entrar no mapa.

| Mapa | Troca | Parado | Andando | Pior quadro andando |
|---|---|---|---|---|
| Reino de Ozne | 94 ms | 3,5 ms (288 FPS) | 3,4 ms (298 FPS) | 6,1 ms |
| Casa | 14 ms | 0,7 ms (1487 FPS) | 0,7 ms | 1,4 ms |
| Brasária (fogo) | 78 ms | 3,2 ms (317 FPS) | 3,1 ms | 5,7 ms |
| Maréolis (água) | 86 ms | 2,6 ms (392 FPS) | 2,3 ms | 4,3 ms |
| Silvânia (floresta) | 83 ms | 2,9 ms (348 FPS) | 2,9 ms | 4,9 ms |
| Nevália (neve) | 83 ms | 3,0 ms (338 FPS) | 2,8 ms | 4,9 ms |
| Brumávia (pântano) | 83 ms | 3,0 ms (338 FPS) | 3,1 ms | 7,2 ms |
| Aerília (vento) | 83 ms | 2,9 ms (349 FPS) | 3,1 ms | 5,2 ms |
| Durmont (pedra) | 82 ms | 3,1 ms (327 FPS) | 3,0 ms | 5,5 ms |
| Batalha (efeitos completos) | n/a | 0,94 ms | durante golpes: 0,93 ms | n/a |

**Conclusão**
- Não há problema de FPS: tudo fica muito acima de 60.
- A única travada perceptível é a **troca de mapa** (80 a 210 ms com a cena inteira), que contribui para a "tela cinza" (3.1).
- Num PC fraco, os 3,5 ms do Reino de Ozne podem virar uns 15 ms; ainda passa, mas sem folga. O plano da Etapa 2 (desenhar só o que aparece e dividir o `mundo.gd`, que tem mais de 1700 linhas) continua valendo, mais pela organização do código do que pelo FPS.

---

## 7. Lista priorizada de revisão e aprimoramento

| # | O quê | Por quê | Esforço |
|---|---|---|---|
| 1 | Salvamento automático (depois da batalha, ao trocar de mapa, ao fechar a janela) e gravar `tutorial_visto` | Hoje dá para perder capturas e a introdução se repete | Pequeno |
| 2 | Câmera certa no primeiro quadro, mais uma tela de transição curta ao entrar no mapa | Elimina a tela cinza | Pequeno |
| 3 | Decidir a dificuldade do começo (selvagem ajustado para 1 Místico, ou o primeiro encontro mais fraco) | ~65% de derrota na primeira batalha. **Precisa da sua decisão** (é balanceamento) | Pequeno no código, decisão sua |
| 4 | Casa do jogador: ocupar a tela, mais móveis, luz e janela (Etapa 4 do plano) | É a tela mais fraca | Médio |
| 5 | Capitais com planta própria: praça, fonte e disposição diferentes por reino, menos fileiras e mais composição (Etapa 3) | As 7 parecem a mesma cidade pintada de outra cor | Grande |
| 6 | Ícones reais para selos e fragmentos; mochila com descrição e "usar"; loja com descrição | Os "F" e "S" provisórios saltam aos olhos | Pequeno (código) + arte (seção 8) |
| 7 | HUD premium: emblema de nível, ícones de recurso, botões com ícone, minimapa com moldura (briefing, seção 6) | A interface está abaixo da arte | Médio |
| 8 | Som: música por reino, batalha e efeitos de golpe e de interface | O jogo é mudo | Médio (mais os arquivos de áudio) |
| 9 | Ficha da criatura no tema escuro; explicar PM e IV com dica ao passar o mouse | Destoa e confunde | Pequeno |
| 10 | Batalha: número no HP do inimigo, botões desabilitados mais legíveis, desmaio do inimigo menos "glitch" | Polimento | Pequeno |
| 11 | Ritmo: mineração mais curta ou com recompensa extra; mais espécies e missões entre os níveis 1 e 16 | Grind | Médio (precisa de decisões suas e das fichas do Q3) |
| 12 | Dividir o `mundo.gd` e otimizar o desenho (Etapa 2) | Organização e PCs fracos | Médio |
| 13 | Pequenos: Fechar duplicado na mochila, texto sobre a barra de mineração, diálogo sobre o minimapa, direção da picareta | Acabamento | Pequeno |

---

## 8. Arte que falta gerar fora (Google Flow / ChatGPT)

O que já existe e está bom: as 22 criaturas, as 7 pinturas de fundo de batalha, as 8 vistas 3D, as cartas e os retratos e folhas dos personagens principais.

O que falta:
1. ícones de itens: Selos de Cobre, Prata e Ouro, Fragmento de espécie e Essência de Retorno;
2. os sprites de mapa da protagonista menina **adolescente** e **mestre** (existem só os de criança e formado; os do menino estão completos);
3. alguns retratos do menino: `formado_neutro` e, do `mestre`, `neutro`, `feliz`, `determinado` e `surpreso`;
4. NPCs comuns variados (hoje só há `aldeao_0`, `aldeao_1` e `aldeao_2`);
5. mais casas para Brasária (tem 3, as outras capitais têm 6);
6. móveis da casa (para a Etapa 4).

Os pedidos abaixo seguem o estilo dos pedidos que já funcionaram (`docs/arte/reinos-google-flow.md`).

### 8.1 Ícones de selo (fundo branco, 1:1, uma imagem por selo)
Arquivos: `selo_cobre.png`, `selo_prata.png`, `selo_ouro.png` → `misticos itens`.
```
A single game item icon on a plain pure white background: a round magic capture seal, like a thick coin-shaped amulet, with a four-pointed star engraved in the center and a ring of small runes around the rim, a tiny glowing gem in the middle. Material: polished COPPER (#C87533 with darker #8A4A1E shading) [for the silver version: SILVER #D8DDE6 with #8F96A3 shading; for the gold version: GOLD #F2C14E with #B07A1E shading and a soft warm glow]. Seen from the front, slightly tilted, centered, filling about 75% of the image. Art style: clean 2D fantasy game icon in a cartoon/anime style, bold uniform dark brown outline (#2B1D1A), flat cel shading with at most two shadow tones, light from the top left, no text, no letters, no background objects, no shadow on the ground.
```

### 8.2 Fragmento de espécie e Essência de Retorno (fundo branco, 1:1)
Arquivos: `fragmento.png`, `essencia_retorno.png` → `misticos itens`.
```
A single game item icon on a plain pure white background: a small jagged magic crystal shard, pale violet (#B58CFF) with lighter facets (#E6D8FF), a faint swirl of light trapped inside, centered, filling about 70% of the image. Art style: clean 2D fantasy game icon, cartoon/anime style, bold uniform dark brown outline (#2B1D1A), flat cel shading with two shadow tones, light from the top left, no text, no ground shadow.
```
```
A single game item icon on a plain pure white background: a small round glass vial with a golden stopper, filled with glowing warm golden liquid (#F2C14E) that swirls upward like a tiny flame, a little phoenix-feather charm tied to the neck with a red ribbon. Centered, filling about 70% of the image. Art style: clean 2D fantasy game icon, cartoon/anime style, bold uniform dark brown outline (#2B1D1A), flat cel shading with two shadow tones, light from the top left, no text, no ground shadow.
```

### 8.3 Protagonista menina: adolescente e mestre, sprite de mapa
Use o mesmo bloco "Protagonista menina: Adolescente" e "Protagonista menina: Adulto mestre" de `docs/arte/personagens-chatgpt.md`, na parte da **folha de caminhada 3x4** (fundo verde #00FF00). Arquivos: `protagonista_menina_adolescente.png` e `protagonista_menina_mestre.png` → `misticos folha`.

### 8.4 Moradores comuns (fundo verde #00FF00, folha 3x4, um pedido por personagem)
Faça 6: ferreira, alquimista idoso, guarda da cidade, criança, agricultor, comerciante viajante. Troque o trecho entre colchetes.
```
Sprite sheet for a 2D top-down fantasy RPG: one character, [a sturdy female blacksmith in her 40s, short red hair tied back, leather apron over a rust-colored shirt, thick gloves, a small hammer on her belt], drawn as a walking cycle in a grid of 3 columns by 4 rows: row 1 walking down (facing the viewer), row 2 walking left, row 3 walking right, row 4 walking up (back view); column 1 standing, columns 2 and 3 the two walking steps. All frames the same size, character centered in each cell, full body visible, feet on the same baseline. Chibi proportions (head about one third of the height), readable silhouette, colors consistent with a fantasy world of wizards. Plain flat pure green #00FF00 background, no ground, no shadow, no text. Art style: clean 2D anime/cartoon game art, bold uniform dark outline (#2B1D1A), flat cel shading with two shadow tones, light from the top left.
```

### 8.5 Casas de Brasária (fundo verde #00FF00, 1:1, 3 variações)
Arquivos: `casa_fogo_3.png`, `casa_fogo_4.png`, `casa_fogo_5.png` → `misticos sprite`.
```
A single small house for a 2D fantasy RPG map in a volcanic fire kingdom: dark basalt stone walls (#4A3A36), terracotta red tiled roof (#C4532E) [variation 2: a round forge house with a big chimney puffing smoke and an anvil by the door; variation 3: a two-story house with a wooden balcony and hanging warm orange lanterns], small windows glowing orange, a sturdy wooden door with iron studs, a little ember planter by the wall. Camera: classic top-down 2D RPG view from about 45 degrees, roof and front facade visible, straight horizontal base, door in the front touching the base, no isometric diamond angle. Centered, filling about 80% of the width, flat pure green #00FF00 background, no ground, no shadow, no text. Art style: clean 2D fantasy game art, cartoon/anime style, bold uniform dark brown outlines (#2B1D1A), flat cel shading with at most two shadow tones, light from the top left, large simple shapes readable as small pixel art.
```

### 8.6 Móveis da casa do jogador (fundo verde #00FF00, 1:1, um por pedido)
Itens: cama com dossel, baú com runas, estante de livros com poções, lareira acesa, mesa de estudo com mapa e vela, tapete redondo com círculo mágico, vaso com planta luminosa, janela com luz do sol. Arquivos: `movel_<nome>.png` → `misticos sprite`.
```
A single piece of furniture for a cozy 2D fantasy RPG house interior: [a stone fireplace with a crackling warm fire, a small cauldron hook, two candles and a sleeping cat-shaped cushion on the mantel]. Camera: classic top-down 2D RPG view from about 45 degrees, front side visible, straight horizontal base, no isometric diamond angle. Warm wood (#8C6A4A) and stone (#9A8F84) palette with violet and gold magical accents (#7B45D6, #F2C14E). Centered, filling about 80% of the image, flat pure green #00FF00 background, no floor, no shadow, no text. Art style: clean 2D fantasy game art, cartoon/anime style, bold uniform dark brown outlines (#2B1D1A), flat cel shading with two shadow tones, light from the top left.
```

### 8.7 Fora do Flow: som
Música (tema do menu, cidade, batalha, cada reino) e efeitos (golpe por elemento, clique, captura). O Flow não faz isso. Fontes possíveis: uma ferramenta de música por IA, ou bancos livres com licença CC0. Me diga qual você prefere antes.
