#!/usr/bin/env python3
"""Transforma imagens do ChatGPT (fundo verde #00FF00) em peças de cenário do jogo.

Uso:
  processar_cenario.py predio  <imagem> <id> <largura_tiles> <altura_tiles> [--cores=32] [--hd]
      --hd também salva <id>_hd.png com 48 px por tile (prédios grandes ficam nítidos)
      -> jogo/arte/mapa/<id>.png  (pixel art, 1 tile = 16 px, base alinhada embaixo)
  processar_cenario.py casas   <imagem> <reino>
      -> jogo/arte/mapa/casa_<reino>_0..2.png  (64x64 cada)
  processar_cenario.py objetos <imagem> <reino> [nome1 nome2 ...]
      -> jogo/arte/mapa/obj_<reino>_<n>.png  (16x16, ou 16x32 se o objeto for alto)
  processar_cenario.py moveis  <imagem> <grupo> <9 nomes> [--tile=100]
      -> jogo/arte/mapa/obj_int_<grupo>_<nome>.png  (todos na mesma escala: --tile px da imagem = 16 px)
  processar_cenario.py sala    <imagem> <id> <largura_tiles> <altura_tiles> [--cores=48]
      -> jogo/arte/interiores/<id>.png  (casca da sala vazia, largura*16 x altura*16)
  processar_cenario.py batalha <imagem> <reino>
      -> jogo/arte/batalha/<reino>.png  (pintura 1280x720, usada atrás das criaturas)
  processar_cenario.py arte    <imagem> <id>
      -> jogo/arte/reinos/<id>.png  (ilustração 1280x720: conceito, mapa-múndi)
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import processar_personagem as pp  # noqa: E402

RAIZ = pp.RAIZ
MAPA = pp.PASTA_MAPA
TILE = 16


def abrir_recortado(caminho):
    im = desfazer_selecao(Image.open(caminho)).convert("RGBA")
    im = pp.limpar_aviso(im)
    return pp.remover_verde(im)


def encaixar(fig, qw, qh, cores):
    """Reduz a figura (já recortada) para caber em qw x qh, com 1 px de margem
    para o contorno, base encostada embaixo."""
    fig = pp.recortar(fig)
    escala = min((qw - 2) / fig.width, (qh - 2) / fig.height)
    return pp.pixelizar(fig, qw, qh, escala, cores)


def nitida(fig, qw, qh, escala, base=1, cores=160):
    """Versão _hd: a mesma figura com o triplo do detalhe, no mesmo lugar da versão qw x qh feita com `escala`."""
    import numpy as np
    from PIL import ImageFilter
    a = np.array(fig.convert("RGBA")).astype(np.float32)
    al = np.where(a[..., 3:] >= 110, 1.0, 0.0)
    nw, nh = max(1, round(fig.width * escala * 3)), max(1, round(fig.height * escala * 3))
    red = lambda m: np.array(Image.fromarray(m.astype(np.float32), "F").resize((nw, nh), Image.BOX if escala * 3 < 1 else Image.BICUBIC))
    alfa = red(al[..., 0])
    rgb = np.dstack([red(a[..., i] * al[..., 0]) for i in range(3)]) / np.maximum(alfa, 0.05)[..., None]
    cheio = alfa >= 0.5
    # resto do fundo verde na beirada: tira o excesso de verde
    beira = cheio & ~_miolo(cheio, 2)
    lim = np.maximum(rgb[..., 0], rgb[..., 2]) + 12
    rgb[..., 1] = np.where(beira & (rgb[..., 1] > lim + 40), lim, rgb[..., 1])
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(0.8, 60, 0))
    x = np.array(im)
    x[~cheio] = pp.CONTORNO
    im = Image.fromarray(x).quantize(cores, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    fora = np.zeros((qh * 3, qw * 3), bool)
    y0, x0 = qh * 3 - nh - 3 * base, (qw * 3 - nw) // 2
    sy, sx = max(0, -y0), max(0, -x0)
    parte = cheio[sy:, sx:][: qh * 3 - max(0, y0), : qw * 3 - max(0, x0)]
    fora[max(0, y0): max(0, y0) + parte.shape[0], max(0, x0): max(0, x0) + parte.shape[1]] = parte
    out = np.zeros((qh * 3, qw * 3, 4), np.uint8)
    out[max(0, y0): max(0, y0) + parte.shape[0], max(0, x0): max(0, x0) + parte.shape[1], :3] = np.array(im)[sy:, sx:][: parte.shape[0], : parte.shape[1]]
    viz = np.zeros_like(fora)
    viz[1:] |= fora[:-1]; viz[:-1] |= fora[1:]; viz[:, 1:] |= fora[:, :-1]; viz[:, :-1] |= fora[:, 1:]
    out[viz & ~fora, :3] = pp.CONTORNO
    out[..., 3] = np.where(fora | viz, 255, 0)
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


def _miolo(m, n):
    import numpy as np
    for _ in range(n):
        p = np.pad(m, 1)
        m = m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m


def desfazer_selecao(im):
    """O Flow clareia (mistura com branco) a área selecionada com o mouse. Acha o
    retângulo onde o verde do fundo ficou mais claro e desfaz a mistura ali."""
    im = im.convert("RGB")
    px = im.load()
    w, h = im.size
    br, bg_, bb = px[2, 2]
    claro = lambda p: (p[1] > 225 and p[0] - br > 10 and p[2] - bb > 10
                       and p[0] < 130 and p[2] < 130 and abs(p[0] - p[2]) < 25)
    # maior mancha conexa de fundo clareado (em passos de 2 px): o retângulo dela é a seleção
    gw, gh = w // 2, h // 2
    m = bytearray(gw * gh)
    for y in range(gh):
        for x in range(gw):
            if claro(px[x * 2, y * 2]):
                m[y * gw + x] = 1
    comps = []
    for k in range(gw * gh):
        if m[k] != 1:
            continue
        pilha, n = [k], 0
        m[k] = 2
        xa, ya, xb, yb = gw, gh, 0, 0
        while pilha:
            q = pilha.pop()
            n += 1
            qx, qy = q % gw, q // gw
            xa, xb, ya, yb = min(xa, qx), max(xb, qx), min(ya, qy), max(yb, qy)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = qx + dx, qy + dy
                if 0 <= nx < gw and 0 <= ny < gh and m[ny * gw + nx] == 1:
                    m[ny * gw + nx] = 2
                    pilha.append(ny * gw + nx)
        comps.append((n, xa * 2, ya * 2, xb * 2 + 2, yb * 2 + 2))
    if not comps or max(c[0] for c in comps) < 1200:
        return im
    maior = max(c[0] for c in comps)
    # a casa no meio parte o fundo clareado em pedaços: junta os pedaços grandes
    grandes = [c for c in comps if c[0] >= maior * 0.15]
    x0, y0 = min(c[1] for c in grandes), min(c[2] for c in grandes)
    x1, y1 = max(c[3] for c in grandes), max(c[4] for c in grandes)
    dentro = [px[x, y] for y in range(y0, y1, 3) for x in range(x0, x1, 3) if claro(px[x, y])]
    rb = sorted(p[0] for p in dentro)[len(dentro) // 2]
    fora = px[2, 2]
    a = max(0.02, min(0.6, (rb - fora[0]) / max(1, 255 - fora[0])))
    for y in range(max(0, y0 - 2), min(h, y1 + 3)):
        for x in range(max(0, x0 - 2), min(w, x1 + 3)):
            r, g, b = px[x, y]
            px[x, y] = tuple(max(0, min(255, round((c - 255 * a) / (1 - a)))) for c in (r, g, b))
    print("seleção desfeita", (x0, y0, x1, y1), "a=%.2f" % a)
    return im


def cmd_predio(img, id_, w, h, cores=32, hd=False):
    im = abrir_recortado(img)
    fig = pp.maior_pedaco(pp.recortar(im))
    out = encaixar(fig, w * TILE, h * TILE, cores)
    pp.salvar(out, os.path.join(MAPA, id_ + ".png"))
    if hd:
        # versão nítida: 48 px por tile (o jogo desenha em escala 1 no mesmo espaço da normal)
        pp.salvar(encaixar(fig, w * TILE * 3, h * TILE * 3, 96), os.path.join(MAPA, id_ + "_hd.png"))


def _figuras_ordenadas(im, area_min):
    """Figuras da esquerda para a direita, de cima para baixo (linha a linha)."""
    caixas = pp.figuras(im, area_min=area_min)
    if not caixas:
        return []
    alt = max(c[3] - c[1] for c in caixas)
    caixas.sort(key=lambda c: (round(c[1] / (alt * 0.6)), c[0]))
    return [pp.maior_pedaco(pp.recortar(im.crop(c))) for c in caixas]


def cmd_casas(img, reino, cores=28, inicio=0):
    im = abrir_recortado(img)
    figs = _figuras_ordenadas(im, 0.03)[:3]
    # mesma escala para as três (a porta tem o mesmo tamanho)
    escala = min(min(62 / f.width, 62 / f.height) for f in figs)
    for i, f in enumerate(figs):
        out = pp.pixelizar(f, 64, 64, escala, cores)
        pp.salvar(out, os.path.join(MAPA, f"casa_{reino}_{inicio + i}.png"))
        pp.salvar(nitida(f, 64, 64, escala), os.path.join(MAPA, f"casa_{reino}_{inicio + i}_hd.png"))


def cmd_objetos(img, reino, nomes, cores=20):
    im = abrir_recortado(img)
    if len(nomes) == 9:
        # folha 3x3: cada figura vai para a casa da grade onde está o centro dela
        caixas = sorted(pp.figuras(im, area_min=0.004), key=lambda c: -(c[2] - c[0]) * (c[3] - c[1]))
        celula = {}
        for c in caixas:
            k = (min(2, (c[1] + c[3]) * 3 // (2 * im.height)), min(2, (c[0] + c[2]) * 3 // (2 * im.width)))
            celula.setdefault(k, c)
        figs = [pp.maior_pedaco(pp.recortar(im.crop(celula[k]))) for k in sorted(celula)]
    else:
        figs = _figuras_ordenadas(im, 0.004)[: max(9, len(nomes))]
    for i, f in enumerate(figs):
        alto = f.height / max(1, f.width) > 1.4
        qw, qh = (TILE, TILE * 2) if alto else (TILE, TILE)
        nome = nomes[i] if i < len(nomes) else str(i)
        pp.salvar(encaixar(f, qw, qh, cores), os.path.join(MAPA, f"obj_{reino}_{nome}.png"))
        f = pp.recortar(f)
        pp.salvar(nitida(f, qw, qh, min((qw - 2) / f.width, (qh - 2) / f.height)), os.path.join(MAPA, f"obj_{reino}_{nome}_hd.png"))


def _figuras_3x3(im):
    """Folha 3x3: uma figura por casa da grade, na ordem de leitura."""
    # Junta todas as figuras da mesma casa: um móvel pode ter partes soltas
    # (cristal flutuando sobre o pedestal, lenha ao lado da tela da lareira).
    celula = {}
    for c in pp.figuras(im, area_min=0.0015):
        k = (min(2, (c[1] + c[3]) * 3 // (2 * im.height)), min(2, (c[0] + c[2]) * 3 // (2 * im.width)))
        celula.setdefault(k, []).append(c)
    figs = []
    for k in sorted(celula):
        cs = celula[k]
        caixa = (min(c[0] for c in cs), min(c[1] for c in cs), max(c[2] for c in cs), max(c[3] for c in cs))
        f = pp.recortar(im.crop(caixa))
        figs.append(pp.maior_pedaco(f) if len(cs) == 1 else f)
    return figs


def cmd_moveis(img, grupo, nomes, px_tile=100, cores=24):
    """Móveis de interior: todos da folha na MESMA escala (px_tile pixels da imagem = 1 tile de 16 px),
    para a cadeira ter 1 tile e a estante 2x3 tiles, como na folha."""
    im = abrir_recortado(img)
    figs = _figuras_3x3(im) if len(nomes) == 9 else _figuras_ordenadas(im, 0.004)
    esc = TILE / px_tile
    for i, f in enumerate(figs):
        f = pp.recortar(f)
        qw, qh = round(f.width * esc) + 2, round(f.height * esc) + 2
        nome = nomes[i] if i < len(nomes) else str(i)
        caminho = os.path.join(MAPA, f"obj_int_{grupo}_{nome}.png")
        pp.salvar(pp.pixelizar(f, qw, qh, esc, cores), caminho)
        print(f"  {nome}: {qw}x{qh} px ({qw / TILE:.1f} x {qh / TILE:.1f} tiles)")


def cmd_sala(img, id_, w, h, cores=48):
    """Casca de interior (sala vazia pintada): cobre a proporção w:h, reduz para w*16 x h*16 e
    diminui a paleta. Salva em jogo/arte/interiores/<id>.png."""
    im = cobrir_aviso(Image.open(img).convert("RGB"))
    W, H = w * TILE, h * TILE
    # o Flow costuma deixar uma moldura escura lisa em volta da sala: corta até onde a sala começa
    px = im.load()
    fundo = px[3, 3]
    longe = lambda q: sum(abs(q[i] - fundo[i]) for i in range(3)) > 45
    cols = [x for x in range(im.width) if sum(longe(px[x, y]) for y in range(0, im.height, 4)) > im.height * 0.08 / 4]
    lins = [y for y in range(im.height) if sum(longe(px[x, y]) for x in range(0, im.width, 4)) > im.width * 0.08 / 4]
    if cols and lins and (cols[-1] - cols[0]) > im.width * 0.6 and (lins[-1] - lins[0]) > im.height * 0.6:
        im = im.crop((cols[0], lins[0], cols[-1] + 1, lins[-1] + 1))
    esc = max(W / im.width, H / im.height)
    im = im.resize((max(W, round(im.width * esc)), max(H, round(im.height * esc))), Image.BOX)
    x, y = (im.width - W) // 2, (im.height - H) // 2
    im = im.crop((x, y, x + W, y + H))
    # cores=0 mantém as cores; o octree guarda melhor pontos pequenos e saturados (cristais, runas) que o mediancut
    if cores > 0:
        im = im.quantize(colors=cores, method=Image.Quantize.FASTOCTREE).convert("RGB")
    destino = os.path.join(RAIZ, "jogo", "arte", "interiores")
    os.makedirs(destino, exist_ok=True)
    im.save(os.path.join(destino, id_ + ".png"))
    print("ok", os.path.join(destino, id_ + ".png"), im.size)


def cobrir(im, w=1280, h=720):
    """Redimensiona cobrindo w x h e corta o excesso pelo centro."""
    im = im.convert("RGB")
    esc = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * esc), round(im.height * esc)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def cobrir_aviso(im):
    """Cobre o aviso do Flow (pílula cinza-escura no canto de baixo à direita) com o reflexo da pintura acima."""
    # aviso "Encontrando segmentos" do Flow no canto de baixo: pílula cinza-escura.
    # Acha o retângulo dela e repete ali a pintura que está logo acima.
    px = im.load()
    w, h = im.size
    # O aviso fica sempre no mesmo canto da tela do Flow (embaixo, à direita), com cerca
    # de 210 x 34 px. Se ali houver bastante cinza-escuro neutro, cobre esse canto com o
    # reflexo da pintura logo acima.
    escuro = lambda p: max(p) < 85 and max(p) - min(p) < 16
    x0, y0 = max(0, w - 252), max(0, h - 64)
    n = sum(1 for y in range(y0, h) for x in range(x0, w) if escuro(px[x, y]))
    # o aviso pode estar meio cortado pela borda de baixo: confere também só as últimas linhas
    yb = max(0, h - 16)
    nb = sum(1 for y in range(yb, h) for x in range(x0, w) if escuro(px[x, y]))
    if n > (w - x0) * (h - y0) * 0.18 or nb > (w - x0) * (h - yb) * 0.45:
        for x in range(x0, w):
            for y in range(y0, h):
                px[x, y] = px[x, max(0, 2 * y0 - y - 1)]
        print("aviso do Flow coberto")
    return im


def cmd_tela(img, pasta, id_):
    im = cobrir_aviso(Image.open(img).convert("RGB"))
    destino = os.path.join(RAIZ, "jogo", "arte", pasta)
    os.makedirs(destino, exist_ok=True)
    cobrir(im).save(os.path.join(destino, id_ + ".png"))
    print("ok", os.path.join(destino, id_ + ".png"))


def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    op = {k[2:]: v for k, _, v in (x.partition("=") for x in sys.argv[1:] if x.startswith("--"))}
    if len(a) < 3:
        print(__doc__)
        sys.exit(1)
    modo, img, id_ = a[0], a[1], a[2]
    if modo == "predio":
        cmd_predio(img, id_, int(a[3]), int(a[4]), int(op.get("cores", 32)), "hd" in op)
    elif modo == "casas":
        cmd_casas(img, id_, inicio=int(op.get("inicio", 0)))
    elif modo == "objetos":
        cmd_objetos(img, id_, a[3:])
    elif modo == "moveis":
        cmd_moveis(img, id_, a[3:], int(op.get("tile", 100)), int(op.get("cores", 24)))
    elif modo == "sala":
        cmd_sala(img, id_, int(a[3]), int(a[4]), int(op.get("cores", 48)))
    elif modo == "batalha":
        cmd_tela(img, "batalha", id_)
    elif modo == "arte":
        cmd_tela(img, "reinos", id_)
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
