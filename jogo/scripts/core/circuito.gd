class_name Circuito
extends RefCounted
## Circuito dos Magos (data/circuito.json): séries de 5 duelos contra os magos do jogo, divisões e temporadas.
## A regra (liga) muda toda semana. O prêmio da temporada é só título e emblema, nunca força.
## Save: Jogador.diario.circuito {temporada, pontos, topo, lutas, dia, series, serie: {rivais, res, liga, premiada}, titulos}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/circuito.json"))
	return _cfg


static func agora() -> int:
	return Eventos.agora()


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_min)


# ---------------------------------------------------------------- temporada

static func _semanas() -> int:
	return (cfg().regras as Array).size()


static func temporada(t: int) -> int:
	return floori(float(Eventos.semana(t) - int(cfg().semana_inicial)) / _semanas()) + 1


static func semana(t: int) -> int:  # 0 a 4
	return posmod(Eventos.semana(t) - int(cfg().semana_inicial), _semanas())


static func liga(t: int) -> String:
	return String(cfg().regras[semana(t)])


static func estado(j: Jogador, t := -1) -> Dictionary:
	t = t if t >= 0 else agora()
	var e: Dictionary = j.diario.get_or_add("circuito", {"temporada": temporada(t), "pontos": 0, "topo": 0, "lutas": 0, "dia": -1000, "series": 0, "serie": {}, "titulos": []})
	if int(e.temporada) != temporada(t):
		_virar(j, e, t)
	if int(e.dia) != Rotina.dia(t):
		e.dia = Rotina.dia(t)
		e.series = 0
	return e


## Nova temporada: guarda o título da divisão mais alta e recomeça algumas divisões abaixo.
static func _virar(j: Jogador, e: Dictionary, t: int) -> void:
	if int(e.lutas) > 0:
		var d := int(e.topo)
		(e.titulos as Array).append({"temporada": int(e.temporada), "div": d})
		j.avisos.append({"recompensa": ["circuito_" + String(info(d).id), "Fim da temporada %d" % int(e.temporada),
			"Você ganhou o título \"%s\". Use na Ficha do Mago." % texto_titulo(j, d), String(info(d).cor)]})
	var volta := maxi(0, divisao(int(e.pontos)) - int(cfg().recuo_temporada))
	e.temporada = temporada(t)
	e.pontos = volta * _pontos_div()
	e.topo = volta
	e.lutas = 0
	e.serie = {}


static func texto_titulo(j: Jogador, d: int) -> String:
	return String(info(d).titulo_f if j.genero == "menina" else info(d).titulo)


## Títulos ganhos, um por divisão (para Conquistas.titulos).
static func titulos(j: Jogador) -> Array:
	var r: Array = []
	for x in (j.diario.get("circuito", {}) as Dictionary).get("titulos", []):
		if not int(x.div) in r:
			r.append(int(x.div))
	return r


# ---------------------------------------------------------------- divisões

static func info(d: int) -> Dictionary:
	return cfg().divisoes[clampi(d, 0, (cfg().divisoes as Array).size() - 1)]


static func _pontos_div() -> int:
	return int(cfg().degraus) * int(cfg().pontos_degrau)


static func teto_pontos() -> int:
	return (cfg().divisoes as Array).size() * _pontos_div()


static func divisao(pontos: int) -> int:
	return mini(int(pontos / _pontos_div()), (cfg().divisoes as Array).size() - 1)


## Degrau dentro da divisão, de 1 a 3.
static func degrau(pontos: int) -> int:
	return clampi(int((pontos - divisao(pontos) * _pontos_div()) / int(cfg().pontos_degrau)) + 1, 1, int(cfg().degraus))


static func nome(pontos: int) -> String:
	return "%s %s" % [info(divisao(pontos)).nome, ["I", "II", "III"][degrau(pontos) - 1]]


# ---------------------------------------------------------------- série

static func series_restantes(j: Jogador, t := -1) -> int:
	return maxi(0, int(cfg().series_por_dia) - int(estado(j, t).series))


static func em_serie(j: Jogador, t := -1) -> bool:
	return not (estado(j, t).serie as Dictionary).is_empty()


## O que impede o time de entrar na liga da semana (frases). Vazio = pode.
static func barrados(time: Array, id_liga: String) -> Array:
	return Runas.problemas(time, id_liga, true)


## Sorteia os 5 rivais: 4 alunos ou magos das Ligas e, no fim, um professor ou campeão. Ninguém se repete.
static func comecar(j: Jogador, rng: RandomNumberGenerator, t := -1) -> Dictionary:
	t = t if t >= 0 else agora()
	var e := estado(j, t)
	if not (e.serie as Dictionary).is_empty():
		return e.serie
	var comuns: Array = []
	var grandes: Array = []
	for id in Rivais.dados().magos:
		(grandes if String(id).begins_with("prof_") or String(id).ends_with("_4") else comuns).append(id)
	var escolhidos: Array = []
	var pessoas := {}
	while escolhidos.size() < int(cfg().duelos) - 1:
		var id := String(comuns.pop_at(rng.randi_range(0, comuns.size() - 1)))
		if not pessoas.has(Rivais.pessoa(id)):
			pessoas[Rivais.pessoa(id)] = true
			escolhidos.append(id)
	escolhidos.append(String(grandes[rng.randi_range(0, grandes.size() - 1)]))
	var premiada := int(e.series) < int(cfg().series_por_dia)
	e.series = int(e.series) + 1
	e.serie = {"rivais": escolhidos, "res": [], "liga": liga(t), "premiada": premiada}
	return e.serie


static func proximo(j: Jogador, t := -1) -> String:
	var s: Dictionary = estado(j, t).serie
	return "" if s.is_empty() else String(s.rivais[(s.res as Array).size()])


static func vitorias(serie: Dictionary) -> int:
	return (serie.get("res", []) as Array).count(true)


static func pontos_da_vitoria(serie: Dictionary) -> int:
	var ultimo := (serie.res as Array).size() == int(cfg().duelos) - 1
	return int(cfg().vitoria) + int(cfg().vitoria_por_seguida) * vitorias(serie) + (int(cfg().bonus_ultimo) if ultimo else 0)


## Registra o duelo. {pontos (com sinal), antes, depois, subiu (divisão nova na temporada), fim, vitorias, itens}
## `na_mao`: venceu sem usar o Auto; no fim da série, 25% a mais do Aço na proporção dessas vitórias.
static func registrar(j: Jogador, venceu: bool, t := -1, na_mao := false) -> Dictionary:
	var e := estado(j, t)
	var s: Dictionary = e.serie
	if s.is_empty():
		return {}
	var antes := int(e.pontos)
	var d := divisao(antes)
	var muda := pontos_da_vitoria(s) if venceu else -int(cfg().derrota[d])
	e.pontos = clampi(antes + muda, int(e.topo) * _pontos_div(), teto_pontos())
	e.lutas = int(e.lutas) + 1
	var nova := divisao(int(e.pontos))
	var subiu := nova > int(e.topo)
	e.topo = maxi(int(e.topo), nova)
	(s.res as Array).append(venceu)
	if venceu and na_mao:
		s["mao"] = int(s.get("mao", 0)) + 1
	var r := {"pontos": int(e.pontos) - antes, "antes": antes, "depois": int(e.pontos), "subiu": subiu, "fim": false, "vitorias": vitorias(s), "itens": [], "venceu": venceu}
	if (s.res as Array).size() >= int(cfg().duelos):
		r.fim = true
		r["serie"] = s
		if bool(s.premiada):
			r.itens = cfg().premios[vitorias(s)]
			for it in r.itens:
				Rotina.dar(j, String(it[0]), int(it[1]))
			var aco := 0
			for it in r.itens:
				aco += int(it[1]) if String(it[0]) == "aco" else 0
			var extra := roundi(aco * AcoesInterior.BONUS_MAO * int(s.get("mao", 0)) / maxi(1, vitorias(s)))
			if extra > 0:
				j.inventario.aco_negro += extra
				r["aco_mao"] = extra
		j.diario["circuito_series"] = int(j.diario.get("circuito_series", 0)) + 1
		e.serie = {}
	return r
