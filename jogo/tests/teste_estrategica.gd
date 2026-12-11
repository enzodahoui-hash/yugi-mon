extends SceneTree
## Batalha estratégica 3x3: regras (ordem por velocidade, alcance, posição), 300 batalhas
## simuladas e, com janela, prints da tela (formação, arena, escolha de alvo, golpe, fim).

var falhas := 0
var tela: Control


func _initialize() -> void:
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var modo: Dictionary = _ler_modos().modos.mago
	_checar(modo.tipo == "estrategica" and int(modo.max_rodadas) == 15, "modo mago vem de modos_batalha.json")

	# ordem por velocidade e formação padrão
	var t: Array[Mistico] = [Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng), Mistico.criar("brasalim", 15, rng)]
	var e: Array[Mistico] = [Mistico.criar("lodrako", 15, rng), Mistico.criar("gelino", 15, rng), Mistico.criar("marevoa", 15, rng)]
	var b := BatalhaEstrategica.new(t, e, modo, 3)
	_checar(b.casa[t[0]] == Vector2i(0, 1) and b.casa[t[2]] == Vector2i(2, 1), "formação padrão: frente, meio, trás")
	b.comecar()
	var vels: Array = []
	for m in b.ordem_rodada:
		vels.append(m.vel)
	var ordenado := vels.duplicate()
	ordenado.sort()
	ordenado.reverse()
	_checar(vels == ordenado and b.ordem_rodada.size() == 6, "ordem da rodada pela velocidade dos 6")
	# alcance: corpo a corpo só a coluna da frente; distância alcança todos
	var corpo := "faisca_ligeira"
	var longe := "brasa_arremessada"
	_checar(b.alvos_validos(t[2], corpo) == [e[0]], "corpo a corpo só alcança a frente")
	_checar(b.alvos_validos(t[2], longe).size() == 3, "à distância alcança os 3")
	e[0].hp = 0
	_checar(b.alvos_validos(t[2], corpo) == [e[1]], "com a frente vazia, o corpo a corpo alcança o meio")
	e[0].hp = e[0].hp_max
	# posição: trás recebe menos dano
	var d_frente := b.dano_estimado(t[1], e[0], longe)
	b.casa[e[0]] = Vector2i(2, 0)
	var d_tras := b.dano_estimado(t[1], e[0], longe)
	_checar(d_tras < d_frente, "trás recebe menos dano (%d < %d)" % [d_tras, d_frente])
	b.casa[e[0]] = Vector2i(0, 1)
	# mover gasta a ação
	if b.pode_agir():
		var quem := b.atual
		var de: Vector2i = b.casa[quem]
		var para := Vector2i(de.x, 0 if de.y != 0 else 2)
		_checar(b.jogador_mover(para) and b.casa[quem] == para and b.atual != quem, "mover troca a casa e passa a vez")

	_testar_sinergias(rng, modo)
	_testar_convergencia(rng, modo)

	# 300 batalhas simuladas (mesma IA dos dois lados)
	var ids: Array = Dados.especies.keys()
	var res := {}
	var rodadas := 0
	var convs := 0
	for i in 300:
		var tj: Array[Mistico] = []
		var ti: Array[Mistico] = []
		for k in 3:
			tj.append(Mistico.criar(ids[rng.randi_range(0, ids.size() - 1)], 15, rng))
			ti.append(Mistico.criar(ids[rng.randi_range(0, ids.size() - 1)], 15, rng))
			tj[k].sortear_golpes(rng)
			ti[k].sortear_golpes(rng)
		var bs := BatalhaEstrategica.new(tj, ti, modo, i)
		bs.comecar()
		var passos := 0
		while bs.pode_agir() and passos < 400:
			bs.acao_automatica()
			passos += 1
		var fim: String = Batalha.Estado.keys()[bs.estado]
		res[fim] = res.get(fim, 0) + 1
		rodadas += bs.rodada
		convs += bs.convergencias_feitas
		_checar(bs.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "batalha %d terminou" % i)
	print("Estratégica, 300 batalhas (IA x IA, times sorteados nv 15): %s · média de %.1f rodadas · %.2f Convergências por batalha" % [res, rodadas / 300.0, convs / 300.0])

	_testar_cartas(rng, modo)
	_simular_mago(modo)
	if DisplayServer.get_name() != "headless":
		await _prints(rng, modo)
	print("ESTRATEGICA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _prints(rng: RandomNumberGenerator, modo: Dictionary) -> void:
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	var t: Array[Mistico] = [Mistico.criar("brasarion", 16, rng), Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng)]
	for m in t:
		j.adicionar_mistico(m)
	var e: Array[Mistico] = [Mistico.criar("basaltor", 15, rng), Mistico.criar("gelino", 15, rng), Mistico.criar("ondaris", 15, rng)]
	tela = TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = t
	tela.time_inimigo = e
	tela.modo = modo
	tela.nome_adversario = "Treinadora Vela"
	tela.deck_inimigo = Modos.adversario("treinadora_vela").deck
	j.deck = Dados.config_cartas.deck_inicial_teste.duplicate()
	root.add_child(tela)
	for i in 20:
		await process_frame
	await _print("formacao")
	# arrasta o 1º Místico para a frente de cima (troca de casa na formação)
	tela.mover_na_formacao(t[2], Vector2i(0, 0))
	tela.comecar_luta()
	for i in 40:
		await process_frame
	await _esperar_livre()
	await _print("arena")
	if tela.batalha.carta_atual != "":
		tela._alternar_carta()
		for i in 10:
			await process_frame
		await _print("carta")
		tela._alternar_carta()
	# escolhe um golpe à distância e mostra os alvos com a efetividade
	var b: BatalhaEstrategica = tela.batalha
	if b.pode_agir():
		tela.escolher_golpe(0)
		for i in 10:
			await process_frame
		await _print("alvo")
		var alvos := b.alvos_validos(b.atual, b.atual.golpes[0])
		tela.clicar_alvo(alvos[0])
		# print no meio do golpe
		var lim := Time.get_ticks_msec() + 4000
		while not tela.no_impacto and Time.get_ticks_msec() < lim:
			await process_frame
		await _print("golpe")
	# Convergência (medidor cheio) e o clima que ela deixa
	await _esperar_livre()
	var g2 := 0
	while not b.pode_agir() and g2 < 50:
		await _esperar_livre()
		g2 += 1
		await process_frame
	if b.pode_agir() and b.vivos(b.time).size() >= 3:
		b.medidor[false] = 100
		tela._agir(func(): b.jogador_convergencia())
		var lim2 := Time.get_ticks_msec() + 8000
		while not tela.conv_no_pico and Time.get_ticks_msec() < lim2:
			await process_frame
		await _print("convergencia")
		await _esperar_livre()
		for i in 30:
			await process_frame
		await _print("clima")
	# joga até o fim no automático e mostra o resultado
	var guarda := 0
	while not b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA] and guarda < 200:
		await _esperar_livre()
		if b.pode_agir():
			tela.jogar_automatico()
		guarda += 1
		await process_frame
	await _esperar_livre()
	for i in 30:
		await process_frame
	await _print("fim")
	_checar(b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "a batalha na tela chegou ao fim")
	Engine.time_scale = 1.0
	tela.queue_free()
	await _prints_assinaturas(rng, modo)


## Uma batalha por assinatura, com um time dos elementos dela; print no pico do golpe.
func _prints_assinaturas(rng: RandomNumberGenerator, modo: Dictionary) -> void:
	var por_el := {}
	for id in Dados.especies:
		var el := String(Dados.especies[id].elementos[0])
		if not por_el.has(el):
			por_el[el] = id
	var feitas := 0
	for c in BatalhaEstrategica.dados_conv().convergencias:
		if not c.assinatura:
			continue
		var j := Jogador.novo("Aprendiz", "fogo", rng)
		var t: Array[Mistico] = []
		for el in c.elementos:
			t.append(Mistico.criar(String(por_el[el]), 30, rng))
		var e: Array[Mistico] = [Mistico.criar("granitor", 12, rng), Mistico.criar("gelino", 12, rng), Mistico.criar("lodrako", 12, rng)]
		tela = TelaEstrategica.new()
		tela.jogador = j
		tela.time_jogador = t
		tela.time_inimigo = e
		tela.modo = modo
		tela.nome_adversario = "Treinadora Vela"
		root.add_child(tela)
		for i in 5:
			await process_frame
		tela.comecar_luta()
		var b: BatalhaEstrategica = tela.batalha
		var guarda := 0
		while not b.pode_agir() and guarda < 30:
			await _esperar_livre()
			await process_frame
			guarda += 1
		await _esperar_livre()
		for m in t + e:
			m.hp = m.hp_max
		b.medidor[false] = 100
		_checar(b.convergencia_de(false).nome == c.nome, "time certo para %s" % c.nome)
		tela._agir(func(): b.jogador_convergencia())
		var lim := Time.get_ticks_msec() + 8000
		while not tela.conv_no_pico and Time.get_ticks_msec() < lim:
			await process_frame
		await _print("assinatura_" + String(c.id).trim_prefix("conv_"))
		feitas += 1
		await _esperar_livre()
		Engine.time_scale = 1.0
		tela.queue_free()
		await process_frame
	_checar(feitas == 12, "12 prints de assinatura (%d)" % feitas)


func _testar_convergencia(rng: RandomNumberGenerator, modo: Dictionary) -> void:
	var d := BatalhaEstrategica.dados_conv()
	var nomes := {}
	var assin := 0
	for c in d.convergencias:
		nomes[c.nome] = true
		assin += 1 if c.assinatura else 0
	_checar(d.convergencias.size() == 84 and nomes.size() == 84 and assin == 12, "84 Convergências com nomes diferentes e 12 assinaturas")
	_checar(d.climas.size() == 7, "7 climas")
	var t: Array[Mistico] = [Mistico.criar("brasalim", 15, rng), Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng)]
	var e: Array[Mistico] = [Mistico.criar("gelino", 15, rng), Mistico.criar("ondaris", 15, rng), Mistico.criar("lodrako", 15, rng)]
	var b := BatalhaEstrategica.new(t, e, modo, 5)
	var conv := b.convergencia_de(false)
	_checar(conv.get("nome", "") == "Erupção Celeste" and conv.clima == "calor", "fogo+pedra+vento = Erupção Celeste, deixa Calor: %s" % conv.get("nome", "?"))
	b.comecar()
	_checar(not b.pode_convergir(false), "medidor vazio não libera a Convergência")
	# o medidor enche com acertos
	var antes := int(b.medidor[false])
	b._usar_golpe(t[0], e[1], _golpe_de("fogo"), true)
	_checar(int(b.medidor[false]) > antes, "acerto enche o medidor (%d)" % b.medidor[false])
	for m in e:
		m.hp = m.hp_max
	b.medidor[false] = 100
	_checar(b.pode_convergir(false), "medidor cheio + 3 de pé libera a Convergência")
	var gf := _golpe_de("fogo")
	var sem_clima := b.dano_estimado(t[0], e[0], gf)
	# força a vez do jogador para usar a Convergência
	while not b.pode_agir() and not b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		b._proxima_vez()
	var hps: Array = e.map(func(m): return m.hp)
	b.medidor[false] = 100
	_checar(b.jogador_convergencia(), "Convergência usada")
	var todos := true
	for i in e.size():
		todos = todos and e[i].hp < hps[i]
	_checar(todos, "a Convergência acerta os 3 inimigos")
	_checar(int(b.medidor[false]) < 100 and b.clima == "calor", "medidor zera e o clima vira Calor")
	_checar(b.dano_estimado(t[0], e[0], gf) > sem_clima, "no Calor o fogo bate mais forte")
	t[1].hp = 0
	b.medidor[false] = 100
	_checar(not b.pode_convergir(false), "com um Místico caído não há Convergência")
	t[1].hp = t[1].hp_max
	# o clima passa depois de 3 rodadas
	var r0 := b.rodada
	var guarda := 0
	while b.clima != "" and guarda < 200 and not b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		for m in t + e:
			m.hp = m.hp_max
		b.medidor[false] = 0
		b.medidor[true] = 0
		if b.pode_agir():
			b.acao_automatica()
		guarda += 1
	_checar(b.clima == "" and b.rodada - r0 <= 4, "o clima dura 3 rodadas (passou na rodada %d, começou na %d)" % [b.rodada, r0])


func _testar_cartas(rng: RandomNumberGenerator, modo: Dictionary) -> void:
	var t: Array[Mistico] = [Mistico.criar("brasalim", 15, rng), Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng)]
	var e: Array[Mistico] = [Mistico.criar("gelino", 15, rng), Mistico.criar("ondaris", 15, rng), Mistico.criar("lodrako", 15, rng)]
	var b := BatalhaEstrategica.new(t, e, modo, 9, ["toque_glacial", "furia_arcana"], ["maldicao"])
	b.mana = 10
	b.mana_ini = 10
	b.comecar()
	while not b.pode_agir():
		b._proxima_vez()
	_checar(b.carta_atual != "", "o jogador tem carta na mão")
	var quem := b.atual
	var cid := b.carta_atual
	var alvo: Mistico = b.vivos(e)[0]
	_checar(b.jogador_carta(alvo), "usar carta %s" % cid)
	_checar(b.pode_agir() and b.atual == quem, "a carta não gasta a vez")
	_checar(not b.pode_usar_carta(), "só 1 carta por rodada")
	if cid == "toque_glacial":
		_checar(alvo.buffs.has("congelado"), "Toque glacial congela o alvo escolhido")
	else:
		_checar(quem.buffs.has("buff_atk"), "Fúria arcana fortalece quem está na vez")
	var b2 := BatalhaEstrategica.new(t, e, {"cartas": false, "max_rodadas": 15}, 9, ["furia_arcana"], ["maldicao"])
	b2.comecar()
	_checar(b2.carta_atual == "" and b2.carta_ini == "", "modo sem cartas não dá cartas")


## Jogador automático (mesma IA + cartas do deck básico) contra o mago da Arena.
func _simular_mago(modo: Dictionary) -> void:
	var adv := Modos.adversario("treinadora_vela")
	var deck_j: Array = Dados.config_cartas.deck_inicial_teste
	var ids: Array = Dados.especies.keys()
	var v := 0
	var rod := 0
	var convs := 0
	var cartas := 0
	for i in 300:
		var r := RandomNumberGenerator.new()
		r.seed = 900 + i
		var nivel := r.randi_range(8, 25)
		var a: Array[Mistico] = []
		var b: Array[Mistico] = []
		for k in 3:
			a.append(Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], nivel, r))
			b.append(Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], maxi(3, nivel + int(adv.nivel_rel)), r))
			a[k].sortear_golpes(r)
			b[k].sortear_golpes(r)
		var bs := BatalhaEstrategica.new(a, b, Modos.modo(String(adv.modo)), i, deck_j, adv.deck)
		bs.comecar()
		var passos := 0
		while bs.pode_agir() and passos < 600:
			bs.acao_automatica()
			passos += 1
		if bs.estado == Batalha.Estado.VITORIA:
			v += 1
		rod += bs.rodada
		convs += bs.convergencias_feitas
		cartas += bs.cartas_usadas[false] + bs.cartas_usadas[true]
	print("Duelo com a Treinadora Vela, 300 batalhas (jogador automático, nv 8-25): vitória %.1f%% · %.1f rodadas · %.2f Convergências · %.1f cartas por batalha" % [v / 3.0, rod / 300.0, convs / 300.0, cartas / 300.0])
	_checar(v > 0 and v < 300, "nem sempre ganha, nem sempre perde")


func _golpe_de(el: String) -> String:
	for gid in Dados.golpes:
		var g: Dictionary = Dados.golpes[gid]
		if g.get("elemento") == el and not g.get("carga", false) and int(g.get("recarga", 0)) == 0 and not g.has("precisao") and not g.get("supremo", false):
			return gid
	return ""


func _testar_sinergias(rng: RandomNumberGenerator, modo: Dictionary) -> void:
	var tab := BatalhaEstrategica.tabela()
	_checar(tab.sinergias.size() == 28, "28 pares de sinergia")
	var fogo := Mistico.criar("brasalim", 15, rng)
	var vento := Mistico.criar("ventrilho", 15, rng)
	var pedra := Mistico.criar("granitor", 15, rng)
	var nomes: Array = BatalhaEstrategica.sinergias_de([fogo, vento, pedra]).map(func(x): return x.nome)
	_checar("Brasa ao vento" in nomes and "Forja viva" in nomes and "Tempestade de areia" in nomes, "sinergias do time fogo+vento+pedra: %s" % [nomes])
	_checar(BatalhaEstrategica.sinergias_de([fogo]).is_empty(), "um Místico sozinho não forma par")
	# bônus: Brasa ao vento deixa o fogo mais forte; defesa do outro lado reduz o dano
	var e1: Array[Mistico] = [Mistico.criar("gelino", 15, rng), Mistico.criar("gelino", 15, rng), Mistico.criar("gelino", 15, rng)]
	var t1: Array[Mistico] = [fogo, vento, pedra]
	var com := BatalhaEstrategica.new(t1, e1, modo, 1)
	var t2: Array[Mistico] = [fogo]
	var sem := BatalhaEstrategica.new(t2, e1, modo, 1)
	var gf := _golpe_de("fogo")
	_checar(com.dano_estimado(fogo, e1[0], gf) > sem.dano_estimado(fogo, e1[0], gf), "sinergia aumenta o dano de fogo")
	_checar(com.vel_efetiva(vento) == vento.vel, "sem bônus de velocidade, vel efetiva = vel")
	# combo: fogo acerta o alvo, depois o vento acerta o mesmo alvo na mesma rodada
	com.comecar()
	var gv := _golpe_de("vento")
	com._usar_golpe(fogo, e1[1], gf, true)
	var cb := com.combo_possivel(vento, e1[1], gv)
	_checar(cb.get("nome", "") == "Tornado de brasas", "combo fogo + vento no mesmo alvo: %s" % [cb])
	_checar(com.combo_possivel(vento, e1[2], gv).is_empty(), "sem combo em outro alvo")
	e1[1].hp = e1[1].hp_max
	var hp_antes := e1[1].hp
	com._usar_golpe(vento, e1[1], gv, true)
	_checar(com.combos_feitos == 1 and e1[1].hp < hp_antes, "o combo aconteceu e causou dano (%d combos, hp %d -> %d, %s)" % [com.combos_feitos, hp_antes, e1[1].hp, gv])
	# peso das sinergias: os mesmos times, com e sem os bônus do lado do jogador (só informativo)
	var ids: Array = Dados.especies.keys()
	var v_com := 0
	var v_sem := 0
	for i in 200:
		for sem_bonus in [false, true]:
			var r2 := RandomNumberGenerator.new()
			r2.seed = 500 + i
			var a: Array[Mistico] = []
			var b: Array[Mistico] = []
			for k in 3:
				a.append(Mistico.criar(ids[r2.randi_range(0, ids.size() - 1)], 15, r2))
				b.append(Mistico.criar(ids[r2.randi_range(0, ids.size() - 1)], 15, r2))
			var bs := BatalhaEstrategica.new(a, b, modo, i)
			if sem_bonus:
				bs._bonus[false] = {"dano_el": {}}
			bs.comecar()
			var passos := 0
			while bs.pode_agir() and passos < 400:
				bs.acao_automatica()
				passos += 1
			if bs.estado == Batalha.Estado.VITORIA:
				if sem_bonus:
					v_sem += 1
				else:
					v_com += 1
	print("Sinergias: mesmos 200 duelos — vitórias com os bônus %.0f%%, sem os bônus %.0f%%" % [v_com / 2.0, v_sem / 2.0])


var _combo_impresso := false


func _esperar_livre() -> void:
	for i in 900:
		if tela.combo_na_tela and not _combo_impresso:
			_combo_impresso = true
			await _print("combo")
		if not tela.tocando:
			return
		await process_frame


func _print(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png(("res://prints/%s.png" if nome.begins_with("assinatura_") else "res://prints/estrategica_%s.png") % nome)


func _ler_modos() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/modos_batalha.json"))


func _checar(cond: bool, nome: String) -> void:
	if not cond:
		falhas += 1
		print("FALHOU: ", nome)
