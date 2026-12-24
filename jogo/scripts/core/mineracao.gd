class_name PedraMineracao
extends RefCounted
## Uma pedra de mineração no mapa (GDD 6). Cada batida leva ~7 s, dá uma
## quantidade FIXA de Aço Negro e tem chance de itens. Esgotada, recarrega.

var tipo: String
var batidas_restantes: int
var recarga_restante := 0.0  # segundos; > 0 significa esgotada


static func criar(p_tipo: String) -> PedraMineracao:
	Dados.garantir()
	var p := PedraMineracao.new()
	p.tipo = p_tipo
	p.batidas_restantes = int(Dados.mineracao.pedras[p_tipo].batidas)
	return p


func dados() -> Dictionary:
	return Dados.mineracao.pedras[tipo]


func esgotada() -> bool:
	return recarga_restante > 0.0


## Duração de uma batida, reduzida pelo atributo Vigor e pelo nível da picareta.
static func duracao_batida(vigor := 0, bonus_picareta := 0.0) -> float:
	Dados.garantir()
	var base: float = Dados.mineracao.duracao_batida
	return maxf(2.0, base * (1.0 - vigor * 0.01) * (1.0 - bonus_picareta))


## Executa uma batida. Retorna {"aco": int, "itens": {id: qtd}} ou {} se esgotada.
func bater(rng: RandomNumberGenerator, fortuna := 0, extra_itens := 0.0) -> Dictionary:
	if esgotada():
		return {}
	batidas_restantes -= 1
	var r := {"aco": int(dados().aco_por_batida), "itens": {}}
	var mult := (1.0 + fortuna * 0.02) * (1.0 + extra_itens)
	var drops: Dictionary = Dados.mineracao.drops[tipo]
	for item in drops:
		if rng.randf() < float(drops[item]) * mult:
			var id: String = item
			if item == "pedra_elemento":  # vira a pedra de um elemento sorteado, ex.: pedra_fogo
				var els: Array = Dados.reinos.reinos.keys()
				id = "pedra_" + String(els[rng.randi_range(0, els.size() - 1)])
			r.itens[id] = r.itens.get(id, 0) + 1
	if batidas_restantes <= 0:
		recarga_restante = float(dados().recarga)
	return r


## O achado mais comum desta pedra (a última batida da primeira missão da mina sempre solta um).
func achado_comum() -> String:
	var drops: Dictionary = Dados.mineracao.drops[tipo]
	var melhor := ""
	for id in drops:
		if id != "pedra_elemento" and not String(id).begins_with("carta") and (melhor == "" or float(drops[id]) > float(drops[melhor])):
			melhor = id
	return melhor


## Avança o tempo (em segundos). Quando a recarga acaba, a pedra renasce cheia.
func avancar(segundos: float) -> void:
	if recarga_restante <= 0.0:
		return
	recarga_restante -= segundos
	if recarga_restante <= 0.0:
		recarga_restante = 0.0
		batidas_restantes = int(dados().batidas)
