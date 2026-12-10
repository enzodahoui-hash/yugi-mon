# Místicos (nome provisório): projeto Godot

O jeito mais fácil de trabalhar é pelo comando `misticos`, na raiz do repositório
(veja o [README](../README.md) e o [pacote completo](../docs/PACOTE_COMPLETO.md)).

## Abrir direto no Godot
1. Baixe o **Godot 4.5** em https://godotengine.org/download (versão padrão, não a ".NET").
2. Clique em **Importar** e escolha o `project.godot` desta pasta.
3. Aperte **F5**: começa no menu (novo jogo ou continuar).

## Estrutura
| Pasta | O que tem |
|---|---|
| `data/` | Conteúdo editável sem programar: espécies e golpes, elementos, cartas, itens, mineração, progressão, missões, reinos. |
| `data/mapas/` | Mapas em grade de caracteres. São **gerados** por `ferramentas/gerar_mapa*.py`: edite o gerador, não o JSON. |
| `scripts/core/` | Regras do jogo, sem tela (batalha, campanha, missões, mineração, save…). |
| `scripts/ui/` | As telas (menu, mundo, batalha, ficha da criatura). |
| `scenes/` | Cenas do Godot. |
| `arte/` | Criaturas, personagens, mapa, fundos de batalha, vistas dos reinos, cartas e itens. |
| `tests/` | Testes automáticos (cada um imprime `... OK`) e galerias de prints. |
| `prints/` | Telas salvas pelos testes. |

## Testes
```
misticos testes                 todos, sem janela
misticos testes teste_reinos    só um
misticos prints                 com janela, salvando as telas
```
Os testes usam um save próprio e nunca mexem no seu `save.json`.

## Criar uma criatura nova
Adicione uma entrada em `data/especies.json` (nome, elementos, raridade, hp, atk, def, golpes e
evolução). Golpes novos vão em `"golpes"`. A arte: `misticos sprite imagem.png id_da_especie`.
