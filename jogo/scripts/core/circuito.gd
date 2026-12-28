class_name Circuito
extends RefCounted
## Circuito dos Magos (data/circuito.json): séries de 5 duelos contra os magos do jogo, divisões e temporadas.
## A regra (liga) muda toda semana, e toda semana há uma tabela com 20 magos: 5 sobem e 5 descem de divisão.
## Os prêmios são só de mostrar (título, estandarte, moldura e traje), nunca força.
## Save: Jogador.diario.circuito {temporada, div, topo, sem, pts, lutas, lutas_sem, tirou, dia, series, serie: {rivais, res, liga, premiada, choque}, titulos, premios}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/circuito.json"))
	return _cfg


static func agora() -> int:
	return Eventos.agora()


static func liberado(j: Jogador) -> bool:
	return Passos.aberto(j, "circuito")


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
	var e: Dictionary = j.diario.get_or_add("circuito", {"temporada": temporada(t), "div": 0, "topo": 0, "lutas": 0, "dia": -1000, "series": 0, "serie": {}, "titulos": []})
	if not e.has("div"):  # save de antes da tabela (F3): fica na divisão em que estava
		e.div = clampi(int(int(e.get("pontos", 0)) / 300.0), 0, (cfg().divisoes as Array).size() - 1)
		e.erase("pontos")
	if not e.has("sem"):
		e.merge({"sem": Eventos.semana(t), "pts": 0, "lutas_sem": 0, "tirou": {}}, true)
	if int(e.sem) != Eventos.semana(t):
		_fechar_semana(j, e, t)
	if int(e.temporada) != temporada(t):
		_virar(j, e, t)
	if int(e.dia) != Rotina.dia(t):
		e.dia = Rotina.dia(t)
		e.series = 0
	if int(e.lutas) > 0:
		_premios_de_divisao(j, e)
	return e


## Fim da semana: os 5 primeiros sobem (o 1º sobe duas), os 5 últimos descem. Quem não duelou fica onde está.
static func _fechar_semana(j: Jogador, e: Dictionary, t: int) -> void:
	if int(e.get("lutas_sem", 0)) > 0:
		var c: Dictionary = cfg().tabela
		var pos := posicao(j, e, int(e.sem), 7 * 86400)
		var antes := int(e.div)
		var ult := (cfg().divisoes as Array).size() - 1
		if pos <= int(c.sobem):
			e.div = mini(ult, antes + (2 if pos == 1 else 1))
		elif pos > int(c.magos) - int(c.descem):
			e.div = maxi(0, antes - 1)
		e.topo = maxi(int(e.topo), int(e.div))
		e["ultima"] = {"pos": pos, "de": antes, "para": int(e.div)}
		var it: Array = c.premio_1 if pos == 1 else (c.premio if pos <= int(c.sobem) else [])
		for x in it:
			Rotina.dar(j, String(x[0]), int(x[1]))
		var muda := "Você subiu para a divisão %s." % info(int(e.div)).nome if int(e.div) > antes else ("Você desceu para a divisão %s." % info(int(e.div)).nome if int(e.div) < antes else "Você continua na divisão %s." % info(antes).nome)
		j.avisos.append({"recompensa": ["circuito_" + String(info(int(e.div)).id), "Circuito: %dº lugar na semana" % pos, muda + (" +" + Rotina.texto_itens(it) if not it.is_empty() else ""), String(info(int(e.div)).cor)]})
	e.merge({"sem": Eventos.semana(t), "pts": 0, "lutas_sem": 0, "tirou": {}, "serie": {}}, true)


## Estandarte, moldura e traje: ganhos ao chegar à divisão, uma vez só.
static func _premios_de_divisao(j: Jogador, e: Dictionary) -> void:
	var tem: Array = e.get_or_add("premios", [])
	for d in range(0, int(e.topo) + 1):
		if d in tem or tem.any(func(x): return int(x) == d):
			continue
		tem.append(d)
		var id := String(info(d).id)
		var nomes: Array = []
		for p in info(d).premios:
			match String(p):
				"estandarte":
					Casa._inv_mais(Casa.estado(j), "circuito_estandarte_" + id, 1)
					nomes.append("estandarte para a casa")
				"moldura":
					nomes.append("moldura da Ficha")
				"traje":
					if not ("circuito_" + id) in j.trajes:
						j.trajes.append("circuito_" + id)
					nomes.append("traje")
		j.avisos.append({"recompensa": ["circuito_" + id, "Divisão %s" % info(d).nome, "Você ganhou: %s." % ", ".join(nomes), String(info(d).cor)]})


## A moldura mais alta que o mago já ganhou ("" = nenhuma).
static func moldura(j: Jogador) -> String:
	var r := ""
	for d in (j.diario.get("circuito", {}) as Dictionary).get("premios", []):
		if "moldura" in (info(int(d)).premios as Array):
			r = String(info(int(d)).id)
	return r


## Nova temporada: guarda o título da divisão mais alta e recomeça algumas divisões abaixo.
static func _virar(j: Jogador, e: Dictionary, t: int) -> void:
	if int(e.lutas) > 0:
		var d := int(e.topo)
		(e.titulos as Array).append({"temporada": int(e.temporada), "div": d})
		j.avisos.append({"recompensa": ["circuito_" + String(info(d).id), "Fim da temporada %d" % int(e.temporada),
			"Você ganhou o título \"%s\". Use na Ficha do Mago." % texto_titulo(j, d), String(info(d).cor)]})
		_premios_de_divisao(j, e)
	e.temporada = temporada(t)
	e.div = maxi(0, int(e.div) - int(cfg().recuo_temporada))
	e.topo = int(e.div)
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


static func nome(d: int) -> String:
	return String(info(d).nome)


# ---------------------------------------------------------------- a tabela da semana

## Os 19 magos da sua tabela: os mesmos na temporada inteira, 14 alunos e magos das Ligas e 5 professores e campeões.
static func magos(d: int, temp: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("circuito:%d:%d" % [temp, d])
	var r: Array = []
	var pessoas := {}
	for grande in [false, true]:
		var l: Array = Rivais.dados().magos.keys().filter(func(id): return e_grande(String(id)) == grande)
		var falta := 5 if grande else int(cfg().tabela.magos) - 6
		while falta > 0 and not l.is_empty():
			var id := String(l.pop_at(rng.randi_range(0, l.size() - 1)))
			if not pessoas.has(Rivais.pessoa(id)):
				pessoas[Rivais.pessoa(id)] = true
				r.append(id)
				falta -= 1
	return r


static func e_grande(id: String) -> bool:
	return id.begins_with("prof_") or id.ends_with("_4")


## Quantos pontos um mago tem `seg` segundos depois do começo da semana. Cresce um pouco por dia, das 8h às 23h.
static func pontos_do_mago(id: String, lugar: int, d: int, sem: int, seg: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d" % [id, sem, d])
	var total := float(info(d).lider) * (0.08 + 0.92 * pow(1.0 - lugar / 18.0, 1.5)) * rng.randf_range(0.88, 1.12)
	var pesos: Array = []
	var soma := 0.0
	for i in 7:
		pesos.append(rng.randf_range(0.4, 1.6))
		soma += pesos[i]
	var fez := 0.0
	for i in 7:
		fez += pesos[i] / soma * clampf((seg - i * 86400 - 8 * 3600) / (15.0 * 3600.0), 0.0, 1.0)
	return roundi(total * fez)


## [{id ("" = você), nome, pts}] do 1º ao 20º.
static func tabela(j: Jogador, e: Dictionary, sem: int, seg: int) -> Array:
	var d := int(e.div)
	var temp := floori(float(sem - int(cfg().semana_inicial)) / _semanas()) + 1
	var l := magos(d, temp)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ordem:%d:%d" % [sem, d])
	var lugares: Array = range(l.size())
	for i in range(lugares.size() - 1, 0, -1):  # quem vai bem muda a cada semana
		var k := rng.randi_range(0, i)
		var x = lugares[i]
		lugares[i] = lugares[k]
		lugares[k] = x
	var r: Array = [{"id": "", "nome": j.nome, "pts": int(e.get("pts", 0))}]
	for i in l.size():
		r.append({"id": l[i], "nome": String(Rivais.info(l[i]).nome),
			"pts": maxi(0, pontos_do_mago(l[i], lugares[i], d, sem, seg) - int((e.get("tirou", {}) as Dictionary).get(l[i], 0)))})
	r.sort_custom(func(a, b): return int(a.pts) > int(b.pts) or (int(a.pts) == int(b.pts) and String(a.id) < String(b.id)))
	return r


static func posicao(j: Jogador, e: Dictionary, sem: int, seg: int) -> int:
	var l := tabela(j, e, sem, seg)
	for i in l.size():
		if String(l[i].id) == "":
			return i + 1
	return l.size()


static func tabela_agora(j: Jogador, t := -1) -> Array:
	t = t if t >= 0 else agora()
	return tabela(j, estado(j, t), Eventos.semana(t), t - Eventos._segunda(t))


static func posicao_agora(j: Jogador, t := -1) -> int:
	t = t if t >= 0 else agora()
	return posicao(j, estado(j, t), Eventos.semana(t), t - Eventos._segunda(t))


## O que a divisão muda no rival: força do dano, quanto ele pensa, deck e, só na Liga Aberta, o nível.
static func ajuste(d: int, id_liga: String, ultimo: bool) -> Dictionary:
	var v := info(d)
	return {"forca": float(v.forca) + float((cfg().forca_liga as Dictionary).get(id_liga, 0.0)) + (float(cfg().forca_ultimo) if ultimo else 0.0),
		"esperteza": float(v.esperteza), "nivel_rel": int(v.nivel_rel) if Runas.teto(id_liga) <= 0 else 0}


## O deck do rival na divisão: as cartas comuns dele viram cartas fortes do próprio estilo.
static func deck(id: String, d: int) -> Array:
	var r: Array = Rivais.deck(id).duplicate()
	var faltam := int(info(d).cartas)
	var fortes: Array = ["fusao", {"fogo": "brasa_viva", "agua": "mare_serena", "pedra": "muralha_basalto", "vento": "passo_do_vento", "neve": "toque_glacial", "floresta": "raiz_sedenta", "pantano": "nevoa_toxica"}.get(String(Rivais.info(id).get("tema", "")), "fusao"), "reforco", "bencao"]
	for i in r.size():
		if faltam <= 0:
			break
		if String(Dados.cartas[r[i]].raridade) != "comum":
			continue
		for c in fortes:
			if r.count(c) < 2:
				r[i] = c
				faltam -= 1
				break
	return r


# ---------------------------------------------------------------- série

static func series_restantes(j: Jogador, t := -1) -> int:
	return maxi(0, int(cfg().series_por_dia) - int(estado(j, t).series))


static func em_serie(j: Jogador, t := -1) -> bool:
	return not (estado(j, t).serie as Dictionary).is_empty()


## O que impede o time de entrar na liga da semana (frases). Vazio = pode.
static func barrados(time: Array, id_liga: String) -> Array:
	return Runas.problemas(time, id_liga, true)


## Sorteia os 5 rivais entre os 19 da sua tabela: 4 alunos ou magos das Ligas e, no fim, um professor ou campeão.
## `choque`: a série inteira é no Choque de Magos (28/12). Escolhe-se uma vez, para ninguém trocar no duelo difícil.
static func comecar(j: Jogador, rng: RandomNumberGenerator, t := -1, choque := false) -> Dictionary:
	t = t if t >= 0 else agora()
	var e := estado(j, t)
	if not (e.serie as Dictionary).is_empty():
		return e.serie
	var da_tabela := magos(int(e.div), int(e.temporada))
	var comuns: Array = da_tabela.filter(func(x): return not e_grande(String(x)))
	var grandes: Array = da_tabela.filter(func(x): return e_grande(String(x)))
	var escolhidos: Array = []
	while escolhidos.size() < int(cfg().duelos) - 1:
		escolhidos.append(String(comuns.pop_at(rng.randi_range(0, comuns.size() - 1))))
	escolhidos.append(String(grandes[rng.randi_range(0, grandes.size() - 1)]))
	var premiada := int(e.series) < int(cfg().series_por_dia)
	e.series = int(e.series) + 1
	e.serie = {"rivais": escolhidos, "res": [], "liga": liga(t), "premiada": premiada, "choque": choque}
	return e.serie


static func proximo(j: Jogador, t := -1) -> String:
	var s: Dictionary = estado(j, t).serie
	return "" if s.is_empty() else String(s.rivais[(s.res as Array).size()])


static func vitorias(serie: Dictionary) -> int:
	return (serie.get("res", []) as Array).count(true)


static func pontos_da_vitoria(serie: Dictionary) -> int:
	var ultimo := (serie.res as Array).size() == int(cfg().duelos) - 1
	return int(cfg().vitoria) + int(cfg().vitoria_por_seguida) * vitorias(serie) + (int(cfg().bonus_ultimo) if ultimo else 0)


## Registra o duelo. {pontos (com sinal), antes, depois, pos_antes, pos (lugar na tabela), vale, fim, vitorias, itens}
## `na_mao`: venceu sem usar o Auto; no fim da série, 25% a mais do Aço na proporção dessas vitórias.
static func registrar(j: Jogador, venceu: bool, t := -1, na_mao := false) -> Dictionary:
	var e := estado(j, t)
	var s: Dictionary = e.serie
	if s.is_empty():
		return {}
	var antes := int(e.pts)
	var pos_antes := posicao_agora(j, t)
	var vale := bool(s.premiada)  # só as séries com prêmio contam pontos: ninguém precisa jogar o dia todo
	var muda := (pontos_da_vitoria(s) if venceu else -int(cfg().derrota[int(e.div)])) if vale else 0
	e.pts = maxi(0, antes + muda)
	if venceu and vale:  # vencer alguém da tabela também tira pontos dele
		var quem := String(s.rivais[(s.res as Array).size()])
		(e.tirou as Dictionary)[quem] = int((e.tirou as Dictionary).get(quem, 0)) + int(cfg().tabela.tira)
	e.lutas = int(e.lutas) + 1
	e.lutas_sem = int(e.lutas_sem) + 1
	(s.res as Array).append(venceu)
	if venceu and na_mao:
		s["mao"] = int(s.get("mao", 0)) + 1
	var r := {"pontos": int(e.pts) - antes, "antes": antes, "depois": int(e.pts), "pos_antes": pos_antes, "pos": posicao_agora(j, t), "vale": vale, "fim": false, "vitorias": vitorias(s), "itens": [], "venceu": venceu}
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
