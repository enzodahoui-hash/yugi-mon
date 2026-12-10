# Místicos (nome provisório)

> O repositório se chama yugi-mon, mas o jogo **não** usa esse nome.

RPG 2D de mundo aberto feito em **Godot 4.5**. Você é um aprendiz de mago órfão que estuda nas
escolas de magia dos 7 reinos, minera Aço Negro, captura **Místicos** e monta um **deck de cartas
de mago** para virar as batalhas. Tudo isso guiado por Ozne, o mentor misterioso que talvez não
seja quem parece.

**Comece por aqui:** [docs/PACOTE_COMPLETO.md](docs/PACOTE_COMPLETO.md), o pacote completo do
projeto (visão, regras, como rodar, arquitetura, pipeline de arte e próximos passos).

## Rodar no Windows (cmd)
1. Instale o Python 3.10+ (marque "Add to PATH") e baixe o [Godot 4.5](https://godotengine.org/download)
   (versão padrão, não a .NET).
2. Descompacte o Godot numa pasta `godot` na raiz do projeto, ou aponte a variável `GODOT` para o
   `Godot_v4.5.1-stable_win64_console.exe`.
3. Na raiz do projeto:
```
python -m pip install -r ferramentas\requirements.txt
misticos verificar
misticos importar
misticos jogar
```

| Comando | O que faz |
|---|---|
| `misticos jogar` / `misticos editor` | abre o jogo / o editor do Godot |
| `misticos testes` | roda todos os testes automáticos |
| `misticos prints` | roda os testes com janela e salva as telas em `jogo/prints/` |
| `misticos importar` | reimporta artes novas |
| `misticos mapas` / `misticos pixelart` / `misticos docs` | regera mapas, pixel art e pedidos de arte |

Fora do Windows: `python ferramentas/misticos.py <comando>`.

## O que tem aqui
| Pasta | Conteúdo |
|---|---|
| [`jogo/`](jogo/) | O projeto Godot (`jogo/project.godot`). |
| [`ferramentas/`](ferramentas/) | Comando `misticos`, geradores de mapa e pixel art, conversores de arte. |
| [`docs/`](docs/) | Pacote completo, GDD, roadmap, questionários, pedidos de arte e briefings. |
| [`CLAUDE.md`](CLAUDE.md) | Contexto para o Claude Code trabalhar no projeto. |

![Reino de Brasária](jogo/prints/reino_fogo_35_16.png)
![Batalha](jogo/prints/batalha_batalha.png)
