#!/usr/bin/env python3
"""Lutas do Enigma de Duelo (jogo/data/enigmas_duelo.json). Procura em 3 processos do Godot (tests/gerar_enigmas_duelo.gd),
cerca de 1 minuto. Rode de novo quando mudar golpe, carta ou regra de duelo e o teste_enigma acusar solução velha.
Uso: python3 ferramentas/gerar_enigmas_duelo.py [quantas por processo] [segundos]"""
import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
RAIZ = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT") or __import__("misticos").achar_godot()
quantas, seg = (sys.argv[1:] + ["20", "70"][len(sys.argv) - 1:])[:2]
procs = [subprocess.Popen([GODOT, "--headless", "--path", str(RAIZ / "jogo"), "--script", "res://tests/gerar_enigmas_duelo.gd"],
                          env={**os.environ, "PARTE": str(k), "QUANTAS": quantas, "SEG": seg}, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, text=True) for k in range(3)]
lutas = []
for p in procs:
    for linha in p.communicate()[0].splitlines():
        if linha.startswith("ENIGMA "):
            lutas.append(json.loads(linha[7:]))
        elif linha.startswith("vistas"):
            print(linha)
assert len(lutas) >= 30, "poucas lutas: %d" % len(lutas)
lutas.sort(key=lambda p: p["semente"])  # mistura as fáceis e as difíceis
saida = {"_sobre": "Gerado por ferramentas/gerar_enigmas_duelo.py. Regras em scripts/core/enigma_duelo.gd. 'taxa' é o quanto a busca ao acaso venceu; 'solucao' são as jogadas de uma vitória.",
         "comparar_min": 5, "dica_depois": 3, "premio": [["aco", 4000], ["selo_ouro", 1]], "premio_de_primeira": [["essencia", 1]]}
txt = json.dumps(saida, ensure_ascii=False, indent=1)[:-2] + ',\n "lutas": [\n' + ",\n".join("  " + json.dumps(p, ensure_ascii=False) for p in lutas) + "\n ]\n}\n"
(RAIZ / "jogo/data/enigmas_duelo.json").write_text(txt, encoding="utf-8")
print(len(lutas), "enigmas; taxa de", min(p["taxa"] for p in lutas), "a", max(p["taxa"] for p in lutas))
