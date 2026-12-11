# Raids lendárias, aprendizes e a nova captura

Três sistemas que se encaixam: a partir do nível 30 o mago ganha **aprendizes**, lendárias passam a surgir
em **raids** e, ao vencer, abre a **tela de captura com arremesso**. Os números ficam em
`jogo/data/raids.json` e `jogo/data/aprendizes.json` (novos), para ajustar sem mexer em código.

---

## 1. Aprendizes (a partir do nível 30)

- **Nível 30:** ao se tornar Mago Formado, a diretora da escola apresenta o 1º aprendiz.
  **Nível 38:** 2º aprendiz. **Nível 45:** 3º aprendiz. Máximo de **3**.
- Os aprendizes são NPCs com nome, retrato e personalidade, alunos da escola do seu reino.
  O jogador escolhe entre 3 candidatos para cada vaga.
- **Conceder Místicos:** o jogador empresta até 3 Místicos para cada aprendiz, numa tela do estábulo.
  Continuam sendo do jogador (contam no Bestiário, voltam quando quiser, com 1 dia de espera para emprestar de novo).
  A escolha é estratégica: o aprendiz luta melhor com Místicos do elemento dele.
- **Crescimento por posto:**

| Posto | Como chega | O que muda |
|---|---|---|
| Iniciante | ao entrar | usa 1 carta a cada 3 turnos; Místicos emprestados lutam até o nível 30 |
| Aprendiz | 20 batalhas junto | 1 carta a cada 2 turnos; limite de nível 40 |
| Adepto | 60 batalhas e 3 raids | escolhe cartas melhor; limite 50; ganha 1 carta própria do elemento dele |
| Mago | 150 batalhas e 10 raids | limite igual ao seu; pode usar Golpe Supremo de carta 1 vez por raid |

- **Na campanha:** antes de uma batalha de campanha, escolhe **1** aprendiz para acompanhar. Ele entra como
  reforço com 1 Místico emprestado e age depois do jogador, sem gastar a mana do jogador.
- **Nas raids:** vão **todos** os aprendizes que o jogador tiver. Quanto mais, mais fácil.
- **Registro:** cada aprendiz tem ficha com vitórias, raids e o Místico favorito.

## 2. Raids

- **Onde:** fendas de raid aparecem no mapa de cada reino (um portal brilhando no chão), por 1 hora, e somem.
  Até 2 fendas por reino ao mesmo tempo. O ícone da fenda mostra o nível: 1 a 5 estrelas.
- **Quem aparece:**

| Estrelas | Chefe | Nível do jogador |
|---|---|---|
| 1 a 2 | forma final comum gigante | 30+ |
| 3 | dragão gigante | 35+ |
| 4 | lendária gigante | 30+ (feita para o nível 50 com 3 aprendizes) |
| 5 | lendária gigante com 2 fases | 50+ |

- **Entrar:** custa 1 **Pergaminho de Fenda** (1 grátis por dia; mais nas missões e na loja de moeda rara).
- **Montar o time:** o jogador escolhe **6 Místicos**. Cada aprendiz leva os 3 que você emprestou para ele.
- **O chefe gigante:** sprite 2,5x maior, HP de raid e escudo que cai em fases (100%, 60%, 30%).
  Usa golpes normais e, a cada 3 turnos, um **golpe especial** com aviso.
- **Dá para vencer sozinho:** HP do chefe escala com o grupo (sozinho é possível nas 4 estrelas
  com time bem montado; com 3 aprendizes Adeptos é confortável).
- **Limite:** 30 turnos. Se o tempo acabar, a raid falha e o pergaminho é perdido.

### Desvio no momento perfeito

Quando o chefe prepara o golpe especial:
1. a tela escurece um pouco, aparece uma **seta** grande mostrando a direção do desvio
   e um **anel** que encolhe em volta do seu Místico;
2. o jogador **desliza** na direção da seta (dedo no celular, arrastar o mouse no PC, ou a seta do teclado);
3. o resultado depende de quando desliza:

| Quando | Resultado |
|---|---|
| anel encaixado no círculo (janela de 0,25 s) | **Desvio perfeito:** dano −85%, texto "Perfeito!" e câmera lenta curta |
| um pouco cedo ou tarde (0,25 s antes/depois) | **Desvio:** dano −40% |
| direção errada ou não deslizou | dano normal |

- 3 desvios perfeitos seguidos dão **Foco** para o próximo golpe do Místico.
- Opção de acessibilidade: janela maior (0,5 s), em Opções.

### Recompensas da raid
Pó arcano, Aço Negro, fragmentos da espécie do chefe, frutas e chance de carta rara.
Os aprendizes ganham experiência de posto.

## 3. Tela de captura com arremesso

Ao vencer uma raid (ou enfraquecer uma lendária na natureza depois do nível 50), abre a tela de captura:
o Místico fica no centro, num círculo de magia, e o jogador ganha **chances** = selos de raid.

- **Chances:** 5 de base, +1 por aprendiz que lutou, +1 se o seu time deu mais dano, +2 se fez 3 ou mais
  desvios perfeitos. Máximo 10.
- **Carta de Aprisionamento:** pode ser usada aqui. Captura garantida, gasta a carta (que continua rara).

### Como arremessar o selo
- O selo aparece embaixo da tela. O jogador **arrasta e solta** para cima (dedo ou mouse).
  A força do arremesso vem da velocidade do movimento.
- **Curva:** girar o selo em círculo antes de soltar faz o selo sair em curva. Fica mais difícil de mirar,
  mas dá bônus.
- **Anel de precisão:** um anel colorido encolhe e cresce em volta do Místico.
  A cor mostra a dificuldade (verde fácil, amarelo, vermelho difícil). Acertar com o anel pequeno vale mais.

| Acerto | Anel no momento | Bônus de captura | XP extra |
|---|---|---|---|
| Boa | grande (60 a 100%) | ×1,15 | +10 |
| Muito boa | médio (30 a 60%) | ×1,4 | +50 |
| Excelente | pequeno (até 30%) | ×1,75 | +100 |
| Curva | qualquer | ×1,3 a mais | +10 |
| Primeiro arremesso | acertou o 1º | — | +50 |

- **Errar** gasta a chance. O Místico às vezes **se defende** e rebate o selo (animação de golpe), mais vezes nas
  lendárias. Depois de quebrar o selo, ele balança 1 a 3 vezes antes de confirmar.
- **Chance final** = chance da espécie × selo × acerto × curva × fruta. Lendárias têm chance da espécie baixa,
  então a precisão faz muita diferença.
- Se as chances acabarem, a lendária foge com uma animação e a raid ainda dá as recompensas.
- A mesma tela de arremesso pode valer para capturas normais (opção "captura clássica / com arremesso" em Opções).

### Frutas de captura
Usadas antes de um arremesso (1 fruta por arremesso). Vêm dos arbustos de coleta, das raids e das missões.

| Fruta | Efeito | Raridade |
|---|---|---|
| **Jabuticaba Rúnica** | chance de captura ×1,5 neste arremesso | comum |
| **Pitanga Dourada** | chance de captura ×2,5 neste arremesso | rara |
| **Cajá Gêmeo** | se capturar, ganha o **dobro de fragmentos** da espécie | incomum |

(Ideia para depois: Maracujá do Sono, que deixa o Místico parado e sem se defender por 1 arremesso.)

---

## Artes para pedir no Flow (fundo branco, mesmo estilo das criaturas)
- **Jabuticaba Rúnica:** "a small cluster of glossy dark-purple round fruits with tiny glowing blue runes on the skin, two green leaves".
- **Pitanga Dourada:** "a ribbed golden pitanga fruit glowing softly, a small sparkle on top, one green leaf".
- **Cajá Gêmeo:** "two small yellow-orange oval fruits joined at the stem like twins, a tiny leaf, cute and shiny".
- **Selo de raid:** "a round magic seal disc of violet stone with a gold rim and a glowing rune in the center".
- **Fenda de raid (mapa, fundo verde):** "a glowing violet portal crack on the ground with floating rock shards, seen from a 3/4 top-down view, pixel art".

## Pedido para o Claude do PC
```
Leia docs/briefings/raids-aprendizes-captura.md e implemente, nesta ordem, com testes e prints em cada parte:
1. Aprendizes: desbloqueio nos níveis 30/38/45, escolha entre 3 candidatos, empréstimo de até 3 Místicos,
   postos (Iniciante a Mago), 1 aprendiz de reforço nas batalhas de campanha. Dados em jogo/data/aprendizes.json.
2. Raids: fendas no mapa, pergaminho de entrada, 6 Místicos + os dos aprendizes, chefe gigante com escudo em fases,
   golpe especial a cada 3 turnos, limite de 30 turnos, recompensas. Dados em jogo/data/raids.json.
3. Desvio por deslize (mouse, toque e teclado) com janela de 0,25 s: perfeito −85%, parcial −40%; opção de janela maior.
4. Tela de captura com arremesso: arrastar e soltar, curva, anel de precisão (Boa, Muito boa, Excelente),
   XP extra, chances da raid, Carta de Aprisionamento, fuga ao acabar as chances.
5. Frutas: Jabuticaba Rúnica, Pitanga Dourada e Cajá Gêmeo nos itens, nos arbustos e nas recompensas de raid.
Save: todos os campos novos com valor padrão. Não mude o balanceamento das batalhas normais.
Rode misticos testes e misticos prints, confira os prints e faça commit e push.
```
