extends SceneTree
## Três rivais que lembram de você (F7): nível que sobe por semana, resposta ao elemento que mais os vence, fala com o placar,
## um duelo por semana e o prêmio dos três. Mede também quantos duelos o time do jogador vence.

const SEG := 1797811200  # uma segunda-feira
var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _jogador(nivel: int, especies: Array) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	j.estabulo.clear()
	j.time_ids.clear()
	for e in especies:
		var m := Mistico.criar(Rivais.forma(e, nivel), nivel, rng)
		m.sortear_golpes(rng)
		j.estabulo.append(m)
		j.time_ids.append(m.uid)
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_rivais.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 9
	var t0 := Eventos.t_teste
	Eventos.t_teste = SEG + 3600
	_regras()
	_forca()
	if DisplayServer.get_name() != "headless":
		await _prints()
	Eventos.t_teste = t0
	print("RIVAIS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras() -> void:
	var j := _jogador(30, ["brasalim", "botinho", "galhito"])
	_ok(int(TresRivais.cfg().nivel_min) == int(Passos.passo("rivais").nivel), "o nível bate com o passo")
	var t := SEG + 3600
	var e := TresRivais.estado(j, t)
	_ok(e.r.size() == 3 and int(e.r.vela.nivel) == 30 and int(e.r.darian.nivel) == 31 and int(e.r.ordem.nivel) == 31, "cada um tem nível próprio")
	for id in e.r:
		_ok(not Rivais.info(String(e.r[id].mago)).is_empty() and TresRivais.linhas(j, id).size() == 3, "%s tem time" % id)
		_ok(TresRivais.fala(j, id) == String(TresRivais.info(id).primeira), "%s se apresenta antes do 1º duelo" % id)
	_ok(TresRivais.faltam(j, t) == 3, "três duelos marcados")
	var aco := j.inventario.aco_negro
	var antes := TresRivais.linhas(j, "darian")
	for s in 2:
		var ts := t + s * 7 * 86400
		Eventos.t_teste = ts
		TresRivais.estado(j, ts)
		Rivais.registrar(j, String(e.r.darian.mago), true)
		TresRivais.registrar(j, "darian", true, [j.estabulo[0]], ts)
		_ok(TresRivais.duelou(j, "darian", ts) and TresRivais.faltam(j, ts) == 2, "um duelo por semana com cada um")
	_ok(j.inventario.aco_negro == aco + 12000, "cada vitória paga 6.000 de Aço")
	_ok(int(TresRivais.estado(j).r.darian.nivel) == 32, "perdeu? volta mais forte, no máximo 2 níveis acima do time")
	var rp := TresRivais.resposta(j, "darian")
	_ok(rp.get("el", "") == "fogo" and "fogo" in (Dados.elementos[Dados.especies[rp.linha].elementos[0]].forte_contra as Array), "com 2 vitórias de Fogo ele traz quem vence Fogo")
	var depois := TresRivais.linhas(j, "darian")
	_ok(rp.linha in depois and depois.filter(func(x): return x in antes).size() == 2, "troca uma criatura só")
	_ok(TresRivais.fala(j, "darian").contains("2 a 0 para você") and TresRivais.fala(j, "darian").contains("Fogo") and not TresRivais.fala(j, "darian").contains("{"), "a fala cita o placar e o elemento")
	Rivais.registrar(j, String(e.r.vela.mago), false)
	TresRivais.registrar(j, "vela", false, j.estabulo, SEG + 8 * 86400)
	_ok(TresRivais.fala(j, "vela").contains("1 a 0 para mim"), "quem venceu também lembra")
	# os três na mesma semana
	var ts := t + 21 * 86400
	Eventos.t_teste = ts
	var r := {}
	for id in ["vela", "darian", "ordem"]:
		_ok(TresRivais.estado(j, ts).tres == false, "o prêmio dos três só no terceiro")
		r = TresRivais.registrar(j, id, true, j.estabulo, ts)
	_ok(r.tres == TresRivais.cfg().premio_tres and TresRivais.faltam(j, ts) == 0 and int(j.diario.tres_rivais_semanas) == 1, "vencer os três paga o prêmio maior")
	# nunca longe demais
	for m in j.estabulo:
		m.nivel = 45
	Eventos.t_teste = ts + 7 * 86400
	for id in TresRivais.estado(j).r:
		var n := int(TresRivais.estado(j).r[id].nivel)
		_ok(n >= 44 and n <= 47, "%s acompanha o time (nível %d)" % [id, n])
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(int(TresRivais.estado(j).r.darian.els.get("fogo", 0)) >= 2 and TresRivais.faltam(j) == 3, "tudo volta do save")
	_ok(not TresRivais.liberado(_jogador(5, ["brasalim"])) and TresRivais.liberado(j), "abre no nível 16")
	var mare := _jogador(20, ["brasalim"])
	Ginasios.estado(mare).ordem = "agua"
	Eventos.t_teste = t
	var tema := String(Rivais.info(String(TresRivais.estado(mare).r.ordem.mago)).tema)
	_ok(tema != "agua" and "agua" in (Dados.elementos[tema].forte_contra as Array), "o terceiro é de uma Ordem que vence a sua (%s)" % tema)


## Vitória do jogador pensando e no Auto, com o rival no nível em que ele começa.
func _forca() -> void:
	var bases: Array = Dados.especies.keys().filter(func(x): return Progressao.especie_base(x) == x and Dados.especies[x].raridade in ["comum", "incomum", "rara"] and not Dados.especies[x].get("arte_pendente", false) and not Dados.especies[x].has("festa"))
	var n := 6 if DisplayServer.get_name() != "headless" else 48
	for id in ["vela", "darian", "ordem"]:
		var v := {"pensa": 0, "auto": 0, "longe": 0}  # longe = pensando, com ele no nível mais alto que alcança
		for k in n:
			var nivel: int = [20, 30, 40, 48][k % 4]
			var j := _jogador(nivel, [bases[rng.randi() % bases.size()], bases[rng.randi() % bases.size()], bases[rng.randi() % bases.size()]])
			var d := TresRivais.duelo(j, id)
			for pol in v:
				for m in j.estabulo:
					m.hp = m.hp_max
				var ini := Rivais.montar(j, String(d.rival), 3, mini(50, nivel + int(TresRivais.info(id).get("acima", TresRivais.cfg().acima))) if pol == "longe" else int(d.nivel), 0, d.linhas)
				var b := BatalhaEstrategica.new(j.estabulo, ini, Modos.modo("mago"), 500 + k, j.deck, Rivais.deck(String(d.rival)))
				b.esperteza = float(d.esperteza)
				b.forca_rival = float(d.forca)
				b.comecar()
				var p := 0
				while b.estado == Batalha.Estado.AGUARDANDO_JOGADOR and p < 400:
					p += 1
					if pol == "auto":
						b.acao_do_plano()
					else:
						b.acao_automatica()
				v[pol] += 1 if b.estado == Batalha.Estado.VITORIA else 0
		print("  %s: pensando %d%%, no Auto %d%%, no nível mais alto %d%%" % [id, 100 * v.pensa / n, 100 * v.auto / n, 100 * v.longe / n])
		if n >= 40:
			_ok(100 * v.pensa / n >= 50 and 100 * v.pensa / n <= 92, "%s: duelo possível e não de graça" % id)


func _prints() -> void:
	var j := _jogador(30, ["brasalim", "botinho", "galhito"])
	Ginasios.estado(j).ordem = "agua"
	Eventos.t_teste = SEG + 3600
	var e := TresRivais.estado(j)
	for k in 3:
		Rivais.registrar(j, String(e.r.darian.mago), k != 1)
	e.r.darian.els = {"fogo": 2}
	e.r.darian.ult = 1
	for caso in ["nova", "fim"]:
		var tela := TelaRivais.new()
		tela.jogador = j
		if caso == "fim":
			tela.resultado = TresRivais.registrar(j, "vela", true, j.estabulo)
		root.add_child(tela)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("res://prints/rivais_%s.png" % caso)
		for b in tela.botoes.values():
			_ok((b as Button).get_global_rect().end.y < 530, "o botão fica no cartão")
		tela.queue_free()
