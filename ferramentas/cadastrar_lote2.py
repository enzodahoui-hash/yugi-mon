"""Cadastra em jogo/data/especies.json as 65 espécies do lote 2 (tipo Elétrico, trio de felinos e linhas comuns).

Rode:  python ferramentas/cadastrar_lote2.py   (depois: python ferramentas/gerar_golpes.py e misticos mapas)

Lê docs/arte/especies-lote2.json (gerado por gerar_especies_lote2.py). Só ACRESCENTA ou atualiza estas
espécies; as outras não mudam. Usa as mesmas regras de soma e perfil de ferramentas/cadastrar_especies.py:
  - Elétrico: perfil rápido e de ataque, DEF baixa;
  - felinos errantes: lendárias, aparecem em qualquer reino a partir do nível 40 do mago (Campanha.sortear_encontro);
  - evolução: linhas de 3 formas no nível 16 e 32, linhas de 2 formas no nível 24 (só fragmentos).
O poder final (PM) é calibrado no jogo por Dados._calibrar_poder.
"""
import io
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cadastrar_especies as cad  # noqa: E402

RAIZ = cad.RAIZ
FICHAS = os.path.join(RAIZ, "docs", "arte", "especies-lote2.json")
PERFIL_EXTRA = {
    "eletrico": {"hp": 0.23, "atk": 0.29, "def": 0.19, "vel": 0.29},
    "metal": {"hp": 0.27, "atk": 0.25, "def": 0.32, "vel": 0.16},
}
M1_EXTRA = {"eletrico": "arco_voltaico"}
FELINO_PERFIL = {"tigrovolt": {"hp": 1.0, "atk": 0.9, "def": 0.95, "vel": 1.0},  # ATK abaixo do Invictor
                 "solionte": {"hp": 1.05, "atk": 1.15, "def": 0.95, "vel": 0.95},
                 "nevoanter": {"hp": 0.9, "atk": 1.05, "def": 0.9, "vel": 1.2}}
ANIM = {"voa": ("arara", "carcara", "urubu", "colibri", "morcego", "coruja"),
        "nada": ("enguia", "peixe", "golfinho", "tartaruga", "boto", "arraia"),
        "pesado": ("rinoceronte", "pangolim", "tartaruga-gigante")}


def anim_de(f):
    insp = (f.get("inspiracao") or "").lower()
    for a, chaves in ANIM.items():
        if any(c in insp for c in chaves):
            return a
    return "anda"


def main():
    fichas = json.load(io.open(FICHAS, encoding="utf-8"))["especies"]
    caminho = os.path.join(cad.DADOS, "especies.json")
    dados = json.load(io.open(caminho, encoding="utf-8"))
    esp = dados["especies"]
    perfis = cad.perfil_inicial(esp)
    perfis.update(PERFIL_EXTRA)
    cad.M1.update(M1_EXTRA)
    novas = 0
    for eid, f in fichas.items():
        if eid in FELINO_PERFIL:
            cad.ESPECIAL[eid] = FELINO_PERFIL[eid]
        st = cad.status(eid, f, perfis)
        peso, alt = cad.tamanho(eid, f)
        e = {"nome": f["nome"], "elementos": list(f["elementos"]), "raridade": f["raridade"]}
        e.update(st)
        e["golpes"] = cad.golpes_iniciais(f)
        if f["elementos"][0] == "eletrico":
            e["golpes"] = ["faisca_rapida", "investida"]
        if f.get("evolui_para"):
            formas = len(f["linha"])
            nivel = 24 if formas == 2 else (16 if f["estagio"] == 1 else 32)
            frag = 50 if formas == 2 else (25 if f["estagio"] == 1 else 75)
            el = next((x for x in f["elementos"] if x != "neutro"), "fogo")
            e["evolucao"] = {"para": f["evolui_para"], "nivel": nivel, "pedra": el, "fragmentos": frag}
        e["peso_kg"] = peso
        e["altura_m"] = alt
        if f.get("classe"):
            e["classe"] = f["classe"]
        if f["raridade"] == "lendaria":
            e["sexo"] = "unico"
            e["nivel_minimo_jogador"] = int(f.get("nivel_minimo_jogador", 40))
        if f.get("errante"):
            e["errante"] = True
            e["familia"] = f.get("familia", "")
            exclusivo = {"tigrovolt": "garra_relampago", "solionte": "rugido_solar", "nevoanter": "bote_da_nevoa"}[eid]
            e["golpes"] = [e["golpes"][0], exclusivo]
        e["descricao"] = f["descricao"]
        if f.get("inspiracao"):
            e["inspiracao"] = f["inspiracao"]
        e["anim"] = anim_de(f)
        if eid not in esp:
            novas += 1
        esp[eid] = e
    io.open(caminho, "w", encoding="utf-8", newline="\n").write(json.dumps(dados, ensure_ascii=False, indent=2) + "\n")
    print("ok: %d espécies do lote 2 (%d novas, %d no total)" % (len(fichas), novas, len(esp)))


if __name__ == "__main__":
    main()
