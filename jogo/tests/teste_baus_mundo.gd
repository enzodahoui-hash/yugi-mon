extends SceneTree
## Baús pelo mundo: onde ficam nos 9 mapas, quem barra, o assombrado, o deck que puxa, os marcos do dia, o Mapa do
## Tesouro, quanto rende um dia inteiro e as telas.

const SEG := 1797811200  # uma segunda-feira
var falhas := 0
var rng := RandomNumberGenerator.new()
var mundo: Control


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_baus_mundo.json"
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 7
	Eventos.desligado = false
	Eventos.t_teste = SEG + 3600
	if DisplayServer.get_name() == "headless":  # as regras rodam sem janela; com janela, só o mundo e as telas
		_mapas()
		_abrir()
		_decks()
		_tesouro()
		_dia()
	else:
		await _tela()
	print("BAUS MUNDO OK" if falhas == 0 else "BAUS MUNDO %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _mago(n := 30) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = n
	return j


func _ids() -> Array:
	return ["reino_inicial", "ermo_umbra"] + Dados.reinos.reinos.keys().map(func(x): return "reino_" + String(x)).filter(func(x): return x != "reino_inicial")


func _espiritos() -> Array:
	return Dados.espiritos.espiritos.map(func(e): return String(e.id))


func _mapas() -> void:
	for id in _ids():
		var mapa := Mapa.carregar(id)
		for dia in 4:
			var j := _mago()
			Eventos.t_teste = SEG + 3600 + dia * 86400
			var l := BausMundo.espalhar(j, mapa)
			var cels: Array = l.map(func(b): return BausMundo.celula(b))
			_ok(cels.all(func(c): return c.x >= 0 and not mapa.caminho(mapa.chegada, c).is_empty()), "%s: dá para chegar a pé em todos" % id)
			var perto := 999.0
			for a in cels.size():
				for b in a:
					perto = minf(perto, Vector2(cels[a]).distance_to(Vector2(cels[b])))
			_ok(perto >= 7.0, "%s: espalhados (%.0f casas)" % [id, perto])
			_ok(BausMundo.espalhar(j, mapa).map(func(b): return BausMundo.celula(b)) == cels, "%s: entrar de novo não muda o lugar" % id)
			var fant: Dictionary = l.filter(func(b): return b.tipo == "assombrado")[0]
			for k in 3:
				var antes := BausMundo.celula(fant)
				var rota := BausMundo.fugir(fant, mapa, antes + Vector2i(0, 1), rng)
				_ok(not rota.is_empty() and BausMundo.celula(fant) != antes and not mapa.caminho(antes, BausMundo.celula(fant)).is_empty(), "%s: ele foge para onde dá para ir (%d)" % [id, k])
			_ok(BausMundo.fugir(fant, mapa, BausMundo.celula(fant), rng).is_empty(), "%s: depois de 3 ele cansa" % id)
	Eventos.t_teste = SEG + 3600


func _abrir() -> void:
	var j := _mago(9)
	_ok(not BausMundo.liberado(_mago(7)) and BausMundo.liberado(j), "abre no nível 8")
	_ok(BausMundo.espalhar(j, Mapa.carregar("reino_fogo")).all(func(b): return b.tipo != "guardado"), "antes do 15 não tem Alfa no caminho")
	j = _mago(30)
	var l := BausMundo.espalhar(j, Mapa.carregar("reino_fogo"))
	var g: int = l.find(l.filter(func(b): return b.tipo == "guardado")[0])
	_ok(BausMundo.abrir(j, "reino_fogo", g, -1, rng).is_empty(), "o guardado não abre com o Alfa de pé")
	l[g].caiu = true
	var r := BausMundo.abrir(j, "reino_fogo", g, -1, rng)
	_ok(r.itens.any(func(x): return String(x[0]).begins_with("armadura_") and String(x[0]).ends_with("_fogo")) and r.puxados.is_empty(), "o guardado dá armadura do reino")
	_ok(BausMundo.abrir(j, "reino_fogo", g, -1, rng).is_empty() and BausMundo.fechados(j, "reino_fogo") == 4, "cada baú abre uma vez")
	for i in 5:
		BausMundo.abrir(j, "reino_fogo", i, -1, rng)
	_ok(int(BausMundo.estado(j).abertos) == 5 and int(BausMundo.estado(j).marcos) == 1 and int(BausMundo.proximo_marco(j)[0]) == 10, "5 baús dão o primeiro marco")
	j.salvar()
	var k: Jogador = Jogador.carregar()
	_ok(BausMundo.fechados(k, "reino_fogo") == 0 and BausMundo.total(k) == 5, "o save guarda o que abriu")
	Eventos.t_teste += 86400
	_ok(BausMundo.fechados(k, "reino_fogo") == 5 and int(BausMundo.estado(k).marcos) == 0, "amanhã tem de novo")
	Eventos.t_teste = SEG + 3600


func _decks() -> void:
	var j := _mago(30)
	_ok(BausMundo.chamas(j, 0) == 0, "deck vazio não puxa")
	var por_grau := {}
	for id in _espiritos():
		var g := String(Espiritos.dados(id).raridade)
		(por_grau.get_or_add(g, []) as Array).append(id)
	var ver := func(g: String, n: int, est: int) -> int:
		j.espiritos = {}
		for id in por_grau[g].slice(0, n):
			Espiritos.ganhar(j, id)
			for s in est - 1:
				j.espiritos[id].estrelas = est
		Espiritos.decks(j).lista[1] = por_grau[g].slice(0, n)
		return BausMundo.chamas(j, 1)
	_ok(ver.call("incomum", 1, 1) == 1 and ver.call("raro", 4, 1) == 2 and ver.call("epico", 4, 1) == 3, "mais raro, mais chamas")
	BausMundo.espalhar(j, Mapa.carregar("reino_agua"))
	for x in _ids().slice(2, 6):
		BausMundo.espalhar(j, Mapa.carregar(x))
	var l: Array = []
	for m in BausMundo.estado(j).mapas:
		for i in 3:
			l.append([m, i])
	var puxou := 0
	for x in l.slice(0, 6):
		puxou += int(not BausMundo.abrir(j, x[0], x[1], 1, rng).puxados.is_empty())
	_ok(puxou == 4 and BausMundo.puxadas(j, 1) == 0, "cada deck puxa 4 vezes por dia (%d)" % puxou)


func _tesouro() -> void:
	var j := _mago(30)
	var e := BausMundo.estado(j)
	e.pedacos = 3
	_ok(not BausMundo.juntar_mapa(j, ["reino_fogo"], rng), "3 pedaços não bastam")
	e.pedacos = 5
	_ok(BausMundo.juntar_mapa(j, ["casa_1", "reino_fogo"], rng) and String(e.mapa.mapa) == "reino_fogo" and int(e.pedacos) == 1, "4 pedaços viram um mapa de um reino aberto")
	var mapa := Mapa.carregar("reino_fogo")
	_ok(not mapa.caminho(mapa.chegada, BausMundo.celula(e.mapa)).is_empty(), "dá para chegar no X")
	var antes := j.inventario.quantidade("selo_diamante")
	var r := BausMundo.cavar(j, rng)
	_ok(r.size() == 5 and j.inventario.quantidade("selo_diamante") == antes + 1 and not BausMundo.tem_mapa(j), "o tesouro paga e o mapa some")
	_ok(BausMundo.cavar(j, rng).is_empty(), "só cava uma vez")


## Quanto rende abrir 10 e 45 baús num dia, em média. Aço tem de ser pouco perto da mina (~20 mil por hora).
func _dia() -> void:
	for quantos in [10, 40]:
		var soma := {}
		var pedacos := 0.0
		for d in 30:
			var j := _mago(30)
			Eventos.t_teste = SEG + 3600 + d * 86400
			for id in _ids():
				BausMundo.espalhar(j, Mapa.carregar(id)) if d == 0 else BausMundo.estado(j).mapas.set(id, (BausMundo.cfg().por_mapa as Array).map(func(tp): return {"tipo": tp, "x": 5, "y": 5, "aberto": false, "sp": "", "caiu": false, "fugas": 0}))
			var n := 0
			for id in BausMundo.estado(j).mapas:
				for i in 5:
					if n < quantos:
						var r := BausMundo.abrir(j, id, i, -1, rng)
						if r.is_empty():
							continue
						n += 1
						for x in r.itens + r.marco:
							var k: String = "armadura" if String(x[0]).begins_with("armadura_") else String(x[0])
							soma[k] = float(soma.get(k, 0.0)) + float(x[1]) / 30.0
						pedacos += float(r.pedaco) / 30.0
		var txt: Array = soma.keys().map(func(k): return "%s %.1f" % [k, soma[k]])
		print("%d baús por dia: %.1f pedaços · %s" % [quantos, pedacos, ", ".join(txt)])
		_ok(float(soma.aco) < 14000.0, "pouco Aço (%.0f)" % float(soma.aco))
	Eventos.t_teste = SEG + 3600


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _ir(c: Vector2i) -> void:
	mundo.pos = c
	mundo.pos_vis = Vector2(c)
	mundo.caminho = [] as Array[Vector2i]
	mundo._revelar()


func _tela() -> void:
	Engine.time_scale = 6.0
	mundo = load("res://scenes/mundo.tscn").instantiate()
	var j := _mago(30)
	for x in ["intro_feita", "tutorial_visto", "batalha_guiada_feita"]:
		j.mundo[x] = true
	j.mundo["mapa"] = "reino_agua"
	j.diario.batalhas = 20
	j.estabulo.clear()
	j.time_ids.clear()
	for sp in ["botinho", "granitor", "ramagal"]:
		var x := Mistico.criar(sp, 38, rng)
		j.estabulo.append(x)
		j.time_ids.append(x.uid)
	var i := 0
	for id in _espiritos():
		if i % 3 == 0:
			Espiritos.ganhar(j, id)
		i += 1
	for d in [0, 1, 2]:
		BausMundo.montar(j, d)
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await _esperar(30)
	for k in 80:
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		await _esperar(6)
	_ok(bool(BausMundo.estado(j).dito), "o aviso de que eles existem aparece uma vez")
	var l := BausMundo.do_mapa(j, "reino_agua")
	_ok(l.size() == 5, "5 baús no reino")
	for k in 300:
		if mundo._letreiros.is_empty() and not mundo._letreiro_na_tela(): break
		await process_frame
	for tp in ["simples", "guardado"]:
		var b: Dictionary = l.filter(func(x): return x.tipo == tp)[0]
		_ir(BausMundo.celula(b) + Vector2i(-2, 1))
		await _esperar(20)
		await _print("baus_mapa_" + tp)
	var g: Dictionary = l.filter(func(x): return x.tipo == "guardado")[0]
	_ok(mundo._texto_dica(BausMundo.celula(g)).begins_with("[E] Enfrentar o Alfa que guarda"), "a dica diz quem guarda")
	var f: Dictionary = l.filter(func(x): return x.tipo == "assombrado")[0]
	for k in 3:
		_ir(BausMundo.celula(f) + Vector2i(1, 1))
		mundo.baus_ui._t = 9.0
		mundo.baus_ui.processar(0.01)
		_ok(int(f.fugas) == k + 1, "ele foge quando o mago chega perto (%d)" % int(f.fugas))
		for q in 12:
			mundo.baus_ui.processar(0.05)
		if k == 0:
			await _print("baus_mapa_fuga")
		await _esperar(12)
		mundo.baus_ui._fuga = {}
	_ir(BausMundo.celula(f) + Vector2i(-1, 0))
	mundo.interagir(BausMundo.celula(f))
	await _esperar(20)
	await _print("baus_escolha")
	var tb: TelaBau = mundo.baus_ui.tela
	_ok(is_instance_valid(tb) and tb.escolhas.size() == 4, "abre a escolha dos decks")
	tb.escolhas[1].pressed.emit()
	await _esperar(130)
	_ok(not tb.resultado.puxados.is_empty(), "o deck escolhido puxa prêmio")
	await _print("baus_premio")
	tb.btn.pressed.emit()
	await _esperar(10)
	_ok(not mundo.mapa.extras.has(BausMundo.celula(f)) and not mundo.bloqueado, "o baú aberto sai do mapa")
	mundo.baus_ui.abrir()
	await _esperar(20)
	await _print("baus_painel")
	mundo._fechar_modal(mundo.baus_ui.painel)
	BausMundo.estado(j).pedacos = 4
	var e := BausMundo.estado(j)
	for k in 30:
		e.pedacos = 4
		e.mapa = {}
		BausMundo.juntar_mapa(j, ["reino_agua"], rng)
	mundo.baus_ui._por_no_mapa()
	await _esperar(5)
	mundo.baus_ui.abrir()
	await _esperar(20)
	await _print("baus_mapa_tesouro")
	mundo._fechar_modal(mundo.baus_ui.painel)
	var c := BausMundo.celula(e.mapa)
	_ir(c + Vector2i(-1, 0))
	await _esperar(20)
	await _print("baus_x")
	mundo.interagir(c)
	await _esperar(130)
	await _print("baus_tesouro")
	_ok(not BausMundo.tem_mapa(j), "cavou")
	mundo.baus_ui.tela.fechar_aba()
	await _esperar(5)
	_ok(not mundo.bloqueado, "Esc fecha e solta o mago")
	# virou o dia com o mago parado no mapa: os baús novos aparecem sem erro
	Eventos.t_teste += 86400
	await _esperar(10)
	var novos := BausMundo.do_mapa(j, mundo.mapa.id)
	_ok(novos.size() == BausMundo.cfg().por_mapa.size() and novos.all(func(b): return not b.aberto), "meia-noite traz os baús do dia novo")
