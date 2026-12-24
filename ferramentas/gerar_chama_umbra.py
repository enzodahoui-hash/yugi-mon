#!/usr/bin/env python3
"""Ícone da Chama de Umbra (jogo/arte/itens/chama_umbra.png): fogo-fátuo verde-água com o coração branco."""
import os

import numpy as np
from PIL import Image, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "itens", "chama_umbra.png")
N = 512


def chama(cx, base, alt, larg, curva):
    """Máscara de uma língua de fogo: gota que afina e se dobra para o lado."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    v = (base - y) / alt
    meio = cx + curva * np.clip(v, 0, 1) ** 2 * np.sin(v * 3.4)
    raio = larg * np.sqrt(np.clip(v + 0.16, 0, None)) * np.clip(1.0 - v, 0, None) ** 0.85 * 1.55
    return (np.abs(x - meio) < raio) & (v < 1) & (v > -0.16)


def main():
    im = np.zeros((N, N, 4), np.uint8)
    camadas = [(256, 440, 400, 150, 70), (150, 420, 210, 62, -46), (364, 424, 240, 66, 50)]
    fora = np.zeros((N, N), bool)
    for c in camadas:
        fora |= chama(*c)
    borda = np.array(Image.fromarray((fora * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(25))) > 0
    im[borda] = (12, 40, 52, 255)
    im[fora] = (38, 150, 138, 255)
    for (k, desce, cor) in ((0.80, 6, (92, 224, 190)), (0.56, 14, (172, 250, 222)), (0.32, 20, (250, 255, 252))):
        for cx, base, alt, larg, cur in camadas if k > 0.5 else camadas[:1]:
            im[chama(cx, base - desce, alt * k, larg * k, cur * k) & fora] = cor + (255,)
    g = Image.fromarray(im)
    aura = Image.new("RGBA", (N, N), (110, 240, 205, 0))
    aura.putalpha(Image.fromarray((borda * 130).astype(np.uint8)).filter(ImageFilter.GaussianBlur(26)))
    aura.alpha_composite(g)
    aura.resize((128, 128), Image.LANCZOS).save(SAIDA)


if __name__ == "__main__":
    main()
