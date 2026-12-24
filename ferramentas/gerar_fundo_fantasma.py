"""Fundo de batalha das criaturas Fantasma: a pintura do pântano (do dono) de noite, com lua, névoa violeta e fogos-fátuos.

Rode:  python ferramentas/gerar_fundo_fantasma.py   (precisa de numpy)
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PASTA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "arte", "batalha")


def main():
    im = Image.open(os.path.join(PASTA, "pantano.png")).convert("RGB")
    w, h = im.size
    a = np.asarray(im).astype(float) / 255
    luz = (a * [0.3, 0.59, 0.11]).sum(2)
    # noite: tira a cor, puxa para o violeta e guarda um pouco do original
    escuro, medio, claro = np.array([0.05, 0.03, 0.11]), np.array([0.27, 0.2, 0.42]), np.array([0.74, 0.72, 0.95])
    t = luz[..., None]
    tom = np.where(t < 0.5, escuro + (medio - escuro) * (t / 0.5), medio + (claro - medio) * ((t - 0.5) / 0.5))
    b = np.clip(tom * 0.82 + a * 0.18, 0, 1)
    base = Image.fromarray((b * 255).astype("uint8"))
    # lua com halo, atrás da mata (só onde o céu é claro)
    ceu = Image.fromarray((np.clip((luz - 0.42) * 5, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(w / 900))
    lua = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(lua)
    cx, cy, r = int(w * 0.5), int(h * 0.15), int(h * 0.075)
    for k in range(26, 0, -1):
        d.ellipse((cx - r * (1 + k * 0.13), cy - r * (1 + k * 0.13), cx + r * (1 + k * 0.13), cy + r * (1 + k * 0.13)), fill=(196, 186, 255, int(4 + 70 / k)))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(238, 236, 255, 255))
    for x, y, q in ((-0.3, -0.2, 0.2), (0.28, 0.1, 0.28), (-0.12, 0.42, 0.15)):
        d.ellipse((cx + r * (x - q), cy + r * (y - q), cx + r * (x + q), cy + r * (y + q)), fill=(208, 204, 238, 255))
    lua.putalpha(Image.fromarray((np.asarray(lua.getchannel("A")).astype(float) * np.asarray(ceu) / 255).astype("uint8")))
    base.paste(lua, (0, 0), lua)
    # névoa baixa em faixas e fogos-fátuos verdes
    rng = np.random.default_rng(24)
    nevoa = Image.new("L", (w, h), 0)
    dn = ImageDraw.Draw(nevoa)
    for _ in range(46):
        x, y, lw = rng.uniform(-0.1, 1.0) * w, h * rng.normal(0.56, 0.05), rng.uniform(0.14, 0.36) * w
        dn.ellipse((x, y, x + lw, y + lw * 0.1), fill=int(rng.uniform(40, 95)))
    nevoa = nevoa.filter(ImageFilter.GaussianBlur(w / 60))
    base.paste(Image.new("RGB", (w, h), (166, 150, 220)), (0, 0), nevoa)
    fogo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    df = ImageDraw.Draw(fogo)
    for _ in range(13):
        x, y, s = rng.uniform(0.05, 0.95) * w, rng.uniform(0.34, 0.62) * h, rng.uniform(0.0025, 0.005) * w
        for k in range(8, 0, -1):
            df.ellipse((x - s * k * 0.8, y - s * k * 0.8, x + s * k * 0.8, y + s * k * 0.8), fill=(110, 255, 190, int(12 + 26 / k)))
        df.ellipse((x - s, y - s * 1.3, x + s, y + s), fill=(226, 255, 240, 255))
    base.paste(fogo, (0, 0), fogo)
    base.save(os.path.join(PASTA, "fantasma.png"), optimize=True)
    print("ok: fantasma.png", (w, h))


if __name__ == "__main__":
    main()
