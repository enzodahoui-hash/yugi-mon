extends SceneTree
## Mede a duração real das batalhas com as animações (regra da Fase J: no máximo +15%).
## Fora da suíte: rode com vídeo, antes e depois de mexer nas animações:
##   godot --path jogo -s res://tests/medir_animacao.gd
## Batalhas estratégicas com times e sementes fixos (os mesmos eventos antes e depois: só muda o tempo
## das animações) e selvagens pela interface, com semente fixa. Velocidade ×1, efeitos completos.

const SEMENTES := [11, 22, 33]


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_medir_animacao.json"
	Config.caminho = "user://teste_config_medir.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	Dados.garantir()
	Engine.time_scale = 1.0
	var total_e := 0.0
	var rodadas := 0
	for s in SEMENTES:
		var r := await _estrategica(s)
		total_e += r[0]
		rodadas += r[1]
	var total_c := 0.0
	var turnos := 0
	for s in SEMENTES:
		var r := await _classica(s)
		total_c += r[0]
		turnos += r[1]
	print("MEDIDA estratégica: %.1f s em %d batalhas (%d rodadas, %.2f s por rodada)" % [total_e, SEMENTES.size(), rodadas, total_e / maxf(1, rodadas)])
	print("MEDIDA selvagem: %.1f s em %d batalhas (%d turnos, %.2f s por turno)" % [total_c, SEMENTES.size(), turnos, total_c / maxf(1, turnos)])
	quit()


func _estrategica(semente: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var t: Array[Mistico] = []
	for id in ["ventrilho", "silvanteon", "jabutita"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		t.append(m)
	var ini: Array[Mistico] = []
	for id in ["botareu", "socalim", "nevascor"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		ini.append(m)
	var tela := TelaEstrategica.new()
	tela.time_jogador = t
	tela.time_inimigo = ini
	tela.modo = Modos.modo("mago")
	tela.nome_adversario = "Medida"
	root.add_child(tela)
	await process_frame
	tela.batalha.rng.seed = semente
	var t0 := Time.get_ticks_msec()
	tela.comecar_luta()
	var b := tela.batalha
	for i in 200000:
		if b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA] and not tela.tocando:
			break
		if not tela.tocando and b.pode_agir():
			tela.jogar_automatico()
		await process_frame
	var dur := (Time.get_ticks_msec() - t0) / 1000.0
	var rod := b.rodada
	tela.queue_free()
	await process_frame
	return [dur, rod]


func _classica(semente: int) -> Array:
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.rng.seed = semente
	var ids: Array = ["brasalim", "marevoa", "ramagal"]
	for id in ids:
		cena._alternar(id, true)
	cena.inimigo_id = "granitor"
	cena._comecar_teste()
	cena.batalha.rng.seed = semente
	var t0 := Time.get_ticks_msec()
	for i in 200000:
		await process_frame
		if cena._tocando:
			continue
		var b: Batalha = cena.batalha
		match b.estado:
			Batalha.Estado.AGUARDANDO_JOGADOR:
				for n in cena.caixa_golpes.get_children():
					if n is Button and not n.disabled:
						n.pressed.emit()
						break
			Batalha.Estado.TROCA_OBRIGATORIA:
				for n in cena.caixa_troca.get_children():
					if n is Button and not n.disabled:
						n.pressed.emit()
						break
			_:
				break
	var dur := (Time.get_ticks_msec() - t0) / 1000.0
	var turnos: int = cena.batalha.turno
	cena.queue_free()
	await process_frame
	return [dur, turnos]
