# Místicos — contexto para o Claude Code

Leia isto antes de qualquer tarefa. O pacote completo do projeto (história, decisões,
arquitetura, pipeline de arte e backlog) está em [docs/PACOTE_COMPLETO.md](docs/PACOTE_COMPLETO.md).

## O projeto
- RPG 2D de mundo aberto em **Godot 4.8 (GDScript)**: aprendiz de mago órfão, escolas de
  magia, captura de criaturas (**Místicos**), batalha por turnos 3 contra 1 com **cartas de mago**,
  mineração de **Aço Negro**, 7 reinos elementais. Uso pessoal do dono do projeto.
- **Idioma:** tudo em português do Brasil (código, comentários, textos, commits, respostas).
- **Nome:** "Místicos" é provisório. O repositório chama yugi-mon, mas o jogo **não** usa esse nome.

## Regras que não mudam
1. **Nada de propriedade intelectual de terceiros**: sem nomes, criaturas, golpes, sprites, músicas,
   mapas ou visual de Pokémon, Yu-Gi-Oh ou qualquer jogo existente. Tudo é original.
2. Não remover funcionalidades, não mudar regras de combate nem balanceamento sem pedido.
3. Não quebrar o formato do save (`user://save.json`); campos novos sempre com valor padrão.
4. Não criar botões ou interações falsas: se ainda não existe, o texto diz "Em breve".
5. Pixel art nítida (filtro *nearest*), resolução de referência **1280x720**, tile 16 px desenhado em escala 3 (48 px).
6. **Nenhuma criatura ou personagem novo entra no jogo sem o dono aprovar a arte antes** (pedido de 23/12). Não desenhe criatura por código:
   mande o prompt, espere a arte dele e mostre antes de cadastrar. Espécie com `"arte_pendente": true` não sai em lugar nenhum; quem já tem uma continua com ela.
7. Antes de dizer que terminou: rodar os testes e olhar os prints (veja abaixo).

## Comandos (Windows cmd, na raiz do projeto)
```
misticos verificar          confere Python, Pillow e Godot
misticos jogar              abre o jogo            misticos editor     abre o editor
misticos testes             todos os testes sem janela (rápido)
misticos testes teste_reinos   só um teste
misticos prints             testes com janela: salva telas em jogo/prints/
misticos importar           reimporta artes novas no Godot
misticos mapas              regera os mapas (Reino de Ozne, casa em 5 níveis e móveis, 7 capitais) e o chão pintado (precisa de numpy e scipy)
misticos sala               regera os interiores (escolas, ginásios, lojas, mina, covil) e mobilia as salas
misticos web                exporta a versão do navegador em builds/web (pintura comprimida; tem de ficar abaixo de 100 MB)
misticos pixelart           regera a pixel art original e o chão dos reinos
misticos sons               regera efeitos e gritos (jogo/audio/sfx e vozes)
misticos musicas            recompõe as músicas (jogo/audio/musica; precisa de numpy e ffmpeg)
misticos docs               regera os pedidos de arte e a página do Google Flow
misticos cenario|personagem|sprite|folha|itens|moldura|ui <args>   ferramentas de arte
```
Fora do Windows: `python ferramentas/misticos.py <comando>`. O Godot é achado pela variável
`GODOT`, pelo PATH ou na pasta `godot/` da raiz (no Windows use o `*_console.exe`).
Python: `python -m pip install -r ferramentas/requirements.txt` (só Pillow).

## Plano de trabalho atual
O plano de aprimoramento em etapas está em [docs/briefings/aprimoramento-completo.md](docs/briefings/aprimoramento-completo.md).
A ORDEM manda no [plano mestre](docs/briefings/plano-mestre.md) (fases A a G).
O comando `/aprimorar` (ou `/aprimorar 2` para uma etapa específica) executa a próxima etapa.
Criaturas, golpes, lendárias, raids e aprendizes: pacote completo em [docs/briefings/PROMPT_COMPLETO_CRIATURAS.md](docs/briefings/PROMPT_COMPLETO_CRIATURAS.md) (Fase H).
Interiores (escolas, ginásios, santuário das fendas, lojas, prédios especiais): [docs/briefings/interiores.md](docs/briefings/interiores.md) (Fase I).
Exploração, totens, captura rápida, XP de coleção, expedição e tela de coleção: [docs/briefings/exploracao-e-colecao.md](docs/briefings/exploracao-e-colecao.md) (Fase K, depois de ligar as artes novas de 14/12).
Mais variedade por reino, tipo Metal (autômatos) e Mapa de Rastreio: [docs/briefings/variedade-metal-rastreio.md](docs/briefings/variedade-metal-rastreio.md) (Fase L, depois da K).
Reinos com traçado próprio, mais casas e NPCs, casa do jogador em 5 níveis, baús e coleção em sombra: [docs/briefings/reinos-vivos-e-casa.md](docs/briefings/reinos-vivos-e-casa.md) (Fase M, depois da L).
Seiva Arcana, Árvore Arcana (talentos do mago), Espíritos e Bênção da Forja: [docs/briefings/essencia-talentos-espiritos.md](docs/briefings/essencia-talentos-espiritos.md) (Fase N, depois dos trajes).
Eventos com data, conquistas e títulos, sons e música, ofícios da casa (cozinha, forja, jardim), móveis 2 e celular: [docs/briefings/eventos-conquistas-sons.md](docs/briefings/eventos-conquistas-sons.md) (Fase O, depois da N e da mina).
Mural da Oficina (árvore de desbloqueios: picaretas por raridade, ferramentas, captura, casa, móveis, ofícios): [docs/briefings/oficina-desbloqueios.md](docs/briefings/oficina-desbloqueios.md) (Fase P, depois da O).
Online (ginásios, loja, montarias, passe): [docs/briefings/online-loja-passe.md](docs/briefings/online-loja-passe.md). **Servidor, passe e loja de skins são só plano até o dono dizer "vamos com o online".**
Ginásios de rua (Torres): regras em `core/ginasios.gd` + `data/ginasios.json`, posições em `data/torres.json` (gerado por `ferramentas/posicionar_torres.py`; mudou mapa, rode de novo), arte em `ferramentas/gerar_torres.py` (oito arquiteturas em camadas: corpo, coração, pano e luz) animada por `ui/torre_viva.gd` (mapa e telas; mudou NY/PX/PY num, mude no outro), PM de criatura rival nunca aparece no mapa, só dentro da torre (em cima de cada guardiã, com o coração do ânimo), na luta e na captura; por dentro a torre é a arena de `ui/arena_ginasio.gd` (camadas de `ferramentas/gerar_arena_ginasio.py`, tingidas na cor da Ordem), luta em tempo real em `core/batalha_ginasio.gd` + `ui/tela_batalha_ginasio.gd`, mundo em `ui/ginasios_ui.gd`. As raids nascem em cima das torres: casulo por `casulo_s`, depois o chefe (`Raids.aberta`). Quem lista criaturas livres precisa olhar `Ginasios.defendendo` (ou `Jogador.onde_esta`). Teste: `teste_ginasios`.
Montarias (compradas com Lumes): `core/montarias.gd` + `data/montarias.json`, desenho em `ui/montarias_ui.gd`, arte em `ferramentas/gerar_montarias.py` (vassoura e tapete) e `gerar_montarias_vivas.py` (Cervo e Guará: folhas de 10 quadros, 4 parado e 6 correndo, de lado, de frente e de costas). O mago também monta nas próprias criaturas (`misticos` no mesmo JSON: `sela` diz quem leva e onde ele senta; id `m:<uid>`); criatura grande de 4 patas nova precisa entrar em `sela`, e o companheiro some enquanto ela leva o mago. O print `montar_criaturas` mostra todas. A Vassoura Cometa é o troféu do jogo: 9.000 Lumes e as provas de `exige` (`Montarias.provas`); não barateie sem o dono pedir. Quem flutua usa `Mapa.passavel_voando()`; todo caminho do mago passa `Montarias.flutua(jogador, mapa)` para `Mapa.caminho()`. Teste: `teste_montarias`.
Nível máximo das criaturas: 50; 55 nas linhas que terminam em super rara (`epica` nos dados), lendária ou mítica (`progressao.json` → `nivel_max_super`). Pergunte sempre a `Progressao.nivel_max_de(especie)`, e o multiplicador do nível é `Mistico.fator(especie, nivel)`: elas crescem menos do 40 em diante e chegam ao mesmo teto de PM (lendária até 4.450, mítica de 4.600 a 4.800) só no 55. Selvagem, raid e ginásio entregam no máximo nível 50. Teste: `teste_veterano`.
Preços em Aço Negro: a medida é a hora de mina na pedra amarela (~20 mil; uma noite de Vigília dá ~160 mil). Preço novo entra no gerador (`gerar_oficina.py`, `gerar_casa.py`, `gerar_moveis.py`, `gerar_decoracao.py`, `gerar_trajes_doc.py`, lojas em `gerar_interiores*.py` e `gerar_mapa*.py`) e a revenda nunca pode passar da metade. Teste: `teste_economia`.
Nomes na tela (24/12; os ids do save não mudaram): Gema Arcana = `essencia_arcana`, Seiva Arcana = `essencia_mistica`, Pena de Retorno = `reviver`, Lasca de Minério = `fragmento_minerio`. Quantidade com nome: `Rotina.conta(n, nome)`. Pedras de elemento não existem mais (`Mercado.trocar_pedras` converte o save antigo).
Lojas: regras em `core/mercado.gd` (ofertas, máximo, relíquia do dia, Estante do dia), tela única `ui/tela_mercado.gd` por `mundo.abrir_balcao()`. Tocar num preço ou desenho de item abre `ui/ficha_item.gd` em qualquer tela (`_toque_em_moeda` no mundo; para um desenho próprio, `set_meta("ficha_item", id)`). No topo do mapa só Aço, Selos e Time. Teste: `teste_mercado`.
Duelo entre jogadores (O1): `core/duelo_pvp.gd`, só o motor, sem tela nem botão até o dono dizer "vamos com o online". Estado novo em `Batalha`/`BatalhaEstrategica` que pertence a um lado precisa entrar em `DueloPvp._virar()`; sorteio de luta só por `rng` (nunca `randf()`); mudou regra, suba `VERSAO`. Prova: `teste_duelo_pvp` e `ferramentas/prova_duelo`.
Voltar sempre (V1 a V4): `core/hora_especie.gd` (quarta 18h às 21h, 2º sábado e 1 convite por semana; números em `data/semana.json`), `core/desafio_mes.gd` + `data/desafio_mes.json` (12 andares sorteados pela data; regra nova = 1 linha no JSON com `entra`, `liga`, `clima` ou `modo`, e o `modo` vale para os dois lados), `core/maestria.gd` + `data/maestria.json` (linha de criatura nova precisa das 3 páginas do diário; nunca dá força) e a fenda de treino de `core/raids.gd` (níveis 18 a 29, uma por semana, não some se perder).
Ritmo de volta: `core/descanso.gd` (dia fora = XP em dobro em 10 lutas, até 30; toda luta que paga XP chama `Descanso.usar(j)` antes de `Colecao.dar_xp_*`), `core/hora_ativa.gd` (+50% de Aço na mina à mão e na grama, 1 h por dia) e `Vigilia.rende()` (100% até 4 h, 60% até 8 h, 30% depois). Golpe certeiro: `mundo.golpe_certeiro()`; o sorteio da barra usa `rng_visual`, nunca `rng`. Teste: `teste_voltar`.
Um sistema novo por vez (C6): `data/passos.json` + `core/passos.gd` + `ui/passos_ui.gd` (aviso à esquerda no mapa). Sistema novo que abre por nível ganha um passo (frase, tarefa de menos de 1 minuto, prêmio) num nível só dele; `Passos.aberto()` mantém aberto o que o save antigo já usava. Teste: `teste_passos`.
Telas de criaturas são duas, com abas em `ui/abas_criaturas.gd`: Criaturas (Time, Todas, Prontas) e Bestiário (Espécies, Rastreio). Função nova de criatura entra numa aba, não numa sétima tela.
Provas do Mural da Oficina (`PROVAS` em `gerar_oficina.py`): o que é bom pede feitos no jogo, não só Aço; a conta é a de `Conquistas.valor`. O Mural cobra só Aço Negro (24/12); a Seiva Arcana é da Árvore Arcana (37.380 para encher) e do nível 40 em diante das criaturas, e vem de luta e captura (`talentos.json` → `essencia`, `Talentos.premiar_batalha`), e a Vigília rende só 1/4 dela. Teste sobre outra coisa liga `Oficina.sem_provas`. Teste: `teste_desafio`.
Espíritos: repetido vira cópia guardada (`copias` no save) e a Fusão (`Espiritos.fundir`, receita em `espiritos.json` → `fusao`, tela `ui/tela_fusao.gd`) junta 4 do mesmo grau para tentar um acima, com Promessa (garantia) e 1 de volta na falha. Quem dá espírito: `Espiritos.achar(j, fonte, rng)` pela tabela `ganhos`, ou o prêmio `espirito_<raridade>` em `Rotina.dar`. Mexeu nas chances, mantenha a conta de um lendário por fusão em 5 a 7 semanas a 1-2 h por dia. Relíquias seguem a mesma ideia (`Reliquias.fundir`, `reliquias.json` → `ganhos` e `fusao`, tela `ui/tela_fusao_reliquias.gd`, prêmio `reliquia_<raridade>`): só as soltas entram, e as fortalecidas só à mão; a Forja da casa continua sendo o caminho certo e pago (3 viram 1). Espírito e relíquia da mesma atividade saem numa linha só: `Espiritos.achados`. Criatura não tem fusão (pedido do dono: descartar já dá fragmentos). Troca de equipado: `podem_sair` e `trocar`. Baús Espirituais e ícones: `ferramentas/gerar_baus_espirituais.py`, abertura em `ui/abertura_bau.gd`. Testes: `teste_fusao`, `teste_espiritos`, `teste_baus`.
Criaturas vivas na batalha e arena 2.5D: [docs/briefings/animacao-batalha.md](docs/briefings/animacao-batalha.md) (Fase J).
Nas duas batalhas: `Batalha.previsao()` diz o dano que o golpe vai causar (mudou a conta em `_aplicar_golpe` ou `_golpe_em`? mude a previsão junto; `teste_combate` compara os dois em todos os golpes), `acao_automatica()` é o botão Auto da batalha comum, `BotaoGolpe`, `FichaBatalha` e `PainelResumo` são as peças de tela em comum. A velocidade ×1 a ×3 fica no `Config`. Nas raids a arena é outra (`raid_chefe` em `_pos_f`, `_esc_f` e `_pe`): mudou posição ou tamanho, rode `teste_arena_raid`, que mede quem tapa quem.
Ataques automáticos nos duelos e raids (ligados por padrão, `Config.batalha_automatica`): `acao_do_plano()` usa o golpe do plano de cada criatura (`Mistico.plano`; vazio = alterna os golpes) em `alvo_de_frente()`; no duelo o mago rival segue a mesma regra (`rival_pelo_plano`), senão a vitória cai de ~50% para ~30% (chefe de raid e Ozne ficam de fora). A escolha é o `PainelPlano`; aprendizes agem sozinhos e não aparecem nele.
Ordem combinada com o dono: terminar a Fase H, depois a Fase J (2.5D aprovado), depois a Fase I.

## Mapa do código
| Onde | O quê |
|---|---|
| `jogo/data/*.json` | Conteúdo editável: espécies e golpes, elementos, cartas, itens, mineração, progressão, missões, reinos |
| `jogo/data/mapas/*.json` | Mapas em grade de caracteres (legenda dentro de cada JSON). **Gerados** por `ferramentas/gerar_mapa*.py`: edite o gerador, não o JSON |
| `jogo/scripts/core/` | Regras sem tela: `atributos` (pontos da Ficha do Mago), `conquistas` (dados em `data/conquistas.json`), `sequencia` (vitórias seguidas), `tesouros` (Baús do Tesouro, `data/tesouros.json`), `rotina` (presente do dia, trilha e desafios), `festas` (festas com data, `data/eventos.json`: neve, árvore, missões, Fichas; `MISTICOS_FESTA=0` desliga), `eventos` (Semana dos Reinos: tipo do dia, evento do fim de semana, Torneio e Pregoeiro, `data/semana.json`; nos testes vem desligada: `Eventos.desligado = false` e `Eventos.t_teste`), `ovos` (ovos e Incubadoras Rúnicas, `data/ovos.json`), `creche` (casal bota ovo e o filhote herda IV, `data/creche.json`; tela `tela_creche`), `guilda` (Salão da Guilda: Procurados, serviços, postos e Brasões, `data/guilda.json`; no mundo é `guilda_ui`, a tela é `tela_guilda`; criatura ocupada: pergunte a `Jogador.onde_esta`), `falas` (conversa dos moradores: história, reações e balões, `data/conversas.json`; os balões na rua são `falas_ui`), `cronica` (a história em capítulos e as histórias dos moradores, `data/cronica.json`; no mundo é `cronica_ui`, o fim de capítulo é `pagina_cronica` e o Livro de Missões [J] é `tela_missoes`), `academia` (aulas da Diretora Ilvara e enigma do dia na Biblioteca Arcana, `data/academia.json`), `curiosidades` (frase de cada móvel das salas ao apertar E, `data/curiosidades.json`), `avaliacao` (IV: PM máximo, nota de duelo, prontas para evoluir), `runas` (ligas dos duelos contra magos: 1.000, 2.000 e sem limite de PM, `data/runas.json`; a tela `tela_guia_iv` explica por que 0/15/15 rende mais com limite), `moveis_vivos` (móveis com função: lareira, banho, piano, Mesa de Duelo, Relógio Arcano; a tela é `moveis_ui`), `decoracao` (piso, papel de parede e tinta, `data/decoracao.json`; telas `tela_decoracao` e `tela_tinta`; o Modo Foto é `modo_foto`), `oficios` + `cozinha` + `forja` + `jardim` (Ofícios da casa, `data/oficios.json`; a tela é `tela_oficios`, com os mini-jogos `mini_panela` e `mini_martelo`), `lugares` (prédios da cidade: nome, serventia e porta, `data/lugares.json`; a tela é `tela_cidade`, tecla Tab), `batalha`, `mistico`, `progressao`, `campanha`, `missoes`, `mineracao`, `jogador` (save), `inventario`, `mapa`, `dados` (autoload), `config` (opções em `user://config.cfg`, fora do save) |
| `jogo/scripts/ui/` | Telas: `menu`, `mundo` (exploração, HUD, diálogos, viagem), `tela_batalha`, `efeitos_batalha` (partículas e efeitos por elemento), `tela_opcoes`, `tela_criatura`, `carta_visual`, `tema` (cores e componentes), `som` (efeitos, gritos, música e vinhetas), `controle_toque` (joystick e botão Agir no celular; tamanho da interface e qualidade ficam em `config`), `pele` (tom de pele), `retratos` (rosto e corpo de quem fala, com expressões parecidas e o boneco do mapa como reserva), `apresentacao_duelo` (abertura dos duelos contra magos; falas em `data/falas_duelo.json`) |
| `jogo/arte/` | `criaturas/` 512 px, `personagens/` folhas e retratos, `mapa/` tiles e sprites 16 px, `batalha/` fundos, `reinos/` vistas 3D, `cartas/`, `itens/` |
| `jogo/tests/` | Testes automáticos (cada um imprime `... OK` no fim) e galerias de prints |
| `ferramentas/` | Python: geradores de mapa e pixel art, conversores de arte, documentos de pedidos de arte |
| `docs/` | GDD, roadmap, questionários, pedidos de arte, briefings |

## Convenções
- Mapas: letra da grade → tile/objeto. Prédios são regiões de letras iguais com a porta na
  linha de baixo; o sprite fica alinhado pela base e cresce para cima (ordenado por Y).
  Por reino, o JSON traz `tema`, `casas`, `sprites`, `predios`, `bloqueia`, `sobre_agua`, `no_chao`, `chegada`.
- Chão pintado: `arte/mapa/chao/<mapa>.png` sai da grade por `gerar_chao_pintado.py`. Se a grade mudar sem repintar, o jogo volta
  sozinho aos tiles (compara o md5 em `chao/indice.json`) e o `teste_cidade` acusa. Mapa mudou = rodar `misticos mapas` inteiro.
- Quintais (`quintais_mapa.py`, letras `([{]}<>/')`) entram por último nos geradores e nunca fecham rota, porta ou caminho.
- Prédio grande nítido: `<nome>_hd.png` tem o triplo do detalhe e `<nome>.png` (1/3) define o espaço que ocupa. Para desenhar um
  prédio novo, use as peças de `gerar_predios_ozne.py` (parede, telhas, janela, porta, coluna, estandarte...).
  Já feitos com elas: `gerar_praca_ozne.py` (fonte, estátuas, barracas, postes), `gerar_natureza.py` (árvores, minérios, cercas,
  portão), `gerar_casas_ozne.py` (vila e os 5 níveis da casa do jogador), `gerar_quintais.py` e `gerar_pecas_mina.py`. Depois de mudar arte de fora, rode `gerar_neve_festa.py`.
- Personagens do mapa: folha de 192x384 (3 colunas x 4 linhas, quadro de 64x96), desenhada no mesmo tamanho das antigas de 96x192.
  `misticos personagem mapa` já gera assim. Gorro, tiara e pena por cima de uma folha: `por_cima()` em `processar_personagem.py`.
  Folha com uma pose só por direção (3 colunas iguais): `python3 ferramentas/dar_passos.py <id>` cria os dois passos.
- Salas: `gerar_interiores.py` põe os móveis com função e `mobiliar_salas.py` enche o resto com as peças do tema, sem fechar caminho. Móvel novo
  (quadro na parede do fundo: `na_parede`) precisa de uma frase em `data/curiosidades.json` (o `teste_salas` acusa) e de entrar em `TIPO` ou `TEMA`.
- Mural da Oficina: nó novo sem sistema entra em `EM_BREVE` do `gerar_oficina.py`; hoje nenhum está lá, e o `teste_desbloqueios` acusa "em breve" nos dados. Item de tempo novo entra em `Colecao.INCENSOS` e em `totens.json` → `efeitos`.
- Tela nova do mundo: cabe em 1280x720 com o save cheio (deck de 25 cartas, dinheiro de sete dígitos). Entre com ela no `teste_telas_cabem`, que abre todas e acusa o que passa da borda e item sem ícone.
- Desenho: textura usada em `_draw` vem de `_textura()` ou de uma variável do nó; `load()` local vira quadrado branco.
- Arte nova: o dono gera no Google Flow/ChatGPT com fundo verde `#00FF00` (cenário e personagens)
  ou branco (criaturas e itens); a ferramenta certa converte e salva no lugar certo; depois `misticos importar`.
- Moradores: nome, história e pedido de cada um ficam em `data/conversas.json` (`gente`); mudou um nome, rode `misticos mapas`. Condição nova nas
  reações entra em `Falas.fatos`. Boneco repetido na mesma cidade: `python3 ferramentas/variar_moradores.py` cria outra roupa (`_v1`, `_v2`...).
- História: `data/cronica.json` é escrito à mão. Cada passo tem `tipo` (falar, pistas, perseguir, duelo, fazer, entregar, enigma) e os lugares são `@tipo de prédio`,
  `#Zona`, `p7` (morador 7 do reino) ou `n:Nome`. O `teste_cronica` joga todas do começo ao fim e acusa pessoa, prédio, item ou rosto que não existe. Agente novo do Eclipse:
  `gerar_agentes_eclipse.py`; objeto de pista: `gerar_pistas_cronica.py`. Id de história junto com missões leva o prefixo `cron:` (`mundo.missao_seguida`, `ir_para_missao`).
- Diálogos: `"{expressão}Nome: \"fala\""`; a expressão escolhe o retrato em `arte/personagens/<id>_<expressão>.png` (se não existir, `Retratos.PARECIDAS`).
- Duelo novo contra mago: passe `rival` à `TelaEstrategica` (`AcoesInterior.rival_do_duelo`) e o prêmio de verdade em `premio`. Time, estilo e deck de cada mago ficam em
  `data/rivais.json` (`gerar_rivais.py`; regras em `core/rivais.gd`, que também guarda o placar), o prêmio passa por `core/premio_duelo.gd` e as frases do "Por que perdi" por `core/licao_duelo.gd`.
- Circuito dos Magos: `core/circuito.gd` + `data/circuito.json` (divisões, prêmios, temporada de 5 semanas), telas `circuito_ui`/`tela_circuito`, emblemas em `gerar_circuito.py`. O `teste_circuito` simula os estilos e acusa um que ganhe ou perca demais.
- Regras dos duelos (24/12): nível fixo do rival em `BatalhaEstrategica.NIVEIS_RIVAL` e `FORCA_RIVAL`, 3 cartas na mão, 2 cópias por carta, `Runas.problemas` (times com limite), "No ponto", Vela e Darian na rua (`ui/rua_ui.gd`). O `teste_duelos` mede a taxa de vitória por nível: mexeu em golpe, carta ou time de rival, rode.
- Selo em movimento: `ui/selo_voador.gd` (arco, curva, impacto, feixe, quique, balanço, fuga), usado por `tela_captura.gd` e pela captura rápida de `tela_batalha.gd`. Só visual: o resultado vem de `core/captura.gd`.
- Selos de captura: a lista é `Captura.SELOS` (cobre, prata, ouro, diamante) e a cor é `Captura.COR_SELO`; nunca escreva a lista à mão. O Selo de Diamante (24/12) não se vende por Aço: vem de totens (nível 30), raids, Lumes, rush de 20 torres e baús. `Captura.selo_sugerido` só o escolhe sozinho contra lendária. Ícone: `gerar_selo_diamante.py`.
- Bolsa de Criaturas (24/12): `core/bolsa.gd` + `data/bolsa.json` (limite, ampliar com Lumes ou nós `bolsa_criaturas_*` da Oficina, `fracas`, `descartar`), tela `tela_descarte.gd`. Criatura nunca se perde por falta de lugar: a bolsa cheia só trava a captura comum. Tudo que passar a usar criaturas pelo uid dentro de `Jogador.mundo` já fica protegido do descarte. `JanelaSim.pedir` é a pergunta de sim ou não de qualquer tela. Guardiã chamada de volta: `Ginasios.recolher` paga as horas. Teste: `teste_bolsa`.
- Baú da casa (24/12): `tela_bau_casa.gd`, arte em `gerar_bau_casa.py`. A capacidade é em **lugares** (um item por lugar, pilha sem limite). `Casa.quanto_tem`/`Casa.gastar` somam mochila e baú: use nos ofícios. Teste: `teste_casa`.
- Luta de ginásio (24/12): a guardiã bate sem parar, quase no ritmo do jogador, e o golpe carregado dela **não tem aviso nenhum na tela** (pedido do dono): só a animação de se encolher e saltar (`preparo`). Dificuldade medida em `teste_ginasios` (`_dificuldade`): uma criatura sozinha não passa das três; o time de seis passa e desviar pesa. Mexeu nos números de `batalha`? Rode o teste.
- Nível 40 até o máximo (24/12): só vitórias com a criatura em campo (`marcas_batalha`), sem Pó, Aço ou Essência: 5 no 40, +2 por nível (`veterano` em `data/progressao.json`). Teste: `teste_veterano`.
- Magos andarilhos (24/12): `core/andarilhos.gd` (regras) e `ui/andarilhos_ui.gd` (mapa). Vestem os trajes do jogador, nunca arte nova. A torre do jogador tem 20 min de paz; defender dá mais 20 min (`paz_defesa_m`) e conta como ataque segurado. Teste: `teste_andarilhos`.
- Liga com limite de PM: a luta e a apresentação mostram o PM (`Mistico.teto_pm > 0`), não o nível. Prêmio de raid sai no painel `ui/premio_raid.gd`, que compara o inventário antes e depois.
- Meta da semana: `core/meta_semana.gd` + `data/meta_semana.json`, aba da Rotina. Meta nova precisa de um contador em `MetaSemana.contador` e, se depende de nível, de um `antes`.
- Item novo: explique em `data/guia_itens.json` (o que é, para que serve, onde usar, como conseguir). A Mochila (`ui/tela_mochila.gd`) é a única tela de itens e o `teste_mochila` acusa item sem explicação.
- `COMECO_SIMPLES` em `mundo.gd` (abertura curta e barra simples até a 1ª captura) foi aprovada em 24/12 e está ligada.
- Míticas (24/12): raridade `mitica`, acima da lendária: Forjarca, Invictor, Infinarco, Heptárion, Grimórix, Zenitar, Cumulux, Nevéter e Luamar. Quem é mítica sai de `ferramentas/marcar_miticas.py` (rode depois de `cadastrar_especies.py` ou `cadastrar_metal.py`). "É lendária ou acima?" = `Dados.LENDARIAS`; tabela nova por raridade precisa da chave `mitica`.
  Só vêm na Fenda Mítica (`raids.json` → `mitica`, `Raids.mitica_de`): uma por semana, do nível 40, segue o mago de reino em reino e fica até ele vencer; se ela escapa da captura, a chance cresce na próxima. Heptárion só depois de Ozne; Grimórix só da batalha final (`mult_mitica` em `final.json` guarda o peso antigo da luta). Teste: `teste_miticas`.
- Lendárias novas com arte aprovada: `ferramentas/cadastrar_lendarias_flow.py` (ficha e diário), golpe exclusivo em `golpes_expansao.py → LENDARIOS_L5`, depois `gerar_golpes.py`, `gerar_sons.py vozes <id>` e o efeito em `anim_golpes.gd`.
- Tipo Fantasma (24/12, "uma das fortes do jogo"): vence Água, Floresta, Vento e Metal; só Fogo e Elétrico o vencem; golpe de Pedra faz metade. 6 golpes em `gerar_golpes.py` → `FANTASMA`, arena `arte/batalha/fantasma.png` (`gerar_fundo_fantasma.py`).
- Criatura com `"so_saga": true` só se ganha na história dela: fica fora da grama, dos ovos e das raids. Arte aprovada que ainda espera resposta do dono fica em `docs/arte/aguardando/`, nunca em `jogo/arte`.
- Sagas (24/12, pedido do dono: "emocionantes, nunca chatas, sempre ajudando"): `data/sagas.json` (escrito à mão, mesmo formato da Crônica, tipo `saga`) + `core/sagas.gd`; no mapa é `cronica_ui`, a preparação do chefe é `tela_chefe_saga`, a chegada é `chegada_saga` e o livro é a aba Sagas de `tela_missoes`. Passos próprios: `corrida` (tempo sai do caminho a pé e cresce a cada tentativa), `chefe` (fases em `Batalha.fases`, sem captura; cada derrota tira 10% da vida dele) e `juntos` (andar, vencer, ginásio, nível ou evoluir com ela). Todo passo tem `dica`. O `teste_sagas` joga as sete e mede a vitória: time certo entre 55% e 97%, time qualquer até 60%. Mexeu num chefe? Rode.
- Companheira que anda com o mago (`Jogador.companheiro_uid`) acha fragmentos da própria família: `Companheiro.andar`, casas por fragmento em `progressao.json` → `companheira_passos`. Não conta na Vigília.
- Desenho de lendária e mítica nova (pedido do dono em 24/12): ser místico, raro e original, que **não pareça um animal comum** nem um animal enfeitado, com corpos variados. É **criatura, nunca parecida com gente** (corpo, rosto, mãos ou roupa); inspiração nos dragões do jogo, mas não só neles. Lendária pode evoluir (pedido de 24/12): forma pequena que pede centenas de fragmentos, ganhos com Doce Universal e andando como companheira. Prompts em `ferramentas/gerar_lendarias_novas_doc.py`.
- Lendárias na grama (24/12): `Campanha.sortear_lendaria`, do nível 30 em diante, 1 em ~110 encontros, qualquer uma, em qualquer reino (não na Vigília); números em `progressao.json` → `encontros`.
  Na captura elas ficam (`Captura.fica`): sem tentativas contadas, risco de fugir pelo selo e pela fruta (o 1º arremesso nunca espanta e acertar com curva corta o risco pela metade), e cada falha aumenta a chance conforme o selo (`captura.json` → `lendaria`). Escolhido entre quatro regras em `ferramentas/medir_captura_lendaria.py`; mexeu, rode. A curva vale em toda captura: ×1,4 e mira maior (`curva`). Raid não muda.
  IV mínimo 8 e cintilante 1 em 40 nelas; nas outras espécies, 1 em 100 (`progressao.json` → `cintilante`).
- Testes usam um save próprio (`Jogador.caminho_save`), nunca o save real.
- Commits pequenos, em português, explicando o porquê.
- Ritmo dos ginásios (24/12, pedido do dono): `Ginasios._passo` roda a cada 10 min reais em TODAS as torres conhecidas, também com o jogo fechado (`npc.chance_ataque`, `segurar`). Guardiã que cai volta com `lumes_ao_voltar` (tempo e ataques segurados), vira notícia `queda` e entra no `historico`. Rush do dia (`rush.marcos`) e trocas de Lumes (`loja.itens`, aba Trocas de `tela_montarias.gd`) ficam em `data/ginasios.json`. O teste `teste_ginasios` imprime quanto tempo ela aguenta e quanto traz: confira ao mexer nos números.
- Captura no ginásio: `Captura.na_torre` + `torre` em `data/captura.json` (8 tentativas, chance sobe a cada falha, Selo de Prata ou Ouro do jogador, fruta e tentativas por Lumes). Quem testa telas com torres do jogador põe `npc.chance_ataque = 0.0`, senão a guardiã pode cair no meio da foto.
