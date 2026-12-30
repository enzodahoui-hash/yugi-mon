extends SceneTree
## Ginásios de rua (Torres): posições, regras do tempo e dos Lumes, a luta em tempo real, raids em cima e os prints.

const T0 := 1800000000

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.4).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _jogador(nivel := 24) -> Jogador:
	rng.seed = 5
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	Ginasios.escolher_ordem(j, "fogo")
	var ids: Array = ["marejax", "brasalim", "folhito", "ondasa", "vulkrano", "penumbro"].filter(func(s): return Dados.especies.has(s))
	var raras: Array = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].raridade) in ["rara", "epica"] and not Dados.especies[id].has("festa") and Dados.estagio(id) >= 1)
	for i in 10:
		ids.append(raras[i * 11 % raras.size()])
	for i in ids.size():
		var m := Mistico.criar(String(ids[i]), 24 + i % 5, rng)
		j.estabulo.append(m)
	return j


## Torre do jogador com esta criatura de guarda desde T0.
func _dominar(j: Jogador, id: String, m: Mistico, t := T0) -> Dictionary:
	var tr := Ginasios.torre(j, id, t)
	tr.guardas.clear()
	tr.ordem = ""
	_ok(Ginasios.colocar(j, id, m, t) == "", "coloca %s em %s: %s" % [m.nome_exibido(), id, Ginasios.motivo_guarda(j, m)])
	return tr


func _livre(j: Jogador, i := 0) -> Mistico:
	return Ginasios.candidatas(j)[i]


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_ginasios.json"
	Config.caminho = "user://teste_ginasios.cfg"
	Rotina.fuso_s = 0
	Dados.garantir()
	_posicoes()
	_ordens()
	_tempo()
	_doces()
	_tomar()
	_ocupada()
	_captura_torre()
	_luta()
	_captura()
	_camadas()
	if DisplayServer.get_name() != "headless":
		await _galeria()
		await _prints()
	if FileAccess.file_exists(Jogador.caminho_save):
		DirAccess.remove_absolute(Jogador.caminho_save)
	print("teste_ginasios OK" if falhas == 0 else "teste_ginasios: %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _posicoes() -> void:
	var ids := {}
	for el in ["inicial"] + Ginasios.ordens():
		var mapa := Mapa.carregar("reino_" + el)
		var ts := Ginasios.torres_do_mapa(mapa.id)
		_ok(ts.size() >= 4, "%s tem 4 torres ou mais" % mapa.id)
		for t in ts:
			_ok(not ids.has(t.id), "id único %s" % t.id)
			ids[t.id] = true
			for i in [-1, 0, 1]:
				var c := Vector2i(int(t.x) + i, int(t.y))
				_ok(mapa.passavel(c) and not mapa.portas.has("%d,%d" % [c.x, c.y]) and not mapa.extras.has(c), "%s em chão livre" % t.id)
			for o in ts:
				if o.id != t.id:
					_ok(Vector2(int(t.x), int(t.y)).distance_to(Vector2(int(o.x), int(o.y))) >= 8.0, "%s longe de %s" % [t.id, o.id])


func _ordens() -> void:
	var j := _jogador()
	_ok(Ginasios.ordens().size() == 7, "7 cores, uma por inicial")
	Ginasios.escolher_ordem(j, "nada")
	_ok(Ginasios.ordem(j) == "fogo", "cor que não existe é ignorada")
	for id in ["fogo_1", "agua_2", "inicial_1"]:
		var tr := Ginasios.torre(j, id, T0)
		_ok(tr.ordem != "fogo" and tr.guardas.size() in range(2, 5), "torre nova é de outra Ordem, com 2 a 4 guardiãs")
	var novo := Jogador.novo("N", "agua", rng)
	_ok(not Ginasios.liberado(novo) and Ginasios.motivo_torre(novo, "agua_1") != "", "abre no nível 5")
	Ginasios.estado(j).torres["sumiu_9"] = {"ordem": "fogo", "visto": T0, "guardas": []}
	Ginasios.avancar(j, T0)
	_ok(not Ginasios.estado(j).torres.has("sumiu_9"), "torre que saiu do mapa é esquecida")
	# save antigo e ida e volta pelo disco
	var d: Dictionary = j.to_dict().duplicate(true)
	d.mundo.erase("ginasios")
	var velho := Jogador.from_dict(JSON.parse_string(JSON.stringify(d)))
	_ok(Ginasios.ordem(velho) == "" and Ginasios.minhas(velho).is_empty(), "save antigo abre sem cor")
	_dominar(j, "fogo_1", _livre(j))
	j.salvar()
	var c := Jogador.carregar()
	_ok(Ginasios.ordem(c) == "fogo" and Ginasios.minhas(c).size() == 1, "cor e guardiã no save")


func _tempo() -> void:
	var j := _jogador()
	var m := _livre(j)
	var tr := _dominar(j, "fogo_1", m)
	var g := Ginasios.minha_guarda(tr)
	var cheio := Ginasios.pm_agora(j, tr, g, T0)
	_ok(cheio == m.pm(), "descansada: PM inteiro")
	_ok(Ginasios.pm_agora(j, tr, g, T0 + 1800) < cheio, "o PM já cai na primeira meia hora")
	var calma: Dictionary = Ginasios.cfg().npc
	var ataque: float = calma.chance_ataque
	calma.chance_ataque = 0.0
	Ginasios.avancar(j, T0 + 4 * 3600)
	_ok(Ginasios.lumes(j) == 0, "4 horas: ainda sem recompensa")
	Ginasios.avancar(j, T0 + 5 * 3600)
	_ok(Ginasios.lumes(j) == 60 and j.inventario.quantidade("doce_animo") >= 2, "5 horas: 60 Lumes e doces (%d)" % Ginasios.lumes(j))
	_ok(not Ginasios.estado(j).noticias.is_empty(), "a recompensa vira aviso")
	Ginasios.avancar(j, T0 + 6 * 3600)
	_ok(Ginasios.lumes(j) == 60, "uma recompensa por dia")
	calma.chance_ataque = ataque
	# a guerra: ninguém fica muito tempo em paz, e quem cai volta com o que juntou
	var quedas := 0
	var ganhos := 0
	var minutos := 0
	for k in 40:
		var y := _jogador()
		Ginasios.estado(y).semente = 1000 + k
		_dominar(y, "fogo_1", _livre(y))
		for p in range(1, 60):
			Ginasios.avancar(y, T0 + p * 600)
			if Ginasios.minhas(y).is_empty():
				quedas += 1
				minutos += p * 10
				ganhos += Ginasios.lumes(y)
				_ok(Ginasios.estado(y).noticias.any(func(n): return n.size() > 5 and n[4] == "queda"), "a queda vira aviso")
				break
		_ok(Ginasios.torre(y, "fogo_1").ordem != "", "a torre nunca fica abandonada")
	print("  guarda: %d de 40 caíram em 10 h, em média após %d min com %d Lumes" % [quedas, minutos / maxi(1, quedas), ganhos / maxi(1, quedas)])
	_ok(quedas >= 30 and minutos / quedas > 50 and minutos / quedas < 300 and ganhos / quedas > 10, "a guerra tem ritmo")
	# de uma vez ou aos poucos dá no mesmo
	var a := _jogador()
	var b := _jogador()
	for x in [a, b]:
		Ginasios.estado(x).semente = 77
		_dominar(x, "fogo_1", _livre(x))
	Ginasios.avancar(a, T0 + 12 * 3600)
	for h in 12:
		Ginasios.avancar(b, T0 + (h + 1) * 3600)
	_ok(JSON.stringify(Ginasios.torre(a, "fogo_1").ordem) == JSON.stringify(Ginasios.torre(b, "fogo_1").ordem) and Ginasios.lumes(a) == Ginasios.lumes(b), "fechar o jogo não muda o resultado")
	# sem doce, ninguém fica para sempre, e a criatura sempre volta
	Ginasios.avancar(j, T0 + 72 * 3600)
	_ok(Ginasios.minhas(j).is_empty() and j.buscar(m.uid) != null and not Ginasios.defendendo(j, m.uid), "sem doces ela volta para casa")
	# limite do dia: o que passa vira Aço
	var k := _jogador()
	var aco := k.inventario.aco_negro
	var r := Ginasios.ganhar_lumes(k, 440, T0)
	_ok(int(r.lumes) == 400 and k.inventario.aco_negro == aco + 800, "até 400 Lumes por dia, o resto vira Aço")
	_ok(int(Ginasios.ganhar_lumes(k, 10, T0 + 86400).lumes) == 10, "no outro dia volta a ganhar")


func _doces() -> void:
	var j := _jogador()
	var tr := _dominar(j, "fogo_2", _livre(j))
	var g := Ginasios.minha_guarda(tr)
	j.inventario.adicionar("doce_animo", 3)
	_ok(not Ginasios.alimentar(j, "fogo_2", g, "doce_animo", T0).ok, "ânimo cheio não gasta doce")
	g.animo = 50.0
	var antes := Ginasios.pm_agora(j, tr, g, T0)
	_ok(Ginasios.alimentar(j, "fogo_2", g, "doce_animo", T0).ok and absf(float(g.animo) - 70.0) < 0.01, "doce dá +20")
	_ok(Ginasios.pm_agora(j, tr, g, T0) > antes, "e o PM sobe junto")
	var rival := Ginasios.torre(j, "agua_1", T0)
	_ok(not Ginasios.alimentar(j, "agua_1", rival.guardas[0], "doce_animo", T0).ok, "rival não aceita doce")


func _tomar() -> void:
	var j := _jogador()
	var tr := Ginasios.torre(j, "agua_1", T0)
	for g in tr.guardas:
		g.animo = 80.0
	var time: Array = j.time()
	var r := Ginasios.fim_da_luta(j, "agua_1", tr.guardas.duplicate(), time, true, rng, T0)
	_ok(not r.tomou and tr.guardas.all(func(g): return absf(float(g.animo) - 30.0) < 0.01), "uma vitória tira 50 de ânimo de cada")
	r = Ginasios.fim_da_luta(j, "agua_1", tr.guardas.duplicate(), time, true, rng, T0)
	_ok(r.tomou and tr.ordem == "" and tr.guardas.is_empty(), "a segunda derruba a torre")
	_ok(Ginasios.lumes(j) == 10, "conquista: 10 Lumes")
	_ok(Ginasios.rush_hoje(j, T0) == 1 and int(Ginasios.proximo_rush(j, T0).torres) == 3, "conta para o rush")
	var antes := Ginasios.lumes(j)
	var ouro := j.inventario.quantidade("selo_ouro")
	Ginasios.somar_rush(j, T0)
	Ginasios.somar_rush(j, T0)
	_ok(Ginasios.lumes(j) == antes + 15 and j.inventario.quantidade("selo_ouro") == ouro + 2, "3 torres no dia: 15 Lumes e 2 Selos de Ouro")
	_ok(Ginasios.rush_hoje(j, T0 + 86400) == 0, "o rush recomeça no outro dia")
	var o: Dictionary = Ginasios.cfg().loja.itens[0]
	Ginasios.estado(j).lumes = 100
	for k in 4:
		_ok(Ginasios.trocar(j, o, T0) == "", "troca %d" % k)
	_ok(Ginasios.trocar(j, o, T0) != "" and Ginasios.lumes(j) == 20, "tem limite por dia e cobra certo")
	_ok(Ginasios.trocar(j, o, T0 + 86400) == "", "volta no outro dia")
	_ok(Ginasios.colocar(j, "agua_1", _livre(j), T0) == "" and tr.ordem == "fogo", "e ela fica com a minha cor")
	for i in ["agua_2", "agua_3", "agua_4", "fogo_1", "fogo_3", "fogo_4", "vento_1"]:
		_dominar(j, i, _livre(j))
	var sexta := Ginasios.torre(j, "fogo_2", T0)
	sexta.guardas.clear()
	sexta.ordem = ""
	_ok(Ginasios.colocar(j, "fogo_2", _livre(j), T0) != "", "no máximo 8 guardiãs fora")


## Captura na torre: selo do jogador, fruta e insistência contam; as tentativas podem ser compradas com Lumes.
func _captura_torre() -> void:
	var j := _jogador()
	var m := Mistico.criar("fumarel", 30, rng)
	var c := Captura.na_torre(m, 5)
	_ok(c.chances == 8 and not c.fica, "8 tentativas")
	var ch := c.chance("muito_boa", false)
	c.selo_mult = 1.9
	_ok(c.chance("muito_boa", false, "pitanga_dourada") > ch * 2.0, "ouro e pitanga pesam")
	c.selo_mult = 1.0
	c.arremessar(false, 1.0, false)
	_ok(c.chance("muito_boa", false) > ch, "cada falha ajuda a próxima")
	Ginasios.estado(j).lumes = 45
	c.pode_comprar = true
	while c.chances > 0:
		c.arremessar(false, 1.0, false)
	_ok(not c.acabou() and c.comprar_extra(j) and c.chances == 3 and Ginasios.lumes(j) == 25, "ela espera e dá para comprar mais 3")
	_ok(Captura.comprar_fruta(j, "pitanga_dourada") and Ginasios.lumes(j) == 5 and not c.comprar_extra(j), "fruta avulsa por Lumes")
	c.pode_comprar = false
	while not c.acabou():
		c.arremessar(false, 1.0, false)
	_ok(c.resultado == "fugiu", "sem Lumes, ela vai embora")
	# quanto dá: 80% de pontaria, Muito boa
	for caso in [["sem nada", 1.0, ""], ["Selo de Prata e Jabuticaba", 1.4, "jabuticaba_runica"], ["Selo de Ouro e Pitanga", 1.9, "pitanga_dourada"]]:
		var linha: Array = []
		for r in ["incomum", "rara", "epica", "lendaria"]:
			var sp := ""
			for id in Dados.especies:
				if Dados.especies[id].raridade == r and Dados.estagio(id) >= (0 if r == "lendaria" else 1):
					sp = id
			if sp == "":
				continue
			var ok := 0
			for k in 300:
				var x := Captura.na_torre(Mistico.criar(sp, 30, rng), k)
				x.selo_mult = caso[1]
				while not x.acabou():
					x.arremessar(rng.randf() < 0.8, 0.5, false, caso[2])
				ok += int(x.resultado == "capturado")
			linha.append("%s %d%%" % [r, roundi(ok / 3.0)])
		print("  captura na torre, %s: %s" % [caso[0], ", ".join(linha)])


func _ocupada() -> void:
	var j := _jogador()
	var m := _livre(j)
	_dominar(j, "fogo_1", m)
	_ok(j.onde_esta(m.uid) != "", "o jogo sabe onde ela está")
	_ok(m not in Ginasios.candidatas(j), "não defende duas torres")
	_ok(Guilda.motivo_criatura(j, m) != "", "não vai a serviço da Guilda")
	_ok(j.alternar_time(m.uid) != "", "não entra no time")
	Ginasios.recolher(j, "fogo_1")
	_ok(j.onde_esta(m.uid) == "" and Ginasios.torre(j, "fogo_1").ordem == "", "chamada de volta, fica livre")


func _luta() -> void:
	var j := _jogador()
	var gs: Array = []
	for i in 3:
		gs.append({"m": Mistico.criar("brasarion", 36, rng), "fator": 0.8, "guarda": {}})
	# parada, ela perde vida; desviando dos carregados na hora certa perde bem menos
	var perda := []
	for esquiva in [false, true]:
		var b := BatalhaGinasio.new([Mistico.criar("noctivento", 50, _semente(3))], gs, 9)
		var t := 0.0
		var hp0 := b.eu().hp
		while t < 18.0 and b.estado == BatalhaGinasio.Estado.LUTANDO:
			if esquiva and b.ini_preparo > 0.0 and b.ini_preparo < 0.25:
				b.esquivar(1)
			b.tick(0.05)
			t += 0.05
		perda.append(hp0 - b.eu().hp)
	_ok(perda[0] > 0.0 and perda[1] < perda[0] * 0.75, "esquivar vale a pena (%.0f contra %.0f)" % [perda[1], perda[0]])
	# tocando, a energia enche, o golpe carregado sai e as guardiãs caem uma por uma
	var fortes := Ginasios.candidatas(j).slice(0, 6)
	var c := BatalhaGinasio.new(fortes, gs, 4)
	var t2 := 0.0
	var tipos := {}
	while t2 < 260.0 and c.estado == BatalhaGinasio.Estado.LUTANDO:
		c.tocar()
		if c.pode_carregar():
			c.carregar()
		c.tick(0.05)
		for e in c.eventos:
			tipos[e.tipo] = true
		c.eventos.clear()
		t2 += 0.05
	_ok(c.estado == BatalhaGinasio.Estado.VITORIA and c.caidas.size() == 3, "seis fortes vencem três cansadas em %.0f s" % t2)
	for x in ["dano", "carregando", "preparo", "caiu", "proxima", "fim"]:
		_ok(tipos.has(x), "aconteceu: " + x)
	# duas cargas guardadas: dois toques soltam um golpe atrás do outro
	var dd := BatalhaGinasio.new(fortes, gs, 4)
	dd.tick(1.0)
	dd.eu().energia = 500.0
	dd.tocar()
	_ok(dd.eu().energia == 200.0 and dd.cargas() == 2, "guarda no máximo duas cargas")
	dd.eventos.clear()
	_ok(dd.carregar(), "a primeira entra na fila")
	for i in 14:
		dd.tick(0.05)
	_ok(dd.carregar() and dd.cargas() == 1, "a segunda também, no meio da primeira")
	for i in 36:
		dd.tick(0.05)
	_ok(dd.eventos.filter(func(e): return e.tipo == "carregando").size() == 2 and dd.eventos.filter(func(e): return e.tipo == "dano" and e.em == "ini" and e.forte).size() == 2, "saem os dois carregados seguidos")
	# quem luta só sai quando cai; aí o mago escolhe, e a luta espera
	var dt := BatalhaGinasio.new(fortes, gs, 5)
	dt.tick(1.0)
	_ok(not dt.trocar(1) and dt.atual == 0, "ninguém sai de pé")
	dt.eu().hp = 0.5
	while dt.escolha <= 0.0 and dt.estado == BatalhaGinasio.Estado.LUTANDO:
		dt.tick(0.05)
	var hora := dt.restante
	dt.tick(1.0)
	_ok(dt.restante == hora and not dt.trocar(0) and not dt.tocar(), "a luta para enquanto o mago escolhe")
	_ok(dt.trocar(dt.time.size() - 1) and dt.atual == dt.time.size() - 1, "entra quem ele escolheu")
	dt.eu().hp = 0.5
	while dt.escolha <= 0.0 and dt.vivos() > 1:
		dt.tick(0.05)
	var ficou := dt.vivos()
	for i in 220:
		if dt.escolha > 0.0 or ficou <= 1:
			dt.tick(0.05)
	_ok(ficou <= 1 or dt.escolha <= 0.0 and not dt.eu().caiu(), "quem demora recebe a próxima da fila")
	_dificuldade()
	var d := BatalhaGinasio.new(fortes, gs, 4)
	d.desistir()
	_ok(d.estado == BatalhaGinasio.Estado.DERROTA, "sair conta como derrota")


## Pedido do dono (24/12): uma criatura sozinha não dá conta das três; o time de seis dá, e desviar pesa.
func _dificuldade() -> void:
	var r := _semente(11)
	var placar := {}
	for caso in [["sozinha", 1, 1.0], ["seis paradas", 6, 0.0], ["seis desviando", 6, 1.0]]:
		var v := 0
		for k in 12:
			var gs: Array = []
			for i in 3:
				gs.append({"m": Mistico.criar(Ginasios.especie_para("pedra", 30, r), 30 + i, r), "fator": 0.9, "guarda": {}})
			var time: Array = []
			for i in caso[1]:
				time.append(Mistico.criar(Ginasios.especie_para(["fogo", "agua", "floresta", "vento", "neve", "pantano"][i], 30, r), 30, r))
			var b := BatalhaGinasio.new(time, gs, 100 + k)
			while b.estado == BatalhaGinasio.Estado.LUTANDO:
				b.tocar()
				if b.pode_carregar() and b.ini_preparo < 0.0:
					b.carregar()
				if caso[2] > 0.0 and b.ini_preparo > 0.0 and b.ini_preparo < 0.25:
					b.esquivar(1)
				b.tick(0.05)
				b.eventos.clear()
			v += int(b.estado == BatalhaGinasio.Estado.VITORIA)
		placar[caso[0]] = v
	_ok(placar["sozinha"] <= 1 and placar["seis desviando"] >= 9 and placar["seis desviando"] >= placar["seis paradas"], "dificuldade em 12 lutas: %s" % [placar])


## A guardiã vencida que vem com você: mesma espécie, no nível 30 no máximo, IV novo que pesa no PM, e chance de Cintilante.
func _captura() -> void:
	var g := {"sp": "fumarel", "nivel": 34, "uid": "", "semente": 1, "animo": 0.0}
	var c: Dictionary = Ginasios.cfg().captura
	var veio := 0
	var tomada := 0
	var brilha := 0
	var perfeitas := 0
	var pior := 99999
	var melhor := 0
	var r := _semente(77)
	for i in 4000:
		if Ginasios.sortear_captura([g], false, r):
			veio += 1
		if Ginasios.sortear_captura([g], true, r):
			tomada += 1
		var m := Ginasios.guardia_capturavel(g, r)
		if m.especie_id != "fumarel" or m.nivel != 30 or mini(m.iv.hp, mini(m.iv.atk, m.iv.def)) < int(c.iv_min):
			_ok(false, "espécie, nível e IV mínimo da guardiã")
			break
		brilha += int(m.cintilante)
		if m.iv_porcento() == 100:
			perfeitas += 1
			_ok(m.pm() >= melhor, "nenhuma passa do PM da de IV 100")
		pior = mini(pior, m.pm())
		melhor = maxi(melhor, m.pm())
	_ok(absf(veio / 4000.0 - float(c.chance)) < 0.04 and absf(tomada / 4000.0 - float(c.chance_conquista)) < 0.04, "chance de vir (%d e %d em 4000)" % [veio, tomada])
	_ok(brilha > 30 and brilha < 200, "Cintilantes: %d em 4000" % brilha)
	_ok(perfeitas > 40 and perfeitas < 240, "IV 100 é raro: %d em 4000" % perfeitas)
	_ok(melhor - pior > 60, "o IV muda o PM: de %d a %d" % [pior, melhor])
	_ok(Ginasios.sortear_captura([{"sp": "fumarel", "nivel": 34, "uid": "x"}], true, r) == null, "criatura do jogador nunca é oferecida")


## As oito torres têm todas as camadas do desenho vivo.
func _camadas() -> void:
	for o in Ginasios.ordens() + ["livre"]:
		for parte in ["_corpo_hd", "_nucleo_hd", "_pano_hd", "_luz_hd", "_hd", ""]:
			_ok(ResourceLoader.exists("res://arte/mapa/torre_%s%s.png" % [o, parte]), "camada torre_%s%s" % [o, parte])


## Prints: as oito torres lado a lado e a transformação passo a passo.
func _galeria() -> void:
	var f := ColorRect.new()
	f.color = Color("#5d8a4a")
	f.size = Vector2(1280, 720)
	root.add_child(f)
	var todas: Array = Ginasios.ordens() + ["livre"]
	for i in todas.size():
		var tv := PecasGinasio.torre_viva(f, todas[i], Vector2(170 + (i % 4) * 310, 330 + (i / 4) * 345), 1.35)
		tv.guardas = 0 if todas[i] == "livre" else 1 + i % 5
		tv._t = i * 1.7
	await _foto("ginasio_torres")
	for x in f.get_children():
		x.queue_free()
	f.draw.connect(func():
		var ps := [0.4, 0.85, 0.98, 1.2, 1.8]
		for k in 5:
			TorreViva.desenhar_virada(f, Vector2(150 + k * 245, 520), 1.0, "pantano", "fogo", ps[k], 3.0, 1))
	f.queue_redraw()
	await _foto("ginasio_torre_virada")
	f.queue_free()


func _textos(n: Node) -> Array:
	var r: Array = [n.text] if n is Label else []
	for c in n.get_children():
		r.append_array(_textos(c))
	return r


func _semente(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# ================================================================ prints

func _mundo(j: Jogador, mapa: String, cel: Vector2i) -> Control:
	j.mundo.mapa = mapa
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.4).timeout
	m.revelado.fill(1)
	m._montar_minimapa()
	m.nevoa_cv.modulate.a = 0.0
	if m.faixa_zona:
		m.faixa_zona.modulate.a = 0.0
	m.pos = cel
	m.pos_vis = Vector2(cel)
	for i in 30:
		await process_frame
	return m


func _prints() -> void:
	Festas.desligada = true
	var j := _jogador(34)
	var agora := Ginasios.agora()
	Ginasios.cfg().npc.chance_ataque = 0.0  # sem guerra durante as fotos
	var m := await _mundo(j, "reino_fogo", Vector2i(55, 25))
	_ok(m.mapa.extras.values().any(func(k): return String(k).begins_with("torre|")), "as torres estão no mapa")
	for id in ["fogo_1", "fogo_3"]:
		_ok(not m.mapa.passavel(Ginasios.celula(id)), "a torre é sólida")
	j.raid.fendas["reino_fogo"] = []
	await _foto("ginasio_torre_rival")
	var g3 := _dominar(j, "fogo_3", _livre(j), agora - 3 * 3600)
	g3.guardas[0].animo = 88.0
	await create_timer(1.0).timeout
	await _foto("ginasio_torre_virando")
	await create_timer(2.0).timeout
	await _foto("ginasio_torre_minha")
	var f := {"x": 52, "y": 26, "torre": "fogo_3", "estrelas": 4, "elemento": "fogo", "chefe": Raids.escolher_chefe(4, "fogo", rng), "abre": agora + 272, "expira": agora + 3872}
	j.raid.fendas["reino_fogo"] = [f]
	await _foto("ginasio_casulo")
	f.abre = agora - 60
	f.expira = agora + 2650
	await _foto("ginasio_raid_aberta")
	# telas
	m.ginasios_ui.abrir("fogo_3")
	await _foto("ginasio_tela_minha")
	_ok(_textos(m.ginasios_ui.tela).any(func(x): return x.begins_with("PM ")), "PM da própria guardiã aparece")
	_ok(m.ginasios_ui.tela.botoes.has("voltar") and m.ginasios_ui.tela.botoes.has("raid"), "chamar de volta e enfrentar a raid")
	# tocar na sua guardiã abre as frutas da captura e dá na hora
	var tt: TelaTorre = m.ginasios_ui.tela
	var minha_g: Dictionary = Ginasios.torre(j, "fogo_3").guardas.filter(func(g): return String(g.uid) != "")[0]
	minha_g.animo = 40.0
	minha_g.desde = agora
	j.inventario.adicionar("jabuticaba_runica", 3)
	j.inventario.adicionar("pitanga_dourada", 1)
	var tinha_j := j.inventario.quantidade("jabuticaba_runica")
	var antes_a := Ginasios.animo_agora(Ginasios.torre(j, "fogo_3"), minha_g)
	tt.botoes["guarda_%d" % Ginasios.torre(j, "fogo_3").guardas.find(minha_g)].pressed.emit()
	await _foto("ginasio_frutas")
	_ok(tt.botoes.has("dar_jabuticaba_runica") and tt.botoes.has("dar_pitanga_dourada"), "tocar na guardiã abre as frutas")
	tt.botoes["dar_jabuticaba_runica"].pressed.emit()
	await _foto("ginasio_comendo")
	_ok(j.inventario.quantidade("jabuticaba_runica") == tinha_j - 1 and Ginasios.animo_agora(Ginasios.torre(j, "fogo_3"), minha_g) > antes_a + 14.0, "a fruta sobe o ânimo")
	_ok(tt.botoes.has("dar_jabuticaba_runica"), "a bandeja continua aberta")
	tt.botoes["fechar_frutas"].pressed.emit()
	await process_frame
	await process_frame
	_ok(not tt.botoes.has("dar_jabuticaba_runica"), "fechar a bandeja")
	m._fechar_modal(m.ginasios_ui.tela)
	await process_frame
	m.ginasios_ui.abrir("fogo_1")
	await _foto("ginasio_tela_rival")
	_ok(_textos(m.ginasios_ui.tela).any(func(x): return x.begins_with("PM ")), "dentro da torre cada guardiã mostra o PM")
	_ok(m.ginasios_ui.tela.botoes.has("guarda_0"), "dá para tocar numa guardiã")
	m.ginasios_ui.tela.botoes["guarda_0"].pressed.emit()
	await _foto("ginasio_ficha_rival")
	# torre cheia: as cinco cabem na arena, cada uma com o seu PM
	var tr1 := Ginasios.torre(j, "fogo_1")
	var eram: Array = tr1.guardas.duplicate(true)
	var molde: Dictionary = eram[0]
	for sp in ["guarabraseiro", "tatubrasa", "noctivento"]:
		if tr1.guardas.size() < 5:
			var g: Dictionary = molde.duplicate(true)
			g.sp = sp
			g.animo = 25.0 + 30.0 * tr1.guardas.size()
			tr1.guardas.append(g)
	m.ginasios_ui.tela._montar()
	await _foto("ginasio_torre_cheia")
	_ok(m.ginasios_ui.tela.botoes.has("guarda_4"), "as cinco guardiãs aparecem")
	var pms: int = _textos(m.ginasios_ui.tela).filter(func(x): return x.begins_with("PM ") and not " de " in x).size()
	_ok(pms == 5, "cinco PM na arena (%d)" % pms)
	tr1.guardas = eram
	var e: EscolhaMisticos = m.ginasios_ui.tela.escolher_time()
	_ok(e.escolhidos.size() == 6, "o grupo já vem montado com 6")
	# o melhor time (30/12): vantagem primeiro, sem quem perde no tipo enquanto houver outra
	var lutam := Ginasios.guardas_da_luta(j, "fogo_1")
	var ideal: Array = e.escolhidos.duplicate()
	var sit := TimeIdeal.situacoes(e.lista, lutam)
	var boas: int = sit.values().filter(func(s): return s >= 0).size()
	var levou: int = ideal.filter(func(u): return int(sit[u]) >= 0).size()
	_ok(levou >= mini(6, boas) - 1, "só leva quem perde no tipo quando falta outra (%d de %d)" % [levou, boas])
	e.botoes.fortes.pressed.emit()
	await process_frame
	_ok(e.escolhidos != ideal and e.escolhidos.size() == 6, "Mais fortes troca o grupo")
	e.botoes.ideal.pressed.emit()
	await process_frame
	_ok(e.escolhidos == ideal, "Melhor time volta")
	var todas: Array = j.estabulo.duplicate()
	j.estabulo.assign(todas.slice(0, 3))
	var e3: EscolhaMisticos = m.ginasios_ui.tela.escolher_time()
	_ok("3 de 6 criaturas" in e3.ajuda, "com 3 criaturas, avisa: %s" % e3.ajuda)
	await _foto("ginasio_grupo_pequeno")
	e3.queue_free()
	j.estabulo.assign(todas)
	await process_frame
	await _foto("ginasio_escolher_time")
	e.queue_free()
	m._fechar_modal(m.ginasios_ui.tela)
	await process_frame
	m.ginasios_ui.abrir_painel()
	await _foto("ginasio_painel")
	for c in m.camada_modal.get_children():
		if c is TelaGinasios:
			m._fechar_modal(c)
	await process_frame
	# a luta inteira pelo caminho do jogo
	var uids: Array = Ginasios.candidatas(j).slice(0, 6).map(func(x): return x.uid)
	m.ginasios_ui.lutar("fogo_1", uids)
	await process_frame
	var tb: TelaBatalhaGinasio = null
	for c in m.camada_modal.get_children():
		if c is TelaBatalhaGinasio:
			tb = c
	_ok(tb != null and m.bloqueado, "a batalha abriu")
	if tb:
		tb.pausada = true
		await create_timer(1.6).timeout
		for i in 14:
			tb.tocar()
			tb.avancar(0.1)
		await _foto("ginasio_batalha")
		tb.b.eu().energia = 155.0
		await _foto("ginasio_carga_dupla")
		tb.b.eu().hp = 0.0
		tb.b.escolha = 6.0
		tb._abrir_escolha()
		await create_timer(0.8).timeout
		await _foto("ginasio_escolha")
		tb.trocar(1)
		_ok(tb.b.atual == 1 and tb.b.escolha <= 0.0, "o cartão manda a escolhida")
		tb.b.eu().energia = 60.0
		var foi := false
		for i in 400:  # até a guardiã preparar um golpe forte
			tb.avancar(0.05)
			if tb.b.ini_preparo > 0.0:
				foi = true
				break
		_ok(foi, "a guardiã se encolhe antes do golpe forte")
		await create_timer(tb.b.ini_preparo_total * 0.6).timeout
		_ok(tb._arte_ini.pose_esmaga.y < 0.95, "dá para ver o preparo na criatura")
		await _foto("ginasio_desvie")
		for i in 6000:
			if tb.b.estado != BatalhaGinasio.Estado.LUTANDO:
				break
			tb.tocar()
			if tb.b.pode_carregar():
				tb.carregar()
			tb.b.eu().hp = tb.b.eu().hp_max
			tb.avancar(0.05)
		await create_timer(1.6).timeout
		await _foto("ginasio_resultado")
		tb.fechou.emit()
		await process_frame
		await process_frame
		if m.ginasios_ui.tela_captura:  # a sorte trouxe uma guardiã
			m.ginasios_ui.tela_captura.sessao.desistir()
			m.ginasios_ui.tela_captura.terminou.emit("desistiu")
			await process_frame
			await process_frame
		_ok(m.ginasios_ui.tela != null, "volta para a torre")
		m._fechar_modal(m.ginasios_ui.tela)
		await process_frame
		# a guardiã vencida, Cintilante, na tela de captura
		var alvo := Ginasios.guardia_capturavel({"sp": "fumarel", "nivel": 34, "uid": ""}, rng)
		alvo.virar_cintilante(rng)
		var antes := j.estabulo.size()
		m.ginasios_ui._capturar("fogo_1", alvo)
		await _foto("ginasio_captura")
		var tc: TelaCaptura = m.ginasios_ui.tela_captura
		_ok(tc.size == Vector2(1280, 720), "a captura cobre a tela e recebe o arrasto (%s)" % tc.size)
		tc.sessao.resultado = "capturado"
		tc.terminou.emit("capturado")
		await process_frame
		await process_frame
		_ok(j.estabulo.size() == antes + 1 and alvo in j.estabulo, "a guardiã foi para o estábulo")
		_ok(m.ginasios_ui.tela_captura == null, "a tela de captura fecha")
	m.queue_free()
	await process_frame
	# quem tem save antigo escolhe a cor na primeira torre
	var velho := _jogador(20)
	velho.mundo.erase("ginasios")
	var w := await _mundo(velho, "reino_agua", Vector2i(14, 47))
	w.ginasios_ui.abrir("agua_1")
	await _foto("ginasio_escolher_cor")
	var to: TelaOrdem = null
	for c in w.camada_modal.get_children():
		if c is TelaOrdem:
			to = c
	_ok(to != null and to.sugerida == "fogo", "sugere a cor do inicial")
	if to:
		to.escolheu.emit("agua")
		await process_frame
		_ok(Ginasios.ordem(velho) == "agua", "guardou a cor")
	w.queue_free()
	await process_frame
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._abrir_escolha()
	_ok(menu._cor == "fogo", "o inicial sugere a cor")
	await _foto("ginasio_cor_no_comeco")
	menu.queue_free()
	Festas.desligada = false
