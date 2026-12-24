#!/usr/bin/env python3
"""Prepara a arte de uma criatura para o jogo.

Remove o fundo branco (preenchimento a partir das bordas, com tolerância),
suaviza a borda, recorta o espaço vazio e salva um PNG transparente
em jogo/arte/criaturas/<id>.png.

Uso: python3 ferramentas/preparar_sprite.py <imagem> <id_especie> [tamanho=512] [--buracos]
--buracos também apaga áreas brancas fechadas (entre pernas, sob asas).
--buracos-abaixo=0.6 faz o mesmo só na parte de baixo (preserva o branco dos olhos).
--furo=x,y (pode repetir) abre só a área branca fechada daquele ponto da imagem original: é o certo para
criaturas de corpo branco, que o --buracos comeria.
--tol=n (padrão 38) é a folga para o branco: use uns 12 quando a criatura tem partes claras ou véus na borda.
--corte=n tira n pixels de cada borda (imagens que vêm com um risco na beirada).
"""
import sys
from collections import deque
from PIL import Image, ImageFilter

def remover_fundo(im, tol=38, furos=()):
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    fundo = [[False] * w for _ in range(h)]
    fila = deque(furos)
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
    # mantém a transparência que a imagem já tinha (reprocessar um PNG pronto)
    from PIL import ImageChops
    im.putalpha(ImageChops.darker(mask, im.getchannel("A")))
    return im

def remover_buracos(im, tol=38, minimo=120, so_abaixo=0.0):
    """Remove áreas brancas fechadas (ex.: fundo entre as pernas) maiores que 'minimo' px.
    Use só em criaturas sem partes brancas grandes no corpo (opção --buracos)."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    def claro(p):
        r, g, b, a = p
        return a > 0 and r > 255 - tol and g > 255 - tol and b > 255 - tol and max(r, g, b) - min(r, g, b) < tol
    visto = bytearray(w * h)
    for y0 in range(h):
        for x0 in range(w):
            if visto[y0 * w + x0] or not claro(px[x0, y0]):
                continue
            comp, fila = [], deque([(x0, y0)])
            visto[y0 * w + x0] = 1
            while fila:
                x, y = fila.popleft()
                comp.append((x, y))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx] and claro(px[nx, ny]):
                        visto[ny * w + nx] = 1
                        fila.append((nx, ny))
            cy = sum(p[1] for p in comp) / len(comp)
            if len(comp) >= minimo and cy >= h * so_abaixo:
                for x, y in comp:
                    px[x, y] = (0, 0, 0, 0)
    return im

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    buracos = "--buracos" in sys.argv or any(a.startswith("--buracos-abaixo=") for a in sys.argv)
    so_abaixo = 0.0
    for a in sys.argv:
        if a.startswith("--buracos-abaixo="):
            so_abaixo = float(a.split("=")[1])
    origem, id_esp = args[0], args[1]
    tam = int(args[2]) if len(args) > 2 else 512
    im = Image.open(origem)
    corte = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--corte=")), 0)
    tol = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--tol=")), 38)
    furos = [tuple(int(v) - corte for v in a.split("=")[1].split(",")) for a in sys.argv if a.startswith("--furo=")]
    if corte:
        im = im.crop((corte, corte, im.width - corte, im.height - corte))
    # amplia antes de remover o fundo para uma borda mais limpa
    if max(im.size) < tam:
        f = tam / max(im.size)
        im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
        furos = [(round(x * f), round(y * f)) for x, y in furos]
    im = remover_fundo(im, tol=tol, furos=furos)
    if buracos:
        im = remover_buracos(im, so_abaixo=so_abaixo)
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
