extends SceneTree
## Ermo de Umbra: quem aparece na grama, os três lugares do dia, o altar da semana e a viagem.

const T0 := 1798200000  # 25/12/2026
var falhas := 0


func _ok(c: bool, txt: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", txt)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	await process_frame
	Dados.garantir()
	Jogador.caminho_save = "user://save_teste_ermo.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var j := Jogador.novo("Bia", "fogo", rng)
	j.nivel = 39
	_ok(not Ermo.aberto(j), "fechado no 39")
	j.nivel = 40
	_ok(Ermo.aberto(j), "abre no 40")

	# quem aparece
	var mapa := Mapa.carregar(Ermo.MAPA)
	for z in mapa.zonas:
		for id in z.especies:
			_ok(Dados.especies.has(id) and not Dados.especies[id].raridade in Dados.LENDARIAS, "espécie da zona %s: %s" % [z.nome, id])
	var area: Array = mapa.zonas[2].especies
	_ok(Ermo.fantasmas(j).is_empty(), "sem saga, nenhum fantasma se aproxima")
	for id in Ermo.dragoes():
		_ok("dragao" in Dados.especies[id].elementos and not Dados.especies[id].get("so_saga", false), "dragão solto: " + id)
	j.diario.especies_capturadas["marrowpup"] = 1
	_ok(not Ermo.fantasmas(j).is_empty() and Ermo.fantasmas(j).all(func(id): return Progressao.especie_base(id) == "marrowpup"), "só a família da saga vencida")
	var n := {"lend": 0, "drag": 0, "fant": 0}
	for i in 20000:
		var id := Ermo.sortear(j, area, rng, T0)
		var e: Dictionary = Dados.especies[id]
		n.lend += int(String(e.raridade) == "lendaria")
		n.drag += int("dragao" in e.elementos and String(e.raridade) != "lendaria")
		n.fant += int("fantasma" in e.elementos and String(e.raridade) != "lendaria")
		_ok(String(e.raridade) != "mitica", "mítica não sai da grama")
	print("Ermo, em 100 encontros: lendárias %.1f, dragões %.1f, fantasmas %.1f" % [n.lend / 200.0, n.drag / 200.0, n.fant / 200.0])
	_ok(n.lend > 680 and n.lend < 900, "lendária 1 em ~26, com a garantia (%d)" % n.lend)
	_ok(n.drag > 2200 and n.fant > 2800, "dragões e fantasmas de verdade")
	_ok(not range(3000).any(func(_i): return String(Dados.especies[Ermo.sortear(j, area, rng, T0, false)].raridade) == "lendaria"), "na Vigília não vem lendária")

	# uma vez por dia
	_ok(Ermo.pronto(j, "farol", T0) and not Ermo.farol_aceso(j, T0), "farol apagado")
	Ermo.acender_farol(j, T0)
	_ok(Ermo.farol_aceso(j, T0 + 599) and not Ermo.farol_aceso(j, T0 + 601) and not Ermo.pronto(j, "farol", T0) and Ermo.pronto(j, "farol", T0 + 86400), "farol: 10 minutos, uma vez por dia")
	_ok(is_equal_approx(Ermo.chance_lendaria(j, T0 + 60), 2.0 * Ermo.chance_lendaria(j, T0 + 700)), "farol dobra a chance")
	Ermo.usar(j, "covil", T0)
	_ok(not Ermo.pronto(j, "covil", T0) and Ermo.pronto(j, "cripta", T0), "cada lugar tem o seu dia")

	# altar
	for i in 60:
		Ermo.ganhar_chama(j)
	_ok(int(Ermo.estado(j).chamas) == 50 and Ermo.pode_acender(j, T0), "guarda até duas cargas de chamas")
	Ermo.acender_altar(j, T0)
	_ok(int(Ermo.estado(j).chamas) == 25 and not Ermo.pode_acender(j, T0) and Ermo.pode_acender(j, T0 + 7 * 86400), "altar: uma vez por semana")
	Ermo.desfazer_altar(j)
	_ok(int(Ermo.estado(j).chamas) == 50 and Ermo.pode_acender(j, T0), "derrota devolve as chamas")
	var lends := Campanha.lendarias_selvagens()
	for id in lends.slice(1):
		j.diario.especies_capturadas[Progressao.especie_base(id)] = 1
	_ok(range(20).all(func(_i): return Ermo.lendaria(j, rng, true) == lends[0]), "o altar prefere a que falta")
	for id in lends.slice(1):
		j.diario.especies_capturadas.erase(Progressao.especie_base(id))

	_torres(j, rng)

	# no mundo
	for i in 5:
		j.adicionar_mistico(Mistico.criar(["brasoberano", "tartalmirante", "monturrak", "voltaguacu", "nevascor"][i], 42, rng))
	j.mundo["batalha_guiada_feita"] = true
	j.diario["batalhas"] = 5
	j.mundo.ermo = {}
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	root.add_child(mundo)
	await create_timer(0.6).timeout
	mundo.bloqueado = false
	mundo.abrir_viagem()
	await create_timer(0.4).timeout
	var b := mundo.camada_modal.find_child("viajar_ermo", true, false) as Button
	_ok(b != null and b.get_global_rect().end.y <= 700.0, "botão do Ermo na tela de viagem, sem passar da borda")
	await _foto("ermo_viagem")
	mundo._fechar_modal(mundo.camada_modal.get_child(-1))
	mundo._entrar_mapa(Ermo.MAPA, Vector2i(-1, -1), true)
	mundo.bloqueado = false
	_ok(mundo.mapa.id == Ermo.MAPA and mundo.pos == Vector2i(35, 52) and bool(Ermo.estado(j).visitou), "chegou no portão")
	_ok(mundo.musica_daqui() == Ermo.MAPA and ResourceLoader.exists("res://audio/musica/ermo_umbra.ogg"), "música própria")
	_ok(Passos.feita(j, Passos.passo("ermo")), "o passo do nível 40 fecha ao chegar")
	var tipos := Lugares.da_cidade(mundo.mapa).map(func(l): return l.tipo)
	_ok(["abrigo", "altar", "covil_dragao", "farol", "cripta", "portao"].all(func(x): return x in tipos), "Painel da Cidade: %s" % [tipos])
	for l in "x24zu":
		var cel: Vector2i = mundo.mapa.encontrar(l)[0]
		_ok(mundo._texto_dica(cel) != "" and not mundo.mapa.caminho(mundo.pos, cel + Vector2i.DOWN).is_empty(), "dá para chegar em " + l)
	for t in Ginasios.torres_do_mapa(Ermo.MAPA):
		var pe := Vector2i(int(t.x), int(t.y) + 1)
		_ok(mundo.ginasios_ui.eh(String(mundo.mapa.extras.get(pe + Vector2i.UP, ""))) and not mundo.mapa.caminho(mundo.pos, pe).is_empty(), "dá para chegar na torre " + String(t.nome))
	_ok(Raids.fendas_de(j, Ermo.MAPA).is_empty(), "sem raid no Ermo")
	_ok(not mundo.andarilhos_ui.bots.is_empty() and mundo.andarilhos_ui.bots.all(func(x): return Dados.especies[x.sp].raridade in Dados.LENDARIAS), "magos do Ermo andam com lendárias")
	mundo.revelado.fill(1)
	await create_timer(1.0).timeout
	var some: Array = mundo.get_children().slice(mundo.nevoa_cv.get_index()).filter(func(n): return n is CanvasItem and n.visible)
	for no in some:  # só o lugar na foto
		no.visible = false
	for par in [["portao", Vector2i(35, 53)], ["catedral", Vector2i(35, 20)], ["covil", Vector2i(11, 26)], ["farol", Vector2i(59, 21)], ["cripta", Vector2i(56, 37)], ["lago", Vector2i(48, 45)], ["bosque", Vector2i(14, 50)]] \
			+ Ginasios.torres_do_mapa(Ermo.MAPA).map(func(t): return [String(t.id).replace("ermo", "torre"), Vector2i(int(t.x) + 2, int(t.y) + 2)]):
		mundo.pos = par[1]
		mundo.pos_vis = Vector2(mundo.pos)
		if par[0] == "farol":
			Ermo.acender_farol(j, Rotina.agora())
		mundo._atualizar_camera()
		await create_timer(0.35).timeout
		await _foto("ermo_" + String(par[0]))
	for no in some:
		if is_instance_valid(no):
			no.visible = true
	await _tela_da_torre(mundo, j)
	# a luta da grama solta chama e a cena usa o fundo do Ermo
	mundo.ermo_ui.depois_da_batalha(true, true)
	mundo.ermo_ui.depois_da_batalha(true, false)
	mundo.ermo_ui.depois_da_batalha(false, true)
	_ok(int(Ermo.estado(j).chamas) == 1, "só vitória na grama solta chama")
	mundo._encontro("teiurax", {}, "ermo_covil")
	await create_timer(1.6).timeout
	var cena: Control = mundo.camada_modal.get_child(-1)
	_ok(String(cena.get("fundo")) == "ermo_covil" and cena._fundo_pintado().resource_path.ends_with("ermo_covil.png"), "fundo do Covil")
	await _foto("ermo_luta_covil")
	cena.queue_free()
	mundo.bloqueado = false
	mundo.ermo_ui.interagir("E")
	await create_timer(0.3).timeout
	await _foto("ermo_altar")
	print("ERMO OK" if falhas == 0 else "FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)


## As três torres do Ermo: só lendária ou mítica fica de guarda, dos magos e do jogador (pedido do dono em 30/12).
func _torres(j: Jogador, rng: RandomNumberGenerator) -> void:
	Ginasios.escolher_ordem(j, "fogo")
	var so := func(id: String) -> bool: return Ginasios.torre(j, id, Ginasios.agora_falso).guardas.all(func(g): return Dados.especies[g.sp].raridade in Dados.LENDARIAS)
	Ginasios.agora_falso = T0
	Ginasios.avancar(j)
	for t in Ginasios.torres_do_mapa(Ermo.MAPA):
		_ok(Ginasios.so_lendarias(t.id) and so.call(t.id) and Ginasios.torre(j, t.id).guardas.size() >= 2, "guardiãs lendárias em " + String(t.nome))
	_ok(not Ginasios.so_lendarias("fogo_1") and Ginasios.torre(j, "fogo_1").guardas.all(func(g): return not Dados.especies[g.sp].raridade in Dados.LENDARIAS), "nos reinos nada muda")
	for i in 72:  # três dias de guerra das torres, com magos agindo
		Ginasios.agora_falso += 3600
		Ginasios.avancar(j)
		for t in Ginasios.torres_do_mapa(Ermo.MAPA):
			for bot in Andarilhos.no_mapa(j, Ermo.MAPA):
				_ok(Andarilhos.criaturas(bot).all(func(m): return m.raridade in Dados.LENDARIAS), "as criaturas do mago são lendárias")
				for acao in ["atacar", "fortalecer", "ocupar"]:
					Andarilhos.agir(j, t.id, bot, acao, rng)
			_ok(so.call(t.id), "torre continua só de lendárias")
	# o jogador
	var tr := Ginasios.torre(j, "ermo_1")
	tr.guardas = []
	tr.ordem = ""
	tr.visto = Ginasios.agora_falso
	var comum := Mistico.criar("brasoberano", 42, rng)
	var lend := Mistico.criar("jaguaraz", 42, rng)
	var mit := Mistico.criar("cumulux", 42, rng)
	for m in [comum, lend, mit]:
		j.adicionar_mistico(m)
	_ok(Ginasios.colocar(j, "ermo_1", comum).contains("lendárias") and tr.guardas.is_empty(), "comum não entra")
	_ok(comum in Ginasios.candidatas(j) and not comum in Ginasios.candidatas(j, "ermo_1") and mit in Ginasios.candidatas(j, "ermo_1"), "a lista só mostra quem pode")
	_ok(Ginasios.colocar(j, "ermo_1", lend) == "" and Ginasios.minha_guarda(tr).uid == lend.uid, "lendária entra")
	Ginasios.recolher(j, "ermo_1")
	# uma lendária por dia quer vir
	var caidas: Array = Ginasios.torre(j, "ermo_2").guardas
	var vieram := 0
	for i in 60:
		var m := Ginasios.oferta(j, caidas, true, rng, "ermo_2")
		if m:
			vieram += 1
			_ok(m.raridade in Dados.LENDARIAS and m.nivel <= 25, "vem lendária, no nível de chegada (%d)" % m.nivel)
	_ok(vieram == 1, "uma por dia: vieram %d" % vieram)
	Ginasios.agora_falso += 86400
	_ok(range(60).any(func(_i): return Ginasios.oferta(j, caidas, true, rng, "ermo_2") != null), "amanhã tem de novo")
	Ginasios.agora_falso = 0
	j.mundo.erase("ginasios")
	Ginasios.escolher_ordem(j, "fogo")
	j.estabulo.erase(comum)


func _tela_da_torre(mundo: Control, j: Jogador) -> void:
	mundo.bloqueado = false
	await mundo.ginasios_ui.abrir("ermo_1")
	await create_timer(0.4).timeout
	var tl: TelaTorre = mundo.ginasios_ui.tela
	_ok(tl.botoes.has("lutar"), "dá para lutar")
	await _foto("ermo_torre")
	var tr := Ginasios.torre(j, "ermo_1")
	tr.guardas = []
	tr.ordem = ""
	tl._montar()
	await _foto("ermo_torre_vaga")
	_ok(tl.botoes.has("deixar"), "torre vaga: deixar uma lendária")
	var e := tl.escolher_guarda()
	_ok(e.lista.size() > 0 and e.lista.all(func(m): return m.raridade in Dados.LENDARIAS), "só lendárias para escolher")
	await _foto("ermo_torre_escolha")
	mundo._fechar_modal(tl)
	mundo.bloqueado = false
