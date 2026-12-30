extends SceneTree
## Modo criador (só com `misticos criador`), decks de espíritos e o mapa grande.

var falhas := 0


func _ok(c: bool, txt: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", txt)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	await process_frame
	Dados.garantir()
	Jogador.caminho_save = "user://save_teste_criador.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_ok(not Criador.ligado(), "sem o comando, o modo criador não existe")
	var j := Jogador.novo("Bia", "fogo", rng)

	# decks
	j.nivel = 45
	for id in ["fagulhim", "gotelim", "forjador", "aurelion", "maeforja", "brumim", "olhocacador"]:
		Espiritos.ganhar(j, id)
	var luta: Array = j.espiritos_equipados.duplicate()
	_ok(luta.size() == Espiritos.espacos(j), "o deck Luta é o que já estava equipado")
	_ok(Espiritos.usar_deck(j, 1) and j.espiritos_equipados.is_empty() and not Espiritos.usar_deck(j, 1), "o deck Mina começa vazio")
	Espiritos.montar_deck(j)
	_ok("forjador" in j.espiritos_equipados and j.espiritos_equipados.size() == Espiritos.espacos(j), "Montar sozinho: Mina leva o Forjador")
	_ok(j.espiritos_equipados.filter(func(id): return String(Espiritos.dados(id).raridade) == "lendario").size() <= 1, "só 1 lendário")
	var aco_mina := Espiritos.bonus(j, "aco")
	var mina: Array = j.espiritos_equipados.duplicate()
	Espiritos.usar_deck(j, 0)
	_ok(j.espiritos_equipados == luta and Espiritos.bonus(j, "aco") <= aco_mina, "voltar para Luta traz os mesmos")
	var k := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Espiritos.usar_deck(k, 1) and k.espiritos_equipados == mina, "o save guarda os decks")
	k.nivel = 15
	Espiritos.usar_deck(k, 0)
	_ok(k.espiritos_equipados.size() <= Espiritos.espacos(k), "deck nunca passa dos espaços abertos")

	# criador
	Criador.forcado = true
	j = Jogador.novo("Bia", "fogo", rng)
	Criador.nivel_do_mago(j, 30)
	_ok(j.nivel == 30 and j.pontos_livres > 0 and not j.espiritos.is_empty(), "subir pelo criador dá os pontos e presentes do caminho")
	Criador.nivel_do_mago(j, 12)
	_ok(j.nivel == 12 and j.xp == 0, "descer de nível")
	Criador.xp_vezes = 10
	var a := Jogador.novo("A", "fogo", rng)
	Colecao.dar_xp_mago(a, 5)
	var x10 := a.xp
	Criador.xp_vezes = 1
	a = Jogador.novo("A", "fogo", rng)
	Colecao.dar_xp_mago(a, 5)
	_ok(x10 == a.xp * 10, "XP em dobro, vezes 10")
	Criador.nivel_do_time(j, 99)
	_ok(j.time()[0].nivel == Progressao.nivel_max_de(j.time()[0].especie_id), "time no máximo")
	Criador.nivel_do_mago(j, 45)
	j.mundo["batalha_guiada_feita"] = true
	j.diario["batalhas"] = 5
	for id in ["gotelim", "forjador", "aurelion", "brumim"]:
		Espiritos.ganhar(j, id)
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	root.add_child(mundo)
	await create_timer(0.6).timeout
	mundo.passos_ui.set("calado", true)
	mundo.bloqueado = false
	mundo.abrir_criador()
	await process_frame
	var t := mundo.camada_modal.get_child(-1) as TelaCriador
	_ok(t != null, "F1 abre o painel")
	t.botoes.nivel2.pressed.emit()
	await process_frame
	_ok(j.nivel == 46, "+1 nível")
	t.botoes.doce_universal1.pressed.emit()
	await process_frame
	_ok(j.inventario.quantidade("doce_universal") >= 100, "+100 doces")
	t.botoes.lumes0.pressed.emit()
	t.botoes.pitanga_dourada0.pressed.emit()
	await process_frame
	_ok(Ginasios.lumes(j) >= 1000 and j.inventario.quantidade("pitanga_dourada") >= 10, "Lumes e frutas")
	for b in t.find_children("*", "Button", true, false):
		_ok(b.get_global_rect().end.x <= 1280 and b.get_global_rect().end.y <= 720, "botão na tela: " + b.text)
	await _foto("criador")
	# tudo do jogo: cada aba lista, dá e cabe na tela; criatura nenhuma entra por aqui
	var antes := j.estabulo.size()
	t.botoes.modo1.pressed.emit()
	await process_frame
	for ab in Criador.ABAS:
		t.botoes["aba_" + ab[0]].pressed.emit()
		await process_frame
		var l := Criador.catalogo(j, ab[0])
		_ok(l.size() >= 20, "aba %s com %d coisas" % [ab[0], l.size()])
		for x in l:
			_ok(String(x.nome) != "" and (not String(x.icone).begins_with("res://") or ResourceLoader.exists(String(x.icone))), "figura de " + x.id)
		var bt_dar: String = t.botoes.keys().filter(func(q): return String(q).begins_with("dar_"))[0]
		var soma := l.reduce(func(s, x): return s + int(x.tem), 0) as int
		t.botoes[bt_dar].pressed.emit()
		await process_frame
		_ok(Criador.catalogo(j, ab[0]).reduce(func(s, x): return s + int(x.tem), 0) > soma, "o botão dá na aba " + ab[0])
		for b in t.find_children("*", "Button", true, false):
			_ok(b.get_global_rect().end.x <= 1280 and b.get_global_rect().end.y <= 720, "botão na tela: " + b.text)
		await _foto("criador_" + ab[0])
	t.botoes.aba_moveis.pressed.emit()
	await process_frame
	t.botoes.busca.text_submitted.emit("cama")
	await process_frame
	_ok(t.botoes.keys().filter(func(q): return String(q).begins_with("dar_")).size() > 0, "a busca acha")
	t._maximo()
	await process_frame
	_ok(j.nivel == int(Dados.progressao.mago.nivel_max) and j.estabulo.size() == antes, "no máximo, com as mesmas criaturas")
	_ok(Criador.catalogo(j, "oficina").all(func(x): return x.tem > 0) and Criador.catalogo(j, "visual").all(func(x): return x.tem > 0), "Oficina, trajes e montarias completos")
	_ok(j.espiritos.values().all(func(x): return int(x.estrelas) == 5) and Armadura.no_corpo(j).size() == 5 and Armadura.no_corpo(j).all(func(p): return int(p.nv) == Armadura.NIVEL_MAX), "espíritos e armadura no topo")
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(volta.nivel == j.nivel and volta.espiritos.size() == j.espiritos.size() and Armadura.no_corpo(volta).size() == 5, "o save guarda tudo")
	mundo._fechar_modal(t)
	await process_frame
	mundo.bloqueado = false
	mundo.abrir_espiritos()
	await process_frame
	var e := mundo.camada_modal.get_child(-1) as TelaEspiritos
	e.usar_deck(2)
	await process_frame
	e.btn_montar.pressed.emit()
	await create_timer(0.4).timeout
	_ok(not j.espiritos_equipados.is_empty() and int(Espiritos.decks(j).ativo) == 2, "a tela troca e monta o deck")
	await _foto("espiritos_decks")
	mundo._fechar_modal(e)
	await process_frame

	# mapa
	mundo.bloqueado = false
	for m in ["reino_fogo", "reino_inicial"]:
		mundo._entrar_mapa(m, Vector2i(-1, -1), true)
		mundo.bloqueado = false
		var meio := int(mundo.mapa.altura * 0.25)
		for y in mundo.mapa.altura:
			for x in mundo.mapa.largura:
				mundo.revelado[y * mundo.mapa.largura + x] = int(y >= meio)
		var ms := Time.get_ticks_msec()
		mundo._montar_minimapa()
		print("  minimapa de %s: %d ms" % [m, Time.get_ticks_msec() - ms])
		_ok(mundo.andar_ate(mundo.pos + Vector2i(8, -6)) or mundo.andar_ate(mundo.pos + Vector2i(-8, -6)), "andar")
		await create_timer(0.5).timeout
		await _foto("minimapa_perto_" + m)
		mundo._alternar_mini()
		await _foto("minimapa_longe_" + m)
		mundo._alternar_mini()
		mundo.caminho.clear()
		mundo.bloqueado = false
		mundo.abrir_mapa()
		await create_timer(0.3).timeout
		var tm := mundo.camada_modal.get_child(-1) as TelaMapa
		_ok(tm != null and tm.quadro.get_global_rect().end.y <= 664.0 and tm._nomes.size() >= 5, "mapa grande com os nomes")
		await _foto("mapa_grande_" + m)
		tm.ir(mundo.pos + Vector2i(5, 0))
		_ok(not mundo.bloqueado, "tocar no mapa fecha e anda")
	Criador.forcado = false
	_ok(not Criador.chave_serve("") and not Criador.chave_serve("errada") and Criador.CHAVE_SHA.length() == 64, "no navegador só com a chave certa")
	# entrar e sair pelo botão (30/12): só decide aqui; o save troca no menu inicial. Nada é lido nem escrito.
	Criador.escolher(true)
	_ok(Criador.ligado() and Jogador.caminho_save == "user://save_teste_criador.json", "escolher não troca o save com o mundo aberto")
	Criador.escolher(false)
	Jogador.caminho_save = Criador.SAVE
	Criador.preparar()
	_ok(not Criador.ligado() and Jogador.caminho_save == Jogador.CAMINHO_SAVE, "sair volta ao save de verdade")
	Jogador.caminho_save = "user://save_teste_criador.json"
	print("CRIADOR OK" if falhas == 0 else "FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
