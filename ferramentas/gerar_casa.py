"""Casa do jogador em 5 níveis e os cômodos da Mansão Arcana (Fases M3 e M5).

Escreve jogo/data/mapas/casa_jogador_1..5.json (o nível 5 é o Grande Salão da mansão) e casa_mansao_*.json
(os outros 6 cômodos) e jogo/data/casa.json (níveis, custos, baús, móveis que vêm com cada nível).

A colisão de cada nível foi medida na arte da casca (jogo/arte/interiores/int_casa_N.png): paredes do fundo,
bordas inclinadas, divisórias, escada, horta e lareira. Os móveis NÃO ficam na grade: vêm do save
(casa.moveis) e o jogo marca as células na hora (Casa.aplicar_moveis). "moveis_padrao" é o que cada nível traz.
A mansão ainda não tem as cascas próprias (int_mansao_*): cada cômodo usa uma int_casa_* como casca provisória.

Uso: python ferramentas/gerar_casa.py   (rode depois de gerar_moveis.py)
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JOGO = os.path.join(RAIZ, "jogo")
MAPAS = os.path.join(JOGO, "data", "mapas")
MOVEIS = json.load(io.open(os.path.join(JOGO, "data", "moveis.json"), encoding="utf-8"))["moveis"]

# porta da casa no Reino de Ozne (a casa cresce para cima e para os lados a partir da linha 39)
PORTA_Y = 39
PORTA_X = {1: 45, 2: 45, 3: 45, 4: 45, 5: 44}
# sprites por fora (64x96 ... 176x160): largura e altura em tiles, a coluna onde começa
SPRITE = {1: (4, 6), 2: (6, 5), 3: (7, 7), 4: (7, 8), 5: (11, 10)}
INICIO_X = {1: 43, 2: 42, 3: 42, 4: 42, 5: 39}
# terreno reservado no gerador do Reino de Ozne (o tamanho da mansão)
TERRENO = (39, 29, 49, 39)


class Comodo:
    def __init__(self, id_, nome, casca, w, h):
        self.id, self.nome, self.casca, self.w, self.h = id_, nome, casca, w, h
        self.g = [["#" for _ in range(w)] for _ in range(h)]
        self.portas, self.acoes, self.moveis = {}, {}, []
        self.chegada = None

    def chao(self, x0, y0, x1, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = "."

    def bloq(self, x0, y0, x1, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < self.w and 0 <= y < self.h:
                    self.g[y][x] = "#"

    def inclinado(self, y0, y1, xe0, xe1, xd0, xd1):
        """Chão entre duas bordas inclinadas: na linha y0 vai de xe0 a xd0; na y1, de xe1 a xd1."""
        for y in range(y0, y1 + 1):
            t = (y - y0) / float(max(1, y1 - y0))
            xe = int(round(xe0 + (xe1 - xe0) * t))
            xd = int(round(xd0 + (xd1 - xd0) * t))
            for x in range(xe, xd + 1):
                self.g[y][x] = "."

    def saida(self, xs, y, mapa, dx, dy):
        for x in xs:
            for yy in range(y, self.h):
                self.g[yy][x] = "."
            self.g[self.h - 1][x] = "E"
            self.portas["%d,%d" % (x, self.h - 1)] = {"mapa": mapa, "x": dx, "y": dy}
        self.chegada = [xs[0], y - 1]

    def porta(self, x, y, mapa, dx, dy, rotulo):
        self.g[y][x] = "E"
        self.portas["%d,%d" % (x, y)] = {"mapa": mapa, "x": dx, "y": dy, "rotulo": rotulo}

    def movel(self, mid, x, y):
        m = MOVEIS[mid]
        for i in range(int(m["w"])):
            if self.g[y][x + i] != ".":
                raise ValueError("%s: móvel %s em (%d,%d) cai em '%s'" % (self.id, mid, x + i, y, self.g[y][x + i]))
        self.moveis.append({"id": mid, "x": x, "y": y})

    def json(self, nivel):
        return {
            "_comentario": "GERADO por ferramentas/gerar_casa.py — edite o gerador. Os móveis vêm do save (casa.moveis).",
            "id": self.id, "nome": self.nome, "largura": self.w, "altura": self.h, "exterior": False,
            "tema": "", "casca": self.casca, "parede": 3, "cor_tema": "#b08a5a", "particulas": "",
            "escuro": False, "escuridao": 0.0, "casa_nivel": nivel,
            "legenda": {"#": "parede/borda", ".": "chão", "E": "porta", "m": "móvel (do save)"},
            "especies_selvagens": [], "zonas": [], "placas": {}, "npcs": {},
            "portas": self.portas, "acoes": self.acoes, "moveis": [], "moveis_padrao": self.moveis,
            "passeios": [], "chegada": self.chegada, "grade": ["".join(l) for l in self.g],
        }


def fora(nivel):
    return {"mapa": "reino_inicial", "x": PORTA_X[nivel], "y": PORTA_Y + 1}


def nivel_1():
    c = Comodo("casa_jogador_1", "Cabana", "int_casa_1", 12, 9)   # 192x144
    c.chao(1, 3, 10, 7)
    f = fora(1)
    c.saida([5, 6], 8, f["mapa"], f["x"], f["y"])
    for mid, x, y in [("cama_simples", 1, 4), ("bau_madeira", 9, 3), ("mesa_redonda", 6, 4), ("ninho_estabulo", 3, 7),
                      ("lareira_pequena", 3, 3), ("tapete_estrelas", 4, 6)]:
        c.movel(mid, x, y)
    return [c]


def nivel_2():
    c = Comodo("casa_jogador_2", "Casinha", "int_casa_2", 17, 12)  # 272x192: sala à esquerda, quarto à direita
    c.chao(1, 3, 9, 9)
    c.chao(11, 3, 15, 9)
    c.chao(10, 5, 10, 7)           # vão da porta entre os cômodos
    f = fora(2)
    c.saida([8], 10, f["mapa"], f["x"], f["y"])
    for mid, x, y in [("cama_simples", 13, 4), ("criado_mudo", 15, 3), ("bau_madeira", 12, 9), ("bau_madeira", 6, 3), ("mesa_redonda", 4, 5),
                      ("ninho_estabulo", 1, 9), ("lareira_pequena", 2, 3), ("tapete_estrelas", 4, 7),
                      ("banquinho", 6, 5)]:
        c.movel(mid, x, y)
    return [c]


def nivel_3():
    c = Comodo("casa_jogador_3", "Casa", "int_casa_3", 23, 14)     # 368x224: quarto, sala, horta e cozinha
    c.chao(1, 3, 5, 5)             # quarto (canto de cima à esquerda)
    c.chao(3, 6, 3, 7)             # porta do quarto
    c.chao(1, 8, 16, 11)           # sala de baixo
    c.chao(7, 3, 11, 7)            # corredor do meio
    c.chao(12, 6, 15, 7)           # frente da horta (a cerca fica na linha 6? não: só os canteiros bloqueiam)
    c.chao(17, 8, 21, 11)          # cozinha (piso de cerâmica)
    c.bloq(21, 8, 21, 10)          # bancada da cozinha
    c.chao(12, 3, 21, 4)           # horta: corredor de pedra de cima
    c.bloq(12, 4, 20, 5)           # canteiros de terra
    c.bloq(11, 5, 16, 6)           # cerca da horta
    f = fora(3)
    c.saida([11], 12, f["mapa"], f["x"], f["y"])
    c.acoes["14,3"] = {"tipo": "horta"}
    c.acoes["17,3"] = {"tipo": "horta"}
    for mid, x, y in [("cama_simples", 1, 4), ("criado_mudo", 4, 3), ("bau_madeira", 7, 3), ("bau_reforcado", 9, 3),
                      ("mesa_jantar", 3, 10), ("ninho_estabulo", 1, 11), ("lareira_pequena", 12, 8),
                      ("tapete_estrelas", 7, 9), ("vitrine_cristal", 14, 11), ("balcao", 18, 9), ("mesa_redonda", 8, 6)]:
        c.movel(mid, x, y)
    return [c]


def nivel_4():
    c = Comodo("casa_jogador_4", "Sobrado", "int_casa_4", 26, 13)  # 416x208: oficina, escada, lareira
    c.inclinado(4, 11, 3, 1, 22, 24)
    c.bloq(16, 0, 22, 5)           # escada
    c.bloq(22, 6, 24, 9)           # lareira de tijolo
    f = fora(4)
    c.saida([12, 13], 12, f["mapa"], f["x"], f["y"])
    c.acoes["17,5"] = {"tipo": "falar", "dica": "[E] Escada", "falas": ["A escada leva ao andar de cima.", "(Andar de cima do Sobrado: em breve. O espaço extra chega com a Mansão Arcana.)"]}
    for mid, x, y in [("cama_dossel", 3, 6), ("bau_madeira", 6, 4), ("bau_reforcado", 8, 4), ("bau_reforcado", 13, 4),
                      ("mesa_redonda", 9, 8), ("ninho_estabulo", 2, 11), ("trofeus", 11, 4), ("bancada_alquimia", 18, 10),
                      ("tapete_estrelas", 8, 10), ("poltrona", 19, 7), ("estante_livros", 4, 4)]:
        c.movel(mid, x, y)
    return [c]


SALAO = "casa_jogador_5"
COMODOS_MANSAO = [
    # id, nome, casca provisória, w, h, (porta no salão), rótulo
    ("casa_mansao_quarto", "Quarto principal", "int_casa_2", 17, 12, (9, 4)),
    ("casa_mansao_galeria", "Galeria dos Lendários", "int_casa_4", 26, 13, (13, 4)),
    ("casa_mansao_companheiro", "Sala do Companheiro", "int_casa_1", 12, 9, (17, 4)),
    ("casa_mansao_cofre", "Cofre dos Baús", "int_casa_4", 26, 13, (3, 10)),
    ("casa_mansao_estufa", "Jardim de inverno", "int_casa_3", 23, 14, (25, 10)),
    ("casa_mansao_biblioteca", "Biblioteca da torre", "int_casa_4", 26, 13, (21, 7)),
]


def nivel_5():
    s = Comodo(SALAO, "Mansão Arcana: Grande Salão", "int_casa_5", 29, 16)   # 464x256
    s.inclinado(5, 12, 6, 2, 22, 26)
    s.bloq(20, 0, 23, 7)           # escada em caracol
    s.chao(2, 13, 26, 12)
    f = fora(5)
    s.saida([13, 14, 15], 13, f["mapa"], f["x"], f["y"])
    salas = [s]
    for (cid, nome, casca, w, h, (px, py)) in COMODOS_MANSAO:
        # porta no salão (vão na parede do fundo, ou na borda inclinada)
        destino_y = py + 1
        s.porta(px, py, cid, 0, 0, nome)
        c = None
        if casca == "int_casa_1":
            c = nivel_1()[0]
        elif casca == "int_casa_2":
            c = nivel_2()[0]
        elif casca == "int_casa_3":
            c = nivel_3()[0]
        else:
            c = nivel_4()[0]
        c.id, c.nome, c.moveis = cid, nome, []
        c.portas = {k: v for k, v in c.portas.items() if v.get("mapa") != c.id}
        for k in list(c.portas):
            c.portas[k] = {"mapa": SALAO, "x": px, "y": destino_y}
        c.acoes = {k: v for k, v in c.acoes.items() if v.get("tipo") != "falar"}  # a escada do Sobrado não vai junto
        s.portas["%d,%d" % (px, py)] = {"mapa": cid, "x": c.chegada[0], "y": c.chegada[1], "rotulo": nome}
        salas.append(c)
    # móveis que vêm com a mansão (todos podem sair: Modo Decorar)
    for mid, x, y in [("bau_madeira", 7, 6), ("mesa_leitura", 10, 6), ("tapete_runas", 12, 9),
                      ("lareira_runas", 16, 6), ("ninho_estabulo", 3, 12), ("poltrona_arcana", 18, 9),
                      ("relogio", 24, 9), ("estatua_dragao", 8, 11)]:
        s.movel(mid, x, y)
    extra = {
        "casa_mansao_quarto": [("cama_dossel", 13, 4), ("guarda_roupa", 2, 3), ("bau_reforcado", 12, 9), ("criado_mudo", 15, 3),
                               ("tapete_estrelas", 3, 7)],
        "casa_mansao_galeria": [("vitrine_redoma", 5, 5), ("vitrine_cristal", 9, 4), ("trofeus", 13, 4), ("vitrine_redoma", 4, 9),
                                ("vitrine_cristal", 8, 9), ("tapete_runas", 12, 9)],
        "casa_mansao_companheiro": [("caminha", 2, 4), ("comedouro", 8, 4), ("bola", 5, 6), ("caixa_brinquedos", 9, 7)],
        "casa_mansao_cofre": [("bau_arcano", 4, 5), ("bau_reforcado", 7, 4), ("bau_reforcado", 10, 4), ("bau_madeira", 13, 4),
                              ("lampada_cristal", 3, 9)],
        "casa_mansao_estufa": [("canteiro", 2, 9), ("canteiro", 5, 9), ("canteiro", 8, 9), ("vasos_flores", 1, 11),
                               ("regador", 15, 9), ("muda_vaso", 18, 10)],
        "casa_mansao_biblioteca": [("estante_livros", 4, 4), ("estante_arcana", 7, 4), ("estante_rodas", 10, 4),
                                   ("atril_livro", 13, 6), ("telescopio", 19, 8), ("globo", 8, 9), ("mesa_leitura", 11, 9)],
    }
    for c in salas[1:]:
        for mid, x, y in extra[c.id]:
            c.movel(mid, x, y)
        # caminho até a porta livre (o jogo confere de novo ao decorar)
    return salas


NIVEIS = [
    {"nivel": 1, "nome": "Cabana", "nivel_mago": 1, "custo": 0, "baus": 1, "moveis": 10,
     "libera": "Cama, 1 baú e a mesa do diário."},
    {"nivel": 2, "nome": "Casinha", "nivel_mago": 10, "custo": 1500, "baus": 2, "moveis": 16,
     "libera": "Sala e quarto, +1 baú, lugar para mais móveis."},
    {"nivel": 3, "nome": "Casa", "nivel_mago": 20, "custo": 5000, "baus": 4, "moveis": 26,
     "libera": "Cozinha e horta de frutas de captura, +2 baús, vitrine de Místicos."},
    {"nivel": 4, "nome": "Sobrado", "nivel_mago": 35, "custo": 15000, "baus": 6, "moveis": 36,
     "libera": "Oficina com bancada de alquimia, sala de troféus, +2 baús."},
    {"nivel": 5, "nome": "Mansão Arcana", "nivel_mago": 50, "custo": 40000, "baus": 12, "moveis": 120,
     "libera": "7 cômodos: Grande Salão, quarto, biblioteca da torre, Galeria dos Lendários, Cofre (8 baús), estufa e sala do companheiro."},
]


def main():
    todas = {1: nivel_1(), 2: nivel_2(), 3: nivel_3(), 4: nivel_4(), 5: nivel_5()}
    for f in os.listdir(MAPAS):
        if (f.startswith("casa_jogador_") or f.startswith("casa_mansao_")) and f.endswith(".json"):
            os.remove(os.path.join(MAPAS, f))
    for nv, salas in todas.items():
        for c in salas:
            with io.open(os.path.join(MAPAS, c.id + ".json"), "w", encoding="utf-8", newline="\n") as f:
                json.dump(c.json(nv), f, ensure_ascii=False, indent=1)
    niveis = []
    for d in NIVEIS:
        nv = d["nivel"]
        d = dict(d)
        d["mapa"] = "casa_jogador_%d" % nv
        d["comodos"] = [c.id for c in todas[nv]]
        d["sprite"] = "casa_jogador_%d" % nv
        d["porta"] = [PORTA_X[nv], PORTA_Y]
        d["regiao"] = [INICIO_X[nv], PORTA_Y - 1, SPRITE[nv][0], 2]   # x, y, largura, altura da colisão por fora
        niveis.append(d)
    casa = {"_comentario": "GERADO por ferramentas/gerar_casa.py (Fases M3 a M5). Custos em Aço Negro; 'baus' = quantos baús cabem; 'moveis' = quantos móveis colocados.",
            "niveis": niveis, "terreno": list(TERRENO), "bau_inicial": "bau_madeira",
            "cofre_baus": 8, "baus_por_comodo_mansao": 1}
    with io.open(os.path.join(JOGO, "data", "casa.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(casa, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("ok: %d cômodos" % sum(len(s) for s in todas.values()))
    if os.environ.get("CASA_DEBUG"):
        _debug(todas)


def _debug(todas):
    """Desenha a colisão por cima da arte (para conferir as medidas)."""
    from PIL import Image, ImageDraw
    pasta = os.environ["CASA_DEBUG"]
    for nv, salas in todas.items():
        for c in salas:
            im = Image.open(os.path.join(JOGO, "arte", "interiores", c.casca + ".png")).convert("RGBA")
            im = im.resize((c.w * 16, c.h * 16), Image.NEAREST).resize((c.w * 48, c.h * 48), Image.NEAREST)
            d = ImageDraw.Draw(im, "RGBA")
            for y in range(c.h):
                for x in range(c.w):
                    if c.g[y][x] == "#":
                        d.rectangle([x * 48, y * 48, x * 48 + 47, y * 48 + 47], fill=(255, 0, 0, 70))
                    elif c.g[y][x] == "E":
                        d.rectangle([x * 48, y * 48, x * 48 + 47, y * 48 + 47], fill=(0, 255, 0, 110))
            for m in c.moveis:
                w = int(MOVEIS[m["id"]]["w"])
                d.rectangle([m["x"] * 48, m["y"] * 48, (m["x"] + w) * 48 - 1, m["y"] * 48 + 47], outline=(255, 255, 0, 255), width=3)
            im.save(os.path.join(pasta, c.id + ".png"))


if __name__ == "__main__":
    main()
