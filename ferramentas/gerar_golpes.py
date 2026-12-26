"""Gera jogo/data/golpes.json: catálogo de golpes, o que cada espécie aprende e aceita.

Rode:  python ferramentas/gerar_golpes.py   (ou: misticos golpes)

Cada elemento tem 12 golpes em 12 "vagas" (3 básicos, 6 médios, 3 fortes). Cada vaga tem
uma combinação própria de MECÂNICA e TIPO DE ANIMAÇÃO, então nenhum golpe repete outro
do mesmo elemento. Os 12 golpes antigos mantêm id, nome e poder (saves continuam válidos).

Tipos de animação: projetil, raio, corpo, area, chuva, chao, sequencia, carga.
Mecânicas (lidas por scripts/core/batalha.gd):
  rapido (sempre acerta e age primeiro no turno seguinte), acertos [min, max],
  precisao (0–1), recuo (fração do dano), carga (1 turno concentrando),
  recarga (turnos de espera), dreno (fração do dano), estado {id, chance, turnos, valor},
  buff {alvo: si|inimigo, stat, valor, turnos}, critico (chance), desespero (mais forte com
  pouco HP), contra (mais forte se apanhou neste turno), ignora_escudo.
"""
import io
import json
import os

import golpes_expansao

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DADOS = os.path.join(RAIZ, "jogo", "data")

ELEMENTOS = ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"]
# estado típico de cada elemento (vaga M1)
ESTADO = {
    "fogo": {"id": "queimadura", "chance": 0.3, "turnos": 3, "valor": 0.06},
    "agua": {"id": "cego", "chance": 0.3, "turnos": 2, "valor": 0.3},
    "floresta": {"id": "veneno", "chance": 0.3, "turnos": 3, "valor": 0.06},
    "pedra": {"id": "atordoado", "chance": 0.2, "turnos": 9, "valor": 1},
    "vento": {"id": "cego", "chance": 0.3, "turnos": 2, "valor": 0.3},
    "neve": {"id": "congelado", "chance": 0.2, "turnos": 9, "valor": 1},
    "pantano": {"id": "veneno", "chance": 0.35, "turnos": 3, "valor": 0.06},
}
# elemento afim (pode aprender por Pergaminho)
AFIM = {"fogo": "pedra", "agua": "neve", "floresta": "pantano", "pedra": "fogo",
        "vento": "agua", "neve": "agua", "pantano": "floresta", "eletrico": "vento", "fantasma": "pantano", "dragao": "fogo"}

# vaga -> (faixa, tipo, poder, mecânicas, nível em que a forma inicial aprende)
VAGAS = {
    "B1": ("basico", "corpo", 35, {"rapido": True}, 1),
    "B2": ("basico", "projetil", 42, {}, 3),
    "B3": ("basico", "sequencia", 16, {"acertos": [2, 3]}, 6),
    "M1": ("medio", "raio", 56, {"estado": None}, 1),
    "M2": ("medio", "area", 62, {"buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.2, "turnos": 2}}, 9),
    "M3": ("medio", "chao", 55, {"dreno": 0.4}, 12),
    "M4": ("medio", "corpo", 54, {"buff": {"alvo": "si", "stat": "buff_atk", "valor": 0.25, "turnos": 2}}, 15),
    "M5": ("medio", "chuva", 60, {"critico": 0.35}, 18),
    "M6": ("medio", "projetil", 52, {}, 21),  # desespero ou contra, alternando por elemento
    "F1": ("forte", "corpo", 100, {"recuo": 0.25}, 24),
    "F2": ("forte", "carga", 110, {"carga": True}, 28),
    "F3": ("forte", "raio", 92, {"recarga": 2, "ignora_escudo": True, "precisao": 0.85}, 32),
}

NOMES = {
    "fogo": {"B1": ("faisca_ligeira", "Faísca Ligeira"), "B2": ("brasa_arremessada", "Brasa Arremessada"),
             "B3": ("rajada_centelhas", "Rajada de Centelhas"), "M1": ("chama_viva", "Chama Viva"),
             "M2": ("redemoinho_brasa", "Redemoinho de Brasa"), "M3": ("fornalha_sedenta", "Fornalha Sedenta"),
             "M4": ("garra_incandescente", "Garra Incandescente"), "M5": ("chuva_cinzas", "Chuva de Cinzas"),
             "M6": ("furia_fogueira", "Fúria da Fogueira"), "F1": ("cometa_rubro", "Cometa Rubro"),
             "F2": ("coracao_magma", "Coração de Magma"), "F3": ("lanca_solar", "Lança Solar")},
    "agua": {"B1": ("gota_veloz", "Gota Veloz"), "B2": ("bolha_saltitante", "Bolha Saltitante"),
             "B3": ("respingos_serie", "Respingos em Série"), "M1": ("jato_marinho", "Jato Marinho"),
             "M2": ("mare_rasteira", "Maré Rasteira"), "M3": ("fonte_sedenta", "Fonte Sedenta"),
             "M4": ("escama_cortante", "Escama Cortante"), "M5": ("chuva_perolas", "Chuva de Pérolas"),
             "M6": ("ressaca", "Ressaca"), "F1": ("martelo_onda", "Martelo de Onda"),
             "F2": ("tromba_dagua", "Tromba d'Água"), "F3": ("abismo_pressurizado", "Abismo Pressurizado")},
    "floresta": {"B1": ("folha_ligeira", "Folha Ligeira"), "B2": ("semente_bala", "Semente-Bala"),
                 "B3": ("espinhos_leque", "Espinhos em Leque"), "M1": ("feixe_esporos", "Feixe de Esporos"),
                 "M2": ("tapete_urtigas", "Tapete de Urtigas"), "M3": ("raiz_sugadora", "Raiz Sugadora"),
                 "M4": ("chicote_raiz", "Chicote de Raiz"), "M5": ("chuva_petalas", "Chuva de Pétalas"),
                 "M6": ("seiva_teimosa", "Seiva Teimosa"), "F1": ("tronco_desabado", "Tronco Desabado"),
                 "F2": ("florescer_solar", "Florescer Solar"), "F3": ("lanca_cerne", "Lança de Cerne")},
    "pedra": {"B1": ("seixo_rapido", "Seixo Rápido"), "B2": ("pedra_lancada", "Pedra Lançada"),
              "B3": ("saraivada_cascalho", "Saraivada de Cascalho"), "M1": ("feixe_quartzo", "Feixe de Quartzo"),
              "M2": ("tremor_raso", "Tremor Raso"), "M3": ("geodo_faminto", "Geodo Faminto"),
              "M4": ("punho_granito", "Punho de Granito"), "M5": ("avalanche", "Avalanche"),
              "M6": ("estilhaco_revidante", "Estilhaço Revidante"), "F1": ("ariete_rocha", "Aríete de Rocha"),
              "F2": ("nucleo_montanha", "Núcleo da Montanha"), "F3": ("coluna_obsidiana", "Coluna de Obsidiana")},
    "vento": {"B1": ("brisa_cortante", "Brisa Cortante"), "B2": ("bala_ar", "Bala de Ar"),
              "B3": ("lufadas_gemeas", "Lufadas Gêmeas"), "M1": ("corrente_ofuscante", "Corrente Ofuscante"),
              "M2": ("vortice_rasteiro", "Vórtice Rasteiro"), "M3": ("sopro_ladrao", "Sopro Ladrão"),
              "M4": ("asa_afiada", "Asa Afiada"), "M5": ("lamina_vento", "Lâmina de Vento"),
              "M6": ("rodamoinho_teimoso", "Rodamoinho Teimoso"), "F1": ("mergulho_celeste", "Mergulho Celeste"),
              "F2": ("tufao_acumulado", "Tufão Acumulado"), "F3": ("corte_horizonte", "Corte do Horizonte")},
    "neve": {"B1": ("floco_veloz", "Floco Veloz"), "B2": ("bola_neve", "Bola de Neve"),
             "B3": ("granizo_duplo", "Granizo Duplo"), "M1": ("sopro_gelido", "Sopro Gélido"),
             "M2": ("geada_rasteira", "Geada Rasteira"), "M3": ("cristal_sedento", "Cristal Sedento"),
             "M4": ("presas_gelo", "Presas de Gelo"), "M5": ("nevasca_afiada", "Nevasca Afiada"),
             "M6": ("gelo_revidante", "Gelo Revidante"), "F1": ("iceberg_desabado", "Iceberg Desabado"),
             "F2": ("zero_absoluto", "Zero Absoluto"), "F3": ("lanca_boreal", "Lança Boreal")},
    "pantano": {"B1": ("lodo_ligeiro", "Lodo Ligeiro"), "B2": ("bolota_lama", "Bolota de Lama"),
                "B3": ("bolhas_acidas", "Bolhas Ácidas"), "M1": ("lama_toxica", "Lama Tóxica"),
                "M2": ("atoleiro", "Atoleiro"), "M3": ("sanguessuga", "Sanguessuga"),
                "M4": ("mandibula_brejo", "Mandíbula do Brejo"), "M5": ("chuva_acida", "Chuva Ácida"),
                "M6": ("raiva_charco", "Raiva do Charco"), "F1": ("desabamento_mangue", "Desabamento do Mangue"),
                "F2": ("miasma_concentrado", "Miasma Concentrado"), "F3": ("lanca_turfa", "Lança de Turfa")},
}
# poder dos golpes que já existiam (não muda)
PODER_ANTIGO = {"chama_viva": 55, "redemoinho_brasa": 62, "jato_marinho": 55, "chicote_raiz": 55,
                "avalanche": 58, "lamina_vento": 60, "sopro_gelido": 55, "lama_toxica": 55}

NEUTROS = {
    "investida": ("Investida", "basico", "corpo", 40, {}, 1),
    "esmagar": ("Esmagar", "basico", "corpo", 40, {"estado": {"id": "atordoado", "chance": 0.1, "turnos": 9, "valor": 1}}, 1),
    "rasante": ("Rasante", "basico", "projetil", 42, {"rapido": True}, 1),
    "mordida": ("Mordida", "basico", "corpo", 42, {"critico": 0.25}, 1),
    "golpe_duplo": ("Golpe Duplo", "medio", "sequencia", 28, {"acertos": [2, 2]}, 10),
    "rugido_arcano": ("Rugido Arcano", "medio", "area", 50, {"buff": {"alvo": "inimigo", "stat": "debuff_atk", "valor": 0.2, "turnos": 2}}, 13),
    "contragolpe": ("Contragolpe", "medio", "corpo", 55, {"contra": True}, 16),
    "impeto_final": ("Ímpeto Final", "medio", "projetil", 50, {"desespero": True}, 20),
    "colisao_total": ("Colisão Total", "forte", "corpo", 95, {"recuo": 0.3}, 26),
    "explosao_arcana": ("Explosão Arcana", "forte", "carga", 105, {"carga": True}, 30),
}

# Fase L3: tipo Metal (sem reino nem escola). 6 golpes próprios em vez das 12 vagas:
# 2 fracos, 2 médios, 1 forte e 1 de apoio. Nível em que a 1ª forma aprende.
METAL = {
    "rebite": ("Rebite", "basico", "corpo", 38, {"rapido": True}, 1),
    "engrenagem_giratoria": ("Engrenagem Giratória", "basico", "projetil", 44, {"critico": 0.2}, 5),
    "laser_runa": ("Laser de Runa", "medio", "raio", 58, {"estado": {"id": "atordoado", "chance": 0.15, "turnos": 9, "valor": 1}}, 11),
    "martelo_vapor": ("Martelo de Vapor", "medio", "corpo", 62, {"buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.2, "turnos": 2}}, 16),
    "blindagem": ("Blindagem", "medio", "buff", 0, {"buffs": [{"alvo": "si", "stat": "buff_def", "valor": 0.5, "turnos": 3}]}, 19),
    "sobrecarga": ("Sobrecarga", "forte", "corpo", 105, {"recuo": 0.3}, 27),
    # F20 (26/12): mais 4, para autômato não repetir sempre os mesmos
    "chuva_de_parafusos": ("Chuva de Parafusos", "basico", "sequencia", 17, {"acertos": [2, 3]}, 8),
    "ima_vivo": ("Ímã Vivo", "medio", "chao", 55, {"estados": [{"id": "enraizado", "chance": 0.35, "turnos": 2, "valor": 0.0}]}, 14),
    "solda_de_runa": ("Solda de Runa", "medio", "raio", 54, {"estados": [{"id": "queimadura", "chance": 0.3, "turnos": 3, "valor": 0.06}], "quebra_escudo": True}, 22),
    "prensa_runica": ("Prensa Rúnica", "forte", "carga", 112, {"carga": True}, 33),
}
TEXTO_METAL = {"blindagem": "Placas de runa cobrem o corpo: DEF +50% por 3 turnos.",
               "sobrecarga": "Solta toda a energia de uma vez; recuo: você perde 30% do dano.",
               "ima_vivo": "35% de chance de prender o alvo por 2 turnos: não troca nem esquiva.",
               "solda_de_runa": "Quebra o escudo do alvo; 30% de chance de queimar."}

# Lote 2 (dono, 15/12): tipo Elétrico. Forte contra Água, Pântano, Floresta e Metal; fraco contra Fogo, Neve e Pedra.
# (id: nome, faixa, tipo de animação, poder, mecânica, nível em que aprende, texto)
ELETRICO = {
    "faisca_rapida": ("Faísca Rápida", "basico", "corpo", 38, {"rapido": True, "choque": True}, 1,
                      "Rápido: nunca erra e você age primeiro no turno seguinte."),
    "choque_estatico": ("Choque Estático", "basico", "projetil", 45,
                        {"estados": [{"id": "paralisia", "chance": 0.2, "turnos": 2, "valor": 0.0}], "choque": True}, 5,
                        "20% de paralisia."),
    "arco_voltaico": ("Arco Voltaico", "medio", "raio", 60,
                      {"estados": [{"id": "paralisia", "chance": 0.3, "turnos": 2, "valor": 0.0}], "choque": True}, 11,
                      "30% de paralisia."),
    "carregar_bateria": ("Carregar Bateria", "medio", "buff", 0,
                         {"buffs": [{"alvo": "si", "stat": "buff_atk", "valor": 0.4, "turnos": 3}],
                          "efeito_proprio": [{"id": "carga_eletrica", "turnos": 2, "valor": 0.0}]}, 15,
                         "Acumula carga: seu ATK +40% por 3 turnos."),
    "corrente_em_cadeia": ("Corrente em Cadeia", "medio", "sequencia", 26, {"acertos": [2, 4], "choque": True}, 19,
                           "Salta de um alvo para outro: acerta 2 a 4 vezes."),
    "trovao_rachado": ("Trovão Rachado", "forte", "chuva", 100,
                       {"estados": [{"id": "paralisia", "chance": 0.2, "turnos": 2, "valor": 0.0}],
                        "bonus_se": {"encharcado": 1.5}, "precisao": 0.85, "choque": True}, 27,
                       "Dano +50% em alvo Encharcado; 20% de paralisia; precisão 85%."),
    # F20 (26/12)
    "fio_desencapado": ("Fio Desencapado", "basico", "sequencia", 17, {"acertos": [2, 3], "choque": True}, 8, "Acerta 2 a 3 vezes."),
    "rouba_carga": ("Rouba-Carga", "medio", "raio", 53, {"dreno": 0.4, "choque": True}, 14, "Recupera 40% do dano causado."),
    "nuvem_carregada": ("Nuvem Carregada", "medio", "area", 60,
                        {"buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.2, "turnos": 2}, "choque": True}, 22, "−20% DEF do alvo por 2 turnos."),
    "descarga_total": ("Descarga Total", "forte", "corpo", 103, {"recuo": 0.25, "choque": True}, 33, "Recuo: você perde 25% do dano."),
}
# golpes exclusivos do trio de felinos errantes (fichas em docs/arte/especies-lote2.json)
FELINOS = {
    "garra_relampago": {"nome": "Garra do Relâmpago", "elemento": "eletrico", "poder": 80, "faixa": "assinatura",
                        "tipo": "corpo", "rapido": True, "choque": True, "exclusivo": True, "dono": "tigrovolt",
                        "estados": [{"id": "paralisia", "chance": 0.3, "turnos": 2, "valor": 0.0}],
                        "texto": "Sempre age primeiro; 30% de paralisia."},
    "rugido_solar": {"nome": "Rugido Solar", "elemento": "fogo", "poder": 75, "faixa": "assinatura", "tipo": "area",
                     "area": True, "exclusivo": True, "dono": "solionte", "recarga": 2,
                     "buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.25, "turnos": 2},
                     "texto": "Atinge todos os inimigos e baixa a DEF deles em 25% por 2 turnos."},
    "bote_da_nevoa": {"nome": "Bote da Névoa", "elemento": "pantano", "poder": 110, "faixa": "assinatura",
                      "tipo": "carga", "carga": 1, "exclusivo": True, "dono": "nevoanter",
                      "efeito_proprio": [{"id": "invisivel", "turnos": 1, "valor": 1.0}],
                      "estados": [{"id": "veneno", "chance": 0.5, "turnos": 3, "valor": 0.06}],
                      "texto": "Some na névoa por 1 turno (não pode ser atingida) e volta com um bote; 50% de veneno."},
}

# 24/12 (dono): tipo Fantasma, um dos mais fortes. Atravessa Água, Floresta, Vento e Metal; só a luz (Fogo e Elétrico) o vence,
# e golpe de Pedra passa por dentro dele (metade do dano).
FANTASMA = {
    "toque_frio": ("Toque Frio", "basico", "corpo", 40, {"rapido": True}, 1,
                   "Rápido: nunca erra e você age primeiro no turno seguinte."),
    "fogo_fatuo": ("Fogo-Fátuo", "basico", "projetil", 46,
                   {"estados": [{"id": "queimadura", "chance": 0.2, "turnos": 3, "valor": 0.06}]}, 5, "20% de chance de queimar."),
    "assombro": ("Assombro", "medio", "raio", 62,
                 {"estados": [{"id": "medo", "chance": 0.35, "turnos": 2, "valor": 0.25}]}, 11,
                 "35% de medo: ATK −25% e o alvo não usa golpes de carga."),
    "corpo_de_nevoa": ("Corpo de Névoa", "medio", "buff", 0,
                       {"buffs": [{"alvo": "si", "stat": "buff_def", "valor": 0.35, "turnos": 3}],
                        "efeito_proprio": [{"id": "reflexo", "turnos": 2, "valor": 0.3}]}, 15,
                       "Vira névoa: DEF +35% por 3 turnos e devolve 30% do dano por 2 turnos."),
    "sede_de_vida": ("Sede de Vida", "medio", "area", 58, {"dreno": 0.45}, 19, "Recupera 45% do dano."),
    "lamento_final": ("Lamento Final", "forte", "raio", 104,
                      {"estados": [{"id": "maldicao", "chance": 0.4, "turnos": 2, "valor": 0.0}], "ignora_escudo": True, "precisao": 0.9}, 27,
                      "Ignora escudo e DEF aumentada; 40% de maldição (curas viram dano); precisão 90%."),
}
# 24/12 (dono): tipo Dragão. Só vence Dragão, mas quase ninguém o resiste (só Metal): golpe confiável contra tudo.
DRAGAO = {
    "garra_ancestral": ("Garra Ancestral", "basico", "corpo", 40, {"rapido": True}, 4,
                        "Rápido: nunca erra e você age primeiro no turno seguinte."),
    "chuva_de_escamas": ("Chuva de Escamas", "basico", "sequencia", 18, {"acertos": [2, 3]}, 9, "Acerta 2 a 3 vezes."),
    "bramido_que_racha": ("Bramido que Racha", "medio", "area", 60,
                          {"buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.2, "turnos": 2}}, 14, "−20% DEF do alvo por 2 turnos."),
    "sangue_antigo": ("Sangue Antigo", "medio", "buff", 0,
                      {"buffs": [{"alvo": "si", "stat": "buff_atk", "valor": 0.25, "turnos": 3},
                                 {"alvo": "si", "stat": "buff_def", "valor": 0.2, "turnos": 3}]}, 18, "ATK +25% e DEF +20% por 3 turnos."),
    "mergulho_do_ceu_velho": ("Mergulho do Céu Velho", "medio", "corpo", 66, {"critico": 0.3}, 23, "30% de crítico."),
    "chama_primordial": ("Chama Primordial", "forte", "raio", 104,
                         {"estados": [{"id": "medo", "chance": 0.35, "turnos": 2, "valor": 0.25}], "ignora_escudo": True, "precisao": 0.9}, 30,
                         "Ignora escudo e DEF aumentada; 35% de medo; precisão 90%."),
    # F20 (26/12)
    "mordida_da_linhagem": ("Mordida da Linhagem", "basico", "corpo", 42,
                            {"estados": [{"id": "sangramento", "chance": 0.25, "turnos": 3, "valor": 0.05}]}, 6, "25% de sangramento."),
    "vento_de_asa_velha": ("Vento de Asa Velha", "medio", "area", 55,
                           {"estados": [{"id": "lento", "chance": 0.5, "turnos": 2, "valor": 0.3}]}, 12, "50% de deixar o alvo lento."),
    "couraca_dos_avos": ("Couraça dos Avós", "medio", "buff", 0,
                         {"buffs": [{"alvo": "si", "stat": "buff_def", "valor": 0.3, "turnos": 3}],
                          "efeito_proprio": [{"id": "reflexo", "turnos": 3, "valor": 0.3}]}, 20, "DEF +30% e devolve 30% do dano por 3 turnos."),
    "olho_de_fenda": ("Olho de Fenda", "medio", "raio", 52,
                      {"estados": [{"id": "marcado", "chance": 0.5, "turnos": 2, "valor": 0.0}]}, 26, "50% de marcar: o alvo recebe +25% de dano."),
    "chuva_do_primeiro_ceu": ("Chuva do Primeiro Céu", "forte", "chuva", 95, {"critico": 0.25, "recarga": 2}, 34, "25% de crítico; descansa 2 turnos."),
    "ultimo_rugido": ("Último Rugido", "forte", "carga", 110,
                      {"carga": True, "estados": [{"id": "medo", "chance": 0.4, "turnos": 2, "valor": 0.25}]}, 38, "Concentra por 1 turno e solta; 40% de medo."),
}
# golpe próprio da forma final de cada família fantasma
ASSOMBROS = {
    "cova_aberta": {"nome": "Cova Aberta", "elemento": "fantasma", "poder": 88, "faixa": "assinatura", "tipo": "chao",
                    "exclusivo": True, "dono": "marrowyrm", "recarga": 2,
                    "estados": [{"id": "enraizado", "chance": 1.0, "turnos": 2, "valor": 0.0}],
                    "buff": {"alvo": "inimigo", "stat": "debuff_def", "valor": 0.2, "turnos": 2},
                    "texto": "Mãos de osso seguram o alvo por 2 turnos (não troca nem foge) e a DEF dele cai 20%."},
    "abraco_do_fundo": {"nome": "Abraço do Fundo", "elemento": "fantasma", "poder": 84, "faixa": "assinatura", "tipo": "corpo",
                        "exclusivo": True, "dono": "tarror", "recarga": 2, "dreno": 0.4,
                        "estados": [{"id": "lento", "chance": 1.0, "turnos": 3, "valor": 0.4}],
                        "texto": "Recupera 40% do dano; velocidade do alvo −40% por 3 turnos."},
    "vigilia_das_velas": {"nome": "Vigília das Velas", "elemento": "fantasma", "poder": 86, "faixa": "assinatura", "tipo": "chuva",
                          "exclusivo": True, "dono": "candlemourn", "recarga": 2,
                          "estados": [{"id": "queimadura", "chance": 1.0, "turnos": 3, "valor": 0.07}, {"id": "medo", "chance": 0.3, "turnos": 2, "valor": 0.25}],
                          "texto": "Queima o alvo (7% do HP máximo por turno, 3 turnos); 30% de medo."},
}

NOME_ESTADO = {"queimadura": "queimar", "cego": "cegar", "veneno": "envenenar", "atordoado": "atordoar", "congelado": "congelar"}
NOME_STAT = {"debuff_def": "DEF do alvo", "debuff_atk": "ATK do alvo", "buff_atk": "seu ATK", "buff_def": "sua DEF"}
NOME_TIPO = {"projetil": "projétil", "raio": "raio contínuo", "corpo": "corpo a corpo", "area": "área no chão",
             "chuva": "chuva do céu", "chao": "irrompe do chão", "sequencia": "sequência de golpes", "carga": "carga"}


def texto(g):
    p = []
    if g.get("acertos"):
        a = g["acertos"]
        p.append("acerta %s vezes" % (a[0] if a[0] == a[1] else "%d a %d" % tuple(a)))
    if g.get("rapido"):
        p.append("rápido: nunca erra e você age primeiro no turno seguinte")
    if g.get("estado"):
        e = g["estado"]
        p.append("%d%% de chance de %s" % (round(e["chance"] * 100), NOME_ESTADO[e["id"]]))
    if g.get("buff"):
        b = g["buff"]
        sinal = "−" if b["stat"].startswith("debuff") else "+"
        p.append("%s%d%% %s por %d turnos" % (sinal, round(b["valor"] * 100), NOME_STAT[b["stat"]], b["turnos"]))
    if g.get("dreno"):
        p.append("recupera %d%% do dano" % round(g["dreno"] * 100))
    if g.get("critico"):
        p.append("%d%% de crítico" % round(g["critico"] * 100))
    if g.get("desespero"):
        p.append("mais forte quanto menos HP você tiver")
    if g.get("contra"):
        p.append("+60% se você apanhou neste turno")
    if g.get("recuo"):
        p.append("recuo: você perde %d%% do dano" % round(g["recuo"] * 100))
    if g.get("carga"):
        p.append("concentra 1 turno e solta no seguinte")
    if g.get("recarga"):
        p.append("só a cada %d turnos" % g["recarga"])
    if g.get("ignora_escudo"):
        p.append("ignora escudo e DEF aumentada")
    if g.get("precisao", 1.0) < 1.0:
        p.append("precisão %d%%" % round(g["precisao"] * 100))
    t = "; ".join(p) + "."
    return (t[0].upper() + t[1:]) if p else "Golpe confiável."


def main():
    golpes = {}
    vaga_de = {}
    for i, el in enumerate(ELEMENTOS):
        for vaga, (faixa, tipo, poder, mec, _nv) in VAGAS.items():
            gid, nome = NOMES[el][vaga]
            g = {"nome": nome, "elemento": el, "poder": PODER_ANTIGO.get(gid, poder), "faixa": faixa, "tipo": tipo}
            m = json.loads(json.dumps(mec))
            if "estado" in m:
                m["estado"] = dict(ESTADO[el])
            if vaga == "M6":
                m["desespero" if i % 2 == 0 else "contra"] = True
            g.update(m)
            g["texto"] = texto(g)
            golpes[gid] = g
            vaga_de[gid] = (el, vaga)
    for gid, (nome, faixa, tipo, poder, mec, _nv) in METAL.items():
        g = {"nome": nome, "elemento": "metal", "poder": poder, "faixa": faixa, "tipo": tipo}
        g.update(json.loads(json.dumps(mec)))
        g["texto"] = TEXTO_METAL.get(gid) or texto(g)
        golpes[gid] = g
    for gid, (nome, faixa, tipo, poder, mec, _nv, txt) in ELETRICO.items():
        g = {"nome": nome, "elemento": "eletrico", "poder": poder, "faixa": faixa, "tipo": tipo}
        g.update(json.loads(json.dumps(mec)))
        g["texto"] = txt
        golpes[gid] = g
    for gid, (nome, faixa, tipo, poder, mec, _nv, txt) in FANTASMA.items():
        g = {"nome": nome, "elemento": "fantasma", "poder": poder, "faixa": faixa, "tipo": tipo}
        g.update(json.loads(json.dumps(mec)))
        g["texto"] = txt
        golpes[gid] = g
    for gid, (nome, faixa, tipo, poder, mec, _nv, txt) in DRAGAO.items():
        g = {"nome": nome, "elemento": "dragao", "poder": poder, "faixa": faixa, "tipo": tipo}
        g.update(json.loads(json.dumps(mec)))
        g["texto"] = txt
        golpes[gid] = g
    for gid, g in list(FELINOS.items()) + list(ASSOMBROS.items()):
        golpes[gid] = json.loads(json.dumps(g))
    for gid, (nome, faixa, tipo, poder, mec, _nv) in NEUTROS.items():
        g = {"nome": nome, "elemento": "neutro", "poder": poder, "faixa": faixa, "tipo": tipo}
        g.update(mec)
        g["texto"] = texto(g)
        golpes[gid] = g

    esp = json.load(io.open(os.path.join(DADOS, "especies.json"), encoding="utf-8"))["especies"]
    # estágio de evolução (0 = forma inicial): as formas evoluídas aprendem antes
    estagio = {k: 0 for k in esp}
    for _ in range(3):
        for k, e in esp.items():
            ev = e.get("evolucao")
            if ev and ev.get("para") in estagio:
                estagio[ev["para"]] = max(estagio[ev["para"]], estagio[k] + 1)
    aprende, aceita = {}, {}
    for k, e in esp.items():
        # o neutro não tem as 12 vagas: os golpes vêm dos elementos de verdade da espécie
        # "raiz" é o 2º elemento de antes do tipo Dragão: os golpes dele continuam (marcar_dragoes.py)
        els = [x for x in e["elementos"] if x not in ("neutro", "dragao")] + ([e["raiz"]] if e.get("raiz") else [])
        adianta = 4 * estagio[k]
        lista = {g: 1 for g in e["golpes"]}
        if els and els[0] == "metal":  # autômatos: os golpes de Metal
            for gid, (*_r, nv) in METAL.items():
                lista.setdefault(gid, max(1, nv - adianta))
        elif els and els[0] == "eletrico":  # Elétrico: os golpes do tipo
            for gid, (*_r, nv, _t) in ELETRICO.items():
                lista.setdefault(gid, max(1, nv - adianta))
        elif els and els[0] == "fantasma":
            for gid, (*_r, nv, _t) in FANTASMA.items():
                lista.setdefault(gid, max(1, nv - adianta))
        elif els:
            for vaga, (_f, _t, _p, _m, nv) in VAGAS.items():
                gid = NOMES[els[0]][vaga][0]
                lista.setdefault(gid, max(1, nv - adianta))
        else:  # só neutro (Heptárion): o golpe da casa de cada um dos 7 elementos, um a cada 4 níveis
            for i, el in enumerate(ELEMENTOS):
                lista.setdefault(NOMES[el]["M1"][0], 4 + 4 * i)
            for gid in ("rugido_arcano", "impeto_final", "explosao_arcana"):
                lista.setdefault(gid, NEUTROS[gid][5])
        if len(els) > 1 and els[1] in NOMES:  # segundo elemento: alguns golpes, mais tarde
            for vaga, extra in (("B2", 4), ("M1", 8), ("M3", 10), ("M5", 12), ("F1", 10)):
                gid = NOMES[els[1]][vaga][0]
                lista.setdefault(gid, max(1, VAGAS[vaga][4] + extra - adianta))
        if len(els) > 1 and els[1] == "eletrico":  # Elétrico como 2º elemento
            for gid, extra in (("choque_estatico", 4), ("arco_voltaico", 8), ("trovao_rachado", 10), ("rouba_carga", 9)):
                lista.setdefault(gid, max(1, ELETRICO[gid][5] + extra - adianta))
        if len(els) > 1 and els[1] == "metal":
            for gid, extra in (("engrenagem_giratoria", 4), ("laser_runa", 8), ("solda_de_runa", 8)):
                lista.setdefault(gid, max(1, METAL[gid][5] + extra - adianta))
        if "dragao" in e["elementos"]:
            for gid, (*_r, nv, _t) in DRAGAO.items():
                lista.setdefault(gid, max(1, nv - adianta))
        for gid in ("golpe_duplo", "contragolpe", "colisao_total"):
            lista.setdefault(gid, max(1, NEUTROS[gid][5] - adianta))
        aprende[k] = sorted([[nv, g] for g, nv in lista.items()], key=lambda x: (x[0], x[1]))
        if e.get("classe") == "dragao" or not els:
            # dragões (e o Heptárion) aprendem golpes de qualquer elemento por Pergaminho
            ac = list(dict.fromkeys([x for x in e["elementos"] if x != "neutro"] + els + ["neutro"] + ELEMENTOS))
        else:
            ac = list(dict.fromkeys(els + (["dragao"] if "dragao" in e["elementos"] else []) + ["neutro", AFIM.get(els[0], "pedra")]))
        aceita[k] = ac

    # Fase H (H3): golpes gerais, de classe, assinaturas e das lendárias (só acrescenta)
    novos, estados, colisoes, brief = golpes_expansao.carregar(golpes)
    for gid, g in novos.items():
        golpes[gid] = g
    import cadastrar_especies as cad  # golpes iniciais de antes da H3 (as lendárias trocaram o neutro pelo exclusivo)
    fichas = {}
    for arq in cad.FICHAS:
        fichas.update(json.load(io.open(arq, encoding="utf-8"))["especies"])
    iniciais = {k: cad.golpes_iniciais(f) for k, f in fichas.items()}
    golpes_expansao.distribuir(esp, estagio, aprende, novos, brief, iniciais)
    # H4: golpes em dupla (espécie e classe) — só entram pelo botão de dupla da batalha estratégica
    g_duplas, duplas = golpes_expansao.duplas(brief)
    golpes.update(g_duplas)

    saida = {
        "_comentario": "GERADO por ferramentas/gerar_golpes.py — edite o gerador, não este arquivo.",
        "tipos": NOME_TIPO,
        "estados": estados,
        "duplas": duplas,
        "golpes": golpes,
        "aprende": aprende,
        "aceita": aceita,
    }
    io.open(os.path.join(DADOS, "golpes.json"), "w", encoding="utf-8", newline="\n").write(
        json.dumps(saida, ensure_ascii=False, indent=1) + "\n")
    faixas = {}
    for g in golpes.values():
        faixas[g["faixa"]] = faixas.get(g["faixa"], 0) + 1
    print("ok: %d golpes %s, %d espécies" % (len(golpes), faixas, len(aprende)))
    if colisoes:
        print("ids da expansão que já existiam (mantidos como estavam): " + ", ".join(colisoes))


if __name__ == "__main__":
    main()
