# Místicos Cintilantes (cor rara)

Ao encontrar uma criatura, existe uma chance pequena de ela vir **Cintilante**: com outra cor no corpo
e um brilho de estrelinhas. É só visual e de coleção, então **não muda status, golpes nem balanceamento**.

![prévia](cintilantes-previa.png)

A prévia mostra o mesmo desenho com 3 cores sorteadas: a linha preta, os brancos e os olhos ficam iguais,
só as cores do corpo giram. Assim nenhuma arte nova precisa ser gerada.

## Regras
- **Chance:** 1 em 100 por encontro (era 1 em 400 até 24/12, e ninguém via). O atributo **Percepção** do mago melhora até 1 em 50. Lendária: 1 em 40.
  Valores em `jogo/data/progressao.json` (campo novo `cintilante`), para ajustar fácil.
- **Cor:** cada Cintilante sorteia um giro de cor só dele (entre 0,12 e 0,88 da roda de cores,
  para nunca sair igual ao normal). Dois Cintilantes da mesma espécie podem ter cores diferentes,
  o que deixa cada um único.
- **Vale para todos:** espécies comuns, fêmeas (arte `_femea`), dragões e lendárias.
- **Evolução:** ao evoluir, mantém o mesmo giro de cor.
- **Filhotes do estábulo:** 3 em 100 se um dos pais for Cintilante (o resto segue a regra normal).

## Como mostrar
- **Shader de giro de cor** (`jogo/shaders/cintilante.gdshader`): converte para HSV e gira o tom só dos
  pixels com saturação acima de 0,18 e brilho acima de 0,15. Contorno, brancos e olhos ficam intactos.
  O mesmo shader serve no mundo, na batalha, na ficha da criatura, no estábulo e no Bestiário.
- **Entrada na batalha:** estrelinhas douradas giram em volta da criatura por 1 s, com um som de brilho
  quando a fase D (som) existir. Mensagem: "Um Místico Cintilante apareceu!".
- **Marca:** uma estrela dourada ao lado do nome na batalha, na ficha e na lista do estábulo.
- **Bestiário e Registro:** conta "Cintilantes vistos" e "Cintilantes capturados" por espécie.

## Save (sem quebrar o formato)
Cada Místico ganha dois campos opcionais com valor padrão:
`"cintilante": false` e `"cor_giro": 0.0`. Saves antigos carregam normalmente.

## Pedido para o Claude do PC
```
Leia docs/briefings/cintilantes.md e implemente os Místicos Cintilantes:
1. Chance no encontro (1/100, até 1/50 com Percepção), valores em progressao.json.
2. Campos cintilante e cor_giro no Místico, com padrão, salvos no save sem quebrar saves antigos.
3. Shader de giro de cor que preserva contorno, brancos e olhos; aplicar em mundo, batalha, ficha, estábulo e Bestiário.
4. Estrelinhas na entrada, estrela dourada no nome, mensagem "Um Místico Cintilante apareceu!".
5. Mantém a cor ao evoluir; regra de filhotes do estábulo; contadores no Bestiário e no Registro.
6. Testes (chance, save antigo, evolução mantém a cor) e prints; commit e push.
Não mude status, golpes nem balanceamento.
```
