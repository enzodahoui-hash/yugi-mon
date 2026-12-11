#!/usr/bin/env python3
"""Expansão de golpes e efeitos para todas as criaturas.

Gera docs/briefings/golpes-expansao.md e docs/briefings/golpes-expansao.json no formato de
jogo/data/golpes.json (nome, elemento, poder, faixa, tipo, texto, estado, ...).
Partes:
  1. Estados novos (efeitos de status)
  2. Golpes gerais novos por elemento
  3. Golpes de classe (dragão, lutador, inseto)
  4. Golpe-assinatura de cada linha de espécie (aprendido na forma final)
  5. Combinações de espécie (golpe em dupla quando as duas estão em campo)
Rodar: python ferramentas/gerar_golpes_expansao.py
"""
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "docs", "briefings")

# ------------------------------------------------------------------ 1. estados novos
# id: (nome, o que faz, como aparece)
ESTADOS = {
    "encharcado": ("Encharcado", "Recebe +25% de dano de Neve e de golpes de choque; −10% de velocidade.", "gotas pingando"),
    "enraizado": ("Enraizado", "Não pode ser trocado e perde a esquiva; −20% de velocidade.", "raízes nos pés"),
    "sangramento": ("Sangramento", "Perde 5% do HP por turno; dobra se usar golpe corpo a corpo.", "marcas vermelhas"),
    "paralisia": ("Paralisia", "25% de chance de perder a ação no turno.", "faíscas amarelas"),
    "sono": ("Sono", "Perde as ações até levar dano ou passar 2 turnos.", "Zzz flutuando"),
    "confusao": ("Confusão", "30% de chance de acertar a si mesmo com metade do poder.", "estrelinhas girando"),
    "medo": ("Medo", "ATK −25% e não usa golpes de carga.", "gota de suor e tremor"),
    "marcado": ("Marcado", "Recebe +25% de dano de todos os golpes.", "alvo vermelho no chão"),
    "maldicao": ("Maldição", "Curas viram dano pela metade do valor.", "névoa roxa"),
    "lama": ("Enlameado", "Precisão −25%.", "manchas de lama"),
    "provocado": ("Provocado", "Só pode atacar quem o provocou.", "veia de raiva"),
    "reflexo": ("Reflexo", "Devolve 30% do dano recebido ao atacante.", "brilho espelhado"),
    "furia": ("Fúria", "ATK +40%, DEF −25%.", "aura vermelha"),
    "foco": ("Foco", "O próximo golpe é crítico garantido.", "olhos brilhando"),
    "barreira": ("Barreira elemental", "Anula o próximo golpe de um elemento escolhido.", "escudo da cor do elemento"),
    "petrificado": ("Petrificado", "DEF +60%, mas perde 1 ação.", "corpo cinza de pedra"),
    "carga_eletrica": ("Carga", "O próximo golpe de Água ou Vento causa +50%.", "faíscas em volta"),
    "invisivel": ("Névoa", "50% de esquiva por 1 turno.", "corpo meio transparente"),
}


def g(nome, el, poder, faixa, tipo, texto, **extra):
    d = {"nome": nome, "elemento": el, "poder": poder, "faixa": faixa, "tipo": tipo, "texto": texto}
    d.update(extra)
    return d


def est(id_, chance, turnos, valor=0.0):
    return {"id": id_, "chance": chance, "turnos": turnos, "valor": valor}


# ------------------------------------------------------------------ 2. golpes gerais novos
GERAIS = {
    # FOGO
    "cinza_cegante": g("Cinza Cegante", "fogo", 40, "basico", "area", "Nuvem de cinza: 40% de deixar o alvo enlameado.", estado=est("lama", 0.4, 2)),
    "brasa_teimosa": g("Brasa Teimosa", "fogo", 58, "medio", "projetil", "Queima por mais tempo: 40% de queimadura por 4 turnos.", estado=est("queimadura", 0.4, 4, 0.06)),
    "furia_vulcanica": g("Fúria Vulcânica", "fogo", 30, "medio", "buff", "O usuário entra em Fúria por 3 turnos.", buff_proprio=est("furia", 1.0, 3)),
    "chao_de_lava": g("Chão de Lava", "fogo", 62, "medio", "chao", "Lava sobe do chão; quem estiver Enraizado leva o dobro."),
    "erupcao_tardia": g("Erupção Tardia", "fogo", 110, "forte", "carga", "Carrega 1 turno e explode; ignora escudo.", carga=True, ignora_escudo=True),
    "sol_poente": g("Sol Poente", "fogo", 90, "forte", "raio", "Mais forte quanto menos HP o alvo tiver (até +50%).", executor=0.5),
    # ÁGUA
    "nevoa_salgada": g("Névoa Salgada", "agua", 0, "medio", "buff", "O usuário fica em Névoa (50% de esquiva) por 1 turno.", buff_proprio=est("invisivel", 1.0, 1)),
    "onda_encharcante": g("Onda Encharcante", "agua", 55, "medio", "area", "Deixa o alvo Encharcado por 3 turnos.", estado=est("encharcado", 1.0, 3)),
    "redemoinho_preso": g("Redemoinho", "agua", 45, "medio", "area", "Prende o alvo: Enraizado por 2 turnos.", estado=est("enraizado", 0.7, 2)),
    "gota_espelho": g("Gota Espelho", "agua", 0, "medio", "buff", "Reflexo por 2 turnos.", buff_proprio=est("reflexo", 1.0, 2, 0.3)),
    "pressao_abissal": g("Pressão Abissal", "agua", 95, "forte", "corpo", "Esmaga: −20% de DEF no alvo por 3 turnos.", estado=est("debuff_def", 1.0, 3, 0.2)),
    "chuva_de_mare": g("Chuva de Maré", "agua", 70, "forte", "chuva", "Cura 25% do dano causado ao time inteiro.", dreno_time=0.25),
    # FLORESTA
    "polen_sonolento": g("Pólen Sonolento", "floresta", 0, "medio", "area", "60% de fazer o alvo dormir.", estado=est("sono", 0.6, 2)),
    "raizes_presas": g("Raízes Presas", "floresta", 40, "basico", "chao", "Enraiza o alvo por 3 turnos.", estado=est("enraizado", 1.0, 3)),
    "espinho_marcador": g("Espinho Marcador", "floresta", 35, "basico", "projetil", "Marca o alvo por 2 turnos.", estado=est("marcado", 1.0, 2)),
    "casca_grossa": g("Casca Grossa", "floresta", 0, "medio", "buff", "DEF +40% por 3 turnos e cura 10%.", buff={"def": 0.4, "turnos": 3}, cura=0.1),
    "seiva_curativa": g("Seiva Curativa", "floresta", 0, "medio", "buff", "Cura 30% de um aliado.", cura_aliado=0.3),
    "arvore_desaba": g("Árvore Desaba", "floresta", 105, "forte", "chuva", "Uma árvore inteira cai; 30% de atordoar.", estado=est("atordoado", 0.3, 1)),
    # NEVE
    "sopro_gelido": g("Sopro Gélido", "neve", 48, "medio", "raio", "Velocidade do alvo −30% por 3 turnos.", vel_alvo=-0.3),
    "pingentes": g("Chuva de Pingentes", "neve", 18, "medio", "sequencia", "3 a 5 acertos; cada um pode causar sangramento (10%).", acertos=[3, 5], estado=est("sangramento", 0.1, 3, 0.05)),
    "espelho_gelo": g("Espelho de Gelo", "neve", 0, "medio", "buff", "Barreira contra o próximo golpe de Fogo ou Água.", buff_proprio=est("barreira", 1.0, 3)),
    "nevasca_cega": g("Nevasca Cega", "neve", 55, "medio", "area", "40% de cegar.", estado=est("cego", 0.4, 2)),
    "zero_absoluto": g("Zero Absoluto", "neve", 100, "forte", "raio", "Congela com 35% de chance; o usuário perde 1 turno depois.", estado=est("congelado", 0.35, 1), recarga=1),
    "avalanche_branca": g("Avalanche Branca", "neve", 85, "forte", "chuva", "Mais forte se o alvo estiver Encharcado (+50%)."),
    # PÂNTANO
    "lama_grudenta": g("Lama Grudenta", "pantano", 42, "basico", "projetil", "Enlameia o alvo por 3 turnos.", estado=est("lama", 1.0, 3)),
    "gas_do_brejo": g("Gás do Brejo", "pantano", 30, "medio", "area", "50% de confusão.", estado=est("confusao", 0.5, 2)),
    "miasma": g("Miasma", "pantano", 50, "medio", "area", "Veneno forte (8%) e Maldição por 2 turnos.", estado=est("veneno", 0.6, 3, 0.08), estado2=est("maldicao", 0.5, 2)),
    "boca_do_atoleiro": g("Boca do Atoleiro", "pantano", 75, "forte", "chao", "Engole o alvo: Enraizado e −20% de velocidade.", estado=est("enraizado", 1.0, 2)),
    "sanguessuga": g("Sanguessuga", "pantano", 55, "medio", "corpo", "Drena 50% do dano causado.", dreno=0.5),
    "lodo_eterno": g("Lodo Eterno", "pantano", 95, "forte", "raio", "Dobra o dano se o alvo estiver envenenado."),
    # VENTO
    "rajada_ensurdecedora": g("Rajada Ensurdecedora", "vento", 45, "medio", "area", "40% de medo.", estado=est("medo", 0.4, 2)),
    "vento_cortante": g("Vento Cortante", "vento", 50, "medio", "projetil", "30% de sangramento; alta chance de crítico.", estado=est("sangramento", 0.3, 3, 0.05), critico=0.25),
    "ciclone_puxa": g("Ciclone Puxador", "vento", 40, "basico", "area", "Tira escudos e buffs de DEF do alvo.", remove_buffs=True),
    "estatica": g("Estática", "vento", 35, "basico", "corpo", "30% de paralisia e o usuário ganha Carga.", estado=est("paralisia", 0.3, 3), buff_proprio=est("carga_eletrica", 1.0, 2)),
    "raio_da_tempestade": g("Raio da Tempestade", "vento", 100, "forte", "chuva", "Dano +50% em alvo Encharcado; 20% de paralisia.", estado=est("paralisia", 0.2, 2)),
    "olho_do_furacao": g("Olho do Furacão", "vento", 0, "medio", "buff", "Age primeiro por 3 turnos e ganha Foco.", buff_proprio=est("foco", 1.0, 1), rapido=True),
    # PEDRA
    "pele_de_pedra": g("Pele de Pedra", "pedra", 0, "medio", "buff", "Petrifica a si mesmo: DEF +60%, perde 1 ação.", buff_proprio=est("petrificado", 1.0, 1)),
    "estilhaco": g("Estilhaço", "pedra", 22, "medio", "sequencia", "2 a 4 acertos, 20% de sangramento.", acertos=[2, 4], estado=est("sangramento", 0.2, 3, 0.05)),
    "provocacao_rochosa": g("Provocação Rochosa", "pedra", 20, "basico", "corpo", "Provoca o alvo por 2 turnos.", estado=est("provocado", 1.0, 2)),
    "terremoto": g("Terremoto", "pedra", 90, "forte", "chao", "Atinge todos os inimigos em campo; não acerta quem voa."),
    "meteoro_pequeno": g("Meteorinho", "pedra", 75, "forte", "chuva", "Cai do céu: 30% de atordoar."),
    "cristal_espelho": g("Cristal Espelho", "pedra", 0, "medio", "buff", "Reflexo de 40% por 2 turnos.", buff_proprio=est("reflexo", 1.0, 2, 0.4)),
    # NEUTRO
    "olhar_firme": g("Olhar Firme", "neutro", 0, "basico", "buff", "Ganha Foco: próximo golpe é crítico.", buff_proprio=est("foco", 1.0, 1)),
    "grito_de_guerra": g("Grito de Guerra", "neutro", 0, "medio", "buff", "Time inteiro ATK +15% por 3 turnos."),
    "troca_rapida": g("Troca Rápida", "neutro", 30, "basico", "corpo", "Ataca e troca de lugar com um aliado no mesmo turno.", rapido=True),
    "proteger": g("Proteger", "neutro", 0, "medio", "buff", "Anula todo dano neste turno; falha se usado 2 vezes seguidas."),
}

# ------------------------------------------------------------------ 3. golpes de classe
CLASSE = {
    "dragao": {
        "_regra": "Só dragões aprendem. Os Sopros deixam o dragão atacar com qualquer elemento, que é a marca da classe.",
        "sopro_igneo": g("Sopro Ígneo", "fogo", 70, "forte", "raio", "Sopro de dragão: 30% de queimadura.", estado=est("queimadura", 0.3, 3, 0.06)),
        "sopro_abissal": g("Sopro Abissal", "agua", 70, "forte", "raio", "Sopro de dragão: deixa Encharcado.", estado=est("encharcado", 1.0, 3)),
        "sopro_verdejante": g("Sopro Verdejante", "floresta", 70, "forte", "raio", "Sopro de dragão: drena 30%.", dreno=0.3),
        "sopro_glacial": g("Sopro Glacial", "neve", 70, "forte", "raio", "Sopro de dragão: 20% de congelar.", estado=est("congelado", 0.2, 1)),
        "sopro_pantanoso": g("Sopro Pantanoso", "pantano", 70, "forte", "raio", "Sopro de dragão: veneno.", estado=est("veneno", 0.4, 3, 0.06)),
        "sopro_tempestade": g("Sopro de Tempestade", "vento", 70, "forte", "raio", "Sopro de dragão: 25% de paralisia.", estado=est("paralisia", 0.25, 2)),
        "sopro_rochoso": g("Sopro Rochoso", "pedra", 70, "forte", "raio", "Sopro de dragão: −15% DEF.", estado=est("debuff_def", 1.0, 2, 0.15)),
        "rugido_ancestral": g("Rugido Ancestral", "neutro", 0, "medio", "area", "Todos os inimigos com Medo por 2 turnos.", estado=est("medo", 0.8, 2)),
        "danca_draconica": g("Dança Dracônica", "neutro", 0, "medio", "buff", "ATK e velocidade +25% por 3 turnos."),
        "escamas_reluzentes": g("Escamas Reluzentes", "neutro", 0, "medio", "buff", "Barreira elemental contra o último elemento que o atingiu."),
        "cauda_martelo": g("Cauda Martelo", "neutro", 80, "forte", "corpo", "Golpe de cauda: 30% de atordoar.", estado=est("atordoado", 0.3, 1)),
        "mergulho_celeste": g("Mergulho Celeste", "vento", 115, "forte", "carga", "Sobe no turno 1 (não pode ser atingido) e mergulha no turno 2.", carga=True),
    },
    "lutador": {
        "_regra": "Só lutadores aprendem. Golpes físicos, muitos com combo: cada golpe de lutador seguido aumenta +10% o próximo.",
        "jab_rapido": g("Jab Rápido", "neutro", 30, "basico", "corpo", "Nunca erra; age primeiro.", rapido=True),
        "gancho": g("Gancho", "neutro", 60, "medio", "corpo", "30% de atordoar.", estado=est("atordoado", 0.3, 1)),
        "chute_giratorio": g("Chute Giratório", "neutro", 65, "medio", "corpo", "Alta chance de crítico.", critico=0.3),
        "agarrao": g("Agarrão", "neutro", 55, "medio", "corpo", "Enraiza o alvo (não foge, sem esquiva) por 2 turnos.", estado=est("enraizado", 1.0, 2)),
        "contra_ataque": g("Contra-ataque", "neutro", 0, "medio", "buff", "Se for atingido por corpo a corpo neste turno, devolve o dobro.", contra=2.0),
        "concentracao": g("Concentração", "neutro", 0, "basico", "buff", "Foco e ATK +20% por 2 turnos.", buff_proprio=est("foco", 1.0, 1)),
        "rajada_de_punhos": g("Rajada de Punhos", "neutro", 15, "medio", "sequencia", "4 a 6 socos.", acertos=[4, 6]),
        "golpe_final": g("Golpe Final", "neutro", 120, "forte", "corpo", "Só pode ser usado se o alvo estiver abaixo de 30% do HP.", executor=1.0),
    },
    "inseto": {
        "_regra": "Só insetos sem evolução aprendem. Compensam com golpes rápidos e efeitos fortes.",
        "enxame": g("Enxame", "neutro", 12, "medio", "sequencia", "5 a 8 acertos pequenos.", acertos=[5, 8]),
        "ferrao_paralisante": g("Ferrão Paralisante", "neutro", 45, "medio", "corpo", "50% de paralisia.", estado=est("paralisia", 0.5, 2)),
        "muda_de_casca": g("Muda de Casca", "neutro", 0, "medio", "buff", "Remove todos os estados ruins e cura 20%.", cura=0.2, limpa=True),
        "voo_zumbido": g("Voo Zumbido", "vento", 50, "medio", "corpo", "Age primeiro e 30% de confusão.", rapido=True, estado=est("confusao", 0.3, 2)),
    },
}

# ------------------------------------------------------------------ 4. assinatura por linha
# id da forma final: (nome, elemento, poder, tipo, texto do efeito, animação curta)
ASSINATURAS = {
    # iniciais
    "brasoberano": ("Coroa de Brasas", "fogo", 100, "raio", "Queima 3 turnos e o time ganha +15% ATK.", "coroa de fogo sobre o usuário e raio em leque"),
    "glaciomar": ("Maré Congelante", "agua", 100, "area", "Encharca e 30% de congelar.", "onda que congela no ar e despenca"),
    "silvanteon": ("Bosque Sagrado", "floresta", 95, "chao", "Cura o time 15% e enraíza o alvo.", "árvores brotam em volta da arena"),
    "monturrak": ("Montanha Viva", "pedra", 105, "chao", "Petrifica a si mesmo depois do golpe (DEF +60%).", "uma montanha sobe embaixo do alvo"),
    "ciclonarca": ("Ciclone Rei", "vento", 100, "area", "Tira escudos e buffs; 30% de confusão.", "tornado gigante atravessa a tela"),
    "nevascor": ("Inverno Eterno", "neve", 100, "chuva", "Muda o clima para Nevasca por 3 rodadas.", "a arena vira tempestade de neve"),
    "mangrakor": ("Manguezal Faminto", "pantano", 100, "chao", "Veneno e enraizado; drena 30%.", "raízes de mangue saem da lama"),
    # fauna
    "fornatatu": ("Bola de Magma", "fogo", 95, "carga", "Enrola-se e rola: cada vez que usar seguido, +25% de dano.", "tatu vira bola incandescente e quica"),
    "guarabraseiro": ("Uivo do Cerrado", "fogo", 95, "area", "Queima e Medo em todos os inimigos.", "uivo que incendeia o capim da arena"),
    "lumefogo": ("Lanterna da Noite", "fogo", 85, "raio", "Cega 2 turnos e o usuário ganha Foco.", "luz forte que pisca 3 vezes"),
    "asavulpe": ("Rabo de Cometa", "fogo", 95, "carga", "Atravessa a arena: age primeiro e ignora esquiva.", "rastro de fogo como cometa"),
    "rubroclavo": ("Clava Vulcânica", "fogo", 110, "corpo", "Atordoa 40% e quebra escudo.", "a cauda em brasa desce como martelo"),
    "botareu": ("Canto do Boto", "agua", 85, "area", "Confusão em todos os inimigos e cura o time 10%.", "ondas rosas de som"),
    "carapacal": ("Pinça Esmagadora", "agua", 100, "corpo", "Enraíza e −25% DEF.", "pinça gigante fecha no alvo"),
    "medusar": ("Véu Urticante", "agua", 80, "area", "Paralisia 40% e veneno.", "tentáculos de luz caem sobre o alvo"),
    "musgareu": ("Sono da Floresta", "floresta", 70, "area", "Faz dormir todos os inimigos (50%) e cura 20%.", "musgo e flores cobrem a arena"),
    "tucanopla": ("Bico Tropical", "floresta", 100, "corpo", "Crítico alto e Marca o alvo.", "bico colorido brilhando em mergulho"),
    "mantifolha": ("Lâminas de Folha", "floresta", 22, "sequencia", "4 a 6 cortes, sangramento.", "folhas afiadas em X"),
    "corujaurora": ("Asas da Aurora", "neve", 95, "chuva", "Cura o time 15% e cega os inimigos.", "aurora colorida desce do céu"),
    "lebrevasta": ("Salto Nevado", "neve", 90, "corpo", "Age primeiro e 30% de congelar.", "salto altíssimo e queda com nuvem de neve"),
    "morsaglacio": ("Presas de Iceberg", "neve", 105, "corpo", "Sangramento e −20% velocidade.", "presas de gelo enormes"),
    "cururei": ("Coaxo Real", "pantano", 90, "area", "Medo e veneno em todos.", "ondas de som verdes e gotas de veneno"),
    "sucuriao": ("Abraço Constritor", "pantano", 100, "corpo", "Enraíza 3 turnos e dano extra a cada turno preso.", "cobra enrola o alvo"),
    "libelodo": ("Voo Rasante", "pantano", 80, "corpo", "Age primeiro, sempre acerta.", "rastro azul em zigue-zague"),
    "colibrelio": ("Mil Batidas", "vento", 12, "sequencia", "6 a 10 bicadas, cada uma pode queimar.", "o beija-flor vira borrão de fogo"),
    "noctivento": ("Eco da Noite", "vento", 85, "area", "Cega e Confunde.", "anéis de som roxos"),
    "vendarisco": ("Vendaval Planado", "vento", 95, "carga", "Sobe no vento e mergulha; ignora barreira.", "esquilo some e desce em espiral"),
    "jabutita": ("Casco Montanha", "pedra", 0, "buff", "DEF +80% por 3 turnos e Reflexo 30%.", "casco cresce e vira montanha"),
    "tamandurocha": ("Língua de Rocha", "pedra", 90, "projetil", "Puxa o alvo: Marca e −20% DEF.", "língua comprida de pedra"),
    "escarabrilho": ("Rolo de Sol", "pedra", 85, "carga", "Rola uma bola de fogo e pedra: queimadura e atordoar 20%.", "bola dourada rolando"),
    # lutadores
    "vulcassoco": ("Soco Vulcão", "fogo", 110, "corpo", "Queima e quebra escudo.", "punho de magma explode em coluna"),
    "titamurro": ("Queda de Montanha", "pedra", 110, "corpo", "Agarra e derruba: atordoa 40%.", "titã ergue o alvo e bate no chão"),
    "maregolpe": ("Chute Maremoto", "agua", 100, "corpo", "Encharca e age primeiro.", "chute giratório levanta onda"),
    "carvalhaco": ("Palma da Floresta", "floresta", 95, "corpo", "Empurra: o alvo perde a próxima ação 30% e o usuário cura 15%.", "palma aberta solta folhas em leque"),
    "gelochute": ("Lâmina de Inverno", "neve", 100, "corpo", "Sangramento e congelar 20%.", "chute voador com rastro de gelo"),
    # dragões
    "capivarao": ("Resgate das Águas", "agua", 90, "area", "Cura o time 25% e Encharca os inimigos.", "onda calma carrega os aliados"),
    "trimoreal": ("Mordida Tripla", "pantano", 35, "sequencia", "Exatamente 3 mordidas, cada uma de um elemento (pântano, água, veneno).", "três cabeças mordem em sequência"),
    "mantarau": ("Lança-Filhotes", "vento", 30, "sequencia", "2 filhotes voam como flechas e voltam: 2 acertos e Marca.", "filhotes de arraia disparados"),
    "martelorroc": ("Jato Sônico", "pedra", 115, "carga", "Age primeiro; o estrondo dá Medo.", "o dragão some e o estrondo chega depois"),
    "jacarirrei": ("Rolo da Morte", "fogo", 110, "corpo", "Enraíza e queima.", "jacaré gira com o alvo na boca"),
    "pangolaco": ("Torre Blindada", "pedra", 0, "buff", "Escudo de 40% do HP e Reflexo 30%.", "escamas se fecham como torre"),
    "urubrasal": ("Chama Violeta", "fogo", 110, "raio", "Queimadura que dobra de dano no 3º turno.", "fogo violeta em espiral"),
    "teiurax": ("Corrida Ancestral", "floresta", 100, "carga", "Age primeiro e todos os aliados ganham velocidade.", "corrida tão rápida que vira borrão verde"),
    "trovaque": ("Tempestade Viva", "agua", 110, "chuva", "Paralisia 30% em todos e +50% em alvo Encharcado.", "raios caem por toda a arena"),
    "geodraco": ("Prisma Cortante", "pedra", 100, "raio", "Sangramento e Reflexo para o usuário.", "luz quebra em 7 raios de cristal"),
    "abissomante": ("Luz Hipnótica", "agua", 90, "raio", "Sono 50% e Marca.", "a lanterna gira e a tela escurece"),
    "rabiolorde": ("Rabiola de Fogo", "vento", 95, "sequencia", "3 cortes da rabiola, cada um pode queimar.", "rabiola em chamas chicoteia"),
    "templodraco": ("Ruína Desperta", "pedra", 105, "chuva", "Pilares caem; o time ganha Barreira.", "colunas do templo despencam"),
    "eclipsar": ("Eclipse Total", "pantano", 110, "area", "Cega todos e aplica Maldição.", "o sol negro cobre a arena"),
}

# ------------------------------------------------------------------ 5. combinações de espécie
# ([espécies ou linhas], nome do golpe em dupla, elemento, poder, efeito, animação)
# Funciona com qualquer forma da linha; quanto mais evoluídas, mais forte (+10% por forma acima da 1ª).
COMBOS = [
    (["brasoberano", "fornatatu"], "Fornalha Rolante", "fogo", 140, "Queima todos e quebra escudos.", "o tatu vira bola de fogo e é chutado pela raposa"),
    (["guarabraseiro", "asavulpe"], "Matilha de Fogo", "fogo", 140, "Medo e queimadura em todos.", "lobo e raposa correm em círculo de fogo"),
    (["botareu", "capivarao"], "Rio Encantado", "agua", 130, "Cura 30% o time e encharca os inimigos.", "rio rosa e verde atravessa a arena"),
    (["carapacal", "morsaglacio"], "Iceberg Blindado", "neve", 140, "Escudo no time e congela 30%.", "pinça ergue um iceberg e a morsa o empurra"),
    (["musgareu", "jabutita"], "Ilha Viva", "floresta", 130, "Time ganha DEF +40% e regenera 10% por 3 turnos.", "as costas dos dois viram uma ilha florida"),
    (["tucanopla", "colibrelio"], "Revoada Tropical", "vento", 140, "8 a 12 bicadas coloridas.", "bando de aves cruza a tela"),
    (["corujaurora", "constelobo"], "Noite Polar", "neve", 160, "Cega todos e o time ganha Foco.", "céu estrelado com aurora"),
    (["sucuriao", "cururei"], "Predador do Brejo", "pantano", 140, "Enraíza e envenena forte.", "sapo prende com a língua e a cobra enrola"),
    (["noctivento", "eclipsar"], "Asas da Meia-Noite", "pantano", 150, "Maldição e confusão em todos.", "morcegos e sombra cobrem tudo"),
    (["tamandurocha", "escarabrilho"], "Formigueiro Dourado", "pedra", 130, "Marca e sangramento.", "chão abre e cospe pedras douradas"),
    (["lebrevasta", "vendarisco"], "Corrida do Vento Branco", "neve", 130, "Os dois agem primeiro por 2 turnos.", "dois borrões branco e azul em zigue-zague"),
    (["vulcassoco", "titamurro"], "Dupla Pancada", "pedra", 160, "Atordoa 50% e quebra escudo.", "um segura o alvo, o outro soca"),
    (["maregolpe", "gelochute"], "Chute Glacial Duplo", "neve", 150, "Congela 40%.", "dois chutes giratórios em X de água e gelo"),
    (["carvalhaco", "silvanteon"], "Bosque Marcial", "floresta", 140, "Cura o time 20% e enraíza.", "o monge e o cervo fazem as árvores lutarem"),
    (["trovaque", "medusar"], "Tempestade Elétrica do Mar", "agua", 150, "Paralisia em todos e dano dobrado em Encharcados.", "água-viva acende e o dragão solta os raios"),
    (["rabiolorde", "ciclonarca"], "Festa no Céu", "vento", 150, "Tira buffs e queima.", "pipas de fogo no meio do tornado"),
    (["templodraco", "cronocasco"], "Era Antiga", "pedra", 170, "O inimigo perde a ação e o time cura 20%.", "templo e ampulheta brilham juntos"),
    (["heptarion", "*dragao"], "Revoada Dracônica", "neutro", 180, "Golpe com o elemento mais forte contra o alvo.", "o dragão lendário lidera uma revoada"),
]
REGRAS_CLASSE = [
    ("2 dragões em campo", "Sopro Duplo", "Os dois sopram juntos: poder 140 no melhor elemento de cada um."),
    ("dragão + lutador", "Montaria de Guerra", "O lutador salta das costas do dragão: poder 150 e atordoa 30%."),
    ("2 lutadores em campo", "Combo de Arena", "Cada golpe de lutador soma +15% ao próximo, até +60%."),
    ("2 insetos em campo", "Enxame Duplo", "10 a 14 acertos pequenos."),
    ("macho e fêmea da mesma espécie", "Laço de Família", "O próximo golpe de qualquer um dos dois tem +25% e cura 10%."),
    ("mesma linha, formas diferentes", "Mestre e Aprendiz", "A forma menor ganha +30% de ATK enquanto a maior estiver em campo."),
]


def montar_json():
    golpes = {}
    golpes.update(GERAIS)
    for cls, d in CLASSE.items():
        for k, v in d.items():
            if not k.startswith("_"):
                v = dict(v)
                v["classe"] = cls
                golpes[k] = v
    assin = {}
    for dono, (nome, el, poder, tipo, efeito, anim) in ASSINATURAS.items():
        gid = "assin_" + dono
        golpes[gid] = {"nome": nome, "elemento": el, "poder": poder, "faixa": "assinatura", "tipo": tipo,
                       "texto": efeito, "animacao": anim, "exclusivo": True, "dono": dono, "recarga": 2}
        assin[dono] = gid
    combos = []
    for esp, nome, el, poder, efeito, anim in COMBOS:
        combos.append({"especies": esp, "nome": nome, "elemento": el, "poder": poder, "texto": efeito,
                       "animacao": anim})
    return {"_comentario": "Expansão de golpes: ver golpes-expansao.md. Formato igual ao de jogo/data/golpes.json.",
            "estados_novos": {k: {"nome": v[0], "texto": v[1], "visual": v[2]} for k, v in ESTADOS.items()},
            "golpes": golpes, "assinaturas": assin, "combos_especie": combos,
            "combos_classe": [{"quando": a, "nome": b, "texto": c} for a, b, c in REGRAS_CLASSE]}


def montar_md(dados):
    o = ["# Expansão de golpes e efeitos (todas as criaturas)", "",
         "Gerado por `ferramentas/gerar_golpes_expansao.py`. Dados prontos em `golpes-expansao.json`,",
         "no mesmo formato de `jogo/data/golpes.json`. Não muda os golpes que já existem: só acrescenta.", "",
         "Resumo:", "",
         f"- **{len(ESTADOS)} estados novos** (o jogo hoje usa 5 nos golpes: queimadura, veneno, congelado, cego, atordoado)",
         f"- **{len(GERAIS)} golpes gerais novos** (6 por elemento e 4 neutros)",
         f"- **{sum(len(d) - 1 for d in CLASSE.values())} golpes de classe** (dragão, lutador, inseto)",
         f"- **{len(ASSINATURAS)} golpes-assinatura**, um por linha de espécie, aprendido na forma final",
         f"- **{len(COMBOS)} combinações de espécie** e **{len(REGRAS_CLASSE)} combinações de classe**", "",
         "## 1. Estados novos", "", "| Estado | O que faz | Como aparece |", "|---|---|---|"]
    o += [f"| {n} | {t} | {v} |" for n, t, v in ESTADOS.values()]
    o += ["", "Interações de elemento (deixam a batalha mais estratégica):", "",
          "- **Encharcado + golpe de Neve** → +25% (e Avalanche Branca +50%).",
          "- **Encharcado + golpe de Vento com choque** → +50% (Raio da Tempestade, Tempestade Viva).",
          "- **Enraizado + Chão de Lava** → dano dobrado.",
          "- **Envenenado + Lodo Eterno** → dano dobrado.",
          "- **Carga** guarda energia para o próximo golpe de Água ou Vento (+50%).", "",
          "## 2. Golpes gerais novos", "", "| Golpe | Elemento | Poder | Faixa | Efeito |", "|---|---|---|---|---|"]
    for v in GERAIS.values():
        o.append(f"| {v['nome']} | {v['elemento']} | {v['poder'] or '—'} | {v['faixa']} | {v['texto']} |")
    o += ["", "## 3. Golpes de classe", ""]
    for cls, d in CLASSE.items():
        o += [f"### {cls.capitalize()}", "", d["_regra"], "", "| Golpe | Elemento | Poder | Efeito |", "|---|---|---|---|"]
        o += [f"| {v['nome']} | {v['elemento']} | {v['poder'] or '—'} | {v['texto']} |" for k, v in d.items() if not k.startswith("_")]
        o.append("")
    o += ["## 4. Golpe-assinatura de cada linha", "",
          "Cada linha de espécie tem um golpe só dela, aprendido quando chega na **forma final** (linhas sem evolução",
          "aprendem no nível 30). Exclusivo: nenhum item ensina para outra espécie. Recarga de 2 turnos.", "",
          "| Forma final | Golpe | Elemento | Poder | Efeito | Animação |", "|---|---|---|---|---|---|"]
    for dono, (nome, el, poder, tipo, ef, anim) in ASSINATURAS.items():
        o.append(f"| {dono} | **{nome}** | {el} | {poder or '—'} | {ef} | {anim} |")
    o += ["", "## 5. Combinações de espécie", "",
          "Quando as duas espécies estão em campo juntas (qualquer forma da linha), aparece o botão de **golpe em dupla**.",
          "Usa a ação dos dois no turno e gasta o medidor de convergência como os combos que já existem.",
          "Cada forma acima da 1ª soma +10% ao poder. Pensado para a batalha estratégica 3x3.", "",
          "| Dupla | Golpe | Elemento | Poder | Efeito | Animação |", "|---|---|---|---|---|---|"]
    for esp, nome, el, poder, ef, anim in COMBOS:
        o.append(f"| {' + '.join(esp)} | **{nome}** | {el} | {poder} | {ef} | {anim} |")
    o += ["", "### Combinações de classe (valem para qualquer espécie da classe)", "", "| Quando | Golpe | Efeito |", "|---|---|---|"]
    o += [f"| {a} | **{b}** | {c} |" for a, b, c in REGRAS_CLASSE]
    o += ["", "## Pedido para o Claude do PC", "", "```",
          "Leia docs/briefings/golpes-expansao.md e implemente a expansão de golpes (só acrescentar, nada removido):",
          "1. Os estados novos em batalha.gd, cada um com ícone e cor no painel da criatura e teste.",
          "2. Os golpes gerais e de classe de docs/briefings/golpes-expansao.json em jogo/data/golpes.json, e distribua",
          "   em 'aprende' de cada espécie conforme o elemento (dragões aprendem os Sopros de todos os elementos).",
          "3. Os golpes-assinatura, ligados à forma final de cada linha (cadastre as espécies novas que faltam).",
          "4. As combinações de espécie e de classe junto das sinergias/convergências que já existem.",
          "5. Animação por tipo de golpe em efeitos_batalha; as assinaturas e combos com animação própria.",
          "6. Rode as 300 batalhas simuladas antes e depois e me mostre a taxa de vitória; ajuste poder se passar de 5 pontos.",
          "7. misticos testes, misticos prints, commit e push.", "```", ""]
    return "\n".join(o)


def main():
    dados = montar_json()
    os.makedirs(SAIDA, exist_ok=True)
    json.dump(dados, open(os.path.join(SAIDA, "golpes-expansao.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    open(os.path.join(SAIDA, "golpes-expansao.md"), "w", encoding="utf-8").write(montar_md(dados))
    print(f"{len(ESTADOS)} estados, {len(dados['golpes'])} golpes, {len(COMBOS)} combos de espécie")


if __name__ == "__main__":
    main()
