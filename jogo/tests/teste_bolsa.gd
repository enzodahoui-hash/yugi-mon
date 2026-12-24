extends SceneTree
## Bolsa de Criaturas (24/12): IV na carta, descarte das repetidas fracas, limite ampliável, bolsa cheia na captura e na
## Vigília, e a guardiã que volta do ginásio com os Lumes das horas.

var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _iv(m: Mistico, a: int, d: int, h: int) -> Mistico:
	m.iv = {"atk": a, "def": d, "hp": h}
	m.recalcular(true)
	return m


func _initialize() -> void:
	await process_frame
	Jogador.caminho_save = "user://teste_save_bolsa.json"
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 30
	var esp := "raposaurora" if Dados.especies.has("raposaurora") else String(j.estabulo[0].especie_id)
	var bom := _iv(Mistico.criar(esp, 20, rng), 14, 15, 14)
	var forte := _iv(Mistico.criar(esp, 35, rng), 7, 8, 6)
	var fraca := _iv(Mistico.criar(esp, 10, rng), 2, 3, 1)
	var fav := _iv(Mistico.criar(esp, 9, rng), 1, 1, 1)
	fav.favorito = true
	var cint := _iv(Mistico.criar(esp, 8, rng), 1, 1, 1)
	cint.cintilante = true
	var gin := _iv(Mistico.criar(esp, 7, rng), 1, 1, 1)
	for m in [bom, forte, fraca, fav, cint, gin]:
		j.estabulo.append(m)
	# guardiã: conta como em uso e volta com Lumes
	var t0 := Ginasios.agora()
	var tid := "fogo_1"
	var tr := Ginasios.torre(j, tid)
	tr.guardas = [{"sp": gin.especie_id, "nivel": gin.nivel, "semente": 0, "mago": j.nome, "animo": 100.0, "desde": t0 - 3 * 3600 - 60, "uid": gin.uid, "pago": -1}]
	tr.ordem = "fogo"
	_checar(Ginasios.torre_de(j, gin.uid) == tid, "acha a torre da guardiã")
	var l := Bolsa.fracas(j)
	_checar(l.size() == 1 and l[0].m == fraca and l[0].melhor == forte, "só a fraca sai: %s" % str(l.map(func(x): return x.m.pm())))
	_checar(Bolsa.motivo_ficar(j, fav) != "" and Bolsa.motivo_ficar(j, cint) != "" and Bolsa.motivo_ficar(j, gin) != "" and Bolsa.motivo_ficar(j, j.estabulo[0]) != "", "protegidas")
	var lum := Ginasios.lumes(j)
	_checar(Ginasios.texto_chamar(j, tid).contains("vaga"), "avisa que a torre fica vaga")
	Ginasios.recolher(j, tid, t0)
	_checar(Ginasios.lumes(j) == lum + 36 and tr.guardas.is_empty() and String(tr.ordem) == "", "3 horas pagam 36 Lumes e a torre fica vaga (%d)" % (Ginasios.lumes(j) - lum))
	tr.guardas = [{"sp": gin.especie_id, "nivel": gin.nivel, "semente": 0, "mago": j.nome, "animo": 100.0, "desde": t0 - 600, "uid": gin.uid, "pago": -1}]
	Ginasios.recolher(j, tid, t0)
	_checar(Ginasios.lumes(j) == lum + 36, "menos de 15 minutos não paga")
	# descarte
	var frag := Progressao.chave_fragmento(Progressao.especie_base(esp))
	var f0 := j.inventario.quantidade(frag)
	var n0 := j.estabulo.size()
	var p := Bolsa.descartar(j, [fraca, fav, bom, j.estabulo[0]])
	_checar(int(p.quantas) == 2 and j.estabulo.size() == n0 - 2 and fav in j.estabulo and j.inventario.quantidade(frag) == f0 + int(p.total), "descarta só quem pode e paga fragmentos")
	# limite e ampliação
	_checar(Bolsa.limite(j) == 200, "200 lugares no começo (%d)" % Bolsa.limite(j))
	Ginasios.estado(j).lumes = 60
	_checar(Bolsa.preco(j) == 60 and Bolsa.ampliar(j) == "" and Bolsa.limite(j) == 220 and Ginasios.lumes(j) == 0 and Bolsa.preco(j) == 70, "amplia com Lumes")
	j.oficina.append("bolsa_criaturas_1")
	_checar(Bolsa.limite(j) == 270, "Bolsa Reforçada dá +50")
	# save cheio de criaturas nasce com folga; bolsa cheia trava só a comum
	var k := Jogador.novo("Cheio", "fogo", rng)
	var ids: Array = Dados.especies.keys().filter(func(id): return Dados.especies[id].raridade == "comum").slice(0, 12)
	while k.estabulo.size() < 260:
		var m := Mistico.criar(ids[rng.randi() % ids.size()], rng.randi_range(3, 40), rng)
		m.sortear_individuo(rng, 0, false)
		k.estabulo.append(m)
	_checar(Bolsa.limite(k) == 290 and not Bolsa.cheia(k), "save cheio ganha folga (%d)" % Bolsa.limite(k))
	while k.estabulo.size() < 290:
		k.estabulo.append(Mistico.criar(ids[0], 5, rng))
	var comum := Mistico.criar(ids[1], 5, rng)
	var lend: String = Dados.especies.keys().filter(func(id): return Dados.especies[id].raridade == "lendaria")[0]
	_checar(Bolsa.trava_captura(k, comum) and not Bolsa.trava_captura(k, Mistico.criar(lend, 5, rng)), "trava a comum, nunca a lendária")
	k.adicionar_mistico(comum, "teste")
	_checar(Bolsa.abrir_vaga(k) != null and k.estabulo.size() == 290, "Vigília troca pela mais fraca")
	var t1 := Time.get_ticks_msec()
	Bolsa.fracas(k)
	_checar(Time.get_ticks_msec() - t1 < 250, "lista rápida")
	k.salvar()
	_checar(int(Jogador.carregar().mundo.bolsa.cortesia) == 90, "save guarda a bolsa")
	# telas
	var col := TelaColecao.new()
	col.jogador = k
	root.add_child(col)
	col.ordem = "iv"
	col.atualizar()
	await _print("bolsa_colecao")
	col.abrir_descarte()
	var d: TelaDescarte = col._sub
	d.mudou.connect(func(): pass)
	_checar(d.marcadas.size() == Bolsa.fracas(k, 70).size() and not d.marcadas.is_empty(), "já abre com as fracas marcadas")
	await _print("bolsa_descarte")
	d.pedir()
	await _print("bolsa_pergunta")
	var antes := k.estabulo.size()
	var saem := d.marcadas.size()
	d.janela.btn_sim.pressed.emit()
	_checar(k.estabulo.size() == antes - saem, "o botão descarta as marcadas")
	await _print("bolsa_descartado")
	(d.botoes.mao as Button).pressed.emit()
	_checar(d.marcadas.is_empty() and not d._lista.is_empty(), "à mão começa sem marcar")
	await _print("bolsa_mao")
	col.queue_free()
	await process_frame
	# batalha com a bolsa cheia
	while k.estabulo.size() < Bolsa.limite(k):
		k.estabulo.append(_iv(Mistico.criar(ids[2], 5, rng), 3, 3, 3))
	var tb = load("res://scenes/batalha.tscn").instantiate() if ResourceLoader.exists("res://scenes/batalha.tscn") else null
	if tb:
		tb.jogador = k
		var tm: Array[Mistico] = [k.estabulo[0]]
		tb.time_inicial = tm
		tb.inimigo_inicial = Mistico.criar(ids[3], 5, rng)
		root.add_child(tb)
		for i in 10:
			await process_frame
		tb._mostrar_captura()
		await _print("bolsa_batalha_cheia")
		_checar(tb.btn_abrir_lugar != null, "batalha oferece descartar")
		tb.btn_abrir_lugar.pressed.emit()
		var td: TelaDescarte = tb.sobreposicao.get_child(-1)
		td.descartar()
		td.fechar.emit()
		_checar(not Bolsa.trava_captura(k, tb.batalha.inimigo), "abriu lugar")
		await process_frame
		tb.queue_free()
	# ficha da guardiã
	tr.guardas = [{"sp": gin.especie_id, "nivel": gin.nivel, "semente": 0, "mago": j.nome, "animo": 100.0, "desde": t0 - 2 * 3600 - 60, "uid": gin.uid, "pago": -1}]
	tr.ordem = "fogo"
	var tc = load("res://scenes/criatura.tscn").instantiate()
	tc.jogador = j
	tc.indice = j.estabulo.find(gin)
	root.add_child(tc)
	await _print("bolsa_ficha_ginasio")
	_checar(tc.btn_aprendizes.text == "Chamar do ginásio", "ficha tem o botão")
	tc.btn_aprendizes.pressed.emit()
	await _print("bolsa_chamar")
	tc.janela.btn_sim.pressed.emit()
	_checar(j.onde_esta(gin.uid) == "", "voltou para casa")
	print("BOLSA OK" if falhas == 0 else "BOLSA: %d falhas" % falhas)
	quit()
