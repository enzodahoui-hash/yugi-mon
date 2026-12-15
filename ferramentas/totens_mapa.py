"""Totens Rúnicos (Fase K1): escolhe onde ficam nos mapas exteriores.

Letra '@' na grade. O totem fica na grama ao lado de uma trilha (nunca em cima dela, para não bloquear
o caminho), longe de portas e da chegada, espalhado pelo mapa (distância mínima entre totens).
Usado por gerar_mapa_reino.py (Reino de Ozne) e gerar_mapas_reinos.py (7 capitais).
"""
import random

LETRA = "@"


def colocar_totens(g, n, semente, chao=".,", trilha="=:", evitar="dxjzuiaS4m2XONDKFE", dist_min=11):
    """`g`: lista de listas de caracteres (alterada no lugar). Retorna as posições [(x, y)]."""
    H, W = len(g), len(g[0])
    rng = random.Random(semente)

    def get(x, y):
        return g[y][x] if 0 <= x < W and 0 <= y < H else "#"

    cand = []
    for y in range(3, H - 2):
        for x in range(2, W - 2):
            if get(x, y) not in chao:
                continue
            viz = [get(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if not any(v in trilha for v in viz):
                continue
            # pelo menos 2 vizinhos andáveis que não são trilha: o totem não fecha passagem estreita
            if sum(1 for v in viz if v in chao) < 2:
                continue
            perto = [get(x + dx, y + dy) for dx in range(-2, 3) for dy in range(-3, 3)]
            if any(c in evitar or c == LETRA for c in perto):
                continue
            cand.append((x, y))
    rng.shuffle(cand)
    escolhidos = []
    d = dist_min
    while len(escolhidos) < n and d >= 4:
        for (x, y) in cand:
            if len(escolhidos) >= n:
                break
            if all(abs(x - a) + abs(y - b) >= d for a, b in escolhidos):
                escolhidos.append((x, y))
        d -= 2
    for (x, y) in escolhidos:
        g[y][x] = LETRA
    return escolhidos
