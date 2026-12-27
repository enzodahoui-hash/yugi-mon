class_name Jogador
extends RefCounted
## Estado completo do jogador e o save/load (GDD 9.1, 10, 12).

const CAMINHO_SAVE := "user://save.json"
## Onde o jogo salva. Os testes trocam para um arquivo próprio e nunca mexem no save real.
static var caminho_save := CAMINHO_SAVE
const VERSAO_SAVE := 1

var nome := "Aprendiz"
var genero := "menino"  # "menino" ou "menina": escolhe as artes do protagonista
var tom_pele := 0  # índice em Pele.TONS
var traje := "aprendiz"  # traje vestido (data/trajes.json); "aprendiz" = uniforme da Academia
var trajes: Array = []  # trajes comprados na loja (os básicos já vêm de graça)
var espiritos: Dictionary = {}  # id -> {"estrelas": 1..5} (Fase N)
var espiritos_equipados: Array = []  # ids, até Espiritos.espacos(); no máximo 1 lendário
var reliquias: Array = []  # [{uid, id, raridade, nivel}] (Fase N)
var talentos: Dictionary = {}  # Árvore Arcana: id_do_no -> true
var recomecos_usados := 0
var oficina: Array = ["picareta_comum", "moveis_comuns"]  # Mural da Oficina: ids comprados
var picareta_equipada := "picareta_comum"
var avisos: Array = []  # textos para o mundo mostrar (não vai para o save)
var nivel := 1
var xp := 0
var elemento_inicial := ""
var atributos := {"percepcao": 0, "arcano": 0, "sabedoria": 0, "vinculo": 0, "vigor": 0, "fortuna": 0, "lideranca": 0}
var pontos_livres := 0
var recomecos_atributos := 0  # o 1º recomeço dos atributos é grátis (Atributos)
var conquistas: Dictionary = {}  # id -> hora unix em que foi feita (Conquistas)
var titulo_ativo := ""  # id do título em uso ("" ou "nenhum" = sem título)
var inventario := Inventario.new()
var estabulo: Array[Mistico] = []
var time_ids: Array = []  # uids dos Místicos no time
var companheiro_uid := ""
var deck: Array = []
var reinos_conquistados: Array = []
var missoes: Dictionary = {}  # id -> {estado, progresso}
## Aprendizes (H5): [{id, posto, batalhas, vitorias, raids, emprestados: [uid], usos: {uid: n}}].
var aprendizes: Array = []
## Candidatos da vaga aberta (ids), guardados até a escolha.
var aprendizes_candidatos: Array = []
## uid -> hora (unix) em que o Místico devolvido pode ser emprestado de novo.
var emprestimo_espera: Dictionary = {}
## Raids (H6): fendas abertas por mapa, hora da próxima fenda, dia do pergaminho grátis e contadores.
var raid := {"fendas": {}, "proxima": {}, "gratis_dia": "", "feitas": 0, "vencidas": 0, "perfeitos": 0}
## Estado do mundo: posição, névoa revelada, pedras e arbustos (recarga em tempo real).
## Fase I (interiores): Insígnias do Reino (temas), aulas feitas por reino, vitórias contra alunos
## no pátio, a Liga do Reino (por tema: {vencida, melhor, semana}) e o museu. Ausentes = vazios.
var insignias: Array = []
var aulas_feitas: Dictionary = {}
var duelos_escola: Dictionary = {}
var liga: Dictionary = {}
var museu: Dictionary = {}
## Fase K: itens de tempo ativos (id -> segundos de jogo restantes), selo usado no arremesso automático
## e a expedição ({batedor, reino, inicio}). Ausentes = vazios / "cobre".
var efeitos: Dictionary = {}
var selo_padrao := "cobre"
var expedicao: Dictionary = {}
## Selos que a Vigília pode gastar: {usar: [ids], reserva: n}. Vazio = só Cobre, guardando 10 (ver Vigilia.escolha).
var vigilia_selos: Dictionary = {}
## Recompensas de nível já entregues depois do 50 (K9), para não dar duas vezes.
var recompensas_nivel: Array = []
## Fase M: a casa ({nivel, bau: {item: qtd}, moveis: [{id, comodo, x, y, giro}], inventario_moveis: {id: qtd},
## montado: {comodo: true}, ...}) e o Místico companheiro ({uid, amizade: {uid: pontos}, diario: {uid: {...}}}).
## Ausentes = Cabana com o baú vazio (os móveis padrão entram na primeira visita).
var casa: Dictionary = {}
var semana: Dictionary = {}  # Eventos (scripts/core/eventos.gd): carta da semana, Medalhas do Torneio
var festa: Dictionary = {}  # Festas (scripts/core/festas.gd): fichas, estrelas, missões, compras
var oficios: Dictionary = {}  # Ofícios da casa (scripts/core/oficios.gd): níveis, despensa, sementes, pratos, canteiros
var rotina: Dictionary = {}  # Rotina do Mago: presente do dia, sequência, desafios do dia (scripts/core/rotina.gd)
var companheiro: Dictionary = {}
var mundo := {"mapa": "reino_inicial", "x": -1, "y": -1, "revelado": "", "pedras": {}, "arbustos": {}, "tutorial_visto": false, "batalha_guiada_feita": false, "itens_vistos": {}}
## Diário do Mago: registro de tudo que o jogador fez.
var diario := {
	"batalhas": 0, "vitorias": 0, "derrotas": 0, "capturas": 0, "fugas": 0,
	"batidas_mineracao": 0, "aco_total": 0, "missoes_concluidas": 0, "tempo_jogo_s": 0.0,
	"especies_vistas": {}, "especies_capturadas": {},
	"cintilantes_vistos": {}, "cintilantes_capturados": {},  # por espécie
}


static func novo(p_nome: String, elemento: String, rng: RandomNumberGenerator) -> Jogador:
	Dados.garantir()
	var j := Jogador.new()
	j.nome = p_nome
	j.elemento_inicial = elemento
	var inicial := Mistico.criar(Dados.reinos.reinos[elemento].inicial, 5, rng)
	inicial.sortear_sexo(rng)
	j.adicionar_mistico(inicial, "Escolha inicial")
	j.time_ids = [inicial.uid]
	j.companheiro_uid = inicial.uid
	j.deck = ["furia_arcana", "escudo_runas", "bencao"]  # quase nenhuma carta no começo (tutorial)
	for c in j.deck:
		j.inventario.cartas[c] = j.inventario.cartas.get(c, 0) + 1
	# K2: itens básicos abundantes desde o começo
	j.inventario.adicionar("selo_cobre", 20)
	j.inventario.adicionar("pocao", 10)
	j.inventario.adicionar("reviver", 3)
	return j


## Equipa um golpe aprendido na posição `pos` (0 ou 1). Golpe novo é grátis; antigo gasta
## 1 Cristal de Reaprendizado. Retorna "" se deu certo, ou o motivo.
func equipar_golpe(m: Mistico, pos: int, gid: String) -> String:
	if not gid in m.golpes_aprendidos() or gid in m.golpes:
		return "Esse golpe não pode ser equipado."
	var gratis := m.golpe_novo(gid)
	if not gratis and not inventario.remover("cristal_reaprender"):
		return "Precisa de 1 Cristal de Reaprendizado (loja da escola ou pedras raras)."
	if not m.trocar_golpe(pos, gid):
		if not gratis:
			inventario.adicionar("cristal_reaprender")
		return "Não deu para trocar."
	m.ensinados_novos.erase(gid)
	return ""


## Põe uma carta na coleção e no deck.
func ganhar_carta(id: String) -> void:
	inventario.cartas[id] = int(inventario.cartas.get(id, 0)) + 1
	if deck.size() < deck_max() and deck.count(id) < MAX_COPIAS:  # deck cheio ou já com 2 iguais: a carta fica na coleção
		deck.append(id)


## Montar deck: o limite vem da classe do mago (deck_max em progressao.json).
const DECK_MIN := 3
const MAX_COPIAS := 2  # da mesma carta no deck (24/12)
const DECK_LIGA := 12  # nas ligas com limite de PM os dois lados levam 12 cartas


func deck_max() -> int:
	return int(classe().get("deck_max", 10)) + Atributos.deck_extra(self)


## Quantas cópias da carta estão fora do deck (na coleção).
func cartas_livres(id: String) -> int:
	return int(inventario.cartas.get(id, 0)) - deck.count(id)


## Põe uma carta da coleção no deck. Devolve "" ou o motivo.
func por_no_deck(id: String) -> String:
	if deck.size() >= deck_max():
		return "Deck cheio (%d cartas para %s)." % [deck_max(), classe().get("nome", "")]
	if cartas_livres(id) <= 0:
		return "Todas as suas cópias já estão no deck."
	if deck.count(id) >= MAX_COPIAS:
		return "No máximo %d cópias da mesma carta no deck." % MAX_COPIAS
	deck.append(id)
	return ""


func tirar_do_deck(id: String) -> String:
	if not id in deck:
		return "Essa carta não está no deck."
	if deck.size() <= DECK_MIN:
		return "O deck precisa de pelo menos %d cartas." % DECK_MIN
	deck.erase(id)
	return ""


## Deck das ligas de 1.000 e 2.000: as cartas marcadas com a estrela e, até completar 12, as primeiras do seu deck.
func deck_liga() -> Array:
	var r: Array = []
	for id in (diario.get("deck_liga", []) as Array) + deck:
		if r.size() < DECK_LIGA and r.count(id) < mini(MAX_COPIAS, deck.count(id)):
			r.append(id)
	return r


## Marca ou desmarca a carta do deck para a liga (todas as cópias dela).
func marcar_liga(id: String) -> void:
	var l: Array = diario.get_or_add("deck_liga", [])
	if id in l:
		while id in l:
			l.erase(id)
	else:
		for i in mini(MAX_COPIAS, deck.count(id)):
			l.append(id)


## Save antigo podia ter 3 ou mais cópias: as que passam de 2 voltam para a coleção.
func _limitar_copias() -> void:
	for i in range(deck.size() - 1, -1, -1):
		if deck.count(deck[i]) > MAX_COPIAS and deck.size() > DECK_MIN:
			deck.remove_at(i)


## Abre um envelope: o comum dá uma carta de elemento; o supremo, um golpe supremo que o
## jogador ainda não tem (se já tem todos, vira uma carta de elemento). Retorna o id da carta.
func abrir_envelope(suprema: bool) -> String:
	var opcoes: Array = []
	if suprema:
		for id in Dados.cartas_do_deck():
			if Dados.cartas[id].get("efeito", "") == "supremo" and not inventario.cartas.has(id):
				opcoes.append(id)
	if opcoes.is_empty():
		for id in Dados.cartas_do_deck():
			if (Dados.cartas[id].has("elemento") or Dados.cartas[id].get("efeito", "") == "oleo") and Dados.cartas[id].get("efeito", "") != "supremo":
				opcoes.append(id)
	var id: String = opcoes.pick_random()
	ganhar_carta(id)
	return id


func adicionar_mistico(m: Mistico, local := "") -> void:
	m.capturado_em = {"data": Time.get_datetime_string_from_system(false, true), "local": local}
	estabulo.append(m)
	var base := Progressao.especie_base(m.especie_id)
	inventario.adicionar(Progressao.chave_fragmento(m.especie_id), 3 * HoraEspecie.mult_fragmentos(m.especie_id) * Pocoes.mult_fragmentos(self))  # capturar dá fragmentos da espécie
	diario.especies_capturadas[base] = diario.especies_capturadas.get(base, 0) + 1
	if m.cintilante:
		diario.cintilantes_capturados[m.especie_id] = int(diario.cintilantes_capturados.get(m.especie_id, 0)) + 1
		inventario.adicionar(Pocoes.ORVALHO, int(Pocoes.cfg().orvalho.cintilante))
	if m.prismatica():
		diario["prismaticas"] = int(diario.get("prismaticas", 0)) + 1
	var iv_raro := Extraordinaria.aviso(m)  # duas marcas raras juntas
	if iv_raro.is_empty():
		iv_raro = Avaliacao.aviso_nova(self, m)  # IV raro merece festa
	else:
		diario["extraordinarias"] = int(diario.get("extraordinarias", 0)) + 1
	if not iv_raro.is_empty():
		avisos.append({"recompensa": iv_raro})
	Maestria.ao_capturar(self, base)


## Místicos do time (até 3), na ordem escolhida.
func time() -> Array[Mistico]:
	var r: Array[Mistico] = []
	for uid in time_ids:
		var m := buscar(uid)
		if m:
			r.append(m)
	return r


## Onde está a criatura que não pode lutar agora: "Com aprendiz", "Em expedição", "Em serviço da Guilda" ou "".
func onde_esta(uid: String) -> String:
	if Aprendizes.com_quem(self, uid) != "":
		return "Com aprendiz"
	if String(expedicao.get("batedor", "")) == uid:
		return "Em expedição"
	if Guilda.em_servico(self, uid):
		return "Em serviço da Guilda"
	if Ginasios.defendendo(self, uid):
		return "Defendendo um ginásio"
	return ""


## Aba Time: põe ou tira um Místico do time (máximo 3, mínimo 1). Devolve "" ou o motivo.
func alternar_time(uid: String) -> String:
	var m := buscar(uid)
	if m == null:
		return "Escolha um Místico."
	if uid in time_ids:
		if time_ids.size() <= 1:
			return "O time precisa de pelo menos 1 Místico."
		time_ids.erase(uid)
		return ""
	if Aprendizes.com_quem(self, uid) != "":
		return "%s está treinando com um aprendiz." % m.nome_exibido()
	if String(expedicao.get("batedor", "")) == uid:
		return "%s está em expedição." % m.nome_exibido()
	if Guilda.em_servico(self, uid):
		return "%s está num serviço da Guilda." % m.nome_exibido()
	if Ginasios.defendendo(self, uid):
		return "%s está defendendo um ginásio." % m.nome_exibido()
	if time_ids.size() >= 3:
		return "Time cheio: tire alguém antes."
	time_ids.append(uid)
	return ""


## Time cheio: `entra` toma o lugar de `sai`, na mesma posição da fila. "" ou o motivo.
func trocar_no_time(sai: String, entra: String) -> String:
	var i := time_ids.find(sai)
	if i < 0 or entra in time_ids or buscar(entra) == null:
		return "Escolha quem entra e quem sai."
	time_ids.remove_at(i)
	var e := alternar_time(entra)  # as mesmas travas: aprendiz, expedição, guilda, ginásio
	if e != "":
		time_ids.insert(i, sai)
		return e
	time_ids.erase(entra)
	time_ids.insert(i, entra)
	return ""


## Botão "Os 3 mais fortes": os 3 mais fortes (PM) que estão livres, o mais forte em 1º.
func time_automatico() -> void:
	var livres := estabulo.filter(func(m): return onde_esta(m.uid) == "")
	livres.sort_custom(func(a, b): return a.pm() > b.pm())
	time_ids.clear()
	for m in livres.slice(0, 3):
		time_ids.append(m.uid)


## Põe este Místico do time na frente (é o primeiro a entrar na batalha).
func por_na_frente(uid: String) -> void:
	if uid in time_ids:
		time_ids.erase(uid)
		time_ids.insert(0, uid)


## Coloca automaticamente no time os melhores Místicos até completar 3.
func completar_time() -> void:
	var resto := estabulo.filter(func(m): return not m.uid in time_ids and onde_esta(m.uid) == "")
	resto.sort_custom(func(a, b): return a.pm() > b.pm())
	for m in resto:
		if time_ids.size() >= 3:
			break
		time_ids.append(m.uid)


## Itens de cura usados fora da batalha (bolsa e tela da criatura).
const CURA_ITENS := {"pocao": 50, "super_pocao": 150}


## Usa uma Poção, Super Poção ou Pena de Retorno em um Místico.
## Devolve "" se deu certo ou o motivo de não ter usado (o item não é gasto).
func usar_cura(id: String, m: Mistico) -> String:
	if m == null:
		return "Escolha um Místico."
	var nome_item: String = Dados.itens.get(id, {}).get("nome", id)
	if id == "reviver":
		if m.hp > 0:
			return "%s não está caído." % m.nome_exibido()
		if not inventario.remover(id):
			return "Você não tem %s." % nome_item
		m.hp = maxi(1, m.hp_max / 2)
		return ""
	if not CURA_ITENS.has(id):
		return "%s não se usa em um Místico." % nome_item
	if m.hp >= m.hp_max:
		return "%s já está com o HP cheio." % m.nome_exibido()
	if not inventario.remover(id):
		return "Você não tem %s." % nome_item
	m.hp = mini(m.hp_max, m.hp + int(CURA_ITENS[id]))
	return ""


## Escolhe o item certo para curar este Místico (o mais barato que resolve).
func melhor_cura(m: Mistico) -> String:
	if m.hp <= 0:  # a Pena devolve metade da vida; sem ela, qualquer poção levanta
		for id in ["reviver", "super_pocao", "pocao"]:
			if inventario.quantidade(id) > 0:
				return id
		return ""
	if m.hp >= m.hp_max:
		return ""
	var falta := m.hp_max - m.hp
	if falta > 50 and inventario.quantidade("super_pocao") > 0:
		return "super_pocao"
	for id in ["pocao", "super_pocao"]:
		if inventario.quantidade(id) > 0:
			return id
	return ""


## Fim de luta (regra do dono, 24/12): quem caiu continua caído até uma poção; quem ficou de pé descansa e volta
## inteiro. Duelo contra mago é treino: ninguém sai caído. Devolve quem ficou no chão.
static func depois_da_luta(time_lutou: Array, treino := false) -> Array:
	var caidas: Array = []
	for m in time_lutou:
		if not m is Mistico:
			continue
		if treino or not m.caido():
			m.hp = m.hp_max
		else:
			caidas.append(m)
	return caidas


func caidas() -> Array:
	return estabulo.filter(func(m): return m.caido())


## O que gastaria para levantar estas criaturas: {item: quantas}. Falta item = levanta só as primeiras.
func conta_reanimar(lista: Array) -> Dictionary:
	var r := {}
	var falta := lista.size()
	for id in ["reviver", "super_pocao", "pocao"]:
		var n := mini(falta, inventario.quantidade(id))
		if n > 0:
			r[id] = n
			falta -= n
	return r


## Levanta as criaturas caídas, uma por item, na ordem da lista. Devolve quantas levantaram.
func reanimar(lista: Array) -> int:
	var n := 0
	for m in lista:
		if m.caido() and usar_cura(melhor_cura(m), m) == "":
			n += 1
	return n


func curar_time() -> void:
	for m in estabulo:
		m.hp = m.hp_max


func buscar(uid: String) -> Mistico:
	for m in estabulo:
		if m.uid == uid:
			return m
	return null


## Fase de vida do protagonista (GDD 2.2): ele cresce conforme sobe de nível.
static func fase_por_nivel(n: int) -> String:
	if n >= 50:
		return "mestre"
	if n >= 30:
		return "formado"
	if n >= 15:
		return "adolescente"
	return "crianca"


func fase_vida() -> String:
	return fase_por_nivel(nivel)


## Identificador das artes do protagonista (gênero + fase de vida).
static func id_arte(p_genero: String, fase: String) -> String:
	return "protagonista_%s_%s" % [p_genero, fase]


## Nome da folha de sprites do mapa (arte/mapa/<nome>.png) para a fase atual.
## Com um traje vestido (e com arte), a folha do traje; senão a do uniforme da fase de vida.
func sprite_mapa() -> String:
	if traje != "aprendiz" and traje_tem_arte(traje, genero):
		return "traje_%s_%s" % [traje, genero]
	return uniforme_mapa()


## Folha do uniforme da fase de vida. Fase ainda sem folha usa a anterior que existe, nunca o mago provisório.
func uniforme_mapa() -> String:
	var fases := ["crianca", "adolescente", "formado", "mestre"]
	for i in range(fases.find(fase_vida()), -1, -1):
		var id := id_arte(genero, fases[i])
		if ResourceLoader.exists("res://arte/mapa/%s.png" % id):
			return id
	return id_arte(genero, "crianca")


## Caminho do retrato com a expressão pedida (neutro, feliz, determinado, surpreso).
## Os retratos são do uniforme (os trajes só têm a folha do mapa).
func caminho_retrato(expressao := "neutro") -> String:
	return "res://arte/personagens/%s_%s.png" % [id_arte(genero, fase_vida()), expressao]


# ---------------------------------------------------------------- trajes

static func traje_tem_arte(id: String, p_genero: String) -> bool:
	return id == "aprendiz" or ResourceLoader.exists("res://arte/mapa/traje_%s_%s.png" % [id, p_genero])


func possui_traje(id: String) -> bool:
	return int(Dados.trajes.get(id, {}).get("preco", -1)) == 0 or id in trajes


## Compra um traje da loja. Devolve "" se deu certo ou o motivo.
func comprar_traje(id: String) -> String:
	var t: Dictionary = Dados.trajes.get(id, {})
	if t.is_empty():
		return "Traje desconhecido."
	if possui_traje(id):
		return "Você já tem este traje."
	var preco := int(t.preco)
	if preco < 0:
		return String(t.get("origem", "Este traje só vem como recompensa de raid."))
	if not traje_tem_arte(id, genero):
		return "Este traje ainda não tem desenho para %s." % genero
	if not inventario.gastar_aco(preco):
		return "Faltam %d de Aço Negro." % (preco - inventario.aco_negro)
	trajes.append(id)
	return ""


## Espelho Mágico: troca a aparência a qualquer hora. Sem arte do traje no novo corpo, volta ao uniforme.
func mudar_aparencia(p_genero: String, p_tom: int) -> void:
	genero = p_genero if p_genero in ["menino", "menina"] else genero
	tom_pele = maxi(0, p_tom)
	if not traje_tem_arte(traje, genero):
		traje = "aprendiz"


func vestir_traje(id: String) -> String:
	if not possui_traje(id):
		return "Você ainda não tem este traje."
	if not traje_tem_arte(id, genero):
		return "Este traje ainda não tem desenho para %s." % genero
	traje = id
	return ""


func classe() -> Dictionary:
	return Progressao.classe_do_mago(nivel)


func dar_xp(q: int) -> int:
	var subiu := 0
	xp += q
	while nivel < int(Dados.progressao.mago.nivel_max) and xp >= Progressao.xp_para_nivel_mago(nivel):
		xp -= Progressao.xp_para_nivel_mago(nivel)
		nivel += 1
		subiu += 1
		pontos_livres += int(Dados.progressao.mago.pontos_atributo_por_nivel)
		_recompensa_de_nivel()
	if subiu > 0:
		TorreSemFim.dar_marcos(self)
		var t := Espiritos.verificar_presente(self)
		if t != "":
			avisos.append(t)
		for b in BausEspirito.verificar(self):  # do nível 20 em diante, cada nível dá um baú
			avisos.append({"bau": b})
	return subiu


## K9: depois do nível 50, a cada 5 níveis, uma recompensa simbólica (uma vez por nível).
func _recompensa_de_nivel() -> void:
	if nivel <= 50 or nivel % 5 != 0 or nivel in recompensas_nivel:
		return
	recompensas_nivel.append(nivel)
	var r: Dictionary = Dados.progressao.get("recompensa_5_niveis", {})
	for id in r:
		if id == "essencia_arcana":
			inventario.essencia_arcana += int(r[id])
		else:
			inventario.adicionar(id, int(r[id]))


func to_dict() -> Dictionary:
	var est: Array = []
	for m in estabulo:
		est.append(m.to_dict())
	return {
		"versao": VERSAO_SAVE, "nome": nome, "genero": genero, "tom_pele": tom_pele, "traje": traje, "trajes": trajes, "espiritos": espiritos, "espiritos_equipados": espiritos_equipados, "reliquias": reliquias, "talentos": talentos, "recomecos_usados": recomecos_usados, "oficina": oficina, "picareta_equipada": picareta_equipada, "nivel": nivel, "xp": xp, "elemento_inicial": elemento_inicial,
		"atributos": atributos, "pontos_livres": pontos_livres, "recomecos_atributos": recomecos_atributos, "conquistas": conquistas, "titulo_ativo": titulo_ativo, "inventario": inventario.to_dict(),
		"estabulo": est, "time_ids": time_ids, "companheiro_uid": companheiro_uid, "deck": deck,
		"reinos_conquistados": reinos_conquistados, "missoes": missoes, "diario": diario, "mundo": mundo,
		"aprendizes": aprendizes, "aprendizes_candidatos": aprendizes_candidatos, "emprestimo_espera": emprestimo_espera, "raid": raid,
		"insignias": insignias, "aulas_feitas": aulas_feitas, "duelos_escola": duelos_escola, "liga": liga, "museu": museu,
		"efeitos": efeitos, "selo_padrao": selo_padrao, "expedicao": expedicao, "vigilia_selos": vigilia_selos, "recompensas_nivel": recompensas_nivel, "casa": casa, "rotina": rotina, "festa": festa, "semana": semana, "oficios": oficios, "companheiro": companheiro,
	}


static func from_dict(d: Dictionary) -> Jogador:
	var j := Jogador.new()
	j.nome = d.nome
	j.genero = String(d.get("genero", "menino"))
	j.tom_pele = int(d.get("tom_pele", 0))
	j.traje = String(d.get("traje", "aprendiz"))
	j.trajes = Array(d.get("trajes", []))
	for k in d.get("espiritos", {}):
		var rl: Array = []
		for u in d.espiritos[k].get("reliquias", []):
			rl.append(String(u))
		j.espiritos[String(k)] = {"estrelas": clampi(int(d.espiritos[k].get("estrelas", 1)), 1, 5), "copias": maxi(0, int(d.espiritos[k].get("copias", 0))), "reliquias": rl}
	for k in d.get("talentos", {}):
		if bool(d.talentos[k]):
			j.talentos[String(k)] = true
	j.recomecos_usados = int(d.get("recomecos_usados", 0))
	for k in d.get("oficina", []):
		if not String(k) in j.oficina:
			j.oficina.append(String(k))
	j.picareta_equipada = String(d.get("picareta_equipada", "picareta_comum"))
	for r in d.get("reliquias", []):
		j.reliquias.append({"uid": String(r.uid), "id": String(r.id), "raridade": String(r.raridade), "nivel": int(r.get("nivel", 1))})
	for k in d.get("espiritos_equipados", []):
		if j.espiritos.has(String(k)):
			j.espiritos_equipados.append(String(k))
	j.nivel = int(d.nivel)
	j.xp = int(d.xp)
	j.elemento_inicial = d.elemento_inicial
	for k in d.atributos:
		j.atributos[k] = int(d.atributos[k])
	j.pontos_livres = int(d.get("pontos_livres", 0))
	j.recomecos_atributos = int(d.get("recomecos_atributos", 0))
	j.conquistas = (d.get("conquistas", {}) as Dictionary).duplicate()
	j.titulo_ativo = String(d.get("titulo_ativo", ""))
	j.inventario = Inventario.from_dict(d.inventario)
	for md in d.estabulo:
		j.estabulo.append(Mistico.from_dict(md))
	j.time_ids = d.time_ids
	j.companheiro_uid = d.companheiro_uid
	j.deck = d.deck
	j._limitar_copias()
	j.reinos_conquistados = d.reinos_conquistados
	j.missoes = d.missoes
	for k in d.diario:
		j.diario[k] = d.diario[k]
	for k in d.get("mundo", {}):
		j.mundo[k] = d.mundo[k]
	if not d.get("mundo", {}).has("itens_vistos"):  # save antigo: a Mochila marca tudo como visto ao abrir
		j.mundo.erase("itens_vistos")
	for a in d.get("aprendizes", []):
		var n := Aprendizes.novo(String(a.get("id", "")))
		for k in a:
			n[k] = a[k]
		n.posto = int(n.posto)
		j.aprendizes.append(n)
	j.aprendizes_candidatos = d.get("aprendizes_candidatos", [])
	for k in d.get("raid", {}):
		j.raid[k] = d.raid[k]
	j.insignias = (d.get("insignias", []) as Array).duplicate()
	j.aulas_feitas = (d.get("aulas_feitas", {}) as Dictionary).duplicate(true)
	j.duelos_escola = (d.get("duelos_escola", {}) as Dictionary).duplicate()
	j.liga = (d.get("liga", {}) as Dictionary).duplicate(true)
	j.museu = (d.get("museu", {}) as Dictionary).duplicate(true)
	for k in d.get("efeitos", {}):
		j.efeitos[k] = float(d.efeitos[k])
	j.selo_padrao = String(d.get("selo_padrao", "cobre"))
	if not j.selo_padrao in Captura.SELOS:
		j.selo_padrao = "cobre"
	j.expedicao = (d.get("expedicao", {}) as Dictionary).duplicate()
	j.vigilia_selos = (d.get("vigilia_selos", {}) as Dictionary).duplicate(true)
	for n in d.get("recompensas_nivel", []):
		j.recompensas_nivel.append(int(n))
	j.casa = (d.get("casa", {}) as Dictionary).duplicate(true)
	j.rotina = (d.get("rotina", {}) as Dictionary).duplicate(true)
	j.festa = (d.get("festa", {}) as Dictionary).duplicate(true)
	j.semana = (d.get("semana", {}) as Dictionary).duplicate(true)
	j.oficios = (d.get("oficios", {}) as Dictionary).duplicate(true)
	j.companheiro = (d.get("companheiro", {}) as Dictionary).duplicate(true)
	for uid in d.get("emprestimo_espera", {}):
		j.emprestimo_espera[uid] = int(d.emprestimo_espera[uid])
	return j


static var travado := false  # entrou um jogo de arquivo (LevarSave): nada grava por cima até ele ser carregado


func salvar(caminho := "") -> bool:
	if travado:
		return false
	if caminho == "":
		caminho = caminho_save
	# grava ao lado e só então troca: energia que cai no meio nunca corta o save bom
	var novo_arq := caminho + ".tmp"
	var texto := JSON.stringify(to_dict(), "\t")
	var f := FileAccess.open(novo_arq, FileAccess.WRITE)
	if f == null:
		return false
	var gravou := f.store_string(texto)
	f.close()
	if not gravou or not _inteiro(novo_arq):
		return false
	_guardar_copia(caminho)
	var de := ProjectSettings.globalize_path(novo_arq)
	var para := ProjectSettings.globalize_path(caminho)
	if DirAccess.rename_absolute(de, para) == OK:
		return true
	return DirAccess.copy_absolute(de, para) == OK  # antivírus segurando o arquivo: copia por cima; o .tmp inteiro fica de reserva


## Cópias de segurança do save: `.c1` (a mais nova) a `.c3`, com pelo menos COPIA_S segundos entre elas.
const COPIAS := 3
const COPIA_S := 1200
static var recuperado := ""  # aviso para o mundo mostrar quando o save quebrado foi trocado por uma cópia


## Save que terminou de ser gravado acaba em "}".
static func _inteiro(caminho: String) -> bool:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null or f.get_length() < 2:
		return false
	f.seek_end(-1)
	return f.get_8() == 125


static func _guardar_copia(caminho: String, ja := false) -> void:
	if not FileAccess.file_exists(caminho) or not _inteiro(caminho):
		return
	var c1 := caminho + ".c1"
	if not ja and FileAccess.file_exists(c1) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(c1) < COPIA_S:
		return
	for i in range(COPIAS, 1, -1):
		if FileAccess.file_exists("%s.c%d" % [caminho, i - 1]):
			_copiar("%s.c%d" % [caminho, i - 1], "%s.c%d" % [caminho, i])
	_copiar(caminho, c1)


static func _copiar(de: String, para: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(de), ProjectSettings.globalize_path(para))


static func tem_save() -> bool:
	return FileAccess.file_exists(caminho_save) or FileAccess.file_exists(caminho_save + ".tmp")


## Antes de um jogo novo: o antigo fica guardado em `.antigo`.
static func guardar_antigo() -> void:
	if FileAccess.file_exists(caminho_save):
		_copiar(caminho_save, caminho_save + ".antigo")


static func _ler(caminho: String) -> Variant:
	if not FileAccess.file_exists(caminho) or not _inteiro(caminho):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return d if d is Dictionary else null


## Ajuste único de 25/12 (Progressao.baixar_sem_luta). O save de antes fica em `.antes_de_baixar`.
static func _baixar_sem_luta(j: Jogador, caminho: String) -> Jogador:
	var r := Progressao.baixar_sem_luta(j)
	if int(r.baixou) > 0:
		_copiar(caminho, caminho + ".antes_de_baixar")
		var n := int(r.baixou)
		var sub := "1 criatura sem luta desceu de nível" if n == 1 else "%d criaturas sem luta desceram de nível" % n
		if int(r.po) > 0:
			sub += "\nVoltaram %s de Pó Arcano" % Rotina.milhar(int(r.po))
		j.avisos.append({"recompensa": ["po_arcano", "Hora de treinar!", sub, "#ffcc33"]})
	return j


static func carregar(caminho := "") -> Jogador:
	travado = false
	if caminho == "":
		caminho = caminho_save
	var d = _ler(caminho)
	if d != null:
		return _baixar_sem_luta(from_dict(d), caminho)
	# save cortado (ou sumido no meio da troca): vale o que ia entrar ou a cópia mais nova; o quebrado fica em `.quebrado`
	var existe := FileAccess.file_exists(caminho)
	if existe:
		_copiar(caminho, caminho + ".quebrado")
	elif not FileAccess.file_exists(caminho + ".tmp"):
		return null
	for fim in [".tmp", ".c1", ".c2", ".c3"]:
		d = _ler(caminho + fim)
		if d != null:
			var t: int = FileAccess.get_modified_time(caminho + fim) + int(Time.get_time_zone_from_system().bias) * 60
			var quando := Time.get_datetime_dict_from_unix_time(t)
			recuperado = "Seu jogo salvo estava danificado: voltamos à cópia de %02d/%02d às %02d:%02d" % [quando.day, quando.month, quando.hour, quando.minute]
			_copiar(caminho + fim, caminho)
			return _baixar_sem_luta(from_dict(d), caminho)
	return null
