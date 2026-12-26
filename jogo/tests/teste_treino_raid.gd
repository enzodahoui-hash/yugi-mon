extends SceneTree
## V4: a fenda de treino do nível 18 ao 29 (uma por semana, sem pergaminho, fica até vencer) e as 3 dicas.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_treino_raid.json"
	Dados.garantir()
	rng.seed = 8
	_regras()
	if DisplayServer.get_name() != "headless":
		await _telas()
	print("TREINO OK" if falhas == 0 else "TREINO: %d falha(s)" % falhas)
	quit(falhas)


func _regras() -> void:
	var t := Raids.agora()
	var agua := Mapa.carregar("reino_agua")
	var fogo := Mapa.carregar("reino_fogo")
	var j := Jogador.novo("T", "agua", rng)
	j.nivel = 17
	Raids.atualizar_fendas(j, agua, rng, t)
	_ok(Raids.treino_de(j).is_empty(), "no 17 ainda não há treino")
	j.nivel = 18
	_ok(Raids.atualizar_fendas(j, agua, rng, t), "no 18 a fenda aparece")
	var tr := Raids.treino_de(j)
	_ok(tr.get("mapa", "") == "reino_agua" and Raids.aberta(tr.f, t) and int(tr.f.estrelas) == 1, "já nasce aberta, com 1 estrela")
	_ok(int(Raids.regra(tr.f).nivel_rel) == -2 and int(Raids.estrela(1).nivel_rel) == 0, "o treino é mais leve e não muda a raid normal")
	Raids.atualizar_fendas(j, agua, rng, t + 5)
	_ok(Raids.fendas_de(j, "reino_agua", t).size() == 1, "só existe uma")
	Raids.atualizar_fendas(j, fogo, rng, t + 9)
	_ok(Raids.treino_de(j).mapa == "reino_fogo" and Raids.fendas_de(j, "reino_agua", t).is_empty(), "ela acompanha o mago ao outro reino")
	# vitória fecha a semana
	var f: Dictionary = Raids.treino_de(j).f
	var time: Array[Mistico] = [Mistico.criar(j.estabulo[0].especie_id, 18, rng)]
	var b := BatalhaRaid.new(time, Raids.criar_chefe(f, 18, 1, rng), Modos.modo("raid"), Raids.info(f), 1)
	b.comecar()
	b.estado = Batalha.Estado.VITORIA
	Raids.aplicar_resultado(j, f, b, [], rng)
	_ok(not Raids.treino_disponivel(j) and int(j.raid.treinos) == 1, "vencer fecha o treino da semana")
	Raids.atualizar_fendas(j, fogo, rng, t + 20)
	_ok(Raids.treino_de(j).is_empty(), "a fenda some")
	_ok(Raids.treino_disponivel(j, t + 8 * 86400), "na outra semana tem de novo")
	var seg := Eventos._segunda(t) + 7 * 86400 + 3600
	var vezes := {}
	for d in 7:
		vezes[Raids.vez_do_treino(seg + d * 86400)] = true
	_ok(Raids.vez_do_treino(seg) != Raids.vez_do_treino(seg + 86400) and Raids.vez_do_treino(seg + 4 * 86400) != Raids.vez_do_treino(seg + 5 * 86400) \
		and Raids.vez_do_treino(seg + 5 * 86400) == Raids.vez_do_treino(seg + 7 * 86400) and vezes.size() == 3, "abre na terça e no sábado")
	var aco := int(j.inventario.aco_negro)
	Raids.aplicar_resultado(j, f, b, [], rng)
	_ok(int(j.inventario.aco_negro) - aco < 800, "o segundo treino da semana paga metade (%d)" % (int(j.inventario.aco_negro) - aco))
	j.nivel = 30
	_ok(not Raids.treino_disponivel(j, t + 8 * 86400), "do 30 em diante, só as raids de verdade")
	_ok(Passos.feita(j, Passos.passo("raid")), "e o passo do nível 18 está feito")


func _foto(nome: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/treino_%s.png" % nome)


func _telas() -> void:
	var m = load("res://scenes/mundo.tscn").instantiate()
	var j := Jogador.novo("Léo", "agua", rng)
	j.nivel = 18
	j.mundo["tutorial_visto"] = true
	j.mundo["novato"] = false
	j.diario.batalhas = 60
	j.diario.capturas = 9
	for p in Passos.lista():
		if String(p.id) != "raid":
			Passos.estado(j).feitos[p.id] = true
	for id in Raids.candidatos_chefe("final").slice(0, 4):
		var x := Mistico.criar(String(id), 18, rng)
		x.sortear_golpes(rng)
		j.adicionar_mistico(x)
	m.jogador = j
	root.add_child(m)
	for i in 10:
		await process_frame
	var ag := Mapa.carregar("reino_agua")
	m._entrar_mapa("reino_agua", ag.encontrar("X")[0] + Vector2i.DOWN)
	m._atualizar_fendas()
	var tr := Raids.treino_de(j)
	_ok(not tr.is_empty(), "o mundo abriu o treino")
	if tr.is_empty():
		return
	m.passos_ui.processar(9.0)
	m.pos = Vector2i(int(tr.f.x), int(tr.f.y) + 3)
	m.pos_vis = Vector2(m.pos)
	await create_timer(1.6).timeout
	for c in m.camada_modal.get_children():  # o Presente do Dia se apresenta sozinho
		m._fechar_modal(c)
	await create_timer(0.3).timeout
	await _foto("torre")
	m.abrir_fenda(tr.f)
	await _foto("entrada")
	m._fenda_escolhida.emit([j.estabulo.slice(0, 5).map(func(x): return x.uid)])
	for i in 6:
		await process_frame
	var luta: TelaEstrategica = null
	for c in m.camada_modal.get_children():
		if c is TelaEstrategica:
			luta = c
	_ok(luta != null and luta.licao and Raids.pergaminhos(j) == 1, "entra com as dicas e sem gastar pergaminho")
	if luta:
		await create_timer(1.0).timeout
		_ok(not luta.automatico, "a primeira vem com o Auto desligado")
		luta.comecar_luta()
		await create_timer(2.5).timeout
		_ok(luta._dica_licao != null and luta._dica_licao.visible, "a dica aparece na sua vez")
		await _foto("dica")
