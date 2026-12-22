class_name Atributos
extends RefCounted
## Atributos do mago (GDD 4): 1 ponto por nível, gastos na Ficha do Mago [M].
## Tudo o que cada ponto faz está em data/progressao.json (mago.atributos.*.efeitos): o texto da tela
## e a regra leem o mesmo número. Percepção e Fortuna já valiam nos encontros e na mineração.
## Save: Jogador.atributos, pontos_livres e recomecos_atributos.

const ORDEM := ["percepcao", "arcano", "sabedoria", "vinculo", "vigor", "fortuna", "lideranca"]


static func info(id: String) -> Dictionary:
	return Dados.progressao.mago.atributos.get(id, {})


static func teto() -> int:
	return int(Dados.progressao.mago.get("atributo_teto", 40))


static func pontos(j: Jogador, id: String) -> int:
	return int(j.atributos.get(id, 0))


static func gastos(j: Jogador) -> int:
	var t := 0
	for id in ORDEM:
		t += pontos(j, id)
	return t


## Gasta até `n` pontos no atributo. Retorna quantos entraram.
static func gastar(j: Jogador, id: String, n := 1) -> int:
	if not id in ORDEM:
		return 0
	var q := mini(mini(n, j.pontos_livres), teto() - pontos(j, id))
	if q <= 0:
		return 0
	j.atributos[id] = pontos(j, id) + q
	j.pontos_livres -= q
	return q


## O primeiro recomeço é grátis; os outros custam Aço Negro (o mesmo preço da Árvore Arcana).
static func custo_refazer(j: Jogador) -> int:
	return 0 if j.recomecos_atributos == 0 else int(Dados.progressao.mago.get("atributo_refazer_aco", 2000))


## Devolve todos os pontos gastos. Retorna "" ou o motivo.
static func refazer(j: Jogador) -> String:
	if gastos(j) == 0:
		return "Nenhum ponto foi gasto ainda."
	var c := custo_refazer(j)
	if j.inventario.aco_negro < c:
		return "Falta Aço Negro (%d/%d)." % [j.inventario.aco_negro, c]
	j.inventario.aco_negro -= c
	j.pontos_livres += gastos(j)
	for id in ORDEM:
		j.atributos[id] = 0
	j.recomecos_atributos += 1
	while j.deck.size() > j.deck_max():  # o deck encolheu: as cartas a mais voltam para a coleção
		j.deck.pop_back()
	return ""


# ================================================================ efeitos

## Valor de um efeito com `n` pontos: {"a_cada": 10} = +1 a cada 10 pontos; {"por_ponto": 0.01} = soma.
static func valor_com(id: String, chave: String, n: int) -> float:
	var e: Dictionary = info(id).get("efeitos", {}).get(chave, {})
	if e.has("a_cada"):
		return floorf(float(n) / float(e.a_cada))
	return n * float(e.get("por_ponto", 0.0))


static func valor(j: Jogador, id: String, chave: String) -> float:
	return valor_com(id, chave, pontos(j, id))


## Textos do que o atributo dá com `n` pontos. Com `degraus`, diz também em quantos pontos vem o próximo +1.
static func textos(id: String, n: int, degraus := false) -> Array:
	var r: Array = []
	var ef: Dictionary = info(id).get("efeitos", {})
	for k in ef:
		var v := valor_com(id, k, n)
		var t := String(ef[k].texto)
		if ef[k].has("a_cada"):
			var prox := (n / int(ef[k].a_cada) + 1) * int(ef[k].a_cada)
			r.append(t % int(v) + ("  (+1 em %d pt)" % (prox - n) if degraus and prox <= teto() else ""))
		else:
			var p := v * 100.0
			r.append(t % (("%d" % roundi(p)) if is_equal_approx(p, roundf(p)) else ("%.2f" % p).rstrip("0").trim_suffix(".").replace(".", ",")))
	return r


## Quantos pontos faltam para o próximo degrau de um efeito "+1 a cada N" (0 se não há degrau).
static func falta_degrau(id: String, n: int) -> int:
	var melhor := 0
	for k in info(id).get("efeitos", {}):
		var e: Dictionary = info(id).efeitos[k]
		if e.has("a_cada"):
			var prox := (n / int(e.a_cada) + 1) * int(e.a_cada)
			if prox <= teto() and (melhor == 0 or prox - n < melhor):
				melhor = prox - n
	return melhor


## Mana e descartes do mago entram na batalha (selvagem, duelo, raid e final). Só no lado do jogador.
static func aplicar_batalha(j: Jogador, b: Batalha) -> void:
	b.mana_max += int(valor(j, "arcano", "mana_max"))
	b.mana = mini(b.mana_max, b.mana + int(valor(j, "arcano", "mana_inicial")))
	b.mana_por_turno += int(valor(j, "arcano", "mana_turno"))
	b.descartes += int(valor(j, "sabedoria", "descartes"))


static func deck_extra(j: Jogador) -> int:
	return int(valor(j, "sabedoria", "deck"))


static func bonus_captura(j: Jogador) -> float:
	return valor(j, "vinculo", "captura")


static func mult_xp_criaturas(j: Jogador) -> float:
	return 1.0 + valor(j, "vinculo", "xp")


static func mult_velocidade(j: Jogador) -> float:
	return 1.0 + valor(j, "vigor", "velocidade")


## Liderança: soma no ataque, na defesa e na vida das criaturas, junto dos espíritos.
static func bonus_criaturas(j: Jogador) -> float:
	return valor(j, "lideranca", "criaturas")
