extends SceneTree
## Montarias: compra com Lumes, velocidade, flutuar sobre a água, ovos sem exagero, a pé dentro de casa e os prints.

var falhas := 0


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


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_montarias.json"
	Config.caminho = "user://teste_montarias.cfg"
	Dados.garantir()
	Festas.desligada = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = 20
	Ginasios.escolher_ordem(j, "agua")
	var fora := Mapa.carregar("reino_agua")
	var dentro := Mapa.carregar("int_guilda_ozne")
	# dados e compra
	for id in Montarias.cfg().ordem:
		var i := Montarias.info(id)
		_ok(float(i.vel) * float(i.ovo) <= 1.501, "%s: ovos no máximo 50%% mais rápidos" % id)
		_ok(ResourceLoader.exists("res://arte/itens/montaria_%s.png" % id), "ícone de " + id)
	_ok(Montarias.alternar(j, fora, Vector2i.ZERO) != "", "sem montaria não monta")
	_ok(Montarias.comprar(j, "cervo") != "", "sem Lumes não compra")
	Ginasios.estado(j).lumes = 12000
	_ok(Montarias.comprar(j, "cervo") == "" and Ginasios.lumes(j) == 11700, "o cervo custa 300")
	_ok(Montarias.comprar(j, "cervo") != "" and Ginasios.lumes(j) == 11700, "não cobra duas vezes")
	_ok(Montarias.velocidade(j, fora) == 1.4 and Montarias.velocidade(j, dentro) == 1.0, "vale só ao ar livre")
	# água
	var agua: Array[Vector2i] = fora.encontrar("~")
	var beira := Vector2i(-1, -1)
	var na_agua := Vector2i(-1, -1)
	for c in agua:
		for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			if beira.x < 0 and fora.passavel(c + d) and fora.passavel_voando(c + Vector2i(0, 1)) and fora.passavel_voando(c + Vector2i(0, 2)) and not fora.passavel(c + Vector2i(0, 2)) and c.x > 14 and c.x < fora.largura - 14:
				beira = c + d
				na_agua = c
	_ok(beira.x >= 0 and not fora.passavel(na_agua) and fora.passavel_voando(na_agua), "a água só é caminho para quem flutua")
	# a vassoura é o troféu: preço alto e quatro provas
	_ok(int(Montarias.info("vassoura").preco) >= 3 * int(Montarias.info("tapete").preco), "a vassoura é de longe a mais cara")
	_ok(Montarias.comprar(j, "vassoura") != "" and not Montarias.tem(j, "vassoura"), "sem as provas, nem com Lumes de sobra")
	_ok(Montarias.provas(j, "vassoura").size() == 4 and Montarias.provas(j, "vassoura").all(func(p): return p.texto != "" and not p.ok), "quatro provas com nome")
	var rl := RandomNumberGenerator.new()
	Ginasios.fim_da_luta(j, "inicial_1", [], [], true, rl)
	Ginasios.fim_da_luta(j, "fogo_1", [], [], true, rl)
	_ok(Ginasios.estado(j).mapas_tomados.size() <= 2, "um reino por vez")
	for el in ["inicial"] + Ginasios.ordens():
		var tr := Ginasios.torre(j, el + "_1")
		tr.guardas.clear()
		Ginasios.fim_da_luta(j, el + "_1", [], [], true, rl)
	_ok(Ginasios.estado(j).mapas_tomados.size() == 8, "tomar torres conta os 8 reinos")
	j.nivel = 40
	j.raid["vencidas"] = 15
	Ginasios.estado(j).lumes = 12000
	for id in ["guara", "tapete", "vassoura"]:
		_ok(Montarias.comprar(j, id) == "", "compra " + id)
	_ok(Montarias.alternar(j, fora, na_agua) != "" and Montarias.flutua(j, fora), "não desce no meio da água")
	# save
	j.salvar()
	var k := Jogador.carregar()
	_ok(Montarias.ativa(k, fora) == "vassoura", "montaria no save")
	var velho := Jogador.novo("V", "fogo", rng)
	_ok(Montarias.ativa(velho, fora) == "" and Montarias.velocidade(velho, fora) == 1.0, "save antigo anda a pé")
	# no mundo
	j.mundo.mapa = "reino_agua"
	for x in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[x] = true
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.4).timeout
	m.revelado.fill(1)
	m.nevoa_cv.modulate.a = 0.0
	if m.faixa_zona:
		m.faixa_zona.modulate.a = 0.0
	m.pos = beira
	m.pos_vis = Vector2(beira)
	_ok(m.btn_montar.visible or await _espera(m), "botão Montar na barra")
	m._tentar_passo(na_agua)
	_ok(m.pos == na_agua, "a vassoura entra na água")
	# o meio do maior trecho de água, para a foto
	var melhor := -1
	for c in agua:
		if c.x < 14 or c.y < 7 or c.x > fora.largura - 14 or c.y > fora.altura - 8:
			continue
		var n := agua.filter(func(o): return absi(o.x - c.x) <= 6 and absi(o.y - c.y) <= 2).size()
		if n > melhor and fora.passavel_voando(c):
			melhor = n
			m.pos = c
			m.pos_vis = Vector2(c)
	await create_timer(2.8).timeout  # os avisos de chegada somem
	m.direcao = Vector2i.RIGHT
	for i in 14:  # corre um pouco para o rastro aparecer
		m._cooldown_passo = 0.0
		if m.mapa.passavel_voando(m.pos + m.direcao):
			m._tentar_passo(m.pos + m.direcao)
		else:
			m.direcao = -m.direcao
		await create_timer(0.06).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/montaria_vassoura.png")
	# o tapete no mesmo lugar, com o rastro de névoa
	Montarias.escolher(j, "tapete")
	m.montarias_ui._rastro.clear()
	for i in 14:
		m._cooldown_passo = 0.0
		if m.mapa.passavel_voando(m.pos + m.direcao):
			m._tentar_passo(m.pos + m.direcao)
		else:
			m.direcao = -m.direcao
		await create_timer(0.07).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/montaria_tapete.png")
	Montarias.escolher(j, "vassoura")
	m.montarias_ui.alternar()
	m.pos = beira
	m.pos_vis = Vector2(beira)
	Montarias.estado(j).montado = false
	m._tentar_passo(na_agua)
	_ok(m.pos == beira, "a pé, a água barra")
	if DisplayServer.get_name() != "headless":
		await _folha(m)
	m.montarias_ui.abrir_loja()
	Ginasios.estado(j).lumes = 420
	Montarias.estado(j).tem = ["cervo"]
	Montarias.escolher(j, "cervo")
	for c in m.camada_modal.get_children():
		if c is TelaMontarias:
			c._montar()
			_ok(c.botoes.guara.disabled and not c.botoes.cervo.disabled, "só compra o que dá para pagar")
	await _foto("montaria_loja")
	for c in m.camada_modal.get_children():
		if c is TelaMontarias:
			c._celebrar(Montarias.info("vassoura"))
			await create_timer(1.3).timeout
	await _foto("montaria_trofeu")
	m.queue_free()
	await process_frame
	Festas.desligada = false
	DirAccess.remove_absolute(Jogador.caminho_save)
	print("teste_montarias OK" if falhas == 0 else "teste_montarias: %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _espera(m) -> bool:
	for i in 5:
		await process_frame
	return m.btn_montar.visible


## As 4 montarias nas 4 direções, lado a lado, para conferir a arte.
func _folha(m) -> void:
	m.pos = m.mapa.chegada
	m.pos_vis = Vector2(m.pos)
	var img := Image.create(4 * 220, 4 * 200, false, Image.FORMAT_RGBA8)
	var y := 0
	for id in Montarias.cfg().ordem:
		Montarias.escolher(m.jogador, id)
		var x := 0
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			m.direcao = d
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			var t := root.get_texture().get_image()
			t.convert(Image.FORMAT_RGBA8)
			var c: Vector2 = m.pos_vis * m.T - m.camera + Vector2(24, -20)
			img.blit_rect(t, Rect2i(Vector2i(c) - Vector2i(110, 120), Vector2i(220, 200)), Vector2i(x * 220, y * 200))
			x += 1
		y += 1
	img.save_png("res://prints/montarias.png")
