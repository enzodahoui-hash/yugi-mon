extends SceneTree
## Os primeiros minutos de um jogo novo: abertura curta, interface simples até a primeira captura, um letreiro
## de cada vez no centro da tela e avisos que não se repetem. Com janela, salva prints (inicio_*).

var falhas := 0
var mundo: Control


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


## Primeiro duelo do jogo: Auto desligado só nele, três dicas e a preferência do jogador intacta.
func _licao() -> void:
	var antes := Config.batalha_automatica()
	Config.definir_batalha_automatica(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cena := TelaEstrategica.new()
	cena.licao = true
	cena.automatico = false
	cena.jogador = Jogador.novo("Lina", "floresta", rng)
	var meus: Array[Mistico] = [Mistico.criar("brasalim", 8, rng), Mistico.criar("caprito", 8, rng)]
	var deles: Array[Mistico] = [Mistico.criar("fumarel", 6, rng), Mistico.criar("caprito", 6, rng)]
	cena.time_jogador = meus
	cena.time_inimigo = deles
	cena.nome_adversario = "Soldado do Eclipse"
	cena.modo = Modos.modo("mago").duplicate(true)
	cena.nivel_rival = "aluno"
	root.add_child(cena)
	for i in 5: await process_frame
	cena.comecar_luta()
	var vistas := {}
	var fim := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < fim and vistas.size() < 3 and not cena.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		await process_frame
		if cena._dica_licao and cena._dica_licao.visible:
			var t: String = (cena._dica_licao.get_child(0) as Label).text
			if not vistas.has(t):
				vistas[t] = true
				if vistas.size() == 1:
					await _foto("duelo_dica")
			elif not cena.tocando:
				cena._agir(func(): cena.batalha.acao_automatica())
	_ok(vistas.size() >= 2, "as dicas aparecem no primeiro duelo (%d)" % vistas.size())
	cena._alternar_auto()
	_ok(Config.batalha_automatica(), "mexer no Auto da lição não muda a preferência")
	cena.free()
	Engine.time_scale = 1.0
	Config.definir_batalha_automatica(antes)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_primeiros_minutos.json"
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Eventos.desligado = false
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = Jogador.novo("Lina", "floresta", rng)
	mundo.entrada_real = false
	root.add_child(mundo)
	for i in 30: await process_frame
	var simples: bool = mundo.COMECO_SIMPLES  # proposta que espera o ok do dono
	_ok(mundo.novato() == simples, "jogo novo começa com a interface simples só com a proposta ligada")
	for b in [mundo.btn_rotina, mundo.btn_mago, mundo.btn_criaturas, mundo.semana_ui.botao, mundo.festa_ui.botao]:
		_ok(not simples or not b.visible, "botão guardado até a primeira captura")
	_ok(not mundo._letreiro_na_tela(), "nada de letreiro por cima da primeira conversa")
	_ok(not simples or mundo._letreiros.is_empty(), "com a abertura simples, o convite da festa nem entra na fila")
	await create_timer(1.0).timeout
	await _foto("abertura")
	var falas := 0
	while mundo.bloqueado and falas < 40:
		mundo._avancou.emit()
		await process_frame
		if mundo.bloqueado:
			mundo._avancou.emit()
			await process_frame
		falas += 1
	_ok(falas <= (8 if simples else 12), "abertura sem falas a mais (foram %d)" % falas)

	# fim da primeira captura: nível, conquista e festa pedem o centro da tela no mesmo instante
	var j: Jogador = mundo.jogador
	var ini := Mistico.criar("caprito", 3, rng)
	j.adicionar_mistico(ini, "teste")
	j.time_ids.append(ini.uid)
	j.diario.capturas = 1
	j.nivel = 3
	mundo._recompensa("medalha_torneio", "Primeiro letreiro", "Texto do primeiro")
	mundo._recompensa("doce_universal", "Segundo letreiro", "Texto do segundo")
	mundo._toast_ganhos(["Caprito entrou no seu time! (+3 fragmentos, +100 Pó Arcano)", "+24 Essência Mística", "Você subiu para o nível de mago 3!", "+600 XP de mago pela captura (espécie nova)"])
	mundo._atualizar_hud()
	_ok(mundo.btn_rotina.visible and mundo.btn_mago.visible and mundo.btn_criaturas.visible, "a barra completa aparece depois da captura")
	_ok(mundo.toasts.get_child_count() <= 2, "ganhos da batalha num aviso só")
	_ok(not mundo.toasts.get_child(0).get_child(0).text.contains("Você subiu"), "subir de nível não se repete no aviso")
	var vistos: Array = []
	var fim := Time.get_ticks_msec() + 25000
	var fotos := 0
	while Time.get_ticks_msec() < fim:
		await process_frame
		var na_tela := mundo.get_children().filter(func(c): return c is Control and int(c.z_index) in [50, 60] and not c.is_queued_for_deletion())
		_ok(na_tela.size() <= 1, "um letreiro por vez (havia %d)" % na_tela.size())
		if na_tela.size() > 1:
			break
		if na_tela.size() == 1:
			if not na_tela[0].get_instance_id() in vistos:
				vistos.append(na_tela[0].get_instance_id())
			var r: Control = na_tela[0]
			if r.modulate.a > 0.99 and vistos.size() > fotos and mundo._t - mundo._letreiro_t > 0.9:
				fotos += 1
				_ok(r.position.x + r.size.x <= 866.0, "o letreiro não entra na coluna dos avisos")
				await _foto("letreiro_%d" % fotos)
		elif mundo._letreiros.is_empty() and vistos.size() >= 3:
			break
	_ok(vistos.size() >= 3, "todos os letreiros tiveram a sua vez (%d)" % vistos.size())
	# tela aberta por cima de um letreiro que ninguém leu: ele sai e volta quando a tela fecha
	mundo._letreiros.clear()
	mundo.bloqueado = false
	mundo._recompensa("floco_estrela", "Festa!", "Texto da festa")
	for i in 3:
		await process_frame
	_ok(mundo._letreiro_na_tela(), "o letreiro apareceu")
	mundo.abrir_mochila()
	for i in 3:
		await process_frame
	_ok(not mundo._letreiro_na_tela() and mundo._letreiros.size() == 1, "o letreiro não fica por cima da tela")
	# resumo de conquistas: some com a tela aberta e segura os cliques com ela fechada
	mundo._mostrar_resumo_conquistas(Conquistas.lista().slice(0, 1), 0.0)
	for i in 2:
		await process_frame
	_ok(not mundo._resumo_conquistas.visible, "o resumo espera a tela fechar")
	mundo._fechar_modal(mundo.camada_modal.get_child(-1))
	for i in 2:
		await process_frame
	_ok(mundo._resumo_conquistas.visible and mundo._resumo_conquistas.mouse_filter == Control.MOUSE_FILTER_STOP and mundo._resumo_conquistas.size.x >= 1280, "o resumo segura os cliques")
	mundo._resumo_conquistas.free()
	await process_frame
	await process_frame
	_ok(mundo._letreiro_na_tela(), "e o letreiro volta depois")
	if is_instance_valid(mundo._letreiro):
		mundo._letreiro.free()
	mundo._letreiros.clear()
	# a porta da Arena é onde o caminho termina: ela tem de abrir o duelo
	for y in mundo.mapa.altura:
		for x in mundo.mapa.largura:
			if mundo.mapa.tile(Vector2i(x, y)) == "a":
				_ok(mundo._texto_dica(Vector2i(x, y)).contains("Arena"), "a porta da Arena diz que dá para duelar")
	# primeira luta: sem vantagem contra a criatura do jogador e com até 85% do PM dela, para qualquer inicial
	var area_ini: Array = mundo.mapa.especies_selvagens if not mundo.mapa.especies_selvagens.is_empty() else ["caprito"]
	for id in Dados.especies:
		if Dados.linha_de(id)[0] != id or String(Dados.especies[id].raridade) in ["epica", "lendaria", "suprema"]:
			continue
		var meu := Mistico.criar(id, 5, rng)
		var s := Campanha.primeiro_selvagem(area_ini, meu, rng)
		_ok(s.pm() <= meu.pm() * 0.85, "1ª luta de %s: %s tem %d de PM contra %d" % [id, s.nome, s.pm(), meu.pm()])
	# a missão da mina: 6 batidas, e a última sempre solta um item
	for v in 20:
		var jm := Jogador.novo("Mina", "fogo", rng)
		jm.missoes = {"m02_aco_negro": {"estado": "ativa", "progresso": 0}}
		_ok(int(Missoes.def("m02_aco_negro").objetivo.quantidade) == 6, "missão da mina com 6 batidas")
		for b in 5:
			_ok(not Missoes.ultima_batida(jm), "ainda não é a última")
			Missoes.registrar(jm, "minerar_batidas")
		_ok(Missoes.ultima_batida(jm), "a 6ª é a que solta o item")
		Missoes.registrar(jm, "minerar_batidas")
		_ok(jm.missoes.m02_aco_negro.estado == "pronta" and not Missoes.ultima_batida(jm), "fecha na 6ª")
	for t in Dados.mineracao.drops:
		_ok(PedraMineracao.criar(t).achado_comum() != "", "a pedra %s tem um achado para dar" % t)
	await _licao()
	# toda fase de vida do mago tem folha no mapa, nos dois gêneros
	var mago := Jogador.new()
	for g in ["menina", "menino"]:
		for n in [1, 15, 30, 50, 90]:
			mago.genero = g
			mago.nivel = n
			_ok(ResourceLoader.exists("res://arte/mapa/%s.png" % mago.sprite_mapa()), "%s nível %d com arte no mapa" % [g, n])
	# primeira vez em casa: a fala do baú nasce no meio da viagem e tem de esperar ela acabar
	mundo.bloqueado = false
	mundo._ir_casa_agora()
	fim = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < fim and not mundo._modal_e_dialogo():
		await process_frame
	_ok(mundo._modal_e_dialogo() and not mundo._viajando, "a fala da casa abre depois da viagem")
	for i in 10:
		await process_frame
	_ok(mundo.bloqueado, "com a fala aberta o jogo espera")
	await _foto("casa_fala")
	for i in 8:
		if mundo.bloqueado:
			mundo._avancou.emit()
			await process_frame
			await process_frame
	_ok(not mundo._modal_e_dialogo() and not mundo.bloqueado, "a fala da casa fecha e solta o jogo")
	j.efeitos.merge({"cha_estudo": 900.0})
	mundo._atualizar_hud()
	mundo._atualizar_efeitos_hud()
	for i in 10:
		await process_frame
	var pc: Control = mundo.casa_ui.painel
	_ok(pc.get_global_rect().position.y >= mundo._hud_painel.get_global_rect().end.y, "o painel da casa não cobre o do mago")
	_ok(pc.get_global_rect().end.y <= mundo.barra_hud.position.y, "o painel da casa não entra na barra (%d)" % int(pc.get_global_rect().end.y))
	await _foto("casa_painel")
	print("PRIMEIROS MINUTOS OK" if falhas == 0 else "PRIMEIROS MINUTOS: %d FALHAS" % falhas)
	quit()


func _foto(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/inicio_%s.png" % nome)
