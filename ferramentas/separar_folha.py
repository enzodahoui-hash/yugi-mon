#!/usr/bin/env python3
"""Separa uma folha com várias criaturas lado a lado (fundo branco) em sprites,
mesmo quando asas/caudas se sobrepõem nas colunas: remove o fundo, acha os
pedaços conectados e entrega cada pedaço à criatura cuja faixa contém o centro dele.

Uso: python3 ferramentas/separar_folha.py <folha> id1:x_fim id2:x_fim id3 [--corte-y=0.8]
  x_fim = coordenada x (em pixels da folha) onde termina a faixa daquela criatura.
  --corte-y descarta a parte de baixo (ex.: nomes escritos embaixo).
Gera PNGs transparentes em scratch e depois chama preparar_sprite para cada id.
"""
import sys, os, subprocess, tempfile
sys.path.insert(0, os.path.dirname(__file__))
from collections import deque
from PIL import Image
from preparar_sprite import remover_fundo

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    corte = 1.0
    for a in sys.argv[1:]:
        if a.startswith("--corte-y="):
            corte = float(a.split("=")[1])
    folha, faixas = args[0], []
    for a in args[1:]:
        if ":" in a:
            i, x = a.split(":"); faixas.append((i, int(x)))
        else:
            faixas.append((a, 10 ** 9))
    im = Image.open(folha).convert("RGBA")
    im = im.crop((0, 0, im.width, int(im.height * corte)))
    im = remover_fundo(im)
    W, H = im.size
    px = im.load()
    rot = bytearray(W * H)
    saidas = {i: Image.new("RGBA", (W, H), (0, 0, 0, 0)) for i, _ in faixas}
    for y0 in range(H):
        for x0 in range(W):
            if rot[y0 * W + x0] or px[x0, y0][3] < 10:
                continue
            pts, q = [], deque([(x0, y0)])
            rot[y0 * W + x0] = 1
            while q:
                x, y = q.popleft(); pts.append((x, y))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < W and 0 <= ny < H and not rot[ny * W + nx] and px[nx, ny][3] >= 10:
                            rot[ny * W + nx] = 1; q.append((nx, ny))
            cx = sum(p[0] for p in pts) / len(pts)
            dono = next(i for i, xf in faixas if cx < xf)
            o = saidas[dono].load()
            for x, y in pts:
                o[x, y] = px[x, y]
    tmp = tempfile.mkdtemp()
    extra = [a for a in sys.argv[1:] if a.startswith("--buracos")]
    for i, s in saidas.items():
        caminho = os.path.join(tmp, i + ".png")
        s.crop(s.getbbox()).save(caminho)
        subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "preparar_sprite.py"), caminho, i] + extra, check=True)

if __name__ == "__main__":
    main()
