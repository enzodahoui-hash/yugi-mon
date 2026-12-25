# Místicos: conferência do supervisor (25/12/2026)

Conferi os 21 achados e os 8 defeitos de `agentes/checagem.md` no commit `f055528` e, onde muda algo, também com as mudanças que entraram durante a conferência, já em commit (`80eb03c`: nível de chegada, Pó, pontos de batalha, teto do mago + 10 e save com cópias). Meus scripts e saídas estão em `agentes/supervisor/` (`s1` a `s9`). "Pensando" é a melhor jogada do computador a cada turno (`acao_automatica`). "Auto" é o botão Auto de verdade. Nos duelos e raids os dois são diferentes, e o primeiro relatório os confundiu.

## 1. Vereditos

| Código | Veredito | Prova |
|---|---|---|
| N1 save sem proteção | **CORRIGIDO** | Era verdade em `f055528`. Já foi resolvido: grava ao lado, guarda 3 cópias e "Novo jogo" pergunta antes. Testei: save cortado com cópia volta ao "Veterano nível 46". Falta só levar o save de um aparelho para outro. |
| N2 grama sem risco | **CONFIRMADO**, mais forte | 300 lutas por linha: Auto vence 94% no 15 e 97 a 100% do 25 em diante. **Apertando golpes ao acaso, sem carta, vence 92 a 98% do 25 em diante.** |
| N3 nada depois do 40 | **CORRIGIDO** | O último sistema novo é mesmo o do 40. Mas "nada abre do 41 ao 49" é falso: a Oficina abre itens no 42, 45 e 50, há talentos no 60 e 75 e classes no 50, 65 e 80. Falta atividade nova, não falta desbloqueio. |
| N4 objetivo some | **CONFIRMADO** | Código e prints do nível 55: o pergaminho manda usar o Portão e o Livro fica vazio. Só acontece com todas as missões feitas. |
| N5 Circuito | **CORRIGIDO** | "Topo no Auto em 24 séries" é falso: aquilo é jogar pensando. No Auto são 46 séries (Plena), 67 (sem limite) e 116 (Crescente, e só 28% chegam ao teto), ou 12 a 29 dias dos 35. Pensando, 22 a 25 séries, uns 6 dias. O resto é verdade: sem tabela, prêmio da temporada só de título. |
| N6 rivais não crescem | **CORRIGIDO** | O time não é fixo: trocam 1 criatura a cada 3 duelos. É verdade que o nível só acompanha o seu e que eles não lembram nada além do placar. |
| N7 sem recordes | **CONFIRMADO** | Só há sequência de vitórias, dias seguidos e guerra de neve. |
| N8 parado rende mais | **CORRIGIDO** | Só vale para a grama (~70 de Aço por luta). Raid (800 por estrela em ~3 min) e Circuito (400 a 8.000 por série) pagam mais por minuto que a mina, com limite por dia. O caminho entre lutas (20 s) foi suposto. |
| N9 raid paga pouco XP | **CONFIRMADO** | 5★ dá 150 de XP de mago; uma luta de grama no 50 dá 165. Perder gasta o pergaminho. |
| N10 Pó sobrando | **CORRIGIDO** (proposta) | Sobram ~2 milhões no nível 60, mesmo com o preço novo do Pó. Mas "polir o IV" facilita o PM máximo, que é a reclamação do dono, e trocar golpe por Pó mata o Cristal de Reaprender. |
| N11 uma festa por ano | **CONFIRMADO** | Só `inverno`, de 15/12 a 6/1. |
| N12 conquistas velhas | **CONFIRMADO** | 201 conquistas, nenhuma de Circuito, Desafio do Mês, Maestria, sagas, Fenda Mítica, Ermo, torres de rua ou Lumes. |
| N13 vazio de raid 20 a 29 | **CONFIRMADO** | 1 treino por semana; Picareta Azul pede 3 raids e Bússola de Veios 2. Atenção: "uma por semana" foi aprovado pelo dono (V4), então mudar pede o sim dele. |
| N14 começo apertado | **CONFIRMADO** | Um sistema por nível do 2 ao 7, e o nível 7 chega em 8 a 10 lutas. |
| N15 ginásio com time curto | **CORRIGIDO** | Os 16 a 41% são com 3 criaturas no nível 8, caso raro: no 7 o jogador já pegou ~8 famílias. Com 6 criaturas no nível 6, vence 53% sem desviar e 90% desviando. Basta um aviso. |
| N16 mítica cedo demais | **CONFIRMADO** | Time comum no 40: 0 a 2% sozinho. Com 1 mago andarilho: 0 a 2% no 40 e 5% no 45. |
| N17 4★ antes da 3★ | **CONFIRMADO** | 4★ pede nível 30, 3★ pede 35. No 30: 17% sozinho, 25 a 32% com o andarilho que sempre ajuda na torre. |
| N18 famílias só de ovo | **CONFIRMADO** | Refeito: Punchar, Pebblow, Capodrop, Acornock e Iciclet só no Ovo Incomum. |
| N19 tipos com pouca gente | **CONFIRMADO** | Refeito: 27 famílias de Dragão para 7 golpes; Fantasma tem 3 famílias na grama; Elétrico, 9 famílias e 8 golpes. |
| N20 Desafio do Mês num dia | **CORRIGIDO** (proposta derrubada) | A conta de 7 a 21 min supõe vencer tudo de primeira. Medido: 32 lutas pensando e 48 a 54 no Auto, com 16 a 23 estrelas de 36. O problema é travar, não acabar cedo (S4). Soltar 3 andares por semana só atrapalharia. |
| N21 time no topo cedo | **DERRUBADO** (já feito) | Com o teto do mago + 10 medi: time no 23 a 24 com o mago no 20, 39 no 30, 48 no 35 e 50 no 40. O XP preso ao mago que ele pedia já é esse teto. |
| B1 a B8 | **CONFIRMADOS** | Detalhes na seção 3. B1 e B6 já foram corrigidos. O número do B4 mudou: 56% no Auto e 78% pensando, iguais da 3ª à 7ª divisão. |

**O que ele deixou passar**

| Código | Achado | Prova |
|---|---|---|
| S1 | Quase metade da grama é tempo morto | Do nível 15 em diante, 42 a 48% das lutas são contra selvagem com menos da metade do nível do time: vitória de 98 a 100% e, com a regra nova, nenhum ponto de batalha. |
| S2 | O jogo não mostra que o Auto perde mais | Nos duelos o Auto vence 42 a 61% e quem pensa 68 a 84%. O Auto vem ligado, e a tela só fala dos +25% de Aço por vencer na mão. |
| S3 | Perder na grama não ensina | O "Por que perdi" só existe na tela de duelo (`tela_estrategica.gd:2100`), não em `tela_batalha.gd`. |
| S4 | O Desafio do Mês trava | Em 10 tentativas por andar, sobram 3 a 4 dos 12 sem vencer no Auto e 1 a 2 pensando. Os andares abrem em ordem, então o jogador para ali. Medido com o deck inicial e 60 criaturas sorteadas; quem tem deck bom sofre menos. |

## 2. Lista final para o dono aprovar

Do que ele mais sentiria ao que menos sentiria.

| Código | Título | Hoje | O que muda | O que ele ganha | Tamanho | Serve a |
|---|---|---|---|---|---|---|
| F1 (N2, N8, S1) | Selvagem Alfa e luta fraca num toque | A grama se vence 92 a 98% até com golpes ao acaso, e 42 a 48% das lutas são contra bicho com menos da metade do nível. | Do nível 15, 1 encontro em 12 é um Alfa, avisado antes e com opção de sair: time + 2 níveis, 50% mais vida e um golpe carregado que pede defesa. Paga 3× Aço e Pó e vale 3 pontos de batalha. Alvo: Auto 60 a 70%, pensando 85%. Contra os muito fracos aparece "Vencer já": mesmo Aço e Pó, metade do XP. | Uma luta de verdade a cada poucos minutos e menos espera nas outras. | médio | divertido |
| F2 (N4) | Sempre um próximo passo na tela | Com as missões feitas, o pergaminho só diz "Use o Portão dos Reinos". | Ele mostra o que está mais perto de acabar: meta da semana, prêmio do Circuito, Fenda Mítica, Desafio do Mês ou item da Oficina. Um toque leva até lá. | Nunca fica sem saber o que fazer. | pequeno | viciante |
| F3 (N5, B4, V7) | Circuito com tabela e divisões que pesam | Ninguém disputa com você. Na liga de 2.000, subir de divisão não muda nada (56% no Auto, 78% pensando). | Tabela com 20 magos do jogo que pontuam todo dia; 5 sobem e 5 descem. Nas ligas com limite, a divisão melhora o deck e a força do rival, não o PM. Alvo pensando: 80% na Vela e 55% na Eclipse. Prêmio por divisão: traje, moldura e estandarte. | Uma temporada de 35 dias com quem vencer. | médio | competitivo |
| F4 (N9) | Raid que paga XP de raid | 5★ dá 150 de XP de mago, menos que uma luta de grama (165). Perder gasta o pergaminho. | XP de mago: 200 por estrela. XP das criaturas: de 40 para 100 por estrela, sempre dentro do teto do mago + 10. A primeira derrota do dia devolve o pergaminho. | A raid vira o melhor momento da sessão. | pequeno | divertido |
| F5 (N16, N17) | A tela da raid diz a chance | A mítica abre no 40 com 0 a 5% de vitória, e a 4★ aparece no 30 com 17 a 32%. Nada avisa. | Antes de gastar o pergaminho: "Quase impossível", "Difícil" ou "Boa chance", pelo time e ajudantes. 4★ passa para o nível 40. Cada derrota na mítica tira 8% da vida dela naquela semana, até 40%. | Não perde o pergaminho sem saber, e insistir vale a pena. | pequeno | divertido |
| F6 (N7) | Recordes seus | Só sequência e dias seguidos. | Aba Recordes na Ficha: menos rodadas em cada estrela de raid, em Ozne e em cada andar do Desafio; torre mais rápida; melhor divisão por temporada. No fim da luta, "Novo recorde!" e quanto melhorou. | Motivo para refazer melhor, sem internet. | médio | competitivo |
| F7 (N6) | Três rivais que lembram de você | O rival tem sempre o seu nível e só guarda o placar. | Vela, Darian e um mago de outra Ordem ganham nível próprio, que sobe por semana, respondem ao elemento que mais os venceu e citam o último placar. Um duelo marcado por semana com cada um. | Alguém para vencer pelo nome. | médio | competitivo |
| F8 (N3) | Torre sem Fim e marcos do 45 ao 75 | A última atividade nova é do nível 40, e o mago vai até o 80. | Torre sem Fim no 45: andares cada vez mais fortes, regra que muda por semana, recorde guardado e prêmio a cada 5 andares, reusando o Desafio do Mês. Prêmio visual nos níveis 45, 55, 65, 70 e 75. | Um objetivo que não acaba. | grande | viciante |
| F9 (T3, I6) | Placar das Ordens | A guerra das torres roda sozinha, e nenhuma tela diz quem está ganhando. | Quadro com as torres de cada Ordem e um vencedor todo domingo, com Lumes para quem ajudou. Quem tomar a sua torre deixa recado; retomar em 24 h dá 50% mais Lumes. | Um motivo para voltar hoje. | médio | competitivo |
| F10 (N11) | Segunda festa, em março | Depois de 6 de janeiro, 11 meses sem festa. | Festa de 2 semanas em março, com o mesmo motor, cenário e música novos e uma brincadeira própria. Depois junho e setembro. Criatura só com arte aprovada. | Sempre algo com data por perto. | médio | viciante |
| F11 (N13, B3) | Raid de treino duas vezes por semana | Do 20 ao 29 só há 1 treino por semana, e a Oficina pede 2 e 3 raids. | Dois treinos por semana (terça e sábado), prêmio cheio só no primeiro. Muda o "uma por semana" que o dono aprovou. | Dez níveis menos vazios. | pequeno | viciante |
| F12 (S4, N20) | Desafio do Mês que não trava | 3 a 4 dos 12 andares ficam sem vencer no Auto, mesmo com 10 tentativas. | Depois de 3 derrotas no mesmo andar, o rival perde 1 nível por nova derrota (até 5); assim vale só 1 estrela. As 3 estrelas continuam na dificuldade cheia. | Todo mundo termina, e o bom jogador ainda se destaca. | pequeno | divertido |
| F13 (S2, I4) | Mostrar que pensar vale a pena | O Auto vence 42 a 61% dos duelos; pensando, 68 a 84%. O jogo não mostra. | O fim do duelo compara: "No Auto você vence 52%, na mão 78%". E um Enigma de Duelo por dia: luta montada, sem sorte, tentativas livres. | Vontade de jogar, não só assistir. | médio | divertido |
| F14 (N12) | 30 conquistas para o que é novo | Nada para Circuito, Desafio, Maestria, sagas, mítica, Ermo e torres de rua. | 30 conquistas e 5 títulos difíceis: 3 temporadas na Eclipse, 36 estrelas em 3 meses, 20 torres num dia, 8 míticas e 25 lendárias. | Metas longas em cada sistema. | pequeno | viciante |
| F15 (B2, B5, B7, B8, N18) | Textos e números errados | Meta pede Circuito que ainda não abriu, e o Bestiário dá pista falsa. | Metas no nível certo, "Nasce de Ovo Incomum" e "Prêmio de uma Saga" no Bestiário, nome novo para o segundo "Bom Ouvinte", porta da Guilda no 11. | O jogo não mente. | pequeno | completo |
| F16 (S3) | Aprender ao perder na grama | A derrota não diz por quê. | A mesma lição do duelo: elemento que venceu você, golpe que faltou e quem levar. | A derrota ensina. | pequeno | divertido |
| F17 (T4, I1, I2) | Código de Desafio | Nada do jogo chega a um amigo. | Um texto copiado leva o seu time, e o amigo luta contra ele jogado pelo computador, em duelo comum. **O replay fica para o online:** o CLAUDE.md não deixa ligar o motor de duelo entre jogadores a nenhuma tela antes do "vamos com o online". Mesmo o código pede um sim claro. | Rivalidade fora da tela. | médio | competitivo |
| F18 (N1) | Levar o jogo para outro aparelho | PC e navegador têm progressos separados. | Botões "Salvar em arquivo" e "Carregar arquivo" nas Opções, com pergunta antes de trocar. | Um jogo só. | pequeno | completo |
| F19 (N10) | Um destino para o Pó | Sobram ~2 milhões no nível 60. | Gastar Pó (50 mil, uma vez por dia) para chamar um Alfa da espécie que ele escolher, entre as que já viu, sem lendárias. Não mexe em IV. | Prêmio que serve, sem facilitar o PM máximo. | pequeno | completo |
| F20 (N19) | Golpes para Dragão, Elétrico e Metal | 27 famílias de Dragão dividem 7 golpes. | 6 golpes de Dragão, 4 de Elétrico e 4 de Metal. Famílias novas de Fantasma e Elétrico só com arte aprovada. | Times menos iguais. | médio | completo |
| F21 (N14, N15) | Começo com menos avisos | Seis sistemas em ~10 lutas. | Sistema novo só aparece com o anterior feito e pelo menos 3 lutas depois. No ginásio: "Você tem 3 de 6 criaturas". | O novato usa uma coisa antes da próxima. | pequeno | divertido |
| F22 (T10) | "Potencial" no lugar de "IV" | "IV 60%" aparece sem explicação. | Escrever "Potencial 60%", com uma frase na primeira vez. | Quem nunca jogou entende. | pequeno | completo |

**Depois da mudança do PM, o que ainda falta:** a medida foi com só 3 criaturas treinadas na grama. Falta medir quantas chegam ao topo com raid, Circuito e Vigília juntos. Baixar o teto de mago + 10 para + 5 segura mais: 34 no mago 30 e 39 no 35 (medido). No 40 já dá 49, quase igual. Só faria se ele ainda achar fácil.

## 3. Defeitos confirmados

| Código | Como repetir | Situação |
|---|---|---|
| B1 | Cortar o fim de `save.json` e abrir o jogo: vira "Aprendiz nível 1", gravado por cima | Já corrigido. Só continua se ainda não houver cópia (primeira gravação) |
| B2 | Mago nível 10 ou 11, aba da semana: "Termine 3 séries do Circuito", que abre no 12 (`meta_semana.json:10`) | Aberto. Trocar 10 por 12 |
| B3 | Mago nível 20 a 29: "Vença 2 raids" com 1 treino por semana (`raids.gd:104-106`) | Aberto. Trocar 20 por 30, ou F11 |
| B4 | Circuito na liga de 2.000: rival igual da 3ª à 7ª divisão (`runas.gd:93-99`) | Aberto, entra em F3 |
| B5 | Bestiário, tocar em Punchar sem ter: "Explore os reinos..." | Aberto |
| B6 | Menu, Novo jogo, Começar a jornada: apagava sem perguntar | Já corrigido |
| B7 | Conquistas `lados_3` e `tipo_do_dia_10`: as duas "Bom Ouvinte" | Aberto |
| B8 | Mago nível 10 entra no Salão da Guilda, que só funciona no 11 | Aberto |

## 4. Itens antigos sem resposta

| Item | Decisão | Motivo |
|---|---|---|
| T10 Potencial | Manter (F22) | Barato, e a sigla segue sem explicação |
| T11 Neve | Aposentar | Medida dele: a neve cobre 16% da grama alta e 52% do chão comum |
| V7 Copas | Manter dentro de F3 | Vira uma semana da temporada |
| V8 Veio disputado | Aposentar | Os magos andarilhos já disputam as torres |
| I1 Código de Desafio | Manter (F17) | Melhor ponte até o online |
| I2 Cartão do Mago | Manter, depois de F17 | O cartão leva o código |
| I3 Time da Semana | Esperar | Precisa do código e de gente jogando |
| I4 Enigma de Duelo | Manter (F13) | Remédio para o Auto |
| I5 Duelo Relâmpago | Aposentar | O duelo em tempo real com magos da rua já existe |
| I6 Sua torre, seu rival | Manter (F9) | O nome de quem tomou já fica guardado |
| I7 Grande Caçada | Aposentar | As sagas ocupam esse lugar |
| X2 Vigília no passe | Esperar o online | Resposta provável: igual para todos, sem pagar para ganhar |
| X3 Vigília na grama | Aposentar | A Vigília já abre no 10, e o descarte já existe |
| O3 Duelo ao vivo | Esperar o online | Precisa de servidor |
| O5 Baús sem dinheiro | Manter | Uma frase no plano do online |

## 5. As 10 primeiras

1. **F1** Selvagem Alfa e luta fraca num toque.
2. **F2** Sempre um próximo passo na tela.
3. **F4 e F5** Raid que paga XP e diz a chance antes.
4. **F15** Textos e números errados.
5. **F3** Circuito com tabela e divisões que pesam.
6. **F6** Recordes seus.
7. **F7** Três rivais que lembram de você.
8. **F8** Torre sem Fim e marcos do 45 ao 75.
9. **F9** Placar das Ordens.
10. **F10 e F14** Festa de março e 30 conquistas.

O save seguro, que o primeiro relatório punha em 1º lugar, já está feito.

## 6. O que nenhum dos dois provou

- **Se é divertido.** Tudo foi medido pelo computador. Só o dono jogando confirma.
- **Os alvos das propostas** (Alfa a 60 a 70%, Eclipse a 55%, mítica que enfraquece) são metas, não medidas.
- **Quantas criaturas chegam ao PM máximo** somando todas as fontes, depois da mudança do PM.
- **Tempo de caminhada entre lutas** e, por isso, o ganho por hora na grama.
- **Tempo de luta:** 3 lutas por linha. No nível 45 medi 45 s em ×1 e 21 s em ×3 (ele achou 37 e 22); no nível 10, 39 s em ×1 (ele, 33).
- **Navegador, celular de verdade, som e música.**
- **Níveis 60 a 80:** só a conta de XP.
- **Prints:** olhei cerca de 28, e alguns de `jogo/prints` são antigos. Não contei como defeito o que só aparece neles.
