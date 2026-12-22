# Plano de aprimoramento completo (para o Claude Code no PC do dono)

Este arquivo é o pedido de trabalho. Execute **uma etapa por vez**, na ordem, e só passe para a
próxima quando a atual estiver testada, conferida nos prints e salva no git.
Leia antes: [CLAUDE.md](../../CLAUDE.md), [PACOTE_COMPLETO.md](../PACOTE_COMPLETO.md) e o briefing
[redesign-visual-premium.md](redesign-visual-premium.md) (direção de arte e regras obrigatórias).

## Regras de cada sessão
1. Comece com `git pull` e `misticos testes` (tudo precisa estar OK antes de mexer).
2. Antes de programar, leia os arquivos envolvidos e escreva em 5–10 linhas o plano da etapa.
3. Não mude regras de combate, balanceamento, controles nem o formato do save
   (campo novo no save só com valor padrão e com o save antigo carregando igual).
4. Nada de botão ou interação falsa. Nada de 3D. Pixel art nítida (filtro nearest), 1280x720.
5. Arte nova feita por código: Python + Pillow em `ferramentas/` (gerador versionado, nunca PNG
   solto sem gerador) ou shaders/partículas do Godot. Arte que precise de IA de imagem: escreva o
   pedido em `docs/arte/pedidos-pendentes.md` no mesmo estilo dos pedidos do Flow e siga sem ela.
6. Desempenho: o mundo precisa rodar liso (60 FPS) num PC comum. Meça antes e depois.
7. Fim da etapa: `misticos testes`, `misticos prints`, olhe os prints alterados, atualize
   `docs/ROADMAP.md`, faça commit em português e `git push`.
8. Relatório final da etapa (em português simples): o que melhorou, arquivos alterados, artes
   novas, o que foi preservado, problemas encontrados, próximo passo.

## Etapa 1 — Efeitos visuais nas batalhas (`scripts/ui/tela_batalha.gd`)
Hoje existe: avanço do atacante, tremor, flash branco, número de dano subindo e barra animada.
Acrescentar, sem mudar nenhuma regra:
- Efeito de golpe por elemento, com partículas (`CPUParticles2D`, funciona no GL Compatibility):
  Fogo brasas e explosão, Água jato e respingos, Floresta folhas e espinhos, Neve cristais e névoa
  fria, Pântano bolhas e lama, Vento redemoinho e linhas de velocidade, Pedra estilhaços e poeira.
- Golpe super efetivo: pausa de impacto (~80 ms), tremor de tela, número maior e dourado,
  texto "Super efetivo!". Pouco efetivo: número menor e acinzentado.
- Carta usada: a carta voa até o centro, brilha na cor da raridade e solta o efeito (buff sobe com
  aura, debuff desce, fusão mistura as cores dos dois elementos).
- Entrada da criatura com círculo rúnico; desmaio com dissolução; captura com selo girando,
  faíscas e estouro de estrelas no sucesso.
- Fundo vivo: leve parallax, partículas de ambiente do elemento do fundo.
- Opção "Efeitos: completo / reduzido" no menu de pausa ou configurações, se já houver uma tela de
  opções; se não houver, crie a opção junto com uma tela de opções real (salva em `user://config.cfg`).
- Pronto quando: todos os 7 elementos testados num teste novo (`tests/teste_efeitos.gd`) que
  força um golpe de cada elemento e salva prints `prints/efeito_<elemento>.png`.

## Etapa 2 — Universo otimizado (`scripts/ui/mundo.gd`, 1700+ linhas)
- Meça o custo atual (FPS e tempo de quadro com `Performance`) no Reino de Ozne e numa capital.
- Desenhe só o que aparece na tela (culling por retângulo da câmera); chão em blocos/texturas
  pré-montadas em vez de tile a tile, se ainda não for assim.
- Divida o `mundo.gd` em partes menores sem mudar comportamento: por exemplo `mundo_hud.gd`,
  `mundo_dialogo.gd`, `mundo_viagem.gd`, `mundo_desenho.gd` (cada uma com uma função clara).
- Carregamento de reino com tela de transição curta; nada de travadas ao trocar de mapa.
- Pronto quando: FPS igual ou melhor em todos os mapas e todos os testes OK.

## Etapa 3 — Prédios e cidades mais bonitos
- Reino de Ozne: os prédios e casas ainda são a pixel art gerada em `ferramentas/gerar_pixelart.py`.
  Refaça com mais acabamento: telhados com telhas e sombra, janelas acesas à noite, portas
  trabalhadas, chaminés, placas com símbolo do estabelecimento, variações (nenhuma casa igual à
  vizinha: cor do telhado, jardineira, varanda, chaminé).
- Vida no mundo: fumaça nas chaminés, bandeiras balançando, água animada, lanternas com brilho
  pulsando, folhas e vagalumes, NPCs respirando (leve escala) e alguns caminhando em rotas.
- Copas de árvore e telhados ficam semitransparentes quando o jogador passa atrás.
- Chão das cidades mais rico: padrões de pedra, poças, grama entre pedras, transições suaves.
- Estabelecimentos reconhecíveis pela fachada (loja, curandeiro, guilda, biblioteca, arena).
- Pronto quando: prints de cada cidade mostram a diferença e a colisão continua igual
  (teste_reinos e teste_mundo OK).
- **Feito em 22/12/2026:** chão pintado por inteiro nos 8 mapas (`gerar_chao_pintado.py`), sombra dos prédios pela
  silhueta, letreiro com símbolo em cada lugar, nome ao chegar perto, símbolos no minimapa e Painel da Cidade
  (Tab) que leva até a porta; quintais nos terrenos vazios, escola própria em Brasária e moradores do reino no
  lugar dos aldeões antigos. Os cinco prédios próprios de Ozne (Guilda, Biblioteca, Santuário,
  Arena e Torre) foram refeitos em versão nítida por `gerar_predios_ozne.py`.
  Depois vieram a praça (`gerar_praca_ozne.py`, com a água da fonte caindo), a natureza dos 8 mapas (`gerar_natureza.py`: árvores,
  pinheiros, minérios, cercas que se ligam, Portão) e as casas (`gerar_casas_ozne.py`: vila e os 5 níveis da casa do jogador).

## Etapa 4 — Casa do jogador aprimorada (`data/mapas/casa_jogador.json`)
- Interior mais aconchegante: móveis em pixel art (cama, baú, mesa, estante, tapete, lareira acesa,
  plantas, janela com luz), iluminação quente, aproveitando melhor a tela.
- Base para personalização: lista de móveis em `data/moveis.json` (id, nome, tamanho, preço em Aço
  Negro, sprite) e posições salvas no save com padrão = casa atual. Modo "Decorar" de verdade:
  escolher móvel, posicionar na grade, girar, guardar. Comprar móveis na loja.
- Níveis da casa (só estrutura de dados + 1 nível extra funcionando): casa maior com mais espaço.
- Pronto quando: um teste novo decora, salva, carrega e confere as posições.

## Etapa 5 — Pronto para expandir
- Tudo que cresce vem de dados: espécies, golpes, cartas, itens, móveis, missões, reinos e mapas.
  Garanta que adicionar uma espécie, uma carta ou um reino novo não exige mexer em código.
- Escreva `docs/COMO_EXPANDIR.md`: passo a passo para criar espécie, carta, item, móvel, missão,
  NPC com diálogo e um reino novo (com exemplo completo de cada um).
- Crie um verificador `misticos validar` que confere os JSON (ids repetidos, sprite inexistente,
  golpe inexistente, evolução apontando para espécie que não existe) e roda junto dos testes.
