"""Ovos rúnicos (um por raridade, casca na cor dela) e as Incubadoras Rúnicas: uma bacia de pedra com três
garras de latão, runas acesas e musgo dentro. Cada incubadora sai em três peças: o ícone inteiro
(incubadora_X), a parte de trás (_tras) e a da frente (_frente), para o ovo aparecer sentado no meio.
Desenho feito em 64 px e ampliado sem suavizar, como o resto dos itens. Uso: python3 gerar_ovos_incubadoras.py [pasta]
"""
import colorsys
import math, random, sys, os
from PIL import Image, ImageDraw

SAIDA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'jogo', 'arte', 'itens')
N = 64
OVOS = {  # base, luz, sombra, runa
    'comum': ('#cdd5e4', '#f6f9ff', '#8a93ad', '#6d78a0'),
    'incomum': ('#5cc276', '#c4f5b9', '#2b7a52', '#eaffd0'),
    'rara': ('#4b8df0', '#b4e0ff', '#2a4fa8', '#e0f6ff'),
    'epica': ('#e2413f', '#ffb08a', '#8c1b3a', '#ffe2a8'),
    'lendaria': ('#ffc021', '#fff3a6', '#c2701a', '#ffffff'),
    'inverno': ('#8fd0f5', '#ffffff', '#4a78bd', '#ffffff'),  # da Festa do Inverno
    'cintilante': ('#d9a8ff', '#ffffff', '#6a6fe0', '#ffffff'),  # a base gira pelo arco-íris
}
INCUB = {  # pedra, luz, sombra, brilho
    'fixa': ('#7d6fa8', '#b3a6dc', '#4a3f73', '#c9a5ff'),
    'normal': ('#8b8f9c', '#c4c9d6', '#545866', '#e6ecff'),
    'azul': ('#3f6fc4', '#8fc0ff', '#243f80', '#7fe0ff'),
    'vermelha': ('#b83c3c', '#ff9076', '#6b1c33', '#ff9a5c'),
    'amarela': ('#d99a1e', '#ffe07a', '#8a5312', '#fff29a'),
}


def cor(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (a,)


def mistura(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def contorno(im, c=(34, 22, 48, 255)):
    """Contorno escuro de 1 px em volta do desenho."""
    s = im.load()
    o = im.copy()
    d = o.load()
    for y in range(im.height):
        for x in range(im.width):
            if s[x, y][3] == 0 and any(0 <= x + i < im.width and 0 <= y + k < im.height and s[x + i, y + k][3] > 200 for i, k in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                d[x, y] = c
    return o


def ovo(nome):
    base, luz, som, runa = [cor(c) for c in OVOS[nome]]
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    p = im.load()
    cx, cy = 31.5, 34.0
    niveis = [luz, mistura(luz, base, 0.55), base, mistura(base, som, 0.5), som]
    for y in range(N):
        for x in range(N):
            dy = (y - cy) / (27.0 if y < cy else 23.0)
            dx = (x - cx) / (20.0 * (1.0 + 0.10 * dy))
            if dx * dx + dy * dy > 1.0:
                continue
            f = 0.5 + 0.42 * (dx * 0.75 + dy * 0.75) + 0.16 * (dx * dx + dy * dy)
            f += 0.05 if (x + y) % 2 else 0.0  # pontilhado entre as faixas de cor
            k = max(0, min(4, int(f * 5)))
            p[x, y] = niveis[k]
            if nome == 'cintilante':
                h = ((x * 0.6 + y) / 46.0) % 1.0
                p[x, y] = tuple(round(255 * c) for c in colorsys.hsv_to_rgb(round(h * 12) / 12, (0.14, 0.26, 0.40, 0.52, 0.62)[k], (1, 1, 1, 0.92, 0.78)[k])) + (255,)
    d = ImageDraw.Draw(im)
    ouro, ouro2 = cor('#f0c25a'), cor('#a86a24')
    # cinta de latão em zigue-zague, presa por uma gema: a marca dos ovos rúnicos
    def dentro(x, y):
        return 0 <= x < N and 0 <= y < N and p[x, y][3] > 0
    for x in range(8, 56):
        k = abs(((x - 31) % 12) - 6)
        y = 40 + round(k * 0.7) - round(3.0 * math.cos((x - cx) / 20.0 * 1.4))
        for e, c in ((0, ouro), (1, ouro), (2, ouro2)):
            if dentro(x, y + e):
                p[x, y + e] = c
    # a runa: losango aberto com haste
    for (a, b) in (((31, 14), (25, 22)), ((25, 22), (31, 30)), ((32, 14), (38, 22)), ((38, 22), (32, 30)), ((31, 11), (31, 33)), ((32, 11), (32, 33))):
        d.line([a, b], fill=runa)
    # folhas de runa menores dos lados
    for sx in (-1, 1):
        for (x, y) in ((14, 26), (13, 27), (12, 28), (13, 29), (14, 30)):
            q = (round(cx + sx * x), y)
            if dentro(*q):
                p[q] = runa
    gema = [(31, 38), (32, 38)] + [(x, y) for y in range(39, 44) for x in range(29, 35)] + [(31, 44), (32, 44)]
    for q in gema:
        p[q] = mistura(runa, base, 0.25)
    p[30, 39] = p[31, 39] = p[30, 40] = (255, 255, 255, 255)
    for (x, y) in ((20, 20), (21, 18), (22, 16), (20, 21), (21, 19)):  # reflexo
        p[x, y] = (255, 255, 255, 255)
    return contorno(im)


def incubadora(nome):
    base, luz, som, bri = [cor(c) for c in INCUB[nome]]
    ouro, ouro1, ouro2 = cor('#f3cf6b'), cor('#c98f34'), cor('#7c4d1c')
    tras = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(tras)
    # garras de latão atrás, que se curvam por cima
    for sx in (-1, 1):
        pts = []
        for i in range(24):
            t = i / 23.0
            pts.append((31.5 + sx * (27 - 11 * t * t - 3 * t), 42 - 38 * t + 6 * t * t * t))
        for i in range(23):
            g = 4 - round(3 * i / 23.0)
            d.line([pts[i], pts[i + 1]], fill=ouro1, width=g)
        for i in range(0, 23):
            d.point((pts[i][0] - 0.6, pts[i][1]), fill=ouro)
        x, y = pts[-1]
        d.ellipse([x - 2.4, y - 2.4, x + 2.4, y + 2.4], fill=bri)
        d.point((x - 1, y - 1), fill=(255, 255, 255, 255))
    d.ellipse([7, 36, 56, 50], fill=som)  # fundo da bacia
    d.ellipse([10, 38, 53, 49], fill=mistura(som, (0, 0, 0, 255), 0.45))
    rng = random.Random(3)
    for i in range(70):  # musgo e palha
        a = rng.random() * math.tau
        r = rng.random() ** 0.5
        x, y = 31.5 + math.cos(a) * 20 * r, 43 + math.sin(a) * 4 * r
        d.line([(x, y), (x + rng.randint(-3, 3), y - rng.randint(1, 4))], fill=cor(rng.choice(['#6fae5a', '#4c8a4a', '#d8c070', '#b89a4a'])))
    tras = contorno(tras)
    fr = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    p = fr.load()
    for y in range(40, 60):  # corpo da bacia
        t = (y - 43) / 14.0
        for x in range(N):
            meia = 25.0 - 11.0 * max(0.0, t) ** 1.7
            borda = 43 + 6.0 * math.sqrt(max(0.0, 1 - ((x - 31.5) / 25.0) ** 2))
            if abs(x - 31.5) > meia or y < borda - 1 or y > 57:
                continue
            f = (x - 31.5) / meia * 0.5 + 0.5 + 0.18 * t + (0.04 if (x + y) % 2 else 0)
            p[x, y] = luz if f < 0.24 else mistura(luz, base, 0.6) if f < 0.4 else base if f < 0.68 else mistura(base, som, 0.55) if f < 0.88 else som
    for x in range(6, 58):  # aro de latão na frente
        v = 1 - ((x - 31.5) / 25.5) ** 2
        if v < 0:
            continue
        y = round(43 + 6.0 * math.sqrt(v))
        for e, c in ((-1, ouro), (0, ouro1), (1, ouro2)):
            p[x, y + e] = c
    d = ImageDraw.Draw(fr)
    d.rectangle([20, 57, 43, 59], fill=ouro1)  # pé
    d.line([(20, 57), (43, 57)], fill=ouro)
    d.line([(18, 60), (45, 60)], fill=ouro2)
    d.line([(18, 59), (45, 59)], fill=ouro1)
    # runas acesas
    for (x, forma) in ((18, 0), (31, 1), (44, 2)):
        y = 53 if x == 31 else 51
        tr = {0: [((0, -2), (0, 2)), ((0, -2), (2, 0)), ((2, 0), (0, 1))], 1: [((-2, 0), (0, -2)), ((0, -2), (2, 0)), ((2, 0), (0, 2)), ((0, 2), (-2, 0))], 2: [((0, -2), (0, 2)), ((-2, -1), (0, 1)), ((2, -1), (0, 1))]}[forma]
        for a, b in tr:
            d.line([(x + a[0], y + a[1]), (x + b[0], y + b[1])], fill=bri)
    fr = contorno(fr)
    return tras, fr


def grava(im, nome):
    im.resize((128, 128), Image.NEAREST).save(os.path.join(SAIDA, nome + '.png'))


if __name__ == '__main__':
    for n in OVOS:
        grava(ovo(n), 'ovo_' + n)
    for n in INCUB:
        t, f = incubadora(n)
        grava(t, 'incubadora_%s_tras' % n)
        grava(f, 'incubadora_%s_frente' % n)
        t.alpha_composite(f)
        grava(t, 'incubadora_' + n)
