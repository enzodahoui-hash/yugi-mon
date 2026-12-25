extends SceneTree
## Magos andarilhos: quem está no mapa, o que fazem com as torres, limites da sua torre, duelo de rua, raid e desenho.
var falhas := 0
var j: Jogador
var m
const T0 := 1_800_000_000

func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.3).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _initialize() -> void:
	await process_frame
	Dados.garantir()
	j = Jogador.novo("Teste", "fogo", _rng(5))
	j.nivel = 26
	for i in 7:
		j.estabulo.append(Mistico.criar(["noctivento", "brasarion", "fumarel", "brasalim"][i % 4], 26, _rng(i)))
	_quem()
	_torres()
	_duelo()
	await _mundo()
	print("ANDARILHOS OK" if falhas == 0 else "ANDARILHOS %d FALHAS" % falhas)
	quit(falhas)


func _quem() -> void:
	j.nivel = 3
	_ok(Andarilhos.no_mapa(j, "reino_fogo", T0).is_empty(), "antes do nível dos ginásios não aparecem")
	j.nivel = 26
	Ginasios.escolher_ordem(j, "fogo")
	var a := Andarilhos.no_mapa(j, "reino_fogo", T0)
	_ok(a.size() == int(Andarilhos.cfg().por_mapa), "quatro no mapa")
	_ok(Andarilhos.aliado(j, a[0]), "o primeiro é da sua Ordem")
	_ok(a.slice(2).all(func(b): return not Andarilhos.aliado(j, b)), "há rivais")
	_ok(JSON.stringify(a) == JSON.stringify(Andarilhos.no_mapa(j, "reino_fogo", T0 + 30)), "são os mesmos durante o turno")
	_ok(JSON.stringify(a) != JSON.stringify(Andarilhos.no_mapa(j, "reino_fogo", T0 + 3 * 3600)), "mudam a cada 2 horas")
	_ok(Andarilhos.no_mapa(j, "casa_jogador", T0).is_empty(), "só onde há torres")
	for n in Andarilhos.cfg().visual:
		_ok(ResourceLoader.exists("res://arte/mapa/%s.png" % Andarilhos.cfg().visual[n][0]), "arte de " + n)
		_ok(n in Ginasios.cfg().npc.magos, n + " é um dos magos das torres")


func _torres() -> void:
	var r := _rng(2)
	var id := "fogo_1"
	var tr := Ginasios.torre(j, id, T0)
	var rival := {"nome": "Quirino", "ordem": "agua" if String(tr.ordem) != "agua" else "neve", "nivel": 25, "sp": "fumarel", "semente": 4}
	var a0: float = tr.guardas[0].animo
	var n0: int = tr.guardas.size()
	var x := Andarilhos.agir(j, id, rival, "atacar", r, T0)
	_ok(x.fez and (tr.guardas.size() < n0 or float(tr.guardas[0].animo) < a0), "atacar cansa as guardiãs")
	_ok(not Andarilhos.pode_atacar(j, id, rival, T0 + 30), "a torre descansa entre um ataque e outro")
	var t := T0
	for i in 12:
		t += 16 * 60
		if String(tr.ordem) == String(rival.ordem):
			break
		Andarilhos.agir(j, id, rival, "atacar", r, t)
	_ok(String(tr.ordem) == String(rival.ordem) and String(tr.guardas[0].mago) == "Quirino", "atacando sempre, ele toma a torre")
	t += 16 * 60
	n0 = tr.guardas.size()
	_ok(Andarilhos.agir(j, id, rival, "fortalecer", r, t).fez and tr.guardas.size() == n0 + 1, "e depois deixa mais uma de guarda")
	# a sua torre: 20 minutos de paz, depois um ataque a cada poucos minutos, que a guardiã segura ou não
	tr.guardas = []
	tr.ordem = ""
	_ok(Ginasios.colocar(j, id, j.estabulo[1], t) == "", "coloca a criatura")
	_ok(not Andarilhos.pode_atacar(j, id, rival, t + 10 * 60), "minutos de paz")
	Ginasios.cfg().npc.chance_ataque = 0.0
	t += 25 * 60
	_ok(Andarilhos.pode_atacar(j, id, rival, t), "depois pode")
	var antes := Ginasios.animo_agora(tr, tr.guardas[0], t)
	x = Andarilhos.agir(j, id, rival, "atacar", r, t)
	_ok(x.minha and absf(antes - Ginasios.animo_agora(tr, tr.guardas[0], t) - (8.0 if x.has("segurou") else 30.0)) < 0.1, "segurando perde 8 de ânimo, senão 30")
	_ok(not Andarilhos.pode_atacar(j, id, rival, t + 5 * 60), "uns minutos entre ataques")
	Andarilhos.espantar(j, id, t + 3600)
	_ok(not Andarilhos.pode_atacar(j, id, rival, t + 3600 + 15 * 60), "defender dá 20 minutos de paz")
	var amigo := {"nome": "Rosa", "ordem": "fogo", "nivel": 25, "sp": "fumarel", "semente": 9}
	_ok(not Andarilhos.pode_atacar(j, id, amigo, t + 9 * 3600), "aliado não ataca a sua torre")
	x = Andarilhos.agir(j, id, amigo, "fortalecer", r, t + 9 * 3600)
	_ok(x.fez and tr.guardas.size() == 2, "aliado deixa uma criatura ajudando a sua")
	Ginasios.recolher(j, id)
	for i in 30:
		var alvo := Andarilhos.escolher_alvo(j, "reino_fogo", rival, r, [], t + 20 * 3600)
		_ok(alvo.is_empty() or alvo[1] in ["raid", "fortalecer", "atacar", "ocupar"], "só vai aonde tem o que fazer")


## Torre vazia, disputa e aliado que defende, no mapa de verdade e com o relógio adiantado.
func _agilidade(u: AndarilhosUI) -> void:
	var t0 := Ginasios.agora()
	Ginasios.cfg().npc.chance_ataque = 0.0
	var id := "fogo_2"
	Raids.fendas_de(j, "reino_fogo").clear()
	var tr := Ginasios.torre(j, id)
	tr.guardas = []
	tr.ordem = ""
	tr.visto = t0
	u.ao_entrar()
	var s := 0.0
	var correu := false
	var disputas := 0
	var fotos := {}
	while s < 90.0 and tr.guardas.is_empty():
		s += 0.05
		Ginasios.agora_falso = t0 + int(s)
		var antes: Array = u.bots.map(func(b): return b.fase)
		u.processar(0.05)
		m._t += 0.05
		correu = correu or u.bots.any(func(b): return b.corre and b.alvo == id)
		for b in u.bots:
			if b.fase == "age" and b.acao == "ocupar" and float(b.t) < float(b.tt) * 0.5 and not fotos.has("vaga"):
				fotos["vaga"] = true
				_ok("tomar a torre" in u.dica(b.cel) or Andarilhos.aliado(j, b), "dá para impedir")
				await _de_perto(b, "andarilhos_vaga")
	_ok(correu and not tr.guardas.is_empty() and s >= 20.0 and s < 60.0, "torre vazia tomada em %d s" % int(s))
	print("  torre vazia tomada em %d s" % int(s))
	# dois rivais na mesma torre: brigam, um só fica
	var a: Dictionary = u.bots[2]
	var b2: Dictionary = {}
	for b in u.bots:
		if b.ordem != a.ordem:
			b2 = b
	for b in [a, b2]:
		u._descansar(b)
	var c := Ginasios.celula(id)
	a.cel = c + Vector2i(-2, 2)
	b2.cel = c + Vector2i(2, 2)
	for b in [a, b2]:
		b.vis = Vector2(b.cel)
		b.bicho = b.vis
	u._disputar(a, b2)
	_ok(a.fase == "disputa" and b2.fase == "disputa", "a disputa começa")
	for i in 30:
		u._andar(a, 0.05)
		u._andar(b2, 0.05)
	await _de_perto(a, "andarilhos_disputa")
	a.t = 0.0
	u._fim_disputa(a)
	_ok(a.fase != "disputa" and b2.fase != "disputa", "a disputa acaba para os dois")
	# atacaram a sua torre: o aliado corre para lá
	var ali: Dictionary = u.bots.filter(func(b): return Andarilhos.aliado(j, b))[0]
	u._descansar(ali)
	u._chamar_aliado("fogo_1")
	_ok(ali.fase == "anda" and ali.corre and ali.acao == "defender", "o aliado corre para defender")
	Ginasios.agora_falso = 0


func _de_perto(b: Dictionary, nome: String) -> void:
	m.pos = b.cel + Vector2i(0, 2)
	m.pos_vis = Vector2(m.pos)
	m._atualizar_camera()
	await _foto(nome)


func _duelo() -> void:
	var bot := {"nome": "Vera", "ordem": "neve", "nivel": 20, "sp": "fumarel", "semente": 7}
	_ok(Andarilhos.criaturas(bot).size() == 2 and Andarilhos.criaturas(bot)[1].uid != "", "duas criaturas")
	var time: Array = j.estabulo.slice(0, 6)
	var b := BatalhaGinasio.new(time, Andarilhos.criaturas(bot).map(func(x): return {"m": x, "fator": 1.0, "guarda": {}}), 3)
	b.caidas = [{}, {}]
	b.estado = BatalhaGinasio.Estado.VITORIA
	var l0 := Ginasios.lumes(j)
	_ok(Andarilhos.vale_premio(j, "Vera", T0), "vale prêmio")
	Andarilhos.fim_do_duelo(j, bot, b, time, T0)
	_ok(Ginasios.lumes(j) == l0 + int(Andarilhos.cfg().duelo_lumes), "Lumes do duelo")
	_ok(not Andarilhos.vale_premio(j, "Vera", T0), "uma vez por dia com cada mago")
	var xp0: int = time[0].xp
	Andarilhos.fim_do_duelo(j, bot, b, time, T0)
	_ok(Ginasios.lumes(j) == l0 + int(Andarilhos.cfg().duelo_lumes) and time[0].xp == xp0, "repetir não rende")
	_ok(Andarilhos.vale_premio(j, "Vera", T0 + 86400), "amanhã vale de novo")
	var ref := Andarilhos.reforcos_raid([bot, bot, bot], 3)
	_ok(ref.size() == int(Andarilhos.cfg().ajuda_raid) and ref[0][0] is Mistico, "no máximo dois na raid")


func _mundo() -> void:
	j.mundo.mapa = "reino_fogo"
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	Ginasios.estado(j).torres = {}
	m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.4).timeout
	m.revelado.fill(1)
	m._montar_minimapa()
	m.nevoa_cv.modulate.a = 0.0
	if m.faixa_zona:
		m.faixa_zona.modulate.a = 0.0
	var u: AndarilhosUI = m.andarilhos_ui
	_ok(u.bots.size() >= 3, "magos no mapa: %d" % u.bots.size())
	# andam sozinhos até uma torre e agem
	var chegou := false
	var de: Array = u.bots.map(func(b): return b.cel)
	for i in 4000:
		u.processar(0.05)
		chegou = chegou or u.bots.any(func(b): return b.fase == "age")
		for b in u.bots:
			_ok(m.mapa.passavel(b.cel), "nunca pisa em parede") if not m.mapa.passavel(b.cel) else null
	_ok(chegou and range(u.bots.size()).any(func(i): return i >= de.size() or u.bots[i].cel != de[i]), "andaram até as torres")
	# um rival ataca a minha torre
	var id := "fogo_1"
	var tr := Ginasios.torre(j, id)
	Ginasios.cfg().npc.chance_aliado = 0.0  # sem visita sorteada: a conta de guardiãs é exata
	tr.guardas = []
	tr.ordem = ""
	Ginasios.colocar(j, id, j.estabulo[2], Ginasios.agora() - 6 * 3600)
	Andarilhos.estado(j).torre.erase(id)
	var raids: Array = j.raid.fendas.get("reino_fogo", [])
	raids.assign(raids.filter(func(f): return String(f.get("torre", "")) != id))  # raid comum em cima da torre segura os ataques
	var rival: Dictionary = u.bots.filter(func(b): return not Andarilhos.aliado(j, b))[0]
	var amigo: Dictionary = u.bots.filter(func(b): return Andarilhos.aliado(j, b))[0]
	var cel := Ginasios.celula(id)
	for b in u.bots:
		b.fase = "descansa"
		b.t = 9999.0
	rival.cel = cel + Vector2i(1, 1)
	rival.vis = Vector2(rival.cel)
	rival.bicho = rival.vis + Vector2(1, 0)
	amigo.cel = cel + Vector2i(-2, 2)
	amigo.vis = Vector2(amigo.cel)
	amigo.bicho = amigo.vis + Vector2(-1, 0)
	rival.alvo = id
	rival.acao = "atacar"
	u._chegar(rival)
	_ok(u._atacando_a_minha(rival), "está atacando a minha torre")
	for b in u.bots:  # o aliado chamado não resolve a briga antes da sua luta
		if b != rival:
			b.merge({"fase": "descansa", "t": 9999.0, "alvo": "", "acao": "", "contra": "", "rota": []}, true)
	var passa: Dictionary = u.bots.filter(func(b): return b != rival and b != amigo)[0]
	var era: Vector2 = passa.vis
	passa.vis = rival.vis
	_ok(u.em(rival.cel) == rival, "quem passa ao lado não rouba a defesa")
	passa.vis = era
	m.pos = cel + Vector2i(1, 2)
	m.pos_vis = Vector2(m.pos)
	m.direcao = Vector2i.UP
	for i in 20:
		await process_frame
	_ok(u.dica(rival.cel).begins_with("[E] Defender"), "a dica fala em defender: " + u.dica(rival.cel) + " " + str(rival.fase) + " " + str(rival.acao) + " " + str(rival.t))
	_ok(m._texto_dica(rival.cel) == u.dica(rival.cel), "o mundo mostra a dica")
	await create_timer(9.0).timeout  # os prêmios de chegada saem da tela
	await _foto("andarilhos_ataque")
	# conversar e defender
	_ok(u._atacando_a_minha(rival), "continua atacando até você chegar")
	m.interagir(rival.cel)
	for i in 6:
		await process_frame
	await _foto("andarilhos_conversa")
	m._acoes._escolheu.emit(0)
	for i in 4:
		await process_frame
	var tb: TelaBatalhaGinasio = null
	for c in m.camada_modal.get_children():
		if c is TelaBatalhaGinasio:
			tb = c
	_ok(tb != null, "abriu a luta")
	if tb:
		tb.pausada = true
		for g in tb.b.guardas:
			g.hp = 1.0
		for i in 600:
			if tb.b.estado != BatalhaGinasio.Estado.LUTANDO:
				break
			tb.tocar()
			tb.avancar(0.05)
		await create_timer(1.6).timeout
		await _foto("andarilhos_venceu")
		tb.fechou.emit()
		for i in 5:
			await process_frame
		_ok(not m.bloqueado and rival.fase == "descansa", "ele foi embora")
		_ok(not Andarilhos.pode_atacar(j, id, rival), "a torre ficou em paz")
	# o aliado fortalece a minha
	Andarilhos.estado(j).torre.erase(id)
	amigo.alvo = id
	amigo.acao = "fortalecer"
	u._chegar(amigo)
	_ok(amigo.acao == "fortalecer", "o aliado veio fortalecer")
	await _foto("andarilhos_fortalece")
	var n0: int = tr.guardas.size()
	u._terminar(amigo)
	_ok(tr.guardas.size() == n0 + 1, "a minha torre ganhou uma ajudante")
	_ok(not u.na_raid("fogo_2").is_empty(), "alguém da minha Ordem corre para a raid")
	var f := {"torre": "fogo_2", "chefe": "fumarel", "estrelas": 3, "x": 0, "y": 0, "expira": Ginasios.agora() + 3000, "abre": 0}
	var te := TelaEntradaRaid.new()
	te.jogador = j
	te.ajudantes = m._magos_na_raid(f)
	te.fenda = f
	_ok(te.ajudantes.size() >= 1, "a entrada da raid mostra o mago")
	m.camada_modal.add_child(te)
	await _foto("andarilhos_raid")
	te.queue_free()
	await _agilidade(u)
	# salva e volta
	var k := Andarilhos.estado(j)
	_ok(JSON.parse_string(JSON.stringify(k)) is Dictionary, "o estado cabe no save")
