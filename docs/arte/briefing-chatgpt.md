# Briefing para gerar a arte no ChatGPT

Use este arquivo numa **conversa nova** do ChatGPT (modelo com geração de imagem).
A ordem importa:

1. Cole a **Mensagem 1 (contexto)**.
2. **Anexe as imagens de referência** que já temos (lista abaixo). Elas mostram o estilo aprovado.
3. Peça uma imagem por vez, colando os prompts da seção que você quiser.
4. Baixe cada imagem e me envie aqui (ou coloque em `jogo/arte/criaturas/<id>.png`). Eu limpo o fundo, ajusto o tamanho e ligo no jogo.

> Se a imagem sair parecida demais com alguma criatura de outro jogo ou anime, responda:
> **"Está parecido demais com uma criatura existente. Refaça destacando os traços únicos da descrição."**

---

> **Importante:** antes de pedir qualquer criatura, use o guia de estilo em
> [`estilo-jogo-chatgpt.md`](estilo-jogo-chatgpt.md). Ele evita imagens realistas ou
> detalhadas demais para o jogo.

## Imagens de referência para anexar

Estão no repositório em `jogo/arte/criaturas/`:

| Arquivo | Criatura | Por que anexar |
|---|---|---|
| `brasalim.png` | Brasalim (Fogo) | estilo de referência principal |
| `marevoa.png` | Marévoa (Água) | traço e cores |
| `ramagal.png` | Ramagal (Floresta) | traço e cores |
| `granitor.png` | Granitor (Pedra) | criatura mais "pesada" |
| `ventrilho.png` | Ventrilho (Vento) | asas e penas |
| `gelino.png` | Gelino (Neve) | criatura fofa |

Para gerar uma **evolução**, anexe também a imagem da forma anterior (por exemplo, `brasalim.png` para gerar Brasarion).

---

## Mensagem 1: contexto (cole primeiro)

```
Estou criando um jogo 2D de fantasia para uso pessoal, chamado provisoriamente
"Místicos". É um mundo de magos e criaturas: o jogador é um aprendiz de mago,
explora reinos, captura criaturas ("Místicos") em batalhas por turnos e usa
cartas mágicas para mudar o rumo das lutas.

Existem 7 elementos, cada um com um reino: Fogo, Água, Floresta, Pedra, Vento,
Neve e Pântano. Cada reino tem uma criatura inicial, e cada inicial tem 2
evoluções (3 formas no total). Uma criatura pode ter 2 elementos.

Vou te mandar imagens das criaturas que já estão prontas. Elas definem o ESTILO
OFICIAL. Todas as próximas devem parecer da mesma coleção.

Regras para TODAS as imagens de criatura:
- Ilustração 2D de jogo, cel-shading limpo, contorno escuro e grosso, cores
  vibrantes, sombreamento suave, olhos grandes e expressivos.
- Corpo inteiro, vista 3/4 de frente, centralizada, ocupando ~85% do quadro.
- Fundo branco puro e liso (ou transparente). Sem sombra no chão, sem cenário,
  sem texto, sem moldura.
- Formato quadrado, 1024x1024.
- Criaturas 100% ORIGINAIS: não copie nem imite personagens de nenhum jogo,
  anime ou desenho existente.
- Evoluções: mantenha as cores principais, a "assinatura" visual e a
  personalidade da forma anterior, mas deixe a criatura maior, mais detalhada,
  mais imponente e com proporções mais adultas (patas mais longas, postura
  mais confiante). A 3ª forma é majestosa e poderosa, quase um guardião.

Responda "Entendido" e espere eu pedir a primeira imagem.
```

---

## Mensagem 2: criaturas que ainda faltam (formas iniciais)

### lodrako: Lodrako (Pântano, inicial)
```
Gere Lodrako, criatura inicial de PÂNTANO: pequeno espírito travesso entre
crocodilo e salamandra, pele verde-oliva lamacenta com manchas escuras, orelhas
em forma de vitória-régia, bolhas amarelo-esverdeadas brilhantes subindo das
costas, sorriso malandro com um dentinho à mostra. Fofo, pequeno, pose
brincalhona.
```

### fumarel: Fumarel (Fogo e Vento, rara, não evolui)
```
Gere Fumarel, criatura RARA de FOGO e VENTO que não evolui: pequeno dragão
esguio de escamas carmesim, asas cinza-fumaça com bordas em brasa, cauda que
termina num pequeno tornado de fogo, chifres dourados, olhar feroz mas fofo.
Deve parecer especial e raro.
```

---

## Mensagem 3: evoluções (anexe a forma anterior junto)

Para cada uma, comece com: **"Esta é a forma anterior (anexo). Gere a evolução:"**

### brasarion: Brasarion (Fogo, 2ª forma de Brasalim)
```
Brasarion, evolução de Brasalim (FOGO): raposa de fogo maior, mais esguia e
confiante. Pelagem laranja-intensa e carmesim com peito creme, patas mais
longas, TRÊS caudas de chamas, marcas de brasa brilhando nas patas, crista de
fogo na testa, olhar determinado.
```

### brasoberano: Brasoberano (Fogo e Pedra, 3ª forma)
```
Brasoberano, evolução final de Brasarion (FOGO e PEDRA): grande raposa
guardiã majestosa, pelagem carmesim com placas de rocha vulcânica nos ombros e
nas costas, rachaduras com lava brilhante, juba de chamas, cinco caudas de
fogo, chifres de obsidiana, postura imponente de rei.
```

### ondaris: Ondaris (Água, 2ª forma de Marévoa)
```
Ondaris, evolução de Marévoa (ÁGUA): lontra-espírito maior e elegante,
pelagem azul-oceano, juba longa como ondas em movimento, coroa de coral maior,
barbatanas nas patas e na cauda, postura ágil e protetora.
```

### glaciomar: Glaciomar (Água e Neve, 3ª forma)
```
Glaciomar, evolução final de Ondaris (ÁGUA e NEVE): grande fera marinha
majestosa, pelagem azul-profundo com placas de gelo cristalino nos ombros,
juba de ondas congeladas, coroa de coral e gelo, cauda de barbatana enorme
envolta em névoa gelada, olhar sereno e poderoso.
```

### bosquerval: Bosquerval (Floresta, 2ª forma de Ramagal)
```
Bosquerval, evolução de Ramagal (FLORESTA): cervo jovem e esguio, pelagem
verde-floresta, galhada maior com folhas e pequenas flores brilhantes,
padrões de folhas no corpo, cauda de folhas, postura nobre.
```

### silvanteon: Silvanteon (Floresta e Vento, 3ª forma)
```
Silvanteon, evolução final de Bosquerval (FLORESTA e VENTO): grande cervo
guardião ancestral, pelagem verde-esmeralda, galhada imensa como uma árvore
com folhas flutuando ao vento, crina de folhas em redemoinho, marcas rúnicas
brilhantes, presença majestosa e sábia.
```

### basaltor: Basaltor (Pedra, 2ª forma de Granitor)
```
Basaltor, evolução de Granitor (PEDRA): rinoceronte rochoso maior, couro de
basalto escuro, placas de pedra mais grossas, chifre maior de marfim,
cristais âmbar maiores brilhando, postura firme.
```

### monturrak: Monturrak (Pedra e Pântano, 3ª forma)
```
Monturrak, evolução final de Basaltor (PEDRA e PÂNTANO): colosso rochoso
enorme coberto de musgo e lama, placas de pedra como montanhas nas costas com
pequenas poças e cogumelos, dois chifres de marfim, cristais âmbar e verdes
brilhando, aparência de montanha viva.
```

### zefireon: Zefireon (Vento, 2ª forma de Ventrilho)
```
Zefireon, evolução de Ventrilho (VENTO): falcão-espírito maior, penas
azul-petróleo e brancas, asas largas com padrões de correntes de ar, crista
longa de penas, garras afiadas, redemoinhos ao redor.
```

### ciclonarca: Ciclonarca (Vento e Água, 3ª forma)
```
Ciclonarca, evolução final de Zefireon (VENTO e ÁGUA): grande ave de
tempestade majestosa, penas azul-tempestade e brancas, asas imensas com bordas
de nuvem e gotas de chuva, crista em forma de relâmpago de água, olhos
brilhantes, um pequeno ciclone sob as garras.
```

### gelirao: Gelirão (Neve, 2ª forma de Gelino)
```
Gelirão, evolução de Gelino (NEVE): foca-espírito maior e robusta, pelagem
branca e azul-gelo mais densa, cristais de gelo maiores nas costas, pequenas
presas de gelo, bochechas rosadas, olhar determinado.
```

### nevascor: Nevascor (Neve e Vento, 3ª forma)
```
Nevascor, evolução final de Gelirão (NEVE e VENTO): grande fera de nevasca,
pelagem branca espessa com padrões azuis, coroa e espinhos de cristal de
gelo, capa de vento gelado com flocos de neve girando ao redor, presas de
gelo, postura imponente.
```

### lodrasco: Lodrasco (Pântano, 2ª forma de Lodrako)
```
Lodrasco, evolução de Lodrako (PÂNTANO): crocodilo-salamandra maior, pele
verde-oliva com manchas escuras, orelhas de vitória-régia maiores, bolhas
brilhantes nas costas, cauda mais longa, sorriso malandro.
```

### mangrakor: Mangrakor (Pântano e Floresta, 3ª forma)
```
Mangrakor, evolução final de Lodrasco (PÂNTANO e FLORESTA): grande
crocodilo-guardião do mangue, pele verde-escura coberta de raízes de mangue e
musgo, vitórias-régias e flores nas costas, bolhas luminosas, mandíbula
poderosa, olhar astuto.
```

---

## Mensagem 4: personagens (retrato, para diálogos e menus)

```
Agora, no mesmo estilo de ilustração (mas são PESSOAS, não criaturas), gere
retratos de busto, olhando levemente para o lado, fundo branco liso, sem texto:
```

- **Ozne:** `Ozne, um mago idoso e misterioso, mentor do jogador. Manto violeta-escuro com bordados dourados de runas, chapéu pontudo largo, barba branca longa, olhos gentis mas com um brilho enigmático. Segura um cajado com um cristal azul. Ele parece um avô sábio, mas há algo levemente inquietante no sorriso.`
- **Mago jogador:** `Jovem aprendiz de mago, manto azul simples com capuz e chapéu pontudo, bolsa de couro com cartas mágicas, expressão curiosa e corajosa. Neutro em gênero, para servir a qualquer jogador.`
- **Ordem do Eclipse (vilões):** `Mago renegado da Ordem do Eclipse: manto negro com detalhes vermelho-sangue, máscara de metal com um eclipse gravado, aura escura, mãos com runas brilhando em vermelho.`

---

## Mensagem 5: cartas e itens

### Verso das cartas (original)
```
Gere o VERSO de uma carta de jogo de fantasia, proporção 2:3 (vertical),
design ORIGINAL. Fundo azul-noite profundo com textura de pergaminho mágico,
moldura dourada ornamentada, e no centro um grande olho arcano dentro de um
losango, cercado por um círculo de 7 runas (uma para cada elemento: chama,
gota, folha, pedra, vento, floco de neve, bolha). Sutilmente, no reflexo do
olho, uma silhueta de chapéu de mago. Sem texto. Simétrico. Não copie verso
de nenhum jogo de cartas existente.
```

### Moldura da frente da carta
```
Gere uma MOLDURA vazia para a frente de uma carta de fantasia, proporção 2:3:
moldura dourada e roxa, espaço retangular para ilustração no topo (60% da
altura), faixa para o nome em cima, caixa de texto clara embaixo, uma pedra
preciosa redonda no canto superior direito (custo de mana). Sem texto. Fundo
transparente fora da carta.
```

### Selos de captura (os "itens de captura")
```
Gere 4 ícones de itens, lado a lado, fundo branco: selos mágicos de captura
em forma de medalhão rúnico redondo, cada um de um metal: 1) Cobre (simples,
runa gravada), 2) Prata (mais ornamentado, brilho azul), 3) Ouro (detalhes
finos, brilho dourado), 4) Arcano (cristal roxo flutuando no centro, aura
mágica). Estilo de ícone de jogo, contorno escuro, sem texto.
```

### Ícones de itens
```
Gere uma folha de ícones de itens de jogo de fantasia, 3 colunas x 3 linhas,
fundo branco, mesmo estilo: poção de cura (frasco vermelho), super poção
(frasco rosa maior), reviver (pena dourada com brilho), Pó Arcano (pilha de
pó cintilante roxo), fragmento de minério, Aço Negro (barra de metal escuro
com reflexo azul), pedra de evolução universal (gema arco-íris), erva de cura
(folha verde), flor da visão (flor azul brilhante). Sem texto.
```

---

## Como me devolver

- Uma imagem por criatura, com o nome do arquivo igual ao id: `brasarion.png`, `lodrako.png`...
- Pode mandar direto aqui na conversa. Eu coloco no projeto, removo o fundo e ajusto o tamanho.
- Os ids estão nos títulos acima (a palavra antes dos dois-pontos).
