# Plano mestre (substitui a ordem do plano de aprimoramento)

Junta: o relatório [../relatorios/estado-atual.md](../relatorios/estado-atual.md), o plano
[aprimoramento-completo.md](aprimoramento-completo.md) (regras de cada sessão continuam valendo),
o briefing [redesign-visual-premium.md](redesign-visual-premium.md) e duas referências do dono:
**efeitos de batalha com o impacto de jogos modernos de batalha de criaturas para celular** e
**a essência de design que torna clássicos portáteis do gênero jogos geracionais**.
Referências são de QUALIDADE e SENSAÇÃO: nada de copiar efeitos, telas, nomes, mapas, sons ou
qualquer elemento reconhecível de outro jogo.

Execute uma fase por vez, na ordem. Cada fase: plano curto → trabalho → `misticos testes` e
`misticos prints` → olhar os prints → ROADMAP → commit e push → relatório curto com notas antes/depois.

## Fase A — Confiança (bugs do relatório, seção 3)
1. Salvamento automático: depois de cada batalha, ao trocar de mapa, ao fechar a janela
   (`NOTIFICATION_WM_CLOSE_REQUEST`) e a cada 2 minutos andando. Ícone discreto "salvando…".
   `tutorial_visto` gravado. Teste: capturar, "fechar" e carregar de novo → a captura está lá.
2. Tela cinza: câmera calculada em `_entrar_mapa` antes do primeiro desenho + transição curta
   (fade) cobrindo a montagem do mapa. Teste com o save sem `revelado`.
3. Pequenos do 3.5: picareta normalizada, fechar duplicado na mochila, texto sobre a barra de
   mineração, diálogo sobre o minimapa, inimigo desmaiado legível (escurecido e caído, sem "glitch").
4. **Começo do jogo (decisão do dono, pergunte antes):** proposta recomendada:
   (a) primeira batalha guiada, com vitória garantida, ensinando golpe, carta e captura;
   (b) enquanto o jogador tiver menos de 3 Místicos, o selvagem usa o multiplicador ajustado
   para o tamanho do time (1 Místico → 1/3 do bônus "3 contra 1"). Não aplique sem o "sim" do dono.

## Fase B — Efeitos de batalha 2.0 (o dono achou os atuais básicos)
Diagnóstico: partículas são quadradinhos de 4 px sobre arte PINTADA em alta resolução → parecem
pequenas, "quadriculadas" e de outro estilo. Objetivo: efeitos grandes, macios e brilhantes,
no mesmo acabamento pintado das criaturas e fundos.
1. Texturas de efeito no estilo da arte: gere em `ferramentas/gerar_efeitos.py` (Pillow) sprites
   SUAVES em 128–256 px com bordas antialias e brilho (glow radial, chama, gota, folha, floco,
   bolha, espiral, lasca, anel de choque, raio de luz, fumaça macia), com versões por elemento.
   Use filtro linear nesses sprites (são arte pintada, não pixel art do mapa).
2. Volume: o golpe forte ocupa de 1/3 a 1/2 da tela, em 3 camadas (fundo macio, núcleo
   brilhante em blend aditivo, partículas soltas na frente). Formas próprias por elemento,
   reconhecíveis sem ler: chamas e brasas, ondas e gotas, folhas e pétalas, flocos e cristais,
   bolhas e lodo, espirais e cortes de vento, lascas e poeira.
3. Movimento: rastro de luz do atacante ao alvo, linhas de velocidade, easing (nada linear),
   anel de choque no impacto, flash na cor do elemento, tremor proporcional ao dano, pausa de
   impacto 60–100 ms, recuo do alvo.
4. Golpe especial (golpes de maior poder e cartas): a tela escurece, zoom leve no atacante,
   aura crescendo na cor do elemento, só então o golpe — maior que o normal.
5. Interface de batalha (relatório, nota 7,5): HP do inimigo com números, trilha branca mostrando
   o dano antes de a barra descer, botões de golpe com ícone e cor do elemento e estado
   desabilitado legível, miniaturas do time com PM e vida para trocar, registro com cores por
   tipo (dano, efeito, bônus, carta) sem tapar o cenário, círculo rúnico no chão de cada criatura.
6. Escolha do selo com ícones e a criatura visível; desmaio "enfraquecido" claro.
7. `teste_efeitos.gd` salva prints no PICO de cada efeito (normal e especial por elemento).
   Confira: se algum efeito parecer pequeno ou genérico, refaça antes de fechar a fase.

## Fase B2 — Pedido do dono: mineração e cartas
Veja [pedido-mineracao-e-cartas.md](pedido-mineracao-e-cartas.md). Fazer logo depois da Fase B.

## Fase C — Essência geracional
Escreva primeiro `docs/briefings/essencia-geracional.md`: nota 0–10 de Místicos em cada pilar,
com justificativa, e o que fazer para chegar a 10. Pilares: loop curto e recompensador; vontade
de completar a coleção (Bestiário visto/capturado com silhuetas); apego às criaturas (apelido,
histórico, companheiro); mundo que se abre com habilidades das escolas (raízes, gelo, rochas,
correnteza) e segredos ao voltar; simples de aprender e profundo de dominar; rival (Darian) e
antagonistas (Ordem do Eclipse, pistas sobre Ozne) memoráveis; marcos emocionais com cena, som e
registro; liberdade com direção (próximo objetivo sempre visível); ritmo sem atrito; pós-jogo
(lendárias nível 50+, revanches); coisas que dão vontade de mostrar (conquistas, estatísticas).
Depois implemente os pilares de nota mais baixa. Já entram aqui, pelo relatório: Bestiário,
batalhas contra magos NPC (Darian e Eclipse, com cartas), recompensas a cada poucos minutos,
explicação de PM, IV, Essência e Fragmentos com dicas na tela.

## Fase D — Som
Efeitos sonoros ORIGINAIS gerados por código (`ferramentas/gerar_sons.py`, síntese simples
em WAV: passos, menu, confirmar, cancelar, golpe por elemento, impacto, captura, subir de nível,
evoluir). Volume e mudo na tela de Opções. Música fica para depois (o dono escolhe a fonte).

## Fase E — Interface premium
HUD (emblema de nível, barra de XP, ícones de recurso, botões com ícone e hover, minimapa com
moldura, painel de missão como diário mágico sem tapar o mapa), ficha da criatura no tema escuro,
mochila com abas, descrição e "usar", loja com descrição, quantidade e vendedor. Ícones de
selo/fragmento/essência: use os da arte nova se existirem em `jogo/arte/itens/`; se não, gere
versões provisórias decentes por código e deixe o pedido em `docs/arte/pedidos-pendentes.md`.

## Fase F0 — Gráficos do mapa otimizados (análise feita no código; antes da Fase F)
Medições do relatório: FPS sobra (2–4 ms por quadro), mas há travada na troca de mapa e a
nitidez sofre. Itens, em ordem:
1. Nitidez em qualquer monitor: hoje `stretch/mode="canvas_items"` + filtro nearest em 1920x1080
   amplia 1,5x e deixa pixels desiguais (4 e 5 px), com "pixel tremendo" ao andar. Faça o mundo
   desenhar num SubViewport em resolução inteira e ampliar com shader de escala "sharp bilinear"
   (pixel nítido sem serrilhado), ou escala inteira com bordas decoradas; escolha o melhor nos
   prints em 1280x720, 1920x1080 e 2560x1440. Câmera alinhada ao pixel da arte (múltiplo de 3).
2. **[feito 22/12]** Troca de mapa sem travar: o chão é montado tile a tile em `_montar_chao` (80–210 ms). Pré-asse o
   chão de cada mapa em PNG pelo gerador Python (`misticos mapas`), com cache por hash do mapa, e
   só carregue no jogo; ou monte em thread por trás da transição.
3. Nada de varrer o mapa todo a cada quadro: `mapa.encontrar("O")` e `("b")` e o `split` das
   chaves de NPC em `_desenhar_mundo` rodam todo quadro — guarde as listas ao entrar no mapa.
   Ordenação por Y só dos objetos visíveis (já é) e sem criar dicionários novos por quadro.
4. Água viva: em vez de 2 quadros, shader de água (ondulação, brilho que corre, borda de espuma)
   aplicado só nos tiles de água; lava com o mesmo esquema em Brasária.
5. Névoa macia: máscara `revelado` numa imagem pequena (1 px por tile) ampliada com filtro linear
   + shader de borda suave, em vez de quadrados pretos.
6. **[feito 22/12]** Chão rico: mais variações por tile (3–4 de grama, pedra, terra), decalques aleatórios mas
   determinísticos (flores, pedrinhas, rachaduras, poças, folhas), transições suaves entre tipos,
   sombra de contato sob prédios, árvores e personagens.
7. Luz: ciclo de dia e noite leve (CanvasModulate) com as luzes já existentes acendendo à noite
   e janelas iluminadas; sem afetar a jogabilidade.
8. Profundidade: telhados e copas ficam semitransparentes quando o jogador passa atrás.
Pronto quando: prints nas 3 resoluções nítidos, troca de mapa < 30 ms percebidos, FPS igual ou
melhor, e todos os testes OK.

## Fase F — Casa e cidades
Casa ocupando a tela, aconchegante, com modo Decorar real (Etapa 4 do plano). Capitais com
planta própria por reino (praça, fonte, ruas e bairros diferentes; menos fileiras; mais
composição; vida: fumaça, bandeiras, água animada, NPCs andando, copas transparentes) — Etapa 3.

## Fase G — Organização e expansão
Etapas 2 e 5 do plano: dividir o `mundo.gd`, desenhar só o visível, `docs/COMO_EXPANDIR.md`,
`misticos validar`.

## Arte que o dono vai gerar (não espere por ela)
Pedidos prontos na seção 8 do relatório. Quando os arquivos chegarem em `jogo/arte/`, use-os.
