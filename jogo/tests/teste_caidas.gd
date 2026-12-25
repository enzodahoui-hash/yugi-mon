extends SceneTree
## Criatura que cai fica caída até uma poção; duelo de treino não derruba; a fruta só é gasta quando o selo fecha.

var falhas := 0


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	await process_frame
	Dados.garantir()
	Jogador.caminho_save = "user://teste_caidas.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 30
	j.estabulo.clear()
	j.time_ids.clear()
	for sp in ["brasarion", "ondaris", "bosquerval"]:
		var m := Mistico.criar(sp, 25, rng)
		m.sortear_golpes(rng)
		j.adicionar_mistico(m, "teste")
		j.time_ids.append(m.uid)
	var t := j.time()
	t[0].hp = 0
	t[1].hp = 5
	_ok(Jogador.depois_da_luta(t) == [t[0]] and t[0].caido() and t[1].hp == t[1].hp_max, "quem caiu fica caído, quem ficou de pé volta inteiro")
	_ok(Jogador.from_dict(j.to_dict()).time()[0].caido(), "o save guarda quem está caído")
	_ok(Colecao.dar_xp_mistico(j, t[0], 9000) > 0 and t[0].caido(), "subir de nível não levanta")
	_ok(not t[0] in Ginasios.candidatas(j), "caída não fica de guarda")
	for id in ["pocao", "super_pocao", "reviver"]:
		j.inventario.remover(id, j.inventario.quantidade(id))
	_ok(j.melhor_cura(t[0]) == "" and j.conta_reanimar([t[0]]).is_empty(), "sem item não levanta")
	j.inventario.adicionar("pocao", 2)
	j.inventario.adicionar("reviver", 1)
	t[1].hp = 0
	t[2].hp = 0
	_ok(j.conta_reanimar(j.caidas()) == {"reviver": 1, "pocao": 2}, "a conta usa a Pena e depois as poções")
	_ok(j.reanimar(j.caidas()) == 3 and j.caidas().is_empty() and j.inventario.quantidade("pocao") == 0, "levanta as três")
	_ok(t[1].hp == 50, "poção levanta com 50 HP (%d)" % t[1].hp)
	t[0].hp = 0
	_ok(Jogador.depois_da_luta(t, true).is_empty() and t.all(func(m): return m.hp == m.hp_max), "duelo de treino não derruba")

	# a fruta: errar guarda, fechar o selo gasta
	root.size = Vector2i(1280, 720)
	j.inventario.adicionar("jabuticaba_runica", 5)
	j.inventario.adicionar("selo_cobre", 50)
	var alvo := Campanha.criar_selvagem("glaciomar", 25, 3, rng)
	var tc := TelaCaptura.new()
	tc.jogador = j
	tc.sessao = Captura.new(alvo, 40)
	tc.usa_selos_do_jogador = true
	tc.fruta = "jabuticaba_runica"
	root.add_child(tc)
	await process_frame
	await tc.arremessar_para(Vector2(60, 200))
	_ok(tc.ultimo.resultado == "errou" and j.inventario.quantidade("jabuticaba_runica") == 5 and tc.fruta == "jabuticaba_runica", "errou: a fruta fica")
	var g := 0
	while not String(tc.ultimo.resultado) in ["escapou", "capturado"] and g < 15:
		await tc.arremessar_para(TelaCaptura.CENTRO + Vector2(0, -20))
		g += 1
	_ok(j.inventario.quantidade("jabuticaba_runica") == 4 and tc.fruta == "jabuticaba_runica" and tc._aviso_fruta.contains("restam 4"), "o selo fechou: gasta uma só, continua marcada e diz quantas restam")
	tc.queue_free()

	# a pergunta de levantar
	t[0].hp = 0
	t[2].hp = 0
	j.inventario.adicionar("pocao", 3)
	var c := Control.new()
	c.size = Vector2(1280, 720)
	root.add_child(c)
	var feito := [0]
	var w := JanelaReanimar.pedir(c, j, j.caidas(), func(): feito[0] += 1)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png("res://prints/reanimar.png")
	w.btn_sim.pressed.emit()
	_ok(feito[0] == 1 and j.caidas().is_empty() and j.inventario.quantidade("pocao") == 1, "a janela levanta as duas")
	_ok(JanelaReanimar.pedir(c, j, j.caidas(), func(): pass) == null, "sem caída não pergunta")
	print("CAIDAS OK" if falhas == 0 else "%d falhas" % falhas)
	quit(0 if falhas == 0 else 1)
