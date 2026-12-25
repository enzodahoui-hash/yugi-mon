extends SceneTree
## Aba Evolução, avaliação de IV e ligas de duelo (1.000, 2.000 e sem limite): peso do IV (3.000 x 2.500), quem é a melhor em cada
## critério, teto de PM só durante o duelo, baú do dia, evoluir pela aba, Mochila sem fragmentos e o tempo
## de abertura com 1.500 criaturas.

var falhas := 0


func _checar(ok: bool, txt: String) -> void:
	if not ok:
		falhas += 1
		print("  FALHOU: ", txt)
	assert(ok, txt)


## Digitar filtra na hora sem refazer a tela; o botão deixa só a de maior PM de cada espécie.
func _filtro_do_time(raiz: Control, mundo: Node, j: Jogador) -> void:
	var campo: LineEdit = raiz.find_child("BuscaTime", true, false)
	campo.grab_focus()
	campo.text = "brasal"
	campo.text_changed.emit("brasal")
	await process_frame
	_checar(is_instance_valid(campo) and campo.is_inside_tree() and campo.has_focus(), "digitar não tira o cursor da busca")
	await _print("muitas_time_busca")
	(raiz.find_child("UmaPorEspecie", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var nova: Control = mundo.camada_modal.get_child(-1)
	campo = nova.find_child("BuscaTime", true, false)
	_checar(campo.text == "brasal", "a busca continua depois do filtro")
	var cartas: int = nova.find_children("*", "ArteCriatura", true, false).size() - j.time().size()
	_checar(cartas == 1, "um Emberlit só: %d" % cartas)
	campo.text = ""
	campo.text_changed.emit("")
	await process_frame
	_checar(_uma_de_cada(j, Bolsa.mais_forte_de_cada(j.estabulo)), "uma de cada espécie, a de maior PM")
	await _print("muitas_time_uma")
	mundo._time_uma = false


func _uma_de_cada(j: Jogador, l: Array) -> bool:
	var visto := {}
	for m in l:
		if visto.has(m.especie_id) or j.estabulo.any(func(o): return o.especie_id == m.especie_id and o.pm() > m.pm()):
			return false
		visto[m.especie_id] = true
	return true


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.25).timeout
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _iv(a: int, d: int, h: int) -> Dictionary:
	return {"atk": a, "def": d, "hp": h}


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_evolucao.json"
	Config.caminho = "user://teste_evolucao.cfg"
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_regras(rng)
	_duelos(rng)
	await _tela(rng)
	print("EVOLUCAO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras(rng: RandomNumberGenerator) -> void:
	# pedido do dono: perfeita 3.000, IV 0 = 2.500
	for id in ["brasalim", "marevoa", "grilhorn"]:
		var razao := float(Avaliacao.pm_em(Avaliacao.forma_final(id), _iv(0, 0, 0), Avaliacao.nivel_max(id))) / Avaliacao.pm_perfeito(id)
		_checar(absf(razao - 2500.0 / 3000.0) < 0.004, "%s: IV 0 chega a %.3f da perfeita" % [id, razao])
	var m := Mistico.criar("brasalim", 20, rng, _iv(3, 14, 9))
	_checar(Avaliacao.pm_em("brasalim", m.iv, 20) - m.pm() in range(-6, 7), "a conta da avaliação bate com o PM da criatura")
	_checar(Avaliacao.pm_se_evoluir(m) > m.pm(), "evoluir aumenta o PM")
	# melhor em cada critério
	var perfeita := Mistico.criar("brasalim", 5, rng, _iv(15, 15, 15))
	var joia := Mistico.criar("brasalim", 5, rng, _iv(0, 15, 15))
	var torta := Mistico.criar("brasalim", 5, rng, _iv(15, 0, 0))
	var lista := [torta, joia, perfeita]
	_checar(Avaliacao.ordenar(lista)[0] == perfeita, "poder máximo: 15/15/15")
	for t in [1000, 2000]:
		var o := Avaliacao.ordenar(lista, t)
		_checar(o[0] == joia and o[2] == torta, "teto %d: 0/15/15 na frente e 15/0/0 atrás" % t)
		_checar(Avaliacao.posicao(joia, t) == 1 and Avaliacao.nota_duelo(joia, t) == 100, "teto %d: 0/15/15 é a 1ª de 4.096" % t)
		_checar(Avaliacao.nota_duelo(torta, t) == 0, "teto %d: 15/0/0 tem nota 0" % t)
	_checar(Avaliacao.selo(perfeita).nome == "IV perfeito" and Avaliacao.selo(joia).nome == "Joia de duelo" and Avaliacao.selo(torta).is_empty(), "selos de IV raro")
	# as três ligas do pedido, e a melhor combinação de IV em todas as linhas do jogo
	_checar(Runas.ordem().map(func(l): return Runas.teto(l)) == [1000, 2000, 0], "ligas de 1.000, 2.000 e sem limite")
	var vistas := {}
	for id in Dados.especies:
		vistas[Avaliacao.forma_final(id)] = true
	for id in vistas:
		var tudo := Mistico.criar(id, 5, rng, _iv(15, 15, 15))
		var zero := Mistico.criar(id, 5, rng, _iv(0, 15, 15))
		_checar(Avaliacao.posicao(zero, 1000) == 1 and Avaliacao.posicao(zero, 2000) == 1 and Avaliacao.posicao(tudo, 0) == 1, "%s: 0/15/15 com limite, 15/15/15 sem" % id)
	# o porquê: com limite, a de ATQ 0 sobe mais de nível e aguenta mais; sem limite, só perde ataque
	for t in [1000, 2000]:
		var z := Avaliacao.no_teto("brasoberano", _iv(0, 15, 15), t)
		var q := Avaliacao.no_teto("brasoberano", _iv(15, 15, 15), t)
		_checar(z.nivel >= q.nivel and z.atk < q.atk and z.def * z.hp > q.def * q.hp and absi(z.pm - q.pm) <= 1, "teto %d: nível %.1f x %.1f" % [t, z.nivel, q.nivel])
	var zl := Avaliacao.no_teto("brasoberano", _iv(0, 15, 15), 0)
	var ql := Avaliacao.no_teto("brasoberano", _iv(15, 15, 15), 0)
	_checar(is_equal_approx(zl.def, ql.def) and is_equal_approx(zl.nivel, 50.0) and zl.atk < ql.atk, "sem limite: mesma DEF, menos ATQ")
	# empate de velocidade: age antes quem tem mais ATQ
	for i in 12:
		var a1 := Mistico.criar("brasalim", 20, rng, _iv(4, 8, 8))
		var a2 := Mistico.criar("brasalim", 20, rng, _iv(12, 8, 8))
		a1.vel = 60
		a2.vel = 60
		var be := BatalhaEstrategica.new([a1] as Array[Mistico], [a2] as Array[Mistico], Modos.modo("mago").merged({"cartas": false}, true), i)
		be.comecar()
		_checar(be.ordem_rodada[0] == a2, "empate de velocidade: o de mais ATQ age antes")
	# teto de PM: só no duelo, e desfaz por completo
	var forte := Mistico.criar("brasarion", 45, rng, _iv(7, 9, 12))
	var antes := [forte.atk, forte.def, forte.hp_max, forte.vel, forte.pm()]
	_checar(forte.pm() > 1500, "a forte passa do teto (%d)" % forte.pm())
	forte.hp = forte.hp_max / 2
	forte.por_teto(1500)
	_checar(forte.pm() <= 1500 and forte.pm() >= 1470, "cabe no teto: %d" % forte.pm())
	_checar(absf(float(forte.hp) / forte.hp_max - 0.5) < 0.02, "mantém a proporção de HP")
	_checar(not forte.to_dict().has("teto_pm"), "o teto não vai para o save")
	forte.por_teto(0)
	_checar([forte.atk, forte.def, forte.hp_max, forte.vel, forte.pm()] == antes, "o poder volta inteiro")
	var fraca := Mistico.criar("brasalim", 8, rng)
	var pm0 := fraca.pm()
	fraca.por_teto(1500)
	_checar(fraca.pm() == pm0, "quem está abaixo do teto não muda")
	# baú do dia por runa
	var j := Jogador.novo("Teste", "fogo", rng)
	var t0 := 1_797_000_000
	_checar(Runas.bau_disponivel(j, "crescente", t0) and not Runas.bau_disponivel(j, "livre", t0), "baú só nas runas")
	_checar(not Runas.vencer(j, "crescente", t0).is_empty() and Runas.vencer(j, "crescente", t0).is_empty(), "um baú por dia")
	_checar(j.inventario.quantidade("tesouro_prata") == 1 and Runas.vitorias(j, "crescente") == 2, "baú de prata e vitórias contadas")
	_checar(Runas.bau_disponivel(j, "crescente", t0 + 86400), "amanhã tem de novo")
	_checar(Runas.vencer(j, "livre", t0).is_empty() and Runas.aco("plena", 40) == 80, "livre sem baú; Lua Cheia dobra o Aço")
	# adversários com PM parecido
	var time := [Mistico.criar("brasarion", 40, rng), Mistico.criar("marevoa", 12, rng)]
	for r in ["crescente", "plena"]:
		var alvo := Runas.pm_alvo(time, r, -1)
		for ini in Runas.montar_time(Dados.especies.keys(), alvo, 3, rng):
			_checar(ini.pm() <= alvo and ini.pm() > alvo * 0.8, "%s: adversário com %d para o alvo %d" % [r, ini.pm(), alvo])


## A prova: mesmo time dos dois lados, só o IV muda.
func _duelos(rng: RandomNumberGenerator) -> void:
	var finais: Array = Dados.especies.keys().filter(func(id): return Avaliacao.forma_final(id) == id and not String(Dados.especies[id].raridade) in ["lendaria", "suprema"])
	for caso in [[1000, true], [2000, true], [0, false]]:
		var v := 0
		var n := 120
		for i in n:
			var ids := range(3).map(func(_k): return finais[rng.randi() % finais.size()])
			var lados := []
			for q in 2:
				var t: Array[Mistico] = []
				for id in ids:
					var m := Mistico.criar(id, 50, rng, _iv(0, 15, 15) if (q + i) % 2 == 0 else _iv(15, 15, 15))
					m.por_teto(caso[0])
					t.append(m)
				lados.append(t)
			var b := BatalhaEstrategica.new(lados[0], lados[1], Modos.modo("mago").merged({"cartas": false}, true), i)
			b.comecar()
			var g := 0
			while b.pode_agir() and g < 700:
				b.acao_automatica()
				g += 1
			if (b.estado == Batalha.Estado.VITORIA) == (i % 2 == 0):
				v += 1
		print("  0/15/15 contra 15/15/15, %s: %d%% de vitórias" % ["liga de %d" % caso[0] if caso[0] > 0 else "sem limite", v * 100 / n])
		_checar((v > n * 0.52) == caso[1], "0/15/15 %s" % ("ganha com teto" if caso[1] else "perde sem teto"))


func _tela(rng: RandomNumberGenerator) -> void:
	var j := Jogador.novo("Enzo", "fogo", rng)
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.nivel = 50
	var ids: Array = Dados.especies.keys()
	for i in 1500:
		var m := Mistico.criar(ids[rng.randi() % ids.size()], rng.randi_range(3, 48), rng)
		m.sortear_individuo(rng)
		j.estabulo.append(m)
	for f in [[15, 15, 15, 18], [0, 15, 15, 12], [4, 7, 2, 24], [9, 9, 9, 9]]:
		j.adicionar_mistico(Mistico.criar("brasalim", f[3], rng, _iv(f[0], f[1], f[2])))
	_checar(j.avisos.size() >= 2, "IV raro capturado vira festa na tela")
	j.avisos.clear()
	for id in ids:
		if rng.randf() < 0.4:
			j.inventario.adicionar(Progressao.chave_fragmento(id), rng.randi_range(1, 60))
	j.inventario.itens["frag_brasalim"] = 60
	j.inventario.adicionar("pocao", 5)
	j.inventario.adicionar("cristal_reaprender", 3)
	var ms := Time.get_ticks_usec()
	var pr := Avaliacao.prontas(j)
	print("  prontas com %d criaturas: %.1f ms" % [j.estabulo.size(), (Time.get_ticks_usec() - ms) / 1000.0])
	_checar(pr.has("brasalim") and pr.brasalim >= 2, "brasalim pronto pelos fragmentos")
	for b in pr:  # confere com a regra oficial
		_checar(Avaliacao.linhas(j)[b].any(func(m): return Progressao.checar_evolucao(m, j.inventario).pode), "%s está mesmo pronta" % b)
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999  # a janela das conquistas do mago nível 50 não entra nos prints
	for i in 4:
		await process_frame
	if DisplayServer.get_name() != "headless":  # espera o símbolo do baú do nível 50 sair da frente
		await create_timer(6.0).timeout
	mundo._atualizar_prontas()
	_checar(mundo.selo_evolucao.visible and int(mundo.selo_evolucao.text) > 0, "número de prontas no botão Criaturas")
	# mochila sem fragmentos
	mundo.abrir_mochila()
	await process_frame
	var bolsa: Control = mundo.camada_modal.get_child(-1)
	var rotulos := bolsa.find_children("*", "Label", true, false).map(func(l): return l.text)
	_checar(not rotulos.any(func(t): return String(t).begins_with("Fragmento de")), "a Mochila não lista fragmentos")
	await _print("mochila_sem_fragmentos")
	mundo._fechar_modal(bolsa)
	await process_frame
	# aba
	ms = Time.get_ticks_usec()
	mundo.abrir_evolucao()
	print("  aba aberta com %d criaturas: %.1f ms" % [j.estabulo.size(), (Time.get_ticks_usec() - ms) / 1000.0])
	_checar((Time.get_ticks_usec() - ms) < 900000, "abre rápido mesmo com o estábulo enorme")
	await process_frame
	var t: TelaEvolucao = mundo.camada_modal.find_children("*", "TelaEvolucao", true, false)[0]
	_checar(t.filtro == "prontas" and t._corpo.find_children("*", "Button", true, false).size() < 60, "só monta a página")
	t.busca = "ember"
	t.base = "brasalim"
	t.atualizar()
	await process_frame
	_checar(t.botoes.levar.disabled, "a inicial já anda com o mago")
	j.companheiro_uid = ""
	t.atualizar()
	await process_frame
	_checar(t.botoes.has("levar") and not t.botoes.levar.disabled, "dá para levar a melhor da linha para andar junto")
	t.botoes.levar.pressed.emit()
	await process_frame
	_checar(j.buscar(j.companheiro_uid).especie_id == "brasalim" and t.botoes.levar.disabled, "levou o Emberlit")
	await _print("evolucao")
	_checar(t.base == "brasalim", "a busca acha a espécie")
	var topo: Mistico = Avaliacao.ordenar(t._linhas.brasalim)[0]
	_checar(topo.iv_porcento() == 100 and t._melhor("brasalim", "poder") == topo.uid, "a coroa é da perfeita")
	t.criterio = "crescente"
	t.atualizar()
	await process_frame
	_checar(t._melhor("brasalim", "crescente") != topo.uid, "o escudo é de outra no duelo")
	await _print("evolucao_duelo")
	t.botoes.guia.pressed.emit()
	await create_timer(0.8).timeout
	var guia: TelaGuiaIV = t.aba
	_checar(guia.liga == "crescente" and guia.botoes.has("liga_plena") and guia.lista.size() == 3, "a explicação usa as criaturas da linha")
	await _print("guia_iv")
	guia.botoes.liga_livre.pressed.emit()
	await create_timer(0.8).timeout
	_checar(guia.liga == "livre", "troca de liga no exemplo")
	await _print("guia_iv_livre")
	_checar(t.fechar_aba(), "o Esc fecha a explicação e deixa a aba aberta")
	await process_frame
	t.criterio = "poder"
	t.filtro = "todas"
	t.busca = ""
	t.pagina = 2
	t.base = ""
	t.atualizar()
	await process_frame
	await _print("evolucao_todas")
	# doces: a linha sem fragmentos não fica pronta por causa deles; a troca é por botão, com a quantidade
	j.inventario.adicionar("doce_universal", 40)
	t.base = "ramagal"
	t.filtro = "todas"
	j.inventario.itens["frag_ramagal"] = 3
	t._recontar()
	t.atualizar()
	_checar(not t._prontas.has("ramagal"), "com doces e sem fragmentos a linha não fica pronta")
	t.botoes.doces.pressed.emit()
	await process_frame
	var troca: TrocaDoce = t.aba
	_checar(troca.pede > 0 and 3 + troca.qtd * 5 >= troca.pede and 3 + (troca.qtd - 1) * 5 < troca.pede, "a janela já sugere a conta certa")
	await _print("troca_doces")
	troca.botoes.menos.pressed.emit()
	await process_frame
	var n: int = troca.qtd
	troca.botoes.trocar.pressed.emit()
	await process_frame
	_checar(j.inventario.quantidade("frag_ramagal") == 3 + n * 5 and j.inventario.quantidade("doce_universal") == 40 - n and not is_instance_valid(t.aba), "trocou %d doces e fechou" % n)
	# evoluir uma que não é a melhor: pergunta antes
	t.base = "brasalim"
	t.busca = "emberlit"
	t.atualizar()
	var pior: Mistico = t._linhas.brasalim.filter(func(m): return m.especie_id == "brasalim" and m.nivel == 24)[0]
	t.pedir_evolucao(pior)
	await process_frame
	_checar(pior.especie_id == "brasalim" and is_instance_valid(t.aba) and t.botoes.has("evoluir_melhor"), "avisa que outra tem IV melhor")
	await _print("evolucao_aviso")
	var frag: int = j.inventario.quantidade("frag_brasalim")
	t.botoes.evoluir_melhor.pressed.emit()
	await process_frame
	_checar(topo.especie_id == "brasarion" and j.inventario.quantidade("frag_brasalim") < frag, "evoluiu a melhor e gastou os fragmentos")
	_checar(t.fechar_aba(), "o Esc não corta a animação")
	await create_timer(1.9).timeout
	await _print("evolucao_cena")
	_checar(t.botoes.has("continuar"), "mostra o resultado")
	t.botoes.continuar.pressed.emit()
	await process_frame
	_checar(not t.fechar_aba(), "fechou a cena")
	# ficha e volta
	t.ver_ficha.emit(topo.uid)
	await process_frame
	await process_frame
	await _print("evolucao_ficha")
	var ficha: Control = mundo.camada_modal.get_child(-1)
	mundo._fechar_modal(ficha)
	for i in 4:
		await process_frame
	var voltou: Array = mundo.camada_modal.find_children("*", "TelaEvolucao", true, false)
	_checar(voltou.size() == 1 and voltou[0].base == "brasalim", "fechar a ficha volta para a Evolução")
	mundo._fechar_modal(voltou[0])
	await process_frame
	# Time e Coleção também abrem só a página
	for tela in ["abrir_time", "abrir_colecao"]:
		ms = Time.get_ticks_usec()
		mundo.call(tela)
		var custo := (Time.get_ticks_usec() - ms) / 1000.0
		await process_frame
		var c: Node = mundo.camada_modal.get_child(-1)
		print("  %s com %d criaturas: %.0f ms" % [tela, j.estabulo.size(), custo])
		_checar(custo < 900.0 and c.find_children("*", "ArteCriatura", true, false).size() < 50, "%s só monta a página" % tela)
		await _print("muitas_" + tela.trim_prefix("abrir_"))
		if tela == "abrir_time":
			await _filtro_do_time(c, mundo, j)
			c = mundo.camada_modal.get_child(-1)
		else:
			c.btn_uma.button_pressed = true
			_checar(_uma_de_cada(j, c.filtrados()) and c.filtrados().size() > 20, "Todas: só a mais forte de cada espécie")
			await _print("muitas_colecao_uma")
			c.busca = "BRASA"
			_checar(c.filtrados().size() >= 1 and c.filtrados().all(func(m): return Bolsa.bate_nome(m, "brasa")), "Todas: busca pelo nome")
		mundo._fechar_modal(c)
		await process_frame
	# escolha da runa e o duelo inteiro
	j.time_ids = [topo.uid, pior.uid]
	var resposta := []
	var esperar := func(): resposta.append(await mundo.escolher_runa("Treinadora Vela", j.time()))
	esperar.call()
	await process_frame
	await process_frame
	await _print("runas")
	var tr: TelaRunas = mundo.camada_modal.find_children("*", "TelaRunas", true, false)[0]
	_checar(Runas.ordem().all(func(l): return tr.botoes.has(l)) and Runas.ordem().size() == 3, "3 ligas")
	tr.botoes.guia.pressed.emit()
	await process_frame
	_checar(tr.guia != null and tr.guia.lista.size() == 2, "a explicação abre com o time")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	tr._input(esc)
	await process_frame
	_checar(tr.guia == null and resposta.is_empty(), "o Esc fecha só a explicação")
	tr.botoes.crescente.pressed.emit()
	await process_frame
	_checar(resposta == ["crescente"] and not mundo.bloqueado, "devolve a runa escolhida")
	# duelo até 1.000 de PM, jogado inteiro no automático
	var forte := Mistico.criar("brasarion", 45, rng, _iv(0, 15, 15))
	j.adicionar_mistico(forte)
	var par := Mistico.criar("marevoa", 45, rng, _iv(0, 15, 15))
	j.adicionar_mistico(par)
	j.time_ids = [forte.uid, par.uid]
	var pm_antes := [forte.pm(), par.pm()]
	var acoes: AcoesInterior = mundo._acoes
	var fim := []
	var lutar := func(): fim.append(await acoes.duelo({"nome": "Lina", "especies": ["brasalim", "marevoa", "micofolha"], "n": 2, "nivel_rel": -1, "runa": "crescente"}))
	lutar.call()
	await process_frame
	await process_frame
	var luta: TelaEstrategica = mundo.camada_modal.find_children("*", "TelaEstrategica", true, false)[0]
	_checar(forte.pm() <= 1000 and forte.pm() > 975 and par.pm() <= 1000, "entram com 1.000 de PM (%d e %d)" % [forte.pm(), par.pm()])
	for ini in luta.time_inimigo:
		_checar(ini.pm() <= 1000, "adversário dentro do teto")
	await _print("runa_duelo")
	var g := 0
	while luta.batalha.pode_agir() and g < 700:
		luta.batalha.acao_automatica()
		g += 1
	luta.terminou.emit(luta.batalha)
	for i in 4:
		await process_frame
	_checar(fim.size() == 1 and not mundo.bloqueado, "o duelo termina e devolve o mundo")
	_checar(forte.teto_pm == 0 and forte.pm() >= pm_antes[0] and par.pm() >= pm_antes[1], "o poder volta depois do duelo")
	_checar(forte.hp == forte.hp_max, "duelo é treino: ninguém sai caído")
	_checar(Runas.vitorias(j, "crescente") == (1 if fim[0] else 0), "vitória contada só se venceu")
	mundo.queue_free()
	await process_frame
