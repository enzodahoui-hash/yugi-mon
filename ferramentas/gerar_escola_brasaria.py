#!/usr/bin/env python3
"""Escola da Chama Eterna (Reino de Brasária): a academia refeita em basalto, telhado carmim e vitrais acesos.

Parte de jogo/arte/mapa/academia_arcana_hd.png (arte do próprio jogo) e troca os materiais: pedra clara vira
rocha vulcânica com veios de lava, telhado azul vira telha carmim, vitral azul vira fogo. Salva escola_fogo_hd.png
e escola_fogo.png (mesmos tamanhos das outras escolas). Precisa de numpy e scipy.
"""
import os
import sys

try:
    import numpy as np
    from PIL import Image
    from scipy import ndimage as nd
except ImportError:
    sys.exit("Faltam numpy e scipy: python -m pip install numpy scipy")

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(RAIZ, "jogo", "arte", "mapa")


def rampa(v, paradas):
    xs = [p[0] for p in paradas]
    return np.stack([np.interp(v, xs, [p[1][i] for p in paradas]) for i in range(3)], -1)


def main():
    im = np.array(Image.open(os.path.join(A, "academia_arcana_hd.png")).convert("RGBA"))
    rgb, al = im[..., :3].astype(float), im[..., 3]
    H, W = al.shape
    hsv = np.array(Image.fromarray(im[..., :3]).convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    lum = (rgb @ [0.3, 0.59, 0.11]) / 255
    ok = al > 40
    azul = ok & (h > 190) & (h < 265) & (s > 0.30)
    vitral = azul & (v > 0.66)
    telha = azul & ~vitral
    ouro = ok & (h > 28) & (h < 56) & (s > 0.42) & (v > 0.45)
    porta = ok & (h < 40) & (s > 0.42) & (v <= 0.62) & (v > 0.2)
    pedra = ok & ~azul & ~ouro & ~porta & (v > 0.24)
    out = rgb.copy()
    out[telha] = rampa(lum, [(0.05, (30, 10, 20)), (0.22, (96, 24, 34)), (0.34, (150, 38, 40)), (0.5, (206, 74, 50)), (0.8, (246, 140, 80))])[telha]
    yy, xx = np.mgrid[0:H, 0:W]
    out[vitral] = rampa(lum + 0.10 * np.sin(yy / 9.0 + xx / 23.0), [(0.40, (196, 52, 20)), (0.55, (248, 120, 34)), (0.68, (255, 186, 70)), (0.9, (255, 242, 176))])[vitral]
    out[pedra] = rampa(lum, [(0.15, (24, 18, 26)), (0.45, (62, 50, 58)), (0.68, (92, 78, 84)), (0.85, (124, 108, 110)), (1.0, (164, 146, 142))])[pedra]
    out[ouro] = rampa(lum, [(0.3, (120, 62, 24)), (0.6, (222, 142, 48)), (0.9, (255, 220, 120))])[ouro]
    # veios de lava na pedra, mais fortes perto do chão
    r = np.random.default_rng(77)
    n = nd.gaussian_filter(r.standard_normal((H, W)), 11)
    n2 = nd.gaussian_filter(r.standard_normal((H, W)), 3.5)
    campo = n / n.std() + 0.35 * n2 / n2.std()
    firme = nd.binary_erosion(pedra & (v > 0.55), iterations=1)
    chance = np.clip((yy - H * 0.52) / (H * 0.40), 0, 1)
    onde = nd.gaussian_filter(r.standard_normal((H, W)), 30)
    onde = onde / onde.std() > 0.95 - chance * 0.9
    veio = firme & onde & (np.abs(campo) < 0.040)
    halo = firme & nd.binary_dilation(veio, iterations=2) & ~veio
    out[halo] = out[halo] * 0.55 + np.array([190, 58, 24]) * 0.45
    out[veio] = np.array([255, 158, 52])
    miolo = veio & (np.abs(campo) < 0.014)
    out[miolo] = np.array([255, 232, 140])
    # luz dos vitrais batendo na pedra em volta
    brilho = np.clip(nd.gaussian_filter(vitral.astype(float), 9) * 1.5, 0, 0.5)[..., None] * pedra[..., None]
    out = out * (1 - brilho * 0.55) + np.array([255, 128, 48]) * brilho * 0.55
    res = np.dstack([np.clip(out, 0, 255).astype(np.uint8), al])
    hd = Image.fromarray(res, "RGBA")
    hd.save(os.path.join(A, "escola_fogo_hd.png"), optimize=True)
    base = Image.open(os.path.join(A, "academia_arcana.png")).size
    peq = hd.resize(base, Image.BOX)
    a = np.array(peq)
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    Image.fromarray(a, "RGBA").save(os.path.join(A, "escola_fogo.png"), optimize=True)
    print("ok escola_fogo", base)


if __name__ == "__main__":
    main()
