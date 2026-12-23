"""Montarias do mago (jogo/arte/mapa/montaria_*.png e ícones em arte/itens/).
As duas de carne e osso saem das artes do próprio jogo (Galhadeiro e Guarabraseiro), recoloridas e reduzidas.
O tapete e a Vassoura Cometa são desenhados aqui, em 4x, e reduzidos ao tamanho do jogo. Rode: python ferramentas/gerar_montarias.py"""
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


# ---------------------------------------------------------------- Tapete de Névoa
# O tecido é bordado plano (TEC_L x TEC_A) e depois ondula em perspectiva; a ponta da frente enrola para cima.
VINHO, VINHO2, VINHO3 = (158, 32, 74), (206, 62, 98), (98, 16, 56)
PETROLEO, PETROLEO2 = (18, 78, 104), (54, 158, 176)
TEC_L, TEC_A = 240, 132


def tecido():
    """O bordado, com u da frente (esquerda) para trás."""
    k = 4
    im = Image.new("RGB", (TEC_L * k, TEC_A * k), VINHO)
    d = ImageDraw.Draw(im)

    def caixa(m, cor):
        d.rectangle((m * k, m * k, (TEC_L - m) * k - 1, (TEC_A - m) * k - 1), fill=cor)

    def losango(x, y, rx, ry, cor):
        d.polygon([(x * k, (y - ry) * k), ((x + rx) * k, y * k), (x * k, (y + ry) * k), ((x - rx) * k, y * k)], fill=cor)
    caixa(0, AURO)
    caixa(5, PETROLEO)
    caixa(21, AURO)
    caixa(25, VINHO)
    for i in range(12):  # barra: losangos e pontos de ouro
        x = 13 + i * (TEC_L - 26) / 11
        for y in (13, TEC_A - 13):
            losango(x, y, 6.5, 6.5, AURO)
            losango(x, y, 3.4, 3.4, (150, 236, 255) if i % 2 else VINHO2)
    for i in range(1, 6):
        y = 13 + i * (TEC_A - 26) / 6
        for x in (13, TEC_L - 13):
            losango(x, y, 6.5, 6.5, AURO)
            losango(x, y, 3.4, 3.4, VINHO2 if i % 2 else (150, 236, 255))
    cx, cy = TEC_L / 2, TEC_A / 2
    for x in range(34, TEC_L - 30, 14):  # trama miúda do fundo
        for y in range(34, TEC_A - 28, 13):
            losango(x, y, 2.2, 2.2, VINHO3)
    for sx in (-1, 1):  # cantoneiras
        for sy in (-1, 1):
            x, y = cx + sx * (cx - 25), cy + sy * (cy - 25)
            d.polygon([(x * k, y * k), ((x - sx * 36) * k, y * k), (x * k, (y - sy * 26) * k)], fill=AURO)
            d.polygon([(x * k, y * k), ((x - sx * 30) * k, y * k), (x * k, (y - sy * 21) * k)], fill=PETROLEO)
            losango(x - sx * 9, y - sy * 7, 4, 4, AURO2)
    for rx, ry, cor in ((72, 40, AURO), (67, 36, PETROLEO), (52, 28, AURO), (48, 25, VINHO2)):  # medalhão
        losango(cx, cy, rx, ry, cor)
    for sx in (-1, 1):
        losango(cx + sx * 78, cy, 7, 7, AURO)
        losango(cx + sx * 78, cy, 3.6, 3.6, (150, 236, 255))
    d.ellipse(((cx - 19) * k, (cy - 19) * k, (cx + 19) * k, (cy + 19) * k), fill=AURO)
    d.ellipse(((cx - 16) * k, (cy - 16) * k, (cx + 16) * k, (cy + 16) * k), fill=PETROLEO2)
    return im.resize((TEC_L, TEC_A), Image.LANCZOS)


def pano(fase, vista):
    """vista: lado (frente à esquerda), frente (vem para a câmera) ou costas. Devolve a imagem pronta."""
    l, a = (196, 116) if vista == "lado" else (150, 116)
    im, d = tela(l, a)
    tec = tecido().load()

    def onda(u, v):
        return 4.6 * math.sin(u * 7.4 - fase + v * 0.9) * (0.35 + 0.65 * abs(u - 0.5) * 2)

    def enrola(u):
        return max(0.0, (0.17 - u) / 0.17) ** 1.7

    def ponto(u, v):
        if vista == "lado":
            return 22 + 152 * u + (v - 0.5) * -20 + 9 * enrola(u), 34 + 44 * v + onda(u, v) - 19 * enrola(u)
        w = u if vista == "costas" else 1 - u  # w = 0 em cima (longe), 1 embaixo (perto)
        larg = 92 + 18 * w
        sobe = enrola(u) * (13 if vista == "costas" else 10)
        return 75 + (v - 0.5) * larg, 32 + 50 * w + onda(u, v) * 0.8 - sobe + 5 * math.sin(v * math.pi * 2 + fase * 1.0) * 0.5

    def luz(u, v):
        inclina = onda(u + 0.02, v) - onda(u - 0.02, v)
        return 1.0 - inclina * 0.17 + 0.18 * enrola(u)

    # espessura: a mesma malha, mais baixa e escura
    borda = [ponto(i / 60, 0) for i in range(61)] + [ponto(1, i / 30) for i in range(31)] + [ponto(1 - i / 60, 1) for i in range(61)] + [ponto(0, 1 - i / 30) for i in range(31)]
    for k in (4.4, 3.0, 1.5):
        d.polygon(e4([(x, y + k) for x, y in borda]), fill=(64, 12, 44) if k > 4 else AURO3)
    # franja das duas pontas e borlas dos cantos
    for u, s in ((0.0, -1), (1.0, 1)):
        for i in range(17):
            v = 0.02 + 0.96 * i / 16
            x, y = ponto(u, v)
            bal = 1.8 * math.sin(fase + i * 0.7)
            if vista == "lado":
                pts = [(x - s, y + 1), (x + s * 5, y + 2.5), (x + s * 9, y + 6 + bal)]
            else:
                baixo = 1 if (u == 0) == (vista == "frente") else -1
                pts = [(x, y), (x + bal * 0.4, y + 5 * baixo), (x + bal, y + 9 * baixo)]
            canto = i in (0, 16)
            fio(d, pts, lambda t, c=canto: (4.6 if c else 2.6) * (0.8 + 0.4 * t), AURO3 if i % 2 else AURO)
            if canto:
                d.ellipse(e4([(pts[1][0] - 3, pts[1][1] - 3), (pts[1][0] + 3, pts[1][1] + 3)])[0] + e4([(pts[1][0] - 3, pts[1][1] - 3), (pts[1][0] + 3, pts[1][1] + 3)])[1], fill=AURO2)
    malha = [[ponto(i / TEC_L, j / TEC_A) for j in range(TEC_A + 1)] for i in range(TEC_L + 1)]
    ordem = range(TEC_L - 1, -1, -1) if vista != "costas" else range(TEC_L)
    for i in ordem:
        u = i / TEC_L
        for j in range(TEC_A):
            f = luz(u, j / TEC_A)
            cor = tuple(max(0, min(255, int(c * f))) for c in tec[i, j])
            d.polygon(e4([malha[i][j], malha[i + 1][j], malha[i + 1][j + 1], malha[i][j + 1]]), fill=cor)
    # névoa rolando por baixo
    n = Image.new("RGBA", im.size, (0, 0, 0, 0))
    dn = ImageDraw.Draw(n)
    cx, base, abre = (98, 86, 72) if vista == "lado" else (75, 90, 48)
    for i in range(9):
        t = (i / 8 - 0.5) * 2
        x = cx + t * abre + 3 * math.sin(fase + i)
        y = base - 5 * abs(t) + 2.5 * math.cos(fase + i * 1.9)
        r = 13 - 4 * abs(t) + 1.5 * math.sin(fase * 1 + i * 2.3)
        dn.ellipse(((x - r * 1.35) * F, (y - r * 0.72) * F, (x + r * 1.35) * F, (y + r * 0.72) * F), fill=(222, 232, 255, 205))
        dn.ellipse(((x - r * 0.9) * F, (y - r * 0.66) * F, (x + r * 0.7) * F, (y + r * 0.1) * F), fill=(255, 255, 255, 225))
    v = n.getchannel("A").filter(ImageFilter.GaussianBlur(2.2 * F))
    n = Image.composite(n, Image.new("RGBA", n.size, (232, 240, 255, 255)), n.getchannel("A"))
    n.putalpha(v)
    n.alpha_composite(contorno(im))
    dn = ImageDraw.Draw(n)
    for k, (x, y) in enumerate(((0.12, 0.2), (0.9, 0.75), (0.65, 0.05))):
        px, py = ponto(x, y)
        r = 2.6 + 1.6 * math.sin(fase + k * 2.1)
        estrela(dn, px, py - 3, r, (255, 250, 214, 255))
    return n.resize((l, a), Image.LANCZOS)


def tufo():
    """Um tufo de névoa macio para o rastro do tapete. 64x40 px."""
    v = Image.new("L", (64 * F, 40 * F), 0)
    d = ImageDraw.Draw(v)
    for x, y, r in ((20, 23, 10), (32, 18, 12), (44, 23, 9), (32, 26, 9)):
        d.ellipse(((x - r) * F, (y - r * 0.8) * F, (x + r) * F, (y + r * 0.8) * F), fill=235)
    im = Image.new("RGBA", v.size, (236, 243, 255, 255))
    im.putalpha(v.filter(ImageFilter.GaussianBlur(4 * F)))
    return im.resize((64, 40), Image.LANCZOS)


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
        for vista in ("lado", "frente", "costas"):
            salvar(pano(i * math.pi / 2, vista), "tapete_%s_%d" % (vista, i))
    icone(pano(0, "lado"), "tapete")
    salvar(tufo(), "nevoa")
    for i in range(4):
        salvar(vassoura(i * math.pi / 2), "vassoura_%d" % i)
        salvar(vassoura_atras(i * math.pi / 2), "vassoura_atras_%d" % i)
        salvar(vassoura_costas(i * math.pi / 2), "vassoura_costas_%d" % i)
    salvar(vassoura_frente(), "vassoura_frente")
    icone(vassoura().rotate(-28, expand=True, resample=Image.BICUBIC), "vassoura")
    print("montarias prontas")
