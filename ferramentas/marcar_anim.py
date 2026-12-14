"""Marca o estilo de animação ("anim") de cada espécie em jogo/data/especies.json (Fase J1).

Rode:  python ferramentas/marcar_anim.py

Estilos (docs/briefings/animacao-batalha.md):
  anda     padrão: respira e balança de leve
  voa      sobe e desce 6-10 px; a sombra encolhe quando sobe (aves, morcegos, insetos alados,
           dragões com asas ou que planam, lendárias que flutuam)
  nada     ondula de lado, como na água
  pesado   respira mais lento e mais fundo (criaturas grandes)
  inquieto pequenos tremores (lutadores e insetos que não voam)

Regra: tabela abaixo (decidida olhando a arte e a descrição de cada espécie); fora dela,
lutador = inquieto, inseto = inquieto, o resto = anda. Pode rodar de novo: só reescreve "anim".
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAMINHO = os.path.join(RAIZ, "jogo", "data", "especies.json")

VOA = """ventrilho zefireon ciclonarca fumarel bicolor tucafruto tucanopla corujito plumagelo corujaurora
colibrisa beijavento colibrelio morceguim morcegal noctivento planarisco vendarisco medusar lumefogo libelodo
harpionte brumorfo heptarion grimorix infinarco boitarel trovaque capidraco capivarao arraibo arraivento
mantarau pipim pipaventa rabiolorde urubraso urubrasal penumbral eclipsar asavulpe""".split()
NADA = """botinho botoral botareu sucurilo sucurana sucuriao abissalena axolunia choquim poravolt moreiel
bimoreia trimoreal lanternim abissomante marevoa ondaris""".split()
PESADO = """glaciomar brasoberano monturrak mangrakor gelirao nevascor basaltor jabutanha jabutita morsaglacio
tamandurocha fornatatu rubroclavo carapacal cururei lebrevasta musgareu jacarirrei pangolaco martelorroc
templodraco geodraco cronocasco cervarvore tempestauro""".split()
INQUIETO = """mantifolha escarabrilho lebrisco""".split()


def estilo(id_, e):
    for nome, lista in (("voa", VOA), ("nada", NADA), ("pesado", PESADO), ("inquieto", INQUIETO)):
        if id_ in lista:
            return nome
    if e.get("classe") in ("lutador", "inseto"):
        return "inquieto"
    return "anda"


def main():
    dados = json.load(io.open(CAMINHO, encoding="utf-8"))
    esp = dados["especies"]
    for lista in (VOA, NADA, PESADO, INQUIETO):
        for id_ in lista:
            assert id_ in esp, "espécie desconhecida na tabela: " + id_
    conta = {}
    for id_, e in esp.items():
        e["anim"] = estilo(id_, e)
        conta[e["anim"]] = conta.get(e["anim"], 0) + 1
    io.open(CAMINHO, "w", encoding="utf-8", newline="\n").write(json.dumps(dados, ensure_ascii=False, indent=2) + "\n")
    print("anim marcado em %d espécies: %s" % (len(esp), conta))


if __name__ == "__main__":
    main()
