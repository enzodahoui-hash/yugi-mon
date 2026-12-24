extends SceneTree
## Descanso de quem ficou fora (V6), golpe certeiro da mina (V5), Vigília por horas e Hora Ativa (X1).

var falhas := 0
var rng := RandomNumberGenerator.new()
var m
const DIA := 86400


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_voltar.json"
	Dados.garantir()
	rng.seed = 5
	_descanso()
	_horas()
	await _mundo()
	print("VOLTAR OK" if falhas == 0 else "VOLTAR: %d falha(s)" % falhas)
	quit(falhas)


func _descanso() -> void:
	var t := 1_800_000_000
	var j := Jogador.novo("T", "agua", rng)
	_ok(Descanso.chegar(j, t).ganhou == 0, "a primeira entrada não dá nada")
	_ok(Descanso.chegar(j, t + DIA).fora == 0, "jogar em dias seguidos não é ficar fora")
	var r := Descanso.chegar(j, t + 3 * DIA)
	_ok(r.fora == 1 and r.ganhou == 10 and Descanso.lutas(j) == 10, "um dia fora guarda 10 lutas")
	Descanso.chegar(j, t + 13 * DIA)
	_ok(Descanso.lutas(j) == 30, "guarda no máximo 3 dias")
	Descanso.chegar(j, t + 2 * DIA)
	_ok(Descanso.lutas(j) == 30, "relógio para trás não tira nem dá")
	# paga em dobro na luta, e só nela
	var c := Mistico.criar("bolhudo" if Dados.especies.has("bolhudo") else String(Dados.especies.keys()[0]), 20, rng)
	j.adicionar_mistico(c) if j.has_method("adicionar_mistico") else j.criaturas.append(c)
	Colecao.dar_xp_mistico(j, c, 50, false)
	var simples: int = c.xp
	_ok(Descanso.usar(j) != "" and Descanso.lutas(j) == 29 and Descanso.mult() == 2, "a luta gasta um descanso")
	c.xp = 0
	Colecao.dar_xp_mistico(j, c, 50, false)
	_ok(c.xp == simples * 2, "XP em dobro: %d e %d" % [simples, c.xp])


func _horas() -> void:
	_ok(Vigilia.rende(0) == 1.0 and Vigilia.rende(4 * 3600 - 1) == 1.0, "4 horas cheias")
	_ok(Vigilia.rende(4 * 3600) == 0.6 and Vigilia.rende(8 * 3600 - 1) == 0.6, "da 5ª à 8ª, 60%")
	_ok(Vigilia.rende(8 * 3600) == 0.3 and Vigilia.rende(12 * 3600) == 0.3, "depois, 30%")
	var j := Jogador.novo("H", "agua", rng)
	var t := 1_800_000_000
	_ok(HoraAtiva.usar(j, 3500.0, t) == 1.5 and is_equal_approx(HoraAtiva.resta(j, t), 100.0), "a Hora Ativa paga 50% a mais")
	HoraAtiva.usar(j, 200.0, t)
	_ok(HoraAtiva.usar(j, 7.0, t) == 1.0, "acaba com 1 hora")
	_ok(HoraAtiva.usar(j, 7.0, t + DIA) == 1.5, "volta no dia seguinte")


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _quadros(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/voltar_%s.png" % nome)


func _mundo() -> void:
	m = load("res://scenes/mundo.tscn").instantiate()
	var j := Jogador.novo("Léo", "agua", rng)
	j.nivel = 12
	j.mundo["tutorial_visto"] = true
	j.mundo["novato"] = false
	j.mundo["descanso"] = {"dia": Rotina.dia(Rotina.agora()) - 10, "lutas": 0}
	j.diario.batalhas = 30
	m.jogador = j
	root.add_child(m)
	await _quadros(6)
	var tela = null
	for c in m.camada_modal.get_children():
		if c is TelaVolta:
			tela = c
	_ok(tela != null and tela.dias == 9, "depois de 7 dias a tela de volta aparece")
	await _foto("tela")
	if tela:
		m._fechar_modal(tela)
	await _quadros(3)
	_ok(not m.bloqueado, "fechar devolve o jogo")
	# golpe certeiro
	var mp := Mapa.carregar("int_mina_ozne_1")
	var onde := Vector2i(-1, -1)
	for y in mp.altura:  # chão livre ao lado de uma pedra
		for x in mp.largura:
			var c := Vector2i(x, y)
			if onde.x < 0 and mp.passavel(c):
				for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
					if mp.dentro(c + d) and m.PEDRA_LETRA.has(mp.tile(c + d)):
						onde = c
	m._entrar_mapa("int_mina_ozne_1", onde)
	await _quadros(4)
	if m.pedras.is_empty():
		_ok(false, "o teste precisa de um mapa com pedras (%s)" % m.mapa.id)
		return
	var cel := Vector2i(-1, -1)
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if m.pedras.has(m._k(m.pos + d)):
			cel = m.pos + d
			m.direcao = d
	_ok(cel.x >= 0, "há uma pedra ao lado")
	m._minerar_em(cel)
	var normal: float = m._duracao_da_batida()
	m._progresso_batida = 0.05
	_ok(not m.golpe_certeiro() and not m._acertou_golpe, "fora do dourado não acerta")
	m._progresso_batida = m._zona_golpe.x + 0.01
	_ok(not m.golpe_certeiro(), "uma tentativa por batida")
	m._nova_batida(false)
	m._progresso_batida = m._zona_golpe.x + m._zona_golpe.y / 2.0
	_ok(m._minerar_em(cel) == null and m._acertou_golpe, "apertar no dourado acerta sem recomeçar a batida")
	await _foto("golpe")
	m._nova_batida(m._acertou_golpe)
	_ok(absf(m._duracao_da_batida() / normal - 0.643) < 0.01, "a próxima vem em 64% do tempo")
	m._nova_batida(false)
	_ok(is_equal_approx(m._duracao_da_batida(), normal), "sem acertar, volta ao normal")
	var a0: int = j.inventario.aco_negro
	m._aplicar_batida(m.pedras[m._k(cel)], cel, false)
	_ok(j.inventario.aco_negro > a0 and HoraAtiva.resta(j) < 3600.0, "minerar com a mão gasta a Hora Ativa")
