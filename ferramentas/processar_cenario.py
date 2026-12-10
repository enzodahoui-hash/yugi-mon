#!/usr/bin/env python3
"""Transforma imagens do ChatGPT (fundo verde #00FF00) em peças de cenário do jogo.

Uso:
  processar_cenario.py predio  <imagem> <id> <largura_tiles> <altura_tiles> [--cores=32]
      -> jogo/arte/mapa/<id>.png  (pixel art, 1 tile = 16 px, base alinhada embaixo)
  processar_cenario.py casas   <imagem> <reino>
      -> jogo/arte/mapa/casa_<reino>_0..2.png  (64x64 cada)
  processar_cenario.py objetos <imagem> <reino> [nome1 nome2 ...]
      -> jogo/arte/mapa/obj_<reino>_<n>.png  (16x16, ou 16x32 se o objeto for alto)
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
    im = Image.open(caminho).convert("RGBA")
    im = pp.limpar_aviso(im)
    return pp.remover_verde(im)


def encaixar(fig, qw, qh, cores):
    """Reduz a figura (já recortada) para caber em qw x qh, com 1 px de margem
    para o contorno, base encostada embaixo."""
    fig = pp.recortar(fig)
    escala = min((qw - 2) / fig.width, (qh - 2) / fig.height)
    return pp.pixelizar(fig, qw, qh, escala, cores)


def cmd_predio(img, id_, w, h, cores=32):
    im = abrir_recortado(img)
    fig = pp.maior_pedaco(pp.recortar(im))
    out = encaixar(fig, w * TILE, h * TILE, cores)
    pp.salvar(out, os.path.join(MAPA, id_ + ".png"))


def _figuras_ordenadas(im, area_min):
    """Figuras da esquerda para a direita, de cima para baixo (linha a linha)."""
    caixas = pp.figuras(im, area_min=area_min)
    if not caixas:
        return []
    alt = max(c[3] - c[1] for c in caixas)
    caixas.sort(key=lambda c: (round(c[1] / (alt * 0.6)), c[0]))
    return [pp.maior_pedaco(pp.recortar(im.crop(c))) for c in caixas]


def cmd_casas(img, reino, cores=28):
    im = abrir_recortado(img)
    figs = _figuras_ordenadas(im, 0.03)[:3]
    # mesma escala para as três (a porta tem o mesmo tamanho)
    escala = min(min(62 / f.width, 62 / f.height) for f in figs)
    for i, f in enumerate(figs):
        out = pp.pixelizar(f, 64, 64, escala, cores)
        pp.salvar(out, os.path.join(MAPA, f"casa_{reino}_{i}.png"))


def cmd_objetos(img, reino, nomes, cores=20):
    im = abrir_recortado(img)
    figs = _figuras_ordenadas(im, 0.004)[:9]
    for i, f in enumerate(figs):
        alto = f.height / max(1, f.width) > 1.4
        qw, qh = (TILE, TILE * 2) if alto else (TILE, TILE)
        nome = nomes[i] if i < len(nomes) else str(i)
        pp.salvar(encaixar(f, qw, qh, cores), os.path.join(MAPA, f"obj_{reino}_{nome}.png"))


def cobrir(im, w=1280, h=720):
    """Redimensiona cobrindo w x h e corta o excesso pelo centro."""
    im = im.convert("RGB")
    esc = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * esc), round(im.height * esc)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def cmd_tela(img, pasta, id_):
    im = pp.limpar_aviso(Image.open(img).convert("RGBA"))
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
        cmd_predio(img, id_, int(a[3]), int(a[4]), int(op.get("cores", 32)))
    elif modo == "casas":
        cmd_casas(img, id_)
    elif modo == "objetos":
        cmd_objetos(img, id_, a[3:])
    elif modo == "batalha":
        cmd_tela(img, "batalha", id_)
    elif modo == "arte":
        cmd_tela(img, "reinos", id_)
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
