"""Cadastra em jogo/data/especies.json as espécies das fichas da Fase H.

Rode:  python ferramentas/cadastrar_especies.py   (depois: python ferramentas/gerar_golpes.py)

Lê docs/arte/novas-especies.json e docs/arte/dragoes-novos.json. As 22 espécies que já
existiam não mudam. As fichas não trazem HP/ATK/DEF/VEL: este script calcula pelas regras
do dono (docs/briefings/PROMPT_COMPLETO_CRIATURAS.md):
  - formas finais de linhas de 2 formas têm o mesmo poder das de 3 formas;
  - insetos (sem evolução) ficam acima de uma 1ª forma comum, longe dos mais fortes;
  - dragões são mais fortes que a fauna, todas as formas finais de dragão no mesmo nível;
  - lutadores: ATK e VEL altos, DEF mais baixa, forma final no nível das outras;
  - lendárias acima de tudo; Heptárion é a mais forte, Invictor tem o maior ATK;
  - o supremo Grimórix fica ~10% acima das lendárias.
A distribuição entre HP/ATK/DEF/VEL segue o perfil do inicial de cada elemento (o 2º
elemento pesa 25%), com o ajuste da classe e uma variação pequena e fixa por espécie.
"""
import hashlib
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DADOS = os.path.join(RAIZ, "jogo", "data")
FICHAS = [os.path.join(RAIZ, "docs", "arte", "novas-especies.json"),
          os.path.join(RAIZ, "docs", "arte", "dragoes-novos.json")]
STATS = ("hp", "atk", "def", "vel")

# soma HP+ATK+DEF+VEL dos iniciais de hoje: 1ª forma ~268, 2ª ~336, final ~415
TOTAL_FAUNA = {(3, 1): 268, (3, 2): 336, (3, 3): 415, (2, 1): 285, (2, 2): 415}
TOTAL_DRAGAO = {(3, 1): 300, (3, 2): 375, (3, 3): 465, (2, 1): 310, (2, 2): 465}
TOTAL_SOZINHO = 318      # inseto ou espécie que não evolui (o Fumarel tem 293)
TOTAL_LENDARIA = 530
TOTAL_ESPECIAL = {"heptarion": 560, "invictor": 545, "grimorix": 585}

# ajuste por classe (multiplica o perfil antes de normalizar)
CLASSE = {
    "lutador": {"hp": 0.95, "atk": 1.22, "def": 0.78, "vel": 1.12},
    "dragao": {"hp": 1.04, "atk": 1.06, "def": 1.0, "vel": 0.98},
    "inseto": {"hp": 0.92, "atk": 1.0, "def": 1.0, "vel": 1.1},
}
ESPECIAL = {"invictor": {"hp": 0.9, "atk": 1.45, "def": 0.85, "vel": 1.05}}

# 2º golpe inicial (neutro) de cada classe/elemento
NEUTRO_INICIAL = {"lutador": "esmagar", "dragao": "mordida", "vento": "rasante", "pedra": "esmagar",
                  "pantano": "mordida"}
# golpe M1 de cada elemento (o golpe "da casa" que a espécie já nasce sabendo)
M1 = {"fogo": "chama_viva", "agua": "jato_marinho", "floresta": "feixe_esporos", "pedra": "feixe_quartzo",
      "vento": "corrente_ofuscante", "neve": "sopro_gelido", "pantano": "lama_toxica"}
# golpe corpo a corpo rápido (B1) de cada elemento: o primeiro golpe dos lutadores
B1 = {"fogo": "faisca_ligeira", "agua": "gota_veloz", "floresta": "folha_ligeira", "pedra": "seixo_rapido",
      "vento": "brisa_cortante", "neve": "floco_veloz", "pantano": "lodo_ligeiro"}

# peso (kg) e altura (m) de referência por estágio; a classe multiplica
PESO = {1: (8.0, 0.5), 2: (30.0, 1.0), 3: (90.0, 1.7)}
TAMANHO_CLASSE = {"dragao": (2.2, 1.3), "lutador": (1.3, 1.1), "inseto": (0.05, 0.25)}


def perfil_inicial(esp):
    """Proporção HP/ATK/DEF/VEL do inicial de cada elemento."""
    reinos = json.load(io.open(os.path.join(DADOS, "reinos.json"), encoding="utf-8"))["reinos"]
    p = {}
    for el, r in reinos.items():
        e = esp[r["inicial"]]
        tot = float(sum(e[s] for s in STATS))
        p[el] = {s: e[s] / tot for s in STATS}
    p["neutro"] = {"hp": 0.27, "atk": 0.25, "def": 0.24, "vel": 0.24}
    return p


def variacao(eid, stat):
    """Variação fixa de -4% a +4% por espécie e atributo (a mesma a cada execução)."""
    h = int(hashlib.md5(("%s/%s" % (eid, stat)).encode("utf-8")).hexdigest()[:6], 16)
    return 0.96 + (h % 81) / 1000.0


def total_de(eid, f):
    if eid in TOTAL_ESPECIAL:
        return TOTAL_ESPECIAL[eid]
    if f["raridade"] == "lendaria":
        return TOTAL_LENDARIA
    formas = len(f["linha"])
    if formas == 1:
        return TOTAL_SOZINHO
    tab = TOTAL_DRAGAO if f.get("classe") == "dragao" else TOTAL_FAUNA
    return tab[(formas, f["estagio"])]


def status(eid, f, perfis):
    els = f["elementos"]
    base = dict(perfis[els[0]])
    if len(els) > 1:
        base = {s: base[s] * 0.75 + perfis[els[1]][s] * 0.25 for s in STATS}
    aj = ESPECIAL.get(eid) or CLASSE.get(f.get("classe", ""), {})
    bruto = {s: base[s] * aj.get(s, 1.0) * variacao(eid, s) for s in STATS}
    soma = sum(bruto.values())
    alvo = total_de(eid, f)
    st = {s: int(round(bruto[s] / soma * alvo)) for s in STATS}
    st["hp"] += alvo - sum(st.values())  # fecha a soma exata no HP
    return st


def _exclusivos_lendarios():
    """Golpe exclusivo de cada lendária (docs/briefings/golpes-lendarios.json) e a Página Final do Grimórix."""
    arq = os.path.join(RAIZ, "docs", "briefings", "golpes-lendarios.json")
    r = {g["dono"]: gid for gid, g in json.load(io.open(arq, encoding="utf-8"))["golpes"].items()}
    r["grimorix"] = "pagina_final"
    return r


EXCLUSIVO_LENDARIO = _exclusivos_lendarios()


def golpes_iniciais(f):
    els = [e for e in f["elementos"] if e != "neutro"]
    classe = f.get("classe", "")
    if not els:  # só neutro (Heptárion)
        return ["investida", "mordida"]
    el = els[0]
    primeiro = B1[el] if classe == "lutador" else M1[el]
    segundo = NEUTRO_INICIAL.get(classe) or NEUTRO_INICIAL.get(el, "investida")
    return [primeiro, segundo]


def tamanho(eid, f):
    est = 3 if f["raridade"] in ("lendaria", "mitica", "suprema") else f["estagio"]
    if len(f["linha"]) == 2 and f["estagio"] == 2:
        est = 3
    peso, alt = PESO[est]
    mp, ma = TAMANHO_CLASSE.get(f.get("classe", ""), (1.0, 1.0))
    if f["raridade"] in ("lendaria", "mitica", "suprema"):
        mp, ma = mp * 2.5, ma * 1.4
    v = variacao(eid, "tamanho")
    return round(peso * mp * v * v, 1), round(alt * ma * v, 2)


def main():
    caminho = os.path.join(DADOS, "especies.json")
    dados = json.load(io.open(caminho, encoding="utf-8"))
    esp = dados["especies"]
    fichas = {}
    for arq in FICHAS:
        fichas.update(json.load(io.open(arq, encoding="utf-8"))["especies"])
    perfis = perfil_inicial(esp)
    novas = 0
    for eid, f in fichas.items():
        st = status(eid, f, perfis)
        peso, alt = tamanho(eid, f)
        e = {"nome": f["nome"], "elementos": f["elementos"], "raridade": f["raridade"]}
        e.update(st)
        e["golpes"] = golpes_iniciais(f)
        if eid in EXCLUSIVO_LENDARIO:  # a lendária já vem com o golpe só dela (H3)
            e["golpes"] = [e["golpes"][0], EXCLUSIVO_LENDARIO[eid]]
        if f.get("evolui_para"):
            prox = f["evolui_para"]
            formas = len(f["linha"])
            nivel = 24 if formas == 2 else (16 if f["estagio"] == 1 else 32)
            frag = 50 if formas == 2 else (25 if f["estagio"] == 1 else 75)
            el = next((x for x in f["elementos"] if x != "neutro"), "fogo")
            e["evolucao"] = {"para": prox, "nivel": nivel, "pedra": el, "fragmentos": frag}
        e["peso_kg"] = peso
        e["altura_m"] = alt
        if f.get("classe"):
            e["classe"] = f["classe"]
        if f.get("sexo"):
            e["sexo"] = f["sexo"]  # so_macho ou unico; sem o campo, o sexo é sorteado (H2)
        if f["raridade"] in ("lendaria", "mitica", "suprema"):
            e["sexo"] = "unico"  # decisão do dono: dragões, lendárias e o supremo têm versão única
        e["descricao"] = f["descricao"]
        if f.get("inspiracao") and f["inspiracao"] != "imaginária":
            e["inspiracao"] = f["inspiracao"]
        if f.get("nivel_minimo_jogador"):
            e["nivel_minimo_jogador"] = f["nivel_minimo_jogador"]
        if f["raridade"] == "suprema":
            # único por save, só ganho vencendo Ozne; não aparece na natureza, não troca, não gera filhote
            e.update({"unico_por_save": True, "na_natureza": False, "troca": False, "filhote": False})
        if eid not in esp:
            novas += 1
        esp[eid] = e
    dados["_comentario"] = ("Criaturas. As 7 iniciais têm 2 evoluções (nível 16 e 32, pedra do elemento + "
                            "fragmentos); linhas de 2 formas evoluem no nível 24. Espécies sem 'evolucao' não "
                            "evoluem. As da Fase H vêm de ferramentas/cadastrar_especies.py (fichas em docs/arte). "
                            "classe: dragao, lutador ou inseto; sexo: so_macho ou unico (sem o campo, sorteado).")
    io.open(caminho, "w", encoding="utf-8", newline="\n").write(json.dumps(dados, ensure_ascii=False, indent=2) + "\n")
    print("ok: %d espécies (%d novas, %d das fichas)" % (len(esp), novas, len(fichas)))


if __name__ == "__main__":
    main()
