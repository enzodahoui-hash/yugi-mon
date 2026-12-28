class_name TresRivais
extends RefCounted
## Vela, Darian e um mago de outra Ordem (F7): nível próprio que sobe por semana, resposta ao elemento que mais os
## venceu, memória do último duelo e um duelo marcado por semana com cada um. Dados em data/tres_rivais.json; time,
## estilo e deck continuam em data/rivais.json, e o placar é o de Rivais.
## Save: Jogador.diario.tres_rivais {sem, venceu: [ids], tres, r: {id: {mago, nivel, sem (duelou na semana), els: {elemento: vitórias suas}, ult: 1/0/-1}}}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/tres_rivais.json"))
	return _cfg


static func liberado(j: Jogador) -> bool:
	return Passos.aberto(j, "rivais")


static func info(id: String) -> Dictionary:
	for r in cfg().rivais:
		if String(r.id) == id:
			return r
	return {}


static func media(j: Jogador) -> int:
	var t := j.time()
	if t.is_empty():
		return 5
	var s := 0
	for m in t:
		s += (m as Mistico).nivel
	return roundi(float(s) / t.size())


static func estado(j: Jogador, t := -1) -> Dictionary:
	t = t if t >= 0 else Eventos.agora()
	var e: Dictionary = j.diario.get_or_add("tres_rivais", {"sem": Eventos.semana(t), "venceu": [], "tres": false, "r": {}})
	var teto := int(cfg().nivel_max)
	var md := media(j)
	for x in cfg().rivais:
		var id := String(x.id)
		if not e.r.has(id):
			e.r[id] = {"mago": _escolher_mago(j, String(x.mago)), "nivel": clampi(md + int(x.nivel_rel), 5, teto), "sem": -1, "els": {}, "ult": -1}
	if int(e.sem) != Eventos.semana(t):
		e.sem = Eventos.semana(t)
		e.venceu = []
		e.tres = false
		for id in e.r:  # uma semana de treino, mesmo que você tenha ficado fora um mês
			var r: Dictionary = e.r[id]
			var sobe: int = [0, 2, 1][int(r.ult)]  # ganhou, perdeu, ainda não duelaram (-1 é o último)
			r.nivel = clampi(clampi(int(r.nivel) + sobe, md - int(cfg().abaixo), md + int(info(id).get("acima", cfg().acima))), 5, teto)
	return e


## Darian usa o elemento do reino inicial do mago; o de outra Ordem é de uma que vence a sua, e não muda mais.
static func _escolher_mago(j: Jogador, modelo: String) -> String:
	if not modelo.contains("*"):
		return modelo
	var temas: Array = Ginasios.ordens()
	var minha := Ginasios.ordem(j)
	var tema := String(temas[absi(hash(j.nome + modelo)) % temas.size()])
	if modelo.begins_with("liga") and minha != "":
		var vencem: Array = temas.filter(func(o): return minha in (Dados.elementos[o].forte_contra as Array))
		tema = String((vencem if not vencem.is_empty() else temas.filter(func(o): return o != minha))[0])
	return modelo.replace("*", tema)


static func nome(j: Jogador, id: String) -> String:
	return String(Rivais.info(String(estado(j).r[id].mago)).nome)


static func duelou(j: Jogador, id: String, t := -1) -> bool:
	var e := estado(j, t)
	return int(e.r[id].sem) == int(e.sem)


static func faltam(j: Jogador, t := -1) -> int:
	return (cfg().rivais as Array).filter(func(x): return not duelou(j, String(x.id), t)).size()


## O elemento que mais venceu este rival, se já venceu o bastante para ele se preparar ("" = nenhum).
static func elemento_que_vence(j: Jogador, id: String) -> String:
	var els: Dictionary = estado(j).r[id].els
	var melhor := ""
	for el in els:
		if int(els[el]) >= int(cfg().vitorias_para_responder) and (melhor == "" or int(els[el]) > int(els[melhor])):
			melhor = String(el)
	return melhor


## Quem ele traz para responder: {el, linha} de uma espécie comum forte contra o elemento, ou {}.
static func resposta(j: Jogador, id: String) -> Dictionary:
	var el := elemento_que_vence(j, id)
	if el == "":
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|%s" % [id, el])
	var ja: Array = Rivais.linhas(j, String(estado(j).r[id].mago))
	var op: Array = []
	for esp in Dados.especies:
		var d: Dictionary = Dados.especies[esp]
		if d.raridade in ["comum", "incomum"] and d.get("evolucao") is Dictionary and Progressao.especie_base(esp) == esp and not d.has("festa") \
				and not d.get("so_saga", false) and not d.get("arte_pendente", false) and not esp in ja and el in (Dados.elementos[d.elementos[0]].forte_contra as Array):
			op.append(esp)
	if op.is_empty():
		return {}
	var linha := String(op[r.randi() % op.size()])
	return {"el": el, "linha": linha, "novo": String(Dados.elementos[Dados.especies[linha].elementos[0]].nome)}


## As três linhas do time de agora, com a resposta no lugar de quem mais sofre com aquele elemento.
static func linhas(j: Jogador, id: String) -> Array:
	var l: Array = Rivais.linhas(j, String(estado(j).r[id].mago)).slice(0, 3)
	var a := resposta(j, id)
	if a.is_empty() or l.is_empty():
		return l
	var sai := l.size() - 1
	for i in l.size():
		if String(Dados.especies[l[i]].elementos[0]) in (Dados.elementos[a.el].forte_contra as Array):
			sai = i
	l[sai] = a.linha
	return l


static func fala(j: Jogador, id: String) -> String:
	var d := info(id)
	var r: Dictionary = estado(j).r[id]
	var p := Rivais.placar(j, String(r.mago))
	if p == Vector2i.ZERO or int(r.ult) < 0:  # o placar pode vir da rua ou da escola: o marcado ainda não aconteceu
		return String(d.primeira)
	var placar := "Estamos em %d a %d" % [p.x, p.y] if p.x == p.y else ("%d a %d para você" % [p.x, p.y] if p.x > p.y else "%d a %d para mim" % [p.y, p.x])
	var a := resposta(j, id)
	if not a.is_empty():
		return String(d.resposta).format({"placar": placar, "el": Dados.elementos[a.el].nome, "novo": a.novo})
	return String(d.perdi if int(r.ult) == 1 else d.ganhei).format({"placar": placar})


static func duelo(j: Jogador, id: String) -> Dictionary:
	var r: Dictionary = estado(j).r[id]
	var rv := Rivais.info(String(r.mago))
	var d := info(id)
	return {"nome": String(rv.nome), "rival": String(r.mago), "forca": float(d.forca), "esperteza": float(d.esperteza), "n": 3, "nivel": int(r.nivel), "linhas": linhas(j, id), "revanche": false,
		"legenda": "Duelo marcado da semana", "sprite": String(rv.get("sprite", "")), "fundo": "res://arte/batalha/%s.png" % rv.tema, "musica": "batalha_ginasio"}


## Fim do duelo marcado. Devolve {itens, tres: prêmio de vencer os três ou []}.
static func registrar(j: Jogador, id: String, venceu: bool, time: Array, t := -1) -> Dictionary:
	var e := estado(j, t)
	var r: Dictionary = e.r[id]
	r.sem = int(e.sem)
	r.ult = 1 if venceu else 0
	if venceu:
		var vistos := {}
		for m in time:
			vistos[String((m as Mistico).elementos[0])] = true
		for el in vistos:
			r.els[el] = int(r.els.get(el, 0)) + 1
		(e.venceu as Array).append(id)
	else:  # a resposta funcionou: ele deixa de mirar tanto naquele elemento
		for el in r.els.keys():
			r.els[el] = maxi(0, int(r.els[el]) - 1)
	var itens: Array = cfg().premio if venceu else cfg().consolo
	var tres: Array = []
	if (e.venceu as Array).size() >= (cfg().rivais as Array).size() and not bool(e.tres):
		e.tres = true
		tres = cfg().premio_tres
		j.diario["tres_rivais_semanas"] = int(j.diario.get("tres_rivais_semanas", 0)) + 1
	for it in itens + tres:
		Rotina.dar(j, String(it[0]), int(it[1]))
	return {"venceu": venceu, "itens": itens, "tres": tres, "id": id}
