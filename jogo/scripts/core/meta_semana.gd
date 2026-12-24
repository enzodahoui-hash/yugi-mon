class_name MetaSemana
extends RefCounted
## Meta da semana (data/meta_semana.json): 3 trilhas de 3 metas. No domingo, ou com as 9 prontas, o mago escolhe
## 1 dos 3 prêmios. Quem não escolheu não perde: a escolha fica guardada.
## Save: Jogador.rotina.meta {semana, base: {conta: valor}, novato: {conta: true}, reinos, escolheu, guardadas: [{semana, niveis}], selos, dia_selo}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/meta_semana.json"))
	return _cfg


static func trilhas() -> Array:
	return cfg().trilhas


## Quanto o mago já fez de cada coisa na vida toda (a meta desconta o que havia na segunda-feira).
static func contador(j: Jogador, conta: String) -> int:
	match conta:
		"capturas":
			return int(j.diario.get("capturas", 0))
		"totens":
			return int(j.diario.get("totens_girados", 0))
		"passos":
			return int(j.diario.get("casas_andadas", 0))
		"vitorias":
			return int(j.diario.get("vitorias", 0))
		"duelos":
			return int(j.diario.get("duelos_vencidos", 0))
		"missoes":
			return int(j.diario.get("missoes_concluidas", 0))
		"series":
			return int(j.diario.get("circuito_series", 0))
		"raids":
			return int(j.raid.get("vencidas", 0))
		"torres":
			return int(Ginasios.estado(j).get("conquistas", 0))
		"ovos":
			return int(j.diario.get("ovos_chocados", 0))
		"fusoes":
			return int(j.diario.get("fusoes", 0)) + int(j.diario.get("fusoes_reliquia", 0))
		"evolucoes":
			var s := 0
			for k in j.diario.get("evolucoes", {}):
				s += int(j.diario.evolucoes[k])
			return s
	return 0


static func estado(j: Jogador, t: int) -> Dictionary:
	var e: Dictionary = j.rotina.get_or_add("meta", {"semana": -1, "base": {}, "nivel": 0, "reinos": [], "escolheu": false, "guardadas": [], "selos": 0, "dia_selo": -1000})
	var s := Eventos.semana(t)
	if int(e.semana) != s:
		if int(e.semana) >= 0 and not bool(e.escolheu):  # a semana virou sem escolha: guarda o que foi alcançado
			var n := trilhas().map(func(tr): return feitas(j, tr, e))
			if n.max() > 0:
				(e.guardadas as Array).append({"semana": int(e.semana), "niveis": n})
		e.semana = s
		e.nivel = j.nivel  # as metas da semana não mudam no meio dela
		e.escolheu = false
		e.reinos = []
		e.base = {}
		for tr in trilhas():
			for m in tr.metas:
				for c in [String(m.conta), String((m.get("antes", {}) as Dictionary).get("conta", ""))]:
					if c != "" and c != "reinos":
						e.base[c] = contador(j, c)
	return e


## A meta que vale para este mago nesta semana (a mais simples, se ele ainda não abriu o sistema).
static func meta(m: Dictionary, e: Dictionary) -> Dictionary:
	return m.antes if m.has("antes") and int(e.nivel) < int(m.antes.nivel) else m


static func progresso(j: Jogador, m: Dictionary, e: Dictionary) -> int:
	var x := meta(m, e)
	var v := (e.reinos as Array).size() if String(x.conta) == "reinos" else contador(j, String(x.conta)) - int(e.base.get(String(x.conta), 0))
	return clampi(v, 0, int(x.alvo))


static func feitas(j: Jogador, tr: Dictionary, e: Dictionary) -> int:
	var n := 0
	for m in tr.metas:
		if progresso(j, m, e) >= int(meta(m, e).alvo):
			n += 1
	return n


## Metas cumpridas em cada trilha. guardada: a escolha antiga que ficou esperando, se houver.
static func niveis(j: Jogador, t: int) -> Array:
	var e := estado(j, t)
	if not (e.guardadas as Array).is_empty():
		return e.guardadas[0].niveis
	return trilhas().map(func(tr): return feitas(j, tr, e))


static func tem_guardada(j: Jogador, t: int) -> bool:
	return not (estado(j, t).guardadas as Array).is_empty()


static func pode_escolher(j: Jogador, t: int) -> bool:
	if tem_guardada(j, t):
		return true
	var e := estado(j, t)
	if bool(e.escolheu):
		return false
	var n := niveis(j, t)
	return n.max() > 0 and (Eventos.dia_da_semana(t) == 6 or n.min() >= 3)


## Prêmio da trilha com `nivel` metas cumpridas (1 a 3).
static func premio(j: Jogador, i: int, nivel: int) -> Array:
	var tr: Dictionary = trilhas()[i]
	var lista: Array = tr.niveis_sem_bau if tr.has("niveis_sem_bau") and j.nivel < int(cfg().nivel_espirito) else tr.niveis
	return lista[clampi(nivel, 1, 3) - 1]


static func texto_premio(itens: Array) -> String:
	return "  +  ".join(itens.map(func(it): return "Espírito Raro à escolha" if String(it[0]) == "escolha_raro" else Rotina.texto_itens([it])))


## Os 3 espíritos raros da escolha: os mesmos durante a semana toda.
static func espiritos_da_escolha(j: Jogador, t: int) -> Array:
	var e := estado(j, t)
	var s := int(e.guardadas[0].semana) if not (e.guardadas as Array).is_empty() else int(e.semana)
	var raros: Array = (Espiritos.cfg().espiritos as Array).filter(func(x): return String(x.raridade) == "raro").map(func(x): return String(x.id))
	raros.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|meta|%d" % [j.nome, s])
	var r: Array = []
	while r.size() < 3 and not raros.is_empty():
		r.append(raros.pop_at(rng.randi_range(0, raros.size() - 1)))
	return r


static func pede_espirito(itens: Array) -> bool:
	return itens.any(func(it): return String(it[0]) == "escolha_raro")


## Escolhe a trilha i. Devolve os itens entregues, ou [] se não pode.
static func escolher(j: Jogador, i: int, t: int, espirito := "") -> Array:
	if not pode_escolher(j, t):
		return []
	var n := int(niveis(j, t)[i])
	if n <= 0:
		return []
	var itens := premio(j, i, n)
	if pede_espirito(itens) and not espirito in espiritos_da_escolha(j, t):
		return []
	for it in itens:
		if String(it[0]) == "escolha_raro":
			Espiritos.ganhar(j, espirito)
		else:
			Rotina.dar(j, String(it[0]), int(it[1]))
	var e := estado(j, t)
	if not (e.guardadas as Array).is_empty():
		(e.guardadas as Array).pop_front()
	else:
		e.escolheu = true
	j.diario["metas_semana"] = int(j.diario.get("metas_semana", 0)) + 1
	return itens


static func visitar(j: Jogador, mapa_id: String, t: int) -> void:
	if mapa_id.begins_with("reino_") and mapa_id != "reino_inicial" and not mapa_id in (estado(j, t).reinos as Array):
		(estado(j, t).reinos as Array).append(mapa_id)


# ---------------------------------------------------------------- selos

## Um Desafio do Dia feito hoje vale 1 selo. true se ganhou agora.
static func carimbar(j: Jogador, t: int) -> bool:
	var e := estado(j, t)
	if int(e.dia_selo) == Rotina.dia(t) or int(e.selos) >= int(cfg().selos) or Rotina.feitos(j, t) == 0:
		return false
	e.dia_selo = Rotina.dia(t)
	e.selos = int(e.selos) + 1
	return true


static func pode_chamar(j: Jogador, t: int) -> bool:
	return int(estado(j, t).selos) >= int(cfg().selos)


## Gasta os 7 selos e devolve a espécie rara (da lista do lugar; sem rara lá, qualquer rara de base).
static func chamar(j: Jogador, do_mapa: Array, rng: RandomNumberGenerator, t: int) -> String:
	if not pode_chamar(j, t):
		return ""
	var raras := do_mapa.filter(func(id): return Dados.especies.has(id) and String(Dados.especies[id].raridade) in ["rara", "epica"] and not bool(Dados.especies[id].get("arte_pendente", false)))
	if raras.is_empty():
		var evolucoes := {}
		for id in Dados.especies:
			if Dados.especies[id].get("evolucao") is Dictionary:
				evolucoes[String(Dados.especies[id].evolucao.para)] = true
		raras = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].raridade) == "rara" and not evolucoes.has(id) and not Dados.especies[id].has("festa") and not bool(Dados.especies[id].get("arte_pendente", false)) and bool(Dados.especies[id].get("na_natureza", true)))
	raras.sort()
	estado(j, t).selos = 0
	return String(raras[rng.randi_range(0, raras.size() - 1)])


## Há algo para pegar (bolinha do botão).
static func pendente(j: Jogador, t: int) -> bool:
	return pode_escolher(j, t) or pode_chamar(j, t)
