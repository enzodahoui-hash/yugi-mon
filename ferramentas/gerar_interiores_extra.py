"""Interiores das etapas I3 a I8 (chamado por gerar_interiores.py; não roda sozinho).

I3 ginásios e Liga do Reino · I4 Santuário das Fendas · I5 lojas · I6 prédios especiais ·
I7 mina profunda · I8 Covil do Eclipse e Torre de Ozne.

Portas no mundo (todas as capitais têm a mesma planta de ruas, gerada por gerar_mapas_reinos.py):
  casas "d" na linha 30: x=30 ginásio, x=41 Santuário das Fendas, x=19/25/46 prédios do reino (tabela PREDIOS).
  Cidade de Ozne: as portas que já existiam (mercado e museu nos sobrados, cartas na casa da vila, taverna na
  Guilda, mina, covil no templo e a torre).
"""
import json
import os
import io

import gerar_interiores as G

Sala = G.Sala

# prédios temáticos de cada capital, nas casas x=19, x=25 e x=46 da linha 30
PREDIOS = {
    "fogo": ["mercado", "ferreiro", "cura"],
    "agua": ["mercado", "alquimista", "cura"],
    "floresta": ["alquimista", "creche", "cura"],
    "neve": ["mercado", "observatorio", "cura"],
    "pantano": ["taverna", "alquimista", "cura"],
    "vento": ["observatorio", "moveis", "cura"],
    "pedra": ["ferreiro", "joalheria", "cura"],
}
NOMES = {"mercado": "Mercado", "ferreiro": "Ferraria", "alquimista": "Alquimista", "cartas": "Casa das Cartas",
         "moveis": "Loja de Móveis", "joalheria": "Joalheria das Pedras", "cura": "Santuário de Cura",
         "creche": "Creche dos Místicos", "museu": "Museu das Lendas", "observatorio": "Observatório",
         "taverna": "Taverna da Guilda", "fendas": "Santuário das Fendas"}

# magos da Liga do Reino (4 desafiantes e o Campeão); nomes originais
LIGA = {
    "fogo": ["Iara Cinza", "Bento Fornalha", "Rubi Chama", "Teo Brasido", "Campeã Solara"],
    "agua": ["Nina Correnteza", "Davi Maré", "Coral Ondina", "Breno Abissal", "Campeão Tritan"],
    "floresta": ["Flora Ipê", "Caio Raiz", "Jade Musgo", "Vítor Cipó", "Campeã Aroeira"],
    "neve": ["Lia Geada", "Otto Sincelo", "Neve Alva", "Igor Glacial", "Campeão Boreal"],
    "pantano": ["Mara Brejo", "Zeca Lodo", "Íris Turfa", "Nilo Charco", "Campeã Mangue"],
    "vento": ["Ana Brisa", "Leo Rajada", "Céu Alado", "Rui Tufão", "Campeão Zéfiro"],
    "pedra": ["Tina Cascalho", "Beto Granito", "Opala Rocha", "Davi Basalto", "Campeã Ônix"],
}


def _cartas_do(tema):
    c = json.load(io.open(os.path.join(G.JOGO, "data", "cartas.json"), encoding="utf-8"))
    cartas = c.get("cartas", c)
    return sorted(k for k, v in cartas.items() if isinstance(v, dict) and v.get("elemento") == tema and v.get("efeito") != "supremo")


def _deck(tema):
    vela = json.load(io.open(os.path.join(G.JOGO, "data", "adversarios.json"), encoding="utf-8"))["adversarios"]["treinadora_vela"]["deck"]
    d = _cartas_do(tema)[:4]
    for k in vela:
        if len(d) >= 8:
            break
        if k not in d:
            d.append(k)
    return d


def _dec(s, tema, pontos):
    """Enfeites do tema (luminosos primeiro) em pontos (x, y)."""
    dec = G.TEMA_DECOR.get(tema, G.TEMA_DECOR["fogo"])
    for i, (x, y) in enumerate(pontos):
        nome = dec[i % 2] if i < 4 else dec[2 + i % 2]
        s.movel(G.mt(tema, nome), x, y, luz=G.LUZ.get(tema) if nome in dec[:1] else None)


def _ligar(s, mundo, cel_porta, nome, entradas, extra=None):
    """Porta do mundo (uma ou duas células) -> sala; a saída da sala volta para baixo da 1ª porta."""
    cx, cy = s.chegada_saida()
    for i, (x, y) in enumerate(cel_porta):
        e = {"mapa": s.id, "x": cx + (1 if i == 1 else 0), "y": cy, "nome": nome}
        if extra:
            e.update(extra)
        entradas.setdefault(mundo, {})["%d,%d" % (x, y)] = e
    x0, y0 = cel_porta[0]
    s.sair_para(mundo, x0, y0 + 1)


# ---------------------------------------------------------------- I3 ginásio

# Boneco de cada mago da Liga (4 duelos + campeão): gente do próprio reino, sem repetir aluno da escola.
BONECOS_LIGA = {
    "fogo": ["morador_fogo_1", "morador_fogo_5", "morador_fogo_4", "morador_fogo_6", "traje_dragao_menina"],
    "agua": ["morador_agua_2", "morador_agua_5", "morador_agua_3", "morador_agua_1", "traje_campeao_torneio_menino"],
    "floresta": ["morador_floresta_2", "morador_floresta_3", "morador_floresta_4", "morador_floresta_1", "morador_floresta_5"],
    "neve": ["morador_neve_1", "morador_neve_2", "morador_neve_6", "morador_neve_5", "morador_neve_3"],
    "pantano": ["morador_pantano_2", "morador_pantano_1", "morador_pantano_4", "morador_pantano_3", "morador_pantano_6"],
    "vento": ["morador_vento_2", "morador_vento_4", "morador_vento_5", "morador_vento_6", "morador_vento_3"],
    "pedra": ["morador_pedra_2", "morador_pedra_5", "morador_pedra_6", "morador_pedra_1", "traje_aco_negro_menina"],
}


def ginasio(tema):
    s = Sala("int_ginasio_%s" % tema, "Ginásio do Reino", 40, 22, G.casca(tema, "arena"), "arena", tema)
    nomes = LIGA[tema]
    s.npc(19, 9, "Mestre da Liga", "guarda", [], acao={"tipo": "liga", "tema": tema, "dica": "[E] Liga do Reino"})
    for i, (x, y) in enumerate([(8, 10), (31, 10), (8, 16), (31, 16)]):
        s.npc(x, y, nomes[i], BONECOS_LIGA[tema][i],
              ["{determinado}%s: \"Sou o %dº duelo da Liga. Fale com o Mestre da Liga para começar.\"" % (nomes[i], i + 1)])
    s.npc(14, 9, nomes[4], BONECOS_LIGA[tema][4],
          ["{determinado}%s: \"Eu fecho a Liga. Vença os quatro e a gente conversa.\"" % nomes[4]])
    s.movel("obj_int_escola_3_trofeus", 26, 9, acao={"tipo": "liga_trofeus", "tema": tema, "dica": "[E] Ver os campeões"})
    _dec(s, tema, [(3, 7), (36, 7), (3, 18), (36, 18)])
    nome_reino = json.load(io.open(os.path.join(G.MAPAS, "reino_%s.json" % tema), encoding="utf-8"))["nome"]
    liga = {"nome": "Liga do %s" % nome_reino, "magos": nomes, "bonecos": BONECOS_LIGA[tema], "clima": G.CLIMA[tema], "deck": _deck(tema),
            "especies": G.especies_do(tema) + G.especies_do(tema, True), "finais": G.especies_do(tema, True) or G.especies_do(tema),
            "niveis": [-1, 0, 0, 1, 3], "n": 3}
    return s, liga


# ---------------------------------------------------------------- I4 santuário das fendas

def fendas(tema):
    s = Sala("int_fendas_%s" % tema, "Santuário das Fendas", 40, 22, "int_fendas", "salao", tema)
    s.movel("obj_int_fendas_mesa_mapa", 18, 11, acao={"tipo": "mapa_fendas", "dica": "[E] Mapa rúnico das fendas"})
    s.movel("obj_int_fendas_pedestal_selo", 33, 8, acao={"tipo": "portal", "dica": "[E] Portal (usa um Pergaminho de Fenda)"}, luz="#c8a0ff")
    s.movel("obj_int_fendas_estandarte_estrela", 4, 7, acao={"tipo": "mural", "dica": "[E] Mural das lendárias"})
    s.movel("obj_int_fendas_estandarte_estrela", 7, 7, acao={"tipo": "mural", "dica": "[E] Mural das lendárias"})
    s.npc(9, 15, "Diretora Ilvara", "diretora_ilvara", [], acao={"tipo": "aprendizes", "dica": "[E] Sala dos aprendizes"})
    s.movel("obj_int_fendas_boneco_treino", 4, 15)
    s.movel("obj_int_fendas_boneco_treino", 4, 18)
    s.movel("obj_int_fendas_braseiro_cristal", 14, 7, luz="#c8a0ff")
    s.movel("obj_int_fendas_braseiro_cristal", 25, 7, luz="#c8a0ff")
    s.movel("obj_int_fendas_suporte_selos", 30, 15)
    s.movel("obj_int_fendas_bau_dourado", 35, 15)
    s.movel("obj_int_fendas_banco", 24, 17)
    s.movel("obj_int_fendas_atril_runas", 13, 15)
    s.particulas_override = "po"
    return s


# ---------------------------------------------------------------- Cidade de Ozne: Academia e Biblioteca

def academia():
    s = Sala("int_academia_ozne", "Academia Arcana", 40, 22, "int_academia_saguao", "salao", "arcano")
    s.bloq(2, 6, 12, 10)       # escada da esquerda
    s.bloq(27, 6, 37, 10)      # escada da direita
    s.bloq(16, 6, 23, 9)       # estátua do Primeiro Arquimago
    for y in range(11, 20):    # as paredes laterais do desenho são inclinadas
        x = 4 if y < 14 else 3 if y < 17 else 2
        s.bloq(0, y, x, y)
        s.bloq(39 - x, y, 39, y)
    s.bloq(18, 19, 18, 21)
    s.bloq(21, 19, 21, 21)
    s.npc(19, 11, "Diretora Ilvara", "diretora_ilvara", [], acao={"tipo": "academia", "dica": "[E] Aulas da Academia"})
    s.movel("obj_int_escola_3_quadro_missoes", 25, 11, acao={"tipo": "rotina", "dica": "[E] Quadro de desafios do dia"})
    s.movel("obj_int_escola_3_atril", 13, 12, acao={"tipo": "globo", "dica": "[E] Roda dos elementos"})
    s.npc(31, 14, "Aluno", "aluno_1", ["{feliz}Aluno: \"Uma partida rápida antes da aula?\""], acao={"tipo": "duelo_rapido", "dica": "[E] Duelo rápido"})
    s.npc(8, 14, "Aluna", "aluna_1", ["{feliz}Aluna: \"A Diretora explica cada coisa do jogo de mago em três frases. Errou? É só tentar de novo.\""])
    s.movel("obj_int_escola_1_banco", 5, 17)
    s.movel("obj_int_escola_1_banco", 32, 17)
    s.movel("obj_int_escola_1_planta", 5, 12)
    s.movel("obj_int_escola_1_planta", 34, 12)
    s.passeio("crianca_menina", [(10, 17), (29, 17), (29, 18), (10, 18)])
    s.particulas_override = "po"
    return s


def biblioteca_arcana():
    s = Sala("int_biblioteca_ozne", "Biblioteca Arcana", 40, 22, "int_biblioteca_arcana", "salao", "arcano")
    s.bloq(0, 6, 39, 13)       # estantes, mezanino e lareira: o piso começa na linha 14
    for y in range(14, 20):
        x = 6 if y < 15 else 5 if y < 16 else 4 if y < 18 else 3
        s.bloq(0, y, x, y)
        s.bloq(39 - x, y, 39, y)
    s.bloq(18, 18, 18, 21)
    s.bloq(21, 18, 21, 21)
    s.npc(16, 15, "Bibliotecária", "idosa", [], acao={"tipo": "enigma", "dica": "[E] Enigma do dia"})
    livros = {"tipo": "livros_reinos", "dica": "[E] Livros dos sete reinos"}
    s.movel("obj_int_arcana_estante_rodas", 8, 15, acao={"tipo": "estante_dia", "dica": "[E] Estante do dia: 3 pergaminhos raros"})
    s.movel("obj_int_arcana_mesa_leitura", 9, 18, acao=livros)
    s.movel("obj_int_arcana_globo", 24, 15, acao={"tipo": "globo", "dica": "[E] Globo dos elementos"}, luz="#ffd890")
    s.movel("obj_int_arcana_vitrine_pergaminho", 28, 15, acao={"tipo": "ver_cartas", "dica": "[E] Montar o deck de cartas"})
    s.movel("obj_int_arcana_poltrona", 13, 18)
    s.movel("obj_int_arcana_poltrona", 25, 18)
    s.movel("obj_int_arcana_lampada_cristal", 15, 18, luz="#a0d8ff")
    s.movel("obj_int_arcana_lampada_cristal", 28, 18, luz="#a0d8ff")
    s.movel("obj_int_arcana_pilha_tomos", 30, 18)
    s.particulas_override = "po"
    return s


def guilda_ozne():
    """Salão da Guilda (core/guilda.gd). O fundo é de gerar_salao_guilda.py: lareira no meio e a porta da Taverna à direita."""
    s = Sala("int_guilda_ozne", "Salão da Guilda", 40, 22, "int_guilda", "salao", "arcano")
    s.bloq(17, 6, 22, 6)       # soleira da lareira
    s.bloq(18, 18, 18, 21)     # pilares da entrada: o vão é o tapete, casas 19 e 20
    s.bloq(21, 18, 21, 21)
    s.bloq(0, 20, 17, 21)
    s.bloq(22, 20, 39, 21)
    s.npc(20, 9, "Capitã Jaciara", "capita_jaciara", [], acao={"tipo": "guilda", "aba": "contratos", "dica": "[E] Falar com a Capitã Jaciara"})
    mural = {"tipo": "guilda", "aba": "contratos", "dica": "[E] Mural dos Procurados"}
    s.movel("obj_int_taverna_quadro_missoes", 6, 7, acao=mural)
    s.na_parede("obj_int_guilda_quadro", 9, 4, acao=mural)
    s.na_parede("obj_int_guilda_quadro", 11, 4, acao=mural)
    serv = {"tipo": "guilda", "aba": "servicos", "dica": "[E] Mesa de Serviços"}
    s.movel("obj_int_observatorio_mesa_cartas_celestes", 7, 13, acao=serv)
    s.npc(9, 12, "Escrivão Aurélio", "escrivao_guilda", [], acao=serv)
    balcao = {"tipo": "guilda", "aba": "balcao", "dica": "[E] Balcão de trocas"}
    s.movel("obj_int_mercado_balcao_balanca", 28, 13, acao=balcao)
    s.npc(29, 12, "Intendente Rosa", "intendente_guilda", [], acao=balcao)
    s.movel("obj_int_museu_trofeu", 25, 7, acao={"tipo": "guilda", "aba": "posto", "dica": "[E] Seu Posto na Guilda"})
    s.movel("obj_int_ferreiro_armadura", 27, 7)
    s.movel("obj_int_ferreiro_armadura", 14, 7)
    s.movel("obj_int_fendas_bau_dourado", 32, 13)
    s.npc(34, 9, "Caçador veterano", "explorador", ["{determinado}Caçador veterano: \"Três pistas e ele aparece. Leve o time descansado: Procurado bate mais forte.\""])
    s.npc(12, 16, "Guarda", "guarda", ["Guarda: \"A Taverna é por aquela porta ali no canto. Limpe os pés.\""])
    s.passeio("morador_neve_4", [(26, 17), (34, 17), (34, 16), (26, 16)])
    s.particulas_override = "po"
    return s


# ---------------------------------------------------------------- I5 lojas

def loja_sala(tipo, sufixo, tema):
    s = Sala("int_%s_%s" % (tipo, sufixo), NOMES[tipo], 26, 15, "int_" + tipo, "loja", tema)
    lj = "loja_" + tipo
    if tipo == "mercado":
        s.movel("obj_int_mercado_balcao_balanca", 10, 7)
        s.npc(12, 6, "Lojista", "lojista", [], acao={"tipo": "loja", "loja": lj, "dica": "[E] Comprar no Mercado"})
        s.movel("obj_int_mercado_prateleira_selos", 2, 5)
        s.movel("obj_int_mercado_prateleira_selos", 21, 5)
        s.movel("obj_int_mercado_barril_pocoes", 3, 10)
        s.movel("obj_int_mercado_caixa_frutas", 20, 10)
        s.movel("obj_int_mercado_saco_sementes", 6, 10)
        s.movel("obj_int_mercado_cesta_penas", 17, 10)
        if sufixo == "ozne":  # M6: um mascate de móveis em Ozne (a loja grande fica no Reino do Vento)
            s.npc(17, 7, "Mascate de Móveis", "morador_vento_5", [], acao={"tipo": "loja_moveis", "dica": "[E] Móveis para a casa"})
    elif tipo == "ferreiro":
        s.movel("obj_int_ferreiro_bancada", 10, 7)
        s.npc(12, 6, "Ferreira", "ferreira", [], acao={"tipo": "ferreiro", "dica": "[E] Falar com a Ferreira"})
        s.movel("obj_int_ferreiro_bigorna", 5, 8)
        s.movel("obj_int_ferreiro_barril_agua", 2, 6)
        s.movel("obj_int_ferreiro_suporte_picaretas", 20, 5)
        s.movel("obj_int_ferreiro_pedra_amolar", 17, 9)
        s.movel("obj_int_ferreiro_caixa_aco_negro", 21, 10, acao={"tipo": "ferreiro", "dica": "[E] Trocar minério por Aço Negro"})
        s.movel("obj_int_ferreiro_armadura", 2, 10)
    elif tipo == "alquimista":
        s.movel("obj_int_alquimista_mesa_ervas", 10, 7, acao={"tipo": "alquimia", "dica": "[E] Fazer uma receita"})
        s.npc(12, 6, "Alquimista", "alquimista", [], acao={"tipo": "loja", "loja": lj, "dica": "[E] Comprar frutas e poções"})
        s.movel("obj_int_alquimista_alambique", 3, 6)
        s.movel("obj_int_alquimista_caldeirao", 6, 9, acao={"tipo": "alquimia", "dica": "[E] Fazer uma receita"})
        s.movel("obj_int_alquimista_estante_pocoes", 20, 5)
        s.movel("obj_int_alquimista_cesta_frutas", 18, 9)
        s.movel("obj_int_alquimista_suporte_frascos", 22, 9)
        s.movel("obj_int_alquimista_tapete_runas", 11, 10, chao=True)
    elif tipo == "cartas":
        s.movel("obj_int_cartas_balcao_caixa", 10, 7)
        s.npc(12, 6, "Lojista", "lojista", [], acao={"tipo": "loja", "loja": lj, "dica": "[E] Comprar envelopes"})
        s.movel("obj_int_cartas_mesa_jogo", 5, 10, acao={"tipo": "ver_cartas", "dica": "[E] Mesa de cartas (ver seu deck)"})
        s.movel("obj_int_cartas_album_atril", 18, 9, acao={"tipo": "ver_cartas", "dica": "[E] Álbum de cartas"})
        s.movel("obj_int_cartas_vitrine_cartas", 2, 5)
        s.movel("obj_int_cartas_vitrine_cartas", 21, 5)
        s.movel("obj_int_cartas_bau_envelopes", 21, 10)
        s.movel("obj_int_cartas_poltrona", 2, 11)
        s.movel("obj_int_cartas_abajur", 15, 6, luz="#ffd890")
    elif tipo == "moveis":
        s.movel("obj_int_moveis_rolos_tapete", 10, 8)
        s.npc(12, 7, "Lojista", "lojista", [], acao={"tipo": "loja_moveis", "dica": "[E] Móveis e decoração"})
        s.movel("obj_int_moveis_cama_dossel", 4, 6)
        s.movel("obj_int_moveis_estante_livros", 19, 6)
        s.movel("obj_int_moveis_aquario", 4, 10)
        s.movel("obj_int_moveis_relogio", 21, 10)
        s.movel("obj_int_moveis_candelabro", 16, 10, luz="#ffd890")
    elif tipo == "joalheria":
        s.movel("obj_int_joalheria_vitrine_gemas", 10, 7)
        s.npc(12, 6, "Joalheira", "joalheira", [], acao={"tipo": "loja", "loja": lj, "dica": "[E] Pedras de evolução"})
        s.movel("obj_int_joalheria_arvore_cristal", 3, 6, luz="#bfe8ff")
        s.movel("obj_int_joalheria_pedestal_cristal", 21, 6, luz="#ffe08a")
        s.movel("obj_int_joalheria_bancada_lupa", 4, 10)
        s.movel("obj_int_joalheria_cofre", 21, 10)
        s.movel("obj_int_joalheria_expositor_aneis", 17, 10)
    return s


LOJAS = {
    "loja_mercado": {"nome": "Mercado", "itens": {"selo_cobre": 10, "selo_prata": 100, "selo_ouro": 400, "pocao": 15,
                                                  "super_pocao": 60, "reviver": 100, "cha_estudo": 1000, "vela_laco": 1200,
                                                  "bussola_rastreio": 300}},
    "loja_alquimista": {"nome": "Alquimista", "itens": {"jabuticaba_runica": 200, "caja_gemeo": 300, "pitanga_dourada": {"essencia": 2},
                                                        "pocao": 30, "super_pocao": 80, "erva_cura": 15}},
    "loja_cartas": {"nome": "Casa das Cartas", "itens": {"carta_aleatoria": 500, "carta_suprema": {"essencia": 5}}},
    "loja_joalheria": {"nome": "Joalheria das Pedras", "itens": {"fragmento_minerio": 900}},
}


# ---------------------------------------------------------------- I6 especiais

def especial(tipo, sufixo, tema):
    grande = tipo == "museu"
    s = Sala("int_%s_%s" % (tipo, sufixo), NOMES[tipo], 40 if grande else 26, 22 if grande else 15, "int_" + tipo,
             "salao" if grande else "loja", tema)
    if tipo == "cura":
        s.npc(12, 6, "Curandeira", "curandeira", [], acao={"tipo": "cama", "dica": "[E] Curar o time (de graça) e salvar"})
        s.movel("obj_int_cura_mesa_curandeiro", 10, 7)
        for x in (3, 6):
            s.movel("obj_int_cura_leito", x, 9, acao={"tipo": "cama", "dica": "[E] Descansar (cura e salva)"})
        s.movel("obj_int_cura_fonte_cristal", 19, 6, luz="#bfeaff")
        s.movel("obj_int_cura_armario_remedios", 2, 5)
        s.movel("obj_int_cura_canteiro_ervas", 18, 10)
        s.movel("obj_int_cura_almofada_meditacao", 22, 10)
    elif tipo == "creche":
        s.npc(12, 7, "Cuidadora", "cuidadora", [], acao={"tipo": "creche", "dica": "[E] Deixar Místicos na creche"})
        s.movel("obj_int_creche_chocadeira", 4, 6, luz="#ffd8a0")
        s.movel("obj_int_creche_ninho", 8, 6)
        s.movel("obj_int_creche_caminha", 18, 6)
        s.movel("obj_int_creche_cocho", 21, 9)
        s.movel("obj_int_creche_bola", 6, 11)
        s.movel("obj_int_creche_bau_brinquedos", 2, 10)
        s.movel("obj_int_creche_cadeira_balanco", 17, 11)
    elif tipo == "museu":
        for i, x in enumerate((6, 10, 14, 25, 29, 33)):
            s.movel("obj_int_museu_pedestal", x, 8, acao={"tipo": "museu", "parte": "lendarias", "dica": "[E] Pedestais das lendárias"})
        s.movel("obj_int_museu_ovo_lendario", 19, 9, acao={"tipo": "museu", "parte": "lendarias", "dica": "[E] Pedestais das lendárias"}, luz="#ffe08a")
        s.movel("obj_int_museu_vitrine_fossil", 5, 14, acao={"tipo": "museu", "parte": "cintilantes", "dica": "[E] Vitrine dos Cintilantes"})
        s.movel("obj_int_museu_trofeu", 33, 14, acao={"tipo": "museu", "parte": "trofeus", "dica": "[E] Troféus da Liga"})
        s.movel("obj_int_museu_atril_livro", 19, 15, acao={"tipo": "museu", "parte": "bestiario", "dica": "[E] Marcos do Bestiário"})
        s.movel("obj_int_museu_quadro_dragao", 12, 14)
        s.movel("obj_int_museu_redoma_miniatura", 27, 14)
        s.movel("obj_int_museu_banco", 9, 18)
        s.movel("obj_int_museu_banco", 28, 18)
        s.npc(22, 12, "Curador", "curador", ["{sorrindo}Curador: \"Cada lendária que você captura ganha uma estátua num pedestal.\""])
    elif tipo == "observatorio":
        s.movel("obj_int_observatorio_telescopio", 11, 7, acao={"tipo": "observatorio", "dica": "[E] Olhar pelo telescópio (previsão)"})
        s.npc(15, 8, "Astrônoma", "astronoma", [], acao={"tipo": "observatorio", "dica": "[E] Previsão da semana"})
        s.movel("obj_int_observatorio_esfera_armilar", 3, 6)
        s.movel("obj_int_observatorio_mesa_cartas_celestes", 19, 6)
        s.movel("obj_int_observatorio_bola_cristal", 4, 10, luz="#c8a8ff")
        s.movel("obj_int_observatorio_estante_mapas", 21, 9)
        s.movel("obj_int_observatorio_relogio_lunar", 17, 11)
    elif tipo == "taverna":
        s.movel("obj_int_taverna_balcao", 10, 6)
        s.npc(12, 5, "Taberneira", "lojista", [], acao={"tipo": "rumores", "dica": "[E] Ouvir rumores"})
        s.movel("obj_int_taverna_quadro_missoes", 2, 5, acao={"tipo": "missoes", "dica": "[E] Quadro de missões"})
        s.movel("obj_int_taverna_mesa_jogo", 18, 9, acao={"tipo": "duelo_rapido", "dica": "[E] Duelo rápido na mesa de cartas"})
        s.npc(18, 11, "Jogador de cartas", "explorador", [], acao={"tipo": "duelo_rapido", "dica": "[E] Duelo rápido"})
        s.movel("obj_int_taverna_mesa_redonda", 5, 10)
        s.movel("obj_int_taverna_barril_torneira", 21, 5)
        s.movel("obj_int_taverna_lampiao_pendente", 8, 9, luz="#ffc070")
        s.movel("obj_int_taverna_caixote_suprimentos", 22, 11)
    return s


# ---------------------------------------------------------------- I7 mina profunda

MINA_PEDRAS = {1: "wwvv", 2: "v889", 3: "8990"}


# Arte de cada andar (int_mina_1..3, do dono): a escada de descer e a de subir ficam onde a arte desenha.
MINA_DESCER = {1: (34, 17), 2: (12, 10)}   # 1º: buraco com escada à direita · 2º: escada de trilhos à esquerda
MINA_SUBIR = {2: (34, 7), 3: (4, 6)}       # 2º: escadaria no alto à direita · 3º: canto de cima
MINA_FENDA = (24, 27)                      # 3º andar: fenda de lava, só se passa pela ponte (linhas 10 a 14)


def mina(sufixo, andares=3):
    salas = []
    for a in range(1, andares + 1):
        casca = "int_mina_%d" % a if a <= 3 else "int_mina"
        s = Sala("int_mina_%s_%d" % (sufixo, a), "Mina profunda · %dº andar" % a, 40, 22, casca, "mina", "mina")
        s.escuro = True
        s.escuridao = round(0.55 + 0.15 * a, 2)  # mais escuro quanto mais fundo
        letras = MINA_PEDRAS[a]
        pontos = [(5, 8), (9, 12), (14, 8), (25, 9), (30, 13), (34, 8), (6, 16), (15, 15), (24, 16), (33, 17), (11, 18), (28, 18)]
        for i, (x, y) in enumerate(pontos):
            if a == 3 and MINA_FENDA[0] - 1 <= x <= MINA_FENDA[1] + 1:
                x -= 5  # fora da fenda de lava
            perto = False
            for esc in (MINA_DESCER.get(a), MINA_SUBIR.get(a)):
                if esc and abs(x - esc[0]) + abs(y - esc[1]) <= 1:
                    perto = True
            if perto:
                x -= 3  # não tampa a escada nem o ponto de chegada
            s.g[y][x] = letras[i % len(letras)]
        if a == 3:
            for y in range(6, 20):
                if not 10 <= y <= 14:
                    for x in range(MINA_FENDA[0], MINA_FENDA[1] + 1):
                        s.g[y][x] = "#"
        s.movel("obj_int_mina_poste_lanterna", 19, 8, luz="#ffcf80")
        if a < 3:
            s.movel("obj_int_mina_vagonete", 21 if a == 1 else 28, 13 if a == 1 else 15)
        s.movel("obj_int_mina_entulho", 3, 12)
        s.movel("obj_int_mina_entulho", 34 if a != 1 else 30, 12)
        salas.append(s)
    for i, s in enumerate(salas):
        a = i + 1
        if i + 1 < len(salas):
            prox = salas[i + 1]
            dx, dy = MINA_DESCER.get(a, (36, 6))
            sx, sy = MINA_SUBIR.get(a + 1, (4, 6))
            s.porta(dx, dy, prox.id, sx, sy + 1, "Descer")
            prox.porta(sx, sy, s.id, dx, dy - 1 if dy > 7 else dy + 1, "Subir")
    for i, s in enumerate(salas):
        if i > 0:  # a saída de baixo dos andares fundos leva de volta ao de cima (perto da escada)
            dx, dy = MINA_DESCER.get(i, (36, 6))
            s.sair_para(salas[i - 1].id, dx, dy - 1 if dy > 7 else dy + 1)
    return salas


# ---------------------------------------------------------------- I8 covil e torre

def covil():
    nomes = ["Entrada do Covil", "Salão do Eclipse", "Trono da Comandante"]
    salas = []
    for i, nome in enumerate(nomes):
        s = Sala("int_covil_%d" % (i + 1), nome, 40, 22, "int_eclipse", "salao", "eclipse")
        s.escuro = True
        s.escuridao = 0.45
        s.movel("obj_int_eclipse_estandarte_eclipse", 4, 7)
        s.movel("obj_int_eclipse_estandarte_eclipse", 35, 7)
        s.movel("obj_int_eclipse_cristal_sombrio", 8, 12, luz="#b070ff")
        s.movel("obj_int_eclipse_cristal_sombrio", 31, 12, luz="#b070ff")
        salas.append(s)
    e, sl, tr = salas
    for k, (x, y) in enumerate([(15, 11), (24, 11)]):
        e.npc(x, y, "Soldado do Eclipse", "eclipse_soldado", [], acao={"tipo": "covil", "id": "e%d" % k, "sala": 1, "dica": "[E] Enfrentar o soldado"})
    for k, (x, y) in enumerate([(12, 9), (27, 9), (19, 15)]):
        sl.npc(x, y, "Soldado do Eclipse" if k < 2 else "Elite do Eclipse", "eclipse_soldado" if k < 2 else "eclipse_elite", [],
               acao={"tipo": "covil", "id": "s%d" % k, "sala": 2, "dica": "[E] Enfrentar"})
    sl.movel("obj_int_eclipse_mesa_planos", 5, 15, acao={"tipo": "falar", "dica": "[E] Ler os planos",
             "falas": ["Mapas dos 7 reinos, com as fendas marcadas em roxo. Alguém está prevendo onde elas se abrem…"]})
    sl.movel("obj_int_eclipse_jaula", 33, 15)
    tr.movel("obj_int_eclipse_trono_sombrio", 19, 8)
    tr.npc(20, 10, "Comandante Vesper", "comandante_vesper", [], acao={"tipo": "covil_chefe", "dica": "[E] Enfrentar a Comandante Vesper"})
    tr.movel("obj_int_eclipse_altar", 10, 9)
    tr.movel("obj_int_eclipse_caixa_selos", 29, 9)
    # portas entre as salas: no fundo, trancadas até vencer os soldados da sala
    e.porta(19, 5, sl.id, sl.w // 2 - 1, sl.h - 3, "Avançar")
    e.portas["19,5"]["requer"] = "covil_1"
    sl.porta(19, 5, tr.id, tr.w // 2 - 1, tr.h - 3, "Avançar")
    sl.portas["19,5"]["requer"] = "covil_2"
    sl.sair_para(e.id, 19, 6)
    tr.sair_para(sl.id, 19, 6)
    return salas


def torre():
    s = Sala("int_torre", "Torre de Ozne", 40, 22, "int_torre_ozne", "salao", "arcano")
    s.movel("obj_int_torre_ozne_trono_ozne", 19, 8)
    s.npc(20, 10, "Ozne", "ozne", [], acao={"tipo": "torre", "dica": "[E] Falar com Ozne"})
    s.movel("obj_int_torre_ozne_grimorio_flutuante", 14, 10, luz="#c8a0ff")
    s.movel("obj_int_torre_ozne_braseiro_violeta", 8, 8, luz="#b070ff")
    s.movel("obj_int_torre_ozne_braseiro_violeta", 31, 8, luz="#b070ff")
    s.movel("obj_int_torre_ozne_coluna_quebrada", 5, 14)
    s.movel("obj_int_torre_ozne_coluna_quebrada", 34, 14)
    s.movel("obj_int_torre_ozne_ampulheta", 26, 10)
    s.movel("obj_int_torre_ozne_anel_runas", 18, 14, chao=True)
    return s


# ---------------------------------------------------------------- M1 casas de moradores que abrem

def morada(tema, info):
    """Casa simples de um morador (casca da Cabana, com a mesma colisão da casa do jogador nível 1)."""
    import gerar_casa as GC
    s = Sala("int_morada_%s_%d" % (tema, int(info["i"])), "Casa de um morador", 12, 9, "int_casa_1", "loja", tema)
    base = GC.nivel_1()[0]
    s.g = [list(l) for l in base.g]
    for (x, y) in s.saida:
        s.g[y][x] = "E"
    for (sp, x, y) in [("obj_int_casa_cama_simples", 1, 2), ("obj_int_casa_mesa_redonda", 9, 2),
                       ][:2]:
        if os.path.exists(os.path.join(G.ARTE_MAPA, sp + ".png")):
            try:
                s.movel(sp, x, y)
            except ValueError:
                pass
    s.npc(8, 6, str(info.get("nome", "Morador")), str(info["morador"]), [])
    if info.get("pessoa"):
        s.npcs["8,6"]["pessoa"] = info["pessoa"]
    s.npcs["8,6"]["papel"] = str(info.get("papel", "morador"))
    return s


# ---------------------------------------------------------------- montagem

def montar(todas, entradas, dados):
    # I3, I4 e prédios das capitais
    for tema in G.TEMAS:
        mundo = "reino_%s" % tema
        g, liga = ginasio(tema)
        _ligar(g, mundo, [(30, 30)], "Ginásio do Reino", entradas)
        dados["ligas"][tema] = liga
        f = fendas(tema)
        _ligar(f, mundo, [(41, 30)], NOMES["fendas"], entradas)
        todas.extend([g, f])
        for tipo, x in zip(PREDIOS[tema], (19, 25, 46)):
            s = (especial if tipo in ("cura", "creche", "museu", "observatorio", "taverna") else loja_sala)(tipo, tema, tema)
            _ligar(s, mundo, [(x, 30)], NOMES[tipo], entradas)
            todas.append(s)
    # Cidade de Ozne
    oz = "reino_inicial"
    for tipo, cel, sfx in [("mercado", [(61, 44)], "ozne"), ("cartas", [(33, 43)], "ozne")]:
        s = loja_sala(tipo, sfx, "arcano")
        _ligar(s, oz, cel, NOMES[tipo], entradas)
        todas.append(s)
    mu = especial("museu", "ozne", "arcano")
    _ligar(mu, oz, [(42, 58)], NOMES["museu"], entradas)
    tv = especial("taverna", "ozne", "arcano")
    gl = guilda_ozne()   # a porta da rua dá no Salão; a Taverna fica pela porta de dentro
    _ligar(gl, oz, [(34, 39), (35, 39)], "Salão da Guilda", entradas, {"nivel_min": 10})
    cx, cy = tv.chegada_saida()
    gl.porta(33, 5, tv.id, cx, cy)
    gl.portas["33,5"]["nome"] = "Taverna"   # a porta já está pintada no fundo: só o letreiro
    gl.porta(34, 5, tv.id, cx + 1, cy)
    tv.sair_para(gl.id, 33, 6)
    todas.extend([mu, gl, tv])
    ac = academia()
    _ligar(ac, oz, [(59, 25), (60, 25)], "Academia Arcana", entradas, {"faz": "Aulas curtas da Diretora Ilvara, com prêmio na primeira vez."})
    bb = biblioteca_arcana()
    _ligar(bb, oz, [(61, 39), (62, 39)], "Biblioteca Arcana", entradas)
    todas.extend([ac, bb])
    # M1: 2 a 3 casas de moradores por capital abrem por dentro (as outras: "Ninguém atende.")
    for tema in G.TEMAS:
        d = json.load(io.open(os.path.join(G.MAPAS, "reino_%s.json" % tema), encoding="utf-8"))
        for info in d.get("casas_abertas", []):
            s = morada(tema, info)
            _ligar(s, "reino_%s" % tema, [(int(info["x"]), int(info["y"]))], "Casa de um morador", entradas)
            todas.append(s)
    # I7 minas (Ozne e Pedra)
    for sfx, mundo, cel in [("ozne", oz, [(87, 39), (88, 39)]), ("pedra", "reino_pedra", [(58, 50), (59, 50)])]:
        andares = mina(sfx)
        _ligar(andares[0], mundo, cel, "Mina profunda", entradas)
        todas.extend(andares)
    # I8 covil no templo e a torre
    cv = covil()
    _ligar(cv[0], oz, [(44, 11), (45, 11)], "Covil do Eclipse", entradas, {"nivel_min": 25})
    todas.extend(cv)
    t = torre()
    _ligar(t, oz, [(55, 38)], "Torre de Ozne", entradas, {"nivel_min": 50, "trancada": "torre"})
    todas.append(t)
    dados["lojas"].update(LOJAS)
    dados["covil"] = {"salas": {"1": ["e0", "e1"], "2": ["s0", "s1", "s2"]}, "nivel_rel": [0, 1, 1, 2, 3],
                      "chefe": {"nome": "Comandante Vesper", "nivel_rel": 4, "n": 3, "especies": G.especies_do("pantano", True) + G.especies_do("vento", True)},
                      "soldados": G.especies_do("pantano") + G.especies_do("vento") + G.especies_do("pedra"),
                      "recompensa": {"aco_negro": 400, "essencia": 2, "xp_mago": 250}}
    dados["ferreiro"] = {"fragmentos_por_troca": 5, "aco_por_troca": 60}
    dados["liga_recompensa"] = {"aco_negro": 15000, "bau": "tesouro_cristal", "essencia": 3, "xp_mago": 200, "revanche_aco": 8000, "revanche_bau": "tesouro_runico", "revanche_essencia": 1, "revanche_niveis": 3}
