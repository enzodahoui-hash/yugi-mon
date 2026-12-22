"""Neve da Festa do Inverno: uma camada por reino (chão) e uma capa por sprite de fora (árvores, telhados, objetos).

Só gera os pixels de neve (transparente no resto); o jogo soma por cima da arte normal enquanto a festa dura,
então nenhuma arte original muda. Saída: jogo/arte/mapa/neve/chao_<mapa>.png e jogo/arte/mapa/neve/<sprite>.png
Rode de novo se um mapa ou sprite mudar:  python ferramentas/gerar_neve_festa.py   (precisa de numpy e scipy)
"""
import glob
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPAS = os.path.join(RAIZ, "jogo", "data", "mapas")
ARTE = os.path.join(RAIZ, "jogo", "arte", "mapa")
SAIDA = os.path.join(ARTE, "neve")
CHAO = set(".,\"=:g~_^#")
BRANCO, CLARO, MEIO, BORDA = (250, 253, 255, 255), (226, 238, 251, 255), (190, 212, 238, 255), (140, 170, 212, 235)
REINOS = ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_pedra", "reino_vento", "reino_pantano"]  # Neve já é branco


def ruido(h, w, semente, escalas):
    """Ruído suave de 0 a 1 somando borrões de tamanhos diferentes."""
    r = np.random.default_rng(semente)
    t = np.zeros((h, w))
    for s, peso in escalas:
        n = nd.gaussian_filter(r.standard_normal((h, w)), s, mode="wrap")
        t += peso * n / n.std()
    t = (t - t.mean()) / t.std()
    return t


def chao_de(m, x, y):
    """A mesma regra de Mapa.chao_de (scripts/core/mapa.gd)."""
    g = m["grade"]
    t = g[y][x]
    if t in CHAO:
        return t
    if t == "-":
        return ":"
    if t in (m.get("sobre_agua") or ""):
        return "~"
    if t in "12":
        return "g"
    if t in "34":
        return ":"
    viz = [g[yy][xx] for xx, yy in ((x, y - 1), (x, y + 1), (x - 1, y), (x + 1, y)) if 0 <= xx < m["largura"] and 0 <= yy < m["altura"]]
    viz = [":" if v == "-" else v for v in viz]
    if ":" in viz:
        return ":"
    if "g" in viz:
        return "g"
    if viz.count("=") >= 2 or ("=" in viz and t in "SDONdumzjaix"):
        return "="
    return "."


def chao(mid):
    m = json.load(open(os.path.join(MAPAS, mid + ".json"), encoding="utf-8"))
    w, h = m["largura"], m["altura"]
    tipo = np.array([[chao_de(m, x, y) for x in range(w)] for y in range(h)])
    # quanto cada chão segura de neve (desvio somado ao ruído): grama muito, piso pouco, água nada
    peso = {".": 0.16, ",": 0.16, "\"": -0.75, "=": -1.35, ":": -1.55, "g": -1.1, "^": -0.4, "_": -9.0, "~": -9.0, "#": 0.6}
    base = np.vectorize(lambda t: peso.get(t, 0.3))(tipo).astype(float)
    grande = np.kron(base, np.ones((16, 16)))
    dura = np.kron((base < -5).astype(float), np.ones((16, 16))) > 0
    suave = nd.gaussian_filter(np.where(dura, -1.6, grande), 5.0)
    campo = suave + 0.62 * ruido(h * 16, w * 16, hash_estavel(mid), [(26, 1.0), (9, 0.7), (2.6, 0.26)])
    neve = campo > 0.0
    neve &= ~nd.binary_dilation(dura, iterations=2)
    neve = nd.binary_opening(neve, iterations=1)
    im = np.zeros((h * 16, w * 16, 4), np.uint8)
    im[neve] = BRANCO
    fundo = neve & (campo > 0.0) & (campo < 0.16)
    im[fundo] = CLARO
    # relevo: ondinhas azuladas onde o ruído fino desce
    fino = ruido(h * 16, w * 16, hash_estavel(mid) + 7, [(3.2, 1.0), (9, 0.6)])
    im[neve & (fino > 1.25)] = CLARO
    baixo = neve & ~np.roll(neve, -1, axis=0)     # borda de baixo: a sombra que dá altura à neve
    im[baixo] = MEIO
    sombra = np.roll(baixo, 1, axis=0) & ~neve & ~dura
    im[sombra] = (40, 62, 104, 78)
    lado = neve & (~np.roll(neve, 1, axis=1) | ~np.roll(neve, -1, axis=1))
    im[lado & ~baixo] = CLARO
    # brilhos soltos
    r = np.random.default_rng(hash_estavel(mid) + 3)
    pts = r.random((h * 16, w * 16)) > 0.9985
    im[pts & neve & (campo > 0.5)] = (176, 222, 255, 255)
    return Image.fromarray(im)


def hash_estavel(s):
    n = 0
    for c in s:
        n = (n * 131 + ord(c)) % 1000003
    return n


# (parte do nome, altura da camada em fração da largura, até onde a neve desce no desenho, quanto dos claros vira neve)
PERFIS = [
    ("arvore", 0.30, 0.55, 0.26), ("pinheiro", 0.18, 0.72, 0.30), ("cerca_viva", 0.26, 0.6, 0.0), ("arbusto", 0.20, 0.6, 0.12),
    ("rocha", 0.22, 0.5, 0.22), ("toco", 0.2, 0.5, 0.2), ("tronco", 0.18, 0.5, 0.2), ("obj_", 0.12, 0.45, 0.0),
    ("casa_", 0.075, 0.50, 0.0), ("sobrado", 0.075, 0.45, 0.0), ("fachada_", 0.075, 0.45, 0.0), ("escola_", 0.028, 0.6, 0.0),
    ("academia", 0.028, 0.6, 0.0), ("salao", 0.05, 0.5, 0.0), ("torre", 0.09, 0.45, 0.0), ("biblioteca", 0.05, 0.5, 0.0),
    ("santuario", 0.05, 0.5, 0.0), ("arena", 0.03, 0.5, 0.0), ("templo", 0.05, 0.5, 0.0), ("mina_entrada", 0.05, 0.5, 0.0),
    ("marco_", 0.045, 0.55, 0.0), ("barraca", 0.09, 0.3, 0.0), ("fonte", 0.10, 0.4, 0.0), ("estatua", 0.12, 0.7, 0.0),
    ("poste", 0.22, 0.4, 0.0), ("placa", 0.18, 0.5, 0.0), ("banco", 0.14, 0.5, 0.0), ("barris", 0.18, 0.5, 0.0), ("poco", 0.16, 0.5, 0.0),
    ("cerca", 0.16, 0.6, 0.0), ("pilar", 0.16, 0.5, 0.0), ("portao", 0.05, 0.4, 0.0),
    ("quintal_varal", 0.10, 0.2, 0.0), ("quintal_", 0.15, 0.45, 0.12), ("letreiro_", 0.13, 0.3, 0.0),
]
FORA = ("obj_int_", "obj_neve_", "casa_neve", "escola_neve", "marco_neve", "mina_trilho", "obj_fenda", "obj_fogo_fenda", "obj_fogo_braseiro",
        "obj_pantano_caldeirao", "obj_pantano_vitoria", "obj_pantano_lotus", "obj_agua_chafariz", "arvore_festa")


def capa(arq):
    nome = os.path.basename(arq)[:-4]
    perfil = next((p for p in PERFIS if nome.startswith(p[0])), None)
    if perfil is None or nome.startswith(FORA):
        return None
    _, grossura, limite, claros = perfil
    a = np.array(Image.open(arq).convert("RGBA")).astype(int)
    h, w = a.shape[:2]
    op = a[..., 3] > 120
    if not op.any():
        return None
    hd = 3 if nome.endswith("_hd") else 1
    y0, y1 = np.where(op.any(axis=1))[0][[0, -1]]
    alt = max(1, y1 - y0)
    lum = a[..., :3] @ np.array([0.3, 0.59, 0.11])
    # quantos pixels sólidos existem acima deste, na mesma coluna e sem buraco
    prof = np.zeros((h, w), int)
    for y in range(h):
        prof[y] = np.where(op[y], (prof[y - 1] if y else 0) + 1, 0)
    n1 = ruido(1, w * 3, hash_estavel(nome), [(max(1.0, w * 0.045), 1.0), (max(0.8, w * 0.018), 0.6)])[0][:w]
    t = np.clip(w * grossura * (0.72 + 0.34 * n1), 2 * hd, None)
    ys = np.arange(h)[:, None]
    fundo = ys < y0 + alt * limite
    neve = op & fundo & (prof <= t[None, :])
    if claros > 0:   # folhagem: os tufos que pegam luz ficam brancos também
        corte = np.quantile(lum[op], 1.0 - claros * 0.55)
        r = np.random.default_rng(hash_estavel(nome) + 5).random((h, w))
        frac = np.clip(1.15 - (ys - y0) / (alt * limite), 0.0, 1.0)   # cada vez menos neve para baixo
        neve |= op & (lum >= corte) & (r < frac * 0.8) & (ys < y0 + alt * limite)
        if h > 40:
            neve = nd.binary_opening(neve)
    if not neve.any():
        return None
    im = np.zeros((h, w, 4), np.uint8)
    im[neve] = BRANCO
    # o contorno de cima continua existindo, só que frio
    contorno = neve & (prof <= hd) & (lum < 95)
    im[contorno] = (120, 146, 190, 255)
    beira = neve.copy()
    for _ in range(hd):
        beira &= np.vstack([neve[1:], np.zeros((1, w), bool)]) if _ == 0 else beira
    baixo = neve & ~np.vstack([neve[hd:], np.zeros((hd, w), bool)])
    meio = neve & ~np.vstack([neve[2 * hd:], np.zeros((2 * hd, w), bool)]) & ~baixo
    im[meio & ~contorno] = CLARO
    im[baixo & ~contorno] = MEIO
    escuro = op & ~neve & np.vstack([np.zeros((hd, w), bool), neve[:-hd]])   # sombra da neve na parede
    im[escuro] = (24, 34, 70, 84)
    return Image.fromarray(im)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for mid in REINOS:
        im = chao(mid)
        im.quantize(32, method=Image.Quantize.FASTOCTREE).save(os.path.join(SAIDA, "chao_%s.png" % mid), optimize=True)
    n = 0
    for arq in sorted(glob.glob(os.path.join(ARTE, "*.png"))):
        im = capa(arq)
        if im is not None:
            im.save(os.path.join(SAIDA, os.path.basename(arq)), optimize=True)
            n += 1
    tam = sum(os.path.getsize(f) for f in glob.glob(os.path.join(SAIDA, "*.png")))
    print("ok: %d chãos, %d capas, %d KB" % (len(REINOS), n, tam // 1024))


if __name__ == "__main__":
    main()
