#!/usr/bin/env python3
"""Gera o chão de cada reino: jogo/arte/mapa/chao_<reino>.png e grama_alta_frente_<reino>.png.

Usa os mesmos desenhos de gerar_pixelart.py (o mesmo atlas, na mesma ordem, então o
chao.json serve para todos), só trocando as paletas: grama, grama alta, caminho,
água, piso, rocha e flores de cada reino.

    python3 ferramentas/gerar_chao_reinos.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pixelart as gp  # noqa: E402

PALETAS = {
    "ermo": {  # Ermo de Umbra: cinza lilás, mato roxo, laje clara e água da cor da chama
        "GRAMA": [(62, 56, 78), (78, 71, 96), (94, 86, 113), (120, 111, 140)],
        "ALTA": [(44, 32, 66), (68, 48, 100), (98, 70, 138), (150, 116, 190)],
        "AREIA": [(70, 62, 82), (96, 87, 108), (122, 112, 134), (152, 142, 164)],
        "AGUA": [(20, 22, 48), (28, 36, 70), (40, 62, 98), (74, 142, 160), (150, 240, 220)],
        "PEDRA": [(84, 76, 102), (118, 109, 138), (146, 137, 164), (182, 174, 198)],
        "ROCHA": [(40, 34, 54), (60, 52, 78), (84, 74, 104), (116, 104, 138)],
        "FLORES": [(96, 240, 210), (190, 120, 240), (150, 90, 210), (210, 170, 255), (120, 220, 230)],
    },
    "fogo": {  # cinza vulcânica, capim seco, basalto e lava
        "GRAMA": [(86, 62, 50), (112, 80, 58), (138, 100, 66), (170, 128, 80)],
        "ALTA": [(70, 38, 30), (104, 58, 38), (140, 84, 48), (178, 118, 64)],
        "AREIA": [(52, 44, 50), (78, 68, 72), (102, 90, 90), (130, 116, 110)],
        "AGUA": [(150, 36, 18), (212, 76, 26), (244, 128, 38), (255, 200, 90), (255, 240, 180)],
        "PEDRA": [(56, 48, 54), (88, 76, 80), (116, 102, 100), (148, 132, 124)],
        "ROCHA": [(46, 38, 40), (72, 58, 56), (98, 80, 72), (128, 104, 90)],
        "FLORES": [(255, 120, 40), (255, 196, 64), (255, 84, 60), (255, 150, 90), (255, 220, 120)],
    },
    "agua": {  # areia de praia, capim marinho, pedra clara e mar turquesa
        "GRAMA": [(190, 160, 104), (214, 186, 128), (232, 208, 154), (246, 230, 190)],
        "ALTA": [(22, 96, 96), (34, 128, 120), (58, 164, 146), (120, 212, 182)],
        "AREIA": [(150, 150, 158), (182, 182, 190), (208, 208, 214), (232, 232, 238)],
        "AGUA": [(24, 112, 156), (36, 154, 186), (74, 194, 212), (160, 234, 238), (232, 252, 252)],
        "PEDRA": [(168, 164, 158), (204, 198, 188), (228, 222, 210), (246, 242, 232)],
        "ROCHA": [(110, 96, 80), (150, 130, 104), (184, 164, 128), (214, 196, 160)],
        "FLORES": [(250, 120, 120), (250, 172, 120), (240, 110, 170), (255, 200, 200), (200, 120, 230)],
    },
    "floresta": {  # verde fechado, terra escura e cogumelos
        "GRAMA": [(38, 98, 50), (54, 124, 58), (74, 148, 68), (116, 182, 94)],
        "ALTA": [(18, 66, 40), (30, 94, 50), (52, 128, 62), (100, 172, 86)],
        "AREIA": [(98, 70, 46), (126, 92, 60), (152, 116, 78), (180, 146, 102)],
        "AGUA": [(36, 86, 120), (48, 112, 150), (76, 146, 176), (140, 196, 214), (220, 240, 245)],
        "PEDRA": [(92, 96, 84), (124, 128, 112), (152, 156, 138), (186, 190, 170)],
        "ROCHA": [(78, 58, 40), (110, 82, 56), (140, 108, 72), (172, 140, 98)],
        "FLORES": [(226, 60, 60), (250, 236, 220), (250, 200, 80), (170, 120, 230), (255, 150, 190)],
    },
    "neve": {  # neve, pedra azulada e gelo
        "GRAMA": [(168, 186, 212), (200, 214, 234), (226, 236, 248), (250, 253, 255)],
        "ALTA": [(56, 86, 118), (86, 122, 156), (128, 166, 198), (196, 224, 242)],
        "AREIA": [(104, 112, 132), (134, 142, 162), (162, 170, 188), (190, 198, 214)],
        "AGUA": [(64, 116, 168), (96, 154, 200), (138, 190, 226), (200, 232, 252), (244, 252, 255)],
        "PEDRA": [(96, 104, 124), (128, 136, 156), (156, 164, 182), (190, 198, 214)],
        "ROCHA": [(70, 78, 100), (100, 110, 134), (132, 142, 166), (172, 182, 204)],
        "FLORES": [(150, 220, 255), (210, 244, 255), (120, 190, 240), (255, 255, 255), (180, 200, 255)],
    },
    "pantano": {  # verde musgo, lama, água escura e flores roxas
        "GRAMA": [(50, 70, 44), (64, 88, 50), (80, 106, 58), (110, 132, 76)],
        "ALTA": [(32, 54, 32), (54, 80, 42), (88, 112, 56), (138, 154, 82)],
        "AREIA": [(66, 52, 38), (88, 70, 50), (108, 88, 62), (132, 112, 82)],
        "AGUA": [(30, 56, 48), (42, 76, 60), (60, 98, 74), (108, 146, 106), (168, 198, 148)],
        "PEDRA": [(70, 76, 64), (96, 102, 86), (120, 126, 106), (148, 154, 130)],
        "ROCHA": [(56, 46, 36), (80, 66, 50), (104, 86, 64), (130, 110, 84)],
        "FLORES": [(156, 106, 220), (198, 150, 240), (130, 220, 120), (230, 200, 250), (120, 90, 200)],
    },
    "vento": {  # campina clara, trigo, caminho claro e céu
        "GRAMA": [(92, 164, 80), (118, 190, 94), (146, 212, 112), (188, 232, 148)],
        "ALTA": [(148, 126, 48), (190, 164, 62), (224, 200, 88), (248, 232, 142)],
        "AREIA": [(186, 164, 120), (210, 190, 146), (228, 212, 172), (244, 234, 204)],
        "AGUA": [(60, 130, 200), (82, 160, 226), (120, 190, 240), (190, 226, 252), (240, 250, 255)],
        "PEDRA": [(150, 146, 140), (186, 182, 174), (214, 210, 200), (238, 234, 224)],
        "ROCHA": [(120, 104, 84), (158, 140, 114), (192, 176, 146), (222, 208, 180)],
        "FLORES": [(250, 214, 70), (90, 140, 230), (255, 255, 255), (250, 150, 80), (200, 120, 230)],
    },
    "pedra": {  # terra ocre, mato seco, cascalho e arenito
        "GRAMA": [(146, 120, 84), (172, 144, 102), (196, 168, 122), (218, 196, 150)],
        "ALTA": [(94, 90, 58), (122, 116, 70), (150, 144, 86), (188, 178, 118)],
        "AREIA": [(94, 88, 86), (122, 116, 112), (148, 142, 136), (176, 170, 162)],
        "AGUA": [(52, 100, 140), (70, 128, 168), (100, 160, 196), (170, 210, 232), (232, 246, 252)],
        "PEDRA": [(110, 100, 90), (146, 134, 120), (176, 164, 146), (206, 196, 178)],
        "ROCHA": [(108, 84, 62), (146, 116, 86), (180, 148, 110), (212, 182, 142)],
        "FLORES": [(110, 170, 240), (250, 210, 90), (180, 220, 255), (240, 160, 80), (255, 240, 200)],
    },
}

ORIGINAL = {k: getattr(gp, k) for k in ("GRAMA", "ALTA", "AREIA", "AGUA", "PEDRA", "ROCHA", "FLORES")}


def gerar(reino, pal):
    for k, v in pal.items():
        setattr(gp, k, v)
    T = gp.T
    tiles = {}
    tiles["grama"] = [gp.t_grama(100 + i) for i in range(4)]
    tiles["flores"] = [gp.t_grama(200 + i, flores=True) for i in range(3)]
    tiles["grama_alta"] = [gp.t_grama_alta(300 + i) for i in range(4)]
    tiles["caminho"] = [gp.t_areia_mask(400 + m, m, base=pal["AREIA"], borda_cor=pal["GRAMA"]) for m in range(16)]
    tiles["piso_pedra"] = [gp.t_pedra_piso(500 + i) for i in range(2)]
    tiles["agua0"] = [gp.t_agua(m, 0) for m in range(16)]
    tiles["agua1"] = [gp.t_agua(m, 1) for m in range(16)]
    # água aberta com 3 variações a mais, para o lago não repetir o mesmo desenho
    tiles["agua0_v"] = [gp.t_agua(15, 0, v) for v in range(1, 4)]
    tiles["agua1_v"] = [gp.t_agua(15, 1, v) for v in range(1, 4)]
    tiles["penhasco"] = [gp.t_penhasco(bool(m & 1), bool(m & 2), 600 + m) for m in range(4)]
    tiles["ponte"] = [gp.t_ponte(700)]
    tiles["madeira"] = [gp.t_madeira_piso(800 + i) for i in range(3)]
    tiles["parede"] = [gp.t_parede_face(900), gp.t_parede_face(901, janela=True)]
    tiles["borda"] = [gp.t_borda_interior()]
    cas = [tuple(int(c * 0.82) for c in p) for p in pal["PEDRA"]]
    tiles["cascalho"] = [gp.t_areia_mask(1000 + i, 15, base=cas) for i in range(3)]
    tiles["piso_var"] = [gp.t_piso_var(1100, "grande"), gp.t_piso_var(1101, "rachada"), gp.t_piso_var(1102, "musgo")]
    tiles["piso_borda"] = [gp.t_piso_borda()]
    tiles["lajota"] = [gp.t_lajota(k) for k in range(3)]
    # mesma ordem do chao.json original
    indice = json.load(open(os.path.join(gp.RAIZ, "chao.json")))["tiles"]
    total = sum(len(v) for v in tiles.values())
    cols = 16
    atlas = gp.novo(cols * T, ((total + cols - 1) // cols) * T)
    for nome, lista in tiles.items():
        for im, (cx, cy) in zip(lista, indice[nome]):
            atlas.paste(im, (cx * T, cy * T))
    atlas.save(os.path.join(gp.RAIZ, f"chao_{reino}.png"))
    gp.salvar(gp.t_grama_alta(300, so_frente=True), f"grama_alta_frente_{reino}")
    for k, v in ORIGINAL.items():
        setattr(gp, k, v)


if __name__ == "__main__":
    for reino, pal in PALETAS.items():
        gerar(reino, pal)
        print("ok", reino)
