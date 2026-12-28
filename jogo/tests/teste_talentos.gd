extends SceneTree
## Árvore Arcana (Fase N): ordem de compra, custos, marcos, Recomeço, Seiva Arcana, efeitos, save e tela.

var falhas := 0


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Dados.garantir()
	Jogador.caminho_save = "user://teste_talentos.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var j := Jogador.novo("Teste", "fogo", rng)
	# dados
	_checar(Talentos.cfg().nos.size() == 93, "93 talentos no JSON")
	for r in Talentos.ORDEM_RAMOS:
		_checar(Talentos.nos_do_ramo(r).size() > 0, "ramo " + r)
		for c in [1, 2, 3]:
			_checar(not Talentos.no("%s_m%d" % [r, c]).is_empty(), "marco %s_m%d" % [r, c])
	# abertura e custos
	j.nivel = 3
	j.inventario.essencia_mistica = 100000
	_checar(not Talentos.aberta(j) and Talentos.comprar(j, "domador_1_1") != "", "fechada antes do nível 5")
	j.nivel = 7
	_checar(Talentos.comprar(j, "domador_1_1") == "", "compra o primeiro talento")
	_checar(j.inventario.essencia_mistica == 100000 - 20, "custa 20 Essência")
	_checar(Talentos.comprar(j, "domador_1_1") == "Já aprendido.", "não compra duas vezes")
	_checar(Talentos.comprar(j, "domador_2_1") != "", "camada 2 exige o marco 1")
	_checar(Talentos.comprar(j, "domador_m1") != "", "marco exige 4 da camada")
	for id in ["domador_1_2", "domador_1_3", "domador_1_4"]:
		_checar(Talentos.comprar(j, id) == "", "compra " + id)
	_checar(Talentos.comprar(j, "domador_m1").begins_with("Exige mago nível"), "marco 1 exige nível 10")
	j.nivel = 10
	_checar(Talentos.comprar(j, "domador_m1") == "", "compra o marco 1")
	_checar(Talentos.comprar(j, "domador_2_1") == "", "camada 2 abre depois do marco")
	_checar(is_equal_approx(Talentos.bonus(j, "atk"), 0.02 + 0.02 + 0.05), "bônus de ataque somado (2 nós de +2% e o marco +5%)")
	var bc := Espiritos.bonus_criatura(j, Mistico.criar(String(Dados.especies.keys()[0]), 10, rng))
	_checar(float(bc.get("atk", 0.0)) >= 0.07 - 0.0001, "ataque da árvore chega nas criaturas")
	# elemental: tipo em cadeia
	_checar(Talentos.comprar(j, "elemental_fogo_1") == "", "elemental fogo 1")
	_checar(Talentos.comprar(j, "elemental_fogo_2") != "", "fogo 2 exige o marco elemental 1")
	# falta de essência
	var guarda := j.inventario.essencia_mistica
	j.inventario.essencia_mistica = 5
	_checar(Talentos.motivo(j, "elemental_agua_1").begins_with("Falta Seiva"), "sem Essência não compra")
	j.inventario.essencia_mistica = guarda
	# efeitos de batalha
	var ef := Talentos.efeitos_batalha(j)
	_checar(is_equal_approx(float(ef.get("dano_fogo", 0.0)), 0.04), "efeito de batalha: +4% fogo")
	var time: Array[Mistico] = [Mistico.criar(String(Dados.especies.keys()[0]), 20, rng)]
	var golpe := {"elemento": "fogo", "poder": 60, "nome": "teste"}
	var ini := Mistico.criar(String(Dados.especies.keys()[1]), 20, rng)
	var b := Batalha.new(time, ini, [], 3)
	var d0: float = b._calcular(time[0], ini, golpe, false).dano
	b.talentos_jog = ef
	var d1: float = b._calcular(time[0], ini, golpe, false).dano
	_checar(d1 >= d0, "talento de fogo não reduz o dano (%d → %d)" % [d0, d1])
	# Seiva Arcana na captura
	var m := Mistico.criar(String(Dados.especies.keys()[0]), 10, rng)
	j.diario.erase("essencia_dia")
	var e1 := Talentos.essencia_captura(j, m, true)
	var e2 := Talentos.essencia_captura(j, m, false)
	_checar(e1 > e2 and e2 > 0, "primeira captura e primeira do dia dão mais Essência (%d > %d)" % [e1, e2])
	# Recomeço
	var gasta := Talentos.essencia_gasta(j)
	var antes := j.inventario.essencia_mistica
	_checar(Talentos.custo_recomeco(j) == 0, "primeiro Recomeço é grátis")
	_checar(Talentos.recomecar(j) == "", "Recomeço")
	_checar(j.talentos.is_empty() and j.inventario.essencia_mistica == antes + gasta, "Recomeço devolve toda a Essência")
	_checar(Talentos.custo_recomeco(j) == 15000, "segundo Recomeço custa 15.000 Aço")
	j.inventario.aco_negro = 0
	Talentos.comprar(j, "domador_1_1")
	_checar(Talentos.recomecar(j) != "", "sem Aço não recomeça")
	# 7º espaço de espírito com o marco Arcano 3
	j.nivel = 75
	for c in [1, 2, 3]:
		for i in 4:
			var id := "arcano_%d_%d" % [c, i + 1]
			if not Talentos.tem(j, id):
				Talentos.comprar(j, id)
		Talentos.comprar(j, "arcano_m%d" % c)
	_checar(Talentos.tem(j, "arcano_m3"), "compra o ramo Arcano inteiro")
	_checar(Espiritos.espacos(j) == 7, "marco Arcano 3 dá o 7º espaço")
	# save
	j.salvar()
	var k := Jogador.carregar()
	_checar(k.talentos.size() == j.talentos.size() and k.recomecos_usados == 1, "save guarda talentos e recomeços")
	_checar(k.inventario.essencia_mistica == j.inventario.essencia_mistica, "save guarda Seiva Arcana")
	var velho := j.to_dict()
	velho.erase("talentos")
	velho.erase("recomecos_usados")
	var v := Jogador.from_dict(velho)
	_checar(v.talentos.is_empty() and v.recomecos_usados == 0, "save antigo abre sem talentos")
	# tela
	var tela := TelaArvore.new()
	tela.jogador = j
	tela.theme = Tema.obter()
	root.add_child(tela)
	await process_frame
	await process_frame
	tela.ramo = "arcano"
	tela.sel = "arcano_m3"
	tela._montar()
	await _print("arvore_arcano")
	tela.ramo = "domador"
	tela.sel = "domador_1_2"
	tela._montar()
	await _print("arvore_domador")
	tela.ramo = "elemental"
	tela.sel = "elemental_fogo_2"
	tela._montar()
	await _print("arvore_elemental")
	# de uma vez: só o que a Seiva paga, e o marco continua à parte
	var j3 := Jogador.novo("Novo", "agua", rng)
	j3.nivel = 12
	j3.inventario.essencia_mistica = 65
	_checar(Talentos.ao_alcance(j3, "domador", 1).size() == 3 and Talentos.ao_alcance(j3, "domador", 2).is_empty(), "65 de Seiva pagam 3 talentos da Raiz")
	tela.jogador = j3
	tela.ramo = "domador"
	tela.sel = ""
	tela.etapa = 0
	tela._montar()
	_checar(tela.etapa == 1, "abre na primeira etapa que falta")
	for bt in tela.find_children("*", "Button", true, false):
		if bt.has_meta("varios") and not bt.is_queued_for_deletion():
			bt.pressed.emit()
			break
	_checar(j3.talentos.size() == 3 and j3.inventario.essencia_mistica == 5, "o botão aprende os 3")
	for bt in tela.find_children("*", "Button", true, false):
		if bt.has_meta("etapa") and int(bt.get_meta("etapa")) == 3 and not bt.is_queued_for_deletion():
			bt.pressed.emit()
			break
	_checar(tela.etapa == 3, "tocar na faixa abre a etapa")
	await _print("arvore_copa")
	tela.queue_free()
	print("TALENTOS OK" if falhas == 0 else "TALENTOS FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _print(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	var img := root.get_texture().get_image()
	img.save_png("res://prints/%s.png" % nome)
