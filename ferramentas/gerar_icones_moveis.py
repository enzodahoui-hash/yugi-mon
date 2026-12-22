"""Ícones da casa: descanso da Lareira (HUD), banho de espuma (Relógio Arcano), piso e parede, Modo Foto. Vetor próprio.

Precisa do Chromium do Playwright (node). Uso: python3 ferramentas/gerar_icones_moveis.py
"""
import os

from gerar_arte_festa import ITENS, desenhar, pixelar
from gerar_criaturas_festa import K, el, f, p


def lareira():
    s = p("M14 112 L14 42 C14 22 34 12 64 12 C94 12 114 22 114 42 L114 112 Z", "#8b7f9e", w=6)
    s += p("M10 42 L118 42 L112 28 L16 28 Z", "#b9aecb", w=6) + p("M32 112 L32 74 C32 58 46 52 64 52 C82 52 96 58 96 74 L96 112 Z", "#2a1520", w=5)
    s += p("M64 56 C68 70 88 78 84 96 C82 106 74 110 64 110 C54 110 45 106 44 96 C43 84 52 82 53 72 C59 76 63 68 64 56 Z", "#ff8a2a", w=4)
    s += f("M64 78 C68 86 74 90 72 100 C70 107 58 107 56 100 C54 92 62 88 64 78 Z", "#ffe27a")
    return s + p("M40 112 L88 112", "none", "#6b3d22", 9) + f("M20 48 L30 48 L30 60 L20 60 Z M98 48 L108 48 L108 60 L98 60 Z", "#a497ba")


def banho():
    s = p("M12 62 L116 62 C116 92 104 106 84 108 L44 108 C24 106 12 92 12 62 Z", "#f4f1ff", w=6)
    s += p("M36 106 L30 118 M92 106 L98 118", "none", K, 13) + p("M36 106 L30 118 M92 106 L98 118", "none", "#e8b84a", 6)
    s += f("M98 68 C98 90 86 100 66 102 L84 102 C102 100 110 88 110 68 Z", "#cfc8ea") + p("M6 58 L122 58", "none", K, 15) + p("M6 58 L122 58", "none", "#e8b84a", 8)
    for x, y, r in ((30, 46, 15), (52, 38, 19), (78, 42, 17), (100, 48, 12), (64, 18, 9), (92, 16, 7)):
        s += el(x, y, r, r, "#d8f3ff", 5) + el(x - r * .3, y - r * .32, r * .3, r * .24, "#ffffff")
    return s


def piso_parede():
    s = p("M12 14 L116 14 L116 68 L12 68 Z", "#6f94c8", w=6)
    for x in (24, 52, 80):
        s += f("M%d 17 L%d 17 L%d 65 L%d 65 Z" % (x, x + 14, x + 14, x), "#e9eef6")
    s += p("M12 68 L116 68 L122 116 L6 116 Z", "#efe6d2", w=6)
    for d in ("M12 71 L38 71 L36 92 L9 92 Z", "M64 71 L90 71 L93 92 L64 92 Z", "M36 92 L64 92 L64 113 L34 113 Z", "M93 92 L119 92 L121 113 L95 113 Z"):
        s += f(d, "#3a3346")
    return s + p("M8 68 L120 68", "none", K, 13) + p("M8 68 L120 68", "none", "#c98a4a", 6)


def modo_foto():
    s = p("M44 30 L52 16 L78 16 L86 30 Z", "#4a3a78", w=6) + p("M14 30 L114 30 C120 30 122 34 122 40 L122 98 C122 106 118 110 110 110 L18 110 C10 110 6 106 6 98 L6 40 C6 34 8 30 14 30 Z", "#6a4fb0", w=6)
    s += f("M10 78 L118 78 L118 98 C118 104 116 106 110 106 L18 106 C12 106 10 104 10 98 Z", "#533d92") + el(64, 70, 31, 31, "#e8b84a", 6) + el(64, 70, 22, 22, "#1c2c52", 5)
    s += el(64, 70, 14, 14, "#4a9ad8") + el(57, 62, 6, 5, "#e9faff") + el(103, 46, 6, 6, "#ffe27a", 4) + p("M18 24 L34 24 L34 30 L18 30 Z", "#e0414f", w=5)
    return s


lista = [(os.path.join(ITENS, n + ".png"), 128, 128, s, 4) for n, s in (("descanso_lareira", lareira()), ("banho_espuma", banho()), ("piso_parede", piso_parede()), ("modo_foto", modo_foto()))]
desenhar(lista)
for a, *_ in lista:
    pixelar(a, 64, 64)
print("ok: %d ícones" % len(lista))
