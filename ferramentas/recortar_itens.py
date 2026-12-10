#!/usr/bin/env python3
"""Recorta uma folha de ícones em grade (fundo branco) em PNGs transparentes.

Uso: python3 ferramentas/recortar_itens.py <folha> <colunas> <linhas> id1 id2 ... [--tam=128]
Os ids seguem a ordem de leitura (esquerda→direita, cima→baixo); use "-" para pular.
Saída: jogo/arte/itens/<id>.png
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image
from collections import deque
from preparar_sprite import remover_fundo

def tirar_vazamentos(im):
    """Apaga pedaços opacos que encostam na borda da célula (vêm do ícone vizinho),
    mantendo sempre o maior pedaço (o próprio ícone)."""
    w, h = im.size
    px = im.load()
    rot = [0] * (w * h)
    comps = []
    for y0 in range(h):
        for x0 in range(w):
            if rot[y0 * w + x0] or px[x0, y0][3] < 10:
                continue
            n = len(comps) + 1
            pts, borda, fila = [], False, deque([(x0, y0)])
            rot[y0 * w + x0] = n
            while fila:
                x, y = fila.popleft()
                pts.append((x, y))
                if x in (0, w - 1) or y in (0, h - 1):
                    borda = True
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and not rot[ny * w + nx] and px[nx, ny][3] >= 10:
                            rot[ny * w + nx] = n
                            fila.append((nx, ny))
            comps.append((pts, borda))
    if not comps:
        return im
    maior = max(range(len(comps)), key=lambda k: len(comps[k][0]))
    for k, (pts, borda) in enumerate(comps):
        if borda and k != maior:
            for x, y in pts:
                px[x, y] = (0, 0, 0, 0)
    return im


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    tam = 128
    for a in sys.argv[1:]:
        if a.startswith("--tam="):
            tam = int(a[6:])
    folha, cols, lins, ids = args[0], int(args[1]), int(args[2]), args[3:]
    im = Image.open(folha).convert("RGBA")
    cw, ch = im.width / cols, im.height / lins
    for i, id_ in enumerate(ids):
        if id_ == "-":
            continue
        c, l = i % cols, i // cols
        cel = im.crop((int(c * cw), int(l * ch), int((c + 1) * cw), int((l + 1) * ch)))
        cel = tirar_vazamentos(remover_fundo(cel))
        caixa = cel.getbbox()
        if caixa:
            cel = cel.crop(caixa)
        lado = int(max(cel.size) * 1.08)
        q = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
        q.paste(cel, ((lado - cel.width) // 2, (lado - cel.height) // 2))
        q = q.resize((tam, tam), Image.LANCZOS)
        destino = f"jogo/arte/itens/{id_}.png"
        q.save(destino)
        print("ok", destino)

if __name__ == "__main__":
    main()
