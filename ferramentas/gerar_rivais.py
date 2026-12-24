#!/usr/bin/env python3
"""Magos rivais (jogo/data/rivais.json): cada mago que já existe nas escolas e nas Ligas ganha 4 linhas de
criatura fixas, uma reserva, um estilo e um deck de 12 cartas. Nenhum personagem novo.

Lê jogo/data/interiores.json e jogo/data/especies.json; rode depois de gerar_interiores.py.
O time guarda a 1ª forma de cada linha; scripts/core/rivais.gd escolhe a forma pela força do duelo.
"""
import json
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
DADOS = RAIZ / "jogo" / "data"
CARTA = {"fogo": "brasa_viva", "agua": "mare_serena", "pedra": "muralha_basalto", "vento": "passo_do_vento",
         "neve": "toque_glacial", "floresta": "raiz_sedenta", "pantano": "nevoa_toxica"}

# estilo -> (nome, frase que aparece antes do duelo, peso de cada atributo na escolha do time)
ESTILOS = {
    "agressor": ("Agressor", "bate forte e cedo: segure as primeiras rodadas", {"atk": 1.0, "vel": 0.6}),
    "muralha": ("Muralha", "aguenta muito e cura: precisa de golpe que rende em dobro", {"def": 1.0, "hp": 0.8}),
    "ligeiro": ("Ligeiro", "age antes de você: proteja quem tem pouca vida", {"vel": 1.0, "atk": 0.4}),
    "desgaste": ("Desgaste", "enfraquece seu time aos poucos: acabe logo a luta", {"hp": 1.0, "def": 0.4}),
    "clima": ("Clima", "joga com o elemento do reino: leve o elemento que ganha dele", {"atk": 0.7, "hp": 0.7}),
}


def deck(estilo, tema, forte):
    e = CARTA[tema]
    base = {
        "agressor": ["furia_arcana"] * 4 + [e] * 3 + ["reforco"] * 2 + ["maldicao", "bencao", "fusao"],
        "muralha": ["escudo_runas"] * 4 + ["bencao"] * 3 + ["muralha_basalto"] * 2 + [e, "oleo_arcano", "maldicao"],
        "ligeiro": ["passo_do_vento"] * 3 + ["furia_arcana"] * 3 + [e] * 2 + ["reforco"] * 2 + ["bencao", "maldicao"],
        "desgaste": ["maldicao"] * 4 + ["nevoa_toxica"] * 3 + ["raiz_sedenta"] * 2 + [e, "escudo_runas", "bencao"],
        "clima": [e] * 5 + ["furia_arcana"] * 2 + ["escudo_runas"] * 2 + ["maldicao", "bencao", "oleo_arcano"],
    }[estilo]
    if forte:  # professores e campeões levam a carta suprema do elemento
        base = base[:-1] + ["supremo_" + tema]
    assert len(base) == 12, (estilo, len(base))
    return base


def main():
    esp = json.loads((DADOS / "especies.json").read_text(encoding="utf-8"))["especies"]
    inter = json.loads((DADOS / "interiores.json").read_text(encoding="utf-8"))
    cartas = json.loads((DADOS / "cartas.json").read_text(encoding="utf-8"))
    cartas = cartas.get("cartas", cartas)
    antes = {v["evolucao"]["para"]: k for k, v in esp.items() if isinstance(v.get("evolucao"), dict)}

    def primeira(i):
        while i in antes:
            i = antes[i]
        return i

    def ultima(i):
        while isinstance(esp[i].get("evolucao"), dict):
            i = esp[i]["evolucao"]["para"]
        return i

    def linhas(lista):
        r = []
        for i in lista:
            if i in esp and primeira(i) not in r:
                r.append(primeira(i))
        return r

    def time(lista, estilo, giro):
        pesos = ESTILOS[estilo][2]
        ls = linhas(lista)
        ls.sort(key=lambda i: (-sum(esp[ultima(i)][a] * p for a, p in pesos.items()), i))
        # quem divide o mesmo estilo e o mesmo reino começa em outro ponto da lista
        ls = ls[giro % len(ls):] + ls[:giro % len(ls)] if giro else ls
        return ls[:4], ls[4:]

    magos = {}

    def por(ident, nome, tema, estilo, lista, forte=False, giro=0, extra=None):
        t, res = time(lista, estilo, giro)
        magos[ident] = {"nome": nome, "tema": tema, "estilo": estilo, "time": t, "reserva": res, "deck": deck(estilo, tema, forte), **(extra or {})}

    alunos = {"darian": "agressor", "lina": "ligeiro", "tobi": "muralha"}
    ordem = ["agressor", "muralha", "ligeiro", "desgaste"]
    for tema, e in inter["escolas"].items():
        tudo = inter["ligas"][tema]["especies"]
        for a, al in e["alunos"].items():
            por("aluno_%s_%s" % (tema, a), al["nome"], tema, alunos[a], al["especies"])
        por("prof_" + tema, e["professor"], tema, "clima", e["prova"]["especies"], True, 0, {"sprite": e.get("sprite", "")})
        lg = inter["ligas"][tema]
        for k, nome in enumerate(lg["magos"]):
            campeao = k == 4
            por("liga_%s_%d" % (tema, k), nome, tema, "clima" if campeao else ordem[k], lg["finais"] if campeao else tudo, campeao, 1 if campeao else 0,
                {"sprite": lg["bonecos"][k] if k < len(lg.get("bonecos", [])) else ""})
    for i, m in magos.items():
        assert len(m["time"]) >= 3, (i, m["time"])
        for c in m["deck"]:
            assert c in cartas, c
    saida = {"_sobre": "Gerado por ferramentas/gerar_rivais.py. Magos rivais: time fixo (1ª forma de cada linha), reserva, estilo e deck de 12. Regras em scripts/core/rivais.gd.",
             "troca_a_cada": 3,
             "estilos": {k: {"nome": v[0], "texto": v[1]} for k, v in ESTILOS.items()}, "magos": magos}
    (DADOS / "rivais.json").write_text(json.dumps(saida, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(magos), "magos")


if __name__ == "__main__":
    main()
