# Mineração aprimorada (visual e sensação)

Pedido do dono (15/12): a área de mineração está básica (chão claro, cristais pequenos). Referência de clima: caverna
escura onde os **cristais brilhantes** são o destaque, cada veio com uma **barra de vida** (ex.: 245/245) e o ícone da
picareta. **Não muda nenhum número de equilíbrio:** batidas, Aço por batida e recargas continuam os de
`jogo/data/mineracao.json`. Os bônus novos vêm da Fase N.

## Artes (pedidos em `docs/arte/mina-flow.html`; o que já chegou fica em `jogo/arte/`)
- Andares `int_mina_1`, `int_mina_2`, `int_mina_3` (40x22): Galeria das Lanternas, Caverna de Cristais, Abismo do Aço Negro.
- **Só existe um minério: o Aço Negro.** A cor de cada pedra é a **raridade** dela (as 5 de `mineracao.json`:
  branca, verde, azul, vermelha, amarela). Quanto mais rara, **maior** a pedra, mais batidas e mais Aço por batida.
  Sprites `obj_int_mina_pedra_<raridade>_<cheio|meio|vazio>`: rocha preta-azulada de Aço com veios e cristais na cor
  da raridade. Tamanhos: branca e verde 32x32, azul 40x40, vermelha 48x48, amarela 48x64. Não existe "veio de
  aconegro" nem outros minérios (correção do dono, 15/12).
- Objetos `obj_int_mina_*`: vagonete cheio e vazio, arco de viga, lanterna de cristal, mesa do capataz, caixote, pilha
  de minério, fogueira, barreira.
- Entrada nova `mina_entrada_nova` (8x6) no mapa (a `mina_entrada` atual continua); ícones `bencao_forja` e
  `picareta_hud` (o `aco_negro` atual continua).
- Enquanto a arte não chegar: use os sprites atuais e só o código abaixo.

## Código
1. **Escuridão de verdade:** a mina fica escura (CanvasModulate) com luz em volta do mago (já existe a lanterna),
   e cada veio emite uma luz suave da cor da raridade da pedra (PointLight2D pequena, ou um sprite de luz aditivo). O 1º andar
   é menos escuro que o 3º.
2. **Veio com 3 estados:** cheio até 50% das batidas, rachado de 50% a 99%, esgotado quando acaba (e volta ao
   cheio quando recarrega). Sem a arte nova, escureça e encolha o sprite atual para o estado rachado e use o
   toco para o esgotado.
3. **Barra de vida do veio** acima dele enquanto é minerado: "batidas restantes / total" (ex.: 245/245), na cor
   do minério, com o ícone da picareta ao lado. Some 2 s depois que o mago se afasta.
4. **Cada batida:** faíscas na cor da raridade da pedra, 2 a 4 lascas que pulam, o veio treme 2 px, som de picareta
   com 3 variações e o número **"+12"** de Aço subindo em dourado. Com Veio Duplo (talento), o número sai maior,
   com brilho dourado.
5. **Bênção da Forja ativa:** ícone no HUD com o tempo restante (só anda minerando), as faíscas ficam douradas
   e o número vem como "+36 ×3".
6. **Esgotou o veio:** o veio quebra com uma pequena explosão de cristais; as gotas de item (poção, selo etc.)
   saem do veio, giram e voam até a mochila.
7. **Andares:** o 2º andar abre com mago nível 10 e o 3º no nível 25 (as pedras melhores já ficavam no fundo;
   isso só organiza a distribuição). Os veios de cada andar seguem a regra de `nivel_regiao` que já existe.
8. **Acessibilidade:** a opção "reduzir efeitos" (se existir em `config`) diminui tremor e partículas.

## Testes
- `teste_mineracao`: estados do veio por fração de batidas, a barra mostra os números certos, nada de Aço
  diferente do JSON sem bônus.
- Prints: um andar de cada, um veio cheio, um rachado e um esgotado, e a Bênção ativa.
