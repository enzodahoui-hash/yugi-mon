extends SceneTree
## Toda tela do mundo cabe em 1280x720 mesmo com o save cheio (pedido do dono, 23/12: a Mochila dele, com 12 cartas, saía da tela).
## O save do teste exagera de propósito: todos os itens, deck no limite, dinheiro de sete dígitos e centenas de criaturas.

const FOLGA := 3.0
var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_telas.json"
	Dados.garantir()
	seed(5)
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = _cheio()
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	for i in 6:
		await process_frame
	m.jogador.mundo["intro_feita"] = true
	for nome in ["menu", "mochila", "deck", "time", "estabulo", "diario", "bestiario", "espiritos", "arvore", "ficha", "rotina", "oficina", "oficios",
			"trajes", "colecao", "selos_vigilia", "ovos", "creche", "evolucao", "rastreio", "opcoes", "cidade", "aprendizes", "viagem", "loja"]:
		m.bloqueado = false
		m.call("abrir_" + nome)
		await _conferir(m, nome)
	for par in [["casa: loja", m.casa_ui.abrir_loja], ["casa: ampliar", m.casa_ui.abrir_ampliar], ["casa: baú", m.casa_ui.abrir_armazem],
			["montarias", m.montarias_ui.abrir_loja], ["ginasios", m.ginasios_ui.abrir_painel], ["raids lendárias", m.abrir_lendarias], ["circuito", m.circuito_ui.abrir], ["rivais", m.rivais_ui.abrir], ["enigma", m.enigma_ui.abrir], ["choque", m.choque_ui.abrir], ["torre", m.torre_ui.abrir], ["invasao", m.invasao_ui.abrir], ["cerco", m.cerco_ui.abrir], ["baus", m.baus_ui.abrir], ["pocoes", m.abrir_pocoes], ["placar_ordens", m.ginasios_ui.abrir_placar], ["desafio do mês", m.desafio_mes_ui.abrir]]:
		m.bloqueado = false
		par[1].call()
		await _conferir(m, par[0])
	for loja in Interiores.dados().lojas:
		m.bloqueado = false
		m.mapa.loja = Interiores.loja(loja).itens
		m.abrir_loja(String(Interiores.loja(loja).nome))
		await _conferir(m, "loja: " + String(loja))
	m.bloqueado = false
	m.abrir_rotina()
	(m.tela_rotina.abas.semana as Button).pressed.emit()
	await _conferir(m, "rotina: meta da semana")
	m.jogador.missoes["m01_primeira_captura"] = {"estado": "concluida", "progresso": 1}
	for id in Cronica.ids("saga"):
		m.bloqueado = false
		Cronica.comecar(m.jogador, id)
		var ps: Array = Cronica.def(id).passos
		for i in ps.size():
			if String(ps[i].tipo) in ["chefe", "juntos"]:
				Cronica.estado(m.jogador)[id].passo = i
		m.abrir_diario("saga")
		m.camada_modal.get_child(-1).escolhida.saga = id
		m.camada_modal.get_child(-1)._montar()
		await _conferir(m, "livro: " + String(id))
		m.bloqueado = false
		m._abrir_modal(TelaChefeSaga.criar(m.jogador, id, ps.filter(func(x): return String(x.tipo) == "chefe")[0]))
		await _conferir(m, "preparo: " + String(id))
	# a Fusão de Espíritos, com milhares de cópias
	for id in Espiritos.lista():
		Espiritos.ganhar(m.jogador, String(id.id))
		m.jogador.espiritos[String(id.id)]["copias"] = 9999
	m.bloqueado = false
	m.abrir_espiritos()
	m.camada_modal.get_child(-1).abrir_fusao()
	m.camada_modal.get_child(-1).fusao._preencher()
	await _conferir(m, "fusao de espiritos")
	var dado := RandomNumberGenerator.new()
	for r in Reliquias.RARIDADES:
		Reliquias.ganhar_varias(m.jogador, r, 120, dado)
	for bolsa in [false, true]:
		m.bloqueado = false
		m.abrir_espiritos()
		var esp: TelaEspiritos = m.camada_modal.get_child(-1)
		esp.aba = "reliquias"
		esp._montar()
		if not bolsa:
			esp.abrir_fusao(true)
			esp.fusao._preencher()
		await _conferir(m, "bolsa de reliquias" if bolsa else "fusao de reliquias")
	# a armadura vazia, e com a mochila cheia de peças lendárias no máximo
	m.bloqueado = false
	m.abrir_armadura()
	await _conferir(m, "armadura vazia")
	for i in 60:
		var pa := Armadura.ganhar(m.jogador, Armadura.ORDEM[i % 5], "lendaria", Armadura.cfg().conjuntos.keys()[i / 5 % 7], dado)
		pa.nv = 9 + i % 2
		if i < 5:
			Armadura.vestir(m.jogador, int(pa.uid))
	for i in 5:
		m.bloqueado = false
		m.abrir_armadura(int(Armadura.pecas(m.jogador)[i].uid))
		await _conferir(m, "armadura " + Armadura.ORDEM[i])
	m.bloqueado = false
	m.abrir_armadura()
	m.camada_modal.get_child(-1).trocar_album()
	await _conferir(m, "album de armaduras")
	m.bloqueado = false
	m.abrir_ficha("poder")
	await _conferir(m, "poder do mago")
	# a Mochila com o maior deck possível e com o menor
	for n in [3, 12, 28]:
		m.jogador.deck.clear()
		for i in n:
			m.jogador.deck.append(Dados.cartas.keys()[i % Dados.cartas.size()])
		m.bloqueado = false
		m.abrir_mochila()
		await _conferir(m, "mochila com %d cartas" % n)
	for a in TelaMochila.guia().abas:  # todas as abas, e a lista de quem curar com o estábulo inteiro ferido
		m.bloqueado = false
		m.abrir_mochila()
		m.camada_modal.get_child(-1)._trocar(a.id, "tenho")
		await _conferir(m, "mochila aba " + String(a.nome))
	for c in m.jogador.estabulo:
		c.hp = 1
	m.bloqueado = false
	m.abrir_mochila()
	m.camada_modal.get_child(-1).escolher("pocao")
	m.camada_modal.get_child(-1).ir("curar")
	await _conferir(m, "mochila curar")
	m.bloqueado = false
	m.abrir_estabulo()
	m.camada_modal.get_child(-1)._abrir_golpes()
	await _conferir(m, "golpes com todos os pergaminhos")
	for it in Dados.itens:
		_checar(ResourceLoader.exists("res://arte/itens/%s.png" % it) or String(it).begins_with("pergaminho_"), "item sem ícone: %s" % it)
	print("TELAS CABEM OK" if falhas == 0 else "TELAS: %d problema(s)" % falhas)
	m.queue_free()
	await process_frame
	quit(1 if falhas > 0 else 0)


func _cheio() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j := Jogador.novo("Aprendiz das Estrelas", "fogo", rng)
	j.nivel = 50
	j.mundo["intro_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.inventario.aco_negro = 1234567
	j.inventario.essencia_arcana = 98765
	for it in Dados.itens:
		if it != "aco_negro":
			j.inventario.itens[it] = 9999
	var ids: Array = Dados.especies.keys()
	for i in 240:
		var c := Mistico.criar(ids[i % ids.size()], 5 + i % 46, rng)
		j.estabulo.append(c)
		j.registrar_captura(c.especie_id) if j.has_method("registrar_captura") else null
	j.deck.clear()
	for i in j.deck_max():
		j.deck.append(Dados.cartas.keys()[i % Dados.cartas.size()])
	return j


func _conferir(m: Control, nome: String) -> void:
	for i in 5:
		await process_frame
	if m.camada_modal.get_child_count() == 0:
		_checar(false, "%s não abriu" % nome)
		return
	var tela: Control = m.camada_modal.get_child(-1)
	var ruins: Array[String] = []
	for c in tela.find_children("*", "Control", true, false):
		if not (c is Label or c is BaseButton or c is PanelContainer or c is Panel) or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		var pai: Node = c.get_parent()
		var visivel := true
		while pai is Control and pai != tela:  # o corte da camada inteira não conta: é justamente o que se procura
			if pai.clip_contents or pai is ScrollContainer:
				r = r.intersection(pai.get_global_rect())
				if r.size.x <= 0.0 or r.size.y <= 0.0:
					visivel = false
					break
			pai = pai.get_parent()
		if visivel and r.has_area() and (r.position.x < -FOLGA or r.position.y < -FOLGA or r.end.x > 1280.0 + FOLGA or r.end.y > 720.0 + FOLGA):
			ruins.append("%s %s %s" % [c.get_class(), Rect2i(r), String(c.get("text")).left(30) if c.get("text") != null else ""])
	_checar(ruins.is_empty(), "%s passa da tela: %s" % [nome, "; ".join(ruins.slice(0, 4))])
	if DisplayServer.get_name() != "headless" and (nome.begins_with("mochila com") or OS.has_environment("TODAS")):
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/cabe_%s.png" % nome.replace(": ", "_").replace(" ", "_"))
	while m.camada_modal.get_child_count() > 0:
		m._fechar_modal(m.camada_modal.get_child(-1))
		await process_frame
		await process_frame
