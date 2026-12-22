"""Os 7 Baús do Tesouro, feitos a partir dos baús desenhados pelo dono (madeira, reforçado e arcano).

Cada baú troca o material das tábuas, do metal e da runa por uma rampa de cores própria. Saem três
imagens de cada um: inteiro, só a tampa e só a caixa aberta com luz dentro (a animação de abrir usa
as duas partes).
Uso: python ferramentas/gerar_baus_tesouro.py
"""
import colorsys
import os
import random

from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "itens")
# emenda da tampa com a caixa: canto da esquerda, quina da frente, canto da direita, canto de trás
EMENDA = {"bau_madeira": [(5, 58), (80, 75), (122, 57), (47, 42)],
          "bau_reforcado": [(6, 61), (82, 74), (122, 56), (46, 44)],
          "bau_arcano": [(6, 62), (82, 74), (122, 56), (46, 44)]}
BRONZE = ["#2a120a", "#7a3a1c", "#c9763a", "#ffc48a"]
PRATA = ["#1a2030", "#6d7a92", "#c3cfe2", "#ffffff"]
OURO = ["#3a1c06", "#a8640f", "#f5b82e", "#fff3b0"]
BAUS = {
    "tesouro_bronze": ("bau_madeira", ["#1c0f0a", "#5a3220", "#8d5836", "#b98052"], BRONZE, None, None),
    "tesouro_prata": ("bau_madeira", ["#0e1626", "#27406b", "#3f68a3", "#6f9cd6"], PRATA, None, None),
    "tesouro_ouro": ("bau_reforcado", ["#22060c", "#6b1420", "#a82234", "#de5560"], OURO, None, None),
    "tesouro_runico": ("bau_arcano", ["#041a14", "#0c4636", "#17755a", "#38b58a"], OURO, ["#0d5a3a", "#3dff9e", "#e6fff2"], "#7dffc0"),
    "tesouro_cristal": ("bau_reforcado", ["#0a2c4c", "#1f7fb8", "#5fd4f2", "#d8fbff"], ["#3a2a66", "#8a78d6", "#d6ccff", "#ffffff"], None, "#e8fdff"),
    "tesouro_estelar": ("bau_arcano", ["#0a0620", "#241454", "#43289a", "#7a56dc"], ["#2a2046", "#8c86b8", "#dcd8ff", "#ffffff"], ["#b07a10", "#ffe066", "#fffbe0"], "#ffe88a"),
    "tesouro_grimorio": ("bau_arcano", ["#140206", "#4a0818", "#8a1230", "#d42a50"], ["#4a2204", "#d07a10", "#ffd23e", "#fffbd0"], ["#d24a00", "#ffb52e", "#fffbe0"], "#ffd76a"),
}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def rampa(cores, x):
    x = max(0.0, min(0.9999, x)) * (len(cores) - 1)
    a, b = rgb(cores[int(x)]), rgb(cores[int(x) + 1])
    f = x - int(x)
    return tuple(round(a[i] + (b[i] - a[i]) * f) for i in range(3))


def material(base, r, g, b):
    """'metal', 'tabua' ou 'runa', pela cor do desenho original."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if base == "bau_arcano":
        if 250 <= h <= 325 and s > 0.25 and v > 0.35:
            return "runa"
        if (h < 70 or h > 340) and s > 0.3:
            return "metal"
        if s < 0.25 and v > 0.45:
            return "metal"
        return "tabua"
    return "tabua" if s > 0.28 and (h < 60 or h > 330) else "metal"


def pintar(base, tabua, metal, runa, brilho, semente):
    im = Image.open(os.path.join(RAIZ, base + ".png")).convert("RGBA")
    px = im.load()
    faixa = {"tabua": (0.08, 0.60), "metal": (0.10, 0.80), "runa": (0.35, 1.0)}
    if base == "bau_arcano":
        faixa["tabua"] = (0.05, 0.45)
    for y in range(128):
        for x in range(128):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            v = max(r, g, b) / 255
            m = material(base, r, g, b)
            if v < 0.14:  # contorno: fica escuro, com um toque da tábua
                px[x, y] = tuple(round(c * 0.55) for c in rampa(tabua, 0.0)) + (a,)
                continue
            lo, hi = faixa[m]
            cores = {"tabua": tabua, "metal": metal, "runa": runa or metal}[m]
            px[x, y] = rampa(cores, (v - lo) / (hi - lo)) + (a,)
    if brilho:  # pontos de luz sobre as tábuas (estrelas, facetas)
        rng = random.Random(semente)
        c = rgb(brilho)
        n = 0
        while n < 16:
            x, y = rng.randrange(14, 116), rng.randrange(22, 104)
            if px[x, y][3] < 255:
                continue
            n += 1
            px[x, y] = c + (255,)
            if n % 3 == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = px[x + dx, y + dy]
                    if p[3] == 255:
                        px[x + dx, y + dy] = tuple((p[i] + c[i]) // 2 for i in range(3)) + (255,)
    return im


def partes(im, base, luz):
    """Separa a tampa e a caixa; a caixa ganha o vão aberto com a luz saindo de dentro."""
    esq, frente, dir_, tras = EMENDA[base]

    def linha(x):
        a, b = (esq, frente) if x <= frente[0] else (frente, dir_)
        return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0])

    tampa = Image.new("RGBA", im.size)
    caixa = Image.new("RGBA", im.size)
    pi, pt, pc = im.load(), tampa.load(), caixa.load()
    for y in range(128):
        for x in range(128):
            if pi[x, y][3]:
                (pt if y < linha(x) else pc)[x, y] = pi[x, y]
    vao = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(vao)
    d.polygon([esq, frente, dir_, tras], fill=rampa(["#1a0c04", "#1a0c04"], 0) + (255,))
    cx = sum(p[0] for p in (esq, frente, dir_, tras)) / 4
    cy = sum(p[1] for p in (esq, frente, dir_, tras)) / 4
    c = rgb(luz)
    for k, e in enumerate((0.88, 0.72, 0.52, 0.30)):
        cor = tuple(round(c[i] * (0.45 + 0.18 * k) + 255 * 0.12 * k) for i in range(3))
        d.polygon([(cx + (p[0] - cx) * e, cy + (p[1] - cy) * e) for p in (esq, frente, dir_, tras)], fill=tuple(min(255, v) for v in cor) + (255,))
    vao.alpha_composite(caixa)
    return tampa, vao


if __name__ == "__main__":
    for i, (nome, (base, tabua, metal, runa, brilho)) in enumerate(BAUS.items()):
        im = pintar(base, tabua, metal, runa, brilho, i + 3)
        tampa, caixa = partes(im, base, brilho or metal[2])
        im.save(os.path.join(RAIZ, nome + ".png"))
        tampa.save(os.path.join(RAIZ, nome + "_tampa.png"))
        caixa.save(os.path.join(RAIZ, nome + "_caixa.png"))
        print(nome)
