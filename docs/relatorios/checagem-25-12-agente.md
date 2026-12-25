# Checagem completa do Místicos: o que falta (25/12/2026)

Como conferir os números: todos os scripts estão em `/tmp/claude-0/s/482781382079/scratchpad/agentes/` (chamados aqui só pelo nome) e rodam da pasta `agentes/copia/jogo` com `$G --headless --path . --script ../../<nome>.gd`. Caminhos de código são relativos a `/home/user/yugi-mon/jogo`. Prints novos em `agentes/prints/`. "Não medi" marca o que é opinião. Os 81 testes do jogo foram rodados: todos passam.

**Versão medida:** commit `f055528`; as linhas citadas são dele. Às 04:39 de 25/12 já havia mudança em andamento na pasta (nível de chegada das criaturas, Pó mais caro e marcas valendo pela dificuldade). Copiei essa versão para `agentes/nova/jogo` e repeti a carreira: saídas `n5_*.txt`. Onde muda algo, digo "**com a mudança em andamento**".

Limite de todas as simulações: quem joga é o botão Auto, com time comum/incomum/raro sorteado. Um jogador que escolhe golpes e fraquezas tende a vencer mais. Na carreira, o time entra inteiro em cada luta (não conta poção).

---

## 1. Resumo: a verdade

1. O jogo tem muito conteúdo e funciona. Os primeiros 30 níveis entregam algo novo quase o tempo todo.
2. O melhor combate é o dos ginásios: desviar leva a vitória de 53% para 90% (nível 6). As sagas também cobram o time certo.
3. O que mais se faz, lutar na grama, não tem risco nenhum: o Auto vence 95 a 100% do nível 15 ao 60.
4. O conteúdo acaba antes do jogador: o último sistema novo abre no 40, e o último evento no 50 (Ozne). Os níveis vão até 80.
5. "Competitivo" hoje é só aparência: o Circuito não tem tabela, os rivais não pontuam, e o topo sai no Auto em cerca de 24 séries de 140.

**Os 5 maiores buracos**
- **A. O progresso do dono pode sumir** (N1): save cortado vira "Aprendiz nível 1" gravado por cima, e "Novo jogo" apaga sem perguntar.
- **B. A luta comum não pede decisão, e o time chega ao topo no meio do jogo** (N2, N21).
- **C. Depois do 40 não há o que perseguir, e o mapa para de dizer o que fazer** (N3, N4).
- **D. Não existe competição de verdade, nem contra o jogo** (N5, N6, N7).
- **E. A recompensa não segue o esforço** (N8, N9, N10): mina parada paga mais que lutar, raid 5★ dá menos XP que uma luta de grama, e o Pó sobra aos milhões.

---

## 2. Linha do tempo do jogador

Lutas contadas só com grama (`p5b.gd`, 3 carreiras: fogo, água, floresta). Missões, ginásios e raids dão XP a mais, então na prática os níveis vêm **antes** disso.

| Nível | Lutas até aqui | O que vive | Onde esfria |
|---|---|---|---|
| 1 a 7 | 7 a 10 | Primeira captura, Rotina (2), Totens (3), Oficina (4), Ginásios (5), Semana (6), Árvore (7) | **Rápido demais**: seis sistemas em até 10 lutas (N14) |
| 10 | 20 a 24 | Vigília (10), Guilda (11), Circuito (12). Já tem ~18 linhas de criatura | Meta "Termine 3 séries do Circuito" sem Circuito aberto (B2) |
| 15 a 20 | 77 a 240 | Sagas (14), Espíritos (15), fenda de treino (18). ~60 linhas pegas no 20 | Melhor fase do jogo |
| 20 a 29 | 240 a 820 | Desafio do Mês (25), Reino de Brumávia (18), Durmont (25) | Só 1 raid por semana, mas a meta e a Oficina pedem várias (B3, N13) |
| 30 a 35 | 820 a 1.170 | Raids, Rastreio, lendária na grama, último reino (33), sagas do 30 e 33 | **O time chega ao nível 50 com o mago no 30 a 33** (N21) |
| 40 | ~1.600 | Ermo de Umbra, Fenda Mítica, última saga (a penúltima é no 36). ~85 linhas pegas | Último sistema novo do jogo |
| 40 a 50 | 1.600 a 2.720 | Raid 5★ e Ozne no 50 | Nada abre do 41 ao 49; Ozne é uma luta |
| 50 a 60 | 2.720 a 4.230 | Mais um espaço de Espírito no 60 | HUD só diz "Use o Portão dos Reinos". Do 40 ao 60: 4 a 7 linhas novas em ~2.600 lutas |
| 60 a 80 | (não simulei) | Classes no 65 e 80, talento no 75 | Pede 1,16 milhão de XP, mais que tudo até o 60 (1,09 milhão) |

Tempo de tela da luta comum com captura, no Auto (`p3_tempo_luta.gd`): nível 10, 33 s em ×1 e 15 s em ×3; nível 45, 37 s e 22 s. Não inclui andar nem o painel final. Duelo: 106 s em ×1 e 37 s em ×3. Raid: 196 s em ×2 e 148 s em ×3 (`p8t.gd`, uma luta de cada).

---

## 3. Achados, do mais grave ao menos grave

### N1. O progresso não tem proteção · Save · tamanho pequeno · completo
- **Hoje:** o save é um arquivo só, escrito direto por cima, sem cópia. Se for cortado (queda de luz, navegador fechado no meio), o jogo começa do zero e **grava por cima**.
- **Prova:** `scripts/core/jogador.gd`, `salvar()` abre com WRITE e grava. `p2_save_quebrado.gd`: save de nível 47 com 1.234.567 de Aço, cortado em 40 letras. O menu ainda mostra "Continuar" (`scripts/ui/menu.gd:142`), o mundo cria `Jogador.novo("Aprendiz", "fogo")` (`scripts/ui/mundo.gd:171-173`) e, ao salvar, o arquivo fica "Aprendiz, nível 1". "Novo jogo" também grava por cima no botão "Começar a jornada" (`menu.gd`, `_comecar()`); o único freio é uma linha de aviso. Não há tela de exportar nem importar, então PC e navegador são dois jogos separados.
- **Por que atrapalha:** perder centenas de horas faz largar o jogo de vez. É também a base de qualquer competição.
- **Mudança:** gravar em `.tmp`, conferir e trocar, guardando as 3 últimas cópias boas. Save ilegível abre "Recuperar a cópia de tal hora", nunca um jogo novo. "Novo jogo" com save existente pede `JanelaSim`. Botões "Salvar em arquivo" e "Carregar arquivo" nas Opções.
- **Efeito:** nenhuma perda total, e o dono passa a jogar o mesmo save nos dois lugares.

### N2. A grama não tem risco · Luta comum · médio · divertido
- **Hoje:** apertar Auto ganha sempre.
- **Prova:** `p5b.gd`, saídas `p5b_*.txt`: vitória no Auto de 90 a 100% até o nível 12 e **95 a 100% do 15 ao 60**, em 3 a 7 turnos. São milhares de lutas iguais. Nos testes do próprio jogo, com times montados no mesmo nível, dá 78 a 86%. **Com a mudança em andamento** (`n5_*.txt`) continua: 88 a 100% do 15 ao 60, e 96% ou mais do 25 em diante.
- **Por que atrapalha:** fraqueza, carta e troca deixam de importar no que ocupa a maior parte do tempo.
- **Mudança:** não apertar todas as lutas. A partir do nível 15, 1 encontro em 8 é um **selvagem Alfa**, avisado antes: 3 níveis acima do time, um golpe carregado que mostra a hora de se defender, e uma regra curta ("só leva dano forte do elemento que o vence"). Alvo no `teste_especies`: Auto 60 a 70%, jogando na mão 85% ou mais. Paga 3× e tem IV mínimo 8.
- **Efeito:** uma luta de verdade a cada poucos minutos, sem cansar nas outras. Mexe em balanceamento, então precisa do sim do dono.

### N21. O time chega ao topo no meio do jogo · Progressão · médio · viciante
(Vem logo depois do N2 em gravidade.)
- **Hoje:** a criatura ganha nível pela luta sem depender do nível do mago, e passa dele cedo.
- **Prova:** `p5b.gd`: nível médio do time de 24 a 26 com o mago no 20, 47 a 50 no 30 e 50 a 54 no 35. O dono já reclamou disso ("sem esforço nenhum tenho diversos no PM máximo", registrado em `data/progressao.json`, em andamento). **Com a mudança em andamento a melhora é pequena:** 25 a 28 no 20, 42 a 44 no 30, 48 a 49 no 35 e 50 no 40. Baixar o nível de chegada e encarecer o Pó (de 11.140 para 34.061 do 1 ao 40) quase não pesa, porque quem sobe o time é o XP da luta.
- **Por que atrapalha:** do 35 ao 80 o time não cresce mais, e nenhuma vitória parece aproximar de algo.
- **Mudança:** mexer no XP, não só no Pó: a criatura que passa de 5 níveis acima do mago ganha 25% do XP, e a que está abaixo ganha 150%. Alvo: 25 no mago 20, 35 no mago 30, 40 no mago 35, 50 no mago 50.
- **Efeito:** o time cresce junto com o mago até o 50, e treinar uma criatura nova rende mais. Precisa do sim do dono.

### N3. Depois do 40 acabou a novidade · Fim de jogo · grande · viciante e completo
- **Hoje:** o último sistema abre no 40, a última saga no 40, Ozne no 50. O mago vai até o 80.
- **Prova:** `data/passos.json` (14 passos, o último é `ermo`, nível 40). XP acumulado (`p6.gd` e `data/progressao.json`): 392 mil no 40, 1,09 milhão no 60, 2,25 milhões no 80. `p5b.gd`: do 40 ao 60 são ~2.600 lutas de grama e só 4 a 7 linhas novas (~85 para ~91).
  Depois do 50 há um prêmio a cada 5 níveis, que o próprio dado chama de simbólico (`recompensa_5_niveis`: 3 Selos de Ouro, 1 chá, 1 vela, 1 Gema).
- **Por que atrapalha:** o jogador mais fiel é o que recebe menos.
- **Mudança:** uma **Torre sem Fim** no 45: andares cada vez mais fortes, regra sorteada pela semana (reusa as regras de `data/desafio_mes.json` e o motor do Desafio), recorde guardado e prêmio a cada 5 andares. Mais um marco nos níveis 45, 55, 65, 70 e 75 (traje, efeito de captura, moldura, segundo companheiro no mapa).
- **Efeito:** um objetivo que não acaba e que serve de placar (N7).

### N4. O objetivo some da tela · Mapa · pequeno · viciante
- **Hoje:** com as missões feitas, o pergaminho diz "Use o Portão dos Reinos para viajar (7 reinos abertos)", para sempre.
- **Prova:** `scripts/ui/mundo.gd:1387-1392`; print `agentes/prints/55_mundo.png`. O Livro diz "Nenhuma missão em aberto" numa página vazia (`55_diario.png`).
- **Por que atrapalha:** no fim do jogo há muito para fazer (Desafio do Mês, torres, Circuito, mítica da semana, Mural), e a tela aponta para nada.
- **Mudança:** sem missão, o pergaminho mostra o **mais perto de acabar** entre: metas da semana, próximo prêmio do Circuito, Fenda Mítica da semana, andar do Desafio e nó do Mural ao alcance. Toque leva até lá. A conta "Quase lá" já existe para as conquistas.
- **Efeito:** sempre há um próximo passo de poucos minutos.

### N5. O Circuito não é uma competição · Circuito · médio · competitivo
- **Hoje:** 7 divisões sem ninguém disputando com você. Sem tabela, sem pontos dos rivais, prêmio da temporada só de título.
- **Prova:** `55_circuito.png`; `scripts/ui/tela_circuito.gd` só mostra os 5 rivais da série e as divisões. `p4_circuito.gd` (70 duelos por divisão, ±5 pontos), no Auto:
  - Plena (até 2.000), nível 35: 81, 81, 77, 79, 79, 79, 79% da Vela à Eclipse. **Subir de divisão não muda nada.** Causa: `scripts/core/runas.gd:93-99`, `pm_alvo` tem o teto da liga como limite, e o time do jogador já está nele. A Plena vale 2 das 5 semanas.
  - Crescente, nível 20: 80 para 61%. Aberta, nível 45: 80 para 71%. Aqui a divisão pesa.
  - Temporada: 22 séries até a Eclipse e 27 até o teto. Há 140 séries pagas (4 por dia, 35 dias). Dá **6 ou 7 dias dos 35**, sem escolher um golpe.
- **Mudança:** (1) tabela de 20 magos do jogo por divisão, com pontos que sobem todo dia por sorteio fixo da data; os 5 primeiros sobem, os 5 últimos descem. (2) Nas ligas com teto, a divisão mexe em deck, estilo e `FORCA_RIVAL` em vez de PM. (3) Alvo no Auto: 80% na Vela, 45% na Eclipse. (4) Prêmio da temporada por divisão: traje, moldura e estandarte para a casa.
- **Efeito:** a temporada dura os 35 dias e jogar na mão vale a pena.

### N6. Rivais não crescem · Rivais · médio · competitivo
- **Hoje:** o rival está sempre no seu nível, com o mesmo time, e não guarda nada além de vitórias e derrotas.
- **Prova:** `scripts/core/rivais.gd` e `data/rivais.json` (time fixo, `nivel_rel` de -2 a +4). O quadro da escola tem pontos fixos 6, 4 e 2 (`data/interiores.json:121` em diante; `scripts/core/escola.gd:125-131`): quem vence 7 duelos é o primeiro para sempre.
- **Mudança:** escolher 3 rivais nomeados (Vela, Darian e um da outra Ordem) com nível próprio que sobe a cada semana, time que troca a carta que você mais explorou, e uma fala que cita o último placar. Um duelo marcado por semana com cada um.
- **Efeito:** alguém para vencer pelo nome. Não medi.

### N7. Nada do que você faz vira recorde · Placares · médio · competitivo
- **Hoje:** só três recordes no jogo inteiro: sequência de vitórias, dias seguidos e a brincadeira da festa.
- **Prova:** busca por `recorde` em `scripts/`: `sequencia.gd`, `rotina.gd`, `festas.gd`. A Ficha mostra dois (`scripts/ui/tela_ficha.gd:511` e `:524`). Raid, torre, Desafio, saga e Ozne não guardam tempo nem rodadas.
- **Mudança:** aba "Recordes" na Ficha: menor número de rodadas em cada raid (por estrela), torre mais rápida, desvios perfeitos seguidos, estrelas de cada Desafio do Mês, melhor divisão de cada temporada, Ozne em menos rodadas. No fim da luta, "Novo recorde!" e a diferença para o anterior.
- **Efeito:** motivo para repetir a mesma luta melhor. É a primeira peça competitiva que não precisa de servidor.

### N8. Ficar parado rende mais que jogar · Economia · médio · divertido
- **Hoje:** o Aço vem da mina e da Vigília. Lutar quase não conta.
- **Prova:** `p5b.gd`: ~70 de Aço por luta do nível 33 em diante. Com 22 a 37 s de luta mais o caminho (suponho 20 s, não medi), são cerca de 4 a 6 mil por hora. A pedra amarela dá ~20 mil por hora e uma noite de Vigília ~160 mil (medida oficial no `CLAUDE.md`; por batida, `data/mineracao.json`: 30 de Aço a cada 7 s, ou 15 mil por hora sem melhoria). **A mina rende 3 a 5 vezes a grama.** O Mural da Oficina custa 13,43 milhões ao todo.
- **Mudança:** do nível 25 em diante, Aço da grama × 2, e × 3 nos Alfas do N2, com o `teste_economia` conferindo. A mina continua sendo a maior fonte, mas perto de 2 para 1.
- **Efeito:** o tempo mais ativo deixa de ser o pior pago.

### N9. Raid paga menos XP que uma luta de grama, e perder custa o pergaminho · Raids · pequeno · divertido
- **Prova:** `scripts/core/raids.gd:390` e `:396`: 40 de XP por estrela para as criaturas e 30 para o mago. Raid 5★ = **150 de XP de mago**. Luta de grama no nível 50: 15 + 3 × 50 = **165** (`scripts/core/campanha.gd:366`). A raid dura 2,5 a 3,3 min; a luta, meio minuto. A derrota escreve "O pergaminho foi perdido" (`raids.gd`, mesmo trecho), e só há 1 grátis por dia.
- **Mudança:** 200 de XP de mago e de criatura por estrela (5★ = 1.000). Primeira derrota do dia devolve o pergaminho.
- **Efeito:** raid volta a ser o ponto alto da sessão. Aço (800 por estrela) já está bom.

### N10. O Pó Arcano sobra aos milhões · Economia · pequeno · completo
- **Hoje:** o Pó só serve para fortalecer até o 40.
- **Prova:** `scripts/core/progressao.gd:75` é o único gasto. Levar uma criatura do 1 ao 40 custa 11.140 (`p6.gd`); com a mudança em andamento, 34.061. Sobra em `p5b.gd`, com o time de três sempre no máximo: ~650 mil no nível 40 e **~2 milhões no 60** (1,85 a 2,17), ou seja, ~180 criaturas inteiras (ainda ~60 com o preço novo: em `n5_*.txt` sobram 1,8 a 2,2 milhões). E continua sendo prêmio de raid (300 por estrela), festa, conquista e baú.
- **Mudança:** dar três usos: trocar golpe sem gastar item (500), "polir" o IV de uma criatura em +1 ponto por semana (20 mil, aumentando) e tingir relíquia ou efeito de selo (só visual, 50 mil).
- **Efeito:** o prêmio volta a ser prêmio.

### N11. Uma festa por ano · Calendário · médio · viciante
- **Prova:** `data/eventos.json` tem só `inverno`, de 15/12 a 6/1. Depois disso, mais de 11 meses sem festa. O que sobra é o rodízio de 6 fins de semana de `data/semana.json`, que dá a volta em mês e meio e se repete.
- **Mudança:** mais três festas de 2 semanas (março, junho, setembro) reusando o motor (`festas.gd`: árvore, missões, loja), com cenário e música próprios. Criatura de festa só com arte aprovada pelo dono. E uma "volta" pequena de 3 dias no meio de cada trimestre.
- **Efeito:** sempre há algo com data a menos de 2 meses.

### N12. As conquistas pararam nos sistemas antigos · Conquistas · pequeno · viciante
- **Prova:** `data/conquistas.json`, 201 conquistas. Nenhuma fala de Circuito, Desafio do Mês, Maestria, sagas, Fenda Mítica, Ermo, torres, rush ou metas da semana. Lendárias param em 5 ("Voz das Lendas"), e `p5b.gd` vê 25 a 41 até o 60.
- **Mudança:** 30 conquistas para esses nove sistemas, com 5 títulos difíceis (3 temporadas na Eclipse, 36 estrelas em 3 meses, 20 torres num dia, 8 míticas, 25 lendárias).
- **Efeito:** cada sistema novo ganha uma meta longa.

### N13. Vazio de raids do 20 ao 29 · Raids e Oficina · pequeno · viciante
- **Prova:** raid normal só no 30 (`data/raids.json`, `nivel_min`), e o treino é 1 por semana (`scripts/core/raids.gd:104-106`). No Mural, a Picareta Azul (nível 20) pede 3 raids e a Bússola de Veios (22) pede 2 (`ferramentas/gerar_oficina.py:116`). Dá 2 a 3 semanas de calendário ou esperar o 30.
- **Mudança:** fenda de treino 1 por **dia** do 20 ao 29, com prêmio cheio só na primeira da semana. Resolve também o B3.

### N14. Sistemas demais nos primeiros minutos · Começo · pequeno · divertido
- **Prova:** `data/passos.json` abre um sistema em cada nível do 2 ao 7. `p5b.gd`: nível 5 em 3 lutas e nível 7 em 7 a 10. Com ~33 s por luta, são seis avisos em menos de 10 min de luta, antes mesmo do XP das missões.
- **Mudança:** manter o nível, mas soltar um passo novo só com o anterior feito **e** 5 lutas depois. Rotina e Totens primeiro; Oficina e Semana esperam.
- **Efeito:** o novato usa cada coisa antes da próxima. O plano do C6 ("um por vez") passa a valer no tempo, não só no nível.

### N15. Ginásio: muito bom, mas o time curto apanha · Ginásios · pequeno · divertido
- **Prova:** `p11_ginasio.gd` e `p11b.gd`, 60 lutas por linha, contra 2 a 4 guardiãs. Com 6 criaturas, nível 6: 53% sem desviar, 70% desviando de 6 em 10, 90% desviando de todos. Nível 25 e 50: 70 a 78%, 91 a 93% e 100%. **Com só 3 criaturas no nível 8: 16, 25 e 41%.**
- **Por que atrapalha:** o sistema abre no 5, quando o time de batalha é de 3. A tela não diz que faltam criaturas.
- **Mudança:** no botão de lutar, "Você tem 3 de 6 criaturas: leve mais 3" quando houver menos de 6. Do nível 5 ao 9, a torre mais perto tem só 2 guardiãs.
- **Efeito:** a primeira torre é vitória, não derrota. Do 25 em diante, quem desvia sempre não perde nunca: vale uma "torre de elite" por reino (ver T3 na lista competitiva).

### N16. Fenda Mítica aberta cedo demais · Míticas · pequeno · divertido
- **Prova:** log do `teste_miticas` em `agentes/logs/`: sozinho no nível 40, time de formas finais, **5%** de vitória. Com 3 Adeptos, 48% no 45 e 42% no 50. Abre no 40 (`data/raids.json`, `mitica.nivel`).
- **Mudança:** manter no 40, mas a tela diz a chance real em palavras ("Quase impossível sozinho: chame 3 aprendizes") e cada derrota da semana tira 10% da vida dela, como já é nas sagas.
- **Efeito:** a semana sempre termina em vitória para quem insiste.

### N17. Raid 4★ aparece antes da 3★ · Raids · pequeno · divertido
- **Prova:** `data/raids.json:22-26`: 3★ pede nível 35, 4★ pede 30. No 30 a 34, 14 de cada 74 fendas são 4★ (19%, `peso_estrelas`). `p8_raid_tempo.gd`: sozinho no 30, 1★ 85%, 2★ 55%, **4★ 18%**. Com 3 aprendizes no 31, 71%.
- **Mudança:** 4★ no 40 ou, se foi de propósito para dar lendária cedo, avisar "leve aprendizes".

### N18. Cinco famílias só saem de ovo, e o jogo dá pista falsa · Bestiário · pequeno · completo
- **Prova:** `p9_fontes.gd`: Punchar, Pebblow, Capodrop, Acornock e Iciclet só vêm do Ovo Incomum, 1 em 22 cada. São ~50 ovos incomuns, ou ~186 ovos no total, para ter as cinco. O Bestiário diz "Explore os reinos para descobrir quem se esconde nesta sombra" (`scripts/ui/tela_bestiario.gd:272`). O mesmo texto falso aparece nas 10 espécies de saga (`so_saga`).
- **Mudança:** texto certo por fonte ("Nasce de Ovo Incomum", "Prêmio de uma Saga"). E um Lutador visitante na grama aos sábados, 1 em 40.
- **Efeito:** dá para completar o Bestiário sabendo o que fazer.

### N19. Tipos com pouca gente · Conteúdo · grande · completo
- **Prova:** `p9_fontes.gd`, linhas achadas na grama por elemento (1º ou 2º): Dragão 27, Vento 20, Água 16, Fogo 15, Pedra 15, Pântano 13, Metal 13, Floresta 11, Neve 11, Elétrico 9, **Fantasma 3**, Neutro 2. Golpes: 30 a 36 nos antigos; Fantasma 11, Metal 10, Elétrico 8, **Dragão 7**. Ou seja, 27 linhas de Dragão dividem 7 golpes.
- **Mudança:** já dá para fazer: 6 golpes novos de Dragão, 4 de Elétrico e 4 de Metal. Faltam 4 a 5 linhas de Fantasma e 2 de Elétrico, só com arte aprovada pelo dono.
- **Efeito:** o time de Dragão deixa de lutar sempre igual.

### N20. O Desafio do Mês cabe em um dia · Desafio · pequeno · viciante
- **Prova:** `data/desafio_mes.json`: 12 andares, 36 estrelas, todos abertos em sequência. Um duelo dura 37 a 106 s, então vencer 12 andares de primeira leva de 7 a 21 min. Não medi quantas tentativas as 36 estrelas pedem.
- **Mudança:** 3 andares por semana, com recorde de rodadas por andar (N7).
- **Efeito:** o mês inteiro tem um motivo, não só o dia 1.

### Competitivo: o que dá hoje e o que só dá com servidor

**Sem servidor, do mais barato ao mais caro**
- **T1. Recordes pessoais** (N7).
- **T2. Tabela da temporada com os magos do jogo** (N5) e rivais que crescem (N6).
- **T3. Placar das Ordens:** a guerra das torres já roda de 10 em 10 min, mas nenhuma tela soma quem está ganhando (`scripts/ui/tela_ginasios.gd` só lista as torres do reino; `55_ginasios.png`). Mostrar torres por Ordem e um vencedor todo domingo, com prêmio para quem ajudou.
- **T4. Código de Desafio** (I1): um time de 3 com deck coube em 760 letras (`p13_desafio.gd`, sem enxugar os campos). Cola-se em qualquer conversa.
- **T5. Replay:** `scripts/core/duelo_pvp.gd` já grava e refaz a luta igual (`gravacao()` e `repetir()`), e `teste_duelo_pvp` passa. Falta a tela, e a classe não é usada por nenhuma tela hoje. O arquivo do replay também é a prova do recorde.
- **T6. Time da Semana** (I3): todos com o mesmo time emprestado; o código traz o resultado.

**Só com servidor:** placar de verdade entre pessoas, duelo ao vivo, torres disputadas por gente, trocas e raid em grupo.

**O que precisa estar pronto antes de dizer "vamos com o online"**
1. Save seguro e que muda de aparelho (N1).
2. Conta e o servidor refazendo cada luta com `DueloPvp.repetir`; o placar não pode acreditar no save, que é um JSON aberto.
3. Ligas com teto justas: hoje a Plena não separa ninguém (N5).
4. Regra escrita de que baú, ovo e fusão nunca custam dinheiro (O5).
5. Lutas de ginásio e raid também repetíveis (hoje só o duelo é).

---

## 4. Defeitos de verdade

| Código | Defeito | Passo para repetir |
|---|---|---|
| **B1** (grave) | Save cortado vira "Aprendiz nível 1" e é gravado por cima | `p2_save_quebrado.gd`. Ou: apague as últimas 40 letras de uma cópia do save, abra o jogo, "Continuar", salve |
| **B2** | Meta da semana "Termine 3 séries do Circuito" para mago de nível 10 e 11, com o Circuito fechado até o 12 | `p1_provas.gd`. `data/meta_semana.json:10` troca a meta no 10; `data/passos.json` abre no 12. Correção: `antes.nivel` = 12 |
| **B3** | Meta "Vença 2 raids" para mago de nível 20 a 29, que só tem 1 fenda de treino por semana. Trava a trilha Lutar em 2 de 3 | `p1_provas.gd`; `scripts/core/raids.gd:104-106`. Correção: `antes.nivel` = 30, ou N13. Só escapa quem passa do 30 na própria semana |
| **B4** | Na liga Plena, subir de divisão não deixa os rivais mais fortes | `NV=35 LIGA=plena` em `p4_circuito.gd`; `scripts/core/runas.gd:93-99` |
| **B5** | Bestiário manda procurar na grama criatura que só vem de ovo ou de saga | Bestiário com save novo, toque em Punchar ou Flickit; `scripts/ui/tela_bestiario.gd:272` |
| **B6** | "Novo jogo" apaga o save sem confirmar | Menu, Novo jogo, Começar a jornada; `scripts/ui/menu.gd`, `_comecar()` |
| **B7** (pequeno) | Duas conquistas com o mesmo nome, "Bom Ouvinte" (`lados_3` e `tipo_do_dia_10`) | `data/conquistas.json` |
| **B8** (pequeno) | A porta do Salão da Guilda abre no 10 e o aviso da Guilda só vem no 11 | `data/interiores.json:2183` e `:2190` contra `data/passos.json` e `data/guilda.json` |

N17 (4★ antes da 3★) pode ser intenção, por isso ficou fora da tabela.

---

## 5. Itens antigos sem resposta

| Item | Ainda faz sentido? |
|---|---|
| **T10** Potencial no lugar de IV | **Sim.** "IV 60%" segue sem explicação na tela Todas (`55_colecao.png`) e no Time. Barato |
| **T11** Neve que não esconde a grama alta | **Quase resolvido.** Medi a pintura: a neve cobre 16% da grama alta de Brasária contra 52% do chão comum. O teto pedido era zero na grama e 30% do chão. Só refazer para a festa do ano que vem |
| **V7** Copas e Torneio mensal | **Sim, junto do N5.** O Torneio segue 1 a cada 6 fins de semana. Uma copa por temporada usa o que já existe em `runas.gd` |
| **V8** Veio disputado | **Fraco.** Os magos andarilhos já disputam as torres na rua. Deixar para depois |
| **I1** Código de Desafio | **Sim, é o melhor dos antigos.** O motor existe (T4) |
| **I2** Cartão do Mago | **Sim, depois do I1**, porque o cartão leva o código |
| **I3** Time da Semana | **Sim**, depois do I1 (T6) |
| **I4** Enigma de Duelo | **Sim, subiu de valor**: é o remédio para o Auto que resolve tudo (N2). Uma luta por dia |
| **I5** Duelo Relâmpago | **Meio feito.** Já dá para lutar em tempo real com os magos da rua (`scripts/ui/andarilhos_ui.gd`, `duelar`). Falta só o rival desviar: `batalha_ginasio.gd` só tem esquiva do jogador |
| **I6** Sua torre, seu rival | **Sim, e ficou barato.** O nome de quem tomou já fica na guardiã (`scripts/core/ginasios.gd:352`). Falta recado, prazo de 24 h e os 50% |
| **I7** Grande Caçada | **Pode esperar.** As sagas já ocupam esse lugar |
| **X2** Vigília igual no passe | **Vale manter para depois.** Só importa com o online, mas a resposta certa é sim: o dono já disse que pagar para ganhar está fora |
| **X3** Vigília na grama no 10 | **Metade feita.** O passo abre no 10. Falta soltar repetidas sozinho, como opção |
| **O3** Duelo ao vivo | **Só com servidor.** Antes, os 5 pontos da seção 3 |
| **O5** Baús nunca por dinheiro | **Sim, custa uma frase.** Escrever já em `docs/briefings/online-loja-passe.md` |

---

## 6. As 10 primeiras coisas a fazer

1. **Save seguro, confirmação e arquivo para levar** (N1, B1, B6). Nada mais vale se o progresso sumir.
2. **Corrigir B2, B3, B5, B7 e B8.** São números e textos.
3. **Objetivo sempre na tela** (N4). Pequeno, e muda todas as sessões depois das missões.
4. **Raid pagando como raid** (N9) **e treino diário do 20 ao 29** (N13).
5. **Recordes** (N7). Primeira peça competitiva, sem servidor.
6. **Temporada de verdade no Circuito** (N5, B4). A maior peça competitiva sem servidor.
7. **XP da criatura preso ao mago** (N21), **Selvagem Alfa** (N2) **e Aço melhor na grama** (N8), juntos, porque um mexe no outro. Pedem o sim do dono. O N21 combina com a mudança que já está em andamento.
8. **Código de Desafio e replay** (T4, T5). O motor está pronto, falta tela.
9. **Torre sem Fim e marcos do 45 ao 75** (N3). O maior trabalho, para o jogador mais fiel.
10. **Segunda festa, em março** (N11), **e 30 conquistas novas** (N12). A do Inverno acaba em 6 de janeiro.

---

## 7. O que não consegui checar
- **Mão de gente.** Tudo foi medido com o Auto ou com esquiva simulada. "Divertido" e "viciante" só o dono confirma jogando.
- **Versão do navegador e celular de verdade.** Vi só os prints de toque.
- **Desafio do Mês, Maestria, creche, ofícios e cartas:** os testes passam e li dados e prints, mas não simulei taxa de vitória nem renda.
- **Tempo entre lutas** (andar, transição, painel): estimado em 20 s, não medido. Afeta a conta por hora do N8.
- **Níveis 60 a 80:** só a conta de XP.
- **Som e música:** não ouvi.
- **A mudança em andamento:** medi uma foto das 04:4x, ainda sem commit; pode ter mudado.
- **Tempo de duelo e raid:** uma ou poucas lutas por velocidade, serve como ordem de grandeza.
