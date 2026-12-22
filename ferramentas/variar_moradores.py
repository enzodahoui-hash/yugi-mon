"""Variações de roupa e cabelo dos moradores: duas pessoas da mesma cidade não ficam com a mesma cara.

    python ferramentas/variar_moradores.py

Olha os mapas das capitais, vê quantas vezes cada boneco se repete e cria <boneco>_v1, _v2... em arte/mapa,
sem mexer na pele nem no contorno. gerar_mapas_reinos.py usa essas folhas quando existem.
"""
import colorsys
import glob
import json
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
JOGO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo")
MAPA = os.path.join(JOGO, "arte", "mapa")
# (matiz da roupa, saturação, matiz do cabelo, saturação, brilho do cabelo)
JEITOS = [(0.60, 0.42, 0.07, 0.62, 0.70), (0.93, 0.45, 0.10, 0.55, 1.45), (0.36, 0.40, 0.03, 0.70, 1.05), (0.12, 0.55, 0.06, 0.25, 0.60)]


def variar(nome, n):
    from processar_personagem import mascara_pele
    im = Image.open(os.path.join(MAPA, nome + ".png")).convert("RGBA")
    a = np.array(im).astype(np.float32)
    pele = np.array(mascara_pele(im)) > 40
    rgb, al = a[..., :3] / 255, a[..., 3]
    mx, mn = rgb.max(2), rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    luz = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    quadro = im.height // 4
    y = np.arange(im.height)[:, None] % quadro
    # pescoço: logo abaixo do fim do rosto no quadro de frente
    frente = pele[:quadro, im.width // 3:2 * im.width // 3]
    linhas = np.where(frente.sum(1) >= 8)[0]
    usado = np.where(al[:quadro, im.width // 3:2 * im.width // 3].max(1) > 40)[0]
    topo, base = usado.min(), usado.max()
    rosto = linhas[linhas < topo + (base - topo) * 0.55]
    pescoco = int(rosto.max()) + 1 if len(rosto) else int(topo + (base - topo) * 0.42)
    vivo = (al > 40) & ~pele & (mx > 0.17)
    claro = (sat < 0.16) & (luz > 0.62)            # avental, camisa e cabelo brancos ficam como estão
    roupa = vivo & ~claro & (y >= pescoco) & (y < base - 6)
    cabelo = vivo & ~claro & (y < pescoco) & (sat > 0.12)
    hr, sr, hc, sc, bc = JEITOS[(n - 1) % len(JEITOS)]
    for masc, h, s, brilho in ((roupa, hr, sr, 1.0), (cabelo, hc, sc, bc)):
        v = np.clip(mx[masc] * brilho, 0, 0.92)
        k = np.round(v * 18).astype(int)            # poucos tons: continua pixel art
        tons = np.array([colorsys.hsv_to_rgb(h, s * (1.0 - 0.35 * (i / 18)), i / 18) for i in range(19)], np.float32)
        a[..., :3][masc] = tons[k] * 255
    Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(os.path.join(MAPA, "%s_v%d.png" % (nome, n)), optimize=True)


def principal():
    precisa = {}
    for f in glob.glob(os.path.join(JOGO, "data", "mapas", "reino_*.json")):
        d = json.load(open(f, encoding="utf-8"))
        conta = {}
        for p in list((d.get("npcs") or {}).values()) + list(d.get("passeios") or []):
            s = re.sub(r"_v\d$", "", p["sprite"])
            conta[s] = conta.get(s, 0) + 1
        for s, q in conta.items():
            precisa[s] = max(precisa.get(s, 0), q - 1)
    total = 0
    for s in sorted(precisa):
        for n in range(1, min(precisa[s], len(JEITOS)) + 1):
            variar(s, n)
            total += 1
    print("ok: %d variações de moradores" % total)


if __name__ == "__main__":
    principal()
