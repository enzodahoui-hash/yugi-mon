class_name Missoes
extends RefCounted
## Motor de missões: progresso por eventos e entrega de recompensas.

static var dados: Dictionary = {}


static func garantir() -> void:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/missoes.json"))
		# M2: pedidos dos moradores das capitais (gerados por ferramentas/gerar_mapas_reinos.py)
		if FileAccess.file_exists("res://data/pedidos.json"):
			var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/pedidos.json"))
			if p is Dictionary:
				dados.missoes.merge(p.get("pedidos", {}))
		dados.missoes.merge(_gerar_jornada())


## Avisos de missões da Jornada entregues sozinhas (a tela mostra e limpa).
static var avisos: Array = []

## Ordem das etapas de cada reino: chegar, conhecer a escola, capturar, vencer.
const ETAPAS_JORNADA := ["1", "escola", "2", "3"]


## Jornada dos Reinos: para cada reino, 3 missões que se entregam sozinhas
## (chegar ao reino, capturar do tipo dele, vencer do tipo dele), com recompensas variadas.
static func _gerar_jornada() -> Dictionary:
	var r := {}
	var reinos: Dictionary = Dados.reinos.get("reinos", {})
	var carta_do: Dictionary = {}
	for c in Dados.cartas_do_deck():
		var cd: Dictionary = Dados.cartas[c]
		if String(cd.get("raridade", "")) == "rara" and cd.get("elemento") != null:
			carta_do[String(cd.elemento)] = c
	for tema in reinos:
		var nome: String = reinos[tema].nome
		var el: String = Dados.nome_elemento(tema)
		var base := {"giver": "jornada", "giver_nome": "Jornada", "auto": true, "reino": tema}
		var m1 := base.duplicate()
		m1.merge({"titulo": "Rumo a " + nome, "texto": "Atravesse o Portão dos Reinos e chegue a %s." % nome,
			"objetivo": {"tipo": "visitar_reino", "quantidade": 1, "elemento": tema},
			"recompensa": {"aco_negro": 150, "xp_mago": 120, "itens": {"pocao": 3, "fragmento_minerio": 5}}})
		var m2 := base.duplicate()
		var rec2 := {"aco_negro": 200, "xp_mago": 160, "itens": {"selo_prata": 2, "super_pocao": 2}}
		if carta_do.has(tema):
			rec2["cartas"] = {carta_do[tema]: 1}
		m2.merge({"titulo": "Vínculos de " + el, "texto": "Capture 3 Místicos do tipo %s. Eles vivem na grama alta de %s." % [el, nome],
			"objetivo": {"tipo": "capturar", "quantidade": 3, "elemento": tema}, "recompensa": rec2})
		var m3 := base.duplicate()
		m3.merge({"titulo": "Desafio de " + nome, "texto": "Vença 5 batalhas contra Místicos do tipo %s." % el,
			"objetivo": {"tipo": "vencer", "quantidade": 5, "elemento": tema},
			"recompensa": {"aco_negro": 400, "essencia_arcana": 10, "xp_mago": 250,
				"itens": {"selo_ouro": 1, "cristal_reaprender": 1, "carta_aleatoria": 1, "reviver": 2}}})
		var me := base.duplicate()
		var escola: String = String(Interiores.escola(tema).get("nome", "Escola de " + el))
		me.merge({"titulo": "Matrícula: " + escola, "texto": "Entre na %s, em %s, e conheça o saguão." % [escola, nome],
			"objetivo": {"tipo": "visitar_escola", "quantidade": 1, "elemento": tema},
			"recompensa": {"aco_negro": 200, "essencia_arcana": 5, "xp_mago": 150, "itens": {"cristal_reaprender": 1, "pocao": 2}}})
		r["jornada_%s_escola" % tema] = me
		r["jornada_%s_1" % tema] = m1
		r["jornada_%s_2" % tema] = m2
		r["jornada_%s_3" % tema] = m3
	return r


## Liga a próxima missão da Jornada, na ordem de reinos do jogador. Começa depois da 1ª captura.
static func atualizar_jornada(j: Jogador) -> void:
	garantir()
	if not j.missoes.has("m01_primeira_captura") or String(j.missoes.m01_primeira_captura.estado) != "concluida":
		return
	for id in j.missoes:
		if String(id).begins_with("jornada_") and String(j.missoes[id].estado) != "concluida":
			return  # já tem uma em andamento
	var ordem: Array = Campanha.ordem_reinos(j.elemento_inicial) if Dados.reinos.nemesis.has(j.elemento_inicial) else Dados.reinos.reinos.keys()
	for tema in ordem:
		for n in ETAPAS_JORNADA:
			var id := "jornada_%s_%s" % [tema, n]
			if not j.missoes.has(id):
				iniciar(j, id)
				return


static func def(id: String) -> Dictionary:
	garantir()
	return dados.missoes.get(id, {})


static func iniciar(j: Jogador, id: String) -> void:
	if id == "" or j.missoes.has(id):
		return
	j.missoes[id] = {"estado": "ativa", "progresso": 0}


## Quem entrega a missão ("ozne" ou "escola_<reino>") e o nome dele para o HUD.
static func giver(id: String) -> String:
	return String(def(id).get("giver", "ozne"))


static func nome_giver(id: String) -> String:
	return String(def(id).get("giver_nome", "Ozne"))


static func ativas(j: Jogador) -> Array:
	var r: Array = []
	for id in j.missoes:
		if j.missoes[id].estado == "ativa":
			r.append(id)
	return r


## Falta só uma batida para fechar a missão da mina do começo do jogo?
static func ultima_batida(j: Jogador) -> bool:
	var e = j.missoes.get("m02_aco_negro")
	return e is Dictionary and String(e.get("estado", "")) == "ativa" and int(e.get("progresso", 0)) == int(def("m02_aco_negro").objetivo.quantidade) - 1


## Registra um evento (capturar, vencer, minerar_batidas, coletar, nivel_mago).
## "elementos" são os do Místico envolvido: missões com objetivo.elemento só contam
## quando ele é desse elemento. Retorna os ids das missões que ficaram prontas.
static func registrar(j: Jogador, tipo: String, qtd := 1, elementos: Array = []) -> Array:
	var prontas: Array = []
	for id in ativas(j):
		var obj: Dictionary = def(id).objetivo
		if obj.tipo != tipo:
			continue
		if obj.has("elemento") and not obj.elemento in elementos:
			continue
		if tipo == "nivel_mago":
			j.missoes[id].progresso = j.nivel
		else:
			j.missoes[id].progresso += qtd
		if j.missoes[id].progresso >= int(obj.quantidade):
			j.missoes[id].progresso = int(obj.quantidade)
			j.missoes[id].estado = "pronta"
			prontas.append(id)
	Cronica.registrar(j, tipo, qtd, elementos)  # a história também anda com capturas, vitórias, coletas e batidas
	# as da Jornada se entregam sozinhas e já ligam a próxima
	var auto: Array = prontas.filter(func(x): return bool(def(x).get("auto", false)))
	for id in auto:
		prontas.erase(id)
		var rec := entregar(j, id)
		avisos.append("Jornada concluída: %s! %s" % [def(id).titulo, rec])
		atualizar_jornada(j)
		for nova in ativas(j):
			if String(nova).begins_with("jornada_") and j.missoes[nova].progresso == 0:
				avisos.append("Nova etapa da Jornada: %s" % def(nova).titulo)
	return prontas


## Entrega a missão: aplica recompensas e inicia a próxima. Retorna texto da recompensa.
static func entregar(j: Jogador, id: String) -> String:
	if not j.missoes.has(id) or j.missoes[id].estado != "pronta":
		return ""
	var m := def(id)
	var r: Dictionary = m.recompensa
	var partes: Array = []
	j.missoes[id].estado = "concluida"
	j.diario.missoes_concluidas += 1
	if r.has("aco_negro"):
		var aco := roundi(int(r.aco_negro) * Espiritos.mult(j, "missao"))
		j.inventario.aco_negro += aco
		partes.append("%d Aço Negro" % aco)
	partes.append("%d Seiva Arcana" % Talentos.premiar(j, "missao"))
	if r.has("essencia_arcana"):
		var ess := roundi(int(r.essencia_arcana) * (Espiritos.mult(j, "missao") + Espiritos.bonus(j, "essencia")))
		j.inventario.essencia_arcana += ess
		partes.append(Rotina.conta(ess, "Gema Arcana"))
	for it in r.get("itens", {}):
		j.inventario.adicionar(it, int(r.itens[it]))
		partes.append("%d× %s" % [r.itens[it], Dados.itens[it].nome])
	for c in r.get("cartas", {}):
		for _i in int(r.cartas[c]):
			j.ganhar_carta(c)
		partes.append("carta %s" % Dados.cartas[c].nome)
	if int(r.get("xp_mago", 0)) > 0:
		Colecao.dar_xp_mago(j, int(r.xp_mago))
		partes.append("%d XP" % r.xp_mago)
	iniciar(j, m.get("proxima", ""))
	registrar(j, "nivel_mago")
	if not bool(m.get("auto", false)):
		atualizar_jornada(j)
	return ", ".join(partes)
