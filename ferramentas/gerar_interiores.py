"""Gera os interiores da Fase I (docs/briefings/interiores.md).

Escreve:
  jogo/data/mapas/int_*.json   uma sala por arquivo (grade de colisão, móveis, NPCs, ações e portas)
  jogo/data/interiores.json    escolas, ligas, lojas, receitas, recompensas e as portas que ligam o mundo às salas

Cada sala usa a casca pintada de jogo/arte/interiores/<casca>.png. A colisão vem de uma máscara por tipo de
casca (parede do fundo, bordas, saída, escadas e as peças fixas que a arte traz), mais retângulos extras de
cada arte (canais da Água etc.). Os móveis vêm de jogo/arte/mapa/obj_int_*.png; a pegada (largura em tiles)
sai do tamanho do sprite. Onde a arte não chegou, a sala usa a casca de outra escola (registrado no ROADMAP).

Uso: python ferramentas/gerar_interiores.py
"""
import io
import json
import math
import os

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JOGO = os.path.join(RAIZ, "jogo")
MAPAS = os.path.join(JOGO, "data", "mapas")
ARTE_MAPA = os.path.join(JOGO, "arte", "mapa")
ARTE_INT = os.path.join(JOGO, "arte", "interiores")

TEMAS = ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]
COR = {"fogo": "#e0603a", "agua": "#4aa8e0", "floresta": "#5fb35a", "neve": "#a8d8f0", "pantano": "#7f9a4a",
       "vento": "#9fd3c7", "pedra": "#c09a60", "arcano": "#8a6ad0", "eclipse": "#6a3a9a", "mina": "#8a7050"}
PARTICULA = {"fogo": "fagulha", "agua": "bolha", "floresta": "folha", "neve": "floco", "pantano": "vagalume",
             "vento": "pena", "pedra": "po"}
CLIMA = {"fogo": "calor", "agua": "chuva", "floresta": "floresta_viva", "neve": "nevasca", "pantano": "nevoa_toxica",
         "vento": "ventania", "pedra": "tempestade_areia"}
PROF = {"fogo": ("Prof. Brann", "prof_brann"), "agua": ("Profa. Maré", "profa_mare"), "floresta": ("Prof. Silvo", "prof_silvo"),
        "neve": ("Profa. Hela", "profa_hela"), "pantano": ("Prof. Lodo", "prof_lodo"), "vento": ("Profa. Brisa", "profa_brisa"),
        "pedra": ("Prof. Dorn", "prof_dorn")}
# tema sem folha própria de móveis usa a de outro: {"vento": "neve"}. Hoje todos têm a sua
MOVEIS_TEMA = {}
# casca que ainda não chegou usa a de outra escola: {("neve", "sala"): "int_agua_sala"}. Hoje não falta nenhuma
CASCA_FALTA = {}


def nome_escola(tema):
    d = json.load(io.open(os.path.join(MAPAS, "reino_%s.json" % tema), encoding="utf-8"))
    return d["legenda"]["E"], d["nome"]


# ---------------------------------------------------------------- sala (grade + objetos)

class Sala:
    def __init__(self, id_, nome, w, h, casca, tipo, tema="", parede=None):
        self.id, self.nome, self.w, self.h = id_, nome, w, h
        self.casca, self.tipo, self.tema = casca, tipo, tema
        self.parede = parede if parede is not None else (4 if w >= 40 else 3)
        self.g = [["." for _ in range(w)] for _ in range(h)]
        self.npcs, self.portas, self.acoes, self.moveis, self.passeios = {}, {}, {}, [], []
        self.escuro = False
        self.escuridao = 0.0
        self.particulas_override = None
        self._mascara()

    def bloq(self, x0, y0, x1, y1, c="#"):
        for y in range(max(0, y0), min(self.h - 1, y1) + 1):
            for x in range(max(0, x0), min(self.w - 1, x1) + 1):
                self.g[y][x] = c

    def _mascara(self):
        w, h = self.w, self.h
        grande = w >= 40
        topo = 6 if grande else 5           # linhas de parede (com a sombra do rodapé)
        self.bloq(0, 0, w - 1, topo - 1)
        self.bloq(0, 0, 1 if grande else 0, h - 1)
        self.bloq(w - (2 if grande else 1), 0, w - 1, h - 1)
        self.bloq(0, h - (2 if grande else 1), w - 1, h - 1)
        meio = w // 2
        for x in (meio - 1, meio):           # saída no meio da borda de baixo
            for y in range(h - (2 if grande else 1), h):
                self.g[y][x] = "."
        self.saida = [(meio - 1, h - 1), (meio, h - 1)]
        for (x, y) in self.saida:
            self.g[y][x] = "E"
        if self.tipo == "saguao":            # escadas dos lados
            self.bloq(2, 6, 6, 8)
            self.bloq(w - 7, 6, w - 3, 8)
        elif self.tipo in ("patio", "arena"):  # escadaria / trono no meio do fundo
            self.bloq(meio - 5, 6, meio + 4, 7)
        if self.casca == "int_agua_saguao":   # canais
            self.bloq(2, 15, 14, 16)
            self.bloq(w - 15, 15, w - 3, 16)
        if self.casca == "int_floresta_saguao":  # lago do canto
            self.bloq(2, 15, 5, 17)

    def livre(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and self.g[y][x] == "."

    def movel(self, sprite, x, y, acao=None, luz=None, chao=False, bloqueia=True):
        """Móvel alinhado pela base na linha y, começando na coluna x (pegada pela largura do sprite)."""
        arq = os.path.join(ARTE_MAPA, sprite + ".png")
        larg = 1
        if os.path.exists(arq):
            larg = max(1, min(3, int(round(Image.open(arq).size[0] / 16.0))))
        for i in range(larg):
            if not self.livre(x + i, y):
                raise ValueError("%s: móvel %s em (%d,%d) cai em '%s'" % (self.id, sprite, x + i, y, self.g[y][x + i] if 0 <= y < self.h and 0 <= x + i < self.w else "fora"))
        m = {"s": sprite, "x": x, "y": y, "w": larg}
        if luz:
            m["luz"] = luz
        if chao:
            m["chao"] = True
        self.moveis.append(m)
        if bloqueia and not chao:
            for i in range(larg):
                self.g[y][x + i] = "m"
        if acao:
            for i in range(larg):
                self.acoes["%d,%d" % (x + i, y)] = acao
        return m

    def na_parede(self, sprite, x, y, acao=None):
        """Quadro pendurado na parede do fundo (linhas 0 a 5): não ocupa o chão; a ação vale para quem encosta na parede."""
        larg = max(1, min(3, int(round(Image.open(os.path.join(ARTE_MAPA, sprite + ".png")).size[0] / 16.0))))
        self.moveis.append({"s": sprite, "x": x, "y": y, "w": larg})
        if acao:
            for i in range(larg):
                self.acoes["%d,5" % (x + i)] = acao

    def npc(self, x, y, nome, sprite, falas, acao=None, olha=None):
        if not self.livre(x, y):
            raise ValueError("%s: NPC %s em (%d,%d) cai em '%s'" % (self.id, nome, x, y, self.g[y][x]))
        self.g[y][x] = "N"
        n = {"nome": nome, "sprite": sprite, "falas": falas}
        if acao:
            n["acao"] = acao
        if olha is not None:
            n["olha"] = olha  # 0 baixo, 1 esquerda, 2 direita, 3 cima
        self.npcs["%d,%d" % (x, y)] = n

    def porta(self, x, y, mapa, dx, dy, rotulo=""):
        self.g[y][x] = "E"
        p = {"mapa": mapa, "x": dx, "y": dy}
        if rotulo:
            p["rotulo"] = rotulo
        self.portas["%d,%d" % (x, y)] = p

    def sair_para(self, mapa, x, y):
        for (sx, sy) in self.saida:
            self.portas["%d,%d" % (sx, sy)] = {"mapa": mapa, "x": x, "y": y}

    def chegada_saida(self):
        """Onde se aparece entrando pela saída (logo acima dela)."""
        return self.w // 2 - 1, self.h - (3 if self.w >= 40 else 2)

    def passeio(self, sprite, pontos):
        self.passeios.append({"sprite": sprite, "pontos": [list(p) for p in pontos]})

    def json(self):
        return {
            "_comentario": "GERADO por ferramentas/gerar_interiores.py — edite o gerador, não este arquivo.",
            "id": self.id, "nome": self.nome, "largura": self.w, "altura": self.h, "exterior": False,
            "tema": self.tema, "casca": self.casca, "parede": self.parede, "cor_tema": COR.get(self.tema, COR["arcano"]),
            "particulas": self.particulas_override if self.particulas_override is not None else PARTICULA.get(self.tema, ""),
            "escuro": self.escuro, "escuridao": self.escuridao,
            "legenda": {"#": "parede/borda", ".": "chão", "m": "móvel", "N": "pessoa", "E": "porta",
                        "w": "pedra branca", "v": "pedra verde", "8": "pedra azul", "9": "pedra vermelha", "0": "pedra amarela"},
            "especies_selvagens": [], "zonas": [], "placas": {},
            "npcs": self.npcs, "portas": self.portas, "acoes": self.acoes, "moveis": self.moveis, "passeios": self.passeios,
            "grade": ["".join(l) for l in self.g],
        }


def casca(tema, tipo):
    alt = CASCA_FALTA.get((tema, tipo))
    if alt:
        return alt
    return "int_%s_%s" % (tema, tipo)


def mt(tema, nome):
    """Móvel do tema (com o substituto quando a folha do tema não chegou)."""
    return "obj_int_%s_%s" % (MOVEIS_TEMA.get(tema, tema), nome)


TEMA_DECOR = {  # 4 peças do tema para enfeitar as salas (as primeiras luminosas)
    "fogo": ["braseiro", "lanterna", "estandarte", "candelabro"],
    "agua": ["lampada_cristal", "fonte", "vaso_coral", "aquario"],
    "floresta": ["abajur_cogumelo", "vaso_flores", "muda_vaso", "pedra_musgo"],
    "neve": ["braseiro_azul", "lampada_cristal", "estante_gelo", "boneco_neve"],
    "pantano": ["lanterna_corda", "planta_carnivora", "pedra_nenufar", "estatua_sapo"],
    "vento": ["lanterna_papel", "sino_vento", "cata_vento", "pipa"],
    "pedra": ["lampiao", "cristal_ambar", "estatua_golem", "tabua_runas"],
}
LUZ = {"fogo": "#ffb060", "agua": "#9fe0ff", "floresta": "#c8ff9a", "neve": "#bfe8ff", "pantano": "#d8ff8a",
       "vento": "#e8fff4", "pedra": "#ffd890"}


# ---------------------------------------------------------------- conteúdo das escolas

AULAS = {
    "fogo": [
        ("Queimadura", ["Golpes de Fogo podem QUEIMAR: quem queima perde um pouco de HP no fim de cada rodada.",
                        "Queime primeiro quem tem mais HP: o dano vai somando sozinho."], ""),
        ("Golpe carregado", ["Alguns golpes CONCENTRAM energia num turno e soltam no outro, muito mais fortes.",
                             "Enquanto concentra, o Místico fica exposto: proteja-o com a formação."], ""),
        ("Calor", ["No CALOR, golpes de Fogo ficam 20% mais fortes e os de Neve, 20% mais fracos.",
                   "Hoje a sala está quente de propósito. Aproveite!"], "calor"),
    ],
    "agua": [
        ("Cura em turnos", ["A Água ensina paciência: REGENERAÇÃO cura um pouco a cada rodada.",
                            "Quem dura mais, vence. Não tenha pressa."], ""),
        ("Encharcado", ["Quem fica ENCHARCADO leva mais dano de choque e congela mais fácil.",
                        "Molhe primeiro, ataque depois: é assim que se faz uma combinação."], ""),
        ("Chuva", ["Na CHUVA, golpes de Água ganham força e o Fogo perde.", "Sinta a maré mudar a seu favor."], "chuva"),
    ],
    "floresta": [
        ("Enraizado", ["ENRAIZADO não foge nem se esquiva: fica preso no lugar.",
                       "Raízes primeiro, golpe forte depois."], ""),
        ("Dreno", ["Golpes de DRENO roubam vida: parte do dano volta como cura.", "Uma floresta nunca para de crescer."], ""),
        ("Floresta viva", ["Com a FLORESTA VIVA no campo, Místicos de Floresta se curam aos poucos.",
                           "A sala floresceu para você."], "floresta_viva"),
    ],
    "neve": [
        ("Congelado", ["CONGELADO perde a vez até o gelo quebrar.", "Um bom congelamento vira a batalha."], ""),
        ("Lentidão", ["Quem fica LENTO age depois de todos.", "Na neve, a pressa é inimiga."], ""),
        ("Nevasca", ["Na NEVASCA, a Neve fica mais forte e todos sentem o frio.", "Respire fundo… e não pare de se mexer."], "nevasca"),
    ],
    "pantano": [
        ("Veneno", ["O VENENO tira HP a cada rodada e fica pior com o tempo.", "O pântano vence devagar."], ""),
        ("Lama", ["A LAMA deixa o alvo mais lento e erra mais.", "Atole primeiro, ataque depois."], ""),
        ("Névoa tóxica", ["Na NÉVOA TÓXICA, quem não é do Pântano sofre um pouco a cada rodada.",
                          "Aqui o ar é nosso aliado."], "nevoa_toxica"),
    ],
    "vento": [
        ("Esquiva", ["O Vento ensina a ESQUIVAR: alguns golpes deixam você difícil de acertar.",
                     "Quem não é acertado não perde."], ""),
        ("Velocidade", ["Velocidade decide quem age primeiro na rodada.", "Seja o primeiro a golpear."], ""),
        ("Ventania", ["Na VENTANIA, golpes de Vento ganham força.", "Abra as asas!"], "ventania"),
    ],
    "pedra": [
        ("Escudo", ["A Pedra ensina a DEFENDER: escudos e barreiras seguram o próximo golpe.",
                    "Uma muralha bem colocada vale mais que três ataques."], ""),
        ("Petrificado", ["PETRIFICADO fica duro como rocha: não age, mas também aguenta mais.", "Paciência de montanha."], ""),
        ("Tempestade de areia", ["Na TEMPESTADE DE AREIA, quem não é de Pedra pode errar o golpe.",
                                 "A areia esconde, a pedra resiste."], "tempestade_areia"),
    ],
}

LIVROS = {
    "fogo": ["O Reino do Fogo nasceu de um vulcão que nunca dormiu. Os primeiros magos aprenderam a ouvir o calor da terra.",
             "Dizem que a Chama Eterna, no coração da escola, foi acesa pelo primeiro Místico de Fogo… e nunca apagou."],
    "agua": ["As marés do Reino da Água obedecem a uma lua que só aparece para quem tem paciência.",
             "Os botos guardiões levam os náufragos de volta à praia. Ninguém sabe quem os ensinou."],
    "floresta": ["Cada árvore antiga do Reino da Floresta guarda o nome de um mago que cuidou dela.",
                 "Quando a floresta fica em silêncio, é porque um Místico raro está passando."],
    "neve": ["No Reino da Neve, o gelo conta histórias: quem sabe ouvir escuta o passado estalando.",
             "A aurora que pinta o céu do norte é o rastro de uma lendária que nunca foi vista de perto."],
    "pantano": ["O Pântano não é sujo: é paciente. Tudo que cai nele vira vida nova.",
                "Os vaga-lumes do brejo guiam os perdidos… ou os levam para longe. Depende de quem pergunta."],
    "vento": ["O Reino do Vento não tem muros: as cidades flutuam presas a pedras por correntes de luz.",
              "Os magos do Vento dizem que todo segredo acaba sendo levado por uma brisa."],
    "pedra": ["O Reino da Pedra cresceu dentro da montanha. As ruas são túneis e os túneis, galerias de cristal.",
              "Os golens antigos dormem nas paredes. Alguns acordam quando um aprendiz bate com força demais."],
}

ALUNOS = [("Darian", "darian", "darian"), ("Lina", "lina", "lina"), ("Tobi", "tobi", "tobi")]


def especies_do(tema, finais=False):
    e = json.load(io.open(os.path.join(JOGO, "data", "especies.json"), encoding="utf-8"))["especies"]
    e = {k: v for k, v in e.items() if not v.get("festa")}   # as da Festa só aparecem na festa
    vem = {v["evolucao"]["para"] for v in e.values() if v.get("evolucao")}
    if finais:
        return sorted(k for k, v in e.items() if v["elementos"][0] == tema and "evolucao" not in v and k in vem
                      and v.get("raridade") not in ("lendaria", "mitica", "suprema"))
    return sorted(k for k, v in e.items() if v["elementos"][0] == tema and k not in vem
                  and v.get("raridade") in ("comum", "incomum"))


# ---------------------------------------------------------------- escola (7 salas)

def escola(tema):
    nome_esc, nome_reino = nome_escola(tema)
    prof, prof_sprite = PROF[tema]
    dec = TEMA_DECOR[tema]
    luz = LUZ[tema]
    salas = {}
    base = "int_escola_%s_" % tema

    # saguão 40x22 com as 6 portas
    sg = Sala(base + "saguao", nome_esc, 40, 22, casca(tema, "saguao"), "saguao", tema)
    # na Floresta o lago ocupa o canto de baixo à esquerda: a porta do dormitório desce
    portas = {"sala": (8, 5, "Sala de aula"), "biblioteca": (31, 5, "Biblioteca"), "laboratorio": (1, 12, "Laboratório"),
              "dormitorio": (1, 19 if tema == "floresta" else 17, "Dormitório"), "gabinete": (38, 12, "Gabinete"), "patio": (38, 17, "Pátio de duelos")}
    salas["saguao"] = sg
    sg.movel("obj_int_escola_3_quadro_missoes", 13, 9, acao={"tipo": "quadro", "tema": tema, "dica": "[E] Ver o quadro da escola"})
    sg.movel(mt(tema, dec[0]), 4, 10, luz=luz)
    sg.movel(mt(tema, dec[0]), 35, 10, luz=luz)
    sg.movel(mt(tema, dec[1]), 10, 18, luz=luz)
    sg.movel(mt(tema, dec[1]), 29, 18, luz=luz)
    sg.movel("obj_int_escola_1_banco", 24, 9)
    sg.movel("obj_int_escola_1_planta", 4, 14)
    sg.movel("obj_int_escola_1_planta", 35, 14)
    sg.npc(17, 16, "Aluna", "aluna_1", ["{feliz}Aluna: \"Bem-vindo à %s! As aulas são na sala lá em cima, à esquerda.\"" % nome_esc,
                                        "{feliz}Aluna: \"Depois das 3 aulas, %s aplica a prova do reino no gabinete.\"" % prof])
    sg.passeio("aluno_1", [(12, 13), (27, 13), (27, 17), (12, 17)])

    # sala de aula 26x15
    sa = Sala(base + "sala", "Sala de aula", 26, 15, casca(tema, "sala"), "sala", tema)
    salas["sala"] = sa
    sa.movel("obj_int_escola_1_mesa_professor", 9, 7)
    sa.npc(12, 6, prof, prof_sprite, [], acao={"tipo": "aulas", "tema": tema, "dica": "[E] Assistir às aulas de %s" % prof})
    for y in (9, 12):  # duas fileiras com espaço para o aluno sentar atrás de cada carteira
        for x in (5, 8, 16, 19):
            sa.movel("obj_int_escola_1_carteira", x, y)
    # alunos sentados nas carteiras, de costas, olhando para o professor
    alunos = [
        (5, 10, "crianca_menina", "{feliz}Aluna: \"Psiu! %s não gosta de conversa durante a aula.\"" % prof),
        (16, 10, "aluno_1", "{neutro}Aluno: \"Estou anotando tudo. A prova do reino é difícil!\""),
        (19, 10, "crianca_menino", "{feliz}Aluno: \"Meu Místico dormiu no meu colo a aula inteira.\""),
        (8, 13, "aluno_1", "{neutro}Aluno: \"Dizem que quem presta atenção aqui vence o ginásio na primeira tentativa.\""),
        (19, 13, "crianca_menina", "{feliz}Aluna: \"Senta aí! Ainda tem lugar na frente.\""),
    ]
    for x, y, spr, fala in alunos:
        sa.npc(x, y, fala.split(":")[0].split("}")[1], spr, [fala], olha=3)
    sa.movel(mt(tema, dec[0]), 2, 6, luz=luz)
    sa.movel(mt(tema, dec[0]), 23, 6, luz=luz)
    sa.movel("obj_int_escola_1_estante", 2, 9)
    sa.movel("obj_int_escola_1_globo", 23, 10)
    sa.movel("obj_int_escola_1_planta", 23, 12)

    # biblioteca
    bi = Sala(base + "biblioteca", "Biblioteca", 26, 15, casca(tema, "sala"), "sala", tema)
    salas["biblioteca"] = bi
    for x in (2, 5, 8, 16, 19, 22):
        bi.movel("obj_int_escola_1_estante", x, 5)
    bi.movel("obj_int_escola_3_atril", 12, 8, acao={"tipo": "livros", "tema": tema, "dica": "[E] Ler sobre o reino"})
    bi.movel("obj_int_escola_3_livros", 14, 8, acao={"tipo": "livros", "tema": tema, "dica": "[E] Ler sobre o reino"})
    bi.npc(7, 9, "Bibliotecária", "idosa", [], acao={"tipo": "loja", "loja": "pergaminhos_" + tema, "dica": "[E] Pergaminhos de golpe"})
    bi.movel("obj_int_escola_1_banco", 17, 10)
    bi.movel(mt(tema, dec[0]), 2, 11, luz=luz)
    bi.movel(mt(tema, dec[0]), 23, 11, luz=luz)

    # laboratório
    la = Sala(base + "laboratorio", "Laboratório", 26, 15, casca(tema, "sala"), "sala", tema)
    salas["laboratorio"] = la
    alq = {"tipo": "alquimia", "dica": "[E] Fazer uma receita (alquimia)"}
    la.movel("obj_int_escola_2_mesa_alquimia", 6, 7, acao=alq)
    la.movel("obj_int_escola_2_caldeirao", 12, 7, acao=alq)
    la.movel("obj_int_escola_2_prateleira_pocoes", 2, 5)
    la.movel("obj_int_escola_2_prateleira_pocoes", 22, 5)
    la.movel("obj_int_escola_2_varal_ervas", 17, 5)
    la.movel("obj_int_escola_2_barris", 22, 9)
    la.movel("obj_int_escola_2_cristal", 2, 10, luz="#c8a8ff")
    la.npc(15, 8, "Assistente", "aluno_1", ["{feliz}Assistente: \"Ervas dos arbustos viram poções aqui. Use o caldeirão!\""], acao=alq)

    # gabinete do professor (prova)
    ga = Sala(base + "gabinete", "Gabinete de " + prof, 26, 15, casca(tema, "sala"), "sala", tema)
    salas["gabinete"] = ga
    ga.movel("obj_int_escola_1_mesa_professor", 11, 8)
    ga.npc(13, 7, prof, prof_sprite, [], acao={"tipo": "prova", "tema": tema, "dica": "[E] Prova do reino com %s" % prof})
    ga.movel("obj_int_escola_1_estante", 3, 5)
    ga.movel("obj_int_escola_1_estante", 21, 5)
    ga.movel("obj_int_escola_3_trofeus", 17, 5)
    ga.movel("obj_int_escola_3_esfera_armilar", 7, 7)
    ga.movel("obj_int_escola_2_tapete", 11, 11, chao=True)
    ga.movel(mt(tema, dec[2]), 2, 10)
    ga.movel(mt(tema, dec[0]), 23, 10, luz=luz)

    # dormitório
    do = Sala(base + "dormitorio", "Dormitório", 26, 15, casca(tema, "sala"), "sala", tema)
    salas["dormitorio"] = do
    cama = {"tipo": "cama", "dica": "[E] Descansar (cura e salva)"}
    for x in (3, 7, 16, 20):
        do.movel("obj_int_escola_2_beliche", x, 6, acao=cama)
    do.movel("obj_int_escola_2_armario", 12, 5)
    do.movel("obj_int_escola_2_tapete", 11, 10, chao=True)
    do.movel(mt(tema, dec[0]), 2, 11, luz=luz)
    do.movel(mt(tema, dec[3]), 23, 11)

    # pátio de duelos 40x22
    pa = Sala(base + "patio", "Pátio de duelos", 40, 22, casca(tema, "patio"), "patio", tema)
    salas["patio"] = pa
    for i, (nome, sprite, aid) in enumerate(ALUNOS):
        pa.npc(11 + i * 9, 12, nome, sprite, [], acao={"tipo": "duelo_aluno", "tema": tema, "aluno": aid, "dica": "[E] Duelar com %s" % nome})
    pa.movel("obj_int_escola_3_mural", 31, 9, acao={"tipo": "ranking", "tema": tema, "dica": "[E] Ranking da escola"})
    pa.movel("obj_int_escola_3_boneco_treino", 5, 10)
    pa.movel("obj_int_escola_3_boneco_treino", 5, 15)
    pa.movel("obj_int_escola_3_varinhas", 34, 15)
    pa.movel(mt(tema, dec[0]), 3, 18, luz=luz)
    pa.movel(mt(tema, dec[0]), 36, 18, luz=luz)

    # ligações: saguão <-> salas; saguão <-> capital
    for chave, (px, py, rot) in portas.items():
        s = salas[chave]
        cx, cy = s.chegada_saida()
        # entrar: aparece logo acima da saída da sala; sair: volta para a frente da porta no saguão
        ox = px + (1 if px <= 1 else (-1 if px >= 38 else 0))
        oy = py + (1 if py == 5 else 0)
        sg.porta(px, py, s.id, cx, cy, rot)
        s.sair_para(sg.id, ox, oy)
    sg.sair_para("reino_%s" % tema, 35, 14)
    entrada = {"35,13": {"mapa": sg.id, "x": sg.w // 2 - 1, "y": sg.h - 3, "nome": nome_esc},
               "36,13": {"mapa": sg.id, "x": sg.w // 2, "y": sg.h - 3, "nome": nome_esc}}

    # dados da escola
    basicas = especies_do(tema)
    finais = especies_do(tema, True)
    dados = {
        "nome": nome_esc, "reino": nome_reino, "professor": prof, "sprite": prof_sprite,
        "aulas": [{"titulo": t, "falas": f, "clima": c, "especies": basicas, "n": 2 + (1 if i == 2 else 0), "nivel_rel": -3 + i}
                  for i, (t, f, c) in enumerate(AULAS[tema])],
        "prova": {"especies": finais or basicas, "n": 3, "nivel_rel": 2, "clima": CLIMA[tema]},
        "alunos": {aid: {"nome": nome, "especies": basicas, "n": 3, "nivel_rel": -1} for (nome, _s, aid) in ALUNOS},
        "ranking": [{"nome": "Darian", "pontos": 6}, {"nome": "Lina", "pontos": 4}, {"nome": "Tobi", "pontos": 2}],
        "livros": LIVROS[tema],
        "casca_provisoria": {t: CASCA_FALTA[(tema, t)] for t in ("sala", "arena") if (tema, t) in CASCA_FALTA},
    }
    return salas, entrada, dados


def pergaminhos(tema):
    """Biblioteca da escola: Pergaminhos de golpes médios (Aço) e fortes (Essência) do elemento."""
    g = json.load(io.open(os.path.join(JOGO, "data", "golpes.json"), encoding="utf-8"))["golpes"]
    med = sorted(k for k, v in g.items() if v["elemento"] == tema and v.get("faixa") == "medio" and not v.get("exclusivo"))[:8]
    fort = sorted(k for k, v in g.items() if v["elemento"] == tema and v.get("faixa") == "forte" and not v.get("exclusivo"))[:4]
    itens = {"pergaminho_" + k: 800 for k in med}
    itens.update({"pergaminho_" + k: {"essencia": 4} for k in fort})
    return {"nome": "Pergaminhos da Biblioteca", "itens": itens}


RECEITAS = [
    {"resultado": "pocao", "qtd": 2, "ingredientes": {"erva_cura": 3}},
    {"resultado": "super_pocao", "qtd": 1, "ingredientes": {"erva_cura": 4, "flor_visao": 1}},
    {"resultado": "reviver", "qtd": 1, "ingredientes": {"erva_cura": 4, "trevo_dourado": 1}},
    {"resultado": "jabuticaba_runica", "qtd": 1, "ingredientes": {"flor_visao": 2, "trevo_dourado": 1}},
    {"resultado": "isca_aromatica", "qtd": 1, "ingredientes": {"erva_cura": 2, "flor_visao": 1}, "no": "isca_aromatica"},
    {"resultado": "po_arcano", "qtd": 50, "ingredientes": {"fragmento_minerio": 2}},
]


# ---------------------------------------------------------------- saída

def escrever(salas):
    for s in salas:
        caminho = os.path.join(MAPAS, s.id + ".json")
        with io.open(caminho, "w", encoding="utf-8", newline="\n") as f:
            json.dump(s.json(), f, ensure_ascii=False, indent=1)


def main():
    for f in os.listdir(MAPAS):  # limpa os gerados antes (nomes que saíram do gerador não ficam órfãos)
        if f.startswith("int_") and f.endswith(".json"):
            os.remove(os.path.join(MAPAS, f))
    todas, entradas = [], {}
    dados = {"_comentario": "GERADO por ferramentas/gerar_interiores.py — edite o gerador, não este arquivo.",
             "escolas": {}, "ligas": {}, "lojas": {}, "receitas": [], "entradas": entradas,
             "recompensas": {"aula": {"xp_mago": 30, "xp_mago_repetir": 10},
                             "prova": {"aco_negro": 5000, "xp_mago": 120, "aco_negro_revanche": 1000, "aco_demais": 100},
                             "aluno": {"aco_negro": 1200, "por_dia": 6, "aco_demais": 100, "xp_misticos": 30}}}
    for tema in TEMAS:
        salas, ent, d = escola(tema)
        todas.extend(salas.values())
        entradas.setdefault("reino_%s" % tema, {}).update(ent)
        dados["escolas"][tema] = d
        dados["lojas"]["pergaminhos_" + tema] = pergaminhos(tema)
    dados["receitas"] = RECEITAS
    try:
        import gerar_interiores_extra as extra   # I3 a I8: ginásios, fendas, lojas, especiais, mina e covil
        extra.montar(todas, entradas, dados)
    except ImportError as e:
        if "gerar_interiores_extra" not in str(e):
            raise
    import mobiliar_salas
    mobiliar_salas.mobiliar_todas(todas)   # sempre por último: enche o chão que sobrou
    escrever(todas)
    with io.open(os.path.join(JOGO, "data", "interiores.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(dados, f, ensure_ascii=False, indent=1)
    print("ok: %d salas, %d entradas" % (len(todas), sum(len(v) for v in entradas.values())))


if __name__ == "__main__":
    main()
