#!/usr/bin/env python3
"""Cria os dois quadros de passo das folhas que só têm uma pose por direção (as 3 colunas iguais).
De frente e de costas, um pé sobe de cada vez; de lado, as pernas abrem e fecham. O corpo balança 2 px.
Uso: python3 ferramentas/dar_passos.py [id...]   (sem id: todas as folhas de personagem paradas)"""
import glob
import os
import sys

import numpy as np
from PIL import Image

MAPA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "arte", "mapa")
# saia ou manto até o chão, ou sentado: só balança o corpo, sem separar as pernas
SEM_PERNAS = {"morador_agua_1", "morador_agua_6", "morador_fogo_4", "morador_neve_4", "morador_pantano_2", "morador_pantano_6", "morador_pedra_6",
              "morador_floresta_4", "morador_agua_4", "morador_vento_5", "morador_vento_6"}


def passo(q, lado, k, pernas=True):
    """q: quadro 64x96 (RGBA em numpy); k = 1 ou 2."""
    al = q[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    if not len(ys):
        return q
    topo, pe = ys[0], ys[-1] + 1
    alt = pe - topo
    quadril = pe - max(6, int(alt * 0.15))
    out = np.zeros_like(q)
    sobe = 2 if topo >= 2 else 0
    # as pernas são o trecho contínuo mais largo da altura da canela; cajado, corda e balde ficam de fora
    cols = al[pe - max(4, (pe - quadril) // 2):pe - 1].any(0)
    trechos, ini = [], None
    for x in range(65):
        if x < 64 and cols[x]:
            ini = x if ini is None else ini
        elif ini is not None:
            trechos.append((ini, x))
            ini = None
    centro = np.nonzero(al[topo:quadril].any(0))[0].mean()
    trechos = [t for t in trechos if t[1] - t[0] >= 5]
    if not trechos:
        pernas = False
    else:
        juntos = [t for t in trechos if abs((t[0] + t[1]) / 2 - centro) < 15] or trechos
        x0, x1 = min(t[0] for t in juntos), max(t[1] for t in juntos)
        meio = (x0 + x1) // 2
    if not pernas:
        for y in range(topo, pe):        # a barra do manto fica no chão e estica com o balanço
            out[y - (sobe if y < pe - 8 else 0)] = q[y]
        for y in range(pe - 8 - sobe, pe - 8):
            out[y] = q[pe - 8]
        return out
    out[topo - sobe:quadril - sobe] = q[topo:quadril]
    for y in range(quadril - sobe, quadril):       # a cintura estica para não abrir buraco
        out[y] = q[quadril - 1]
    n = pe - quadril
    for i in range(n):
        lin = q[quadril + i]
        esq, dire = np.zeros_like(lin), np.zeros_like(lin)
        esq[x0:meio], dire[meio:x1] = lin[x0:meio], lin[meio:x1]
        fixo = lin.copy()
        fixo[x0:x1] = 0
        out[quadril + i][fixo[:, 3] > 0] = fixo[fixo[:, 3] > 0]
        if lado:
            abre = int(round((i + 1) / n * 3)) * (1 if k == 1 else -1)
            if k == 2:
                abre = -min(1, -abre)
            partes = [(np.roll(esq, -abre, 0), 0), (np.roll(dire, abre, 0), 2 if k == 2 else 0)]
        else:
            partes = [(esq, 3 if k == 1 else 0), (dire, 3 if k == 2 else 0)]
        for p, cima in partes:
            y = quadril + i - cima
            m = p[:, 3] > 0
            if y >= quadril or cima == 0:
                out[y][m] = p[m]
    # contorno escuro onde o pé se separou
    cheio = out[..., 3] > 0
    claro = cheio & (out[..., :3].sum(2) > 190)
    perto = np.zeros_like(claro)
    perto[1:] |= claro[:-1]
    perto[:-1] |= claro[1:]
    perto[:, 1:] |= claro[:, :-1]
    perto[:, :-1] |= claro[:, 1:]
    falta = perto & ~cheio
    falta[:quadril - 2] = False
    out[falta] = (26, 18, 26, 255)
    return out


def main():
    ids = sys.argv[1:]
    n = 0
    for f in sorted(glob.glob(os.path.join(MAPA, "*.png"))):
        nome = os.path.basename(f)[:-4]
        if ids and nome not in ids or nome.endswith("_pele"):
            continue
        im = Image.open(f)
        if im.size != (192, 384):
            continue
        a = np.array(im.convert("RGBA"))
        if not (np.array_equal(a[:, :64], a[:, 64:128]) and np.array_equal(a[:, :64], a[:, 128:])):
            continue
        for l in range(4):
            q = a[l * 96:l * 96 + 96, :64].copy()
            for k in (1, 2):
                a[l * 96:l * 96 + 96, k * 64:k * 64 + 64] = passo(q, l in (1, 2), k, nome not in SEM_PERNAS)
        Image.fromarray(a, "RGBA").save(f, optimize=True)
        n += 1
        print("passos:", nome)
    print(n, "folhas")


if __name__ == "__main__":
    main()
