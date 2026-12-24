class_name Ginasios
extends RefCounted
## Ginásios de rua: as Torres dos reinos (posições em data/torres.json, números em data/ginasios.json).
## Cada torre tem a cor da Ordem que a domina. O jogador escolhe a Ordem no começo do jogo, vence as guardiãs das
## outras cores (batalha_ginasio.gd) e deixa uma criatura. O ânimo cai com o tempo e, com ele, o PM; doces devolvem.
## Com 5 horas de guarda sai a recompensa do dia, em Lumes. As horas são reais: contam com o jogo fechado.
## Os rivais são magos do próprio jogo. Passe e servidor não existem aqui (docs/briefings/online-loja-passe.md).
## No save: Jogador.mundo.ginasios = {ordem, semente, lumes, lumes_dia, lumes_hoje, premio_dia, doces_dia, doces_hoje,
## conquistas, torres: {id: torre}, noticias}. Torre: {ordem, visto, guardas: [{sp, nivel, semente, mago, animo, desde, uid, pago}]}.

static var _dados: Dictionary = {}
static var _torres: Dictionary = {}

const HORA := 3600


static func cfg() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/ginasios.json"))
	return _dados


static func torres_do_mapa(mapa_id: String) -> Array:
	if _torres.is_empty():
		_torres = JSON.parse_string(FileAccess.get_file_as_string("res://data/torres.json")).torres
	return _torres.get(mapa_id, [])


## {id, nome, x, y, mapa} da torre.
static func info(id: String) -> Dictionary:
	torres_do_mapa("")
	for mid in _torres:
		for t in _torres[mid]:
			if String(t.id) == id:
				var r: Dictionary = t.duplicate()
				r["mapa"] = mid
				return r
	return {}


static func celula(id: String) -> Vector2i:
	var i := info(id)
	return Vector2i(int(i.x), int(i.y))


## Esta célula é base de uma torre? (quem espalha coisas pelo mapa pergunta aqui)
static func ocupa(mapa_id: String, c: Vector2i) -> bool:
	return torres_do_mapa(mapa_id).any(func(t): return int(t.y) == c.y and absi(int(t.x) - c.x) <= 1)


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func hoje(t: int) -> int:
	return Eventos.dia(t)


# ================================================================ Ordens (as cores)

static func ordens() -> Array:
	return Dados.reinos.reinos.keys()


static func nome_ordem(o: String) -> String:
	return String(cfg().ordens[o].nome) if cfg().ordens.has(o) else "Sem dono"


static func cor(o: String) -> Color:
	return Color(String(cfg().ordens[o].cor)) if cfg().ordens.has(o) else Color("#8d86a0")


static func cor_clara(o: String) -> Color:
	return Color(String(cfg().ordens[o].cor2)) if cfg().ordens.has(o) else Color("#d8d2e6")


static func estado(j: Jogador) -> Dictionary:
	if not (j.mundo.get("ginasios", null) is Dictionary):
		j.mundo["ginasios"] = {}
	var e: Dictionary = j.mundo.ginasios
	var padrao := {"ordem": "", "semente": randi() % 1000000, "lumes": 0, "lumes_dia": -1, "lumes_hoje": 0, "premio_dia": -1,
		"doces_dia": -1, "doces_hoje": 0, "conquistas": 0, "diarias": 0, "torres": {}, "noticias": [], "mapas_tomados": []}
	for k in padrao:
		if not e.has(k):
			e[k] = padrao[k]
	return e


static func ordem(j: Jogador) -> String:
	return String(estado(j).ordem)


static func escolher_ordem(j: Jogador, o: String) -> void:
	if cfg().ordens.has(o):
		estado(j).ordem = o


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_min)


# ================================================================ torres

static func _rng(j: Jogador, id: String, chave: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s|%d" % [int(estado(j).semente), id, chave])
	return r


## A torre `id` como está agora. Na primeira vez, sorteia quem manda nela.
static func torre(j: Jogador, id: String, t := -1) -> Dictionary:
	if t < 0:
		t = agora()
	var ts: Dictionary = estado(j).torres
	if not ts.has(id):
		var r := _rng(j, id, 0)
		ts[id] = {"ordem": "", "visto": t, "guardas": []}
		_ocupar_npc(j, id, ts[id], t, r)
		for g in ts[id].guardas:
			g.animo = float(r.randi_range(45, 100))
	return ts[id]


## Magos de outra Ordem tomam a torre vazia. Nunca a do jogador: quem defende por ele é ele.
static func _ocupar_npc(j: Jogador, id: String, tr: Dictionary, t: int, r: RandomNumberGenerator) -> void:
	var minha := ordem(j)
	var ops := ordens().filter(func(o): return o != minha)
	var do_reino := Campanha.elemento_do_mapa(String(info(id).mapa))
	tr.ordem = do_reino if do_reino in ops and r.randf() < 0.4 else ops[r.randi() % ops.size()]
	tr.guardas = []
	for i in r.randi_range(int(cfg().npc.guardas_min), int(cfg().npc.guardas_max)):
		tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))


## Nível das guardiãs: perto da média das 3 melhores do jogador.
static func nivel_base(j: Jogador) -> int:
	var ns := j.estabulo.map(func(m): return m.nivel)
	ns.sort()
	ns.reverse()
	ns = ns.slice(0, 3)
	if ns.is_empty():
		return 5
	var s := 0
	for n in ns:
		s += int(n)
	return int(s / ns.size())


static func _guarda_npc(j: Jogador, id: String, o: String, t: int, r: RandomNumberGenerator) -> Dictionary:
	var nivel := clampi(nivel_base(j) + r.randi_range(int(cfg().npc.nivel_de), int(cfg().npc.nivel_ate)), 3, 50)
	var el := o if r.randf() < 0.65 else Campanha.elemento_do_mapa(String(info(id).mapa))
	return {"sp": especie_para(el, nivel, r), "nivel": nivel, "semente": r.randi() % 1000000, "mago": String(cfg().npc.magos[r.randi() % cfg().npc.magos.size()]),
		"animo": 100.0, "desde": t, "uid": "", "pago": -1}


## Espécie comum do elemento, já na forma que esse nível permite.
static func especie_para(el: String, nivel: int, r: RandomNumberGenerator) -> String:
	var ops: Array = []
	for sp in Dados.especies:
		var e: Dictionary = Dados.especies[sp]
		if Dados.estagio(sp) == 0 and e.has("evolucao") and e.elementos[0] == el and not String(e.raridade) in ["lendaria", "suprema"]:
			ops.append(sp)
	if ops.is_empty():
		return String(Dados.reinos.reinos.fogo.inicial)
	var id: String = ops[r.randi() % ops.size()]
	while Dados.especies[id].has("evolucao") and nivel >= int(Dados.especies[id].evolucao.nivel):
		id = String(Dados.especies[id].evolucao.para)
	return id


## A criatura de uma guardiã (a do jogador é a dele mesmo).
static func mistico_de(j: Jogador, g: Dictionary) -> Mistico:
	if String(g.uid) != "":
		return j.buscar(String(g.uid))
	var r := RandomNumberGenerator.new()
	r.seed = int(g.semente)
	var m := Mistico.criar(String(g.sp), int(g.nivel), r)
	m.ajustar_sexo()
	return m


## Ânimo neste instante (cai aos poucos entre uma hora cheia e outra).
static func animo_agora(tr: Dictionary, g: Dictionary, t := -1) -> float:
	if t < 0:
		t = agora()
	var h := float(t - maxi(int(tr.visto), int(g.desde))) / HORA
	return clampf(float(g.animo) - maxf(0.0, h) * float(cfg().animo.por_hora), 0.0, 100.0)


## Quanto do PM sobra com esse ânimo: 100% descansada, 60% quase sem ânimo.
static func fator(animo: float) -> float:
	var mi := float(cfg().animo.pm_min)
	return mi + (1.0 - mi) * clampf(animo, 0.0, 100.0) / 100.0


static func pm_agora(j: Jogador, tr: Dictionary, g: Dictionary, t := -1) -> int:
	var m := mistico_de(j, g)
	return roundi(m.pm() * fator(animo_agora(tr, g, t))) if m else 0


## A guardiã do jogador nesta torre ({} = nenhuma).
static func minha_guarda(tr: Dictionary) -> Dictionary:
	for g in tr.guardas:
		if String(g.uid) != "":
			return g
	return {}


## [[id da torre, guardiã]] de todas as criaturas do jogador que estão defendendo.
static func minhas(j: Jogador) -> Array:
	var r: Array = []
	if not (j.mundo.get("ginasios", null) is Dictionary):
		return r
	for id in estado(j).torres:
		var g := minha_guarda(estado(j).torres[id])
		if not g.is_empty():
			r.append([id, g])
	return r


static func defendendo(j: Jogador, uid: String) -> bool:
	return minhas(j).any(func(p): return String(p[1].uid) == uid)


## Quem aparece em cima da torre: a de maior PM agora.
static func destaque(j: Jogador, tr: Dictionary) -> Dictionary:
	var melhor := {}
	var pm := -1
	for g in tr.guardas:
		var p := pm_agora(j, tr, g)
		if p > pm:
			pm = p
			melhor = g
	return melhor


# ================================================================ o tempo

## Passa as horas em todas as torres que o jogador já conhece. O que aconteceu com ele vira notícia.
static func avancar(j: Jogador, t := -1) -> void:
	if t < 0:
		t = agora()
	for id in estado(j).torres.keys():
		if int(estado(j).get("treino", 0)) < 1 and not info(id).is_empty():  # saves de antes de 24/12: as guardiãs antigas ficaram para trás
			_treinar(j, id, estado(j).torres[id], t, 99)
		if info(id).is_empty():  # a torre saiu do mapa numa versão nova: a guardiã fica livre
			estado(j).torres.erase(id)
			continue
		_avancar_torre(j, id, estado(j).torres[id], t)
	estado(j).treino = 1


## Os magos treinam: a guardiã que ficou muito abaixo das suas sobe até `n` níveis (nunca passa da sua média).
static func _treinar(j: Jogador, id: String, tr: Dictionary, t: int, n: int) -> void:
	var alvo := mini(nivel_base(j) + int(cfg().npc.nivel_de), 50)
	for g in tr.guardas:
		if String(g.uid) == "" and int(g.nivel) < alvo:
			g.nivel = mini(int(g.nivel) + n, alvo)


static func _avancar_torre(j: Jogador, id: String, tr: Dictionary, t: int) -> void:
	if t < int(tr.visto):  # relógio do computador voltou
		tr.visto = t
		for g in tr.guardas:
			g.desde = mini(int(g.desde), t)
		return
	var horas := int((t - int(tr.visto)) / HORA)
	if horas > 96:  # muito tempo fora: 4 dias bastam para tudo o que podia acontecer
		tr.visto = int(tr.visto) + (horas - 96) * HORA if minha_guarda(tr).is_empty() else int(tr.visto)
		horas = 96
	for i in horas:
		tr.visto = int(tr.visto) + HORA
		_hora(j, id, tr, int(tr.visto))
	if t - int(tr.visto) >= HORA:
		tr.visto = t


static func _hora(j: Jogador, id: String, tr: Dictionary, t: int) -> void:
	var r := _rng(j, id, int(t / HORA))
	var n: Dictionary = cfg().npc
	var meu := minha_guarda(tr)
	_treinar(j, id, tr, t, 1)
	for g in tr.guardas:
		var h := clampf(float(t - int(g.desde)) / HORA, 0.0, 1.0)
		g.animo = maxf(0.0, float(g.animo) - h * float(cfg().animo.por_hora))
	if not meu.is_empty():
		_pagar_guarda(j, id, meu, t)
		if t - int(meu.desde) > int(n.graca_h) * HORA and r.randf() < float(n.chance_ataque_h):
			for g in tr.guardas:
				g.animo = maxf(0.0, float(g.animo) - float(cfg().animo.por_ataque_npc))
		elif tr.guardas.size() < int(n.guardas_max) and r.randf() < float(n.chance_aliado_h):
			tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))  # um aliado da mesma cor veio ajudar
	elif not tr.guardas.is_empty() and tr.guardas.size() < int(n.guardas_max) and r.randf() < float(n.chance_reforco_h):
		tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))
	for g in tr.guardas.duplicate():
		if float(g.animo) <= 0.0:
			if String(g.uid) != "":
				_voltou(j, id, g, t, "ficou sem ânimo")
			tr.guardas.erase(g)
	if tr.guardas.is_empty():
		_ocupar_npc(j, id, tr, t, r)


static func _noticia(j: Jogador, icone: String, titulo: String, texto: String, cor_n: Color) -> void:
	estado(j).noticias.append([icone, titulo, texto, "#" + cor_n.to_html(false)])
	if estado(j).noticias.size() > 6:
		estado(j).noticias.pop_front()


static func _voltou(j: Jogador, id: String, g: Dictionary, t: int, motivo: String) -> void:
	var m := j.buscar(String(g.uid))
	if m:
		_noticia(j, "doce_animo", "%s voltou para casa" % m.nome_exibido(), "Torre %s: %s depois de %d h." % [info(id).nome, motivo, int((t - int(g.desde)) / HORA)], Color("#d8d2e6"))


# ================================================================ Lumes

static func lumes(j: Jogador) -> int:
	return int(estado(j).lumes)


static func limite_dia(_j: Jogador) -> int:
	return int(cfg().lumes.limite_dia)


static func lumes_hoje(j: Jogador, t := -1) -> int:
	return int(estado(j).lumes_hoje) if int(estado(j).lumes_dia) == hoje(t if t >= 0 else agora()) else 0


## Soma Lumes até o limite do dia; o que passa vira Aço Negro. {lumes, aco}
static func ganhar_lumes(j: Jogador, n: int, t := -1) -> Dictionary:
	if t < 0:
		t = agora()
	var e := estado(j)
	if int(e.lumes_dia) != hoje(t):
		e.lumes_dia = hoje(t)
		e.lumes_hoje = 0
	var ganhos := clampi(limite_dia(j) - int(e.lumes_hoje), 0, n)
	e.lumes = int(e.lumes) + ganhos
	e.lumes_hoje = int(e.lumes_hoje) + ganhos
	var aco := (n - ganhos) * int(cfg().lumes.aco_por_lume)
	if aco > 0:
		j.inventario.aco_negro += aco
		j.diario.aco_total += aco
	return {"lumes": ganhos, "aco": aco}


static func texto_lumes(r: Dictionary) -> String:
	var p: Array = []
	if int(r.lumes) > 0:
		p.append("+%d Lumes" % int(r.lumes))
	if int(r.aco) > 0:
		p.append("+%d Aço Negro (limite de Lumes do dia)" % int(r.aco))
	return ", ".join(p)


## Completou 5 horas de guarda: a recompensa do dia. A primeira torre paga cheio; as outras, um extra.
static func _pagar_guarda(j: Jogador, id: String, g: Dictionary, t: int) -> void:
	var c: Dictionary = cfg().lumes
	if t - int(g.desde) < int(c.horas) * HORA or int(g.pago) == hoje(t):
		return
	g.pago = hoje(t)
	var e := estado(j)
	var m := j.buscar(String(g.uid))
	var nome := m.nome_exibido() if m else "Sua guardiã"
	if int(e.premio_dia) == hoje(t):
		var x := ganhar_lumes(j, int(c.extra_por_torre), t)
		_noticia(j, "lume", "Mais uma torre firme!", "%s segura a Torre %s. %s." % [nome, info(id).nome, texto_lumes(x)], cor_clara(ordem(j)))
		return
	e.premio_dia = hoje(t)
	e.diarias = int(e.diarias) + 1
	var r := ganhar_lumes(j, int(c.diaria), t)
	var extras: Array = []
	for it in c.itens_diaria:
		j.inventario.adicionar(String(it[0]), int(it[1]))
		extras.append("+%d %s" % [int(it[1]), Dados.itens.get(it[0], {}).get("nome", it[0])])
	_noticia(j, "lume", "Recompensa do dia!", "%s segurou a Torre %s por 5 horas. %s, %s." % [nome, info(id).nome, texto_lumes(r), ", ".join(extras)], Color("#ffe27a"))


## Segundos que faltam para a próxima recompensa desta guardiã (0 = já saiu a de hoje).
static func falta_recompensa(g: Dictionary, t := -1) -> int:
	if t < 0:
		t = agora()
	if int(g.pago) == hoje(t):
		return 0
	return maxi(1, int(cfg().lumes.horas) * HORA - (t - int(g.desde)))


# ================================================================ pôr, tirar e alimentar

## Por que a criatura não pode defender ("" = pode).
static func motivo_guarda(j: Jogador, m: Mistico) -> String:
	if m == null:
		return "Escolha uma criatura."
	if m.uid == j.companheiro_uid:
		return "%s é sua companheira de passeio." % m.nome_exibido()
	if Montarias.estado(j).montado and Montarias.escolhida(j) == m:
		return "%s está levando você." % m.nome_exibido()
	return Guilda.motivo_criatura(j, m)


static func candidatas(j: Jogador) -> Array:
	var r: Array = j.estabulo.filter(func(m): return motivo_guarda(j, m) == "")
	r.sort_custom(func(a, b): return a.pm() > b.pm())
	return r


## Por que não dá para deixar ninguém nesta torre agora ("" = dá).
static func motivo_torre(j: Jogador, id: String) -> String:
	var tr := torre(j, id)
	if not liberado(j):
		return "Os ginásios abrem no nível de mago %d." % int(cfg().nivel_min)
	if String(tr.ordem) != "" and String(tr.ordem) != ordem(j):
		return "Vença as guardiãs para tomar a torre."
	if not minha_guarda(tr).is_empty():
		return "Você já tem uma guardiã aqui."
	if tr.guardas.size() >= int(cfg().vagas):
		return "A torre está cheia."
	if minhas(j).size() >= int(cfg().max_guardias):
		return "Você já defende %d torres, o máximo." % int(cfg().max_guardias)
	return ""


static func colocar(j: Jogador, id: String, m: Mistico, t := -1) -> String:
	if t < 0:
		t = agora()
	var porque := motivo_torre(j, id)
	if porque == "":
		porque = motivo_guarda(j, m)
	if porque != "":
		return porque
	var tr := torre(j, id, t)
	if tr.guardas.is_empty():
		tr.visto = t
	tr.ordem = ordem(j)
	tr.guardas.append({"sp": m.especie_id, "nivel": m.nivel, "semente": 0, "mago": j.nome, "animo": 100.0, "desde": t, "uid": m.uid, "pago": -1})
	return ""


## Lumes de quem é chamada antes das 5 horas: por hora cheia de guarda, a partir de 1 hora. A primeira do dia rende como a
## recompensa do dia; as outras, como o extra por torre. Depois que a recompensa saiu, não há mais o que pagar hoje.
static func lumes_ao_voltar(j: Jogador, g: Dictionary, t := -1) -> int:
	if t < 0:
		t = agora()
	var c: Dictionary = cfg().lumes
	var h := mini(int(c.horas), int((t - int(g.desde)) / HORA))
	if int(g.pago) >= 0 or h < int(c.hora_min):
		return 0
	var e := estado(j)
	var primeira := int(e.premio_dia) != hoje(t) and int(e.get("volta_dia", -1)) != hoje(t)
	return h * int(c.por_hora if primeira else c.por_hora_extra)


## O que acontece se chamar a guardiã agora, para a pergunta da tela.
static func texto_chamar(j: Jogador, id: String) -> String:
	var tr := torre(j, id)
	var g := minha_guarda(tr)
	if g.is_empty():
		return ""
	var n := lumes_ao_voltar(j, g)
	var txt := "Você recebe %d Lumes pelas horas de guarda." % n
	if int(g.pago) >= 0:
		txt = "A recompensa dela já foi paga."
	elif n == 0:
		txt = "Com menos de %d hora de guarda ela volta sem Lumes." % int(cfg().lumes.hora_min)
	return txt + ("\nEla está sozinha: a Torre %s fica vaga." % info(id).nome if tr.guardas.size() == 1 else "\nA torre continua com as outras guardiãs.")


## Chama a criatura de volta e paga as horas. A torre fica com quem sobrou (ou vaga). Devolve o texto do pagamento.
static func recolher(j: Jogador, id: String, t := -1) -> String:
	if t < 0:
		t = agora()
	var tr := torre(j, id)
	var g := minha_guarda(tr)
	if g.is_empty():
		return ""
	var n := lumes_ao_voltar(j, g, t)
	tr.guardas.erase(g)
	if tr.guardas.is_empty():
		tr.ordem = ""
	if n <= 0:
		return ""
	estado(j)["volta_dia"] = hoje(t)
	return texto_lumes(ganhar_lumes(j, n, t))


## A torre em que esta criatura está defendendo ("" = nenhuma).
static func torre_de(j: Jogador, uid: String) -> String:
	for par in minhas(j):
		if String(par[1].uid) == uid:
			return String(par[0])
	return ""


## Dá um doce ou fruta à guardiã. Devolve {ok, texto}.
static func alimentar(j: Jogador, id: String, g: Dictionary, item: String, t := -1) -> Dictionary:
	if t < 0:
		t = agora()
	var tr := torre(j, id, t)
	if String(tr.ordem) != ordem(j) or not cfg().animo.doces.has(item):
		return {"ok": false, "texto": "Só as guardiãs da sua cor aceitam doces."}
	var a := animo_agora(tr, g, t)
	if a >= 99.5:
		return {"ok": false, "texto": "O ânimo já está cheio."}
	if not j.inventario.remover(item):
		return {"ok": false, "texto": "Você não tem %s." % Dados.itens[item].nome}
	var ganho := minf(100.0 - a, float(cfg().animo.doces[item]))
	g.animo = float(g.animo) + ganho  # o desconto da hora em curso continua valendo
	var txt := "+%d de ânimo" % roundi(ganho)
	var e := estado(j)
	if String(g.uid) == "":  # ajudou um aliado
		if int(e.doces_dia) != hoje(t):
			e.doces_dia = hoje(t)
			e.doces_hoje = 0
		if int(e.doces_hoje) < int(cfg().lumes.doces_aliado_dia):
			e.doces_hoje = int(e.doces_hoje) + 1
			txt += ", " + texto_lumes(ganhar_lumes(j, int(cfg().lumes.doce_aliado), t))
	return {"ok": true, "texto": txt}


# ================================================================ depois da luta

## A batalha acabou: `caidas` = guardiãs derrotadas, na ordem em que lutaram; `time` = as criaturas usadas.
## Devolve {tomou, textos}. Quem cai perde ânimo; a torre só muda de dono quando todas vão embora.
static func fim_da_luta(j: Jogador, id: String, caidas: Array, time: Array, venceu: bool, rng: RandomNumberGenerator, t := -1, lutaram: Array = []) -> Dictionary:
	if t < 0:
		t = agora()
	var tr := torre(j, id, t)
	var textos: Array = []
	var xp := 0
	for g in caidas:
		xp += int(g.nivel) * int(cfg().vitoria.xp_por_nivel)
		g.animo = maxf(0.0, float(g.animo) - float(cfg().animo.por_derrota))
		if animo_agora(tr, g, t) <= 0.0:
			tr.guardas.erase(g)
	if xp > 0:
		for m in time:
			if Colecao.dar_xp_mistico(j, m, xp, venceu and (lutaram.is_empty() or m in lutaram)) > 0:
				textos.append("%s subiu para o nível %d!" % [m.nome_exibido(), m.nivel])
		textos.push_front("+%d XP para o time" % xp)
	j.diario.batalhas += 1
	for m in time:
		m.estatisticas.batalhas += 1
		m.estatisticas["vitorias" if venceu else "derrotas"] += 1
	if not venceu:
		j.diario.derrotas += 1
		return {"tomou": false, "textos": textos}
	j.diario.vitorias += 1
	var nv := 0
	var ess := 0
	for g in caidas:
		nv = maxi(nv, int(g.nivel))
		ess += Talentos.essencia_vitoria(j, "guardia", int(g.nivel))
	Talentos.ganhar_essencia(j, ess)
	if Colecao.dar_xp_mago(j, 20 + nv * 3) > 0:
		textos.append("Você subiu para o nível de mago %d!" % j.nivel)
	var doces := rng.randi_range(int(cfg().vitoria.doces[0]), int(cfg().vitoria.doces[1]))
	var tomou: bool = tr.guardas.is_empty()
	if tomou:
		tr.ordem = ""
		tr.visto = t
		doces += int(cfg().vitoria.doces_conquista)
		ess += Talentos.premiar(j, "torre")
		estado(j).conquistas = int(estado(j).conquistas) + 1
		var mapa_id := String(info(id).get("mapa", ""))
		if mapa_id != "" and not mapa_id in estado(j).mapas_tomados:
			estado(j).mapas_tomados.append(mapa_id)
		textos.push_front("A torre ficou sem dono! " + texto_lumes(ganhar_lumes(j, int(cfg().lumes.conquista), t)))
	j.inventario.adicionar("doce_animo", doces)
	textos.append("+%d Doce%s de Ânimo, +%d Essência Mística" % [doces, "s" if doces > 1 else "", ess])
	var esp := Espiritos.achados(j, "ginasio", rng)
	if esp != "":
		textos.append(esp)
	return {"tomou": tomou, "textos": textos}


## Uma guardiã vencida pode querer vir com você (null = nenhuma). Mesma espécie e mesmo nível que ela tinha na torre,
## mas outro indivíduo: o IV é sorteado de novo (e muda o PM), com 100% raro e chance maior de vir Cintilante.
static func sortear_captura(caidas: Array, tomou: bool, rng: RandomNumberGenerator) -> Mistico:
	var c: Dictionary = cfg().captura
	var ops := caidas.filter(func(g): return String(g.uid) == "")
	if ops.is_empty() or rng.randf() >= float(c.chance_conquista if tomou else c.chance):
		return null
	return guardia_capturavel(ops[rng.randi() % ops.size()], rng)


static func guardia_capturavel(g: Dictionary, rng: RandomNumberGenerator) -> Mistico:
	var c: Dictionary = cfg().captura
	var lo := 15 if rng.randf() < float(c.chance_perfeito) else int(c.iv_min)
	var m := Mistico.criar(String(g.sp), int(g.nivel), rng, {"hp": rng.randi_range(lo, 15), "atk": rng.randi_range(lo, 15), "def": rng.randi_range(lo, 15)})
	m.sortear_sexo(rng)
	if rng.randf() < float(c.cintilante) * Mistico.mult_cintilante * Eventos.mult_cintilante():
		m.virar_cintilante(rng)
	m.sortear_golpes(rng)
	return m
