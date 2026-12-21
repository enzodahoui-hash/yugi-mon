#!/usr/bin/env python3
"""HUD novo (pedido do dono, 21/12): prévia do visual e pedidos de arte das molduras para o Google Flow.

Gera:
  docs/arte/hud-previa.png   o mundo com o HUD proposto (molduras desenhadas aqui, provisórias, no estilo pedido)
  docs/arte/hud-flow.html    pedidos do Flow (molduras, faixa, pergaminho, botões, ícones dos grupos)
Rodar: python ferramentas/gerar_hud_doc.py   (usa jogo/prints/mundo_entrada.png como fundo)
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITENS = os.path.join(RAIZ, "jogo", "arte", "itens")
P = 3  # tamanho do pixel da moldura (o jogo usa tile 16 desenhado em escala 3)

CONTORNO = (20, 12, 40)
OURO_ESC = (168, 104, 30)
OURO = (232, 176, 64)
OURO_CLARO = (255, 226, 140)
VIOLETA = (75, 63, 134)
FUNDO = (30, 24, 56)
GEMA = (95, 211, 255)
GEMA_ESC = (30, 110, 170)


def _fonte(tam, negrito=True):
    for f in ["/usr/share/fonts/opentype/inter/Inter-Bold.otf" if negrito else "/usr/share/fonts/opentype/inter/Inter-Medium.otf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]:
        if os.path.exists(f):
            return ImageFont.truetype(f, tam)
    return ImageFont.load_default()


def _gema(d, x, y):
    """Losango de 5x5 pixels-de-moldura (cantos das molduras)."""
    pts = [(x + 2, y), (x + 4, y + 2), (x + 2, y + 4), (x, y + 2)]
    d.polygon(pts, fill=CONTORNO)
    d.polygon([(x + 2, y + 1), (x + 3, y + 2), (x + 2, y + 3), (x + 1, y + 2)], fill=GEMA)
    d.point((x + 2, y + 1), fill=(220, 250, 255))
    d.point((x + 2, y + 3), fill=GEMA_ESC)


def moldura(w, h, fundo=FUNDO, alfa=255, gemas=True, entalhe=True, ouro=(OURO_ESC, OURO, OURO_CLARO)):
    """Moldura em pixel art: contorno escuro, aro de ouro em 2 tons, filete violeta, fundo escuro e gemas nos cantos."""
    sw, sh = w // P, h // P
    im = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, sw - 1, sh - 1], radius=3, fill=CONTORNO)
    d.rounded_rectangle([1, 1, sw - 2, sh - 2], radius=3, fill=ouro[0])
    d.line([(3, 1), (sw - 4, 1)], fill=ouro[2])
    d.line([(1, 3), (1, sh - 4)], fill=ouro[1])
    d.rounded_rectangle([2, 2, sw - 3, sh - 3], radius=2, fill=CONTORNO)
    d.rectangle([3, 3, sw - 4, sh - 4], fill=VIOLETA)
    d.rectangle([4, 4, sw - 5, sh - 5], fill=fundo + (alfa,))
    if gemas:
        for x, y in [(-1, -1), (sw - 4, -1), (-1, sh - 4), (sw - 4, sh - 4)]:
            _gema(d, x, y)
    if gemas and entalhe:
        cx = sw // 2  # entalhe de ouro no meio de cima
        d.polygon([(cx - 3, 0), (cx + 3, 0), (cx, 3)], fill=OURO)
        d.point((cx, 1), fill=OURO_CLARO)
    return im.resize((sw * P, sh * P), Image.NEAREST)


def pergaminho(w, h):
    sw, sh = w // P, h // P
    im = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pap, pap_esc, rolo, rolo_esc = (236, 222, 180), (200, 170, 112), (214, 186, 128), (150, 112, 62)
    d.rectangle([4, 2, sw - 5, sh - 3], fill=CONTORNO)
    d.rectangle([5, 3, sw - 6, sh - 4], fill=pap)
    d.rectangle([5, sh - 6, sw - 6, sh - 4], fill=pap_esc)
    for x0 in (0, sw - 8):  # rolos das pontas
        d.rounded_rectangle([x0, 0, x0 + 7, sh - 1], radius=3, fill=CONTORNO)
        d.rounded_rectangle([x0 + 1, 1, x0 + 6, sh - 2], radius=2, fill=rolo)
        d.line([(x0 + 2, 2), (x0 + 2, sh - 3)], fill=(240, 216, 160))
        d.line([(x0 + 5, 2), (x0 + 5, sh - 3)], fill=rolo_esc)
    sx, sy = sw - 20, sh - 12  # lacre de cera com uma runa
    d.ellipse([sx, sy, sx + 9, sy + 9], fill=CONTORNO)
    d.ellipse([sx + 1, sy + 1, sx + 8, sy + 8], fill=(170, 40, 60))
    d.line([(sx + 3, sy + 3), (sx + 6, sy + 6)], fill=(230, 110, 120))
    d.line([(sx + 6, sy + 3), (sx + 3, sy + 6)], fill=(230, 110, 120))
    return im.resize((sw * P, sh * P), Image.NEAREST)


def faixa(w, h):
    sw, sh = w // P, h // P
    im = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cor, cor_esc = (108, 52, 150), (64, 28, 96)
    for lado in (0, 1):  # pontas dobradas atrás
        x0 = 0 if lado == 0 else sw - 14
        pts = [(x0, 6), (x0 + 14, 6), (x0 + 14, sh - 1), (x0, sh - 1), (x0 + 5, (sh + 6) // 2)] if lado == 0 else \
              [(x0, 6), (x0 + 14, 6), (x0 + 9, (sh + 6) // 2), (x0 + 14, sh - 1), (x0, sh - 1)]
        d.polygon(pts, fill=CONTORNO)
        d.polygon([(p[0] + (1 if lado == 0 else -1) * (0 if i in (1, 2, 3) else 1), p[1] + (1 if p[1] == 6 else -1)) for i, p in enumerate(pts)], fill=cor_esc)
    d.rectangle([8, 0, sw - 9, sh - 7], fill=CONTORNO)
    d.rectangle([9, 1, sw - 10, sh - 8], fill=OURO_ESC)
    d.line([(9, 1), (sw - 10, 1)], fill=OURO_CLARO)
    d.rectangle([10, 3, sw - 11, sh - 10], fill=cor)
    d.line([(10, 3), (sw - 11, 3)], fill=(150, 90, 190))
    _gema(d, sw // 2 - 2, -2)
    return im.resize((sw * P, sh * P), Image.NEAREST)


def icone(nome, tam):
    p = os.path.join(ITENS, nome + ".png")
    if not os.path.exists(p):
        return None
    return Image.open(p).convert("RGBA").resize((tam, tam), Image.LANCZOS)


def texto(d, xy, t, tam, cor=(239, 234, 255), sombra=True, negrito=True, anchor="la"):
    f = _fonte(tam, negrito)
    if any(c in t for c in "⚔✦⚙▴"):  # símbolos que a Inter não tem
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", tam)
    if sombra:
        d.text((xy[0] + 2, xy[1] + 2), t, font=f, fill=(0, 0, 0, 170), anchor=anchor)
    d.text(xy, t, font=f, fill=cor, anchor=anchor)


def previa(base_png, saida):
    im = Image.open(base_png).convert("RGBA")
    mini = im.crop((1062, 548, 1262, 688))  # o minimapa de verdade vai para a moldura nova
    d = ImageDraw.Draw(im)
    # painel do jogador
    im.alpha_composite(moldura(525, 102), (10, 8))
    retrato = os.path.join(RAIZ, "jogo", "arte", "personagens", "ozne_neutro.png")
    x0 = 34
    if os.path.exists(retrato):
        r = Image.open(retrato).convert("RGBA").resize((66, 66), Image.LANCZOS)
        im.alpha_composite(moldura(78, 78, gemas=False), (24, 20))
        im.alpha_composite(r, (30, 26))
        x0 = 112
    texto(d, (x0, 22), "Teste", 20, (255, 236, 170))
    texto(d, (x0 + 74, 25), "Aprendiz  ·  Nv 12", 16, (200, 190, 235))
    d.rounded_rectangle([x0, 52, 516, 62], radius=4, fill=(10, 6, 20))
    d.rounded_rectangle([x0 + 1, 53, x0 + 1 + int((516 - x0) * 0.42), 61], radius=3, fill=(70, 220, 120))
    d.line([(x0 + 3, 54), (x0 + int((516 - x0) * 0.42) - 2, 54)], fill=(170, 255, 190))
    x = x0
    for ic, val in [("aco_negro", "3.034"), ("essencia_mistica", "120"), ("selo_cobre", "20"), ("trevo_dourado", "3/3")]:
        i = icone(ic, 24)
        if i:
            im.alpha_composite(i, (x, 70))
        texto(d, (x + 28, 72), val, 15)
        x += 98
    # missão em pergaminho
    im.alpha_composite(pergaminho(402, 126), (866, 8))
    texto(d, (900, 22), "O primeiro vínculo", 18, (110, 40, 30), sombra=False)
    for k, l in enumerate(["Ozne quer ver você capturar seu", "primeiro Místico na grama alta."]):
        texto(d, (900, 48 + k * 21), l, 15, (60, 44, 30), sombra=False, negrito=False)
    texto(d, (900, 94), "Progresso 0/1   ·   toque para ir até lá", 13, (120, 80, 40), sombra=False)
    # faixa do lugar
    im.alpha_composite(faixa(420, 72), (430, 86))
    texto(d, (640, 104), "Cidade de Ozne", 24, (255, 230, 150), anchor="ma")
    # minimapa
    im.alpha_composite(moldura(225, 168), (1046, 530))
    im.alpha_composite(mini.resize((189, 132)), (1064, 548))
    d.polygon([(1158, 524), (1166, 540), (1158, 536), (1150, 540)], fill=(232, 176, 64), outline=CONTORNO)
    texto(d, (1158, 512), "N", 13, (255, 230, 150), anchor="ma")
    # barra de 5 botões
    nomes = [("⚔", "Time", "T"), ("bau_madeira", "Mochila", "B"), ("trevo_dourado", "Criaturas", ""), ("essencia_mistica", "Mago", ""), ("⚙", "Menu", "")]
    for k, (ic, nome, tecla) in enumerate(nomes):
        bx, by = 10 + k * 86, 630
        im.alpha_composite(moldura(81, 84, fundo=(42, 35, 70), gemas=False), (bx, by))
        i = icone(ic, 40)
        if i:
            im.alpha_composite(i, (bx + 20, by + 10))
        else:
            texto(d, (bx + 40, by + 10), ic, 30, OURO, anchor="ma")
        texto(d, (bx + 40, by + 56), nome + (" ▴" if tecla == "" else ""), 13, anchor="ma")
        if tecla:
            d.ellipse([bx + 60, by - 4, bx + 80, by + 16], fill=OURO, outline=CONTORNO, width=2)
            texto(d, (bx + 70, by - 1), tecla, 12, CONTORNO, sombra=False, anchor="ma")
    # menu do grupo Mago aberto
    linhas = [("carta_aleatoria", "Deck", "X", "Cartas da batalha"), ("po_espiritual", "Espíritos", "G", "Espíritos e relíquias"),
              ("essencia_mistica", "Árvore Arcana", "H", "Talentos"), ("ramo_picaretas", "Oficina", "O", "Picaretas e desbloqueios"),
              ("✦", "Trajes", "V", "Roupas do mago")]
    px, py = 190, 300
    im.alpha_composite(moldura(312, 318), (px, py))
    for k, (ic, nome, tecla, desc) in enumerate(linhas):
        ly = py + 24 + k * 56
        if k == 2:  # linha com o mouse em cima
            d.rounded_rectangle([px + 14, ly - 4, px + 298, ly + 48], radius=8, fill=(58, 47, 114), outline=OURO, width=2)
        i = icone(ic, 40)
        if i:
            im.alpha_composite(i, (px + 22, ly))
        else:
            texto(d, (px + 42, ly + 4), ic, 26, OURO, anchor="ma")
        texto(d, (px + 72, ly + 2), nome, 17)
        texto(d, (px + 72, ly + 25), desc, 13, (180, 170, 215), sombra=False, negrito=False)
        d.rounded_rectangle([px + 262, ly + 8, px + 288, ly + 32], radius=5, fill=(20, 12, 40), outline=OURO, width=2)
        texto(d, (px + 275, ly + 11), tecla, 14, (255, 226, 140), sombra=False, anchor="ma")
    d.polygon([(300, py + 316), (316, py + 316), (308, py + 328)], fill=OURO, outline=CONTORNO)  # aponta para o botão Mago
    im.convert("RGB").save(saida)


MOLDURA = (
    "A single UI FRAME for a 2D fantasy pixel-art RPG, drawn as clean PIXEL ART (crisp square pixels, no anti-aliasing, "
    "made to be scaled 3x with nearest neighbor). Front view, perfectly flat and symmetric, straight edges so it can be "
    "stretched as a 9-slice: the 4 corners hold all the ornaments, the edges are simple and repeatable, the middle is a "
    "plain flat area. Palette: dark navy outline, a gold trim in 2-3 tones (dark ochre, gold, pale highlight on the top "
    "edge), a thin violet inner bevel and a very dark violet center. Limited palette of 10-14 colors. Plain flat pure "
    "GREEN #00FF00 background around it (and only there), no shadow, no text, no icons inside, no characters. Original "
    "design, not from any existing game.")


def pedido_moldura(forma):
    return f"{forma}\n\n{MOLDURA}"


def montar():
    itens = [
        gi_item("hud_painel", "Moldura principal (painéis e menus)", "Formato 16:9, fundo verde. Uma moldura só.",
                "misticos ui hud_painel.png hud_painel",
                pedido_moldura("Wide rectangular frame about 3 times wider than tall. Corners: a small cyan crystal diamond set in "
                               "gold. Top edge: a small gold notch in the center. It will frame the player panel, the pop-up "
                               "menus and the minimap.")),
        gi_item("hud_botao", "Botão da barra (normal e aceso)", "Formato 16:9, fundo verde. Dois botões lado a lado.",
                "misticos ui hud_botao.png hud_botao_normal hud_botao_aceso",
                pedido_moldura("Two SQUARE button frames side by side with a big gap between them, same size. LEFT: normal state, "
                               "dark stone-violet center, gold rim. RIGHT: the same button lit up, brighter gold rim and a soft "
                               "inner violet glow drawn with 2 flat tones (no blur). Rounded corners of 2-3 pixels.")),
        gi_item("hud_pergaminho", "Pergaminho da missão", "Formato 16:9, fundo verde. Um pergaminho aberto na horizontal.",
                "misticos ui hud_pergaminho.png hud_pergaminho",
                "A single horizontal open PARCHMENT SCROLL for a game HUD, clean PIXEL ART (crisp square pixels, no "
                "anti-aliasing), front view, flat and symmetric: cream paper in the middle (left plain and empty for text), "
                "two wooden-gold rolled ends on the left and right, a small red wax seal with a rune at the bottom-right "
                "corner. Dark brown outline, 10-14 colors. Straight top and bottom edges so it can stretch sideways. Plain "
                "flat pure GREEN #00FF00 background, no text, no shadow. Original design."),
        gi_item("hud_faixa", "Faixa do nome do lugar", "Formato 16:9, fundo verde. Uma faixa só.",
                "misticos ui hud_faixa.png hud_faixa",
                "A single horizontal RIBBON BANNER for a game HUD title (the name of the town shows on it), clean PIXEL ART "
                "(crisp square pixels, no anti-aliasing), front view, symmetric: deep violet cloth with a gold trim on the top "
                "and bottom, the two ends folded back behind with V-cut tails, a tiny cyan crystal in gold at the top center. "
                "The middle is plain and empty for text. Dark navy outline, 10-14 colors. Plain flat pure GREEN #00FF00 "
                "background, no text, no shadow. Original design."),
        gi_item("hud_icones_grupos", "Ícones dos 5 botões da barra", "Formato 16:9, fundo branco. 5 ícones numa linha.",
                "misticos itens hud_icones_grupos.png 5 1 hud_time hud_mochila hud_criaturas hud_mago hud_menu",
                "Item icon sheet: 5 separate icons in one row, generous empty space between them, same size. In order: "
                "1) TEAM: two crossed short swords over a small round shield with a paw print; 2) BAG: a leather adventurer "
                "satchel with a gold buckle; 3) CREATURES: an open album with a paw print and a small leaf on the cover; "
                "4) MAGE: a pointed wizard hat with a glowing violet crystal on the band; 5) MENU: a small gear inside an "
                "open scroll. " + gi.ICONE),
    ]
    vigilia = [
        gi_item("vigilia_icones", "Ícones da Vigília (3)", "Formato 16:9, fundo branco. 3 ícones numa linha.",
                "misticos itens vigilia_icones.png 3 1 vigilia vigilia_mina vigilia_grama",
                "Item icon sheet: 3 separate icons in one row, generous empty space between them, same size, night theme "
                "with a deep blue and violet palette and warm gold light. In order: 1) NIGHT WATCH: a brass lantern with a "
                "warm glowing flame and a small silver crescent moon hanging beside it, two tiny stars; 2) NIGHT MINING: a "
                "pickaxe leaning on a dark stone with glowing cyan ore veins, a small crescent moon above; 3) NIGHT HUNT: a "
                "round golden capture seal resting in tall grass with fireflies, a small crescent moon above. " + gi.ICONE),
    ]
    return [("hud", "HUD novo", "Molduras em pixel art, pergaminho da missão, faixa do lugar e os ícones da barra.", "#e8b040", itens),
            ("vigilia", "Vigília (modo automático)", "Ícones do botão e do painel da Vigília.", "#7d8cff", vigilia)]


def gi_item(id_, titulo, nota, comando, prompt):
    arq = comando.split()[2]
    return {"id": id_, "titulo": titulo, "nota": nota, "arquivo": arq, "comando": comando, "prompt": prompt}


def molduras_do_jogo():
    """Molduras provisórias do HUD em jogo/arte/ui/ (9-slice: bordas de 18 px). A arte do Flow substitui depois."""
    ui = os.path.join(RAIZ, "jogo", "arte", "ui")
    os.makedirs(ui, exist_ok=True)
    moldura(48 * P, 36 * P, entalhe=False).save(os.path.join(ui, "hud_painel.png"))
    moldura(26 * P, 26 * P, fundo=(42, 35, 70), gemas=False).save(os.path.join(ui, "hud_botao_normal.png"))
    moldura(26 * P, 26 * P, fundo=(64, 50, 120), gemas=False, ouro=(OURO, OURO_CLARO, (255, 248, 210))).save(os.path.join(ui, "hud_botao_aceso.png"))
    pergaminho(60 * P, 40 * P).save(os.path.join(ui, "hud_pergaminho.png"))
    faixa(60 * P, 22 * P).save(os.path.join(ui, "hud_faixa.png"))


def main():
    molduras_do_jogo()
    saida_png = os.path.join(g.SAIDA, "hud-previa.png")
    previa(os.path.join(RAIZ, "jogo", "prints", "mundo_entrada.png"), saida_png)
    secoes = montar()
    g.COMO_USAR[:] = [
        "Primeiro veja a prévia lá embaixo: é o HUD proposto desenhado por cima de um print do jogo.",
        "Gere no Google Flow ou no Gemini em 16:9. Molduras, pergaminho e faixa: fundo VERDE #00FF00. Ícones: fundo branco.",
        "Se sair liso ou borrado, acrescente: \"crisp pixel art, no anti-aliasing, no gradient, no glow\".",
        "Baixe pelo botão de download e me mande aqui; eu recorto e ligo no jogo. No PC: rode o comando e depois misticos importar.",
    ]
    html = g.gerar_html(secoes)
    html = (html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "HUD novo: prévia e pedidos")
                .replace("Novas espécies e personagens para o Flow e o Gemini", "HUD novo: prévia e pedidos de arte")
                .replace("pedidos-gemini-feitos", "pedidos-hud-feitos"))
    html = html.replace("</body>", '<section style="max-width:1100px;margin:24px auto;padding:0 20px"><h2>Prévia</h2>'
                        '<img src="hud-previa.png" style="width:100%;border-radius:12px;image-rendering:pixelated"></section></body>')
    open(os.path.join(g.SAIDA, "hud-flow.html"), "w", encoding="utf-8").write(html)
    print("ok", saida_png)


if __name__ == "__main__":
    main()
