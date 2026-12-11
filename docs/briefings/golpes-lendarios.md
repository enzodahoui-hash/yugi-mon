# Golpes exclusivos das lendárias

Cada lendária tem **um golpe só dela**, ligado à sua aparência e história. Regras gerais:

- **Exclusivo:** só a espécie dona aprende; nenhum item de troca de habilidade ensina ou remove esse golpe.
- **Aprendido ao capturar:** a lendária já vem com ele, além dos golpes normais.
- **Recarga:** depois de usar, só pode usar de novo após 3 turnos (mostrar o contador no botão).
- **Poder:** 80 a 130 (golpes normais estão entre 40 e 55; supremos de carta seguem como estão).
- **Animação própria:** usar `efeitos_batalha` com tela escura curta, como o golpe especial, mais o efeito descrito.
- **Efeitos:** reaproveitar o que as cartas de elemento já fazem (queimadura, cura por turno, escudo, congelar, dreno, veneno, defesa menor, crítico). O que for novo está marcado como **novo**.

| Lendária | Golpe | Elemento | Poder | O que faz |
|---|---|---|---|---|
| Jaguaraz | **Garra Constelada** | fogo | 110 | Causa queimadura (8% do HP máximo por turno, 3 turnos). |
| Harpionte | **Grito que Racha Montanhas** | vento | 110 | Defesa do alvo −30% por 3 turnos. |
| Abissalena | **Canto Sob o Gelo** | agua | 100 | Cura 20% do HP de todo o time; 50% de chance de o alvo perder a próxima ação (congelado). |
| Heptárion | **Sete Reinos** | neutro | 130 | O golpe assume, na hora, o elemento mais forte contra o alvo (melhor multiplicador entre os 7). |
| Invictor | **Punho Invicto** | pedra | 130 | 4 acertos de 1/4 do poder, cada um com seu elemento (fogo, pedra, neve, vento); ignora escudo. |
| Axolúnia | **Maré da Lua Cheia** | agua | 80 | Cura 12% por turno a todo o time por 4 turnos e revive 1 aliado caído com 30% do HP (1 vez por batalha). |
| Tempestauro | **Estouro de Trovão** | vento | 120 | Age primeiro no turno; 30% de chance de o alvo perder a próxima ação. |
| Cervárvore | **Floresta Desperta** | floresta | 100 | Metade do dano vira cura para a Cervárvore; ganha escudo de casca de 20% do HP por 3 turnos. |
| Brumorfo | **Olhos da Névoa** | pantano | 95 | Alvo erra 50% dos golpes por 2 turnos e fica envenenado (6% do HP por turno). |
| Cronocasco | **Areia do Tempo** | pedra | 90 | O alvo perde a próxima ação e o Cronocasco volta ao HP que tinha no início do turno anterior. |
| Constelobo | **Uivo das Estrelas** | neve | 110 | 3 a 5 acertos (o poder é dividido entre eles); +25% de chance de crítico por 3 turnos. |
| Infinarco | **Ciclo Eterno** | neutro | 100 | O time volta ao HP e estados do turno anterior; 7 golpes pequenos, um de cada elemento (recarga 4). |
| Boitarel | **Fogo-Fátuo Guardião** | fogo | 110 | Queimadura de 10% por turno que nenhuma cura remove (3 turnos); aliados de Floresta curam 15%. |

## Animação de cada golpe

### Garra Constelada (Jaguaraz)

- Animação: As rosetas do pelo acendem como estrelas e formam uma garra gigante dourada: 5 arranhões rápidos em X.
- Efeito: Causa queimadura (8% do HP máximo por turno, 3 turnos).

### Grito que Racha Montanhas (Harpionte)

- Animação: Anéis de onda sonora saem do bico; o chão da arena racha e pedaços de rocha sobem.
- Efeito: Defesa do alvo −30% por 3 turnos.

### Canto Sob o Gelo (Abissalena)

- Animação: Notas de luz azul saem do corpo da baleia; a arena escurece como fundo do mar e cristais de gelo sobem.
- Efeito: Cura 20% do HP de todo o time; 50% de chance de o alvo perder a próxima ação (congelado).
- Mecânica **nova** a implementar: `cura_time`

### Sete Reinos (Heptárion)

- Animação: Sete raios em sequência, um de cada cor de reino, que se juntam num feixe branco no fim. Tela treme.
- Efeito: O golpe assume, na hora, o elemento mais forte contra o alvo (melhor multiplicador entre os 7).
- Mecânica **nova** a implementar: `melhor_elemento`

### Punho Invicto (Invictor)

- Animação: Quatro socos seguidos: manopla de magma, de granito, punho de gelo e punho de tempestade; o último com tremor forte.
- Efeito: 4 acertos de 1/4 do poder, cada um com seu elemento (fogo, pedra, neve, vento); ignora escudo.
- Mecânica **nova** a implementar: `golpes, ignora_escudo`

### Maré da Lua Cheia (Axolúnia)

- Animação: Uma lua cheia surge atrás da arena; gotas de luz prateada caem sobre o time.
- Efeito: Cura 12% por turno a todo o time por 4 turnos e revive 1 aliado caído com 30% do HP (1 vez por batalha).
- Mecânica **nova** a implementar: `reviver_um`

### Estouro de Trovão (Tempestauro)

- Animação: O touro investe atravessando a tela; raios caem atrás dele e o impacto deixa marcas de casco em brasa.
- Efeito: Age primeiro no turno; 30% de chance de o alvo perder a próxima ação.
- Mecânica **nova** a implementar: `prioridade, atordoar_chance`

### Floresta Desperta (Cervárvore)

- Animação: Raízes rompem o chão e prendem o alvo; os chifres florescem e soltam frutos de luz.
- Efeito: Metade do dano vira cura para a Cervárvore; ganha escudo de casca de 20% do HP por 3 turnos.

### Olhos da Névoa (Brumorfo)

- Animação: A arena se enche de névoa; os olhos das asas se abrem e brilham como lanternas.
- Efeito: Alvo erra 50% dos golpes por 2 turnos e fica envenenado (6% do HP por turno).
- Mecânica **nova** a implementar: `cegar`

### Areia do Tempo (Cronocasco)

- Animação: A ampulheta vira; areia dourada gira em espiral pela tela, as engrenagens rodam ao contrário e a cor da tela fica sépia por 1 s.
- Efeito: O alvo perde a próxima ação e o Cronocasco volta ao HP que tinha no início do turno anterior.
- Mecânica **nova** a implementar: `pular_acao_alvo, desfazer_dano`

### Uivo das Estrelas (Constelobo)

- Animação: O lobo uiva para cima; o fundo vira céu noturno e de 3 a 5 estrelas cadentes caem no alvo.
- Efeito: 3 a 5 acertos (o poder é dividido entre eles); +25% de chance de crítico por 3 turnos.
- Mecânica **nova** a implementar: `acertos`

### Fogo-Fátuo Guardião (Boitarel)

- Animação: A serpente de fogo azul circula o alvo e o envolve num anel de chamas azuis com folhas dentro.
- Efeito: Queimadura de 10% por turno que nenhuma cura remove (3 turnos); aliados de Floresta curam 15%.
- Mecânica **nova** a implementar: `queima_incuravel, cura_aliados_floresta`

## Dados

Os golpes estão prontos em `docs/briefings/golpes-lendarios.json`, no mesmo formato de
`jogo/data/especies.json` → `golpes`, com campos extras (`exclusivo`, `dono`, `recarga`, `efeito`, `texto`, `animacao`).
Cadastre cada um e coloque o id no `golpes` da espécie dona.

## Pedido para o Claude do PC

```
Leia docs/briefings/golpes-lendarios.md e implemente os golpes exclusivos das 12 lendárias:
1. Cadastre os golpes de docs/briefings/golpes-lendarios.json em jogo/data/especies.json e ligue cada um à sua lendária (cadastre as lendárias que ainda faltam, com a arte de jogo/arte/criaturas/).
2. Regras: exclusivo (item de troca de habilidade não ensina nem remove), recarga de 3 turnos com contador no botão, efeitos reaproveitando os das cartas de elemento.
3. Implemente as mecânicas novas marcadas no briefing, cada uma com teste em jogo/tests/.
4. Uma animação própria por golpe em efeitos_batalha, respeitando a opção 'Efeitos: reduzido'.
5. Rode misticos testes e misticos prints, confira um print de cada golpe e faça commit e push.
```
