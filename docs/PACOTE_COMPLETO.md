# Místicos — pacote completo do projeto

Tudo o que foi decidido, construído e planejado até aqui, num lugar só. Serve para
continuar o projeto no seu computador (cmd + Godot + Claude Code) sem perder nada.

> Nome do jogo provisório: **Místicos**. Repositório: `yugi-mon` (só o nome do repositório).

---

## 1. Visão em uma página
- **Gênero:** RPG 2D de mundo aberto visto de cima (pixel art), com coleção de criaturas,
  batalha por turnos e cartas de mago. Uso pessoal; multiplayer fica para o futuro.
- **Origem:** o jogo adapta um anime original (a criar). Mesmo universo e personagens.
- **Protagonista:** criança órfã (menino ou menina, 6 tons de pele) que entra numa escola de
  magia e **cresce com o nível**: Criança (1–14), Adolescente (15–29), Formado(a) (30–49),
  Mestre (50+). Todos os magos são órfãos.
- **Mentor e vilão:** **Ozne** aparece do nada, aconselha, nunca luta… e é o criador dos
  Místicos e líder oculto da **Ordem do Eclipse**. É o último confronto do jogo.
- **Magia:** cartas (feitiços) e criaturas invocadas (**Místicos**).
- **Mundo:** Reino de Ozne (inicial) + 7 reinos elementais, cada um com uma capital e uma
  **escola de magia**. A ordem da campanha depende do Místico inicial: o último reino é o que
  mais vence o seu elemento.
- **Economia:** Aço Negro (moeda comum, vem da mineração, batalhas e missões) e Essência
  Arcana (moeda rara).
- Detalhes de regras: [GDD.md](GDD.md) · Estado por fase: [ROADMAP.md](ROADMAP.md).

## 2. Regras de ouro (valem para qualquer trabalho)
1. Tudo original: nada de Pokémon, Yu-Gi-Oh ou outro jogo existente (nomes, criaturas, golpes, visual).
2. Não remover funções, não mudar regras de combate nem balanceamento sem pedido.
3. Save compatível: campos novos sempre com padrão. Testes nunca tocam no save real.
4. Nada de botão ou interação falsa: o que não existe aparece como "Em breve".
5. Pixel art nítida, 1280x720, tile de 16 px em escala 3.
6. Toda mudança termina com testes passando e prints conferidos.

## 3. Como rodar no Windows (cmd)
1. Instale **Python 3.10+** (marque "Add to PATH") e o **Git**.
2. Baixe o **Godot 4.5** (versão padrão, não a .NET). Descompacte numa pasta `godot` dentro
   do projeto **ou** rode uma vez:
   `setx GODOT "C:\caminho\Godot_v4.5.1-stable_win64_console.exe"` (feche e abra o cmd).
3. Na raiz do projeto:
```
python -m pip install -r ferramentas\requirements.txt
misticos verificar
misticos importar
misticos jogar
```
4. Para trabalhar com o Claude Code no cmd: abra o cmd na raiz do projeto e rode `claude`.
   Ele lê o [CLAUDE.md](../CLAUDE.md) sozinho e já sabe as regras e os comandos.

| Comando | O que faz |
|---|---|
| `misticos verificar` | confere Python, Pillow e Godot |
| `misticos jogar` / `misticos editor` | abre o jogo / o editor |
| `misticos importar` | reimporta artes novas (sempre depois de pôr PNGs) |
| `misticos testes [nome]` | testes sem janela; `misticos testes teste_reinos` roda só um |
| `misticos prints [nome]` | testes com janela, salvando telas em `jogo/prints/` |
| `misticos mapas` | regera mapas (Reino de Ozne, casa, 7 capitais) e reimporta |
| `misticos pixelart` | regera a pixel art original e o chão dos 7 reinos |
| `misticos docs` | regera os documentos de pedidos de arte e a página do Flow |
| `misticos exportar` | gera o `.exe` em `builds/` (precisa do preset e dos Export Templates) |
| `misticos cenario …` etc. | ferramentas de arte (seção 7) |

## 4. O que já funciona (com prints)
| Tela / sistema | Situação | Print |
|---|---|---|
| Menu, criação do aprendiz (nome, gênero, 6 tons de pele), escolha do Místico | pronto | `jogo/prints/menu_*.png` |
| Reino de Ozne (100x70): cidade, Academia Arcana, minas, ruínas, NPCs com retrato | pronto | `mundo_*.png` |
| Casa do jogador: cama (cura e salva), baú (estábulo), mesa (diário) | pronto | `mundo_casa.png` |
| Mineração (5 pedras, batidas, drops, recarga) e arbustos de coleta | pronto | `mundo_minerando.png` |
| Batalha 3x1: ordem sorteada, golpes, troca, mana, cartas sorteadas e descarte | pronto | `batalha_batalha.png` |
| Captura com selos Cobre, Prata e Ouro (3 tentativas, fuga) | pronto | `batalha_captura.png` |
| Ficha do Místico: PM, IV, Fortalecer, Evoluir, companheiro | pronto | `criatura_*.png` |
| Mochila, mercado, diário | básico | `mundo_mochila.png`, `mundo_loja.png` |
| Missões de Ozne (5 em cadeia), motor com filtro por elemento e "quem entrega" | pronto | — |
| 7 capitais (72x60) com escola, praça, mercado, 20 casas, objetos, áreas selvagens | pronto | `reino_<reino>_35_16.png` |
| Portão dos Reinos e tela de chegada com a vista 3D | pronto | `reinos_portal.png`, `reinos_chegada_fogo.png` |
| 22 Místicos com arte final (7 linhas de 3 + Fumarel) | pronto | `evolucoes.png` |
| 7 cartas com moldura e verso próprios | pronto | `cartas.png` |

## 5. Mundo, nomes e personagens
**Roda dos elementos** (cada um vence os 2 seguintes):
Fogo → Floresta → Neve → Pântano → Vento → Água → Pedra → Fogo. Duplo elemento soma (×4 / ×0,25).

| Reino | Capital | Escola | Professor(a) | Inicial | Nêmesis de |
|---|---|---|---|---|---|
| Fogo | Brasária | Escola da Chama Eterna | Prof. Brann | Brasalim | Neve |
| Água | Maréolis | Academia das Marés | Profa. Maré | Marévoa | Fogo |
| Floresta | Silvânia | Colégio do Carvalho Ancestral | Prof. Silvo | Ramagal | Pântano |
| Neve | Nevália | Instituto da Aurora Gelada | Profa. Hela | Gelino | Vento |
| Pântano | Brumávia | Escola das Brumas | Prof. Lodo | Lodrako | Água |
| Vento | Aerília | Academia dos Ventos Altos | Profa. Brisa | Ventrilho | Pedra |
| Pedra | Durmont | Forja das Runas | Prof. Dorn | Granitor | Floresta |

Reino de Ozne: Cidade de Ozne, **Academia Arcana** (Diretora **Ilvara**), Torre de Ozne,
Guilda, Biblioteca, Santuário, Arena, Minas de Aço Negro, Ruínas e o Portão dos Reinos.

**Personagens com arte** (`jogo/arte/personagens/` e `jogo/arte/mapa/`): protagonista
menino e menina nas 4 fases, Ozne, Diretora Ilvara, colegas Lina, Tobi e Darian (rival),
os 7 professores, Comandante Vesper e o soldado da Ordem do Eclipse.

**Místicos atuais:** Brasalim → Brasarion → Brasoberano · Marévoa → Ondaris → Glaciomar ·
Ramagal → Bosquerval → Silvanteon · Granitor → Basaltor → Monturrak · Ventrilho → Zefireon →
Ciclonarca · Gelino → Gelirão → Nevascor · Lodrako → Lodrasco → Mangrakor · Fumarel (raro, sem evolução).
Meta: ~80 espécies base e ~200 com evoluções; lendárias só depois do nível 50.

## 6. Arquitetura
```
misticos.bat              atalho do cmd (chama ferramentas/misticos.py)
CLAUDE.md                 contexto para o Claude Code
jogo/                     projeto Godot 4.5 (abra jogo/project.godot)
  data/                   conteúdo em JSON (sem programar)
    mapas/                mapas em grade de caracteres (gerados por ferramentas/)
  scripts/core/           regras do jogo, sem tela
  scripts/ui/             telas
  scenes/                 menu, mundo, batalha, criatura
  arte/                   criaturas, personagens, mapa, batalha, reinos, cartas, itens
  tests/                  testes e galerias (imprimem "... OK")
  prints/                 telas salvas pelos testes
ferramentas/              Python: geradores, conversores de arte, documentos
docs/                     GDD, roadmap, questionários, pedidos de arte, briefings
```
| Script | Papel |
|---|---|
| `core/dados.gd` | autoload `Dados`: lê todos os JSON |
| `core/batalha.gd` | regras da batalha 3x1 (sem tela) |
| `core/mistico.gd`, `core/progressao.gd` | indivíduo (nível, IV), XP, PM, evolução, classes |
| `core/campanha.gd` | ordem dos reinos, encontros, selvagens, recompensas da batalha |
| `core/missoes.gd` | motor de missões (eventos, elemento, quem entrega, recompensas) |
| `core/mineracao.gd` | pedra de mineração |
| `core/jogador.gd`, `core/inventario.gd` | estado do jogador e save |
| `core/mapa.gd` | grade, passagem, portas, zonas, tema do reino, caminho (BFS) |
| `ui/mundo.gd` | exploração, desenho ordenado por Y, luzes, névoa, minimapa, HUD, diálogos, loja, mochila, viagem |
| `ui/tela_batalha.gd`, `ui/tela_criatura.gd`, `ui/carta_visual.gd` | batalha, ficha, carta |
| `ui/menu.gd` | título, criação do aprendiz, escolha do inicial |
| `ui/tema.gd`, `ui/pele.gd` | cores/componentes; troca de tom de pele por máscara |

**Formato dos mapas:** cada letra é um tile ou objeto (legenda dentro do JSON). Prédios são
regiões de letras iguais; a porta fica na linha de baixo; o sprite é alinhado pela base e
sobe. Campos por reino: `tema` (chão `chao_<tema>.png`), `casas`, `sprites` (letra → objetos),
`predios` (letra → prédio), `bloqueia`, `sobre_agua`, `no_chao`, `chegada`, `zonas` (espécies
por área; sem espécies = cidade segura), `npcs`, `placas`, `portas`, `loja`, `falas_portas`.

## 7. Pipeline de arte
1. Copie o pedido certo dos documentos e gere no **Google Flow** ou no **ChatGPT**:
   - Cenário dos reinos (escolas, casas, objetos, fundos, vistas 3D): página do Flow
     <https://claude.ai/artifact/X3EWhEYXHY9NjYTtmmbHEz> e [arte/reinos-google-flow.md](arte/reinos-google-flow.md)
   - Personagens: [arte/personagens-chatgpt.md](arte/personagens-chatgpt.md)
   - Criaturas: [arte/estilo-jogo-chatgpt.md](arte/estilo-jogo-chatgpt.md)
2. **Baixe a imagem original** (não tire print: a seleção e os avisos da tela estragam o recorte).
3. Converta:

| Imagem | Comando |
|---|---|
| Criatura (fundo branco) | `misticos sprite imagem.png id_especie [--buracos]` |
| Várias criaturas numa folha | `misticos folha folha.png id1:x_fim id2:x_fim id3` |
| Personagem: folha de referência | `misticos personagem referencia imagem.png id` |
| Personagem: retratos (qualquer grade) | `misticos personagem retratos-auto imagem.png id exp1 exp2 …` |
| Personagem: sprites do mapa | `misticos personagem mapa-auto imagem.png id` |
| Prédio/escola | `misticos cenario predio imagem.png id larg_tiles alt_tiles` |
| Casas do reino | `misticos cenario casas imagem.png reino [--inicio=3]` |
| Objetos (grade 3x3) | `misticos cenario objetos imagem.png reino nome1 … nome9` |
| Fundo de batalha | `misticos cenario batalha imagem.png reino` |
| Arte conceitual / vista 3D | `misticos cenario arte imagem.png id` |
| Ícones de itens | `misticos itens folha.png colunas linhas id1 id2 …` |

4. `misticos importar` e depois `misticos prints` para conferir.

**Falta gerar:** escola e fundo de batalha do Fogo; arte conceitual da Água e da Floresta;
"cidade sem escola" de Fogo, Água, Floresta e Pedra (e refazer Neve); retratos que faltam
(neutro do menino formado, retratos do menino mestre, "explicando" do Ozne).

## 8. Testes
| Teste | Cobre |
|---|---|
| `teste_sistemas` | mineração, progressão, evolução, campanha, save |
| `teste_batalha` | regras + 300 batalhas simuladas |
| `teste_reinos` | os 7 reinos: tudo alcançável, sprites existem, viagem e chegada |
| `teste_mundo` | introdução, andar, encontro, batalha, mineração, loja, mochila, casa |
| `teste_tela`, `teste_tela_criatura`, `teste_menu` | telas jogadas pela interface |
| `galeria`, `galeria_cartas`, `galeria_evolucoes` | folhas de prints |

## 9. Backlog priorizado
1. **Interior das escolas** (em andamento): sala com móveis do reino, professor, alunos,
   quadro de missões real e 3 aulas por reino entregues pelo professor; a prova do reino marca o
   reino como conquistado (abre o próximo no Portão). Base já pronta: missões com elemento e
   "quem entrega", portas atravessáveis, tapetes no chão.
2. **Redesign visual premium** — briefing completo em
   [briefings/redesign-visual-premium.md](briefings/redesign-visual-premium.md). Ordem sugerida:
   HUD premium → vida no mundo (NPCs respirando e passeando, fumaça, bandeiras, partículas,
   copas transparentes) → chão mais rico (padrões de pedra, poças, grama entre pedras) →
   estabelecimentos identificáveis (ferreiro, alquimista, curandeiro, taverna) → NPCs novos
   (precisa de arte: pedidos no Flow) → batalha (painéis, registro colorido, botões por elemento).
3. Batalhas contra magos NPC (Darian, Ordem do Eclipse, professores) com cartas do inimigo.
4. Casa personalizável, estábulo com filtros e filhotes, casamento e família (nível 30+).
5. Atributos do mago na interface (Percepção etc.), bestiário, montagem de deck.
6. Som e música; exportação para Windows; versão celular.

## 10. Questionários e decisões pendentes
`docs/questionarios/`: Q2 (criaturas, cartas e batalha), Q3 (ficha de criatura), Q4 (mundo,
história e missões), Q5 (anime, escola, família e casa). As respostas viram regras no GDD.
Pendências maiores: nome definitivo do jogo, efeitos de status, limite de cartas por batalha,
novas espécies (fichas do Q3).
