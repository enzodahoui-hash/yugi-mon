#!/usr/bin/env python3
"""Molduras do HUD geradas no Flow (fundo verde #00FF00) -> jogo/arte/ui/<nome>.png

Uso:
  preparar_ui.py <imagem> <nome> [nome2]
      Uma figura por nome, da esquerda para a direita (ex.: hud_botao_normal hud_botao_aceso).

A figura é reduzida para a mesma altura da moldura provisória (os cantos ficam do tamanho
que o jogo espera para esticar em 9 fatias) e as cores ficam chapadas como pixel art.
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import processar_cenario as pc  # noqa: E402
import processar_personagem as pp  # noqa: E402

PASTA = os.path.join(pp.RAIZ, "jogo", "arte", "ui")
ALTURA = {"hud_painel": 108, "hud_botao_normal": 78, "hud_botao_aceso": 78, "hud_pergaminho": 120, "hud_faixa": 66}


def preparar(img, nomes):
    im = pc.abrir_recortado(img)
    figs = pc._figuras_ordenadas(im, 0.02)
    if len(figs) < len(nomes):
        sys.exit("Achei %d figura(s), esperava %d. Confira se o fundo é verde liso." % (len(figs), len(nomes)))
    if len(figs) > len(nomes):  # fica com as maiores, na ordem da esquerda para a direita
        maiores = sorted(figs, key=lambda f: -f.width * f.height)[:len(nomes)]
        figs = [f for f in figs if any(f is m for m in maiores)]
    os.makedirs(PASTA, exist_ok=True)
    for fig, nome in zip(figs, nomes):
        alt = ALTURA.get(nome, 96)
        larg = max(alt, round(fig.width * alt / fig.height))
        peq = fig.resize((larg, alt), Image.BOX)
        rgb = peq.convert("RGB").quantize(colors=16, method=Image.Quantize.MEDIANCUT).convert("RGB")
        alfa = peq.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
        final = rgb.convert("RGBA")
        final.putalpha(alfa)
        destino = os.path.join(PASTA, nome + ".png")
        final.save(destino)
        print("ok", destino, final.size)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    preparar(sys.argv[1], sys.argv[2:])


if __name__ == "__main__":
    main()
