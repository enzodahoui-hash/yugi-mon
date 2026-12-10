# Prompts para gerar as criaturas (ChatGPT / GPT Image, Canva, Midjourney…)

## Como usar
1. Abra o ChatGPT e cole primeiro o **Bloco de estilo** abaixo. Ele vale para todas as criaturas.
2. Depois cole o prompt de **uma** criatura por vez.
3. Peça sempre: **"PNG com fundo transparente, 1024×1024"**. Se a ferramenta não fizer fundo transparente, peça **fundo branco liso**; o script do projeto remove o fundo.
4. Salve o arquivo com o id da espécie: `brasalim.png`, `marevoa.png`, etc.
5. Coloque o arquivo em `jogo/arte/criaturas/` (ou me envie aqui que eu coloco). Se o fundo for branco, rode:
   ```
   python3 ferramentas/preparar_sprite.py caminho/da/imagem.png brasalim
   ```
6. Pronto: o jogo usa a imagem automaticamente na batalha, no estábulo, no mapa e nas telas de captura. Espécies sem imagem continuam com a arte procedural.

> **Dica para manter a coleção coerente:** gere todas na mesma conversa do ChatGPT. Depois de aprovar a primeira, diga: *"use exatamente o mesmo estilo, traço e iluminação da imagem anterior"*.
>
> **Originalidade:** se o resultado lembrar demais alguma criatura de outro jogo ou desenho, peça uma nova versão destacando os traços únicos da descrição.

---

## Bloco de estilo (cole primeiro)
```
Você vai criar ilustrações de criaturas ORIGINAIS para o meu jogo de fantasia
de colecionar criaturas, chamado provisoriamente de "Místicos". Regras para
TODAS as imagens:
- Estilo: ilustração 2D de jogo, cel-shading limpo, contorno escuro e grosso,
  cores vibrantes, sombreamento suave, olhos grandes e expressivos.
- Corpo inteiro, vista 3/4 de frente, centralizada, ocupando ~85% do quadro.
- Fundo: PNG transparente (ou branco puro e liso, sem sombra no chão).
- Sem texto, sem moldura, sem logotipo, sem cenário.
- 1024×1024.
- Criaturas originais: não copie personagens existentes de nenhum jogo ou anime.
- Evoluções devem manter as cores e os traços principais da forma anterior,
  mas maiores, mais detalhadas e mais imponentes.
```

---

## Criaturas atuais

### brasalim: Brasalim (Fogo, inicial, estágio 1)
```
Brasalim, criatura inicial de FOGO: um pequeno espírito de raposa gordinho, pelagem
laranja viva, barriga creme, orelhas pontudas com pontas em brasa, cauda feita de três
chamas tremulantes, um pequeno topete de fogo na testa. Expressão fofa mas corajosa.
```

### brasarion: Brasarion (Fogo, estágio 2, evolui de Brasalim no nível 16)
```
Brasarion, evolução de Brasalim (FOGO): raposa maior e atlética, pelagem laranja
profunda, peito creme, uma juba de chamas em volta do pescoço, três caudas longas
flamejantes, marcas de brasa nas patas, postura heroica e confiante.
```

### brasoberano: Brasoberano (Fogo/Pedra, estágio 3, evolui no nível 32)
```
Brasoberano, evolução final de Brasarion (FOGO e PEDRA): grande fera raposa-lobo
majestosa, pelagem carmesim-alaranjada, placas de rocha vulcânica nos ombros e nas
costas com rachaduras de magma brilhante, coroa de chifres de obsidiana, cauda enorme
em chamas, postura régia e poderosa.
```

### marevoa: Marévoa (Água, inicial)
```
Marévoa, criatura inicial de ÁGUA: pequena lontra-espírito de quatro patas, pelagem
azul-espuma, juba fluindo em forma de onda quebrando, pequena coroa de coral, barriga
branco-pérola, patas palmadas, cauda longa terminando em barbatana, olhos grandes e
gentis.
```

### ramagal: Ramagal (Floresta, inicial)
```
Ramagal, criatura inicial de FLORESTA: pequeno espírito de filhote de cervo, pelagem
verde-musgo, galhada de galhos com folhas e brotos que brilham levemente, barriga verde
clara com manchas em forma de folha, olhos bondosos, cauda em forma de folha.
```

### granitor: Granitor (Pedra)
```
Granitor, criatura de PEDRA: pequena fera robusta parecida com um rinoceronte, couro
rochoso cinza-marrom, placas de pedra rachadas nas costas, um único chifre cor de
marfim, pequenos cristais âmbar brilhando nas rachaduras, olhar determinado.
```

### ventrilho: Ventrilho (Vento)
```
Ventrilho, criatura de VENTO: pequeno espírito de falcão com penas azul-petróleo claro e
brancas, asas abertas com padrões de correntes de ar nas pontas, crista de três penas,
olhar afiado e confiante, redemoinhos de vento ao redor.
```

### gelino: Gelino (Neve)
```
Gelino, criatura de NEVE: espírito gordinho parecido com um filhote de foca, pelagem
fofa branca e azul-gelo, espinhos de cristal de gelo ao longo das costas, bigodes
congelados, bochechas rosadas, olhos grandes e brilhantes, pequenos flocos de neve
flutuando ao redor.
```

### lodrako: Lodrako (Pântano)
```
Lodrako, criatura de PÂNTANO: pequeno espírito travesso entre crocodilo e salamandra,
pele verde-oliva lamacenta com manchas escuras, orelhas em forma de vitória-régia,
bolhas amarelo-esverdeadas brilhantes subindo das costas, sorriso malandro com um
pequeno dente à mostra.
```

### fumarel: Fumarel (Fogo/Vento, rara)
```
Fumarel, criatura RARA de FOGO e VENTO: pequeno dragão esguio de escamas carmesim,
asas cinza-fumaça com bordas em brasa, cauda que termina num tornado de fogo, chifres
dourados, olhar feroz mas fofo.
```

## Evoluções das iniciais (2 por linha)

### ondaris: Ondaris (estágio 2, evolui de Marévoa no nível 16)
```
Ondaris, evolução de Marévoa (ÁGUA): lontra-espírito maior e elegante, pelagem azul-oceano, juba longa como ondas em movimento, coroa de coral maior, barbatanas nas patas e na cauda, postura ágil e protetora.
```

### glaciomar: Glaciomar (estágio 3, evolui no nível 32)
```
Glaciomar, evolução final de Ondaris (ÁGUA e NEVE): grande fera marinha majestosa, pelagem azul-profundo com placas de gelo cristalino nos ombros, juba de ondas congeladas, coroa de coral e gelo, cauda de barbatana enorme com névoa gelada, olhar sereno e poderoso.
```

### bosquerval: Bosquerval (estágio 2, evolui de Ramagal no nível 16)
```
Bosquerval, evolução de Ramagal (FLORESTA): cervo jovem e esguio, pelagem verde-floresta, galhada maior com folhas e pequenas flores brilhantes, padrões de folhas no corpo, cauda de folhas, postura nobre.
```

### silvanteon: Silvanteon (estágio 3, evolui no nível 32)
```
Silvanteon, evolução final de Bosquerval (FLORESTA e VENTO): grande cervo guardião ancestral, pelagem verde-esmeralda, galhada imensa como uma árvore com folhas que flutuam ao vento, crina de folhas em redemoinho, marcas rúnicas brilhantes, presença majestosa e sábia.
```

### basaltor: Basaltor (estágio 2, evolui de Granitor no nível 16)
```
Basaltor, evolução de Granitor (PEDRA): rinoceronte rochoso maior, couro de basalto escuro, placas de pedra mais grossas, chifre maior de marfim, cristais âmbar maiores brilhando, postura firme.
```

### monturrak: Monturrak (estágio 3, evolui no nível 32)
```
Monturrak, evolução final de Basaltor (PEDRA e PÂNTANO): colosso rochoso enorme coberto de musgo e lama, placas de pedra como montanhas nas costas com pequenas poças e cogumelos, dois chifres de marfim, cristais âmbar e verdes brilhando, aparência de montanha viva.
```

### zefireon: Zefireon (estágio 2, evolui de Ventrilho no nível 16)
```
Zefireon, evolução de Ventrilho (VENTO): falcão-espírito maior, penas azul-petróleo e brancas, asas largas com padrões de correntes de ar, crista longa de penas, garras afiadas, redemoinhos ao redor.
```

### ciclonarca: Ciclonarca (estágio 3, evolui no nível 32)
```
Ciclonarca, evolução final de Zefireon (VENTO e ÁGUA): grande ave de tempestade majestosa, penas azul-tempestade e brancas, asas imensas com bordas de nuvem e gotas de chuva, crista em forma de relâmpago de água, olhos brilhantes, um pequeno ciclone sob suas garras.
```

### gelirao: Gelirão (estágio 2, evolui de Gelino no nível 16)
```
Gelirão, evolução de Gelino (NEVE): foca-espírito maior e robusta, pelagem branca e azul-gelo mais densa, cristais de gelo maiores nas costas, presas pequenas de gelo, bochechas rosadas, olhar determinado.
```

### nevascor: Nevascor (estágio 3, evolui no nível 32)
```
Nevascor, evolução final de Gelirão (NEVE e VENTO): grande fera de nevasca, pelagem branca espessa com padrões azuis, coroa e espinhos de cristal de gelo, uma capa de vento gelado e flocos de neve girando ao redor, presas de gelo, postura imponente.
```

### lodrasco: Lodrasco (estágio 2, evolui de Lodrako no nível 16)
```
Lodrasco, evolução de Lodrako (PÂNTANO): crocodilo-salamandra maior, pele verde-oliva com manchas escuras, orelhas de vitória-régia maiores, bolhas brilhantes nas costas, cauda mais longa, sorriso malandro.
```

### mangrakor: Mangrakor (estágio 3, evolui no nível 32)
```
Mangrakor, evolução final de Lodrasco (PÂNTANO e FLORESTA): grande crocodilo-guardião do mangue, pele verde-escura coberta de raízes de mangue e musgo, vitórias-régias e flores nas costas, bolhas luminosas, mandíbula poderosa, olhar astuto.
```

---

## Modelo para criaturas novas
Preencha a ficha do Q3 e monte assim:
```
[Nome], criatura [RARIDADE] de [ELEMENTO(S)]: [animal/objeto de inspiração],
[tamanho], [cores principais], [detalhes marcantes], [expressão/personalidade].
[Se for evolução: "evolução de X, mantendo as cores e traços de X, porém maior e
mais imponente".]
```

## Outros itens que podem usar o mesmo estilo
- **Ozne:** mago idoso misterioso, manto roxo profundo com estrelas, chapéu pontudo, barba branca longa, cajado com cristal azul, sorriso enigmático. *Retrato do busto, para os diálogos.*
- **Jogador (aprendiz de mago):** jovem aprendiz, manto azul com detalhes dourados, chapéu pontudo azul, bolsa de couro, picareta pequena na cintura.
- **Verso das cartas:** moldura ornamentada dourada sobre fundo roxo profundo, com um olho místico estilizado no centro cercado por 7 runas coloridas (uma por reino). Sem texto.
- **Selos de captura:** medalhão circular com runas (versões cobre, prata e ouro), ícone de jogo, fundo transparente.
