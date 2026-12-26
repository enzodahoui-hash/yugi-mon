extends SceneTree
## Desafio do Mês (V2): os 12 andares sorteados pela data, quem pode entrar, 3 vitórias por criatura, estrelas, prêmios
## uma vez só, a virada do mês, save, a luta com a regra valendo e a tela (com prints).

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _t(ano: int, mes: int, dia: int, hora := 12) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": ano, "month": mes, "day": dia, "hour": hora, "minute": 0, "second": 0}))


func _novo() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = 32
	j.estabulo.clear()
	j.time_ids.clear()
	var n := 0
	for id in Dados.especies:  # uma coleção variada, com formas iniciais e evoluídas
		if Dados.especies[id].has("arte_pendente") or Dados.especies[id].has("festa"):
			continue
		n += 1
		if n % 3 == 0:
			var m := Mistico.criar(id, 26 + n % 9, rng)
			m.sortear_golpes(rng)
			j.estabulo.append(m)
	for i in 3:
		j.time_ids.append(j.estabulo[i].uid)
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_desafio_mes.json"
	Config.caminho = "user://teste_desafio_mes.cfg"
	Rotina.fuso_s = 0
	Festas.desligada = true
	Dados.garantir()
	await process_frame
	Eventos.t_teste = _t(2026, 12, 24)
	_sorteio()
	_regras()
	await _mundo()
	Eventos.t_teste = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_desafio_mes: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _sorteio() -> void:
	_ok(JSON.stringify(DesafioMes.andares(_t(2026, 12, 1, 0))) == JSON.stringify(DesafioMes.andares(_t(2026, 12, 31, 23))), "o mês inteiro tem a mesma torre")
	_ok(JSON.stringify(DesafioMes.andares(_t(2026, 12, 31))) != JSON.stringify(DesafioMes.andares(_t(2027, 1, 1, 0))), "mês novo, torre nova")
	_ok(DesafioMes.falta(_t(2026, 12, 31, 20)) == 4 * 3600, "acaba à meia-noite do dia 31")
	for i in 24:
		var l := DesafioMes.andares(_t(2026 + i / 12, i % 12 + 1, 10))
		var regras := {}
		var pessoas := {}
		for a in l:
			regras[a.regra] = true
			pessoas[Rivais.pessoa(a.rival)] = true
			_ok(not String(a.nome + a.texto).contains("{"), "texto completo: %s" % a.nome)
			_ok(a.chefe == (int(a.k) in [3, 7, 11]), "chefes nos andares 4, 8 e 12")
		_ok(l.size() == 12 and regras.size() == 12 and pessoas.size() == 12, "12 regras e 12 magos diferentes no mês %d" % i)


func _andar_com(chave: String, valor) -> Dictionary:
	for i in 60:
		for a in DesafioMes.andares(_t(2026 + i / 12, i % 12 + 1, 10)):
			if a[chave] == valor:
				return a
	return {}


func _regras() -> void:
	var j := _novo()
	for e in ["elemento", "primeira_forma", "comuns", "variado", ""]:
		var a := _andar_com("entra", e)
		var t := DesafioMes.sugerir(j, a)
		_ok(t.size() == int(a.n) and DesafioMes.problemas(j, t, a).is_empty(), "sugere um time que cabe em '%s'" % e)
	var el := _andar_com("entra", "elemento")
	var de_fora: Array = j.estabulo.filter(func(m): return not String(el.el) in m.elementos)
	_ok(DesafioMes.barra(j, de_fora[0], el) != "", "quem não é do elemento não entra")
	# 3 vitórias por criatura; refazer o andar não gasta de novo
	var l := DesafioMes.andares()
	var m: Mistico = j.estabulo[0]
	var bom := {"venceu": true, "caidos": 0, "rodadas": 2}
	_ok(DesafioMes.aberto(j, 0) and not DesafioMes.aberto(j, 1), "só o 1º andar começa aberto")
	var livre: Dictionary = l[0].duplicate()
	livre.entra = ""
	livre.liga = "livre"
	for k in 3:
		livre.k = k
		_ok(DesafioMes.registrar(j, livre, [m], bom).estrelas == 3, "3 estrelas no andar %d" % (k + 1))
	_ok(DesafioMes.usos(j, m.uid) == 3 and DesafioMes.aberto(j, 3), "3 andares vencidos")
	livre.k = 3
	_ok(DesafioMes.barra(j, m, livre) == "Já venceu 3", "não entra no 4º andar")
	livre.k = 1
	_ok(DesafioMes.barra(j, m, livre) == "", "mas pode refazer um que já venceu")
	_ok(DesafioMes.registrar(j, livre, [j.estabulo[1]], {"venceu": true, "caidos": 1, "rodadas": 9}).estrelas == 1 and DesafioMes.estrelas(j, 1) == 3, "resultado pior não apaga o melhor")
	livre.k = 3
	DesafioMes.registrar(j, livre, [j.estabulo[1]], {"venceu": false, "caidos": 3, "rodadas": 5})
	# F12: 3 derrotas no andar e o rival começa a ceder; assim vale 1 estrela e a conta zera
	var jf := Jogador.novo("F", "agua", RandomNumberGenerator.new())
	jf.nivel = 40
	var a5: Dictionary = DesafioMes.andares()[5]
	var perdeu := {"venceu": false, "caidos": 3, "rodadas": 5}
	var vistos: Array = []
	for i in 10:
		vistos.append(DesafioMes.ajuda(jf, 5))
		DesafioMes.registrar(jf, a5, [jf.estabulo[0]], perdeu)
	_ok(vistos == [0, 0, 0, 0, 1, 2, 3, 4, 5, 5], "o rival cede 1 nível por derrota depois da 3ª, até 5: %s" % [vistos])
	_ok(DesafioMes.nivel_rival([jf.estabulo[0]], a5, 5) <= DesafioMes.nivel_rival([jf.estabulo[0]], a5), "e o nível cai de verdade")
	var ganhou := DesafioMes.registrar(jf, a5, [jf.estabulo[0]], {"venceu": true, "caidos": 0, "rodadas": 1})
	_ok(ganhou.estrelas == 1 and ganhou.facilitou and DesafioMes.ajuda(jf, 5) == 0, "vencer com ajuda vale 1 estrela e volta à dificuldade cheia")
	_ok(DesafioMes.estrelas(j, 3) == 0 and DesafioMes.usos(j, j.estabulo[1].uid) == 0, "derrota não gasta a criatura")
	# prêmios
	var p: Dictionary = DesafioMes.cfg().premios[0]
	var aco := j.inventario.aco_negro
	_ok(DesafioMes.total(j) == 9 and DesafioMes.algum_premio(j) and not DesafioMes.pegar(j, p).is_empty(), "9 estrelas: 1º prêmio")
	_ok(j.inventario.aco_negro - aco == 3000 and DesafioMes.pegar(j, p).is_empty() and DesafioMes.pegar(j, DesafioMes.cfg().premios[1]).is_empty(), "uma vez só, e o 2º ainda não")
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(DesafioMes.total(j2) == 9 and DesafioMes.recebido(j2, p) and DesafioMes.usos(j2, m.uid) == 3, "salva e carrega")
	# 36 estrelas dão o título, que fica; o mês novo recomeça
	for k in 12:
		livre.k = k
		DesafioMes.registrar(j, livre, [j.estabulo[k + 2]], bom)
	_ok(DesafioMes.total(j) == 36 and Conquistas.titulos(j).any(func(t): return t.id == "desafio_mes"), "36 estrelas: título")
	Eventos.t_teste = _t(2027, 1, 2)
	_ok(DesafioMes.total(j) == 0 and not DesafioMes.recebido(j, p) and int(DesafioMes.estado(j).completos) == 1, "janeiro recomeça e o título fica")
	Eventos.t_teste = _t(2026, 12, 24)


func _mundo() -> void:
	var j := _novo()
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.mundo["intro_feita"] = true
	Passos.estado(j)
	var livre: Dictionary = DesafioMes.andares()[0].duplicate()
	for k in 5:
		livre.k = k
		DesafioMes.registrar(j, livre, [j.estabulo[k], j.estabulo[k + 1]], {"venceu": true, "caidos": k % 2, "rodadas": 3 + k * 2})
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.6).timeout
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.3).timeout
	mundo.bloqueado = false
	var ui: DesafioMesUI = mundo.desafio_mes_ui
	ui.abrir()
	await process_frame
	var tela := ui.tela
	_ok(tela.andar == 5, "abre no próximo andar a vencer (%d)" % tela.andar)
	await _foto("desafio_mes_torre")
	tela._abrir_escolha()
	await _foto("desafio_mes_escolha")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_ok(is_instance_valid(tela) and not tela.is_queued_for_deletion() and not is_instance_valid(tela._escolha), "Esc fecha primeiro a escolha, e a torre continua aberta")
	await process_frame
	tela._pegar(DesafioMes.cfg().premios[0])
	_ok(DesafioMes.recebido(j, DesafioMes.cfg().premios[0]), "pega o prêmio pela tela")
	# a luta com a regra do andar
	var a: Dictionary = tela._andares[5]
	_ok(not tela.btn_lutar.disabled, "o time sugerido pode lutar: %s" % str(DesafioMes.problemas(j, tela.time, a)))
	tela.btn_lutar.pressed.emit()
	await create_timer(0.8).timeout
	var ls: Array = mundo.camada_modal.get_children().filter(func(x): return x is TelaEstrategica)
	_ok(ls.size() == 1, "a luta abre")
	if ls.size() == 1:
		var b: BatalhaEstrategica = ls[0].batalha
		_ok(b.inimigos.size() == int(a.n) and b.time.size() == int(a.n), "%d contra %d" % [b.time.size(), b.inimigos.size()])
		_ok(b.clima == String(a.clima) and b.max_rodadas == int((a.modo as Dictionary).get("max_rodadas", Modos.modo("mago").get("max_rodadas", 15))), "a regra vale na luta")
		await _foto("desafio_mes_luta")
		for m in b.inimigos:
			m.hp = 0
		b.rodada = 2
		b.estado = Batalha.Estado.VITORIA
		ls[0].terminou.emit(b)
		await create_timer(0.8).timeout
		_ok(DesafioMes.estrelas(j, 5) == 3 and is_instance_valid(ui.tela) and ui.tela.resultado.get("estrelas", 0) == 3, "volta para a torre com 3 estrelas")
		await _foto("desafio_mes_vitoria")
	mundo.free()
	# as regras que mexem no motor da luta
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var t: Array[Mistico] = [j.estabulo[0]]
	var i: Array[Mistico] = [Mistico.criar("tatuzim", 20, rng)]
	var b1 := BatalhaEstrategica.new(t, i, {"mana_cheia": true, "bonus_frente": 0.5}, 1, ["chama"], ["chama"])
	_ok(b1.mana == b1.mana_max and b1.mana_ini == b1.mana_max and b1.bonus_frente == 0.5, "mana cheia dos dois lados e linha de frente")
	_ok(BatalhaEstrategica.new(t, i, {}, 1).bonus_frente == 0.2, "os outros duelos não mudam")


func _foto(nome: String) -> void:
	await process_frame
	await process_frame
	if not com_janela:
		return
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
