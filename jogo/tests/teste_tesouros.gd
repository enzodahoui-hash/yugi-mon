extends SceneTree
## Baús do Tesouro: dados, Aço garantido, Sorte Grande, prêmios por raridade, garantia de lendário, ovos de
## prêmio, resumo e a animação de abrir. Com janela, salva prints: tesouro_queda, tesouro_abre, tesouro_sorte,
## tesouro_cartas, tesouro_lendario, tesouro_resumo, rotina_dia1 e rotina_dia7.

var ok := 0
const T0 := 1_900_000_000


func _checar(c: bool, t: String) -> void:
	assert(c, t)
	ok += 1


func _novo(nivel := 20) -> Jogador:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var j := Jogador.novo("Enzo", "fogo", r)
	j.nivel = nivel
	return j


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://prints")
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_tesouros.json"
	Config.caminho = "user://teste_tesouros.cfg"
	Dados.garantir()
	Rotina.fuso_s = 0
	_dados()
	_abrir()
	_sorteio()
	_ovos()
	await _animacao()
	print("%d checagens" % ok)
	print("TESOUROS OK")
	quit()


func _dados() -> void:
	_checar(Tesouros.cfg().baus.size() == 7 and Tesouros.ORDEM.all(func(id): return Tesouros.eh(id)), "sete baús")
	var antes := 0
	for id in Tesouros.ORDEM:
		for s in ["", "_caixa", "_tampa"]:
			_checar(ResourceLoader.exists("res://arte/itens/%s%s.png" % [id, s]), "arte de %s%s" % [id, s])
		_checar(Dados.itens.has(id), "%s é um item da mochila" % id)
		var a: Array = Tesouros.info(id).aco
		_checar(int(a[0]) > antes and int(a[1]) > int(a[0]), "cada baú dá mais Aço que o anterior")
		antes = int(a[0])
	for q in Tesouros.RARIDADES:
		for p in Tesouros.cfg().premios[q]:
			var id := String(p[0])
			_checar(Espiritos.ORDEM.has(id.trim_prefix("espirito_")) or Reliquias.RARIDADES.has(id.trim_prefix("reliquia_")) or id == "aco" or id == "essencia" or Dados.itens.has(id) or not Ovos.info(id.trim_prefix("ovo_")).is_empty(), "prêmio existe: " + id)
			_checar(int(p[1]) >= 1 and int(p[2]) >= int(p[1]), "quantidade de " + id)
			_checar(ResourceLoader.exists("res://arte/itens/%s.png" % Rotina.icone_item(id)) or id in ["pitanga_dourada", "jabuticaba_runica", "caja_gemeo"], "ícone de " + id)
	_checar(Rotina.texto_itens([["tesouro_runico", 2], ["ovo_epica", 1], ["aco", 15000]]) == "2 Baús Rúnicos, 1 Ovo Épico, 15.000 Aço Negro", Rotina.texto_itens([["tesouro_runico", 2], ["ovo_epica", 1], ["aco", 15000]]))
	_checar(Rotina.plural("Baú Espiritual Dourado", 3) == "Baús Espirituais Dourados" and Rotina.plural("Doce Universal", 5) == "Doces Universais", "plurais")


func _abrir() -> void:
	var j := _novo(20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_checar(Tesouros.abrir(j, "tesouro_bronze", rng, T0).is_empty(), "sem baú não abre")
	_checar(is_equal_approx(Tesouros.mult(j, T0), 1.0), "nível 20: Aço cheio")
	_checar(Tesouros.mult(_novo(50), T0) > 1.5 and Tesouros.mult(_novo(1), T0) < 0.7, "o Aço cresce com o nível")
	j.inventario.adicionar("tesouro_grimorio", 1)
	var aco := j.inventario.aco_negro
	var total0 := int(j.diario.aco_total)
	var r := Tesouros.abrir(j, "tesouro_grimorio", rng, T0)
	var do_premio := 0
	for p in r.premios:
		if p.item == "aco":
			do_premio += int(p.qtd)
	_checar(j.inventario.aco_negro == aco + int(r.aco) + do_premio and int(r.aco_base) >= 15000, "Aço entregue: %d" % int(r.aco))
	_checar(r.premios.size() == 5 and Tesouros.RARIDADES.find(r.premios[-1].raridade) >= 3, "5 prêmios, um épico ou melhor por último")
	_checar(int(j.diario.aco_total) == total0, "Aço de baú não completa o desafio de minerar")
	_checar(Tesouros.total(j) == 0 and int(j.diario.baus_abertos) == 1, "o baú sai da mochila")
	# vai e volta no save
	j.inventario.adicionar("tesouro_cristal", 2)
	var v := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Tesouros.guardados(v) == [["tesouro_cristal", 2]] and int(Tesouros.estado(v).abertos) == 1, "save guarda os baús")


func _sorteio() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for id in Tesouros.ORDEM:
		var inf := Tesouros.info(id)
		var j := _novo(20)
		var cont := {}
		var sortes := 0
		var garante := Tesouros.RARIDADES.find(String(inf.get("garante", "comum")))
		var n := 1500
		var seco := 0
		for i in n:
			j.inventario.adicionar(id, 1)
			var r := Tesouros.abrir(j, id, rng, T0)
			var f := Tesouros.faixa_aco(j, id, T0)
			if int(r.aco_base) < int(f[0]) or int(r.aco_base) > int(f[1]) or r.premios.size() != int(inf.premios):
				_checar(false, "%s fora da faixa: %s" % [id, r])
			if Tesouros.RARIDADES.find(r.premios[-1].raridade) < garante:
				_checar(false, "%s sem a garantia" % id)
			if int(r.sorte) > 1:
				sortes += 1
			seco = 0 if r.lendario else seco + 1
			if seco >= int(Tesouros.cfg().lendario_garantido):
				_checar(false, "lendário garantido em %d" % int(Tesouros.cfg().lendario_garantido))
			for p in r.premios:
				cont[p.raridade] = int(cont.get(p.raridade, 0)) + 1
			j.mundo["ovos"] = []
		var pct := 100.0 * sortes / n
		_checar(pct > 20.0 and pct < 30.0, "Sorte Grande em 1 de 4 (%s: %.1f%%)" % [id, pct])
		print("  %s: Sorte Grande %.1f%%, prêmios %s" % [id, pct, cont])
	# abaixo do nível 20 nunca sai Baú Espiritual
	var b := _novo(5)
	for i in 400:
		b.inventario.adicionar("tesouro_estelar", 1)
		for p in Tesouros.abrir(b, "tesouro_estelar", rng, T0).premios:
			if String(p.item).begins_with("bau_espiritual"):
				_checar(false, "Baú Espiritual antes do nível 20")
	_checar(b.inventario.quantidade("bau_espiritual") == 0, "nível 5 sem Baú Espiritual")


func _ovos() -> void:
	var j := _novo(20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 9:
		Ovos.adicionar(j, "comum")
	_checar(Ovos.adicionar(j, "comum") == "", "chocadeira cheia")
	Rotina.dar(j, "ovo_cintilante", 1)
	_checar(Ovos.lista(j).size() == 10, "ovo de prêmio entra mesmo cheia")
	for i in 20:
		var r := Ovos.chocar(j, "cintilante", rng)
		_checar(r.mistico.cintilante and String(Dados.especies[r.mistico.especie_id].raridade) in ["rara", "epica", "lendaria"], "Ovo Cintilante: sempre cintilante")
	for i in 3000:
		if Ovos.sortear_raridade(rng) == "cintilante":
			_checar(false, "totem não dá Ovo Cintilante")


func _esperar(s: float) -> void:
	await create_timer(s).timeout


func _animacao() -> void:
	var j := _novo(24)
	var a := AberturaTesouro.new()
	a.titulo = "Presente do Dia 7  ·  sequência de 7 dias"
	a.fila = [
		{"tipo": "tesouro_ouro", "aco_base": 2600, "sorte": 1, "aco": 2600, "lendario": false, "premios": [{"item": "po_arcano", "qtd": 380, "raridade": "comum"}, {"item": "selo_ouro", "qtd": 3, "raridade": "incomum"}]},
		{"tipo": "tesouro_grimorio", "aco_base": 18400, "sorte": 5, "aco": 92000, "lendario": true, "premios": [{"item": "essencia", "qtd": 5, "raridade": "comum"}, {"item": "pitanga_dourada", "qtd": 2, "raridade": "raro"}, {"item": "doce_universal", "qtd": 2, "raridade": "raro"}, {"item": "ovo_epica", "qtd": 1, "raridade": "epico"}, {"item": "ovo_cintilante", "qtd": 1, "raridade": "lendario"}]}]
	a.extras = [["ovo_epica", 1], ["bau_espiritual_dourado", 1]]
	var terminou := [false]
	a.terminou.connect(func(): terminou[0] = true)
	root.add_child(a)
	await _esperar(0.75)
	await _print("tesouro_queda")
	_checar(a.atual == 0 and not a.revelado, "primeiro baú na tela")
	await _esperar(4.2)
	_checar(a.revelado, "a animação chega ao fim sozinha")
	a.proximo()
	await _esperar(1.9)
	await _print("tesouro_abre")
	await _esperar(0.9)
	await _print("tesouro_sorte")
	await _esperar(1.9)
	await _print("tesouro_cartas")
	await _esperar(2.2)
	await _print("tesouro_lendario")
	_checar(a.revelado, "segundo baú revelado")
	_checar("92.000" in a._num.text, "contador chega ao total: " + a._num.text)
	a.mostrar_resumo()
	await _esperar(1.8)
	await _print("tesouro_resumo")
	_checar(a.no_resumo and "94.600" in a._num.text, "resumo soma tudo: " + a._num.text)
	a._barra.get_child(0).pressed.emit()
	_checar(terminou[0], "Continuar fecha")
	a.queue_free()
	# clique no meio revela tudo
	var b := AberturaTesouro.new()
	j.inventario.adicionar("tesouro_runico", 1)
	var rng := RandomNumberGenerator.new()
	b.fila = [Tesouros.abrir(j, "tesouro_runico", rng, T0)]
	root.add_child(b)
	await _esperar(0.2)
	b.acelerar()
	_checar(b.revelado and b._cartas.all(func(c): return c.get_meta("frente").visible), "clique revela as cartas")
	await process_frame
	b.queue_free()
	# a tela da Rotina no primeiro dia e no Dia 7
	for caso in [[0, "rotina_dia1"], [6, "rotina_dia7"]]:
		var k := _novo(24)
		for i in int(caso[0]):
			Rotina.resgatar_presente(k, T0 + 86400 * i)
		if int(caso[0]) == 0:
			k.inventario.itens.clear()
		var t := TelaRotina.new()
		t.jogador = k
		t.t_agora = T0 + 86400 * int(caso[0])
		root.add_child(t)
		await _esperar(0.7)
		await _print(String(caso[1]))
		_checar(t.btn_resgatar != null, "botão ABRIR no " + String(caso[1]))
		t.queue_free()
		await process_frame
