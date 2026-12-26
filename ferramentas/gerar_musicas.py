#!/usr/bin/env python3
"""Compõe e sintetiza as músicas do jogo (Fase O1). Tudo original, escrito para este projeto.

    python ferramentas/gerar_musicas.py                 todas
    python ferramentas/gerar_musicas.py menu reino_fogo só essas

Cada faixa é uma ficha em FAIXAS: tom, escala, andamento, acordes, um motivo (2 compassos, em graus
contados a partir da nota do acorde) e os instrumentos. O programa desenvolve o motivo em
A A' B A'' (o motivo sempre cai em notas do acorde nos tempos fortes), sintetiza os instrumentos e
fecha o loop sem emenda: o que sobra no fim (cauda das notas e eco) é somado no começo.
As músicas de PECAS (menu e Reino de Ozne de dia) são escritas nota por nota, seção por seção: têm o tema do jogo.

Saída: jogo/audio/musica/<nome>.ogg (32 kHz, estéreo). Precisa de numpy e do ffmpeg.
Trocar uma faixa: ponha outro .ogg com o mesmo nome no lugar.
"""
import math
import os
import subprocess
import sys
import zlib
from multiprocessing import Pool

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "jogo", "audio", "musica")
SR = 32000
TAU = 2 * math.pi

ESCALAS = {
    "maior": [0, 2, 4, 5, 7, 9, 11],
    "menor": [0, 2, 3, 5, 7, 8, 10],
    "harmonica": [0, 2, 3, 5, 7, 8, 11],
    "dorico": [0, 2, 3, 5, 7, 9, 10],
    "lidio": [0, 2, 4, 6, 7, 9, 11],
    "mixolidio": [0, 2, 4, 5, 7, 9, 10],
    "frigio": [0, 1, 3, 5, 7, 8, 10],
    "deserto": [0, 1, 4, 5, 7, 8, 10],
}


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ------------------------------------------------------------------ instrumentos

def _t(dur):
    return np.arange(int(SR * dur)) / SR


def _soma(f, t, parciais, decai=None, vib=0.0, vib_hz=5.2, fase=0.0):
    """Soma senoides [(múltiplo, volume, decaimento por segundo)], sem passar do limite do som digital."""
    x = np.zeros_like(t)
    v = vib * np.sin(TAU * vib_hz * t) * np.clip((t - 0.18) / 0.3, 0, 1) if vib else 0.0
    base = TAU * f * t + (v if vib else 0.0) * f / vib_hz
    for k, (m, a, d) in enumerate(parciais):
        if f * m > SR * 0.45:
            continue
        x += a * np.sin(m * base + fase * k) * (np.exp(-t * d) if d else 1.0)
    return x


def _ar(t, dur, ataque, solta):
    e = np.clip(t / max(ataque, 1e-4), 0, 1)
    return e * np.clip((dur + solta - t) / max(solta, 1e-4), 0, 1) ** 1.5


def harpa(f, dur, rng):
    t = _t(min(dur + 1.6, 3.2))
    return _soma(f, t, [(k, 1.0 / k ** 1.45, 1.5 + 1.1 * k) for k in range(1, 10)], fase=0.7) * np.clip(t / 0.003, 0, 1)


def alaude(f, dur, rng):
    t = _t(min(dur + 0.8, 2.0))
    p = [(k * (1 + 0.0004 * k * k), (1.0 if k % 2 else 0.75) / k ** 1.05, 2.6 + 0.9 * k) for k in range(1, 14)]
    return _soma(f, t, p, fase=1.3) * np.clip(t / 0.002, 0, 1)


def cravo(f, dur, rng):
    t = _t(min(dur + 0.5, 1.8))
    p = [(k, 0.9 / k ** 0.8, 2.2 + 0.7 * k) for k in range(1, 16)]
    return _soma(f, t, p, fase=2.1) * np.clip(t / 0.0015, 0, 1) * 0.7


def piano(f, dur, rng):
    """Corda batida: harmônicos um pouco esticados, duas cordas quase iguais e o toque do martelo."""
    t = _t(min(dur + 1.1, 3.4))
    brilho = min(1.0, 330.0 / max(f, 1.0)) * 0.35 + 0.75
    p = [(k * (1 + 0.00035 * k * k), 1.0 / k ** (1.15 + 0.35 / brilho), 0.9 + 0.55 * k + f / 900.0) for k in range(1, 12)]
    x = _soma(f, t, p, fase=0.9) + 0.6 * _soma(f * 1.0011, t, p, fase=1.7)
    martelo = _grave(rng.standard_normal(len(t)), 1800) * np.exp(-t * 70) * 0.35
    return (x + martelo) * np.clip(t / 0.003, 0, 1) * np.where(t > dur, np.exp(-(t - dur) * 5.0), 1.0)


def marimba(f, dur, rng):
    t = _t(0.9)
    return _soma(f, t, [(1, 1.0, 5.5), (3.93, 0.32, 14), (9.6, 0.12, 30)]) * np.clip(t / 0.002, 0, 1)


def caixinha(f, dur, rng):
    t = _t(2.2)
    return _soma(f, t, [(1, 1.0, 2.2), (2.0, 0.28, 3.4), (4.02, 0.30, 6.0), (6.8, 0.12, 12)]) * np.clip(t / 0.002, 0, 1)


def sino(f, dur, rng):
    t = _t(3.2)
    return _soma(f, t, [(1, 0.9, 1.3), (2.01, 0.45, 1.9), (2.76, 0.30, 2.6), (5.4, 0.16, 4.5), (8.9, 0.06, 8)], fase=0.4) * np.clip(t / 0.003, 0, 1)


def flauta(f, dur, rng):
    t = _t(dur + 0.16)
    x = _soma(f, t, [(1, 1.0, 0), (2, 0.24, 0), (3, 0.10, 0), (4, 0.03, 0)], vib=0.0055 * 5.2 * TAU)
    sopro = rng.standard_normal(len(t))
    sopro = np.convolve(sopro, np.ones(6) / 6, "same") * 0.035
    return (x + sopro) * _ar(t, dur, 0.055, 0.14)


def cordas(f, dur, rng):
    t = _t(dur + 0.45)
    x = np.zeros_like(t)
    for det in (-0.0032, 0.0, 0.0029):
        x += _soma(f * (1 + det), t, [(k, 1.0 / k ** 1.35, 0) for k in range(1, 9)], vib=0.003 * 5 * TAU, fase=rng.uniform(0, 6))
    return x * _ar(t, dur, 0.16, 0.42) * 0.4


def almofada(f, dur, rng):
    t = _t(dur + 1.1)
    x = np.zeros_like(t)
    for det in (-0.004, 0.0, 0.0045):
        x += _soma(f * (1 + det), t, [(k, 1.0 / k ** 2.0, 0) for k in range(1, 6)], fase=rng.uniform(0, 6))
    return x * _ar(t, dur, min(0.7, dur * 0.4), 1.0) * 0.4


def coro(f, dur, rng):
    """Vozes em 'ah': harmônicos pesados pelos formantes da vogal."""
    t = _t(dur + 0.6)
    x = np.zeros_like(t)
    for det in (-0.006, -0.002, 0.003, 0.007):
        p = []
        for k in range(1, 22):
            q = f * k
            w = sum(a * math.exp(-((q - c) / l) ** 2) for c, l, a in ((680, 190, 1.0), (1150, 230, 0.55), (2650, 420, 0.18)))
            p.append((k, (w + 0.05) / k ** 0.35, 0))
        x += _soma(f * (1 + det), t, p, vib=0.005 * 5 * TAU, vib_hz=rng.uniform(4.6, 5.6), fase=rng.uniform(0, 6))
    return x * _ar(t, dur, 0.22, 0.55) * 0.3


def metais(f, dur, rng):
    t = _t(dur + 0.12)
    brilho = np.clip(t / 0.07, 0, 1) * (0.72 + 0.28 * np.exp(-t * 3))
    x = np.zeros_like(t)
    for k in range(1, 13):
        if f * k < SR * 0.45:
            x += np.sin(TAU * f * k * t + 0.02 * k * np.sin(TAU * 5.3 * t) * np.clip((t - 0.2) * 3, 0, 1)) / k ** 0.95 * brilho ** (0.4 + 0.32 * k)
    return x * _ar(t, dur, 0.025, 0.10) * 0.55


def orgao(f, dur, rng):
    t = _t(dur + 0.08)
    return _soma(f, t, [(0.5, 0.5, 0), (1, 1.0, 0), (2, 0.6, 0), (3, 0.35, 0), (4, 0.3, 0), (6, 0.15, 0), (8, 0.12, 0)], vib=0.002 * 6 * TAU) * _ar(t, dur, 0.02, 0.08) * 0.5


def clarone(f, dur, rng):
    """Sopro grave de madeira (só harmônicos ímpares)."""
    t = _t(dur + 0.12)
    return _soma(f, t, [(1, 1.0, 0), (3, 0.5, 0), (5, 0.28, 0), (7, 0.14, 0), (9, 0.07, 0)], vib=0.003 * 5 * TAU) * _ar(t, dur, 0.04, 0.1) * 0.7


def arco(f, dur, rng):
    """Cordas em ataque curto (spiccato): o motor das músicas de aventura."""
    t = _t(min(dur, 0.16) + 0.20)
    x = np.zeros_like(t)
    for det in (-0.004, 0.0, 0.0035):
        x += _soma(f * (1 + det), t, [(k, 1.0 / k ** 1.1, 1.5 + 0.8 * k) for k in range(1, 12)], fase=rng.uniform(0, 6))
    r = _grave(rng.standard_normal(len(t)), 3500) * np.exp(-t * 60) * 0.5
    return (x + r) * np.clip(t / 0.006, 0, 1) * np.exp(-t * 9)


def trompa(f, dur, rng):
    """Metal macio e redondo: canta o tema por baixo e faz a contravoz."""
    t = _t(dur + 0.2)
    x = np.zeros_like(t)
    for det in (-0.0022, 0.0024):
        x += _soma(f * (1 + det), t, [(1, 1.0, 0), (2, 0.62, 0), (3, 0.36, 0), (4, 0.18, 0), (5, 0.09, 0), (6, 0.04, 0)], vib=0.0025 * 5 * TAU, fase=rng.uniform(0, 6))
    return x * _ar(t, dur, 0.06, 0.18) * (0.75 + 0.25 * np.clip(t / 0.25, 0, 1))


def baixo(f, dur, rng):
    t = _t(dur + 0.12)
    return np.tanh(1.4 * _soma(f, t, [(1, 1.0, 0.8), (2, 0.45, 1.8), (3, 0.2, 3.0), (4, 0.08, 5)])) * _ar(t, dur, 0.006, 0.1)


INSTRUMENTOS = {k: v for k, v in globals().items() if k in (
    "harpa", "alaude", "cravo", "piano", "marimba", "caixinha", "sino", "flauta", "cordas", "almofada", "coro", "metais", "orgao", "clarone", "baixo", "arco", "trompa")}


# ------------------------------------------------------------------ percussão

def _grave(x, corte):
    X = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / np.sqrt(1 + (fr / corte) ** 4), len(x))


def bumbo(rng):
    t = _t(0.32)
    return np.sin(TAU * (48 * t + 95 * (1 - np.exp(-t * 28)) / 28)) * np.exp(-t * 11)


def taiko(rng):
    t = _t(0.95)
    x = np.sin(TAU * (62 * t + 55 * (1 - np.exp(-t * 18)) / 18)) * np.exp(-t * 5)
    return x + _grave(rng.standard_normal(len(t)), 900) * np.exp(-t * 28) * 0.9


def caixa(rng):
    t = _t(0.22)
    r = rng.standard_normal(len(t))
    return (r - _grave(r, 900)) * np.exp(-t * 21) * 0.5 + np.sin(TAU * 185 * t) * np.exp(-t * 24) * 0.5


def chimbal(rng):
    t = _t(0.07)
    r = rng.standard_normal(len(t))
    return (r - _grave(r, 6500)) * np.exp(-t * 65) * 0.55


def chocalho(rng):
    t = _t(0.11)
    r = rng.standard_normal(len(t))
    return (r - _grave(r, 4200)) * np.sin(np.pi * np.clip(t / 0.11, 0, 1)) ** 2 * 0.35


def palma(rng):
    t = _t(0.18)
    r = rng.standard_normal(len(t))
    r = _grave(r, 3200) - _grave(r, 700)
    return r * (np.exp(-t * 32) + 0.6 * np.exp(-np.abs(t - 0.014) * 220)) * 1.3


def madeira(rng):
    t = _t(0.12)
    return (np.sin(TAU * 890 * t) + 0.5 * np.sin(TAU * 2210 * t)) * np.exp(-t * 48) * 0.6


def pingo(rng):
    """Pingo d'água na caverna / picareta ao longe."""
    t = _t(0.9)
    f = rng.choice([1320, 1760, 1980])
    return (np.sin(TAU * (f * t + 90 * (1 - np.exp(-t * 60)) / 60)) + 0.4 * np.sin(TAU * f * 2.7 * t) * np.exp(-t * 9)) * np.exp(-t * 6.5) * 0.4


def prato(rng):
    t = _t(1.8)
    r = rng.standard_normal(len(t))
    return (r - _grave(r, 3800)) * np.exp(-t * 2.6) * 0.45


def subida(rng):
    """Prato ao contrário: cresce e corta em cima do tempo forte (dura 2 s)."""
    t = _t(2.0)
    r = rng.standard_normal(len(t))
    return (r - _grave(r, 3000)) * (t / 2.0) ** 3.2 * 0.5


PERCUSSAO = {"u": subida, "b": bumbo, "t": taiko, "c": caixa, "h": chimbal, "s": chocalho, "p": palma, "m": madeira, "g": pingo, "x": prato}

# ------------------------------------------------------------------ fichas das faixas
# acordes: grau da escala (0 = tônica) por compasso. motivo: [(duração em tempos, passo da escala a partir
# da nota do acorde, ou None = pausa)], sempre 2 compassos. bateria: por instrumento, 1 caractere por
# semicolcheia (x forte, o médio, . nada) num compasso.

FAIXAS = {
    "reino_ozne_noite": dict(tom=64, escala="lidio", bpm=74, tempos=4, a=[0, 1, 0, 4, 5, 1, 4, 0], b=[2, 5, 1, 4, 2, 5, 4, 4],
        motivo=[(2, 4), (1, 5), (1, 2), (3, 1), (1, None)], solo="caixinha", solo_b="flauta", arpejo="harpa", arp=[0, 4, 7, 9, 7, 4, 2, 4],
        fundo="almofada", baixo="longo", bateria={}, eco=2.8),
    "reino_fogo": dict(tom=52, escala="deserto", bpm=112, tempos=4, a=[0, 0, 1, 0, 0, 6, 1, 0], b=[3, 3, 1, 0, 3, 6, 1, 1],
        motivo=[(0.75, 4), (0.25, 5), (0.5, 4), (0.5, 2), (1, 1), (1, 0), (0.5, 1), (0.5, 2), (1, 1), (1.5, 0), (0.5, None)], solo="alaude", solo_b="flauta",
        arpejo="alaude", arp=[0, 4, 7, 4, 0, 4, 7, 9], fundo="quinta", baixo="ritmo", bateria={"t": "x.....o.x...o...", "p": "....x.......x.o.", "s": "o.o.o.o.o.o.o.o."}, eco=1.5, oit=1),
    "reino_agua": dict(tom=65, escala="lidio", bpm=88, tempos=3, a=[0, 1, 0, 4, 5, 1, 4, 0], b=[5, 2, 1, 4, 5, 2, 1, 1],
        motivo=[(2, 4), (1, 5), (1, 4), (1, 2), (1, 1)], solo="sino", solo_b="flauta", arpejo="harpa", arp=[0, 2, 4, 7, 9, 7],
        fundo="almofada", baixo="longo", bateria={}, eco=2.6),
    "reino_floresta": dict(tom=62, escala="mixolidio", bpm=96, tempos=4, a=[0, 0, 6, 3, 0, 4, 6, 0], b=[3, 0, 3, 6, 5, 3, 6, 6],
        motivo=[(1, 4), (0.5, 5), (0.5, 4), (1, 2), (1, 0), (0.5, 1), (0.5, 2), (1, 4), (1.5, 2), (0.5, None)], solo="flauta", solo_b="clarone", arpejo="marimba",
        arp=[0, 2, 4, 2, 7, 4, 2, 4], fundo="cordas", baixo="passeio", bateria={"m": "x..o..x...x.o...", "s": "..o...o...o...o."}, eco=1.7),
    "reino_neve": dict(tom=59, escala="menor", bpm=72, tempos=4, a=[0, 5, 3, 6, 0, 2, 5, 4], b=[5, 6, 2, 0, 3, 5, 6, 6],
        motivo=[(1, 7), (1, 4), (1.5, 5), (0.5, 4), (2, 2), (1, 3), (1, 1)], solo="caixinha", solo_b="sino", arpejo="sino", arp=[0, None, 4, None, 7, None, 4, None],
        fundo="coro", baixo="longo", bateria={"s": "o...o...o...o..."}, eco=3.0),
    # Festa do Inverno Estrelado: caixinha de música e sinos sobre um balanço de valsa (melodia original)
    "festa_inverno": dict(tom=65, escala="maior", bpm=132, tempos=3, a=[0, 3, 4, 0, 5, 3, 4, 0], b=[3, 4, 2, 5, 3, 1, 4, 4],
        motivo=[(1, 4), (0.5, 5), (0.5, 7), (1, 4), (1.5, 2), (0.5, 3), (1, 1)], solo="caixinha", solo_b="flauta", arpejo="sino",
        arp=[0, None, 4, 2, 4, None], fundo="cordas", baixo="longo", bateria={"s": "o.o.o.o.o.o."}, eco=2.4),
    # Festa das Pipas: flauta e marimba num galope leve, para vento de tarde (melodia original)
    "festa_pipas": dict(tom=62, escala="maior", bpm=126, tempos=4, a=[0, 4, 5, 3, 0, 4, 3, 4], b=[5, 3, 0, 4, 5, 3, 1, 4],
        motivo=[(0.5, 4), (0.5, 5), (1, 7), (0.5, 5), (0.5, 4), (1, 2), (0.75, 4), (0.25, 5), (1, 4), (1, 2), (1, 1)], solo="flauta", solo_b="marimba", arpejo="marimba",
        arp=[0, 4, 2, 4, 7, 4, 2, 4], fundo="cordas", baixo="passeio", bateria={"m": "x..o..x...x.o...", "s": "o.ooo.ooo.ooo.oo", "b": "x.......x......."}, eco=1.5),
    "reino_pantano": dict(tom=60, escala="dorico", bpm=86, tempos=4, a=[0, 0, 3, 0, 0, 6, 3, 0], b=[5, 5, 3, 3, 6, 6, 4, 4],
        motivo=[(0.5, 0), (0.5, None), (0.5, 2), (0.5, 3), (1, 4), (1, 2), (0.75, 1), (0.25, 2), (1, 0), (1, None), (1, -1)], solo="clarone", solo_b="marimba", arpejo="marimba",
        arp=[0, None, 4, 2, None, 4, 7, None], fundo="almofada", baixo="ritmo", bateria={"b": "x.....x...x.....", "m": "...o..o....o..o.", "s": "o..oo..oo..oo..o"}, eco=1.6, solo_oit=-1),
    "reino_vento": dict(tom=64, escala="mixolidio", bpm=116, tempos=3, a=[0, 6, 3, 0, 0, 6, 4, 0], b=[3, 0, 6, 3, 5, 3, 6, 6],
        motivo=[(1, 0), (0.5, 2), (0.5, 4), (1, 7), (1.5, 6), (0.5, 4), (1, 5)], solo="flauta", solo_b="cordas", arpejo="harpa", arp=[0, 4, 7, 4, 2, 4],
        fundo="cordas", baixo="passeio", bateria={"t": "x.......o...", "s": "o.o.x.o.o.x."}, eco=2.0),
    "reino_pedra": dict(tom=55, escala="dorico", bpm=84, tempos=4, a=[0, 6, 0, 3, 0, 6, 5, 6], b=[2, 6, 3, 0, 2, 6, 4, 4],
        motivo=[(1.5, 0), (0.5, 1), (1, 2), (1, 4), (2, 3), (1, 2), (1, 1)], solo="metais", solo_b="clarone", arpejo="alaude", arp=[0, 4, 2, 4, 7, 4, 2, 4],
        fundo="quinta", baixo="longo", bateria={"t": "x.......x..o....", "m": "....x.......x..."}, eco=2.0),
    "casa": dict(tom=60, escala="maior", bpm=92, tempos=3, a=[0, 5, 3, 4, 0, 5, 1, 4], b=[3, 4, 2, 5, 3, 1, 4, 4],
        motivo=[(1, 4), (1, 2), (1, 5), (2, 4), (1, 1)], solo="caixinha", solo_b="flauta", arpejo="harpa", arp=[0, 4, 7, 9, 7, 4],
        fundo="almofada", baixo="longo", bateria={}, eco=1.5),
    # Piano Encantado: três peças para escolher tocando, e a canção da Caixa de Música (melodias originais)
    "casa_valsa": dict(tom=62, escala="maior", bpm=138, tempos=3, a=[0, 5, 1, 4, 0, 3, 4, 0], b=[5, 2, 3, 0, 5, 1, 4, 4],
        motivo=[(2, 4), (1, 5), (1, 7), (1, 6), (1, 4)], solo="piano", solo_b="cordas", arpejo="piano", arp=[None, None, 2, None, 4, None],
        fundo="cordas", baixo="longo", bateria={}, eco=1.8),
    "casa_noturno": dict(tom=57, escala="menor", bpm=66, tempos=4, a=[0, 3, 6, 2, 5, 3, 4, 0], b=[5, 6, 2, 0, 3, 5, 4, 4],
        motivo=[(1.5, 4), (0.5, 3), (1, 2), (1, 4), (3, 7), (1, None)], solo="piano", solo_b="piano", arpejo="piano", arp=[0, 4, 7, 9, 7, 4, 7, 4],
        fundo="almofada", baixo="longo", bateria={}, eco=2.6, oit=-1),
    "casa_ragtime": dict(tom=60, escala="maior", bpm=112, tempos=4, a=[0, 0, 3, 3, 4, 4, 0, 4], b=[3, 3, 0, 0, 1, 4, 0, 4],
        motivo=[(0.5, 0), (0.25, 2), (0.75, 4), (0.25, 5), (0.75, 4), (0.5, 2), (1, 5), (0.25, 4), (0.75, 2), (0.5, 1), (0.5, 2), (1, 0), (1, None)], solo="piano",
        solo_b="clarone", arpejo="piano", arp=[None, 2, None, 4, None, 2, None, 4], fundo=None, baixo="salto", bateria={"m": "....x.......x..."}, eco=0.8),
    "casa_ninar": dict(tom=65, escala="maior", bpm=76, tempos=3, a=[0, 0, 3, 0, 5, 3, 4, 0], b=[3, 0, 1, 4, 3, 0, 4, 4],
        motivo=[(1, 4), (1, 2), (1, 4), (2, 5), (1, 4)], solo="caixinha", solo_b="caixinha", arpejo="caixinha", arp=[0, None, 4, None, 2, None],
        fundo=None, baixo="longo", bateria={}, eco=2.2),
    "escola": dict(tom=57, escala="dorico", bpm=98, tempos=4, a=[0, 3, 6, 0, 0, 3, 4, 0], b=[2, 6, 3, 0, 2, 5, 4, 4],
        motivo=[(0.5, 4), (0.5, 3), (0.5, 2), (0.5, 3), (1, 4), (1, 0), (0.5, 2), (0.5, 1), (0.5, 0), (0.5, 1), (1.5, 2), (0.5, None)], solo="cravo", solo_b="flauta", arpejo="cravo",
        arp=[0, 2, 4, 2, 7, 4, 2, 4], fundo="cordas", baixo="passeio", bateria={}, eco=1.8, solo_oit=1),
    "mina": dict(tom=52, escala="menor", bpm=90, tempos=4, a=[0, 0, 5, 5, 3, 3, 6, 6], b=[0, 2, 5, 6, 0, 2, 3, 4],
        motivo=[(1, None), (0.5, 4), (0.5, 2), (2, 3), (1, None), (1, 1), (2, 0)], solo="marimba", solo_b="clarone", arpejo="marimba", arp=[0, None, None, 4, None, None, 2, None],
        fundo="almofada", baixo="ritmo", bateria={"m": "x.......x.....o.", "g": "......x.........", "b": "x.......o......."}, eco=2.8, solo_oit=1),
    "loja": dict(tom=58, escala="maior", bpm=122, tempos=4, a=[0, 5, 1, 4, 0, 5, 1, 4], b=[3, 3, 2, 5, 1, 4, 0, 4],
        motivo=[(0.5, 0), (0.5, None), (0.5, 2), (0.5, 4), (1, 5), (0.5, 4), (0.5, 2), (0.5, 3), (0.5, None), (0.5, 1), (0.5, 2), (1, 0), (1, None)], solo="marimba", solo_b="clarone",
        arpejo="harpa", arp=[None, 2, None, 4, None, 2, None, 4], fundo=None, baixo="salto", bateria={"b": "x.......x.......", "h": "..x...x...x...x.", "m": "....x.......x.o."}, eco=0.9, solo_oit=1),
    "batalha_selvagem": dict(tom=57, escala="menor", bpm=152, tempos=4, a=[0, 0, 5, 6, 0, 0, 3, 4], b=[5, 6, 0, 0, 5, 6, 4, 4],
        motivo=[(1.5, 0), (0.5, 2), (1, 4), (1, 3), (0.5, 2), (0.5, 3), (1, 1), (1.5, 2), (0.5, None)], solo="metais", solo_b="cordas", arpejo="cordas_curtas",
        arp=[0, 0, 4, 0, 2, 0, 4, 2], fundo="cordas", baixo="galope", bateria={"b": "x..x..x.x..x....", "c": "....x.......x..o", "h": "x.x.x.x.x.x.x.x."}, eco=1.1),
    "batalha_mago": dict(tom=60, escala="harmonica", bpm=140, tempos=4, a=[0, 5, 3, 4, 0, 5, 1, 4], b=[3, 0, 4, 0, 5, 3, 4, 4],
        motivo=[(0.5, 7), (0.5, 6), (0.5, 7), (0.5, 4), (1, 5), (1, 4), (0.5, 2), (0.5, 3), (0.5, 4), (0.5, 2), (1.5, 0), (0.5, None)], solo="cravo", solo_b="cordas", arpejo="cordas_curtas",
        arp=[0, 2, 4, 2, 0, 2, 4, 7], fundo="cordas", baixo="galope", bateria={"b": "x...x...x...x...", "c": "....x.......x...", "h": "..x...x...x...xo", "t": "x..............."}, eco=1.3, solo_oit=1),
    "batalha_ginasio": dict(tom=62, escala="menor", bpm=158, tempos=4, a=[0, 6, 5, 6, 0, 6, 3, 4], b=[2, 6, 0, 5, 2, 6, 4, 4],
        motivo=[(1, 4), (0.5, 4), (0.5, 5), (1, 7), (1, 4), (0.75, 3), (0.75, 2), (0.5, 1), (1.5, 2), (0.5, None)], solo="metais", solo_b="metais", arpejo="cravo",
        arp=[0, 4, 7, 4, 2, 4, 7, 4], fundo="cordas", baixo="galope", bateria={"b": "x..x..x.x..x..x.", "c": "....x.......x.oo", "h": "xoxoxoxoxoxoxoxo", "p": "............x..."}, eco=1.1),
    "batalha_raid": dict(tom=52, escala="frigio", bpm=138, tempos=4, a=[0, 1, 0, 6, 0, 1, 5, 1], b=[5, 5, 6, 6, 3, 3, 1, 1],
        motivo=[(2, 0), (1, 2), (1, 1), (1.5, 4), (0.5, 3), (1, 2), (1, 1)], solo="metais", solo_b="coro", arpejo="cordas_curtas", arp=[0, 0, 0, 4, 0, 0, 5, 4],
        fundo="coro", baixo="galope", bateria={"t": "x..x..x.x.x..x..", "b": "x.......x.......", "c": "....x.......x...", "x": "x..............."}, eco=2.2, solo_oit=1),
    "batalha_ozne": dict(tom=61, escala="harmonica", bpm=146, tempos=4, a=[0, 0, 5, 4, 0, 3, 5, 4], b=[3, 6, 2, 5, 1, 4, 0, 4],
        motivo=[(1, 0), (1, 4), (1.5, 7), (0.5, 6), (1, 5), (0.5, 4), (0.5, 5), (1, 4), (1, 2)], solo="orgao", solo_b="coro", arpejo="cravo", arp=[0, 4, 7, 9, 7, 4, 2, 4],
        fundo="coro", baixo="galope", bateria={"t": "x.....x.x.....o.", "b": "x...x...x...x...", "c": "....x.......x..o", "h": "x.x.x.x.x.x.x.x.", "x": "x..............."}, eco=2.0),
}


# ------------------------------------------------------------------ composição

class Faixa:
    def __init__(self, nome, f):
        self.nome, self.f = nome, f
        self.rng = np.random.default_rng(zlib.crc32(nome.encode()))
        self.tempo = 60.0 / f["bpm"]
        self.compasso = self.tempo * f["tempos"]
        self.compassos = 32 if f["bpm"] >= 100 else 24
        self.n = int(round(self.compassos * self.compasso * SR))
        self.seco = np.zeros((2, self.n))
        self.molhado = np.zeros((2, self.n))
        self.cache = {}

    def nota(self, grau, oitava=0):
        esc = ESCALAS[self.f["escala"]]
        return self.f["tom"] + esc[grau % 7] + 12 * (grau // 7 + oitava)

    def por(self, x, t0, vol, pan=0.0, eco=0.3):
        """Soma um som no loop (o que passa do fim volta ao começo)."""
        i = int(t0 * SR) % self.n
        esq, dir_ = math.cos((pan + 1) * math.pi / 4) * vol, math.sin((pan + 1) * math.pi / 4) * vol
        while len(x):
            k = min(len(x), self.n - i)
            for c, g in ((0, esq), (1, dir_)):
                self.seco[c, i:i + k] += x[:k] * g
                self.molhado[c, i:i + k] += x[:k] * g * eco
            x, i = x[k:], 0

    def tocar(self, inst, midi, t0, dur, vol, pan=0.0, eco=0.3):
        if inst == "cordas_curtas":
            inst, dur = "cordas", min(dur, 0.09)
        ch = (inst, midi, round(dur, 2))
        if ch not in self.cache:
            x = INSTRUMENTOS[inst](hz(midi), dur, self.rng)
            self.cache[ch] = x / max(1e-6, np.abs(x).max())
        # ouvido: o agudo soa mais forte, o grave precisa de ajuda
        peso = 2 ** ((69 - midi) / 40.0)
        jit = float(self.rng.uniform(-0.006, 0.006))
        self.por(self.cache[ch], max(0.0, t0 + jit), vol * min(peso, 1.6) * float(self.rng.uniform(0.88, 1.0)), pan, eco)

    def partes(self):
        a, b = self.f["a"], self.f["b"]
        if self.compassos == 32:
            return [("A", a, 0), ("A", a, 1), ("B", b, 1), ("A", a, 2)]
        return [("A", a, 0), ("B", b, 1), ("A", a, 2)]

    def melodia(self, acordes, c0, inst, vol, final, varia):
        """Desenvolve o motivo em frases de 8 compassos: ideia, resposta, ideia, fecho."""
        T = self.f["tempos"]
        ant = None
        notas = []
        for par in range(4):
            acorde = [acordes[par * 2], acordes[par * 2 + 1]]
            motivo = list(self.f["motivo"])
            if par == 1 or (varia and par == 2):  # resposta: o fim do motivo vai para o outro lado
                motivo = [(d, None if g is None else (g if i < len(motivo) // 2 else 4 - g + (2 if g > 4 else 0))) for i, (d, g) in enumerate(motivo)]
            if par == 3:  # fecho: primeira metade e uma nota longa de chegada
                soma, corte = 0.0, []
                for d, g in motivo:
                    if soma + d > T:
                        break
                    corte.append((d, g))
                    soma += d
                motivo = corte + ([(T - soma, None)] if soma < T else []) + [(T * 0.75, 0 if final else 4), (T * 0.25, None)]
            t = 0.0
            for d, g in motivo:
                comp = min(int(t // T), 1)
                if g is not None:
                    raiz = acorde[comp]
                    grau = raiz + g
                    # tempo forte: só nota do acorde (tira a dissonância sem perder o desenho)
                    if abs(t % T) < 1e-6 and (g % 7) not in (0, 2, 4):
                        grau -= 1
                    if ant is not None:  # oitava mais perto da nota anterior: canta em vez de pular
                        while grau - ant > 4:
                            grau -= 7
                        while ant - grau > 4:
                            grau += 7
                    while grau > 9:
                        grau -= 7
                    while grau < -3:
                        grau += 7
                    ant = grau
                    notas.append(((c0 + par * 2) * self.compasso + t * self.tempo, d * self.tempo, grau, t % T))
                t += d
        oit = self.f.get("solo_oit", 0)
        for t0, d, grau, pos in notas:
            forte = 1.0 if pos < 1e-6 else 0.86
            self.tocar(inst, self.nota(grau, oit), t0, d * 0.94, vol * forte, 0.12, 0.42)
        return notas

    def compor(self):
        f = self.f
        T = f["tempos"]
        c0 = 0
        for idx, (letra, acordes, camada) in enumerate(self.partes()):
            solo = f["solo"] if letra == "A" else f["solo_b"]
            ultimo = idx == len(self.partes()) - 1
            notas = self.melodia(acordes, c0, solo, 0.50, letra == "A", camada == 2)
            if camada == 2:  # na volta, uma segunda voz uma terça abaixo
                for t0, d, grau, pos in notas:
                    if d > self.tempo * 0.6:
                        self.tocar(f["solo_b"] if f["solo_b"] != "coro" else "cordas", self.nota(grau - 2, f.get("solo_oit", 0)), t0, d * 0.9, 0.17, -0.35, 0.45)
            for i, raiz in enumerate(acordes):
                t0 = (c0 + i) * self.compasso
                self.acomp(raiz, t0, camada, letra)
                self.ritmo(t0, camada, i, ultimo)
            c0 += 8

    def acomp(self, raiz, t0, camada, letra):
        f, T = self.f, self.f["tempos"]
        # arpejo em colcheias
        if f.get("arpejo"):
            passo = self.compasso / len(f["arp"])
            for k, g in enumerate(f["arp"]):
                if g is not None:
                    m = self.nota(raiz + g, f.get("oit", 0) - (1 if raiz + g > 8 else 0))
                    self.tocar(f["arpejo"], m, t0 + k * passo, passo * 1.1, (0.20 if k % (len(f["arp"]) // 2) else 0.27) * (0.85 if letra == "B" else 1), -0.3 if k % 2 else 0.34, 0.35)
        # fundo
        fundo = f.get("fundo")
        if fundo and (camada > 0 or f["bpm"] < 100):
            graus = (0, 4, 7) if fundo == "quinta" else (0, 2, 4)
            inst = "cordas" if fundo == "quinta" else fundo
            for k, g in enumerate(graus):
                m = self.nota(raiz + g)
                while m > 67:
                    m -= 12
                while m < 50:
                    m += 12
                self.tocar(inst, m, t0, self.compasso * 0.98, 0.115 if camada < 2 else 0.14, (-0.5, 0.0, 0.5)[k], 0.5)
        # baixo
        m = self.nota(raiz)
        while m > 47:
            m -= 12
        while m < 35:
            m += 12
        q = self.nota(raiz + 4)
        while q > 52 or q - m > 9:
            q -= 12
        b, bt = f["baixo"], self.tempo
        if b == "longo":
            self.tocar("baixo", m, t0, self.compasso * 0.9, 0.36, 0, 0.12)
        elif b == "passeio":
            for k in range(T):
                self.tocar("baixo", m if k % 2 == 0 else q, t0 + k * bt, bt * 0.8, 0.36 if k == 0 else 0.27, 0, 0.1)
        elif b == "salto":
            for k in range(T * 2):
                if k % 2 == 0:
                    self.tocar("baixo", m if k % 4 == 0 else q, t0 + k * bt / 2, bt * 0.35, 0.36, 0, 0.05)
        elif b == "ritmo":
            for p, n in ((0, m), (1.5, m), (2.5, q), (3, m)):
                self.tocar("baixo", n, t0 + p * bt, bt * 0.55, 0.36 if p == 0 else 0.28, 0, 0.1)
        elif b == "galope":
            for k in range(T * 2):
                self.tocar("baixo", (m, m, m, q)[k % 4] if k % 8 < 6 else m + (12 if k % 2 else 0), t0 + k * bt / 2, bt * 0.40, 0.36 if k % 4 == 0 else 0.27, 0, 0.05)

    def ritmo(self, t0, camada, i, ultimo):
        f = self.f
        if not f["bateria"] or (camada == 0 and f["bpm"] < 100 and i < 4):
            return
        for inst, linha in f["bateria"].items():
            passo = self.compasso / len(linha)
            for k, c in enumerate(linha):
                if c == ".":
                    continue
                if inst == "x" and i not in (0, 4):
                    continue
                if inst == "g" and i % 2:
                    continue
                vol = {"b": 0.62, "t": 0.62, "c": 0.40, "h": 0.15, "s": 0.16, "p": 0.24, "m": 0.17, "g": 0.18, "x": 0.22}[inst] * (1.0 if c == "x" else 0.55)
                ch = (inst, int(self.rng.integers(0, 3)))
                if ch not in self.cache:
                    self.cache[ch] = PERCUSSAO[inst](self.rng)
                pan = {"h": 0.25, "s": -0.3, "m": 0.35, "p": -0.2, "g": 0.5}.get(inst, 0.0)
                self.por(self.cache[ch], t0 + k * passo + float(self.rng.uniform(0, 0.004)), vol * float(self.rng.uniform(0.85, 1.0)), pan, 0.5 if inst in "tgx" else 0.12)
            # virada de caixa/tambor no fim de cada 8 compassos
        if i == 7 and f["bpm"] >= 130:
            for k in range(4):
                self.por(PERCUSSAO["t" if "t" in f["bateria"] else "c"](self.rng), t0 + self.compasso * (0.75 + k / 16), 0.24 + 0.1 * k, 0, 0.3)

    def mixar(self):
        """Eco circular (o loop não tem emenda) e volume final parecido entre as faixas."""
        n_ir = int(SR * self.f["eco"])
        t = np.arange(n_ir) / SR
        saida = np.zeros_like(self.seco)
        for c in range(2):
            ir = self.rng.standard_normal(n_ir) * np.exp(-t * 6.0 / self.f["eco"])
            ir[: int(0.012 * SR)] = 0
            ir = _grave(ir, 3800)
            ir /= math.sqrt((ir ** 2).sum())
            eco = np.fft.irfft(np.fft.rfft(self.molhado[c]) * np.fft.rfft(ir, self.n), self.n)
            saida[c] = self.seco[c] + eco * 0.8
        fr = np.fft.rfftfreq(self.n, 1 / SR)
        filtro = 1 / np.sqrt(1 + (32 / np.maximum(fr, 1e-3)) ** 6) / np.sqrt(1 + (fr / 12500) ** 8)
        saida = np.fft.irfft(np.fft.rfft(saida, axis=1) * filtro, self.n, axis=1)
        saida *= 10 ** (-19 / 20) / math.sqrt((saida ** 2).mean())
        return np.tanh(saida * 1.15) / 1.15


# ------------------------------------------------------------------ peças escritas nota por nota

class Peca(Faixa):
    """Música com melodia, acordes e arranjo escritos à mão, seção por seção (não usa motivo).

    secoes: [(acordes, melodia, arranjo)]. acordes: "D Bm G/2 A/2" (um por compasso; /2 = meio compasso).
    melodia: "A4:1 D5:1.5 -:1" (nota:tempos; - é pausa). arranjo: dict com solo [(instrumento, volume, oitavas)],
    contra (contravoz), motor, cama, baixo, bat, tom (transposição) e entrada (prato que cresce antes)."""

    def __init__(self, nome, f):
        self.sec = [(self.ler_acordes(a), self.ler_melodia(m), r) for a, m, r in f["secoes"]]
        self.nome, self.f = nome, f
        self.rng = np.random.default_rng(zlib.crc32(nome.encode()))
        self.tempo = 60.0 / f["bpm"]
        self.compasso = self.tempo * 4
        self.compassos = sum(int(sum(d for _, _, d in a) / 4) for a, _, _ in self.sec)
        for a, m, _ in self.sec:
            assert not m or abs(sum(d for _, d in m) - sum(d for _, _, d in a)) < 1e-6, (nome, sum(d for _, d in m), sum(d for _, _, d in a))
        self.n = int(round(self.compassos * self.compasso * SR))
        self.seco, self.molhado, self.cache = np.zeros((2, self.n)), np.zeros((2, self.n)), {}

    @staticmethod
    def ler_acordes(s):
        saida = []
        for x in s.split():
            x, _, meio = x.partition("/")
            r = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[x[0]]
            x = x[1:]
            if x[:1] in ("#", "b"):
                r += 1 if x[0] == "#" else -1
                x = x[1:]
            saida.append((r % 12, {"": (0, 4, 7), "m": (0, 3, 7), "sus": (0, 5, 7), "7": (0, 4, 10), "9": (0, 4, 14), "m7": (0, 3, 10)}[x], 4 / int(meio or 1)))
        return saida

    @staticmethod
    def ler_melodia(s):
        saida = []
        for x in s.split():
            n, d = x.split(":")
            m = None
            if n != "-":
                m = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[n[0]] + (1 if "#" in n else -1 if "b" in n[1:] else 0) + 12 * (int(n[-1]) + 1)
            saida.append((m, float(d)))
        return saida

    @staticmethod
    def perto(cls, alvo):
        """A nota da classe `cls` mais perto do registro `alvo`."""
        return alvo + ((cls - alvo + 6) % 12) - 6

    def compor(self):
        c0 = 0.0
        for acordes, melodia, r in self.sec:
            dur = sum(d for _, _, d in acordes)
            self.secao(c0, acordes, melodia, r)
            if r.get("entrada"):
                self.por(PERCUSSAO["u"](self.rng), (c0 * self.tempo - 2.0) % (self.n / SR), 0.30 * r["entrada"], 0, 0.3)
                self.por(prato(self.rng), c0 * self.tempo, 0.34 * r["entrada"], 0, 0.5)
            c0 += dur

    def secao(self, c0, acordes, melodia, r):
        b, tom = self.tempo, r.get("tom", 0)
        t = c0
        for m, d in melodia:
            if m is not None:
                pos = (t - c0) % 4
                forte = 1.0 if pos in (0, 2) else 0.88
                for inst, vol, oit in r["solo"]:
                    self.tocar(inst, m + tom + 12 * oit, t * b, d * b * 0.95, vol * forte, 0.08 if oit == 0 else -0.2, 0.40)
            t += d
        t = c0
        for raiz, forma, d in acordes:
            raiz = (raiz + tom) % 12
            notas = [(raiz + g) % 12 for g in forma]
            for inst, vol, alvo in r.get("cama", []):
                for k, n in enumerate(notas):
                    self.tocar(inst, self.perto(n, alvo + (k - 1) * 4), t * b, d * b * 0.98, vol, (-0.5, 0.0, 0.5)[k], 0.5)
            if r.get("contra"):  # contravoz: desce por notas do acorde, uma a cada 2 tempos
                inst, vol, alvo = r["contra"]
                for k in range(int(d // 2)):
                    self.tocar(inst, self.perto(notas[(2, 1)[k % 2]], alvo - 2 * k), (t + 2 * k) * b, 1.9 * b, vol, -0.35, 0.45)
            if r.get("motor"):
                inst, vol, alvo, des = r["motor"]
                esc = [self.perto(notas[0], alvo), self.perto(notas[1], alvo + 4), self.perto(notas[2], alvo + 7), self.perto(notas[0], alvo) + 12]
                passo = 4.0 / len(des)
                for k in range(int(d / passo)):
                    c = des[(k + int(((t - c0) % 4) / passo)) % len(des)]
                    if c != ".":
                        self.tocar(inst, esc[int(c)], (t + k * passo) * b, passo * b * 0.95, vol * (1.0 if k % 4 == 0 else 0.72), 0.32 if k % 2 else -0.28, 0.25)
            g = self.perto(raiz, 40)
            q = self.perto(notas[2], g + 5)
            for p, n, l in {"longo": [(0, g, 3.8)], "marcha": [(0, g, .9), (1.5, g, .4), (2, q, .9), (3, g, .45), (3.5, q, .4)],
                            "passeio": [(0, g, .9), (1, q, .8), (2, g, .9), (3, q, .8)],
                            "correndo": [(k * .5, g if k % 4 != 3 else q, .42) for k in range(8)]}.get(r.get("baixo"), []):
                if p < d:
                    self.tocar("baixo", n, (t + p) * b, min(l, d - p) * b, 0.40 if p == 0 else 0.29, 0, 0.1)
            t += d
        n_c = int(round((t - c0) / 4))
        for i in range(n_c):
            for inst, linha in r.get("bat", {}).items():
                for k, c in enumerate(linha):
                    if c == ".":
                        continue
                    vol = {"b": 0.66, "t": 0.70, "c": 0.42, "h": 0.15, "s": 0.17, "p": 0.26, "m": 0.18, "g": 0.18, "x": 0.22}[inst] * (1.0 if c == "x" else 0.5)
                    ch = (inst, int(self.rng.integers(0, 4)))
                    if ch not in self.cache:
                        self.cache[ch] = PERCUSSAO[inst](self.rng)
                    self.por(self.cache[ch], (c0 + i * 4 + k * 4 / len(linha)) * b + float(self.rng.uniform(0, 0.005)), vol * float(self.rng.uniform(0.85, 1.0)),
                             {"h": 0.25, "s": -0.3, "m": 0.35, "p": -0.2, "g": 0.5}.get(inst, 0.0), 0.5 if inst in "tgx" else 0.14)
            vir = r.get("virada")
            if vir and (i == n_c - 1 or i % 4 == 3 and vir != "fim"):
                n_v = 8 if i == n_c - 1 else 4
                for k in range(n_v):
                    self.por(PERCUSSAO["t" if k % 2 == 0 else "c"](self.rng), (c0 + i * 4 + 4 - (n_v - k) * 0.25) * b, 0.22 + 0.32 * k / n_v, 0.3 - 0.6 * k / n_v, 0.3)


# O tema do jogo (24/12, pedido do dono: a música inicial era entediante). A mesma melodia abre o menu, em versão de
# aventura, e volta leve e dançante no Reino de Ozne: quem ouve os dois reconhece o jogo.
TEMA_1 = "A4:1 D5:1.5 E5:.5 F#5:1 E5:.5 D5:.5 B4:2 D5:1 B4:1 D5:1 G5:1.5 F#5:.5 E5:3 A4:1 "
TEMA_A = TEMA_1 + "D5:1.5 E5:.5 F#5:1 A5:1 A5:1.5 G5:.5 F#5:1 C#5:1 D5:1 E5:.5 F#5:.5 G5:1 B5:1 A5:3 -:1"
TEMA_F = TEMA_1 + "D5:1.5 E5:.5 F#5:1 A5:1 B5:1.5 A5:.5 F#5:2 G5:1 F#5:.5 E5:.5 C#5:1 E5:1 D5:3 -:1"
AC_A = "D Bm G A D F#m G A"
AC_F = "D Bm G A D Bm G/2 A/2 D"
TEMA_B = "D5:1 F5:1 Bb5:1.5 A5:.5 G5:2 E5:1 C5:1 F#5:1 A5:2 F#5:1 D5:3 A4:1 D5:1 F5:1 Bb5:1 C6:1 C6:1.5 Bb5:.5 G5:1 E5:1 Bb5:1 A5:1 G5:1 D5:1 E5:1 A5:3"
AC_B = "Bb C D D Bb C Gm A"
TEMA_C = "F#5:2 B5:2 A5:3 C#5:1 D5:2 G5:2 F#5:4 G5:2 B5:1 E5:1 D5:2 F#5:2 B4:1 D5:1 G5:1 B5:1 C#6:4"
AC_C = "Bm F#m G D Em Bm G A"
DANCA = ("F#5:.5 A5:.5 F#5:.5 D5:.5 E5:1 F#5:1 G5:.5 B5:.5 G5:.5 E5:.5 F#5:1 D5:1 E5:.5 F#5:.5 G5:.5 E5:.5 C#5:1 A4:1 D5:1 F#5:.5 E5:.5 D5:2 "
         "F#5:.5 A5:.5 F#5:.5 D5:.5 E5:1 F#5:1 G5:.5 B5:.5 A5:.5 G5:.5 F#5:1 B5:1 A5:.5 G5:.5 F#5:.5 E5:.5 C#5:1 E5:1 D5:2.5 -:1.5")
AC_D = "D G A D D G A D"
ONDA = "0123212301232123"
AC_E = "Dm Bb F C Dm Gm Bb A"
TEMA_E = "D5:1.5 E5:.5 F5:2 D5:1 F5:1 Bb4:2 A4:1.5 Bb4:.5 C5:2 E5:1 D5:1 C5:2 D5:1.5 E5:.5 F5:1 A5:1 G5:2 D5:1 Bb4:1 F5:1 E5:1 D5:2 C#5:3 -:1"
AC_E2 = "Gm Dm Eb Bb Gm C A A"
TEMA_E2 = "Bb5:2 A5:1 G5:1 F5:3 D5:1 Eb5:1.5 F5:.5 G5:2 F5:2 D5:2 G5:1 A5:1 Bb5:1 D6:1 C6:1.5 Bb5:.5 G5:1 E5:1 A5:4 E5:1 C#5:1 A4:2"

PECAS = {
    "menu": dict(bpm=126, eco=2.0, secoes=[
        ("D Dsus D Dsus", "-:2 A5:1 D6:1 -:2 E6:1 D6:1 -:2 A5:1 D6:1 F#6:2 E6:2", dict(solo=[("sino", .22, 0)], motor=("harpa", .30, 62, "01232123"), cama=[("almofada", .12, 57)], baixo="longo")),
        (AC_A, TEMA_A, dict(solo=[("flauta", .50, 0), ("harpa", .16, 0)], motor=("arco", .17, 57, "0.1.2.1.0.1.2.1."), cama=[("cordas", .11, 57)], baixo="longo",
                            bat={"s": "o.x.o.x.o.x.o.x.", "t": "x.......o......."}, virada="fim")),
        (AC_F, TEMA_F, dict(solo=[("cordas", .46, 0), ("flauta", .22, 0)], contra=("trompa", .22, 57), motor=("arco", .20, 57, ONDA), cama=[("cordas", .10, 57)], baixo="marcha",
                            bat={"t": "x.....o.x...o...", "s": "o.x.o.x.o.x.o.xo", "c": "....o.......o..."}, virada="4", entrada=.7)),
        (AC_B, TEMA_B, dict(solo=[("trompa", .50, 0), ("metais", .20, 0)], contra=("cordas", .20, 66), motor=("arco", .24, 57, ONDA), cama=[("coro", .20, 60)], baixo="correndo",
                            bat={"t": "x..o..x.x..o..x.", "c": "....x.......x..o", "h": "o.o.o.o.o.o.o.o."}, virada="4", entrada=1.0)),
        (AC_C, TEMA_C, dict(solo=[("caixinha", .42, 0), ("flauta", .16, 0)], motor=("harpa", .24, 59, "0123212301232123"), cama=[("almofada", .16, 57), ("coro", .09, 60)], baixo="longo", bat={"t": "o..............."}, virada="fim")),
        (AC_A, TEMA_A, dict(tom=2, solo=[("metais", .36, 0), ("trompa", .26, 0), ("flauta", .18, 1)], contra=("cordas", .20, 64), motor=("arco", .25, 57, ONDA), cama=[("coro", .18, 60), ("cordas", .08, 55)],
                            baixo="correndo", bat={"t": "x..o..x.x..o..x.", "c": "....x.......x...", "h": "oooooooooooooooo", "b": "x.......x......."}, virada="4", entrada=1.0)),
        (AC_F, TEMA_F, dict(tom=2, solo=[("metais", .38, 0), ("cordas", .34, 0), ("sino", .10, 1)], contra=("trompa", .26, 59), motor=("arco", .26, 57, ONDA), cama=[("coro", .24, 62), ("cordas", .08, 55)],
                            baixo="correndo", bat={"t": "x..o..x.x..o..x.", "c": "....x.......x..x", "h": "oooooooooooooooo", "b": "x.......x......."}, virada="4", entrada=1.0)),
        ("E C D A", "B5:2 E6:2 G5:2 C6:2 A5:2 D6:2 C#6:2 E6:2", dict(solo=[("caixinha", .30, 0), ("trompa", .22, -1)], motor=("harpa", .28, 60, "01232123"), cama=[("cordas", .14, 57)], baixo="longo", bat={"t": "x..............."}, entrada=.6)),
    ]),
    # Ermo de Umbra: noite sem fim. O clarone canta baixo, o coro responde e os tambores só chegam na volta
    "ermo_umbra": dict(bpm=88, eco=2.9, secoes=[
        ("Dm Bb Dm A", "-:16", dict(solo=[], motor=("harpa", .26, 57, "0.2.1.2.0.2.3.2."), cama=[("coro", .16, 57)], baixo="longo", bat={"t": "x..............."})),
        (AC_E, TEMA_E, dict(solo=[("clarone", .46, -1), ("sino", .10, 0)], motor=("harpa", .24, 57, "0.2.1.2.0.2.3.2."), cama=[("almofada", .15, 57)], baixo="longo", bat={"t": "x.......o.......", "s": "....o.......o..."})),
        (AC_E2, TEMA_E2, dict(solo=[("flauta", .36, 0), ("caixinha", .12, 0)], contra=("clarone", .18, 57), motor=("arco", .13, 57, "0.1.2.1.0.1.2.1."), cama=[("coro", .15, 57)], baixo="longo",
                              bat={"t": "x.....o.x.......", "s": "..o...o...o...o."}, virada="fim")),
        (AC_E, TEMA_E, dict(solo=[("trompa", .40, 0), ("cordas", .24, 0)], contra=("coro", .16, 64), motor=("arco", .20, 57, "0121012101210121"), cama=[("cordas", .10, 57)], baixo="marcha",
                            bat={"t": "x..o..x...o.x...", "m": "....x.......x...", "s": "o.o.o.o.o.o.o.o."}, virada="4", entrada=.6)),
        (AC_E2, TEMA_E2, dict(solo=[("cordas", .40, 0), ("coro", .22, 0), ("sino", .08, 1)], contra=("trompa", .22, 57), motor=("arco", .20, 57, "0121012101210121"), cama=[("coro", .16, 60)], baixo="marcha",
                              bat={"t": "x..o..x.x..o..x.", "m": "....x.......x...", "x": "x..............."}, virada="fim", entrada=.7)),
        ("Dm Bb Gm A", "D5:3 A4:1 F4:4 G4:2 Bb4:2 A4:4", dict(solo=[("caixinha", .30, 0)], motor=("harpa", .24, 57, "0.2.1.2.0.2.3.2."), cama=[("coro", .14, 57)], baixo="longo", bat={"t": "x..............."})),
    ]),
    "reino_ozne_dia": dict(bpm=116, eco=1.3, secoes=[
        ("D G A D", "-:16", dict(tom=-2, solo=[], motor=("alaude", .32, 57, "0.21321.0.21321."), baixo="passeio", bat={"m": "x..o..x...x.o...", "s": "o.x.o.x.o.x.o.x."})),
        (AC_A, TEMA_A, dict(tom=-2, solo=[("flauta", .50, 0)], motor=("alaude", .26, 57, "0.21321.0.21321."), cama=[("cordas", .07, 57)], baixo="passeio",
                            bat={"m": "x..o..x...x.o...", "s": "o.x.o.x.o.x.o.x."})),
        (AC_F, TEMA_F, dict(tom=-2, solo=[("flauta", .42, 0), ("alaude", .26, 0)], contra=("clarone", .16, 57), motor=("marimba", .24, 60, "0.21321.0.21321."), cama=[("cordas", .08, 57)], baixo="marcha",
                            bat={"m": "x..o..x...x.o...", "s": "o.xoo.xoo.xoo.xo", "p": "....x.......x...", "b": "x.......x......."}, virada="fim")),
        (AC_D, DANCA, dict(tom=-2, solo=[("alaude", .46, 0), ("marimba", .24, 0)], contra=("flauta", .16, 69), motor=("arco", .13, 57, "0.1.2.1.0.1.2.1."), baixo="passeio",
                           bat={"p": "....x..o....x...", "b": "x.....o.x.......", "s": "o.xoo.xoo.xoo.xo", "m": "..o..o....o..o.."})),
        (AC_C, TEMA_C, dict(tom=-2, solo=[("caixinha", .36, 0), ("flauta", .24, 0)], motor=("harpa", .24, 59, "01232123"), cama=[("cordas", .10, 57)], baixo="longo", bat={"s": "o...o...o...o..."}, virada="fim")),
        (AC_D, DANCA, dict(tom=-2, solo=[("flauta", .40, 0), ("alaude", .30, 0)], contra=("clarone", .18, 57), motor=("marimba", .22, 60, "0.21321.0.21321."), cama=[("cordas", .07, 57)], baixo="marcha",
                           bat={"p": "....x..o....x.o.", "b": "x.....o.x.......", "s": "o.xoo.xoo.xoo.xo", "m": "x..o..x...x.o..."}, entrada=.35)),
        (AC_F, TEMA_F, dict(tom=-2, solo=[("cordas", .36, 0), ("flauta", .30, 0), ("harpa", .16, 0)], contra=("trompa", .18, 57), motor=("alaude", .22, 57, "0.21321.0.21321."), cama=[("cordas", .08, 57)], baixo="marcha",
                            bat={"m": "x..o..x...x.o...", "s": "o.xoo.xoo.xoo.xo", "p": "....x.......x...", "b": "x.......x......."}, virada="4", entrada=.35)),
    ]),
}


# ------------------------------------------------------------------ vinhetas curtas (sem loop)

def vinheta(eventos, dur, eco=1.6, semente=1):
    """eventos: [(instrumento, midi, início, duração, volume)]; percussão usa a letra e midi 0."""
    f = Faixa.__new__(Faixa)
    f.f = {"eco": eco, "tom": 60, "escala": "maior"}
    f.rng = np.random.default_rng(semente)
    f.n = int(dur * SR)
    f.seco, f.molhado, f.cache = np.zeros((2, f.n)), np.zeros((2, f.n)), {}
    for inst, midi, t0, d, vol in eventos:
        if inst in PERCUSSAO:
            f.por(PERCUSSAO[inst](f.rng)[: max(1, f.n - int(t0 * SR))], t0, vol, 0, 0.4)
        else:
            x = INSTRUMENTOS[inst](hz(midi), d, f.rng)
            f.por((x / np.abs(x).max())[: max(1, f.n - int(t0 * SR) - 1)], t0, vol, 0, 0.45)
    y = f.mixar()
    k = int(SR * 0.5)
    y[:, -k:] *= np.linspace(1, 0, k) ** 1.5
    return y * 0.95 / max(1e-6, np.abs(y).max()) * 0.8


def _acorde(inst, notas, t0, d, vol):
    return [(inst, m, t0, d, vol) for m in notas]


def vinhetas():
    v = {}
    # vitória: três toques, sobe, e o acorde abre
    v["vitoria"] = vinheta([("metais", m, t, d, 0.5) for m, t, d in ((67, 0, .13), (67, .16, .13), (71, .32, .13), (74, .48, .42), (72, .95, .18), (74, 1.15, .18), (79, 1.35, 1.5))]
        + _acorde("cordas", (55, 62, 67, 71), 1.35, 1.6, 0.22) + [("t", 0, 0, 0, .4), ("t", 0, .48, 0, .4), ("t", 0, 1.35, 0, .6), ("x", 0, 1.35, 0, .4)]
        + [("sino", m, 1.5 + i * .11, .6, .16) for i, m in enumerate((83, 86, 91, 95))], 4.2, 1.6, 11)
    v["captura"] = vinheta([("caixinha", m, i * .12, .5, .4) for i, m in enumerate((72, 76, 79, 83, 84))] + _acorde("cordas", (60, 64, 67, 71), .48, 1.2, .2)
        + [("sino", 96, .62, 1, .18), ("x", 0, .48, 0, .2)], 2.8, 1.5, 12)
    v["derrota"] = vinheta([("clarone", m, t, d, .5) for m, t, d in ((64, 0, .45), (62, .5, .45), (59, 1.0, .5), (57, 1.6, 1.4))] + _acorde("almofada", (45, 52, 57, 60), 1.5, 1.5, .25), 4.2, 2.2, 13)
    v["conquista_jingle"] = vinheta([("metais", m, t, d, .42) for m, t, d in ((60, 0, .12), (64, .12, .12), (67, .24, .12), (72, .36, .9))] + _acorde("cordas", (48, 55, 64, 67), .36, 1.1, .2)
        + [("sino", m, .42 + i * .07, .5, .17) for i, m in enumerate((84, 88, 91, 96))] + [("t", 0, .36, 0, .5), ("x", 0, .36, 0, .35)], 2.8, 1.4, 14)
    # revelação de espírito: quanto mais raro, maior a orquestra
    v["revela_incomum"] = vinheta([("harpa", m, i * .08, .6, .35) for i, m in enumerate((69, 73, 76, 81))] + _acorde("almofada", (57, 64, 69), .3, 1.4, .3), 3.0, 1.8, 21)
    v["revela_raro"] = vinheta([("harpa", m, i * .06, .6, .3) for i, m in enumerate((64, 69, 73, 76, 81, 85))] + _acorde("cordas", (57, 61, 64, 69), .36, 1.8, .28)
        + [("sino", 93, .4, 1, .2), ("x", 0, .36, 0, .35), ("t", 0, .36, 0, .5)], 3.6, 2.2, 22)
    v["revela_epico"] = vinheta(_acorde("coro", (53, 60, 65, 69), .15, 2.6, .3) + _acorde("metais", (53, 60, 65, 69), .15, .5, .25) + _acorde("metais", (55, 62, 67, 71), .75, .5, .25)
        + _acorde("metais", (57, 64, 69, 73, 76), 1.35, 1.8, .28) + [("t", 0, .15, 0, .8), ("t", 0, .75, 0, .7), ("t", 0, 1.35, 0, 1.0), ("x", 0, 1.35, 0, .5)]
        + [("sino", m, 1.5 + i * .09, .8, .18) for i, m in enumerate((81, 85, 88, 93))], 5.0, 2.6, 23)
    v["revela_lendario"] = vinheta(_acorde("coro", (50, 57, 62, 65), 0, 1.5, .32) + _acorde("coro", (46, 58, 62, 65), 1.5, 1.4, .34) + _acorde("coro", (48, 60, 64, 67), 2.9, 1.2, .36)
        + _acorde("coro", (50, 57, 62, 66, 69, 74), 4.1, 3.0, .4) + [("metais", m, t, d, .5) for m, t, d in ((62, 0, .6), (69, .7, .7), (70, 1.5, .5), (69, 2.0, .35), (65, 2.4, .4), (67, 2.9, .5), (72, 3.45, .55), (74, 4.1, 2.6))]
        + _acorde("orgao", (38, 50, 57), 4.1, 2.6, .25) + [("t", 0, t, 0, .9) for t in (0, .75, 1.5, 2.25, 2.9, 3.3, 3.6, 3.85, 4.1)] + [("x", 0, 0, 0, .5), ("x", 0, 4.1, 0, .8)]
        + [("sino", m, 4.25 + i * .08, 1, .2) for i, m in enumerate((86, 90, 93, 98, 102))] + [("harpa", 50 + g, 3.6 + i * .035, .5, .22) for i, g in enumerate((0, 4, 7, 12, 16, 19, 24, 28, 31, 36))], 8.6, 3.0, 24)
    v["evolucao_jingle"] = vinheta([("harpa", m, i * .07, .5, .3) for i, m in enumerate((60, 64, 67, 72, 76, 79, 84))] + _acorde("coro", (60, 67, 72, 76), .5, 2.0, .28) + _acorde("metais", (60, 67, 72, 76), .5, 1.6, .2)
        + [("t", 0, .5, 0, .8), ("x", 0, .5, 0, .5)] + [("sino", m, .7 + i * .1, .8, .18) for i, m in enumerate((84, 88, 91, 96))], 4.0, 2.2, 25)
    return v


# ------------------------------------------------------------------ gravação

def gravar(nome, y):
    os.makedirs(SAIDA, exist_ok=True)
    destino = os.path.join(SAIDA, nome + ".ogg")
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        "-c:a", "libvorbis", "-q:a", "2", destino], input=y.T.astype("<f4").tobytes())
    if p.returncode:
        raise SystemExit("ffmpeg falhou em " + nome)
    emenda = float(np.abs(y[:, 0] - y[:, -1]).max())
    return "ok %-18s %5.1f s  %4d KB  pico %.2f  volume %.1f dB  emenda %.3f" % (
        nome, y.shape[1] / SR, os.path.getsize(destino) // 1024, np.abs(y).max(), 20 * math.log10(math.sqrt((y ** 2).mean())), emenda)


def fazer(nome):
    if nome in PECAS:
        f = Peca(nome, PECAS[nome])
        f.compor()
        return gravar(nome, f.mixar())
    if nome in FAIXAS:
        f = Faixa(nome, FAIXAS[nome])
        f.compor()
        return gravar(nome, f.mixar())
    return gravar(nome, vinhetas()[nome])


def main():
    nomes = sys.argv[1:]
    if not nomes:
        for nome, y in vinhetas().items():
            print(gravar(nome, y))
        nomes = list(dict.fromkeys([*FAIXAS, *PECAS]))
    with Pool(min(4, len(nomes))) as p:
        for linha in p.imap_unordered(fazer, nomes):
            print(linha, flush=True)


if __name__ == "__main__":
    main()
