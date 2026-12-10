# Estilo de arte do jogo: guia para o ChatGPT

As artes enviadas até agora são lindas, mas várias estão **detalhadas demais**:
pelo fio a fio, pintura com luz realista, partículas soltas, chão, água e
plantas em volta. No jogo isso causa três problemas:

1. **Some no tamanho real.** Na batalha a criatura aparece com 150 a 330 px,
   e no mapa com bem menos. Muito detalhe vira "ruído".
2. **Não combina com o mapa**, que é pixel art simples.
3. **Não dá para animar nem recolorir** (variante rara, efeito de dano,
   versão pequena para o mapa) sem refazer tudo.

O estilo abaixo é o **padrão oficial do jogo**: ilustração de jogo com
sombreamento chapado (cel shading), contorno forte e cores limitadas. É o
mesmo tipo de arte usado em jogos de criaturas em 2D, e eu consigo
reproduzir e animar dentro do Godot.

## Como usar
1. Abra **um chat novo** no ChatGPT.
2. Cole a **Mensagem de estilo** (uma vez só, no começo).
3. Anexe 1 ou 2 artes que já ficaram no padrão, como referência de estilo.
4. Cole o pedido da criatura. Para redesenhar uma que já existe, anexe a arte
   atual e use o pedido de **redesenho**.
5. Confira com a **checklist** no fim. Se falhar, peça: *"refaça mais simples,
   seguindo as regras de estilo"*.

---

## Mensagem de estilo (cole primeiro)
```
Você vai desenhar as criaturas do meu jogo 2D. TODAS as imagens deste chat
seguem estas regras de estilo, sem exceção:

ESTILO
- Ilustração de jogo 2D com cel shading (sombreamento chapado), estilo
  "sprite de jogo de criaturas", NÃO realista, NÃO pintura digital.
- Contorno escuro grosso e uniforme em volta de toda a criatura
  (marrom-escuro ou azul-escuro, nunca preto puro).
- Cores chapadas: cada área tem 1 cor base + no máximo 2 tons de sombra
  + 1 brilho. Sem degradês suaves, sem textura.
- Paleta limitada: no máximo 12 a 16 cores na criatura inteira.
- Pelos, penas, escamas e folhas desenhados como POUCAS formas grandes
  (tufos, mechas, placas), nunca fio a fio.
- Formas grandes, simples e fáceis de reconhecer em tamanho pequeno
  (a silhueta precisa ser clara em 128x128 pixels).
- Olhos grandes e expressivos, com 1 brilho branco.

COMPOSIÇÃO
- Formato QUADRADO 1:1.
- Corpo inteiro, centralizado, ocupando cerca de 80% da imagem.
- Vista 3/4, virada levemente para a ESQUERDA, patas/pés visíveis.
- Fundo BRANCO LISO, sem chão, sem água, sem grama, sem cenário.
- Sem sombra projetada no chão.
- Efeitos elementais (fogo, água, vento, gelo, folhas) só COLADOS ao corpo
  e simples: no máximo 2 ou 3 formas. Nada de partículas, bolhas, flocos
  ou folhas soltas espalhadas pela imagem.
- Sem texto, sem moldura, sem assinatura.

PROIBIDO
- Fotorrealismo, renderização 3D, pintura a óleo/aquarela, iluminação
  cinematográfica, brilho/bloom forte, profundidade de campo, desfoque.
- Excesso de detalhes pequenos, texturas finas, reflexos complexos.

CONSISTÊNCIA
- Evoluções da mesma linha mantêm as mesmas cores, marcas e traços do
  rosto; ficam maiores e mais elaboradas, mas no mesmo nível de detalhe.
- Mesmo traço, mesma grossura de contorno e mesmo nível de simplicidade
  em todas as criaturas.

Confirme que entendeu e aguarde o primeiro pedido.
```

---

## Pedido de redesenho (para uma criatura que já existe)
Anexe a arte atual dela e cole:
```
Redesenhe esta criatura seguindo as regras de estilo do jogo: mesma
criatura, mesmas cores e marcas, mesma pose, mas com cel shading
chapado, contorno grosso, paleta limitada, menos detalhes, sem chão e
sem efeitos soltos. Fundo branco liso, formato quadrado.
```

## Pedido de criatura nova (modelo)
```
Criatura: NOME (ELEMENTO[S]), FORMA.
Aparência: DESCRIÇÃO EM POUCAS CARACTERÍSTICAS MARCANTES.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

---

## Pedidos prontos das 22 criaturas atuais
Use com a arte atual anexada (redesenho) ou sozinho (do zero). Para
evoluções, anexe também a forma anterior já no estilo novo.

### brasalim: Brasalim
```
Criatura: Brasalim (Fogo), forma 1.
Aparência: raposinha filhote laranja, peito e focinho creme, olhos grandes castanhos, uma chama na testa e nas pontas das orelhas, rabo que vira chama.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### brasarion: Brasarion
```
Criatura: Brasarion (Fogo), forma 2 de Brasalim.
Aparência: raposa jovem mais alta e esguia, laranja e creme, 3 caudas de fogo, marcas de brasa nas patas, olhar confiante.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### brasoberano: Brasoberano
```
Criatura: Brasoberano (Fogo e Pedra), forma 3 de Brasalim.
Aparência: raposa adulta grande e imponente, várias caudas de fogo em leque, placas de obsidiana preta com rachaduras de lava nas patas e nas costas, coroa de chamas na cabeça.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### marevoa: Marévoa
```
Criatura: Marévoa (Água), forma 1.
Aparência: lontra filhote azul-água clara, barriga branca, pequeno coral rosa na cabeça, cauda de peixe com barbatana.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### ondaris: Ondaris
```
Criatura: Ondaris (Água), forma 2 de Marévoa.
Aparência: lontra maior azul, juba em forma de ondas, coral rosa maior, cauda de barbatana larga.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### glaciomar: Glaciomar
```
Criatura: Glaciomar (Água e Neve), forma 3 de Marévoa.
Aparência: grande fera marinha azul e branca, juba de ondas que viram gelo, coral rosa, placas de gelo nas patas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### ramagal: Ramagal
```
Criatura: Ramagal (Floresta), forma 1.
Aparência: filhote de cervo verde-oliva, barriga creme, dois galhinhos com brotos na cabeça, uma folha na orelha.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### bosquerval: Bosquerval
```
Criatura: Bosquerval (Floresta), forma 2 de Ramagal.
Aparência: cervo jovem verde, chifres de galhos com flores brancas pequenas, folhas no peito e nas patas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### silvanteon: Silvanteon
```
Criatura: Silvanteon (Floresta e Vento), forma 3 de Ramagal.
Aparência: cervo adulto grande, chifres enormes de galhos, folhas no corpo e uma faixa de vento verde-clara ao redor do pescoço.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### granitor: Granitor
```
Criatura: Granitor (Pedra), forma 1.
Aparência: rinoceronte filhote de pedra cinza-marrom, chifre de marfim, pequenos cristais laranja no dorso, faixas de metal escuro nas patas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### basaltor: Basaltor
```
Criatura: Basaltor (Pedra), forma 2 de Granitor.
Aparência: rinoceronte de basalto escuro, rachaduras douradas, cristais âmbar grandes nas costas, chifre maior.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### monturrak: Monturrak
```
Criatura: Monturrak (Pedra e Pântano), forma 3 de Granitor.
Aparência: rinoceronte-colosso de pedra coberto de musgo verde, cristais verdes e âmbar nas costas, dois chifres, cogumelos pequenos no dorso.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### ventrilho: Ventrilho
```
Criatura: Ventrilho (Vento), forma 1.
Aparência: filhote de pássaro branco com pontas azul-turquesa, crista de 3 penas, asas pequenas abertas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### zefireon: Zefireon
```
Criatura: Zefireon (Vento), forma 2 de Ventrilho.
Aparência: falcão branco e turquesa, asas largas abertas com um desenho de espiral de vento em cada asa, crista longa.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### ciclonarca: Ciclonarca
```
Criatura: Ciclonarca (Vento e Água), forma 3 de Ventrilho.
Aparência: grande ave de tempestade azul e branca, bordas das asas em forma de nuvem, crista em forma de raio, um pequeno redemoinho de água sob as garras.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### gelino: Gelino
```
Criatura: Gelino (Neve), forma 1.
Aparência: filhote de foca branco e redondo, bochechas rosadas, olhos grandes azuis, 3 cristaizinhos de gelo nas costas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### gelirao: Gelirão
```
Criatura: Gelirão (Neve), forma 2 de Gelino.
Aparência: foca grande e peluda branca, fileira de cristais de gelo azul nas costas, presinhas, bochechas rosadas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### nevascor: Nevascor
```
Criatura: Nevascor (Neve e Vento), forma 3 de Gelino.
Aparência: fera de nevasca grande, pelagem branca com listras azuis, coroa de cristais de gelo, uma capa de vento gelado nas costas, garras de gelo.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### lodrako: Lodrako
```
Criatura: Lodrako (Pântano), forma 1.
Aparência: filhote de salamandra verde com pintas escuras, duas folhas de vitória-régia como orelhas, barriga creme, 3 bolhas verdes de lama nas costas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### lodrasco: Lodrasco
```
Criatura: Lodrasco (Pântano), forma 2 de Lodrako.
Aparência: réptil maior tipo jacaré verde com pintas escuras, folhas grandes na cabeça, bolhas de lama no dorso, ponta da cauda com folhas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### mangrakor: Mangrakor
```
Criatura: Mangrakor (Pântano e Floresta), forma 3 de Lodrako.
Aparência: crocodilo-colosso verde-escuro, raízes de mangue enroladas nas patas e no corpo, vitórias-régias e uma flor de lótus rosa nas costas, musgo.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### fumarel: Fumarel
```
Criatura: Fumarel (Fogo e Vento), rara, não evolui.
Aparência: dragãozinho vermelho, barriga creme, asas de morcego cinza-escuro, chifres dourados, chama na ponta da cauda.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

---

## Checklist: a imagem serve para o jogo?
- [ ] Fundo branco liso, sem chão, água, plantas ou cenário
- [ ] Contorno escuro e grosso em volta de tudo
- [ ] Cores chapadas (dá para contar os tons), sem aparência de pintura
- [ ] Nada solto voando pela imagem (bolhas, flocos, folhas, faíscas)
- [ ] Reduzindo para 128 px (ou olhando de longe), ainda dá para saber
      qual criatura é
- [ ] Formato quadrado, corpo inteiro, virada para a esquerda
- [ ] Mesmas cores e marcas da forma anterior (se for evolução)

## O que eu faço com a imagem
- Removo o fundo, recorto e padronizo o tamanho.
- Gero a **versão pequena em pixel art** para o mapa (companheiro que segue
  o mago) a partir dessa mesma arte, então não precisa pedir ao ChatGPT.
- Gero as variantes (rara/brilhante, efeito de dano, caída) por código.
