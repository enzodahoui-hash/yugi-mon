#!/usr/bin/env python3
"""Página de pedidos de música (IA de música) com uma amostra dos sons gerados para ouvir.

Saída: docs/arte/musica-sons.html e .md. Os arquivos de música vão para jogo/audio/musica/<id>.ogg.
"""
import base64
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ESTILO = ("Original instrumental game soundtrack for a colorful 2D pixel-art fantasy RPG about young mages and "
          "collectible magical creatures. No vocals, no lyrics. Must be an original composition: do not imitate or "
          "quote any existing game, film or anime theme. Clean mix, loopable: the ending flows back into the start.")

FAIXAS = [
    ("geral", "Abertura e menus", "#8a6ad1", [
        ("tema_principal", "Tema principal (tela inicial)", "2:00", "epic but warm orchestral fantasy theme, heroic brass melody over strings, choir pads without words, harp arpeggios, sense of a big magical adventure beginning, 100 BPM"),
        ("menu", "Menus e coleção", "1:30", "calm magical library ambience, soft celesta and harp, light pizzicato strings, cozy and curious, 80 BPM"),
        ("criacao", "Criação do personagem", "1:30", "gentle hopeful melody on flute and piano, light strings, feeling of a new beginning, 90 BPM"),
    ]),
    ("reinos", "Reinos (de dia e de noite)", "#4caf50", [
        ("reino_ozne_dia", "Reino de Ozne, dia", "2:30", "bright village adventure theme, acoustic guitar, flute melody, light percussion, cheerful and welcoming, 110 BPM"),
        ("reino_ozne_noite", "Reino de Ozne, noite", "2:30", "quiet night version of a village theme, soft piano, music box, crickets-like pads, 75 BPM"),
        ("reino_fogo", "Reino do Fogo", "2:30", "volcanic fantasy kingdom, taiko drums, warm brass, distorted low strings, middle-eastern scale flute, determined mood, 105 BPM"),
        ("reino_agua", "Reino da Água", "2:30", "coastal kingdom, steel drums mixed with harp and strings, flowing marimba, breezy and bright, 100 BPM"),
        ("reino_floresta", "Reino da Floresta", "2:30", "enchanted forest, wooden flutes, kalimba, soft hand drums, birds-like woodwind trills, mystical and green, 95 BPM"),
        ("reino_neve", "Reino da Neve", "2:30", "snowy mountain kingdom, glockenspiel, sleigh-bell-like shimmer, slow strings, crystalline and majestic, 85 BPM"),
        ("reino_pantano", "Reino do Pântano", "2:30", "misty swamp, bass clarinet, plucked banjo-like strings, low marimba, slightly spooky but playful, 90 BPM"),
        ("reino_vento", "Reino do Vento", "2:30", "sky kingdom on high cliffs, soaring violin melody, airy pads, light bodhran drum, free and adventurous, 115 BPM"),
        ("reino_pedra", "Reino da Pedra", "2:30", "mountain dwarf-like stone city, deep cellos, anvil-like percussion, horns, sturdy and proud, 95 BPM"),
    ]),
    ("lugares", "Lugares", "#d0a040", [
        ("casa", "Casa do jogador", "2:00", "cozy home theme, lo-fi fantasy, warm piano, soft guitar, gentle tape warmth, relaxing, 75 BPM"),
        ("mansao", "Mansão", "2:00", "elegant waltz in 3/4, harpsichord and strings, refined and playful, 90 BPM"),
        ("escola", "Escola de magia", "2:00", "magical school hallways, bassoon and clarinet melody, pizzicato strings, whimsical and curious, 100 BPM"),
        ("mina", "Mina de Aço Negro", "2:00", "dark cave with glowing crystals, deep drones, dripping-water-like percussion, metallic chimes, mysterious and rhythmic, 90 BPM"),
        ("loja", "Lojas e mercado", "1:30", "lively market tune, accordion and mandolin, hand claps, friendly, 120 BPM"),
        ("fenda", "Santuário das Fendas (raids)", "2:00", "ominous ancient temple, low choir pads, tribal drums, rising tension, 95 BPM"),
    ]),
    ("batalha", "Batalhas", "#d0453a", [
        ("batalha_selvagem", "Batalha contra criatura selvagem", "2:00", "energetic fantasy battle, driving strings ostinato, punchy drums, bold brass hits, fun and fast, 150 BPM"),
        ("batalha_mago", "Duelo contra mago ou aluno", "2:00", "rival duel theme, electric-tinged orchestra, synth arpeggio, heroic brass, competitive, 155 BPM"),
        ("batalha_ginasio", "Líder de ginásio", "2:30", "intense boss-lite battle, full orchestra with rock drums and electric guitar, memorable hook, 160 BPM"),
        ("batalha_raid", "Raid lendária", "3:00", "epic raid against a legendary creature, massive choir pads, huge drums, heavy brass, dramatic key changes, 140 BPM"),
        ("batalha_ozne", "Batalha final contra Ozne", "3:00", "final boss theme, dark and grand, pipe organ, choir pads, orchestra and rock band together, shifting meters, emotional climax, 150 BPM"),
        ("vitoria", "Vitória (curta, toca 1 vez)", "0:10", "short victorious fanfare, brass and timpani, ends on a bright held chord"),
        ("captura", "Captura (curta, toca 1 vez)", "0:06", "short magical jingle, celesta and bells rising, happy ending chord"),
        ("derrota", "Derrota (curta, toca 1 vez)", "0:08", "short gentle sad phrase on piano and strings, hopeful last note"),
    ]),
    ("eventos", "Eventos e festas", "#e07ab0", [
        ("festa_lanternas", "Noite das Lanternas Ocas", "2:00", "spooky-cute festival, harpsichord, theremin-like synth, pizzicato strings, playful and eerie, 110 BPM"),
        ("festa_inverno", "Festa do Inverno Estrelado", "2:00", "warm winter festival, sleigh-bell-like shimmer, celesta, strings and soft choir pads, joyful, 100 BPM"),
        ("festa_fitas", "Festa das Fitas (carnaval)", "2:00", "carnival-like celebration, brazilian-style percussion, brass section, very danceable, 130 BPM"),
        ("festa_colheita", "Festa da Colheita", "2:00", "rural harvest festival, accordion, fiddle, triangle and zabumba-like drum, festive, 125 BPM"),
        ("conquista_jingle", "Conquista (curta, toca 1 vez)", "0:05", "very short triumphant sparkle jingle, bells and brass"),
    ]),
]

SONS_AMOSTRA = ["ui_clique", "moeda", "aco", "nivel", "evolucao", "captura_tremer", "captura_ok", "captura_falha",
                "totem_girar", "batida_mina", "veio_quebra", "conquista", "supremo", "cura", "golpe_fogo", "golpe_agua",
                "golpe_eletrico", "golpe_metal", "golpe_neve", "golpe_vento"]
VOZES_AMOSTRA = ["brasalim", "brasarion", "brasoberano", "marevoa", "corujito", "cururi", "sucuriao", "grimorix",
                 "teiarca", "forjarca", "jaguaraz", "infinarco"]

COMO_USAR = [
    "Música: copie o pedido numa IA de música (modo instrumental) e gere 2 ou 3 versões; fique com a melhor.",
    "Baixe em MP3 ou WAV e converta para OGG (o Audacity faz: Arquivo > Exportar > OGG). Salve com o nome indicado em jogo/audio/musica/.",
    "As faixas longas tocam em loop. Se o fim não emendar bem no começo, corte num ponto calmo.",
    "Os sons e os gritos já estão no jogo, gerados por 'misticos sons'. Ouça a amostra abaixo; se quiser um grito melhor, gere numa IA de som e salve com o nome da espécie em jogo/audio/vozes/.",
]


def audio_tag(caminho, rotulo):
    if not os.path.exists(caminho):
        return ""
    b = base64.b64encode(open(caminho, "rb").read()).decode()
    return (f'<div class="som"><span>{rotulo}</span><audio controls preload="none" '
            f'src="data:audio/wav;base64,{b}"></audio></div>')


def main():
    secoes = []
    for sid, titulo, cor, lista in FAIXAS:
        itens = []
        for id_, nome, dur, desc in lista:
            itens.append({"id": id_, "titulo": f"{nome} ({dur})", "nota": f"Instrumental, cerca de {dur}.",
                          "arquivo": f"{id_}.ogg", "comando": f"salvar em jogo/audio/musica/{id_}.ogg",
                          "prompt": f"{desc}. Length about {dur}. {ESTILO}"})
        secoes.append((sid, titulo, "Pedidos para a IA de música.", cor, itens))
    g.COMO_USAR[:] = COMO_USAR
    html = g.gerar_html(secoes)
    html = html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Música e sons: pedidos e amostra")
    html = html.replace("Novas espécies e personagens para o Flow e o Gemini", "Música e sons do jogo")
    html = html.replace("pedidos-gemini-feitos", "pedidos-musica-feitos")
    sfx = "".join(audio_tag(os.path.join(RAIZ, "jogo", "audio", "sfx", n + ".wav"), n) for n in SONS_AMOSTRA)
    vz = "".join(audio_tag(os.path.join(RAIZ, "jogo", "audio", "vozes", n + ".wav"), n) for n in VOZES_AMOSTRA)
    bloco = ('<section style="margin:24px 0;padding:16px;border-radius:12px;background:rgba(255,255,255,.04)">'
             '<h2>Ouça: sons já gerados</h2><p>Efeitos (sintetizados) e gritos de algumas espécies. '
             'Filhote agudo, evolução mais grave, o elemento muda o timbre.</p>'
             '<style>.som{display:flex;align-items:center;gap:10px;margin:4px 0}.som span{width:140px;font-size:13px}'
             '.som audio{height:32px}</style>'
             f'<h3>Efeitos</h3>{sfx}<h3>Gritos</h3>{vz}</section>')
    i = html.find("<section")
    html = html[:i] + bloco + html[i:] if i >= 0 else html.replace("</body>", bloco + "</body>")
    os.makedirs(os.path.join(RAIZ, "docs", "arte"), exist_ok=True)
    open(os.path.join(RAIZ, "docs", "arte", "musica-sons.html"), "w", encoding="utf-8").write(html)
    md = ["# Música e sons: pedidos\n"] + ["- " + c for c in COMO_USAR] + [""]
    for sid, titulo, cor, lista in FAIXAS:
        md.append(f"## {titulo}\n")
        for id_, nome, dur, desc in lista:
            md.append(f"### {nome} ({dur})\nArquivo: `jogo/audio/musica/{id_}.ogg`\n\n```\n{desc}. Length about {dur}. {ESTILO}\n```\n")
    open(os.path.join(RAIZ, "docs", "arte", "musica-sons.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok", sum(len(l) for *_, l in FAIXAS), "faixas")


if __name__ == "__main__":
    main()
