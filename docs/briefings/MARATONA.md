# Maratona: trabalho longo sem parar

Este arquivo é a ordem de serviço para uma sessão longa do Claude Code no PC do dono.
Ele trabalha etapa por etapa, **sem esperar resposta entre elas**, até acabar a lista ou bater num bloqueio real.

## Antes de começar

1. `git pull` (artes novas chegam pela nuvem o tempo todo).
2. Leia o `CLAUDE.md` e os briefings citados abaixo antes de cada fase.
3. Rode `misticos testes` uma vez para saber o ponto de partida.

## A lista, nesta ordem

### Passo 0: duas decisões de equilíbrio (já tomadas pelo dono)

1. **Aprendiz de reforço:** quando o jogador usar um aprendiz, o adversário também ganha um 4º Místico
   (nível médio do time dele), para ficar 4 contra 4. Meta: vitória com reforço perto de 62% contra a Vela
   (sem reforço é 57%). Rode as 100 batalhas e anote o número no ROADMAP.
2. **Captura de chefe de raid:** baixe a chance base em `jogo/data/captura.json` até chegar perto de
   forma final 3★ 75%, dragão 5★ 55%, lendária 5★ com 2 Jabuticabas 35% (jogador que acerta 80%).
   A Carta de Aprisionamento continua garantindo. Rode a simulação e anote a tabela no ROADMAP.

### Passo 1: H8, batalha final com Ozne e o Grimórix

Briefing: `docs/briefings/PROMPT_COMPLETO_CRIATURAS.md` (item H8) e `docs/briefings/golpes-lendarios.md`.
Use o interior `jogo/arte/interiores/int_torre_ozne.png` e os móveis `obj_int_torre_ozne_*` se ajudarem.

### Passo 2: Fase J, criaturas vivas e arena 2.5D

Briefing: `docs/briefings/animacao-batalha.md`. Ordem J1, J2, J3.
Depois da J, troque as aproximações da H3 (Terremoto e Mergulho Celeste) pelo campo `"anim": "voa"`.

### Passo 3: Fase I, interiores

Briefing: `docs/briefings/interiores.md`. Ordem I1 a I8.
As artes estão listadas na seção 3.6. Onde faltar arte (ginásio da Água, salas de aula da Neve e do Pântano,
móveis do Vento), use uma casca provisória de outra escola, registre no ROADMAP e siga.

## Regras da maratona

- **Não pare para perguntar entre as etapas.** No fim de cada etapa: testes, prints, commit e push, e siga direto para a próxima.
- **Dúvida de design:** escolha o padrão mais sensato e coerente com os briefings, anote a escolha em
  `docs/ROADMAP.md` na seção "Decisões para o dono revisar" e continue. O dono revisa depois.
- **Só pare de verdade** se: um teste quebra e você não consegue consertar depois de 3 tentativas honestas;
  uma mudança exigiria mexer em regra de combate ou balanceamento além do que está escrito aqui;
  ou o save antigo deixaria de abrir. Nesses casos, faça commit do que está bom, escreva o problema no
  ROADMAP e pare com um resumo.
- **Equilíbrio:** sempre que uma etapa puder mexer na vitória, rode a simulação antes e depois e anote os números.
  Diferença acima de 5 pontos precisa de ajuste ou de anotação explicando.
- **Testes:** `misticos testes` no fim de cada etapa; `misticos prints` quando a etapa mudar algo na tela, e olhe os prints.
  Um teste que falha uma vez e passa ao repetir: anote no ROADMAP como instável, não esconda.
- **Git:** `git pull --rebase` antes de cada push (a nuvem envia arte nova). Não faça commit de arquivos `.import`
  que já estavam modificados antes de você começar. Commits pequenos, em português, explicando o porquê.
- **Contexto:** se o contexto ficar cheio, ele é resumido sozinho; ao voltar, releia este arquivo e o ROADMAP
  e continue da etapa marcada como em andamento.
- **Ao terminar a lista inteira:** escreva em `docs/relatorios/maratona.md` um relatório com o que foi feito
  em cada etapa, os números de equilíbrio, as decisões tomadas sozinho e o que ficou pendente.
