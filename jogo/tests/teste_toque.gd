extends SceneTree
## Celular (Fase O, seção 6): joystick e botão de ação com vários dedos, tamanho da interface, qualidade e
## botões do Editor. Os eventos entram pela janela, como os de verdade. Com vídeo, salva prints do HUD em 100, 125 e 150%.

var falhas := 0
var mundo


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_toque.json"
	Config.caminho = "user://teste_config_toque.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Dados.garantir()
	Festas.desligada = true
	_config()
	_direcoes()
	await _no_mundo()
	Config.recarregar()
	Engine.max_fps = 0
	print("teste_toque: %s" % ("tudo certo, OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _config() -> void:
	_ok(Config.toque() == "auto" and Config.escala_ui() == 100 and Config.qualidade() == "alta", "valores de fábrica")
	Config.definir_escala_ui(125)
	Config.definir_qualidade("baixa")
	_ok(not Config.efeitos_completos() and not Config.animacoes_completas() and Engine.max_fps == 30, "Baixa simplifica a batalha e trava em 30")
	Config.recarregar()
	_ok(Config.escala_ui() == 125 and Config.qualidade_baixa(), "fica guardado no config.cfg")
	Config.definir_qualidade("alta")
	_ok(Config.efeitos_completos() and Config.animacoes_completas() and Engine.max_fps == 0, "Alta devolve tudo")
	Config.definir_escala_ui(77)
	_ok(Config.escala_ui() == 100, "tamanho estranho volta a 100")
	_ok(Tema.curto(950) == "950" and Tema.curto(80700) == "80,7 mil" and Tema.curto(1250000) == "1,2 mi", "números curtos: %s %s" % [Tema.curto(80700), Tema.curto(1250000)])


func _direcoes() -> void:
	_ok(ControleToque.direcao_de(Vector2(5, 3), Vector2i.ZERO) == Vector2i.ZERO, "no meio, parado")
	_ok(ControleToque.direcao_de(Vector2(60, 10), Vector2i.ZERO) == Vector2i.RIGHT and ControleToque.direcao_de(Vector2(-60, 10), Vector2i.ZERO) == Vector2i.LEFT, "esquerda e direita")
	_ok(ControleToque.direcao_de(Vector2(4, -70), Vector2i.ZERO) == Vector2i.UP and ControleToque.direcao_de(Vector2(4, 70), Vector2i.ZERO) == Vector2i.DOWN, "cima e baixo")
	_ok(ControleToque.direcao_de(Vector2(50, 55), Vector2i.RIGHT) == Vector2i.RIGHT and ControleToque.direcao_de(Vector2(50, 55), Vector2i.DOWN) == Vector2i.DOWN, "na diagonal continua para onde ia")


func _tocar(i: int, p: Vector2, apertado: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = i
	t.position = p
	t.pressed = apertado
	root.push_input(t, true)


func _arrastar(i: int, p: Vector2) -> void:
	var t := InputEventScreenDrag.new()
	t.index = i
	t.position = p
	root.push_input(t, true)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _dentro(r: Rect2) -> bool:
	return Rect2(-1, -1, 1282, 722).encloses(r)


func _rect(n: Control) -> Rect2:
	return Rect2(n.position, n.size * n.scale)


func _no_mundo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var j := Jogador.novo("Dedos", "agua", rng)
	j.nivel = 30
	j.inventario.aco_negro = 80700
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.mundo["mapa"] = "reino_inicial"
	Casa.estado(j)["nivel"] = 4
	Casa.estado(j)["aviso_bau"] = true
	BausEspirito.verificar(j)
	Eventos.desligado = false
	ControleToque.ativo = false
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo._vaga_apresentada = true
	mundo.entrada_real = false
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await _quadros(5)
	mundo.entrada_real = true
	await create_timer(0.6).timeout
	var tq: ControleToque = mundo.toque
	_ok(not tq.visible, "no PC, sem toque, não aparece")
	_tocar(0, Vector2(900, 300), true)
	_tocar(0, Vector2(900, 300), false)
	await _quadros(3)
	_ok(ControleToque.ativo and tq.visible, "o primeiro toque liga os controles")
	# anda com o joystick para o lado que tiver caminho
	mundo.caminho.clear()
	var lado := Vector2i.ZERO
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		if mundo.mapa.passavel(mundo.pos + d) and mundo.mapa.passavel(mundo.pos + d * 2):
			lado = d
			break
	var de: Vector2i = mundo.pos
	var cj := tq.centro_joystick()
	_tocar(0, cj, true)
	_arrastar(0, cj + Vector2(lado) * 70.0)
	await create_timer(0.8).timeout
	_ok(lado != Vector2i.ZERO and Vector2(mundo.pos - de).dot(Vector2(lado)) >= 2.0, "o joystick anda: de %s para %s" % [de, mundo.pos])
	# o segundo dedo aperta Agir sem soltar o primeiro
	_tocar(1, tq.centro_acao(), true)  # conferido antes do próximo quadro: o Agir pode abrir uma conversa
	_ok(tq.direcao == lado and tq._dedo_acao == 1, "dois dedos ao mesmo tempo")
	await _foto("toque_100")
	_tocar(1, tq.centro_acao(), false)
	_tocar(0, cj, false)
	await _quadros(3)
	_ok(tq.direcao == Vector2i.ZERO, "soltou, parou")
	if mundo.bloqueado:  # o Agir abriu alguma conversa no caminho
		await _fechar_conversa()
	# Agir na frente de alguém abre a conversa, e o Agir some enquanto ela está aberta
	var oz: Vector2i = mundo.mapa.encontrar("O")[0]
	mundo.pos = oz + Vector2i.DOWN
	mundo.pos_vis = Vector2(mundo.pos)
	mundo.direcao = Vector2i.UP
	await _quadros(4)
	_ok(mundo.dica.text != "" and not mundo.dica.text.contains("[E]"), "a dica não fala de tecla: %s" % mundo.dica.text)
	_tocar(0, tq.centro_acao(), true)
	_tocar(0, tq.centro_acao(), false)
	await _quadros(4)
	_ok(mundo.bloqueado and mundo._modal_e_dialogo() and not tq.visible, "Agir conversa")
	await _fechar_conversa()
	# tamanhos: nada sai da tela nem fica um por cima do outro
	for es in [100, 125, 150]:
		Config.definir_escala_ui(es)
		await _quadros(4)
		var s: float = es / 100.0
		_ok(is_equal_approx(mundo.barra_hud.scale.x, s), "a barra segue o tamanho %d%%" % es)
		var pecas := {"painel": mundo._hud_painel, "missão": mundo.painel_missao, "minimapa": mundo.painel_minimapa, "barra": mundo.barra_hud}
		for a in pecas:
			_ok(_dentro(_rect(pecas[a])), "%d%%: %s dentro da tela %s" % [es, a, _rect(pecas[a])])
			for b in pecas:
				_ok(a == b or not _rect(pecas[a]).intersects(_rect(pecas[b])), "%d%%: %s não cobre %s" % [es, a, b])
			for c in [tq.centro_joystick(), tq.centro_acao()]:
				var perto: Vector2 = c.clamp(_rect(pecas[a]).position, _rect(pecas[a]).end)
				_ok(perto.distance_to(c) > 56.0, "%d%%: controles livres de %s" % [es, a])
		if es > 100:
			await _foto("toque_%d" % es)
			mundo._abrir_grupo(mundo.barra_hud.get_child(5), [["pergaminho", "Diário", "J", "Missões", func(): pass], ["pergaminho", "Trajes", "V", "Roupas", func(): pass]])
			await _quadros(2)
			var gp: Control = mundo._grupo_aberto.get_child(1)
			_ok(_dentro(_rect(gp)), "%d%%: o menu da barra cabe: %s" % [es, _rect(gp)])
			mundo._fechar_grupo()
	mundo._dialogo(["Ozne: \"Uma fala comprida para ver se cabe na caixa grande: os sete reinos guardam segredos que nem a Academia conhece, e cada um deles espera por quem tiver coragem de procurar.\""])
	await create_timer(1.4).timeout
	await _foto("toque_dialogo_150")
	var cx: Control = mundo.camada_modal.get_child(mundo.camada_modal.get_child_count() - 1)
	_ok(_dentro(Rect2(cx.position, cx.size)), "a fala grande cabe na tela: %s" % Rect2(cx.position, cx.size))
	await _fechar_conversa()
	# em casa: HUD normal, joystick ao lado do painel e botões no Editor
	mundo.entrada_real = false
	Casa.montar(j, "casa_jogador_4")
	mundo._teleporte("casa_jogador_4", Vector2i(-1, -1), "Casa")
	while not Casa.eh_casa(mundo.mapa.id):
		await process_frame
	await create_timer(1.8).timeout
	mundo.entrada_real = true
	await _quadros(3)
	_ok(mundo.barra_hud.scale == Vector2.ONE and mundo.barra_hud.position.y == 638.0, "em casa volta ao tamanho normal")
	_ok(tq.centro_joystick().x - ControleToque.RAIO > mundo.casa_ui.painel.position.x + mundo.casa_ui.painel.size.x, "o joystick não cobre o painel da casa")
	await _foto("toque_casa")
	mundo.casa_ui.alternar_decorar()
	await _quadros(2)
	_ok(not tq.visible, "no Editor o joystick sai da frente")
	mundo.casa_ui.no_movel("girar")
	mundo.casa_ui.sel = 0
	var giro := int(Casa.estado(j).moveis[0].get("giro", 0))
	mundo.casa_ui.no_movel("girar")
	_ok(int(Casa.estado(j).moveis[0].giro) != giro, "o botão Girar funciona")
	await _foto("toque_editor")
	mundo.casa_ui.sair_decorar()
	Config.definir_toque("nunca")
	ControleToque.conferir()
	await _quadros(2)
	_ok(not tq.visible, "opção Nunca esconde")
	Config.definir_toque("auto")
	ControleToque.ativo = true
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_D
	tecla.pressed = true
	root.push_input(tecla, true)
	await _quadros(2)
	_ok(not ControleToque.ativo, "voltou para o teclado, os controles somem")
	mundo.queue_free()
	await process_frame


func _fechar_conversa() -> void:
	for i in 40:
		if not mundo.bloqueado:
			break
		mundo._avancou.emit()
		await process_frame
	await _quadros(2)
	_ok(not mundo.bloqueado, "a conversa terminou")


func _foto(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
