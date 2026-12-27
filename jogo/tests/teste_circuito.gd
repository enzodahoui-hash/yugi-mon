extends SceneTree
## Duelos contra magos: rivais com time fixo e placar, prêmio do dia, "Por que perdi" e o Circuito dos Magos
## (série de 5, divisões, liga da semana, temporada). Com vídeo, salva prints.

const SEG := 1797811200  # semana 2973: a 1ª da temporada 1
var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_circuito.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 77
	_rivais()
	_premios()
	_circuito()
	_equilibrio()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("CIRCUITO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _jogador(nivel := 30, especies := ["brasalim", "botinho", "galhito"]) -> Jogador:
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


func _rivais() -> void:
	var j := _jogador()
	for id in Rivais.dados().magos:
		var inf := Rivais.info(id)
		_ok((inf.deck as Array).size() == 12, "%s tem deck de 12" % id)
		for c in inf.deck:
			_ok(Dados.cartas.has(c), "%s: carta %s existe" % [id, c])
		for l in inf.time + inf.reserva:
			_ok(Dados.especies.has(l), "%s: %s existe" % [id, l])
			var f := Rivais.forma(l, 55)
			_ok(ResourceLoader.exists("res://arte/criaturas/%s.png" % f), "%s: %s tem arte" % [id, f])
		_ok(Rivais.estilo(id).nome != "", "%s tem estilo" % id)
	var a := Rivais.montar(j, "aluno_fogo_darian", 3, 30)
	var b := Rivais.montar(j, "aluno_fogo_darian", 3, 30)
	_ok(a.size() == 3 and a.map(func(m): return [m.especie_id, m.iv, m.golpes]) == b.map(func(m): return [m.especie_id, m.iv, m.golpes]), "o time do rival é sempre o mesmo")
	_ok(a[0].nivel == 30 and not Dados.especies[a[0].especie_id].get("evolucao") is Dictionary or a[0].nivel < int(Dados.especies[a[0].especie_id].get("evolucao", {"nivel": 99}).nivel), "a forma acompanha o nível")
	for alvo in [1000, 1500, 2000]:
		for m in Rivais.montar(j, "liga_agua_2", 3, 30, alvo):
			_ok(m.pm() <= alvo and m.pm() > alvo * 0.8, "PM perto do limite de %d: %s tem %d" % [alvo, m.nome, m.pm()])
	_ok(Rivais.texto_placar(j, "aluno_fogo_darian") == "", "sem duelos não há placar")
	var antes := Rivais.linhas(j, "aluno_fogo_darian")
	Rivais.registrar(j, "aluno_fogo_darian", true)
	Rivais.registrar(j, "aluno_neve_darian", true)
	_ok(Rivais.placar(j, "aluno_agua_darian") == Vector2i(2, 0), "o Darian é um só nos sete reinos")
	_ok(Rivais.linhas(j, "aluno_fogo_darian") == antes, "com 2 duelos o time não muda")
	Rivais.registrar(j, "aluno_fogo_darian", false)
	var depois := Rivais.linhas(j, "aluno_fogo_darian")
	var iguais := 0
	for k in 4:
		iguais += 1 if antes[k] == depois[k] else 0
	_ok(iguais == 3, "no 3º duelo ele troca 1 criatura")
	_ok(Rivais.texto_placar(j, "aluno_fogo_darian") == "Placar: 2 a 1 para você", "texto do placar")
	for k in 60:
		Rivais.registrar(j, "aluno_fogo_darian", k % 2 == 0)
	var muitos := Rivais.linhas(j, "aluno_fogo_darian")
	var unicos := {}
	for l in muitos:
		unicos[l] = true
	_ok(unicos.size() == 4, "depois de muitas trocas ninguém se repete no time")


func _premios() -> void:
	var j := _jogador()
	var t := SEG + 3600 * 12
	var id := "aluno_fogo_darian"
	_ok(PremioDuelo.aluno(j, id, t) == 1200 and PremioDuelo.pagar_aluno(j, id, t) == 1200, "1ª vitória do dia: 1.200")
	_ok(PremioDuelo.pagar_aluno(j, id, t) == 100, "a 2ª contra o mesmo aluno: 100")
	for k in ["aluno_fogo_lina", "aluno_fogo_tobi", "aluno_agua_darian", "aluno_agua_lina", "aluno_agua_tobi"]:
		_ok(PremioDuelo.pagar_aluno(j, k, t) == 1200, "%s paga cheio" % k)
	_ok(PremioDuelo.alunos_restantes(j, t) == 0 and PremioDuelo.pagar_aluno(j, "aluno_neve_lina", t) == 100, "só 6 prêmios cheios por dia")
	_ok(PremioDuelo.aluno(j, id, t + 86400) == 1200, "no dia seguinte volta")
	var a0 := j.inventario.aco_negro
	_ok(PremioDuelo.prova(j, "fogo", t) == 5000, "prova: 5.000 na primeira")
	Escola.recompensar_prova(j, "fogo", rng)
	_ok(Escola.tem_insignia(j, "fogo") and j.inventario.aco_negro == a0 + 5000, "a prova paga 5.000 e dá a Insígnia")
	# a linha acima paga na data do computador: a revanche usa um dia que já passou, para nunca cair no mesmo
	_ok(PremioDuelo.pagar_prova(j, "fogo", t - 86400 * 6) == 1000 and PremioDuelo.pagar_prova(j, "fogo", t - 86400 * 6) == 100, "revanche: 1.000 por dia")
	_ok(PremioDuelo.ozne_cheio(j, t), "revanche com Ozne disponível")
	j.diario["ozne_semana"] = Eventos.semana(t)
	_ok(not PremioDuelo.ozne_cheio(j, t) and PremioDuelo.ozne_cheio(j, t + 7 * 86400), "uma por semana")


func _circuito() -> void:
	var j := _jogador()
	var t := SEG + 3600 * 12
	_ok(Circuito.temporada(t) == 1 and Circuito.semana(t) == 0 and Circuito.liga(t) == "crescente", "temporada 1 começa na Crescente")
	_ok(Circuito.liga(t + 14 * 86400) == "copa" and Circuito.liga(t + 28 * 86400) == "livre" and Circuito.temporada(t + 35 * 86400) == 2, "a liga muda toda semana, com uma semana de Copa, e a temporada dura 5")
	_ok(Circuito.nome(0) == "Vela" and Circuito.nome(6) == "Eclipse", "nomes das divisões")
	# a tabela
	var l := Circuito.tabela_agora(j, t)
	var pessoas := {}
	for x in l:
		pessoas[String(x.nome)] = true
	_ok(l.size() == 20 and pessoas.size() == 20, "20 magos diferentes na tabela")
	_ok(l == Circuito.tabela_agora(j, t), "a tabela é a mesma ao reabrir")
	for d in 7:
		var lid := 0
		for dia in 7:
			for i in 19:
				var id := String(Circuito.magos(d, 1)[i])
				var a := Circuito.pontos_do_mago(id, i, d, 2973, dia * 86400)
				var b := Circuito.pontos_do_mago(id, i, d, 2973, (dia + 1) * 86400)
				_ok(b >= a, "os pontos só crescem na semana")
				_ok(dia > 0 or i > 0 or b > a, "o líder pontua todo dia")
				lid = maxi(lid, b)
		_ok(lid > 450 and lid < 1000, "o líder da divisão %d fecha com %d pontos" % [d, lid])
	var s := Circuito.comecar(j, rng, t)
	pessoas = {}
	for id in s.rivais:
		pessoas[Rivais.pessoa(id)] = true
		_ok(l.any(func(x): return x.id == id), "o rival está na sua tabela")
	_ok(s.rivais.size() == 5 and pessoas.size() == 5, "5 rivais diferentes")
	_ok(Circuito.e_grande(String(s.rivais[4])), "o último é professor ou campeão")
	_ok(Circuito.comecar(j, rng, t) == s, "série aberta não é sorteada de novo")
	var aco := j.inventario.aco_negro
	var r := {}
	var alvo := String(s.rivais[0])
	for k in 5:
		r = Circuito.registrar(j, true, t)
	_ok(r.fim and r.vitorias == 5 and r.itens == Circuito.cfg().premios[5] and j.inventario.aco_negro == aco + 8000 and j.inventario.quantidade("tesouro_runico") == 1, "5 vitórias: 8.000 e Baú Rúnico")
	_ok(int(Circuito.estado(j, t).pts) == 20 + 22 + 24 + 26 + 30, "pontos crescem na sequência e o último vale mais")
	_ok(int(Circuito.estado(j, t).tirou.get(alvo, 0)) == 15, "quem você vence perde 15 pontos")
	_ok(Circuito.estado(j, t).premios.map(func(x): return int(x)) == [0] and Casa.guardados(j, "circuito_estandarte_vela") == 1, "a 1ª série dá o estandarte da Vela")
	for k in 3:
		Circuito.comecar(j, rng, t)
		for z in 5:
			r = Circuito.registrar(j, false, t)
	_ok(int(Circuito.estado(j, t).pts) == 122, "nas duas primeiras divisões não se perde ponto")
	_ok(Circuito.series_restantes(j, t) == 0, "4 séries com prêmio por dia")
	aco = j.inventario.aco_negro
	Circuito.comecar(j, rng, t)
	for z in 5:
		r = Circuito.registrar(j, true, t)
	_ok(r.itens.is_empty() and j.inventario.aco_negro == aco and int(Circuito.estado(j, t).pts) == 122, "a 5ª série do dia é treino: sem prêmio e sem pontos")
	_ok(Circuito.series_restantes(j, t + 86400) == 4, "amanhã voltam as 4")
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(int(Circuito.estado(j, t).pts) == 122 and Casa.guardados(j, "circuito_estandarte_vela") == 1, "o Circuito volta do save sem repetir prêmio")
	# fim da semana: sobe, fica e desce
	var e := Circuito.estado(j, t)
	e.pts = 5000
	Circuito.estado(j, t + 7 * 86400)
	_ok(int(e.div) == 2 and int(e.pts) == 0 and int(e.ultima.pos) == 1, "o 1º lugar sobe duas divisões")
	_ok("circuito_estandarte_runa" in Casa.estado(j).inventario_moveis and Circuito.moldura(j) == "runa", "chegar à Runa dá estandarte e moldura")
	Circuito.estado(j, t + 14 * 86400)
	_ok(int(e.div) == 2, "semana sem duelo não derruba ninguém")
	Circuito.comecar(j, rng, t + 14 * 86400)
	for z in 5:
		Circuito.registrar(j, false, t + 14 * 86400)
	Circuito.estado(j, t + 21 * 86400)
	_ok(int(e.div) == 1 and int(e.topo) == 2 and Circuito.moldura(j) == "runa", "no fim da tabela desce uma, mas o prêmio fica")
	e = Circuito.estado(j, t + 35 * 86400)
	_ok(int(e.temporada) == 2 and int(e.div) == 0 and Circuito.titulos(j) == [2], "temporada nova: título da Runa e recomeço 2 divisões abaixo")
	_ok(Conquistas.titulos(j).any(func(x): return x.texto == "Mago das Runas"), "o título aparece na Ficha")
	# save de antes da tabela
	var velho := _jogador()
	velho.diario["circuito"] = {"temporada": 1, "pontos": 1250, "topo": 4, "lutas": 30, "dia": -1000, "series": 0, "serie": {}, "titulos": [{"temporada": 0, "div": 3}]}
	e = Circuito.estado(velho, t)
	_ok(int(e.div) == 4 and int(e.topo) == 4 and not e.has("pontos") and "circuito_cristal" in velho.trajes and velho.traje_tem_arte("circuito_cristal", "menina"), "save antigo fica na divisão em que estava e recebe os prêmios dela")
	# o que a divisão muda no rival
	for liga in ["crescente", "plena", "copa", "livre"]:
		for d in range(1, 7):
			var a := Circuito.ajuste(d - 1, liga, false)
			var b := Circuito.ajuste(d, liga, false)
			_ok(b.forca > a.forca and b.esperteza > a.esperteza and (liga == "livre" or b.nivel_rel == 0), "%s: a divisão %d é mais dura" % [liga, d])
	for id in Rivais.dados().magos:
		for d in 7:
			var dk := Circuito.deck(id, d)
			_ok(dk.size() == 12 and dk.all(func(x): return dk.count(x) <= 2 and Dados.cartas.has(x)), "%s: deck da divisão %d tem 12 cartas, até 2 iguais" % [id, d])
	var lend := _jogador(40, ["brasalim", "botinho", "galhito"])
	for id in Dados.especies:
		if Dados.especies[id].raridade == "lendaria":
			lend.estabulo[0] = Mistico.criar(id, 40, rng)
			break
	_ok(Circuito.barrados(lend.estabulo, "copa").size() == 1 and Circuito.barrados(lend.estabulo, "plena").is_empty(), "lendária não entra na Copa")
	var fraco := _jogador(5)
	_ok(not Circuito.liberado(fraco) and Circuito.liberado(j), "abre no nível 10 de mago")


## Time comum do jogador contra cada rival, no automático dos dois lados.
func _equilibrio() -> void:
	var ids: Array = Rivais.dados().magos.keys()
	var linhas: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if e.raridade in ["comum", "incomum"] and e.get("evolucao") is Dictionary and not e.has("festa") and Rivais.forma(id, 55) != id:
			linhas.append(id)
	var total := {}
	var licoes := {}
	var n := 2 if DisplayServer.get_name() != "headless" else 8
	for id in ids:
		var v := 0
		for k in n:
			var nivel: int = [12, 25, 38, 50][k % 4]
			var j := _jogador(nivel, [linhas[rng.randi_range(0, linhas.size() - 1)], linhas[rng.randi_range(0, linhas.size() - 1)], linhas[rng.randi_range(0, linhas.size() - 1)]])
			var ini := Rivais.montar(j, id, 3, nivel)
			var b := BatalhaEstrategica.new(j.estabulo, ini, Modos.modo("mago"), 1000 + k, j.deck, Rivais.deck(id))
			var res := ResumoBatalha.new(b)
			b.comecar()
			var passos := 0
			while b.estado == Batalha.Estado.AGUARDANDO_JOGADOR and passos < 400:
				b.acao_automatica()
				passos += 1
			if b.estado == Batalha.Estado.VITORIA:
				v += 1
			else:
				var f := LicaoDuelo.frases(b, res)
				_ok(f.size() >= 1 and f.size() <= 2, "a derrota explica com 1 ou 2 frases")
				for x in f:
					licoes[String(x).left(24)] = x
		var est := String(Rivais.info(id).estilo)
		total[est] = (total.get(est, Vector2i.ZERO) as Vector2i) + Vector2i(v, n)
	var tv := 0
	var tn := 0
	for e in total:
		tv += total[e].x
		tn += total[e].y
		print("  %s: você vence %d%% (%d duelos)" % [e, 100 * total[e].x / total[e].y, total[e].y])
	print("  todos: %d%%" % (100 * tv / tn))
	for l in licoes.values().slice(0, 14):
		print("    ", l)
	if n >= 8:
		_ok(100 * tv / tn >= 35 and 100 * tv / tn <= 65, "duelos equilibrados")


func _espera(s: float) -> void:
	await create_timer(s).timeout


func _foto(nome: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _prints() -> void:
	var j := _jogador(38)
	var t := SEG + 3600 * 12
	for caso in ["nova", "meio", "fim"]:
		var tela := TelaCircuito.new()
		tela.jogador = j
		tela.t_agora = t
		Circuito.estado(j, t).div = 2
		Circuito.estado(j, t).topo = 2
		if caso == "nova":
			Circuito.estado(j, t).lutas_sem = 3
			Circuito.estado(j, t).pts = 60
		if caso != "nova":
			Circuito.comecar(j, rng, t)
			Rivais.registrar(j, Circuito.proximo(j, t), false)
			tela.resultado = Circuito.registrar(j, true, t)
		if caso == "fim":
			for k in 3:
				tela.resultado = Circuito.registrar(j, k != 1, t)
		root.add_child(tela)
		await _espera(0.4)
		await _foto("circuito_" + caso)
		_ok(tela.btn_duelar.get_global_rect().end.y < 500, "o botão de duelar fica dentro do cartão")
		if caso == "fim":
			tela._ver_divisoes = true
			tela._direita(Circuito.estado(j, t))
			await _foto("circuito_divisoes")
		tela.queue_free()
	Circuito.estado(j, t).premios = [0, 1, 2, 3, 4, 5, 6]
	var ficha := TelaFicha.new()
	ficha.jogador = j
	root.add_child(ficha)
	await _espera(0.4)
	await _foto("circuito_ficha")
	ficha.queue_free()
	# derrota com "Por que perdi" e revanche
	var fraco := _jogador(20, ["galhito", "galhito", "brasalim"])
	var cena := TelaEstrategica.new()
	cena.jogador = fraco
	cena.time_jogador = fraco.time()
	cena.time_inimigo = Rivais.montar(fraco, "aluno_fogo_darian", 3, 34)
	cena.deck_inimigo = Rivais.deck("aluno_fogo_darian")
	cena.modo = Modos.modo("mago")
	cena.nome_adversario = "Darian"
	cena.premio = {"aco": 1200, "xp": 40}
	cena.pode_revanche = true
	cena.automatico = true
	cena.entrada_animada = false
	root.add_child(cena)
	await _espera(0.5)
	cena.rival = {"id": "darian", "nome": "Darian", "grupo": "geral", "sprite": ""}  # depois da entrada: só a reação do fim
	cena.comecar_luta()
	Engine.time_scale = 8.0
	for k in 600:
		await _espera(0.5)
		if cena.find_child("Licao", true, false):
			break
	Engine.time_scale = 1.0
	await _espera(1.0)
	await _foto("duelo_licao")
	_ok(cena.find_child("Licao", true, false) != null, "a derrota mostra o que deu errado")
	_ok(cena.painel.get_global_rect().end.y <= 720.0, "o painel da derrota cabe na tela")
	var saiu := [false]
	cena.terminou.connect(func(_b): saiu[0] = true)
	(cena.find_child("revanche", true, false) as Button).pressed.emit()
	_ok(saiu[0] and cena.pedido == "revanche", "o botão Revanche pede a revanche")
	cena.queue_free()
