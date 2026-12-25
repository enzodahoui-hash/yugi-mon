"""Expansão de golpes da Fase H (H3), usada por gerar_golpes.py.

Lê os dados prontos dos briefings (docs/briefings/golpes-expansao.json e golpes-lendarios.json)
e os converte para as mecânicas que scripts/core/batalha.gd entende. Só ACRESCENTA: um id que já
existe no catálogo antigo (sopro_gelido, zero_absoluto, sanguessuga) fica como estava, para não mudar
golpes nem saves. Exceção: SUBSTITUI (o Mergulho Celeste antigo era a aproximação da H3; com o campo
"anim" da Fase J ele vira o golpe do briefing, com o mesmo id, então o save não muda).

Mecânicas novas (além das antigas, ver gerar_golpes.py):
  estados [{id, chance, turnos, valor}] (vários estados num golpe), estado_por_acerto,
  buffs [{alvo, stat, valor, turnos}], efeito_proprio [{id, turnos, valor, elementos?}],
  buff_time {stat, valor, turnos}, cura (fração do HP de quem usa), cura_time, cura_aliado,
  dreno_time, limpa, remove_buffs, quebra_escudo, area (atinge todos os inimigos),
  bonus_se {estado: multiplicador}, choque, executor (até +X com o alvo fraco),
  so_alvo_fraco (só com o alvo abaixo de X do HP), proteger, troca, clima {id, rodadas},
  melhor_elemento, elementos_acertos [el...], divide_poder, cresce_seguido, nao_acerta_voadores,
  ignora_barreira, cura_turno_time {valor, turnos}, reviver_um, desfazer_dano,
  voltar_turno_time, queima_incuravel, cura_aliados_floresta, mana_gratis, barreira_time.
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRIEF = os.path.join(RAIZ, "docs", "briefings")
ELS = ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"]


def E(id_, chance=1.0, turnos=2, valor=0.0):
    return {"id": id_, "chance": chance, "turnos": turnos, "valor": valor}


QUEIMA = lambda c=1.0, v=0.06, t=3: E("queimadura", c, t, v)
VENENO = lambda c=1.0, v=0.06, t=3: E("veneno", c, t, v)
CONGELA = lambda c: E("congelado", c, 9, 1)
ATORDOA = lambda c: E("atordoado", c, 9, 1)
CEGO = lambda c=1.0, v=0.3, t=2: E("cego", c, t, v)
SANGRA = lambda c=1.0: E("sangramento", c, 3, 0.05)
DEF_MENOS = lambda v, t=3: {"alvo": "inimigo", "stat": "debuff_def", "valor": v, "turnos": t}

# Estados: nome, texto, cor e símbolo para o painel da criatura (ruim = estado negativo, a Muda de Casca limpa)
ESTADOS = {
    "queimadura": ("Queimando", "Perde HP no começo de cada turno.", "#ff7a2e", "♨", True),
    "veneno": ("Veneno", "Perde HP no começo de cada turno.", "#a35cff", "☠", True),
    "congelado": ("Congelado", "Perde a próxima ação.", "#8fe3ff", "❄", True),
    "atordoado": ("Atordoado", "Perde a próxima ação.", "#ffd84d", "✦", True),
    "cego": ("Ofuscado", "Erra mais os golpes.", "#d0d0d0", "◌", True),
    "lento": ("Lento", "Velocidade menor.", "#7fa8d6", "▼", True),
}
ICONES = {"encharcado": ("#4aa8ff", "☂", True), "enraizado": ("#6bbf3a", "⚘", True),
          "sangramento": ("#e0303a", "✚", True), "paralisia": ("#ffe14d", "ϟ", True),
          "sono": ("#9fa7ff", "z", True), "confusao": ("#ff9ad5", "✺", True), "medo": ("#b48cff", "!", True),
          "marcado": ("#ff4a4a", "◎", True), "maldicao": ("#8a3cc4", "☾", True), "lama": ("#9b7a4a", "●", True),
          "provocado": ("#ff6a3d", "‼", True), "reflexo": ("#c9f2ff", "◈", False), "furia": ("#ff3d2e", "▲", False),
          "foco": ("#fff27a", "◉", False), "barreira": ("#7ad9ff", "⬡", False), "petrificado": ("#9a9a9a", "■", False),
          "carga_eletrica": ("#ffe85c", "ϟ", False), "invisivel": ("#d8e4ff", "◌", False)}


def estados(brief):
    r = {k: {"nome": n, "texto": t, "cor": c, "icone": i, "ruim": ru} for k, (n, t, c, i, ru) in ESTADOS.items()}
    for k, v in brief["estados_novos"].items():
        cor, ic, ruim = ICONES[k]
        r[k] = {"nome": v["nome"], "texto": v["texto"], "cor": cor, "icone": ic, "ruim": ruim}
    r["invisivel"]["nome"] = "Névoa"
    return r


# Ajustes de cada golpe geral/de classe: o que o texto do briefing pede e o JSON não traz
EXTRA = {
    "chao_de_lava": {"bonus_se": {"enraizado": 2.0}},
    "lodo_eterno": {"bonus_se": {"veneno": 2.0}},
    "avalanche_branca": {"bonus_se": {"encharcado": 1.5}},
    "raio_da_tempestade": {"bonus_se": {"encharcado": 1.5}, "choque": True},
    "estatica": {"choque": True},
    "olho_do_furacao": {"rapido": False, "buffs": [{"alvo": "si", "stat": "primeiro", "valor": 1, "turnos": 3}]},
    "terremoto": {"area": True, "nao_acerta_voadores": True},
    # sobe no turno da carga (fica no ar: nada o acerta) e mergulha no seguinte; continua com quem já
    # aprendia o Mergulho antigo (não só dragões), por isso sem "classe"
    "mergulho_celeste": {"no_ar": True, "classe": False},
    "meteoro_pequeno": {"estados": [ATORDOA(0.3)]},
    "boca_do_atoleiro": {"estados": [E("enraizado", 1.0, 2), E("lento", 1.0, 2, 0.2)]},
    "grito_de_guerra": {"buff_time": {"stat": "buff_atk", "valor": 0.15, "turnos": 3}},
    "troca_rapida": {"troca": True},
    "proteger": {"proteger": True},
    "danca_draconica": {"buffs": [{"alvo": "si", "stat": "buff_atk", "valor": 0.25, "turnos": 3},
                                  {"alvo": "si", "stat": "buff_vel", "valor": 0.25, "turnos": 3}]},
    "escamas_reluzentes": {"efeito_proprio": [{"id": "barreira", "turnos": 3, "valor": 0.0, "ultimo_elemento": True}]},
    "espelho_gelo": {"efeito_proprio": [{"id": "barreira", "turnos": 3, "valor": 0.0, "elementos": ["fogo", "agua"]}]},
    "rugido_ancestral": {"area": True},
    "concentracao": {"buffs": [{"alvo": "si", "stat": "buff_atk", "valor": 0.2, "turnos": 2}]},
    "nevoa_salgada": {"efeito_proprio": [{"id": "invisivel", "turnos": 1, "valor": 0.5}]},
    "pele_de_pedra": {"efeito_proprio": [{"id": "petrificado", "turnos": 1, "valor": 0.6}]},
    "furia_vulcanica": {"efeito_proprio": [{"id": "furia", "turnos": 3, "valor": 0.0}]},
    "contra_ataque": {"efeito_proprio": [{"id": "revide", "turnos": 1, "valor": 2.0}]},
    "golpe_final": {"so_alvo_fraco": 0.3},
    "sol_poente": {"executor": 0.5},
    "pingentes": {"estado_por_acerto": True},
    "estilhaco": {"estado_por_acerto": True},
    "nevasca_cega": {"estados": [CEGO(0.4)]},
    "pressao_abissal": {"buffs": [DEF_MENOS(0.2)]},
    "sopro_rochoso": {"buffs": [DEF_MENOS(0.15, 2)]},
    "sopro_tempestade": {"choque": True},
    "casca_grossa": {"buffs": [{"alvo": "si", "stat": "buff_def", "valor": 0.4, "turnos": 3}]},
    "sopro_gelido": {"estados": [E("lento", 1.0, 3, 0.3)]},
}

# Golpe-assinatura de cada linha (efeitos do texto do briefing, seção 4)
ASSIN = {
    "brasoberano": {"estados": [QUEIMA()], "buff_time": {"stat": "buff_atk", "valor": 0.15, "turnos": 3}},
    "glaciomar": {"estados": [E("encharcado", 1.0, 3), CONGELA(0.3)]},
    "silvanteon": {"cura_time": 0.15, "estados": [E("enraizado", 1.0, 2)]},
    "monturrak": {"efeito_proprio": [{"id": "petrificado", "turnos": 1, "valor": 0.6}]},
    "ciclonarca": {"remove_buffs": True, "estados": [E("confusao", 0.3, 2)]},
    "nevascor": {"clima": {"id": "nevasca", "rodadas": 3}},
    "mangrakor": {"estados": [VENENO(), E("enraizado", 1.0, 2)], "dreno": 0.3},
    "fornatatu": {"cresce_seguido": 0.25},
    "guarabraseiro": {"area": True, "estados": [QUEIMA(), E("medo", 1.0, 2)]},
    "lumefogo": {"estados": [CEGO()], "efeito_proprio": [{"id": "foco", "turnos": 2, "valor": 0.0}]},
    "asavulpe": {"rapido": True},
    "rubroclavo": {"estados": [ATORDOA(0.4)], "quebra_escudo": True},
    "botareu": {"area": True, "estados": [E("confusao", 1.0, 2)], "cura_time": 0.1},
    "carapacal": {"estados": [E("enraizado", 1.0, 2)], "buffs": [DEF_MENOS(0.25)]},
    "medusar": {"estados": [E("paralisia", 0.4, 3), VENENO()]},
    "musgareu": {"area": True, "estados": [E("sono", 0.5, 2)], "cura": 0.2},
    "tucanopla": {"critico": 0.4, "estados": [E("marcado", 1.0, 2)]},
    "mantifolha": {"acertos": [4, 6], "estados": [SANGRA()]},
    "corujaurora": {"area": True, "cura_time": 0.15, "estados": [CEGO()]},
    "lebrevasta": {"rapido": True, "estados": [CONGELA(0.3)]},
    "morsaglacio": {"estados": [SANGRA(), E("lento", 1.0, 3, 0.2)]},
    "cururei": {"area": True, "estados": [E("medo", 1.0, 2), VENENO()]},
    "sucuriao": {"estados": [E("enraizado", 1.0, 3, 0.05)]},
    "libelodo": {"rapido": True},
    "colibrelio": {"acertos": [6, 10], "estados": [QUEIMA(0.15, 0.04)], "estado_por_acerto": True},
    "noctivento": {"estados": [CEGO(), E("confusao", 1.0, 2)]},
    "vendarisco": {"ignora_barreira": True},
    "jabutita": {"buffs": [{"alvo": "si", "stat": "buff_def", "valor": 0.8, "turnos": 3}],
                 "efeito_proprio": [{"id": "reflexo", "turnos": 3, "valor": 0.3}]},
    "tamandurocha": {"estados": [E("marcado", 1.0, 2)], "buffs": [DEF_MENOS(0.2)]},
    "escarabrilho": {"estados": [QUEIMA(), ATORDOA(0.2)]},
    "vulcassoco": {"estados": [QUEIMA()], "quebra_escudo": True},
    "titamurro": {"estados": [ATORDOA(0.4)]},
    "maregolpe": {"rapido": True, "estados": [E("encharcado", 1.0, 3)]},
    "carvalhaco": {"estados": [ATORDOA(0.3)], "cura": 0.15},
    "gelochute": {"estados": [SANGRA(), CONGELA(0.2)]},
    "capivarao": {"area": True, "cura_time": 0.25, "estados": [E("encharcado", 1.0, 3)]},
    "trimoreal": {"acertos": [3, 3], "elementos_acertos": ["pantano", "agua", "pantano"], "estados": [VENENO()]},
    "mantarau": {"acertos": [2, 2], "estados": [E("marcado", 1.0, 2)]},
    "martelorroc": {"rapido": True, "estados": [E("medo", 1.0, 2)]},
    "jacarirrei": {"estados": [E("enraizado", 1.0, 2), QUEIMA()]},
    "pangolaco": {"efeito_proprio": [{"id": "escudo", "turnos": 3, "valor": 0.4}, {"id": "reflexo", "turnos": 3, "valor": 0.3}]},
    "urubrasal": {"estados": [dict(QUEIMA(), crescente=True)]},
    "teiurax": {"rapido": True, "buff_time": {"stat": "buff_vel", "valor": 0.25, "turnos": 3}},
    "trovaque": {"area": True, "estados": [E("paralisia", 0.3, 2)], "bonus_se": {"encharcado": 1.5}, "choque": True},
    "geodraco": {"estados": [SANGRA()], "efeito_proprio": [{"id": "reflexo", "turnos": 2, "valor": 0.3}]},
    "abissomante": {"estados": [E("sono", 0.5, 2), E("marcado", 1.0, 2)]},
    "rabiolorde": {"acertos": [3, 3], "estados": [QUEIMA(0.3, 0.05)], "estado_por_acerto": True},
    "templodraco": {"barreira_time": 3},
    "eclipsar": {"area": True, "estados": [CEGO(), E("maldicao", 1.0, 2)]},
}

# Lendárias: tipo de animação, estilo do golpe especial (varre/ceu/chao) e efeitos
LENDARIO = {
    "garra_constelada": ("corpo", "varre", {"estados": [QUEIMA(1.0, 0.08)]}),
    "grito_racha_montanhas": ("area", "chao", {"buffs": [DEF_MENOS(0.3)]}),
    "canto_sob_o_gelo": ("area", "chao", {"cura_time": 0.2, "estados": [CONGELA(0.5)]}),
    "sete_reinos": ("raio", "varre", {"melhor_elemento": True}),
    "punho_invicto": ("corpo", "varre", {"acertos": [4, 4], "elementos_acertos": ["fogo", "pedra", "neve", "vento"],
                                         "divide_poder": True, "ignora_escudo": True}),
    "mare_da_lua_cheia": ("chuva", "ceu", {"cura_turno_time": {"valor": 0.12, "turnos": 4}, "reviver_um": 0.3}),
    "estouro_de_trovao": ("corpo", "varre", {"rapido": True, "estados": [ATORDOA(0.3)]}),
    "floresta_desperta": ("chao", "chao", {"dreno": 0.5, "efeito_proprio": [{"id": "escudo", "turnos": 3, "valor": 0.2}]}),
    "olhos_da_nevoa": ("area", "varre", {"estados": [CEGO(1.0, 0.5, 2), VENENO()]}),
    "areia_do_tempo": ("area", "chao", {"estados": [ATORDOA(1.0)], "desfazer_dano": True}),
    "uivo_das_estrelas": ("chuva", "ceu", {"acertos": [3, 5], "divide_poder": True,
                                           "efeito_proprio": [{"id": "critico", "turnos": 3, "valor": 0.25}]}),
    "fogo_fatuo_guardiao": ("projetil", "varre", {"estados": [dict(QUEIMA(1.0, 0.1), incuravel=True)], "cura_aliados_floresta": 0.15}),
    "ciclo_eterno": ("raio", "ceu", {"voltar_turno_time": True, "acertos": [7, 7], "divide_poder": True,
                                     "elementos_acertos": ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]}),
}
# Fase L5: golpes exclusivos das lendárias de Metal e da Teiarca (fichas em docs/arte/metal-novos.json)
LENDARIOS_L5 = {
    "martelo_primordial": {"nome": "Martelo Primordial", "elemento": "metal", "poder": 115, "tipo": "corpo", "dono": "forjarca",
                           "anim": "varre", "estados": [QUEIMA(1.0, 0.08)], "ignora_escudo": True,
                           "texto": "Ignora escudo e DEF aumentada; queima o alvo (8% do HP máximo por turno, 3 turnos).",
                           "animacao": "A fornalha do peito explode em brasas; um martelo de metal incandescente desce sobre o alvo."},
    "reflexo_absoluto": {"nome": "Reflexo Absoluto", "elemento": "metal", "poder": 100, "tipo": "raio", "dono": "espelhion",
                         "anim": "ceu", "efeito_proprio": [{"id": "reflexo", "turnos": 3, "valor": 0.5}],
                         "texto": "Raio de luz espelhada; o Espelhion fica com Reflexo (devolve 50% do dano) por 3 turnos.",
                         "animacao": "As asas de espelho se abrem e refletem o céu; um raio prateado corta a arena."},
    "prisao_ferro": {"nome": "Prisão de Ferro", "elemento": "metal", "poder": 105, "tipo": "area", "dono": "grilhorn",
                     "anim": "chao", "area": True, "estados": [E("enraizado", 1.0, 3, 0.0), E("lento", 1.0, 3, 0.5)],
                     "texto": "Atinge todos os inimigos: presos por correntes (não trocam nem fogem) e lentos (−50% de velocidade) por 3 turnos.",
                     "animacao": "Correntes de ferro saem do chão e se fecham em volta de cada inimigo."},
    "teia_peconhenta": {"nome": "Teia Peçonhenta dos Sete Reinos", "elemento": "pantano", "poder": 85, "tipo": "area", "dono": "teiarca",
                        "anim": "varre", "area": True,
                        "estados": [E("enraizado", 1.0, 3, 0.0), E("lento", 1.0, 3, 0.5), E("veneno", 1.0, 4, 0.08)],
                        "texto": "Atinge todos os inimigos: presos na teia por 3 turnos (não trocam nem fogem, velocidade −50%) e envenenados por 4 turnos (8% do HP máximo por rodada).",
                        "animacao": "Os seis olhos acendem; a Teiarca ergue as patas e tece no ar uma teia dourada gigante que cai sobre todo o lado inimigo; os fios ficam roxos e pingam veneno."},
    # lendárias novas com arte do Flow (ferramentas/cadastrar_lendarias_flow.py)
    "inverno_milenar": {"nome": "Inverno Milenar", "elemento": "neve", "poder": 95, "tipo": "chao", "dono": "araucarion",
                        "anim": "chao", "cura": 0.2, "estados": [E("enraizado", 1.0, 2, 0.0), E("lento", 1.0, 2, 0.5)],
                        "texto": "Raízes geladas prendem o alvo por 2 turnos (não troca nem foge, velocidade −50%) e o Araucarion recupera 20% do HP.",
                        "animacao": "A neve cai das araucárias das costas; raízes cobertas de gelo sobem do chão e se fecham no alvo."},
    "codigo_primordial": {"nome": "Código Primordial", "elemento": "pedra", "poder": 100, "tipo": "raio", "dono": "monolux", "anim": "varre",
        "estados": [ATORDOA(0.3)], "buffs": [DEF_MENOS(0.3)],
        "texto": "Defesa do alvo −30% por 3 turnos; 30% de chance de ele perder a próxima ação.",
        "animacao": "As runas acendem de baixo para cima e o olho dispara um feixe dourado reto."},
    "cancao_do_bosque": {"nome": "Canção do Bosque", "elemento": "floresta", "poder": 85, "tipo": "area", "dono": "cantaira", "anim": "ceu",
        "cura_time": 0.15, "estados": [E("sono", 0.6, 2)],
        "texto": "60% de chance de fazer o alvo dormir (até 2 turnos) e cura 15% do HP de todo o time.",
        "animacao": "O vento atravessa o corpo de flauta; notas verdes e folhas rodam em volta do alvo."},
    "veu_da_aurora": {"nome": "Véu da Aurora", "elemento": "neve", "poder": 100, "tipo": "area", "dono": "nortelume", "anim": "ceu",
        "estados": [CEGO(1.0, 0.4, 2)], "efeito_proprio": [{"id": "critico", "turnos": 3, "valor": 0.25}],
        "texto": "O alvo erra 40% dos golpes por 2 turnos; o Nortelume ganha +25% de chance de crítico por 3 turnos.",
        "animacao": "O véu se abre no céu em faixas verdes e roxas que descem sobre o alvo."},
    "mare_suspensa": {"nome": "Maré Suspensa", "elemento": "agua", "poder": 105, "tipo": "chuva", "dono": "luamar", "anim": "ceu",
        "cura_time": 0.15, "efeito_proprio": [{"id": "escudo", "turnos": 3, "valor": 0.2}],
        "texto": "Cura 15% do HP de todo o time e a Luamar ganha um escudo de 20% do HP por 3 turnos.",
        "animacao": "A lua brilha, o mar sobe em silêncio, para no ar e cai de uma vez."},
    "silencio_branco": {"nome": "Silêncio Branco", "elemento": "neve", "poder": 110, "tipo": "area", "dono": "neveter", "anim": "chao",
        "remove_buffs": True, "estados": [CONGELA(0.5), E("lento", 1.0, 3, 0.5)],
        "texto": "Apaga os reforços do alvo, 50% de chance de congelar e velocidade −50% por 3 turnos.",
        "animacao": "Um floco de neve gigante se desenha no chão e tudo em volta fica branco e parado."},
    "galope_da_tempestade": {"nome": "Galope da Tempestade", "elemento": "eletrico", "poder": 115, "tipo": "corpo", "dono": "cumulux", "anim": "varre",
        "rapido": True, "choque": True, "estados": [E("paralisia", 0.5, 2, 0.0)],
        "texto": "Sempre acerta e age primeiro; 50% de paralisia.",
        "animacao": "Ele atravessa a arena dentro da nuvem; os raios só caem depois que ele passou."},
    "tempestade_engolida": {"nome": "Tempestade Engolida", "elemento": "agua", "poder": 105, "tipo": "chuva", "dono": "maelvolt", "anim": "ceu",
        "estados": [E("encharcado", 1.0, 3, 0.0), E("paralisia", 0.4, 2, 0.0)],
        "texto": "Encharca o alvo por 3 turnos (+25% de dano de Neve e de choque) e 40% de paralisia.",
        "animacao": "O peito de vidro se abre e a tempestade de mil anos cai inteira sobre o alvo."},
    "polo_invertido": {"nome": "Polo Invertido", "elemento": "metal", "poder": 110, "tipo": "corpo", "dono": "lodestorm", "anim": "varre",
        "estados": [E("lento", 1.0, 3, 0.4)], "buffs": [DEF_MENOS(0.3)],
        "texto": "O ímã puxa o alvo contra o martelo: DEF −30% e velocidade −40% por 3 turnos.",
        "animacao": "Os chifres acendem, o alvo é arrastado pela arena e o martelo da cauda desce."},
    "duas_verdades": {"nome": "Duas Verdades", "elemento": "fogo", "poder": 100, "tipo": "raio", "dono": "cryember", "anim": "ceu",
        "estados": [QUEIMA(1.0, 0.07), CONGELA(0.25)],
        "texto": "Queima o alvo (7% do HP máximo por turno, 3 turnos) e 25% de chance de congelar.",
        "animacao": "A asa de fogo e a asa de gelo batem juntas; as duas rajadas se trançam até o alvo."},
    "mil_formas": {"nome": "Mil Formas", "elemento": "pantano", "poder": 95, "tipo": "corpo", "dono": "quickmire", "anim": "varre",
        "dreno": 0.35, "remove_buffs": True, "estados": [E("confusao", 0.4, 2, 0.0)],
        "texto": "Apaga os reforços do alvo, recupera 35% do dano e 40% de chance de confundir.",
        "animacao": "Ele derrete, passa por baixo do alvo e sobe de novo já com outra forma."},
    "sono_dos_reinos": {"nome": "Sono dos Reinos", "elemento": "dragao", "poder": 95, "tipo": "area", "dono": "slumbrax", "anim": "ceu",
        "cura": 0.2, "estados": [E("sono", 0.5, 2)],
        "texto": "50% de chance de fazer o alvo dormir (até 2 turnos) e o Slumbrax recupera 20% do HP.",
        "animacao": "As asas se abrem, a arena vira noite e estrelas lentas descem sobre o alvo."},
    "chama_que_guia": {"nome": "Chama que Guia", "elemento": "fantasma", "poder": 105, "tipo": "raio", "dono": "lanthrall", "anim": "chao",
        "estados": [QUEIMA(1.0, 0.07), E("medo", 0.3, 2, 0.25)],
        "texto": "Queima o alvo (7% do HP máximo por turno, 3 turnos) e 30% de chance de dar medo.",
        "animacao": "Chamas azuis acendem uma por uma no chão até o alvo, e a última sobe inteira."},
    "eco_do_silencio": {"nome": "Eco do Silêncio", "elemento": "fantasma", "poder": 100, "tipo": "area", "dono": "whisperveil", "anim": "varre",
        "remove_buffs": True, "estados": [E("confusao", 0.45, 2, 0.0)],
        "texto": "Apaga os reforços do alvo e 45% de chance de confundir.",
        "animacao": "O véu dá duas voltas no alvo e se fecha; os anéis de luz menta voltam para dentro."},
    "meio_dia_eterno": {"nome": "Meio-Dia Eterno", "elemento": "fogo", "poder": 125, "tipo": "raio", "dono": "zenitar", "anim": "ceu",
        "ignora_escudo": True, "estados": [QUEIMA(1.0, 0.08)],
        "texto": "Ignora escudo e DEF aumentada; queima o alvo (8% do HP máximo por turno, 3 turnos).",
        "animacao": "As mãos de rocha se abrem, a estrela cresce e uma coluna de sol desce sobre o alvo."},
}

PAGINA_FINAL = {"nome": "Página Final", "elemento": "neutro", "poder": 140, "faixa": "lendario", "tipo": "raio",
                "exclusivo": True, "dono": "grimorix", "recarga": 3, "anim": "ceu", "lendario": True,
                "melhor_elemento": True, "mana_gratis": True,
                "texto": "As 7 cartas giram e viram um feitiço no elemento mais forte contra o alvo; nesse turno, as cartas do time não gastam mana.",
                "animacao": "As sete cartas giram em volta do Grimórix e se fundem num feitiço da cor do elemento mais forte."}


def _normalizar(gid, g):
    """Golpe do briefing -> mecânicas da batalha."""
    r = {k: g[k] for k in ("nome", "elemento", "poder", "faixa", "tipo", "texto") if k in g}
    for k in ("classe", "recarga", "exclusivo", "dono", "animacao", "rapido", "carga", "ignora_escudo",
              "critico", "acertos", "dreno", "cura", "cura_aliado", "dreno_time", "limpa", "remove_buffs", "executor"):
        if k in g:
            r[k] = g[k]
    est = []
    for k in ("estado", "estado2"):
        if k in g:
            e = dict(g[k])
            if e["id"] == "debuff_def":  # "estado" de defesa menor = mudança de atributo que já existe
                r.setdefault("buffs", []).append(DEF_MENOS(e["valor"], e["turnos"]))
                continue
            if e["id"] in ("congelado", "atordoado"):
                e["turnos"], e["valor"] = 9, 1
            if e["id"] == "cego" and not e["valor"]:
                e["valor"] = 0.3
            est.append(e)
    if est:
        r["estados"] = est
    if "buff_proprio" in g:
        b = g["buff_proprio"]
        r["efeito_proprio"] = [{"id": b["id"], "turnos": b["turnos"], "valor": b["valor"]}]
    if "buff" in g:
        r.setdefault("buffs", []).append({"alvo": "si", "stat": "buff_def", "valor": g["buff"]["def"], "turnos": g["buff"]["turnos"]})
    if "vel_alvo" in g:
        est.append(E("lento", 1.0, 3, -g["vel_alvo"]))
        r["estados"] = est
    if "contra" in g:
        r.pop("contra", None)
    if gid == "golpe_final":
        r.pop("executor", None)
    for k, v in EXTRA.get(gid, {}).items():
        if v is False:
            r.pop(k, None)
        else:
            r[k] = v
    if g.get("faixa") == "assinatura":
        r["assinatura"] = True
        r.update(ASSIN.get(g["dono"], {}))
    return r


## Ids do catálogo antigo que o briefing substitui (mesmo id).
SUBSTITUI = {"mergulho_celeste"}


def carregar(catalogo_antigo):
    """Devolve (golpes novos, estados, colisões, dados do briefing)."""
    brief = json.load(io.open(os.path.join(BRIEF, "golpes-expansao.json"), encoding="utf-8"))
    lend = json.load(io.open(os.path.join(BRIEF, "golpes-lendarios.json"), encoding="utf-8"))["golpes"]
    novos, colisoes = {}, []
    for gid, g in brief["golpes"].items():
        if gid in catalogo_antigo and gid not in SUBSTITUI:
            colisoes.append(gid)
            continue
        novos[gid] = _normalizar(gid, g)
    for gid, g in lend.items():
        tipo, anim, mec = LENDARIO[gid]
        r = {"nome": g["nome"], "elemento": g["elemento"], "poder": g["poder"], "faixa": "lendario", "tipo": tipo,
             "exclusivo": True, "dono": g["dono"], "recarga": g["recarga"], "anim": anim, "lendario": True,
             "texto": g["texto"], "animacao": g["animacao"]}
        r.update(mec)
        novos[gid] = r
    novos["pagina_final"] = dict(PAGINA_FINAL)
    for gid, g in LENDARIOS_L5.items():
        r = {"faixa": "lendario", "exclusivo": True, "recarga": 3, "lendario": True}
        r.update(json.loads(json.dumps(g)))
        novos[gid] = r
    return novos, estados(brief), colisoes, brief


def distribuir(esp, estagio, aprende_de, novos, brief, iniciais_antigos):
    """Acrescenta os golpes novos no 'aprende' de cada espécie (nunca tira nada)."""
    por_el = {el: [] for el in ELS}
    neutros, classe = [], {"dragao": [], "lutador": [], "inseto": []}
    for gid, g in brief["golpes"].items():
        if g.get("faixa") == "assinatura":
            continue
        if g.get("classe"):
            classe[g["classe"]].append(gid)
        elif g["elemento"] == "neutro":
            neutros.append(gid)
        else:
            por_el[g["elemento"]].append(gid)
    NIVEL_FAIXA = {"basico": [5, 8], "medio": [11, 14, 17, 20, 23], "forte": [27, 33, 36]}
    NIVEL_NEUTRO = {"olhar_firme": 9, "grito_de_guerra": 19, "troca_rapida": 7, "proteger": 22}
    NIVEL_LUTADOR = [1, 7, 12, 16, 20, 24, 28, 34]
    NIVEL_INSETO = [6, 12, 18, 24]
    NIVEL_DRAGAO = {"rugido_ancestral": 12, "cauda_martelo": 15, "danca_draconica": 18, "escamas_reluzentes": 24,
                    "mergulho_celeste": 30}
    dono_assin = {g["dono"]: gid for gid, g in brief["golpes"].items() if g.get("faixa") == "assinatura"}
    vem_de = {}
    for k, e in esp.items():
        ev = e.get("evolucao")
        if ev:
            vem_de[ev["para"]] = (k, int(ev.get("nivel", 30)))
    tem_evolucao = {k for k, e in esp.items() if e.get("evolucao")} | set(vem_de)
    for k, e in esp.items():
        lista = {g: nv for nv, g in aprende_de[k]}
        els = [x for x in e["elementos"] if x not in ("neutro", "dragao")]  # o Dragão tem os golpes dele em gerar_golpes.py
        if not els and e.get("raiz"):  # Infinarch: neutro e dragão, com os golpes de Pedra de antes
            els = [e["raiz"]]
        adianta = 4 * estagio[k]
        cl = e.get("classe", "")

        def pos(gid, nv):
            if gid in novos or gid in ("mergulho_celeste",):
                lista.setdefault(gid, max(1, nv - adianta))

        if els:
            usados = {}
            for gid in por_el.get(els[0], []):
                f = brief["golpes"][gid]["faixa"]
                i = usados.get(f, 0)
                usados[f] = i + 1
                pos(gid, NIVEL_FAIXA[f][min(i, len(NIVEL_FAIXA[f]) - 1)])
        for gid in neutros:
            pos(gid, NIVEL_NEUTRO[gid])
        if cl == "dragao":
            ordem = ([els[0]] if els else []) + [x for x in ELS if x not in els[:1]]
            sopro = {g["elemento"]: gid for gid, g in brief["golpes"].items() if gid.startswith("sopro_") and g.get("classe") == "dragao"}
            for i, el in enumerate(ordem):
                if el in sopro:  # Fantasma não tem sopro próprio
                    pos(sopro[el], 10 + 3 * i)
            for gid, nv in NIVEL_DRAGAO.items():
                pos(gid, nv)
        elif cl == "lutador":
            for gid, nv in zip(classe["lutador"], NIVEL_LUTADOR):
                pos(gid, nv)
        elif cl == "inseto" and k not in tem_evolucao:
            for gid, nv in zip(classe["inseto"], NIVEL_INSETO):
                pos(gid, nv)
        if k in dono_assin:  # assinatura: aprende ao chegar na forma final (sem evolução: nível 30)
            nv = vem_de[k][1] if k in vem_de else 30
            lista.setdefault(dono_assin[k], nv)
        for gid, g in novos.items():
            if g.get("lendario") and g.get("dono") == k:
                lista[gid] = 1
                # o golpe neutro com que a lendária vinha antes continua aprendido (saves antigos)
                for antigo in iniciais_antigos.get(k, []):
                    lista.setdefault(antigo, 1)
        aprende_de[k] = sorted([[nv, g] for g, nv in lista.items()], key=lambda x: (x[0], x[1]))


# ---------------------------------------------------------------- H4: golpes em dupla

def _slug(nome):
    import unicodedata
    s = unicodedata.normalize("NFD", nome.lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return "".join(c if c.isalnum() else "_" for c in s).strip("_")


# Efeitos das 18 duplas de espécie (texto do briefing, seção 5) e tipo de animação
DUPLA_ESPECIE = {
    "Fornalha Rolante": ("carga", {"area": True, "estados": [QUEIMA()], "quebra_escudo": True}),
    "Matilha de Fogo": ("area", {"area": True, "estados": [E("medo", 1.0, 2), QUEIMA()]}),
    "Rio Encantado": ("area", {"area": True, "cura_time": 0.3, "estados": [E("encharcado", 1.0, 3)]}),
    "Iceberg Blindado": ("chuva", {"estados": [CONGELA(0.3)], "efeito_time": {"id": "escudo", "turnos": 3, "valor": 0.2}}),
    "Ilha Viva": ("chao", {"buff_time": {"stat": "buff_def", "valor": 0.4, "turnos": 3},
                           "cura_turno_time": {"valor": 0.1, "turnos": 3}}),
    "Revoada Tropical": ("sequencia", {"acertos": [8, 12], "divide_poder": True}),
    "Noite Polar": ("chuva", {"area": True, "estados": [CEGO()], "efeito_time": {"id": "foco", "turnos": 2, "valor": 0.0}}),
    "Predador do Brejo": ("corpo", {"estados": [E("enraizado", 1.0, 2), VENENO(1.0, 0.1)]}),
    "Asas da Meia-Noite": ("area", {"area": True, "estados": [E("maldicao", 1.0, 2), E("confusao", 1.0, 2)]}),
    "Formigueiro Dourado": ("chao", {"estados": [E("marcado", 1.0, 2), SANGRA()]}),
    "Corrida do Vento Branco": ("corpo", {"efeito_dupla": {"id": "primeiro", "turnos": 2, "valor": 1}}),
    "Dupla Pancada": ("corpo", {"estados": [ATORDOA(0.5)], "quebra_escudo": True}),
    "Chute Glacial Duplo": ("corpo", {"estados": [CONGELA(0.4)]}),
    "Bosque Marcial": ("chao", {"cura_time": 0.2, "estados": [E("enraizado", 1.0, 2)]}),
    "Tempestade Elétrica do Mar": ("chuva", {"area": True, "estados": [E("paralisia", 1.0, 2)],
                                             "bonus_se": {"encharcado": 2.0}, "choque": True}),
    "Festa no Céu": ("area", {"remove_buffs": True, "estados": [QUEIMA()]}),
    "Era Antiga": ("chuva", {"estados": [ATORDOA(1.0)], "cura_time": 0.2}),
    "Revoada Dracônica": ("raio", {"melhor_elemento": True}),
}
# Duplas de classe com botão (as passivas — Combo de Arena, Laço de Família, Mestre e Aprendiz — ficam no motor)
DUPLA_CLASSE = {
    "sopro_duplo": ({"nome": "Sopro Duplo", "elemento": "neutro", "poder": 70, "tipo": "raio", "melhor_elemento": True,
                     "texto": "Os dois dragões sopram juntos, cada um no melhor elemento contra o alvo (70 + 70)."},
                    ["dragao", "dragao"]),
    "montaria_de_guerra": ({"nome": "Montaria de Guerra", "elemento": "neutro", "poder": 150, "tipo": "carga",
                            "estados": [ATORDOA(0.3)], "texto": "O lutador salta das costas do dragão: poder 150 e 30% de atordoar."},
                           ["dragao", "lutador"]),
    "enxame_duplo": ({"nome": "Enxame Duplo", "elemento": "neutro", "poder": 12, "tipo": "sequencia", "acertos": [10, 14],
                      "texto": "Os dois insetos atacam juntos: 10 a 14 acertos pequenos."},
                     ["inseto", "inseto"]),
}


def duplas(brief):
    """Golpes em dupla (entram no catálogo, exclusivos) e a lista de quem faz cada um."""
    golpes, lista = {}, []
    for c in brief["combos_especie"]:
        tipo, mec = DUPLA_ESPECIE[c["nome"]]
        gid = "dupla_" + _slug(c["nome"])
        g = {"nome": c["nome"], "elemento": c["elemento"], "poder": c["poder"], "faixa": "dupla", "tipo": tipo,
             "exclusivo": True, "dupla": True, "texto": c["texto"], "animacao": c.get("animacao", "")}
        g.update(mec)
        golpes[gid] = g
        a, b = c["especies"]
        item = {"golpe": gid}
        if b.startswith("*"):
            item.update({"especie": a, "classe": b[1:]})
        else:
            item["especies"] = [a, b]
        lista.append(item)
    for gid, (g, classes) in DUPLA_CLASSE.items():
        g = dict(g, faixa="dupla", exclusivo=True, dupla=True)
        golpes["dupla_" + gid] = g
        lista.append({"golpe": "dupla_" + gid, "classes": classes})
    return golpes, lista
