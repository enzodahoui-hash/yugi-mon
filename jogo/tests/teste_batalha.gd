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
	# tipo Dragão (pedido do dono, 24/12)
	for e in Dados.elementos:
		var bate := 2.0 if e == "dragao" else (0.5 if e == "metal" else 1.0)
		var leva := 2.0 if e in ["neve", "dragao"] else (0.5 if e in ["fogo", "agua", "floresta", "eletrico"] else 1.0)
		_checar(Dados.multiplicador("dragao", [e]) == bate, "Dragão bate ×%.1f em %s" % [bate, e])
		_checar(Dados.multiplicador(e, ["dragao"]) == leva, "Dragão leva ×%.1f de %s" % [leva, e])
	for id in Dados.especies:
		if String(Dados.especies[id].get("classe", "")) == "dragao" or "dragao" in Dados.especies[id].elementos:
			_checar("dragao" in Dados.especies[id].elementos and Dados.aprende[id].any(func(x): return Dados.golpes[x[1]].elemento == "dragao"), "%s é Dragão e aprende golpe do tipo" % id)
	# a roda dos 7 reinos: cada um vence 2 e perde para 2 entre os 7 (Metal e Elétrico ficam fora da roda, Fase L)
	for e in Dados.ELEMENTOS_REINO:
		var vence: Array = Dados.elementos[e].forte_contra.filter(func(x): return x in Dados.ELEMENTOS_REINO)
		var perde: Array = Dados.counters_de(e).filter(func(x): return x in Dados.ELEMENTOS_REINO)
		_checar(vence.size() == 2, "%s vence 2 dos 7" % e)
		_checar(perde.size() == 2, "%s perde para 2 dos 7" % e)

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

	# selvagem amigável: nenhum golpe do inimigo tira mais de 1/3 da vida (precisa de 3 golpes)
	var ta: Array[Mistico] = [Mistico.criar(ids_g[0], 10, rg)]
	var bruto := Mistico.criar(ids_g[1], 40, rg)
	var ba := Batalha.new(ta, bruto, ["furia_arcana"], 2)
	ba.amigavel = true
	ba.comecar()
	var maior_golpe := 0
	for k in 3:
		if ba.estado != Batalha.Estado.AGUARDANDO_JOGADOR:
			break
		var antes := ta[0].hp
		ba.jogador_golpe(0)
		maior_golpe = maxi(maior_golpe, antes - ta[0].hp)
	_checar(maior_golpe <= ceili(ta[0].hp_max * Batalha.TETO_DANO_AMIGAVEL), "selvagem amigável: golpe tira no máximo 1/3 (%d de %d)" % [maior_golpe, ta[0].hp_max])

	_testar_cartas_novas()
	var basico: Array = Dados.config_cartas.deck_inicial_teste
	var forte_deck: Array = basico.duplicate()
	forte_deck.append_array(["brasa_viva", "mare_serena", "muralha_basalto", "passo_do_vento", "toque_glacial", "raiz_sedenta", "nevoa_toxica", "supremo_fogo", "supremo_neve"])
	_simular(basico, "deck básico")
	_simular(forte_deck, "deck com cartas fortes")
	_simular(basico, "golpes variados nv 20", true)
	print("TESTES: %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _checar(cond: bool, nome: String) -> void:
	if not cond:
		falhas += 1
		print("FALHOU: ", nome)

func _simular(deck_sim: Array, rotulo: String, variados := false) -> void:
	var resultados := {}
	var turnos_total := 0
	var ids: Array = Dados.especies.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var n := 300
	for i in n:
		var time: Array[Mistico] = []
		var escolhidos := ids.duplicate()
		for x in range(escolhidos.size() - 1, 0, -1):  # embaralha com o rng da simulação (resultado repetível)
			var y := rng.randi_range(0, x)
			var tmp = escolhidos[x]
			escolhidos[x] = escolhidos[y]
			escolhidos[y] = tmp
		for k in 3:
			time.append(Mistico.criar(escolhidos[k], 20 if variados else 12, rng))
			if variados:
				time[k].sortear_golpes(rng)
		var ini := Mistico.criar(ids[rng.randi_range(0, ids.size() - 1)], 20 if variados else 12, rng, null, Dados.config_cartas.selvagem.mult_hp, Dados.config_cartas.selvagem.mult_atk)
		if variados:
			ini.sortear_golpes(rng)
		var b := Batalha.new(time, ini, deck_sim, i)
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
					var melhor := -1
					for gi in a.golpes.size():
						if not b.golpe_usavel(a, a.golpes[gi], ini):
							continue
						if int(Dados.golpes[a.golpes[gi]].poder) <= 0 and melhor >= 0:
							continue  # prefere golpe de dano (só escudo vira empate infinito)
						if melhor >= 0 and int(Dados.golpes[a.golpes[melhor]].poder) <= 0 and int(Dados.golpes[a.golpes[gi]].poder) > 0:
							melhor = gi
							continue
						if melhor < 0 or Dados.multiplicador(Dados.golpes[a.golpes[gi]].elemento, ini.elementos) > Dados.multiplicador(Dados.golpes[a.golpes[melhor]].elemento, ini.elementos):
							melhor = gi
					melhor = maxi(melhor, 0)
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
	var vit := int(resultados.get("CAPTURADO", 0)) + int(resultados.get("FUGIU", 0)) + int(resultados.get("CAPTURA", 0))
	print("[%s] Resultados em %d batalhas: %s  ·  vitórias %.1f%%" % [rotulo, n, resultados, 100.0 * vit / n])
	print("Média de turnos por batalha: %.1f" % (turnos_total / float(n)))


## Regras das cartas de elemento e do golpe supremo.
func _testar_cartas_novas() -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 7
	var ids: Array = Dados.especies.keys()
	var novo := func(deck: Array) -> Batalha:
		var t: Array[Mistico] = [Mistico.criar(ids[0], 15, rg), Mistico.criar(ids[1], 15, rg)]
		var b := Batalha.new(t, Mistico.criar(ids[2], 15, rg), deck, 5)
		b.mana = 10
		b.comecar()
		b.mana = 10
		b.carta_atual = deck[0]
		return b
	# supremo: dano enorme e só 1 vez por batalha
	var b: Batalha = novo.call(["supremo_fogo", "supremo_neve"])
	var hp0 := b.inimigo.hp
	b.usar_carta()
	_checar(b.supremo_usado and b.inimigo.hp < hp0, "golpe supremo causa dano")
	b.carta_atual = "supremo_neve"
	b.carta_usada_no_turno = false
	b.mana = 10
	_checar(not b.pode_usar_carta(), "segundo supremo na mesma batalha é bloqueado")
	# congelar: o inimigo perde a próxima ação
	b = novo.call(["toque_glacial"])
	b.jogador_primeiro = true
	b.usar_carta()
	_checar(b.inimigo.buffs.has("congelado"), "Toque Glacial congela")
	var hp_j := b.mistico_ativo().hp
	b._acao_inimigo()
	_checar(b.mistico_ativo().hp == hp_j and not b.inimigo.buffs.has("congelado"), "inimigo congelado perde a ação")
	# escudo absorve dano
	b = novo.call(["muralha_basalto"])
	b.usar_carta()
	var esc: int = b.mistico_ativo().buffs.escudo.valor
	_checar(esc > 0, "Muralha cria escudo")
	b._acao_inimigo()
	_checar(not b.mistico_ativo().buffs.has("escudo") or int(b.mistico_ativo().buffs.escudo.valor) < esc, "escudo absorve dano")
	# veneno tira HP no começo do turno e reduz DEF
	b = novo.call(["nevoa_toxica"])
	var def0 := b.inimigo.def_efetiva()
	b.usar_carta()
	_checar(b.inimigo.def_efetiva() < def0, "Névoa reduz DEF")
	var hp1 := b.inimigo.hp
	b._efeitos_de_turno()
	_checar(b.inimigo.hp < hp1, "veneno tira HP por turno")
	# vento: age primeiro
	b = novo.call(["passo_do_vento"])
	b.usar_carta()
	b.novo_turno()
	_checar(b.jogador_primeiro, "Passo do Vento faz agir primeiro")
	# corrente arcana: cartas em turnos seguidos
	b = novo.call(["furia_arcana", "escudo_runas"])
	b.usar_carta()
	b.turno += 1
	b.carta_usada_no_turno = false
	b.carta_atual = "escudo_runas"
	b.usar_carta()
	_checar(b.corrente == 1, "corrente arcana sobe com cartas em turnos seguidos")
