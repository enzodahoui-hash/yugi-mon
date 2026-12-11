# Pedidos de arte pendentes

Artes que o jogo já usa em versão provisória feita por código. Quando a arte nova chegar,
salve no lugar indicado e rode `misticos importar`. Regras de sempre: fundo verde `#00FF00`
para personagens e cenário, pixel art nítida, nada parecido com jogos existentes.

## 1. Protagonista minerando (folha "minerando")

**Por quê:** hoje o boneco que minera é o sprite de andar, inclinado por código, com a
picareta desenhada por cima. Funciona, mas uma folha própria deixa o trabalho mais vivo.

**O que pedir (um pedido por visual):** criança, adolescente, formado e mestre, menino e
menina (8 folhas no total).

```
Folha de sprites pixel art 16-bit, vista de cima em 3/4, do mesmo personagem da folha de
andar enviada como referência (mesma roupa, cabelo e proporções), segurando uma picareta
com as duas mãos e minerando uma pedra à frente dele.
Grade de 4 colunas x 4 linhas, todos os quadros do mesmo tamanho, personagem centralizado,
pés na mesma linha em todos os quadros.
Linhas (de cima para baixo): virado para baixo, para a esquerda, para a direita, para cima.
Colunas (o golpe): 1) picareta erguida bem alto atrás da cabeça, corpo inclinado para trás;
2) começo da descida; 3) impacto, picareta baixa à frente, corpo inclinado para a frente;
4) volta, picareta a meio caminho.
Sem a pedra, sem efeitos, sem sombra, sem texto. Fundo verde puro #00FF00.
```

**Onde salvar:** `jogo/arte/mapa/protagonista_<menino|menina>_<fase>_minerando.png`
(mesmo padrão de nome da folha de andar, com `_minerando` no fim).

**Status:** o jogo ainda não lê essa folha. Quando as artes chegarem, falta trocar o desenho
provisório em `_desenhar_jogador` (`jogo/scripts/ui/mundo.gd`) pelos 4 quadros, no ritmo de
`_curva_golpe`.
