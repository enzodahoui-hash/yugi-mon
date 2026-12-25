"""Dá o tipo DRAGÃO às criaturas da classe dragão em jogo/data/especies.json.

Rode:  python ferramentas/marcar_dragoes.py   (sempre depois de cadastrar espécies e ANTES de gerar_golpes.py)

Pedido do dono em 24/12: "criar o tipo dragão, com as fraquezas e buffs do Pokémon GO". A tabela fica em
jogo/data/elementos.json: vence só outro Dragão; apanha de Neve e de Dragão; resiste a Fogo, Água, Floresta e
Elétrico; Metal resiste a golpe de Dragão.
O 1º elemento continua o mesmo (habitat, cor, golpes) e Dragão entra como 2º. Quem já tinha dois guarda o antigo
em "raiz": o gerador de golpes continua ensinando os golpes dele, então nenhum save perde golpe.
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# continua Fogo e Neve: as duas metades são a história dela, o golpe e as fases da saga
FORA = {"cryember"}


def tipos(id_, e):
    """(elementos, raiz) da espécie com o tipo Dragão."""
    els = [x for x in e["elementos"] if x not in ("dragao", "neutro")]
    if not els:
        return ["dragao"], None  # Heptarion, o primeiro dragão
    return [els[0], "dragao"], (els[1] if len(els) > 1 else e.get("raiz"))


def main():
    arq = os.path.join(RAIZ, "jogo", "data", "especies.json")
    dados = json.load(io.open(arq, encoding="utf-8"))
    n = 0
    for i, e in dados["especies"].items():
        if e.get("classe") != "dragao" or i in FORA:
            continue
        e["elementos"], raiz = tipos(i, e)
        if raiz:
            e["raiz"] = raiz
        n += 1
    with io.open(arq, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print("Tipo Dragão em %d espécies" % n)


if __name__ == "__main__":
    main()
