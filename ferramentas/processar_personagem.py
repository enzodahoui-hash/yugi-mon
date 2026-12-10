#!/usr/bin/env python3
"""Transforma as imagens de personagem do ChatGPT (fundo verde #00FF00) em arquivos do jogo.

Uso:
  python3 ferramentas/processar_personagem.py referencia <imagem> <id>
      -> jogo/arte/personagens/<id>_frente.png, _perfil.png, _costas.png (altura 512)
  python3 ferramentas/processar_personagem.py retratos <imagem> <id> [exp1 exp2 exp3 exp4]
      -> jogo/arte/personagens/<id>_<exp>.png (256x256); padrão: neutro feliz determinado surpreso
  python3 ferramentas/processar_personagem.py mapa <imagem> <id> [--quadro=32x48] [--cores=24]
      -> jogo/arte/mapa/<id>.png: folha de pixel art 3 colunas x 4 linhas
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
            if not borda and len(bloco) < minimo and media < 170:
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


def maior_pedaco(im, alfa_min=60):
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
        if len(pts) == maior or len(pts) >= max(1500, 0.04 * maior):
            for x, y in pts:
                o[x, y] = px[x, y]
    return out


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


def cmd_mapa(img, id_, qw, qh, cores, altura=None):
    im = limpar_aviso(Image.open(img)).convert("RGBA")
    cels = [[recortar(remover_verde(c)) for c in linha] for linha in grade(im, 3, 3)]
    # escala pelo tamanho do quadro da grade: um adulto (80% da altura do quadro, como pede
    # o pedido do ChatGPT) enche o quadro do jogo; uma criança (65%) fica menor, como no anime.
    # Se alguma figura vier grande demais, reduz para caber.
    alt = max(c.height for linha in cels for c in linha)
    larg = max(c.width for linha in cels for c in linha)
    escala = min((qh - 2) / (im.height / 3 * 0.80), (qh - 2) / alt, (qw - 2) / larg)
    if altura:
        escala = min(qh * altura / alt, (qw - 2) / larg)
    folha = Image.new("RGBA", (qw * 3, qh * 4), (0, 0, 0, 0))
    linhas = [cels[0], cels[1], [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cels[1]], cels[2]]
    for l, linha in enumerate(linhas):
        for q, cel in enumerate(linha):
            folha.paste(pixelizar(cel, qw, qh, escala, cores), (q * qw, l * qh))
    salvar_com_pele(folha, os.path.join(PASTA_MAPA, f"{id_}.png"))


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(1)
    modo, img, id_ = sys.argv[1], sys.argv[2], sys.argv[3]
    global COM_PELE
    COM_PELE = id_.startswith("protagonista")
    resto = [a for a in sys.argv[4:] if not a.startswith("--")]
    opc = dict(a[2:].split("=", 1) for a in sys.argv[4:] if a.startswith("--") and "=" in a)
    if modo == "referencia":
        cmd_referencia(img, id_)
    elif modo == "retratos":
        cmd_retratos(img, id_, resto or ["neutro", "feliz", "determinado", "surpreso"])
    elif modo == "mapa":
        qw, qh = (int(v) for v in opc.get("quadro", "32x48").split("x"))
        cmd_mapa(img, id_, qw, qh, int(opc.get("cores", "24")),
                 float(opc["altura"]) if "altura" in opc else None)
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
