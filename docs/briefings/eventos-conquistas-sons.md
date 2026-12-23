# Fase O: eventos, conquistas, sons e música, ofícios da casa, móveis e celular

Pedido do dono em 15/12. Nada aqui muda combate nem balanceamento além do que está escrito. Campos novos de save
sempre com padrão. Sem nomes nem visual de outros jogos.

## 1. Eventos com data
O relógio usa a data do computador. Se a data voltar para trás, os eventos e o login não pagam duas vezes
(guardar `ultimo_dia_visto` e ignorar dias anteriores).

### 1.1 Login diário
- Calendário de **28 dias** (4 semanas) numa janela que abre no primeiro login do dia. Pular um dia não zera:
  só não avança.
- Recompensas sobem na semana:
  - dias 1 a 6: frutas, poções, orbes e Aço (300 a 900);
  - **dia 7**: um baú grande com Pedra de Espírito verde ou azul, 1 relíquia comum e 50 de essência.
  - O dia 28 dá um **traje exclusivo do mês** (um por mês, roda entre 12) ou, se já tiver, 3.000 de Aço.
- **Sequência:** 7 dias seguidos dão +10% de XP no dia; 30 dias seguidos dão o título "Fiel ao Grimório".

### 1.2 Semana temática (todo fim de semana: sexta 18h até domingo 23h59)
Uma por semana, em rodízio, e anunciada na segunda num quadro de avisos de cada cidade (NPC Pregoeiro):

| Evento | O que muda |
|---|---|
| Noites Cintilantes | chance de cintilante ×3 |
| Febre do Aço | Aço Negro ×2 na mina (soma com a Bênção da Forja, mas fica no teto de ×5) |
| Fendas em Fúria | raids aparecem 2× mais e dão +1 baú |
| Caçada Elemental | só um tipo aparece no mato do reino (ex.: "Fim de semana do Fogo"), com +50% de essência desse tipo |
| Festival dos Totens | totens recarregam em 1 minuto e dão o dobro de frutas |
| Torneio da Escola | duelos contra alunos dão medalhas de torneio (trocadas por trajes e móveis) |

### 1.3 Dias de um tipo (de segunda a quinta)
Cada dia útil tem um **tipo do dia**: as criaturas desse tipo aparecem 3× mais em todos os reinos, e capturá-las dá
+25% de essência. Ordem fixa e sorteada por semana, com semente da data, para ninguém precisar de internet. O HUD
mostra o ícone do tipo do dia.

**Feito em 22/12: Semana dos Reinos (1.2 e 1.3).** O que entrou e onde:
- Dados em `jogo/data/semana.json`, regras em `core/eventos.gd`, mundo em `ui/semana_ui.gd`, tela em `ui/tela_semana.gd` [Q].
  Save: `semana` (vazio nos saves antigos).
- Segunda a quinta: 4 dos 9 tipos, em ordem que muda toda semana. O tipo do dia pesa 3x nos encontros, dá +25% de Essência e
  às vezes (10%) traz um filhote desse tipo a um lugar onde ele não mora.
- Sexta 18h a domingo 23h59, em rodízio de 6: Noites Cintilantes, Febre do Aço, Fendas em Fúria, Caçada Elemental, Festival
  dos Totens e Torneio da Escola. No Aço, o evento soma à Bênção em vez de multiplicar (teto de 5x).
- O Pregoeiro e o quadro de avisos ficam em cada praça: dão a carta da semana (uma por semana) e trocam Medalhas do Torneio.
- Voltar o relógio não paga carta nem bônus duas vezes. Arte por `gerar_arte_semana.py`; `conferir_festa.py` confere os lugares.
- Teste: `teste_semana`. Nos outros testes o calendário fica desligado, para o resultado não depender do dia em que rodam.

### 1.4 Festas sazonais (2 semanas cada, pelo calendário)

| Festa (nome nosso) | Data | Destaques |
|---|---|---|
| Noite das Lanternas Ocas | 24/10 a 7/11 | reinos de noite com abóboras-lanterna e névoa; 3 criaturas temáticas (fantasma-abóbora, morcego-vela, gato-sombra); trajes de bruxo e esqueleto; móveis de abóbora |
| Festa do Inverno Estrelado | 15/12 a 6/01 | neve nos 7 reinos, árvore enfeitada na praça, presente diário embaixo da árvore; 3 criaturas (rena de cristal, pinguim-sino, urso de biscoito); trajes de inverno; móveis de festa |
| Festa das Fitas | fevereiro (carnaval) | confete e música; criaturas com fantasia; desfile com mini-jogo de ritmo |
| Festa da Colheita | junho | fogueira, bandeirinhas, frutas em dobro; criaturas de milho e espantalho; trajes caipiras |
| Aniversário do Grimório | dia em que o jogo foi criado | bolo na escola, 1 Pedra de Espírito vermelha de presente |

**Calendário do ano (23/12):** 8 eventos, com ideia, datas e 3 criaturas cada, em `docs/arte/eventos-ano.md` (prompts por
`ferramentas/gerar_eventos_ano_doc.py`): Maré das Pérolas (janeiro), Festa das Fitas (carnaval), Noite dos Ovos Pintados (Páscoa),
Festa da Colheita (junho), Chuva de Estrelas (agosto), Despertar das Flores (setembro), Noite das Lanternas Ocas (outubro) e a
Festa do Inverno Estrelado. Combinado com o dono: ele gera as artes, e o evento é montado quando elas chegam. No mesmo pacote
vão a arte nova do Pinguisino e as evoluções dele (Imperissino) e do Fumarel (Fumaréu e Tornalha).

- As criaturas sazonais **só aparecem na festa**, voltam todo ano e contam no Bestiário (página "Festas").
- A festa troca o chão, a música e alguns objetos do mapa (o `mundo.gd` lê `eventos.json`).
- Loja da festa com uma moeda própria (**Fichas da Festa**), que vem de missões da festa e some no fim (vira Aço).

**Feito em 22/12: Festa do Inverno Estrelado.** O que entrou e onde:
- Dados em `jogo/data/eventos.json` (`festas.inverno`), regras em `core/festas.gd`, mundo em `ui/festa_ui.gd`, tela em
  `ui/tela_festa.gd` [F], minijogo em `ui/tela_guerra_neve.gd`. Save: `festa` (vazio nos saves antigos).
- Árvore em cada praça com a Nívea (presente e loja) e o Téo (Guerra de Neve). Presente do dia, 3 missões por dia e o
  prêmio das 3 acendem estrelas (até 5 por dia); marcos em 5, 10, 18, 28 e 40 estrelas (o de 10 é o traje).
- 5 montes de neve por reino, por dia. Criaturas Pinguisino, Urso-Biscoito e Renacristal na grama alta (16%), nos montes e
  no Ovo do Inverno. Quem ainda não pegou nenhuma não perde os 100% do Bestiário.
- 8 móveis só da festa, música própria perto da árvore, fogos em 31/12, 1/01 e 6/01.
- Arte e neve geradas por `gerar_criaturas_festa.py`, `gerar_arte_festa.py` e `gerar_neve_festa.py` (numpy e scipy; rode de
  novo se o mapa de um reino mudar). `conferir_festa.py` garante que a árvore não fecha caminho.
- No fim, cada Ficha vira 40 de Aço Negro. Para outra festa: uma entrada nova em `festas` e a arte dela.

### 1.5 Dados e testes
- `jogo/data/eventos.json`: `login` (28 dias), `semanais` (lista e rodízio), `tipo_do_dia`, `festas` (datas,
  criaturas, trajes, móveis, loja).
- `jogo/scripts/core/eventos.gd`: `evento_ativo(data)`, `tipo_do_dia(data)`, `festa_ativa(data)`,
  `recompensa_login(jogador, data)`.
- Save: `login {dia: 0, ultimo: "", sequencia: 0}`, `fichas_festa: 0`, `ultimo_dia_visto: ""`.
- Teste `teste_eventos`: datas fixas (sexta, Natal, 31/10, segunda) dão o evento certo; voltar a data não paga
  duas vezes; o dia 7 dá o baú.
- Arte: criaturas sazonais e trajes vão para as páginas de pedidos (lote "Festas").

## 2. Conquistas e títulos
- Tela **"Conquistas"** no menu do mago: abas por categoria, barra de progresso em cada uma, e as que faltam
  aparecem em cinza com a meta (as **secretas** mostram só "???").
- Cada conquista dá uma **medalha** (ícone bronze, prata, ouro ou platina), Aço ou essência e, algumas, um
  **título**. O título escolhido aparece **embaixo do nome** do mago no HUD e nos duelos.
- Cada medalha também dá um bônus permanente **pequeno**: bronze +0,1%, prata +0,2%, ouro +0,4%, platina +1%,
  em ataque, vida e defesa de todas as criaturas. O total tem teto de **+10%**, que entra na soma da seção 5 da Fase N.

| Categoria | Exemplos (meta → medalha / título) |
|---|---|
| Captura | 10 / 100 / 500 / 1.000 capturas (bronze a platina, título "Mão de Ouro" no ouro); 25 cintilantes ("Caçador de Brilhos") |
| Coleção | todos os de um tipo (12 conquistas, título "Mestre do Fogo" etc.); Bestiário 50% e 100% ("Enciclopédia Viva") |
| Batalha | 100 / 1.000 vitórias; 50 golpes supremos; vencer sem perder criatura num ginásio |
| História | cada capítulo do Ozne; **vencer o Ozne** (platina, título "Herdeiro do Grimório") |
| Mineração | 10.000 / 100.000 / 1.000.000 de Aço; achar um veio Amarelo ("Coração de Aço") |
| Espíritos | 10 / 25 / 42 espíritos; 1 lendário transcendido IV ("Elo Eterno") |
| Casa | 50 móveis; mansão completa ("Senhor da Mansão"); 3 cômodos decorados no mesmo conjunto |
| Ofícios | 100 pratos cozidos ("Chef Arcano"); 1 relíquia +7 forjada ("Mão da Forja") |
| Eventos | 28 dias de login; uma criatura de cada festa |
| Secretas | 5 a 8, por exemplo: dormir na cama 100 vezes, ser derrotado pelo mesmo selvagem 3 vezes seguidas |

- Ao conquistar: um aviso desliza no topo com a medalha girando e um som.
- Dados em `jogo/data/conquistas.json` (cerca de **120**); progresso em `conquistas {id: {feito, progresso}}`,
  `titulo_ativo: ""`.
- O contador escuta sinais que já existem (captura, vitória, Aço, evolução), sem espalhar código pelas telas.
- Teste `teste_conquistas`.

## 3. Sons e música
### 3.1 Sistema
- Autoload `Som` com 4 canais (barramentos): **Música**, **Efeitos**, **Vozes** (gritos das criaturas) e **Interface**.
- Volume de cada um em Opções (já existe `config.gd`), mais um "mudo geral".
- A música troca com fade de 1 s: por reino, de dia e de noite, na batalha, no chefe, na mina, na casa, no evento.
- Efeitos em `jogo/audio/sfx/*.wav`, gritos em `jogo/audio/vozes/<especie>.wav`, música em `jogo/audio/musica/*.ogg`.
- Se um arquivo não existir, o jogo segue **sem som e sem erro**.

### 3.2 Efeitos e gritos (gerados por ferramenta, já no repositório)
- `ferramentas/gerar_sons.py` (comando `misticos sons`) cria os efeitos de interface, batalha, captura, mina,
  totem e evolução, e um **grito próprio para cada espécie**.
- O grito é sintetizado a partir do id da espécie: o tamanho e o estágio mudam a altura (filhote agudo, final
  grave), e o elemento muda o timbre (Fogo crepita, Água borbulha, Metal soa metálico, Elétrico zumbe, etc.).
- Cada espécie tem som diferente, e a evolução soa como o "parente mais velho".
- O grito toca quando a criatura entra na batalha, quando é capturada e na tela da criatura.
- Os gritos sintetizados são o **padrão**. Se o dono gerar gritos melhores numa IA de som, basta pôr o arquivo
  com o mesmo nome em `jogo/audio/vozes/`.

### 3.3 Música
- O dono gera as faixas numa IA de música com os pedidos da página `docs/arte/musica-sons.html`. A lista tem as
  faixas, a duração e o estilo de cada uma, sempre originais.
- Arquivos `.ogg` em loop, com o nome que a página indica.

## 4. Móveis: preço médio-alto e muito mais variedade
- **Preços:** multiplique os preços atuais por **1,6**. Os móveis de conjunto completo e os que têm função
  ficam entre 3.000 e 25.000 de Aço; decoração simples fica entre 100 e 600.
- **Móveis com função** (o que dá "possibilidade"):
  - Fogão Arcano (cozinha, seção 5);
  - Bigorna Rúnica (forja, seção 5);
  - Canteiro (jardim, seção 5);
  - Aquário Vivo (mostra 3 criaturas de Água que você tem, nadando);
  - Poleiro (uma criatura de Vento pousa);
  - Lareira (+5% XP de descanso, e o pet deita na frente);
  - Piano Encantado (tocar muda a música da casa entre 4 faixas);
  - **Parede de Troféus** (mostra as medalhas e as conquistas);
  - **Estante do Livro dos Espíritos** (mostra os espíritos registrados como estatuetas);
  - Mesa de Duelo (desafio diário contra o pet ou um aprendiz);
  - Telescópio (mostra o tipo do dia e o evento da semana);
  - Banheira (cura o time de graça 1 vez por dia).
- **Conjuntos novos:** Rústico, Arcano, Real, Floresta Encantada, Gelo Eterno, Vulcânico, Fundo do Mar, Oficina
  de Autômatos, Festa (Lanternas Ocas e Inverno Estrelado).
  - 2 peças do mesmo conjunto dão +2% de XP de descanso; 6 peças dão bônus próprio do conjunto (Vulcânico: +3% de
    dano de Fogo, Oficina: +3% de Aço...).
  - Os bônus de conjunto têm teto de +10%.
- **Possibilidades de decoração:**
  - girar móvel (4 lados) e trocar a cor de tecido ou madeira (3 variações por móvel, com tinta comprada);
  - papel de parede e piso por cômodo;
  - tapete por cima de piso; quadros e prateleiras na parede (camada própria);
  - iluminação (luminárias acendem de noite);
  - "modo foto" sem HUD.
- Pedidos de arte: lote "Móveis 2" na página de pedidos (cerca de 60 móveis em folhas 3x3, mais papéis de parede e pisos).

**Feito em 22/12: móveis com função e os conjuntos Rústico e Real.** O que entrou e onde:
- 33 móveis novos em `ferramentas/gerar_moveis.py` (15 com função e 18 dos conjuntos). Regras em `core/moveis_vivos.gd`,
  tela em `ui/moveis_ui.gd` e `ui/tela_aquario.gd`. Save: `casa.uso_dia`, `casa.descanso_ate` e `casa.musica`.
- Aquário Vivo (as suas criaturas de Água nadam no móvel e numa tela própria), Poleiro Vivo, Lareira (+5% de XP por 1 h, o pet
  vem deitar), Piano Encantado (4 músicas), Caixa de Música (amizade do pet e do companheiro), Banheira (cura e amizade),
  Parede de Troféus, Estante dos Espíritos, Mesa de Duelo (time novo por dia, baú na primeira vitória), Telescópio e Luneta
  (abrem a Semana dos Reinos), Espelho Mágico (corpo, tom de pele e trajes), Relógio Arcano (o que está pronto no dia),
  Tapete Voador (viaja da casa para qualquer reino aberto), Mesa de alquimia e Baú de Viagem (150 lugares).
- Teste: `teste_moveis_vivos`.

**Feito em 22/12: decoração da casa e Modo Foto.** O que entrou e onde:
- Piso e papel de parede por cômodo: 12 de cada, comprados uma vez com Aço e usados em qualquer cômodo. Regras em
  `core/decoracao.gd`, dados em `data/decoracao.json`, estampas e máscaras em `ferramentas/gerar_decoracao.py`
  (`arte/decor/`). Tela com a prévia da sala pronta: `ui/tela_decoracao.gd` (painel da casa e Editor).
- Tinta dos móveis: 8 cores (tecla T no Editor), `ui/tela_tinta.gd`. O móvel guardado continua pintado. R espelha.
- Modo Foto (tecla Z, em qualquer lugar): `ui/modo_foto.gd`. Câmera solta, 4 zooms, 5 filtros (mais 4 com as Lentes de Foto, do Mural da Oficina) e moldura. No PC salva em
  Imagens/Misticos; no navegador baixa a imagem. Duas conquistas novas.
- Save: `casa.decor`, `casa.decor_tem`, `casa.tintas_guardadas` e `tinta` em cada móvel. Teste: `teste_decoracao`.
- Ainda faltam desta seção: os móveis só têm uma vista (girar 4 lados pede arte nova) e luminária que acende à noite.

## 5. Ofícios da casa (a ideia completa)
Três ofícios, cada um com **nível de 1 a 20**. Sobem com XP de ofício, e cada nível abre receitas novas.
Ficam na casa: o Fogão e a Bigorna são móveis com função. Sem eles, a casa só oferece a receita básica.

### 5.1 Cozinha Arcana (Fogão Arcano)
- **Ingredientes:**
  - frutas dos totens e do jardim;
  - "**Mel de Inseto**", "**Leite de Nuvem**" e "**Sal de Pedra**", que caem de criaturas selvagens desses tipos
    (chance pequena ao vencer);
  - "**Especiarias**", compradas na loja de cada reino (uma especiaria por reino, para valer a pena viajar).
- **Como cozinha:**
  - escolhe a receita (ou improvisa com 3 ingredientes);
  - um **mini-jogo de 5 s**: parar o ponteiro na faixa dourada da panela;
  - acertar no **Perfeito** dá o prato de qualidade ★★★ (efeito +50% e dura mais); **Bom** dá ★★; errar dá ★
    (o prato sai, só mais fraco).
- **Pratos (exemplos), com duração em minutos reais e 1 prato ativo por vez:**

| Prato | Ingredientes | Efeito (★) |
|---|---|---|
| Torta de Frutas do Bosque | 3 frutas comuns | +10% XP das criaturas, 30 min |
| Ensopado de Brasa | fruta vermelha, Sal de Pedra, Pimenta-de-Fogo (especiaria do Fogo) | +8% dano de Fogo, 30 min |
| Chá de Névoa | fruta azul, Leite de Nuvem | +10% captura, 20 min |
| Pão do Minerador | Sal de Pedra, Mel, trigo | +15% Aço Negro, 30 min |
| Banquete do Mago (nível 15) | 6 ingredientes raros | +5% ataque, vida e defesa a todas e +10% XP, 60 min |
| Doce Cintilante (nível 20) | fruta dourada, Mel, Leite de Nuvem, pó espiritual | cintilante ×1,5, 15 min |

- **Lanche para o pet:** comida dada ao pet sobe a **amizade** dele (ligação com a mansão).
- **Livro de Receitas:** as receitas descobertas improvisando ficam salvas; as que faltam aparecem em sombra.

### 5.2 Forja Rúnica (Bigorna Rúnica)
- Gasta **Aço Negro** e materiais da mina (**Pedaços de Veio**: pedaços branco, verde, azul, vermelho e amarelo,
  que caem dos veios). É o grande destino do Aço.
- **O que faz:**
  1. **Forjar relíquias:** escolhe o tipo (Amuleto, Anel, Cristal, Selo) e o conjunto que já desbloqueou
     (achando uma peça dele antes). A raridade sai por sorteio; mais Aço melhora a chance (3 níveis de "fornalha":
     5.000 / 15.000 / 40.000 de Aço).
  2. **Reforjar:** troca o bônus secundário de uma relíquia por Aço.
  3. **Aprimoramento Rúnico** (o +1 a +7 da Fase N) acontece aqui.
  4. **Ferramentas:** picaretas melhores (batida mais forte) e orbes de captura especiais.
- **Mini-jogo:** martelar no ritmo (3 batidas na hora certa). Acertar as 3 dá +10% de chance da raridade de cima.

### 5.3 Jardim (Canteiro, no quintal da casa ou da mansão)
- Planta sementes (vêm de totens e de criaturas de Floresta). As frutas crescem em **tempo real** (30 min a 8 h,
  e continuam crescendo com o jogo fechado).
- Regar dá +20% de colheita; o pet pode regar sozinho se tiver amizade 3.
- Árvores raras dão frutas especiais de captura e ingredientes da cozinha. O jardim também enfeita a casa.

### 5.4 Ligações
- **Missões do mago:** "Cozinhe 3 pratos para a escola" e "Forje um amuleto para a Profa. Brisa".
- **Conquistas** de ofício; títulos "Chef Arcano" e "Mão da Forja".
- **Eventos:** receitas de festa (Torta de Abóbora, Biscoito Estrelado).

### 5.5 Dados, save e testes
- Dados: `jogo/data/oficios.json` (receitas, ingredientes, níveis, fornalhas, sementes).
- Save: `oficios {cozinha: {nivel, xp}, forja: {...}, jardim: {...}}`, `receitas_conhecidas []`,
  `prato_ativo {id, qualidade, fim}`, `canteiros [{semente, plantado_em, regado}]`, `ingredientes {}`.
- Testes `teste_oficios`:
  - receita certa dá o prato e a qualidade;
  - o buff some no fim;
  - a forja gasta o Aço;
  - o jardim cresce com o tempo, inclusive com o jogo fechado.

**Feito em 22/12: os três ofícios.** O que entrou e onde:
- Dados em `jogo/data/oficios.json`; regras em `core/oficios.gd` (níveis, despensa, drops, mercado), `core/cozinha.gd`,
  `core/forja.gd` e `core/jardim.gd`; tela em `ui/tela_oficios.gd`. Save: `oficios` (vazio nos saves antigos).
- Cada ofício abre com um nó do Mural da Oficina, que entrega o móvel e um kit. Abre pelo móvel ou pelo painel da Casa.
- Cozinha: 16 receitas (uma só da festa), improviso com 3 ingredientes, panela no ponto certo (★ a ★★★), pratos na tela e
  na Mochila, um efeito por vez com contagem no HUD, e um prato por dia para o companheiro.
- Forja: relíquia de um conjunto que o mago já achou, 3 fornalhas, 3 marteladas (até 10% de subir a raridade) e fundir 3 em 1.
- Jardim: 3 a 6 canteiros em tempo real, inclusive com o jogo fechado; aviso no botão Casa quando algo fica pronto.
- Ingredientes caem de criaturas e totens e são vendidos no mercado de cada reino. Conquistas, títulos e 2 desafios do dia.
- Ícones por `ferramentas/gerar_icones_oficios.py`. Teste: `teste_oficios`.

## 6. Celular (otimizar)
O jogo continua sendo feito para PC, mas tudo novo já nasce pronto para o celular.
- **Toque:**
  - joystick virtual à esquerda e botão de ação à direita (só aparecem em tela de toque);
  - tocar num lugar do mapa faz o mago andar até lá;
  - na batalha, golpes e cartas em botões grandes (mínimo 64 px na resolução 1280x720).
- **Interface:**
  - opção "Tamanho da interface" (100%, 125%, 150%);
  - textos com no mínimo 18 px;
  - nada importante a menos de 40 px da borda (por causa do entalhe da câmera);
  - suporte a tela 18:9 e 20:9 com faixas laterais.
- **Desempenho:**
  - opção "Qualidade" (Baixa, Média, Alta). A Baixa corta partículas pela metade, desliga sombras e brilho,
    trava em 30 FPS e reduz a área de criaturas animadas no mapa;
  - texturas grandes (fundos e vistas 3D) com versão menor para o celular;
  - descarregar fundos de batalha que não estão em uso.
- **Bateria e pausas:** pausar ao sair do app e salvar ao minimizar (o Android pode fechar o jogo).
- **Exportação:**
  - perfil de exportação Android no Godot (renderizador Mobile ou Compatibility);
  - ícone e tela de abertura;
  - comando `misticos android` que gera o .apk para instalar no próprio celular, só para uso pessoal.
- **Testes:**
  - prints na resolução de celular (2400x1080 reduzida);
  - teste que confere botões de no mínimo 64 px nas telas principais;
  - medir FPS com a qualidade Baixa.

**Feito em 22/12: celular pelo navegador.** O que entrou e onde:
- Joystick e botão Agir: `ui/controle_toque.gd`. Aparecem no primeiro toque (ou já de início no celular) e somem quando
  alguém anda pelo teclado. Opções > Jogo > "Controles na tela": automático, sempre ou nunca. Tocar no mapa também anda.
- "Tamanho da interface" 100, 125 e 150% (`mundo._arrumar_hud`): painéis do mapa, menus da barra e falas. Dentro de casa
  fica em 100%, porque o painel da casa já ocupa a altura toda. As outras telas não mudam.
- "Qualidade" Alta, Média e Baixa (`Config.definir_qualidade`). Baixa: 30 quadros, desenho em 1280x720 ampliado, sem luzes,
  fumaça, borboletas e brilho na água, batalha simples. Medido em 1920x1080 com desenho por software: 12,6 para 22,8 quadros.
- Navegador: salva ao trocar de aba ou bloquear a tela (`mundo._pagina_sumiu`), teclado do celular para digitar o nome,
  aviso para virar o celular, atalho na tela inicial em tela cheia (`ferramentas/web/`) e ícone próprio (`gerar_icone.py`).
- Editor da casa: botões Girar, Pintar e Guardar, para quem não tem teclado. Teste: `teste_toque`.
- Testado num celular emulado no Chromium, não num aparelho de verdade. Ainda faltam: textos de no mínimo 18 px em todas as
  telas, texturas menores para celular e o `misticos android` (.apk; por enquanto o atalho do navegador faz esse papel).

## 7. Ordem
O1 Sons e música (sistema e arquivos gerados) → O2 Conquistas e títulos → O3 Login diário e eventos (semanal, tipo
do dia, festas, sem a arte das festas) → O4 Ofícios (cozinha, forja, jardim) → O5 Móveis 2 (preços, funções,
conjuntos, decoração) → O6 Celular. Em cada passo: testes, prints, commit e push.
