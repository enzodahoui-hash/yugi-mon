#!/usr/bin/env python3
"""Gera os efeitos sonoros e um grito próprio para cada espécie (Fase O1).

Tudo é sintetizado aqui, em Python puro (sem bibliotecas extras), com semente fixa:
rodar de novo dá exatamente os mesmos arquivos.

    python ferramentas/gerar_sons.py            efeitos + gritos
    python ferramentas/gerar_sons.py efeitos    só os efeitos
    python ferramentas/gerar_sons.py vozes      só os gritos
    python ferramentas/gerar_sons.py vozes brasalim marevoa   só essas espécies

Saída: jogo/audio/sfx/<nome>.wav e jogo/audio/vozes/<especie>.wav (22050 Hz, 16 bits, mono).
Um grito feito à mão (ou numa IA de som) com o mesmo nome substitui o gerado: basta não rodar
`vozes` para aquela espécie de novo.
"""
import json
import math
import os
import random
import struct
import sys
import wave
import zlib

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JOGO = os.path.join(RAIZ, "jogo")
SR = 22050
TAU = 2 * math.pi


# ------------------------------------------------------------------ básicos

def salvar(caminho, amostras, ganho=0.9):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    pico = max(1e-6, max(abs(a) for a in amostras))
    k = ganho / pico
    # rampa de 4 ms nas pontas para não estalar
    n = len(amostras)
    r = min(int(SR * 0.004), n // 2)
    dados = bytearray()
    for i, a in enumerate(amostras):
        f = 1.0
        if i < r:
            f = i / r
        elif i > n - r:
            f = (n - i) / r
        dados += struct.pack("<h", int(max(-1.0, min(1.0, a * k * f)) * 32767))
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(dados))


def env(t, dur, ataque=0.01, queda=0.3):
    """Envelope simples: sobe em `ataque` s e cai exponencialmente até o fim."""
    if t < ataque:
        return t / ataque
    x = (t - ataque) / max(1e-6, dur - ataque)
    return max(0.0, (1 - x)) ** (1.0 / max(0.05, queda))


def onda(tipo, fase):
    fase %= 1.0
    if tipo == "seno":
        return math.sin(TAU * fase)
    if tipo == "quadrada":
        return 1.0 if fase < 0.5 else -1.0
    if tipo == "serra":
        return 2 * fase - 1
    if tipo == "triangulo":
        return 4 * abs(fase - 0.5) - 1
    return 0.0


class PassaBaixa:
    def __init__(self, corte):
        self.a = 1 - math.exp(-TAU * corte / SR)
        self.y = 0.0

    def __call__(self, x):
        self.y += self.a * (x - self.y)
        return self.y


def tom(freq_fn, dur, tipo="seno", vol=1.0, ataque=0.005, queda=0.4):
    """freq_fn(t) -> Hz. Devolve a lista de amostras."""
    n = int(SR * dur)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / SR
        fase += freq_fn(t) / SR
        out.append(onda(tipo, fase) * env(t, dur, ataque, queda) * vol)
    return out


def ruido(dur, rng, corte=4000, vol=1.0, ataque=0.002, queda=0.3):
    n = int(SR * dur)
    lp = PassaBaixa(corte)
    return [lp(rng.uniform(-1, 1)) * env(i / SR, dur, ataque, queda) * vol for i in range(n)]


def mix(*faixas, em=None):
    """Soma faixas; `em` = lista de deslocamentos (s) para cada uma."""
    em = em or [0.0] * len(faixas)
    tam = max(int(d * SR) + len(f) for f, d in zip(faixas, em))
    out = [0.0] * tam
    for f, d in zip(faixas, em):
        o = int(d * SR)
        for i, a in enumerate(f):
            out[o + i] += a
    return out


# ------------------------------------------------------------------ efeitos

def efeitos():
    rng = random.Random(7)
    s = {}
    s["ui_clique"] = tom(lambda t: 1400 - 2000 * t, 0.05, "quadrada", 0.5, queda=0.2)
    s["ui_abrir"] = tom(lambda t: 500 + 2500 * t, 0.16, "triangulo", 0.7)
    s["ui_fechar"] = tom(lambda t: 900 - 2500 * t, 0.14, "triangulo", 0.7)
    s["ui_erro"] = mix(tom(lambda t: 220, 0.12, "quadrada", 0.5), tom(lambda t: 180, 0.16, "quadrada", 0.5), em=[0, 0.1])
    s["moeda"] = mix(tom(lambda t: 1568, 0.08, "quadrada", 0.4), tom(lambda t: 2093, 0.25, "quadrada", 0.4), em=[0, 0.06])
    s["aco"] = mix(tom(lambda t: 660, 0.4, "seno", 0.6, queda=0.25), tom(lambda t: 1717, 0.3, "seno", 0.3, queda=0.2),
                   tom(lambda t: 2830, 0.2, "seno", 0.2, queda=0.15))
    notas = [523, 659, 784, 1047]
    s["nivel"] = mix(*[tom(lambda t, f=f: f, 0.18 if i < 3 else 0.5, "quadrada", 0.35) for i, f in enumerate(notas)],
                     em=[i * 0.09 for i in range(4)])
    s["evolucao"] = mix(tom(lambda t: 200 * 2 ** (t * 2.5), 1.4, "serra", 0.25, ataque=0.6, queda=0.6),
                        ruido(1.4, rng, 6000, 0.15, ataque=0.8, queda=0.5),
                        *[tom(lambda t, f=f: f, 0.6, "seno", 0.35) for f in (784, 988, 1175, 1568)], em=[0, 0, 1.2, 1.25, 1.3, 1.35])
    s["captura_tremer"] = mix(*[ruido(0.07, rng, 1500, 0.8) for _ in range(3)], em=[0, 0.22, 0.44])
    s["captura_ok"] = mix(tom(lambda t: 1200, 0.06, "quadrada", 0.4),
                          *[tom(lambda t, f=f: f, 0.25, "triangulo", 0.5) for f in (784, 1047, 1319)], em=[0, 0.1, 0.18, 0.26])
    s["captura_falha"] = mix(ruido(0.15, rng, 3000, 0.7), tom(lambda t: 400 - 300 * t, 0.35, "serra", 0.35), em=[0, 0.05])
    s["arremesso"] = ruido(0.3, rng, 2500, 0.6, ataque=0.1, queda=0.5)
    s["totem_girar"] = mix(*[tom(lambda t, f=f: f, 0.08, "triangulo", 0.4) for f in (600, 750, 900, 1050, 1200, 1500)],
                           em=[i * 0.07 for i in range(6)])
    s["batida_mina"] = mix(ruido(0.12, rng, 5000, 0.9, queda=0.15), tom(lambda t: 180 - 80 * t, 0.15, "triangulo", 0.8, queda=0.2),
                           tom(lambda t: 2400, 0.12, "seno", 0.15, queda=0.15))
    s["veio_quebra"] = mix(ruido(0.5, rng, 2500, 1.0, queda=0.4), tom(lambda t: 120 - 60 * t, 0.4, "triangulo", 0.8),
                           *[tom(lambda t, f=f: f, 0.15, "seno", 0.2) for f in (1800, 2600, 3300)], em=[0, 0, 0.05, 0.1, 0.15])
    s["passo"] = ruido(0.06, rng, 900, 0.6, queda=0.2)
    s["porta"] = mix(tom(lambda t: 300 + 200 * math.sin(t * 30), 0.35, "serra", 0.15), ruido(0.1, rng, 800, 0.8), em=[0, 0.3])
    s["critico"] = mix(ruido(0.2, rng, 7000, 0.8), tom(lambda t: 1500 - 1200 * t, 0.2, "quadrada", 0.4))
    s["cura"] = mix(*[tom(lambda t, f=f: f + 15 * math.sin(t * 40), 0.5, "seno", 0.35, ataque=0.05) for f in (659, 880, 1109)],
                    em=[0, 0.08, 0.16])
    s["buff"] = tom(lambda t: 400 * 2 ** (t * 4), 0.45, "triangulo", 0.6)
    s["debuff"] = tom(lambda t: 800 * 2 ** (-t * 4), 0.45, "serra", 0.4)
    s["desmaio"] = mix(tom(lambda t: 500 * 2 ** (-t * 2.5), 0.9, "quadrada", 0.3), ruido(0.6, rng, 600, 0.3), em=[0, 0.2])
    s["conquista"] = mix(*[tom(lambda t, f=f: f, 0.3 if i < 4 else 0.9, "quadrada", 0.3) for i, f in enumerate((523, 659, 784, 1047, 1319))],
                         ruido(0.9, rng, 8000, 0.08, ataque=0.3), em=[0, 0.08, 0.16, 0.24, 0.32, 0.32])
    s["login"] = mix(*[tom(lambda t, f=f: f, 0.4, "seno", 0.4) for f in (880, 1109, 1319)], em=[0, 0.1, 0.2])
    s["carta"] = mix(ruido(0.12, rng, 4000, 0.5, ataque=0.05), tom(lambda t: 1000 + 1500 * t, 0.15, "seno", 0.3), em=[0, 0.08])
    s["supremo"] = mix(tom(lambda t: 60 + 40 * t, 1.5, "serra", 0.5, ataque=0.4, queda=0.6), ruido(1.5, rng, 3000, 0.4, ataque=0.5),
                       tom(lambda t: 120, 1.0, "quadrada", 0.2, ataque=0.3))
    # golpe por elemento
    s["golpe_fogo"] = mix(ruido(0.5, rng, 3500, 0.9, ataque=0.02, queda=0.4), tom(lambda t: 90, 0.4, "serra", 0.3))
    s["golpe_agua"] = mix(*[tom(lambda t, b=b: b * 2 ** (t * 10), 0.08, "seno", 0.5) for b in (300, 420, 350, 500, 380)],
                          ruido(0.4, rng, 1200, 0.4), em=[0, 0.05, 0.11, 0.16, 0.22, 0])
    s["golpe_floresta"] = mix(ruido(0.35, rng, 6000, 0.5, ataque=0.05), tom(lambda t: 700 + 300 * math.sin(t * 60), 0.3, "triangulo", 0.3))
    s["golpe_pedra"] = mix(ruido(0.3, rng, 700, 1.0, queda=0.25), tom(lambda t: 70, 0.3, "triangulo", 0.8))
    s["golpe_vento"] = ruido(0.6, rng, 2200, 0.9, ataque=0.2, queda=0.6)
    s["golpe_neve"] = mix(ruido(0.4, rng, 8000, 0.3), *[tom(lambda t, f=f: f, 0.4, "seno", 0.25) for f in (2093, 2637, 3136)], em=[0, 0, 0.05, 0.1])
    s["golpe_pantano"] = mix(tom(lambda t: 90 + 30 * math.sin(t * 25), 0.5, "quadrada", 0.4), ruido(0.4, rng, 500, 0.6))
    s["golpe_metal"] = mix(tom(lambda t: 523, 0.6, "seno", 0.5, queda=0.2), tom(lambda t: 1397, 0.5, "seno", 0.3, queda=0.15),
                           tom(lambda t: 2370, 0.3, "seno", 0.2, queda=0.1), ruido(0.05, rng, 6000, 0.8))
    s["golpe_eletrico"] = mix(*[tom(lambda t, f=f: f * (1 + 0.3 * (int(t * 60) % 2)), 0.4, "quadrada", 0.3) for f in (120, 180)],
                              ruido(0.4, rng, 9000, 0.3))
    s["golpe_neutro"] = mix(ruido(0.15, rng, 1800, 0.9, queda=0.2), tom(lambda t: 150 - 80 * t, 0.15, "triangulo", 0.6))
    # fantasma: um sopro ao contrário, um lamento que desce e um batimento grave
    s["golpe_fantasma"] = mix(ruido(0.55, random.Random(71), 1500, 0.6, ataque=0.35, queda=0.12),
                              tom(lambda t: 620 * 2 ** (-t * 1.5) * (1 + 0.03 * math.sin(t * 42)), 0.65, "seno", 0.5, ataque=0.12),
                              tom(lambda t: 655 * 2 ** (-t * 1.5) * (1 + 0.03 * math.sin(t * 37)), 0.65, "seno", 0.35, ataque=0.16),
                              tom(lambda t: 62, 0.4, "triangulo", 0.6), em=[0, 0.12, 0.12, 0.3])
    # dragão: rugido grave que abre, com o estalo das escamas por cima
    s["golpe_dragao"] = mix(tom(lambda t: 95 + 70 * math.sin(math.pi * min(1, t / 0.5)) + 9 * math.sin(t * 190), 0.6, "serra", 0.5, ataque=0.06, queda=0.3),
                            ruido(0.55, random.Random(83), 900, 0.8, ataque=0.08, queda=0.3),
                            tom(lambda t: 48, 0.5, "triangulo", 0.7), ruido(0.08, random.Random(84), 5200, 0.5), em=[0, 0, 0.05, 0.28])
    # recompensas, baús e a revelação dos Espíritos (semente própria: não muda os sons de cima)
    rng = random.Random(70)
    s["recompensa"] = mix(*[tom(lambda t, f=f: f, 0.35, "triangulo", 0.4, queda=0.3) for f in (1047, 1319, 1568, 2093)], em=[0, 0.07, 0.14, 0.21])
    s["doce"] = mix(*[tom(lambda t, b=b: b * 2 ** (t * 3), 0.12, "seno", 0.5) for b in (700, 930, 1240)], em=[0, 0.09, 0.18])
    s["bau_tremer"] = mix(*[ruido(0.06, rng, 1100, 0.9) for _ in range(4)], *[tom(lambda t: 140 - 200 * t, 0.07, "triangulo", 0.7) for _ in range(4)],
                          em=[0, 0.09, 0.17, 0.25, 0, 0.09, 0.17, 0.25])
    s["bau_abrir"] = mix(tom(lambda t: 160 + 60 * math.sin(t * 22) + 120 * t, 0.45, "serra", 0.2), ruido(0.35, rng, 1500, 0.35, ataque=0.05),
                         tom(lambda t: 300 * 2 ** (t * 2.2), 0.8, "triangulo", 0.35, ataque=0.2), em=[0, 0, 0.2])
    s["bau_estouro"] = mix(ruido(1.1, rng, 5200, 0.9, queda=0.3), tom(lambda t: 95 * 2 ** (-t * 1.6), 1.0, "triangulo", 1.0, queda=0.4),
                           *[tom(lambda t, f=f: f, 0.8, "seno", 0.16) for f in (1319, 1760, 2217, 2637)], em=[0, 0, 0.06, 0.12, 0.18, 0.24])
    s["suspense"] = mix(tom(lambda t: 55 * 2 ** (t * 0.55), 2.6, "serra", 0.35, ataque=1.6, queda=0.9), tom(lambda t: 82.5 * 2 ** (t * 0.55), 2.6, "triangulo", 0.4, ataque=1.8, queda=0.9),
                        ruido(2.6, rng, 2600, 0.30, ataque=2.2, queda=0.9))
    s["batimento"] = mix(tom(lambda t: 70 - 60 * t, 0.16, "seno", 1.0), tom(lambda t: 60 - 60 * t, 0.2, "seno", 0.8), em=[0, 0.2])
    s["selo_gravar"] = mix(tom(lambda t: 900 + 900 * t, 0.12, "triangulo", 0.5), tom(lambda t: 1760, 0.3, "seno", 0.35), em=[0, 0.08])
    s["ovo_chocar"] = mix(*[ruido(0.05, rng, 5000, 0.8) for _ in range(3)], *[tom(lambda t, f=f: f, 0.3, "triangulo", 0.45) for f in (784, 988, 1319)],
                          em=[0, 0.16, 0.3, 0.42, 0.5, 0.58])
    s["viagem"] = mix(ruido(0.9, rng, 2600, 0.5, ataque=0.35, queda=0.6), tom(lambda t: 330 * 2 ** (t * 1.8), 0.9, "seno", 0.4, ataque=0.3))
    s["encontro"] = mix(*[tom(lambda t, f=f: f, 0.11, "quadrada", 0.35) for f in (392, 523, 392, 523, 659, 880)], em=[i * 0.075 for i in range(6)])
    s["bonus"] = mix(*[tom(lambda t, f=f: f, 0.16, "quadrada", 0.3) for f in (880, 1175, 1760)], em=[0, 0.06, 0.12])
    # prêmio raro (M6): a luz que sobe do chão e o sino que fica no ar; o lendário tem o grave e mais uma volta de sinos
    rng = random.Random(126)
    def sino(f, dur, vol):
        return mix(tom(lambda t: f, dur, "seno", vol, queda=0.35), tom(lambda t: f * 2.76, dur * 0.5, "seno", vol * 0.35, queda=0.2), tom(lambda t: f * 5.4, dur * 0.25, "seno", vol * 0.18, queda=0.15))
    s["premio_epico"] = mix(tom(lambda t: 220 * 2 ** (t * 3.4), 0.5, "triangulo", 0.35, ataque=0.3, queda=0.3), ruido(0.6, rng, 7000, 0.14, ataque=0.35, queda=0.4),
                            *[sino(f, 1.3, 0.34) for f in (740, 1109, 1480)], em=[0, 0, 0.42, 0.52, 0.62])
    s["premio_lendario"] = mix(tom(lambda t: 110 * 2 ** (t * 2.6), 0.8, "serra", 0.22, ataque=0.5, queda=0.4), ruido(0.9, rng, 7500, 0.18, ataque=0.6, queda=0.4),
                               tom(lambda t: 73.4 - 8 * t, 1.6, "triangulo", 0.8, queda=0.5), *[sino(f, 1.9, 0.32) for f in (587, 880, 1175, 1480, 1760, 2349)],
                               em=[0, 0, 0.72, 0.72, 0.84, 0.96, 1.08, 1.2, 1.38])
    if len(sys.argv) > 2 and sys.argv[1] == "efeitos":  # só os pedidos: efeitos <nome> ...
        s = {k: v for k, v in s.items() if k in sys.argv[2:]}
    for nome, a in s.items():
        salvar(os.path.join(JOGO, "audio", "sfx", nome + ".wav"), a)
    print("ok %d efeitos" % len(s))


# ------------------------------------------------------------------ gritos

def estagios(especies):
    """Estágio de cada espécie na linha (1 = filhote) e tamanho da linha."""
    pai = {}
    for k, v in especies.items():
        ev = v.get("evolucao")
        if ev and ev.get("para") in especies:
            pai[ev["para"]] = k
    est = {}
    for k in especies:
        n, x = 1, k
        while x in pai and n < 5:
            x = pai[x]
            n += 1
        est[k] = (n, x)  # x = raiz da linha
    return est


def grito(id_, esp, estagio, raiz):
    # A raiz da linha fixa a "família" do som; a espécie muda detalhes.
    rf = random.Random(zlib.crc32(raiz.encode()))
    re_ = random.Random(zlib.crc32(id_.encode()))
    elem = (esp.get("elementos") or ["neutro"])[0]
    classe = esp.get("classe", "")
    lend = esp.get("raridade") in ("lendaria", "mitica", "suprema")

    base = rf.uniform(380, 720) / (1.0 + 0.42 * (estagio - 1))
    if lend:
        base *= 0.6
    base *= re_.uniform(0.95, 1.05)
    silabas = rf.choice([1, 2, 2, 3]) if estagio == 1 else rf.choice([1, 2, 2])
    contorno = rf.choice(["sobe", "desce", "sobe_desce", "plano"])
    vibr = rf.uniform(4, 9)
    dur_sil = (0.16 + 0.07 * estagio + (0.15 if lend else 0)) * re_.uniform(0.9, 1.1)
    tipo = {"fogo": "serra", "agua": "seno", "floresta": "triangulo", "pedra": "quadrada", "vento": "triangulo",
            "neve": "seno", "pantano": "quadrada", "metal": "seno", "eletrico": "quadrada", "fantasma": "seno", "dragao": "serra"}.get(elem, "triangulo")
    corte = 5200 / (1.0 + 0.35 * (estagio - 1))

    faixas, em = [], []
    t0 = 0.0
    for s_i in range(silabas):
        d = dur_sil * (1.4 if s_i == silabas - 1 else 1.0)
        f0 = base * (1.0 + 0.12 * (s_i % 2 if contorno != "plano" else 0)) * re_.uniform(0.97, 1.03)

        def freq(t, f0=f0, d=d):
            x = t / d
            k = {"sobe": 1 + 0.35 * x, "desce": 1.3 - 0.4 * x, "sobe_desce": 1 + 0.4 * math.sin(math.pi * x), "plano": 1.0}[contorno]
            v = 1 + 0.025 * math.sin(TAU * vibr * t)
            return f0 * k * v

        n = int(SR * d)
        lp = PassaBaixa(corte)
        rn = random.Random(zlib.crc32((id_ + str(s_i)).encode()))
        fase = fase2 = 0.0
        out = []
        for i in range(n):
            t = i / SR
            f = freq(t)
            fase += f / SR
            a = onda(tipo, fase)
            if elem == "metal":  # FM: brilho metálico
                fase2 += f * 1.41 / SR
                a = math.sin(TAU * fase + 2.2 * math.sin(TAU * fase2))
            elif elem == "neve":
                a = 0.7 * a + 0.3 * math.sin(TAU * fase * 3.01)
            elif elem == "agua":
                a *= 0.75 + 0.25 * math.sin(TAU * 22 * t)  # borbulha
            elif elem == "pantano":
                a *= 0.55 + 0.45 * (1 if math.sin(TAU * 28 * t) > 0 else -0.2)  # coaxo
            elif elem == "fantasma":  # lamento que treme e sopro
                a = a * (0.55 + 0.45 * math.sin(TAU * 5.5 * t)) + 0.22 * rn.uniform(-1, 1)
            elif elem == "eletrico":
                a *= 0.6 + 0.4 * (1 if (int(t * 90) % 2) else -1)  # zumbido
            elif elem == "fogo":
                if rn.random() < 0.004:
                    a += rn.uniform(-1.5, 1.5)  # crepitar
            elif elem == "vento":
                a = 0.5 * a + 0.5 * rn.uniform(-1, 1)
            elif elem == "pedra":
                a = 0.75 * a + 0.25 * rn.uniform(-1, 1)
            if classe == "dragao":
                a += 0.45 * onda("serra", fase * 0.5) + 0.15 * rn.uniform(-1, 1)  # rosnado grave
            elif classe == "inseto":
                a *= 0.6 + 0.4 * math.sin(TAU * 140 * t)
            elif classe == "lutador":
                a = max(-0.8, min(0.8, a * 1.8))  # grito curto e saturado
            elif classe == "automato":
                a = round(a * 4) / 4  # timbre de máquina
            out.append(lp(a) * env(t, d, 0.015, 0.45 if classe != "lutador" else 0.25))
        faixas.append(out)
        em.append(t0)
        t0 += d * 0.75 + 0.03
    if lend:  # eco
        eco = [a * 0.35 for a in mix(*faixas, em=em)]
        faixas.append(eco)
        em.append(0.18)
    return mix(*faixas, em=em)


def vozes(filtro=None):
    especies = json.load(open(os.path.join(JOGO, "data", "especies.json"), encoding="utf-8"))["especies"]
    est = estagios(especies)
    n = 0
    for k, v in especies.items():
        if filtro and k not in filtro:
            continue
        estagio, raiz = est[k]
        salvar(os.path.join(JOGO, "audio", "vozes", k + ".wav"), grito(k, v, estagio, raiz), 0.85)
        n += 1
    print("ok %d gritos" % n)


def main():
    a = sys.argv[1:]
    if not a or a[0] == "efeitos":
        efeitos()
    if not a or a[0] == "vozes":
        vozes(set(a[1:]) or None)
    return 0


if __name__ == "__main__":
    sys.exit(main())
