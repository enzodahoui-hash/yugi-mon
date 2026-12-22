#!/usr/bin/env python3
"""Transforma as imagens de personagem do ChatGPT (fundo verde #00FF00) em arquivos do jogo.

Uso:
  python3 ferramentas/processar_personagem.py referencia <imagem> <id>
      -> jogo/arte/personagens/<id>_frente.png, _perfil.png, _costas.png (altura 512)
  python3 ferramentas/processar_personagem.py retratos <imagem> <id> [exp1 exp2 exp3 exp4]
      -> jogo/arte/personagens/<id>_<exp>.png (256x256); padrão: neutro feliz determinado surpreso
  python3 ferramentas/processar_personagem.py mapa <imagem> <id> [--quadro=32x48]
      -> jogo/arte/mapa/<id>.png: folha de pixel art 3 colunas x 4 linhas, com o dobro do detalhe do quadro (64x96)
         (linhas: baixo, esquerda, direita (espelho da esquerda), cima)
      --altura=0.83 faz a figura mais alta ocupar 83% do quadro (crianças menores que adultos)

Cada imagem gerada ganha uma máscara de pele (<nome>_pele.png, branco = pele) que o
jogo usa para trocar o tom de pele escolhido pelo jogador (scripts/ui/pele.gd).

A imagem de mapa deve ser uma grade 3x3: linha 1 de frente, linha 2 de perfil
para a esquerda, linha 3 de costas; colunas: parado, passo, passo.
"""
import os
import sys
from collections import deque
import colorsys
from PIL import Image, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_PERS = os.path.join(RAIZ, "jogo", "arte", "personagens")
PASTA_MAPA = os.path.join(RAIZ, "jogo", "arte", "mapa")


def limpar_aviso(im):
    """Apaga o aviso do ChatGPT ("Encontrando segmentos") que aparece no canto de baixo à
    direita quando a imagem vem de um print de tela. Só troca por verde os pixels do aviso
    (fundo verde-escuro, texto e ícone claros), mantendo o que é do personagem (marrons e
    peles têm mais vermelho que verde)."""
    im = im.convert("RGB")
    w, h = im.size
    px = im.load()
    x_ini, y_ini = max(0, w - 320), max(0, h - 70)
    marcados = set()
    for y in range(y_ini, h):
        for x in range(x_ini, w):
            r, g, b = px[x, y]
            if g < 90 and g > r + 8 and g > b + 4:  # verde-escuro do balão
                marcados.add((x, y))
    # o balão é um bloco cheio; contornos escuros encostados no verde também passam no
    # teste acima, mas ficam espalhados em linhas finas: fica só o maior bloco denso
    melhor = []
    visto = set()
    for ini in marcados:
        if ini in visto:
            continue
        pilha, bloco = [ini], []
        visto.add(ini)
        while pilha:
            x, y = pilha.pop()
            bloco.append((x, y))
            for dx in (-2, -1, 0, 1, 2):
                for dy in (-2, -1, 0, 1, 2):
                    v = (x + dx, y + dy)
                    if v in marcados and v not in visto:
                        visto.add(v)
                        pilha.append(v)
        if len(bloco) > len(melhor):
            melhor = bloco
    if len(melhor) < 600:
        return im
    xs = [p[0] for p in melhor]
    ys = [p[1] for p in melhor]
    if len(melhor) / ((max(xs) - min(xs) + 1) * (max(ys) - min(ys) + 1)) < 0.15:
        return im
    x0, x1, y0, y1 = min(xs) - 6, w, min(ys) - 6, min(h, max(ys) + 6)
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b = px[x, y]
            # o que estava embaixo do balão se perdeu; marrons e peles (mais vermelho
            # que verde) ficam, o resto do balão vira fundo
            if g >= r - 4:
                px[x, y] = (0, 255, 0)
    return im


def remover_verde(im):
    """Fundo verde chapado -> transparente, com borda suave e sem 'halo' verde.
    Só mexe no verde que encosta no fundo: roupas e objetos verdes dentro do contorno
    (estolas, folhas, gemas) ficam intactos."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    fundo = Image.new("L", (w, h), 0)
    pf = fundo.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if g - max(r, b) > 90 and g > 140:
                pf[x, y] = 255
            elif g > 70 and max(r, b) < 25 and g - max(r, b) > 60:
                pf[x, y] = 255  # linha verde-escura da moldura dos prints
    # manchas pequenas de verde puro dentro da figura (ruído da compressão numa roupa
    # verde) não são fundo; vãos entre braço e corpo são grandes e continuam sendo
    visto = bytearray(w * h)
    minimo = max(300, w * h // 2500)
    for y0 in range(h):
        for x0 in range(w):
            if not pf[x0, y0] or visto[y0 * w + x0]:
                continue
            pilha, bloco, borda = [(x0, y0)], [], False
            visto[y0 * w + x0] = 1
            while pilha:
                x, y = pilha.pop()
                bloco.append((x, y))
                if x in (0, w - 1) or y in (0, h - 1):
                    borda = True
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and pf[nx, ny] and not visto[ny * w + nx]:
                        visto[ny * w + nx] = 1
                        pilha.append((nx, ny))
            # o fundo é verde quase puro (~0,255,0); o ruído numa roupa verde é bem menos
            media = sum(px[x, y][1] - max(px[x, y][0], px[x, y][2]) for x, y in bloco) / len(bloco)
            # (ruído na estola verde da Ilvara: ~92; fundo visto por lentes de óculos: 103+)
            if not borda and len(bloco) < minimo and media < 100:
                for x, y in bloco:
                    pf[x, y] = 0
    perto = fundo.filter(ImageFilter.MaxFilter(7))  # até 3 px do fundo
    pp = perto.load()
    for y in range(h):
        for x in range(w):
            if pf[x, y]:
                px[x, y] = (0, 0, 0, 0)
                continue
            if not pp[x, y]:
                continue
            r, g, b, a = px[x, y]
            verde = g - max(r, b)
            if verde > 35:
                # borda (inclusive onde o contorno escuro encosta no verde):
                # parcialmente transparente e sem o verde vazando
                alfa = max(0, min(255, int(255 * (90 - verde) / 55)))
                px[x, y] = (r, max(r, b), b, min(a, alfa))
            elif verde > 8:
                px[x, y] = (r, max(r, b) + 4, b, a)
    return im


def _hsv(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return h * 360, s, v


def tom_de_pele(im):
    """Descobre a cor base da pele desta imagem: a cor clara mais comum (matiz de pele)
    na metade de cima da figura, onde fica o rosto. Cada arte do ChatGPT sai com um tom
    um pouco diferente, então a máscara se ajusta a ela."""
    from collections import Counter
    w, h = im.size
    px = im.load()
    caixa = im.getbbox() or (0, 0, w, h)
    cont = Counter()
    for y in range(caixa[1], caixa[1] + (caixa[3] - caixa[1]) // 2):
        for x in range(caixa[0], caixa[2]):
            r, g, b, a = px[x, y]
            if a < 200:
                continue
            hh, ss, vv = _hsv(r, g, b)
            if 12 <= hh <= 40 and 0.15 <= ss <= 0.6 and vv >= 0.8:
                cont[(round(hh / 2) * 2, round(ss * 25) / 25)] += 1
    if not cont:
        return None
    (h0, s0), _ = cont.most_common(1)[0]
    return h0, s0


def mascara_pele(im):
    """Máscara da pele (L, 255 = pele). Núcleo: a cor base da pele desta imagem e suas
    sombras. Borda: pixels mais escuros de mesma matiz, só quando encostam no núcleo
    (assim dourados, luvas, cabelo e mangas creme não entram)."""
    w, h = im.size
    nucleo = Image.new("L", (w, h), 0)
    tom = tom_de_pele(im)
    if tom is None:
        return nucleo
    h0, s0 = tom
    px = im.load()
    solta = Image.new("L", (w, h), 0)
    pn, ps = nucleo.load(), solta.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 20:
                continue
            hh, ss, vv = _hsv(r, g, b)
            if abs(hh - h0) <= 7 and s0 - 0.08 <= ss <= s0 + 0.16 and vv >= 0.68:
                pn[x, y] = 255
            elif (abs(hh - h0) <= 14 and s0 - 0.12 <= ss <= s0 + 0.35 and vv >= 0.3) or \
                    (abs(hh - h0) <= 9 and s0 - 0.2 <= ss and vv >= 0.8):
                # sombras, transições para o contorno e brilhos/luz de contorno da pele
                ps[x, y] = 255
    # pele de verdade forma áreas contínuas (rosto, mãos, pescoço): descarta fragmentos
    # pequenos e soltos, como pedaços de acabamento dourado com cor parecida
    nucleo = _sem_fragmentos(nucleo, max(4, int(0.0004 * w * h)))
    # borda: cresce a partir da pele confirmada, 1 px por passada, só por pixels "soltos"
    # (no máximo 6 px: brilhos e degradês grudados no rosto entram, mangas e luvas não)
    branco, preto = Image.new("L", (w, h), 255), Image.new("L", (w, h), 0)
    for _ in range(6):
        perto = nucleo.filter(ImageFilter.MaxFilter(3))
        nucleo = Image.composite(branco, Image.composite(solta, preto, perto), nucleo)
    perto = nucleo
    borda = Image.composite(solta, Image.new("L", (w, h), 0), perto)
    return Image.composite(Image.new("L", (w, h), 255), borda, nucleo)


def _sem_fragmentos(m, minimo):
    """Apaga da máscara os pedaços conectados com menos de `minimo` pixels."""
    w, h = m.size
    pm = m.load()
    visto = bytearray(w * h)
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0 * w + x0] or not pm[x0, y0]:
                continue
            pts, fila = [], deque([(x0, y0)])
            visto[y0 * w + x0] = 1
            while fila:
                x, y = fila.popleft()
                pts.append((x, y))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx] and pm[nx, ny]:
                            visto[ny * w + nx] = 1
                            fila.append((nx, ny))
            if len(pts) < minimo:
                for x, y in pts:
                    pm[x, y] = 0
    return m


COM_PELE = True  # só o protagonista troca o tom de pele


def salvar_com_pele(im, caminho):
    salvar(im, caminho)
    if not COM_PELE:
        return
    m = mascara_pele(im)
    if m.getbbox():
        m.save(caminho[:-4] + "_pele.png")


def recortar(im):
    caixa = im.getbbox()
    return im.crop(caixa) if caixa else im


def grade(im, cols, lins):
    cw, ch = im.width / cols, im.height / lins
    return [[im.crop((int(c * cw), int(l * ch), int((c + 1) * cw), int((l + 1) * ch))) for c in range(cols)] for l in range(lins)]


def componentes_por_terco(im, partes=3):
    """Separa figuras lado a lado agrupando pedaços pelo centro (funciona mesmo sem coluna vazia)."""
    w, h = im.size
    px = im.load()
    visto = bytearray(w * h)
    saidas = [Image.new("RGBA", (w, h), (0, 0, 0, 0)) for _ in range(partes)]
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0 * w + x0] or px[x0, y0][3] < 20:
                continue
            pts, fila = [], deque([(x0, y0)])
            visto[y0 * w + x0] = 1
            while fila:
                x, y = fila.popleft()
                pts.append((x, y))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx] and px[nx, ny][3] >= 20:
                        visto[ny * w + nx] = 1
                        fila.append((nx, ny))
            cx = sum(p[0] for p in pts) / len(pts)
            o = saidas[min(partes - 1, int(cx / (w / partes)))].load()
            for x, y in pts:
                o[x, y] = px[x, y]
    return [recortar(s) for s in saidas]


def figuras(im, area_min=0.015):
    """Acha as figuras numa imagem já sem fundo, em qualquer arranjo (grade torta, painéis
    de tamanhos diferentes, 5 colunas...). Pedaços pequenos se juntam à figura mais próxima.
    Devolve caixas (x0, y0, x1, y1) em ordem de leitura: colunas da esquerda para a direita
    e, dentro de cada coluna, de cima para baixo."""
    w, h = im.size
    a = im.getchannel("A").point(lambda v: 255 if v >= 60 else 0)
    a0 = a.load()
    cob = [sum(1 for y in range(h) if a0[x, y]) / h for x in range(w)]
    # fecha frestas de 1-2 px (cajado encostado, contorno serrilhado) para não partir a figura
    a = a.filter(ImageFilter.MaxFilter(5))
    ap = a.load()
    # painéis encostados (sem faixa de fundo entre eles): corta no vale de cada trecho de
    # colunas quase vazias; um pedaço fino que se solte volta para a figura mais próxima
    x = 0
    while x < w:
        if cob[x] < 0.05:
            ini = x
            while x < w and cob[x] < 0.05:
                x += 1
            if ini > 0 and x < w and max(cob[:ini]) > 0.3 and max(cob[x:]) > 0.3:
                vale = min(range(ini, x), key=lambda c: cob[c])
                for c in range(max(0, vale - 2), min(w, vale + 3)):
                    for y in range(h):
                        ap[c, y] = 0
        else:
            x += 1
    visto = bytearray(w * h)
    grandes, pequenos = [], []
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0 * w + x0] or not ap[x0, y0]:
                continue
            pilha = [(x0, y0)]
            visto[y0 * w + x0] = 1
            n, bx0, by0, bx1, by1 = 0, x0, y0, x0, y0
            while pilha:
                x, y = pilha.pop()
                n += 1
                bx0, by0, bx1, by1 = min(bx0, x), min(by0, y), max(bx1, x), max(by1, y)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and ap[nx, ny] and not visto[ny * w + nx]:
                        visto[ny * w + nx] = 1
                        pilha.append((nx, ny))
            (grandes if n >= area_min * w * h else pequenos).append([bx0, by0, bx1 + 1, by1 + 1])
    for p in pequenos:
        if not grandes:
            break
        cx, cy = (p[0] + p[2]) / 2, (p[1] + p[3]) / 2
        g = min(grandes, key=lambda g: max(0, g[0] - cx, cx - g[2]) + max(0, g[1] - cy, cy - g[3]))
        if max(0, g[0] - cx, cx - g[2]) + max(0, g[1] - cy, cy - g[3]) < 40:
            g[0], g[1], g[2], g[3] = min(g[0], p[0]), min(g[1], p[1]), max(g[2], p[2]), max(g[3], p[3])
    # colunas: figuras cujo centro x cai dentro da faixa de outra ficam juntas
    grandes.sort(key=lambda g: (g[0] + g[2]) / 2)
    colunas = []
    for g in grandes:
        cx = (g[0] + g[2]) / 2
        if colunas and colunas[-1][0] <= cx <= colunas[-1][1]:
            colunas[-1][2].append(g)
            colunas[-1][0], colunas[-1][1] = min(colunas[-1][0], g[0]), max(colunas[-1][1], g[2])
        else:
            colunas.append([g[0], g[2], [g]])
    return [tuple(g) for c in colunas for g in sorted(c[2], key=lambda g: g[1])]


def retrato_quadrado(fig):
    """Busto quadrado a partir do topo da figura, centrado na cabeça. Se a figura for mais
    larga que alta (mão erguida, cajado), o quadro alarga até 35% para não cortar o gesto."""
    lado = min(fig.width, int(fig.height * 1.35))
    a = fig.getchannel("A").load()
    soma = peso = 0
    for y in range(0, int(fig.height * 0.45)):
        for x in range(fig.width):
            if a[x, y] > 100:
                soma += x
                peso += 1
    cx = soma // peso if peso else fig.width // 2
    x0 = max(0, min(fig.width - lado, cx - lado // 2))
    corte = fig.crop((x0, 0, x0 + lado, min(lado, fig.height)))
    q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    q.paste(corte, (0, lado - corte.height))
    return q


def salvar(im, caminho):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho)
    print("ok", os.path.relpath(caminho, RAIZ))


def cmd_referencia(img, id_):
    im = remover_verde(limpar_aviso(Image.open(img)))
    for nome, fig in zip(("frente", "perfil", "costas"), componentes_por_terco(im)):
        f = 512 / fig.height
        salvar_com_pele(fig.resize((max(1, round(fig.width * f)), 512), Image.LANCZOS),
                        os.path.join(PASTA_PERS, f"{id_}_{nome}.png"))


def maior_pedaco(im, alfa_min=60, sem_bordas=False):
    """Mantém a figura (o maior pedaço conectado e outros pedaços grandes): some com
    restos de moldura, avisos e etiquetas de prints de tela."""
    w, h = im.size
    px = im.load()
    visto = bytearray(w * h)
    pedacos = []
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0 * w + x0] or px[x0, y0][3] < alfa_min:
                continue
            pts, fila = [], deque([(x0, y0)])
            visto[y0 * w + x0] = 1
            while fila:
                x, y = fila.popleft()
                pts.append((x, y))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx] and px[nx, ny][3] >= alfa_min:
                        visto[ny * w + nx] = 1
                        fila.append((nx, ny))
            pedacos.append(pts)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if not pedacos:
        return out
    # o maior pedaço e os que forem grandes também (um cajado na mão, por exemplo);
    # restos de moldura e avisos são bem menores
    maior = max(len(p) for p in pedacos)
    o = out.load()
    for pts in pedacos:
        if sem_bordas and len(pts) < 0.2 * maior and any(x in (0, w - 1) for x, _ in pts):
            continue  # lasca do painel vizinho, cortada pela grade
        if len(pts) == maior or len(pts) >= max(1500, 0.04 * maior):
            for x, y in pts:
                o[x, y] = px[x, y]
    return out


def cmd_retratos_auto(img, id_, exps, grade_cl=None):
    """Retratos em qualquer arranjo: cada figura achada vira um busto quadrado.
    Use "-" no lugar de uma expressão para pular aquela figura. Com grade_cl=(cols, lins),
    painéis encostados são cortados pela grade (ordem: linha a linha)."""
    im = remover_verde(limpar_aviso(Image.open(img)).convert("RGBA"))
    if grade_cl:
        cw, ch = im.width / grade_cl[0], im.height / grade_cl[1]
        caixas = [(int(c * cw), int(l * ch), int((c + 1) * cw), int((l + 1) * ch))
                  for l in range(grade_cl[1]) for c in range(grade_cl[0])]
    else:
        caixas = figuras(im)
    print(len(caixas), "figuras:", caixas)
    for exp, cx in zip(exps, caixas):
        if exp == "-":
            continue
        q = retrato_quadrado(recortar(maior_pedaco(im.crop(cx), sem_bordas=bool(grade_cl))))
        salvar_com_pele(q.resize((256, 256), Image.LANCZOS), os.path.join(PASTA_PERS, f"{id_}_{exp}.png"))


def cmd_retratos(img, id_, exps):
    im = limpar_aviso(Image.open(img)).convert("RGBA")
    cels = [c for linha in grade(im, 2, 2) for c in linha]
    for exp, cel in zip(exps, cels):
        cel = recortar(maior_pedaco(remover_verde(cel)))
        if cel.width > cel.height * 1.15:
            # retrato largo (cajado, chapéu aberto): quadrado centrado no rosto, que fica
            # na faixa do meio da altura; a barba/queixo puxam o centro para a cabeça
            a = cel.getchannel("A").load()
            soma = peso = 0
            for y in range(int(cel.height * 0.3), int(cel.height * 0.7)):
                for x in range(cel.width):
                    if a[x, y] > 100:
                        soma += x
                        peso += 1
            cx = soma // peso if peso else cel.width // 2
            x0 = max(0, min(cel.width - cel.height, cx - cel.height // 2))
            cel = cel.crop((x0, 0, x0 + cel.height, cel.height))
        lado = max(cel.size)
        q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
        q.paste(cel, ((lado - cel.width) // 2, lado - cel.height))
        salvar_com_pele(q.resize((256, 256), Image.LANCZOS), os.path.join(PASTA_PERS, f"{id_}_{exp}.png"))


CONTORNO = (0x2B, 0x1D, 0x1A)


def pixelizar(cel, qw, qh, escala, cores):
    """Reduz a figura para o quadro de pixel art sem borrar: em cada pixel novo fica a cor
    dominante do bloco de origem (o contorno escuro ganha prioridade para não sumir),
    alfa binário, paleta curta e 1 px de contorno em volta da silhueta."""
    import numpy as np
    pal = cel.convert("RGB").quantize(colors=cores, method=Image.Quantize.MEDIANCUT)
    idx = np.array(pal)
    cores_pal = np.array(pal.getpalette()[: cores * 3]).reshape(-1, 3)
    alfa = np.array(cel.getchannel("A")) >= 110
    escuro = cores_pal.sum(axis=1) < 200  # tons do contorno
    nw, nh = max(1, round(cel.width * escala)), max(1, round(cel.height * escala))
    fig = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
    fp = fig.load()
    for y in range(nh):
        y0, y1 = int(y / escala), max(int(y / escala) + 1, int((y + 1) / escala))
        for x in range(nw):
            x0, x1 = int(x / escala), max(int(x / escala) + 1, int((x + 1) / escala))
            a = alfa[y0:y1, x0:x1]
            if a.mean() < 0.45:
                continue
            cont = np.bincount(idx[y0:y1, x0:x1][a], minlength=len(cores_pal))
            esc = cont * escuro
            k = int(esc.argmax()) if esc.sum() >= 0.30 * a.sum() else int(cont.argmax())
            fp[x, y] = tuple(int(c) for c in cores_pal[k]) + (255,)
    quadro = Image.new("RGBA", (qw, qh), (0, 0, 0, 0))
    quadro.paste(fig, ((qw - nw) // 2, qh - nh - 1), fig)
    # contorno de 1 px fora da silhueta
    a = np.array(quadro.getchannel("A")) > 0
    viz = np.zeros_like(a)
    viz[1:, :] |= a[:-1, :]; viz[:-1, :] |= a[1:, :]; viz[:, 1:] |= a[:, :-1]; viz[:, :-1] |= a[:, 1:]
    qp = quadro.load()
    for y, x in zip(*np.nonzero(viz & ~a)):
        qp[int(x), int(y)] = CONTORNO + (255,)
    return quadro


def nitida(fig, qw, qh, escala, base=1, cores=160, vezes=3):
    """Versão _hd: a mesma figura com `vezes` mais detalhe, no mesmo lugar da versão qw x qh feita com `escala`."""
    import numpy as np
    a = np.array(fig.convert("RGBA")).astype(np.float32)
    al = np.where(a[..., 3:] >= 110, 1.0, 0.0)
    nw, nh = max(1, round(fig.width * escala * vezes)), max(1, round(fig.height * escala * vezes))
    red = lambda m: np.array(Image.fromarray(m.astype(np.float32), "F").resize((nw, nh), Image.BOX if escala * vezes < 1 else Image.BICUBIC))
    alfa = red(al[..., 0])
    rgb = np.dstack([red(a[..., i] * al[..., 0]) for i in range(3)]) / np.maximum(alfa, 0.05)[..., None]
    cheio = alfa >= 0.5
    # resto do fundo verde na beirada: tira o excesso de verde
    beira = cheio & ~_miolo(cheio, 2)
    lim = np.maximum(rgb[..., 0], rgb[..., 2]) + 12
    rgb[..., 1] = np.where(beira & (rgb[..., 1] > lim + 40), lim, rgb[..., 1])
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(0.8, 60, 0))
    x = np.array(im)
    x[~cheio] = CONTORNO
    im = Image.fromarray(x).quantize(cores, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    fora = np.zeros((qh * vezes, qw * vezes), bool)
    y0, x0 = qh * vezes - nh - vezes * base, (qw * vezes - nw) // 2
    sy, sx = max(0, -y0), max(0, -x0)
    parte = cheio[sy:, sx:][: qh * vezes - max(0, y0), : qw * vezes - max(0, x0)]
    fora[max(0, y0): max(0, y0) + parte.shape[0], max(0, x0): max(0, x0) + parte.shape[1]] = parte
    out = np.zeros((qh * vezes, qw * vezes, 4), np.uint8)
    out[max(0, y0): max(0, y0) + parte.shape[0], max(0, x0): max(0, x0) + parte.shape[1], :3] = np.array(im)[sy:, sx:][: parte.shape[0], : parte.shape[1]]
    viz = np.zeros_like(fora)
    viz[1:] |= fora[:-1]; viz[:-1] |= fora[1:]; viz[:, 1:] |= fora[:, :-1]; viz[:, :-1] |= fora[:, 1:]
    out[viz & ~fora, :3] = CONTORNO
    out[..., 3] = np.where(fora | viz, 255, 0)
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


def _miolo(m, n):
    import numpy as np
    for _ in range(n):
        p = np.pad(m, 1)
        m = m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m


def dobrar(im):
    """Scale2x: dobra o desenho arredondando as escadinhas, sem inventar cor."""
    w, h = im.size
    q = lambda x, y: im.getpixel((min(w - 1, max(0, x)), min(h - 1, max(0, y))))
    out = Image.new("RGBA", (w * 2, h * 2))
    for y in range(h):
        for x in range(w):
            b, d, e, f, g = q(x, y - 1), q(x - 1, y), q(x, y), q(x + 1, y), q(x, y + 1)
            n = (d if d == b else e, f if b == f else e, d if d == g else e, f if g == f else e) if b != g and d != f else (e, e, e, e)
            for k in range(4):
                out.putpixel((x * 2 + k % 2, y * 2 + k // 2), n[k])
    return out


def por_cima(im, desenha):
    """Aplica numa folha de 64x96 um desenho feito em quadros de 32x48 (gorro, tiara, pena): só o que ele muda é trocado."""
    import numpy as np
    if im.width == 96:
        return desenha(im)
    antes = im.resize((im.width // 2, im.height // 2), Image.NEAREST)
    depois = desenha(antes.copy())
    muda = (np.array(antes) != np.array(depois)).any(2).repeat(2, 0).repeat(2, 1)
    out = np.array(im)
    out[muda] = np.array(dobrar(depois))[muda]
    return Image.fromarray(out, "RGBA")


def cmd_mapa(img, id_, qw, qh, cores, altura=None, colunas=3, usar=(0, 1, 2)):
    im = limpar_aviso(Image.open(img)).convert("RGBA")
    cels = [[recortar(remover_verde(linha[c])) for c in usar] for linha in grade(im, colunas, 3)]
    # escala pelo tamanho do quadro da grade: um adulto (80% da altura do quadro, como pede
    # o pedido do ChatGPT) enche o quadro do jogo; uma criança (65%) fica menor, como no anime.
    # Se alguma figura vier grande demais, reduz para caber.
    alt = max(c.height for linha in cels for c in linha)
    larg = max(c.width for linha in cels for c in linha)
    escala = min((qh - 2) / (im.height / 3 * 0.80), (qh - 2) / alt, (qw - 2) / larg)
    if altura:
        escala = min(qh * altura / alt, (qw - 2) / larg)
    if colunas != 3:
        escala = min(qh * (altura or 0.85) / alt, (qw - 2) / larg)
    # cada quadro sai com o dobro do detalhe (32x48 vira 64x96); o jogo desenha no mesmo tamanho
    folha = Image.new("RGBA", (qw * 6, qh * 8), (0, 0, 0, 0))
    linhas = [cels[0], cels[1], [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cels[1]], cels[2]]
    for l, linha in enumerate(linhas):
        for q, cel in enumerate(linha):
            folha.paste(nitida(cel, qw, qh, escala, cores=64, vezes=2), (q * qw * 2, l * qh * 2))
    salvar_com_pele(folha, os.path.join(PASTA_MAPA, f"{id_}.png"))


def apagar_grade(im):
    """Pinta de verde as linhas retas de grade (colunas/linhas quase inteiras sem verde)."""
    im = im.convert("RGB")
    w, h = im.size
    px = im.load()
    verde = lambda p: p[1] > 150 and p[1] - max(p[0], p[2]) > 80
    for x in range(w):
        if sum(1 for y in range(0, h, 4) if not verde(px[x, y])) > 0.97 * (h / 4):
            for y in range(h):
                px[x, y] = (0, 255, 0)
    for y in range(h):
        if sum(1 for x in range(0, w, 4) if not verde(px[x, y])) > 0.97 * (w / 4):
            for x in range(w):
                px[x, y] = (0, 255, 0)
    return im


def cmd_mapa_auto(img, id_, qw, qh, cores, altura=None, perfil="esquerda", quadros_perfil=None,
                  linhas_folha=3, linha_perfil=1):
    """Sprites do mapa em qualquer arranjo: acha as figuras, agrupa em 3 linhas (frente,
    perfil, costas) e escolhe em cada linha o quadro parado e dois passos."""
    im = remover_verde(apagar_grade(limpar_aviso(Image.open(img))).convert("RGBA"))
    caixas = figuras(im, area_min=0.004)
    caixas.sort(key=lambda c: (c[1] + c[3]) / 2)
    cys = [(c[1] + c[3]) / 2 for c in caixas]
    saltos = sorted(range(1, len(cys)), key=lambda i: cys[i] - cys[i - 1])[-(linhas_folha - 1):]
    cortes = [0] + sorted(saltos) + [len(caixas)]
    todas = [sorted(caixas[cortes[k]:cortes[k + 1]], key=lambda c: c[0]) for k in range(linhas_folha)]
    # folhas de 4 linhas (frente, perfil, outro perfil, costas): usa frente, um perfil e costas
    linhas = [todas[0], todas[linha_perfil], todas[-1]]
    print("figuras por linha:", [len(l) for l in linhas])
    cels = []
    for k, l in enumerate(linhas):
        # quadros cortados (pela borda da imagem ou pelo aviso do ChatGPT) ficam de fora
        alt_max = max(c[3] - c[1] for c in l)
        l = [c for c in l if c[3] - c[1] >= 0.93 * alt_max]
        n = len(l)
        idx = [0, 1, 2] if n <= 3 else [0, n // 2, n - 1]
        if k == 1 and quadros_perfil:  # quando um quadro do perfil vem virado ao contrário
            idx = list(quadros_perfil)
        cels.append([recortar(maior_pedaco(im.crop(l[min(i, n - 1)]))) for i in idx])
    if perfil == "direita":
        cels[1] = [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cels[1]]
    alt = max(c.height for linha in cels for c in linha)
    larg = max(c.width for linha in cels for c in linha)
    escala = min(qh * (altura or 0.85) / alt, (qw - 2) / larg)
    # cada quadro sai com o dobro do detalhe (32x48 vira 64x96); o jogo desenha no mesmo tamanho
    folha = Image.new("RGBA", (qw * 6, qh * 8), (0, 0, 0, 0))
    ordem = [cels[0], cels[1], [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cels[1]], cels[2]]
    for l, linha in enumerate(ordem):
        for q, cel in enumerate(linha):
            folha.paste(nitida(cel, qw, qh, escala, cores=64, vezes=2), (q * qw * 2, l * qh * 2))
    salvar_com_pele(folha, os.path.join(PASTA_MAPA, f"{id_}.png"))


def virar_cabeca(fig, fim):
    """Espelha só a cabeça (do topo até a linha 'fim', em fração da altura), mantendo o
    pescoço no lugar: conserta perfil com o corpo para um lado e o rosto para o outro."""
    y1 = int(fig.height * fim)
    a = fig.getchannel("A").load()

    def centro(y):
        xs = [x for x in range(fig.width) if a[x, y] > 100]
        return (min(xs) + max(xs)) / 2 if xs else fig.width / 2

    pescoco_corpo = centro(min(fig.height - 1, y1 + 3))
    pescoco_cab = centro(y1 - 3)
    cab = fig.crop((0, 0, fig.width, y1)).transpose(Image.FLIP_LEFT_RIGHT)
    desloc = int(round(pescoco_corpo - (fig.width - 1 - pescoco_cab)))
    larg = fig.width + abs(desloc)
    nova = Image.new("RGBA", (larg, fig.height), (0, 0, 0, 0))
    base_x = abs(desloc) if desloc < 0 else 0
    corpo = fig.copy()
    corpo.paste((0, 0, 0, 0), (0, 0, fig.width, y1))
    nova.alpha_composite(corpo, (base_x, 0))
    nova.alpha_composite(cab, (base_x + desloc, 0))
    return recortar(nova)


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(1)
    modo, img, id_ = sys.argv[1], sys.argv[2], sys.argv[3]
    global COM_PELE
    COM_PELE = id_.startswith("protagonista") or id_.startswith("traje_")  # trajes também levam o tom
    resto = [a for a in sys.argv[4:] if not a.startswith("--")]
    opc = dict(a[2:].split("=", 1) for a in sys.argv[4:] if a.startswith("--") and "=" in a)
    if modo == "referencia":
        cmd_referencia(img, id_)
    elif modo == "virar-cabeca":
        # img = arquivo já recortado (ex.: jogo/arte/personagens/lina_perfil.png)
        fig = virar_cabeca(Image.open(img).convert("RGBA"), float(opc.get("fim", "0.26")))
        if opc.get("espelhar", "sim") == "sim":
            fig = fig.transpose(Image.FLIP_LEFT_RIGHT)
        f = 512 / fig.height
        salvar_com_pele(fig.resize((max(1, round(fig.width * f)), 512), Image.LANCZOS), img)
    elif modo == "mapa-auto":
        qw, qh = (int(v) for v in opc.get("quadro", "32x48").split("x"))
        cmd_mapa_auto(img, id_, qw, qh, int(opc.get("cores", "24")),
                      float(opc["altura"]) if "altura" in opc else None, opc.get("perfil", "esquerda"),
                      tuple(int(v) for v in opc["quadros-perfil"].split(",")) if "quadros-perfil" in opc else None,
                      int(opc.get("linhas", "3")), int(opc.get("linha-perfil", "1")))
    elif modo == "retratos-auto":
        cmd_retratos_auto(img, id_, resto,
                          tuple(int(v) for v in opc["grade"].split("x")) if "grade" in opc else None)
    elif modo == "retratos":
        cmd_retratos(img, id_, resto or ["neutro", "feliz", "determinado", "surpreso"])
    elif modo == "mapa":
        qw, qh = (int(v) for v in opc.get("quadro", "32x48").split("x"))
        usar = tuple(int(v) for v in opc.get("usar", "0,1,2").split(","))
        cmd_mapa(img, id_, qw, qh, int(opc.get("cores", "24")),
                 float(opc["altura"]) if "altura" in opc else None,
                 int(opc.get("colunas", "3")), usar)
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
