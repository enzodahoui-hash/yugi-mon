#!/usr/bin/env python3
"""Fonte de símbolos (♂ ♀ ★ ⚔ ⚙ ✦ ❄ …) para o jogo, recortada da DejaVu Sans.

A fonte padrão do Godot não tem esses símbolos. No PC o Windows completa com as fontes dele;
no navegador não há de onde tirar e aparecem quadradinhos. Esta fonte vai junto com o jogo
como reserva (Tema.aplicar a liga). Precisa de: pip install fonttools e a DejaVu Sans instalada.
Os emojis (🔥 💧 🌿 🔒 …), que a DejaVu não tem, vêm da Noto Emoji (uma cor) para emojis.ttf:
passe o caminho da NotoEmoji[wght].ttf: python gerar_fonte_simbolos.py CAMINHO_DA_NOTO_EMOJI
Licenças livres para redistribuir: jogo/fontes/LICENCA_DEJAVU.txt e LICENCA_NOTO_EMOJI.txt (OFL).
"""
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEM = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
DESTINO = os.path.join(RAIZ, "jogo", "fontes", "simbolos.ttf")
DESTINO_EMOJIS = os.path.join(RAIZ, "jogo", "fontes", "emojis.ttf")


def simbolos_usados():
    usados = set()
    for raiz in ["jogo/scripts", "jogo/data"]:
        for d, _, fs in os.walk(os.path.join(RAIZ, raiz)):
            for f in fs:
                if f.endswith((".gd", ".json")):
                    for ch in open(os.path.join(d, f), encoding="utf-8", errors="ignore").read():
                        if ord(ch) >= 0x2000 and ord(ch) not in (0xFE0F, 0x200D):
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
    faltam = usados - tem
    print("ok", DESTINO, os.path.getsize(DESTINO), "bytes;", len(usados & tem), "símbolos")
    if len(sys.argv) > 1 and faltam:
        noto = TTFont(sys.argv[1])
        if "fvar" in noto:
            noto = instancer.instantiateVariableFont(noto, {"wght": 700})
        tem_e = set(noto.getBestCmap().keys())
        sub = subset.Subsetter(opcoes)
        sub.populate(unicodes=sorted(faltam & tem_e))
        sub.subset(noto)
        subset.save_font(noto, DESTINO_EMOJIS, opcoes)
        print("ok", DESTINO_EMOJIS, os.path.getsize(DESTINO_EMOJIS), "bytes;", len(faltam & tem_e), "emojis")
        faltam -= tem_e
    print("sem glifo:", " ".join("%s U+%04X" % (chr(c), c) for c in sorted(faltam)) or "nenhum")


if __name__ == "__main__":
    main()
