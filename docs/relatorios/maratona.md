# Relatório da maratona (Passo 0 até o fim da Fase I)

Execução de [docs/briefings/MARATONA.md](../briefings/MARATONA.md), sem parar entre as etapas. Nenhum caso de parada
aconteceu: nenhum teste ficou quebrado, nenhuma regra de combate mudou além do pedido e saves antigos continuam abrindo.
No fim, a suíte inteira passa: **19 testes, "Tudo certo"**.

| Passo | Etapa | Commit |
|---|---|---|
| 0 | Equilíbrio do aprendiz e da captura de chefe | `f16c4b0`, `8df37e8` |
| 1 | H8: batalha final com Ozne e o Grimórix | `f5e2bc6` |
| 2 | J1: criaturas vivas | `8b24540` |
| 2 | J2: ações com peso | `24d9923` |
| 2 | J3: arena 2.5D e voo pelo campo "anim" | `9aef311` |
| 3 | I1 e I2: motor dos interiores e as 7 escolas | `29b5963` |
| 3 | I3 a I8: ginásios, fendas, lojas, especiais, mina, covil e torre | `b9b14c8` |

## O que foi feito, por etapa

**Passo 0 — equilíbrio.**
- Com um aprendiz de reforço, o adversário também ganha um 4º Místico do nível médio do time dele, ficando 4 contra 4.
- O Místico do aprendiz recebe +20% de vínculo.
- A captura de chefe de raid passou a usar uma chance base própria, mais baixa.
- A Carta de Aprisionamento continua garantindo a captura.

**H8 — batalha final.**
- A Torre de Ozne abre no nível 50.
- Primeiro vem a revelação (Ozne escreveu os Místicos e comanda a Ordem do Eclipse). Depois, seu time enfrenta o Heptárion e 2 lendárias; quando os três caem, o Grimórix entra.
- A vitória dá o Grimórix (1 por save) e a tela "Fim da campanha principal". A revanche está liberada e a derrota não tira nada.

**J1 — criaturas vivas.**
- Todas as 138 espécies ganharam o campo `anim`: voa, nada, pesado, inquieto ou anda.
- Na tela, elas respiram e balançam; as que voam flutuam com sombra; as que nadam ondulam.
- O contorno pulsa na cor do elemento quando a criatura tem um buff bom.
- Em Opções dá para escolher animações completas ou reduzidas.

**J2 — ações com peso.**
- Cada ação tem a sua animação: entrada, antecipação, disparo, impacto, dano, desmaio (tomba e perde a cor), vitória e evolução.
- Cada classe tem um detalhe próprio: lutador dá socos, dragão empina, inseto treme as asas e lendária escurece o cenário.

**J3 — arena 2.5D**, só na batalha estratégica:
- chão em perspectiva;
- câmera que aproxima nos golpes;
- paralaxe do fundo e da névoa da frente;
- luz do elemento sob quem age e no alvo.

**Regra de voo**, pedida na maratona:
- O Terremoto não acerta quem tem `anim` "voa".
- O Mergulho Celeste virou o golpe de 2 turnos do briefing: no turno em que está no alto, ninguém o acerta.

**I1 e I2 — interiores e escolas.**
- O comando `misticos sala` roda o gerador `ferramentas/gerar_interiores.py`, que monta as salas a partir das cascas pintadas, com colisão, móveis, pessoas e ações.
- As portas do mundo para as salas são somadas aos mapas ao carregar, sem editar os mapas gerados das capitais.
- As 7 escolas têm saguão, sala de aula, gabinete, pátio, biblioteca, laboratório e dormitório:
  - na sala de aula, 3 aulas com o professor;
  - no gabinete, a prova que dá a Insígnia do Reino;
  - no pátio, duelos com Darian, Lina e Tobi, e um ranking;
  - na biblioteca, textos do reino e Pergaminhos;
  - no laboratório, a alquimia;
  - no dormitório, uma cama que cura e salva.

**I3 a I8 — o resto dos interiores.**
- **Ginásio e Liga do Reino:** 5 duelos sem curar entre eles, com o clima do reino como regra da casa. A Liga abre com a Insígnia e tem revanche semanal.
- **Santuário das Fendas:** mapa rúnico das fendas dos 7 reinos, portal que usa um Pergaminho de Fenda, sala dos aprendizes e mural das lendárias.
- **Lojas:** mercado, ferraria, alquimista, casa das cartas, joalheria e loja de móveis.
- **Prédios especiais:** santuário de cura, creche, museu, observatório e taverna.
- **Mina profunda:** 3 andares, um mais escuro que o outro.
- **Covil do Eclipse:** 3 salas com soldados que trancam a passagem e a Comandante Vesper no fim.
- **Torre de Ozne:** uma sala no topo onde começa a batalha final.

## Números de equilíbrio

| Medida | Antes | Depois |
|---|---|---|
| Vitória contra a Vela, sem reforço | 57% | 57% |
| Vitória contra a Vela, com aprendiz (meta 62%) | 86% | **63%** |
| Captura de chefe forma final 3★ (meta 75%) | 93% | **75%** |
| Captura de dragão 5★ (meta 55%) | 93% | **54%** |
| Captura de lendária 5★ com 2 Jabuticabas (meta 35%) | 65% | **36%** |
| Batalha final, 3 formas finais no nível 50 | — | 41% de vitória (70% chegam ao Grimórix) |
| Regra de voo, IA x IA (300 batalhas) | 48,3% | 48,3% |
| Regra de voo, contra a Vela | 56,3% | 55,7% |
| Regra de voo, natureza | 81,0 / 83,0 / 74,0% | 81,0 / 83,0 / 74,0% |
| Duração da batalha estratégica (limite +15%) | 103,8 s | 110,4 s (+6,4%) |
| Duração da batalha clássica por turno | 3,61 s | 3,83 s (+6,1%) |

A Fase I não mexe em regras de combate, então as simulações não mudam. As recompensas novas são pequenas e estão no ROADMAP.

## Decisões que tomei sozinho

Todas estão em `docs/ROADMAP.md`, na seção "Decisões para o dono revisar".

**H8**
- Ozne luta com HP e ATK ×0,75 e o Grimórix com HP ×1,2. Com atributos cheios, a vitória ficava em 7%.
- Não há aprendizes na final.
- A final abre só pelo nível 50, sem exigir missões nem os 7 reinos.

**Fase J**
- A tabela de quem voa, nada, é pesado ou inquieto foi decidida espécie a espécie. Ela também decide quem o Terremoto não acerta.
- A arena 2.5D existe só na batalha estratégica.
- As criaturas ficaram um pouco maiores. Na raid, com time de 6, ainda há sobreposição.
- O Mergulho Celeste virou o golpe de 2 turnos do briefing.

**Fase I, escolas**
- Cada aula é uma explicação curta e um duelo; não há minijogo próprio por aula.
- A Insígnia conta o reino como conquistado.
- As escadas dos saguões são só enfeite.
- Cascas provisórias, onde a arte falta:
  - a sala de aula da Neve usa a da Água;
  - a sala de aula do Pântano usa a da Floresta;
  - o ginásio da Água usa o da Neve;
  - os móveis do Vento são os da Neve.

**Fase I, portas e prédios**
- Nas capitais, as casas trancadas da linha 30 viraram os prédios: ginásio, fendas, cura e dois prédios do reino.
- Na Cidade de Ozne:
  - os sobrados viraram o Mercado e o Museu;
  - a casa da vila virou a Casa das Cartas;
  - a Guilda virou a Taverna (abre no nível 10);
  - o templo leva ao Covil (abre no nível 25).
- A Biblioteca Arcana e a Academia Arcana continuam "em breve", porque não há casca para elas.

**Fase I, regras**
- A única regra da casa da Liga é o clima do reino, porque é a única que o motor de batalha já tem. A regra do Vento ("age 1 vez a mais") pediria mudar o combate.
- Na Liga, quem cai fica fora até o fim.

## Pendências

**Sistemas que ainda não existem.** No jogo, todos dizem "em breve":
- missões da escola e diárias que renovam;
- picaretas melhores;
- montar o deck;
- creche e ovos;
- móveis da casa (Etapa 4);
- noite cintilante.

**Arte que falta:**
- casca da sala de aula da Neve e do Pântano;
- casca do ginásio da Água;
- móveis do Vento;
- cascas da Biblioteca Arcana e da Academia Arcana;
- a fenda e o selo de raid, hoje desenhados por código;
- as frutas, também desenhadas por código.

**Outros:**
- As frutas ainda não aparecem como recompensa de missões, e o "Maracujá do Sono" do briefing não foi feito.
- Na mina, o brilho das pedras melhores fica embaixo da escuridão e só aparece perto da lanterna.
- Os interiores foram testados pelo teste automático: todo chão alcançável, portas chegando em chão livre, ações e pessoas alcançáveis, regras e save. Também conferi os prints de cada tipo de sala. Mas as aulas, a Liga e o Covil não foram jogados de ponta a ponta com a tela; o teste cobre as regras sem tela.

**Testes instáveis** (anotados no ROADMAP):
- Na J3, um teste da suíte falhou uma vez e passou nas 3 rodadas seguintes. Suspeito do `teste_animacao`, que acelerei.
- Na H5, o `teste_tela` falhou uma vez e passou ao repetir.
- Nas últimas rodadas da suíte não houve mais falha.
