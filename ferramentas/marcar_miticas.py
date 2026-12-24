"""Marca as criaturas MÍTICAS (acima das lendárias) em jogo/data/especies.json.

Rode:  python ferramentas/marcar_miticas.py   (sempre depois de cadastrar_especies.py ou cadastrar_metal.py)

Pedido do dono em 24/12: "miticos e lendarios, sendo os miticos os mais fortes de todos". Ele aprovou subir estas cinco.
Mítica não sai da grama, do ovo nem das raids comuns: vem na Fenda Mítica (raids.json -> mitica), uma por semana.
O Grimórix continua sendo só da batalha final. Mítica nova: arte aprovada pelo dono, id aqui e em raids.json.
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# id: nível de mago para encontrar
MITICAS = {"forjarca": 40, "invictor": 40, "infinarco": 40, "heptarion": 50, "grimorix": None,
           # artes aprovadas em 24/12 (cadastrar_lendarias_flow.py)
           "zenitar": 40, "cumulux": 40, "neveter": 40, "luamar": 40}


def main():
    arq = os.path.join(RAIZ, "jogo", "data", "especies.json")
    dados = json.load(io.open(arq, encoding="utf-8"))
    for i, nivel in MITICAS.items():
        e = dados["especies"][i]
        e["raridade"] = "mitica"
        e["na_natureza"] = False
        e["filhote"] = False
        if nivel:
            e["nivel_minimo_jogador"] = nivel
        d = e["descricao"]
        for velho in ("Lendária suprema: ", "Lendária lutadora: ", "Lendária: ", "Mítica: ", "Mítico: "):
            if d.startswith(velho):
                d = d[len(velho):]
                break
        else:
            d = d[0].lower() + d[1:]
        e["descricao"] = "Mítica: " + d
    with io.open(arq, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print("Míticas:", ", ".join(MITICAS))


if __name__ == "__main__":
    main()
