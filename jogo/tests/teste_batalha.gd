extends SceneTree
## Teste automático das regras. Rode com:
##   godot --headless --path . --script res://tests/teste_batalha.gd

var falhas := 0


func _initialize() -> void:
	Dados.garantir()
	_checar(Dados.multiplicador("agua", ["fogo"]) == 2.0, "Água vence Fogo")
	_checar(Dados.multiplicador("fogo", ["agua"]) == 0.5, "Fogo é fraco contra Água")
	_checar(Dados.multiplicador("agua", ["fogo", "pedra"]) == 4.0, "Duplo elemento multiplica (x4)")
	_checar(Dados.multiplicador("neutro", ["fogo"]) == 1.0, "Neutro é sempre x1")
	for e in Dados.elementos:
		if e == "neutro":
			continue
		_checar(Dados.elementos[e].forte_contra.size() == 2, "%s vence 2" % e)
		_checar(Dados.counters_de(e).size() == 2, "%s perde para 2" % e)

	# batalha guiada: mesmo contra um selvagem muito forte, o jogador não perde e a captura é garantida
	var rg := RandomNumberGenerator.new()
	rg.seed = 3
	var ids_g: Array = Dados.especies.keys()
	var tg: Array[Mistico] = [Mistico.criar(ids_g[0], 3, rg)]
	var forte := Mistico.criar(ids_g[1], 30, rg)
	var bg := Batalha.new(tg, forte, ["furia_arcana"], 1)
	bg.guiada = true
	bg.comecar()
	for k in 200:
		if bg.estado != Batalha.Estado.AGUARDANDO_JOGADOR:
			break
		bg.jogador_golpe(0)
	_checar(bg.estado == Batalha.Estado.CAPTURA, "batalha guiada termina em vitória")
	_checar(tg[0].hp >= 1, "batalha guiada nunca derruba o Místico do jogador")
	_checar(bg.chance_captura("cobre") == 1.0, "captura guiada é garantida")

	var resultados := {}
	var turnos_total := 0
	var ids: Array = Dados.especies.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var n := 300
	for i in n:
		var time: Array[Mistico] = []
		var escolhidos := ids.duplicate()
		escolhidos.shuffle()
		for k in 3:
			time.append(Mistico.criar(escolhidos[k], 12, rng))
		var ini := Mistico.criar(ids[rng.randi_range(0, ids.size() - 1)], 12, rng, null, Dados.config_cartas.selvagem.mult_hp, Dados.config_cartas.selvagem.mult_atk)
		var b := Batalha.new(time, ini, Dados.config_cartas.deck_inicial_teste, i)
		b.comecar()
		var passos := 0
		while passos < 500:
			passos += 1
			match b.estado:
				Batalha.Estado.AGUARDANDO_JOGADOR:
					if b.pode_usar_carta():
						b.usar_carta()
					if b.estado != Batalha.Estado.AGUARDANDO_JOGADOR:
						continue
					# bot simples: escolhe o golpe de maior multiplicador
					var a := b.mistico_ativo()
					var melhor := 0
					for gi in a.golpes.size():
						if Dados.multiplicador(Dados.golpes[a.golpes[gi]].elemento, ini.elementos) > Dados.multiplicador(Dados.golpes[a.golpes[melhor]].elemento, ini.elementos):
							melhor = gi
					b.jogador_golpe(melhor)
				Batalha.Estado.TROCA_OBRIGATORIA:
					for t in time.size():
						if not time[t].caido():
							b.jogador_trocar(t)
							break
				Batalha.Estado.CAPTURA:
					b.tentar_captura("prata")
				_:
					break
		_checar(passos < 500, "batalha %d terminou" % i)
		var fim: String = Batalha.Estado.keys()[b.estado]
		resultados[fim] = resultados.get(fim, 0) + 1
		turnos_total += b.turno
	print("Resultados em %d batalhas: %s" % [n, resultados])
	print("Média de turnos por batalha: %.1f" % (turnos_total / float(n)))
	print("TESTES: %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _checar(cond: bool, nome: String) -> void:
	if not cond:
		falhas += 1
		print("FALHOU: ", nome)
