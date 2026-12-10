# Mapa e reinos: pedidos prontos para o ChatGPT

Mesma lógica dos personagens: cada bloco **funciona sozinho**. Copie e cole num chat novo. Todos trazem estilo, câmera, tamanho no mapa, layout e a lista do que é proibido.

## Como usar

1. **Um chat por reino.** Comece pela **arte conceitual** (item 1). Ela fixa as cores e os materiais.
2. Nos itens 2 a 5 do mesmo reino, **anexe a arte conceitual** e diga: `Use esta imagem como referência de cores e materiais.`
3. **Baixe a imagem** (passe o mouse e use o ícone de download, ou botão direito → Salvar imagem). Não tire print: a seleção e o aviso do ChatGPT estragam o recorte.
4. Me mande com o **nome do arquivo** indicado. Eu rodo a ferramenta e coloco no jogo.

## Ordem recomendada

1. **Reino inicial:** Academia Arcana, Entrada das Minas, Templo em ruínas e Torre do Ozne (seção logo abaixo). Os professores já estão prontos e só falta a escola.
2. **Fundos de batalha dos 7 reinos.** É a maior melhora visual por imagem: a batalha troca o cenário desenhado pelo código pela pintura.
3. Depois, reino por reino, na ordem da campanha: conceito → escola → casas → objetos.

## O que vira no jogo

| Imagem | Vira no jogo |
|---|---|
| Arte conceitual | tela de chegada ao reino e referência de cor |
| Escola e prédios | pixel art no mapa, no tamanho em tiles indicado (1 tile = 16 px) |
| Casas | 3 casas de 4x4 tiles |
| Objetos | 9 peças de 1x1 ou 1x2 tiles |
| Fundo de batalha | pintura inteira atrás das criaturas, em 1280x720 |

**Chão (grama, areia, neve, pedra):** não peça ao ChatGPT. Ele não consegue fazer textura que se repete sem emenda. O chão continua gerado pelo código, com a paleta de cada reino.

## Correções prontas

| O que saiu errado | Responda no mesmo chat |
|---|---|
| Chão, grama ou caminho em volta | `Refaça idêntico, só a construção, com fundo verde chapado #00FF00 em volta: sem chão, sem grama, sem sombra.` |
| Vista isométrica (losango) | `Refaça com a câmera de RPG 2D clássico: vista de cima em 3/4, base da construção reta e horizontal, fachada de frente.` |
| Perspectiva dramática | `Refaça sem ponto de fuga: paredes verticais retas e paralelas, câmera alta olhando de frente.` |
| Detalhes demais | `Refaça mais simples: formas grandes, janelas grandes, no máximo 2 tons de sombra, sem textura.` |
| Texto ou placas escritas | `Refaça idêntico, sem nenhuma letra, número ou placa escrita.` |
| Construção cortada | `Refaça menor, inteira, com margem verde em todos os lados.` |
| Personagens no fundo de batalha | `Refaça o mesmo cenário vazio, sem nenhuma pessoa ou criatura.` |
| Clareiras ocupadas na batalha | `Deixe vazias e planas a área da direita perto do horizonte e a área da esquerda embaixo.` |

## Checklist antes de me mandar

- [ ] Fundo verde chapado (prédios, casas e objetos)
- [ ] Base reta e porta no centro da fachada
- [ ] Nada cortado pela borda
- [ ] Sem texto, pessoas ou criaturas
- [ ] Cores parecidas com a paleta do reino
- [ ] Baixada pelo botão de download, não print

---

## Reino inicial: peças que faltam

Estilo neutro de fantasia clássica (pedra clara, telhados azuis e dourado), igual à cidade que já existe.

### Academia Arcana (escola do reino inicial)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Academia Arcana (escola do reino inicial).

DESCRIÇÃO: um grande campus de magia: prédio principal de pedra clara com telhados azul e dourado, torre central alta com uma estrela dourada no topo, duas alas laterais mais baixas, vitrais azuis, escadaria larga na frente levando à porta principal dupla. Paleta: #E9E2D2 pedra, #3E5BA8 telhado azul, #F2C14E dourado, #7FB3E6 vitral, #8C6A4A madeira.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `academia_arcana.png` → `processar_cenario.py predio academia_arcana.png academia_arcana 14 11`

### Entrada das Minas de Aço Negro

```
Crie a arte de uma construção para um jogo 2D de fantasia: Entrada das Minas de Aço Negro.

DESCRIÇÃO: entrada de mina escavada na rocha: boca escura com vigas de madeira, trilhos saindo pela frente, lanternas penduradas, rocha cinza com veios negros brilhantes (Aço Negro). Paleta: #5F5A62 rocha, #2A2730 aço negro, #9B7A50 madeira, #F2C66B lanterna.

TAMANHO NO MAPA: 128x96 px no jogo (8x6 tiles). Proporção da construção (largura x altura vista): aproximadamente 8:6.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `mina_entrada.png` → `processar_cenario.py predio mina_entrada.png mina_entrada 8 6`

### Templo em ruínas (área de ruínas)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Templo em ruínas (área de ruínas).

DESCRIÇÃO: templo antigo de pedra coberto de musgo, colunas quebradas, escadaria central, um altar com um cristal roxo apagado (pista do Ozne). Paleta: #A8A094 pedra gasta, #5E8A4A musgo, #7A5AA8 cristal, #4A4450 sombra.

TAMANHO NO MAPA: 128x112 px no jogo (8x7 tiles). Proporção da construção (largura x altura vista): aproximadamente 8:7.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `templo_ruina.png` → `processar_cenario.py predio templo_ruina.png templo_ruina 8 7`

### Torre do Ozne (isolada, fora da cidade)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Torre do Ozne (isolada, fora da cidade).

DESCRIÇÃO: torre estreita e alta de pedra escura com telhado pontudo violeta, janelas com luz roxa, uma lua crescente dourada no topo. Paleta: #3A3550 pedra, #5B3F8C telhado, #C9A6F2 luz, #F2C14E dourado.

TAMANHO NO MAPA: 80x160 px no jogo (5x10 tiles). Proporção da construção (largura x altura vista): aproximadamente 5:10.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `torre_ozne.png` → `processar_cenario.py predio torre_ozne.png torre_ozne 5 10`

### Fundo de batalha do reino inicial

```
Fundo de batalha para um jogo 2D de criaturas: campina verde nos arredores de uma cidade de magos, com as torres da academia bem pequenas ao fundo, colinas suaves, céu azul com nuvens.
Paleta: #6FAE5F grama, #8CCF78 grama clara, #3E5BA8 telhados, #E9E2D2 pedra, #A8D4EE céu.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_inicial.png` → `processar_cenario.py batalha batalha_inicial.png inicial`

### Mapa-múndi (os 7 reinos)

```
Mapa ilustrado de um continente de fantasia visto de cima, estilo mapa de jogo pintado à mão (pergaminho colorido), com 7 reinos bem distintos ao redor de um vale central verde (o reino inicial, com uma academia de torres azuis):
- norte: reino da neve (montanhas brancas e cristais)
- nordeste: reino do vento (planaltos altos sobre nuvens)
- leste: reino da água (litoral, ilhas e canais)
- sudeste: reino do pântano (mangues e névoa)
- sul: reino do fogo (vulcão e lava)
- sudoeste: reino da pedra (cordilheira e minas)
- oeste: reino da floresta (árvores gigantes)
Formato 16:9. Estilo cartoon limpo, contornos visíveis, cores vivas.
SEM texto, sem nomes escritos, sem rosa dos ventos com letras, sem legenda: os nomes serão colocados pelo jogo.
```

Arquivo: `mapa_mundi.png` → `processar_cenario.py arte mapa_mundi.png mundi`

---

## Reino de Brasária  (elemento: fogo)

- **Capital:** Pira-Alta · **Escola:** Escola da Chama Eterna (nomes provisórios)
- **Visual:** cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze
- **Paleta:** #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Brasária, a cidade em terraços subindo a encosta do vulcão, com a escola no topo.
Visual: cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze.
Paleta principal: #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `fogo_conceito.png` → `processar_cenario.py arte fogo_conceito.png fogo`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Escola da Chama Eterna.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze. Paleta: #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_fogo.png` → `processar_cenario.py predio escola_fogo.png escola_fogo 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena de basalto com telhado vermelho e chaminé fumegante
2) casa média de pedra quente com varanda de bronze e lanterna de brasa
3) sobrado de dois andares com telhado laranja em degraus
Materiais e clima: cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze. Paleta: #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_fogo.png` → `processar_cenario.py casas casas_fogo.png fogo`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) braseiro de bronze aceso
2) lanterna de brasa num poste
3) pedra vulcânica
4) fenda de lava pequena no chão (vista de cima)
5) barril de carvão
6) estátua pequena de salamandra
7) bigorna
8) arbusto seco avermelhado
9) cristal de fogo laranja
Materiais e clima: cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze. Paleta: #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_fogo.png` → `processar_cenario.py objetos objetos_fogo.png fogo`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de fogo: planalto vulcânico ao entardecer, vulcão fumegante no fundo, rios de lava distantes, chão de rocha escura com rachaduras brilhantes nas bordas.
Paleta: #2E2A2F basalto, #5A3A32 pedra quente, #B8452E telha, #E87A2C laranja, #F4C45A ouro de brasa, #8C5A3C madeira, #FFE3A3 luz.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_fogo.png` → `processar_cenario.py batalha batalha_fogo.png fogo`

---

## Reino de Maréolis  (elemento: agua)

- **Capital:** Porto Celeste · **Escola:** Academia das Marés (nomes provisórios)
- **Visual:** cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, detalhes de coral e conchas, velas de barco
- **Paleta:** #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Maréolis, a cidade de canais vista do alto do porto, com a academia numa ilha central.
Visual: cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, detalhes de coral e conchas, velas de barco.
Paleta principal: #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `agua_conceito.png` → `processar_cenario.py arte agua_conceito.png agua`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Academia das Marés.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, detalhes de coral e conchas, velas de barco. Paleta: #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_agua.png` → `processar_cenario.py predio escola_agua.png escola_agua 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena de mármore com cúpula turquesa
2) casa média sobre a água com píer
3) sobrado com varanda de coral e telhado em cúpula
Materiais e clima: cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, detalhes de coral e conchas, velas de barco. Paleta: #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_agua.png` → `processar_cenario.py casas casas_agua.png agua`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) poste com lanterna de concha
2) barco a remo (visto de cima)
3) pilha de redes e boias
4) chafariz de concha
5) coral rosa
6) baú de tesouro molhado
7) pilar de mármore
8) vaso com alga
9) âncora
Materiais e clima: cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, detalhes de coral e conchas, velas de barco. Paleta: #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_agua.png` → `processar_cenario.py objetos objetos_agua.png agua`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de agua: praia de areia clara com mar turquesa calmo, arcos de mármore em ruínas no fundo, céu limpo, chão de areia plano.
Paleta: #F2EEE6 mármore, #2FA7B8 turquesa, #1C5D8C azul fundo, #7FD6E0 água clara, #F08C7A coral, #D9B26A areia dourada, #3B3F5A sombra.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_agua.png` → `processar_cenario.py batalha batalha_agua.png agua`

---

## Reino de Silvânia  (elemento: floresta)

- **Capital:** Raizal · **Escola:** Colégio do Carvalho Ancião (nomes provisórios)
- **Visual:** vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, pontes de corda, cogumelos grandes, lanternas de vaga-lume
- **Paleta:** #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Silvânia, árvores colossais com casas e pontes, e o colégio dentro do maior carvalho.
Visual: vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, pontes de corda, cogumelos grandes, lanternas de vaga-lume.
Paleta principal: #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `floresta_conceito.png` → `processar_cenario.py arte floresta_conceito.png floresta`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Colégio do Carvalho Ancião.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, pontes de corda, cogumelos grandes, lanternas de vaga-lume. Paleta: #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_floresta.png` → `processar_cenario.py predio escola_floresta.png escola_floresta 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena dentro de um tronco oco
2) casa média de madeira com telhado de folhas
3) sobrado na raiz de uma árvore gigante, com escada
Materiais e clima: vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, pontes de corda, cogumelos grandes, lanternas de vaga-lume. Paleta: #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_floresta.png` → `processar_cenario.py casas casas_floresta.png floresta`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) cogumelo gigante vermelho
2) tronco caído com musgo
3) toco de árvore
4) lanterna de vaga-lume
5) arbusto de frutas
6) pedra com musgo
7) flor gigante
8) cerca de galhos
9) colmeia
Materiais e clima: vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, pontes de corda, cogumelos grandes, lanternas de vaga-lume. Paleta: #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_floresta.png` → `processar_cenario.py objetos objetos_floresta.png floresta`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de floresta: clareira de floresta mágica com árvores gigantes ao fundo, raios de luz, chão de grama baixa plano, flores pequenas nas bordas.
Paleta: #3E6B3A folha escura, #6FAE5F folha, #A7D46F broto, #7A5234 madeira, #4A3426 tronco, #E8D48A luz de vaga-lume, #C9645A cogumelo.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_floresta.png` → `processar_cenario.py batalha batalha_floresta.png floresta`

---

## Reino de Nevália  (elemento: neve)

- **Capital:** Geada Alta · **Escola:** Instituto da Aurora Gélida (nomes provisórios)
- **Visual:** cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais de gelo azul, chaminés com fumaça, aurora no céu
- **Paleta:** #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Nevália, cidade nevada no vale entre montanhas, com o instituto de torres de cristal.
Visual: cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais de gelo azul, chaminés com fumaça, aurora no céu.
Paleta principal: #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `neve_conceito.png` → `processar_cenario.py arte neve_conceito.png neve`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Instituto da Aurora Gélida.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais de gelo azul, chaminés com fumaça, aurora no céu. Paleta: #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_neve.png` → `processar_cenario.py predio escola_neve.png escola_neve 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena de pedra com telhado nevado
2) casa média com cristais de gelo no telhado
3) sobrado com torre pontuda nevada
Materiais e clima: cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais de gelo azul, chaminés com fumaça, aurora no céu. Paleta: #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_neve.png` → `processar_cenario.py casas casas_neve.png neve`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) boneco de neve
2) pinheiro nevado
3) cristal de gelo grande
4) trenó
5) lanterna de gelo
6) pilha de lenha
7) pedra coberta de neve
8) poste com bandeira de pano azul
9) fogueira
Materiais e clima: cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais de gelo azul, chaminés com fumaça, aurora no céu. Paleta: #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_neve.png` → `processar_cenario.py objetos objetos_neve.png neve`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de neve: campo nevado aberto, montanhas geladas ao fundo, aurora verde e roxa no céu, chão de neve plano e liso.
Paleta: #EEF4FA neve, #C9D6E6 sombra de neve, #7E93B0 pedra fria, #4A5A78 pedra escura, #6FD0F0 cristal, #9E5A3A madeira, #F2C66B janela acesa.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_neve.png` → `processar_cenario.py batalha batalha_neve.png neve`

---

## Reino de Brumávia  (elemento: pantano)

- **Capital:** Lodo-Fundo · **Escola:** Escola das Brumas (nomes provisórios)
- **Visual:** vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, lanternas verdes de vaga-lume, raízes de mangue
- **Paleta:** #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Brumávia, vila de palafitas no meio do pântano, com a escola sobre uma raiz gigante.
Visual: vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, lanternas verdes de vaga-lume, raízes de mangue.
Paleta principal: #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `pantano_conceito.png` → `processar_cenario.py arte pantano_conceito.png pantano`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Escola das Brumas.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, lanternas verdes de vaga-lume, raízes de mangue. Paleta: #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_pantano.png` → `processar_cenario.py predio escola_pantano.png escola_pantano 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) cabana pequena sobre palafitas
2) casa média de madeira com telhado de junco
3) sobrado sobre raízes de mangue com escada
Materiais e clima: vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, lanternas verdes de vaga-lume, raízes de mangue. Paleta: #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_pantano.png` → `processar_cenario.py casas casas_pantano.png pantano`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) lanterna verde num poste torto
2) barco de tronco
3) vitória-régia grande
4) toco com cogumelos
5) caldeirão borbulhante
6) touceira de junco
7) ponte curta de tábuas (vista de cima)
8) pedra com musgo
9) flor roxa grande
Materiais e clima: vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, lanternas verdes de vaga-lume, raízes de mangue. Paleta: #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_pantano.png` → `processar_cenario.py objetos objetos_pantano.png pantano`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de pantano: pântano enevoado ao entardecer, árvores de mangue retorcidas ao fundo, chão plano de lama seca e musgo, poças pequenas só nas bordas.
Paleta: #2C3A2F sombra, #4F5F35 musgo, #6B7A45 lama, #8A9A5A junco, #5A4430 madeira escura, #B6E36A brilho verde, #7A6A9A flor roxa.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_pantano.png` → `processar_cenario.py batalha batalha_pantano.png pantano`

---

## Reino de Aerília  (elemento: vento)

- **Capital:** Alto-Céu · **Escola:** Academia dos Ventos Altos (nomes provisórios)
- **Visual:** cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes de corda, pedra clara, bandeirolas
- **Paleta:** #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Aerília, planaltos ligados por pontes, com a academia de torres e velas no mais alto.
Visual: cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes de corda, pedra clara, bandeirolas.
Paleta principal: #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `vento_conceito.png` → `processar_cenario.py arte vento_conceito.png vento`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Academia dos Ventos Altos.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes de corda, pedra clara, bandeirolas. Paleta: #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_vento.png` → `processar_cenario.py predio escola_vento.png escola_vento 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena de pedra clara com cata-vento
2) casa média com moinho no telhado
3) sobrado com velas de pano e torre de vigia
Materiais e clima: cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes de corda, pedra clara, bandeirolas. Paleta: #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_vento.png` → `processar_cenario.py casas casas_vento.png vento`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) moinho pequeno
2) cata-vento
3) pipa presa num poste
4) bandeirola colorida
5) balão pequeno amarrado
6) pedra clara
7) arbusto inclinado pelo vento
8) sino de vento
9) caixote com cordas
Materiais e clima: cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes de corda, pedra clara, bandeirolas. Paleta: #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_vento.png` → `processar_cenario.py objetos objetos_vento.png vento`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de vento: topo de planalto acima das nuvens, céu aberto, ilhas flutuantes ao fundo, chão de grama baixa plano.
Paleta: #F3F0E6 pedra clara, #BFD9F0 céu, #5E8FC8 azul, #8CC07A grama alta, #E8E2C8 pano de vela, #A07A50 madeira, #F2B84B bandeira.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_vento.png` → `processar_cenario.py batalha batalha_vento.png vento`

---

## Reino de Durmont  (elemento: pedra)

- **Capital:** Forja-Mãe · **Escola:** Forja das Runas (nomes provisórios)
- **Visual:** cidade escavada na montanha; pilares de pedra, portas maciças, runas douradas entalhadas, forjas e trilhos de minério
- **Paleta:** #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira

### 1. Arte conceitual do reino (fazer primeiro)

Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem nos pedidos seguintes do mesmo reino.

```
Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: Reino de Durmont, a cidade esculpida na montanha, com a forja das runas no coração da rocha.
Visual: cidade escavada na montanha; pilares de pedra, portas maciças, runas douradas entalhadas, forjas e trilhos de minério.
Paleta principal: #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira.
Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, contornos visíveis, cores vivas, sem realismo fotográfico.
Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque.
```

Arquivo: `pedra_conceito.png` → `processar_cenario.py arte pedra_conceito.png pedra`

### 2. Escola do reino (prédio grande)

```
Crie a arte de uma construção para um jogo 2D de fantasia: Forja das Runas.

DESCRIÇÃO: a escola de magia do reino, a maior construção da cidade, com torre central, alas laterais e escadaria na frente. Materiais e clima: cidade escavada na montanha; pilares de pedra, portas maciças, runas douradas entalhadas, forjas e trilhos de minério. Paleta: #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira.

TAMANHO NO MAPA: 224x176 px no jogo (14x11 tiles). Proporção da construção (largura x altura vista): aproximadamente 14:11.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados.
```

Arquivo: `escola_pedra.png` → `processar_cenario.py predio escola_pedra.png escola_pedra 14 11`

### 3. Folha de casas (3 casas)

```
Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:
1) casa pequena de pedra com porta redonda
2) casa média escavada na rocha com runas
3) sobrado de pedra com chaminé de forja
Materiais e clima: cidade escavada na montanha; pilares de pedra, portas maciças, runas douradas entalhadas, forjas e trilhos de minério. Paleta: #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira.
TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três).
```

Arquivo: `casas_pedra.png` → `processar_cenario.py casas casas_pedra.png pedra`

### 4. Folha de objetos (9 objetos)

```
Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:
1) carrinho de mina com minério
2) pilar com runa dourada
3) bigorna
4) pilha de pedras
5) cristal azul
6) barril
7) estátua de guardião de pedra pequena
8) tocha de parede
9) picareta fincada numa pedra
Materiais e clima: cidade escavada na montanha; pilares de pedra, portas maciças, runas douradas entalhadas, forjas e trilhos de minério. Paleta: #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira.
TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, estátuas, árvores) ocupam 1x2 tiles.

ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem.

LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas.
```

Arquivo: `objetos_pedra.png` → `processar_cenario.py objetos objetos_pedra.png pedra`

### 5. Fundo de batalha

```
Fundo de batalha para um jogo 2D de criaturas, reino de pedra: desfiladeiro de pedra com pilares e runas douradas ao fundo, chão de pedra plano e liso, poeira no ar.
Paleta: #6A5F58 pedra, #8A7A68 pedra clara, #3E3634 sombra, #C9A24A ouro de runa, #B86A3A forja, #4F6A7A minério azul, #E8D8B8 poeira.

ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado.
```

Arquivo: `batalha_pedra.png` → `processar_cenario.py batalha batalha_pedra.png pedra`

---
