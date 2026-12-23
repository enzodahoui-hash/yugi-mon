"""Montarias do mago (jogo/arte/mapa/montaria_*.png e ícones em arte/itens/).
As duas de carne e osso saem das artes do próprio jogo (Galhadeiro e Guarabraseiro), recoloridas e reduzidas.
O tapete é desenhado aqui em pixels de 3; a Vassoura Cometa, em traço fino, para ser a mais bonita de todas. Rode: python ferramentas/gerar_montarias.py"""
import colorsys, math, os
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte")
MAPA = os.path.join(RAIZ, "mapa")
ITENS = os.path.join(RAIZ, "itens")


def salvar(im, nome):
    im.save(os.path.join(MAPA, "montaria_%s.png" % nome), optimize=True)


def criatura(origem, nome, alt, cor):
    """Recorta, recolore pixel a pixel (h, s, v -> h, s, v) e reduz para `alt` px."""
    im = Image.open(os.path.join(RAIZ, "criaturas", origem + ".png")).convert("RGBA")
    im = im.crop(im.getbbox())
    im = im.resize((round(im.width * 2 * alt / im.height), 2 * alt), Image.LANCZOS)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                h, s, v = cor(h, s, v)
                px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h % 1, min(1, s), min(1, v))) + (a,)
    im = im.resize((im.width // 2, alt), Image.LANCZOS)
    salvar(im, nome)
    return im


def cervo(h, s, v):  # pelagem creme e musgo azulado nos chifres
    if 0.18 < h < 0.45 and s > 0.25:
        return 0.47, s * 0.9, v * 1.15
    if (h < 0.09 or h > 0.93) and s > 0.45:
        return 0.09, s * 0.55, v * 1.12
    return h, s, v


def guara(h, s, v):  # fogo vermelho vira fogo rúnico azul
    if (h < 0.17 or h > 0.9) and s > 0.3:
        fogo = 0.03 < h < 0.17
        return (0.50 if fogo else 0.63), s * (0.75 if fogo else 0.72), v * (1.0 if fogo else 0.95)
    return h, s, v


def grande(im):
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


ROXO, ROXO2, ROXO3 = (96, 58, 168, 255), (128, 84, 206, 255), (62, 36, 116, 255)
OURO, OURO2, LINHA = (242, 193, 78, 255), (190, 132, 44, 255), (28, 18, 48, 255)


def tapete(fase):
    """Losango achatado que ondula, com franja e runas douradas. 46x24 px."""
    im = Image.new("RGBA", (46, 26), (0, 0, 0, 0))
    px = im.load()
    for x in range(3, 43):
        onda = round(1.6 * math.sin(x * 0.32 + fase))
        borda = x in (3, 4, 41, 42)
        for k in range(14):
            y = 5 + onda + k
            u = (x - 23) / 19.0
            w = (k - 6.5) / 6.5
            cor = ROXO
            if k in (0, 13) or borda:
                cor = OURO if k != 13 else OURO2
            elif k in (1, 12):
                cor = ROXO3
            elif abs(abs(u) * 1.1 + abs(w) - 0.72) < 0.10:
                cor = OURO
            elif abs(u) * 1.1 + abs(w) < 0.4:
                cor = ROXO2
            elif (x + k) % 9 == 0:
                cor = ROXO2
            px[x, y] = cor
        px[x, 5 + onda + 14] = ROXO3   # espessura
        px[x, 5 + onda + 15] = LINHA
        px[x, 5 + onda - 1] = LINHA
    for lado in (0, 43):  # franja
        onda = round(1.6 * math.sin((3 if lado == 0 else 42) * 0.32 + fase))
        for k in range(0, 14, 2):
            for d in range(3):
                px[lado + d, 5 + onda + k] = OURO if d % 2 == 0 else OURO2
    return grande(im)


# ---------------------------------------------------------------- Vassoura Cometa (o troféu do jogo)
# Desenhada em 4x e reduzida: cabo de madeira-noite com espiral de ouro, lua com cristal na ponta, asas de ouro
# e, no lugar da palha, a cauda de um cometa que ondula (4 quadros).
F = 4
NOITE, NOITE2, NOITE3 = (44, 48, 122), (104, 122, 226), (24, 22, 66)
AURO, AURO2, AURO3 = (246, 196, 78), (255, 240, 176), (168, 100, 34)
CAUDA = [(74, 38, 168), (112, 62, 226), (52, 118, 240), (64, 190, 255), (156, 240, 255), (255, 252, 232)]


def tela(l, a):
    im = Image.new("RGBA", (l * F, a * F), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def e4(pts):
    return [(x * F, y * F) for x, y in pts]


def fio(d, pts, larg, cor):
    """Traço que afina: larg(u) com u de 0 a 1."""
    n = len(pts) - 1
    cima, baixo = [], []
    for i, (x, y) in enumerate(pts):
        ax, ay = pts[max(0, i - 1)]
        bx, by = pts[min(n, i + 1)]
        c = math.hypot(bx - ax, by - ay) or 1
        nx, ny, w = -(by - ay) / c, (bx - ax) / c, larg(i / n) / 2
        cima.append((x + nx * w, y + ny * w))
        baixo.append((x - nx * w, y - ny * w))
    d.polygon(e4(cima + baixo[::-1]), fill=cor)


def estrela(d, x, y, r, cor, fina=0.24):
    d.polygon(e4([(x + math.cos(k * math.pi / 4 - math.pi / 2) * (r if k % 2 == 0 else r * fina * 1.4), y + math.sin(k * math.pi / 4 - math.pi / 2) * (r if k % 2 == 0 else r * fina * 1.4)) for k in range(8)]), fill=cor)


def cristal(d, x, y, r):
    d.polygon(e4([(x, y - r * 1.35), (x + r, y), (x, y + r * 1.35), (x - r, y)]), fill=(56, 170, 246))
    d.polygon(e4([(x, y - r * 1.35), (x, y + r * 1.35), (x - r, y)]), fill=(150, 236, 255))
    d.polygon(e4([(x, y - r * 0.75), (x + r * 0.45, y), (x, y + r * 0.3), (x - r * 0.45, y)]), fill=(240, 255, 255))


def contorno(im, esp=1.5):
    """Contorno escuro em volta de tudo, como nas criaturas do jogo."""
    a = im.getchannel("A").point(lambda v: 255 if v > 100 else 0)
    m = a.filter(ImageFilter.MaxFilter(int(esp * F) * 2 + 1))
    f = Image.new("RGBA", im.size, (22, 14, 52, 255))
    f.putalpha(m)
    f.alpha_composite(im)
    return f


def fechar(im, brilho, luz=0.75, faiscas=()):
    """Junta o halo da cauda, reduz ao tamanho do jogo e acende as faíscas."""
    b = Image.new("RGBA", brilho.size, (118, 196, 255, 255))
    b.putalpha(brilho.getchannel("A"))
    b = b.filter(ImageFilter.GaussianBlur(6 * F))
    b.putalpha(b.getchannel("A").point(lambda v: int(v * luz)))
    b.alpha_composite(im)
    d = ImageDraw.Draw(b)
    for x, y, r in faiscas:
        estrela(d, x, y, r + 1.2, (60, 120, 230, 130))
        estrela(d, x, y, r, (255, 250, 214, 255))
    return b.resize((im.width // F, im.height // F), Image.LANCZOS)


def lua(d, x, y, r, abre):
    """Meia-lua de ouro aberta para `abre` (graus)."""
    def arco(raio, dx, a0, a1, n=28):
        return [(x + dx * math.cos(math.radians(abre)) + raio * math.cos(math.radians(abre + a0 + (a1 - a0) * k / n)), y + dx * math.sin(math.radians(abre)) + raio * math.sin(math.radians(abre + a0 + (a1 - a0) * k / n))) for k in range(n + 1)]
    d.polygon(e4(arco(r, 0, 42, 318) + arco(r * 0.78, r * 0.36, 292, 68)), fill=AURO)
    d.line(e4(arco(r * 0.9, 0, 60, 190)), fill=AURO2, width=int(1.3 * F))
    d.line(e4(arco(r * 0.9, 0, 215, 300)), fill=AURO3, width=int(1.3 * F))


def asa(d, x, y, lado, esc=1.0):
    """Asa de três penas de ouro, para trás e para cima (lado -1) ou para baixo (1)."""
    for k, (comp, ang) in enumerate([(34, 20), (28, 40), (20, 62)]):
        a = math.radians(ang) * lado
        pts = [(x + comp * esc * u * math.cos(a * (0.55 + 0.6 * u)), y + comp * esc * u * math.sin(a * (0.55 + 0.6 * u))) for u in [i / 8 for i in range(9)]]
        fio(d, pts, lambda u: 7.6 * esc * math.sin((0.16 + 0.84 * u) * math.pi) + 0.4, AURO3)
        fio(d, [(px, py - 0.8) for px, py in pts], lambda u: 5.4 * esc * math.sin((0.16 + 0.84 * u) * math.pi), AURO if k else AURO2)


def cauda(d, x0, y0, comp, abre, fase, sent=1):
    """Cauda do cometa: mechas da cor mais funda (fora) para a mais clara (dentro)."""
    for camada, (cor, esc_a, esc_c, larg) in enumerate([(CAUDA[0], 1.0, 0.94, 13), (CAUDA[1], 0.86, 1.0, 11), (CAUDA[2], 0.66, 0.92, 10), (CAUDA[3], 0.46, 0.84, 8), (CAUDA[4], 0.26, 0.70, 6.5), (CAUDA[5], 0.10, 0.52, 5)]):
        n = 7 - camada if camada < 5 else 1
        for k in range(n):
            v = 0 if n == 1 else (k / (n - 1)) * 2 - 1
            c = comp * esc_c * (1 - 0.26 * abs(v) + 0.10 * math.sin(k * 2.7 + camada))
            pts = []
            for i in range(15):
                u = i / 14
                bojo = math.sin(min(1.0, u * 1.45) * math.pi / 2) * (1 - 0.42 * max(0, u - 0.5) * 2)
                onda = math.sin(u * 5.2 - fase + v * 1.4) * 4.4 * u
                pts.append((x0 + sent * c * u, y0 + v * abre * esc_a * bojo + onda - 7 * u * u))
            fio(d, pts, lambda u, larg=larg: max(0.5, larg * (1 - u) ** 0.7 * min(1, 0.35 + u * 3)), cor)


def eixo(x):
    """Altura do cabo: curva suave, com a ponta subindo."""
    return 58 + 3.4 * math.sin((x - 24) * 0.042) - max(0, 40 - x) ** 2 * 0.012


def vassoura(fase=0.0):
    """De lado, ponta à esquerda. 214x112 px; o assento fica em x = 90."""
    brilho, db = tela(214, 112)
    cauda(db, 134, eixo(134), 70, 25, fase)
    im, d = tela(214, 112)
    cauda(d, 132, eixo(132), 74, 25, fase)
    cabo = [(x, eixo(x)) for x in range(20, 138, 2)]
    fio(d, cabo, lambda u: 8.4 + 1.6 * u, NOITE3)
    fio(d, [(x, y - 0.9) for x, y in cabo], lambda u: 6.4 + 1.4 * u, NOITE)
    fio(d, [(x, y - 2.7) for x, y in cabo], lambda u: 1.8, NOITE2)
    for x in range(30, 68, 7):  # espiral de ouro
        d.line(e4([(x, eixo(x) - 4.6), (x + 4, eixo(x + 4) + 4.4)]), fill=AURO, width=int(1.9 * F))
        d.line(e4([(x + 0.4, eixo(x) - 4.2), (x + 2, eixo(x + 2))]), fill=AURO2, width=int(1.0 * F))
    for x in (112, 118):  # runas acesas
        cristal(d, x, eixo(x), 1.9)
    # almofada
    y = eixo(90)
    d.rounded_rectangle((70 * F, (y - 9) * F, 110 * F, (y + 3) * F), 5 * F, fill=(88, 34, 122))
    d.rounded_rectangle((72 * F, (y - 9) * F, 108 * F, (y - 3) * F), 3 * F, fill=(146, 66, 190))
    d.line(e4([(70, y + 2.4), (110, y + 2.4)]), fill=AURO, width=2 * F)
    # estribo
    d.line(e4([(92, y + 3), (89, y + 14)]), fill=AURO3, width=int(1.8 * F))
    d.line(e4([(84, y + 15), (95, y + 15)]), fill=AURO, width=int(2.6 * F))
    # gola, asas e gema
    asa(d, 131, eixo(131) - 4, -1)
    asa(d, 131, eixo(131) + 4, 1, 0.86)
    y = eixo(131)
    d.polygon(e4([(124, y - 6), (142, y - 10), (142, y + 10), (124, y + 6)]), fill=AURO3)
    d.polygon(e4([(124, y - 6), (142, y - 10), (142, y + 4), (124, y + 2)]), fill=AURO)
    for x, h in ((124, 7.4), (142, 11)):
        d.rounded_rectangle(((x - 1.8) * F, (y - h) * F, (x + 1.8) * F, (y + h) * F), 2 * F, fill=AURO)
        d.line(e4([(x - 0.4, y - h + 1.5), (x - 0.4, y + 1)]), fill=AURO2, width=int(1.2 * F))
    cristal(d, 133, y, 4.2)
    # ponta: lua com o cristal
    lua(d, 17, eixo(20) - 3, 13, 200)
    cristal(d, 12.5, eixo(20) - 5, 5)
    f = fase
    fa = [(196 + 3 * math.sin(f), 34 + 5 * math.cos(f), 4 + math.sin(f * 1)), (170, 88 + 3 * math.sin(f + 1), 3.2 + math.cos(f)), (152 + 4 * math.cos(f), 24, 2.6 + math.sin(f + 2)), (12.5, eixo(20) - 11, 3 + 1.2 * math.sin(f))]
    return fechar(contorno(im), brilho, 0.75, fa)


def vassoura_frente():
    """De frente: a lua com o cristal vem para a câmera e o cabo sobe até o colo. 60x64 px."""
    im, d = tela(60, 64)
    cabo = [(30, y) for y in range(16, 42, 2)]
    fio(d, cabo, lambda u: 9 + 5 * u, NOITE3)
    fio(d, [(x - 0.8, y) for x, y in cabo], lambda u: 6.6 + 4 * u, NOITE)
    fio(d, [(x - 2.4, y) for x, y in cabo], lambda u: 1.8 + u, NOITE2)
    for y in (19, 26):
        d.line(e4([(24.5, y), (35.5, y + 3)]), fill=AURO, width=int(2.2 * F))
    lua(d, 30, 40, 17, -90)
    cristal(d, 30, 40, 8)
    return fechar(contorno(im), Image.new("RGBA", im.size, (0, 0, 0, 0)), 0, [(35, 33, 4)])


def vassoura_atras(fase=0.0):
    """De frente, a cauda aparece atrás do mago, aberta para cima. 150x120 px."""
    brilho, db = tela(120, 150)
    cauda(db, 6, 75, 96, 40, fase)
    im, d = tela(120, 150)
    cauda(d, 4, 75, 100, 40, fase)
    r = fechar(contorno(im), brilho, 0.75, [(92, 40 + 4 * math.sin(fase), 4), (70, 118, 3 + math.cos(fase))])
    return r.rotate(90, expand=True)


def vassoura_costas(fase=0.0):
    """De costas: a gola de ouro e a cauda descendo para a câmera. 100x112 px."""
    brilho, db = tela(112, 100)
    cauda(db, 24, 50, 74, 27, fase)
    im, d = tela(112, 100)
    cauda(d, 22, 50, 78, 27, fase)
    r = fechar(contorno(im), brilho, 0.75, [(88, 28 + 4 * math.sin(fase), 4), (66, 80, 3 + math.cos(fase))]).rotate(-90, expand=True)
    g, d = tela(100, 112)
    for lado in (-1, 1):
        for comp, ang in ((25, 0), (21, 22), (15, 44)):
            a = math.radians(-14 + ang)
            pts = [(50 + lado * (5 + comp * u * math.cos(a)), 20 + comp * u * math.sin(a) - 5 * u * u) for u in [i / 8 for i in range(9)]]
            fio(d, pts, lambda u: 7.4 * math.sin((0.16 + 0.84 * u) * math.pi) + 0.4, AURO3)
            fio(d, [(x, y - 0.8) for x, y in pts], lambda u: 5.2 * math.sin((0.16 + 0.84 * u) * math.pi), AURO2 if comp == 25 else AURO)
    d.ellipse(e4([(38, 9), (62, 33)])[0] + e4([(38, 9), (62, 33)])[1], fill=AURO3)
    d.ellipse(e4([(38, 8), (62, 31)])[0] + e4([(38, 8), (62, 31)])[1], fill=AURO)
    d.ellipse(e4([(42, 11), (58, 28)])[0] + e4([(42, 11), (58, 28)])[1], fill=NOITE)
    cristal(d, 50, 19.5, 5.4)
    r.alpha_composite(fechar(contorno(g), Image.new("RGBA", g.size, (0, 0, 0, 0)), 0, [(56, 13, 3)]))
    return r


def icone(im, nome):
    im = im.crop(im.getbbox())
    e = min(120 / im.width, 120 / im.height)
    im = im.resize((round(im.width * e), round(im.height * e)), Image.LANCZOS if e < 1 else Image.NEAREST)
    f = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    f.alpha_composite(im, ((128 - im.width) // 2, (128 - im.height) // 2))
    f.save(os.path.join(ITENS, "montaria_%s.png" % nome), optimize=True)


if __name__ == "__main__":
    icone(criatura("galhadeiro", "cervo", 126, cervo), "cervo")
    icone(criatura("guarabraseiro", "guara", 104, guara), "guara")
    for i in range(4):
        salvar(tapete(i * math.pi / 2), "tapete_%d" % i)
    icone(tapete(0), "tapete")
    for i in range(4):
        salvar(vassoura(i * math.pi / 2), "vassoura_%d" % i)
        salvar(vassoura_atras(i * math.pi / 2), "vassoura_atras_%d" % i)
        salvar(vassoura_costas(i * math.pi / 2), "vassoura_costas_%d" % i)
    salvar(vassoura_frente(), "vassoura_frente")
    icone(vassoura().rotate(-28, expand=True, resample=Image.BICUBIC), "vassoura")
    print("montarias prontas")
