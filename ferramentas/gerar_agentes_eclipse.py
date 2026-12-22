"""Os sete agentes da Ordem do Eclipse (um por reino): recolore o vermelho da farda do soldado e o roxo da elite
com a cor do reino. Sai em arte/personagens/eclipse_<reino>_<expressão>.png e arte/mapa/eclipse_<reino>.png.

Uso: python3 ferramentas/gerar_agentes_eclipse.py
"""
import os
import numpy as np
from PIL import Image

ARTE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte")
# reino: (base, matiz 0..1, saturação, brilho)
AGENTES = {
    "fogo": ("soldado", 0.055, 0.75, 1.12), "agua": ("soldado", 0.56, 1.0, 1.15), "neve": ("soldado", 0.53, 0.32, 1.6),
    "pedra": ("soldado", 0.115, 0.7, 1.1), "floresta": ("elite", 0.33, 1.0, 1.0), "pantano": ("elite", 0.93, 0.95, 1.1),
    "vento": ("elite", 0.46, 0.8, 1.2)}
EXPR = {"soldado": ["neutro", "rindo", "atacando", "derrotado", "frente"], "elite": ["neutro", "feliz", "serio", "surpreso"]}


def recolorir(img, base, h, s, v):
    a = np.asarray(img.convert("RGBA")).astype(float) / 255
    rgb = a[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    hue = np.zeros_like(mx)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    ok = d > 1e-6
    k = ok & (mx == r)
    hue[k] = ((g - b)[k] / d[k]) % 6
    k = ok & (mx == g) & (mx != r)
    hue[k] = (b - r)[k] / d[k] + 2
    k = ok & (mx == b) & (mx != r) & (mx != g)
    hue[k] = (r - g)[k] / d[k] + 4
    hue /= 6
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    if base == "soldado":  # vermelhos vivos (o dourado do emblema e a pele ficam)
        alvo = ((hue > 0.92) | (hue < 0.035)) & (sat > 0.45) & (mx > 0.14)
    else:  # roxos e violetas
        alvo = (hue > 0.66) & (hue < 0.92) & (sat > 0.22) & (mx > 0.12)
    alvo &= a[..., 3] > 0
    nh, ns, nv = np.full_like(mx, h), np.clip(sat * s, 0, 1), np.clip(mx * v, 0, 1)
    i = np.floor(nh * 6).astype(int) % 6
    f = nh * 6 - np.floor(nh * 6)
    p, q, t = nv * (1 - ns), nv * (1 - f * ns), nv * (1 - (1 - f) * ns)
    novo = np.choose(i[..., None], [np.stack(x, -1) for x in ((nv, t, p), (q, nv, p), (p, nv, t), (p, q, nv), (t, p, nv), (nv, p, q))])
    a[..., :3] = np.where(alvo[..., None], novo, rgb)
    return Image.fromarray((a * 255).round().astype("uint8")), int(alvo.sum())


def main():
    for reino, (base, h, s, v) in AGENTES.items():
        for e in EXPR[base]:
            im, n = recolorir(Image.open(os.path.join(ARTE, "personagens", "eclipse_%s_%s.png" % (base, e))), base, h, s, v)
            im.save(os.path.join(ARTE, "personagens", "eclipse_%s_%s.png" % (reino, e)), optimize=True)
        im, n = recolorir(Image.open(os.path.join(ARTE, "mapa", "eclipse_%s.png" % base)), base, h, s, v)
        im.save(os.path.join(ARTE, "mapa", "eclipse_%s.png" % reino), optimize=True)
        print("eclipse_%s: %d pontos recoloridos no boneco" % (reino, n))


if __name__ == "__main__":
    main()
