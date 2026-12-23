extends SceneTree
## Ofícios da casa (Fase O, briefing 5): Cozinha, Forja e Jardim. Compra no Mural, móvel e kit, receitas,
## improviso, pratos e efeitos, forja e fundição, canteiros com o relógio, drops, mercado, save e a tela.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", msg)


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _novo(casa_nivel := 3) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 60
	j.inventario.aco_negro = 5000000
	j.inventario.essencia_mistica = 100000
	Casa.estado(j)
	while Casa.nivel(j) < casa_nivel and Casa.ampliar(j):
		pass
	return j


## Compra um nó do Mural com todos os pais dele.
func _comprar(j: Jogador, id: String) -> void:
	if Oficina.tem(j, id):
		return
	for p in Oficina.no(id).pais:
		_comprar(j, String(p))
	var r := Oficina.comprar(j, id)
	_ok(r == "", "compra %s: %s" % [id, r])


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_oficios.json"
	Oficina.sem_provas = true  # as provas têm teste próprio (teste_desafio)
	Config.caminho = "user://teste_oficios.cfg"
	Dados.garantir()
	Festas.desligada = true
	Rotina.fuso_s = 0
	rng.seed = 21
	_dados()
	_compra()
	_cozinha()
	_forja()
	_jardim()
	_fontes()
	await _tela()
	print("OFICIOS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _dados() -> void:
	var d := Oficios.dados()
	var vistas := {}
	for id in d.receitas:
		var r: Dictionary = d.receitas[id]
		_ok(ResourceLoader.exists("res://arte/itens/%s.png" % Cozinha.icone(id)), "arte do prato " + id)
		_ok(Cozinha.texto_efeito(id, 1) != "", "o efeito de %s tem texto" % id)
		var ks: Array = r.ingredientes.keys()
		ks.sort()
		var ch := str(ks.map(func(k): return "%s%d" % [k, int(r.ingredientes[k])]))
		_ok(not vistas.has(ch), "mistura única: " + id)
		vistas[ch] = true
		for i in r.ingredientes:
			_ok(Oficios.eh_ingrediente(i) or Dados.itens.has(i), "ingrediente existe: " + i)
	for id in d.ingredientes:
		_ok(ResourceLoader.exists("res://arte/itens/%s.png" % id), "arte do ingrediente " + id)
	for id in d.plantas:
		_ok(ResourceLoader.exists("res://arte/itens/semente_%s.png" % id) and Oficios.nome(id) != id, "arte da semente " + id)
	for f in d.forja.fornalhas:
		var soma := 0.0
		for k in f.chances:
			soma += float(f.chances[k])
		_ok(absf(soma - 1.0) < 0.001, "chances da %s somam 100%%" % f.nome)


func _compra() -> void:
	var j := _novo()
	_ok(not Oficios.algum_aberto(j) and Oficios.drop_batalha(j, ["floresta"], rng).is_empty() and Oficios.mercado(j, "reino_inicial").is_empty(), "sem ofício nada muda")
	_ok(Casa.comprar(j, "fogao_arcano") != "", "o Fogão não se compra sem a Cozinha")
	for par in [["cozinha_arcana", "fogao_arcano"], ["fornalha_1", "bigorna_runica"], ["jardim", "canteiro"]]:
		_comprar(j, par[0])
		var c := Casa.estado(j)
		var tem: bool = int(c.inventario_moveis.get(par[1], 0)) > 0 or c.moveis.any(func(m): return String(m.id) == par[1])
		_ok(tem, "%s entrega %s" % par)
	_ok(Oficios.quantidade(j, "trigo_runico") == 4 and int(Oficios.estado(j).sementes.trigo_runico) == 3, "kits para começar")
	_ok(Casa.comprar(j, "fogao_arcano") == "", "com a Cozinha aberta dá para comprar outro Fogão")
	# save
	Cozinha.cozinhar(j, "torta_bosque", 2)
	Jardim.plantar(j, 0, "amora_brasa")
	j.salvar()
	var k := Jogador.carregar()
	_ok(Cozinha.pratos(k).size() == 1 and String(Jardim.canteiros(k)[0].semente) == "amora_brasa" and Oficios.aberto(k, "forja"), "o save guarda tudo")
	k.oficios = {}
	_ok(Cozinha.ativo(k).is_empty() and Oficios.nivel(k, "cozinha") == 1, "save antigo abre com valores padrão")


func _cozinha() -> void:
	var j := _novo()
	_comprar(j, "cozinha_arcana")
	_ok(Cozinha.max_estrelas(j) == 2 and Cozinha.porcoes_max(j) == 1, "sem o Fogão de Pedra: até 2 estrelas")
	_ok(Cozinha.estrelas(j, 0.5, 0.5) == 2 and Cozinha.estrelas(j, 0.1, 0.8) == 1, "o ponto certo dá o melhor prato")
	var trigo := Oficios.quantidade(j, "trigo_runico")
	var r := Cozinha.cozinhar(j, "torta_bosque", 2)
	_ok(r.ok and Oficios.quantidade(j, "trigo_runico") == trigo - 1, "cozinhar gasta ingrediente")
	_ok(not Cozinha.cozinhar(j, "geleia_mistica", 1).ok, "receita desconhecida não sai")
	var t0 := 1000000
	_ok(Cozinha.comer(j, "torta_bosque:2", t0) == "" and absf(Cozinha.bonus(j, "xp", t0 + 10) - 0.125) < 0.0001, "duas estrelas: +12,5% de XP")
	_ok(Cozinha.bonus(j, "xp", t0 + 3600) == 0.0 and Cozinha.conferir_fim(j, t0 + 3600) != "" and Cozinha.conferir_fim(j, t0 + 3601) == "", "o efeito acaba e avisa uma vez")
	_ok(Cozinha.comer(j, "torta_bosque:2", t0) != "", "sem prato não come")
	# mesmo prato soma até 2 horas
	Oficios.estado(j).pratos["torta_bosque:1"] = 9
	for i in 4:
		Cozinha.comer(j, "torta_bosque:1", t0)
	_ok(Cozinha.restante_s(j, t0) == 7200 and Cozinha.comer(j, "torta_bosque:1", t0) != "", "o mesmo prato soma até 2 horas")
	j.oficios.prato = {}
	# improviso descobre antes da hora
	for i in ["mirtilo_nevoa", "amora_brasa", "mel_inseto", "sal_pedra", "trigo_runico"]:
		Oficios.guardar(j, i, 5)
	r = Cozinha.improvisar(j, ["mirtilo_nevoa", "mel_inseto", "amora_brasa"], 1)
	_ok(r.ok and r.descobriu and Cozinha.conhece(j, "geleia_mistica"), "improviso descobre a Geleia Mística")
	r = Cozinha.improvisar(j, ["sal_pedra", "sal_pedra", "sal_pedra"], 1)
	_ok(r.ok and r.id == "sopa" and not r.descobriu, "mistura errada vira sopa")
	_ok(not Cozinha.improvisar(j, ["estrela_fruta", "sal_pedra", "sal_pedra"], 1).ok, "sem o ingrediente não improvisa")
	# níveis trazem receitas
	Oficios.ganhar_xp(j, "cozinha", 100000)
	_ok(Oficios.nivel(j, "cozinha") == 20 and Cozinha.conferir_receitas(j).size() > 8, "nível 20 e receitas novas")
	_ok(not Cozinha.conhece(j, "biscoito_estrelado"), "a receita da festa só vem na festa")
	_comprar(j, "fogao_pedra")
	_ok(Cozinha.max_estrelas(j) == 3 and Cozinha.porcoes_max(j) == 2, "Fogão de Pedra: 3 estrelas e 2 porções")
	# efeitos ligados às regras do jogo
	var essencia := Talentos.mult_essencia(j)
	Oficios.estado(j).pratos["geleia_mistica:3"] = 1
	Cozinha.comer(j, "geleia_mistica:3")
	_ok(absf(Talentos.mult_essencia(j) - essencia - 0.225) < 0.0001, "Geleia três estrelas: +22,5% de Essência")
	Oficios.estado(j).pratos["ensopado_brasa:1"] = 1
	Cozinha.comer(j, "ensopado_brasa:1")
	_ok(absf(Cozinha.bonus_ataque(j, ["fogo"]) - 0.08) < 0.0001 and Cozinha.bonus_ataque(j, ["agua"]) == 0.0, "Ensopado só no Fogo")
	_ok(Conquistas.valor(j, {"tipo": "oficio", "arg": "cozinha"}, {}) == 20 and Conquistas.valor(j, {"tipo": "receitas"}, {}) >= 15, "conquistas leem os ofícios")


func _forja() -> void:
	var j := _novo()
	_comprar(j, "fornalha_1")
	j.inventario.adicionar("fragmento_minerio", 400)
	_ok(Forja.motivo(j, 0, "brasa", "anel") != "", "conjunto desconhecido não se forja")
	Reliquias.ganhar(j, Forja.peca_de("brasa", "amuleto"), "comum")
	_ok(Forja.conjuntos(j) == ["brasa"] and Forja.motivo(j, 0, "brasa", "anel") == "", "a relíquia achada ensina o conjunto")
	_ok(Forja.motivo(j, 2, "brasa", "anel") != "", "Fornalha Arcana fechada")
	var aco := j.inventario.aco_negro
	var r := Forja.forjar(j, 0, "brasa", "anel", 3, rng)
	_ok(r.ok and j.inventario.aco_negro == aco - 12000 and j.inventario.quantidade("fragmento_minerio") == 397, "forjar cobra Aço e minério")
	_ok(String(Reliquias.peca(r.id).conjunto) == "brasa" and String(Reliquias.peca(r.id).peca) == "anel", "sai a peça pedida")
	# fundir
	while Forja.soltas(j, "comum").size() < 3:
		Reliquias.ganhar(j, Forja.peca_de("brasa", "selo"), "comum")
	var tres := Forja.soltas(j, "comum").slice(0, 3).map(func(x): return String(x.uid))
	var antes := j.reliquias.size()
	_ok(Forja.motivo_fundir(j, [tres[0], tres[0], tres[1]]) != "", "a mesma relíquia não conta duas vezes")
	r = Forja.fundir(j, tres, rng)
	_ok(r.ok and r.raridade == "rara" and j.reliquias.size() == antes - 2, "3 comuns viram 1 rara")
	for i in 3:
		Reliquias.ganhar(j, Forja.peca_de("brasa", "selo"), "rara")
	_ok(Forja.motivo_fundir(j, Forja.soltas(j, "rara").slice(0, 3).map(func(x): return String(x.uid))) != "", "fundir raras pede a Fornalha de Ferro")
	# chances da Fornalha de Pedra
	var raras := 0
	for i in 2000:
		j.inventario.aco_negro = 20000
		j.inventario.adicionar("fragmento_minerio", 3)
		if Forja.forjar(j, 0, "brasa", "anel", 0, rng).raridade == "rara":
			raras += 1
	_ok(absf(raras / 2000.0 - 0.38) < 0.04, "rara em 38%% das vezes (deu %.1f%%)" % (raras / 20.0))
	_ok(Oficios.nivel(j, "forja") == 20 and Forja.custo(j, 0) == 9720, "nível 20 desconta 19%")


func _jardim() -> void:
	var j := _novo()
	_comprar(j, "jardim")
	var t0 := 2000000
	_ok(Jardim.total_canteiros(j) == 3, "3 canteiros no começo")
	_ok(Jardim.plantar(j, 0, "trigo_runico", t0) == "" and Jardim.plantar(j, 0, "trigo_runico", t0) != "", "planta e ocupa")
	_ok(Jardim.plantar(j, 1, "jabuticaba_runica", t0) != "", "planta de nível alto espera")
	_ok(not Jardim.colher(j, 0, rng, t0 + 1700).ok and Jardim.prontos(j, t0 + 1700) == 0, "antes da hora não colhe")
	_ok(Jardim.regar(j, 0, t0 + 5) == "" and Jardim.regar(j, 0, t0 + 6) != "", "rega uma vez")
	_ok(Jardim.prontos(j, t0 + 1800) == 1 and Oficios.avisos(j, t0 + 1800) == 1, "pronto em 30 minutos")
	var r := Jardim.colher(j, 0, rng, t0 + 1800)
	_ok(r.ok and r.qtd >= 2 and Oficios.quantidade(j, "trigo_runico") == r.qtd and Jardim.canteiros(j)[0].is_empty(), "a colheita vai para a despensa")
	# relógio para trás não quebra
	Jardim.plantar(j, 1, "amora_brasa", t0 + 5000)
	_ok(Jardim.progresso(Jardim.canteiros(j)[1], t0) == 0.0 and Jardim.pronto(Jardim.canteiros(j)[1], t0 + 45 * 60), "relógio atrasado recomeça a contagem")
	Oficios.ganhar_xp(j, "jardim", 100000)
	_ok(Jardim.canteiros(j).size() == 6 and Jardim.proximo_canteiro(j) == 0, "nível 20: 6 canteiros")
	# a colheita média com rega e nível 20
	var soma := 0
	for i in 600:
		Oficios.guardar(j, "semente_trigo_runico", 1)
		Jardim.plantar(j, 0, "trigo_runico", t0)
		Jardim.regar(j, 0, t0)
		soma += int(Jardim.colher(j, 0, rng, t0 + 99999).qtd)
	_ok(absf(soma / 600.0 - 3.0 * 1.58) < 0.25, "média de %.2f trigos por canteiro" % (soma / 600.0))


func _fontes() -> void:
	var j := _novo()
	_comprar(j, "cozinha_arcana")
	_comprar(j, "jardim")
	var n := 0
	var sementes := 0
	for i in 2000:
		for id in Oficios.drop_batalha(j, ["floresta"], rng):
			if String(id).begins_with("semente_"):
				sementes += 1
			else:
				n += 1
	_ok(absf(n / 2000.0 - 0.35) < 0.04 and absf(sementes / 2000.0 - 0.18) < 0.03, "drops: %.1f%% de ingrediente e %.1f%% de semente" % [n / 20.0, sementes / 20.0])
	_ok(Oficios.mercado(j, "reino_fogo").has("pimenta_fogo") and not Oficios.mercado(j, "reino_fogo").has("alga_mare"), "cada reino vende a sua especiaria")
	var m := Oficios.mercado(j, "reino_inicial")
	_ok(m.has("semente_trigo_runico") and m.has("mel_inseto") and not m.has("semente_estrela_fruta"), "o Reino de Ozne vende sementes; a Fruta-Estrela não se compra")


func _tela() -> void:
	var j := _novo()
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	j.diario["batalhas"] = 5
	BausEspirito.verificar(j)  # o baú de boas-vindas não cobre os prints
	j.avisos.clear()
	Casa.estado(j)["aviso_bau"] = true
	root.size = Vector2i(1280, 720)
	var w = load("res://scenes/mundo.tscn").instantiate()
	w.jogador = j
	w.entrada_real = false
	w._vaga_apresentada = true
	root.add_child(w)
	w._ate_conquistas = 99999
	await process_frame
	await process_frame
	# aba fechada aponta para o Mural
	w.abrir_oficios("forja")
	var t := _aberta(w)
	_ok(t != null and t.botoes.has("mural"), "ofício fechado mostra o caminho do Mural")
	await _print("oficios_fechado")
	t.botoes.mural.pressed.emit()
	await process_frame
	var of: TelaOficina = null
	for c in w.camada_modal.get_children():
		if c is TelaOficina:
			of = c
	_ok(of != null and of.sel == "fornalha_1", "o botão abre o Mural no nó certo")
	w._fechar_modal(of)
	await process_frame
	for id in ["fogao_pedra", "fornalha_2", "jardim"]:
		_comprar(j, id)
	var tudo := Oficios.dados()
	for i in tudo.ingredientes:
		Oficios.guardar(j, i, 6)
	Oficios.ganhar_xp(j, "cozinha", 500)
	j.inventario.adicionar("fragmento_minerio", 60)
	var reino_antes: String = w.mapa.id
	# cozinha
	w.abrir_oficios("cozinha")
	t = _aberta(w)
	t.rng.seed = 3
	t.receita = "torta_bosque"
	t.atualizar()
	await _print("oficios_cozinha")
	t.botoes.cozinhar.pressed.emit()
	await process_frame
	var mp: MiniPanela = t.aba
	_ok(mp != null, "Cozinhar abre a panela")
	mp._t = 0.9
	await _print("oficios_panela")
	mp.ponteiro = mp.centro
	mp.parar()
	await create_timer(0.1).timeout
	_ok(Cozinha.pratos(j).size() == 1 and Cozinha.pratos(j)[0].q == 3, "parar no ponto dá 3 estrelas")
	if DisplayServer.get_name() != "headless":
		await create_timer(1.2).timeout
	await _print("oficios_prato")
	mp.botoes["continuar"].pressed.emit()
	await process_frame
	Oficios.estado(j).pratos["pao_minerador:2"] = 3
	Oficios.estado(j).pratos["geleia_mistica:1"] = 1
	t.atualizar()
	t.botoes["comer_torta_bosque:3"].pressed.emit()
	await process_frame
	_ok(String(Cozinha.ativo(j).get("id", "")) == "torta_bosque", "Comer liga o efeito")
	t.botoes["comer_pao_minerador:2"].pressed.emit()
	await process_frame
	_ok(String(Cozinha.ativo(j).id) == "torta_bosque" and t.aba != null, "trocar de efeito pede confirmação")
	await _print("oficios_trocar")
	t.botoes.sim.pressed.emit()
	await process_frame
	_ok(String(Cozinha.ativo(j).id) == "pao_minerador", "confirmou, trocou")
	t.botoes.improvisar.pressed.emit()
	await process_frame
	for i in ["trigo_runico", "leite_nuvem", "anis_vento"]:
		t.botoes["ing_" + i].pressed.emit()
		await process_frame
	_ok(t.tres.size() == 3 and not t.botoes.panela.disabled, "3 ingredientes escolhidos")
	await _print("oficios_improviso")
	# forja
	for par in [["brasa", "amuleto", "comum"], ["mare", "anel", "comum"], ["mare", "selo", "comum"], ["pico", "cristal", "rara"], ["bosque", "anel", "epica"], ["brasa", "selo", "comum"], ["pico", "anel", "rara"]]:
		Reliquias.ganhar(j, Forja.peca_de(par[0], par[1]), par[2])
	t.botoes.aba_forja.pressed.emit()
	await process_frame
	t.forno = 1
	t.fundir = Forja.soltas(j, "comum").slice(0, 2).map(func(x): return String(x.uid))
	t.atualizar()
	await _print("oficios_forja")
	var n := j.reliquias.size()
	t.botoes.forjar.pressed.emit()
	await process_frame
	var mm: MiniMartelo = t.aba
	mm._t = 0.8
	await _print("oficios_martelo")
	for i in 3:
		mm._t = 0.5
		mm._raio = MiniMartelo.ALVO
		mm.bater()
	_ok(mm.acertos == 3 and j.reliquias.size() == n + 1, "3 marteladas certas e a relíquia chega")
	if DisplayServer.get_name() != "headless":
		await create_timer(1.6).timeout
	await _print("oficios_reliquia")
	mm.botoes["continuar"].pressed.emit()
	await process_frame
	# jardim
	t.botoes.aba_jardim.pressed.emit()
	await process_frame
	Oficios.ganhar_xp(j, "jardim", 300)
	for s in tudo.plantas:
		Oficios.guardar(j, "semente_" + s, 3)
	t.semente = "trigo_runico"
	t.atualizar()
	t.botoes.canteiro_0.pressed.emit()
	await process_frame
	t.semente = "amora_brasa"
	t.atualizar()
	t.botoes.canteiro_1.pressed.emit()
	await process_frame
	t.semente = "mirtilo_nevoa"
	t.atualizar()
	t.botoes.canteiro_2.pressed.emit()
	await process_frame
	var c := Jardim.canteiros(j)
	_ok(c.slice(0, 3).all(func(x): return not x.is_empty()), "plantou os 3 canteiros tocando neles")
	c[0].em = int(c[0].em) - 99999
	c[1].em = int(c[1].em) - 1500
	c[1].regado = true
	t.semente = "trigo_runico"
	t.atualizar()
	await _print("oficios_jardim")
	t.botoes.colher.pressed.emit()
	await process_frame
	_ok(c[0].is_empty() and int(j.diario.colheitas) == 1, "Colher tudo leva só o que está pronto")
	w._fechar_modal(t)
	await process_frame
	# avisos no mundo
	c[1].em = int(c[1].em) - 99999
	w._atualizar_prontas()
	w._atualizar_efeitos_hud()
	_ok(w.selo_casa.visible and w.selo_casa.text == "1", "o botão Casa avisa a colheita pronta")
	_ok(w.hud_efeitos.get_child_count() >= 1, "o prato ativo aparece no HUD")
	await _print("oficios_hud")
	w.abrir_mochila()
	await _print("oficios_mochila")
	w._fechar_modal(w.camada_modal.get_child(w.camada_modal.get_child_count() - 1))
	await process_frame
	w.abrir_loja()
	await process_frame
	for sc in w.camada_modal.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 99999
	await _print("oficios_mercado")
	w._fechar_modal(w.camada_modal.get_child(w.camada_modal.get_child_count() - 1))
	await process_frame
	_ok(w.mapa.id == reino_antes and not w.bloqueado, "tudo fechado, o mundo segue")
	# em casa: o painel tem o botão e os móveis abrem a aba certa
	w.ir_para_casa()
	for i in 200:
		await create_timer(0.05).timeout
		if w.mapa.id != reino_antes and not w.bloqueado:
			break
	_ok(w.mapa.id == Casa.mapa_do_nivel(j), "chegou em casa")
	await create_timer(1.0).timeout
	j.avisos.clear()
	await _print("oficios_casa")
	for par in [["fogao_arcano", "cozinha"], ["bigorna_runica", "forja"], ["canteiro", "jardim"]]:
		var idx := -1
		for i in Casa.estado(j).moveis.size():
			if String(Casa.estado(j).moveis[i].id) == par[0]:
				idx = i
		_ok(idx >= 0, "%s está em casa" % par[0])
		if idx < 0:
			continue
		var mv: Dictionary = Casa.estado(j).moveis[idx]
		w.bloqueado = false
		w.casa_ui.acao_movel({"id": par[0]}, Vector2i(int(mv.x), int(mv.y)))
		await process_frame
		t = _aberta(w)
		_ok(t != null and t.aba_atual == par[1], "%s abre a aba %s" % par)
		if t:
			w._fechar_modal(t)
			await process_frame
	w.queue_free()
	await process_frame


func _aberta(w) -> TelaOficios:
	for c in w.camada_modal.get_children():
		if c is TelaOficios and not c.is_queued_for_deletion():
			return c
	return null
