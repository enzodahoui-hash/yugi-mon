extends SceneTree
## Crônica: dados certos (pessoas, lugares, itens, retratos), todas as histórias jogadas do começo ao fim no mapa de
## verdade, prêmios, save, conquistas, HUD, Livro de Missões e prints.

var falhas := 0
var mundo: Control
var rng := RandomNumberGenerator.new()


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.35).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _jogador() -> Jogador:
	var j := Jogador.novo("Lua", "agua", rng)
	j.nivel = 30
	j.missoes["m01_primeira_captura"] = {"estado": "concluida", "progresso": 1}
	return j


func _initialize() -> void:
	Dados.garantir()
	Eventos.desligado = true
	_dados()
	_regras()
	await _no_mundo()
	print("teste_cronica OK" if falhas == 0 else "teste_cronica: %d FALHAS" % falhas)
	quit(1 if falhas > 0 else 0)


func _falas_de(p: Dictionary) -> Array:
	var r: Array = []
	for k in ["falas", "vitoria", "derrota", "acerto"]:
		r.append_array(p.get(k, []))
	for x in p.get("pistas", []):
		r.append_array(x.fala)
	return r


func _dados() -> void:
	_ok((Cronica.dados().paginas as Array).size() == 7, "7 páginas")
	_ok(Cronica.ids("cronica").size() == 9 and Cronica.ids("lado").size() == 9, "9 capítulos e 9 histórias")
	var j := _jogador()
	for h in Cronica.dados().historias:
		var id := String(h.id)
		var m := Mapa.carregar(Cronica.mapa_de(id))
		var gente := {"Ozne": true}
		for n in m.npcs.values() + m.passeios:
			gente[String(n.get("nome", ""))] = true
		for it in h.premio.itens:
			_ok(Dados.itens.has(it[0]) or String(it[0]).begins_with("ovo_"), "%s: item %s existe" % [id, it[0]])
		if String(h.tipo) == "lado":
			_ok(String(h.passos[0].tipo) == "falar" and h.passos[0].quem == h.quem, "%s começa com quem conta" % id)
		_ok(String(h.passos[-1].tipo) == "falar" or h.passos[-1].tipo == "enigma", "%s termina numa conversa" % id)
		var lugares := {}
		for l in Lugares.da_cidade(m):
			lugares[String(l.tipo)] = true
		for p in h.passos:
			for o in p.get("pontos", []) + [p.get("onde", "")] + p.get("pistas", []).map(func(x): return x.onde):
				if String(o).begins_with("@"):
					_ok(lugares.has(String(o).substr(1)), "%s: %s existe em %s" % [id, o, m.id])
			_ok(String(p.texto).length() <= 100, "%s: objetivo curto (%d)" % [id, String(p.texto).length()])
			if p.has("quem") and String(p.tipo) in ["falar", "enigma", "entregar"]:
				var nome := Cronica.nome_de(j, id, String(p.quem))
				_ok(gente.has(nome), "%s: %s mora em %s" % [id, nome, m.id])
			for f in _falas_de(p):
				if f is Array:
					_ok(f.size() == 3 and String(f[2]).length() <= 235, "%s: fala cabe na caixa (%d): %s" % [id, String(f[2]).length(), f[2]])
					var nome2 := Cronica.nome_de(j, id, String(f[0]))
					_ok(nome2.length() <= 24, "%s: nome curto %s" % [id, nome2])
					if nome2 != j.nome:
						var ros := Retratos.para_fala(m, nome2, String(f[1]))
						_ok(ros.tex != null, "%s: %s tem rosto" % [id, nome2])
				else:
					_ok(String(f).length() <= 235, "%s: narração cabe (%d)" % [id, String(f).length()])
			if String(p.tipo) == "enigma":
				_ok(int(p.certa) < (p.opcoes as Array).size(), "%s: resposta certa existe" % id)
			if String(p.tipo) == "perseguir":
				_ok((p.pontos as Array).size() == (p.gritos as Array).size(), "%s: um grito por ponto" % id)
			for x in p.get("pistas", []):
				_ok(ResourceLoader.exists("res://arte/mapa/cron_%s.png" % x.icone), "desenho da pista %s" % x.icone)
	for r in ["inicial"] + Dados.ELEMENTOS_REINO:
		for nv in [3, 15, 40]:
			_ok(Cronica.especies_do_duelo(r, nv).size() >= 2, "bichos do duelo em %s no nível %d" % [r, nv])
	var pf := preload("res://scripts/ui/mundo.gd")._partes_fala("{narra}Primeira garrafa: “oi”")
	_ok(pf.nome == "" and String(pf.texto).begins_with("Primeira"), "narração com dois-pontos não vira nome")


func _regras() -> void:
	var j := Jogador.novo("Lua", "agua", rng)
	_ok(Cronica.ativas(j).is_empty() and not Cronica.liberada(j, "cap_ozne"), "nada antes da primeira captura")
	_ok(not Cronica.liberada(j, "lado_chapeu"), "histórias de morador também esperam")
	j.missoes["m01_primeira_captura"] = {"estado": "concluida", "progresso": 1}
	_ok(Cronica.liberada(j, "cap_ozne") and not Cronica.liberada(j, "cap_fogo") and not Cronica.liberada(j, "cap_final"), "só o prólogo abre")
	_ok(Cronica.comecar(j, "cap_ozne") and not Cronica.comecar(j, "cap_ozne"), "não começa duas vezes")
	# save e volta
	Cronica.estado(j).cap_ozne.vistos = [0, 2]
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Cronica.ativa(j2, "cap_ozne") and (Cronica.estado(j2).cap_ozne.vistos as Array).size() == 2, "o save guarda a história")
	# passo "fazer" conta pelos eventos de sempre
	j.missoes["x"] = null
	j.missoes.erase("x")
	Cronica.estado(j).cap_ozne.fim = true
	Cronica.comecar(j, "cap_fogo")
	Cronica.estado(j).cap_fogo.passo = 2
	Missoes.registrar(j, "vencer", 1, ["agua"])
	_ok(Cronica.progresso(j, "cap_fogo") == [0, 4], "água não conta no capítulo de fogo")
	for i in 4:
		Missoes.registrar(j, "vencer", 1, ["fogo"])
	_ok(String(Cronica.passo(j, "cap_fogo").tipo) == "enigma", "4 vitórias de fogo fecham o passo")
	Missoes.avisos.clear()
	# conquistas
	Cronica.paginas(j).append("cap_fogo")
	_ok(Conquistas.valor(j, {"tipo": "cronica", "arg": "paginas"}, {}) == 1, "a conquista lê as páginas")
	_ok(Conquistas.valor(j, {"tipo": "cronica", "arg": "cronica"}, {}) == 1, "a conquista lê os capítulos")


# ================================================================ no mundo

func _passar(enquanto: Callable) -> void:
	var n := 0
	while enquanto.call() and n < 900:
		if mundo._modal_e_dialogo():
			mundo._avancou.emit()
		for c in mundo.camada_modal.get_children():
			if c is PaginaCronica:
				if _quer_pagina != "":
					var nome := _quer_pagina
					_quer_pagina = ""
					c._t = 60.0
					await _foto(nome)
				c.fechou.emit()
		n += 1
		await process_frame


var _quer_pagina := ""
var _andando := false


func _fazer(f: Callable) -> void:
	_andando = true
	var g := func():
		await f.call()
		_andando = false
	g.call()
	await _passar(func(): return _andando or mundo.cronica_ui._ocupada)
	mundo.bloqueado = false


## Resolve o passo de agora como o jogador faria (o duelo e o enigma recebem a resposta certa).
func _resolver(id: String) -> void:
	var ui: CronicaUI = mundo.cronica_ui
	var j: Jogador = mundo.jogador
	var p := Cronica.passo(j, id)
	var antes := int(Cronica.estado(j)[id].passo)
	match String(p.tipo):
		"falar":
			_ok(ui.marca(Cronica.nome_de(j, id, String(p.quem))) == "!", "%s passo %d: balão em %s" % [id, antes, p.quem])
			await _fazer(func(): await ui.falar_com(Cronica.nome_de(j, id, String(p.quem))))
		"entregar":
			for it in p.itens:
				j.inventario.adicionar(it, int(p.itens[it]))
			await _fazer(func(): await ui.falar_com(Cronica.nome_de(j, id, String(p.quem))))
			for it in p.itens:
				_ok(j.inventario.quantidade(it) == 0, "%s: entregou %s" % [id, it])
		"pistas":
			var cels := _cels(id)
			_ok(cels.size() == (p.pistas as Array).size(), "%s passo %d: %d pistas no chão (%d)" % [id, antes, (p.pistas as Array).size(), cels.size()])
			for c in cels:
				_ok(not mundo.mapa.caminho(mundo.mapa.chegada, c).is_empty(), "%s: dá para chegar na pista %s" % [id, c])
			for c in cels:
				await _fazer(func(): await ui.interagir(c))
		"perseguir":
			for i in (p.pontos as Array).size():
				var cels := _cels(id)
				_ok(cels.size() == 1, "%s: a figura está no ponto %d" % [id, i])
				if cels.is_empty():
					return
				_ok(not mundo.mapa.caminho(mundo.mapa.chegada, cels[0]).is_empty(), "%s: dá para chegar no ponto %d" % [id, i])
				mundo.pos_vis = Vector2(cels[0]) + Vector2(1, 0)
				mundo.bloqueado = false
				if i < (p.pontos as Array).size() - 1:
					ui._fuga()
					_ok(int(Cronica.estado(j)[id].prog) == i + 1, "%s: fugiu do ponto %d" % [id, i])
				else:
					ui._fuga()
					await _fazer(func(): await ui.interagir(cels[0]))
		"duelo":
			if not String(p.onde).begins_with("n:"):
				var cels := _cels(id)
				_ok(cels.size() == 1 and not mundo.mapa.caminho(mundo.mapa.chegada, cels[0]).is_empty(), "%s: o agente está no mapa" % id)
			await _fazer(func(): await ui._terminou_passo(id))
		"enigma":
			_ok(ui.marca(Cronica.nome_de(j, id, String(p.quem))) == "?", "%s: balão ? no enigma" % id)
			_andando = true
			var g := func():
				await ui.falar_com(Cronica.nome_de(j, id, String(p.quem)))
				_andando = false
			g.call()
			var n := 0
			while _andando and n < 900:
				n += 1
				if mundo._modal_e_dialogo():
					mundo._avancou.emit()
				else:
					for c in mundo.camada_modal.get_children():
						if c.has_meta("menu_interior"):
							mundo._acoes._escolheu.emit(int(p.certa))
						elif c is PaginaCronica:
							c.fechou.emit()
				await process_frame
			mundo.bloqueado = false
		"fazer":
			if String(p.objetivo.tipo) == "final":
				_ok(not Cronica.concluida(j, id), "o final espera Ozne cair")
				j.mundo["ozne_vencido"] = true
				Cronica.conferir_final(j)
			else:
				Missoes.registrar(j, String(p.objetivo.tipo), int(p.objetivo.quantidade), [p.objetivo.get("elemento", "")])
			mundo._atualizar_hud()
	_ok(Cronica.concluida(j, id) or int(Cronica.estado(j)[id].passo) == antes + 1, "%s: passo %d (%s) andou" % [id, antes, p.tipo])


func _cels(id: String) -> Array:
	return mundo.mapa.extras.keys().filter(func(c): return String(mundo.mapa.extras[c]).begins_with("cron|%s|" % id))


func _ir(c: Vector2i) -> void:
	if mundo.cronica_ui.cartao:
		mundo.cronica_ui.cartao.visible = false
	mundo.pos = c
	mundo.pos_vis = Vector2(c)
	mundo._revelar()
	mundo._atualizar_camera()


func _limpar() -> void:
	mundo._ate_conquistas = 99999
	Conquistas.verificar(mundo.jogador)
	await create_timer(3.0).timeout  # o símbolo da última recompensa sai da frente das fotos


func _no_mundo() -> void:
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.entrada_real = false
	mundo.jogador = _jogador()
	mundo.jogador.mundo["mapa"] = "reino_inicial"
	mundo.jogador.mundo["tutorial_visto"] = true
	mundo.jogador.mundo["rastreio_entregue"] = true
	mundo._vaga_apresentada = true  # sem a visita da Diretora no meio do teste
	Conquistas.verificar(mundo.jogador)
	root.add_child(mundo)
	mundo.rng.seed = 4
	for i in 4:
		await process_frame
	mundo._ate_conquistas = 99999
	var j: Jogador = mundo.jogador
	var ui: CronicaUI = mundo.cronica_ui
	_ok(Cronica.ativa(j, "cap_ozne"), "o prólogo abre ao entrar na cidade")
	_ok(mundo.hud_missao.text.contains("A Página Arrancada"), "o HUD mostra a história")
	await create_timer(3.2).timeout
	_ok(ui.cartao != null, "o cartão do capítulo aparece")
	_ok(not mundo.bloqueado, "o cartão não trava o jogo")
	await _foto("cronica_cartao")
	await create_timer(3.0).timeout
	_ok(ui.cartao == null, "e some sozinho")
	# "Ir até lá" leva até Tobi
	mundo.ir_para_missao()
	_ok(not mundo.caminho.is_empty() or mundo._alvo_interacao != Vector2i(-1, -1), "a missão guia até Tobi")
	mundo.caminho.clear()
	mundo._alvo_interacao = Vector2i(-1, -1)
	await _resolver("cap_ozne")
	var cels := _cels("cap_ozne")
	_ir(cels[0] + Vector2i(2, 1))
	mundo.toasts.visible = false
	await _foto("cronica_pistas")
	await _resolver("cap_ozne")
	_ir(_cels("cap_ozne")[0] + Vector2i(4, 1))
	await _foto("cronica_perseguicao")
	await _resolver("cap_ozne")
	mundo.toasts.visible = true
	for reino in ["inicial"] + Dados.ELEMENTOS_REINO:
		if reino != "inicial":
			mundo._entrar_mapa("reino_" + reino, Vector2i(-1, -1), true)
			await process_frame
			_ok(Cronica.ativa(j, "cap_" + reino), "o capítulo de %s abre na chegada" % reino)
			ui._cartoes.clear()
		for id in Cronica.ids("cronica") + Cronica.ids("lado"):
			if String(Cronica.def(id).reino) != reino or id == "cap_final":
				continue
			if String(Cronica.def(id).tipo) == "lado":
				var quem := Cronica.nome_de(j, id, String(Cronica.def(id).quem))
				_ok(ui.marca(quem) == "!", "%s: %s chama o mago" % [id, quem])
				await _fazer(func(): await ui.falar_com(quem))
				_ok(Cronica.ativa(j, id), "%s começou" % id)
			var n := 0
			while Cronica.ativa(j, id) and n < 12:
				n += 1
				var t := String(Cronica.passo(j, id).tipo)
				if id == "cap_fogo" and t == "duelo":
					_ir(_cels(id)[0] + Vector2i(2, 1))
					await _foto("cronica_agente")
				if id == "cap_agua" and int(Cronica.estado(j)[id].passo) == (Cronica.def(id).passos as Array).size() - 1:
					_quer_pagina = "cronica_pagina"
				if id == "cap_neve" and n == 3:
					_ir(_cels(id)[0] + Vector2i(1, 2))
					await _foto("cronica_neve")
				await _resolver(id)
			_ok(Cronica.concluida(j, id), "%s chegou ao fim" % id)
		if reino == "fogo":
			await _limpar()
			mundo.abrir_diario("cronica")
			await _foto("cronica_livro")
			_fechar_telas()
	_ok(Cronica.paginas(j).size() == 7, "sete páginas (%d)" % Cronica.paginas(j).size())
	_ok(Cronica.quantas(j, "lado") == 9, "nove histórias de moradores")
	await _livro(j)
	mundo._entrar_mapa("reino_inicial", Vector2i(-1, -1), true)
	_ok(Cronica.ativa(j, "cap_final"), "o capítulo final abre com as 7 páginas")
	var g := 0
	while Cronica.ativa(j, "cap_final") and g < 9:
		g += 1
		await _resolver("cap_final")
	_ok(Cronica.concluida(j, "cap_final"), "a Crônica termina")
	await _limpar()
	await _duelo_de_verdade()


func _fechar_telas() -> void:
	for c in mundo.camada_modal.get_children():
		c.queue_free()
	mundo.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mundo.bloqueado = false


func _livro(j: Jogador) -> void:
	await _limpar()
	mundo.jogador.missoes["m03_time_completo"] = {"estado": "ativa", "progresso": 2}
	Missoes.iniciar(j, "p_fogo_1")
	j.missoes.p_fogo_1.estado = "pronta"
	Missoes.atualizar_jornada(j)
	mundo.abrir_diario()
	var tela: TelaMissoes = null
	for c in mundo.camada_modal.get_children():
		if c is TelaMissoes:
			tela = c
	_ok(tela != null, "J abre o Livro")
	if tela == null:
		return
	await _foto("cronica_livro_andamento")
	_ok(tela.botoes.has("ir:m03_time_completo") and tela.botoes.has("ir:p_fogo_1"), "toda missão tem Ir até lá")
	tela.botoes["seguir:m03_time_completo"].pressed.emit()
	await process_frame
	await process_frame
	_ok(mundo._missao_em_aberto() == "m03_time_completo", "seguir troca a missão do HUD")
	for a in ["lado", "paginas", "diario"]:
		tela.aba = a
		tela._montar()
		await _foto("cronica_livro_" + a)
	_fechar_telas()
	await process_frame
	# pedido pronto guia até quem pediu, não até o Ozne
	mundo._entrar_mapa("reino_fogo", Vector2i(-1, -1), true)
	var a := mundo._alvos_missao("p_fogo_1") as Dictionary
	_ok(a.celulas.size() == 1 and mundo.mapa.npcs[mundo._k(a.celulas[0])].nome == "Guarda Tição", "o pedido pronto leva ao Guarda Tição")
	mundo._entrar_mapa("reino_agua", Vector2i(-1, -1), true)
	a = mundo._alvos_missao("p_fogo_1")
	_ok(mundo.mapa.tile(a.celulas[0]) == "X", "de outro reino, leva ao portão")
	j.missoes.erase("p_fogo_1")
	j.missoes.erase("m03_time_completo")
	j.mundo.erase("missao_seguida")


## Uma luta de verdade contra o agente: monta o duelo com o boneco e o retrato certos.
func _duelo_de_verdade() -> void:
	var j: Jogador = mundo.jogador
	Cronica.estado(j).erase("cap_fogo")
	Cronica.comecar(j, "cap_fogo")
	Cronica.estado(j).cap_fogo.passo = 4
	mundo._entrar_mapa("reino_fogo", Vector2i(-1, -1), true)
	var cel: Vector2i = _cels("cap_fogo")[0]
	mundo.cronica_ui.interagir(cel)
	var cena: TelaEstrategica = null
	for i in 400:
		if mundo._modal_e_dialogo():
			mundo._avancou.emit()
		for c in mundo.camada_modal.get_children():
			if c is TelaEstrategica:
				cena = c
		if cena:
			break
		await process_frame
	_ok(cena != null, "o duelo com o agente abre")
	if cena == null:
		return
	_ok(cena.nome_adversario == "Cinza" and String(cena.rival.id) == "eclipse_fogo", "o rival é Cinza")
	await create_timer(1.6).timeout
	await _foto("cronica_duelo")
	cena.batalha.estado = Batalha.Estado.DERROTA
	cena.terminou.emit(cena.batalha)
	await _passar(func(): return mundo.cronica_ui._ocupada)
	_ok(int(Cronica.estado(j).cap_fogo.passo) == 4 and _cels("cap_fogo").size() == 1, "perder não avança: dá para tentar de novo")
