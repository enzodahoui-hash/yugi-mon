extends SceneTree
## O1: o motor do duelo entre jogadores. Os dois lados têm as mesmas regras, jogada errada não muda nada, e 500 lutas
## gravadas (passando por JSON) repetem com o mesmo fim. A marca geral no fim é a que o navegador também tem de dar.

var falhas := 0


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _initialize() -> void:
	Dados.garantir()
	await process_frame
	_portas()
	_iguais()
	_quinhentas()
	print("teste_duelo_pvp: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _novo(n := 1) -> DueloPvp:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return DueloPvp.criar(DueloPvp.lado_sorteado("A", 25, r), DueloPvp.lado_sorteado("B", 25, r), n)


func _portas() -> void:
	var d := _novo()
	var vez := d.vez_de()
	var outro := "b" if vez == "a" else "a"
	var m := d.marca()
	_ok(vez != "" and not d.virado, "alguém tem a vez")
	for j in [["golpe", 0, 0], ["auto"], ["convergir"], ["mover", 1, 1]]:
		_ok(not d.jogar(outro, j), "fora da vez não joga: %s" % str(j))
	for j in [[], ["golpe"], ["golpe", 99, 0], ["golpe", 0, 99], ["golpe", -1, 0], ["golpe", "x", null], ["carta", 9, 0], ["carta", 0, 7], ["mover", 5, 5], ["dupla", "nada", 0], ["dupla"], ["convergir"], ["xyz"]]:
		_ok(not d.jogar(vez, j), "jogada impossível é recusada: %s" % str(j))
	_ok(not d.jogar("c", ["auto"]) and d.marca() == m and d.jogadas.is_empty(), "e nada muda na luta")
	_ok(d.jogar(outro, ["desistir"]) and d.vencedor() == vez and d.vez_de() == "", "desistir vale fora da vez e dá a vitória ao outro")
	_ok(not d.jogar(vez, ["auto"]), "depois do fim ninguém joga")
	# virar duas vezes não muda nada
	var e := _novo(4)
	m = e.marca()
	e._virar()
	e._virar()
	_ok(e.marca() == m and not e.virado, "virar e destrocar volta ao mesmo lugar")
	# a carta de "b" usa a mão e a mana de "b"
	for n in range(2, 40):
		var c := _novo(n)
		if c.vez_de() != "b":
			continue
		var mana_a := c.mana
		var mao_a := c.mao.duplicate()
		var antes := c.mana_ini
		for i in 3:
			var custo := int(Dados.cartas[c.mao_ini[i]].custo)
			if custo > 0 and custo <= antes and c.jogar("b", ["carta", i, 0]):
				_ok(c.mana_ini == antes - custo and c.mana == mana_a and c.mao == mao_a, "a carta de B gasta a mana de B")
				_ok(not c.jogar("b", ["carta", 0, 0]), "uma carta por rodada")
				return
	_ok(false, "achou uma luta em que B começa com carta para usar")


## O mesmo time e o mesmo deck dos dois lados: cada lado precisa vencer perto da metade.
func _iguais() -> void:
	var v := {"a": 0, "b": 0}
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for n in 400:
		var lado := DueloPvp.lado_sorteado("X", [12, 25, 38, 50][n % 4], r)
		var d := DueloPvp.criar(lado, lado, n)
		while d.vez_de() != "":
			d.jogar(d.vez_de(), ["auto"])
		v[d.vencedor()] += 1
	print("times iguais: A %d, B %d" % [v.a, v.b])
	_ok(absi(v.a - v.b) <= 60, "nenhum lado leva vantagem (400 lutas: %d a %d)" % [v.a, v.b])


func _quinhentas() -> void:
	var t0 := Time.get_ticks_msec()
	var marcas := PackedStringArray()
	var venceu := {"a": 0, "b": 0, "": 0}
	var tipos := {}
	var tamanho := 0
	for n in 500:
		var d := DueloPvp.luta_sorteada(n)
		venceu[d.vencedor()] += 1
		for x in d.jogadas:
			tipos["%s:%s" % [x[0], x[1][0]]] = int(tipos.get("%s:%s" % [x[0], x[1][0]], 0)) + 1
		var txt := JSON.stringify(d.gravacao(), "", true, true)
		tamanho = maxi(tamanho, txt.length())
		_ok(DueloPvp.conferir(JSON.parse_string(txt)), "luta %d repete igual" % n)
		marcas.append(d.marca())
	_ok(venceu[""] == 0, "todas acabaram")
	for lado in ["a", "b"]:
		for tp in ["golpe", "carta", "descartar", "mover", "auto", "dupla", "convergir"]:
			_ok(tipos.has("%s:%s" % [lado, tp]), "as lutas usam %s do lado %s" % [tp, lado])
	# mexer em uma jogada ou no time derruba a prova
	var g := DueloPvp.luta_sorteada(3).gravacao()
	g.jogadas.pop_back()
	_ok(not DueloPvp.conferir(g), "gravação cortada não passa")
	var g2 := DueloPvp.luta_sorteada(3).gravacao()
	g2.a.time[0].iv.atk = 15 if int(g2.a.time[0].iv.atk) < 15 else 0
	_ok(not DueloPvp.conferir(g2), "criatura trocada não passa")
	g2 = DueloPvp.luta_sorteada(3).gravacao()
	g2.versao = 99
	_ok(DueloPvp.repetir(g2) == null, "gravação de outra versão não vale")
	print("500 lutas: A %d, B %d · maior gravação %d KB · %d ms" % [venceu.a, venceu.b, tamanho / 1024, Time.get_ticks_msec() - t0])
	print("MARCA GERAL ", "".join(marcas).md5_text())
