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
		j.inventario.aco_negro += int(r.aco_negro)
		partes.append("%d Aço Negro" % r.aco_negro)
	if r.has("essencia_arcana"):
		j.inventario.essencia_arcana += int(r.essencia_arcana)
		partes.append("%d Essência Arcana" % r.essencia_arcana)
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
	return ", ".join(partes)
