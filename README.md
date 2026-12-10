# yugi-mon: jogo de magos e criaturas místicas

> O nome do repositório é provisório. O nome do jogo será definido no Questionário 2.

Jogo 2D de mundo aberto feito em **Godot 4.5**. Você é um aprendiz de mago que explora os 7 reinos, minera Aço Negro, captura **Místicos** e monta um **deck de cartas de mago** para mudar o rumo das batalhas. Tudo isso guiado por Ozne, o mentor misterioso que talvez não seja quem parece.

## O que tem aqui
| Pasta | Conteúdo |
|---|---|
| [`jogo/`](jogo/) | O projeto Godot. Abra o `jogo/project.godot` no Godot 4.5 e aperte F5. |
| [`docs/GDD.md`](docs/GDD.md) | Documento de design: todas as regras e decisões. |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | O que já está pronto e o que vem depois. |
| [`docs/questionarios/`](docs/questionarios/) | Questionários para definir o jogo (Q2: criaturas e batalha, Q3: ficha de criatura, Q4: mundo e história). |
| [`prototipo/batalha.html`](prototipo/batalha.html) | Primeiro rascunho da batalha no navegador. Basta abrir o arquivo. |

## Como jogar o protótipo
1. Instale o [Godot 4.5](https://godotengine.org/download) (versão padrão, não a ".NET").
2. No Godot, clique em **Importar** e escolha `jogo/project.godot`.
3. Aperte **F5**: escolha 3 Místicos, batalhe usando golpes e cartas e tente capturar.
4. Para ver a tela da criatura: abra `scenes/criatura.tscn` e aperte **F6**.

![Batalha](jogo/prints/prints_batalha.png)
![Tela da criatura](jogo/prints/criatura_outra.png)

## Testes
```
cd jogo
godot --headless --path . --script res://tests/teste_batalha.gd
godot --headless --path . --script res://tests/teste_sistemas.gd
godot --headless --path . --script res://tests/teste_tela.gd
godot --headless --path . --script res://tests/teste_tela_criatura.gd
```
