class_name Ginasios
extends RefCounted
## Ginásios de rua: as Torres dos reinos (posições em data/torres.json, números em data/ginasios.json).
## Cada torre tem a cor da Ordem que a domina. O jogador escolhe a Ordem no começo do jogo, vence as guardiãs das
## outras cores (batalha_ginasio.gd) e deixa uma criatura. O ânimo cai com o tempo e, com ele, o PM; doces devolvem.
## Os rivais atacam a cada poucos minutos; quem cai volta para casa com os Lumes do tempo de guarda e dos ataques segurados.
## Com 5 horas de guarda sai a recompensa do dia. O tempo é real: conta com o jogo fechado.
## Os rivais são magos do próprio jogo. Passe e servidor não existem aqui (docs/briefings/online-loja-passe.md).
## No save: Jogador.mundo.ginasios = {ordem, semente, lumes, lumes_dia, lumes_hoje, premio_dia, doces_dia, doces_hoje,
## conquistas, rush: [dia, torres], loja: {dia, vezes}, sem_oferta, historico: [[t, texto, bom]], torres: {id: torre}, noticias}.
## Torre: {ordem, visto, guardas: [{sp, nivel, semente, mago, animo, desde, uid, pago, defesas}]}.

static var _dados: Dictionary = {}
static var _torres: Dictionary = {}
static var _nivel_fixo := 0  # dentro de avancar(): a conta do time é feita uma vez só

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


## Torre do Ermo de Umbra: só lendária ou mítica fica de guarda, dos magos e do jogador (pedido do dono em 30/12).
static func so_lendarias(id: String) -> bool:
	return bool(info(id).get("so_lendarias", false))


static func mapa_so_lendarias(mapa_id: String) -> bool:
	return torres_do_mapa(mapa_id).any(func(t): return bool(t.get("so_lendarias", false)))


## O cenário das lutas de ginásio neste mapa (arte/batalha).
static func arena(mapa_id: String) -> String:
	var el := Campanha.elemento_do_mapa(mapa_id)
	return "ermo" if mapa_id == Ermo.MAPA else (el if el != "" else "inicial")


## Esta célula é base de uma torre? (quem espalha coisas pelo mapa pergunta aqui)
static func ocupa(mapa_id: String, c: Vector2i) -> bool:
	return torres_do_mapa(mapa_id).any(func(t): return int(t.y) == c.y and absi(int(t.x) - c.x) <= 1)


static var agora_falso := 0  # testes: medir o ritmo sem esperar


static func agora() -> int:
	return agora_falso if agora_falso > 0 else int(Time.get_unix_time_from_system())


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
		"doces_dia": -1, "doces_hoje": 0, "conquistas": 0, "diarias": 0, "torres": {}, "noticias": [], "mapas_tomados": [], "rush": [-1, 0], "loja": {"dia": -1, "vezes": {}}, "sem_oferta": 0, "historico": []}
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
	if _nivel_fixo > 0:
		return _nivel_fixo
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
	return {"sp": especie_da_torre(j, id, el, nivel, r), "nivel": nivel, "semente": r.randi() % 1000000, "mago": String(cfg().npc.magos[r.randi() % cfg().npc.magos.size()]),
		"animo": 100.0, "desde": t, "uid": "", "pago": -1}


## A espécie que um mago deixa nesta torre. No Ermo, uma lendária que ainda não esteja de guarda ali.
static func especie_da_torre(j: Jogador, id: String, el: String, nivel: int, r: RandomNumberGenerator) -> String:
	if not so_lendarias(id):
		return especie_para(el, nivel, r)
	return lendaria_para(el, r, estado(j).torres.get(id, {"guardas": []}).guardas.map(func(g): return String(g.sp)))


static func lendaria_para(el: String, r: RandomNumberGenerator, fora: Array = []) -> String:
	var l: Array = Campanha.lendarias_selvagens().filter(func(sp): return not sp in fora)
	var do_el: Array = l.filter(func(sp): return el in Dados.especies[sp].elementos)
	if not do_el.is_empty():
		l = do_el
	return String(l[r.randi() % l.size()])


## Espécie comum do elemento, já na forma que esse nível permite.
static func especie_para(el: String, nivel: int, r: RandomNumberGenerator) -> String:
	var ops: Array = []
	for sp in Dados.especies:
		var e: Dictionary = Dados.especies[sp]
		if Dados.estagio(sp) == 0 and e.has("evolucao") and e.elementos[0] == el and not String(e.raridade) in Dados.LENDARIAS:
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


## As guardiãs como a luta recebe, na ordem em que entram: da mais fraca para a mais forte.
static func guardas_da_luta(j: Jogador, id: String) -> Array:
	var tr := torre(j, id)
	var gs: Array = []
	for g in tr.guardas:
		var m := mistico_de(j, g)
		if m:
			gs.append({"m": m, "fator": fator(animo_agora(tr, g)), "guarda": g})
	gs.sort_custom(func(a, b): return a.m.pm() * a.fator < b.m.pm() * b.fator)
	return gs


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
	_nivel_fixo = nivel_base(j)
	if ordem(j) != "" and liberado(j):  # o placar conta as torres de todos os reinos, visitados ou não
		torres_do_mapa("")
		for mid in _torres:
			for x in _torres[mid]:
				torre(j, String(x.id), t)
	for id in estado(j).torres.keys():
		if int(estado(j).get("treino", 0)) < 1 and not info(id).is_empty():  # saves de antes de 24/12: as guardiãs antigas ficaram para trás
			_treinar(j, id, estado(j).torres[id], t, 99)
		if info(id).is_empty():  # a torre saiu do mapa numa versão nova: a guardiã fica livre
			estado(j).torres.erase(id)
			continue
		_avancar_torre(j, id, estado(j).torres[id], t)
	estado(j).treino = 1
	_nivel_fixo = 0
	PlacarOrdens.fechar(j, t)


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
	var passo := passo_s()
	var n := int((t - int(tr.visto)) / passo)
	var maximo := int(48 * HORA / passo)
	if n > maximo:  # muito tempo fora: dois dias bastam para tudo o que podia acontecer
		if minha_guarda(tr).is_empty():
			tr.visto = int(tr.visto) + (n - maximo) * passo
		n = maximo
	for i in n:
		tr.visto = int(tr.visto) + passo
		_passo(j, id, tr, int(tr.visto))
	if t - int(tr.visto) >= passo:
		tr.visto = t


static func passo_s() -> int:
	return int(cfg().npc.passo_min) * 60


## A chance de a guardiã segurar um ataque: descansada, com IV bom e aliados ao lado, ela aguenta mais.
static func chance_segurar(j: Jogador, tr: Dictionary, g: Dictionary) -> float:
	var c: Dictionary = cfg().npc.segurar
	var m := mistico_de(j, g)
	var iv := 0.5
	if m:
		iv = (int(m.iv.hp) + int(m.iv.atk) + int(m.iv.def)) / 45.0
	return minf(float(c.max), float(c.base) + float(c.animo) * float(g.animo) / 100.0 + float(c.iv) * iv + float(c.aliado) * (tr.guardas.size() - 1))


## Um mago rival ataca a torre com a sua guardiã. Devolve se ela segurou.
static func atacar_minha(j: Jogador, tr: Dictionary, r: RandomNumberGenerator, t := -1) -> bool:
	var meu := minha_guarda(tr)
	var segurou := r.randf() < chance_segurar(j, tr, meu)
	if segurou:
		meu["defesas"] = int(meu.get("defesas", 0)) + 1
		PlacarOrdens.defendeu(j, t if t >= 0 else agora())
	for g in tr.guardas:
		g.animo = maxf(0.0, float(g.animo) - float(cfg().animo.ataque_segurou if segurou else cfg().animo.ataque_acertou))
	return segurou


## 10 minutos de guerra nesta torre.
static func _passo(j: Jogador, id: String, tr: Dictionary, t: int) -> void:
	var passo := passo_s()
	var r := _rng(j, id, int(t / passo))
	var n: Dictionary = cfg().npc
	var meu := minha_guarda(tr)
	if not so_lendarias(id):  # o Ermo só abre no 40: o placar é a guerra dos reinos, que todo mundo alcança
		PlacarOrdens.segurou(j, tr, t, passo)
	if int(t / HORA) != int((t - passo) / HORA):
		_treinar(j, id, tr, t, 1)
	for g in tr.guardas:
		g.animo = maxf(0.0, float(g.animo) - clampf(float(t - int(g.desde)), 0.0, passo) / HORA * float(cfg().animo.por_hora))
	var rival := ""
	var o_rival := ""
	if not meu.is_empty():
		_pagar_guarda(j, id, meu, t)
		# um mago andarilho que agiu aqui agora há pouco já valeu por este passo; quem defendeu ganha uns minutos de paz
		var folga: bool = t - int(Andarilhos.estado(j).torre.get(id, 0)) < passo
		if not folga and t - int(meu.desde) > int(n.graca_min) * 60 and r.randf() < float(n.chance_ataque):
			var outras := ordens().filter(func(o): return o != ordem(j))
			o_rival = outras[r.randi() % outras.size()]
			rival = String(n.magos[r.randi() % n.magos.size()])
			atacar_minha(j, tr, r, t)
		elif tr.guardas.size() < int(n.guardas_max) and r.randf() < float(n.chance_aliado):
			tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))  # um aliado da mesma cor veio ajudar
	elif not tr.guardas.is_empty() and tr.guardas.size() < int(n.guardas_max) and r.randf() < float(n.chance_reforco):
		tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))
	for g in tr.guardas.duplicate():
		if float(g.animo) <= 0.0:
			tr.guardas.erase(g)
			if String(g.uid) != "":
				_voltou(j, id, g, t, "%s, da %s, venceu" % [rival, nome_ordem(o_rival)] if rival != "" else "ela ficou sem ânimo")
				if rival != "":
					PlacarOrdens.anotar_queda(j, id, rival, o_rival, j.buscar(String(g.uid)), t)
	if tr.guardas.is_empty():
		_ocupar_npc(j, id, tr, t, r)
		if o_rival != "":  # quem derrubou fica com a torre
			tr.ordem = o_rival
			for g in tr.guardas:
				g.sp = especie_da_torre(j, id, o_rival, int(g.nivel), r)
			tr.guardas[0].mago = rival
	elif meu.is_empty() and t - int(Andarilhos.estado(j).torre.get(id, 0)) >= passo and r.randf() < float(cfg().placar.chance_guerra):
		_virar(j, id, tr, t, r)


## As Ordens também brigam entre si, e aliados seus tomam torres: sem isso o placar ficaria parado.
static func _virar(j: Jogador, id: String, tr: Dictionary, t: int, r: RandomNumberGenerator) -> void:
	var nova: Array = ordens().filter(func(o): return o != String(tr.ordem))
	var o := String(nova[r.randi() % nova.size()])
	if o == ordem(j) and r.randf() >= float(cfg().placar.chance_aliada):
		return
	tr.ordem = o
	tr.guardas = []
	for i in r.randi_range(int(cfg().npc.guardas_min), int(cfg().npc.guardas_max) - 1):
		tr.guardas.append(_guarda_npc(j, id, String(tr.ordem), t, r))


static func _noticia(j: Jogador, icone: String, titulo: String, texto: String, cor_n: Color) -> void:
	estado(j).noticias.append([icone, titulo, texto, "#" + cor_n.to_html(false)])
	if estado(j).noticias.size() > 6:
		estado(j).noticias.pop_front()


## O que aconteceu nas suas torres, do mais novo para o mais velho: [[t, texto, bom]].
static func anotar(j: Jogador, t: int, texto: String, bom: bool) -> void:
	var h: Array = estado(j).historico
	h.push_front([t, texto, bom])
	if h.size() > 12:
		h.pop_back()


## A guardiã foi derrubada: volta para casa com o que ganhou, e o jogador fica sabendo na hora.
static func _voltou(j: Jogador, id: String, g: Dictionary, t: int, motivo: String) -> void:
	var m := j.buscar(String(g.uid))
	var n := lumes_ao_voltar(j, g, t)
	var pago := texto_lumes(ganhar_lumes(j, n, t)) if n > 0 else ""
	if m:
		var d := int(g.get("defesas", 0))
		var txt := "Torre %s: %s. Ficou %s%s." % [info(id).nome, motivo, tempo_curto(t - int(g.desde)), " e segurou %d ataque%s" % [d, "" if d == 1 else "s"] if d > 0 else ""]
		_noticia(j, "res://arte/criaturas/%s.png" % m.especie_id, "%s caiu!" % m.nome_exibido(), txt + (" " + pago if pago != "" else ""), Color("#ff9a7a"))
		estado(j).noticias.back().append_array(["queda", n])
		anotar(j, t, "%s caiu na Torre %s%s" % [m.nome_exibido(), info(id).nome, ": " + pago if pago != "" else ""], false)


static func tempo_curto(s: int) -> String:
	var mi := maxi(0, int(s / 60))
	return "%d min" % mi if mi < 60 else ("%d h %02d" % [int(mi / 60), mi % 60])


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
		anotar(j, t, "%s fez 5 horas na Torre %s: %s" % [nome, info(id).nome, texto_lumes(x)], true)
		_noticia(j, "lume", "Mais uma torre firme!", "%s segura a Torre %s. %s." % [nome, info(id).nome, texto_lumes(x)], cor_clara(ordem(j)))
		return
	e.premio_dia = hoje(t)
	e.diarias = int(e.diarias) + 1
	var r := ganhar_lumes(j, int(c.diaria), t)
	var extras: Array = []
	for it in c.itens_diaria:
		j.inventario.adicionar(String(it[0]), int(it[1]))
		extras.append("+%d %s" % [int(it[1]), Dados.itens.get(it[0], {}).get("nome", it[0])])
	anotar(j, t, "Recompensa do dia com %s: %s" % [nome, texto_lumes(r)], true)
	_noticia(j, "lume", "Recompensa do dia!", "%s segurou a Torre %s por 5 horas. %s, %s." % [nome, info(id).nome, texto_lumes(r), ", ".join(extras)], Color("#ffe27a"))


## Segundos que faltam para a próxima recompensa desta guardiã (0 = já saiu a de hoje).
static func falta_recompensa(g: Dictionary, t := -1) -> int:
	if t < 0:
		t = agora()
	if int(g.pago) == hoje(t):
		return 0
	return maxi(1, int(cfg().lumes.horas) * HORA - (t - int(g.desde)))


# ================================================================ pôr, tirar e alimentar

## Por que a criatura não pode defender ("" = pode). `id`: a torre, quando já se sabe qual.
static func motivo_guarda(j: Jogador, m: Mistico, id := "") -> String:
	if m == null:
		return "Escolha uma criatura."
	if id != "" and so_lendarias(id) and not m.raridade in Dados.LENDARIAS:
		return "As torres do Ermo só aceitam lendárias e míticas."
	if m.uid == j.companheiro_uid:
		return "%s é sua companheira de passeio." % m.nome_exibido()
	if Montarias.estado(j).montado and Montarias.escolhida(j) == m:
		return "%s está levando você." % m.nome_exibido()
	if m.caido():
		return "%s está caída. Levante com uma Poção antes." % m.nome_exibido()
	return Guilda.motivo_criatura(j, m)


static func candidatas(j: Jogador, id := "") -> Array:
	var r: Array = j.estabulo.filter(func(m): return motivo_guarda(j, m, id) == "")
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
		porque = motivo_guarda(j, m, id)
	if porque != "":
		return porque
	var tr := torre(j, id, t)
	if tr.guardas.is_empty():
		tr.visto = t
	tr.ordem = ordem(j)
	tr.guardas.append({"sp": m.especie_id, "nivel": m.nivel, "semente": 0, "mago": j.nome, "animo": 100.0, "desde": t, "uid": m.uid, "pago": -1, "defesas": 0})
	if t - int(tr.get("retomada", 0)) < 1800:  # pôs alguém logo depois de retomar: esta guarda também rende mais
		tr.guardas.back()["retomada"] = true
	tr.erase("retomada")
	return ""


## Lumes que a guardiã traz para casa, caindo ou chamada: pelo tempo de guarda e por ataque segurado.
static func lumes_ao_voltar(_j: Jogador, g: Dictionary, t := -1) -> int:
	if t < 0:
		t = agora()
	var c: Dictionary = cfg().lumes
	var mi := int((t - int(g.desde)) / 60)
	var n := int(mi * float(c.por_hora) / 60.0) + int(g.get("defesas", 0)) * int(c.por_defesa) if mi >= int(c.volta_min) else 0
	return int(n * PlacarOrdens.mult_retomada()) if g.get("retomada", false) else n


## O que acontece se chamar a guardiã agora, para a pergunta da tela.
static func texto_chamar(j: Jogador, id: String) -> String:
	var tr := torre(j, id)
	var g := minha_guarda(tr)
	if g.is_empty():
		return ""
	var n := lumes_ao_voltar(j, g)
	var txt := "Ela traz %d Lumes pelo tempo de guarda e pelos ataques que segurou." % n
	if n == 0:
		txt = "Com menos de %d minutos de guarda ela volta sem Lumes." % int(cfg().lumes.volta_min)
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
		return {"ok": false, "texto": "Só as guardiãs da sua cor aceitam frutas e doces."}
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
		var t_desc := Descanso.usar(j) if venceu else ""
		if t_desc != "":
			textos.append(t_desc)
		for m in time:
			if Colecao.dar_xp_mistico(j, m, xp, venceu and (lutaram.is_empty() or m in lutaram), Progressao.quanto_vale("torre")) > 0:
				textos.append("%s subiu para o nível %d!" % [m.nome_exibido(), m.nivel])
		textos.push_front("+%d XP para o time" % (xp * Descanso.mult()))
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
		if mapa_id.begins_with("reino_") and not mapa_id in estado(j).mapas_tomados:
			estado(j).mapas_tomados.append(mapa_id)
		textos.append_array(somar_rush(j, t))
		PlacarOrdens.tomou(j, t)
		var volta := PlacarOrdens.retomou(j, id, t)
		if not volta.is_empty():
			tr["retomada"] = t
		var mult := PlacarOrdens.mult_retomada() if not volta.is_empty() else 1.0
		textos.push_front(("Retomada! %s perdeu a torre. " % volta.mago if not volta.is_empty() else "A torre ficou sem dono! ") + texto_lumes(ganhar_lumes(j, int(int(cfg().lumes.conquista) * mult), t)))
	j.inventario.adicionar("doce_animo", doces)
	textos.append("+%d Doce%s de Ânimo, +%d Seiva Arcana" % [doces, "s" if doces > 1 else "", ess])
	var qf: Array = Captura.dados().queda.ginasio
	textos.append(Captura.texto_frutas(Captura.ganhar_frutas(j, rng.randi_range(int(qf[0]), int(qf[1])), rng)))
	var esp := Espiritos.achados(j, "ginasio", rng)
	if esp != "":
		textos.append(esp)
	var arm := Armadura.achar(j, "ginasio", Campanha.elemento_do_mapa(String(info(id).get("mapa", ""))), rng) if tomou else ""
	if arm != "":
		textos.append(arm)
	return {"tomou": tomou, "textos": textos}


# ================================================================ rush: torres derrubadas no dia

static func rush_hoje(j: Jogador, t := -1) -> int:
	var r: Array = estado(j).rush
	return int(r[1]) if int(r[0]) == hoje(t if t >= 0 else agora()) else 0


## O próximo marco do rush ({} = já fez todos hoje).
static func proximo_rush(j: Jogador, t := -1) -> Dictionary:
	var n := rush_hoje(j, t)
	for m in cfg().rush.marcos:
		if int(m.torres) > n:
			return m
	return {}


## Mais uma torre no chão. Devolve os textos do prêmio, se bateu um marco.
static func somar_rush(j: Jogador, t: int) -> Array:
	var n := rush_hoje(j, t) + 1
	estado(j).rush = [hoje(t), n]
	j.diario["rush_recorde"] = maxi(n, int(j.diario.get("rush_recorde", 0)))  # conquistas
	for m in cfg().rush.marcos:
		if int(m.torres) == n:
			for it in m.itens:
				Rotina.dar(j, String(it[0]), int(it[1]))
			var pago := "%s, +%s" % [texto_lumes(ganhar_lumes(j, int(m.lumes), t)), Rotina.texto_itens(m.itens)]
			anotar(j, t, "Rush de %d torres: %s" % [n, pago], true)
			_noticia(j, "chama_sequencia", "Rush de %d torres!" % n, pago, Color("#ffb34d"))
			return ["Rush de %d torres no dia! %s" % [n, pago]]
	return ["Rush de hoje: %d torre%s" % [n, "" if n == 1 else "s"]]


# ================================================================ trocas de Lumes

static func trocas_hoje(j: Jogador, id: String, t := -1) -> int:
	var l: Dictionary = estado(j).loja
	return int(l.vezes.get(id, 0)) if int(l.dia) == hoje(t if t >= 0 else agora()) else 0


## Por que não dá para trocar agora ("" = dá).
static func motivo_troca(j: Jogador, o: Dictionary, t := -1) -> String:
	if trocas_hoje(j, String(o.id), t) >= int(o.por_dia):
		return "Volta amanhã"
	if lumes(j) < int(o.preco):
		return "Faltam %d" % (int(o.preco) - lumes(j))
	if (String(o.id).begins_with("bau_espiritual") or String(o.id).begins_with("espirito_")) and not Rotina.tem_bau(j):
		return "Abre com os Espíritos"
	return ""


static func trocar(j: Jogador, o: Dictionary, t := -1) -> String:
	if t < 0:
		t = agora()
	var porque := motivo_troca(j, o, t)
	if porque != "":
		return porque
	var e := estado(j)
	if int(e.loja.dia) != hoje(t):
		e.loja = {"dia": hoje(t), "vezes": {}}
	e.loja.vezes[o.id] = trocas_hoje(j, String(o.id), t) + 1
	e.lumes = int(e.lumes) - int(o.preco)
	Rotina.dar(j, String(o.id), int(o.qtd))
	return ""


# ================================================================ captura

## Depois da vitória: sorteia se alguém quer vir. Com o azar acumulado, uma hora é certa.
## No Ermo as guardiãs são lendárias: quando uma quer vir, as outras só no dia seguinte.
static func oferta(j: Jogador, caidas: Array, tomou: bool, rng: RandomNumberGenerator, id := "") -> Mistico:
	var e := estado(j)
	if so_lendarias(id):
		var c: Dictionary = cfg().captura
		if not lendaria_pode_vir(j) or rng.randf() >= float(c.lendaria_conquista if tomou else c.lendaria):
			return null
		var l := sortear_captura(caidas, tomou, rng, true)
		if l:
			e["lendaria_dia"] = hoje(agora())
		return l
	var m := sortear_captura(caidas, tomou, rng, int(e.sem_oferta) >= int(cfg().captura.sem_sorte))
	e.sem_oferta = 0 if m else int(e.sem_oferta) + 1
	return m


static func lendaria_pode_vir(j: Jogador) -> bool:
	return int(estado(j).get("lendaria_dia", -1)) != hoje(agora())


## O menor e o maior PM que o sorteio do IV pode dar a esta guardiã capturada.
static func faixa_pm(m: Mistico) -> Array:
	var lo := int(cfg().captura.iv_min)
	return [lo, 15].map(func(v): return Mistico.criar(m.especie_id, m.nivel, RandomNumberGenerator.new(), {"hp": v, "atk": v, "def": v}).pm())


## Uma guardiã vencida pode querer vir com você (null = nenhuma). Mesma espécie, no nível de chegada das torres,
## mas outro indivíduo: o IV é sorteado de novo (e muda o PM), com 100% raro e chance maior de vir Cintilante.
static func sortear_captura(caidas: Array, tomou: bool, rng: RandomNumberGenerator, certo := false) -> Mistico:
	var c: Dictionary = cfg().captura
	var ops := caidas.filter(func(g): return String(g.uid) == "")
	if ops.is_empty() or not certo and rng.randf() >= float(c.chance_conquista if tomou else c.chance):
		return null
	return guardia_capturavel(ops[rng.randi() % ops.size()], rng)


static func guardia_capturavel(g: Dictionary, rng: RandomNumberGenerator) -> Mistico:
	var c: Dictionary = cfg().captura
	var lo := 15 if rng.randf() < float(c.chance_perfeito) else int(c.iv_min)
	var m := Mistico.criar(String(g.sp), Progressao.nivel_chegada(String(g.sp), "torre", int(g.nivel)), rng, {"hp": rng.randi_range(lo, 15), "atk": rng.randi_range(lo, 15), "def": rng.randi_range(lo, 15)})
	m.sortear_sexo(rng)
	if rng.randf() < float(c.cintilante) * Mistico.mult_cintilante * Eventos.mult_cintilante():
		m.virar_cintilante(rng)
	m.sortear_golpes(rng)
	return m
