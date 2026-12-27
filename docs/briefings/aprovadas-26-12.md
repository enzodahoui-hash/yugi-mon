# Mudanças aprovadas pelo dono em 26/12

Respostas dadas na página "Místicos: o que falta" (docs/relatorios/o-que-falta.html). Provas e números: checagem-25-12-supervisor.md.
**Não entram:** F17 (Código de Desafio) e F22 ("Potencial" no lugar de "IV"). F15 já estava feito.
Marque [x] só com teste passando e em `main`. A ordem abaixo é a de construção.

| Feito | Id | Mudança | O que muda |
|---|---|---|---|
| [x] | F1 | Selvagem Alfa e luta fraca num toque | Do nível 15, 1 encontro em 12 é um Alfa, avisado antes e com opção de sair: time + 2 níveis, 50% mais vida e um golpe carregado que pede defesa. Paga 3× Aço e Pó e vale 3 pontos de batalha. Alvo: Auto 60 a 70%, pensando 85%. Contra os muito fracos aparece "Vencer já": mesmo Aço e Pó, metade do XP. |
| [x] | F2 | Sempre um próximo passo na tela | Ele mostra o que está mais perto de acabar: meta da semana, prêmio do Circuito, Fenda Mítica, Desafio do Mês ou item da Oficina. Um toque leva até lá. |
| [x] | F4 | Raid que paga XP de raid | XP de mago: 200 por estrela. XP das criaturas: de 40 para 100 por estrela, sempre dentro do teto do mago + 10. A primeira derrota do dia devolve o pergaminho. |
| [x] | F5 | A tela da raid diz a chance | Antes de gastar o pergaminho: "Quase impossível", "Difícil" ou "Boa chance", pelo time e ajudantes. 4★ passa para o nível 40. Cada derrota na mítica tira 8% da vida dela naquela semana, até 40%. |
| [x] | F16 | Aprender ao perder na grama | A mesma lição do duelo: elemento que venceu você, golpe que faltou e quem levar. |
| [x] | F12 | Desafio do Mês que não trava | Depois de 3 derrotas no mesmo andar, o rival perde 1 nível por nova derrota (até 5); assim vale só 1 estrela. As 3 estrelas continuam na dificuldade cheia. |
| [x] | F11 | Raid de treino duas vezes por semana | Dois treinos por semana (terça e sábado), prêmio cheio só no primeiro. Muda o "uma por semana" que o dono aprovou. |
| [x] | F3 | Circuito com tabela e divisões que pesam | Tabela com 20 magos do jogo que pontuam todo dia; 5 sobem e 5 descem. Nas ligas com limite, a divisão melhora o deck e a força do rival, não o PM. Alvo pensando: 80% na Vela e 55% na Eclipse. Prêmio por divisão: traje, moldura e estandarte. |
| [x] | F6 | Recordes seus | Aba Recordes na Ficha: menos rodadas em cada estrela de raid, em Ozne e em cada andar do Desafio; torre mais rápida; melhor divisão por temporada. No fim da luta, "Novo recorde!" e quanto melhorou. |
| [x] | F7 | Três rivais que lembram de você | Vela, Darian e um mago de outra Ordem ganham nível próprio, que sobe por semana, respondem ao elemento que mais os venceu e citam o último placar. Um duelo marcado por semana com cada um. |
| [x] | F9 | Placar das Ordens | Quadro com as torres de cada Ordem e um vencedor todo domingo, com Lumes para quem ajudou. Quem tomar a sua torre deixa recado; retomar em 24 h dá 50% mais Lumes. |
| [x] | F13 | Mostrar que pensar vale a pena | O fim do duelo compara: "No Auto você vence 52%, na mão 78%". E um Enigma de Duelo por dia: luta montada, sem sorte, tentativas livres. |
| [x] | F8 | Torre sem Fim e marcos do 45 ao 75 | Torre sem Fim no 45: andares cada vez mais fortes, regra que muda por semana, recorde guardado e prêmio a cada 5 andares, reusando o Desafio do Mês. Prêmio visual nos níveis 45, 55, 65, 70 e 75. |
| [x] | F14 | 30 conquistas para o que é novo | 30 conquistas e 5 títulos difíceis: 3 temporadas na Eclipse, 36 estrelas em 3 meses, 20 torres num dia, 8 míticas e 25 lendárias. |
| [x] | F18 | Levar o jogo para outro aparelho | Botões "Salvar em arquivo" e "Carregar arquivo" nas Opções, com pergunta antes de trocar. |
| [x] | F19 | Um destino para o Pó | Gastar Pó (50 mil, uma vez por dia) para chamar um Alfa da espécie que ele escolher, entre as que já viu, sem lendárias. Não mexe em IV. |
| [x] | F20 | Golpes para Dragão, Elétrico e Metal | 6 golpes de Dragão, 4 de Elétrico e 4 de Metal. Famílias novas de Fantasma e Elétrico só com arte aprovada. |
| [x] | F21 | Começo com menos avisos | Sistema novo só aparece com o anterior feito e pelo menos 3 lutas depois. No ginásio: "Você tem 3 de 6 criaturas". |
| [x] | F10 | Segunda festa, em março | Festa de 2 semanas em março, com o mesmo motor, cenário e música novos e uma brincadeira própria. Depois junho e setembro. Criatura só com arte aprovada. |

## Ideias de Lineage e MU, aprovadas em 26/12 ("Fazer M1 a M6")

- [x] M1 Invasão Dourada: `core/invasao.gd`, `ui/invasao_ui.gd`, `ui/tela_invasao.gd`, números em `semana.json → invasao`
- [x] M2 Torre sem Fim: objetivo nos andares 5, 15, 25… (portão e relíquia) e chefe nos 10, 20, 30…, que vira o ponto de volta
- [x] M3 Cerco de domingo pelo castelo
- [x] M4 Aura de relíquias
- [ ] M5 Asas nos marcos: encaixe pronto (`core/asas.gd`, `ui/asas_mago.gd`, `ferramentas/preparar_asas.py`) e prompts em `docs/arte/asas-flow.md`. Espera a arte aprovada pelo dono
- [x] M6 Prêmio raro com luz e som
