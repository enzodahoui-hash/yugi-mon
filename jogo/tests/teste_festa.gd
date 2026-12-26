extends SceneTree
## Festa do Inverno Estrelado: datas (inclusive a virada do ano), presente do dia sem pagar duas vezes quando o
## relógio volta, missões, estrelas e marcos, montes de neve, criaturas, Guerra de Neve, loja, troca das Fichas
## por Aço Negro no fim, árvore nos 8 mapas sem fechar caminho, save antigo e as telas (com prints).

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _t(ano: int, mes: int, dia: int, hora := 12) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": ano, "month": mes, "day": dia, "hour": hora, "minute": 0, "second": 0}))


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_festa.json"
	Config.caminho = "user://teste_festa.cfg"
	Rotina.fuso_s = 0
	Festas.desligada = false  # este teste vale nas duas rodadas da bateria
	Dados.garantir()
	_datas()
	_regras()
	_especies()
	_mapas()
	await _telas()
	await _pipas()
	Festas.t_teste = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_festa: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _novo(nivel := 12) -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = nivel
	return j


func _datas() -> void:
	for caso in [[2026, 12, 14, ""], [2026, 12, 15, "inverno"], [2026, 12, 31, "inverno"], [2027, 1, 1, "inverno"], [2027, 1, 6, "inverno"], [2027, 1, 7, ""], [2026, 7, 1, ""]]:
		_ok(Festas.ativa(_t(caso[0], caso[1], caso[2])) == caso[3], "data %s" % [caso])
	_ok(Festas.dia_da_festa(_t(2026, 12, 15)) == 1 and Festas.dias_restantes(_t(2026, 12, 15)) == 23, "primeiro dia")
	_ok(Festas.dia_da_festa(_t(2027, 1, 6)) == 23 and Festas.dias_restantes(_t(2027, 1, 6)) == 1, "último dia")
	_ok(String(Festas.especial(_t(2026, 12, 25)).get("nome", "")) == "Dia da Estrela Maior", "dia especial")
	_ok(Festas.especial(_t(2026, 12, 22)).is_empty(), "dia comum não é especial")
	# fuso de verdade (Brasil, 3 h a menos): 01:00 UTC do dia 15 ainda é dia 14 aqui
	Rotina.fuso_s = -3 * 3600 + 86400 * 2
	_ok(Festas.ativa(_t(2026, 12, 15, 1)) == "" and Festas.ativa(_t(2026, 12, 15, 4)) == "inverno", "a festa começa à meia-noite local")
	Rotina.fuso_s = 0


func _regras() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	Festas.t_teste = _t(2026, 12, 22)
	var j := _novo()
	# save antigo: sem o campo da festa
	var d := j.to_dict()
	d.erase("festa")
	_ok(Festas.fichas(Jogador.from_dict(d)) == 0, "save sem o campo da festa")
	# boas-vindas compensam os dias perdidos e só vêm uma vez
	_ok(Festas.boas_vindas(j) == 60 + 20 * 7 and Festas.boas_vindas(j) == 0, "boas-vindas uma vez só")
	# presente do dia: um por dia, e voltar o relógio não paga de novo
	_ok(Festas.presente_disponivel(j) and not Festas.abrir_presente(j).is_empty(), "abre o presente")
	_ok(Festas.abrir_presente(j).is_empty(), "um presente por dia")
	Festas.t_teste = _t(2026, 12, 20)
	_ok(Festas.abrir_presente(j).is_empty(), "voltar o relógio não paga de novo")
	Festas.t_teste = _t(2026, 12, 25)
	var natal := Festas.abrir_presente(j)
	_ok(natal.any(func(i): return i[0] == "tesouro_estelar"), "o dia especial soma ao presente")
	_ok(Festas.estrelas(j) == 2, "2 presentes, 2 estrelas")
	# ida e volta pelo JSON: os números viram quebrados e nada muda
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(not Festas.presente_disponivel(j) and Festas.estrelas(j) == 2, "estado depois de salvar e abrir")
	# missões: 3 por dia, pagam uma vez, e as 3 juntas dão o prêmio maior
	var ms := Festas.missoes(j)
	_ok(ms.size() == 3, "3 missões")
	var antes := Festas.fichas(j)
	for m in ms:
		var chave := String(Festas.info_missao(String(m.id)).chave)
		j.diario[chave] = int(j.diario.get(chave, 0)) + int(m.alvo)
	var novas := Festas.verificar(j)
	_ok(novas.size() == 4 and bool(novas[-1].completo), "3 missões + prêmio das 3")
	_ok(Festas.fichas(j) == antes + 30 * 3 + 50 and Festas.estrelas(j) == 6, "Fichas e estrelas das missões")
	_ok(Festas.verificar(j).is_empty(), "missão não paga duas vezes")
	# marcos
	_ok(Festas.marcos_prontos(j) == [0], "marco das 5 estrelas pronto")
	Festas.acender(j, 4)
	_ok(String(Festas.pegar_marco(j, 1).traje) == "inverno_estrelado" and j.possui_traje("inverno_estrelado"), "10 estrelas dão o traje")
	_ok(Festas.pegar_marco(j, 1).is_empty(), "marco não paga duas vezes")
	_ok(j.vestir_traje("inverno_estrelado") == "" and ResourceLoader.exists("res://arte/mapa/%s.png" % j.sprite_mapa()), "o traje veste e tem arte")
	_ok("Festa" in _novo().comprar_traje("inverno_estrelado"), "o traje explica de onde vem")
	# loja: móvel vai para o armazém, limite e falta de Fichas
	Festas.estado(j).fichas = 1000
	for o in Festas.info().loja:
		var id := Festas.id_oferta(o)
		_ok(not Casa.movel(id).is_empty() if o.has("movel") else (Tesouros.eh(id) or id.begins_with("ovo_") or Dados.itens.has(id)), "oferta existe: " + id)
	var globo: Dictionary = (Festas.info().loja as Array).filter(func(o): return o.get("movel", "") == "inverno_globo")[0]
	_ok(Festas.comprar(j, globo) == "" and int(Casa.estado(j).inventario_moveis.get("inverno_globo", 0)) == 1, "globo no armazém")
	_ok(Festas.comprar(j, globo) == "" and Festas.comprar(j, globo) != "", "limite da loja")
	_ok(Festas.fichas(j) == 1000 - 2 * int(globo.preco), "preço cobrado")
	_ok(Casa.comprar(j, "inverno_poltrona") != "", "a loja de móveis não vende os da festa")
	Festas.estado(j).fichas = 3
	_ok("Faltam" in Festas.comprar(j, Festas.info().loja[0]), "sem Fichas não compra")
	# Guerra de Neve: paga 3 vezes por dia, com teto
	var g := Festas.fim_da_guerra(j, 200)
	_ok(int(g.fichas) == 16 and bool(g.recorde), "200 pontos = 16 Fichas")
	_ok(int(Festas.fim_da_guerra(j, 9999).fichas) == 40, "teto por partida")
	Festas.fim_da_guerra(j, 100)
	_ok(int(Festas.fim_da_guerra(j, 100).fichas) == 0, "a quarta do dia não paga")
	# fim da festa: as Fichas viram Aço Negro, uma vez só; no ano seguinte começa do zero
	Festas.estado(j).fichas = 50
	_ok(Festas.encerrar(j) == 0, "não encerra no meio")
	var aco := j.inventario.aco_negro
	Festas.t_teste = _t(2027, 1, 7)
	_ok(Festas.encerrar(j) == 2000 and j.inventario.aco_negro == aco + 2000 and Festas.encerrar(j) == 0, "Fichas viram Aço uma vez")
	_ok(Festas.missoes(j).is_empty() and Festas.pendencias(j) == 0 and Festas.encontro(rng) == "" and Festas.comprar(j, globo) != "", "fora de época nada acontece")
	Festas.t_teste = _t(2027, 12, 16)
	_ok(Festas.estrelas(j) == 0 and Festas.presente_disponivel(j), "a festa do ano que vem começa do zero")


func _especies() -> void:
	Festas.t_teste = _t(2026, 12, 22)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var cont := {}
	var n := 0
	for i in 4000:
		var id := Festas.encontro(rng)
		if id != "":
			n += 1
			cont[id] = int(cont.get(id, 0)) + 1
	_ok(n > 520 and n < 760 and cont.size() == Festas.info().criaturas.especies.size(), "chance de criatura da festa (%d em 4000)" % n)
	for id in cont:
		var e: Dictionary = Dados.especies[id]
		_ok(ResourceLoader.exists("res://arte/criaturas/%s.png" % id) and ResourceLoader.exists("res://audio/vozes/%s.wav" % id), "arte e voz de " + id)
		_ok(not e.has("arte_pendente"), id + " tem arte aprovada")
	# desenho sem aprovação do dono não sai em lugar nenhum: nem na natureza, nem em ovo, nem na festa
	for id in Dados.especies:
		if Dados.especies[id].has("arte_pendente"):
			_ok(Dados.especies[id].get("na_natureza", true) == false and not cont.has(id), id + " fora dos encontros")
			for r in Ovos.ORDEM + ["inverno"]:
				for q in ["comum", "incomum", "rara", "epica", "lendaria"]:
					_ok(not id in Ovos.especies_do_ovo(r, q), "%s fora do ovo %s" % [id, r])
	# o Ovo do Inverno só choca criaturas de neve
	var saiu := {}
	for i in 60:
		var j := _novo()
		var r := Ovos.chocar(j, "inverno", rng)
		saiu[String(r.mistico.especie_id)] = true
	_ok(saiu.size() >= 5 and saiu.keys().all(func(x): return "neve" in Dados.especies[x].elementos), "Ovo do Inverno: %s" % [saiu.keys()])
	_ok(Dados.total_bestiario([]) == Dados.especies.size() - 3 and Dados.total_bestiario(["pinguisino"]) == Dados.especies.size() - 2, "criatura da festa não trava os 100%")


func _mapas() -> void:
	Festas.t_teste = _t(2026, 12, 22)
	var rng := RandomNumberGenerator.new()
	for id in Festas.info().praca:
		var m := Mapa.carregar(id)
		var ini := m.chegada
		if ini == Vector2i(-1, -1):
			ini = m.encontrar("S")[0]
		var antes := Festas._alcance(m, ini)
		var j := _novo()
		Festas.aplicar(j, m)
		var depois := Festas._alcance(m, ini)
		_ok(antes.size() - depois.size() == m.extras.size(), "%s: a árvore e os montes não fecham nenhum caminho (%d de %d)" % [id, antes.size() - depois.size(), m.extras.size()])
		var mt := m.extras.keys().filter(func(c): return m.extras[c] == "monte")
		_ok(mt.size() == 5, "%s: 5 montes (%d)" % [id, mt.size()])
		if mt.is_empty():
			continue
		Festas.cavar(j, id, mt[0], rng)
		_ok(Festas.cavar(j, id, mt[0], rng).is_empty(), id + ": monte cavado não paga de novo")
		var m2 := Mapa.carregar(id)
		Festas.aplicar(j, m2)
		_ok(not m2.extras.has(mt[0]) and m2.extras.has(mt[1]), id + ": o monte cavado some e os outros ficam")


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	if com_janela:
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _telas() -> void:
	Festas.t_teste = _t(2026, 12, 31, 20)
	var j := _novo(20)
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	j.diario["batalhas"] = 5
	j.salvar()
	root.size = Vector2i(1280, 720)
	var w = load("res://scenes/mundo.tscn").instantiate()
	w.jogador = j
	w.entrada_real = false
	w._vaga_apresentada = true
	root.add_child(w)
	w._ate_conquistas = 99999
	await process_frame
	await process_frame
	_ok(w.festa_ui.nevando and w.festa_ui.botao.visible and w.festa_ui.selo.visible, "neve e botão com aviso")
	# a neve entra na arte da escola e das casas de cada reino (textura composta, do mesmo tamanho)
	for id in Festas.info().praca:
		w._entrar_mapa(id, Vector2i(-1, -1), true)
		if id == "reino_neve":
			_ok(w.festa_ui.chao_neve == null, "o Reino da Neve já é branco")
			continue
		var com := 0
		for o in w._objetos:
			if o.tex is ImageTexture:
				com += 1
		_ok(w.festa_ui.chao_neve != null and com > 20, "%s com neve no chão e em %d objetos" % [id, com])
		var esc: String = w.mapa.predios.get("E", "")
		if ResourceLoader.exists("res://arte/mapa/neve/%s_hd.png" % esc):
			_ok(w._textura(esc + "_hd").get_size() == (load("res://arte/mapa/%s_hd.png" % esc) as Texture2D).get_size(), id + ": a escola com neve tem o mesmo tamanho")
	for id in ["reino_inicial", "reino_fogo", "reino_floresta"]:
		Festas.estado(j).estrelas = {"reino_inicial": 26, "reino_fogo": 40, "reino_floresta": 8}[id]
		var m := Mapa.carregar(id)
		Festas.aplicar(j, m)
		var onde := Vector2i(m.festa_area.position.x + m.festa_area.size.x / 2, m.festa_area.end.y + 1)
		while not m.passavel(onde):  # no Reino de Ozne a fonte fica logo embaixo
			onde.y += 1
		w._entrar_mapa(id, onde)
		w.direcao = Vector2i.UP
		w.veu.color.a = 0.0
		_ok(w.festa_ui.perto(), id + ": o mago está perto da árvore")
		w.festa_ui._t_confere = 0.0
		w.festa_ui.processar(0.1)
		_ok(Som.tocando == "festa_inverno", id + ": a música da festa toca perto da árvore")
		var volta: Vector2i = w.pos
		w.pos = Vector2i(2, 2)
		w.festa_ui._t_confere = 0.0
		w.festa_ui.processar(0.1)
		_ok(Som.tocando.begins_with("reino_"), id + ": longe da árvore volta a música do reino")
		w.pos = volta
		w._fila_recompensa = 0.0
		for i in 150 if com_janela else 3:
			await process_frame
		await _foto("festa_" + id)
	_ok(w._texto_dica(w.pos + Vector2i.UP * 1).contains("[E]") or w._texto_dica(w.mapa.festa_area.position).contains("presente"), "a árvore convida a abrir o presente")
	# monte de neve no mundo
	var monte: Vector2i = w.mapa.extras.keys().filter(func(c): return w.mapa.extras[c] == "monte")[0]
	_ok(w._texto_dica(monte).contains("Cavar") and not w.mapa.passavel(monte), "dica do monte")
	# o "Ir" da missão faz o mago andar até lá
	w.festa_ui.ir_para_missao("montes")
	_ok(not w.caminho.is_empty() and w.mapa.extras.get(w._alvo_interacao, "") == "monte", "missão dos montes leva ao monte")
	w.festa_ui.ir_para_missao("guerra")
	_ok(w.mapa.extras.get(w._alvo_interacao, "") == "teo", "missão da guerra leva ao Téo")
	w.festa_ui.ir_para_missao("vitorias")
	_ok(not w.caminho.is_empty() and w.mapa.tile(w.caminho[-1]) == "\"", "missão de batalha leva à grama alta")
	w.caminho.clear()
	w._alvo_interacao = Vector2i(-1, -1)
	# tela da festa
	Festas.estado(j).estrelas = 11
	Festas.estado(j).fichas = 420
	w.festa_ui.abrir()
	await process_frame
	var tela: TelaFesta = w.camada_modal.get_children().filter(func(c): return c is TelaFesta)[0]
	_ok(tela.btn_presente != null and tela.btn_marcos.size() == 2, "presente e 2 marcos esperando")
	await _foto("festa_tela")
	tela.btn_presente.pressed.emit()
	await process_frame
	_ok(is_instance_valid(tela.abertura) and not Festas.presente_disponivel(j), "abrir o presente mostra o que veio")
	await _foto("festa_presente")
	tela.abertura.terminou.emit()
	await process_frame
	tela.aba = "loja"
	tela._montar()
	await _foto("festa_loja")
	w._fechar_modal(tela)
	await process_frame
	# Guerra de Neve: um jogador perfeito e um que só atira na lanterna
	w.festa_ui.abrir_guerra()
	await process_frame
	var gn: TelaGuerraNeve = w.camada_modal.get_children().filter(func(c): return c is TelaGuerraNeve)[0]
	gn.set_process(false)
	gn.rng.seed = 21
	await _foto("festa_guerra_inicio")
	gn.comecar()
	var foto := false
	while gn.fase == "jogando":
		gn.avancar(0.05)
		if not foto and gn.tempo < 24.0 and gn.alvos.size() >= 3:
			foto = true
			gn._palco.queue_redraw()
			await _foto("festa_guerra")
		for a in gn.alvos:
			if a.tipo != "lanterna" and a.morto < 0.0 and a.t > 0.3 and a.t < 0.36:
				gn.atirar(gn.retangulo(a).get_center() - Vector2(0, 40))
	_ok(gn.pontos >= 250 and int(gn.resultado.fichas) > 25, "um bom jogador passa de 250 pontos (%d)" % gn.pontos)
	await _foto("festa_guerra_fim")
	var perfeito := gn.pontos
	gn.comecar()
	while gn.fase == "jogando":
		gn.avancar(0.05)
	_ok(gn.pontos == 0 and int(gn.resultado.fichas) == 0 and perfeito > 0, "quem não atira não ganha Fichas")
	w._fechar_modal(gn)
	await process_frame
	# nenhum monte cai em cima de uma torre de ginásio, em nenhum dia da festa
	for el in ["inicial"] + Ginasios.ordens():
		var mt := Mapa.carregar("reino_" + el)
		Festas.t_teste = _t(2026, 12, 25)
		Festas.aplicar(w.jogador, mt)
		_ok(not mt.extras.keys().any(func(c): return Ginasios.ocupa(mt.id, c)), "a árvore da festa não cai em cima de uma torre em " + mt.id)
		for d in 13:
			Festas.t_teste = _t(2026, 12, 25) + d * 86400
			for c in Festas.montes(w.jogador, mt):
				_ok(not Ginasios.ocupa(mt.id, c), "monte longe das torres em " + mt.id)
	# depois da festa: nada de neve
	Festas.t_teste = _t(2027, 1, 8)
	w._entrar_mapa("reino_fogo", w.pos)
	_ok(not w.festa_ui.nevando and not w.festa_ui.botao.visible and not w.mapa.extras.values().any(func(e): return String(e) in ["arvore", "guardia", "teo", "monte"]) and w.festa_ui.textura("casa_vermelha") == null, "depois do dia 6 o mundo volta ao normal")
	w.queue_free()
	await process_frame


# ================================================================ Festa das Pipas (março): mesmo motor, outra cara

func _pipas() -> void:
	for caso in [[3, 7, ""], [3, 8, "pipas"], [3, 21, "pipas"], [3, 22, ""]]:
		_ok(Festas.ativa(_t(2027, caso[0], caso[1])) == caso[2], "data das pipas %s" % [caso])
	_ok(Festas.dias_restantes(_t(2027, 3, 8)) == 14, "14 dias")
	# as duas festas têm os mesmos textos, e cada arquivo citado existe
	var a: Dictionary = Festas.cfg().inverno.tema
	var b: Dictionary = Festas.cfg().pipas.tema
	for parte in ["textos", "cores", "falas"]:
		_ok(a[parte].keys() == b[parte].keys(), "as festas têm os mesmos campos em " + parte)
	for f in ["inverno", "pipas"]:
		var t: Dictionary = Festas.cfg()[f].tema
		_ok(ResourceLoader.exists("res://arte/mapa/%s/%s.png" % [t.pasta, t.centro]) and ResourceLoader.exists("res://arte/mapa/%s.png" % t.monte) and Som.existente(t.musica) == t.musica
			and ResourceLoader.exists("res://arte/itens/%s.png" % t.icone), f + ": arte, ícone e música existem")
		var pts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % t.pontos)).pontos
		_ok(pts.size() == int(Festas.cfg()[f].marcos[-1].estrelas), "%s: um ponto por estrela (%d)" % [f, pts.size()])
		for quem in ["guardia", "ajudante"]:
			_ok(ResourceLoader.exists("res://arte/mapa/%s.png" % Festas.cfg()[f][quem].sprite), "%s: %s tem boneco" % [f, quem])
		for m in Festas.cfg()[f].missoes.lista:
			_ok(ResourceLoader.exists("res://arte/itens/%s.png" % m.icone), "%s: ícone de %s" % [f, m.id])
	Festas.t_teste = _t(2027, 3, 14, 10)
	var j := _novo(20)
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	j.diario["batalhas"] = 5
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for p in Festas.info().criaturas.especies:
		var e: Dictionary = Dados.especies[String(p[0])]
		_ok(ResourceLoader.exists("res://arte/criaturas/%s.png" % p[0]) and not e.has("arte_pendente") and not e.get("so_saga", false), "%s é criatura que já está no jogo" % p[0])
	for o in Festas.info().loja:
		var id := Festas.id_oferta(o)
		_ok(not Casa.movel(id).is_empty() if o.has("movel") else (Tesouros.eh(id) or id.begins_with("ovo_") or Dados.itens.has(id)), "oferta existe: " + id)
	for pr in Festas.info().presentes:
		for it in pr:
			_ok(String(it[0]) == Festas.FICHA or Tesouros.eh(String(it[0])) or String(it[0]).begins_with("ovo_") or Dados.itens.has(String(it[0])), "presente existe: %s" % it[0])
	_ok("Pipas" in Casa.comprar(j, "pipas_vaso"), "o móvel explica que vem da Festa das Pipas")
	_ok("Inverno" in Casa.comprar(j, "inverno_globo"), "e o do inverno, da festa dele")
	_ok(Festas.boneco("Ana Brisa") == "morador_vento_2" and Festas.boneco("Nívea") == "", "o rosto na conversa é o de quem recebe esta festa")
	var baloes := {}
	var mz := Mapa.carregar("reino_inicial")
	for i in 300:
		baloes[Falas.balao(j, mz, "morador", rng)] = true
	_ok(not baloes.has("Neve! Neve!") and baloes.has("Que vento bom!"), "ninguém fala de neve em março")
	Festas.acender(j, 8)
	_ok(String(Festas.pegar_marco(j, 1).traje) == "ventania" and j.vestir_traje("ventania") == "" and ResourceLoader.exists("res://arte/mapa/%s.png" % j.sprite_mapa()), "8 pipas dão o traje Ventania")
	for id in Festas.info().praca:
		var m := Mapa.carregar(id)
		var ini := m.chegada if m.chegada != Vector2i(-1, -1) else m.encontrar("S")[0]
		var antes := Festas._alcance(m, ini)
		Festas.aplicar(j, m)
		_ok(antes.size() - Festas._alcance(m, ini).size() == m.extras.size(), id + ": o mastro e os canteiros não fecham caminho")
		_ok(ResourceLoader.exists("res://arte/mapa/florada/chao_%s.png" % id), id + ": tem chão florido")
	j.salvar()
	var w = load("res://scenes/mundo.tscn").instantiate()
	w.jogador = j
	w.entrada_real = false
	w._vaga_apresentada = true
	root.add_child(w)
	w._ate_conquistas = 99999
	await process_frame
	await process_frame
	_ok(w.festa_ui.enfeitado and not w.festa_ui.nevando and w.festa_ui.botao.visible, "flores, sem neve")
	for id in ["reino_inicial", "reino_vento", "reino_neve", "reino_fogo"]:
		Festas.estado(j).estrelas = {"reino_inicial": 14, "reino_vento": 25, "reino_neve": 6, "reino_fogo": 20}[id]
		var m := Mapa.carregar(id)
		Festas.aplicar(j, m)
		var onde := Vector2i(m.festa_area.position.x + m.festa_area.size.x / 2, m.festa_area.end.y + 1)
		while not m.passavel(onde):
			onde.y += 1
		w._entrar_mapa(id, onde)
		w.direcao = Vector2i.UP
		w.veu.color.a = 0.0
		var com := 0
		for o in w._objetos:
			if o.tex is ImageTexture:
				com += 1
		_ok(com > 12, "%s: flores e bandeirinhas em %d objetos" % [id, com])
		w.festa_ui._t_confere = 0.0
		w.festa_ui.processar(0.1)
		_ok(Som.tocando == "festa_pipas", id + ": a música das pipas toca perto do mastro")
		w._fila_recompensa = 0.0
		for i in 120 if com_janela else 3:
			await process_frame
		await _foto("pipas_" + id)
	var cant: Vector2i = w.mapa.extras.keys().filter(func(c): return w.mapa.extras[c] == "monte")[0]
	_ok(w._texto_dica(cant).contains("Colher"), "dica do canteiro")
	Festas.estado(j).estrelas = 14
	Festas.estado(j).fichas = 420
	w.festa_ui.abrir()
	await process_frame
	var tela: TelaFesta = w.camada_modal.get_children().filter(func(c): return c is TelaFesta)[0]
	for i in 20:
		await process_frame
	await _foto("pipas_tela")
	tela.aba = "loja"
	tela._montar()
	await _foto("pipas_loja")
	w._fechar_modal(tela)
	await process_frame
	w.festa_ui.abrir_guerra()
	await process_frame
	var g: TelaPipas = w.camada_modal.get_children().filter(func(c): return c is TelaPipas)[0]
	g.set_process(false)
	g.rng.seed = 21
	await _foto("pipas_voo_inicio")
	# três jogadores: quem lê o céu inteiro, quem só vai atrás da argola da vez (com atraso de mão) e quem larga a pipa
	var medias := {}
	for quem in ["bom", "comum", "parado"]:
		var soma := 0
		for vez in 12:
			Festas.estado(j).guerra.vezes = 0
			g.rng.seed = 100 + vez
			g.comecar()
			var mao := Vector2(320, 360)
			var passo := 0
			while g.fase == "jogando":
				passo += 1
				if quem != "parado" and passo % (4 if quem == "bom" else 11) == 0:
					mao = _mirar(g, quem == "bom", rng)
				g.alvo_p = mao
				g.avancar(1.0 / 30.0)
				if vez == 0 and quem == "bom" and com_janela and passo == 390:
					g._palco.queue_redraw()
					await _foto("pipas_voo")
			soma += g.pontos
		medias[quem] = soma / 12
	print("  Voo da Pipa, média de pontos: ", medias)
	_ok(medias.bom >= 420 and medias.bom <= 900 and medias.comum >= 180 and medias.comum < medias.bom and medias.parado < 90, "a brincadeira paga quem joga bem: %s" % medias)
	g._palco.queue_redraw()
	await _foto("pipas_voo_fim")
	w._fechar_modal(g)
	await process_frame
	Festas.t_teste = _t(2027, 3, 22)
	w._entrar_mapa("reino_fogo", w.pos)
	_ok(not w.festa_ui.enfeitado and w.festa_ui.textura("casa_vermelha") == null, "no dia 22 o mundo volta ao normal")
	# o jogo ficou aberto até dezembro: o botão e a arte passam a ser os do inverno
	Festas.t_teste = _t(2027, 12, 20)
	w._entrar_mapa("reino_fogo", w.pos)
	_ok(w.festa_ui.nevando and w.festa_ui._da_cara == "inverno", "troca de festa com o jogo aberto")
	w.queue_free()
	await process_frame


func _mirar(g: TelaPipas, bom: bool, rng: RandomNumberGenerator) -> Vector2:
	var prox := {}
	for o in g.coisas:
		if o.tipo != "nuvem" and not o.pega and o.p.x > g.pipa_p.x - 10.0 and (prox.is_empty() or o.p.x < prox.p.x):
			prox = o
	var y: float = prox.p.y if not prox.is_empty() else 360.0
	if not bom:
		y += rng.randf_range(-46.0, 46.0)
	for o in g.coisas:
		if o.tipo == "nuvem" and not o.pega and absf(o.p.x - g.pipa_p.x) < (170.0 if bom else 90.0) and absf(o.p.y - y) < 90.0:
			y = o.p.y + (100.0 if y > o.p.y else -100.0)
	return Vector2(320, y)
