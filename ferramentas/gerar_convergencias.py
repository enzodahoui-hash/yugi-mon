"""Gera jogo/data/convergencias.json: as 84 Convergências da batalha estratégica e os 7 climas.

Uma Convergência é o golpe supremo de equipe: os 3 Místicos em campo juntam o poder. Ela
depende dos elementos dos 3 (7 elementos, 3 Místicos, repetição permitida = 84 combinações).
Cada uma é montada por CAMADAS, para que todas sejam diferentes sem escrever 84 à mão:
  - forma, pelo tipo de combinação: "triplo" (AAA), "par" (AAB) ou "trio" (ABC);
  - uma camada por elemento (cor, partícula, efeito extra);
  - nome = palavra da forma do elemento dominante + os outros elementos.
12 delas são "assinatura" (nome próprio e, na parte 4, animação feita à mão).

Uso: python ferramentas/gerar_convergencias.py
"""
import itertools
import json
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "jogo" / "data" / "convergencias.json"

ELEMENTOS = ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"]
# ordem de dominância no trio (quem dá a forma, o clima e o efeito principal)
PRIORIDADE = ["fogo", "agua", "neve", "vento", "pedra", "floresta", "pantano"]

FORMA_PAR = {"fogo": "Inferno", "agua": "Maremoto", "floresta": "Selva", "pedra": "Cordilheira",
             "vento": "Ciclone", "neve": "Geleira", "pantano": "Lamaçal"}
NOME_PAR = {"fogo": "brasas", "agua": "espuma", "floresta": "espinhos", "pedra": "rochas",
            "vento": "lâminas", "neve": "cristais", "pantano": "lodo"}
FORMA_TRIO = {"fogo": "Aurora", "agua": "Maré", "floresta": "Coroa", "pedra": "Pilar",
              "vento": "Espiral", "neve": "Prisma", "pantano": "Névoa"}
NOME_TRIO = {"fogo": "brasa", "agua": "maré", "floresta": "raiz", "pedra": "rocha",
             "vento": "vento", "neve": "gelo", "pantano": "lodo"}

ASSINATURAS = {
    ("fogo", "fogo", "fogo"): "Sol Nascente",
    ("agua", "agua", "agua"): "Dilúvio Primordial",
    ("floresta", "floresta", "floresta"): "Floresta Ancestral",
    ("pedra", "pedra", "pedra"): "Coração da Montanha",
    ("vento", "vento", "vento"): "Olho do Furacão",
    ("neve", "neve", "neve"): "Inverno Absoluto",
    ("pantano", "pantano", "pantano"): "Brejo Abissal",
    ("agua", "neve", "vento"): "Inverno Eterno",
    ("floresta", "pantano", "pedra"): "Despertar da Terra",
    ("fogo", "pedra", "vento"): "Erupção Celeste",
    ("agua", "fogo", "vento"): "Tempestade de Vapor",
    ("agua", "floresta", "neve"): "Primavera Congelada",
}

CLIMA_DO_ELEMENTO = {"fogo": "calor", "agua": "chuva", "floresta": "floresta_viva", "neve": "nevasca",
                     "pantano": "nevoa_toxica", "vento": "ventania", "pedra": "tempestade_areia"}

CLIMAS = {
    "calor": {"nome": "Calor", "texto": "Golpes de Fogo +20%, de Neve −20%.",
              "mais": "fogo", "menos": "neve", "valor": 0.2},
    "chuva": {"nome": "Chuva", "texto": "Golpes de Água +20%, de Fogo −20%.",
              "mais": "agua", "menos": "fogo", "valor": 0.2},
    "floresta_viva": {"nome": "Floresta viva", "texto": "Místicos de Floresta curam 6% do HP por rodada.",
                      "cura_elemento": "floresta", "valor": 0.06},
    "nevasca": {"nome": "Nevasca", "texto": "Golpes de Neve +10% e 12% de chance de congelar quem não é de Neve.",
                "mais": "neve", "valor": 0.1, "congela": 0.12},
    "nevoa_toxica": {"nome": "Névoa tóxica", "texto": "Quem não é de Pântano perde 3% do HP por rodada.",
                     "dano_rodada": 0.03, "imune": "pantano"},
    "ventania": {"nome": "Ventania", "texto": "Velocidade +15% para todos e golpes à distância +10%.",
                 "vel": 0.15, "distancia": 0.1},
    "tempestade_areia": {"nome": "Tempestade de areia", "texto": "Golpes de Pedra +20%; quem não é de Pedra erra 10% dos golpes.",
                         "mais": "pedra", "valor": 0.2, "erro": 0.1, "imune": "pedra"},
}

# efeito de cada camada de elemento (o valor cresce com quantos Místicos do elemento há)
EFEITO = {
    "fogo": {"tipo": "queimadura", "valor": 0.06, "texto": "queima os inimigos"},
    "agua": {"tipo": "cura_time", "valor": 0.08, "texto": "cura o seu time"},
    "floresta": {"tipo": "regen_time", "valor": 0.04, "texto": "regeneração no seu time"},
    "pedra": {"tipo": "escudo_time", "valor": 0.08, "texto": "escudo no seu time"},
    "vento": {"tipo": "primeiro_time", "valor": 1, "texto": "seu time age primeiro"},
    "neve": {"tipo": "congelar", "valor": 0.3, "texto": "pode congelar os inimigos"},
    "pantano": {"tipo": "veneno", "valor": 0.05, "texto": "envenena os inimigos"},
}


def dominante(trinca):
    contagem = {e: trinca.count(e) for e in set(trinca)}
    maior = max(contagem.values())
    candidatos = [e for e in contagem if contagem[e] == maior]
    return min(candidatos, key=PRIORIDADE.index)


def gerar():
    lista = []
    for trinca in itertools.combinations_with_replacement(ELEMENTOS, 3):
        chave = tuple(sorted(trinca))
        dist = sorted(set(trinca), key=PRIORIDADE.index)
        dom = dominante(trinca)
        if len(dist) == 1:
            forma = "triplo"
        elif len(dist) == 2:
            forma = "par"
        else:
            forma = "trio"
        outros = [e for e in dist if e != dom]
        if chave in ASSINATURAS:
            nome = ASSINATURAS[chave]
        elif forma == "par":
            nome = "%s de %s" % (FORMA_PAR[dom], NOME_PAR[outros[0]])
        else:
            nome = "%s de %s e %s" % (FORMA_TRIO[dom], NOME_TRIO[outros[0]], NOME_TRIO[outros[1]])
        efeitos = []
        for e in dist:
            ef = dict(EFEITO[e])
            n = trinca.count(e)
            if ef["tipo"] != "primeiro_time":
                ef["valor"] = round(ef["valor"] * (1 + 0.5 * (n - 1)), 3)
            efeitos.append(ef)
        poder = {"triplo": 165, "par": 150, "trio": 140}[forma]
        assinatura = chave in ASSINATURAS
        lista.append({
            "id": "conv_" + "_".join(chave),
            "nome": nome,
            "elementos": list(chave),
            "forma": forma,
            "dominante": dom,
            "camadas": dist,
            "poder": poder + (10 if assinatura else 0),
            "efeitos": efeitos,
            "clima": CLIMA_DO_ELEMENTO[dom],
            "assinatura": assinatura,
            "texto": "Os 3 Místicos juntam o poder: %s. Deixa o clima %s por 3 rodadas." % (
                ", ".join(ef["texto"] for ef in efeitos), CLIMAS[CLIMA_DO_ELEMENTO[dom]]["nome"]),
        })
    assert len(lista) == 84, len(lista)
    assert len({c["nome"] for c in lista}) == 84, "nomes repetidos"
    assert sum(c["assinatura"] for c in lista) == 12
    dados = {
        "_sobre": "Gerado por ferramentas/gerar_convergencias.py (edite o gerador, não este arquivo). "
                  "Convergência: só com o medidor de sinergia cheio (100) e os 3 Místicos de pé; usa a vez de quem está agindo.",
        "medidor": {"por_acerto": 11, "super_efetivo": 14, "combo": 25, "por_queda_aliada": 10},
        "rodadas_clima": 3,
        "climas": CLIMAS,
        "convergencias": lista,
    }
    SAIDA.write_text(json.dumps(dados, ensure_ascii=False, indent=1), encoding="utf-8")
    print("convergencias.json: %d combinações (%d assinaturas), %d climas" % (len(lista), 12, len(CLIMAS)))


if __name__ == "__main__":
    gerar()
