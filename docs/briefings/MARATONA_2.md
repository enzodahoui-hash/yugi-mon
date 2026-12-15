# Maratona 2: Fases K, L, M, trajes e o que vier depois

Ordem de serviço para uma sessão longa do Claude Code no PC do dono (15/12).
Trabalhe etapa por etapa, **sem esperar resposta entre elas**, até acabar a lista ou bater num bloqueio real.
As regras de trabalho são as mesmas da `docs/briefings/MARATONA.md` (seção "Regras da maratona"): leia-as antes.

## Antes de começar

1. `git pull --rebase` (a nuvem envia arte nova o tempo todo).
2. Leia `CLAUDE.md`, `docs/ROADMAP.md` e o briefing de cada fase antes de começá-la.
3. Rode `misticos importar` e depois `misticos testes` para saber o ponto de partida.
4. Adicione ao `docs/ROADMAP.md` uma seção "Maratona 2" com a lista abaixo (⬜/🟡/✅) e mantenha-a atualizada.

## Artes que já estão no repositório e ainda não estão ligadas ao jogo

- Totem: `jogo/arte/mapa/obj_totem_runico.png` e `obj_totem_runico_usado.png` (Fase K).
- Ícones: `jogo/arte/itens/` vela_laco, cha_estudo, expedicao, bussola_rastreio, pedra_engrenagem, oleo_arcano,
  jabuticaba_runica, pitanga_dourada, caja_gemeo (K e L).
- Tipo Metal: as 10 linhas e as 3 lendárias de Metal, mais a Teiarca, em `jogo/arte/criaturas/` (Fase L).
  Os dados estão em `docs/arte/metal-novos.json` (ou no gerador `ferramentas/gerar_metal_novos.py`).
- Casa do jogador: `jogo/arte/mapa/casa_jogador_1..5.png`, `jogo/arte/interiores/int_casa_*.png`,
  27 móveis `jogo/arte/mapa/obj_int_casa_*.png` (Fase M).
- Trajes já desenhados (`jogo/arte/mapa/traje_<id>_<menino|menina>.png`): couro_patrulha, cota_malha, aco_negro, dragao,
  celeste e 8 fantasias (sem pinguim ainda); onca só menino e automato só menina por enquanto (veja `ls jogo/arte/mapa/traje_*`).
- Marcos dos reinos: `jogo/arte/mapa/marco_<reino>.png` (tamanho em tiles no briefing da M).
- Moradores: `jogo/arte/mapa/morador_<reino>_1..6.png` (Fase M).
- Fundo de batalha do Fogo novo: `jogo/arte/batalha/fogo.png` (já é usado, confira nos prints).

## A lista, nesta ordem

### Passo 1: Fase K, exploração e coleção
Briefing: `docs/briefings/exploracao-e-colecao.md`. Totens (25 XP de mago, recarga de 3 min), captura rápida,
XP de coleção, expedição offline (sem XP), tela de coleção com filtros, itens de dobro de XP.
Espécies que o jogador ainda não tem aparecem **em sombra** na coleção.

### Passo 2: Fase L, variedade, tipo Metal e Mapa de Rastreio
Briefing: `docs/briefings/variedade-metal-rastreio.md`. Ordem L1 a L6.
- Classes especiais (dragão, inseto) aparecem em todos os reinos; mais espécies por zona.
- **Lutadores** saem da natureza e passam a ser das escolas (`chance_lutador` zero na natureza).
- Tipo Metal: tabela de vantagens como está no briefing; anote em "Decisões para o dono revisar".
- **L7 (Elétrico e felinos):** as artes ainda não chegaram. Cadastre só o elemento Elétrico na tabela
  (forte contra Água, Pântano e Floresta; fraco contra Fogo e Neve), sem espécies, e deixe as espécies
  para quando as artes estiverem em `jogo/arte/criaturas/` (dados em `docs/arte/especies-lote2.json`).
  Se as artes já estiverem lá quando você chegar aqui, cadastre tudo.

### Passo 3: Fase M, reinos vivos, casa e mansão
Briefing: `docs/briefings/reinos-vivos-e-casa.md`. Ordem M3, M4, M6, M7, M5, M1, M2.
- Casa em 5 níveis com as artes listadas acima; baús; Modo Decorar (tirar, mover, girar, guardar qualquer móvel);
  Loja de Móveis e Catálogo Arcano; o Místico companheiro com amizade, diário e tarefas pela casa.
- Mansão (nível 5): as salas próprias da mansão ainda não têm arte. Use as salas `int_casa_*` existentes como
  casca provisória, registre no ROADMAP e siga. Quando chegarem `int_mansao_*`, é só trocar.
- M1 e M2: traçado próprio de cada capital, mais casas, moradores andando, marcos no centro.

### Passo 4: Trajes
Briefing: `docs/briefings/trajes.md`. Sistema de visual no save, guarda-roupa, loja Ateliê Arcano.
As artes `traje_<id>_<menino|menina>.png` ainda não chegaram: faça o sistema inteiro e mostre na loja
**só os trajes cujo arquivo existe** (nada de botão falso). Com zero arquivos, a loja mostra "Em breve".

### Passo 4b: Fase N, Essência, Árvore Arcana, Espíritos e Bênção da Forja
Briefing: `docs/briefings/essencia-talentos-espiritos.md`. Ordem N1 a N6.
A arte dos espíritos e dos ícones ainda pode não ter chegado: mostre a sombra e o nome até a arte existir.

### Passo 4c: Mineração aprimorada (visual)
Briefing: `docs/briefings/mineracao-aprimorada.md`. Só visual e sensação, sem mudar números.

### Passo 4d: Fase O, eventos, conquistas, sons e música, ofícios, móveis 2 e celular
Siga [eventos-conquistas-sons.md](eventos-conquistas-sons.md) na ordem O1 a O6. Os gritos das criaturas e os
efeitos sonoros já estão em `jogo/audio/` (gerados por `misticos sons`); a música chega depois: sem arquivo, o jogo
segue mudo naquele lugar. Releia também as "Respostas do dono (15/12)" no ROADMAP (tabela de tipos, nível 50, preço
dos móveis).

### Passo 4e: Fase P, Mural da Oficina (árvore de desbloqueios)
Leia `docs/briefings/oficina-desbloqueios.md` e siga a ordem P1 a P5 de lá. Dados prontos em
`docs/briefings/oficina-desbloqueios.json`. Testes, prints, commit e push a cada passo.

### Passo 5: Batalha estratégica, Parte 6 (os modos)
Briefing: `docs/briefings/batalha-estrategica.md`, Parte 6. O encontro com criatura selvagem continua
como está hoje (aprovado pelo dono); os modos novos valem para as lutas em geral.

### Passo 6: o resto do plano mestre
`docs/briefings/plano-mestre.md`: fases C, D, E, F0, F, G, na ordem do arquivo, pulando o que já estiver ✅.

## Regras extras desta maratona
- **Não pare para perguntar.** Decisão de equilíbrio ou de economia (preços, chances, XP): escolha um valor
  sensato, anote em "Decisões para o dono revisar" com o número escolhido e siga.
- No fim de cada passo: `misticos testes`, `misticos prints` quando mudar tela (olhe os prints),
  atualize o ROADMAP, commit pequeno em português, `git pull --rebase`, push.
- Nunca faça commit de `.import`/`.uid` que não sejam de arte nova sua.
- Ao terminar tudo, escreva `docs/relatorios/maratona-2.md`: o que foi feito, números de equilíbrio,
  decisões tomadas sozinho e o que ficou pendente (inclusive artes que faltam).
