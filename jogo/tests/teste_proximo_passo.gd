extends SceneTree
## F2: sem missão aberta, o pergaminho mostra o que está mais perto de acabar e um toque abre.

var falhas := 0


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_proximo.json"
	Dados.garantir()
	Eventos.desligado = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var t := Rotina.agora()
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = 45
	_ok(not ProximoPasso.atual(j, t).is_empty(), "nível 45 sempre tem próximo passo")
	for nv in [5, 12, 20, 30, 45, 60]:
		var x := Jogador.novo("Teste", "agua", rng)
		x.nivel = nv
		_ok(not ProximoPasso.atual(x, t).is_empty(), "nível %d tem próximo passo" % nv)
	# meta quase no fim ganha das outras
	MetaSemana.estado(j, t)
	j.diario["totens_girados"] = int(j.diario.get("totens_girados", 0)) + 14
	var p := ProximoPasso.atual(j, t)
	_ok(p.id == "meta_totens" and p.acao == "semana" and String(p.texto).contains("14 de 15"), "mostra a meta quase pronta: %s" % [p])
	# série aberta no 4º duelo
	Circuito.comecar(j, rng, t)
	Circuito.estado(j, t).serie.res = [true, true, false, true]
	_ok(ProximoPasso.lista(j, t).any(func(x): return x.id == "circuito_serie" and String(x.texto).contains("falta 1 duelo")), "série aberta aparece")
	# prêmio pronto vem na frente
	DesafioMes.estado(j).andares = {"0": {"estrelas": 3, "time": []}, "1": {"estrelas": 3, "time": []}}
	_ok(ProximoPasso.atual(j, t).id in ["desafio_premio", "meta_premio"], "prêmio esperando vem primeiro")
	# Oficina
	var r := Jogador.novo("Teste", "agua", rng)
	r.nivel = 6
	r.inventario.aco_negro = 2000
	_ok(ProximoPasso.lista(r, t).any(func(x): return x.acao == "oficina"), "Oficina aparece quando falta pouco Aço")
	r.inventario.aco_negro = 0
	_ok(not ProximoPasso.lista(r, t).any(func(x): return x.acao == "oficina"), "sem Aço, a Oficina não aparece")
	var t0 := Time.get_ticks_usec()
	for i in 5: ProximoPasso.lista(j, t)
	_ok(Time.get_ticks_usec() - t0 < 250000, "a conta é rápida (%d us em 5)" % (Time.get_ticks_usec() - t0))
	# no mundo
	var j2 := Jogador.novo("Teste", "agua", rng)
	j2.nivel = 45
	j2.missoes.clear()
	j2.mundo["tutorial_visto"] = true
	j2.diario.batalhas = 30
	MetaSemana.estado(j2, t)
	j2.diario["totens_girados"] = 14
	var m: Control = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j2
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	for i in 40: await process_frame
	for i in 80:  # falas da chegada
		if not m.bloqueado: break
		m._avancou.emit()
		for k in 6: await process_frame
	for id in j2.missoes: j2.missoes[id].estado = "concluida"
	j2.mundo["cronica"] = {}
	_ok(m._missao_em_aberto() == "", "sem missão aberta")
	var txt: String = m._texto_da_missao()
	_ok(txt.contains("Próximo passo · "), "o pergaminho mostra: " + txt)
	m.hud_missao.text = txt
	m.set_process(false)
	for i in 3: await process_frame
	m.hud_missao.text = txt
	for i in 2: await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/proximo_passo.png")
	m._proximo_t = -99999
	m.seguir_proximo_passo()
	for i in 20: await process_frame
	_ok(m.tela_rotina != null and is_instance_valid(m.tela_rotina) and m.tela_rotina.aba == "semana", "um toque abre a Meta da semana")
	print("Teste do próximo passo: OK" if falhas == 0 else "Teste do próximo passo: %d FALHA(S)" % falhas)
	quit(1 if falhas else 0)
