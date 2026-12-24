# Prova do duelo no navegador

500 duelos sorteados têm de dar a mesma `MARCA GERAL` no PC e no navegador (sem isso o servidor não consegue conferir uma luta).

1. Copie `jogo/scripts`, `jogo/data`, `jogo/export_presets.cfg`, `jogo/project.godot` e `jogo/icone.png` para uma pasta vazia, com `prova.gd` e `prova.tscn`.
2. No `project.godot` da cópia, troque a cena principal para `res://prova.tscn` e esvazie `[autoload]`.
3. Rode com o Godot (`--headless`), exporte com o preset Web e abra com `node ver.js <pasta da exportação>`.

Última prova: 24/12/2026, versão 1 das regras, `1b62db052ba74db6b030ee11e3a4ff5e` nos dois. A marca muda quando criatura, carta ou regra muda; o que importa é ser igual nos dois lados.
