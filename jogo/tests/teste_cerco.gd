extends SceneTree
## Cerco de domingo (M3): só no domingo, quem defende, 3 fases com criaturas diferentes, 3 tentativas, bandeira e
## desconto até o outro domingo, save, telas e a taxa de vitória das fases.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"
const SEG := 1797811200  # uma segunda-feira
const DOM := SEG + 6 * 86400 + 3600 * 12
const REINOS := ["reino_inicial", "reino_fogo", "reino_agua", "reino_neve"]


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _novo(nivel := 34) -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = nivel
	j.estabulo.clear()
	j.time_ids.clear()
	var n := 0
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if e.has("arte_pendente") or e.has("festa") or Rivais.forma(id, 30) != id or n >= 24:
			continue
		n += 1
		var m := Mistico.criar(id, 26 + n % 8, rng)
		m.sortear_golpes(rng)
		j.estabulo.append(m)
	for i in 3:
		j.time_ids.append(j.estabulo[i].uid)
	Ginasios.escolher_ordem(j, "agua")
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_cerco.json"
	Config.caminho = "user://teste_cerco.cfg"
	Rotina.fuso_s = 0
	Festas.desligada = true
	Dados.garantir()
	await process_frame
	Eventos.t_teste = DOM
	Ginasios.agora_falso = DOM
	_regras()
	if not com_janela:
		_medir()
	await _mundo()
	Eventos.t_teste = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_cerco: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _dar_torres(j: Jogador, o: String) -> void:
	for id in Ginasios.torres_do_mapa("reino_fogo") + Ginasios.torres_do_mapa("reino_agua"):
		Ginasios.torre(j, String(id.id)).ordem = o


func _regras() -> void:
	_ok(not Cerco.domingo(SEG + 6 * 86400 - 60) and Cerco.domingo(SEG + 6 * 86400) and Cerco.domingo(SEG + 7 * 86400 - 60) and not Cerco.domingo(SEG + 7 * 86400), "só o domingo inteiro")
	var j := _novo()
	_dar_torres(j, "neve")
	_ok(not Cerco.armar(j, REINOS, SEG + 86400), "terça não tem cerco")
	_ok(not Cerco.armar(_novo(21), REINOS), "abre no nível 22")
	_ok(not Cerco.armar(j, ["reino_inicial"]), "sem capital aberta não tem")
	_ok(Cerco.armar(j, REINOS) and not Cerco.armar(j, REINOS), "arma uma vez no domingo")
	var e := Cerco.estado(j)
	_ok(String(e.reino) in REINOS and e.reino != "reino_inicial" and e.ordem == "neve" and e.rival == "neve" and not Cerco.defendendo(j), "quem tem mais torres defende uma capital aberta")
	_ok(Cerco.bandeira(j, String(e.reino)) == "neve" and Cerco.bandeira(j, "reino_vento") == "", "a bandeira dela está no castelo")
	_ok(int(e.nivel) == 33 or int(e.nivel) == 32, "nível pela média das 9 maiores (%d)" % int(e.nivel))
	for k in 3:
		_ok(not Rivais.info(String(Cerco.fase(j, k).rival)).is_empty(), "fase %d tem mago" % (k + 1))
	_ok(Cerco.fase(j, 0).modo.has("objetivo") and Mercado.oferta_fruta("pitanga_dourada", false, j).preco == 1200, "portão na 1ª e nenhum desconto ainda")
	var lumes := Ginasios.lumes(j)
	for k in 3:
		var a := Cerco.fase(j, k)
		var time := DesafioMes.sugerir(j, a)
		_ok(time.size() == 3 and time.all(func(m): return not Cerco.ja_lutou(j, m.uid)), "fase %d: time descansado" % (k + 1))
		if k == 1:
			Cerco.registrar(j, time, false)
			_ok(Cerco.folego(j) == 2 and int(e.fase) == 1 and DesafioMes.barra(j, time[0], a) == "", "a derrota gasta só a tentativa")
		var r := Cerco.registrar(j, time, true)
		_ok(r.venceu and (r.itens as Array).filter(func(x): return not String(x[0]).begins_with("armadura_")).size() == 1 and (k < 2 or (r.itens as Array).any(func(x): return String(x[0]).begins_with("armadura_chapeu"))) and r.conquistou == (k == 2) and DesafioMes.barra(j, time[0], a) == "Já lutou hoje", "vitória na fase %d" % (k + 1))
	_ok(Ginasios.lumes(j) == lumes + int(Cerco.cfg().lumes) and int(j.diario.cercos) == 1 and not Cerco.pode_lutar(j), "castelo tomado paga uma vez")
	_ok(Cerco.bandeira(j, String(e.reino)) == "agua" and Mercado.oferta_fruta("pitanga_dourada", false, j).preco == 1080 and Oficina.preco_loja(j, "pocao", 100) == 90, "bandeira sua e 10% nas lojas")
	_ok(Mercado.oferta_fruta("pitanga_dourada", true, j).preco == Sobras.PRECOS.pitanga_dourada, "sobras não têm desconto")
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Cerco.desconto(j2, DOM + 6 * 86400) > 0.0 and Cerco.venceu_hoje(j2), "salva e vale até sábado")
	_ok(Cerco.desconto(j2, SEG + 13 * 86400) == 0.0 and Cerco.bandeira(j2, String(e.reino), SEG + 13 * 86400) == "", "acaba no outro domingo")
	_ok(Cerco.armar(j2, REINOS, DOM + 7 * 86400) and int(Cerco.estado(j2).fase) == 0 and (Cerco.estado(j2).usadas as Array).is_empty(), "e outro cerco começa do zero")
	var d := _novo()
	_dar_torres(d, "agua")
	Cerco.armar(d, REINOS)
	_ok(Cerco.defendendo(d) and String(Cerco.estado(d).rival) != "agua" and not Cerco.fase(d, 0).modo.has("objetivo"), "a sua Ordem na frente: você defende, sem portão para quebrar")
	for i in 3:
		Cerco.registrar(d, [], false)
	_ok(not Cerco.pode_lutar(d), "3 derrotas: só no outro domingo")
	_ok(ProximoPasso.lista(d, DOM).all(func(x): return x.id != "cerco"), "e o próximo passo não insiste")


func _luta(j: Jogador, a: Dictionary, time: Array[Mistico], semente: int, pensa: bool) -> bool:
	var ini := Rivais.montar(j, String(a.rival), 3, int(a.nivel), 0, [])
	var md: Dictionary = Modos.modo("mago").duplicate(true)
	md.merge(a.modo, true)
	var b := BatalhaEstrategica.new(time, ini, md, semente, j.deck, Rivais.deck(String(a.rival)))
	b.esperteza = float(a.esperteza)
	b.forca_rival = float(a.forca)
	b.comecar()
	var k := 0
	while b.pode_agir() and k < 300:
		k += 1
		if pensa:
			b.acao_automatica()
		else:
			b.acao_do_plano()
	for m in time:
		m.hp = m.hp_max
		m.buffs.clear()
	return b.estado == Batalha.Estado.VITORIA


func _medir() -> void:
	var j := _novo()
	var v := {}
	for o in Ginasios.ordens():
		if o == "agua":
			continue
		_dar_torres(j, String(o))
		Cerco.estado(j).sem = -1
		Cerco.armar(j, REINOS)
		for k in 3:
			var a := Cerco.fase(j, k)
			for s in 12:
				for p in 2:
					var pos := (s * 3 + k * 3) % (j.estabulo.size() - 3)
					var time: Array[Mistico] = []
					time.assign(j.estabulo.slice(pos, pos + 3))
					v[[k, p]] = int(v.get([k, p], 0)) + int(_luta(j, a, time, 50 + s, p == 0))
	for k in 3:
		print("  fase %d: pensando %d%%, no Auto %d%%" % [k + 1, roundi(v[[k, 0]] / 0.72), roundi(v[[k, 1]] / 0.72)])
	_ok(v[[0, 0]] > v[[2, 0]] and v[[2, 0]] / 0.72 >= 25.0, "aperta até o trono, mas dá para vencer")


func _foto(nome: String) -> void:
	await create_timer(0.5).timeout
	if com_janela:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _mundo() -> void:
	var j := _novo()
	for x in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[x] = true
	j.mundo["mapa"] = "reino_fogo"
	Passos.estado(j)
	_dar_torres(j, "fogo")
	Cerco.armar(j, ["reino_fogo"])
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.6).timeout
	for i in 60:
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		await process_frame
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.3).timeout
	mundo.bloqueado = false
	_ok(mundo.mapa.id == "reino_fogo" and CercoUI.CELULAS.all(func(c): return String(mundo.mapa.extras.get(c, "")).begins_with("cerco|")), "as duas bandeiras estão na frente do castelo")
	for r in ["agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var mp := Mapa.carregar("reino_" + r)
		_ok(CercoUI.CELULAS.all(func(c): return mp.passavel(c)), "%s tem lugar para as bandeiras" % r)
		_ok([Vector2i(35, 14), Vector2i(36, 14)].all(func(c): return mp.passavel(c)), "%s: a porta continua livre" % r)
	mundo.pos = Vector2i(35, 16)
	mundo.pos_vis = Vector2(mundo.pos)
	await create_timer(0.8).timeout
	await _foto("cerco_mapa")
	mundo.bloqueado = false
	var ui: CercoUI = mundo.cerco_ui
	ui.interagir("cerco|")
	await _foto("cerco_tela")
	_ok(ui.tela.btn_lutar != null and not ui.tela.btn_lutar.disabled, "dá para lutar")
	ui.tela._abrir_escolha()
	await _foto("cerco_escolha")
	ui.tela._fechar_escolha()
	for k in 3:
		ui.tela.btn_lutar.pressed.emit()
		await create_timer(0.8).timeout
		var ls: Array = mundo.camada_modal.get_children().filter(func(x): return x is TelaEstrategica)
		_ok(ls.size() == 1, "a luta %d abre" % (k + 1))
		if ls.size() != 1:
			break
		if k == 0:
			await _foto("cerco_luta")
		ls[0].batalha.estado = Batalha.Estado.VITORIA
		ls[0].terminou.emit(ls[0].batalha)
		await create_timer(0.8).timeout
		_ok(int(Cerco.estado(j).fase) == k + 1, "a fase %d conta" % (k + 1))
		if k == 0:
			await _foto("cerco_fase_vencida")
	await _foto("cerco_vitoria")
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.3).timeout
	mundo.bloqueado = false
	mundo.abrir_loja()
	await _foto("cerco_mercado")
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.3).timeout
	Eventos.t_teste = SEG + 86400 * 2
	mundo.bloqueado = false
	ui.abrir()
	await _foto("cerco_espera")
	mundo.free()
