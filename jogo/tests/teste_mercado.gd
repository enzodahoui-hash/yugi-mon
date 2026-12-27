extends SceneTree
## Telas e moedas (T1, T4, T5, T7, T8 e T9): lojas que explicam, pedras que viraram Aço, mercadoria do dia,
## o topo do mapa só com Aço, Selos e Time, e a ficha que abre ao tocar num preço.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_mercado.json"
	Dados.garantir()
	rng.seed = 5
	_regras()
	_estante()
	_pedras()
	if DisplayServer.get_name() != "headless":
		await _telas()
	print("MERCADO OK" if falhas == 0 else "MERCADO: %d falha(s)" % falhas)
	quit(falhas)


func _regras() -> void:
	var j := Jogador.novo("T", "agua", rng)
	j.inventario.aco_negro = 1000
	j.inventario.essencia_arcana = 5
	var ofs := Mercado.ofertas(j, {"pocao": 15, "carta_suprema": {"essencia": 5}})
	_ok(ofs.size() == 2 and ofs[0].serve != "" and ofs[1].gemas and ofs[1].serve != "", "cada mercadoria explica para que serve")
	_ok(Mercado.maximo(j, ofs[0]) == 66 and Mercado.maximo(j, ofs[1]) == 1, "o máximo segue o saldo")
	var antes := j.inventario.quantidade("pocao")
	_ok(Mercado.comprar(j, ofs[0], 10) == "" and j.inventario.quantidade("pocao") == antes + 10 and j.inventario.aco_negro == 850, "compra 10 de uma vez")
	_ok("Faltam" in Mercado.comprar(j, ofs[0], 99) and j.inventario.aco_negro == 850, "sem saldo não gasta nada")
	_ok(Mercado.comprar(j, ofs[1]) == "" and j.inventario.essencia_arcana == 0 and Mercado.comprar(j, ofs[1]) != "", "compra em Gemas")
	j.inventario.aco_negro = 999999
	_ok(Mercado.maximo(j, ofs[0]) == 99, "no máximo 99 por vez")
	for l in Interiores.dados().lojas.values():
		for o in Mercado.ofertas(j, l.itens):
			_ok(String(o.serve).length() > 8 and ResourceLoader.exists("res://arte/itens/%s.png" % ("pergaminho" if String(o.id).begins_with("pergaminho_") else o.id)), "%s explicado e com desenho" % o.id)
	# Banca de Frutas: por Aço, uma ou várias, e a revenda nunca dá lucro
	for o in Mercado.banca():
		_ok(not o.gemas and String(o.serve).length() > 8 and Colecao.preco_venda(String(o.id)) * 2 <= int(o.preco), "%s na banca" % o.id)
	j.inventario.aco_negro = 1300
	var tinha := j.inventario.quantidade("pitanga_dourada")
	_ok(Mercado.comprar_fruta(j, "pitanga_dourada") == "" and j.inventario.quantidade("pitanga_dourada") == tinha + 1 and j.inventario.aco_negro == 100, "compra 1 fruta na hora")
	_ok(Mercado.comprar_fruta(j, "jabuticaba_runica") != "" and j.inventario.aco_negro == 100, "sem Aço não compra")
	_sobras(j)
	j.inventario.aco_negro = 999999
	# relíquia do dia: uma por dia, sempre comum
	var r := Mercado.reliquia_do_dia()
	var n := j.reliquias.size()
	_ok(Mercado.comprar(j, r) == "" and j.reliquias.size() == n + 1 and Mercado.maximo(j, r) == 0, "leva a relíquia do dia")
	var aco := j.inventario.aco_negro
	_ok(Mercado.comprar(j, r) != "" and j.inventario.aco_negro == aco, "a segunda no mesmo dia não vende")
	_ok(not Mercado.ja_comprou_reliquia(j, Rotina.agora() + 86400), "amanhã abre de novo")
	_ok(Rotina.conta(1, "Gema Arcana") == "1 Gema Arcana" and Rotina.conta(3, "Gema Arcana") == "3 Gemas Arcanas", "plural das Gemas")


## Fragmentos que sobram pagam a fruta; o que ainda vai evoluir alguém e os das lendárias ficam.
func _sobras(j: Jogador) -> void:
	for k in j.inventario.itens.keys():
		if String(k).begins_with("frag_"):
			j.inventario.remover(k, j.inventario.quantidade(k))
	var inv := j.inventario
	var evolui := ""
	var lend := ""
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if Progressao.especie_base(id) != id or e.get("so_saga", false):
			continue
		if evolui == "" and Sobras.custo_ate_o_fim(id) == 100 and String(e.raridade) == "comum":
			evolui = id
		if lend == "" and String(e.raridade) == "lendaria":
			lend = id
	inv.adicionar("frag_" + evolui, 100)
	inv.adicionar("frag_" + lend, 500)
	_ok(Sobras.total(j) == 0, "o que a evolução pede e os das lendárias não são sobra")
	inv.adicionar("frag_" + evolui, 10)
	_ok(Sobras.total(j) == 10, "passou do que a linha pede: sobra")
	var o := Mercado.oferta_fruta("jabuticaba_runica", true)
	_ok(Mercado.maximo(j, o) == 1 and Mercado.comprar(j, o) == "" and Sobras.total(j) == 4 and inv.quantidade("frag_" + evolui) == 104, "a fruta sai das sobras")
	_ok("fragmentos" in Mercado.comprar(j, o) and Sobras.total(j) == 4, "sem sobra não compra")
	var fim := Mistico.criar(String(Dados.linha_de(evolui)[-1]), 40, rng)
	j.adicionar_mistico(fim)
	_ok(Sobras.total(j) >= 104, "com a forma final no estábulo, tudo sobra")
	var nova := Mistico.criar(evolui, 5, rng, {"hp": 1, "atk": 1, "def": 1})
	j.adicionar_mistico(nova)
	nova.favorito = true
	_ok(Sobras.total(j) < 20, "uma favorita que ainda evolui guarda os dela")
	nova.favorito = false
	inv.aco_negro = 5000
	_ok(Mercado.comprar_fruta(j, "caja_gemeo") == "" and inv.aco_negro == 5000, "o botão rápido gasta as sobras antes do Aço")
	_ok(inv.quantidade("frag_" + lend) == 500, "lendária intacta")


func _estante() -> void:
	var raros := Mercado.pergaminhos_raros()
	_ok(raros.size() >= 40, "golpes que nenhuma escola vende: %d" % raros.size())
	var vistos := {}
	var voltas := raros.size() / 3
	var hoje := Rotina.dia(Rotina.agora())
	var ini := (hoje / voltas + 1) * voltas - hoje  # começo da próxima volta
	for i in voltas:
		var e := Mercado.estante(Rotina.agora() + (ini + i) * 86400)
		_ok(e.size() == 3, "3 por dia")
		for o in e:
			_ok(not vistos.has(o.id) and o.id in raros and (o.preco == 4 if o.gemas else o.preco == 800), "sem repetir na volta: %s" % o.id)
			vistos[o.id] = true
	_ok(vistos.size() == voltas * 3 and Mercado.estante() == Mercado.estante(), "a volta passa por todos e o dia é fixo")


func _pedras() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.inventario.aco_negro = 100
	j.inventario.essencia_arcana = 1
	for par in [["pedra_fogo", 3], ["pedra_engrenagem", 2], ["pedra_elemento", 1], ["pedra_universal", 2]]:
		j.inventario.itens[par[0]] = par[1]
	Casa.estado(j).bau["pedra_neve"] = 4
	var t := Mercado.trocar_pedras(j)
	_ok(j.inventario.aco_negro == 100 + 10 * 600 and j.inventario.essencia_arcana == 13 and t != "", "10 pedras viram 6.000 de Aço e 2 Universais, 12 Gemas")
	_ok(Mercado.trocar_pedras(j) == "" and j.inventario.aco_negro == 6100 and Casa.estado(j).bau.is_empty(), "só uma vez, e o baú da casa também")
	for tipo in Dados.mineracao.drops:
		for id in Dados.mineracao.drops[tipo]:
			_ok(not String(id).begins_with("pedra_"), "a mina não solta mais pedra")
	for id in Dados.itens:
		_ok(not String(id).begins_with("pedra_"), "item %s saiu" % id)


# ================================================================ telas

var m


func _telas() -> void:
	var j := Jogador.novo("Léo", "agua", rng)
	j.nivel = 32
	j.inventario.aco_negro = 6400
	j.inventario.essencia_arcana = 3
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[k] = true
	m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.6).timeout
	while m.bloqueado and m.camada_modal.get_child_count() > 0:
		m._fechar_modal(m.camada_modal.get_child(-1))
		await process_frame
	m.bloqueado = false
	m._atualizar_hud()
	_ok(m.hud_moedas.get_child_count() == 3 and m.hud_moedas.get_child(0).text == "6.400", "topo: só Aço, Selos e Time")
	await _print("mercado_topo")
	m.hud_moedas.get_child(0).pressed.emit()
	await process_frame
	var mo = m.camada_modal.get_child(-1)
	_ok(mo is TelaMochila and mo.escolhido == "aco_negro", "tocar no Aço abre a ficha dele")
	await _fechar()
	# loja
	m.abrir_loja()
	await create_timer(0.3).timeout
	var t: TelaMercado = m.camada_modal.get_child(-1)
	await _print("mercado_frutas")
	t.moedas.pagar_sobra.pressed.emit()
	_ok(t.linhas["pitanga_dourada"].preco.text == str(Sobras.PRECOS.pitanga_dourada), "muda o preço para sobras")
	await _print("mercado_frutas_sobras")
	t.moedas.pagar_aco.pressed.emit()
	(t.linhas["selo_prata"].preco.get_parent().get_parent().get_parent() as ScrollContainer).scroll_vertical = 380
	await process_frame
	var l: Dictionary = t.linhas["selo_prata"]
	var antes := j.inventario.quantidade("selo_prata")
	l.b10.pressed.emit()
	_ok(j.inventario.quantidade("selo_prata") == antes + 10 and "Comprou" in t.msg.text, "×10 compra dez")
	l.bmax.pressed.emit()
	await process_frame
	var pergunta := t.find_children("*", "JanelaSim", true, false)
	_ok(pergunta.size() == 1 and j.inventario.quantidade("selo_prata") == antes + 10, "compra grande pergunta antes")
	await _print("mercado_pergunta")
	pergunta[0].btn_nao.pressed.emit()
	await process_frame
	j.inventario.aco_negro = 320
	t.atualizar()
	_ok(t.linhas["selo_ouro"].b1.disabled and t.linhas["selo_ouro"].preco.get_theme_color("font_color") == TelaMercado.VERMELHO, "preço vermelho quando não dá")
	await _print("mercado_loja")
	await _tocar(l.preco.get_global_rect().get_center())
	_ok(t.find_children("*", "FichaItem", true, false).is_empty(), "o número sozinho não é moeda: quem abre é o símbolo")
	await _tocar(l.preco.get_global_rect().position + Vector2(-14, 12))
	var f := t.find_children("*", "FichaItem", true, false)
	_ok(f.size() == 1 and f[0].id == "aco_negro", "tocar no símbolo do Aço abre a ficha dele")
	await create_timer(0.2).timeout
	await _print("mercado_ficha")
	for x in f:
		x.queue_free()
	await process_frame
	await _tocar(l.b1.get_global_rect().get_center())
	_ok(t.find_children("*", "FichaItem", true, false).is_empty(), "botão continua sendo botão")
	await _fechar()
	# joalheria e estante do dia
	var ac = AcoesInterior.new(m)
	j.inventario.aco_negro = 6400
	ac.abrir_loja("loja_joalheria")
	await create_timer(0.3).timeout
	await _print("mercado_joalheria")
	await _fechar()
	ac.executar({"tipo": "estante_dia"}, Vector2i.ZERO)
	await create_timer(0.3).timeout
	_ok(m.camada_modal.get_child_count() > 0 and m.camada_modal.get_child(-1) is TelaMercado and m.camada_modal.get_child(-1).linhas.size() == 3, "a Estante do dia mostra 3")
	await _print("mercado_estante")
	await _fechar()
	await _abas()


## T2: duas telas. Criaturas (Time, Todas, Prontas) e Bestiário (Espécies, Rastreio), trocando pela aba.
func _abas() -> void:
	m.abrir_time()
	await process_frame
	for passo in [["todas", "TelaColecao", "criaturas"], ["prontas", "TelaEvolucao", "criaturas"], ["todas", "TelaColecao", "criaturas"]]:
		_apertar_aba(passo[0])
		await create_timer(0.2).timeout
		var c: Node = m.camada_modal.get_child(-1)
		_ok(m.camada_modal.get_child_count() == 1 and (passo[1] == "" or String(c.get_script().get_global_name()) == passo[1]), "aba %s" % passo[0])
		_ok(_aba_acesa() == passo[0], "aba acesa: %s" % passo[0])
		await _print("abas_" + String(passo[0]))
	await _fechar()
	m.abrir_bestiario()
	await create_timer(0.2).timeout
	await _print("abas_especies")
	_apertar_aba("rastreio")
	await create_timer(0.2).timeout
	_ok(m.camada_modal.get_child(-1) is TelaRastreio and _aba_acesa() == "rastreio", "Rastreio dentro do Bestiário")
	await _print("abas_rastreio")
	await _fechar()
	m.jogador.nivel = 10
	m.abrir_bestiario()
	await process_frame
	_ok(m.camada_modal.get_child(-1).get_node("AbasCriaturas").get_child(1).disabled, "antes do 30 a aba Rastreio diz o nível")
	await _fechar()


func _aba_acesa() -> String:
	for b in m.camada_modal.get_child(-1).get_node("AbasCriaturas").get_children():
		if b.button_pressed:
			return String(b.get_meta("aba"))
	return ""


func _apertar_aba(id: String) -> void:
	for b in m.camada_modal.get_child(-1).get_node("AbasCriaturas").get_children():
		if String(b.get_meta("aba")) == id:
			b.pressed.emit()


func _tocar(onde: Vector2) -> void:
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = ap
		e.position = onde
		m._toque_em_moeda(e)
	await process_frame


func _fechar() -> void:
	if m.camada_modal.get_child_count() > 0:
		m._fechar_modal(m.camada_modal.get_child(-1))
	await process_frame
	await process_frame


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
