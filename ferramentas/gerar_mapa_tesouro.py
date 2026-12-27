#!/usr/bin/env python3
"""Ícone do Mapa do Tesouro (jogo/arte/itens/mapa_tesouro.png): pergaminho aberto com o caminho pontilhado e o X."""
import os
from PIL import Image, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "itens", "mapa_tesouro.png")
N, ESC, TINTA = 512, (74, 44, 20), (110, 70, 36)


def main():
    im = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(im)
    folha = [(70, 120), (180, 96), (300, 124), (442, 96), (432, 210), (446, 320), (436, 412), (310, 392), (190, 418), (72, 396), (84, 300), (66, 210)]
    d.polygon(folha, fill=(236, 210, 156))
    d.polygon([(70, 120), (180, 96), (190, 418), (72, 396), (84, 300), (66, 210)], fill=(247, 226, 178))
    d.polygon([(300, 124), (442, 96), (432, 210), (446, 320), (436, 412), (310, 392)], fill=(222, 190, 132))
    d.polygon([(84, 330), (130, 250), (176, 330)], fill=(150, 160, 92), outline=TINTA)
    d.polygon([(128, 340), (164, 280), (200, 340)], fill=(126, 140, 78), outline=TINTA)
    d.arc([330, 150, 410, 200], 180, 360, fill=(70, 120, 140), width=10)
    d.arc([300, 176, 380, 226], 180, 360, fill=(70, 120, 140), width=10)
    for x, y in ((130, 190), (168, 172), (208, 182), (240, 210), (258, 248), (284, 282)):
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=TINTA)
    for a, b in (((312, 296), (376, 360)), ((376, 296), (312, 360))):
        d.line([a, b], fill=(120, 16, 14), width=34)
    for a, b in (((314, 298), (374, 358)), ((374, 298), (314, 358))):
        d.line([a, b], fill=(226, 52, 40), width=20)
    for x0, x1, y in ((52, 460, 78), (52, 460, 398)):  # rolos de cima e de baixo
        d.rounded_rectangle([x0, y, x1, y + 44], 22, fill=(206, 168, 106))
        d.rounded_rectangle([x0 + 10, y + 6, x1 - 10, y + 18], 6, fill=(244, 218, 164))
        for c in (x0, x1 - 40):
            d.ellipse([c, y - 4, c + 44, y + 48], fill=(166, 116, 60))
            d.ellipse([c + 12, y + 10, c + 32, y + 34], fill=(104, 64, 30))
    borda = im.getchannel("A").filter(ImageFilter.MaxFilter(21))
    fora = Image.new("RGBA", (N, N), ESC + (0,))
    fora.putalpha(borda)
    fora.alpha_composite(im)
    fora.resize((128, 128), Image.LANCZOS).save(SAIDA)


if __name__ == "__main__":
    main()
