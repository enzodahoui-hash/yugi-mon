class_name Missoes
extends RefCounted
## Motor de missões: progresso por eventos e entrega de recompensas.

static var dados: Dictionary = {}


static func garantir() -> void:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/missoes.json"))


static func def(id: String) -> Dictionary:
	garantir()
	return dados.missoes.get(id, {})


static func iniciar(j: Jogador, id: String) -> void:
	if id == "" or j.missoes.has(id):
		return
	j.missoes[id] = {"estado": "ativa", "progresso": 0}


static func ativas(j: Jogador) -> Array:
	var r: Array = []
	for id in j.missoes:
		if j.missoes[id].estado == "ativa":
			r.append(id)
	return r


## Registra um evento (capturar, vencer, minerar_batidas, coletar, nivel_mago).
## Retorna os ids das missões que ficaram prontas para entregar.
static func registrar(j: Jogador, tipo: String, qtd := 1) -> Array:
	var prontas: Array = []
	for id in ativas(j):
		var obj: Dictionary = def(id).objetivo
		if obj.tipo != tipo:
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
		j.inventario.cartas[c] = j.inventario.cartas.get(c, 0) + int(r.cartas[c])
		j.deck.append(c)
		partes.append("carta %s" % Dados.cartas[c].nome)
	if int(r.get("xp_mago", 0)) > 0:
		j.dar_xp(int(r.xp_mago))
		partes.append("%d XP" % r.xp_mago)
	iniciar(j, m.get("proxima", ""))
	registrar(j, "nivel_mago")
	return ", ".join(partes)
