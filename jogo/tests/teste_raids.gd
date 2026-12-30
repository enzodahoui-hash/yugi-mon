extends SceneTree
## Fase H6: raids. Fendas no mapa (até 2 por reino, 1 hora, só a partir do nível 30), Pergaminho de Fenda
## (1 grátis por dia), chefe gigante por estrelas, escudo em fases, luta em
## tempo real: todo golpe tem preparo e dá para desviar, desvio perfeito do especial fere o chefe, 2ª fase nas
## 5 estrelas, limite de tempo, aprendizes com reserva e recompensas. Simula cenários para o equilíbrio.
## Com vídeo, salva o mapa com a fenda, a entrada, o aviso de desvio e o resultado.

var _premio_print: Array = []
var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


## Só as que vão e vêm: a de treino, a mítica e a lendária da semana ficam.
func _comuns(j: Jogador, mapa: String, t: int) -> Array:
	return Raids.fendas_de(j, mapa, t).filter(func(f): return not Raids.fica(f))


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_raids.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 6606
	_dados()
	_fendas()
	_pergaminho()
	_desvio()
	_batalha()
	_simular()
	if DisplayServer.get_name() != "headless" and has_method("_prints"):
		await call("_prints")
	print("RAIDS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _dados() -> void:
	for n in range(1, 6):
		var e := Raids.estrela(n)
		_checar(not e.is_empty(), "%d estrelas configuradas" % n)
		_checar(not Raids.candidatos_chefe(String(e.chefe)).is_empty(), "há chefes para %d estrelas" % n)
	_checar(int(Raids.estrela(5).fases) == 2, "5 estrelas tem 2 fases")
	_checar(Dados.itens.has("pergaminho_fenda"), "Pergaminho de Fenda nos itens")
	for id in Raids.candidatos_chefe("lendaria"):
		_checar(Dados.especies[id].raridade == "lendaria" and id != "heptarion", "lendária %s" % id)
	for id in Raids.candidatos_chefe("dragao"):
		_checar(Dados.especies[id].get("classe", "") == "dragao" and not Dados.especies[id].has("evolucao"), "dragão final %s" % id)


func _fendas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var mapa := Mapa.carregar("reino_fogo")
	var t := 1_000_000
	j.nivel = 17  # do 18 ao 29 só existe a fenda de treino (teste_treino_raid)
	_checar(not Raids.atualizar_fendas(j, mapa, rng, t) and Raids.fendas_de(j, mapa.id, t).is_empty(), "sem fendas antes do 30")
	j.nivel = 30
	_checar(Raids.atualizar_fendas(j, mapa, rng, t), "abre uma fenda no 30")
	var fs := _comuns(j, mapa.id, t)
	_checar(fs.size() == 1, "1 fenda")
	var f: Dictionary = fs[0]
	_checar(Ginasios.celula(String(f.torre)) == Vector2i(int(f.x), int(f.y)), "em cima de uma torre")
	_checar(not Raids.aberta(f, t) and Raids.aberta(f, t + 300), "5 minutos no casulo antes de abrir")
	_checar(Raids.aberta({"x": 1, "y": 1, "expira": t + 9}, t), "fenda de save antigo já nasce aberta")
	_checar(int(f.estrelas) in [1, 2], "no nível 30 só 1 ou 2 estrelas (%d)" % int(f.estrelas))
	_checar(Dados.especies.has(f.chefe), "chefe existe")
	_checar(not Raids.atualizar_fendas(j, mapa, rng, t + 60), "a próxima espera o intervalo")
	Raids.atualizar_fendas(j, mapa, rng, t + 1200)
	_checar(_comuns(j, mapa.id, t + 1200).size() == 2, "2 fendas")
	Raids.atualizar_fendas(j, mapa, rng, t + 2400)
	_checar(_comuns(j, mapa.id, t + 2400).size() == 2, "nunca mais de 2 por reino")
	var a: Dictionary = _comuns(j, mapa.id, t + 2400)[0]
	_checar(not Raids.fenda_em(j, mapa.id, Vector2i(int(a.x), int(a.y)), t + 2400).is_empty(), "acha a fenda na célula")
	_checar(_comuns(j, mapa.id, t + 3901).size() == 1, "some depois de 1 hora aberta")
	Raids.remover_fenda(j, mapa.id, a)
	_checar(Raids.fenda_em(j, mapa.id, Vector2i(int(a.x), int(a.y)), t + 2400).is_empty(), "removida ao entrar")
	var casa := Mapa.carregar("reino_inicial")
	_checar(not Raids.atualizar_fendas(j, casa, rng, t), "o Reino de Ozne não tem fendas")
	# estrelas pelo nível
	for i in 200:
		var e := Raids.sortear_estrelas(34, rng)
		_checar(e < 3, "3★ só no 35, 4★ só no 40, 5★ só no 50")
	var viu5 := false
	for i in 400:
		viu5 = viu5 or Raids.sortear_estrelas(50, rng) == 5
	_checar(viu5, "5 estrelas aparecem no 50")
	# save
	j.salvar()
	var c := Jogador.carregar()
	_checar((c.raid.fendas.get(mapa.id, []) as Array).size() == (j.raid.fendas[mapa.id] as Array).size(), "fendas no save")
	var d := j.to_dict()
	d.erase("raid")
	_checar(Jogador.from_dict(d).raid.fendas.is_empty(), "save antigo abre sem fendas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))


func _pergaminho() -> void:
	var j := Jogador.novo("Teste", "agua", rng)
	_checar(Raids.pergaminhos(j, "2026-12-13") == 1, "1 grátis por dia")
	_checar(Raids.gastar_pergaminho(j, "2026-12-13"), "usa o grátis")
	_checar(Raids.pergaminhos(j, "2026-12-13") == 0 and not Raids.gastar_pergaminho(j, "2026-12-13"), "acabou por hoje")
	j.inventario.adicionar("pergaminho_fenda", 2)
	_checar(Raids.pergaminhos(j, "2026-12-13") == 2 and Raids.gastar_pergaminho(j, "2026-12-13"), "usa da mochila")
	_checar(j.inventario.quantidade("pergaminho_fenda") == 1, "gastou 1")
	_checar(Raids.pergaminhos(j, "2026-12-14") == 2, "no dia seguinte ganha outro grátis")


## Todo golpe do chefe avisa antes e cai na hora certa; o deslize vale nos dois.
func _desvio() -> void:
	var r := _rng_fixo()
	var perdas := {}
	for modo in ["nada", "cedo", "na_hora"]:
		var b := _raid(3, 40, 0, 0, r, 12)
		b.rng.seed = 12
		var falta := -1.0
		var tipo := ""
		var hp := 0.0
		var comuns := 0
		var soma := {"bote": [], "preparo": []}
		for i in 1600:
			b.eu().hp = b.eu().hp_max
			hp = b.eu().hp
			if tipo != "":
				falta -= 0.05
				if (modo == "na_hora" and falta < 0.22) or (modo == "cedo" and falta < 0.52):
					b.esquivar(1)
			b.tick(0.05)
			for e in b.eventos:
				if e.tipo in ["bote", "preparo"]:
					_checar(float(e.s) >= (0.55 if e.tipo == "bote" else 1.2), "tempo para ver o golpe (%s, %.2f s)" % [e.tipo, e.s])
					tipo = e.tipo
					falta = e.s
				elif e.tipo == "dano" and e.em == "eu":
					_checar(tipo != "" and absf(falta) < 0.11, "o dano cai no fim do preparo (%.2f)" % falta)
					(soma[tipo] as Array).append(float(e.dano) / b.eu().hp_max)
					comuns += int(not e.forte)
					tipo = ""
			b.eventos.clear()
		for t in soma:
			perdas[modo + t] = soma[t].reduce(func(a, x): return a + x, 0.0) / maxf(1.0, soma[t].size())
		_checar(comuns > 10 and soma.preparo.size() >= 3, "bate dos dois jeitos")
		if modo != "nada":
			_checar(b.esquivas > 12, "%s: desvia de quase todos (%d)" % [modo, b.esquivas])
		_checar((b.desvios_perfeitos > 0) == (modo == "na_hora"), "perfeito é só bem na hora do especial (%s: %d)" % [modo, b.desvios_perfeitos])
	print("Desvio: golpe comum tira %d%% e cai para %d%%; especial tira %d%% e cai para %d%%" % [perdas.nadabote * 100, perdas.na_horabote * 100, perdas.nadapreparo * 100, perdas.na_horapreparo * 100])
	_checar(perdas.na_horabote < perdas.nadabote * 0.4 and perdas.na_horapreparo < perdas.nadapreparo * 0.35, "desviar diminui muito o dano dos dois")
	# deslize pedido um tiquinho cedo demais não se perde
	var b2 := _raid(1, 40, 0, 0, r, 5)
	b2._pausa = 0.0
	_checar(b2.esquivar(1), "desvia")
	var n := b2.esquivas
	b2.tick(0.6)
	_checar(b2.esquivar(-1), "o segundo fica guardado")
	b2.eventos.clear()
	b2.tick(0.4)
	_checar(b2.eventos.any(func(e): return e.tipo == "esquiva" and e.lado == -1), "e sai sozinho quando dá (%d)" % n)


## Time do jogador: 6 formas finais (raras e épicas), sem lendárias.
func _time(nivel: int, r: RandomNumberGenerator) -> Array[Mistico]:
	var ops := Raids.candidatos_chefe("final")
	var t: Array[Mistico] = []
	for i in 6:
		var m := Mistico.criar(String(ops[r.randi_range(0, ops.size() - 1)]), nivel, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _raid(est: int, nivel: int, n_aprendizes: int, posto: int, r: RandomNumberGenerator, semente: int) -> LutaRaid:
	var t := _time(nivel, r)
	var f := {"estrelas": est, "chefe": Raids.escolher_chefe(est, "", r)}
	var ajuda: Array = []
	for k in n_aprendizes:
		var a := Aprendizes.novo(["iris", "nara", "otto"][k])
		a.posto = posto
		var j := Jogador.new()
		j.nivel = nivel
		var copias: Array = _time(nivel, r).slice(0, 3).map(func(m): return Aprendizes.mistico_de_batalha(j, a, m))
		ajuda.append([copias[0], Aprendizes.info_batalha(a), copias.slice(1)])
	return LutaRaid.new(t, Raids.criar_chefe(f, nivel, 6 + n_aprendizes, r), Raids.info(f), semente, ajuda)


func _batalha() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var b := _raid(4, 45, 3, 2, r, 3)
	_checar(b.proprios().size() == 6 and b.aliados.size() == 3 and b.escudo > 0.0, "6 seus, 3 aprendizes e o chefe com escudo")
	# um por vez: só a primeira apanha
	b.tick(12.0 / 60.0)
	for i in 200:
		b.tick(0.05)
		if b.escolha > 0.0 or b.estado != BatalhaGinasio.Estado.LUTANDO:
			break
	_checar(range(1, 6).all(func(i): return b.time[i].hp == b.time[i].hp_max), "uma criatura por vez")
	_checar(b.dano_aprendizes > 0 and b.dano_jogador == 0, "os aprendizes batem sozinhos")
	# o escudo absorve antes da vida e volta em 60% e 30%
	var e := _raid(4, 45, 0, 0, r, 3)
	var hp0: float = e.ini().hp
	var esc0: float = e.escudo
	e._ferir_guarda([10.0, 1.0], false)
	_checar(e.ini().hp == hp0 and e.escudo == esc0 - 10.0, "o escudo protege a vida")
	e.escudo = 0.0
	e._ferir_guarda([hp0 * 0.41, 1.0], false)
	_checar(e.escudo > 0.0, "volta em 60%")
	# desvio perfeito: racha o escudo; sem escudo, fere sem derrubar
	esc0 = e.escudo
	e._contragolpe()
	_checar(e.escudo < esc0, "o contragolpe racha o escudo")
	e.escudo = 0.0
	e.ini().hp = 3.0
	e._contragolpe()
	_checar(e.ini().hp >= 1.0 and not e.venceu(), "mas não derruba sozinho")
	# 2ª fase
	var b5 := _raid(5, 50, 0, 0, r, 5)
	b5.escudo = 0.0
	b5._ferir_guarda([1e9, 1.0], true)
	_checar(b5.fase == 2 and b5.ini().hp == b5.ini().hp_max and not b5.venceu(), "5★: volta para a 2ª fase")
	b5.escudo = 0.0
	b5._ferir_guarda([1e9, 1.0], true)
	_checar(b5.venceu(), "vence na 2ª fase")
	# tempo
	var bt := _raid(1, 40, 0, 0, r, 6)
	bt.restante = 0.01
	bt._pausa = 0.0
	bt.tick(0.05)
	_checar(bt.estado == BatalhaGinasio.Estado.DERROTA, "acabou o tempo: a raid falha")
	# reserva do aprendiz
	var br := _raid(1, 40, 1, 0, r, 7)
	br.aliados[0].l.hp = 0.0
	br._reserva(br.aliados[0])
	_checar(not br.aliados[0].l.caiu() and br.usado_por["iris"] == br.aliados[0].l.m.uid, "a reserva entra e fica registrada")
	# Supremo do posto Mago, 1 vez por raid
	var bm := _raid(2, 50, 1, 3, r, 8)
	var vezes := 0
	for i in 500:
		bm.eu().hp = bm.eu().hp_max
		bm.aliados[0].l.hp = bm.aliados[0].l.hp_max
		bm.ini().hp = bm.ini().hp_max
		bm.tick(0.05)
		vezes += bm.eventos.filter(func(x): return x.tipo == "supremo").size()
		bm.eventos.clear()
	_checar(vezes == 1, "aprendiz Mago usa o Supremo só 1 vez (%d)" % vezes)
	# Árvore Arcana: dano a mais e Último Fôlego
	var ba := _raid(1, 40, 0, 0, r, 9)
	var gr: Dictionary = ba.eu().rapido
	var normal: float = ba._dano_com(ba.eu(), ba.ini(), gr, 100.0, 1.0)[0]
	ba.talentos = {"dano_" + String(gr.elemento): 0.5, "ultimo_folego": 1.0}
	_checar(float(ba._dano_com(ba.eu(), ba.ini(), gr, 100.0, 1.0)[0]) > normal * 1.4, "o talento de dano vale")
	_checar(ba._segurar(1e9) == ba.eu().hp - 1.0 and ba._segurar(1e9) == 1e9, "Último Fôlego uma vez")
	# caídas
	ba.time[0].hp = 0.0
	ba.guardar_caidas()
	_checar(ba.time[0].m.caido() and not ba.time[1].m.caido(), "quem caiu espera uma poção")
	# resultado e recompensas
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 40
	var a := Aprendizes.novo("iris")
	j.aprendizes.append(a)
	var bw := _raid(1, 40, 0, 0, r, 9)
	bw._acabar(true)
	bw.desvios_perfeitos = 2
	var po := j.inventario.quantidade("po_arcano")
	var txt := Raids.aplicar_resultado(j, {"estrelas": 1, "chefe": bw.chefe.especie_id}, bw, [a], rng)
	_checar(j.inventario.quantidade("po_arcano") > po and int(j.raid.vencidas) == 1 and int(j.raid.perfeitos) == 2, "recompensas e contadores")
	_checar(int(a.raids) == 1 and int(a.batalhas) == 1, "o aprendiz conta a raid")
	_checar(not txt.any(func(x): return String(x).contains("em breve")), "a captura já existe (H7): sem 'em breve'")
	# F4: a 1ª derrota do dia devolve o pergaminho; F5: a mítica cansa 8% por derrota, até 40%
	var bl := _raid(1, 40, 0, 0, r, 10)
	bl._acabar(false)
	var pg := j.inventario.quantidade("pergaminho_fenda")
	Raids.aplicar_resultado(j, {"estrelas": 1, "chefe": bl.chefe.especie_id}, bl, [], rng)
	_checar(j.inventario.quantidade("pergaminho_fenda") == pg + 1, "a primeira derrota do dia devolve o pergaminho")
	var fm := {"estrelas": 5, "chefe": "zenitar", "mitica": true}
	var cheio := Raids.criar_chefe(fm, 40, 9, _rng_fixo()).hp_max
	var p0 := RaidChance.chance(fm, bl.proprios(), [])
	for i in 7:
		Raids.aplicar_resultado(j, fm, bl, [], rng)
	_checar(j.inventario.quantidade("pergaminho_fenda") == pg + 1, "as outras não")
	fm["perdas"] = Raids.perdas_mitica(j)
	_checar(int(fm.perdas) == 7 and is_equal_approx(Raids.cansaco(7), 0.4), "o cansaço para em 40%")
	var cansado := Raids.criar_chefe(fm, 40, 9, _rng_fixo()).hp_max
	_checar(absf(cansado / float(cheio) - 0.6) < 0.02, "e tira vida do chefe (%d de %d)" % [cansado, cheio])
	_checar(RaidChance.chance(fm, bl.proprios(), []) > p0, "a chance mostrada sobe junto")
	_checar(Raids.perdas_mitica(j, Raids.agora() + 8 * 86400) == 0, "na outra semana ele volta inteiro")
	# painel do fim: o que aumentou vira ícone, o resto continua em texto
	var antes_p := PremioRaid.retrato(j)
	var txt_p := Raids.aplicar_resultado(j, {"estrelas": 4, "chefe": bw.chefe.especie_id, "elemento": "fogo"}, bw, [], rng)
	var g := PremioRaid.ganhos(antes_p, PremioRaid.retrato(j))
	_checar(g.any(func(x): return x[0] == "aco" and int(x[1]) == 4 * int(Raids.dados().recompensas.aco_por_estrela)), "o painel conta o Aço ganho")
	_checar(g.any(func(x): return String(x[0]).begins_with("frag_")) and g.any(func(x): return x[0] == "po_arcano"), "e os fragmentos e o Pó")
	_checar(not PremioRaid.linhas(txt_p).any(func(x): return String(x).begins_with("Raid vencida!")), "sem repetir em texto")
	_premio_print = [g, ["Capturado: Embersire, PM 2.410!"] + txt_p]


## Cenários de equilíbrio (100 raids cada). Os dois últimos números: chance de desviar do golpe comum e do especial.
func _simular() -> void:
	var cenarios := [
		["1★ sozinho, nv 32", 1, 32, 0, 0, 0.35, 0.6],
		["2★ sozinho, nv 35", 2, 35, 0, 0, 0.35, 0.6],
		["3★ sozinho, nv 40", 3, 40, 0, 0, 0.35, 0.6],
		["4★ sozinho, nv 45", 4, 45, 0, 0, 0.35, 0.6],
		["4★ sozinho, nv 45, sem desviar", 4, 45, 0, 0, 0.0, 0.0],
		["4★ sozinho, nv 45, desviando de tudo", 4, 45, 0, 0, 1.0, 1.0],
		["4★ + 3 Adeptos, nv 45", 4, 45, 3, 2, 0.35, 0.6],
		["4★ + 3 Adeptos, nv 50", 4, 50, 3, 2, 0.35, 0.6],
		["5★ + 3 Magos, nv 50", 5, 50, 3, 3, 0.35, 0.6],
	]
	var res := {}
	for c in cenarios:
		var v := 0
		var rod := 0
		for i in 100:
			var r := RandomNumberGenerator.new()
			r.seed = 5000 + i
			var b := _raid(c[1], c[2], c[3], c[4], r, i)
			b.jogar_sozinha(c[5], c[6], r)
			v += int(b.venceu())
			rod += b.segundos()
		res[c[0]] = v
		print("Raid %s: vitória %d%% · %d s" % [c[0], v, rod / 100])
	_checar(res["4★ sozinho, nv 45"] > 0, "4★ dá para vencer sozinho")
	_checar(res["4★ + 3 Adeptos, nv 45"] > res["4★ sozinho, nv 45"], "aprendizes ajudam")
	_checar(res["4★ sozinho, nv 45"] >= res["4★ sozinho, nv 45, sem desviar"], "desviar ajuda")
	_checar(res["4★ sozinho, nv 45, desviando de tudo"] >= res["4★ sozinho, nv 45, sem desviar"] + 10, "desviar tudo muda a luta")


# ---------------------------------------------------------------- prints

func _prints() -> void:
	Config.caminho = "user://teste_config_raids.cfg"
	Config.recarregar()
	var pr := PremioRaid.new()
	pr.montar(_premio_print[0], _premio_print[1], 4)
	root.add_child(pr)
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/raid_premio.png")
	_checar(pr.btn.get_global_rect().end.y < 720, "o painel cabe na tela")
	pr.free()
	# o mapa do reino com a fenda, revelado em volta dela
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 45
	for id in ["brasoberano", "glaciomar", "silvanteon", "monturrak", "ciclonarca", "nevascor", "mangrakor"]:
		j.adicionar_mistico(Mistico.criar(id, 45, rng))
	j.time_ids = [j.estabulo[1].uid, j.estabulo[2].uid, j.estabulo[3].uid]
	j.aprendizes_candidatos = ["iris"]
	Aprendizes.escolher(j, "iris")
	Aprendizes.emprestar(j, "iris", j.estabulo[6].uid, 0)
	Aprendizes.emprestar(j, "iris", j.estabulo[7].uid, 0)
	j.aprendizes[0].posto = 2
	var mapa := Mapa.carregar("reino_fogo")
	var t := Raids.agora()
	Raids.atualizar_fendas(j, mapa, rng, t)
	var f: Dictionary = Raids.fendas_de(j, mapa.id, t)[0]
	f.estrelas = 4
	f.chefe = Raids.escolher_chefe(4, "fogo", rng)
	j.mundo.mapa = "reino_fogo"
	j.mundo.x = int(f.x)
	j.mundo.y = int(f.y) + 2
	j.mundo.tutorial_visto = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true  # sem a Diretora no meio do print
	root.add_child(cena)
	for i in 10:
		await process_frame
	cena.revelado.fill(1)
	cena.direcao = Vector2i.UP
	await _print("raid_fenda_mapa")
	# a entrada (escolha dos 6)
	var ent := TelaEntradaRaid.new()
	ent.jogador = j
	ent.fenda = f
	root.add_child(ent)
	await _print("raid_entrada")
	var uids := ent.escolhidos.duplicate()
	ent.queue_free()
	cena.queue_free()
	# a batalha: formação, aviso de desvio, perfeito e fim
	var time_raid: Array[Mistico] = []
	for uid in uids:
		time_raid.append(j.buscar(uid))
	var a: Dictionary = j.aprendizes[0]
	var ms := Aprendizes.misticos_de_raid(j, a)
	var chefe := Raids.criar_chefe(f, 45, 7, rng)
	var tela := TelaRaid.new()
	tela.time = time_raid
	tela.chefe = chefe
	tela.info = Raids.info(f)
	tela.ajuda = [[ms[0], Aprendizes.info_batalha(a), ms.slice(1)]]
	tela.reino = "fogo"
	tela.licao = true
	tela.semente = 21
	tela.pausada = true
	root.add_child(tela)
	await create_timer(1.2).timeout
	await _print("raid_batalha")
	var b := tela.luta()
	# o dedo: pouco não vale, passou do ponto vale uma vez, e a volta sem levantar o dedo vale outra
	b._pausa = 0.0
	_dedo(tela, true, 600)
	_mover(tela, 600, 618)
	_checar(_deslizes(b) == 0 and tela._puxa > 0.4, "a criatura se inclina junto com o dedo")
	_mover(tela, 618, 640)
	_mover(tela, 640, 700)
	_checar(_deslizes(b) == 1, "um deslize, um desvio (%d)" % _deslizes(b))
	for i in 30:
		tela.avancar(0.05)
		b.eu().hp = b.eu().hp_max
	_mover(tela, 700, 690)
	_mover(tela, 690, 640)
	_checar(_deslizes(b) == 1, "voltar o dedo desvia de novo (%d)" % _deslizes(b))
	_dedo(tela, false, 640)
	_checar(not tela._segurando, "soltar para de atacar")
	for i in 30:
		tela.avancar(0.05)
		b.eu().hp = b.eu().hp_max
	b.restante = b.tempo_total()
	var viu := {}
	for i in 900:
		tela.avancar(1.0 / 30.0)
		b.eu().hp = maxf(b.eu().hp, b.eu().hp_max * 0.5)
		await process_frame
		if b._ini_bote and b._ini_t < 0.12 and not viu.has("bote"):
			viu["bote"] = true
			await _print("raid_golpe")
			_checar(b.esquivar(1), "dá para deslizar no golpe comum")
			tela.avancar(0.01)
			var foi := 0.0
			var ate := Time.get_ticks_msec() + 900
			while foi <= 25.0 and Time.get_ticks_msec() < ate:
				await process_frame
				foi = maxf(foi, absf(tela._passo))
			_checar(foi > 25.0, "a criatura sai do lugar (%.0f px)" % foi)
			await _print("raid_desvio")
		if b.ini_preparo > 0.0 and b.ini_preparo < 0.6 and not viu.has("preparo"):
			viu["preparo"] = true
			_checar(is_instance_valid(tela._faixa), "o especial diz o nome")
			await _print("raid_especial")
		if viu.size() == 2:
			break
	_checar(viu.size() == 2, "o chefe bate dos dois jeitos")
	b.fase = b.fases
	b.escudo = 0.0
	b._ferir_guarda([1e9, 1.0], true)
	tela.avancar(0.01)
	await create_timer(1.8).timeout
	await _print("raid_fim")
	_checar(b.venceu(), "o chefe cai")
	tela.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


## Desvios pedidos desde o último quadro da tela.
func _deslizes(b: LutaRaid) -> int:
	return b.eventos.filter(func(e): return e.tipo == "esquiva").size()


func _dedo(tela: Control, baixo: bool, x: float) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = baixo
	e.position = Vector2(x, 300)
	tela._gui_input(e)


func _mover(tela: Control, de: float, para: float) -> void:
	var e := InputEventMouseMotion.new()
	e.position = Vector2(para, 300)
	e.relative = Vector2(para - de, 0)
	e.velocity = e.relative * 60.0
	tela._gui_input(e)


func _rng_fixo() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	return r
