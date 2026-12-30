#!/usr/bin/env python3
"""Escolhe onde ficam as Torres (ginásios de rua) de cada reino e grava em jogo/data/torres.json.

Uma torre por região (capital e campos), sempre perto do caminho, num espaço aberto: a base ocupa 3 casas lado a lado
e sobra passagem em volta, então ela nunca fecha a rua. Foge de portas, moradores, grama alta, árvores que cobririam a
torre, Pregoeiro, pistas da Crônica e da Festa. Rode de novo se os mapas mudarem.
Uso: python ferramentas/posicionar_torres.py
"""
import json
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(RAIZ, "jogo", "data")
fonte = open(os.path.join(RAIZ, "jogo", "scripts", "core", "mapa.gd"), encoding="utf-8").read()
BLOQUEIA = re.search(r'const BLOQUEIA := "(.+)"', fonte).group(1)
ALTAS = "TPYRQHCMGZJVIE13U"
REINOS = ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_pedra", "reino_vento", "reino_neve", "reino_pantano"]
ERMO = "ermo_umbra"  # não é reino: as torres dele só aceitam lendárias (pedido do dono em 30/12)


def ler(nome):
    return json.load(open(os.path.join(D, nome), encoding="utf-8"))


def pares(o, achados):
    """Toda coordenada [x, y] ou "x,y" guardada em qualquer lugar do JSON (pistas, pessoas, passeios)."""
    if isinstance(o, dict):
        for k, v in o.items():
            if re.fullmatch(r"\d+,\d+", str(k)):
                achados.append(tuple(map(int, k.split(","))))
            pares(v, achados)
    elif isinstance(o, list):
        if len(o) == 2 and all(isinstance(v, (int, float)) for v in o):
            achados.append((int(o[0]), int(o[1])))
        for v in o:
            pares(v, achados)
    elif isinstance(o, str) and re.fullmatch(r"\d+,\d+", o):
        achados.append(tuple(map(int, o.split(","))))
    return achados


def da_cronica(o, mid):
    """Coordenadas da Crônica que ficam neste mapa: as dos blocos que citam o mapa."""
    r = []
    if isinstance(o, dict):
        if o.get("mapa") == mid:
            return pares(o, [])
        for v in o.values():
            r += da_cronica(v, mid)
    elif isinstance(o, list):
        for v in o:
            r += da_cronica(v, mid)
    return r


def arvore_da_festa(o, mid):
    """[x, y, larg, alt] da árvore (e das pessoas ao lado dela) nas festas com data."""
    r = []
    if isinstance(o, dict):
        if isinstance(o.get("praca"), dict) and mid in o["praca"]:
            r.append(o["praca"][mid])
        for v in o.values():
            r += arvore_da_festa(v, mid)
    elif isinstance(o, list):
        for v in o:
            r += arvore_da_festa(v, mid)
    return r


def regioes(mapa_id, zonas):
    """[(nome, retângulo, ponto preferido)]"""
    r = []
    if mapa_id == "reino_inicial":
        preferidos = {"Cidade de Ozne": (50, 52), "Rota do Norte": (50, 26), "Floresta Sussurrante": (20, 32), "Lago Espelhado": (76, 24), "Campo das Flores": (24, 60)}
        for z in zonas:
            if z["nome"] in preferidos:
                r.append((z["nome"], z["ret"], preferidos[z["nome"]]))
        return r
    if mapa_id == ERMO:
        preferidos = {"Campo dos Ossos": (18, 30), "Costa do Farol": (53, 23), "Bosque Torto": (26, 41)}
        return [(z["nome"], z["ret"], preferidos[z["nome"]]) for z in zonas if z["nome"] in preferidos]
    capital = zonas[1]
    r.append((capital["nome"], capital["ret"], (35, 38)))
    for z in zonas[3:]:
        x0, y0, x1, y1 = z["ret"]
        r.append((z["nome"], z["ret"], ((x0 + x1) / 2, (y0 + y1) / 2)))
    return r


def main():
    semana = ler("semana.json")["pregoeiro"]
    cronica = ler("cronica.json")
    eventos = ler("eventos.json")
    saida = {"_comentario": "Gerado por ferramentas/posicionar_torres.py: não edite à mão. x, y = casa do meio da base (a torre ocupa x-1 a x+1).", "torres": {}}
    for mid in REINOS + [ERMO]:
        m = ler("mapas/%s.json" % mid)
        g, larg, alt = m["grade"], m["largura"], m["altura"]
        proibe = set(da_cronica(cronica, mid)) | set(pares([m.get("npcs", {}), m.get("portas", {}), m.get("passeios", []), m.get("placas", {}), m.get("chegada", [])], []))
        if mid in semana:
            proibe.add(tuple(semana[mid]))
        festa = arvore_da_festa(eventos, mid)
        bloq = BLOQUEIA + m.get("bloqueia", "")
        t = lambda x, y: g[y][x] if 0 <= x < larg and 0 <= y < alt else "#"
        lista, feitas = [], []
        # só casas aonde o mago chega a pé desde a entrada do reino
        inicio = tuple(m["chegada"])
        anda, fila = {inicio}, [inicio]
        while fila:
            x, y = fila.pop()
            for v in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if v not in anda and t(*v) not in bloq:
                    anda.add(v)
                    fila.append(v)
        for nome, (x0, y0, x1, y1), (px, py) in regioes(mid, m["zonas"]):
            melhor = None
            for y in range(max(5, y0), min(alt - 3, y1 + 1)):
                for x in range(max(3, x0), min(larg - 3, x1 + 1)):
                    # a base e um anel livre em volta
                    if any((x + i, y + j) not in anda for i in range(-2, 3) for j in range(-1, 2)) or any(t(x + i, y) == '"' for i in (-1, 0, 1)):
                        continue
                    if any(t(x + i, y) in "=_" for i in (-1, 0, 1)):
                        continue  # em cima da rua, não
                    if any(abs(a - x) <= 3 and -1 <= b - y <= 2 or abs(a - x) <= 2 and -3 <= b - y <= 0 for a, b in proibe):
                        continue
                    if any(fx - 4 <= x <= fx + fl + 3 and fy - 3 <= y <= fy + fa + 3 for fx, fy, fl, fa in festa):
                        continue  # a árvore da festa é alta e larga
                    if any(abs(a - x) + abs(b - y) < 14 for a, b in feitas):
                        continue
                    if any(t(x + i, y + j) in ("HD@x24zuX" if mid == ERMO else "HD@") for i in range(-5, 6) for j in range(-5, 6)):
                        continue
                    rua = min([abs(i) + abs(j) for i in range(-6, 7) for j in range(-6, 7) if t(x + i, y + j) in "=:"], default=9)
                    # atrás dela, prédio ou árvore atrapalha a leitura; na frente, árvore tampa a base
                    atras = sum(t(x + i, y - j) in ALTAS for i in range(-2, 3) for j in range(1, 5))
                    frente = sum(t(x + i, y + j) in ALTAS for i in range(-2, 3) for j in range(1, 5))
                    if frente > 8:
                        continue  # base escondida atrás das árvores
                    nota = rua * 2.5 + atras * 1.5 + frente * 6 + max(0, 5 - min(x, larg - 1 - x, alt - 1 - y)) * 2 + 0.35 * (abs(x - px) + abs(y - py))
                    if melhor is None or nota < melhor[0]:
                        melhor = (nota, x, y, rua, atras, frente)
            if melhor is None:
                print("  sem lugar:", mid, nome)
                continue
            _, x, y, rua, atras, frente = melhor
            feitas.append((x, y))
            lista.append({"id": "%s_%d" % (mid.replace("reino_", "").replace("_umbra", ""), len(lista) + 1), "nome": nome, "x": x, "y": y})
            if mid == ERMO:
                lista[-1]["so_lendarias"] = True
            print("%-15s %-28s %3d,%-3d rua %d atrás %d frente %d" % (mid, nome, x, y, rua, atras, frente))
        saida["torres"][mid] = lista
    with open(os.path.join(D, "torres.json"), "w", encoding="utf-8") as f:
        json.dump(saida, f, ensure_ascii=False, indent=1)


main()
