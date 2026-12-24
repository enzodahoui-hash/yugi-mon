extends SceneTree
## Maestria por espécie (V3): graus pelas capturas, o feito do 5º, avisos sem repetir, nada de poder, save e a tela.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _novo() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = 24
	return j


func _capturar(j: Jogador, id: String, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in n:
		var m := Mistico.criar(id, 8, rng)
		m.iv = {"hp": 5, "atk": 5, "def": 5}
		m.recalcular(false)
		j.adicionar_mistico(m)


func _avisos(j: Jogador) -> Array:
	return j.avisos.filter(func(a): return a is Dictionary and a.has("recompensa") and String(a.recompensa[1]).begins_with("Maestria"))


func _initialize() -> void:
	Dados.garantir()
	await process_frame
	_regras()
	await _tela()
	print("teste_maestria: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _regras() -> void:
	for id in Dados.especies:
		if Progressao.especie_base(id) == id:
			var d: Array = Maestria.cfg().diario.get(id, [])
			_ok(d.size() == 3 and d.all(func(t): return String(t).length() in range(20, 125)), "diário de %s" % id)
	var j := _novo()
	_ok(Maestria.grau(j, "tatuzim") == 0, "começa sem grau")
	_capturar(j, "tatuzim", 1)
	_ok(Maestria.grau(j, "tatuzim") == 1 and _avisos(j).is_empty(), "1ª captura: grau 1, sem aviso")
	_capturar(j, "tatubrasa", 9)  # a forma evoluída conta na mesma linha
	_ok(Maestria.grau(j, "tatuzim") == 2 and _avisos(j).size() == 1, "10: grau 2, um aviso")
	_ok(Maestria.paginas(j, "tatuzim").map(func(p): return p.aberta) == [true, false, false], "uma página aberta")
	_capturar(j, "tatuzim", 140)
	_ok(Maestria.grau(j, "tatuzim") == 4 and _avisos(j).size() == 3, "150 capturas sem o feito: grau 4")
	j.estabulo[-1].estatisticas.vitorias = 50
	_ok(Maestria.conferir(j, "tatuzim") == 5 and Maestria.falta(j, "tatuzim") == "Maestria completa.", "com 50 vitórias, grau 5")
	j.estabulo.clear()
	_ok(Maestria.grau(j, "tatuzim") == 5, "soltar criaturas não tira o grau")
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Maestria.grau(j2, "tatuzim") == 5, "salva e carrega")
	# save de antes da Maestria: grau contado na hora, sem aviso atrasado
	var v := _novo()
	v.diario.especies_capturadas["corujito"] = 40
	_capturar(v, "corujito", 1)
	_ok(Maestria.grau(v, "corujito") == 3 and _avisos(v).is_empty(), "save antigo já entra no grau 3, sem aviso atrasado")
	v.diario.especies_capturadas["jaguaraz"] = 7
	_ok(Maestria.grau(v, "jaguaraz") == 4, "lendária pede menos capturas")
	# nada de poder
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var a := Mistico.criar("tatuzim", 20, rng)
	var pm := a.pm()
	v.diario["maestria"] = {"tatuzim": 5}
	a.recalcular(false)
	_ok(a.pm() == pm, "não muda o PM")


func _tela() -> void:
	var j := _novo()
	for par in [["tatuzim", 34], ["corujito", 12], ["brasalim", 80], ["botinho", 1], ["colibrisa", 3], ["jaguaraz", 4]]:
		j.diario.especies_capturadas[par[0]] = par[1]
		j.diario.especies_vistas[par[0]] = 1
	j.diario.especies_capturadas["rubrinho"] = 200
	j.diario["maestria"] = {"rubrinho": 5}
	var tela := TelaBestiario.new()
	tela.jogador = j
	tela.size = Vector2(1280, 720)
	root.add_child(tela)
	await process_frame
	tela.mostrar("tatuzim")
	await _foto("maestria_ficha")
	tela.aba_ficha = "diario"
	for id in ["tatuzim", "rubrinho"]:
		tela.mostrar(id)
		await process_frame
		await process_frame
		_ok(tela._detalhe.get_combined_minimum_size().y <= 606, "o diário de %s cabe no painel (%d)" % [id, tela._detalhe.get_combined_minimum_size().y])
		await _foto("maestria_diario_" + id)
	tela.free()


func _foto(nome: String) -> void:
	await process_frame
	await process_frame
	if not com_janela:
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
