"""Cadastra em jogo/data/especies.json as 24 espécies das fichas do tipo Metal (Fase L3 e L5).

Rode:  python ferramentas/cadastrar_metal.py   (depois: python ferramentas/gerar_golpes.py)

Lê docs/arte/metal-novos.json (10 linhas de autômatos com 1 evolução, 3 lendárias de Metal e a Teiarca).
Só ACRESCENTA ou atualiza estas 24 espécies; as outras não mudam. Regras do briefing
(docs/briefings/variedade-metal-rastreio.md):
  - soma HP+ATK+DEF+VEL: 1ª forma ~280 (Orbitom, rara: ~300); forma final rara ~410; épicas ~425; lendárias ~530;
  - DEF alta e VEL baixa (autômatos); o 2º elemento puxa um pouco o perfil;
  - evolução por nível (20 a 28) e Pedra de Engrenagem (item pedra_engrenagem), 50 fragmentos;
  - sexo único; lendárias só no nível 50+ do mago; a Teiarca é inseto (a única lendária inseto).
"""
import hashlib
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DADOS = os.path.join(RAIZ, "jogo", "data")
FICHAS = os.path.join(RAIZ, "docs", "arte", "metal-novos.json")
STATS = ("hp", "atk", "def", "vel")

PERFIL_METAL = {"hp": 0.27, "atk": 0.25, "def": 0.32, "vel": 0.16}
PUXA = {  # o 2º elemento empurra o perfil
    "fogo": {"atk": 0.03, "def": -0.02, "vel": -0.01}, "agua": {"hp": 0.03, "def": -0.02, "vel": -0.01},
    "floresta": {"hp": 0.02, "vel": 0.01, "def": -0.03}, "vento": {"vel": 0.05, "def": -0.04, "hp": -0.01},
    "neve": {"def": 0.02, "hp": 0.01, "vel": -0.03}, "pantano": {"hp": 0.03, "atk": 0.01, "vel": -0.04},
    "pedra": {"def": 0.03, "atk": 0.01, "vel": -0.04}, "neutro": {"atk": 0.02, "vel": 0.02, "def": -0.04},
}
TOTAL = {"latinho": 278, "zumbolt": 282, "elmito": 280, "caldeirim": 280, "escafim": 280, "helicim": 278,
         "patinox": 280, "ferrugim": 282, "brocalim": 281, "orbitom": 300,
         "armadurao": 425, "arcatron": 425}
TOTAL_FINAL_RARA = 410
TOTAL_LENDARIA = 530
LENDARIA_PERFIL = {
    "forjarca": {"hp": 0.26, "atk": 0.30, "def": 0.28, "vel": 0.16},  # ATK abaixo do Invictor (o maior do jogo)
    "espelhion": {"hp": 0.23, "atk": 0.26, "def": 0.24, "vel": 0.27},
    "grilhorn": {"hp": 0.29, "atk": 0.23, "def": 0.33, "vel": 0.15},
    "teiarca": {"hp": 0.24, "atk": 0.29, "def": 0.2, "vel": 0.27},
}
NIVEL_EVOLUCAO = {"latinho": 20, "zumbolt": 22, "elmito": 28, "caldeirim": 24, "escafim": 24, "helicim": 22,
                  "patinox": 26, "ferrugim": 26, "brocalim": 24, "orbitom": 28}
GOLPE_EXCLUSIVO = {"forjarca": "martelo_primordial", "espelhion": "reflexo_absoluto", "grilhorn": "prisao_ferro",
                   "teiarca": "teia_peconhenta"}
ANIM = {"helicim": "voa", "girocondor": "voa", "espelhion": "voa", "orbitom": "inquieto", "zumbolt": "voa",
        "besouraco": "pesado", "escafim": "nada", "escafandrao": "nada", "armadurao": "pesado",
        "glaciatanque": "pesado", "caracolosso": "pesado", "locomotouro": "pesado", "forjarca": "pesado",
        "grilhorn": "pesado", "arcatron": "inquieto", "teiarca": "anda"}
# descrições ajustadas ao desenho final das artes (briefing L3)
DESCRICAO = {
    "orbitom": "Um robozinho curioso com uma esfera de runas que flutua sempre ao seu lado. Evolui para Arcatron.",
    "ferrugim": "Robozinho de lata que carrega um caracol nas costas e anda devagar para não derrubá-lo. Evolui para Caracolosso.",
    "escafim": "Mini-submarino com hélice no rabo; espia o fundo dos lagos por uma escotilha. Evolui para Escafandrão.",
    "caldeirim": "Robozinho com uma fornalha acesa na barriga; quanto mais carvão, mais rápido anda. Evolui para Locomotouro.",
}
PESO = {1: (25.0, 0.6), 2: (140.0, 1.5)}


def variacao(k):
    h = hashlib.md5(k.encode()).digest()
    return [(b / 255.0 - 0.5) * 0.04 for b in h[:4]]


def stats(k, f):
    els = f["elementos"]
    if f["raridade"] == "lendaria":
        perfil = dict(LENDARIA_PERFIL[k])
        total = TOTAL_LENDARIA
    else:
        perfil = dict(PERFIL_METAL)
        if len(els) > 1:
            for s, v in PUXA.get(els[1], {}).items():
                perfil[s] += v
        total = TOTAL.get(k, TOTAL_FINAL_RARA)
    var = variacao(k)
    for i, s in enumerate(STATS):
        perfil[s] = max(0.08, perfil[s] + var[i])
    soma = sum(perfil.values())
    r = {s: round(total * perfil[s] / soma) for s in STATS}
    r["hp"] += total - sum(r.values())
    return r


def main():
    fichas = json.load(io.open(FICHAS, encoding="utf-8"))["especies"]
    caminho = os.path.join(DADOS, "especies.json")
    dados = json.load(io.open(caminho, encoding="utf-8"))
    esp = dados["especies"]
    for k, f in fichas.items():
        e = {"nome": f["nome"], "elementos": list(f["elementos"]), "raridade": f["raridade"]}
        e.update(stats(k, f))
        el2 = [x for x in f["elementos"] if x not in ("metal", "neutro")]
        if k in GOLPE_EXCLUSIVO:
            casa = {"fogo": "chama_viva", "vento": "corrente_ofuscante", "pantano": "lama_toxica"}.get(el2[0] if el2 else "", "laser_runa")
            e["golpes"] = ["laser_runa" if "metal" in f["elementos"] else casa, GOLPE_EXCLUSIVO[k]]
        else:
            e["golpes"] = ["rebite", "investida"]
        if f.get("evolui_para"):
            e["evolucao"] = {"para": f["evolui_para"], "nivel": NIVEL_EVOLUCAO[k], "pedra": "engrenagem", "fragmentos": 50}
        est = int(f.get("estagio", 1))
        pk, am = PESO[min(est, 2)] if f["raridade"] != "lendaria" else (320.0, 2.6)
        var = variacao(k + "tam")
        e["peso_kg"] = round(pk * (1 + var[0] * 5), 1)
        e["altura_m"] = round(am * (1 + var[1] * 5), 2)
        e["classe"] = f.get("classe", "automato")
        e["sexo"] = "unico"
        e["descricao"] = DESCRICAO.get(k, f.get("descricao", ""))
        if f.get("inspiracao"):
            e["inspiracao"] = f["inspiracao"]
        if f["raridade"] == "lendaria":
            e["nivel_minimo_jogador"] = 50
        e["anim"] = ANIM.get(k, "anda")
        esp[k] = e
    io.open(caminho, "w", encoding="utf-8", newline="\n").write(json.dumps(dados, ensure_ascii=False, indent=2) + "\n")
    print("ok: %d espécies de Metal/Teiarca cadastradas (%d no total)" % (len(fichas), len(esp)))
    for k in fichas:
        e = esp[k]
        print("  %-13s %-22s %-9s soma %d" % (k, "/".join(e["elementos"]), e["raridade"], sum(e[s] for s in STATS)))


if __name__ == "__main__":
    main()
