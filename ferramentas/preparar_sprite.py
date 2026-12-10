#!/usr/bin/env python3
"""Prepara a arte de uma criatura para o jogo.

Remove o fundo branco (preenchimento a partir das bordas, com tolerância),
suaviza a borda, recorta o espaço vazio e salva um PNG transparente
em jogo/arte/criaturas/<id>.png.

Uso: python3 ferramentas/preparar_sprite.py <imagem> <id_especie> [tamanho=512]
"""
import sys
from collections import deque
from PIL import Image, ImageFilter

def remover_fundo(im, tol=38):
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    fundo = [[False] * w for _ in range(h)]
    fila = deque()
    for x in range(w):
        fila.append((x, 0)); fila.append((x, h - 1))
    for y in range(h):
        fila.append((0, y)); fila.append((w - 1, y))
    def claro(p):
        r, g, b, _ = p
        return r > 255 - tol and g > 255 - tol and b > 255 - tol and max(r, g, b) - min(r, g, b) < tol
    while fila:
        x, y = fila.popleft()
        if fundo[y][x] or not claro(px[x, y]):
            continue
        fundo[y][x] = True
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not fundo[ny][nx]:
                fila.append((nx, ny))
    mask = Image.new("L", (w, h), 255)
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            if fundo[y][x]:
                mp[x, y] = 0
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    im.putalpha(mask)
    return im

def main():
    origem, id_esp = sys.argv[1], sys.argv[2]
    tam = int(sys.argv[3]) if len(sys.argv) > 3 else 512
    im = Image.open(origem)
    # amplia antes de remover o fundo para uma borda mais limpa
    if im.width < tam:
        im = im.resize((tam, tam), Image.LANCZOS)
    im = remover_fundo(im)
    caixa = im.getbbox()
    if caixa:
        im = im.crop(caixa)
    lado = max(im.size)
    quadro = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    quadro.paste(im, ((lado - im.width) // 2, lado - im.height))
    quadro = quadro.resize((tam, tam), Image.LANCZOS)
    destino = f"jogo/arte/criaturas/{id_esp}.png"
    quadro.save(destino)
    print("ok", destino)

if __name__ == "__main__":
    main()
