#!/usr/bin/env python3
"""Transforma as imagens de personagem do ChatGPT (fundo verde #00FF00) em arquivos do jogo.

Uso:
  python3 ferramentas/processar_personagem.py referencia <imagem> <id>
      -> jogo/arte/personagens/<id>_frente.png, _perfil.png, _costas.png (altura 512)
  python3 ferramentas/processar_personagem.py retratos <imagem> <id> [exp1 exp2 exp3 exp4]
      -> jogo/arte/personagens/<id>_<exp>.png (256x256); padrão: neutro feliz determinado surpreso
  python3 ferramentas/processar_personagem.py mapa <imagem> <id> [--quadro=24x36] [--cores=24]
      -> jogo/arte/mapa/<id>.png: folha de pixel art 3 colunas x 4 linhas
         (linhas: baixo, esquerda, direita (espelho da esquerda), cima)

A imagem de mapa deve ser uma grade 3x3: linha 1 de frente, linha 2 de perfil
para a esquerda, linha 3 de costas; colunas: parado, passo, passo.
"""
import os
import sys
from collections import deque
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_PERS = os.path.join(RAIZ, "jogo", "arte", "personagens")
PASTA_MAPA = os.path.join(RAIZ, "jogo", "arte", "mapa")


def remover_verde(im):
    """Fundo verde chapado -> transparente, com borda suave e sem 'halo' verde."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            verde = g - max(r, b)
            if verde > 90 and g > 140:
                px[x, y] = (0, 0, 0, 0)
            elif verde > 35:
                # borda (inclusive onde o contorno escuro encosta no verde):
                # parcialmente transparente e sem o verde vazando
                alfa = max(0, min(255, int(255 * (90 - verde) / 55)))
                px[x, y] = (r, max(r, b), b, min(a, alfa))
            elif verde > 8:
                px[x, y] = (r, max(r, b) + 4, b, a)
    return im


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
    im = remover_verde(Image.open(img))
    for nome, fig in zip(("frente", "perfil", "costas"), componentes_por_terco(im)):
        f = 512 / fig.height
        salvar(fig.resize((max(1, round(fig.width * f)), 512), Image.LANCZOS), os.path.join(PASTA_PERS, f"{id_}_{nome}.png"))


def cmd_retratos(img, id_, exps):
    im = Image.open(img).convert("RGBA")
    cels = [c for linha in grade(im, 2, 2) for c in linha]
    for exp, cel in zip(exps, cels):
        cel = recortar(remover_verde(cel))
        lado = max(cel.size)
        q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
        q.paste(cel, ((lado - cel.width) // 2, lado - cel.height))
        salvar(q.resize((256, 256), Image.LANCZOS), os.path.join(PASTA_PERS, f"{id_}_{exp}.png"))


def pixelizar(cel, qw, qh, escala, cores):
    """Reduz a figura para o quadro de pixel art: pés embaixo, centralizada, alfa binário, paleta curta."""
    nova = cel.resize((max(1, round(cel.width * escala)), max(1, round(cel.height * escala))), Image.LANCZOS)
    quadro = Image.new("RGBA", (qw, qh), (0, 0, 0, 0))
    quadro.paste(nova, ((qw - nova.width) // 2, qh - nova.height - 1), nova)
    alfa = quadro.getchannel("A").point(lambda a: 255 if a >= 110 else 0)
    rgb = quadro.convert("RGB").quantize(colors=cores, method=Image.Quantize.MEDIANCUT).convert("RGB")
    rgb.putalpha(alfa)
    return rgb


def cmd_mapa(img, id_, qw, qh, cores):
    im = Image.open(img).convert("RGBA")
    cels = [[recortar(remover_verde(c)) for c in linha] for linha in grade(im, 3, 3)]
    # escala pelo tamanho do quadro da grade: um adulto (80% da altura do quadro, como pede
    # o pedido do ChatGPT) enche o quadro do jogo; uma criança (65%) fica menor, como no anime.
    # Se alguma figura vier grande demais, reduz para caber.
    alt = max(c.height for linha in cels for c in linha)
    larg = max(c.width for linha in cels for c in linha)
    escala = min((qh - 2) / (im.height / 3 * 0.80), (qh - 2) / alt, (qw - 2) / larg)
    folha = Image.new("RGBA", (qw * 3, qh * 4), (0, 0, 0, 0))
    linhas = [cels[0], cels[1], [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cels[1]], cels[2]]
    for l, linha in enumerate(linhas):
        for q, cel in enumerate(linha):
            folha.paste(pixelizar(cel, qw, qh, escala, cores), (q * qw, l * qh))
    salvar(folha, os.path.join(PASTA_MAPA, f"{id_}.png"))


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(1)
    modo, img, id_ = sys.argv[1], sys.argv[2], sys.argv[3]
    resto = [a for a in sys.argv[4:] if not a.startswith("--")]
    opc = dict(a[2:].split("=", 1) for a in sys.argv[4:] if a.startswith("--") and "=" in a)
    if modo == "referencia":
        cmd_referencia(img, id_)
    elif modo == "retratos":
        cmd_retratos(img, id_, resto or ["neutro", "feliz", "determinado", "surpreso"])
    elif modo == "mapa":
        qw, qh = (int(v) for v in opc.get("quadro", "24x36").split("x"))
        cmd_mapa(img, id_, qw, qh, int(opc.get("cores", "24")))
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
