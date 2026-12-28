extends SceneTree
## Choque de Magos com os outros magos: ficha de cada um, equilíbrio por divisão e os duelos dentro do mundo
## (aluno, Liga com limite de PM, Três Rivais e a série do Circuito), com prêmio pago uma vez só.

var falhas := 0
var m
var j: Jogador


func _ok(v: bool, nome: String) -> void:
	if not v:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_choque_magos.json"
	Dados.garantir()
	_fichas()
	_equilibrio()
	if DisplayServer.get_name() != "headless":
		await _mundo()
	print("Tudo certo: teste_choque_magos OK" if falhas == 0 else "%d falhas" % falhas)
	quit(1 if falhas else 0)


func _fichas() -> void:
	var conjuntos := {}
	for id in Rivais.dados().magos:
		var f := DueloChoque.mago(id)
		_ok(String(f.nome) == String(Rivais.info(id).nome) or id == "arena_vela", "%s tem ficha" % id)
		var ms: Array = f.manias
		_ok(ms.size() == 4 or id == "arena_vela", "%s tem 4 manias (%d)" % [id, ms.size()])
		_ok(ms.any(func(x): return x.quando == "abertura"), "%s tem mania de abertura" % id)
		for momento in ["pede", "aceita", "corre", "venceu", "perdeu"]:
			_ok(not (f.falas.get(momento, []) as Array).is_empty(), "%s fala em '%s'" % [id, momento])
		_ok((f.deck as Array).filter(func(c): return DueloChoque.texto_carta(String(c)) != "").size() >= 5, "%s tem cartas que servem no Choque" % id)
		_ok((Retratos.corpo(Retratos.id_de(String(f.nome))) != null or String(f.sprite) != "" or String(Rivais.info(id).get("sprite", "")) != "" or id.begins_with("aluno_")), "%s tem figura" % id)
		conjuntos[str(ms)] = true
	_ok(conjuntos.size() >= 12, "os magos não jogam todos iguais (%d jeitos)" % conjuntos.size())
	_ok(DueloChoque.mago("aluno_fogo_darian").manias == DueloChoque.mago("aluno_neve_darian").manias, "o Darian é o mesmo em todos os reinos")
	var jj := Jogador.new()
	DueloChoque.aprender_mania(jj, "aluno_fogo_darian")
	_ok(DueloChoque.manias_vistas(jj, "aluno_neve_darian") == 1, "a mania percebida vale para a pessoa")
	var ant := 0.0
	for k in 7:
		var f := DueloChoque.no_circuito("liga_fogo_0", k, false)
		_ok(float(f.dano) > ant and f.deck == Circuito.deck("liga_fogo_0", k), "a divisão %d é mais forte que a de baixo" % k)
		ant = float(f.dano)


func _time(jog: Jogador, sem: int, nv: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sem
	var ids: Array = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].raridade) in ["comum", "incomum", "rara"])
	jog.time_ids.clear()
	for i in 3:
		var x := Mistico.criar(Rivais.forma(Progressao.especie_base(String(ids[r.randi_range(0, ids.size() - 1)])), nv), nv, r)
		x.sortear_golpes(r)
		jog.adicionar_mistico(x)
		jog.time_ids.append(x.uid)


## Quanto vence quem joga bem sem ler as manias ("mago") e quem só ataca, por divisão do Circuito e por estilo.
func _equilibrio() -> void:
	var n := 128 if DisplayServer.get_name() == "headless" else 32
	var ids: Array = Rivais.dados().magos.keys()
	for div in [0, 3, 6]:
		var v := {"mago": 0, "ataca": 0}
		for i in n:
			var id: String = ids[i % ids.size()]
			var liga: String = ["livre", "crescente", "plena"][i % 3]
			for modo in v:
				var r := RandomNumberGenerator.new()
				r.seed = i
				var jj := Jogador.novo("Lua", "fogo", r)
				_time(jj, i * 31 + div, 38)
				var t: Array = jj.time()
				var alvo: int = Runas.pm_alvo(t, liga, 0) if Runas.teto(liga) > 0 else ChoqueUI.pm_do_rival(t, int(Circuito.info(div).nivel_rel))
				var ini := Rivais.montar(jj, id, 3, 38, alvo)
				Runas.aplicar_rival(ini, liga)
				Runas.aplicar(t, liga)
				var f := DueloChoque.no_circuito(id, div, false)
				var d := DueloChoque.new(t, ini, DueloChoque.mago("treinadora_vela").deck, f.deck, i)
				var ele := MagoChoque.new(d, 1, f, i + 5)
				var eu := MagoChoque.new(d, 0, {"forca": [0.45, 0.8]}, i + 9)
				for k in 300:
					if d.estado == DueloChoque.Estado.FIM:
						break
					match d.estado:
						DueloChoque.Estado.ESCOLHA:
							if modo == "ataca":
								d.jogar(0, "atacar", -1, eu.carta())
							else:
								eu.jogar()
							ele.jogar()
						DueloChoque.Estado.CHOQUE:
							d.resolver_choque(eu.forca(), ele.forca())
						DueloChoque.Estado.TROCA:
							for q in 2:
								if d.falta_entrar(q):
									d.entrar(q, (eu if q == 0 else ele).melhor_reserva())
				_ok(d.estado == DueloChoque.Estado.FIM, "todo duelo acaba")
				v[modo] += int(d.vencedor == 0)
		print("divisão %d: joga bem %d%%, só ataca %d%%" % [div, 100 * v.mago / n, 100 * v.ataca / n])
		if n >= 100:
			_ok(100 * v.mago / n >= 28 and 100 * v.mago / n <= 78, "divisão %d possível e não de graça" % div)
			_ok(v.ataca < v.mago, "só atacar é pior na divisão %d" % div)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/choque_%s.png" % nome)


## Joga a tela aberta até o fim. `vence`: null = como sair; true/false = o rival (ou você) começa quase sem vida.
func _jogar(vence: bool, foto := "") -> void:
	var t: TelaChoque
	for i in 240:
		await process_frame
		t = m.choque_ui.tela
		if is_instance_valid(t) and t.is_inside_tree() and t.d == null:
			break
	if not is_instance_valid(t):
		_ok(false, "a tela do Choque abre")
		return
	if foto != "":
		await create_timer(0.3).timeout
		await _foto(foto + "_preparo")
	t.ritmo = 12.0
	t.comecar(true)
	for l in t.d.lados[1 if vence else 0].time:
		l.hp = 1.0
	var eu := MagoChoque.new(t.d, 0, {"forca": [0.6, 0.9]}, 3)
	if foto != "":
		t.ritmo = 1.0
		await create_timer(1.6).timeout
		t.pausada = true
		await _foto(foto)
		t.pausada = false
		t.ritmo = 12.0
	var ini := Time.get_ticks_msec()
	while t.d.estado != DueloChoque.Estado.FIM and Time.get_ticks_msec() - ini < 40000:
		await process_frame
		if t._escolhendo:
			t.escolher("atacar")
		elif t.d.estado == DueloChoque.Estado.PEDIDO and t.d.pendente == 1:
			t.responder(true)
		elif t.d.estado == DueloChoque.Estado.TROCA and t.d.falta_entrar(0):
			t.entrar(eu.melhor_reserva())
	_ok(t.d.estado == DueloChoque.Estado.FIM and (t.d.vencedor == 0) == vence, "o duelo acaba como esperado")
	var ref: Array = [t]
	for i in 900:
		await process_frame
		if not (ref[0] as TelaChoque).find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "Continuar").is_empty():
			break
	if foto != "":
		await create_timer(0.4).timeout
		await _foto(foto + "_fim")
	t.fechou.emit("")
	await process_frame


func _abrir_mundo() -> void:
	seed(4)
	j = Jogador.novo("Lua", "fogo", RandomNumberGenerator.new())
	j.genero = "menino"
	j.nivel = 32
	_time(j, 21, 30)
	j.deck = ["furia_arcana", "furia_arcana", "escudo_runas", "bencao", "toque_glacial", "muralha_basalto", "maldicao", "brasa_viva"]
	j.mundo["intro_feita"] = true
	j.mundo["nivel_festejado"] = 99
	m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	for i in 6:
		await process_frame


func _mundo() -> void:
	await _abrir_mundo()
	# aluno: vitória paga os 25% de quem vence na mão, conta no placar dele e nos pontos de Choque
	var aco: int = j.inventario.aco_negro
	var lutou := [false]
	var fim := {}
	var duelo := func(cfg: Dictionary):
		fim["ok"] = await m._acoes.duelo(cfg, lutou)
		fim["pronto"] = true
	duelo.call({"nome": "Darian", "rival": "aluno_fogo_darian", "n": 5, "choque": true, "runa": "livre", "aco": 1000, "legenda": "Aluno da Academia"})
	await _jogar(true, "darian")
	await create_timer(0.2).timeout
	_ok(fim.get("ok", false) and lutou[0] and m._acoes.venceu_na_mao, "a vitória no Choque volta para quem chamou")
	_ok(j.inventario.aco_negro == aco + 250, "quem chamou paga o Aço; aqui só os 25%% (%d)" % (j.inventario.aco_negro - aco))
	_ok(Rivais.placar(j, "aluno_fogo_darian") == Vector2i(1, 0) and int(DueloChoque.ficha(j).vitorias) == 1, "conta no placar do Darian")
	_ok(j.time().all(func(x): return x.hp == x.hp_max), "ninguém sai machucado")
	# Liga com limite: encolhe só durante o duelo, e a derrota difícil não corta a sequência
	fim.clear()
	j.diario["seq_vitorias"] = 6
	var pm: int = j.time()[0].pm()
	duelo.call({"nome": "Rubi Chama", "rival": "liga_fogo_1", "n": 3, "choque": true, "runa": "crescente", "grupo": "liga", "revanche": false, "legenda": "Liga do Fogo  ·  duelo 2 de 5", "musica": "batalha_ginasio"})
	await process_frame
	await process_frame
	_ok(j.time().all(func(x): return x.pm() <= 1000) and m.choque_ui.tela.rivais.all(func(x): return x.pm() <= 1000), "os dois lados cabem no limite")
	await _jogar(false, "liga")
	await create_timer(0.2).timeout
	_ok(not fim.get("ok", true) and j.time()[0].pm() == pm and j.time()[0].teto_pm == 0, "o limite sai depois do duelo")
	_ok(Sequencia.atual(j) == 6, "derrota na Liga não corta a sequência")
	# Três Rivais: um por semana, com o prêmio de sempre
	m.bloqueado = false
	m.rivais_ui.abrir()
	await create_timer(0.3).timeout
	await _foto("tres_rivais")
	(m.camada_modal.get_child(-1) as TelaRivais).botoes_choque.darian.pressed.emit()
	await _jogar(true)
	await create_timer(0.3).timeout
	_ok(TresRivais.duelou(j, "darian") and "darian" in TresRivais.estado(j).venceu, "o duelo marcado da semana vale no Choque")
	await _fechar()
	# Circuito: a série guarda o jeito escolhido e segue nele
	m.bloqueado = false
	m.circuito_ui.abrir()
	await create_timer(0.3).timeout
	await _foto("circuito_escolha")
	var tc: TelaCircuito = m.camada_modal.get_child(-1)
	_ok(tc.btn_classico != null, "antes da série dá para escolher o jeito")
	tc.btn_duelar.pressed.emit()
	await _jogar(true, "circuito")
	await create_timer(0.3).timeout
	var s: Dictionary = Circuito.estado(j).serie
	_ok(bool(s.get("choque", false)) and s.res == [true], "a vitória entra na série (%s)" % str(s.get("res")))
	tc = m.camada_modal.get_child(-1)
	_ok(tc.btn_classico == null, "no meio da série o jeito não muda")
	await _foto("circuito_serie")
	# voltar sem lutar não gasta o duelo da série
	tc.btn_duelar.pressed.emit()
	for i in 10:
		await process_frame
	m.choque_ui.tela.fechou.emit("saiu")
	for i in 5:
		await process_frame
	_ok((Circuito.estado(j).serie.res as Array).size() == 1, "sair antes de começar não conta derrota")


func _fechar() -> void:
	for c in m.camada_modal.get_children():
		m._fechar_modal(c)
	await process_frame
	await process_frame
