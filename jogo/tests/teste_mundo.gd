extends SceneTree
## Mundo com um jogador novo (não usa o save real): diálogo de Ozne, andar,
## encontro na grama alta (batalha jogada até o fim), mineração e prints.

var cena: Control


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_mundo.json"  # nunca toca no save real
	Dados.garantir()
	Engine.time_scale = 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	cena = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = Jogador.novo("Teste", "fogo", rng)
	cena.jogador.tom_pele = 4
	cena.entrada_real = false  # ignora teclado e mouse reais durante o teste
	root.add_child(cena)
	for i in 30: await process_frame
	# muitos avisos no mesmo quadro (ex.: girar o totem) não podem congelar o jogo: ficam no máximo 3
	for i in 9:
		cena._toast("aviso %d" % i)
	assert(cena.toasts.get_child_count() == 3 and cena._toasts_fila.size() == 6, "no máximo 3 avisos na tela, o resto espera")
	for i in 5: await process_frame
	await _print("mundo_ozne")
	# segunda fala: o protagonista responde, com retrato e tom de pele
	cena._avancou.emit()
	for i in 30: await process_frame
	await _print("mundo_dialogo_retrato")
	# terceira fala: Ozne se apresenta, com o retrato dele
	cena._avancou.emit()
	for i in 30: await process_frame
	await _print("mundo_dialogo_ozne")
	# avança o diálogo de introdução
	for i in 40:
		if not cena.bloqueado:
			break
		cena._avancou.emit()
		for k in 8: await process_frame
	assert(not cena.bloqueado, "diálogo de introdução não terminou")
	# personagens da história: fala da Lina com o retrato dela
	cena._dialogo(["{feliz}Lina: \"Oi! Você é novo por aqui?\""])
	for i in 20: await process_frame
	await _print("mundo_dialogo_lina")
	cena._avancou.emit()
	for i in 10: await process_frame
	for d in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.DOWN]:
		cena._tentar_passo(cena.pos + d)
		for i in 12: await process_frame
	await _print("mundo_andou")

	# encontro na grama alta
	cena._encontro()
	var bat: Control = null
	for i in 400:
		await process_frame
		for c in cena.camada_modal.get_children():
			if c.get("batalha") != null:
				bat = c
		if bat and bat.batalha:
			break
	assert(bat != null, "batalha não abriu")
	for i in 60: await process_frame
	await _print("mundo_batalha")
	var b: Batalha = bat.batalha
	assert(b.guiada, "a primeira batalha deveria ser guiada")
	var turnos := 0
	while b.estado in [Batalha.Estado.AGUARDANDO_JOGADOR, Batalha.Estado.TROCA_OBRIGATORIA] and turnos < 300:
		while bat._tocando:
			await process_frame
		if b.estado == Batalha.Estado.TROCA_OBRIGATORIA:
			for i in b.time.size():
				if not b.time[i].caido():
					b.jogador_trocar(i)
					break
		else:
			# melhor golpe contra este inimigo (o 1º pode ser fraco contra o elemento dele)
			var melhor := 0
			var nota := -1.0
			for gi in b.mistico_ativo().golpes.size():
				var g: Dictionary = Dados.golpes[b.mistico_ativo().golpes[gi]]
				var v: float = float(g.poder) * Dados.multiplicador(g.elemento, b.inimigo.elementos)
				if v > nota:
					nota = v
					melhor = gi
			b.jogador_golpe(melhor)
		turnos += 1
		for i in 10: await process_frame
	print("batalha terminou em estado ", Batalha.Estado.keys()[b.estado], " após ", turnos, " turnos")
	assert(b.estado == Batalha.Estado.CAPTURA, "a batalha guiada deveria terminar em vitória")
	assert(is_equal_approx(b.chance_captura("cobre"), 1.0), "captura guiada deveria ser garantida")
	if b.estado == Batalha.Estado.CAPTURA:
		b.desistir_captura()
	while bat._tocando:
		await process_frame
	for i in 30: await process_frame
	bat.terminou.emit(b)
	for i in 30: await process_frame
	assert(not cena.bloqueado, "mundo continuou bloqueado após a batalha")
	assert(cena.jogador.mundo.get("batalha_guiada_feita", false), "batalha guiada não foi marcada")
	print("aço antes de minerar: ", cena.jogador.inventario.aco_negro)

	# mineração: procura a pedra mais próxima e minera 2 batidas
	var alvo := Vector2i(-1, -1)
	for k in cena.pedras:  # prefere uma pedra azul (pedreira), para mostrar o brilho especial
		var p: PackedStringArray = String(k).split(",")
		if alvo == Vector2i(-1, -1) or cena.pedras[k].tipo == "azul":
			alvo = Vector2i(int(p[0]), int(p[1]))
	# o mago fica ao lado da pedra, virado para ela (como no jogo)
	cena.pos = alvo + Vector2i.LEFT
	cena.pos_vis = Vector2(cena.pos)
	cena.direcao = Vector2i.RIGHT
	cena._revelar()
	cena.minerando = alvo
	var aco0: int = cena.jogador.inventario.aco_negro
	var lugar: Vector2i = cena.pos
	for i in 2400:
		await process_frame
		_manter_minerando(lugar, alvo)
		if cena.jogador.inventario.aco_negro >= aco0 + 2:
			break
	print("aço depois: ", cena.jogador.inventario.aco_negro)
	assert(cena.jogador.inventario.aco_negro > aco0, "mineração não rendeu aço")
	# print logo depois de uma picaretada (faíscas, lascas e poeira no ar)
	for i in 600:
		await process_frame
		_manter_minerando(lugar, alvo)
		var fase: float = fmod(cena._progresso_batida * cena.GOLPES_POR_BATIDA, 1.0)
		if fase > cena.IMPACTO_GOLPE + 0.02 and fase < cena.IMPACTO_GOLPE + 0.06:
			break
	assert(not cena._fx_mina.is_empty(), "a picaretada deveria soltar faíscas e lascas")
	await _print("mundo_minerando")
	cena.minerando = Vector2i(-1, -1)

	# loja do mercado
	cena.abrir_loja()
	for i in 20: await process_frame
	await _print("mundo_loja")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame
	cena.jogador.inventario.adicionar("reviver", 2)
	cena.jogador.inventario.adicionar("erva_cura", 3)
	cena.jogador.inventario.adicionar("doce_universal")
	cena.abrir_mochila()
	for i in 20: await process_frame
	await _print("mundo_mochila")
	# bolsa funcional: clicar na Poção abre a lista e cura o Místico ferido
	var ferido: Mistico = cena.jogador.time()[0]
	ferido.hp = 5
	var pocoes: int = cena.jogador.inventario.quantidade("pocao")
	var bolsa: TelaMochila = cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1)
	bolsa.escolher("pocao")
	bolsa.ir("curar")
	for i in 10: await process_frame
	await _print("mundo_mochila_cura")
	assert(cena.jogador.usar_cura("pocao", ferido) == "", "a poção devia curar")
	assert(ferido.hp == mini(ferido.hp_max, 55), "a poção cura 50 HP")
	assert(cena.jogador.inventario.quantidade("pocao") == pocoes - 1, "a poção é gasta")
	assert(cena.jogador.usar_cura("reviver", ferido) != "", "não revive quem está de pé")
	ferido.hp = 0
	assert(cena.jogador.melhor_cura(ferido) == "reviver", "caído pede Pena de Retorno")
	assert(cena.jogador.usar_cura("pocao", ferido) == "" and ferido.hp == mini(ferido.hp_max, 50), "poção levanta caído com 50 HP")
	ferido.hp = 0
	assert(cena.jogador.usar_cura("reviver", ferido) == "" and ferido.hp == maxi(1, ferido.hp_max / 2), "revive com metade")
	ferido.hp = ferido.hp_max
	assert(cena.jogador.usar_cura("pocao", ferido) != "", "HP cheio não gasta poção")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame
	# clicar na missão: anda sozinho até onde ela se resolve
	cena.caminho.clear()
	cena.ir_para_missao()
	assert(not cena.caminho.is_empty() or cena._alvo_interacao != Vector2i(-1, -1), "clicar na missão devia traçar um caminho")
	cena.caminho.clear()
	cena._alvo_interacao = Vector2i(-1, -1)
	# clicar no minimapa: anda (sem teleporte) até o chão mais perto do ponto
	var antes: Vector2i = cena.pos
	assert(cena.andar_ate(cena.pos + Vector2i(6, 4)) or cena.andar_ate(cena.pos + Vector2i(-6, -4)), "andar_ate devia achar um caminho")
	assert(cena.pos == antes and not cena.caminho.is_empty(), "andar_ate anda passo a passo, não teleporta")
	cena.caminho.clear()
	# Diário: missões em aberto com "Ir até lá"
	cena.abrir_diario()
	for i in 3: await process_frame
	var achou_ir := false
	for bt in cena.camada_modal.find_children("*", "Button", true, false):
		if (bt as Button).text.contains("Ir até lá"):
			achou_ir = true
			(bt as Button).pressed.emit()
			break
	if not cena.jogador.missoes.is_empty():
		assert(achou_ir, "o Diário devia ter 'Ir até lá' nas missões")
	for i in 3: await process_frame
	cena.caminho.clear()
	cena._alvo_interacao = Vector2i(-1, -1)
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 3: await process_frame
	# trajes: guarda-roupa e loja
	cena.jogador.inventario.aco_negro += 3000
	cena.abrir_trajes()
	for i in 4: await process_frame
	await _print("mundo_trajes")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 3: await process_frame
	# sem missão, o painel leva ao Portão dos Reinos: ele tem de existir e ser alcançável
	if cena.mapa.exterior:
		var portoes: Array = cena.mapa.encontrar("X")
		assert(not portoes.is_empty(), "o reino não tem Portão dos Reinos")
		var alcanca := false
		for c in portoes:
			if not cena.mapa.caminho(cena.pos, c).is_empty():
				alcanca = true
		assert(alcanca, "não dá para andar até o Portão dos Reinos")
	# arbusto secreto (easter egg): fica num arbusto de verdade e só solta Épicos e Lendários
	assert(cena.mapa.id != Campanha.ARBUSTO_SECRETO_MAPA or cena.mapa.tile(Campanha.ARBUSTO_SECRETO) == "b", "o arbusto secreto sumiu do mapa")
	var rs := RandomNumberGenerator.new()
	rs.seed = 3
	for i in 40:
		var esp := Campanha.especie_arbusto_secreto(rs)
		assert(String(Dados.especies[esp].raridade) in ["epica", "lendaria"], "o arbusto secreto deu um fraco")
	cena.jogador.mundo["arbusto_secreto_t"] = 1000.0
	assert(Campanha.arbusto_secreto_espera(cena.jogador, 1000.0 + 60) > 0, "arbusto secreto devia estar recarregando")
	assert(Campanha.arbusto_secreto_espera(cena.jogador, 1000.0 + 20 * 60) == 0, "arbusto secreto devia acordar em 20 min")
	cena.jogador.mundo.erase("arbusto_secreto_t")
	# montar deck: tira e põe cartas, respeitando mínimo e limite da classe
	var j: Jogador = cena.jogador
	j.ganhar_carta("maldicao")
	var tam := j.deck.size()
	assert(j.tirar_do_deck("maldicao") == "" and j.deck.size() == tam - 1, "tirar carta do deck")
	assert(j.cartas_livres("maldicao") == 1, "a carta tirada volta para a coleção")
	assert(j.por_no_deck("maldicao") == "" and j.deck.size() == tam, "pôr carta no deck")
	assert(j.por_no_deck("maldicao") != "", "não põe cópia que não tem")
	while j.deck.size() > Jogador.DECK_MIN:
		j.tirar_do_deck(j.deck[0])
	assert(j.tirar_do_deck(j.deck[0]) != "", "o deck não fica abaixo do mínimo")
	cena.abrir_deck()
	for i in 20: await process_frame
	await _print("mundo_deck")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame
	# aba Time: põe, tira, limite de 3, mínimo de 1 e quem entra primeiro
	var rt := RandomNumberGenerator.new()
	rt.seed = 11
	for esp in ["colibrisa", "morceguim", "brasalim"]:
		j.estabulo.append(Mistico.criar(esp, 6, rt))
	j.time_ids = [j.estabulo[0].uid]
	assert(j.alternar_time(j.estabulo[0].uid) != "", "o time não fica vazio")
	for k in range(1, 3):
		assert(j.alternar_time(j.estabulo[k].uid) == "", "pôr no time")
	assert(j.time_ids.size() == 3, "time com 3")
	assert(j.alternar_time(j.estabulo[3].uid) != "", "time cheio não aceita o 4º")
	j.por_na_frente(j.estabulo[2].uid)
	assert(j.time()[0] == j.estabulo[2], "o escolhido entra primeiro")
	assert(j.alternar_time(j.estabulo[1].uid) == "" and j.time_ids.size() == 2, "tirar do time")
	j.time_automatico()
	var maior := 0
	for x in j.estabulo:
		maior = maxi(maior, x.pm())
	assert(j.time_ids.size() == 3 and j.time()[0].pm() == maior, "Automático põe os mais fortes, o maior em 1º")
	cena._time_filtro = "fogo"
	cena.abrir_time()
	for i in 20: await process_frame
	await _print("mundo_time")
	cena._time_filtro = ""
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame
	# clicar numa criatura do Time abre a ficha dela; ao fechar, volta para o Time
	var alvo_ficha: Mistico = j.estabulo[j.estabulo.size() - 1]
	cena.abrir_estabulo(alvo_ficha.uid, true)
	for i in 5: await process_frame
	var ficha: Control = cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1)
	assert(ficha.indice == j.estabulo.size() - 1, "a ficha não abriu na criatura clicada")
	cena._fechar_modal(ficha)
	for i in 10: await process_frame
	assert(cena.bloqueado and cena.camada_modal.get_child_count() > 0, "fechar a ficha devia voltar para o Time")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame

	# entra na casa pela porta e volta
	var porta: Dictionary = cena.mapa.porta_em(Vector2i(45, 39))
	assert(not porta.is_empty(), "porta da casa não encontrada")
	await cena._atravessar(porta)
	for i in 20: await process_frame
	assert(cena.mapa.id == "casa_jogador_1", "não entrou na casa (Cabana, Fase M)")
	await _print("mundo_casa")
	var saida: Dictionary = cena.mapa.porta_em(Vector2i(5, 8))
	assert(not saida.is_empty(), "saída da casa não encontrada")
	await cena._atravessar(saida)
	for i in 20: await process_frame
	assert(cena.mapa.id == "reino_inicial", "não voltou ao reino")
	# vista da praça e de outras regiões
	for alvo_vista in [Vector2i(50, 49), Vector2i(62, 58), Vector2i(20, 50), Vector2i(80, 20), Vector2i(59, 29), Vector2i(87, 43), Vector2i(45, 15), Vector2i(55, 42), Vector2i(69, 36)]:
		cena.pos = alvo_vista
		cena.pos_vis = Vector2(alvo_vista)
		cena._revelar()
		for i in 10: await process_frame
		await _print("mundo_vista_%d_%d" % [alvo_vista.x, alvo_vista.y])

	# salvamento automático: captura, "fecha a janela" e carrega de novo
	var rng2 := RandomNumberGenerator.new()
	var cap := Mistico.criar(cena.jogador.estabulo[0].especie_id, 4, rng2)
	cena.jogador.adicionar_mistico(cap, "teste")
	var n_estabulo: int = cena.jogador.estabulo.size()
	cena._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var recarregado := Jogador.carregar()
	assert(recarregado != null, "save não foi gravado ao fechar")
	assert(recarregado.estabulo.size() == n_estabulo, "captura perdida ao fechar a janela")
	assert(recarregado.buscar(cap.uid) != null, "Místico capturado não está no save")
	assert(recarregado.mundo.get("tutorial_visto", false), "tutorial_visto não foi gravado")

	# entrar com um save sem "revelado": a câmera já está no jogador antes do 1º desenho
	recarregado.mundo.erase("revelado_reino_inicial")
	recarregado.mundo.x = 60
	recarregado.mundo.y = 50
	cena.queue_free()
	await process_frame
	var cena2: Control = load("res://scenes/mundo.tscn").instantiate()
	cena2.jogador = recarregado
	cena2.entrada_real = false
	root.add_child(cena2)
	assert(cena2.camera != Vector2.ZERO, "câmera ficou no canto do mapa ao entrar")
	var na_tela: Vector2 = Vector2(cena2.pos) * cena2.T - cena2.camera
	assert(Rect2(200, 150, 880, 420).has_point(na_tela), "jogador fora da tela ao entrar: %s" % na_tela)
	for i in 3: await process_frame
	await _print("mundo_entrada")
	# barra enxuta: o grupo Mago abre um menu com as 5 telas do mago
	var g_mago: Button = null
	for bt in cena2.find_children("*", "Button", true, false):
		if bt.tooltip_text.begins_with("Mago"):
			g_mago = bt
	assert(g_mago != null, "botão Mago na barra")
	g_mago.pressed.emit()
	for i in 3: await process_frame
	assert(is_instance_valid(cena2._grupo_aberto), "grupo Mago abriu")
	await _print("mundo_menu_mago")
	cena2._fechar_grupo()
	cena = cena2
	print("MUNDO OK")
	quit()


## Com janela, o jogo recebe o mouse e o teclado reais do PC: se algo tirar o mago do lugar,
## ele volta para a pedra (o teste é da mineração, não do movimento).
func _manter_minerando(lugar: Vector2i, alvo: Vector2i) -> void:
	cena.caminho.clear()
	if cena.minerando != alvo or cena.pos != lugar:
		cena.pos = lugar
		cena.pos_vis = Vector2(lugar)
		cena.direcao = Vector2i.RIGHT
		cena.minerando = alvo


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
