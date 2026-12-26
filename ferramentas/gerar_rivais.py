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
        "agressor": ["furia_arcana"] * 2 + [e] * 2 + ["brasa_viva" if e != "brasa_viva" else "raiz_sedenta"] * 2 + ["reforco"] * 2 + ["maldicao", "bencao", "fusao", "fusao"],
        "muralha": ["escudo_runas"] * 2 + ["bencao"] * 2 + ["muralha_basalto"] * 2 + ["mare_serena"] * 2 + [e, "oleo_arcano", "maldicao", "maldicao"],
        "ligeiro": ["passo_do_vento"] * 2 + ["furia_arcana"] * 2 + [e if e != "passo_do_vento" else "raiz_sedenta"] * 2 + ["reforco"] * 2 + ["bencao", "bencao", "maldicao", "fusao"],
        "desgaste": ["maldicao"] * 2 + ["nevoa_toxica"] * 2 + ["raiz_sedenta"] * 2 + ["toque_glacial"] * 2 + [e if e not in ("nevoa_toxica", "raiz_sedenta", "toque_glacial") else "mare_serena", "escudo_runas", "escudo_runas", "bencao"],
        "clima": [e] * 2 + ["furia_arcana"] * 2 + ["escudo_runas"] * 2 + ["reforco"] * 2 + ["bencao", "bencao", "maldicao", "oleo_arcano"],
    }[estilo]
    if forte:  # professores e campeões levam a carta suprema do elemento
        base = base[:-1] + ["supremo_" + tema]
    # no máximo 2 cópias da mesma carta: a que passar vira outra que combina com qualquer time
    for i, c in enumerate(base):
        if base[:i].count(c) >= 2:
            base[i] = next(x for x in ("reforco", "bencao", "furia_arcana", "escudo_runas") if base.count(x) < 2)
    assert len(base) == 12 and max(base.count(c) for c in base) <= 2, (estilo, base)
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
    # a Treinadora Vela da Arena (F7): time misturado, fora dos reinos
    por("arena_vela", "Treinadora Vela", "fogo", "muralha", ["brasalim", "botinho", "granitor", "ramagal", "gelino", "ventrilho"], False, 0, {"sprite": "morador_fogo_6"})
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
