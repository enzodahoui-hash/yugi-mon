# Místicos (nome provisório): projeto Godot

## Como abrir
1. Baixe o **Godot 4.5** em https://godotengine.org/download. Use a versão padrão, não a ".NET".
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar o protótipo de batalha.

## Estrutura
| Pasta | O que tem |
|---|---|
| `data/` | Dados editáveis sem programar: elementos e tabela de tipos, criaturas e golpes, cartas, selos, mana e força dos selvagens. |
| `scripts/core/` | As regras do jogo (`dados.gd`, `mistico.gd`, `batalha.gd`). Não dependem de tela, então funcionam também num servidor no futuro. |
| `scripts/ui/` | As telas. |
| `scenes/` | Cenas do Godot. |
| `tests/` | Testes automáticos. |

## Testes
```
godot --headless --path . --script res://tests/teste_batalha.gd   # regras + 300 batalhas simuladas
godot --headless --path . --script res://tests/teste_tela.gd      # joga uma batalha pela tela
```

## Para criar uma criatura nova
Adicione uma entrada em `data/especies.json` com nome, elementos, raridade, hp, atk, def e golpes. Se ela usar golpes novos, adicione-os também em `"golpes"`.
