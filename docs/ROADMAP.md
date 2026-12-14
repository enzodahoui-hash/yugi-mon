# Roteiro de desenvolvimento

Legenda: ✅ pronto · 🔨 em andamento · ⬜ a fazer

## Fase 0: fundação
- ✅ Documento de design (docs/GDD.md)
- ✅ Questionários 1 a 4 (Q1 respondido; Q2, Q3 e Q4 aguardando respostas)
- ✅ Projeto Godot criado (hoje na versão 4.8), com dados em JSON e regras separadas das telas
- ✅ Testes automáticos (regras de batalha, sistemas, tela)

## Fase 1: núcleo jogável (regras)
- ✅ Tabela de tipos circular com 7 elementos e duplo elemento (×4 / ×0,25)
- ✅ Batalha 3 contra 1: ordem sorteada, golpes, troca, mana, cartas sorteadas e descarte
- ✅ Cartas: fortalecer, enfraquecer, cura, reforço, fusão elemental, aprisionamento
- ✅ Captura com selos (Cobre, Prata e Ouro), 3 tentativas e fuga
- ✅ Mineração: 5 pedras, batidas, Aço Negro fixo por batida, drops, recarga
- ✅ Progressão: XP, nível, fortalecer (Pó Arcano + fragmentos), evolução por espécie
- ✅ Classes do mago, atributos, pontos por nível
- ✅ Ordem da campanha pelo elemento inicial (nêmesis por último)
- ✅ Encontros conforme a Percepção, lendárias só depois do nível 50
- ✅ Save e load (inventário, estábulo, diário)
- ⬜ Efeitos de status (aguardando Q2-18)
- ⬜ Batalha contra magos NPC (3 contra 3, com cartas do inimigo)
- ⬜ Filhotes no estábulo (herança de IV)
- ✅ Missões (motor de objetivos e recompensas)

## Fase 2: telas
- ✅ Tela de batalha (cenário muda conforme o elemento do selvagem, arte final das criaturas)
- ✅ Tela de detalhes da criatura (GDD 12.2): arco de nível, PM, IV, Fortalecer, Evoluir, companheiro, estatísticas
- 🔨 Estábulo e coleção (tela da criatura pronta; faltam filtros por elemento, PM e IV)
- ⬜ Montagem de deck e álbum de cartas
- 🔨 Bestiário (tela com todas as espécies pronta na H1; faltam marcos e dicas da Fase C)
- 🔨 Diário do Mago (estatísticas básicas na mesa da casa)
- ✅ Menu principal, novo jogo, escolha da criatura inicial

## Fase 3: mundo
- ✅ Mapa do primeiro reino (100x70, pixel art própria), movimento por clique e WASD
- ✅ Encontros na grama alta (espécies por região)
- ✅ Pedras de mineração no mapa, com animação de picareta
- ✅ Arbustos de coleta
- ✅ Névoa de guerra (a cidade começa revelada) e minimapa
- ✅ Cidade de Ozne: guilda, biblioteca, torre, santuário (cura), arena, mercado (loja), praça, NPCs e Ozne
- ✅ Casa do jogador (interior: cama salva e cura, baú abre o estábulo, mesa abre o diário)
- ✅ Salvamento automático (fim de batalha, troca de mapa, fechar a janela e a cada 2 min explorando; aviso "salvando…"; grava tutorial_visto)
- ✅ Sem tela cinza ao entrar num mapa (câmera calculada antes do primeiro desenho + fade de entrada)
- ✅ Ajustes do relatório 3.5: picareta normalizada, um só "Fechar" na mochila, texto da mineração dentro do painel, diálogo sem cobrir o minimapa, inimigo enfraquecido escurecido e tombado
- ✅ Primeira batalha guiada: dicas de carta, golpe e captura; o jogador age primeiro, não perde e a captura é garantida (só nesta batalha)

## Fase 4: conteúdo
- 🔨 Criaturas reais: 7 linhas iniciais com 2 evoluções + Fumarel (faltam fichas do Q3 para as próximas)
- ✅ Arte final das 22 criaturas atuais (7 linhas iniciais completas + Fumarel)
- ✅ 7 capitais de reino jogáveis (72x60): escola no alto, praça com fonte e mercado, 20 casas do reino, objetos, canais/lago/pedreira, 4 áreas selvagens, pedras que melhoram com a campanha (ferramentas/gerar_mapas_reinos.py)
- ✅ Portão dos Reinos: viagem na ordem da campanha, abertura por nível de mago, tela de chegada com a vista 3D
- ⬜ Interior das escolas, aulas e prova de cada reino
- ⬜ Guardiões e a Ordem do Eclipse
- ⬜ Campanha completa e confronto com Ozne

## Fase 5: polimento e plataformas
- ⬜ Sons e música
- ⬜ Exportação para PC
- ⬜ Versão para celular (controles de toque e interface maior)
- ⬜ Multiplayer (futuro, com servidor)

## Plano de aprimoramento completo ([briefing](briefings/aprimoramento-completo.md))
- ✅ Etapa 1: efeitos visuais nas batalhas (golpe com partículas por elemento, super/pouco efetivo, carta voando, círculo rúnico, dissolução, selo com estrelas, fundo vivo, tela de Opções com efeitos completo/reduzido em `user://config.cfg`; teste `teste_efeitos`)
- ⬜ Etapa 2: universo otimizado
- ⬜ Etapa 3: prédios e cidades mais bonitos, vida no mundo
- ⬜ Etapa 4: casa do jogador aprimorada e decoração
- ⬜ Etapa 5: pronto para expandir (COMO_EXPANDIR e misticos validar)

## Plano mestre ([briefing](briefings/plano-mestre.md)) — manda na ordem
- ✅ Fase A: confiança (salvamento automático, tela cinza, pequenos bugs, começo do jogo)
- ✅ Fase B: efeitos de batalha 2.0 (texturas macias em `ferramentas/gerar_efeitos.py`, golpe em 3 camadas, rastro de luz, pausa de impacto, tremor pelo dano, recuo, golpe especial com tela escura, zoom e aura; HP do inimigo com números, trilha branca de dano, ícone do elemento nos golpes, PM no time, registro colorido, círculo rúnico no chão, selos com ícone)
- ✅ Fase B2: mineração (animação de minerar, pedra azul na 1ª capital, pedreira decorada) e cartas: 7 cartas de elemento (queimadura, maré, escudo, vento, congelar, dreno, veneno), combos (mesmo elemento ×1,5 e corrente arcana) e 7 golpes supremos (1 por batalha, animação de tela inteira). Supremos vêm de drops raríssimos de pedra; chefes, professores e baús quando existirem (Fase C).
- 🟡 Golpes (pedido consolidado, Parte 1): 94 golpes em 4 faixas com 8 tipos de animação, mecânicas novas, 21 supremos, aprendizado por nível, Cristal de Reaprendizado e Pergaminhos ✅; falta: prints de todos os tipos por elemento e ficha "Golpes" com print
- 🟡 Batalha estratégica 3 contra 3 (docs/briefings/batalha-estrategica.md), em 6 partes:
  - ✅ Parte 1: arena com grade 3x3 por lado (frente/meio/trás), formação arrastando antes da luta, ordem pela velocidade dos 6 (barra de retratos), golpe + alvo com dano e efetividade sobre cada inimigo, corpo a corpo só alcança a frente, mover gasta a vez, faixa VS e "Rodada x/15", botão ×1/×2. Entrada: Arena de Ozne (duelo com a Treinadora Vela)
  - ✅ Parte 2: 28 sinergias de elementos (data/sinergias.json) mostradas na formação e no topo; ataque combinado no mesmo alvo vira combo (+25%, faixa com as duas cores)
  - ✅ Parte 3: Medidor de Sinergia (0–100) dos dois lados; 84 Convergências montadas por camadas (data/convergencias.json, gerado por ferramentas/gerar_convergencias.py) com 12 assinaturas; 7 climas por 3 rodadas com partículas e cor do fundo. Hoje sai ~0,34 Convergência por batalha (ritmo a rever na parte 5)
  - ✅ Parte 4: as 12 Convergências assinatura com animação própria (scripts/ui/assinaturas.gd): sol que nasce e desaba, onda gigante, troncos ancestrais, rochedos do céu, furacão, cristais de gelo, poço de lodo, nevasca com lanças, chão rachando, meteoros, raios no vapor e flores de gelo; prints em prints/assinatura_*.png
  - ✅ Parte 5: cartas na batalha estratégica (botão redondo, alvo escolhido, não gasta a vez, 1 por rodada); magos adversários em data/adversarios.json com baralho e mana próprios, usando a mesma IA (golpes, combos, cartas, Convergência); modo mago com escala_dano 0,7. Duelo com a Treinadora Vela (300 batalhas, jogador automático): 54,7% → 56,3% de vitória, 4,2 → 5,2 rodadas, 0,45 → 0,84 Convergência por batalha. Professores entram na Fase C
  - ⬜ Parte 6: os 6 modos
- 🟡 Fase H: criaturas, golpes, lendárias, raids e aprendizes ([prompt completo](briefings/PROMPT_COMPLETO_CRIATURAS.md))
  - ✅ H1 Cadastro: as 116 espécies das fichas (`docs/arte/novas-especies.json` e `dragoes-novos.json`) em `data/especies.json` por `ferramentas/cadastrar_especies.py` (138 no total): evolução (linhas de 3 formas no nv 16/32, de 2 formas no nv 24), classe (36 dragões, 13 lutadores, 4 insetos), sexo (`so_macho`/`unico`), descrição e status pelas regras do dono (final de 2 formas = final de 3 formas; insetos acima de uma 1ª forma e longe dos fortes; dragões finais iguais entre si; Invictor com o maior ATK; Heptárion a mais forte; Grimórix ~10% acima das lendárias, único, sem troca nem filhote). `aprende` gerado pelo `gerar_golpes.py` com os golpes que já existem (dragões e Heptárion aceitam Pergaminho de qualquer elemento). Fauna, insetos e lendárias nas zonas do reino do seu elemento (lendárias só no nível 50+); dragões raros em qualquer área (3% dos encontros); lutadores no time da Arena; o supremo nunca na natureza. Placeholder com "?" (silhueta da forma anterior) para quem ainda não tem arte: hoje nenhuma (as 6 artes que faltavam já chegaram); o placeholder continua para espécies futuras. Bestiário novo (tecla K): todas as espécies, filtro por elemento e classe, ficha com status e linha evolutiva. Convergência usa o 1º elemento não neutro. Teste `teste_especies`; prints `prints/bestiario_*.png` e `galeria.png`. 300 batalhas antes → depois do cadastro: Vela 56,3% → 54,7%; IA x IA 46,3% → 49,7%; selvagem (deck básico / cartas fortes / golpes variados) 76,3/80,7/80,3% → 80,0/85,0/76,0%
  - ✅ H2 Sexo e Cintilantes: campo `sexo` no Místico (padrão "macho" no save; 50% fêmea ao capturar/nascer; linha do morcego só macho; dragões, lendárias e o supremo com versão única, sem ♂/♀), arte `<id>_femea.png` quando existe, ♂/♀ na batalha, na ficha e na troca. Cintilantes: `cintilante`/`cor_giro` no save (padrão false/0), chance 1/400 por encontro até 1/200 com Percepção (`progressao.json` → `cintilante`), giro de cor 0,12–0,88 por indivíduo com `shaders/cintilante.gdshader` (contorno, brancos e olhos intactos; o mesmo giro dentro de `shaders/dissolver.gdshader` na batalha), estrelinhas douradas contínuas e girando na entrada, "Um Místico Cintilante apareceu!", ★ dourada no nome, cor mantida ao evoluir, regra de filhote (1/100 com pai Cintilante, função pronta para quando os filhotes existirem), contadores "Cintilantes vistos/capturados" no Diário e no Bestiário. Só visual: 300 batalhas iguais às da H1 (Vela 54,7%, IA x IA 49,7%). Teste `teste_cintilantes`; prints `cintilantes_cores`, `cintilante_batalha*`, `cintilante_ficha`
  - 🟡 PROVISÓRIO: lutadores na natureza como encontro raro (1 em 40) nas áreas de pedra e terra (todo o reino de pedra e as zonas com Pedreira, Encosta, Desfiladeiro, Planalto, Penhasco, Ruínas ou Dunas no nome; `progressao.json` → `chance_lutador`, `lutador_mapas`, `lutador_zonas_com`). **Mover para as escolas quando elas existirem** (zerar `chance_lutador`)
  - ✅ H3 Golpes: 223 golpes (eram 94). `ferramentas/golpes_expansao.py` (chamado por `gerar_golpes.py`) lê `docs/briefings/golpes-expansao.json` e `golpes-lendarios.json`, converte cada efeito em mecânica e só ACRESCENTA ao catálogo e ao `aprende` (os 4 ids que já existiam — Sopro Gélido, Zero Absoluto, Sanguessuga, Mergulho Celeste — ficaram como estavam). 46 gerais (6 por elemento + 4 neutros, pela linha do elemento principal), 24 de classe (dragões aprendem os 7 Sopros; lutadores com embalo +10% por golpe seguido; insetos sem evolução), 49 assinaturas (forma final, no nível da evolução; sem evolução, nv 30; exclusivas, recarga 2), 13 golpes de lendária + Página Final do Grimórix (já vêm equipados, exclusivos, recarga 3 com contador no botão, sem Pergaminho). 18 estados novos em `batalha.gd` com nome, cor e ícone (`golpes.json` → `estados`, painel da batalha e bolinhas sobre as criaturas na estratégica) e as interações (Encharcado + Neve/choque, Enraizado + Chão de Lava, veneno + Lodo Eterno, Carga elétrica). Mecânicas novas: área, cura do time, barreira, reflexo, revide, proteger, troca rápida, clima por golpe, melhor elemento, golpes de vários elementos, reviver 1 vez, voltar ao turno anterior, cartas grátis no turno. Golpe de apoio tem aura; assinaturas mostram o nome; cada lendária tem um motivo próprio (`ui/anim_golpes.gd`, só com efeitos completos). Se nenhum golpe pode ser usado (recarga, medo, Golpe Final), sai uma Investida de improviso. A simulação selvagem agora usa semente fixa (repetível). 300 batalhas antes → depois: Vela 54,7% → 56,0%; IA x IA 49,7% → 48,3%; selvagem 83,3/85,3/75,7% → 81,0/83,0/74,0% (todas abaixo de 5 pontos, sem ajuste de poder). Teste `teste_golpes_expansao`; prints `golpes_estados_batalha`, `golpe_lendario_garra`, `golpes_estados_estrategica`
  - 🟡 H3 pendente: o "não pode ser atingido" do Mergulho Celeste e o "não acerta quem voa" do Terremoto usam aproximações (o Mergulho antigo foi mantido; Terremoto não acerta quem tem elemento Vento)
  - 📌 Quando a Fase J marcar as criaturas com `"anim": "voa"`, trocar a regra do Terremoto (`nao_acerta_voadores` em `batalha.gd` → `_golpe_em`) e do Mergulho Celeste para usar esse campo em vez do elemento Vento
  - ✅ H4 Combos de espécie e de classe (batalha estratégica): 21 golpes em dupla gerados em `golpes.json` (`duplas` + golpes `dupla_*`, exclusivos, sem Pergaminho): as 18 duplas de espécie (qualquer forma da linha; Revoada Dracônica = Heptárion + qualquer dragão) e Sopro Duplo (os dois dragões sopram no melhor elemento), Montaria de Guerra (quem golpeia é o lutador) e Enxame Duplo. Botão "Dupla" no painel da vez (a de maior poder, quando o parceiro está de pé): custa 50 do medidor (os acertos da dupla não o enchem de volta), gasta a ação dos dois (se o parceiro já agiu, ele descansa na próxima vez) e cada forma acima da 1ª soma +10% ao poder. Animação: os dois brilham, linha de energia entre eles e faixa "EM DUPLA!". A IA usa a dupla quando rende mais que dois golpes e não guarda o medidor cheio para a Convergência. Passivas anunciadas no começo: Laço de Família (macho e fêmea da mesma espécie: próximo golpe +25% e cura 10%), Mestre e Aprendiz (forma menor +30% com a maior de pé), Combo de Arena (2 lutadores: embalo +15% até +60%). 300 batalhas H3 → H4: Vela 56,0% → 56,3%; IA x IA 48,3% → 48,3%; selvagem igual (duplas só na estratégica); Convergências por batalha 0,79 → 0,60. Teste `teste_duplas`; prints `dupla_botao`, `dupla_animacao`
  - ✅ H5 Aprendizes: `data/aprendizes.json` + `scripts/core/aprendizes.gd`. Vagas nos níveis 30/38/45 (máximo 3): a Diretora Ilvara apresenta 3 alunos da Academia (14 candidatos, 2 por elemento, com nome, personalidade e fala; elementos diferentes em cada vaga; os candidatos ficam no save até a escolha). Tela `ui/tela_aprendizes.gd` (botão "Aprendizes" no estábulo): ficha com posto, progresso, vitórias, raids e Místico favorito; empréstimo de até 3 Místicos por aprendiz (saem do time, continuam seus; não empresta o único do time; devolvido só volta a ser emprestado depois de 1 dia real). Postos Iniciante (carta a cada 3 rodadas, limite nv 30) → Aprendiz (20 batalhas; a cada 2, nv 40) → Adepto (60 batalhas e 3 raids; escolhe a carta certa, nv 50, ganha a carta do próprio elemento) → Mago (150 e 10 raids; nível do mago; Supremo 1 vez por raid fica para a H6). Reforço: antes do duelo na Arena escolhe 1 aprendiz (ou nenhum); ele entra do seu lado com uma cópia do Místico emprestado (nível limitado pelo posto, +10% ATK/DEF se for do elemento dele), a IA joga por ele com as cartas dele, sem gastar sua mana, seu medidor nem fazer dupla; derrota quando os SEUS caem. Retrato: medalhão com a inicial na cor do elemento até existir `arte/personagens/aprendiz_<id>_neutro.png`. Save: `aprendizes`, `aprendizes_candidatos`, `emprestimo_espera` (padrão vazio). Batalhas normais iguais (reforço é opcional). Vela, 100 batalhas: sem reforço 57% → com Iniciante de reforço 86%. Teste `teste_aprendizes`; prints `aprendizes_escolha`, `aprendizes_fichas`, `aprendizes_emprestar`, `aprendizes_reforco_formacao`, `aprendizes_reforco_batalha`
  - ✅ H6 Raids com desvio por deslize: `data/raids.json`, `core/raids.gd` (fendas, pergaminho, chefe, recompensas) e `core/batalha_raid.gd` (extends BatalhaEstrategica). Fendas na grama alta dos 7 reinos a partir do nível 30 (até 2 por reino, 1 hora real, uma nova 20 min depois da última; o Reino de Ozne não tem), portal violeta com lascas e estrelas no mapa, dica "[E] Fenda de raid ★★". Estrelas pelo nível (1–2★ e 4★ no 30+, 3★ no 35+, 5★ no 50+); chefe do elemento do reino: forma final comum, dragão final ou lendária (sem Heptárion). Entrada (`ui/tela_entrada_raid.gd`): 1 Pergaminho de Fenda (item novo; 1 grátis por dia), escolha de 6 Místicos (os emprestados ficam de fora), aprendizes listados. Na grade 3x3 cabem 9: seus 6 + 1 de cada aprendiz; os outros 2 emprestados ficam de **reserva** e entram na mesma casa quando o 1º cai. Chefe gigante (~2× na tela, barra própria no alto com escudo), age 2–3 vezes por rodada, escudo de 12% da vida em 100/60/30%, golpe especial em área a cada 3 rodadas; 5★ volta para a 2ª fase (+15% ATK); 30 rodadas ou a raid falha. Desvio (`ui/prompt_desvio.gd`): escurece, seta, anel que encolhe no seu líder; deslize com mouse, dedo ou setas/WASD em tempo real; perfeito ±0,125 s (−85%, "Perfeito!" e câmera lenta), desvio até ±0,375 s (−40%), errado ou sem deslize: dano cheio; 3 perfeitos seguidos = Foco (crítico garantido) no líder; Opções → "Janela maior para o desvio perfeito (0,5 s)". Aprendiz Mago usa o Supremo do elemento 1 vez por raid. Vitória: Pó Arcano, Aço Negro e fragmentos do chefe por estrela, chance de carta (e de supremo), XP; aprendizes contam a raid. Save: `raid` (fendas, próxima, dia do grátis, feitas, vencidas, perfeitos; padrão vazio). Batalhas normais iguais (Vela 56,3%, IA x IA 48,3%). 100 raids por cenário (30% perfeito, 30% parcial): 1★ sozinho nv 32: 98%; 2★ nv 35: 92%; 3★ nv 40: 68%; 4★ sozinho nv 45: 46% (39% sem desviar); 4★ + 3 Adeptos: 98%; 5★ + 3 Magos nv 50: 83%. Teste `teste_raids`; prints `raid_fenda_mapa`, `raid_entrada`, `raid_formacao`, `raid_desvio`, `raid_batalha`, `raid_fim`
  - 📌 Pergaminho de Fenda nas missões e numa loja de moeda rara (ainda não existem)
  - 📌 Arte pedida no briefing ainda não existe: fenda (mapa) e selo de raid; hoje a fenda é desenhada no código
  - ✅ H7 Captura com arremesso e frutas: `data/captura.json`, `core/captura.gd` (sessão de captura, sem tela) e `ui/tela_captura.gd`. Depois de vencer uma raid, o chefe (mesma espécie e nível, do tamanho normal) aparece num círculo de magia; chances = 5 + 1 por aprendiz que lutou + 1 se o seu time deu mais dano + 2 com 3 desvios perfeitos (máx. 10). Arrastar e soltar o selo para cima (força pela velocidade; fraco cai antes, forte passa por cima; para baixo não gasta), girar em círculo antes de soltar = curva (×1,3, +10 XP, mira menos precisa). Anel de precisão que encolhe e cresce, na cor da dificuldade (verde/amarelo/vermelho): Boa ×1,15 (+10 XP), Muito boa ×1,4 (+50), Excelente ×1,75 (+100); +50 XP no 1º arremesso. O Místico às vezes rebate o selo (4% comum a 20% lendária); o selo balança 1 a 3 vezes; acabaram as chances, ele foge e a raid ainda dá as recompensas. Carta de Aprisionamento garante (gasta a carta da coleção e do deck). Frutas (itens novos, 1 por arremesso): Jabuticaba Rúnica ×1,5, Pitanga Dourada ×2,5, Cajá Gêmeo dobra os fragmentos; vêm dos arbustos (12%, 2%, 5%) e das raids vencidas (1–2 Jabuticabas, 35% Cajá, 15% Pitanga); desenhadas no código até a arte existir em `arte/itens/<id>.png`. Na natureza: lendária de nível 50+ usa sempre o arremesso (5 chances, gasta seus selos de cobre/prata/ouro); os outros Místicos só com Opções → Captura "com arremesso" (padrão: clássica; fica em `user://config.cfg`, fora do save). Chance final = espécie × selo × acerto × curva × fruta, até 95%. Jogador simulado (acerta 80%, anel ao acaso, curva 30%), 200 tentativas: chefe forma final 3★ com 7 chances 93%; dragão 5★ com 10 chances 93%; lendária 5★ com 10 chances e 2 Jabuticabas 65%. Teste `teste_captura`; prints `captura_raid`, `captura_voando`, `captura_acerto`, `captura_natureza`, `captura_opcoes`
  - ⚖️ Equilíbrio pedido pelo dono (depois da H7): (1) com aprendiz de reforço o adversário também ganha um 4º Místico do nível médio do time dele (`Aprendizes.extra_do_adversario`, 4 contra 4) e o Místico do aprendiz ganha +20% ATK/DEF de vínculo (`bonus_reforco` em `aprendizes.json`, além dos +10% de elemento): Vela 57% sem reforço, 63% com (meta 62%). (2) Chefe de raid tem chance da espécie própria (`chance_base_raid` em `captura.json`; rara 0,16, épica 0,067, lendária 0,038; a natureza continua com a tabela de `cartas.json`): jogador que acerta 80% leva forma final 3★ em 75%, dragão 5★ em 54%, lendária 5★ com 2 Jabuticabas em 36%. Aprisionamento continua garantindo
  - 📌 Frutas nas recompensas de missões (o briefing cita; ainda não pus) e o "Maracujá do Sono" (ideia para depois do briefing)
  - ⬜ H8 Batalha final com Ozne e o Grimórix
- ⬜ Fase C: essência geracional (Bestiário, magos NPC, marcos, dicas)
- ⬜ Fase D: som
- ⬜ Fase E: interface premium
- ⬜ Fase F0: gráficos do mapa otimizados (nitidez, troca sem travar, água, névoa, chão, luz)
- ⬜ Fase F: casa e cidades
- ⬜ Fase G: organização e expansão
