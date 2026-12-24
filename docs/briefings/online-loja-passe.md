# Místicos Online: ginásios, loja, montarias e passe

> **Situação: servidor, passe e loja de skins são só plano**, até o dono dizer "vamos com o online".
> Não crie botão, tela nem campo de save dessas partes antes disso.
> **Já no jogo, sem internet (pedido do dono, dezembro de 2026):** ginásios de rua (as Torres), as cores, o ânimo, os Lumes, as
> 4 montarias (preços em `jogo/data/montarias.json`) e a batalha em tempo real, contra magos do próprio jogo. O que vale é o que está em `jogo/data/ginasios.json` e
> `jogo/scripts/core/ginasios.gd`: **7 Ordens**, uma por inicial, escolhidas ao começar (as 3 Ordens do texto abaixo foram trocadas).

Ideias do dono: servidor com vários jogadores; loja de skins (mago, criaturas, casa, móveis); montarias que
aumentam muito a velocidade, com uma vassoura que plana como a mais cara; moeda ganha dominando ginásios, com
limite por dia; passe pago que aumenta os limites e acelera o jogo. O resto são propostas para completar.

## 1. A ideia em uma frase

Você **domina ginásios** para ganhar **Lumes**, gasta os Lumes em **visual e montarias**, e o **passe** acelera
quem quer ir mais rápido, **sem comprar vitória**: nos duelos entre jogadores as ligas de 1.000 e 2.000 de PM igualam todo mundo.

## 2. Ginásios dominados

Usa o que já existe: os 7 ginásios dos reinos e as três ligas de duelo: 1.000, 2.000 e sem limite de PM (`core/runas.gd`).

- **Ordens.** No nível 10 o jogador escolhe uma de três: **Aurora**, **Maré** ou **Crepúsculo**. O ginásio pertence a uma Ordem.
- **Guardiãs.** Cada ginásio tem 5 vagas. O jogador deixa 1 criatura por ginásio, em até 5 ginásios ao mesmo tempo. Ela fica fora do time enquanto defende.
- **Liga da semana.** Cada semana o ginásio usa uma liga (1.000, 2.000 ou sem limite de PM). É aqui que o IV 0/15/15 vira ouro.
- **Ânimo.** A guardiã começa com 100 e perde 4 por hora, mais 25 a cada derrota. Com 0 ela volta para casa. Aliados dão frutas para recuperar.
- **Várias arenas por ginásio.** Com muitos jogadores, 7 ginásios não bastam. Cada um terá salas de até 50 jogadores ativos.

### Lumes (a moeda)

| Fonte | Sem passe | Com passe |
|---|---|---|
| Cada hora com 1 guardiã de pé | 4 | 4 |
| Vencer um ginásio inimigo | 5 | 5 |
| Dar fruta a uma aliada | 1 (até 5 por dia) | 1 (até 5 por dia) |
| **Limite por dia** | **60** | **100** |

- Os Lumes caem **de hora em hora**, sem esperar a criatura ser derrotada.
- Com 3 guardiãs por 5 horas o jogador comum já chega aos 60.
- O que passa do limite do dia vira Aço Negro, para dominar nunca ser perda de tempo.

## 3. Montarias

Hoje o mago anda a 0,15 s por casa, cerca de 6,7 casas por segundo. Montado, cada casa conta **menos** para os ovos,
mas o total por minuto ainda sobe. A regra é: **a montaria nunca passa de +50% de ovos por minuto**.

| Montaria (nome provisório) | Velocidade | Cada casa conta | Ovos por minuto | Preço em Lumes |
|---|---|---|---|---|
| Javali de Musgo | ×1,4 | 0,90 | +26% | 600 |
| Cervo Rúnico | ×1,7 | 0,80 | +36% | 1.400 |
| Tapete de Névoa | ×2,0 | 0,70 | +40% | 2.600 |
| **Vassoura Cometa** | **×2,5** | **0,60** | **+50%** | **5.000** |

**Vassoura Cometa**
- **Plana a meia altura.** O corpo sobe cerca de 14 px, a sombra fica no chão, o balanço é suave e deixa um rastro de faíscas que muda com a skin.
- **Passa por cima** de água, arbustos, cercas baixas, pedras pequenas e penhascos de um nível. **Não passa** por prédios, muralhas, portões de história nem reinos fechados.
- **Captura em voo.** Voar sobre a grama alta encontra criaturas como andar. Dá um rasante e a captura começa sem desmontar.
- **Pousa sozinha** ao falar com alguém, minerar ou entrar numa porta. Dentro de prédio todo mundo anda a pé.
- Quem joga sem passe chega nela em cerca de 84 dias; com passe, em 50.

No código: `_duracao_passo()` ganha o multiplicador da montaria, `Ovos.andar()` recebe o peso da casa e `mapa.passavel()`
ganha uma versão "planando" que ignora só a lista de obstáculos baixos.

## 4. Loja das Skins

- **Mago:** trajes, chapéus, capas e rastros. Os 26 trajes de hoje continuam como estão; a loja só soma novos.
- **Criaturas:** visual por espécie, sem mudar status. Cintilante continua sendo **só** de encontro, nunca vendido.
- **Casa:** fachadas, papel de parede, piso, janela com vista e música ambiente.
- **Móveis:** conjuntos temáticos.
- **Batalha:** animação do selo, moldura de carta, entrada em campo e pose de vitória.
- **Vitrine:** 6 itens do dia e 2 da semana, com prévia andando antes de comprar. O que sai da vitrine **volta**, com data escrita.

| Faixa | Lumes |
|---|---|
| Móvel ou rastro | 80 a 200 |
| Skin de criatura | 250 a 500 |
| Traje completo | 400 a 900 |
| Fachada de casa | 700 a 1.200 |

## 5. Passe do Grimório

Temporada de 6 semanas, 50 páginas. A trilha grátis existe e é boa; a paga vem por cima.

**A paga dá:**
- Multi-incubadora: +1 vaga fixa e 3 ovos de uma vez. O encaixe é `Ovos.fixas_livres`.
- +25% de XP do mago e das criaturas.
- Encontros raros: chance de Cintilante ×1,5 e rara ou épica ×1,25, só no mundo.
- Limite de Lumes de 60 para 100 por dia.
- **A Vigília é o carro-chefe do passe** (ideia do dono, 23/12: "um diferencial terrível"), junto com as skins. Sugestão: 1 a 2 horas por
  dia de graça, para todo mundo provar; a noite inteira (até 12 horas) só com o passe. Os limites que já existem continuam valendo para os dois:
  captura da Vigília rende 1/4 da Essência Mística, ovo não choca e ela não vence batalha. Assim quem paga poupa tempo, mas não pula as provas.
  Hoje, no jogo do dono, ela segue liberada por inteiro.
- Uma busca extra no Rastreio por dia.
- Um traje que evolui nas páginas 1, 20 e 50, e 1.000 Lumes ao longo da trilha.

**A paga não dá:** criatura exclusiva, IV maior, PM extra, vantagem em duelo entre jogadores.

**Regras que evitam arrependimento:** quem compra no meio recebe tudo das páginas já feitas; o passe acaba em cerca de
40 minutos por dia; o aviso de fim de temporada aparece 7 dias antes.

## 6. Cuidado com a lei

Desde 17/03/2026 vale no Brasil a Lei 15.211/2025 (ECA Digital). Ela veda **caixa de recompensa paga** em jogo
direcionado a crianças e adolescentes ou que eles provavelmente acessem. Um jogo de criaturas entra nesse caso.

- **Nada sorteado por dinheiro.** Baú do Tesouro, ovo e Baú Espiritual continuam ganhos jogando e **ficam fora** da trilha paga e da loja paga. Na trilha paga todo prêmio é fixo e visível antes.
- Se um dia Lumes forem vendidos por dinheiro, eles não podem comprar nada sorteado.
- **Ponto a confirmar:** a multi-incubadora e o bônus de encontros raros do passe não sorteiam nada sozinhos, mas aceleram sorteios. Perguntar ao advogado se isso é aceito.
- Prever idade, conta de responsável e reembolso.
- **Falar com um advogado antes de cobrar.** Isto é uma leitura de resumos, não do texto completo da lei.
- As artes e músicas precisam de licença de uso comercial confirmada, inclusive as geradas por IA.

Fontes: [Agência Senado](https://www12.senado.leg.br/noticias/materias/2026/03/17/eca-digital-para-protecao-on-line-de-criancas-e-adolescentes-entra-em-vigor),
[Machado Meyer](https://www.machadomeyer.com.br/pt/inteligencia-juridica/publicacoes-ij/direito-digital/estatuto-digital-da-crianca-e-do-adolescente-lei-n-15-211-2025-entra-em-vigor-em-17-de-marco-de-2026).

## 7. O que deixa o jogo absurdo com mais gente

Em ordem de efeito por esforço:

1. **Fendas em grupo.** As raids já existem com aprendizes; trocar aprendizes por amigos é a maior diversão pelo menor trabalho.
2. **Guerra dos Reinos.** A Ordem que terminar a semana com mais ginásios num reino dá a todos os membros +10% do elemento dele.
3. **Trocas entre amigos.** O IV é sorteado de novo na troca, para ninguém vender criatura perfeita. Limite por dia.
4. **Duelos ranqueados por liga.** Temporadas em 1.000, 2.000 e sem limite, com título e moldura.
5. **Visitar casas.** A casa já é editável; visitantes deixam curtidas e um presente por dia.
6. **Chefe do mundo.** Uma vez por semana, com a vida somada do servidor inteiro.
7. **Guildas.** Salão decorado em conjunto, missões semanais e uma fenda só delas.

### 7.1 Arena com defesa (O2, aprovada em 24/12)

Duelo contra outro mago **sem os dois precisarem estar ligados na mesma hora**.

- **Defesa.** O mago deixa 3 criaturas, a formação e um deck de 12 cartas. As criaturas continuam livres para o resto do jogo: a defesa é uma cópia.
- **Ataque.** A tela mostra 3 rivais de força parecida: um mais fácil, um igual e um mais forte. São 5 ataques por dia, e o mais forte vale mais pontos.
- **Quem joga pela defesa** é o computador, com a mesma esperteza para todos. Por isso a defesa perde mais do que ganha, e perder na defesa tira só metade dos pontos.
- **Troco.** Quem foi atacado vê a luta gravada e tem 24 horas para dar o troco, sem gastar ataque do dia. Troco não gera outro troco.
- **Ligas** de 1.000, 2.000 e sem limite de PM, uma por semana. Temporada de 4 semanas, com prêmio de visual e título, nunca de força.
- **Contra combinação:** o mesmo rival só vale pontos uma vez por dia.
- **Conferência:** o jogo envia só as jogadas; o servidor refaz a luta com `DueloPvp.conferir` e ele mesmo dá os pontos.

**Pronto quando:** dois celulares atacam a defesa um do outro, veem a gravação e uma gravação alterada é recusada.

### 7.2 Raid em grupo e Guerra das Ordens (O4, aprovada em 24/12)

**Raid em grupo**
- Até 4 magos na mesma fenda, por convite de amigo ou código de 5 letras. Lugar vazio é ocupado por aprendiz, como hoje: ninguém fica sem jogar por falta de gente.
- Cada um leva 3 criaturas. A vida do chefe cresce com o número de magos, medida para o grupo de 4 ter perto da mesma chance de quem joga com aprendizes.
- Cada mago recebe o seu prêmio e tem a sua chance de captura. Ninguém disputa o prêmio com o amigo.
- Quem cair da internet é trocado pelo automático e pode voltar em até 3 minutos.

**Guerra das Ordens**
- Uma hora por semana, sábado às 20h, com um segundo horário no domingo às 15h. Cada mago vale em um dos dois.
- As 7 Ordens disputam as torres dos reinos. Torre tomada vale ponto a cada minuto em pé, então defender conta tanto quanto atacar.
- **Ordem pequena não sai perdendo:** o ponto é dividido pelo número de magos ativos da Ordem.
- Prêmio: a Ordem vencedora veste a cor dela na praça por uma semana, e todo participante ganha Lumes e baú. Nada de força extra.

**Pronto quando:** 4 aparelhos terminam uma raid juntos com um deles caindo no meio, e uma guerra de teste com 50 magos fecha a conta de pontos certa.

## 8. Servidor

**Princípio:** o servidor decide, o jogo só mostra. Hoje o save fica no aparelho e é fácil de editar. Online, captura,
IV, prêmios, Lumes e compras são sorteados e gravados **no servidor**.

- **Recomendação:** [Nakama](https://heroiclabs.com/docs/nakama/client-libraries/godot/), servidor de jogos de código aberto com cliente oficial para Godot 4, mais um banco Postgres. Traz contas, amigos, grupos, ranking e chat. O site do jogo continua na Vercel.
- **Movimento:** o cliente envia a posição algumas vezes por segundo; o servidor confere se a velocidade é possível para aquela montaria.
- **Salas:** cada reino em canais de até 50 pessoas.
- **Pagamento:** só por provedor (Pix e cartão). O servidor libera o passe depois do aviso do provedor, nunca pelo cliente.

| Tabela | Guarda |
|---|---|
| `contas` | id, apelido, ordem, idade confirmada, criada em |
| `magos` | conta, nível, dados do progresso, versão do save |
| `criaturas` | id, dono, espécie, IV, nível, origem, onde está |
| `carteira` | conta, saldo de Lumes, Lumes de hoje, dia |
| `extrato` | toda entrada e saída de Lumes, com motivo; nunca se apaga |
| `ginasios` | id, reino, canal, ordem dona, liga da semana |
| `guardias` | ginásio, criatura, ânimo, desde quando |
| `posses` | conta, item da loja, comprado em |
| `passes` | conta, temporada, página, pago ou não |
| `pagamentos` | id do provedor, conta, valor, situação |

**Contra trapaça:** limite por conta e por aparelho, extrato conferível, uma guardiã por conta em cada ginásio, e a
criatura só existe num lugar por vez.

## 9. Ordem quando o dono disser "vamos"

| Fase | Entrega | Pronto quando |
|---|---|---|
| 0 | Contas e save na nuvem, com cópia do save atual | entrar no PC e no navegador com o mesmo progresso |
| 1 | Sorteios e prêmios no servidor | editar o save local não muda nada |
| 2 | Ver outros jogadores andando, balões de emoção | 50 pessoas num canal sem travar |
| 3 | Ordens, ginásios e Lumes | uma semana de teste fechado com os limites funcionando |
| 4 | Loja e montarias, vassoura por último | todo item com prévia; ovos dentro do limite de +50% |
| 5 | Arena com defesa (7.1), raid em grupo e Guerra das Ordens (7.2), trocas | os "pronto quando" de 7.1 e 7.2 |
| 6 | Passe, **primeiro só a trilha grátis**; a paga depois da revisão jurídica | |

## 10. O que já está pronto para isso

- **Duelo entre jogadores (O1):** `jogo/scripts/core/duelo_pvp.gd`. Os dois lados usam as mesmas regras, cada luta é gravada (até uns 4 KB)
  e o servidor refaz a luta para conferir. 500 lutas deram o mesmo fim no PC e no navegador. Não tem tela nem botão.
- As regras ficam em `jogo/scripts/core/`, separadas das telas. Podem ser levadas ao servidor sem refazer o jogo.
- Duelos com teto de PM, que igualam quem paga e quem não paga.
- `Ovos.fixas_livres` já aceita mais incubadoras.
- Trajes, móveis e casa já leem JSON, então a loja só acrescenta itens.
- Os 7 ginásios, a Liga e as fendas já têm mapa e batalha.

## 11. Decisões que são do dono

1. Preço do passe e se Lumes também serão vendidos ou só ganhos jogando. Sugestão: **só ganhos**, mais simples e mais justo.
2. Nomes finais: Lumes, as três Ordens e as montarias.
3. Quem tem save hoje leva tudo para o online ou começa do zero com um prêmio de fundador. Sugestão: **começar do zero com prêmio**, porque o save local pode ter sido editado.
