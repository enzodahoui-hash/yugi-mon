"""Cadastra as criaturas da Festa do Inverno Estrelado, o ovo e os itens dela. Só acrescenta ou atualiza estes ids.

Rode:  python ferramentas/cadastrar_festa.py   (depois: python ferramentas/gerar_golpes.py)
As criaturas têm "festa": "inverno" e na_natureza false: só aparecem na festa, nos montes de neve e no ovo dela,
e não entram na conta de quem quer completar o Bestiário fora de época. Sem evolução: já nascem na forma final.
"arte_pendente": o dono não aprovou o desenho (feito por código). Enquanto estiver ligado, a criatura não sai em
lugar nenhum; quem já tem uma continua com ela. Arte aprovada: ponha o id em APROVADAS, no ovo e em eventos.json.
"""
import io
import json
import os

DADOS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "data")

ESPECIES = {
    "pinguisino": {"nome": "Pinguisino", "elementos": ["neve", "agua"], "raridade": "incomum", "hp": 128, "atk": 80, "def": 88, "vel": 72,
                   "golpes": ["sopro_gelido", "investida"], "peso_kg": 14.0, "altura_m": 0.7, "inspiracao": "pinguim e sino", "anim": "pesado",
                   "descricao": "O corpo dele é um sino de verdade: quando corre, a festa inteira escuta."},
    "urso_biscoito": {"nome": "Urso-Biscoito", "elementos": ["neutro", "neve"], "raridade": "rara", "hp": 156, "atk": 90, "def": 92, "vel": 70,
                      "golpes": ["sopro_gelido", "investida"], "peso_kg": 9.0, "altura_m": 0.6, "inspiracao": "biscoito assado", "anim": "anda",
                      "descricao": "Saiu do forno e decidiu passear. Guarda a primeira mordida como lembrança."},
    "renacristal": {"nome": "Renacristal", "elementos": ["neve", "vento"], "raridade": "epica", "hp": 150, "atk": 104, "def": 84, "vel": 104,
                    "golpes": ["sopro_gelido", "investida"], "peso_kg": 62.0, "altura_m": 1.5, "inspiracao": "rena com chifres de gelo", "anim": "anda",
                    "descricao": "Os chifres de gelo tocam uma nota diferente a cada floco que cai neles."},
}
APROVADAS = []
ITENS = {
    "ficha_festa": {"nome": "Ficha da Festa", "raridade": "incomum", "uso": "festa",
                    "texto": "Troque com a Nívea, ao lado da árvore. O que sobrar vira Aço Negro no fim da festa."},
}
OVO = {"nome": "Ovo do Inverno", "cor_nome": "gelo", "peso": 0, "distancia": 1500, "fragmentos": 22, "cor": "#a9e4ff", "cinema": True, "iv_min": 9,
       "de": {"incomum": 0.45, "rara": 0.35, "epica": 0.2},
       "especies": {"incomum": ["gelirao", "nevulpe", "ursoglacial", "iaquemonte"], "rara": ["corujaurora", "morsaglacio", "lebrevasta"], "epica": ["gelochute"]}}


def ler(n):
    return json.load(io.open(os.path.join(DADOS, n), encoding="utf-8"))


def gravar(n, d, indent):
    with io.open(os.path.join(DADOS, n), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent=indent)
        f.write("\n")


def recuo(n):
    linha = io.open(os.path.join(DADOS, n), encoding="utf-8").read().split("\n")[1]
    return len(linha) - len(linha.lstrip(" \t"))


def main():
    e = ler("especies.json")
    i = recuo("especies.json")
    for k, v in ESPECIES.items():
        e["especies"][k] = dict(v, na_natureza=False, festa="inverno")
        if k not in APROVADAS:
            e["especies"][k]["arte_pendente"] = True
    gravar("especies.json", e, i)
    it, i = ler("itens.json"), recuo("itens.json")
    it.get("itens", it).update(ITENS)
    gravar("itens.json", it, i)
    ov, i = ler("ovos.json"), recuo("ovos.json")
    ov["raridades"]["inverno"] = OVO
    gravar("ovos.json", ov, i)
    print("ok:", ", ".join(ESPECIES), "+ ovo e ficha")


if __name__ == "__main__":
    main()
