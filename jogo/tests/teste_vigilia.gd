extends SceneTree
## Vigília (o mago trabalha sozinho): relógio real, limite de horas, captura automática,
## mina alcançando o atraso, grama alta, sem selos, resumo e prints.

var cena: Control
var falhas := 0


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_vigilia.json"  # nunca toca no save real
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# ---------------------------------------------------------------- regras sem tela
	var v := Vigilia.comecar("grama", 1000.0)
	_checar(is_equal_approx(v.passo(1010.0), 10.0) and is_equal_approx(v.duracao(), 10.0), "conta o tempo real")
	_checar(v.passo(900.0) == 0.0, "relógio para trás não conta")
	_checar(v.encontros_devidos(65.0) == 2 and is_equal_approx(v.acum, 5.0), "um encontro a cada 30 s, o resto fica guardado")
	v.passo(1000.0 + 20 * 3600.0)
	_checar(is_equal_approx(v.duracao(), 12 * 3600.0) and v.fim != "", "para nas 12 horas")
	var j := Jogador.novo("Teste", "fogo", rng)
	Passos.estado(j).tinha["vigilia"] = true  # a Vigília abre no 10; aqui se testa ela
	for sid in ["cobre", "prata", "ouro"]:
		j.inventario.remover("selo_" + sid, j.inventario.quantidade("selo_" + sid))
	j.inventario.adicionar("selo_cobre", 40)
	# escolha dos selos: padrão só Cobre com 10 guardados; o que não foi marcado nunca é gasto
	_checar(Vigilia.selos_livres(j) == 30 and Vigilia.selo_da_vez(j) == "cobre", "sem escolher: só Cobre, guardando 10")
	j.inventario.adicionar("selo_prata", 15)
	Vigilia.definir(j, ["prata"], 5)
	_checar(Vigilia.selo_da_vez(j) == "prata" and Vigilia.selos_livres(j) == 10, "só Prata, guardando 5")
	for i in 30:
		Vigilia.tentar_captura(j, Mistico.criar("brasalho" if Dados.especies.has("brasalho") else Dados.especies.keys()[0], 5, rng), "Teste", rng)
	_checar(j.inventario.quantidade("selo_prata") == 5 and j.inventario.quantidade("selo_cobre") == 40, "gasta a Prata até a reserva e não toca no Cobre")
	_checar(not Vigilia.tem_selo(j), "na reserva ela para")
	Vigilia.definir(j, ["ouro", "cobre", "prata"], 0)
	_checar(Vigilia.selo_da_vez(j) == "cobre", "com vários marcados, o mais barato primeiro")
	Vigilia.definir(j, [], 0)
	_checar(Vigilia.selo_da_vez(j) == "", "nenhum marcado: não gasta nada")
	Vigilia.definir(j, ["cobre"], 0)
	var copia := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Vigilia.escolha(copia) == {"usar": ["cobre"], "reserva": 0}, "a escolha fica no save")
	var velho := j.to_dict()
	velho.erase("vigilia_selos")
	_checar(int(Vigilia.escolha(Jogador.from_dict(velho)).reserva) == 10, "save antigo abre com o padrão")
	var capt := 0
	var gastos := 0
	for i in 12:
		var m := Mistico.criar("brasalho" if Dados.especies.has("brasalho") else Dados.especies.keys()[0], 5, rng)
		var r := Vigilia.tentar_captura(j, m, "Teste", rng)
		gastos += int(r.selos)
		capt += 1 if r.resultado == "capturado" else 0
		_checar(r.resultado in ["capturado", "fugiu", "desistiu"], "resultado conhecido: %s" % r.resultado)
	_checar(j.inventario.quantidade("selo_cobre") == 40 - gastos, "cada arremesso gasta um selo")
	_checar(capt > 0, "a vigília captura alguém")
	var alvo_m := Mistico.criar("brasalho" if Dados.especies.has("brasalho") else Dados.especies.keys()[0], 5, rng)
	Talentos.essencia_captura(j, alvo_m, false)  # gasta o bônus da primeira do dia
	var cheia := Talentos.essencia_captura(j, alvo_m, true)
	Talentos.parte_captura = 0.25
	_checar(Talentos.essencia_captura(j, alvo_m, true) <= ceili(cheia * 0.25) + 1, "na Vigília a captura rende um quarto da Mística")
	Talentos.parte_captura = 1.0
	# ---------------------------------------------------------------- botão Fugir da batalha
	var jb := Jogador.novo("Teste", "fogo", rng)
	Passos.estado(jb).tinha["vigilia"] = true  # a Vigília abre no 10; aqui se testa ela
	var tb: Array[Mistico] = []
	tb.assign(jb.time())
	var bt := Batalha.new(tb, Mistico.criar(tb[0].especie_id, 5, rng), jb.deck)
	var aco_b := jb.inventario.aco_negro
	var xp_b := tb[0].xp
	bt.guiada = true
	_checar(not bt.fugir(), "na batalha guiada não dá para fugir")
	bt.guiada = false
	_checar(bt.fugir() and bt.estado == Batalha.Estado.FUGIU and bt.jogador_fugiu, "Fugir termina a batalha")
	Campanha.aplicar_resultado(jb, bt, "Teste")
	_checar(jb.inventario.aco_negro == aco_b and tb[0].xp == xp_b and jb.diario.vitorias == 0, "fugir não dá recompensa")
	# ---------------------------------------------------------------- no mundo
	cena = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = Jogador.novo("Teste", "fogo", rng)
	Passos.estado(cena.jogador).tinha["vigilia"] = true  # a Vigília abre no 10; aqui se testa ela
	cena.jogador.mundo["intro_feita"] = true
	cena.entrada_real = false
	root.add_child(cena)
	for i in 20: await process_frame
	for i in 40:  # passa a introdução, se aparecer
		if not cena.bloqueado:
			break
		cena._avancou.emit()
		for k in 6: await process_frame
	var jg: Jogador = cena.jogador
	# mina: uma hora com a janela "minimizada" (sem quadros) é alcançada de uma vez
	cena._entrar_mapa("int_mina_ozne_1", _chao(cena, "int_mina_ozne_1"))
	for i in 10: await process_frame
	_checar(not cena.pedras.is_empty(), "a mina tem pedras")
	var aco0 := jg.inventario.aco_negro
	var t0 := Time.get_unix_time_from_system()
	_checar(cena.iniciar_vigilia(t0), "começa a vigília na mina")
	_checar(cena.vigilia.modo == "mina" and cena.painel_vigilia.visible, "modo mina com painel")
	cena._processar_vigilia(t0 + 3600.0)
	var vm: Vigilia = cena.vigilia
	_checar(vm.batidas > 100, "uma hora dá muitas batidas (%d)" % vm.batidas)
	_checar(vm.aco > 0 and jg.inventario.aco_negro - aco0 == vm.aco, "o Aço da vigília vai para a mochila")
	# com o jogo rodando ele anda até uma pedra e bate
	var fim := Time.get_ticks_msec() + 15000  # por tempo, não por quadros: com o PC folgado 400 quadros passam rápido demais
	while cena.minerando == Vector2i(-1, -1) and Time.get_ticks_msec() < fim:
		await process_frame
	_checar(cena.minerando != Vector2i(-1, -1), "anda até uma pedra e começa a bater")
	for i in 20: await process_frame
	await _print("vigilia_mina")
	# a mineração continua com a mochila aberta (pedido do dono)
	var cel_m: Vector2i = cena.minerando
	var prog0: float = cena._progresso_batida
	cena.abrir_mochila()
	for i in 40: await process_frame
	_checar(cena.bloqueado and cena.minerando == cel_m and cena._progresso_batida != prog0, "segue minerando com a mochila aberta")
	_fechar_modal()
	for i in 3: await process_frame
	cena.parar_vigilia("Teste encerrou.")
	_checar(cena.vigilia == null and cena.bloqueado, "parar mostra o resumo")
	for i in 5: await process_frame
	await _print("vigilia_resumo_mina")
	_fechar_modal()
	# grama alta: sem selo não começa
	cena._entrar_mapa("reino_inicial", _grama(cena))
	for i in 10: await process_frame
	cena.caminho.clear()
	for sid in ["cobre", "prata", "ouro"]:
		jg.inventario.remover("selo_" + sid, jg.inventario.quantidade("selo_" + sid))
	_checar(not cena.iniciar_vigilia(), "sem selos a vigília na grama não começa")
	jg.inventario.adicionar("selo_cobre", 400)
	# o botão da Vigília pergunta os selos antes
	jg.inventario.adicionar("selo_prata", 30)
	jg.inventario.adicionar("selo_ouro", 8)
	cena.alternar_vigilia()
	for i in 6: await process_frame
	var ts: TelaSelosVigilia = null
	for c in cena.camada_modal.get_children():
		if c is TelaSelosVigilia:
			ts = c
	_checar(ts != null and cena.vigilia == null, "na grama, a Vigília pergunta os selos antes de começar")
	await _print("vigilia_selos")
	ts.botoes["cobre"].pressed.emit()
	_checar(ts.botoes["comecar"].disabled, "nenhum selo marcado: não começa")
	ts.botoes["cobre"].pressed.emit()
	ts.botoes["reserva_0"].pressed.emit()
	ts.botoes["comecar"].pressed.emit()
	for i in 3: await process_frame
	_checar(cena.vigilia != null and not cena.bloqueado and cena._vig_selos.visible, "Começar fecha a tela e a vigília roda")
	cena.vigilia = null
	t0 = Time.get_unix_time_from_system()
	_checar(cena.iniciar_vigilia(t0), "começa a vigília na grama alta")
	cena._processar_vigilia(t0 + 3600.0)
	var vg: Vigilia = cena.vigilia
	_checar(vg != null and vg.encontros == 120, "uma hora: 120 encontros (%d)" % (vg.encontros if vg else -1))
	_checar(vg.capturas.size() > 0 and vg.selos_gastos > 0, "captura e gasta selos")
	_checar(jg.inventario.quantidade("selo_cobre") == 400 - vg.selos_gastos, "selos descontados")
	_checar(jg.inventario.quantidade("selo_prata") >= 30 and jg.inventario.quantidade("selo_ouro") >= 8, "Prata e Ouro intactos")
	for i in 10: await process_frame
	await _print("vigilia_grama")
	cena.parar_vigilia("Teste encerrou.")
	for i in 5: await process_frame
	await _print("vigilia_resumo_grama")
	_fechar_modal()
	# acabam os selos: ela para sozinha
	for sid in ["cobre", "prata", "ouro"]:
		jg.inventario.remover("selo_" + sid, jg.inventario.quantidade("selo_" + sid))
	jg.inventario.adicionar("selo_cobre", 3)
	t0 = Time.get_unix_time_from_system()
	cena.iniciar_vigilia(t0)
	cena._processar_vigilia(t0 + 3600.0)
	_checar(cena.vigilia == null, "sem selos a vigília para sozinha")
	_fechar_modal()
	cena.queue_free()
	for i in 5: await process_frame
	# batalha normal: botão Fugir aparece e sai sem recompensa
	var tela_b: Control = load("res://scenes/batalha.tscn").instantiate()
	tela_b.jogador = jg
	var tv: Array[Mistico] = []
	for m in jg.time():
		m.hp = m.hp_max
		tv.append(m)
	tela_b.time_inicial = tv
	tela_b.inimigo_inicial = Campanha.criar_selvagem(tv[0].especie_id, 5, tv.size(), rng)
	tela_b.amigavel = true
	root.add_child(tela_b)
	for i in 30: await process_frame
	var limite := Time.get_ticks_msec() + 6000  # o botão libera quando a abertura da batalha acaba (tempo, não quadros)
	while tela_b.btn_fugir != null and tela_b.btn_fugir.disabled and Time.get_ticks_msec() < limite:
		await process_frame
	_checar(tela_b.btn_fugir != null and tela_b.btn_fugir.visible and not tela_b.btn_fugir.disabled, "batalha normal tem o botão Fugir")
	await _print("batalha_fugir")
	var saidas0 := int(jg.diario.get("saidas", 0))
	var terminou := [false]
	tela_b.terminou.connect(func(b): terminou[0] = true; Campanha.aplicar_resultado(jg, b, "Teste"))
	tela_b.btn_fugir.pressed.emit()
	for i in 30: await process_frame
	_checar(tela_b.batalha.jogador_fugiu, "clicar em Fugir sai da batalha")
	await _print("batalha_fugiu")
	tela_b._sair()
	for i in 5: await process_frame
	_checar(terminou[0] and int(jg.diario.get("saidas", 0)) == saidas0 + 1, "a saída é registrada sem recompensa")
	tela_b.queue_free()
	if falhas == 0:
		print("VIGILIA OK")
	quit(1 if falhas > 0 else 0)


func _fechar_modal() -> void:
	for c in cena.camada_modal.get_children():
		cena._fechar_modal(c)


func _chao(c: Control, mapa_id: String) -> Vector2i:
	var m := Mapa.carregar(mapa_id)
	for y in m.altura:
		for x in m.largura:
			if m.passavel(Vector2i(x, y)) and m.porta_em(Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return Vector2i(2, 2)


func _grama(c: Control) -> Vector2i:
	var m := Mapa.carregar("reino_inicial")
	for y in m.altura:
		for x in m.largura:
			if m.tile(Vector2i(x, y)) == "\"" and m.passavel(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(2, 2)


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
