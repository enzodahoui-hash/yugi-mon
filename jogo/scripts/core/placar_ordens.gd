class_name PlacarOrdens
extends RefCounted
## A guerra das torres em pontos (F9, aprovada em 26/12): cada hora que uma Ordem segura uma torre vale 1 ponto, e o que o
## jogador faz (tomar torre, segurar ataque) soma para a dele. A semana fecha no domingo à noite e paga Lumes a quem ajudou.
## Também guarda quem tomou a sua torre: retomar em 24 h rende mais. Números em data/ginasios.json → placar.
## Save: ginasios.placar = {sem: {semana: {ordem: pontos}}, meu: {semana: {torres, defesas, horas}}, ult: {...},
## retomar: {torre: {t, mago, ordem, sp, fala}}, vitorias}.

static func cfg() -> Dictionary:
	return Ginasios.cfg().placar


static func estado(j: Jogador) -> Dictionary:
	return Ginasios.estado(j).get_or_add("placar", {"sem": {}, "meu": {}, "ult": {}, "retomar": {}, "vitorias": 0})


static func _semana(j: Jogador, t: int) -> Dictionary:
	return estado(j).sem.get_or_add(str(Eventos.semana(t)), {})


static func meu(j: Jogador, t: int) -> Dictionary:
	return estado(j).meu.get_or_add(str(Eventos.semana(t)), {"torres": 0, "defesas": 0, "horas": 0.0})


static func _somar(j: Jogador, o: String, n: float, t: int) -> void:
	if o != "":
		var s := _semana(j, t)
		s[o] = float(s.get(o, 0.0)) + n


## Um passo da guerra numa torre: a Ordem que está nela ganha a parte da hora.
static func segurou(j: Jogador, tr: Dictionary, t: int, segundos: int) -> void:
	var h := float(segundos) / Ginasios.HORA
	_somar(j, String(tr.ordem), h * float(cfg().por_hora), t)
	if not Ginasios.minha_guarda(tr).is_empty():
		var m := meu(j, t)
		m.horas = float(m.horas) + h


static func tomou(j: Jogador, t: int) -> void:
	_somar(j, Ginasios.ordem(j), float(cfg().por_torre), t)
	meu(j, t).torres += 1


static func defendeu(j: Jogador, t: int) -> void:
	_somar(j, Ginasios.ordem(j), float(cfg().por_defesa), t)
	meu(j, t).defesas += 1


static func ajuda_de(m: Dictionary) -> int:
	return int(int(m.get("torres", 0)) * float(cfg().por_torre) + int(m.get("defesas", 0)) * float(cfg().por_defesa) + float(m.get("horas", 0.0)) * float(cfg().por_hora))


static func ajuda(j: Jogador, t: int) -> int:
	return ajuda_de(meu(j, t))


static func _ordenar(pts: Dictionary, minha: String) -> Array:
	var r: Array = []
	for o in Ginasios.ordens():
		r.append({"ordem": o, "pontos": int(pts.get(o, 0.0))})
	r.sort_custom(func(a, b): return int(a.pontos) > int(b.pontos) if int(a.pontos) != int(b.pontos) else String(a.ordem) == minha)
	return r


## [{ordem, pontos, torres}] da 1ª à 7ª, nesta semana.
static func tabela(j: Jogador, t := -1) -> Array:
	t = t if t >= 0 else Ginasios.agora()
	var tem := {}
	for id in Ginasios.estado(j).torres:
		if Ginasios.so_lendarias(id):
			continue
		var o := String(Ginasios.estado(j).torres[id].ordem)
		tem[o] = int(tem.get(o, 0)) + 1
	var r := _ordenar(_semana(j, t), Ginasios.ordem(j))
	for x in r:
		x["torres"] = int(tem.get(x.ordem, 0))
	return r


static func lugar(j: Jogador, t := -1) -> int:
	var l := tabela(j, t)
	for i in l.size():
		if String(l[i].ordem) == Ginasios.ordem(j):
			return i + 1
	return 0


## Virou a semana: fecha a última, paga quem ajudou e avisa. Semanas mais velhas que ficaram para trás só somem.
static func fechar(j: Jogador, t: int) -> void:
	var e := estado(j)
	var agora := Eventos.semana(t)
	var velhas: Array = (e.sem as Dictionary).keys().map(func(k): return int(k)).filter(func(k): return k < agora)
	velhas.sort()
	if velhas.is_empty():
		return
	var s: int = velhas.back()
	var minha := Ginasios.ordem(j)
	var l := _ordenar(e.sem[str(s)], minha)
	var m: Dictionary = e.meu.get(str(s), {})
	var pos := 1
	for i in l.size():
		if String(l[i].ordem) == minha:
			pos = i + 1
	var dei := ajuda_de(m)
	var premio := 0
	if minha != "" and dei >= int(cfg().ajuda_min) and pos <= (cfg().premios as Array).size():
		premio = int(cfg().premios[pos - 1])
	e.ult = {"sem": s, "ordem": l[0].ordem, "pontos": l[0].pontos, "lugar": pos, "ajuda": dei, "lumes": premio}
	for k in e.sem.keys():
		if int(k) < agora:
			e.sem.erase(k)
	for k in e.meu.keys():
		if int(k) < agora:
			e.meu.erase(k)
	if minha == "" or not Ginasios.liberado(j):
		return
	var txt := "Sua Ordem ficou em %dº." % pos if pos > 1 else "Foi a sua Ordem, com %d pontos seus." % dei
	if pos == 1:
		e.vitorias = int(e.vitorias) + 1
	if premio > 0:
		txt += " " + Ginasios.texto_lumes(Ginasios.ganhar_lumes(j, premio, t)) + "."
	Ginasios._noticia(j, "ginasio", "%s venceu a semana!" % Ginasios.nome_ordem(String(l[0].ordem)), txt, Ginasios.cor_clara(String(l[0].ordem)))
	Ginasios.anotar(j, t, "Semana das torres: " + txt, pos == 1)


# ================================================================ quem tomou a sua torre

static func anotar_queda(j: Jogador, id: String, mago: String, o: String, m: Mistico, t: int) -> void:
	var falas: Array = cfg().recados
	estado(j).retomar[id] = {"t": t, "mago": mago, "ordem": o,
		"fala": String(falas[absi(hash("%s%d" % [mago, t])) % falas.size()]).format({"torre": Ginasios.info(id).nome, "criatura": m.nome_exibido() if m else "Sua guardiã"})}


## O recado que ainda vale ({} = nenhum): menos de 24 h e a torre não voltou para a sua cor.
static func recado(j: Jogador, id: String, t := -1) -> Dictionary:
	t = t if t >= 0 else Ginasios.agora()
	var r: Dictionary = estado(j).retomar.get(id, {})
	if r.is_empty() or falta(r, t) <= 0:
		return {}
	var tr: Dictionary = Ginasios.estado(j).torres.get(id, {})
	return {} if String(tr.get("ordem", "")) == Ginasios.ordem(j) else r


static func falta(r: Dictionary, t := -1) -> int:
	return int(r.t) + int(cfg().retomar_h) * Ginasios.HORA - (t if t >= 0 else Ginasios.agora())


## [[id, recado]] do mais novo para o mais velho; os vencidos saem do save.
static func recados(j: Jogador, t := -1) -> Array:
	t = t if t >= 0 else Ginasios.agora()
	var r: Array = []
	for id in (estado(j).retomar as Dictionary).keys():
		if falta(estado(j).retomar[id], t) <= 0 or Ginasios.info(id).is_empty():
			estado(j).retomar.erase(id)
		elif not recado(j, id, t).is_empty():
			r.append([id, estado(j).retomar[id]])
	r.sort_custom(func(a, b): return int(a[1].t) > int(b[1].t))
	return r


## O jogador derrubou a torre: era uma retomada? Devolve o recado e o apaga.
static func retomou(j: Jogador, id: String, t: int) -> Dictionary:
	var r := recado(j, id, t)
	estado(j).retomar.erase(id)
	return r


static func mult_retomada() -> float:
	return float(cfg().retomar_mult)
