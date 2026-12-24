"""Cadastra as lendárias e míticas novas com arte do Flow aprovada pelo dono (24/12 em diante). Só acrescenta ou atualiza estes ids.

Rode:  python ferramentas/cadastrar_lendarias_flow.py
       python ferramentas/gerar_golpes.py            (golpe exclusivo em golpes_expansao.py -> LENDARIOS_L5)
       python ferramentas/gerar_sons.py vozes <id>
Regra do projeto: a criatura só entra aqui DEPOIS de o dono aprovar o desenho.
Mítica nova: id também em marcar_miticas.py e em raids.json -> mitica.rodizio.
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
    "monolux": {
        "nome": "Monolux", "elementos": ["pedra", "eletrico"], "raridade": "lendaria",
        "hp": 204, "atk": 110, "def": 130, "vel": 86,
        "golpes": ["feixe_quartzo", "codigo_primordial"], "peso_kg": 620.0, "altura_m": 2.8, "sexo": "unico",
        "descricao": "Lendário: três pedras negras que pensam juntas. As runas mudam quando ninguém está olhando.",
        "inspiracao": "monólito", "nivel_minimo_jogador": 30, "anim": "pesado"},
    "cantaira": {
        "nome": "Cantaíra", "elementos": ["floresta", "vento"], "raridade": "lendaria",
        "hp": 186, "atk": 108, "def": 98, "vel": 138,
        "golpes": ["feixe_esporos", "cancao_do_bosque"], "peso_kg": 12.0, "altura_m": 1.4, "sexo": "unico",
        "descricao": "Lendária: tem o corpo oco como uma flauta. O vento entra nela e sai música.",
        "inspiracao": "flauta de bambu", "nivel_minimo_jogador": 30, "anim": "voa"},
    "nortelume": {
        "nome": "Nortelume", "elementos": ["neve", "eletrico"], "raridade": "lendaria",
        "hp": 190, "atk": 118, "def": 96, "vel": 126,
        "golpes": ["sopro_gelido", "veu_da_aurora"], "peso_kg": 180.0, "altura_m": 2.6, "sexo": "unico",
        "descricao": "Lendário: onde ele corre, o céu fica colorido na noite seguinte.",
        "inspiracao": "aurora boreal", "nivel_minimo_jogador": 30, "anim": "anda"},
    "luamar": {
        "nome": "Luamar", "elementos": ["agua", "neutro"], "raridade": "mitica",
        "hp": 212, "atk": 112, "def": 112, "vel": 94,
        "golpes": ["jato_marinho", "mare_suspensa"], "peso_kg": 6.0, "altura_m": 0.9, "sexo": "unico",
        "descricao": "Mítica: a menor de todas. Ela segura a lua, e o mar inteiro obedece.",
        "inspiracao": "lua e maré", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "neveter": {
        "nome": "Nevéter", "elementos": ["neve"], "raridade": "mitica",
        "hp": 205, "atk": 112, "def": 128, "vel": 85,
        "golpes": ["sopro_gelido", "silencio_branco"], "peso_kg": 95.0, "altura_m": 3.0, "sexo": "unico",
        "descricao": "Mítico: quando ele abre os quatro braços, até o vento para de soprar.",
        "inspiracao": "floco de neve", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "cumulux": {
        "nome": "Cumulux", "elementos": ["eletrico", "vento"], "raridade": "mitica",
        "hp": 182, "atk": 126, "def": 92, "vel": 130,
        "golpes": ["arco_voltaico", "galope_da_tempestade"], "peso_kg": 40.0, "altura_m": 2.9, "sexo": "unico",
        "descricao": "Mítico: é a tempestade antes de virar chuva. Ele chega; só depois o trovão alcança.",
        "inspiracao": "nuvem de tempestade", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "zenitar": {
        "nome": "Zenitar", "elementos": ["fogo", "eletrico"], "raridade": "mitica",
        "hp": 186, "atk": 142, "def": 100, "vel": 102,
        "golpes": ["chama_viva", "meio_dia_eterno"], "peso_kg": 210.0, "altura_m": 2.2, "sexo": "unico",
        "descricao": "Mítico: segura uma estrela entre as mãos de rocha para ela não cair no mundo.",
        "inspiracao": "sol do meio-dia", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
}
DIARIO = {
    "araucarion": [
        "Dá um passo por hora. Ninguém nunca conseguiu fazer ele se atrasar.",
        "As gralhas enterram pinhão nas costas dele. Ele finge que não percebe.",
        "Quando ele acorda de verdade, a neve de Nevália inteira escorrega dos telhados."],
    "monolux": [
        "Acende uma linha por noite. Ninguém sabe o que acontece quando a frase acabar.",
        "Fica parado cem anos e anda um passo. O mapa é que está errado, ele diz.",
        "Quem encosta a mão na pedra escuta um número. É sempre o mesmo, e sempre baixinho."],
    "cantaira": [
        "Cada furo do corpo é uma nota. Falta uma, e ela procura até hoje.",
        "Dança na ponta dos pés para não acordar as raízes.",
        "Se o bosque ficou em silêncio de repente, é porque ela parou para ouvir você."],
    "nortelume": [
        "O véu das costas esfria quando ele está triste. A aurora fica só azul.",
        "Não deixa pegadas na neve. Deixa um brilho verde que some de manhã.",
        "Correu uma vez de um polo ao outro. Chegou antes da noite."],
    "luamar": [
        "Abraça a lua mais forte quando tem gente com medo do escuro.",
        "Se ela boceja, a maré baixa uma hora mais cedo.",
        "Uma noite ela soltou. Os pescadores chamam aquela noite de a Longa."],
    "neveter": [
        "Duas mãos guardam o frio. As outras duas oferecem.",
        "Nunca nevou igual duas vezes. Ele confere floco por floco.",
        "Não fala. O silêncio dele é que tem peso."],
    "cumulux": [
        "Dorme de pé, no alto, e pinga.",
        "O redemoinho do peito gira para o outro lado quando ele gosta de alguém.",
        "Apostou corrida com um raio. O raio ainda reclama do resultado."],
    "zenitar": [
        "As mãos de rocha são enormes porque a estrela já foi maior.",
        "Medita de olhos fechados. Se abrir, é meio-dia no mundo inteiro.",
        "Nunca largou a estrela. Nem para se defender."],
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
