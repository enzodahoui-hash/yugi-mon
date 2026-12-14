# Fase K: exploração, totens, captura rápida e coleção

Pedido do dono (14/12). Vem **depois** de ligar as artes novas da seção "Artes novas (14/12)" do
[interiores.md](interiores.md). Nomes e visuais são originais: nada de termos ou arte de outros jogos.

Objetivo: o jogo ficar mais **fluido e generoso** no dia a dia. Itens básicos abundantes, captura rápida
para quem só quer colecionar, progresso mesmo com o jogo fechado e uma tela de coleção boa de rolar.

---

## K1. Totens Rúnicos (pontos de coleta no mapa)

- Pedras rúnicas espalhadas pelo mapa com um **disco de runas** em cima. O jogador chega perto, aperta [E] e
  o disco **gira** (animação curta: o disco gira, solta brilho e os ícones dos itens saltam para fora).
- **Muitos**: 8 a 12 por capital/reino, mais nas trilhas e perto das escolas. Ninguém deve andar 20 s sem
  achar um. Coloque pelos geradores de mapa (letra nova na grade, ex.: `T`), não editando os JSON.
- **Recarga**: 3 minutos de tempo real por totem (igual aos arbustos: `jogador.mundo.totens[chave] = hora`).
  Totem usado fica com o disco apagado (roxo escuro); pronto, fica azul brilhante.
- **Drop** (3 a 6 itens por giro, tabela em `data/totens.json` para dar para ajustar):
  | Item | Chance por item | Quantidade |
  |---|---|---|
  | Selo de Cobre | alta | 2–4 |
  | Selo de Prata | média (nível 10+) | 1–2 |
  | Selo de Ouro | baixa (nível 20+) | 1 |
  | Poção / Super Poção (nível 15+) | alta | 1–3 |
  | Essência de Retorno | média | 1 |
  | Frutas (Jabuticaba, Pitanga, Cajá) | baixa | 1 |
  | Envelope de Carta | rara | 1 |
- Totem dá **25 de XP de mago** por giro, e um bônus no **1º giro do dia** (+50).
- Contador no Diário: "Totens girados".

## K2. Itens abundantes

- Começo de jogo: 20 Selos de Cobre, 10 Poções, 3 Essências de Retorno.
- Os preços na loja caem: Selo de Cobre e Poção baratos (são consumíveis de todo dia).
- Mochila com limite alto (ex.: 350 itens, ampliável depois). Se lotar, o totem avisa "Mochila cheia".

## K3. Arremesso automático depois da batalha

- Ao vencer um encontro selvagem, o selo é jogado **sozinho**, sem o jogador precisar escolher:
  usa o selo **padrão** escolhido na mochila (Cobre por padrão; dá para marcar Prata ou Ouro como padrão).
- Continua valendo a regra atual: falhou 3 vezes (`captura_max_tentativas`), a criatura foge, a não ser que
  o jogador use a Carta de Aprisionamento.
- Uma opção em **Opções**: "Captura automática: ligada/desligada" (ligada por padrão). Desligada, fica como hoje.
- Lendárias e chefes de raid **não** entram no automático: continuam com a tela de arremesso.

## K4. Incenso de Captura Direta: "Vela do Laço" (30 min)

- Item consumível. Ao acender, por **30 minutos de jogo** os encontros com criaturas comuns no mapa **não têm
  batalha**: vai direto para a tela de arremesso da H7 (com curva e Boa / Muito Boa / Excelente).
- A chance de captura é **a mesma** de depois de uma batalha (decisão do dono: sem redução); as frutas e a
  precisão do arremesso somam como sempre. Lendárias, cintilantes e chefes ignoram a vela
  (continuam com batalha). Cintilante continua podendo aparecer.
- HUD: ícone da vela com o tempo restante. Acaba com aviso.
- Como conseguir: missões, loja (caro) e raro nos totens.
- Feita para combinar com o **Chá do Estudo**: com os dois acesos, cada captura rápida dá o XP de coleção (K6)
  em dobro. As duas podem estar ativas juntas; o HUD mostra os dois tempos lado a lado.

## K5. Item de XP em dobro: "Chá do Estudo" (30 min)

- Por 30 minutos de jogo: **XP do mago e dos Místicos em dobro** (batalha, captura, evolução, totem).
- Ícone no HUD com o tempo. Não acumula tempo além de 60 min.
- Como conseguir: missões, loja (caro), recompensa de Liga e da escola.

## K6. XP de mago por coleção

Hoje o mago só ganha XP em batalha, missão e escola. Passa a ganhar também:
| Ação | XP de mago |
|---|---|
| Capturar | 100 (+ 50 com arremesso Excelente) |
| 1ª captura de uma espécie | +500 |
| Evoluir um Místico | 500 (1ª evolução da espécie: +1000) |
| Capturar cintilante | +500 |
| Girar totem | 25 (1º do dia +50) |
Valores em `data/progressao.json`, num bloco `xp_colecao`. Rodar a simulação de progressão
antes e depois e anotar no ROADMAP em quanto tempo se chega ao nível 30 e 50.

## K7. Expedição (exploração com o jogo fechado)

- No menu do mago: **Expedição**. O jogador escolhe 1 Místico "batedor" e um reino já aberto.
- Enquanto o jogo está **fechado**, o batedor explora: a cada 20 min de tempo real, 1 encontro com uma
  espécie **comum ou incomum** daquele reino (nada de lendária, dragão ou cintilante... cintilante 1/800).
- Ao abrir o jogo: tela "Sua expedição voltou" com as criaturas encontradas; cada uma gasta 1 selo
  da mochila com a chance base do selo (sem batalha, sem arremesso). Sem selo, ela é só vista (conta no Bestiário).
- **Sem XP** nenhum (nem do mago, nem dos Místicos), como pedido.
- Limite: no máximo **8 horas** contam (24 encontros). Usar `Time.get_unix_time_from_system()` salvo no save
  (`expedicao: {batedor, reino, inicio}` com padrão vazio). Relógio para trás no PC não dá nada.

## K8. Tela de coleção (referência do dono)

Nova tela no menu, aberta também pelo estábulo. Inspiração do dono: uma grade de criaturas que se rola para
baixo, com a mochila ao lado.
- **Esquerda: Místicos** em grade de 3 colunas (rolagem). Cada carta mostra: arte da criatura, **Poder** (número
  grande: fórmula a partir de ATK, DEF, HP e nível), nome ou apelido, estrela de favorito, brilho de
  cintilante, uma barrinha de HP. Toque abre a tela da criatura que já existe.
- Topo: contador "Místicos 152/350", caixa de **busca** por nome e **filtros/ordem**: Poder, Nível,
  Recente, Nome, Número do bestiário, Elemento (7 botões), Raridade, Favoritos, Cintilantes, Lendárias.
- **Direita: Mochila** por categorias com ícone grande e quantidade: Cura (Poção, Super Poção, Essência de
  Retorno), Selos (Cobre, Prata, Ouro), Frutas, Vela do Laço, Chá do Estudo, Cartas, Materiais. Lixeira para
  descartar.
- Tudo com os ícones de `arte/itens/`. Visual do Tema (cards arredondados), legível em 1280x720.

## K9. Mago até o nível 80

Decisão do dono: o personagem vai até o **nível 80** (hoje `mago.nivel_max` é 60). A curva continua
`100 × nível^1,5` (de 49 para 50 são 34.300 XP; de 79 para 80, 70.217; total até o 80 ≈ 2,25 milhões).
- `data/progressao.json`: `mago.nivel_max` = 80.
- Novas classes depois do Arquimago (50): **Grão-Mago** no 65 (deck 22) e **Lenda Arcana** no 80 (deck 25),
  com título e moldura no perfil.
- Cada nível depois do 50 continua dando 1 ponto de atributo. Recompensa simbólica a cada 5 níveis
  (Selos de Ouro, Chá do Estudo, Vela do Laço, Essência Arcana).
- Os Místicos continuam com nível máximo 50 (não mudar sem o dono pedir). Encontros, raids e a revanche de Ozne
  que usam o nível do mago devem ser limitados a 50 para não passar do teto das criaturas.
- Rodar a simulação de progressão: quanto tempo de jogo até o 50 e até o 80 com o XP da K6, e anotar no ROADMAP.

## Ordem sugerida
K2 → K1 → K3 → K6 → K9 → K5 → K4 → K8 → K7. Testes novos: `teste_totens`, `teste_expedicao` e prints da coleção.
Ao terminar, relatório no fim deste arquivo.

---

## Arte para o Flow (o dono gera)

Converter com: totem `misticos cenario predio imagem.png obj_totem_runico 2 3` e `obj_totem_runico_usado 2 3`;
ícones `misticos itens imagem.png 3 1 vela_laco cha_estudo expedicao`.

**Totem Rúnico (pronto)** — 1:1, fundo verde:
```
A single map object for a top-down 3/4 pixel-art RPG world map: a RUNE TOTEM collection point, a short carved
grey stone pillar about 2 tiles wide and 3 tiles tall (one tile = 16x16 pixels) with a round flat stone disk
floating above it, the disk engraved with a ring of glowing bright blue runes, small blue crystals on the base,
moss at the bottom. Plain flat pure GREEN background #00FF00 around the object, no ground, no text.
Crisp pixel art, limited palette, clean dark outlines, 2-3 shading tones, no blur, no glow bloom. Must be ORIGINAL.
```
**Totem Rúnico (usado)**: anexe o de cima e peça: "Same object, but the runes are dark violet and unlit,
the disk is still, no glow."

**Ícones (Vela do Laço, Chá do Estudo, Expedição)** — 16:9, fundo branco:
```
Item icon sheet: 3 separate icons in one row, generous empty space between them, same size. In order:
1) a short violet magic candle with a golden rope tied around it in a loop, small lilac flame;
2) a small teacup with steaming green tea and an open book symbol on the cup, golden rim;
3) a leather explorer backpack with a rolled map and a small compass hanging on it.
Art style: game item icons for a fantasy creature-collecting RPG, clean cel shading, thick dark outline
(never pure black), big simple shapes readable at 48x48 pixels, slight 3/4 view. Plain flat pure WHITE
background, no shadow, no text, no frame. Forbidden: photorealism, 3D render, painterly look, glow bloom.
Must be ORIGINAL.
```
