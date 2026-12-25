extends SceneTree
## Fase H7: captura com arremesso e frutas. Chances da raid (5 + aprendizes + mais dano + perfeitos, máx. 10),
## acertos pelo anel (Boa, Muito boa, Excelente), curva, frutas (Jabuticaba ×1,5, Pitanga ×2,5, Cajá Gêmeo
## dobra fragmentos), defesa do Místico, fuga quando acabam as chances, Carta de Aprisionamento, frutas nos
## arbustos e nas raids, opção clássica/arremesso. Simula a chance de levar o chefe de uma raid.
## Com vídeo, salva a tela de captura (raid e natureza), o acerto e o fim.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_captura.json"  # nunca toca no save real
	Config.caminho = "user://teste_config_captura.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	Dados.garantir()
	rng.seed = 7707
	_dados()
	_chances()
	_acertos()
	_sessao()
	_frutas_e_carta()
	_recompensas()
	_opcao()
	_voo()
	_simular()
	if DisplayServer.get_name() != "headless" and has_method("_prints"):
		await call("_prints")
	print("CAPTURA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _dados() -> void:
	for id in ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"]:
		_checar(Dados.itens.has(id), "fruta %s nos itens" % id)
		_checar(Captura.dados().frutas.has(id), "fruta %s na captura" % id)
	Missoes.garantir()
	var raros: Dictionary = Missoes.dados.coleta.raros
	_checar(raros.has("jabuticaba_runica") and raros.has("pitanga_dourada") and raros.has("caja_gemeo"), "frutas nos arbustos")


func _chances() -> void:
	_checar(Captura.chances_raid(0, 10, 50, 0) == 5, "base 5 chances")
	_checar(Captura.chances_raid(2, 10, 50, 0) == 7, "+1 por aprendiz")
	_checar(Captura.chances_raid(0, 60, 50, 0) == 6, "+1 se o seu time deu mais dano")
	_checar(Captura.chances_raid(0, 10, 50, 3) == 7, "+2 com 3 perfeitos")
	_checar(Captura.chances_raid(3, 999, 0, 9) == 10, "no máximo 10 chances")


func _acertos() -> void:
	# Selo de Diamante: melhor que todos, e sozinho só contra lendária
	var ant := 0.0
	for sid in Captura.SELOS:
		_checar(Dados.itens.has("selo_" + sid) and Captura.COR_SELO.has(sid) and Captura.dados().lendaria.fuga.has(sid), "selo %s completo" % sid)
		_checar(float(Dados.config_cartas.selos[sid].multiplicador) > ant, "%s é melhor que o anterior" % sid)
		ant = float(Dados.config_cartas.selos[sid].multiplicador)
	var js := Jogador.novo("Selo", "fogo", RandomNumberGenerator.new())
	for sid in Captura.SELOS:
		js.inventario.adicionar("selo_" + sid, 1)
	var dado := RandomNumberGenerator.new()
	_checar(Captura.selo_sugerido(js, Mistico.criar("brasalim", 10, dado)) == "ouro", "criatura comum não gasta o Diamante sozinha")
	_checar(Captura.selo_sugerido(js, Mistico.criar(Raids.candidatos_chefe("lendaria")[0], 40, dado)) == "diamante", "contra lendária, o melhor vem escolhido")
	_checar(Captura.acerto_por_anel(0.2) == "excelente", "anel pequeno: Excelente")
	_checar(Captura.acerto_por_anel(0.5) == "muito_boa", "anel médio: Muito boa")
	_checar(Captura.acerto_por_anel(0.9) == "boa", "anel grande: Boa")
	var mn := 9.0
	var mx := 0.0
	for i in 200:
		var a := Captura.anel_em(i * 0.02)
		mn = minf(mn, a)
		mx = maxf(mx, a)
	_checar(mn < 0.2 and mx > 0.95, "o anel encolhe e cresce (%.2f a %.2f)" % [mn, mx])
	var s := Captura.new(Mistico.criar("brasalim", 10, rng), 5, 1.0, 1)
	_checar(s.chance("excelente", false) > s.chance("muito_boa", false) and s.chance("muito_boa", false) > s.chance("boa", false), "acerto melhor, chance maior")
	_checar(s.chance("boa", true) > s.chance("boa", false), "a curva aumenta a chance")
	_checar(is_equal_approx(s.chance("boa", false, "jabuticaba_runica"), minf(0.95, s.chance("boa", false) * 1.5)), "Jabuticaba ×1,5")
	_checar(s.chance("excelente", true, "pitanga_dourada") <= 0.95, "chance limitada a 95%")
	var lend := Mistico.criar(Raids.candidatos_chefe("lendaria")[0], 50, rng)
	_checar(Captura.dificuldade(lend) == "dificil", "lendária é difícil (vermelho)")
	_checar(Captura.dificuldade(Mistico.criar("brasalim", 5, rng)) == "facil", "comum é fácil (verde)")


func _sessao() -> void:
	# errar gasta a chance; acabar as chances = fuga
	var s := Captura.new(Mistico.criar("brasalim", 10, rng), 2, 1.0, 3)
	var r := s.arremessar(false, 0.5, false)
	_checar(r.resultado == "errou" and s.chances == 1 and not s.acabou(), "errar gasta 1 chance")
	r = s.arremessar(false, 0.5, false)
	_checar(s.resultado == "fugiu" and r.get("fugiu", false), "sem chances, o Místico foge")
	_checar(s.arremessar(true, 0.1, false).is_empty(), "depois do fim não arremessa mais")
	# acerto: XP do 1º arremesso + do acerto; balança 1 a 3 vezes
	var n_cap := 0
	var n_reb := 0
	var bal_ok := true
	for i in 300:
		var s2 := Captura.new(Mistico.criar("brasalim", 10, rng), 1, 1.0, 100 + i)
		var r2 := s2.arremessar(true, 0.2, false)
		if i == 0 and r2.resultado != "rebateu":
			_checar(int(r2.xp) == 150, "Excelente no 1º arremesso: +150 XP")
		if r2.resultado == "capturado":
			n_cap += 1
		elif r2.resultado == "rebateu":
			n_reb += 1
		if r2.resultado in ["capturado", "escapou"]:
			bal_ok = bal_ok and int(r2.balancos) >= 1 and int(r2.balancos) <= 3
	_checar(bal_ok, "o selo balança 1 a 3 vezes")
	_checar(n_reb > 0 and n_reb < 40, "o Místico às vezes rebate o selo (%d de 300)" % n_reb)
	_checar(n_cap > 200, "comum com Excelente quase sempre cai (%d de 300)" % n_cap)
	# aplicar: vai para o estábulo, conta no diário, dá XP de mago
	var j := Jogador.novo("Teste", "fogo", rng)
	var antes := j.estabulo.size()
	var s3 := Captura.new(Mistico.criar("brasalim", 10, rng), 5, 1.0, 5)
	s3.xp_ganho = 60
	s3.resultado = "capturado"
	var xp0 := j.xp
	var nv0 := j.nivel
	var txt := s3.aplicar(j, "Teste")
	_checar(j.estabulo.size() == antes + 1 and j.diario.capturas == 1, "capturado vai para o estábulo")
	_checar(j.xp != xp0 or j.nivel != nv0, "XP de mago pelos arremessos")
	_checar(not txt.is_empty(), "textos da captura")


func _frutas_e_carta() -> void:
	# Cajá Gêmeo: fragmentos em dobro
	var j := Jogador.novo("Teste", "fogo", rng)
	var m := Mistico.criar("brasalim", 10, rng)
	var s := Captura.new(m, 5, 1.0, 9)
	s.resultado = "capturado"
	s.fragmentos_x = 2
	var chave := Progressao.chave_fragmento(m.especie_id)
	var f0 := j.inventario.quantidade(chave)
	s.aplicar(j, "Teste")
	_checar(j.inventario.quantidade(chave) - f0 == 6, "Cajá Gêmeo: 6 fragmentos (o dobro)")
	# o arremesso com Cajá marca o dobro só se capturar
	var achou := false
	for i in 50:
		var s2 := Captura.new(Mistico.criar("brasalim", 10, rng), 1, 1.0, 200 + i)
		var r := s2.arremessar(true, 0.1, true, "caja_gemeo")
		if r.resultado == "capturado":
			achou = s2.fragmentos_x == 2
			break
	_checar(achou, "Cajá Gêmeo marca o dobro na captura")
	# Carta de Aprisionamento: garante e gasta a carta
	j.inventario.cartas["aprisionamento"] = 1
	j.deck.append("aprisionamento")
	var s4 := Captura.new(Mistico.criar(Raids.candidatos_chefe("lendaria")[0], 50, rng), 5)
	_checar(s4.usar_aprisionamento(j) and s4.resultado == "capturado", "Aprisionamento garante a captura")
	_checar(not j.inventario.cartas.has("aprisionamento") and not j.deck.has("aprisionamento"), "a carta é gasta")
	_checar(not Captura.new(m, 5).usar_aprisionamento(j), "sem a carta não funciona")
	# a curva ajuda um pouco em tudo, e o primeiro arremesso nunca espanta a lendária
	var cv: Dictionary = Captura.dados().curva
	_checar(float(cv.mult) > 1.3 and float(cv.mult) <= 1.45 and float(cv.mira_curva) > float(cv.mira), "curva: um pouco mais de mira e de chance")
	_checar(float(cv.mira_curva) - Vector2(cv.desvio[0], cv.desvio[1]).length() >= float(cv.mira), "o desvio da curva nunca tira o que a mira maior dá")
	_checar(Captura.risco_fuga("cobre", "", true, true) < Captura.risco_fuga("cobre", "", true), "acertar com curva acalma")
	var fugiu_1 := 0
	for i in 300:
		var l1 := Captura.new(Mistico.criar("jaguaraz", 30, rng), 3, 1.0, i)
		l1.selo_usado = "cobre"
		_checar(l1.arremesso_livre(), "o primeiro é livre")
		l1.arremessar(false, 0.9, false, "")
		fugiu_1 += int(l1.resultado == "fugiu")
	_checar(fugiu_1 == 0, "ninguém foge no primeiro arremesso")
	var perfis := {}
	for perf in [["novato", 0.70, 0.05, 0.30, 0.10], ["médio", 0.85, 0.12, 0.45, 0.45], ["craque", 0.95, 0.35, 0.50, 0.90]]:
		for jogo in [["cobre", ""], ["ouro", "jabuticaba_runica"]]:
			var ok := 0
			var selos := 0
			for i in 400:
				var l := Captura.new(Mistico.criar("jaguaraz", 30, rng), 3, float(Dados.config_cartas.selos[jogo[0]].multiplicador), i)
				l.selo_usado = jogo[0]
				while not l.acabou():
					var c: bool = rng.randf() < float(perf[4])
					var q: float = rng.randf()
					l.arremessar(rng.randf() < minf(0.99, float(perf[1]) + (0.05 if c else 0.0)), 0.2 if q < float(perf[2]) else (0.5 if q < float(perf[2]) + float(perf[3]) else 0.9), c, jogo[1])
				ok += int(l.resultado == "capturado")
				selos += l.arremessos
			perfis[perf[0] + " " + jogo[0]] = ok / 4.0
			print("lendária, %s com %s: %.0f%% capturadas, %.1f selos" % [perf[0], jogo[0], ok / 4.0, selos / 400.0])
	_checar(perfis["craque cobre"] > perfis["novato cobre"] + 20.0, "jogar bem vale mais que selo caro")
	_checar(perfis["novato ouro"] > 82.0 and perfis["craque ouro"] > 95.0, "selo bom com fruta quase sempre captura")
	# lendária na natureza: fica, a chance cresce com o Selo de Ouro e quase não foge com selo e fruta bons
	var taxa := {}
	for sel in ["ouro", "cobre"]:
		var ok := 0
		for i in 600:
			var l := Captura.new(Mistico.criar("jaguaraz", 30, rng), 3, float(Dados.config_cartas.selos[sel].multiplicador), i)
			l.selo_usado = sel
			var antes := l.chance("muito_boa", false, "")
			var fr := "jabuticaba_runica" if sel == "ouro" else ""
			while not l.acabou():
				l.arremessar(l.arremessos % 6 != 5, 0.4, false, fr)
				if l.resultado == "" and sel == "ouro":
					_checar(l.chance("muito_boa", false, "") > antes or l.paciencia >= 2.0, "cada falha com Ouro aumenta a chance")
			_checar(l.chances == 3, "lendária não conta tentativas")
			ok += int(l.resultado == "capturado")
		taxa[sel] = ok / 6.0
	print("lendária na natureza: ouro com fruta %.0f%%, cobre sem fruta %.0f%%" % [taxa.ouro, taxa.cobre])
	_checar(taxa.ouro > 85.0 and taxa.ouro <= 100.0 and taxa.cobre < 45.0, "usar bons selos e frutas é o que segura a lendária")
	_checar(not Captura.new(Mistico.criar("jaguaraz", 30, rng), 5, 1.0, 1, true).fica, "na raid as tentativas são contadas")


func _recompensas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 45
	var f := {"id": "t", "estrelas": 3, "elemento": "fogo", "chefe": Raids.candidatos_chefe("final")[0], "fim": Raids.agora() + 3600}
	var total := 0
	for i in 20:
		var b := BatalhaRaid.new(j.time(), Raids.criar_chefe(f, 45, 3, rng), Modos.modo("raid"), Raids.info(f), i)
		b.estado = Batalha.Estado.VITORIA
		var antes := j.inventario.quantidade("jabuticaba_runica")
		var txt := Raids.aplicar_resultado(j, f, b, [], rng)
		total += j.inventario.quantidade("jabuticaba_runica") - antes
		if i == 0:
			_checar(not str(txt).contains("em breve"), "a vitória não diz mais 'em breve'")
	_checar(total >= 20, "raid vencida dá Jabuticabas (%d em 20)" % total)
	var chefe := Raids.criar_chefe(f, 45, 9, rng)
	var alvo := Raids.capturavel(chefe, rng)
	_checar(alvo.especie_id == chefe.especie_id and alvo.nivel == Progressao.nivel_chegada(chefe.especie_id, "raid", chefe.nivel) and alvo.nivel < chefe.nivel and alvo.hp_max < chefe.hp_max, "o capturável é a mesma espécie, do tamanho normal e no nível de chegada")


func _opcao() -> void:
	_checar(not Config.captura_arremesso(), "padrão: captura clássica")
	Config.definir_captura("arremesso")
	Config.recarregar()
	_checar(Config.captura_arremesso(), "opção de arremesso salva")
	Config.definir_captura("classica")
	Config.recarregar()
	_checar(not Config.captura_arremesso(), "volta para a clássica")


## Jogador simulado: acerta o selo 80% das vezes, anel ao acaso, curva 30%, usa as Jabuticabas que tiver.
## Sorteia o chefe entre todos os do tipo. Metas do dono: final 3★ ~75%, dragão 5★ ~55%, lendária 5★ ~35%.
func _simular() -> void:
	print("Captura de chefe de raid (jogador acerta 80%, 400 tentativas):")
	for cfg in [["final", 3, 7, 0, 0.75], ["dragao", 5, 10, 0, 0.55], ["lendaria", 5, 10, 2, 0.35]]:
		var ids: Array = Raids.candidatos_chefe(cfg[0])
		var pegou := 0
		for i in 400:
			var s := Captura.new(Mistico.criar(ids[i % ids.size()], 45, rng), cfg[2], 1.0, i, true)
			var frutas: int = cfg[3]
			while not s.acabou():
				var fr := ""
				if frutas > 0:
					fr = "jabuticaba_runica"
					frutas -= 1
				s.arremessar(rng.randf() < 0.8, Captura.anel_em(rng.randf() * 10.0), rng.randf() < 0.3, fr)
			if s.resultado == "capturado":
				pegou += 1
		var taxa := pegou / 400.0
		print("  %-8s %d★  %2d chances, %d Jabuticabas: %.0f%%  (meta %.0f%%)" % [cfg[0], cfg[1], cfg[2], cfg[3], taxa * 100, cfg[4] * 100])
		_checar(absf(taxa - cfg[4]) < 0.1, "captura de chefe %s perto da meta" % cfg[0])


## O selo chega no alvo; a curva sai para fora e fecha para o lado do giro.
func _voo() -> void:
	var de := TelaCaptura.ORIGEM
	var ate := TelaCaptura.CENTRO
	for lado in [0.0, 1.0, -1.0]:
		var ini: Dictionary = SeloVoador.ponto_do_voo(0.0, de, ate, 414.0, lado)
		var fim: Dictionary = SeloVoador.ponto_do_voo(1.0, de, ate, 414.0, lado)
		_checar(ini.pos.distance_to(de) < 1.0 and fim.pos.distance_to(ate) < 1.0, "o voo começa na mão e acaba no alvo")
		_checar(is_equal_approx(ini.esc, 1.0) and fim.esc < 0.62, "o selo encolhe com a distância")
		var topo := INF
		for i in 21:
			topo = minf(topo, SeloVoador.ponto_do_voo(i / 20.0, de, ate, 414.0, lado).pos.y)
		_checar(topo < ate.y - 8.0, "o selo sobe acima do alvo e cai nele")
		var meio: Vector2 = SeloVoador.ponto_do_voo(0.66, de, ate, 414.0, lado).pos
		_checar(absf(meio.x - (640.0 - lado * SeloVoador.GANCHO)) < 6.0, "a curva abre %d px para o lado certo" % SeloVoador.GANCHO)
	var forte := Vector2(0, -1200)
	_checar(TelaCaptura.alvo_do_gesto(forte).distance_to(ate) < 5.0, "reto para cima acerta")
	_checar(absf(TelaCaptura.alvo_do_gesto(forte, true, 1.0).x - 640.0) < 5.0, "com curva, mirar direto também acerta")
	var fora := Vector2(-600, -1200)
	_checar(TelaCaptura.alvo_do_gesto(fora).x < 520.0, "para fora sem curva erra")
	_checar(absf(TelaCaptura.alvo_do_gesto(fora, true, 1.0).x - 640.0) < 40.0, "para fora com a curva certa volta e acerta")
	_checar(TelaCaptura.alvo_do_gesto(fora, true, -1.0).x < 520.0, "a curva para o lado errado não salva")


func _prints() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.inventario.adicionar("jabuticaba_runica", 3)
	j.inventario.adicionar("pitanga_dourada", 1)
	j.inventario.adicionar("caja_gemeo", 2)
	j.inventario.adicionar("selo_prata", 4)
	j.inventario.cartas["aprisionamento"] = 1
	# raid: o chefe vencido, 8 chances
	var tc := TelaCaptura.new()
	tc.jogador = j
	tc.sessao = Captura.new(Mistico.criar(Raids.candidatos_chefe("dragao")[0], 45, rng), 8, 1.0, 11)
	root.add_child(tc)
	await process_frame
	tc.fruta = "jabuticaba_runica"
	tc._montar_lado()
	await _print("captura_raid")
	# a Carta pede dois toques; mexer em outra coisa desarma
	var carta := func() -> Button: return tc._lado.get_children().filter(func(c): return c.has_meta("carta") and not c.is_queued_for_deletion())[0]
	(carta.call() as Button).pressed.emit()
	await process_frame
	_checar(not tc.sessao.acabou() and int(j.inventario.cartas.aprisionamento) == 1 and (carta.call() as Button).text.contains("de novo"), "o 1º toque só arma a Carta")
	await _print("captura_carta_armada")
	tc._montar_lado()
	await process_frame
	_checar((carta.call() as Button).text.contains("garantida"), "outra escolha desarma a Carta")
	# girar em círculo longe do ponto de saída arma a curva (antes só valia em volta dele)
	tc._arrastando = true
	tc._passo_ant = Vector2(560, 430)
	for i in 26:
		var p := Vector2(600, 430) - Vector2(40, 0).rotated(TAU * i / 20.0)
		tc._pontos = [[p, Time.get_ticks_msec()]]
		tc._alvo_mao = p
		tc._somar_giro(p)
	_checar(tc.curva_armada() and tc._giro > 0.0, "girar em qualquer lugar arma a curva (%.1f)" % tc._giro)
	for i in 14:
		tc._pontos = [[tc._alvo_mao, Time.get_ticks_msec()]]
		await process_frame
	await _print("captura_curva_armada")
	tc._arrastando = false
	tc.arremessar_para(TelaCaptura.CENTRO + Vector2(0, -20), true)
	while tc._selo.pos.y > 330.0 and tc.ocupado:
		await process_frame
	await _print("captura_voando")
	while tc.ultimo.is_empty():
		await process_frame
	for i in 4:
		await process_frame
	await _print("captura_acerto")
	while tc.ocupado:
		await process_frame
	tc.queue_free()
	# natureza com selos do jogador (lendária: ela fica)
	var tn := TelaCaptura.new()
	tn.jogador = j
	tn.usa_selos_do_jogador = true
	tn.sessao = Captura.new(Mistico.criar(Raids.candidatos_chefe("lendaria")[0], 52, rng), 5, 1.0, 12)
	tn.titulo = "Lendária enfraquecida!"
	j.inventario.adicionar("selo_diamante", 3)
	tn.sessao.paciencia = 0.5
	tn.sessao.arremessos = 2
	root.add_child(tn)
	_checar(tn.selo == "diamante", "a tela já abre com o Diamante contra a lendária")
	await _print("captura_natureza")
	tn.queue_free()
	# opções com a escolha da captura
	var op := TelaOpcoes.new()
	root.add_child(op)
	await _print("captura_opcoes")
	op.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
