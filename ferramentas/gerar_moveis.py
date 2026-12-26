"""Catálogo de móveis da casa (Fase M6): jogo/data/moveis.json.

Cada móvel usa um sprite que já existe em jogo/arte/mapa/obj_int_*.png (a pegada em tiles sai da largura do
sprite). 10 categorias, preço de 30 a 40.000 Aço Negro (vender devolve 50%). Campos:
  nome, sprite, categoria, preco, w (largura em tiles), acao (o que acontece ao interagir), bau (capacidade do
  armazém), chao (tapete: fica por baixo e não bloqueia), parede (só na faixa da parede do fundo), conjunto
  (5 do mesmo conjunto em casa dão um título), elemento (o companheiro prefere os do seu elemento),
  oficio (móvel de um Ofício da casa: chega com o nó do Mural e só depois aparece na loja),
  companheiro (móvel do Místico companheiro), bonus (móveis de luxo; descrição em "bonus_texto").

Uso: python ferramentas/gerar_moveis.py
"""
import io
import json
import os

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(RAIZ, "jogo", "arte", "mapa")
SAIDA = os.path.join(RAIZ, "jogo", "data", "moveis.json")

CATEGORIAS = [
    ["camas", "Camas"], ["mesas", "Mesas e assentos"], ["estantes", "Estantes e livros"], ["baus", "Baús"],
    ["cozinha", "Cozinha e alquimia"], ["plantas", "Plantas e jardim"], ["luzes", "Luzes e lareiras"],
    ["decoracao", "Decoração e troféus"], ["companheiro", "Companheiro"], ["luxo", "Arcano de luxo"],
]

# id: (sprite sem "obj_int_", nome, categoria, preço, extras)
M = {
    # camas
    "cama_simples": ("casa_cama_simples", "Cama simples", "camas", 120, {"acao": "cama", "conjunto": "cabana"}),
    "cama_dossel": ("casa_cama_dossel", "Cama de dossel", "camas", 2400, {"acao": "cama", "conjunto": "arcano"}),
    "cama_real": ("moveis_cama_dossel", "Cama real de veludo", "camas", 6000, {"acao": "cama"}),
    "beliche": ("escola_2_beliche", "Beliche da Academia", "camas", 450, {"acao": "cama"}),
    "leito_cura": ("cura_leito", "Leito do curandeiro", "camas", 900, {"acao": "cama"}),
    "almofada_meditacao": ("cura_almofada_meditacao", "Almofada de meditação", "camas", 180, {"chao": True}),
    "poltrona_pele": ("neve_poltrona_pele", "Poltrona de pele", "camas", 700, {"conjunto": "gelo", "elemento": "neve"}),
    # mesas e assentos
    "mesa_redonda": ("casa_mesa_redonda", "Mesa redonda", "mesas", 90, {"acao": "diario", "conjunto": "cabana"}),
    "mesa_jantar": ("casa_mesa_jantar", "Mesa de jantar", "mesas", 600, {"conjunto": "cabana"}),
    "banco_madeira": ("casa_banco_madeira", "Banco de madeira", "mesas", 60, {"conjunto": "cabana"}),
    "banquinho": ("casa_banquinho", "Banquinho", "mesas", 30, {"conjunto": "cabana"}),
    "poltrona": ("casa_poltrona", "Poltrona", "mesas", 350, {"conjunto": "cabana"}),
    "poltrona_arcana": ("arcana_poltrona", "Poltrona arcana", "mesas", 900, {"conjunto": "biblioteca"}),
    "mesa_leitura": ("arcana_mesa_leitura", "Mesa de leitura", "mesas", 800, {"acao": "diario", "conjunto": "biblioteca"}),
    "mesa_jogo": ("cartas_mesa_jogo", "Mesa de cartas", "mesas", 700, {"acao": "cartas"}),
    "cadeira_vermelha": ("fogo_cadeira_vermelha", "Cadeira vermelha", "mesas", 260, {"conjunto": "fornalha", "elemento": "fogo"}),
    "poltrona_concha": ("agua_poltrona_concha", "Poltrona de concha", "mesas", 420, {"conjunto": "mares", "elemento": "agua"}),
    "tronco_assento": ("floresta_tronco_assento", "Tronco-assento", "mesas", 120, {"conjunto": "bosque", "elemento": "floresta"}),
    "cadeira_raiz": ("pantano_cadeira_raiz", "Cadeira de raiz", "mesas", 220, {"conjunto": "brejo", "elemento": "pantano"}),
    "cadeira_pedra": ("pedra_cadeira_pedra", "Cadeira de pedra", "mesas", 240, {"conjunto": "rocha", "elemento": "pedra"}),
    "mesa_pedra": ("pedra_mesa_pedra", "Mesa de pedra", "mesas", 520, {"conjunto": "rocha", "elemento": "pedra"}),
    "banco_barco": ("pantano_banco_barco", "Banco-barco", "mesas", 300, {"conjunto": "brejo", "elemento": "pantano"}),
    "mesa_taverna": ("taverna_mesa_redonda", "Mesa de taverna", "mesas", 380, {}),
    "cadeira_balanco": ("creche_cadeira_balanco", "Cadeira de balanço", "mesas", 480, {}),
    # estantes e livros
    "estante_arcana": ("casa_estante_arcana", "Estante arcana", "estantes", 750, {"acao": "livros", "conjunto": "biblioteca"}),
    "estante_livros": ("moveis_estante_livros", "Estante de livros", "estantes", 500, {"acao": "livros", "conjunto": "biblioteca"}),
    "estante_rodas": ("arcana_estante_rodas", "Estante com rodinhas", "estantes", 650, {"acao": "livros", "conjunto": "biblioteca"}),
    "pilha_tomos": ("arcana_pilha_tomos", "Pilha de tomos", "estantes", 150, {"conjunto": "biblioteca"}),
    "atril_livro": ("arcana_atril_livro", "Atril com livro", "estantes", 400, {"acao": "livros", "conjunto": "biblioteca"}),
    "guarda_roupa": ("casa_guarda_roupa", "Guarda-roupa", "estantes", 680, {"acao": "guarda_roupa", "conjunto": "cabana"}),
    "criado_mudo": ("casa_criado_mudo", "Criado-mudo", "estantes", 140, {"conjunto": "cabana"}),
    "estante_mapas": ("observatorio_estante_mapas", "Estante de mapas", "estantes", 900, {"conjunto": "estelar"}),
    "estante_gelo": ("neve_estante_gelo", "Estante de gelo", "estantes", 650, {"conjunto": "gelo", "elemento": "neve"}),
    "estante_barco": ("agua_estante_barco", "Estante de barco", "estantes", 600, {"conjunto": "mares", "elemento": "agua"}),
    "comoda_gavetas": ("alquimista_comoda_gavetas", "Cômoda de gavetas", "estantes", 420, {}),
    # baús (armazém)
    "bau_madeira": ("casa_bau_madeira", "Baú de Madeira", "baus", 200, {"bau": 10, "acao": "bau"}),
    "bau_reforcado": ("casa_bau_reforcado", "Baú Reforçado", "baus", 800, {"bau": 20, "acao": "bau"}),
    "bau_arcano": ("casa_bau_arcano", "Baú Arcano", "baus", 4000, {"bau": 40, "acao": "bau"}),
    "bau_lendario": ("fendas_bau_dourado", "Baú Lendário", "baus", 20000, {"bau": 100, "acao": "bau"}),
    # cozinha e alquimia
    "fogao": ("casa_fogao", "Fogão a lenha", "cozinha", 500, {"conjunto": "cabana"}),
    "balcao": ("casa_balcao", "Balcão", "cozinha", 380, {"conjunto": "cabana"}),
    "prateleira_potes": ("casa_prateleira_potes", "Prateleira de potes", "cozinha", 160, {"parede": True, "conjunto": "cabana"}),
    "barril_agua": ("casa_barril_agua", "Barril de água", "cozinha", 70, {"conjunto": "cabana"}),
    "bancada_alquimia": ("casa_bancada_alquimia", "Bancada de alquimia", "cozinha", 2500, {"acao": "alquimia"}),
    "fogao_arcano": ("casa_fogao_arcano", "Fogão Arcano", "cozinha", 1800, {"acao": "cozinha", "oficio": "cozinha", "luz": "#ffb060"}),
    "bigorna_runica": ("casa_bigorna_runica", "Bigorna Rúnica", "cozinha", 2200, {"acao": "forja", "oficio": "forja"}),
    "caldeirao": ("alquimista_caldeirao", "Caldeirão", "cozinha", 900, {"acao": "alquimia"}),
    "alambique": ("alquimista_alambique", "Alambique", "cozinha", 1200, {}),
    "estante_pocoes": ("alquimista_estante_pocoes", "Estante de poções", "cozinha", 800, {}),
    "cesta_frutas": ("alquimista_cesta_frutas", "Cesta de frutas", "cozinha", 90, {}),
    "varal_ervas": ("casa_varal_ervas", "Varal de ervas", "cozinha", 110, {"parede": True, "conjunto": "cabana"}),
    # plantas e jardim
    "vasos_flores": ("casa_vasos_flores", "Vasos de flores", "plantas", 80, {"conjunto": "cabana"}),
    "canteiro": ("casa_canteiro", "Canteiro de frutas", "plantas", 600, {"acao": "horta"}),
    "regador": ("casa_regador", "Regador", "plantas", 40, {}),
    "muda_vaso": ("floresta_muda_vaso", "Muda no vaso", "plantas", 120, {"conjunto": "bosque", "elemento": "floresta"}),
    "vaso_flores_floresta": ("floresta_vaso_flores", "Vaso florido", "plantas", 150, {"conjunto": "bosque", "elemento": "floresta"}),
    "pedra_musgo": ("floresta_pedra_musgo", "Pedra com musgo", "plantas", 130, {"conjunto": "bosque", "elemento": "floresta"}),
    "planta_carnivora": ("pantano_planta_carnivora", "Planta carnívora", "plantas", 450, {"conjunto": "brejo", "elemento": "pantano"}),
    "canteiro_ervas": ("cura_canteiro_ervas", "Canteiro de ervas", "plantas", 380, {"acao": "horta"}),
    "vaso_coral": ("agua_vaso_coral", "Vaso de coral", "plantas", 260, {"conjunto": "mares", "elemento": "agua"}),
    "escola_planta": ("escola_1_planta", "Planta da Academia", "plantas", 100, {}),
    # luzes e lareiras
    "lareira_pequena": ("casa_lareira_pequena", "Lareira pequena", "luzes", 450, {"acao": "lareira", "luz": "#ffb060", "conjunto": "cabana"}),
    "lareira_runas": ("casa_lareira_runas", "Lareira de runas", "luzes", 3200, {"acao": "lareira", "luz": "#b090ff", "conjunto": "arcano"}),
    "lampada_cristal": ("arcana_lampada_cristal", "Lâmpada de cristal", "luzes", 600, {"luz": "#a0d8ff", "conjunto": "biblioteca"}),
    "candelabro": ("moveis_candelabro", "Candelabro", "luzes", 350, {"luz": "#ffd080"}),
    "abajur_cogumelo": ("floresta_abajur_cogumelo", "Abajur de cogumelo", "luzes", 280, {"luz": "#c0ff90", "conjunto": "bosque", "elemento": "floresta"}),
    "braseiro_fogo": ("fogo_braseiro", "Braseiro", "luzes", 400, {"luz": "#ff8040", "conjunto": "fornalha", "elemento": "fogo"}),
    "lanterna_fogo": ("fogo_lanterna", "Lanterna de brasa", "luzes", 200, {"luz": "#ffa050", "conjunto": "fornalha", "elemento": "fogo"}),
    "braseiro_azul": ("neve_braseiro_azul", "Braseiro azul", "luzes", 520, {"luz": "#80c8ff", "conjunto": "gelo", "elemento": "neve"}),
    "lampada_gelo": ("neve_lampada_cristal", "Lâmpada de gelo", "luzes", 450, {"luz": "#c0e8ff", "conjunto": "gelo", "elemento": "neve"}),
    "lanterna_corda": ("pantano_lanterna_corda", "Lanterna de corda", "luzes", 240, {"luz": "#d0ff80", "conjunto": "brejo", "elemento": "pantano"}),
    "lampiao_pedra": ("pedra_lampiao", "Lampião de pedra", "luzes", 300, {"luz": "#ffd080", "conjunto": "rocha", "elemento": "pedra"}),
    "lampada_agua": ("agua_lampada_cristal", "Lâmpada de maré", "luzes", 450, {"luz": "#80e0ff", "conjunto": "mares", "elemento": "agua"}),
    # decoração e troféus
    "tapete_estrelas": ("casa_tapete_estrelas", "Tapete de estrelas", "decoracao", 300, {"chao": True, "conjunto": "arcano"}),
    "tapete_runas": ("alquimista_tapete_runas", "Tapete de runas", "decoracao", 650, {"chao": True, "conjunto": "arcano"}),
    "tapete_academia": ("escola_2_tapete", "Tapete da Academia", "decoracao", 250, {"chao": True}),
    "trofeus": ("casa_trofeus", "Estante de troféus", "decoracao", 1500, {"acao": "trofeus"}),
    "vitrine_cristal": ("casa_vitrine_cristal", "Vitrine de cristal", "decoracao", 1800, {"acao": "vitrine", "conjunto": "arcano"}),
    "vitrine_redoma": ("casa_vitrine_redoma", "Vitrine com redoma", "decoracao", 2200, {"acao": "vitrine", "conjunto": "arcano"}),
    "globo": ("casa_globo", "Globo dos reinos", "decoracao", 700, {"conjunto": "estelar"}),
    "telescopio": ("casa_telescopio", "Telescópio", "decoracao", 1600, {"acao": "telescopio", "conjunto": "estelar"}),
    "esfera_armilar": ("observatorio_esfera_armilar", "Esfera armilar", "decoracao", 1900, {"conjunto": "estelar"}),
    "estatua_dragao": ("fogo_estatua_dragao", "Estátua de dragão", "decoracao", 2600, {"conjunto": "fornalha", "elemento": "fogo"}),
    "estatua_coruja": ("floresta_estatua_coruja", "Estátua de coruja", "decoracao", 900, {"conjunto": "bosque", "elemento": "floresta"}),
    "estatua_sapo": ("pantano_estatua_sapo", "Estátua de sapo", "decoracao", 700, {"conjunto": "brejo", "elemento": "pantano"}),
    "estatua_golem": ("pedra_estatua_golem", "Estátua de golem", "decoracao", 1400, {"conjunto": "rocha", "elemento": "pedra"}),
    "boneco_neve": ("neve_boneco_neve", "Boneco de neve", "decoracao", 160, {"conjunto": "gelo", "elemento": "neve"}),
    "ancora": ("agua_ancora", "Âncora", "decoracao", 380, {"conjunto": "mares", "elemento": "agua"}),
    "estandarte_fogo": ("fogo_estandarte", "Estandarte do Fogo", "decoracao", 300, {"parede": True, "conjunto": "fornalha", "elemento": "fogo"}),
    "estandarte_estrela": ("fendas_estandarte_estrela", "Estandarte da estrela", "decoracao", 900, {"parede": True}),
    "quadro_dragao": ("museu_quadro_dragao", "Quadro de dragão", "decoracao", 1200, {"parede": True}),
    "mural_academia": ("escola_3_mural", "Mural da Academia", "decoracao", 400, {"parede": True}),
    "relogio": ("moveis_relogio", "Relógio de pêndulo", "decoracao", 800, {}),
    "armadura": ("ferreiro_armadura", "Armadura antiga", "decoracao", 1300, {}),
    "bigorna": ("ferreiro_bigorna", "Bigorna", "decoracao", 650, {"elemento": "metal"}),
    # companheiro
    "caminha": ("creche_caminha", "Caminha", "companheiro", 150, {"companheiro": "cama"}),
    "comedouro": ("creche_cocho", "Comedouro", "companheiro", 120, {"companheiro": "comer"}),
    "bola": ("creche_bola", "Bola e novelo", "companheiro", 50, {"companheiro": "brincar", "chao": True}),
    "caixa_brinquedos": ("creche_bau_brinquedos", "Caixa de brinquedos", "companheiro", 260, {"companheiro": "brincar"}),
    "ninho_estabulo": ("creche_ninho", "Ninho do Estábulo", "companheiro", 250, {"acao": "estabulo"}),
    "aquario": ("moveis_aquario", "Aquário", "companheiro", 1100, {"companheiro": "cama", "elemento": "agua"}),
    "poleiro": ("floresta_casa_passaro", "Poleiro", "companheiro", 380, {"companheiro": "cama", "elemento": "vento"}),
    "toca_fogo": ("fogo_cesto_cristais", "Toca de brasas", "companheiro", 520, {"companheiro": "cama", "elemento": "fogo"}),
    "ninho_gelo": ("neve_bau_gelo", "Ninho de gelo", "companheiro", 520, {"companheiro": "cama", "elemento": "neve"}),
    "pedra_nenufar": ("pantano_pedra_nenufar", "Pedra de nenúfar", "companheiro", 420, {"companheiro": "cama", "elemento": "pantano"}),
    "cristal_ambar": ("pedra_cristal_ambar", "Cristal de âmbar", "companheiro", 480, {"companheiro": "cama", "elemento": "pedra"}),
    "regua_altura": ("creche_regua_altura", "Régua de altura", "companheiro", 90, {"parede": True}),
    # arcano de luxo (bônus pequenos, só com o móvel colocado em casa)
    "fonte_mana": ("cura_fonte_cristal", "Fonte de Mana", "luxo", 18000, {"bonus": "fonte_mana", "luz": "#a0e0ff",
                   "bonus_texto": "Cura o time inteiro ao entrar em casa."}),
    "relogio_astral": ("observatorio_relogio_lunar", "Relógio Astral", "luxo", 12000, {"bonus": "relogio_astral",
                       "bonus_texto": "Mostra as fendas de raid abertas e a recarga dos totens."}),
    "arvore_cristal": ("joalheria_arvore_cristal", "Árvore de Cristal", "luxo", 25000, {"bonus": "arvore_cristal", "luz": "#c0a0ff",
                       "bonus_texto": "Dá 1 fragmento de evolução por dia (de um Místico do time)."}),
    "altar_elemental": ("fendas_pedestal_selo", "Altar Elemental", "luxo", 30000, {"bonus": "altar_elemental",
                        "bonus_texto": "+10% de XP para os Místicos do elemento do dia."}),
    "telescopio_dourado": ("observatorio_telescopio", "Telescópio Dourado", "luxo", 22000, {"bonus": "telescopio_dourado",
                           "bonus_texto": "Mostra 1 espécie rara do dia e onde rastreá-la."}),
    "ovo_dragao": ("museu_ovo_lendario", "Ovo de Dragão", "luxo", 40000, {"bonus": "",
                   "bonus_texto": "Enfeite raro (também vem de raids 5★). Sem bônus."}),
    # móveis com função (Fase O, seção 4; ações em ui/moveis_ui.gd)
    "aquario_vivo": ("casa_aquario_vivo", "Aquário Vivo", "companheiro", 6500, {"acao": "aquario", "elemento": "agua", "luz": "#80f0e0"}),
    "poleiro_vivo": ("casa_poleiro", "Poleiro Vivo", "companheiro", 3800, {"acao": "poleiro", "elemento": "vento"}),
    "lareira_pedra": ("casa_lareira", "Lareira de pedra", "luzes", 4200, {"acao": "lareira", "luz": "#ffb060"}),
    "piano_encantado": ("casa_piano_encantado", "Piano Encantado", "decoracao", 9000, {"acao": "piano"}),
    "caixa_musica": ("casa_caixa_musica", "Caixa de Música", "decoracao", 3400, {"acao": "caixa_musica"}),
    "banheira": ("casa_banheira", "Banheira de espuma", "decoracao", 5200, {"acao": "banho"}),
    "parede_trofeus": ("casa_parede_trofeus", "Parede de Troféus", "decoracao", 4800, {"acao": "parede_trofeus"}),
    "estante_espiritos": ("casa_estante_espiritos", "Estante dos Espíritos", "estantes", 7000, {"acao": "estante_espiritos"}),
    "mesa_duelo": ("casa_mesa_duelo", "Mesa de Duelo", "mesas", 8000, {"acao": "duelo_mesa"}),
    "mesa_alquimia": ("casa_mesa_alquimia", "Mesa de alquimia", "cozinha", 3600, {"acao": "alquimia"}),
    "espelho_magico": ("casa_espelho_magico", "Espelho Mágico", "decoracao", 3000, {"acao": "espelho"}),
    "relogio_arcano": ("casa_relogio_arcano", "Relógio Arcano", "decoracao", 5600, {"acao": "agenda"}),
    "tapete_voador": ("casa_tapete_voador", "Tapete Voador", "luxo", 25000, {"acao": "tapete_voador", "bonus_texto": "Voa da sua casa para qualquer reino já aberto."}),
    "bau_grande": ("casa_bau_grande", "Baú de Viagem", "baus", 3000, {"bau": 30, "acao": "bau"}),
    "luneta": ("vento_telescopio", "Luneta de latão", "decoracao", 3000, {"acao": "telescopio"}),
    # conjunto Rústico
    "rustico_cama": ("moveis2_rustico_cama", "Cama rústica", "camas", 900, {"acao": "cama", "conjunto": "rustico"}),
    "rustico_mesa": ("moveis2_rustico_mesa", "Mesa rústica", "mesas", 520, {"acao": "diario", "conjunto": "rustico"}),
    "rustico_cadeira": ("moveis2_rustico_cadeira", "Cadeira rústica", "mesas", 180, {"conjunto": "rustico"}),
    "rustico_sofa": ("moveis2_rustico_sofa", "Sofá xadrez", "mesas", 850, {"conjunto": "rustico"}),
    "rustico_estante": ("moveis2_rustico_estante", "Estante rústica", "estantes", 700, {"acao": "livros", "conjunto": "rustico"}),
    "rustico_armario": ("moveis2_rustico_armario", "Armário rústico", "decoracao", 950, {"acao": "guarda_roupa", "conjunto": "rustico"}),
    "rustico_relogio": ("moveis2_rustico_decoracao", "Relógio rústico", "decoracao", 600, {"conjunto": "rustico"}),
    "rustico_luminaria": ("moveis2_rustico_luminaria", "Luminária rústica", "luzes", 380, {"luz": "#ffdf9a", "conjunto": "rustico"}),
    "rustico_tapete": ("moveis2_rustico_tapete", "Tapete xadrez", "decoracao", 420, {"chao": True, "conjunto": "rustico"}),
    # conjunto Real
    "real_cama": ("moveis2_real_cama", "Cama do Rei", "camas", 9500, {"acao": "cama", "conjunto": "real"}),
    "real_mesa": ("moveis2_real_mesa", "Mesa real", "mesas", 5200, {"acao": "diario", "conjunto": "real"}),
    "real_cadeira": ("moveis2_real_cadeira", "Cadeira real", "mesas", 2600, {"conjunto": "real"}),
    "real_sofa": ("moveis2_real_sofa", "Sofá de veludo", "mesas", 6000, {"conjunto": "real"}),
    "real_estante": ("moveis2_real_estante", "Estante real", "estantes", 5400, {"acao": "livros", "conjunto": "real"}),
    "real_armario": ("moveis2_real_armario", "Armário real", "decoracao", 6400, {"acao": "guarda_roupa", "conjunto": "real"}),
    "real_relogio": ("moveis2_real_decoracao", "Relógio real", "decoracao", 4600, {"conjunto": "real"}),
    "real_luminaria": ("moveis2_real_luminaria", "Luminária de rubi", "luzes", 3200, {"luz": "#ff9a70", "conjunto": "real"}),
    "real_tapete": ("moveis2_real_tapete", "Tapete real", "decoracao", 4000, {"chao": True, "conjunto": "real"}),
    # Festa do Inverno Estrelado: só se troca por Fichas da Festa (data/eventos.json); o preço é o da venda (metade)
    "inverno_arvorezinha": ("inverno_arvorezinha", "Arvorezinha enfeitada", "decoracao", 1600, {"conjunto": "inverno", "festa": "inverno", "luz": "#ffd98a", "elemento": "neve"}),
    "inverno_globo": ("inverno_globo", "Globo de neve", "decoracao", 1400, {"conjunto": "inverno", "festa": "inverno", "elemento": "neve"}),
    "inverno_presentes": ("inverno_presentes", "Pilha de presentes", "decoracao", 900, {"conjunto": "inverno", "festa": "inverno"}),
    "inverno_poltrona": ("inverno_poltrona", "Poltrona da Nevasca", "mesas", 1300, {"conjunto": "inverno", "festa": "inverno", "elemento": "neve"}),
    "inverno_tapete": ("inverno_tapete", "Tapete das Estrelas", "decoracao", 1100, {"conjunto": "inverno", "festa": "inverno", "chao": True}),
    "inverno_boneco": ("inverno_boneco", "Boneco de neve que não derrete", "decoracao", 900, {"conjunto": "inverno", "festa": "inverno", "elemento": "neve"}),
    "inverno_lanterna": ("inverno_lanterna", "Lanterna de gelo", "luzes", 700, {"conjunto": "inverno", "festa": "inverno", "luz": "#ffe6a0", "elemento": "neve"}),
    "inverno_guirlanda": ("inverno_guirlanda", "Guirlanda de pinho", "decoracao", 800, {"conjunto": "inverno", "festa": "inverno", "parede": True}),
    # Festa das Pipas (março): só se troca por Fichas da Festa
    "pipas_quadro": ("pipas_quadro", "Pipa na parede", "decoracao", 900, {"conjunto": "pipas", "festa": "pipas", "parede": True}),
    "pipas_varal": ("pipas_varal", "Varal de bandeirinhas", "decoracao", 700, {"conjunto": "pipas", "festa": "pipas", "parede": True}),
    "pipas_catavento": ("pipas_catavento", "Cata-vento de Aerília", "decoracao", 1200, {"conjunto": "pipas", "festa": "pipas", "elemento": "vento"}),
    "pipas_vaso": ("pipas_vaso", "Ipê de vaso", "decoracao", 800, {"conjunto": "pipas", "festa": "pipas", "elemento": "floresta"}),
    "pipas_tapete": ("pipas_tapete", "Tapete do Céu Aberto", "decoracao", 1100, {"conjunto": "pipas", "festa": "pipas", "chao": True}),
    "pipas_rede": ("pipas_rede", "Rede de descanso", "mesas", 1400, {"conjunto": "pipas", "festa": "pipas", "elemento": "vento"}),
    # Torneio da Escola: só se troca por Medalhas do Torneio (data/semana.json); o preço é o da venda (metade)
    "torneio_taca": ("torneio_taca", "Taça do Torneio", "decoracao", 1500, {"festa": "torneio"}),
    "torneio_vitrine": ("torneio_vitrine", "Vitrine de Medalhas", "decoracao", 1900, {"festa": "torneio"}),
    "torneio_estandarte": ("torneio_estandarte", "Estandarte do Campeão", "decoracao", 900, {"festa": "torneio", "parede": True}),
    "torneio_boneco": ("torneio_boneco", "Boneco de treino", "decoracao", 1100, {"festa": "torneio"}),
    # Guilda: só se troca por Brasões (data/guilda.json)
    "guilda_quadro": ("guilda_quadro", "Cartaz de Procurado", "decoracao", 1000, {"festa": "guilda", "parede": True}),
    "guilda_estandarte": ("guilda_estandarte", "Estandarte da Guilda", "decoracao", 1200, {"festa": "guilda", "parede": True}),
    # Circuito dos Magos: vem ao chegar à divisão (data/circuito.json)
    "circuito_estandarte_vela": ("circuito_estandarte_vela", "Estandarte da Vela", "decoracao", 100, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_lanterna": ("circuito_estandarte_lanterna", "Estandarte da Lanterna", "decoracao", 200, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_runa": ("circuito_estandarte_runa", "Estandarte da Runa", "decoracao", 300, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_grimorio": ("circuito_estandarte_grimorio", "Estandarte do Grimório", "decoracao", 400, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_cristal": ("circuito_estandarte_cristal", "Estandarte de Cristal", "decoracao", 500, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_estrela": ("circuito_estandarte_estrela", "Estandarte da Estrela", "decoracao", 600, {"festa": "circuito", "parede": True}),
    "circuito_estandarte_eclipse": ("circuito_estandarte_eclipse", "Estandarte do Eclipse", "decoracao", 700, {"festa": "circuito", "parede": True}),
    # marco do nível 45 do mago (data/torre_sem_fim.json)
    "torre_estandarte": ("torre_estandarte", "Estandarte da Torre", "decoracao", 800, {"festa": "marco", "parede": True}),
}

CONJUNTOS = {"cabana": "Aconchego da Cabana", "arcano": "Arcano Clássico", "biblioteca": "Biblioteca Arcana",
             "estelar": "Gabinete Estelar", "fornalha": "Fornalha", "gelo": "Gelo Eterno", "mares": "Sete Mares",
             "inverno": "Inverno Estrelado", "pipas": "Céu de Pipas", "rustico": "Rústico", "real": "Real", "bosque": "Bosque Vivo", "brejo": "Brejo Encantado", "rocha": "Coração da Rocha"}


def largura(sprite):
    arq = os.path.join(ARTE, "obj_int_" + sprite + ".png")
    if not os.path.exists(arq):
        raise SystemExit("falta a arte " + arq)
    return max(1, min(3, int(round(Image.open(arq).size[0] / 16.0))))


# Quanto o preço-base da tabela vira na loja (pedido do dono, 23/12: encarecer sem mexer no ganho). As faixas acompanham os
# nós de Móveis do Mural (gerar_oficina.py, 'moveis_ate'). A revenda continua metade do preço-base: senão vender daria lucro.
FAIXAS = [(500, 3), (1500, 4), (5000, 6), (20000, 8), (10 ** 9, 10)]


def preco_loja(base):
    return base * next(x for ate, x in FAIXAS if base <= ate)


def main():
    moveis = {}
    for mid, (spr, nome, cat, preco, extra) in M.items():
        m = {"nome": nome, "sprite": "obj_int_" + spr, "categoria": cat, "preco": preco, "w": largura(spr)}
        if "festa" not in extra:  # os de festa não se compram com Aço
            m["preco"] = preco_loja(preco)
        m["venda"] = preco // 2
        m.update(extra)
        moveis[mid] = m
    dados = {"_comentario": "GERADO por ferramentas/gerar_moveis.py (Fase M6). 'venda' é quanto a loja paga de volta.",
             "categorias": CATEGORIAS, "conjuntos": CONJUNTOS, "conjunto_minimo": 5, "moveis": moveis}
    with io.open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dados, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("ok: %d móveis em %d categorias" % (len(moveis), len(CATEGORIAS)))


if __name__ == "__main__":
    main()
