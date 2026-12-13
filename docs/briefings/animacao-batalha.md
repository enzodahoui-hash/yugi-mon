# Criaturas vivas na batalha: animação e modo 2.5D

Pedido do dono: "quero animações nos bonecos, consegue deixar eles em batalha meio que no modo 3D ou seria
uma mudança muito brusca?"

## Decisão (aprovada: 2.5D)

**Não trocar para 3D de verdade agora.** As 138 criaturas são desenhos 2D de frente (3/4); num cenário 3D com
câmera girando elas viram cartões chapados, e seria preciso reescrever as duas telas de batalha
(`tela_batalha.gd` e `tela_estrategica.gd`) inteiras. Em vez disso, um **modo 2.5D**: a batalha continua 2D,
mas com profundidade, câmera de cinema e criaturas que respiram, flutuam e reagem. Dá a sensação de 3D sem
quebrar nada e funciona para todas as espécies de uma vez, inclusive as que ainda vão chegar.

Hoje as criaturas são imagens paradas que só se movem por tweens (avanço do golpe, tremor do dano).

## Nível 1: criaturas vivas (todas as espécies, automático)

Shader novo `jogo/shaders/criatura_viva.gdshader`, aplicado em toda criatura da batalha, do estábulo e do
Bestiário. Ele deforma a imagem sem precisar de partes separadas:
- **Respiração**: a imagem estica 1–2% na altura e volta, com o pé parado (pivô na base), ciclo de 2–3 s,
  com fase sorteada por criatura para não respirarem juntas.
- **Balanço**: a parte de cima balança de leve para os lados (quanto mais alto o pixel, mais mexe), como
  pelo, folhas e chamas ao vento.
- **Voo**: espécies que voam (aves, morcegos, dragões com asas, insetos alados, lendárias que flutuam)
  sobem e descem 6–10 px, e a sombra no chão encolhe quando sobem. Marcar no `especies.json` com
  `"anim": "voa"`; o padrão é `"anda"`. Outros estilos: `"nada"` (ondula como na água), `"pesado"`
  (respira mais lento e mais fundo, para criaturas grandes), `"inquieto"` (pequenos tremores, para lutadores
  e insetos).
- **Sombra de contato**: elipse escura e macia sob cada criatura.
- **Brilho do elemento**: contorno fino e pulsante na cor do elemento quando a criatura está com buff,
  carregando um golpe especial ou com o Medidor de Sinergia cheio.
- **Cintilantes**: o mesmo shader recebe o `cor_giro` e soma um brilho de estrelinhas de vez em quando.

## Nível 2: ações com peso

Trocar os tweens retos por animação com antecipação e recuperação:
- **Entrada**: a criatura cai do alto ou sai de um círculo rúnico com poeira e um pulo de chegada.
- **Golpe físico**: encolhe para trás (antecipação), dispara em arco até o alvo esticando na direção do
  movimento, impacto com achatamento e volta saltando.
- **Golpe à distância**: inclina para trás, brilho na cor do elemento, solta o efeito e recua um pouco.
- **Levando dano**: pisca branco, é empurrada para trás e balança; crítico sacode mais e congela 0,1 s.
- **Desmaio**: tomba de lado, perde a cor e afunda numa nuvem de poeira.
- **Vitória**: pulo de comemoração; **evolução**: gira, vira silhueta de luz e cresce para a nova forma.
- Por classe: lutador dá dois socos rápidos antes do golpe; dragão empina antes do sopro; inseto treme as asas;
  lendária faz o cenário escurecer um pouco ao atacar.

## Nível 3: a arena 2.5D

- **Chão em perspectiva**: a arena vira um trapézio com a grade em perspectiva; na batalha 3x3 a fileira de
  trás fica menor e mais alta na tela, a da frente maior e mais baixa (escala 0,82 / 0,91 / 1,0).
- **Fundo em camadas com paralaxe**: cortar cada fundo de batalha em 3–4 camadas (céu, longe, meio, chão)
  que andam em velocidades diferentes quando a câmera se mexe.
- **Câmera de cinema** (Camera2D): no golpe, aproxima um pouco do atacante, acompanha o golpe e treme no
  alvo; nos golpes supremos e Convergências, zoom maior e leve rotação. Ao fim, volta devagar à posição.
- **Luz do elemento**: no golpe, uma luz colorida aparece do lado do atacante e ilumina as criaturas próximas
  (sprite de brilho somado, sem custo alto).

## Opções e celular

- Em Opções: "Animações: completas / reduzidas". Reduzidas desliga balanço, paralaxe e a câmera de cinema
  (mantém a respiração e as ações), para PCs fracos, celular e quem enjoa com movimento.
- Tudo por shader e tween: nada de novos quadros de arte; o custo por criatura é pequeno.

## Animação desenhada (futuro, opcional)

Para as 7 linhas iniciais e as lendárias, mais tarde, dá para pedir folhas de 4 quadros de "parado" no Flow e
trocar o shader pela animação desenhada só nelas. Não fazer agora: a arte de IA varia muito entre quadros.

## Ordem

Esta é a **Fase J**. **Aprovada pelo dono (modo 2.5D) e vem logo depois da Fase H, antes da Fase I:**
1. J1 shader de criatura viva, sombra e `anim` nas 138 espécies (padrão por classe e espécie);
2. J2 ações com peso (entrada, golpes, dano, desmaio, vitória, evolução);
3. J3 arena 2.5D (perspectiva, paralaxe, câmera de cinema, luz do elemento) e a opção em Opções.

Regras: não mudar regras de combate nem balanceamento; testes de batalha continuam passando com as animações
reduzidas para não ficarem lentos; prints antes e depois de cada etapa em `prints/anim_*.png`; a duração total
de uma batalha não pode ficar mais de 15% maior (medir no teste de 300 batalhas com o tempo real).

## Prompt para colar no Claude do PC

```
Leia docs/briefings/animacao-batalha.md e execute a Fase J na ordem J1, J2 e J3. Siga as regras do CLAUDE.md:
não mude regras de combate nem balanceamento. Ao fim de cada etapa: misticos testes, misticos prints, confira
as prints, me mostre o antes e depois, atualize docs/ROADMAP.md, commit e push, e me diga o que fez e o que
falta antes de seguir.
```
