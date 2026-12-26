extends SceneTree
## Placar das Ordens (F9): pontos por hora de torre, o que o jogador soma, o fecho de domingo com Lumes, o recado de quem
## toma a torre e os 50% a mais de quem retoma. Mede em que lugar a Ordem fica conforme o quanto o jogador ajuda.

const SEG := 1797811200  # uma segunda-feira
var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _jogador(semente: int) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 30
	for k in 8:
		j.estabulo.append(Mistico.criar(["brasalim", "botinho", "granitor", "ramagal"][k % 4], 30, rng))
	Ginasios.estado(j).semente = semente
	Ginasios.escolher_ordem(j, "agua")
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_placar.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 11
	_regras()
	_retomar()
	if DisplayServer.get_name() == "headless":
		_semanas()
	else:
		await _prints()
	Ginasios.agora_falso = 0
	print("PLACAR DAS ORDENS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras() -> void:
	var j := _jogador(1)
	Ginasios.avancar(j, SEG)
	var tot := 0
	for x in PlacarOrdens.tabela(j, SEG):
		tot += int(x.torres)
	_ok(tot == 35 and PlacarOrdens.tabela(j, SEG).size() == 7, "o placar conta todas as torres dos reinos (%d)" % tot)
	Ginasios.avancar(j, SEG + 10 * 3600)
	tot = 0
	for x in PlacarOrdens.tabela(j, SEG + 10 * 3600):
		tot += int(x.pontos)
	_ok(tot >= 343 and tot <= 350, "35 torres, 10 horas: 350 pontos (%d)" % tot)
	PlacarOrdens.tomou(j, SEG + 36000)
	PlacarOrdens.defendeu(j, SEG + 36000)
	_ok(PlacarOrdens.ajuda(j, SEG + 36000) == 6, "tomar torre vale 5 e segurar ataque vale 1")
	# domingo à noite
	for k in 10:
		PlacarOrdens.tomou(j, SEG + 86400)
	PlacarOrdens._somar(j, "agua", 5000, SEG + 86400)
	var antes := Ginasios.lumes(j)
	PlacarOrdens.fechar(j, SEG + 7 * 86400 - 5)
	_ok(PlacarOrdens.estado(j).ult.is_empty(), "antes da meia-noite de domingo não fecha")
	PlacarOrdens.fechar(j, SEG + 7 * 86400 + 5)
	var u: Dictionary = PlacarOrdens.estado(j).ult
	_ok(u.get("ordem", "") == "agua" and int(u.lumes) == 150 and Ginasios.lumes(j) == antes + 150, "a sua Ordem venceu: 150 Lumes")
	PlacarOrdens.fechar(j, SEG + 7 * 86400 + 60)
	_ok(Ginasios.lumes(j) == antes + 150 and int(PlacarOrdens.estado(j).vitorias) == 1, "paga uma vez só")
	_ok(PlacarOrdens.ajuda(j, SEG + 8 * 86400) == 0, "semana nova começa do zero")
	# quem não ajudou não recebe
	j = _jogador(2)
	PlacarOrdens._somar(j, "agua", 5000, SEG)
	antes = Ginasios.lumes(j)
	PlacarOrdens.fechar(j, SEG + 30 * 86400)
	_ok(Ginasios.lumes(j) == antes and int(PlacarOrdens.estado(j).ult.lugar) == 1, "sem ajuda, sem Lumes")
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(int(PlacarOrdens.estado(j).ult.lugar) == 1 and PlacarOrdens.tabela(j, SEG + 30 * 86400).size() == 7, "volta do save")


func _retomar() -> void:
	var j := _jogador(3)
	Ginasios.avancar(j, SEG)
	var id := String(Ginasios.torres_do_mapa("reino_fogo")[0].id)
	var tr := Ginasios.torre(j, id, SEG)
	tr.guardas = []
	tr.ordem = ""
	_ok(Ginasios.colocar(j, id, j.estabulo[1], SEG) == "", "guardiã na torre")
	var t := SEG
	while not Ginasios.minha_guarda(tr).is_empty() and t < SEG + 5 * 86400:
		t += 600
		Ginasios.avancar(j, t)
	var r := PlacarOrdens.recado(j, id, t)
	_ok(not r.is_empty() and String(r.mago) != "" and not String(r.fala).contains("{"), "quem tomou deixa recado")
	_ok(PlacarOrdens.recados(j, t).size() == 1 and PlacarOrdens.recado(j, id, t + 25 * 3600).is_empty(), "o recado vale 24 horas")
	var antes := Ginasios.lumes(j)
	Ginasios.estado(j).lumes_dia = -1
	var res := Ginasios.fim_da_luta(j, id, tr.guardas.duplicate().map(func(g):
		g.animo = 1.0
		return g), j.estabulo.slice(0, 3), true, rng, t + 60)
	_ok(res.tomou and String(res.textos[0]).begins_with("Retomada!") and Ginasios.lumes(j) == antes + 15, "retomar paga 15 Lumes em vez de 10 (%s)" % str(res.textos[0]))
	_ok(PlacarOrdens.recados(j, t + 60).is_empty(), "o recado some depois da retomada")
	Ginasios.colocar(j, id, j.estabulo[2], t + 120)
	var g := Ginasios.minha_guarda(tr)
	_ok(Ginasios.lumes_ao_voltar(j, g, t + 120 + 5 * 3600) == 90, "e a guarda traz 90 Lumes em 5 horas, não 60")


## Uma sessão por dia: `n` torres derrubadas e uma criatura em cada, até o limite.
func _semanas() -> void:
	var lug := {}
	for n in [0, 3, 8, 15]:
		var l: Array = []
		var pts := 0
		for s in 6:
			var j := _jogador(100 + s * 7 + n)
			var t := SEG
			for d in 7:
				t = SEG + d * 86400 + 19 * 3600
				Ginasios.avancar(j, t)
				var ids: Array = Ginasios.estado(j).torres.keys().filter(func(x): return String(Ginasios.estado(j).torres[x].ordem) != "agua")
				for k in mini(n, ids.size()):
					var tr := Ginasios.torre(j, ids[k], t)
					tr.guardas = []
					tr.ordem = ""
					PlacarOrdens.tomou(j, t)
					var livres := Ginasios.candidatas(j)
					if not livres.is_empty():
						Ginasios.colocar(j, ids[k], livres[0], t)
			Ginasios.avancar(j, SEG + 7 * 86400 - 60)
			l.append(PlacarOrdens.lugar(j, SEG + 7 * 86400 - 60))
			pts += PlacarOrdens.ajuda(j, SEG + 7 * 86400 - 60)
			if s == 0 and n == 0:
				print("  tabela sem ajuda: ", PlacarOrdens.tabela(j, SEG + 7 * 86400 - 60).map(func(x): return x.pontos))
		l.sort()
		lug[n] = l
		print("  %d torres por dia: %d pontos do jogador, lugares %s" % [n, pts / 6, str(l)])
	_ok(lug[0].reduce(func(a, b): return a + b) > lug[8].reduce(func(a, b): return a + b), "ajudar melhora o lugar")
	_ok(lug[15].count(1) >= 4, "quem joga muito leva a Ordem ao 1º lugar")
	_ok(lug[3].count(1) <= 4, "vencer não vem de graça")


func _prints() -> void:
	var j := _jogador(5)
	var t := SEG + 3 * 86400 + 5 * 3600
	Ginasios.agora_falso = t
	Ginasios.avancar(j, SEG)
	Ginasios.avancar(j, t)
	for k in 4:
		PlacarOrdens.tomou(j, t)
	PlacarOrdens.estado(j).ult = {"sem": 1, "ordem": "neve", "pontos": 912, "lugar": 3, "ajuda": 80, "lumes": 40}
	var ts := Ginasios.torres_do_mapa("reino_fogo") + Ginasios.torres_do_mapa("reino_agua")
	for k in 3:
		var id := String(ts[k * 2].id)
		Ginasios.torre(j, id, t).ordem = ["fogo", "neve", "pantano"][k]
		PlacarOrdens.anotar_queda(j, id, ["Marisol", "Zeno", "Tainá"][k], ["fogo", "neve", "pantano"][k], j.estabulo[k], t - 3600 * (k * 7 + 1))
	var tela := TelaPlacarOrdens.new()
	tela.jogador = j
	tela.mapa_id = "reino_fogo"
	root.add_child(tela)
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("res://prints/placar_ordens.png")
	_ok(tela.botoes.size() == 2, "dá para ir até as torres deste reino")
	tela.queue_free()
	var tt := TelaTorre.new()
	tt.jogador = j
	tt.id = String(ts[0].id)
	tt.mapa_id = "reino_fogo"
	root.add_child(tt)
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("res://prints/placar_recado_torre.png")
