"""Ícones da Rotina do Mago (presente do dia, sequência, desafios, primeira vitória).

Pixel art original desenhada numa grade de 32x32 e ampliada 4x (128 px), no estilo dos
ícones de item: contorno escuro, 2 a 3 tons por cor, brilho no canto.
Uso: python ferramentas/gerar_icones_rotina.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "jogo" / "arte" / "itens"
CONTORNO = (34, 22, 44, 255)


def tela():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def salvar(im, nome):
    im.resize((128, 128), Image.NEAREST).save(SAIDA / f"{nome}.png")
    print("ok", nome)


def estrela(d, cx, cy, cor, r=2):
    d.point([(cx, cy - r), (cx, cy + r), (cx - r, cy), (cx + r, cy)], fill=cor)
    d.rectangle([cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1], fill=cor)


def calendario():
    im, d = tela()
    # folha
    d.rectangle([5, 7, 26, 28], fill=CONTORNO)
    d.rectangle([6, 8, 25, 27], fill=(244, 232, 205, 255))
    d.rectangle([6, 24, 25, 27], fill=(222, 204, 170, 255))
    # faixa de cima
    d.rectangle([6, 8, 25, 12], fill=(140, 92, 220, 255))
    d.rectangle([6, 8, 25, 9], fill=(178, 140, 255, 255))
    # argolas
    for x in (10, 21):
        d.rectangle([x - 1, 4, x + 1, 10], fill=CONTORNO)
        d.rectangle([x, 5, x, 9], fill=(250, 214, 90, 255))
    # quadradinhos dos dias
    for i in range(3):
        for j in range(2):
            x, y = 8 + i * 6, 15 + j * 5
            d.rectangle([x, y, x + 3, y + 2], fill=(205, 186, 150, 255))
    # o dia de hoje: estrela dourada
    estrela(d, 21, 21, CONTORNO, 4)
    estrela(d, 21, 21, (255, 206, 64, 255), 3)
    d.point((20, 19), fill=(255, 245, 190, 255))
    salvar(im, "calendario_rotina")


def chama():
    im, d = tela()
    contorno = [(16, 2), (19, 7), (23, 9), (25, 15), (25, 21), (22, 27), (16, 30), (10, 27), (7, 21), (7, 15), (10, 11), (12, 13), (14, 7)]
    d.polygon(contorno, fill=CONTORNO)
    d.polygon([(16, 4), (18, 9), (22, 11), (24, 16), (24, 21), (21, 26), (16, 29), (11, 26), (8, 21), (8, 16), (10, 13), (12, 15), (14, 9)], fill=(232, 74, 38, 255))
    d.polygon([(16, 10), (19, 15), (21, 19), (20, 24), (16, 27), (12, 24), (11, 20), (13, 16), (15, 18)], fill=(255, 156, 46, 255))
    d.polygon([(16, 17), (18, 21), (18, 24), (16, 26), (14, 24), (14, 21)], fill=(255, 232, 120, 255))
    d.point([(12, 17), (11, 18)], fill=(255, 190, 120, 255))
    salvar(im, "chama_sequencia")


def medalha():
    im, d = tela()
    # fitas
    d.polygon([(9, 2), (14, 2), (17, 13), (12, 13)], fill=CONTORNO)
    d.polygon([(10, 3), (13, 3), (16, 12), (13, 12)], fill=(140, 92, 220, 255))
    d.polygon([(18, 2), (23, 2), (20, 13), (15, 13)], fill=CONTORNO)
    d.polygon([(19, 3), (22, 3), (19, 12), (16, 12)], fill=(98, 64, 170, 255))
    # disco
    d.ellipse([6, 11, 26, 31], fill=CONTORNO)
    d.ellipse([7, 12, 25, 30], fill=(214, 150, 36, 255))
    d.ellipse([8, 13, 24, 29], fill=(255, 200, 64, 255))
    d.ellipse([10, 15, 22, 27], fill=(240, 172, 44, 255))
    estrela(d, 16, 21, (255, 238, 150, 255), 3)
    d.point([(10, 16), (11, 15)], fill=(255, 246, 200, 255))
    salvar(im, "vitoria_dia")


def alvo():
    im, d = tela()
    d.ellipse([3, 3, 29, 29], fill=CONTORNO)
    d.ellipse([4, 4, 28, 28], fill=(244, 232, 205, 255))
    d.ellipse([8, 8, 24, 24], fill=(140, 92, 220, 255))
    d.ellipse([11, 11, 21, 21], fill=(244, 232, 205, 255))
    d.ellipse([14, 14, 18, 18], fill=(255, 206, 64, 255))
    # visto dourado por cima
    for dx, dy in [(0, 0), (1, 0), (0, 1)]:
        d.line([(17 + dx, 23 + dy), (21 + dx, 27 + dy), (29 + dx, 16 + dy)], fill=CONTORNO, width=3)
    d.line([(17, 23), (21, 27), (29, 16)], fill=(118, 214, 112, 255), width=2)
    salvar(im, "desafio_diario")


if __name__ == "__main__":
    SAIDA.mkdir(parents=True, exist_ok=True)
    calendario()
    chama()
    medalha()
    alvo()
