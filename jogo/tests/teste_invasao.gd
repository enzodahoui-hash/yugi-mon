extends SceneTree
## Invasão Dourada (M1): relógio de jogo, aviso, 10 minutos, onde os Alfas aparecem nos 8 mapas, baús e a tela no mundo.

const SEG := 1797811200  # uma segunda-feira
var falhas := 0
var rng := RandomNumberGenerator.new()
var mundo: Control


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_invasao.json"
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 7
	Eventos.desligado = false
	Eventos.t_teste = SEG + 3600
	_regras()
	_mapas()
	if DisplayServer.get_name() != "headless":
		await _tela()
	print("INVASAO OK" if falhas == 0 else "INVASAO %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _regras() -> void:
	var c := Invasao.cfg()
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = int(c.nivel_min) - 1
	_ok(Invasao.andar(j, 99999.0, ["reino_fogo"], "reino_fogo", rng) == "" and Invasao.fase(j) == "", "antes do nível não tem invasão")
	j.nivel = int(c.nivel_min)
	var t := SEG + 3600
	_ok(Invasao.andar(j, float(c.primeira_s) - 5.0, ["reino_fogo"], "reino_fogo", rng, t) == "", "a primeira espera 10 minutos de jogo")
	_ok(Invasao.andar(j, 10.0, ["reino_fogo"], "reino_fogo", rng, t) == "aviso", "o aviso vem antes")
	_ok(Invasao.fase(j, t) == "aviso" and Invasao.fase(j, t + 180) == "valendo" and Invasao.fase(j, t + 780) == "", "3 minutos de aviso e 10 de invasão")
	_ok(Invasao.andar(j, 1.0, ["reino_fogo"], "reino_fogo", rng, t + 180) == "comecou" and Invasao.andar(j, 1.0, ["reino_fogo"], "reino_fogo", rng, t + 181) == "", "o começo é dito uma vez só")
	var bronze := j.inventario.quantidade(String(c.bau))
	var so_baus := func(l: Array) -> Array: return l.filter(func(x): return not String(x[0]).begins_with("armadura_"))  # a peça de armadura é sorte
	_ok(so_baus.call(Invasao.venceu(j, 0)) == [[c.bau, 1]] and Invasao.venceu(j, 0).is_empty(), "cada Alfa solta 1 baú, uma vez")
	for i in range(1, int(c.quantos)):
		Invasao.venceu(j, i)
	_ok(j.inventario.quantidade(String(c.bau)) == bronze + int(c.quantos) and j.inventario.quantidade(String(c.bau_todos)) == 1, "vencer todos dá o baú melhor")
	_ok(Invasao.andar(j, 1.0, ["reino_fogo"], "reino_fogo", rng, t + 200) == "acabou", "vencidos todos, ela acaba na hora")
	# quantas cabem num dia de 5 horas de jogo
	var n := 1
	for s in 5 * 3600:
		if Invasao.andar(j, 1.0, ["reino_fogo", "reino_agua"], "reino_fogo", rng, t + 200 + s) == "aviso":
			n += 1
	_ok(n == 3, "3 por dia (saíram %d)" % n)
	_ok(Invasao.andar(j, 700.0, ["reino_fogo"], "reino_fogo", rng, t + 86400) == "aviso", "amanhã começa de novo")
	j.salvar()
	var k: Jogador = Jogador.carregar()
	_ok(Invasao.fase(k, t + 86400 + 200) == "valendo" and Invasao.vivos(k).size() == int(c.quantos), "fechar e abrir o jogo não perde a invasão")


func _mapas() -> void:
	for id in ["reino_inicial"] + Dados.reinos.reinos.keys().map(func(x): return "reino_" + String(x)):
		var j := Jogador.novo("Teste", "fogo", rng)
		j.nivel = 30
		var mapa := Mapa.carregar(id)
		for vez in 5:
			Invasao.marcar(j, id, rng, SEG)
			Invasao.espalhar(j, mapa, rng)
			var l: Array = Invasao.estado(j, SEG).alfas
			var cels: Array = l.map(func(a): return Vector2i(int(a.x), int(a.y)))
			var perto := 999.0
			for a in cels:
				for b in cels:
					if a != b:
						perto = minf(perto, Vector2(a).distance_to(Vector2(b)))
			var familias := {}
			for a in l:
				familias[a.sp] = true
				_ok(Alfa.atende(a.sp), "%s: %s pode vir" % [id, a.sp])
			_ok(l.size() == int(Invasao.cfg().quantos) and familias.size() == l.size(), "%s: %d espécies diferentes" % [id, l.size()])
			_ok(cels.all(func(c): return c.x >= 0 and not mapa.caminho(mapa.chegada, c).is_empty()), "%s: dá para chegar a pé em todos" % id)
			_ok(perto >= 8.0, "%s: ficam espalhados (%.0f casas)" % [id, perto])


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _achar(cond: Callable) -> Control:
	for i in 400:
		for c in mundo.camada_modal.get_children():
			if cond.call(c): return c
		await process_frame
	return null


func _tela() -> void:
	Engine.time_scale = 4.0
	mundo = load("res://scenes/mundo.tscn").instantiate()
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 30
	j.mundo["intro_feita"] = true
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["mapa"] = "reino_fogo"
	j.diario.batalhas = 20
	j.estabulo.clear()
	j.time_ids.clear()
	for sp in ["botinho", "granitor", "ramagal"]:
		var x := Mistico.criar(sp, 38, rng)
		j.estabulo.append(x)
		j.time_ids.append(x.uid)
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	for i in 30: await process_frame
	for i in 80:  # a conversa do nível 30
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		for k in 6: await process_frame
	mundo.invasao_ui.abrir()
	for i in 20: await process_frame
	await _print("invasao_regras")
	mundo._fechar_modal(mundo.invasao_ui.tela)
	Invasao.marcar(j, "reino_fogo", rng, Eventos.agora())
	mundo.semana_ui.atualizar()
	_ok(mundo.semana_ui._titulo.text.begins_with("Invasão em"), "o aviso do HUD conta os minutos")
	Eventos.t_teste += 200
	for i in 60: await process_frame
	var cels: Array = mundo.mapa.extras.keys().filter(func(c): return String(mundo.mapa.extras[c]).begins_with("ouro|"))
	_ok(cels.size() == 4, "os 4 Alfas dourados estão no mapa (%d)" % cels.size())
	var alvo: Vector2i = cels[0]
	mundo.pos = alvo + Vector2i(-1, 1)
	mundo.pos_vis = Vector2(mundo.pos)
	mundo.direcao = Vector2i.RIGHT
	mundo._revelar()
	for i in 700:  # os letreiros passam
		if mundo._letreiros.is_empty() and not mundo._letreiro_na_tela(): break
		await process_frame
	await _print("invasao_mapa")
	_ok(mundo._texto_dica(alvo).begins_with("[E] Enfrentar o Alfa dourado"), "a dica diz quem é")
	mundo.invasao_ui.abrir()
	for i in 20: await process_frame
	await _print("invasao_tela")
	mundo._fechar_modal(mundo.invasao_ui.tela)
	await process_frame
	mundo.interagir(alvo)
	var w: JanelaAlfa = await _achar(func(c): return c is JanelaAlfa)
	_ok(w != null, "o aviso abre antes da luta")
	for i in 20: await process_frame
	await _print("invasao_aviso")
	w.btn_lutar.pressed.emit()
	var tela: Control = await _achar(func(c): return c.get("batalha") != null)
	for i in 90: await process_frame
	await _print("invasao_luta")
	var tinha := j.inventario.quantidade("tesouro_bronze")
	while tela._tocando: await process_frame
	tela.batalha._mudar_estado(Batalha.Estado.FUGIU)  # venceu e deixou ir embora (jogador_fugiu falso)
	tela._verificar_fim()
	for i in 60: await process_frame
	await _print("invasao_fim")
	tela._sair()
	for i in 400:
		if not mundo.bloqueado: break
		await process_frame
	_ok(not mundo.bloqueado, "a luta termina e solta o mapa")
	_ok(j.inventario.quantidade("tesouro_bronze") == tinha + 1 and Invasao.vivos(j).size() == 3, "o Alfa dourado soltou o baú (vivos %d)" % Invasao.vivos(j).size())
	for i in 30: await process_frame
	_ok(not mundo.mapa.extras.has(alvo), "o vencido some do mapa")
	Eventos.t_teste += 700
	for i in 60: await process_frame
	_ok(not mundo.mapa.extras.values().any(func(v): return String(v).begins_with("ouro|")), "acabou o tempo: os outros vão embora")
