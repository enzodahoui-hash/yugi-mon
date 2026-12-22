"""Mobilia as salas com as peças do tema delas (chamado por gerar_interiores.py; não roda sozinho).

Cada sala já sai do gerador com os móveis que têm função. Este passo enche o que sobrou de chão vazio, sempre
encostado nas paredes, com regras que não deixam nada atrapalhar o jogo:
- nenhuma pessoa, porta, ação ou rota de passeio perde o espaço em volta;
- todo chão que dava para alcançar a pé continua alcançável;
- o corredor da entrada e o miolo das arenas ficam livres.
O sorteio usa o id da sala como semente: gerar de novo dá sempre o mesmo resultado.
"""
import os
import random
import zlib

from PIL import Image

import gerar_interiores as G

TEMA = {
    "fogo": ["fonte_lava", "bigorna", "estatua_dragao", "cesto_cristais", "cadeira_vermelha", "candelabro"],
    "agua": ["barril_chuva", "jarro", "ancora", "poltrona_concha", "estante_barco", "aquario"],
    "floresta": ["arco_cipo", "cesta_frutas", "casa_passaro", "estatua_coruja", "tronco_assento", "muda_vaso"],
    "neve": ["estatua_coruja", "treno", "bau_gelo", "poltrona_pele", "boneco_neve", "estante_gelo"],
    "pantano": ["caldeirao_verde", "cesta_cogumelos", "jarro_enguias", "banco_barco", "cadeira_raiz", "estatua_sapo"],
    "vento": ["harpa_vento", "sino_vento", "pipa", "gaiola", "cata_vento", "lanterna_papel", "leque_pena", "almofada_nuvem"],
    "pedra": ["bau_gemas", "suporte_picaretas", "vagonete", "cristal_ambar", "tabua_runas", "mesa_pedra"],
}
# peças próprias de cada tipo de sala (sem o prefixo obj_int_)
TIPO = {
    "sala": ["escola_1_estante_baixa"], "biblioteca": ["arcana_escada", "escola_1_quadro", "escola_1_cadeira"],
    "laboratorio": ["escola_1_quadro", "alquimista_jarro_olho", "creche_estante_frascos"],
    "gabinete": ["escola_1_cadeira", "moveis_estante_trofeus", "observatorio_bussola_cristal"],
    "dormitorio": ["escola_1_estante_baixa", "moveis_poltrona", "taverna_alaude"],
    "saguao": ["escola_3_poste_lampiao", "escola_1_estante_baixa", "escola_3_poste_lampiao"],
    "patio": ["escola_3_poste_lampiao", "escola_3_poste_lampiao"],
    "ginasio": ["cartas_trofeu_carta", "moveis_estante_trofeus"],
    "mercado": ["mercado_vitrine", "mercado_cofre", "mercado_placa_suspensa", "floresta_cesta_frutas", "agua_barril_chuva"],
    "ferreiro": ["ferreiro_carrinho_forja", "ferreiro_bau_lingotes", "fogo_bigorna", "pedra_suporte_picaretas"],
    "alquimista": ["alquimista_jarro_olho", "creche_estante_frascos", "pantano_caldeirao_verde", "pantano_cesta_cogumelos"],
    "cartas": ["cartas_embaralhador", "cartas_trofeu_carta", "taverna_banquinho", "moveis_poltrona"],
    "moveis": ["moveis_poltrona", "moveis_estante_trofeus", "vento_harpa_vento", "vento_almofada_nuvem"],
    "joalheria": ["joalheria_balanca", "joalheria_almofada_gema", "joalheria_bau_pedras", "pedra_bau_gemas"],
    "cura": ["cura_pia_bencao", "cura_estante_bandagens", "cura_vaso_penas"],
    "creche": ["creche_estante_frascos", "floresta_cesta_frutas", "vento_almofada_nuvem", "moveis_poltrona"],
    "museu": ["museu_cordao", "museu_cordao", "torre_ozne_pedestal_livro_selado", "cartas_trofeu_carta", "joalheria_almofada_gema"],
    "observatorio": ["observatorio_mesa_astrolabio", "observatorio_bussola_cristal", "observatorio_banqueta", "vento_cata_vento"],
    "taverna": ["taverna_alaude", "taverna_banquinho", "mercado_placa_suspensa", "taverna_banquinho", "agua_barril_chuva"],
    "guilda": ["moveis_estante_trofeus", "cartas_trofeu_carta", "taverna_banquinho", "escola_3_poste_lampiao", "taverna_caixote_suprimentos"],
    "academia": ["escola_1_quadro", "escola_1_estante_baixa", "observatorio_mesa_astrolabio", "escola_3_poste_lampiao", "escola_1_estante_baixa"],
    "biblioteca_ozne": ["arcana_escada", "observatorio_bussola_cristal", "torre_ozne_pedestal_livro_selado", "moveis_poltrona"],
    "covil": ["eclipse_poste_correntes", "eclipse_suporte_cajados", "eclipse_poste_correntes", "eclipse_suporte_cajados"],
    "torre": ["torre_ozne_estrela_cristal", "torre_ozne_pedestal_livro_selado", "torre_ozne_suporte_cetro", "arcana_escada"],
    "morada": [],  # montada por MORADA_EXTRA: três plantas de casa, e a peça do reino entra logo depois da cama
}
MORADA_EXTRA = [["casa_cama_simples", "casa_bau_madeira", "casa_lareira_pequena", "casa_mesa_redonda"],
                ["casa_cama_simples", "casa_fogao", "casa_barril_agua", "casa_vasos_flores"],
                ["casa_cama_simples", "casa_prateleira_potes", "casa_poltrona", "casa_guarda_roupa"]]
# móveis pintados na própria casca, que a grade não conhece: (x0, y0, x1, y1)
PINTADO = {"int_taverna": [(1, 5, 4, 13), (19, 5, 24, 6)]}
LUZ = {"fogo_fonte_lava": "#ffb060", "fogo_candelabro": "#ffc070", "escola_3_poste_lampiao": "#ffd890", "vento_lanterna_papel": "#ffe8b8",
       "torre_ozne_estrela_cristal": "#bfe8ff", "ferreiro_carrinho_forja": "#ffb060", "pantano_caldeirao_verde": "#b8ff8a",
       "casa_lareira_pequena": "#ffb060", "pedra_cristal_ambar": "#ffd890"}
NO_FUNDO = {"casa_cama_simples", "casa_lareira_pequena", "casa_fogao", "casa_guarda_roupa", "casa_prateleira_potes", "escola_1_quadro",
            "escola_1_estante_baixa", "moveis_estante_trofeus", "cura_estante_bandagens", "creche_estante_frascos", "arcana_escada"}
QUANTOS_TEMA = {"sala": 3, "biblioteca": 2, "laboratorio": 2, "gabinete": 2, "dormitorio": 2, "saguao": 4, "patio": 4, "ginasio": 4}


def tipo_de(s):
    partes = s.id.split("_")[1:]
    if partes[0] == "escola":
        return partes[2]
    if partes[0] == "biblioteca":
        return "biblioteca_ozne"
    return partes[0]


def _alcance(s):
    vistos, fila = set(s.saida), list(s.saida)
    while fila:
        x, y = fila.pop()
        for c in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if c not in vistos and 0 <= c[0] < s.w and 0 <= c[1] < s.h and s.g[c[1]][c[0]] in ".E":
                vistos.add(c)
                fila.append(c)
    return vistos


def _cel(chave):
    return tuple(int(v) for v in chave.split(","))


def _reservadas(s, tipo):
    """Casas de chão que precisam ficar livres."""
    r = set()
    for y in range(s.h):
        for x in range(s.w):
            if s.g[y][x] == "N":
                r |= {(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)}
            elif s.g[y][x] == "E":
                r |= {(x + i, y + j) for i in (-2, -1, 0, 1, 2) for j in (-2, -1, 0, 1, 2)}
    for k in s.acoes:
        x, y = _cel(k)
        r |= {(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)}
    for p in s.passeios:
        pts = p["pontos"]
        for a, b in zip(pts, pts[1:] + pts[:1]):
            r |= {(x, y) for x in range(min(a[0], b[0]), max(a[0], b[0]) + 1) for y in range(min(a[1], b[1]), max(a[1], b[1]) + 1)}
    for x0, y0, x1, y1 in PINTADO.get(s.casca, []):
        r |= {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
    meio = s.w // 2
    folga = 1 if s.w < 20 else 2
    r |= {(x, y) for x in range(meio - folga, meio + folga) for y in range(s.h)}
    if s.w >= 40:  # salões, arenas e pátios: só a faixa perto das paredes
        r |= {(x, y) for x in range(7, s.w - 7) for y in range(8, s.h)}
    return r


def _cobertas(s):
    """Casas que ficam atrás dos móveis altos já postos: quem ficar ali some."""
    c = set()
    for m in s.moveis:
        if m.get("chao"):
            continue
        h = _tamanho(m["s"].replace("obj_int_", "", 1))[1] if m["s"].startswith("obj_int_") else 24
        c |= {(m["x"] + i, m["y"] - k) for i in range(m["w"]) for k in range(1, max(1, (h - 4) // 16) + 1)}
    return c


def _tamanho(nome):
    return Image.open(os.path.join(G.ARTE_MAPA, "obj_int_%s.png" % nome)).size


def _vagas(s, reservadas, larg, alt, rng):
    """Posições possíveis, das melhores (encostadas na parede de trás) para as piores."""
    linhas = max(1, (alt - 4) // 16)  # quantas casas o móvel cobre para cima
    reservadas = reservadas | _cobertas(s)
    boas = []
    for y in range(1, s.h - 1):
        for x in range(1, s.w - larg):
            cels = [(x + i, y) for i in range(larg)]
            if any(c in reservadas or s.g[c[1]][c[0]] != "." for c in cels):
                continue
            if any(s.g[y + 1][cx] in "mN" for cx, _ in cels):
                continue
            if any(s.g[y - k][cx] in "mNE" for cx, _ in cels for k in range(1, linhas + 1) if y - k >= 0):
                continue
            if s.g[y][x - 1] in "mN" or s.g[y][x + larg] in "mN":  # um passo entre um móvel e outro
                continue
            fundo = all(s.g[y - 1][cx] == "#" for cx, _ in cels)
            lado = s.g[y][x - 1] == "#" or s.g[y][x + larg] == "#"
            if fundo or lado:
                boas.append((0 if fundo else 1, rng.random(), x, y))
    boas.sort()
    return [(x, y) for _, _, x, y in boas]


def mobiliar(s):
    tipo = tipo_de(s)
    if tipo not in TIPO:
        return 0
    rng = random.Random(zlib.crc32(s.id.encode()))
    ja = {m["s"] for m in s.moveis}
    do_tema = ["%s_%s" % (s.tema, n) for n in TEMA.get(s.tema, [])]
    rng.shuffle(do_tema)
    lista = list(TIPO[tipo])
    if tipo == "morada":
        planta = MORADA_EXTRA[int(s.id[-1]) % 3]
        resto = planta[1:]
        rng.shuffle(resto)  # casas da mesma planta não ficam iguais entre os reinos
        lista = planta[:1] + do_tema[:1] + resto[:1] + do_tema[1:2] + resto[1:]
    else:
        lista += [n for n in do_tema if "obj_int_" + n not in ja][:QUANTOS_TEMA.get(tipo, 0)]
    reservadas, postos = _reservadas(s, tipo), 0
    antes = _alcance(s)
    for nome in lista:
        w, h = _tamanho(nome)
        larg = max(1, min(3, int(round(w / 16.0))))
        vagas = _vagas(s, reservadas, larg, h, rng)
        if postos % 2 == 1 and nome not in NO_FUNDO:  # um no fundo, um na lateral: não vira uma fila só
            vagas.sort(key=lambda c: s.g[c[1] - 1][c[0]] == "#")
        for x, y in vagas:
            cels = {(x + i, y) for i in range(larg)}
            for cx, cy in cels:
                s.g[cy][cx] = "m"
            ok = _alcance(s) == antes - cels
            for cx, cy in cels:
                s.g[cy][cx] = "."
            if ok:
                s.movel("obj_int_" + nome, x, y, luz=LUZ.get(nome))
                antes -= cels
                postos += 1
                break
    return postos


def mobiliar_todas(salas):
    total = {}
    for s in salas:
        n = mobiliar(s)
        total.setdefault(tipo_de(s), []).append(n)
    print("mobília:", ", ".join("%s %d a %d" % (k, min(v), max(v)) for k, v in sorted(total.items()) if max(v)))
