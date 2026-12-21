#!/usr/bin/env python3
"""Fonte de símbolos (♂ ♀ ★ ⚔ ⚙ ✦ ❄ …) para o jogo, recortada da DejaVu Sans.

A fonte padrão do Godot não tem esses símbolos. No PC o Windows completa com as fontes dele;
no navegador não há de onde tirar e aparecem quadradinhos. Esta fonte vai junto com o jogo
como reserva (Tema.aplicar a liga). Precisa de: pip install fonttools e a DejaVu Sans instalada.
Licença da DejaVu: livre para redistribuir (ver jogo/fontes/LICENCA_DEJAVU.txt).
"""
import os

from fontTools import subset

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEM = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
DESTINO = os.path.join(RAIZ, "jogo", "fontes", "simbolos.ttf")


def simbolos_usados():
    usados = set()
    for raiz in ["jogo/scripts", "jogo/data"]:
        for d, _, fs in os.walk(os.path.join(RAIZ, raiz)):
            for f in fs:
                if f.endswith((".gd", ".json")):
                    for ch in open(os.path.join(d, f), encoding="utf-8", errors="ignore").read():
                        if 0x2000 <= ord(ch) < 0x3000:
                            usados.add(ord(ch))
    return usados


def main():
    usados = simbolos_usados() | {0x2642, 0x2640, 0x2605, 0x2606}
    opcoes = subset.Options()
    opcoes.layout_features = []
    opcoes.name_IDs = ["*"]
    fonte = subset.load_font(ORIGEM, opcoes)
    tem = set(fonte.getBestCmap().keys())
    sub = subset.Subsetter(opcoes)
    sub.populate(unicodes=sorted(usados & tem))
    sub.subset(fonte)
    os.makedirs(os.path.dirname(DESTINO), exist_ok=True)
    subset.save_font(fonte, DESTINO, opcoes)
    faltam = "".join(chr(c) for c in sorted(usados - tem))
    print("ok", DESTINO, os.path.getsize(DESTINO), "bytes;", len(usados & tem), "símbolos; sem glifo:", faltam or "nenhum")


if __name__ == "__main__":
    main()
