extends SceneTree
## Ficha do Mago, conquistas, títulos e sequência de vitórias: regras, save antigo, telas e avisos.
## Com janela, salva prints: ficha_atributos, ficha_conquistas, ficha_secretas, ficha_numeros,
## ficha_titulos, conquista_resumo, conquista_uma e hud_sequencia.

var ok := 0


func _checar(c: bool, t: String) -> void:
	assert(c, t)
	ok += 1


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.35).timeout
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://prints")
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _novo(nivel := 1) -> Jogador:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var j := Jogador.novo("Enzo", "fogo", r)
	j.nivel = nivel
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_conquistas.json"
	Config.caminho = "user://teste_conquistas.cfg"
	Dados.garantir()
	_atributos()
	_dados()
	_conquistas()
	_sequencia()
	await _telas()
	print("CONQUISTAS OK")
	print("  %d checagens" % ok)
	quit()


# ---------------------------------------------------------------- atributos

func _atributos() -> void:
	var j := _novo(30)
	j.pontos_livres = 60
	_checar(Atributos.gastar(j, "arcano", 5) == 5 and j.pontos_livres == 55 and int(j.atributos.arcano) == 5, "gasta pontos")
	_checar(Atributos.gastar(j, "arcano", 99) == 35 and int(j.atributos.arcano) == Atributos.teto(), "para no teto")
	_checar(Atributos.gastar(j, "nada", 1) == 0, "atributo inexistente não gasta")
	_checar(j.pontos_livres == 20, "sobram 20")
	var rng := RandomNumberGenerator.new()
	var alvo := Mistico.criar("marevoa", 10, rng)
	var b := Batalha.new(j.time(), alvo, j.deck, 1)
	var antes := [b.mana, b.mana_max, b.mana_por_turno, b.descartes]
	Atributos.aplicar_batalha(j, b)
	_checar(b.mana_max == antes[1] + 4 and b.mana == antes[0] + 3 and b.mana_por_turno == antes[2] + 1, "Arcano entra na mana")
	var deck_antes := j.deck_max()
	Atributos.gastar(j, "sabedoria", 15)
	_checar(j.deck_max() == deck_antes + 3, "Sabedoria aumenta o deck")
	var b2 := Batalha.new(j.time(), alvo, j.deck, 1)
	Atributos.aplicar_batalha(j, b2)
	_checar(b2.descartes == antes[3] + 1, "Sabedoria dá descarte")
	var hp0 := float(Espiritos.bonus_criatura(j, j.estabulo[0]).hp)
	Atributos.gastar(j, "lideranca", 5)
	_checar(is_equal_approx(float(Espiritos.bonus_criatura(j, j.estabulo[0]).hp), hp0 + 0.0075), "Liderança soma nas criaturas")
	# Vínculo vale nas duas capturas
	j.pontos_livres = 20
	var s := Captura.new(alvo, 3, 1.0, 1)
	var c0 := s.chance("boa", false)
	Atributos.gastar(j, "vinculo", 20)
	s.bonus_captura = Captura.bonus_do_mago(j)
	_checar(is_equal_approx(s.chance("boa", false), minf(float(Captura.dados().chance_max), c0 * 1.1)), "Vínculo aumenta a captura no arremesso")
	_checar(is_equal_approx(Atributos.mult_xp_criaturas(j), 1.2), "Vínculo aumenta o XP das criaturas")
	var v0 := Oficina.mult_velocidade(j)
	j.pontos_livres = 10
	Atributos.gastar(j, "vigor", 10)
	_checar(is_equal_approx(Oficina.mult_velocidade(j), v0 * 1.1), "Vigor anda mais rápido")
	for id in Atributos.ORDEM:  # todo atributo tem arte, texto e efeito de verdade
		_checar(ResourceLoader.exists("res://arte/itens/%s.png" % Atributos.info(id).icone), "ícone de " + id)
		_checar(not Atributos.textos(id, 40).is_empty() and Atributos.textos(id, 40) != Atributos.textos(id, 0), "texto muda com pontos: " + id)
	_checar(Atributos.textos("lideranca", 5)[0] == "+0,75% de ataque, defesa e vida", "texto com vírgula: " + Atributos.textos("lideranca", 5)[0])
	_checar(Atributos.textos("vinculo", 20)[0] == "+10% de chance de captura", "texto inteiro: " + Atributos.textos("vinculo", 20)[0])
	_checar(Atributos.falta_degrau("arcano", 0) == 10 and Atributos.falta_degrau("arcano", 11) == 1, "próximo degrau")
	# redistribuir: 1ª grátis, depois paga; o deck a mais volta para a coleção
	for carta in Dados.cartas:  # o deck tem limite de cópias: enche com cartas diferentes
		if j.deck.size() < j.deck_max():
			j.ganhar_carta(carta)
	var total := Atributos.gastos(j)
	_checar(Atributos.refazer(j) == "" and j.pontos_livres == total and Atributos.gastos(j) == 0, "1º recomeço grátis")
	_checar(j.deck.size() == j.deck_max(), "deck cabe de novo")
	Atributos.gastar(j, "vigor", 1)
	j.inventario.aco_negro = 10
	_checar(Atributos.refazer(j) != "" and int(j.atributos.vigor) == 1, "sem Aço não refaz")
	j.inventario.aco_negro = 15500
	_checar(Atributos.refazer(j) == "" and j.inventario.aco_negro == 500, "2º recomeço custa Aço")


# ---------------------------------------------------------------- dados

func _dados() -> void:
	var ids := {}
	var cats: Array = Conquistas.cfg().categorias.map(func(c): return String(c.id))
	var j := _novo()
	var ret := Conquistas.retrato(j)
	for c in Conquistas.lista():
		_checar(not ids.has(c.id), "id repetido: %s" % c.id)
		ids[c.id] = true
		_checar(String(c.cat) in cats and String(c.medalha) in Conquistas.MEDALHAS and int(c.meta) > 0, "dados de %s" % c.id)
		_checar(Conquistas.valor(j, c, ret) < int(c.meta), "%s não pode nascer feita" % c.id)
		_checar(not c.has("titulo") or c.titulo.size() == 2, "título de %s" % c.id)
	_checar(ids.size() >= 120, "120 conquistas ou mais (%d)" % ids.size())
	for m in Conquistas.MEDALHAS:
		_checar(ResourceLoader.exists("res://arte/itens/medalha_%s.png" % m), "arte da medalha " + m)
		for it in Conquistas.cfg().medalhas[m].premio:
			_checar(Rotina.nome_item(String(it[0])) != "", "prêmio com nome")
	for c in Conquistas.cfg().categorias:
		_checar(ResourceLoader.exists("res://arte/itens/%s.png" % c.icone), "ícone da categoria " + c.id)


# ---------------------------------------------------------------- conquistas

func _conquistas() -> void:
	var j := _novo(12)
	_checar(Conquistas.verificar(j).map(func(c): return c.id) == ["mago_10"], "nível 12: só Iniciado")
	_checar(Conquistas.verificar(j).is_empty(), "não entrega duas vezes")
	j.diario.capturas = 9
	_checar(Conquistas.verificar(j).is_empty(), "9 capturas ainda não")
	j.diario.capturas = 10
	var aco := j.inventario.aco_negro
	var n := Conquistas.verificar(j)
	_checar(n.size() == 1 and n[0].id == "capturas_10" and j.inventario.aco_negro == aco + 250, "10 capturas dão bronze e prêmio")
	_checar(is_equal_approx(Conquistas.bonus(j), 0.002), "2 bronzes = +0,2%")
	_checar(Conquistas.titulo(j) == "" and Conquistas.titulos(j).is_empty(), "sem título ainda")
	j.diario["seq_recorde"] = 30
	Conquistas.verificar(j)
	_checar(Conquistas.titulo(j) == "Chama Viva", "o primeiro título entra sozinho")
	j.genero = "menina"
	j.mundo["ozne_vencido"] = true
	Conquistas.verificar(j)
	_checar(Conquistas.titulos(j).any(func(t): return t.texto == "Herdeira do Grimório"), "título no feminino")
	_checar(Conquistas.titulo(j) == "Chama Viva", "não troca o título escolhido")
	j.titulo_ativo = "nenhum"
	Conquistas.verificar(j)
	_checar(Conquistas.titulo(j) == "", "sem título por escolha continua sem")
	# baú só do nível 20 em diante
	_checar(Conquistas.premio(j, "ozne").any(func(it): return it[0] == "selo_ouro"), "antes do 20 o baú vira selos")
	j.nivel = 25
	_checar(Conquistas.premio(j, "ozne").any(func(it): return it[0] == "bau_espiritual_dourado"), "do 20 em diante é baú")
	# teto do bônus
	for c in Conquistas.lista():
		j.conquistas[c.id] = 1
	_checar(is_equal_approx(Conquistas.bonus(j), 0.10), "teto de 10%")
	# sistemas de 26/12 (F14): cada contador novo chega na conquista
	var f := _novo()
	f.diario["torre_sem_fim"] = {"recorde": 15}
	f.diario["enigma_duelo"] = {"total": 60}
	f.diario["desafio_mes"] = {"completos": 3}
	f.diario["alfas"] = 40
	Circuito.estado(f)["topo"] = Circuito.cfg().divisoes.size() - 1
	f.diario.circuito.titulos = [{"temporada": 1, "div": 6}, {"temporada": 2, "div": 6}, {"temporada": 3, "div": 5}]
	PlacarOrdens.estado(f).vitorias = 1
	for i in 20:
		Ginasios.somar_rush(f, 1797811200 + i)
	var fn: Array = Conquistas.verificar(f).map(func(c): return String(c.id))
	for id in ["torre_5", "torre_15", "enigma_60", "estrelas_36x3", "alfas_40", "eclipse_3", "placar_1", "rush_20"]:
		_checar(id in fn, "conquista nova: " + id)
	_checar(not "torre_30" in fn and not "alfas_200" in fn, "e as que faltam continuam faltando")
	_checar(Conquistas.titulos(f).any(func(t): return t.texto == "Conquistador das Torres"), "título de 20 torres num dia")
	_checar(Cronica.ids("saga").size() >= 7, "existem 7 sagas")
	var lend := Dados.especies.values().filter(func(e): return String(e.raridade) in Dados.LENDARIAS and not e.has("arte_pendente")).size()
	_checar(lend >= 25 and Dados.especies.values().filter(func(e): return String(e.raridade) == "mitica").size() >= 8, "dá para ter 25 lendárias (%d) e 8 míticas" % lend)
	# coleção: forma evoluída no estábulo conta
	var k := _novo()
	var rng := RandomNumberGenerator.new()
	for id in Dados.especies:
		if "metal" in Dados.especies[id].elementos:
			k.adicionar_mistico(Mistico.criar(id, 5, rng), "teste")
	var ids := Conquistas.verificar(k).map(func(c): return c.id)
	_checar("tipo_metal_100" in ids and "tipo_metal_50" in ids and not "tipo_agua_100" in ids, "todas de Metal")
	# save antigo (sem os campos) abre e o novo guarda
	k.salvar()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Jogador.caminho_save))
	_checar(d.conquistas.size() == ids.size() and d.titulo_ativo != "", "save guarda")
	for campo in ["conquistas", "titulo_ativo", "recomecos_atributos"]:
		d.erase(campo)
	var v := Jogador.from_dict(d)
	_checar(v.conquistas.is_empty() and v.titulo_ativo == "" and v.recomecos_atributos == 0, "save antigo abre")
	# muitas criaturas: a conferida é rápida
	for i in 500:
		k.estabulo.append(Mistico.criar("marevoa", 20, rng))
	var t0 := Time.get_ticks_usec()
	Conquistas.verificar(k)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("  conferida com %d criaturas: %.1f ms" % [k.estabulo.size(), ms])
	_checar(ms < 60.0, "conferida rápida (%.1f ms)" % ms)


# ---------------------------------------------------------------- sequência

func _sequencia() -> void:
	var j := _novo(25)
	var rng := RandomNumberGenerator.new()
	var ini := Mistico.criar("marevoa", 10, rng)
	var b := Batalha.new(j.time(), ini, j.deck, 1)
	_checar(Sequencia.bonus(j) == 0.0, "começa sem bônus")
	for i in 5:
		Sequencia.fim_de_batalha(j, b, "selvagem", true)
	_checar(Sequencia.atual(j) == 5 and j.inventario.quantidade("tesouro_bronze") == 1, "5 seguidas dão um Baú de Bronze")
	_checar(is_equal_approx(Sequencia.bonus(j), 0.10) and is_equal_approx(Sequencia.mult_anterior(j), 1.08), "bônus de 10%")
	_checar(int(Sequencia.proximo_marco(j).vitorias) == 10, "próximo marco: 10")
	Sequencia.fim_de_batalha(j, b, "raid", false)
	_checar(Sequencia.atual(j) == 5, "raid perdida não apaga")
	for i in 55:
		Sequencia.vencer(j)
	_checar(is_equal_approx(Sequencia.bonus(j), 0.5), "teto de 50%")
	_checar(int(Sequencia.proximo_marco(j).vitorias) == 75, "depois do 50, repete a cada 25")
	_checar(j.inventario.quantidade("bau_espiritual") == 1 and j.inventario.quantidade("bau_espiritual_dourado") == 1, "baús nos 30 e 50")
	Sequencia.fim_de_batalha(j, b, "duelo", false)
	_checar(Sequencia.atual(j) == 50 and Sequencia.recorde(j) == 60 and int(j.diario.duelos_perdidos) == 1, "derrota volta ao marco de baixo, recorde fica")
	# antes do nível 20 não há baú
	var k := _novo(5)
	for i in 30:
		Sequencia.vencer(k)
	_checar(k.inventario.quantidade("bau_espiritual") == 0 and k.inventario.quantidade("tesouro_cristal") == 1, "antes do 20 só os Baús do Tesouro")
	# batalha de verdade: Campanha soma tudo
	var q := _novo(25)
	var alvo := Mistico.criar("marevoa", 10, rng)
	var bq := Batalha.new(q.time(), alvo, q.deck, 1)
	bq.estado = Batalha.Estado.CAPTURADO
	bq.selo_captura = "cobre"
	Campanha.aplicar_resultado(q, bq, "teste")
	_checar(Sequencia.atual(q) == 1 and int(q.diario.capturas_de_primeira) == 1, "captura de primeira conta")
	for i in 3:
		var bd := Batalha.new(q.time(), Mistico.criar("marevoa", 10, rng), q.deck, 1)
		bd.estado = Batalha.Estado.DERROTA
		Campanha.aplicar_resultado(q, bd, "teste")
	_checar(int(q.diario.get("rival_3", 0)) == 1 and Sequencia.atual(q) == 0, "3 derrotas para a mesma espécie")


# ---------------------------------------------------------------- telas

func _telas() -> void:
	var j := _novo(46)
	j.pontos_livres = 45
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id in ["ondaris", "pangolaco", "marevoa"]:
		if Dados.especies.has(id):
			var m := Mistico.criar(id, 44, rng)
			m.estatisticas.batalhas = rng.randi_range(20, 90)
			j.adicionar_mistico(m, "teste")
	j.diario.batalhas = 312
	j.diario.vitorias = 268
	j.diario.capturas = 141
	j.diario.fugas = 37
	j.diario.aco_total = 23450
	j.diario.batidas_mineracao = 812
	j.diario["casas_andadas"] = 18230
	j.diario["totens_girados"] = 64
	j.diario["seq_vitorias"] = 7
	j.diario["seq_recorde"] = 16
	j.diario.missoes_concluidas = 9
	j.diario.tempo_jogo_s = 41000.0
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true  # sem diálogos por cima dos prints
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	for i in 5:
		await process_frame
	mundo.jogador.mundo["nivel_festejado"] = 46
	_checar(mundo.selo_mago.visible, "bolinha no Mago com pontos esperando")
	_checar(mundo.hud_seq.visible and "7 vitórias" in mundo.hud_seq_lbl.text, "sequência no HUD: " + mundo.hud_seq_lbl.text)
	mundo.verificar_conquistas()
	_checar(mundo.ultimas_conquistas.size() > 4 and is_instance_valid(mundo._resumo_conquistas), "save com história: um resumo só")
	_checar(mundo.hud_titulo.visible == (Conquistas.titulo(j) != ""), "título no HUD")
	await create_timer(0.5).timeout
	await _print("conquista_resumo")
	mundo._resumo_conquistas.queue_free()
	j.diario["totens_girados"] = 100
	mundo.verificar_conquistas()
	_checar(mundo.ultimas_conquistas == ["totens_100"], "uma conquista: símbolo no centro")
	await create_timer(0.4).timeout
	await _print("conquista_uma")
	await create_timer(3.2).timeout  # o símbolo some sozinho
	mundo.abrir_ficha()
	await process_frame
	var t: TelaFicha
	for c in mundo.camada_modal.get_children():
		if c is TelaFicha:
			t = c
	_checar(t != null and t.aba == "atributos", "ficha abre nos atributos")
	t.botoes_mais["arcano"].pressed.emit()
	await process_frame
	_checar(int(j.atributos.arcano) == 1 and j.pontos_livres == 44, "botão +1 gasta")
	Atributos.gastar(j, "lideranca", 12)
	Atributos.gastar(j, "vinculo", 9)
	t._montar()
	await _print("ficha_atributos")
	t.btn_refazer.pressed.emit()
	await process_frame
	_checar(int(j.atributos.lideranca) == 12, "redistribuir pede confirmação")
	t.btn_refazer.pressed.emit()
	await process_frame
	_checar(j.pontos_livres == 45, "redistribuir devolve")
	t.aba = "conquistas"
	t.cat = "batalha"
	t._montar()
	await _print("ficha_conquistas")
	t.cat = "quase"
	t._montar()
	await _print("ficha_quase")
	t.cat = "secretas"
	t._montar()
	await _print("ficha_secretas")
	t.aba = "numeros"
	t._montar()
	await _print("ficha_numeros")
	j.conquistas["sequencia_30"] = 1
	j.conquistas["cintilante_25"] = 1
	t._escolhendo_titulo = true
	t._montar()
	await _print("ficha_titulos")
	t.escolher_titulo("cintilante_25")
	_checar(Conquistas.titulo(j) == "Caçador de Brilhos", "troca o título")
	mundo._fechar_modal(t)
	await process_frame
	mundo._atualizar_hud()
	_checar("Caçador de Brilhos" in mundo.hud_titulo.text, "título novo no HUD")
	await create_timer(1.8).timeout
	await _print("hud_sequencia")
	mundo.queue_free()
	await process_frame
