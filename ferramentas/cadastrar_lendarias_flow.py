"""Cadastra as lendárias novas com arte do Flow aprovada pelo dono (24/12 em diante). Só acrescenta ou atualiza estes ids.

Rode:  python ferramentas/cadastrar_lendarias_flow.py
       python ferramentas/gerar_golpes.py            (golpe exclusivo em golpes_expansao.py -> LENDARIOS_L5)
       python ferramentas/gerar_sons.py vozes <id>
Regra do projeto: a criatura só entra aqui DEPOIS de o dono aprovar o desenho.
Soma dos atributos: 530, como as outras lendárias (o PM máximo sai da calibração de progressao.json).
"""
import io
import json
import os

DADOS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "data")

ESPECIES = {
    "araucarion": {
        "nome": "Araucarion", "elementos": ["neve", "floresta"], "raridade": "lendaria",
        "hp": 220, "atk": 104, "def": 121, "vel": 85,
        "golpes": ["sopro_gelido", "inverno_milenar"], "peso_kg": 390.0, "altura_m": 3.1, "sexo": "unico",
        "descricao": "Lendário: dormiu uma era do gelo inteira. As araucárias das costas nasceram enquanto isso.",
        "inspiracao": "preguiça-gigante", "nivel_minimo_jogador": 30, "anim": "pesado"},
}
DIARIO = {
    "araucarion": [
        "Dá um passo por hora. Ninguém nunca conseguiu fazer ele se atrasar.",
        "As gralhas enterram pinhão nas costas dele. Ele finge que não percebe.",
        "Quando ele acorda de verdade, a neve de Nevália inteira escorrega dos telhados."],
}


def ler(n):
    return json.load(io.open(os.path.join(DADOS, n), encoding="utf-8"))


def gravar(n, d):
    p = os.path.join(DADOS, n)
    linha = io.open(p, encoding="utf-8").read().split("\n")[1]
    recuo = len(linha) - len(linha.lstrip(" \t"))
    with io.open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent="\t" if linha.startswith("\t") else recuo)
        f.write("\n")


def main():
    e = ler("especies.json")
    e["especies"].update(ESPECIES)
    gravar("especies.json", e)
    # o diário tem uma criatura por linha: troca ou acrescenta só a linha dela, sem reformatar o arquivo
    p = os.path.join(DADOS, "maestria.json")
    linhas = io.open(p, encoding="utf-8").read().split("\n")
    for k, v in DIARIO.items():
        i = next(n for n, x in enumerate(linhas) if x.strip().startswith('"nevoanter":'))
        margem = linhas[i][:len(linhas[i]) - len(linhas[i].lstrip())]
        linhas = [x for x in linhas if not x.strip().startswith('"%s":' % k)]
        i = next(n for n, x in enumerate(linhas) if x.strip().startswith('"nevoanter":'))
        linhas.insert(i, margem + '"%s": %s,' % (k, json.dumps(v, ensure_ascii=False)))
    io.open(p, "w", encoding="utf-8", newline="\n").write("\n".join(linhas))
    json.loads("\n".join(linhas))
    for k, v in ESPECIES.items():
        print("ok: %s, soma %d" % (v["nome"], v["hp"] + v["atk"] + v["def"] + v["vel"]))


if __name__ == "__main__":
    main()
