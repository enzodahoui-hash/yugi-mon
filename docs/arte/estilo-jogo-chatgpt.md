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
Aparência: lobo de gelo azul-marinho e branco, crista de cristais de gelo pontiagudos na cabeça e nas costas, cauda azul em forma de chama de água, garras e tornozeleiras de cristal de gelo, olhos turquesa.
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
Aparência: filhote quadrúpede de pedra cinza-escura e marrom, rosto claro com olhos laranja grandes, um cristal laranja grande na testa e outros no dorso, placas de pedra nas patas.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### basaltor: Basaltor
```
Criatura: Basaltor (Pedra), forma 2 de Granitor.
Aparência: fera quadrúpede de basalto escuro mais alta e esguia, peito claro, cristais laranja grandes na cabeça e nas costas, rachaduras de magma laranja nas patas, pequenas pedras flutuando ao redor.
Siga as regras de estilo do jogo. Fundo branco liso, formato quadrado.
```

### monturrak: Monturrak
```
Criatura: Monturrak (Pedra e Pântano), forma 3 de Granitor.
Aparência: golem colossal de pedra escura em pé sobre duas pernas, braços enormes de rocha, rachaduras de magma laranja pelo corpo, cristais laranja nos ombros e na cabeça, pequenas pedras flutuando ao redor.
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


---

# Pessoas: Ozne, o mago do jogador, vilões e moradores

As pessoas seguem **o mesmo estilo** das criaturas (cel shading, contorno grosso,
cores chapadas). Cada personagem precisa de **duas imagens**:

1. **Folha de referência grande** (a mais importante): o personagem de corpo
   inteiro, em pé, de frente, de lado e de costas, na mesma imagem. É a partir
   dela que eu desenho a versão em pixel art que anda pelo mapa, então quanto
   maior e mais clara, melhor. Peça em formato **horizontal** (3:2).
2. **Retratos de expressão** (busto) para as caixas de diálogo e menus:
   formato **quadrado**, 1 expressão por imagem, sempre o mesmo enquadramento.

## Mensagem de estilo para pessoas (cole uma vez, depois da mensagem de estilo)
```
Agora vamos desenhar as PESSOAS do jogo, no MESMO estilo das criaturas:
cel shading chapado, contorno escuro grosso e uniforme, paleta limitada
(no máximo 16 cores por personagem), formas simples e legíveis, sem
realismo, sem pintura, sem texturas finas. Proporção de personagem de RPG
2D: cabeça um pouco grande (cerca de 1/5 da altura), corpo estilizado.
Fundo branco liso, sem cenário, sem sombra no chão, sem texto.

Para cada personagem vou pedir:
1) FOLHA DE REFERÊNCIA: imagem horizontal 3:2, o personagem de corpo
   inteiro, em pé, braços relaxados, repetido 3 vezes lado a lado na
   mesma escala e mesma altura: DE FRENTE, DE LADO (virado para a
   esquerda) e DE COSTAS. Roupas e cores idênticas nas 3 vistas.
2) RETRATOS: imagem quadrada 1:1, busto (do peito para cima), rosto
   levemente virado para a direita, uma expressão por imagem, sempre
   o mesmo enquadramento e tamanho de cabeça.

Confirme que entendeu e aguarde o primeiro personagem.
```

## Pedido de folha de referência (modelo)
```
FOLHA DE REFERÊNCIA de NOME: DESCRIÇÃO.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```

## Pedido de retrato (modelo, um por expressão)
```
RETRATO de NOME, expressão: EXPRESSÃO. Mesmo personagem da folha de
referência, busto, formato quadrado, seguindo as regras de estilo.
```

> Dica: peça a folha de referência primeiro e **anexe-a** em todos os pedidos de
> retrato do mesmo personagem. Assim o rosto e as roupas ficam iguais.

## Pedidos prontos

### ozne: Ozne (mentor, e vilão secreto)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Ozne: mago idoso e alto, barba branca longa, manto violeta-escuro com bordados dourados de runas, chapéu pontudo largo, cajado de madeira com um cristal azul na ponta. Rosto de avô gentil, mas o sorriso tem algo levemente inquietante. Detalhe escondido: um pequeno broche em forma de olho dourado no manto (pista de que ele lidera a Ordem do Eclipse).
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (4): neutro (sorriso gentil), falando, mão erguida explicando, sério e misterioso, sorriso sombrio (para o final).
```
RETRATO de Ozne, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### mago_a: Mago jogador (versão A)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Mago jogador: jovem aprendiz de mago, manto azul simples com capuz, chapéu pontudo azul com uma faixa dourada, bolsa de couro de lado com cartas mágicas aparecendo, botas marrons, cabelo castanho curto, expressão curiosa e corajosa.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (4): neutro, feliz, determinado, surpreso.
```
RETRATO de Mago jogador, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### mago_b: Mago jogador (versão B)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Mago jogador: jovem aprendiz de maga, manto azul simples com capuz, chapéu pontudo azul com uma faixa dourada, bolsa de couro de lado com cartas mágicas aparecendo, botas marrons, cabelo ruivo preso em trança, expressão curiosa e corajosa.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (4): neutro, feliz, determinada, surpresa.
```
RETRATO de Mago jogador, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### eclipse_soldado: Ordem do Eclipse: mago renegado
Folha de referência:
```
FOLHA DE REFERÊNCIA de Ordem do Eclipse: mago renegado: mago renegado de manto negro com detalhes vermelho-sangue, capuz, máscara de metal escuro com um eclipse gravado na testa, faixa vermelha na cintura, mãos com runas brilhando em vermelho.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (3): neutro ameaçador, atacando, mão para frente com runa vermelha, derrotado, ajoelhado.
```
RETRATO de Ordem do Eclipse: mago renegado, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### eclipse_lider: Ordem do Eclipse: comandante
Folha de referência:
```
FOLHA DE REFERÊNCIA de Ordem do Eclipse: comandante: comandante da Ordem do Eclipse, armadura leve negra e vermelha sob um manto longo rasgado na barra, ombreiras com o símbolo do eclipse, máscara que cobre só metade do rosto, olhos vermelhos, cajado com uma lua negra na ponta.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (3): neutro ameaçador, rindo, furioso.
```
RETRATO de Ordem do Eclipse: comandante, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### lia: Lia (moradora da praça)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Lia: jovem moradora, vestido verde-claro com avental creme, cabelo castanho em coque, cesta de flores no braço, sorridente.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, feliz.
```
RETRATO de Lia, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### bento: Bento (minerador)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Bento: homem forte de meia-idade, roupa de minerador marrom com suspensórios, capacete de couro com lanterna, picareta no ombro, bigode, sujo de pó de pedra.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, orgulhoso.
```
RETRATO de Bento, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### iara: Iara (guia dos Místicos)
Folha de referência:
```
FOLHA DE REFERÊNCIA de Iara: jovem estudiosa de Místicos, túnica azul-petróleo, óculos redondos, cabelo preto longo, caderno de anotações na mão, lupa pendurada no cinto.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, explicando.
```
RETRATO de Iara, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### mercadora: Mercadora do mercado
Folha de referência:
```
FOLHA DE REFERÊNCIA de Mercadora do mercado: mercadora simpática de meia-idade, roupas vermelhas e mostarda, lenço na cabeça, avental com bolsos cheios de frascos de poção.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, oferecendo um item.
```
RETRATO de Mercadora do mercado, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### guarda: Guarda da guilda
Folha de referência:
```
FOLHA DE REFERÊNCIA de Guarda da guilda: guarda da cidade, armadura leve prateada e azul com o brasão da guilda (uma estrela de 7 pontas), lança, capacete aberto, postura séria.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, bloqueando o caminho.
```
RETRATO de Guarda da guilda, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### cacador: Caçador da floresta
Folha de referência:
```
FOLHA DE REFERÊNCIA de Caçador da floresta: caçador da floresta, capa verde com capuz, roupas de couro, arco nas costas, barba curta, olhar atento.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, apontando para a floresta.
```
RETRATO de Caçador da floresta, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

### pescadora: Pescadora do lago
Folha de referência:
```
FOLHA DE REFERÊNCIA de Pescadora do lago: pescadora idosa, chapéu de palha largo, roupa azul desbotada, vara de pescar, sorriso calmo.
Corpo inteiro, de frente, de lado e de costas, lado a lado, formato 3:2,
seguindo as regras de estilo.
```
Retratos (2): neutro, pensativa.
```
RETRATO de Pescadora do lago, expressão: <uma das expressões acima>.
Mesmo personagem da folha de referência anexada, busto, formato quadrado,
seguindo as regras de estilo.
```

## Checklist das pessoas
- [ ] Mesmo estilo das criaturas (contorno grosso, cores chapadas)
- [ ] Folha de referência: frente, lado e costas, mesma altura e mesmas roupas
- [ ] Fundo branco liso, sem cenário e sem texto
- [ ] Retratos: mesmo enquadramento em todas as expressões
- [ ] Nomes dos arquivos: `ozne_referencia`, `ozne_neutro`, `ozne_falando`...
