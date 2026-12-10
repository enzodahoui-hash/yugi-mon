#!/usr/bin/env python3
"""Prepara a moldura da frente da carta: deixa transparente o fundo branco de fora
e a janela da arte (branca, no meio), redimensiona para 400x600 e imprime as
áreas (nome, custo, arte, texto) em coordenadas da imagem final.

Uso: python3 ferramentas/preparar_moldura.py <imagem> [destino=jogo/arte/cartas/moldura.png]
"""
import sys
from collections import deque
from PIL import Image, ImageFilter, ImageChops

def claro(p, tol=40):
    r, g, b, a = p
    if a < 20:
        return True  # já transparente
    return r > 255 - tol and g > 255 - tol and b > 255 - tol and max(r, g, b) - min(r, g, b) < tol

def inundar(im, sementes):
    w, h = im.size
    px = im.load()
    marca = bytearray(w * h)
    fila = deque(sementes)
    while fila:
        x, y = fila.popleft()
        if not (0 <= x < w and 0 <= y < h) or marca[y * w + x] or not claro(px[x, y]):
            continue
        marca[y * w + x] = 1
        fila.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return marca

def main():
    origem = sys.argv[1]
    destino = sys.argv[2] if len(sys.argv) > 2 else "jogo/arte/cartas/moldura.png"
    im = Image.open(origem).convert("RGBA").resize((400, 600), Image.LANCZOS)
    w, h = im.size
    bordas = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]
    fora = inundar(im, bordas)
    janela = inundar(im, [(w // 2, int(h * 0.38))])
    mask = Image.new("L", (w, h), 255)
    mp = mask.load()
    xs, ys = [], []
    for y in range(h):
        for x in range(w):
            if fora[y * w + x] or janela[y * w + x]:
                mp[x, y] = 0
            if janela[y * w + x]:
                xs.append(x); ys.append(y)
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
    im.putalpha(ImageChops.darker(mask, im.getchannel("A")))
    im.save(destino)
    print("ok", destino)
    print("janela da arte:", min(xs), min(ys), max(xs), max(ys))

if __name__ == "__main__":
    main()
