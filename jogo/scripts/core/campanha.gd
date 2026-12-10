class_name Campanha
extends RefCounted
## Ordem dos reinos e regras de encontros (GDD 3, 4.4, 4.5).


## Ordem da campanha a partir do elemento inicial:
## reino natal → reinos que o inicial vence → neutros → reinos que o vencem, e o nêmesis por último.
static func ordem_reinos(inicial: String) -> Array:
	Dados.garantir()
	var nemesis: String = Dados.reinos.nemesis[inicial]
	var vence: Array = Dados.elementos[inicial].forte_contra.duplicate()
	var perde: Array = Dados.counters_de(inicial)
	var ordem: Array = [inicial]
	ordem.append_array(vence)
	for r in Dados.reinos.reinos:
		if r != inicial and not r in vence and not r in perde:
			ordem.append(r)
	for r in perde:
		if r != nemesis:
			ordem.append(r)
	ordem.append(nemesis)
	return ordem


## Chance de encontro a cada passo em área de encontro, conforme a Percepção.
static func chance_encontro(percepcao: int) -> float:
	var c: Dictionary = Dados.progressao.encontros
	return minf(c.chance_max, c.chance_por_passo_base + percepcao * c.chance_por_ponto_percepcao)


## Nível da criatura encontrada: acompanha o jogador (a espécie não fica mais forte por região).
static func nivel_encontro(nivel_jogador: int, percepcao: int, rng: RandomNumberGenerator) -> int:
	var v: int = Dados.progressao.encontros.variacao_nivel
	var bonus := int(percepcao / 10)
	return clampi(nivel_jogador + rng.randi_range(-v, v) + bonus, 1, int(Dados.progressao.mistico.nivel_max))


## Sorteia a espécie de um encontro. Peso por raridade; lendárias só com jogador nível 50+.
static func sortear_especie(especies_area: Array, nivel_jogador: int, percepcao: int, rng: RandomNumberGenerator) -> String:
	var pesos := {"comum": 60.0, "incomum": 28.0, "rara": 9.0 + percepcao * 0.1, "epica": 2.5 + percepcao * 0.05, "lendaria": 0.0}
	if nivel_jogador >= int(Dados.progressao.encontros.lendaria_nivel_min_jogador):
		pesos.lendaria = 0.5
	var total := 0.0
	for id in especies_area:
		total += pesos.get(Dados.especies[id].raridade, 1.0)
	var r := rng.randf() * total
	for id in especies_area:
		r -= pesos.get(Dados.especies[id].raridade, 1.0)
		if r <= 0.0:
			return id
	return especies_area[-1]
