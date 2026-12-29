extends SceneTree
## Selvagem Alfa e "Vencer já" (F1): chance, aviso antes, golpe carregado com defesa, prêmio triplo e alvo de dificuldade.

var falhas := 0
var mundo: Control


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_alfa.json"
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_regras(rng)
	_dificuldade()
	await _tela(rng)
	print("Teste do Alfa: OK" if falhas == 0 else "Teste do Alfa: %d FALHA(S)" % falhas)
	quit(1 if falhas else 0)


func _time(nivel: int, r: RandomNumberGenerator) -> Array[Mistico]:
	var bases: Array = Dados.especies.keys().filter(func(x): return Progressao.especie_base(x) == x and Dados.especies[x].raridade in ["comum", "incomum", "rara"] and not Dados.especies[x].get("arte_pendente", false))
	var t: Array[Mistico] = []
	for i in 3:
		var m := Mistico.criar(Rivais.forma(String(bases[r.randi() % bases.size()]), nivel), nivel, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _luta(nivel: int, r: RandomNumberGenerator, semente := 1) -> Batalha:
	var b := Batalha.new(_time(nivel, r), Alfa.criar("tatuzim", nivel, 3, r), Dados.config_cartas.deck_inicial_teste, semente)
	b.amigavel = true
	b.alfa = true
	b.comecar()
	return b


func _regras(rng: RandomNumberGenerator) -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 14
	_ok(range(400).all(func(_i): return not Alfa.sortear(j, rng)), "antes do nível 15 não tem Alfa")
	j.nivel = 15
	var n := range(6000).filter(func(_i): return Alfa.sortear(j, rng)).size()
	_ok(absf(n / 6000.0 - 1.0 / 12.0) < 0.015, "1 encontro em 12 é Alfa (saiu %d em 6000)" % n)
	var a := Alfa.criar("tatuzim", 30, 3, rng)
	_ok(a.nivel == 32 and a.hp == a.hp_max, "Alfa vem 2 níveis acima do time e inteiro")
	# golpe carregado: avisa num turno e solta no outro
	var b := _luta(30, rng)
	var guarda_max := 0
	while not b.pode_defender() and guarda_max < 12 and b.pode_agir():
		b.inimigo.hp = b.inimigo.hp_max
		b.mistico_ativo().hp = b.mistico_ativo().hp_max
		b.mistico_ativo().buffs.clear()
		b.inimigo.buffs.clear()
		b.jogador_golpe(0)
		guarda_max += 1
	_ok(b.pode_defender(), "o Alfa junta força e dá a vez de defender")
	if b.pode_defender():
		var m := b.mistico_ativo()
		m.hp = m.hp_max
		b.inimigo.buffs.clear()
		var cheio := b.dano_do_alfa()
		var antes := m.hp
		b.defender()
		_ok(antes - m.hp <= ceili(cheio * 0.25 * 1.12) + ceili(m.hp_max * 0.12), "defendendo tira cerca de 1/4 (%d de %d)" % [antes - m.hp, cheio])
		_ok(b.alfa_preparo == "" and b._alfa_cansado, "depois de segurar, ele perde a vez")
		_ok(cheio <= roundi(m.hp_max * float(Alfa.cfg().teto)), "o golpe tem teto")
		antes = m.hp
		var h := b.inimigo.hp
		b.jogador_golpe(0)
		_ok(m.hp >= antes - ceili(m.hp_max * 0.13) and b.inimigo.hp <= h, "sem fôlego, não ataca")
	# prêmio: 3 vezes o Aço e o Pó, 3 pontos de batalha
	var ganho := []
	for alfa in [false, true]:
		var r2 := RandomNumberGenerator.new()
		r2.seed = 5
		var j2 := Jogador.novo("Teste", "fogo", r2)
		Rotina.usar_vitoria(j2, Rotina.agora())
		var t := _time(42, r2)
		var ini := Mistico.criar("tatuzim", 42, r2)
		var b2 := Batalha.new(t, ini, [], 1)
		b2.alfa = alfa
		b2.inimigo.hp = 0
		b2.estado = Batalha.Estado.FUGIU
		var aco := int(j2.inventario.aco_negro)
		Campanha.aplicar_resultado(j2, b2, "Bosque")
		ganho.append([int(j2.inventario.aco_negro) - aco, t[0].marcas_batalha, int(j2.diario.get("alfas", 0))])
	_ok(absi(ganho[1][0] - ganho[0][0] * 3) <= 2 and ganho[0][0] > 0, "Alfa paga 3× Aço (%s)" % [ganho])
	_ok(ganho[0][1] == 1 and ganho[1][1] == 3 and ganho[1][2] == 1, "Alfa vale 3 pontos de batalha e entra no diário")
	# Vencer já
	var fr := Mistico.criar("tatuzim", 8, rng)
	_ok(Alfa.fraco(fr, 30) and not Alfa.fraco(Mistico.criar("tatuzim", 16, rng), 30) and not Alfa.fraco(fr, 8), "fraco é menos da metade do nível do time")
	var b3 := Batalha.new(_time(30, rng), fr, [], 1)
	b3.comecar()
	b3.vencer_ja()
	_ok(b3.estado != Batalha.Estado.CAPTURA, "sem o aviso de fraco, o botão não vence")
	b3.facil = true
	b3.vencer_ja()
	_ok(b3.estado == Batalha.Estado.CAPTURA and b3.vencida_ja, "Vencer já leva direto à captura")
	_ok(not Sagas.foi_limpa(b3), "não conta como luta limpa das sagas")


## Alvo aprovado: Auto 60 a 70%, pensando perto de 85% (aqui com folga, por ser amostra menor).
func _dificuldade() -> void:
	var esp := []
	for z in Mapa.carregar("reino_floresta").zonas + Mapa.carregar("reino_agua").zonas:
		for s in z.get("especies", []):
			if not s in esp:
				esp.append(s)
	var v := {"auto": 0, "pensa": 0}
	for pol in v:
		for i in 120:
			var r := RandomNumberGenerator.new()
			r.seed = 900 + i
			var nv: int = [18, 32, 46][i % 3]
			var b := Batalha.new(_time(nv, r), Alfa.criar(Campanha.sortear_encontro(esp, nv, 0, r), nv, 3, r), Dados.config_cartas.deck_inicial_teste, i)
			b.amigavel = true
			b.alfa = true
			b.comecar()
			for p in 300:
				if not b.estado in [Batalha.Estado.AGUARDANDO_JOGADOR, Batalha.Estado.TROCA_OBRIGATORIA]:
					break
				if pol == "pensa" and _pensa(b):
					continue
				b.acao_automatica()
			v[pol] += int(b.estado == Batalha.Estado.CAPTURA)
	print("Alfa: Auto vence %d%%, pensando %d%%" % [v.auto * 100 / 120, v.pensa * 100 / 120])
	_ok(v.auto * 100 / 120 in range(52, 79), "Auto perto de 60 a 70%")
	_ok(v.pensa * 100 / 120 in range(76, 95), "pensando perto de 85%")


func _pensa(b: Batalha) -> bool:
	if b.pode_defender() and b.dano_do_alfa() > b.mistico_ativo().hp_max * 0.3 and b.inimigo.hp > b.inimigo.hp_max * 0.08:
		b.defender()
		return true
	if not b.pode_agir():
		return false
	var melhor := b.ativo
	var nota := 0.0
	for i in b.time.size():
		if b.time[i].caido():
			continue
		var x := b.vantagem(b.time[i], b.inimigo)
		var n := (0.3 + x.x) / (0.3 + x.y) * (0.4 + 0.6 * b.time[i].hp / b.time[i].hp_max) * (1.0 if i != b.ativo else 1.5)
		if n > nota:
			nota = n
			melhor = i
	if melhor == b.ativo:
		return false
	b.jogador_trocar(melhor)
	return true


func _tela(rng: RandomNumberGenerator) -> void:
	Engine.time_scale = 4.0
	mundo = load("res://scenes/mundo.tscn").instantiate()
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 30
	j.mundo["intro_feita"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.diario.batalhas = 20
	j.estabulo.clear()
	j.time_ids.clear()
	for m in _time(30, rng):
		j.estabulo.append(m)
		j.time_ids.append(m.uid)
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	mundo._ate_conquistas = 99999  # uma conquista paga Pó e estragaria a conta do chamado
	root.add_child(mundo)
	for i in 30: await process_frame
	for i in 60:
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		for k in 6: await process_frame
	mundo._encontro("tatuzim", {}, "", true)
	var w: JanelaAlfa = await _achar(func(c): return c is JanelaAlfa)
	_ok(w != null, "o aviso do Alfa abre antes da luta")
	if w == null: return
	for i in 20: await process_frame
	await _print("alfa_aviso")
	w.btn_sair.pressed.emit()
	for i in 20: await process_frame
	_ok(not mundo.bloqueado and int(j.diario.batalhas) == 20, "dá para sair sem lutar nem perder nada")
	mundo._encontro("tatuzim", {}, "", true)
	w = await _achar(func(c): return c is JanelaAlfa)
	w.btn_lutar.pressed.emit()
	var tela: Control = await _achar(func(c): return c.get("batalha") != null)
	_ok(tela != null and tela.batalha.alfa and tela.btn_defender != null, "a luta do Alfa tem o botão Defender")
	if tela == null: return
	for i in 12:
		while tela._tocando: await process_frame
		if tela.batalha.pode_defender() or not tela.batalha.pode_agir(): break
		tela.batalha.inimigo.hp = tela.batalha.inimigo.hp_max
		tela.batalha.mistico_ativo().hp = tela.batalha.mistico_ativo().hp_max
		var at: Mistico = tela.batalha.mistico_ativo()
		var g := 1 if at.buffs.has("recarga_" + String(at.golpes[0])) else 0  # golpe em recarga não gasta a vez
		tela._agir(func(): tela.batalha.jogador_golpe(g))
	while tela._tocando: await process_frame
	for i in 10: await process_frame
	_ok(tela.batalha.pode_defender() and not tela.btn_defender.disabled, "o botão acende quando ele junta força")
	await _print("alfa_defender")
	tela.btn_defender.pressed.emit()
	while tela._tocando: await process_frame
	await _print("alfa_segurou")
	tela.batalha.fugir()
	tela._verificar_fim()
	tela._sair()
	for i in 40: await process_frame
	# F19: chamar com Pó
	j.inventario.adicionar("po_arcano", 60000 - j.inventario.quantidade("po_arcano"))
	j.diario.especies_vistas["tatuzim"] = 1
	var lendaria: String = Dados.especies.keys().filter(func(x): return Dados.especies[x].raridade == "lendaria")[0]
	_ok(Alfa.barra_chamado(j, "tatuzim", Rotina.agora()) == "" and not Alfa.atende(lendaria), "espécie vista atende, lendária não")
	_ok(Alfa.barra_chamado(j, "gotelim", Rotina.agora()) != "" or j.diario.especies_vistas.has("gotelim") or j.diario.especies_capturadas.has("gotelim"), "só quem já foi vista")
	mundo.abrir_bestiario()
	var b0: TelaBestiario = await _achar(func(c): return c is TelaBestiario)
	b0.mostrar("tatuzim")
	await process_frame
	b0._detalhe.find_children("*", "Button", true, false).filter(func(b): return b.text == "Ver no Rastreio")[0].pressed.emit()
	var ras: TelaRastreio = await _achar(func(c): return c is TelaRastreio)
	_ok(ras != null and ras.escolhida == "tatuzim", "Ver no Rastreio abre na mesma espécie")
	mundo._fechar_modal(ras)
	await process_frame
	mundo.abrir_bestiario()
	var bes: TelaBestiario = await _achar(func(c): return c is TelaBestiario)
	bes.mostrar("tatuzim")
	for i in 20: await process_frame
	_ok(not bes.btn_alfa.disabled, "o botão do Alfa está no Bestiário")
	await _print("alfa_chamar")
	bes.btn_alfa.pressed.emit()
	for i in 10: await process_frame
	await _print("alfa_chamar_pergunta")
	var sim: JanelaSim = bes.get_children().filter(func(c): return c is JanelaSim)[0]
	sim.btn_sim.pressed.emit()
	w = await _achar(func(c): return c is JanelaAlfa)
	_ok(w != null and j.inventario.quantidade("po_arcano") == 60000, "ainda não cobrou")
	if w == null: return
	w.btn_sair.pressed.emit()
	for i in 20: await process_frame
	_ok(j.inventario.quantidade("po_arcano") == 60000 and Alfa.barra_chamado(j, "tatuzim", Rotina.agora()) == "", "desistir não custa nada")
	mundo.chamar_alfa("tatuzim")
	w = await _achar(func(c): return c is JanelaAlfa)
	w.btn_lutar.pressed.emit()
	tela = await _achar(func(c): return c.get("batalha") != null and c != tela)
	_ok(tela != null and tela.batalha.alfa and j.inventario.quantidade("po_arcano") == 10000, "aceitou: 50 mil de Pó")
	_ok(Alfa.barra_chamado(j, "tatuzim", Rotina.agora()).begins_with("Já chamou"), "um por dia")
	while tela._tocando: await process_frame
	tela.batalha.fugir()
	tela._verificar_fim()
	tela._sair()
	for i in 40: await process_frame
	# Vencer já, na tela
	var t: Control = load("res://scenes/batalha.tscn").instantiate()
	t.jogador = j
	t.time_inicial = j.time()
	t.inimigo_inicial = Mistico.criar("tatuzim", 6, rng)
	t.facil = true
	t.amigavel = true
	mundo.camada_modal.add_child(t)
	for i in 30: await process_frame
	while t._tocando: await process_frame
	await _print("alfa_vencer_ja")
	t.btn_vencer.pressed.emit()
	while t._tocando: await process_frame
	for i in 30: await process_frame
	_ok(t.batalha.estado == Batalha.Estado.CAPTURA, "o botão Vencer já termina a luta num toque")
	await _print("alfa_vencer_ja_fim")
	t.queue_free()
	await _licao_na_tela(j)


## F16: a derrota na grama ensina, na tela.
func _licao_na_tela(j: Jogador) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t: Control = load("res://scenes/batalha.tscn").instantiate()
	var time: Array[Mistico] = [Mistico.criar("brasalim", 20, rng)]
	t.jogador = j
	t.time_inicial = time
	t.inimigo_inicial = Mistico.criar("marevoa", 28, rng)
	t.amigavel = true
	mundo.camada_modal.add_child(t)
	for i in 30: await process_frame
	while t._tocando: await process_frame
	t.batalha.ultimo_atac = t.batalha.inimigo
	for m in time: m.hp = 0
	t.batalha.estado = Batalha.Estado.DERROTA
	t._mostrar_fim()
	for i in 20: await process_frame
	var fr := LicaoDuelo.frases_selvagem(t.batalha, t.resumo)
	_ok(fr.size() == 2 and fr.any(func(f): return String(f).contains("8 níveis acima") or String(f).contains("Leve")), "a lição explica: %s" % [fr])
	_ok(t.find_child("Licao", true, false) != null, "a lição está na tela")
	await _print("licao_grama")
	t.queue_free()


func _achar(f: Callable) -> Control:
	for i in 400:
		await process_frame
		for c in mundo.camada_modal.get_children():
			if not c.is_queued_for_deletion() and f.call(c):
				return c
	return null


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
