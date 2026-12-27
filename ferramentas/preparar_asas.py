"""Prepara o desenho de asas aprovado pelo dono (M5): tira o fundo liso, corta, deixa as duas metades iguais e grava no jogo.
Uso: python3 ferramentas/preparar_asas.py <imagem> <id>   (ids em jogo/data/torre_sem_fim.json → asas)"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from processar_cenario import abrir_recortado  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent / "jogo"
LARGURA = 216  # o dobro do tamanho no mapa


def preparar(im):
    im = im.crop(im.getbbox())
    # a metade mais cheia vira as duas: o jogo desenha uma de cada lado do corpo, então precisam encontrar no meio
    m = im.width // 2
    esq, dir_ = im.crop((0, 0, m, im.height)), ImageOps.mirror(im.crop((im.width - m, 0, im.width, im.height)))
    peso = lambda x: sum(x.getchannel("A").histogram()[128:])
    lado = esq if peso(esq) >= peso(dir_) else dir_
    par = Image.new("RGBA", (m * 2, im.height))
    par.paste(lado, (0, 0))
    par.paste(ImageOps.mirror(lado), (m, 0))
    alt = round(par.height * LARGURA / par.width)
    return par.resize((LARGURA, alt), Image.LANCZOS)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    ids = [a["id"] for a in json.loads((RAIZ / "data/torre_sem_fim.json").read_text(encoding="utf-8"))["asas"]]
    if sys.argv[2] not in ids:
        sys.exit("id desconhecido. Use um destes: " + ", ".join(ids))
    saida = RAIZ / "arte/mapa" / (sys.argv[2] + ".png")
    preparar(abrir_recortado(sys.argv[1])).save(saida)
    print("ok", saida)


if __name__ == "__main__":
    main()
