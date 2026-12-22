"""Ícone do jogo: o Brasalim sobre um selo rúnico. Sai em jogo/icone.png (janela e aba do navegador) e em
ferramentas/web/icone-{192,512}.png (atalho na tela do celular).
Uso: python ferramentas/gerar_icone.py"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent.parent
N = 1024


def fundo():
    im = Image.new("RGBA", (N, N))
    px = Image.new("L", (N, N))
    d = ImageDraw.Draw(px)
    for r in range(N, 0, -4):  # luz roxa que cai para o escuro nas bordas
        d.ellipse([N / 2 - r, N * 0.46 - r, N / 2 + r, N * 0.46 + r], fill=int(255 * (1 - r / N) ** 1.3))
    escuro, claro = Image.new("RGBA", (N, N), "#150d2e"), Image.new("RGBA", (N, N), "#8a55ea")
    im = Image.composite(claro, escuro, px)
    selo = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(selo)
    c, ouro = N / 2, (255, 211, 92, 210)
    for r, e in ((452, 14), (408, 6)):
        d.ellipse([c - r, c - r, c + r, c + r], outline=ouro, width=e)
    for passo in (0, 1):
        pts = [(c + 408 * math.cos(math.radians(a + passo * 60 - 90)), c + 408 * math.sin(math.radians(a + passo * 60 - 90))) for a in (0, 120, 240)]
        d.line(pts + [pts[0]], fill=(255, 211, 92, 120), width=8, joint="curve")
    for k in range(12):
        a = math.radians(k * 30)
        x, y = c + 430 * math.cos(a), c + 430 * math.sin(a)
        d.ellipse([x - 11, y - 11, x + 11, y + 11], fill="#ffe9a8")
    im.alpha_composite(selo.filter(ImageFilter.GaussianBlur(10)))
    im.alpha_composite(selo)
    return im


def main():
    im = fundo()
    bicho = Image.open(RAIZ / "jogo/arte/criaturas/brasalim.png").convert("RGBA")
    bicho = bicho.crop(bicho.getbbox())
    esc = 760 / max(bicho.size)
    bicho = bicho.resize((round(bicho.width * esc), round(bicho.height * esc)), Image.LANCZOS)
    pos = ((N - bicho.width) // 2, (N - bicho.height) // 2 + 14)
    sombra = Image.new("RGBA", (N, N))
    sombra.paste((10, 4, 26, 190), (pos[0], pos[1] + 22), bicho.getchannel("A"))
    im.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(20)))
    im.alpha_composite(bicho, pos)
    canto = Image.new("L", (N, N))
    ImageDraw.Draw(canto).rounded_rectangle([0, 0, N - 1, N - 1], 190, fill=255)
    redondo = im.copy()
    redondo.putalpha(canto)
    redondo.resize((256, 256), Image.LANCZOS).save(RAIZ / "jogo/icone.png", optimize=True)
    for t in (192, 512):  # o celular recorta os cantos sozinho
        im.convert("RGB").resize((t, t), Image.LANCZOS).save(RAIZ / f"ferramentas/web/icone-{t}.png", optimize=True)
    print("ok: ícone do jogo")


if __name__ == "__main__":
    main()
