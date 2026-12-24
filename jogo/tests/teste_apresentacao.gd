extends SceneTree
## Apresentação dos duelos, retratos e reações: cada rival tem arte, falas e lugar na tela.
## Uso: godot --path jogo --script res://tests/teste_apresentacao.gd  (com janela: salva telas em prints/)

const DIR := "res://prints"
var _falhas := 0


func _init() -> void:
	await process_frame
	_rodar()


func _checar(ok: bool, msg: String) -> void:
	if not ok:
		_falhas += 1
		printerr("FALHOU: ", msg)


func _rodar() -> void:
	Dados.garantir()
	_retratos()
	_falas()
	_rivais()
	await _tela()
	await _no_mundo()
	if _falhas == 0:
		print("APRESENTACAO OK")
	quit(1 if _falhas else 0)


func _retratos() -> void:
	_checar(Retratos.id_de("Profa. Maré") == "profa_mare", "o acento não esconde o retrato da Profa. Maré")
	_checar(Retratos.id_de("Soldado do Eclipse") == "eclipse_soldado", "apelido do soldado")
	for t in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var prof := String(Interiores.escola(t).professor)
		var id := Retratos.id_de(prof)
		_checar(Retratos.rosto(id, "neutro") != null and Retratos.corpo(id) != null, "%s tem rosto e corpo" % prof)
		for e in ["sorrindo", "feliz", "determinado", "explicando"]:
			_checar(Retratos.rosto(id, e) != Retratos.rosto(id, "neutro"), "%s muda de cara em {%s}" % [prof, e])
	_checar(Retratos.rosto("lina", "determinado").resource_path.ends_with("lina_corajosa.png"), "Lina determinada = corajosa")
	_checar(Retratos.rosto("darian", "perdeu").resource_path.ends_with("darian_surpreso.png"), "Darian perde surpreso")
	_checar(Retratos.rosto("ninguem", "feliz") == null, "quem não existe não tem ilustração")


func _falas() -> void:
	var d := ApresentacaoDuelo.dados()
	for grupo in ["personagens", "grupos"]:
		for id in d[grupo]:
			for k in ["entrada", "venceu", "perdeu"]:
				var l: Array = d[grupo][id].get(k, [])
				_checar(not l.is_empty(), "%s tem fala de %s" % [id, k])
				for f in l:
					_checar(String(f).length() <= 58, "fala cabe na placa: %s" % f)


func _rivais() -> void:
	for t in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var m := Mapa.carregar("int_ginasio_%s" % t)
		var lg := Interiores.liga(t)
		var usados := {}
		for k in 5:
			var r := AcoesInterior.rival_do_duelo(m, {"nome": lg.magos[k], "sprite": lg.bonecos[k]})
			_checar(Retratos.do_boneco(r.sprite, false) != null, "%s tem boneco" % lg.magos[k])
			_checar(Retratos.boneco(m, lg.magos[k]) == lg.bonecos[k], "%s está no ginásio com o mesmo boneco" % lg.magos[k])
			usados[r.sprite] = true
		_checar(usados.size() == 5, "Liga de %s: cinco magos diferentes" % t)
	var vela := AcoesInterior.rival_do_duelo(Mapa.carregar("reino_inicial"), {"nome": "Treinadora Vela", "legenda": "Arena"}, "bronze")
	_checar(Retratos.do_boneco(vela.sprite) != null and vela.legenda.begins_with("Arena"), "Vela tem boneco e legenda")


func _jogador() -> Jogador:
	var rng := RandomNumberGenerator.new()
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 38
	return j


func _time(ids: Array, nivel: int) -> Array[Mistico]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r: Array[Mistico] = []
	for id in ids:
		var x := Mistico.criar(id, nivel, rng)
		x.sortear_golpes(rng)
		r.append(x)
	return r


func _abrir(j: Jogador, cfg: Dictionary, mapa: Mapa, inimigos: Array) -> TelaEstrategica:
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = _time(["brasalim", "fagulpe", "granitor"], 20)
	for m in tela.time_jogador:
		m.bonus_esp = {"atk": 0.4, "def": 0.4, "hp": 0.4}  # como se viesse de uma luta selvagem
	tela.time_inimigo = _time(inimigos, 20)
	tela.modo = Modos.modo("mago")
	tela.nome_adversario = String(cfg.nome)
	tela.rival = AcoesInterior.rival_do_duelo(mapa, cfg)
	root.add_child(tela)
	return tela


func _tela() -> void:
	var j := _jogador()
	var lg := Interiores.liga("fogo")
	var casos := [
		["darian", {"nome": "Darian", "legenda": "Pátio da escola"}, "int_escola_fogo_patio", ["medusar", "rubrinho", "ventrilho"]],
		["vesper", {"nome": "Comandante Vesper", "legenda": "Covil do Eclipse"}, "int_covil_1", ["mantifolha", "granitor", "lumefogo"]],
		["liga", {"nome": lg.magos[4], "sprite": lg.bonecos[4], "grupo": "campeao", "titulo": "Campeã da Liga", "legenda": "%s  ·  duelo 5 de 5" % lg.nome}, "int_ginasio_fogo", ["fumarel", "rubrinho", "lumefogo"]],
		["prof", {"nome": "Profa. Maré", "legenda": "Prova do reino"}, "int_ginasio_agua", ["medusar", "medusar", "ventrilho"]],
	]
	for c in casos:
		var tela := _abrir(j, c[1], Mapa.carregar(c[2]), c[3])
		await process_frame
		_checar(tela.time_jogador.all(func(m): return m.bonus_esp.is_empty()), "%s: o bônus dos Espíritos de outra luta não entra no duelo" % c[0])
		var a := tela.apresentacao
		_checar(a != null, "%s: a apresentação abriu" % c[0])
		_checar(a._corpo_ele != null and a._corpo_eu != null, "%s: os dois aparecem" % c[0])
		_checar(a.fala != "", "%s: o rival fala" % c[0])
		if DisplayServer.get_name() != "headless":
			var teto := Time.get_ticks_msec() + 9000
			while a._t < 1.9 and Time.get_ticks_msec() < teto:
				await process_frame
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/duelo_%s.png" % [DIR, c[0]]))
		a.pular()
		await process_frame
		_checar(tela.apresentacao == null, "%s: pular fecha" % c[0])
		if c[0] == "darian":
			for k in 40:
				await process_frame
			tela.batalha.estado = Batalha.Estado.VITORIA
			tela.premio = {"aco": 23, "xp": 40}
			tela._mostrar_fim()
			for k in 3:
				await process_frame
			_checar(tela.painel.get_global_rect().end.y <= 710.0, "o painel do fim cabe na tela (%d)" % int(tela.painel.get_global_rect().end.y))
			var textos := tela.painel_v.find_children("*", "Label", true, false).map(func(n): return n.text)
			_checar("Recompensas: 23 de Aço Negro · 40 XP para cada Místico" in textos, "o fim mostra o prêmio de verdade")
			var reacoes := tela.painel_v.get_children().filter(func(n): return n.has_meta("reacao"))
			_checar(reacoes.size() == 1, "o rival reage no fim")
			if DisplayServer.get_name() != "headless":
				await create_timer(0.8).timeout
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/duelo_fim.png" % DIR))
		tela.queue_free()
		await process_frame
	# sem rival (raid, treino antigo): nada muda
	var limpa := TelaEstrategica.new()
	limpa.jogador = j
	limpa.time_jogador = _time(["brasalim"], 10)
	limpa.time_inimigo = _time(["medusar"], 10)
	limpa.modo = Modos.modo("mago")
	root.add_child(limpa)
	await process_frame
	_checar(limpa.apresentacao == null, "sem rival não há apresentação")
	limpa.queue_free()
	# tom de pele escuro: a arte grande é recolorida sem travar a tela
	j.tom_pele = 4
	var t0 := Time.get_ticks_msec()
	Pele.textura("res://arte/personagens/%s_frente.png" % Jogador.id_arte(j.genero, j.fase_vida()), 4)
	print("recolorir o corpo: ", Time.get_ticks_msec() - t0, " ms")


func _foto(nome: String) -> void:
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, nome]))


## O caminho do jogador: fala de quem só tem boneco, e um duelo de verdade aberto pelo mundo.
func _no_mundo() -> void:
	Jogador.caminho_save = "user://save_teste_apresentacao.json"
	var j := _jogador()
	j.mundo["intro_feita"] = true
	j.mundo["tutorial_visto"] = true
	j.mundo.mapa = "int_ginasio_fogo"
	j.mundo.x = 19
	j.mundo.y = 14
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 10:
		await process_frame
	for i in 600:  # falas que o próprio mundo abre na chegada (subida de nível, espírito)
		if cena.bloqueado:
			cena._avancou.emit()
		await process_frame
		if i > 60 and not cena.bloqueado:
			break
	cena._dialogo(["{determinado}Rubi Chama: \"Sou o 3º duelo da Liga. Fale com o Mestre da Liga para começar.\""])
	for i in 90:
		await process_frame
	var fotos: Array = cena.camada_modal.find_children("*", "TextureRect", true, false).filter(func(n): return n.visible and n.texture != null)
	_checar(fotos.size() == 1 and fotos[0].texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "quem só tem boneco aparece na fala, nítido")
	_foto("fala_boneco")
	while cena.bloqueado:
		cena._avancou.emit()
		await process_frame
	var r := {"fim": false}
	var lutar := func():
		r["venceu"] = await cena._acoes.duelo({"nome": "Rubi Chama", "especies": ["brasalim", "rubrinho"], "n": 3, "nivel_rel": -3, "grupo": "liga", "legenda": "Liga", "xp_misticos": 30})
		r.fim = true
	lutar.call()
	for i in 5:
		await process_frame
	var lutas: Array = cena.camada_modal.find_children("*", "TelaEstrategica", true, false)
	_checar(lutas.size() == 1 and lutas[0].apresentacao != null, "o duelo aberto no mundo tem apresentação")
	if lutas.size() == 1:
		var luta: TelaEstrategica = lutas[0]
		_checar(luta.rival.sprite == "morador_fogo_4", "Rubi Chama usa o boneco dela")
		_checar(int(luta.premio.xp) == 30 and int(luta.premio.aco) == 0, "o prêmio mostrado é o do duelo")
		luta.apresentacao.pular()
		for i in 5:
			await process_frame
		luta.batalha.estado = Batalha.Estado.VITORIA
		luta.terminou.emit(luta.batalha)
		for i in 10:
			await process_frame
		_checar(r.fim and r.venceu and not cena.bloqueado, "o jogo volta a andar depois do duelo")
	cena.queue_free()
	await process_frame
	# batalha final
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = _time(["brasalim", "fagulpe", "granitor"], 60)
	var rng := RandomNumberGenerator.new()
	tela.time_inimigo = Final.time_ozne(60, rng)
	tela.final_supremo = Final.supremo_ozne(60, rng)
	tela.modo = Final.modo()
	tela.nome_adversario = "Ozne"
	tela.rival = AcoesInterior.rival_do_duelo(null, {"nome": "Ozne", "legenda": "Torre de Ozne  ·  batalha final"})
	root.add_child(tela)
	_checar(tela.apresentacao != null and tela.apresentacao._corpo_ele != null, "Ozne se apresenta")
	if DisplayServer.get_name() != "headless":
		while tela.apresentacao and tela.apresentacao._t < 1.9:
			await process_frame
	_foto("duelo_ozne")
	tela.queue_free()
	await process_frame
