# Interiores: escolas, ginásios, raids, lojas e prédios especiais (Fase I)

Pedido do dono: "trabalhar o interior da escola e o que falta, deixar os interiores aparentes e irados, e
interiores de outras estruturas também: ginásios de batalha, raids, interior de ginásios e algo assim".

Arte: os pedidos para o Google Flow estão em `docs/arte/interiores-flow.md` (página com botão de copiar em
`docs/arte/interiores-flow.html`), gerados por `ferramentas/gerar_interiores_doc.py`.

## 1. Como está hoje

- Só existe um interior: a casa do jogador (`data/mapas/casa_jogador.json`, 14x9 tiles, cama, baú, mesa).
- Os prédios das 7 capitais e da cidade de Ozne são fachadas; a Arena de Ozne abre o duelo com a Treinadora
  Vela direto, sem sala.
- As escolas estão no alto de cada capital, mas não têm porta que leve a lugar nenhum. O ROADMAP marca
  "⬜ Interior das escolas, aulas e prova de cada reino".

## 2. Como montar um interior (motor)

Um interior é um mapa como os outros (`exterior: false`), com 3 camadas:

1. **Casca**: uma imagem pintada da sala vazia (chão, paredes, janelas, peças presas na parede), vinda do Flow
   e convertida para pixel art no tamanho exato da grade: `misticos cenario sala <img> <id> <largura> <altura>` →
   `jogo/arte/interiores/<id>.png` com `largura*16 x altura*16` pixels, paleta reduzida (comando já pronto).
2. **Grade de colisão** no JSON do mapa: as linhas da parede do fundo (3 ou 4, informadas em cada pedido),
   as bordas laterais e as peças fixas ficam bloqueadas; a porta de saída fica no meio da borda de baixo.
   Gerar os JSON por um script (`ferramentas/gerar_interiores.py`), nunca à mão.
3. **Móveis**: sprites separados (folhas 3x3 de fundo verde convertidas por `misticos cenario moveis <img> <grupo>
   <9 nomes>` → `obj_int_<grupo>_<nome>.png`, todos da folha na mesma escala; comando já pronto), ordenados por Y como as árvores e casas do mundo: o jogador
   passa atrás da estante e na frente da mesa. Cada móvel pode ser **interativo** (abre uma tela, uma
   conversa ou uma aula).

Tamanhos: **26x15** cabe numa tela (1248x720 em escala 3, sem rolar) e serve para salas comuns;
**40x22** rola a câmera e serve para salões (saguão, pátio de duelos, ginásio, museu, santuário).

Vida dentro das salas: luz das janelas e tochas como sprites de brilho que pulsam devagar, poeira e
partículas do elemento no ar (fagulha no Fogo, bolha na Água, folha na Floresta, floco na Neve, vaga-lume no
Pântano, pena no Vento, pó dourado na Pedra), alunos andando entre pontos fixos, professor com respiração.

Enquanto a arte do Flow não chega: casca provisória feita por código (chão xadrez na cor do reino + parede
com faixa) e móveis provisórios com a silhueta e a cor do tema, para o jogo já funcionar.

## 3. As estruturas

### 3.1 Escola de cada reino (7 escolas, a mais importante)

Plantas iguais nos 7 reinos, tema diferente (materiais, cores, peças e partículas do elemento).
Professor de cada escola: Brann (Fogo), Maré (Água), Silvo (Floresta), Hela (Neve), Lodo (Pântano),
Brisa (Vento), Dorn (Pedra); a Diretora Ilvara aparece no saguão da Academia Arcana do reino inicial.

| Sala | Tamanho | Para que serve |
|---|---|---|
| Saguão | 40x22 | Entrada; estátua da criatura guardiã do elemento; **quadro de missões da escola** (3 por reino, renovam) |
| Sala de aula | 26x15 | **Aulas**: 3 por reino, curtas, cada uma ensina uma mecânica com um desafio (ex.: Fogo ensina queimadura; Água, cura em turnos). Ao passar: XP de mago e uma carta do elemento |
| Biblioteca | 26x15 (mesma casca da sala) | Livros com a história do reino e do mundo (leitura curta); **Pergaminhos de golpe** do elemento à venda por Aço Negro |
| Laboratório | 26x15 (mesma casca) | **Alquimia**: transforma ingredientes dos arbustos em poções, reviver e frutas de captura (receitas simples, 2–3 ingredientes) |
| Pátio de duelos | 40x22 | **Duelos com alunos** (Darian, Lina, Tobi e alunos do reino), ranking da escola, batalha estratégica 3x3 |
| Gabinete do professor | 26x15 (mesma casca) | **Prova do reino**: duelo de chefe com o professor; ao vencer, Insígnia do reino (abre o próximo reino na campanha) e a carta suprema do elemento |
| Dormitório | 26x15 (mesma casca) | Cama que cura e salva, como a da casa |

### 3.2 Ginásio de batalha de cada reino (Liga do Reino)

- Salão do ginásio 40x22 com arena no meio, arquibancada e o trono do campeão.
- **Liga do Reino**: 5 duelos seguidos sem curar entre eles, contra magos NPC que simulam jogadores
  (time e deck montados como um jogador do mesmo nível faria; usar `data/adversarios.json`). O último é o
  **Campeão do Reino**. Recompensas: Aço Negro, moeda rara, título no Diário e uma estrela no ranking.
- Usa os modos de batalha (`data/modos_batalha.json`): cada ginásio tem uma regra da casa (ex.: Fogo
  começa com clima de calor; Vento, todos agem 1 vez a mais na 1ª rodada).
- Disponível depois da prova da escola do mesmo reino. Revanche semanal com times mais fortes.

### 3.3 Santuário das Fendas (raids)

Liga com a etapa H6. Salão 40x22 em cada capital:
- **Mapa rúnico** no chão mostra as fendas ativas dos 7 reinos (estrelas e tempo restante); interagir abre a
  lista e leva até a fenda.
- **Sala dos aprendizes**: treinar e emprestar Místicos aos aprendizes (H5).
- **Portal**: entra direto numa raid aberta usando um Pergaminho de Fenda.
- **Mural das lendárias**: cada lendária derrotada ganha uma silhueta acesa no mural.

### 3.4 Lojas (uma de cada na cidade de Ozne; nas capitais, as que fizerem sentido para o reino)

| Loja | Vende / faz |
|---|---|
| Mercado | Selos de captura, poções, reviver |
| Ferreiro | Picaretas melhores, troca de minério por Aço Negro |
| Alquimista | Frutas de captura (Jabuticaba Rúnica, Pitanga Dourada, Cajá Gêmeo), poções; também faz as receitas do laboratório |
| Casa das Cartas | Envelopes de cartas, **mesa de montar deck** e álbum de cartas |
| Loja de Móveis | Móveis e decoração da casa (Etapa 4 do plano: baratos e muito caros com bônus) |
| Joalheria das Pedras | Pedras de evolução por elemento e a pedra universal |

### 3.5 Prédios especiais

| Prédio | Para que serve |
|---|---|
| Santuário de Cura | Cura todo o time de graça, salva o jogo |
| Creche dos Místicos | Deixar macho e fêmea da mesma espécie para gerar ovo (liga com H2); chocar ovos andando |
| Museu das Lendas | Mostra o progresso: um pedestal ganha estátua a cada lendária capturada, vitrine dos Cintilantes, troféus da Liga, marcos do Bestiário (liga com a Fase C) |
| Observatório | Previsão: qual reino terá fendas, clima e a "noite cintilante" da semana (chance maior de Cintilante) |
| Taverna da Guilda | Missões diárias, rumores (dicas de onde achar espécies raras), mesa de cartas para duelos rápidos |
| Mina profunda | Interior da pedreira em andares: quanto mais fundo, pedras melhores (azul, vermelha, amarela) e mais escuro (lanterna ilumina em volta do jogador) |
| Covil da Ordem do Eclipse | Masmorra de campanha com salas, soldados e a Comandante Vesper |
| Torre de Ozne | A batalha final (H8), na plataforma do topo da torre |

## 3.6 Artes que já chegaram

- Móveis comuns das escolas (27, em `jogo/arte/mapa/obj_int_escola_{1,2,3}_*.png`):
  - escola_1: carteira, cadeira, mesa_professor, estante, estante_baixa, quadro, globo, planta, banco
  - escola_2: mesa_alquimia, caldeirao, prateleira_pocoes, barris, varal_ervas, cristal, beliche, armario, tapete
  - escola_3: quadro_missoes, trofeus, esfera_armilar, livros, atril, poste_lampiao, boneco_treino, varinhas, mural

- Móveis do tema Fogo (`obj_int_fogo_*`): braseiro, estatua_dragao, fonte_lava, bigorna, estandarte, lanterna,
  cesto_cristais, cadeira_vermelha, candelabro (convertidos com `--tile=165`, porque essa folha veio desenhada maior).
- Móveis do tema Água (`obj_int_agua_*`, `--tile=165`): fonte, aquario, vaso_coral, poltrona_concha, lampada_cristal,
  jarro, estante_barco, ancora, barril_chuva.
- Móveis do tema Floresta (`obj_int_floresta_*`, `--tile=165`): abajur_cogumelo, tronco_assento, vaso_flores, casa_passaro,
  estatua_coruja, muda_vaso, arco_cipo, cesta_frutas, pedra_musgo.
- Móveis do tema Neve (`obj_int_neve_*`, `--tile=165`): estatua_coruja, barril, poltrona_pele, braseiro_azul,
  lampada_cristal, treno, estante_gelo, boneco_neve, bau_gelo.
- Móveis do tema Pântano (`obj_int_pantano_*`, `--tile=165`): pedra_nenufar, caldeirao_verde, estatua_sapo, cadeira_raiz,
  jarro_enguias, lanterna_corda, banco_barco, cesta_cogumelos, planta_carnivora.
- Móveis do tema Pedra (`obj_int_pedra_*`, `--tile=165`): cristal_ambar, vagonete, estatua_golem, mesa_pedra,
  suporte_picaretas, lampiao, tabua_runas, cadeira_pedra, bau_gemas.
- Cascas prontas em `jogo/arte/interiores/`: Fogo (saguao, sala, patio, arena), Água (saguao, sala, patio),
  Floresta (saguao, sala, patio, arena), Neve (saguao, patio, arena) e Pântano (saguao, patio, arena) Vento (saguao, sala, patio, arena)
  e Pedra (saguao, sala, patio, arena). Faltam: ginásio da Água, salas de aula da Neve e do Pântano, móveis do Vento. Nelas a parede do fundo ocupa ~4 tiles (saguão, pátio, arena) e
  ~3 tiles (sala); escadas, lareira, estátua, trono e canais de água são parte da casca e precisam de colisão no JSON.
- Outros prédios: cascas `int_fendas` (40x22), `int_mercado` e `int_ferreiro` (26x15), e os móveis
  `obj_int_fendas_*` (pedestal_selo, boneco_treino, bau_dourado, atril_runas, braseiro_cristal, banco, estandarte_estrela,
  suporte_selos, mesa_mapa), `obj_int_mercado_*` (balcao_balanca, prateleira_selos, barril_pocoes, caixa_frutas, vitrine,
  placa_suspensa, saco_sementes, cofre, cesta_penas) e `obj_int_ferreiro_*` (bigorna, barril_agua, suporte_picaretas,
  pedra_amolar, caixa_aco_negro, bancada, carrinho_forja, armadura, bau_lingotes).
- Mais prédios (cascas `int_<id>` e móveis `obj_int_<id>_*`, 9 por folha, `--tile=165`):
  - alquimista (26x15): alambique, caldeirao, cesta_frutas, estante_pocoes, mesa_ervas, jarro_olho, comoda_gavetas, suporte_frascos, tapete_runas
  - cartas (26x15): balcao_caixa, vitrine_cartas, mesa_jogo, bau_envelopes, album_atril, poltrona, embaralhador, trofeu_carta, abajur
  - moveis (26x15, loja com 4 cantos de parede de mostruário): cama_dossel, poltrona, candelabro, estante_livros, aquario, estante_trofeus, rolos_tapete, relogio, tela_lareira
  - joalheria (26x15): vitrine_gemas, balanca, pedestal_cristal, bancada_lupa, cofre, arvore_cristal, almofada_gema, expositor_aneis, bau_pedras
  - cura (26x15): leito, armario_remedios, vaso_penas, pia_bencao, almofada_meditacao, fonte_cristal, canteiro_ervas, mesa_curandeiro, estante_bandagens
  - creche (26x15): chocadeira, ninho, bola, cocho, caminha, regua_altura, estante_frascos, cadeira_balanco, bau_brinquedos
  - museu (40x22): pedestal, vitrine_fossil, quadro_dragao, trofeu, cordao, redoma_miniatura, atril_livro, banco, ovo_lendario
  - observatorio (26x15): telescopio, esfera_armilar, mesa_astrolabio, mesa_cartas_celestes, bola_cristal, banqueta, relogio_lunar, estante_mapas, bussola_cristal
  - taverna (26x15): mesa_redonda, banquinho, balcao, barril_torneira, mesa_jogo, quadro_missoes, alaude, lampiao_pendente, caixote_suprimentos
  - mina (40x22, `--tile=115`): minerio_branco, minerio_verde, minerio_azul, minerio_vermelho, minerio_amarelo, vagonete, poste_lanterna, arco_galeria, entulho
  - eclipse (40x22, `--tile=115`): altar, cristal_sombrio, jaula, mesa_planos, suporte_cajados, estandarte_eclipse, caixa_selos, poste_correntes, trono_sombrio
  - torre_ozne (40x22, `--tile=115`): grimorio_flutuante, coluna_quebrada, suporte_cetro, estrela_cristal, trono_ozne, ampulheta, pedestal_livro_selado, braseiro_violeta, anel_runas
- Folhas de móveis: o conversor junta todas as partes de uma casa da grade (um cristal flutuando sobre o pedestal sai inteiro).
- As cascas reduzem as cores pelo método octree (`misticos cenario sala`), que preserva cristais e runas pequenos;
  `--cores=0` mantém todas as cores.
- Prévia montada (sala do Fogo com carteiras, mesa do professor e braseiros; saguão do Fogo):
  `docs/briefings/interiores-previa.png`.

## 4. Ordem de trabalho (Fase I)

Fazer uma etapa por vez e parar no fim de cada uma para o dono ver.

1. **I1 Motor e Escola do Fogo**: comando `misticos sala`, `ferramentas/gerar_interiores.py`, porta da escola no
   mapa do reino, as 7 salas da escola do Fogo (cascas provisórias se a arte não chegou), professor Brann,
   alunos, 3 aulas, prova do reino e Insígnia. Testes e prints de cada sala.
2. **I2 As outras 6 escolas**: mesma planta, tema de cada reino, professores e aulas de cada elemento.
3. **I3 Ginásios e Liga do Reino** (7 ginásios, magos NPC por reino).
4. **I4 Santuário das Fendas** (depois da H5 e H6).
5. **I5 Lojas**: mercado, ferreiro, alquimista, casa das cartas, loja de móveis, joalheria.
6. **I6 Especiais**: santuário de cura, creche, museu, observatório, taverna.
7. **I7 Mina profunda**.
8. **I8 Covil do Eclipse e Torre de Ozne** (junto com a campanha e a H8).

## 5. Regras

- Tudo em português; nada de propriedade intelectual de terceiros (nada de "ginásio com insígnias" copiado de
  outro jogo: aqui são Insígnias do Reino ganhas na prova da escola, e a Liga é dos magos do reino).
- Não mudar regras de combate nem balanceamento além do pedido; recompensas novas com valores pequenos e
  anotados no ROADMAP.
- Save: campos novos sempre com valor padrão (`insignias: []`, `aulas_feitas: {}`, `liga: {}`, `museu: {}`).
- Nada de botão falso: prédio sem interior pronto mostra "Em breve" na porta.
- Pixel art nítida em 1280x720; móveis ordenados por Y; colisão conferida andando por todas as salas no teste.
- No fim de cada etapa: `misticos testes`, `misticos prints`, conferir as prints, atualizar o ROADMAP, commit e push.

## 6. Prompt para colar no Claude do PC

```
Leia docs/briefings/interiores.md e execute a Fase I, começando pela I1 (motor de interiores e Escola do Fogo
completa). As artes chegam aos poucos em jogo/arte/interiores/ e jogo/arte/mapa/obj_int_*; o que ainda não
tiver arte usa casca e móveis provisórios feitos por código. Siga as regras do CLAUDE.md. Ao fim de cada etapa:
misticos testes, misticos prints, confira as prints de cada sala, atualize docs/ROADMAP.md, commit e push, e me
diga o que fez e o que falta antes de seguir para a próxima.
```

### Artes novas (14/12): o que estava provisório
- Cascas: `int_neve_sala`, `int_pantano_sala`, `int_agua_arena` (substituem as provisórias), `int_academia_saguao` e `int_biblioteca_arcana` (40x22; abrem os prédios "em breve" da Cidade de Ozne).
- Móveis: `obj_int_vento_*` (sino_vento, leque_pena, pipa, almofada_nuvem, cata_vento, telescopio, harpa_vento, gaiola, lanterna_papel) e `obj_int_arcana_*` (mesa_leitura, poltrona, estante_rodas, escada, globo, atril_livro, pilha_tomos, lampada_cristal, vitrine_pergaminho).
- Ícones em `arte/itens/`: selo_cobre, selo_prata, selo_ouro, pedra_elemento, troca_habilidade, carta_aleatoria, carta_suprema, trevo_dourado, pergaminho_fenda, jabuticaba_runica, pitanga_dourada, caja_gemeo (o desenho das frutas por código pode sair).
- Mapa: `obj_fenda_raid.png` (4x4 tiles, fenda com pedras e o selo no chão) para trocar o desenho por código de `_desenhar_fendas` no `mundo.gd`.
- Falta ligar no código: trocar as cascas provisórias no `gerar_interiores.py`, usar os móveis do Vento, ~~abrir a Academia Arcana e a Biblioteca Arcana (com os móveis arcana)~~ (feito em 22/12) e trocar a fenda.

