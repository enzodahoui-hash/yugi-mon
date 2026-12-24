#!/usr/bin/env python3
"""Mural da Oficina: árvore de desbloqueios (picaretas, ferramentas, captura, casa, móveis, ofícios).

Pedido do dono (15/12), com referência de um mural de contatos: um quadro escuro com linhas finas, a Ferreira
no centro e 6 ramos com cartões, cada nó um ícone quadrado com preço em Aço Negro.
O segundo número da tabela é a Essência Mística que o nó custava até 24/12 (o dono tirou): vira `devolve`, usado só para
devolver a de quem já tinha pago.

Gera:
  docs/briefings/oficina-desbloqueios.json   dados dos nós
  jogo/data/oficina.json                     os mesmos dados, lidos pelo jogo (oficina.gd)
  docs/arte/oficina-mural.html               prévia visual do mural + pedidos de arte dos ícones
  jogo/arte/itens/picareta_<raridade>.png    5 picaretas provisórias (o Flow pode substituir)
Rodar: python ferramentas/gerar_oficina.py
"""
import base64
import io
import json
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_mina_arte as gm  # noqa: E402
import gerar_interiores_doc as gi  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITENS = os.path.join(RAIZ, "jogo", "arte", "itens")

# raridade do nó = cor da borda (a mesma escala das pedras de Aço Negro)
COR = {"comum": "#b9bccb", "verde": "#4fc27a", "azul": "#4f8cf0", "vermelha": "#e5505c", "amarela": "#f2c13a"}

# Preços em Aço (pedido do dono, 23/12): a pedra amarela rende perto de 20 mil por hora, e uma noite de Vigília, 160 mil.
# Nível 10 = até uma hora de mina; nível 20 = de 5 a 6 horas; nível 35 = quase três noites; nível 50 = de 10 a 11 noites.
# Aço sozinho não basta (segundo pedido do mesmo dia): do verde em diante o nó também pede PROVAS, feitos no jogo.
# (id, nome, raridade, pais, aço, essência, nível do mago, efeito, ícone)
RAMOS = [
    ("picaretas", "Picaretas", "esq", [
        ("picareta_comum", "Picareta Comum", "comum", [], 0, 0, 1, "Batida de 7,0 s. Já vem com o mago.", "picareta_comum"),
        ("cabo_freixo", "Cabo de Freixo", "comum", ["picareta_comum"], 3000, 80, 5, "Batida −0,1 s.", "cabo_freixo"),
        ("picareta_verde", "Picareta Verde", "verde", ["cabo_freixo"], 15000, 300, 10, "Batida 6,6 s e +5% de Aço por batida.", "picareta_verde"),
        ("lamina_temperada", "Lâmina Temperada", "verde", ["picareta_verde"], 35000, 500, 15, "+3% de Aço por batida.", "lamina_temperada"),
        ("picareta_azul", "Picareta Azul", "azul", ["lamina_temperada"], 110000, 1000, 20, "Batida 6,2 s e +10% de Aço por batida.", "picareta_azul"),
        ("gema_foco", "Gema de Foco", "azul", ["picareta_azul"], 210000, 1800, 28, "+20% na chance dos itens que caem da pedra.", "gema_foco"),
        ("picareta_vermelha", "Picareta Vermelha", "vermelha", ["gema_foco"], 450000, 3000, 35, "Batida 5,7 s e +18% de Aço por batida.", "picareta_vermelha"),
        ("empunhadura_runica", "Empunhadura Rúnica", "vermelha", ["picareta_vermelha"], 720000, 5500, 42, "Batida −0,2 s.", "empunhadura_runica"),
        ("picareta_amarela", "Picareta Lendária", "amarela", ["empunhadura_runica"], 1800000, 9000, 50,
         "Batida 5,2 s, +30% de Aço e o Golpe Lendário: a cada 25 batidas, uma vale ×5 com faíscas douradas.", "picareta_amarela"),
    ]),
    ("ferramentas", "Ferramentas", "esq", [
        ("lanterna_mineiro", "Lanterna de Mineiro", "comum", [], 10000, 200, 8, "A luz em volta do mago alcança 25% mais longe na mina e no covil.", "lanterna_mineiro"),
        ("botas_trilha", "Botas de Trilha", "verde", [], 20000, 300, 12, "Anda 5% mais rápido no mapa.", "botas_trilha"),
        ("bussola_veios", "Bússola de Veios", "azul", ["lanterna_mineiro"], 100000, 800, 22, "O minimapa mostra todas as pedras de Aço, na cor de cada uma, até onde você ainda não andou. E passa a funcionar dentro da mina.", "bussola_veios"),
        ("botas_vento", "Botas do Vento", "azul", ["botas_trilha"], 210000, 1200, 30, "Anda 10% mais rápido (substitui as de Trilha).", "botas_vento"),
        ("lanterna_cristal", "Lanterna de Cristal", "vermelha", ["bussola_veios"], 560000, 2500, 45,
         "Mostra em cima de cada pedra a raridade, as batidas que restam e em quanto tempo ela volta. A luz alcança 50% mais longe (substitui a de Mineiro).", "lanterna_cristal"),
    ]),
    ("captura", "Captura", "esq", [
        ("sacola_selos", "Sacola de Selos", "comum", [], 12000, 250, 10, "Selos de Cobre custam 10% menos.", "sacola_selos"),
        ("bolsa_criaturas_1", "Bolsa Reforçada", "comum", [], 15000, 0, 10, "+50 lugares na Bolsa de Criaturas.", "mochila_couro"),
        ("bolsa_criaturas_2", "Bolsa de Domador", "azul", ["bolsa_criaturas_1"], 120000, 0, 26, "+100 lugares na Bolsa de Criaturas.", "mochila_reforcada"),
        ("bolsa_criaturas_3", "Bolsa Arcana", "vermelha", ["bolsa_criaturas_2"], 480000, 0, 42, "+150 lugares na Bolsa de Criaturas.", "mochila_arcana"),
        ("isca_aromatica", "Isca Aromática", "verde", [], 8000, 150, 8,
         "Libera a receita da Isca Aromática na Alquimia e já vem com 2. Por 5 minutos, a grama alta tem o dobro de encontros, só com criaturas do reino.", "isca_aromatica"),
        ("luvas_arremesso", "Luvas de Arremesso", "verde", [], 30000, 400, 15, "A faixa de 'Excelente' no arremesso fica 10% maior.", "luvas_arremesso"),
        ("rede_expedicao", "Rede de Expedição", "azul", [], 140000, 1000, 25, "+1 criatura trazida por expedição.", "rede_expedicao"),
        ("luvas_mestre", "Luvas do Mestre", "azul", ["luvas_arremesso"], 250000, 1600, 32, "A faixa de 'Excelente' fica 20% maior (substitui).", "luvas_mestre"),
        ("selos_nobres", "Cofre de Selos", "vermelha", ["sacola_selos"], 400000, 2000, 38, "Selos de Prata e Ouro custam 10% menos.", "selos_nobres"),
        ("amuleto_cintilante", "Amuleto Cintilante", "amarela", ["rede_expedicao", "luvas_mestre"], 1600000, 7000, 50,
         "Chance de criatura cintilante ×1,25.", "amuleto_cintilante"),
    ]),
    ("casa", "Casa", "dir", [
        ("casa_2", "Casinha", "comum", [], 6000, 0, 10, "Nível 2 da casa (Fase M): sala e quarto, +1 baú.", "bau_madeira"),
        ("cama_pet", "Cama do Companheiro", "comum", ["casa_2"], 18000, 250, 12, "O morador da casa dá ×1,5 de bônus e o companheiro anda pela casa.", "cama_pet"),
        ("casa_3", "Casa", "verde", ["casa_2"], 60000, 0, 20, "Nível 3: cozinha e jardim, +2 baús, vitrine de 3 Místicos.", "bau_reforcado"),
        ("bau_extra_1", "Baú Extra I", "verde", ["casa_3"], 30000, 300, 15, "+100 espaços no armazém da casa.", "bau_reforcado"),
        ("casa_4", "Sobrado", "azul", ["casa_3"], 400000, 0, 35, "Nível 4: 2 andares, oficina e sala de troféus, +2 baús.", "bau_arcano"),
        ("bau_extra_2", "Baú Extra II", "azul", ["casa_4"], 170000, 900, 30, "+200 espaços no armazém da casa.", "bau_arcano"),
        ("casa_5", "Mansão Arcana", "amarela", ["casa_4"], 1800000, 0, 50, "Nível 5: torre, biblioteca e sala dos lendários, +3 baús.", "bau_arcano"),
    ]),
    ("moveis", "Móveis", "dir", [
        ("moveis_comuns", "Móveis Comuns", "comum", [], 0, 0, 1, "Móveis até 1.500 Aço na Loja de Móveis. Já vem com o mago.", "moveis_comuns"),
        ("modo_foto", "Modo Foto", "comum", ["moveis_comuns"], 6000, 100, 8, "O Modo Foto [Z] já é seu. Este desbloqueio soma 4 filtros (Aurora, Brasa, Fundo do Mar e Retrô) e 3 molduras (Dourada, Cinema e Arcana).", "modo_foto"),
        ("papeis_pisos", "Papéis e Pisos", "verde", ["moveis_comuns"], 10000, 150, 10, "Trocar piso e papel de parede já é seu. Com a oficina ajudando, pisos, papéis e tintas custam 25% menos.", "papeis_pisos"),
        ("moveis_verdes", "Móveis Incomuns", "verde", ["moveis_comuns"], 20000, 200, 12, "Libera na Loja de Móveis os móveis de até 6.000 Aço.", "moveis_verdes"),
        ("moveis_azuis", "Móveis Raros", "azul", ["moveis_verdes"], 125000, 700, 22, "Libera os móveis de até 30.000 Aço.", "moveis_azuis"),
        ("moveis_vermelhos", "Móveis Épicos", "vermelha", ["moveis_azuis"], 450000, 2000, 35, "Libera os móveis de até 160.000 Aço.", "moveis_vermelhos"),
        ("moveis_amarelos", "Móveis Lendários", "amarela", ["moveis_vermelhos"], 1500000, 6000, 50,
         "Libera todos os móveis, até os mais caros.", "moveis_amarelos"),
    ]),
    ("oficios", "Ofícios", "dir", [
        ("cozinha_arcana", "Cozinha Arcana", "comum", [], 10000, 150, 10, "Traz o Fogão Arcano: cozinhe pratos que dão bônus por um tempo.", "cozinha_arcana"),
        ("jardim", "Jardim", "comum", [], 15000, 200, 12, "Traz o Canteiro: plante sementes que crescem até com o jogo fechado.", "jardim"),
        ("fornalha_1", "Fornalha de Pedra", "verde", [], 30000, 0, 15, "Traz a Bigorna Rúnica: forje e funda relíquias comuns e raras.", "fornalha_1"),
        ("fogao_pedra", "Fogão de Pedra", "azul", ["cozinha_arcana"], 125000, 800, 25, "Pratos ★★★ (50% mais fortes) e 2 porções por vez.", "fogao_pedra"),
        ("estufa", "Estufa", "azul", ["jardim"], 200000, 1000, 30, "As plantas crescem 25% mais rápido.", "estufa"),
        ("fornalha_2", "Fornalha de Ferro", "vermelha", ["fornalha_1"], 260000, 1500, 30, "Forja relíquias épicas.", "fornalha_2"),
        ("fornalha_3", "Fornalha Arcana", "amarela", ["fornalha_2"], 900000, 5000, 45, "Forja relíquias lendárias.", "fornalha_3"),
    ]),
]

# Provas (pedido do dono, 23/12: "quero desafio de verdade para ter as melhores coisas do jogo"): feitos que a mina não dá.
# (tipo, arg, meta, texto): tipo e arg são os de Conquistas.valor, então o que já foi feito no save conta.
PROVAS = {
    "picareta_verde": [("diario", "vitorias", 40, "Vencer 40 batalhas")],
    "lamina_temperada": [("diario", "duelos_vencidos", 5, "Vencer 5 duelos contra magos")],
    "picareta_azul": [("raid", "vencidas", 3, "Vencer 3 raids"), ("torres", "", 2, "Tomar 2 torres")],
    "gema_foco": [("diario", "vitorias_perfeitas", 40, "40 vitórias sem ninguém cair"), ("diario", "contratos_guilda", 8, "8 contratos da Guilda")],
    "picareta_vermelha": [("raid", "vencidas", 12, "Vencer 12 raids"), ("torres_reinos", "", 3, "Tomar torre em 3 reinos"),
                          ("mistico", "nivel", 40, "Uma criatura no nível 40")],
    "empunhadura_runica": [("diario", "duelos_vencidos", 40, "Vencer 40 duelos contra magos"), ("diario", "seq_recorde", 20, "20 vitórias seguidas")],
    "picareta_amarela": [("raid", "vencidas", 40, "Vencer 40 raids"), ("torres_reinos", "", 8, "Tomar torre nos 8 reinos"),
                         ("mistico", "pm", 3500, "Uma criatura com 3.500 de PM"), ("insignias", "", 7, "As 7 insígnias")],
    "botas_trilha": [("diario", "totens_girados", 40, "Girar 40 totens")],
    "bussola_veios": [("raid", "vencidas", 2, "Vencer 2 raids"), ("insignias", "", 2, "2 insígnias")],
    "botas_vento": [("diario", "ovos_chocados", 15, "Chocar 15 ovos"), ("torres", "", 4, "Tomar 4 torres")],
    "lanterna_cristal": [("raid", "vencidas", 20, "Vencer 20 raids"), ("ligas", "", 3, "Vencer a liga de 3 reinos")],
    "sacola_selos": [("diario", "capturas", 40, "Capturar 40 criaturas")],
    "luvas_arremesso": [("diario", "arremessos_excelentes", 25, "25 arremessos Excelentes")],
    "rede_expedicao": [("bestiario", "", 25, "25% do Bestiário")],
    "luvas_mestre": [("diario", "arremessos_excelentes", 120, "120 arremessos Excelentes"), ("diario", "capturas_de_primeira", 40, "40 capturas de primeira")],
    "selos_nobres": [("diario", "capturas", 300, "Capturar 300 criaturas"), ("diario", "contratos_guilda", 15, "15 contratos da Guilda")],
    "amuleto_cintilante": [("diario", "cintilantes_capturados", 10, "Capturar 10 cintilantes"), ("bestiario", "", 60, "60% do Bestiário"),
                           ("raridade", "lendaria", 3, "Ter 3 espécies lendárias")],
    "casa_3": [("diario", "missoes_concluidas", 10, "Concluir 10 missões")],
    "casa_4": [("insignias", "", 4, "4 insígnias"), ("diario", "duelos_vencidos", 25, "Vencer 25 duelos contra magos")],
    "casa_5": [("mundo", "ozne_vencido", 1, "Vencer Ozne"), ("raid", "vencidas", 30, "Vencer 30 raids"), ("torres_reinos", "", 8, "Tomar torre nos 8 reinos")],
    "bau_extra_2": [("diario", "vitorias", 200, "Vencer 200 batalhas")],
    "moveis_azuis": [("diario", "moveis_comprados", 15, "Comprar 15 móveis")],
    "moveis_vermelhos": [("diario", "moveis_comprados", 40, "Comprar 40 móveis"), ("diario", "servicos_guilda", 15, "15 serviços da Guilda")],
    "moveis_amarelos": [("diario", "duelos_vencidos", 60, "Vencer 60 duelos contra magos"), ("raid", "vencidas", 30, "Vencer 30 raids")],
    "fogao_pedra": [("diario", "pratos_cozidos", 20, "Cozinhar 20 pratos")],
    "estufa": [("diario", "colheitas", 40, "Fazer 40 colheitas")],
    "fornalha_2": [("diario", "reliquias_forjadas", 10, "Forjar 10 relíquias"), ("raid", "vencidas", 8, "Vencer 8 raids")],
    "fornalha_3": [("diario", "reliquias_forjadas", 35, "Forjar 35 relíquias"), ("raid", "vencidas", 25, "Vencer 25 raids"),
                   ("torres_reinos", "", 5, "Tomar torre em 5 reinos")],
}

# nó novo cujo sistema ainda não existe entra aqui: aparece no mural com "Em breve" e não se compra (regra 4 do CLAUDE.md)
EM_BREVE = set()

# números que o jogo usa (oficina.gd): batida base da picareta (s), desconto na batida (s), +% de Aço, etc.
VALORES = {
    "picareta_comum": {"batida": 7.0}, "cabo_freixo": {"menos_batida": 0.1},
    "picareta_verde": {"batida": 6.6, "aco": 0.05}, "lamina_temperada": {"aco": 0.03},
    "picareta_azul": {"batida": 6.2, "aco": 0.10}, "gema_foco": {"itens_pedra": 0.20},
    "picareta_vermelha": {"batida": 5.7, "aco": 0.18}, "empunhadura_runica": {"menos_batida": 0.2},
    "picareta_amarela": {"batida": 5.2, "aco": 0.30, "golpe_lendario": 25},
    "lanterna_mineiro": {"luz": 0.25}, "lanterna_cristal": {"luz": 0.50, "ver_pedras": 1}, "bussola_veios": {"ver_veios": 1},
    "isca_aromatica": {"kit_isca": 2}, "modo_foto": {"foto_extra": 1}, "papeis_pisos": {"desconto_decoracao": 0.25},
    "botas_trilha": {"velocidade": 0.05}, "botas_vento": {"velocidade": 0.10},
    "bolsa_criaturas_1": {"bolsa": 50}, "bolsa_criaturas_2": {"bolsa": 100}, "bolsa_criaturas_3": {"bolsa": 150},
    "sacola_selos": {"desconto_cobre": 0.10}, "selos_nobres": {"desconto_nobre": 0.10},
    "luvas_arremesso": {"excelente": 0.10}, "luvas_mestre": {"excelente": 0.20},
    "rede_expedicao": {"expedicao_extra": 1}, "amuleto_cintilante": {"cintilante": 1.25},
    "bau_extra_1": {"armazem": 100}, "bau_extra_2": {"armazem": 200},
    "moveis_comuns": {"moveis_ate": 1500}, "moveis_verdes": {"moveis_ate": 6000}, "moveis_azuis": {"moveis_ate": 30000},
    "moveis_vermelhos": {"moveis_ate": 160000}, "moveis_amarelos": {"moveis_ate": 999999},
}

# ícones que já existem no jogo (o resto vem da página do Flow)
JA_EXISTEM = {"bau_madeira", "bau_reforcado", "bau_arcano"}

# ------------------------------------------------------------------ picaretas provisórias

CABECA = {"comum": gm.FERRO, "verde": [c[:3] for c in gm.MINERIOS["verde"][:4]], "azul": [c[:3] for c in gm.MINERIOS["azul"][:4]],
          "vermelha": [c[:3] for c in gm.MINERIOS["vermelha"][:4]], "amarela": [c[:3] for c in gm.MINERIOS["amarela"][:4]]}


def picareta(rar):
    c = CABECA[rar]

    def desenho(d, im):
        cabo = gm.MADEIRA if rar in ("comum", "verde") else [(40, 30, 50), (70, 54, 86), (104, 84, 124), (150, 126, 170)]
        d.line([(8, 28), (21, 10)], fill=cabo[2], width=3)
        d.line([(8, 28), (21, 10)], fill=cabo[3], width=1)
        d.polygon([(10, 7), (19, 4), (29, 10), (25, 11), (19, 8), (13, 10)], fill=c[2])
        d.polygon([(19, 4), (29, 10), (26, 10)], fill=c[3])
        d.line([(13, 9), (19, 6)], fill=c[1])
        if rar in ("vermelha", "amarela"):  # gema no encaixe
            d.rectangle((18, 7, 20, 9), fill=(255, 250, 220))
        if rar == "amarela":
            for i, y in enumerate((14, 18, 22)):
                d.line([(2 + i, y), (8 + i * 2, y)], fill=(255, 230, 110))
    return gm.icone(desenho)


# ------------------------------------------------------------------ pedidos de arte (Flow, fundo branco)

FOLHAS = [
    ("icones_picaretas", "As 5 picaretas", 5, 1,
     "1) a plain iron pickaxe with a wooden handle (common); 2) a pickaxe with a GREEN crystal-steel head and light wood handle; "
     "3) a pickaxe with a BLUE crystal-steel head and a dark wood handle wrapped in leather; 4) a pickaxe with a RED crystal-steel "
     "head, a small gem in the socket and a dark rune-carved handle; 5) a LEGENDARY pickaxe with a radiant GOLDEN-YELLOW crystal "
     "head, ornate gold bands and a glowing gem, small speed lines trailing behind it. Each one bigger and more ornate than the last.",
     ["picareta_comum", "picareta_verde", "picareta_azul", "picareta_vermelha", "picareta_amarela"]),
    ("icones_pecas", "Peças da picareta e ferramentas (8)", 4, 2,
     "1) an ash-wood pickaxe handle; 2) a tempered steel pickaxe blade glinting; 3) a round focus gem in a small brass claw; "
     "4) a rune-carved leather grip; 5) a leather backpack; 6) a reinforced backpack with metal corners; 7) a mystic backpack "
     "with a glowing rune clasp; 8) a miner's oil lantern.",
     ["cabo_freixo", "lamina_temperada", "gema_foco", "empunhadura_runica", "mochila_couro", "mochila_reforcada", "mochila_arcana", "lanterna_mineiro"]),
    ("icones_exploracao", "Exploração e captura (8)", 4, 2,
     "1) a crystal lantern with a blue light; 2) a compass whose needle is a small black-steel shard; 3) sturdy trail boots; "
     "4) light winged boots with feather details; 5) a small pouch of copper seals; 6) an ornate locked chest of silver and gold "
     "seals; 7) an aromatic bait pouch with fruit and herbs; 8) a capture net with wooden floats.",
     ["lanterna_cristal", "bussola_veios", "botas_trilha", "botas_vento", "sacola_selos", "selos_nobres", "isca_aromatica", "rede_expedicao"]),
    ("icones_casa_oficios", "Captura, casa e ofícios (8)", 4, 2,
     "1) a padded throwing glove; 2) an ornate master's glove with a gem; 3) a sparkling star-shaped amulet; 4) a small round pet "
     "bed with a cushion; 5) a camera-like magic crystal frame (for photo mode); 6) wallpaper roll and floor tile sample; "
     "7) a stone cooking stove with a pot; 8) a small greenhouse with plants.",
     ["luvas_arremesso", "luvas_mestre", "amuleto_cintilante", "cama_pet", "modo_foto", "papeis_pisos", "fogao_pedra", "estufa"]),
    ("icones_oficios2", "Fornalhas e cartões dos móveis (8)", 4, 2,
     "1) a rustic cooking fire with a pan (arcane kitchen); 2) a garden plot with sprouts; 3) a stone forge furnace; 4) an iron "
     "forge furnace with bellows; 5) an arcane forge furnace with violet runes; 6) a simple wooden chair (common furniture); "
     "7) an elegant green armchair; 8) a blue crystal lamp on a small table.",
     ["cozinha_arcana", "jardim", "fornalha_1", "fornalha_2", "fornalha_3", "moveis_comuns", "moveis_verdes", "moveis_azuis"]),
    ("icones_moveis2", "Cartões dos móveis épicos e lendários (2)", 2, 1,
     "1) an ornate red velvet throne-like chair (epic furniture); 2) a legendary golden bed canopy with stars (legendary furniture).",
     ["moveis_vermelhos", "moveis_amarelos"]),
]


def pedidos():
    itens = []
    for id_, titulo, cols, lins, lista, ids in FOLHAS:
        itens.append({"id": id_, "titulo": titulo,
                      "nota": f"Formato 16:9, fundo branco. {len(ids)} ícones em {cols} colunas e {lins} linha(s), nesta ordem.",
                      "arquivo": f"{id_}.png", "comando": f"misticos itens {id_}.png {cols} {lins} {' '.join(ids)}",
                      "prompt": f"Item icon sheet: {len(ids)} separate icons in a grid of {cols} columns and {lins} row(s), generous "
                                f"empty space between them, same size. In order: {lista}\n\n{gi.ICONE}"})
    itens.append({"id": "cartoes_ramos", "titulo": "Cartões dos 6 ramos (opcional)",
                  "nota": "Formato 16:9, fundo branco. 6 cenas pequenas, 3 colunas e 2 linhas, nesta ordem.",
                  "arquivo": "cartoes_ramos.png",
                  "comando": "misticos itens cartoes_ramos.png 3 2 ramo_picaretas ramo_ferramentas ramo_captura ramo_casa ramo_moveis ramo_oficios",
                  "prompt": "Six small square illustrations like instant photos, in a grid of 3 columns and 2 rows, same size, each a "
                            "tiny scene: 1) pickaxes hanging on a mine wall with glowing black-steel stones; 2) a workbench with a "
                            "backpack, lantern and compass; 3) capture seals and a net on a mossy rock; 4) a cozy small house with a "
                            "lit window; 5) a furniture shop corner with a chair, lamp and rug; 6) a forge furnace and a cooking pot. "
                            "Warm lighting, fantasy RPG mood, original designs.\n\n" + gi.ICONE.replace("game item icons", "small scene illustrations")})
    return itens


# ------------------------------------------------------------------ prévia do mural (HTML)

def png64(caminho):
    with open(caminho, "rb") as f:
        return "data:image/png;base64," + base64.b64encode(f.read()).decode()


def icone_html(ic):
    p = os.path.join(ITENS, ic + ".png")
    if os.path.exists(p):
        im = Image.open(p).convert("RGBA")
        im.thumbnail((64, 64), Image.NEAREST)
        b = io.BytesIO()
        im.save(b, "PNG")
        return f'<img src="data:image/png;base64,{base64.b64encode(b.getvalue()).decode()}" alt="">'
    return '<span class="sem">?</span>'


def fmt(n):
    return f"{n:,}".replace(",", ".")


def html(dados, pedidos_itens):
    ferreira = os.path.join(RAIZ, "jogo", "arte", "personagens", "ferreira_feliz.png")
    retrato = png64(ferreira) if os.path.exists(ferreira) else ""
    ramos_html = {"esq": [], "dir": []}
    for ramo in dados["ramos"]:
        nos = {n["id"]: n for n in ramo["nos"]}
        prof = {}

        def nivel(i):
            if i not in prof:
                ps = nos[i]["pais"]
                prof[i] = 0 if not ps else 1 + max(nivel(p) for p in ps)
            return prof[i]
        colunas = {}
        for n in ramo["nos"]:
            colunas.setdefault(nivel(n["id"]), []).append(n)
        cols = []
        for k in sorted(colunas):
            cards = []
            for n in colunas[k]:
                pais = ", ".join(nos[p]["nome"] for p in n["pais"])
                custo = (f'{fmt(n["aco"])} Aço' if n["aco"] else "grátis")
                cards.append(f'''<button class="no" style="--c:{COR[n["raridade"]]}" data-id="{n["id"]}"
 data-info="{n["nome"]}|{n["efeito"]}|{custo}|Nível {n["nivel"]}|{('Pede: ' + pais) if pais else 'Sem pré-requisito'}{' · Provas: ' + ', '.join(x['texto'] for x in n['provas']) if n.get('provas') else ''}">
 {icone_html(n["icone"])}<small>{fmt(n["aco"]) if n["aco"] else "—"}</small></button>''')
            cols.append(f'<div class="col">{"".join(cards)}</div>')
        total_a = sum(n["aco"] for n in ramo["nos"])
        ramos_html[ramo["lado"]].append(f'''<section class="ramo {ramo["lado"]}">
<div class="cartao"><div class="foto">{icone_html(ramo["nos"][-1]["icone"])}</div><b>{ramo["nome"]}</b>
<i>{len(ramo["nos"])} nós · {fmt(total_a)} Aço</i></div>
<div class="arvore">{"".join(cols)}</div></section>''')

    blocos = []
    for it in pedidos_itens:
        blocos.append(f'''<article><h3>{it["titulo"]}</h3><p>{it["nota"]}</p>
<p>Arquivo: <code>{it["arquivo"]}</code> → <code>{it["comando"]}</code></p>
<pre>{it["prompt"]}</pre><button class="copiar">Copiar prompt</button></article>''')

    return f'''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mural da Oficina: árvore de desbloqueios</title>
<style>
:root{{--fundo:#3a3a3c;--linha:#d9d9d9;--papel:#f4efe3;--tinta:#222}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--fundo);color:#eee;font:15px/1.45 system-ui,sans-serif}}
header{{padding:20px 24px 4px}}h1{{margin:0;font-size:22px}}header p{{margin:6px 0;color:#c8c8c8;max-width:880px}}
.legenda{{display:flex;gap:14px;flex-wrap:wrap;font-size:13px;color:#ccc}}.legenda span::before{{content:"";display:inline-block;width:10px;height:10px;margin-right:5px;border:2px solid var(--c);vertical-align:-1px}}
.mural{{display:grid;grid-template-columns:1fr auto 1fr;gap:18px;padding:18px;align-items:center;
 background-image:linear-gradient(#ffffff08 1px,transparent 1px),linear-gradient(90deg,#ffffff08 1px,transparent 1px);background-size:32px 32px}}
.lado{{display:flex;flex-direction:column;gap:22px}}
.centro{{background:var(--papel);color:var(--tinta);padding:10px 10px 12px;width:200px;box-shadow:0 6px 18px #0008;transform:rotate(-1.5deg);position:relative}}
.centro::before,.centro::after{{content:"";position:absolute;top:-8px;width:42px;height:16px;background:#cfc6ae;opacity:.8}}
.centro::before{{left:-8px;transform:rotate(-30deg)}}.centro::after{{right:-8px;transform:rotate(30deg)}}
.centro img{{width:100%;image-rendering:pixelated;background:#8a6a4a;display:block}}
.centro b{{display:block;font-family:"Segoe Print","Comic Sans MS",cursive;color:#b3202a;font-size:17px;margin-top:6px}}
.centro p{{margin:4px 0 0;font-size:12px}}
.ramo{{display:flex;align-items:center;gap:0}}.ramo.esq{{flex-direction:row-reverse}}
.cartao{{background:var(--papel);color:var(--tinta);padding:6px 6px 4px;width:120px;text-align:center;box-shadow:0 4px 10px #0007;flex:none;position:relative;z-index:1}}
.cartao .foto{{background:#5b4a3a;height:76px;display:grid;place-items:center}}.cartao .foto img{{width:56px;image-rendering:pixelated}}
.cartao b{{display:block;font-size:12px;text-transform:uppercase;letter-spacing:.5px;border-bottom:2px solid #b3202a;margin-top:4px}}
.cartao i{{display:block;font-size:10px;color:#555;margin-top:2px}}
.arvore{{display:flex;gap:16px;padding:8px 18px;position:relative;flex-wrap:nowrap}}
.ramo.esq .arvore{{flex-direction:row-reverse}}
.arvore::before{{content:"";position:absolute;top:50%;left:0;right:0;border-top:1px solid var(--linha);opacity:.6}}
.col{{display:flex;flex-direction:column;gap:8px;justify-content:center;position:relative}}
.col::before{{content:"";position:absolute;left:50%;top:22px;bottom:22px;border-left:1px solid var(--linha);opacity:.6}}
.no{{position:relative;width:52px;height:52px;background:#262628;border:2px solid var(--c);padding:0;cursor:pointer;display:grid;place-items:center}}
.no img{{width:36px;height:36px;image-rendering:pixelated}}.no .sem{{color:#777;font-size:20px}}
.no small{{position:absolute;bottom:-1px;left:0;right:0;font-size:9px;background:#000a;color:#fff}}
.no:hover,.no:focus-visible{{outline:2px solid #fff;outline-offset:2px}}
#ficha{{position:fixed;right:16px;bottom:16px;width:300px;background:var(--papel);color:var(--tinta);padding:12px 14px;box-shadow:0 8px 24px #000a;display:none}}
#ficha h2{{margin:0 0 4px;font-size:16px}}#ficha p{{margin:3px 0;font-size:13px}}
.regras,.pedidos{{padding:8px 24px 24px;max-width:1000px}}.regras li{{margin:4px 0}}
article{{background:#2c2c2e;padding:12px 14px;margin:12px 0;border-left:3px solid #f2c13a}}article h3{{margin:0 0 4px}}
pre{{white-space:pre-wrap;background:#1e1e20;padding:10px;font-size:12px}}code{{background:#1e1e20;padding:1px 4px}}
button.copiar{{background:#f2c13a;border:0;padding:6px 12px;font-weight:600;cursor:pointer}}
@media (max-width:1100px){{.mural{{grid-template-columns:1fr}}.centro{{margin:auto;order:-1}}.ramo.esq{{flex-direction:row}}.ramo.esq .arvore{{flex-direction:row}}.arvore{{overflow-x:auto}}}}
</style></head><body>
<header><h1>Mural da Oficina</h1>
<p>A árvore de desbloqueios do mago. A Ferreira fica no centro; cada ramo começa num cartão e abre para fora, do mais barato ao mais caro.
Para comprar um nó é preciso o anterior, o nível do mago, as provas (batalhas, raids, torres...) e o preço em <b>Aço Negro</b>.
A cor da borda é a raridade, a mesma das pedras de Aço: quanto mais rara, mais cara. Clique num nó para ver a ficha.</p>
<div class="legenda">{"".join(f'<span style="--c:{c}">{k}</span>' for k, c in COR.items())}</div></header>
<main class="mural">
<div class="lado">{"".join(ramos_html["esq"])}</div>
<div class="centro"><img src="{retrato}" alt="Retrato da Ferreira"><b>A Ferreira</b>
<p>Mestra da forja da Cidade de Ozne. Troca Aço Negro e Essência por ferramentas, móveis e ofícios.</p></div>
<div class="lado">{"".join(ramos_html["dir"])}</div>
</main>
<div id="ficha" role="dialog" aria-live="polite"></div>
<section class="regras"><h2>Totais</h2>
<p>{len([n for r in dados["ramos"] for n in r["nos"]])} nós. Tudo comprado: {fmt(dados["total_aco"])} Aço Negro.</p>
<p>Ícones com "?" ainda não têm arte: os pedidos estão logo abaixo.</p></section>
<section class="pedidos"><h2>Pedidos de arte para o Flow</h2>{"".join(blocos)}</section>
<script>
const f=document.getElementById('ficha');
document.querySelectorAll('.no').forEach(b=>b.addEventListener('click',()=>{{
 const [n,e,c,l,p]=b.dataset.info.split('|');
 f.innerHTML=`<h2>${{n}}</h2><p>${{e}}</p><p><b>${{c}}</b> · ${{l}}</p><p>${{p}}</p>`;f.style.display='block';}}));
document.addEventListener('keydown',e=>{{if(e.key==='Escape')f.style.display='none'}});
document.querySelectorAll('button.copiar').forEach(b=>b.addEventListener('click',()=>{{
 navigator.clipboard.writeText(b.previousElementSibling.textContent);b.textContent='Copiado';setTimeout(()=>b.textContent='Copiar prompt',1500)}}));
</script></body></html>'''


def main():
    for rar in COR:  # só desenha a provisória se ainda não houver arte (não apaga a do Flow)
        if not os.path.exists(os.path.join(ITENS, f"picareta_{rar}.png")):
            picareta(rar).save(os.path.join(ITENS, f"picareta_{rar}.png"))
    dados = {"_comentario": "Mural da Oficina (pedido do dono, 15/12). Comprar exige todos os pais, o nível do mago e o preço. "
                            "Gerado por ferramentas/gerar_oficina.py.", "ramos": []}
    for rid, nome, lado, nos in RAMOS:
        dados["ramos"].append({"id": rid, "nome": nome, "lado": lado, "nos": [
            dict({"id": i, "nome": n, "raridade": r, "pais": p, "aco": a, "devolve": e, "nivel": lv, "efeito": ef, "icone": ic,
                  "valores": VALORES.get(i, {})}, **({"em_breve": True} if i in EM_BREVE else {}),
                 **({"provas": [{"tipo": t, "arg": g, "meta": m, "texto": x} for t, g, m, x in PROVAS[i]]} if i in PROVAS else {}))
            for i, n, r, p, a, e, lv, ef, ic in nos]})
    todos = [n for r in dados["ramos"] for n in r["nos"]]
    ids = {n["id"] for n in todos}
    assert len(ids) == len(todos), "id repetido"
    assert not set(PROVAS) - ids, set(PROVAS) - ids
    for n in todos:
        for p in n["pais"]:
            assert p in ids, (n["id"], p)
    dados["total_aco"] = sum(n["aco"] for n in todos)
    with open(os.path.join(RAIZ, "docs", "briefings", "oficina-desbloqueios.json"), "w", encoding="utf-8") as f:
        json.dump(dados, f, ensure_ascii=False, indent=1)
    with open(os.path.join(RAIZ, "jogo", "data", "oficina.json"), "w", encoding="utf-8") as f:
        json.dump(dados, f, ensure_ascii=False, indent=1)
    with open(os.path.join(RAIZ, "docs", "arte", "oficina-mural.html"), "w", encoding="utf-8") as f:
        f.write(html(dados, pedidos()))
    print(f"ok {len(todos)} nós, {dados['total_aco']} Aço")


if __name__ == "__main__":
    main()
