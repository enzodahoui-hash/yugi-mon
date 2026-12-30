class_name Andarilhos
extends RefCounted
## Magos de outras Ordens (e da sua) que andam pelos mapas: fortalecem as torres da cor deles, atacam as outras,
## até a sua, e entram nas raids com você. Só regras; quem anda e desenha é scripts/ui/andarilhos_ui.gd.
## Números em data/ginasios.json ("andarilhos"). Só agem com o jogador no mapa: fora dele vale `Ginasios._hora`.
## Save: ginasios.bots = {torre: {id: último ato}, dia, duelos: [nomes de hoje]}.

static func cfg() -> Dictionary:
	return Ginasios.cfg().andarilhos


static func estado(j: Jogador) -> Dictionary:
	var e := Ginasios.estado(j)
	if not (e.get("bots", null) is Dictionary):
		e["bots"] = {"torre": {}, "dia": -1, "duelos": []}
	return e.bots


## Quem está neste mapa agora: muda a cada 2 horas. O primeiro é sempre da sua Ordem, se você já tem cor.
static func no_mapa(j: Jogador, mapa_id: String, t := -1) -> Array:
	if t < 0:
		t = Ginasios.agora()
	if Ginasios.torres_do_mapa(mapa_id).is_empty() or not Ginasios.liberado(j):
		return []
	var c := cfg()
	var turno := int(t / (int(c.troca_h) * Ginasios.HORA))
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s|%d" % [int(Ginasios.estado(j).semente), mapa_id, turno])
	var nomes: Array = c.visual.keys()
	var minha := Ginasios.ordem(j)
	var outras: Array = Ginasios.ordens().filter(func(o): return o != minha)
	var res: Array = []
	for i in int(c.por_mapa):
		var nome: String = nomes.pop_at(r.randi() % nomes.size())
		var o: String = minha if i == 0 and minha != "" else (Ginasios.ordens()[r.randi() % Ginasios.ordens().size()] if i == 1 else outras[r.randi() % outras.size()])
		var nv := clampi(Ginasios.nivel_base(j) + r.randi_range(-1, 3), 5, 50)
		res.append({"nome": nome, "ordem": o, "nivel": nv, "sprite": String(c.visual[nome][0]), "tom": int(c.visual[nome][1]),
			"sp": Ginasios.lendaria_para(o, r) if Ginasios.mapa_so_lendarias(mapa_id) else Ginasios.especie_para(o, nv, r), "semente": r.randi() % 1000000})
	return res


## Os `n` magos que enchem a sala de uma Raid Lendária: os que estão no mapa e outros que vêm correndo de longe. De
## qualquer Ordem: contra uma lendária todo mundo luta junto. Os mesmos durante as 2 horas do turno.
static func para_a_sala(j: Jogador, mapa_id: String, n: int, t := -1) -> Array:
	if t < 0:
		t = Ginasios.agora()
	var res := no_mapa(j, mapa_id, t)
	var r := RandomNumberGenerator.new()
	r.seed = hash("sala|%s|%d" % [mapa_id, int(t / (int(cfg().troca_h) * Ginasios.HORA))])
	var nomes: Array = cfg().visual.keys().filter(func(x): return not res.any(func(b): return b.nome == x))
	while res.size() < n and not nomes.is_empty():
		var nome: String = nomes.pop_at(r.randi() % nomes.size())
		var o: String = Ginasios.ordens()[r.randi() % Ginasios.ordens().size()]
		var nv := clampi(Ginasios.nivel_base(j) + r.randi_range(-1, 3), 5, 50)
		res.append({"nome": nome, "ordem": o, "nivel": nv, "sprite": String(cfg().visual[nome][0]), "tom": int(cfg().visual[nome][1]),
			"sp": Ginasios.especie_para(o, nv, r), "semente": r.randi() % 1000000})
	return res.slice(0, n)


static func aliado(j: Jogador, bot: Dictionary) -> bool:
	return Ginasios.ordem(j) != "" and String(bot.ordem) == Ginasios.ordem(j)


## Criaturas dele: a que anda junto e mais uma. Sempre as mesmas enquanto ele está no mapa.
static func criaturas(bot: Dictionary, n := 2) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = int(bot.semente)
	var res: Array = []
	var lend: bool = Dados.especies[bot.sp].raridade in Dados.LENDARIAS  # mago do Ermo: todas as dele são lendárias
	for i in n:
		var sp: String = String(bot.sp) if i == 0 else (Ginasios.lendaria_para(String(bot.ordem), r, [bot.sp]) if lend else Ginasios.especie_para(String(bot.ordem), int(bot.nivel), r))
		var m := Mistico.criar(sp, int(bot.nivel), r)
		m.ajustar_sexo()
		res.append(m)
	return res


static func _livre(j: Jogador, id: String, segundos: int, t: int) -> bool:
	return t - int(estado(j).torre.get(id, 0)) >= segundos


## Dá para atacar esta torre agora? A sua só depois dos primeiros minutos de paz.
static func pode_atacar(j: Jogador, id: String, bot: Dictionary, t := -1) -> bool:
	if t < 0:
		t = Ginasios.agora()
	var tr := Ginasios.torre(j, id, t)
	var f := Raids.na_torre(j, String(Ginasios.info(id).mapa), id, t)
	if tr.guardas.is_empty() or String(tr.ordem) == String(bot.ordem) or not (f.is_empty() or Raids.fica(f)):  # a que fica a semana toda não congela a torre
		return false
	var meu := Ginasios.minha_guarda(tr)
	if meu.is_empty():
		return _livre(j, id, int(cfg().folga_torre_s), t)
	return t - int(meu.desde) > int(Ginasios.cfg().npc.graca_min) * 60 and _livre(j, id, int(cfg().folga_sua_m) * 60, t)


static func pode_fortalecer(j: Jogador, id: String, bot: Dictionary, t := -1) -> bool:
	if t < 0:
		t = Ginasios.agora()
	var tr := Ginasios.torre(j, id, t)
	if String(tr.ordem) != String(bot.ordem) or tr.guardas.is_empty() or not _livre(j, id, int(cfg().folga_torre_s), t):
		return false
	return tr.guardas.size() < int(Ginasios.cfg().npc.guardas_max) or tr.guardas.any(func(g): return Ginasios.animo_agora(tr, g, t) < 80.0)


## Torre no chão: depois de uns segundos (a sua chance de pôr alguém), o primeiro mago que chegar fica com ela.
static func pode_ocupar(j: Jogador, id: String, t := -1) -> bool:
	if t < 0:
		t = Ginasios.agora()
	var tr := Ginasios.torre(j, id, t)
	return tr.guardas.is_empty() and t - int(tr.visto) >= int(cfg().vaga_s)


## Para onde ele vai: [id da torre, "raid" | "fortalecer" | "atacar" | "ocupar"], ou [] se não há nada para fazer. `evitar`: torres com outro mago a caminho.
static func escolher_alvo(j: Jogador, mapa_id: String, bot: Dictionary, r: RandomNumberGenerator, evitar: Array = [], t := -1, vai_raid := true) -> Array:
	if t < 0:
		t = Ginasios.agora()
	var ops: Array = []
	for x in Ginasios.torres_do_mapa(mapa_id):
		var id := String(x.id)
		var f := Raids.na_torre(j, mapa_id, id, t)
		if not f.is_empty():
			if vai_raid and Raids.aberta(f, t):
				ops.append([2 if Raids.fica(f) else 6, id, "raid"])
			if not Raids.fica(f):
				if pode_ocupar(j, id, t) and not id in evitar:
					ops.append([9, id, "ocupar"])
				continue
		if id in evitar:
			continue
		if pode_ocupar(j, id, t):
			ops.append([12, id, "ocupar"])
		elif pode_fortalecer(j, id, bot, t):
			ops.append([4, id, "fortalecer"])
		elif pode_atacar(j, id, bot, t):
			ops.append([9 if not Ginasios.minha_guarda(Ginasios.torre(j, id, t)).is_empty() else 5, id, "atacar"])
	if ops.is_empty():  # nada para fazer nas torres: quem chama arruma uma disputa
		return []
	var soma := 0
	for o in ops:
		soma += int(o[0])
	var k := r.randi() % soma
	for o in ops:
		k -= int(o[0])
		if k < 0:
			return [o[1], o[2]]
	return []


## O mago chegou e fez o que veio fazer. {fez, texto, minha: mexeu numa torre com criatura sua, tomou}
static func agir(j: Jogador, id: String, bot: Dictionary, acao: String, r: RandomNumberGenerator, t := -1) -> Dictionary:
	if t < 0:
		t = Ginasios.agora()
	var tr := Ginasios.torre(j, id, t)
	var nome_t := String(Ginasios.info(id).nome)
	var meu := Ginasios.minha_guarda(tr)
	var res := {"fez": false, "texto": "", "minha": not meu.is_empty(), "tomou": false}
	if acao == "fortalecer" and pode_fortalecer(j, id, bot, t):
		if tr.guardas.size() < int(Ginasios.cfg().npc.guardas_max):
			_por_guarda(j, id, tr, bot, t, r)
			res.texto = "%s deixou %s defendendo a Torre %s." % [bot.nome, Dados.especies[bot.sp].nome, nome_t]
		else:
			for g in tr.guardas:
				g.animo = float(g.animo) + minf(100.0 - Ginasios.animo_agora(tr, g, t), float(cfg().reforco_animo))
			res.texto = "%s animou as guardiãs da Torre %s." % [bot.nome, nome_t]
		res.fez = true
	elif acao == "ocupar" and pode_ocupar(j, id, t):
		tr.ordem = String(bot.ordem)
		tr.visto = t
		_por_guarda(j, id, tr, bot, t, r)
		res.merge({"fez": true, "tomou": true, "texto": "%s tomou a Torre %s para a %s." % [bot.nome, nome_t, Ginasios.nome_ordem(String(bot.ordem))]}, true)
	elif acao == "atacar" and pode_atacar(j, id, bot, t):
		res.texto = "%s atacou a Torre %s." % [bot.nome, nome_t]
		if res.minha:
			if Ginasios.atacar_minha(j, tr, r, t):
				var mm := j.buscar(String(meu.uid))
				res.texto = "%s segurou o ataque de %s na Torre %s! +%d Lumes na volta." % [mm.nome_exibido() if mm else "Sua guardiã", bot.nome, nome_t, int(Ginasios.cfg().lumes.por_defesa)]
				res["segurou"] = true
		else:
			for g in tr.guardas:
				g.animo = maxf(0.0, float(g.animo) - float(cfg().ataque_animo))
		for g in tr.guardas.duplicate():
			if Ginasios.animo_agora(tr, g, t) <= 0.0:
				if String(g.uid) != "":
					Ginasios._voltou(j, id, g, t, "%s, da %s, venceu" % [bot.nome, Ginasios.nome_ordem(String(bot.ordem))])
					PlacarOrdens.anotar_queda(j, id, String(bot.nome), String(bot.ordem), j.buscar(String(g.uid)), t)
					res["caiu"] = true
				tr.guardas.erase(g)
		if tr.guardas.is_empty():
			tr.ordem = String(bot.ordem)
			tr.visto = t
			_por_guarda(j, id, tr, bot, t, r)
			res.tomou = true
			res.texto = "%s tomou a Torre %s para a %s!" % [bot.nome, nome_t, Ginasios.nome_ordem(String(bot.ordem))]
		res.fez = true
	if res.fez:
		estado(j).torre[id] = maxi(t, int(estado(j).torre.get(id, 0)))  # não encurta a paz de quem defendeu
	return res


static func _por_guarda(j: Jogador, id: String, tr: Dictionary, bot: Dictionary, t: int, r: RandomNumberGenerator) -> void:
	var g := Ginasios._guarda_npc(j, id, String(bot.ordem), t, r)
	if not Ginasios.so_lendarias(id) or Dados.especies[bot.sp].raridade in Dados.LENDARIAS:
		g.sp = String(bot.sp)
	g.nivel = int(bot.nivel)
	g.mago = String(bot.nome)
	tr.guardas.append(g)


## Defendeu a torre: ele vai embora, a torre fica em paz por uns minutos e conta como ataque segurado.
static func espantar(j: Jogador, id: String, t := -1) -> void:
	if t < 0:
		t = Ginasios.agora()
	estado(j).torre[id] = t + (int(cfg().paz_defesa_m) - int(cfg().folga_sua_m)) * 60
	var g := Ginasios.minha_guarda(Ginasios.torre(j, id, t))
	if not g.is_empty():
		g["defesas"] = int(g.get("defesas", 0)) + 1
		PlacarOrdens.defendeu(j, t)
		g.animo = minf(100.0, float(g.animo) + 15.0)


# ================================================================ duelo rápido na rua

static func duelos_hoje(j: Jogador, t := -1) -> Array:
	var e := estado(j)
	var d := Ginasios.hoje(t if t >= 0 else Ginasios.agora())
	if int(e.dia) != d:
		e.dia = d
		e.duelos = []
	return e.duelos


## Ainda vale prêmio duelar com ele hoje?
static func vale_premio(j: Jogador, nome: String, t := -1) -> bool:
	var ds := duelos_hoje(j, t)
	return not nome in ds and ds.size() < int(cfg().duelos_dia)


## Fim do duelo de rua. O XP vem sempre; Lumes e doce, uma vez por dia com cada mago. Devolve os textos.
static func fim_do_duelo(j: Jogador, bot: Dictionary, b: BatalhaGinasio, time: Array, t := -1) -> Array:
	var venceu := b.estado == BatalhaGinasio.Estado.VITORIA
	var textos: Array = []
	var xp := b.caidas.size() * int(bot.nivel) * int(Ginasios.cfg().vitoria.xp_por_nivel)
	if xp > 0 and (venceu and vale_premio(j, String(bot.nome), t) or not venceu):
		var t_desc := Descanso.usar(j) if venceu else ""
		textos.append("+%d XP para o time" % (xp * Descanso.mult()))
		if t_desc != "":
			textos.append(t_desc)
		for m in time:
			if Colecao.dar_xp_mistico(j, m, xp, venceu and m in b.entraram, Progressao.quanto_vale("rua")) > 0:
				textos.append("%s subiu para o nível %d!" % [m.nome_exibido(), m.nivel])
	j.diario.batalhas += 1
	j.diario["vitorias" if venceu else "derrotas"] += 1
	for m in time:
		m.estatisticas.batalhas += 1
		m.estatisticas["vitorias" if venceu else "derrotas"] += 1
	if not venceu:
		return textos
	if vale_premio(j, String(bot.nome), t):
		duelos_hoje(j, t).append(String(bot.nome))
		j.inventario.adicionar("doce_animo", 1)
		textos.append("+1 Doce de Ânimo, " + Ginasios.texto_lumes(Ginasios.ganhar_lumes(j, int(cfg().duelo_lumes), t)))
		if Colecao.dar_xp_mago(j, 10 + int(bot.nivel) * 2) > 0:
			textos.append("Você subiu para o nível de mago %d!" % j.nivel)
	else:
		textos.append("O prêmio deste mago já saiu hoje. Amanhã tem de novo.")
	return textos


# ================================================================ raid

## [criatura, info, reservas] de cada mago, como os aprendizes entram na raid.
static func reforcos_raid(bots: Array, vagas: int, teto := -1, quantas := 2) -> Array:
	var res: Array = []
	for b in bots.slice(0, maxi(0, mini(vagas, teto if teto >= 0 else int(cfg().ajuda_raid)))):
		var ms := criaturas(b, quantas)
		res.append([ms[0], {"id": "andarilho_" + String(b.nome), "nome": String(b.nome), "elemento": String(b.ordem), "posto": "Mago andarilho", "sprite": String(b.get("sprite", "")), "tom": int(b.get("tom", 0)),
			"deck": Aprendizes.dados().deck_base.duplicate(), "carta_a_cada": 3, "escolhe_melhor": false, "supremo_raid": false}, ms.slice(1)])
	return res
