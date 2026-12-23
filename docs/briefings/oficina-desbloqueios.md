# Mural da Oficina: árvore de desbloqueios

Pedido do dono (15/12). com referência de um mural de contatos (quadro escuro. linhas finas. um retrato no centro e
ramos com cartões e ícones quadrados). Aqui ele vira o **Mural da Oficina**: a **Ferreira** no centro e 6 ramos com
o que o mago pode desbloquear. pagando **Aço Negro** e **Essência Mística**. A cor da borda de cada nó é a raridade.
a mesma escala das pedras de Aço (comum. verde. azul. vermelha. amarela): quanto mais rara. mais cara.

- Dados: `docs/briefings/oficina-desbloqueios.json` (copie para `jogo/data/oficina.json`). Gerado por
  `ferramentas/gerar_oficina.py`; para mudar preço ou efeito. edite o gerador e rode de novo.
- Prévia visual e pedidos de arte: `docs/arte/oficina-mural.html`.
- Ícones provisórios das 5 picaretas já estão em `jogo/arte/itens/picareta_<raridade>.png`. Os outros ícones vêm
  pela página do Flow; até chegarem. mostre o nó com um "?" e a cor da raridade (não é botão falso: o nó funciona).
- Total: 45 nós; tudo comprado custa 968.700 Aço e 53.930 Essência.

Esta é a **Fase P**, depois da Fase O. Não muda batalha nem captura além do que os nós dizem.

## 0. O que foi feito (17/12)
- Implementado: `jogo/scripts/core/oficina.gd`, tela `tela_oficina.gd` (botão **Oficina** [O] na barra), `teste_oficina`.
- 42 nós: as 3 mochilas saíram, porque a bolsa não tem mais limite (pedido do dono). A Rede de Expedição não pede mais a Isca.
- Funcionam: as 9 peças de picareta (batida, Aço, Gema, Golpe Lendário), botas, luvas, desconto de selos, Rede de
  Expedição, Amuleto Cintilante, casa (é o mesmo ampliar do construtor, com o preço de `casa.json`), Baús Extra
  (+100 e +200 no armazém) e as faixas de móveis por preço (comum até 500, verde até 1.500, azul até 5.000, vermelha
  até 20.000, amarela todos). Save antigo: os móveis que o mago já tinha liberam a faixa deles.
- "Em breve" (sem sistema ainda, conferido em 23/12): Lanterna de Mineiro, Bússola de Veios, Lanterna de Cristal e Isca Aromática.
- O Modo Foto e a Decoração são abertos a todos. Os nós deles só somam um extra (23/12): **Lentes de Foto** (`modo_foto`) dá
  4 filtros a mais e **Papéis e Pisos** (`papeis_pisos`) dá 20% de desconto em pisos, papéis de parede e tintas de móveis.

## 1. Regras
1. Para comprar um nó: todos os **pais** comprados, o **nível do mago** e o preço. Comprou, é para sempre.
2. O mural abre na loja da Ferreira (Cidade de Ozne) e pelo menu ("Oficina"). Na casa, o nível da casa e os baús
   continuam também pelo construtor da Fase M: **é o mesmo nó**, comprado em qualquer um dos dois lugares.
3. Nó bloqueado: ícone em sombra e a ficha diz o que falta ("Precisa: Lâmina Temperada, nível 20").
   Nó disponível: borda acesa e preço. Comprado: ícone colorido com um selo de visto.
4. **Picaretas:** a melhor picareta comprada fica equipada sozinha (pode trocar no menu, para quem quiser).
   A picareta define o **tempo base** da batida; os talentos da Árvore Arcana (−16%) e as peças (Cabo, Empunhadura)
   descontam dele. **Piso: 3,5 s por batida.** O "+X% de Aço" soma pela regra única da Fase N (item 5).
   **Golpe Lendário** (picareta amarela): a cada 25 batidas, uma batida vale ×5 de Aço (não conta como 5 batidas
   para esgotar a pedra). Soma com o Veio Duplo e a Bênção da Forja pela mesma regra.
5. Os nós que liberam conjuntos de móveis só liberam a **compra** na Loja de Móveis; cada móvel mantém o preço dele.
6. Botas e luvas melhores **substituem** as anteriores (não somam).

## 2. A conta das picaretas (Pedra Amarela, sem talentos)
| Picareta (com as peças anteriores) | Batida | Aço por batida | Aço por minuto | Ganho |
|---|---|---|---|---|
| Comum | 7,0 s | 12 | 103 | — |
| Verde (com Cabo) | 6,5 s | 12,6 | 116 | +13% |
| Azul (com Lâmina) | 6,1 s | 13,6 | 133 | +29% |
| Vermelha (com Gema) | 5,6 s | 14,5 | 156 | +51% |
| Amarela (com Empunhadura) | 4,9 s | 16,0 e Golpe Lendário (+16% na média) | ~227 | +120% |

A Picareta Amarela custa 140.000 Aço: na Pedra Amarela com a Picareta Vermelha, são cerca de **15 horas de
mineração** só para ela. É de propósito: é o item lendário do minerador.

## 3. Tela
- Fundo cinza-escuro com grade fraca, linhas finas claras ligando os nós, cartões tipo foto (papel creme) nos
  ramos e o retrato da Ferreira no centro, levemente torto, com fita nos cantos. Arrastar para mover e roda/pinça
  para zoom; no celular, os botões têm 64 px (Fase O, item 6).
- Ficha do nó (ao tocar): nome, efeito, preço, nível e o que falta, e o botão **Comprar** só quando dá.
- Contador no topo: Aço Negro e Essência do mago.

## 4. Save (campos novos, com padrão)
- `oficina`: lista de ids comprados (padrão `["picareta_comum"]`).
- `picareta_equipada`: id (padrão `"picareta_comum"`).
- Quem já tinha a casa em nível 2 ou mais no save antigo ganha os nós `casa_N` correspondentes ao carregar.

## 5. Ordem e testes
P1 dados e regras (`oficina.gd`) → P2 picaretas ligadas na mineração → P3 tela do Mural → P4 efeitos dos outros
ramos → P5 ícones do Flow.
- `teste_oficina`: não compra sem pai, sem nível ou sem dinheiro; compra desconta certo; a batida nunca passa do
  piso de 3,5 s; o Golpe Lendário sai a cada 25 batidas; save antigo carrega com o padrão.
- Prints: o mural inteiro, uma ficha bloqueada, uma disponível e uma comprada.

## 6. Todos os nós

### Picaretas

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Picareta Comum | comum | — | — | — | 1 | Batida de 7,0 s. Já vem com o mago. |
| Cabo de Freixo | comum | Picareta Comum | 1.200 | 80 | 5 | Batida −0,1 s. |
| Picareta Verde | verde | Cabo de Freixo | 4.000 | 300 | 10 | Batida 6,6 s e +5% de Aço por batida. |
| Lâmina Temperada | verde | Picareta Verde | 7.000 | 500 | 15 | +3% de Aço por batida. |
| Picareta Azul | azul | Lâmina Temperada | 15.000 | 1.000 | 20 | Batida 6,2 s e +10% de Aço por batida. |
| Gema de Foco | azul | Picareta Azul | 25.000 | 1.800 | 28 | +20% na chance dos itens que caem da pedra. |
| Picareta Vermelha | vermelha | Gema de Foco | 45.000 | 3.000 | 35 | Batida 5,7 s e +18% de Aço por batida. |
| Empunhadura Rúnica | vermelha | Picareta Vermelha | 80.000 | 5.500 | 42 | Batida −0,2 s. |
| Picareta Amarela (lendária) | amarela | Empunhadura Rúnica | 140.000 | 9.000 | 50 | Batida 5,2 s, +30% de Aço e o Golpe Lendário: a cada 25 batidas, uma vale ×5 com faíscas douradas. |

### Ferramentas

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Mochila de Couro | comum | — | 2.000 | 100 | 5 | +50 espaços na mochila. |
| Lanterna de Mineiro | comum | — | 3.500 | 200 | 8 | A mina fica 25% mais clara em volta do mago. |
| Botas de Trilha | verde | — | 5.000 | 300 | 12 | Anda 5% mais rápido no mapa. |
| Mochila Reforçada | verde | Mochila de Couro | 9.000 | 500 | 18 | +100 espaços na mochila. |
| Bússola de Veios | azul | Lanterna de Mineiro | 12.000 | 800 | 22 | As pedras de Aço aparecem no minimapa. |
| Botas do Vento | azul | Botas de Trilha | 20.000 | 1.200 | 30 | Anda 10% mais rápido (substitui as de Trilha). |
| Mochila Arcana | vermelha | Mochila Reforçada | 35.000 | 2.000 | 40 | +200 espaços na mochila. |
| Lanterna de Cristal | vermelha | Bússola de Veios | 40.000 | 2.500 | 45 | Mostra a raridade e as batidas restantes das pedras de longe. |

### Captura

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Sacola de Selos | comum | — | 4.000 | 250 | 10 | Selos de Cobre custam 10% menos. |
| Isca Aromática | verde | — | 2.500 | 150 | 8 | Libera a receita da isca: por 5 minutos, criaturas do reino aparecem mais perto. |
| Luvas de Arremesso | verde | — | 6.000 | 400 | 15 | A faixa de 'Excelente' no arremesso fica 10% maior. |
| Rede de Expedição | azul | Isca Aromática | 15.000 | 1.000 | 25 | +1 criatura trazida por expedição. |
| Luvas do Mestre | azul | Luvas de Arremesso | 25.000 | 1.600 | 32 | A faixa de 'Excelente' fica 20% maior (substitui). |
| Cofre de Selos | vermelha | Sacola de Selos | 30.000 | 2.000 | 38 | Selos de Prata e Ouro custam 10% menos. |
| Amuleto Cintilante | amarela | Rede de Expedição, Luvas do Mestre | 90.000 | 7.000 | 50 | Chance de criatura cintilante ×1,25. |

### Casa

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Casinha | comum | — | 1.500 | — | 10 | Nível 2 da casa (Fase M): sala e quarto, +1 baú. |
| Cama do Companheiro | comum | Casinha | 4.000 | 250 | 12 | O Místico companheiro passa a andar pela casa. |
| Casa | verde | Casinha | 5.000 | — | 20 | Nível 3: cozinha e jardim, +2 baús, vitrine de 3 Místicos. |
| Baú Extra I | verde | Casa | 6.000 | 300 | 15 | +1 baú em qualquer nível da casa. |
| Sobrado | azul | Casa | 15.000 | — | 35 | Nível 4: 2 andares, oficina e sala de troféus, +2 baús. |
| Baú Extra II | azul | Sobrado | 18.000 | 900 | 30 | +1 baú. |
| Mansão Arcana | amarela | Sobrado | 40.000 | — | 50 | Nível 5: torre, biblioteca e sala dos lendários, +3 baús. |

### Móveis

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Móveis Comuns | comum | — | 1.000 | — | 3 | Libera na Loja de Móveis os conjuntos comuns. |
| Lentes de Foto | comum | Móveis Comuns | 6.000 | 100 | 8 | 4 filtros a mais no Modo Foto [Z]: Aurora, Brasa, Fundo do mar e Gravura. |
| Papéis e Pisos | verde | Móveis Comuns | 10.000 | 150 | 10 | Pisos, papéis de parede e tintas de móveis custam 20% menos. |
| Móveis Incomuns | verde | Móveis Comuns | 5.000 | 200 | 12 | Libera os conjuntos incomuns (verde). |
| Móveis Raros | azul | Móveis Incomuns | 15.000 | 700 | 22 | Libera os conjuntos raros (azul). |
| Móveis Épicos | vermelha | Móveis Raros | 40.000 | 2.000 | 35 | Libera os conjuntos épicos (vermelho). |
| Móveis Lendários | amarela | Móveis Épicos | 100.000 | 6.000 | 50 | Libera os conjuntos lendários (amarelo), os que dão bônus maiores. |

### Ofícios

| Nó | Raridade | Pede | Aço | Essência | Nível | Efeito |
|---|---|---|---|---|---|---|
| Cozinha Arcana | comum | — | 3.000 | 150 | 10 | Libera o fogão e as receitas ★ (Fase O). |
| Jardim | comum | — | 4.000 | 200 | 12 | Libera a horta de frutas e ervas (Fase O). |
| Fornalha de Pedra | verde | — | 5.000 | — | 15 | Forja Rúnica: relíquias comuns e raras. |
| Fogão de Pedra | azul | Cozinha Arcana | 12.000 | 800 | 25 | Receitas ★★★ e 2 pratos por vez na panela. |
| Estufa | azul | Jardim | 18.000 | 1.000 | 30 | As plantas crescem 25% mais rápido. |
| Fornalha de Ferro | vermelha | Fornalha de Pedra | 15.000 | — | 30 | Forja relíquias épicas. |
| Fornalha Arcana | amarela | Fornalha de Ferro | 40.000 | — | 45 | Forja relíquias lendárias. |
