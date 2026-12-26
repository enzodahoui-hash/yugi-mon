extends SceneTree
## Enigma de Duelo (F13): toda luta gravada ainda tem solução, o Auto perde nela, repetir as jogadas dá o mesmo resultado,
## o prêmio sai uma vez por dia e o fim do duelo compara o Auto com a mão.

var falhas := 0


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _resolver(p: Dictionary) -> BatalhaEstrategica:
	var b := EnigmaDuelo.batalha(p)
	b.comecar()
	for a in p.solucao:
		if not b.pode_agir() or not EnigmaDuelo.jogar(b, a):
			break
	return b


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_enigma.json"  # nunca toca no save real
	Dados.garantir()
	var l: Array = EnigmaDuelo.cfg().lutas
	_ok(l.size() >= 30, "um mês de lutas sem repetir (%d)" % l.size())
	var velhas := 0
	var auto := 0
	for p in l:
		var b := _resolver(p)
		if b.estado != Batalha.Estado.VITORIA:
			velhas += 1
		b = EnigmaDuelo.batalha(p)
		b.comecar()
		var k := 0
		while b.pode_agir() and k < 200:
			k += 1
			b.acao_do_plano()
		auto += 1 if b.estado == Batalha.Estado.VITORIA else 0
	_ok(velhas == 0, "%d lutas perderam a solução: rode ferramentas/gerar_enigmas_duelo.py" % velhas)
	_ok(auto == 0, "o Auto não resolve nenhuma (%d)" % auto)
	var p0: Dictionary = l[0]
	var x := _resolver(p0)
	var y := _resolver(p0)
	_ok(x.rodada == y.rodada and x.dano_total == y.dano_total, "a mesma jogada dá sempre o mesmo resultado")
	for p in l:
		var d := EnigmaDuelo.dica(p)
		_ok(d.length() > 20 and not d.contains("%s"), "toda luta tem dica (%s)" % d)
	# prêmio
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var j := Jogador.novo("Teste", "fogo", rng)
	var t := 1798300000
	var aco := j.inventario.aco_negro
	EnigmaDuelo.registrar(j, false, t)
	var r := EnigmaDuelo.registrar(j, true, t)
	_ok(int(r.tentativas) == 2 and j.inventario.aco_negro == aco + 4000 and (r.itens as Array).size() == 2, "resolver paga o prêmio do dia")
	_ok((EnigmaDuelo.registrar(j, true, t).itens as Array).is_empty(), "uma vez por dia")
	_ok((EnigmaDuelo.registrar(j, true, t + 86400).itens as Array).size() == 3 and int(j.diario.enigma_duelo.total) == 2, "de primeira vale mais")
	_ok(EnigmaDuelo.de_hoje(t) != EnigmaDuelo.de_hoje(t + 86400), "cada dia uma luta")
	# Auto contra mão
	_ok(EnigmaDuelo.comparar(j) == "", "sem duelos não há comparação")
	for k in 10:
		EnigmaDuelo.anotar(j, true, k % 2 == 0)
	_ok(EnigmaDuelo.comparar(j).contains("50%") and EnigmaDuelo.comparar(j).contains("Jogue 5"), "só no Auto, convida a jogar na mão")
	for k in 10:
		EnigmaDuelo.anotar(j, false, k < 8)
	_ok(EnigmaDuelo.comparar(j) == "No Auto você vence 50% dos duelos. Na mão, 80%.", "compara os dois")
	if DisplayServer.get_name() != "headless":
		await _prints(j)
	print("ENIGMA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _foto(nome: String) -> void:
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _prints(j: Jogador) -> void:
	j.diario.erase("enigma_duelo")
	for k in 3:
		EnigmaDuelo.registrar(j, false, Rotina.agora())
	var tela := TelaEnigmaDuelo.new()
	tela.jogador = j
	root.add_child(tela)
	await _foto("enigma_tela")
	tela.queue_free()
	# a luta na tela de verdade segue as mesmas regras do gravado
	var p: Dictionary = EnigmaDuelo.cfg().lutas[0]
	var cena := EnigmaUI.cena_de(p, j)
	root.add_child(cena)
	await create_timer(0.3).timeout
	cena._velocidade = 12.0
	cena.comecar_luta()
	for a in p.solucao:
		var ate := Time.get_ticks_msec() + 6000
		while (cena.tocando or not cena.batalha.pode_agir()) and Time.get_ticks_msec() < ate and cena.batalha.estado == Batalha.Estado.AGUARDANDO_JOGADOR:
			await process_frame
		if a == p.solucao[4]:
			await _foto("enigma_luta")
		cena._agir(func(): EnigmaDuelo.jogar(cena.batalha, a))
	_ok(cena.batalha.estado == Batalha.Estado.VITORIA, "a solução também vence na tela")
	_ok(not cena.btn_auto.visible, "sem botão Auto no enigma")
	var fim := Time.get_ticks_msec() + 15000
	while cena.tocando and Time.get_ticks_msec() < fim:
		await process_frame
	await create_timer(1.0).timeout
	await _foto("enigma_fim")
