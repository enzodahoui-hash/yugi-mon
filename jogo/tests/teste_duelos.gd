extends SceneTree
## Regras dos duelos aprovadas em 24/12: nível fixo do rival (a taxa de vitória de cada um), no máximo 2 cópias por carta,
## deck de 12 das ligas, times com limite, "No ponto", sequência que desce um degrau e os dois magos da rua (Vela e Darian).

var falhas := 0
var rng := RandomNumberGenerator.new()
var visivel := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_duelos.json"
	Config.caminho = "user://teste_duelos.cfg"
	await process_frame
	Dados.garantir()
	Festas.desligada = true
	Eventos.desligado = true
	rng.seed = 11
	_cartas()
	_ligas()
	_sequencia()
	if not visivel:
		_taxas()
	await _rua()
	if visivel:
		await _tela()
	print("DUELOS OK" if falhas == 0 else "DUELOS FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _jogador(nivel: int, linhas: Array) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	j.estabulo.clear()
	j.time_ids.clear()
	for e in linhas:
		var m := Mistico.criar(Rivais.forma(e, nivel), nivel, rng)
		m.sortear_golpes(rng)
		j.estabulo.append(m)
		j.time_ids.append(m.uid)
	return j


func _cartas() -> void:
	for id in Rivais.dados().magos:
		var d: Array = Rivais.info(id).deck
		for c in d:
			_ok(d.count(c) <= Jogador.MAX_COPIAS, "%s: no máximo 2 %s" % [id, c])
	for id in Dados.cartas:
		if String(id).begins_with("supremo_"):
			_ok(int(Dados.cartas[id].custo) == 6, "%s custa 6" % id)
	var j := _jogador(20, ["brasalim"])
	j.inventario.cartas["furia_arcana"] = 5
	j.deck = ["furia_arcana", "bencao", "reforco"]
	_ok(j.por_no_deck("furia_arcana") == "" and j.por_no_deck("furia_arcana") != "" and j.deck.count("furia_arcana") == 2, "a 3ª cópia não entra")
	j.deck = ["furia_arcana", "furia_arcana", "furia_arcana", "bencao", "reforco"]
	j.salvar()
	var k := Jogador.carregar()
	_ok(k.deck.count("furia_arcana") == 2 and int(k.inventario.cartas["furia_arcana"]) == 5, "save antigo: a 3ª cópia volta para a coleção")
	# deck das ligas
	j.deck = []
	for id in Dados.cartas:
		if j.deck.size() < 16:
			j.deck.append(id)
	_ok(j.deck_liga().size() == 12 and j.deck_liga() == j.deck.slice(0, 12), "sem marcar nada vão as 12 primeiras")
	j.marcar_liga(j.deck[15])
	_ok(j.deck_liga()[0] == j.deck[15] and j.deck_liga().size() == 12, "a marcada entra na frente")
	j.marcar_liga(j.deck[15])
	_ok(not j.deck[15] in j.deck_liga(), "marcar de novo tira")


func _ligas() -> void:
	var a := Mistico.criar("brasalim", 10, rng)
	var b := Mistico.criar("brasalim", 12, rng)
	var liga := ""
	for id in Runas.dados().get("runas", Runas.dados().get("ligas", {})):
		if Runas.teto(String(id)) == 1000:
			liga = String(id)
	_ok(liga != "", "achei a liga de 1.000")
	_ok(Runas.problemas([a, b], liga).size() == 1 and Runas.problemas([a], liga).is_empty() and Runas.problemas([a, b], "livre").is_empty(), "duas da mesma espécie não entram na liga com limite")
	_ok(Runas.no_ponto(a, liga), "quem já cabe está no ponto")
	var hp := a.hp_max
	Runas.aplicar([a] as Array, liga)
	_ok(a.hp_max >= roundi(hp * 1.07), "no ponto: +8%% de vida (%d → %d)" % [hp, a.hp_max])
	Runas.soltar([a] as Array)
	_ok(a.hp_max == hp, "depois do duelo a vida volta ao normal")


func _sequencia() -> void:
	var j := _jogador(20, ["brasalim"])
	for caso in [[3, 0], [5, 0], [7, 5], [10, 5], [23, 20], [50, 30], [51, 50], [80, 75], [75, 50]]:
		_ok(Sequencia.degrau_abaixo(caso[0]) == caso[1], "derrota com %d vitórias cai para %d (deu %d)" % [caso[0], caso[1], Sequencia.degrau_abaixo(caso[0])])
	var b := BatalhaEstrategica.new(j.estabulo, Rivais.montar(j, "aluno_fogo_darian", 1, 20), Modos.modo("mago"), 1, j.deck, [])
	j.diario["seq_vitorias"] = 12
	j.diario["seq_pago"] = [Rotina.dia(int(Time.get_unix_time_from_system())), 10]
	Sequencia.fim_de_batalha(j, b, "duelo", false, true)
	_ok(Sequencia.atual(j) == 12, "derrota de liga não mexe")
	Sequencia.fim_de_batalha(j, b, "duelo", false)
	_ok(Sequencia.atual(j) == 10, "derrota comum desce um degrau")
	Sequencia.fim_de_batalha(j, b, "duelo", false)
	_ok(Sequencia.atual(j) == 5 and int(Sequencia.proximo_marco(j).vitorias) > 10, "o marco de 10 já pago hoje não é prometido de novo (%d, %d)" % [Sequencia.atual(j), int(Sequencia.proximo_marco(j).vitorias)])


## Vitórias por nível do rival: no Auto e pensando cada jogada.
func _taxas() -> void:
	var linhas: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if e.raridade in ["comum", "incomum"] and e.get("evolucao") is Dictionary and not e.has("festa") and Rivais.forma(id, 55) != id:
			linhas.append(id)
	# deck de quem já joga duelo: 12 cartas comuns, sem suprema
	var deck := ["furia_arcana", "furia_arcana", "escudo_runas", "escudo_runas", "maldicao", "maldicao", "bencao", "bencao", "reforco", "reforco", "fusao", "fusao"]
	var faixa := {"aluno": [44, 64], "mago": [40, 58], "mestre": [33, 53]}
	for nv in ["aluno", "mago", "mestre"]:
		var ids: Array = Rivais.dados().magos.keys().filter(func(i): return Rivais.nivel(i) == nv)
		var r := {}
		for modo in ["auto", "mao"]:
			var v := 0
			var n := 0
			for k in 160:
				var id := String(ids[k % ids.size()])
				var nivel: int = [12, 25, 38, 50][k % 4]
				var j := _jogador(nivel, [0, 1, 2].map(func(_x): return linhas[rng.randi_range(0, linhas.size() - 1)]))
				var b := BatalhaEstrategica.new(j.estabulo, Rivais.montar(j, id, 3, nivel), Modos.modo("mago"), 500 + k, deck, Rivais.deck(id))
				b.esperteza = float(BatalhaEstrategica.NIVEIS_RIVAL[nv])
				b.forca_rival = float(BatalhaEstrategica.FORCA_RIVAL[nv])
				b.comecar()
				var p := 0
				while b.estado == Batalha.Estado.AGUARDANDO_JOGADOR and p < 400:
					if modo == "auto":
						b.acao_do_plano()
					else:
						b.acao_automatica()
					p += 1
				v += 1 if b.estado == Batalha.Estado.VITORIA else 0
				n += 1
			r[modo] = 100.0 * v / n
		print("  %s (%d magos): no Auto %.0f%%, pensando %.0f%%" % [nv, ids.size(), r.auto, r.mao])
		_ok(r.auto >= faixa[nv][0] and r.auto <= faixa[nv][1], "%s: vitória no Auto entre %d%% e %d%%" % [nv, faixa[nv][0], faixa[nv][1]])
		_ok(r.mao > r.auto + 5, "%s: jogar pensando vale mais que o Auto" % nv)


func _rua() -> void:
	for id in ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_neve", "reino_pantano", "reino_vento", "reino_pedra"]:
		var mp := Mapa.carregar(id)
		Eventos.desligado = false
		_ok(RuaUI.lugar_perto(mp, Eventos.celula_pregoeiro(id)).x >= 0, "%s: tem lugar para o Darian" % id)
		Eventos.desligado = true
	_ok(RuaUI.tema_do_darian("reino_neve", 3) == "neve" and not Rivais.info("aluno_%s_darian" % RuaUI.tema_do_darian("reino_inicial", 3)).is_empty(), "o time do Darian é o do reino")
	var j := _jogador(20, ["brasalim", "botinho", "galhito"])
	j.mundo["tutorial_visto"] = true
	Rotina.resgatar_presente(j, Rotina.agora())
	j.mundo.mapa = "reino_inicial"
	j.mundo.x = 63
	j.mundo.y = 59
	j.salvar()
	var m: Control = load("res://scenes/mundo.tscn").instantiate()
	root.add_child(m)
	for _i in 6:
		await process_frame
	var ks: Array = m.mapa.extras.values()
	_ok(ks.has("rua|vela") and ks.has("rua|darian"), "a Vela e o Darian estão na rua")
	var d: Vector2i = m.mapa.extras.find_key("rua|darian")
	_ok(m.rua_ui.dica("rua|darian").contains("duelo"), "o Darian chama para o duelo")
	if visivel:
		await create_timer(0.8).timeout
		root.get_texture().get_image().save_png("res://prints/rua_vela.png")
		m.pos = d + Vector2i(0, 1)
		m.pos_vis = Vector2(m.pos)
		await create_timer(0.8).timeout
		root.get_texture().get_image().save_png("res://prints/rua_darian.png")
		m.abrir_deck()
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("res://prints/duelos_deck.png")
	j = m.jogador
	j.diario["darian_dia"] = Rotina.dia(Rotina.agora())
	_ok(m.rua_ui.dica("rua|darian") == "[E] Conversar com Darian", "um duelo por dia")
	m.queue_free()
	await process_frame


func _tela() -> void:
	var j := _jogador(30, ["brasalim", "botinho", "galhito"])
	var t := TelaEstrategica.new()
	t.jogador = j
	t.time_jogador = j.time()
	t.time_inimigo = Rivais.montar(j, "aluno_fogo_darian", 3, 30)
	t.modo = Modos.modo("mago")
	t.nome_adversario = "Darian"
	t.nivel_rival = "aluno"
	t.deck_inimigo = Rivais.deck("aluno_fogo_darian")
	t.size = Vector2(1280, 720)
	root.add_child(t)
	await create_timer(4.0).timeout
	if t.has_method("comecar_luta") and t._formacao:
		t.comecar_luta()
	for _i in 40:
		await create_timer(0.25).timeout
		if t.batalha.pode_agir() and not t.tocando:
			break
	for m in t.time_inimigo:
		m.buffs["carga"] = {"turnos": 3, "valor": 0, "golpe": m.golpes[0], "no_ar": false}
	t._alternar_carta()
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("res://prints/duelos_mao.png")
	_ok(t.painel_carta != null and Rect2(0, 0, 1280, 720).encloses(t.painel_carta.get_global_rect()), "as 3 cartas da mão cabem na tela")
	t.queue_free()
