"""Ícone da Invasão Dourada (M1): sol de ouro rasgado por três garras. Desenho próprio, em 32x32 ampliado sem borrar.
Uso: python3 ferramentas/gerar_invasao.py"""
import math
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent / "jogo"


def main():
    n = 32
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = 15.5
    esc, ouro, luz, sombra = (74, 38, 8, 255), (242, 178, 44, 255), (255, 230, 130, 255), (196, 118, 24, 255)
    for passo, cor, r1, larg in ((0, esc, 15.6, 0.21), (1, ouro, 14.0, 0.13)):  # raios
        for i in range(12):
            a = math.tau * i / 12
            r = r1 if i % 2 == 0 else r1 - 2.6
            d.polygon([(c + math.cos(a) * r, c + math.sin(a) * r), (c + math.cos(a + larg * 1.7) * 9, c + math.sin(a + larg * 1.7) * 9),
                       (c + math.cos(a - larg * 1.7) * 9, c + math.sin(a - larg * 1.7) * 9)], fill=cor)
    d.ellipse([5, 5, 26, 26], fill=esc)
    d.ellipse([6, 6, 25, 25], fill=sombra)
    d.ellipse([6, 6, 24, 24], fill=ouro)
    d.arc([7, 7, 23, 23], 180, 280, fill=luz, width=2)
    for k in (-5, 0, 5):  # as três garras
        x0, y0, x1, y1 = c + k + 4, 8 + abs(k) * 0.3, c + k - 3, 23 - abs(k) * 0.3
        d.line([x0, y0, x1, y1], fill=esc, width=3)
        d.line([x0, y0 + 1, x1, y1 - 2], fill=(190, 40, 30, 255), width=1)
    im.resize((128, 128), Image.NEAREST).save(RAIZ / "arte/itens/invasao.png")


main()
