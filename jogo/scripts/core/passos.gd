class_name Passos
extends RefCounted
## Um sistema novo por vez (C6): cada um abre num nível, com uma frase, uma tarefa curta e um prêmio. Só o primeiro
## passo aberto aparece; o seguinte espera a tarefa dele. Dados em data/passos.json.
## Save: Jogador.mundo.passos {feitos: {id: true}, tinha: {id: true}, visto: id, abriu: {tela: true},
## luta: quantas lutas o mago tinha quando fechou o último passo}.

## Lutas entre um sistema novo e o próximo (F21): dá tempo de usar um antes de conhecer outro.
const LUTAS_ENTRE := 3

static var _lista: Array = []


static func lista() -> Array:
	if _lista.is_empty():
		_lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/passos.json")).passos
	return _lista


static func passo(id: String) -> Dictionary:
	for p in lista():
		if p.id == id:
			return p
	return {}


## Save sem a marca (de antes desta regra, ou criado já num nível alto): o que já passou conta como feito e o que
## já estava aberto continua aberto. Não dá prêmio nem tira nada.
static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.has("passos"):
		var e := {"feitos": {}, "tinha": {}, "visto": "", "abriu": {}}
		var novo := j.nivel <= 1 and int(j.diario.get("batalhas", 0)) == 0
		if not novo:
			for p in lista():
				if j.nivel >= int(p.get("antes", p.nivel)):
					e.tinha[p.id] = true
				if j.nivel >= int(p.nivel) or e.tinha.has(p.id):
					e.feitos[p.id] = true
		j.mundo["passos"] = e
	return j.mundo.passos


## O sistema está liberado para este mago? (nível, ou já usava antes da regra)
static func aberto(j: Jogador, id: String) -> bool:
	return j.nivel >= int(passo(id).nivel) or bool(estado(j).tinha.get(id, false))


## O passo que o jogador tem para fazer agora ({} = nenhum, ou ainda faltam lutas desde o anterior).
static func atual(j: Jogador) -> Dictionary:
	var e := estado(j)
	if e.has("luta") and int(j.diario.get("batalhas", 0)) < int(e.luta) + LUTAS_ENTRE:
		return {}
	for p in lista():
		if j.nivel >= int(p.nivel) and not e.feitos.has(p.id):
			return p
	return {}


## Primeira vez que o passo aparece: entrega o que a tarefa pede. Devolve true só nessa vez.
static func apresentar(j: Jogador, p: Dictionary) -> bool:
	var e := estado(j)
	if String(e.visto) == String(p.id):
		return false
	e.visto = p.id
	for it in p.get("presente", []):
		_dar(j, it)
	return true


static func abriu(j: Jogador, tela: String) -> void:
	estado(j).abriu[tela] = true


static func feita(j: Jogador, p: Dictionary) -> bool:
	match String(p.id):
		"rotina":
			return not Rotina.presente_disponivel(j, Rotina.agora())
		"totem":
			return int(j.diario.get("totens_girados", 0)) > 0
		"baus":
			return BausMundo.total(j) > 0
		"pocoes":
			return int(j.diario.get("pocoes_feitas", 0)) > 0
		"armadura":
			return Armadura.no_corpo(j).size() >= 2
		"arvore":
			return not j.talentos.is_empty()
		"raid":
			return int(j.raid.get("vencidas", 0)) > 0
		"semana" when Eventos.desligado:
			return true  # sem calendário não há o que visitar
		"ermo":
			return bool(Ermo.estado(j).visitou)
		"guilda":
			return bool(Guilda.estado(j).aberta)
	return bool(estado(j).abriu.get(String(p.get("tela", p.id)), false))


## Fecha o passo e dá o prêmio. Devolve o texto do prêmio.
static func concluir(j: Jogador, p: Dictionary) -> String:
	estado(j).feitos[p.id] = true
	estado(j)["luta"] = int(j.diario.get("batalhas", 0))
	for it in p.premio:
		_dar(j, it)
	return Rotina.texto_itens(p.premio)


static func _dar(j: Jogador, it: Array) -> void:
	if String(it[0]) == "essencia_mistica":
		j.inventario.essencia_mistica += int(it[1])
	else:
		Rotina.dar(j, String(it[0]), int(it[1]))
