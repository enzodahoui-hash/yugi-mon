"""Ícone do Cerco de domingo (M3): torre de castelo com bandeira. Desenho próprio, em 32x32 ampliado sem borrar.
Uso: python3 ferramentas/gerar_cerco.py"""
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent / "jogo"


def main():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    esc, pedra, luz, sombra = (28, 18, 40, 255), (142, 134, 160, 255), (190, 184, 206, 255), (98, 90, 120, 255)
    d.rectangle([15, 1, 17, 13], fill=esc)  # mastro
    d.line([16, 2, 16, 12], fill=(217, 169, 96, 255))
    d.polygon([(17, 1), (28, 2), (25, 5), (28, 9), (17, 9)], fill=esc)
    d.polygon([(18, 2), (26, 3), (24, 5), (26, 8), (18, 8)], fill=(224, 65, 79, 255))
    d.line([18, 3, 25, 4], fill=(255, 179, 77, 255))
    for x0, x1, y in ((2, 9, 15), (22, 29, 15), (9, 22, 12)):  # torres laterais e corpo
        d.rectangle([x0, y, x1, 30], fill=esc)
        d.rectangle([x0 + 1, y + 3, x1 - 1, 29], fill=pedra)
        d.line([x0 + 1, y + 3, x0 + 1, 29], fill=luz)
        d.line([x1 - 1, y + 3, x1 - 1, 29], fill=sombra)
        for x in range(x0, x1, 3):  # ameias
            d.rectangle([x, y - 1, x + 1, y + 1], fill=esc)
            d.point([(x + 1, y + 1)], fill=luz)
        d.line([x0 + 1, y + 2, x1 - 1, y + 2], fill=luz)
    d.rectangle([12, 20, 19, 30], fill=esc)  # portão
    d.pieslice([12, 17, 19, 24], 180, 360, fill=esc)
    d.rectangle([14, 21, 17, 29], fill=(168, 118, 60, 255))
    d.line([16, 21, 16, 29], fill=esc)
    for x in (5, 25):
        d.rectangle([x, 21, x + 1, 24], fill=(255, 224, 138, 255))
    im.resize((128, 128), Image.NEAREST).save(RAIZ / "arte/itens/cerco.png")


main()
