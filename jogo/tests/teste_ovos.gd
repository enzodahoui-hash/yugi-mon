extends SceneTree
## Ovos e Incubadoras Rúnicas: o totem às vezes dá ovo (10% vermelhos, 5% amarelos), só choca quem está
## numa incubadora, as 2 fixas se enchem sozinhas, as compradas gastam e cortam 20/40/60% dos passos, a
## Vigília não conta, o chocado vai para o estábulo com IV bom e fragmentos, e saves antigos carregam.
## Com vídeo, salva prints: ovos, ovos_vazio, ovo_choca, ovo_nasce e recompensa_doce.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_ovos.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 777
	_regras()
	_totem()
	_chocar()
	_incubadoras()
	_sorte()
	await _vigilia()
	_save()
	_doce()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("OVOS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras() -> void:
	var d := []
	for r in Ovos.ORDEM:
		var inf := Ovos.info(r)
		_checar(not inf.is_empty(), "raridade %s configurada" % r)
		d.append(float(inf.distancia))
		for id in Ovos.especies_possiveis(r):
			_checar(String(Dados.especies[id].raridade) == r, "%s é %s" % [id, r])
	for i in range(1, d.size()):
		_checar(d[i] > d[i - 1], "ovo mais raro demora mais")
	var cont := {}
	for i in 4000:
		var r := Ovos.sortear_raridade(rng)
		cont[r] = int(cont.get(r, 0)) + 1
	_checar(absf(cont.get("epica", 0) / 40.0 - 10.0) < 1.6, "10%% dos ovos são vermelhos (%.1f%%)" % (cont.get("epica", 0) / 40.0))
	_checar(absf(cont.get("lendaria", 0) / 40.0 - 5.0) < 1.2, "5%% são amarelos (%.1f%%)" % (cont.get("lendaria", 0) / 40.0))
	_checar(not cont.has("cintilante"), "o cintilante só vem de prêmio")
	for r in Ovos.ORDEM:
		var soma := 0.0
		for q in Ovos.chances(r):
			soma += float(Ovos.chances(r)[q])
			_checar(not Ovos.especies_possiveis(q).is_empty(), "ovo %s: há criatura %s" % [r, q])
		_checar(is_equal_approx(soma, 1.0), "chances do ovo %s somam 100%%" % r)
		_checar(ResourceLoader.exists("res://arte/itens/ovo_%s.png" % r), "arte do ovo " + r)


func _totem() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	var ganhou := 0
	var agora := 1_800_000_000.0
	for i in 60:
		var r := Colecao.girar_totem(j, "reino_inicial:%d,10" % i, rng, agora)
		_checar(r.ok, "giro %d funciona" % i)
		if String(r.get("ovo", "")) != "":
			ganhou += 1
		for id in r.itens:
			j.inventario.remover(id, int(r.itens[id]))  # mochila não enche no teste
	_checar(ganhou >= 5, "totem dá ovo de vez em quando (%d em 60)" % ganhou)
	_checar(Ovos.lista(j).size() <= int(Ovos.cfg().max_ovos), "chocadeira respeita o limite")
	while not Ovos.cheio(j):
		Ovos.adicionar(j, "comum")
	_checar(Ovos.adicionar(j, "comum") == "", "chocadeira cheia não aceita ovo")


func _chocar() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 20
	Ovos.adicionar(j, "comum")
	Ovos.adicionar(j, "epica")
	Ovos.adicionar(j, "rara")
	var est0 := j.estabulo.size()
	var dc := float(Ovos.info("comum").distancia)
	var chocou: Array = []
	for i in int(dc) - 1:
		chocou.append_array(Ovos.andar(j, 1.0, rng))
	_checar(chocou.is_empty(), "não choca antes da distância")
	chocou.append_array(Ovos.andar(j, 1.0, rng))
	_checar(chocou.size() == 1 and String(chocou[0].raridade) == "comum", "ovo comum choca na distância certa")
	_checar(Ovos.lista(j).size() == 2, "o épico continua e o raro também")
	_checar(is_equal_approx(float(Ovos.lista(j)[1].falta), float(Ovos.info("rara").distancia)) and Ovos.em(Ovos.lista(j)[1]) == "fixa", "o raro esperou guardado e entrou quando abriu lugar")
	_checar(j.estabulo.size() == est0 + 1, "chocado entra no estábulo")
	var m: Mistico = chocou[0].mistico
	var lo := int(Ovos.cfg().iv_min)
	_checar(int(m.iv.hp) >= lo and int(m.iv.atk) >= lo and int(m.iv.def) >= lo, "chocado tem IV bom")
	var fk := Progressao.chave_fragmento(m.especie_id)
	_checar(j.inventario.quantidade(fk) >= int(Ovos.info("comum").fragmentos), "chocado dá bastante fragmento (%d)" % j.inventario.quantidade(fk))
	var falta := float(Ovos.lista(j)[0].falta)
	_checar(is_equal_approx(falta, float(Ovos.info("epica").distancia) - dc), "o épico andou junto")
	chocou = Ovos.andar(j, falta, rng)
	var ep: Array = chocou.filter(func(c): return String(c.raridade) == "epica")
	_checar(ep.size() == 1 and String(ep[0].mistico.raridade) in ["epica", "lendaria"], "ovo épico dá criatura épica ou lendária")
	_checar(int(j.diario.get("ovos_chocados", 0)) == 1 + chocou.size(), "contador de chocados")


func _incubadoras() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	for r in ["comum", "incomum", "lendaria", "rara"]:
		Ovos.adicionar(j, r)
	var l := Ovos.lista(j)
	_checar(Ovos.chocando(j).size() == 2 and Ovos.guardados(j).size() == 2 and Ovos.fixas_livres(j) == 0, "2 fixas cheias, o resto guardado")
	var lend: Dictionary = l[2]
	_checar(Ovos.por(j, lend, "amarela") != "", "sem incubadora não dá")
	# comprar com Aço
	j.inventario.aco_negro = 100
	_checar(Ovos.comprar(j, "amarela") != "" and j.inventario.aco_negro == 100, "sem Aço não compra")
	j.inventario.aco_negro = 40000
	var gasto := 0
	for t in Ovos.INCUBADORAS:
		_checar(Ovos.comprar(j, t) == "" and j.inventario.quantidade(Ovos.item(t)) == 1, "compra a " + t)
		_checar(Dados.itens.has(Ovos.item(t)), "%s é item da mochila" % t)
		gasto += int(Ovos.incubadora(t).preco)
		for s in ["", "_tras", "_frente"]:
			_checar(ResourceLoader.exists("res://arte/itens/incubadora_%s%s.png" % [t, s]), "arte da incubadora " + t)
	_checar(j.inventario.aco_negro == 40000 - gasto, "gastou %d" % gasto)
	# cortes: 0, 20, 40 e 60%
	var d := float(lend.falta)
	for par in [["fixa", 1.0], ["normal", 1.0], ["azul", 0.8], ["vermelha", 0.6], ["amarela", 0.4]]:
		_checar(Ovos.passos(j, lend, par[0]) == roundi(d * float(par[1])), "%s: %d passos" % [par[0], Ovos.passos(j, lend, par[0])])
	_checar(Ovos.por(j, lend, "amarela") == "" and j.inventario.quantidade("incubadora_amarela") == 0, "usar gasta a incubadora")
	_checar(Ovos.por(j, lend, "azul") != "" and j.inventario.quantidade("incubadora_azul") == 1, "não troca uma comprada por outra")
	Ovos.andar(j, 100.0, rng)
	_checar(is_equal_approx(float(lend.falta), d - 250.0) and Ovos.passos(j, lend) == roundi(d * 0.4) - 100, "100 passos valem 250 na amarela")
	# do fixo para a comprada: mantém o que andou e abre lugar
	var com: Dictionary = l[0]
	var rara: Dictionary = l[3]
	_checar(Ovos.em(com) == "fixa" and is_equal_approx(float(com.falta), 100.0) and is_equal_approx(float(rara.falta), float(rara.total)), "o guardado não andou")
	_checar(Ovos.por(j, com, "azul") == "" and Ovos.em(rara) == "fixa" and is_equal_approx(float(com.falta), 100.0), "muda para a azul e o próximo entra na fixa")
	# trocar: sai quem andou menos
	Ovos.adicionar(j, "epica")
	var ep: Dictionary = l[4]
	Ovos.andar(j, 10.0, rng)
	_checar(is_same(Ovos.fixo_a_trocar(j), rara), "o raro andou menos")
	_checar(Ovos.por(j, ep, "fixa") == "" and Ovos.em(rara) == "" and Ovos.em(ep) == "fixa", "troca pela fixa")
	_checar(is_equal_approx(float(rara.total) - float(rara.falta), 10.0), "quem sai guarda o que já andou")
	# vai e volta no save com a incubadora
	var v := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Ovos.lista(v).map(func(o): return Ovos.em(o)) == l.map(func(o): return Ovos.em(o)), "o save guarda as incubadoras")
	# save antigo: ovos sem incubadora
	for o in Ovos.lista(v):
		o.erase("inc")
	Ovos.andar(v, 1.0, rng)
	_checar(Ovos.chocando(v).size() == 2, "save antigo: os 2 primeiros entram nas fixas")


## O que sai: vermelho quase sempre épica, amarelo com 35% de lendária.
func _sorte() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 30
	for par in [["epica", 5.0, 3.0], ["lendaria", 35.0, 6.0]]:
		var n := 0
		for i in 600:
			var c := Ovos.chocar(j, par[0], rng)
			if c.mistico.raridade == "lendaria":
				n += 1
			_checar(int(c.mistico.iv.hp) >= int(Ovos.info(par[0]).iv_min), "IV mínimo do " + String(par[0]))
			j.estabulo.clear()
		_checar(absf(n / 6.0 - float(par[1])) < float(par[2]), "ovo %s: %.1f%% de lendária" % [par[0], n / 6.0])
	_checar(int(j.diario.ovos_lendarios) == 600, "conta os Ovos Lendários (conquista Casca de Ouro)")


## No mundo: andar choca, andar na Vigília não.
func _vigilia() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.mundo.tutorial_visto = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 5:
		await process_frame
	Ovos.adicionar(j, "comum")
	Ovos.adicionar(j, "lendaria")
	var o: Dictionary = Ovos.lista(j)[0]
	cena.vigilia = Vigilia.comecar("grama", 0.0)
	var antes := float(o.falta)
	cena._tentar_passo(cena.pos)
	_checar(is_equal_approx(float(o.falta), antes), "na Vigília os passos não contam")
	cena.vigilia = null
	cena._tentar_passo(cena.pos)
	_checar(is_equal_approx(float(o.falta), antes - 1.0), "jogando, cada passo conta")
	# o lendário choca com a cena, que trava o mundo até continuar
	Ovos.lista(j)[1].falta = 0.5
	cena._tentar_passo(cena.pos)
	_checar(cena._ovos_prontos.size() == 1, "o lendário chocou")
	cena.bloqueado = false
	cena._mostrar_ovo_pronto()
	_checar(is_instance_valid(cena.cena_ovo) and cena.bloqueado, "a cena do ovo abre")
	cena.cena_ovo.acelerar()
	_checar(cena.cena_ovo.pronto, "clique adianta")
	cena.cena_ovo.terminou.emit()
	_checar(not cena.bloqueado, "e devolve o mundo")
	cena.queue_free()
	await process_frame


func _save() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	Ovos.adicionar(j, "rara")
	Ovos.andar(j, 10.0, rng)
	j.salvar()
	var c := Jogador.carregar()
	_checar(c != null and Ovos.lista(c).size() == 1 and is_equal_approx(float(Ovos.lista(c)[0].falta), float(Ovos.info("rara").distancia) - 10.0), "ovos ficam no save")
	c.mundo.erase("ovos")
	_checar(Ovos.lista(c).is_empty(), "save antigo sem ovos fica com a lista vazia")


## Doce Universal: 15% por batalha; vale fragmentos, mas não evolui ninguém sozinho (pedido do dono em 22/12).
func _doce() -> void:
	_checar(is_equal_approx(float(Dados.progressao.get("doce_universal_chance", 0)), 0.15), "chance do doce é 15%")
	_checar(Dados.itens.has("doce_universal"), "Doce Universal cadastrado")
	var j := Jogador.novo("T", "fogo", rng)
	var m := Mistico.criar("brasalim", 30, rng)
	j.adicionar_mistico(m, "Teste")
	j.inventario.remover(Progressao.chave_fragmento("brasalim"), j.inventario.quantidade(Progressao.chave_fragmento("brasalim")))
	_checar(not Progressao.checar_evolucao(m, j.inventario).pode, "sem fragmentos nem doce não evolui")
	var pede := int(Dados.especies["brasalim"].evolucao.fragmentos)
	var por := Progressao.fragmentos_por_doce()
	j.inventario.adicionar("doce_universal", 30)
	_checar(not Progressao.evoluir(m, j.inventario) and m.especie_id == "brasalim" and j.inventario.quantidade("doce_universal") == 30, "com doces e sem fragmentos NÃO evolui, e nenhum doce é gasto")
	_checar(Progressao.fragmentos_faltando(m, j.inventario) == pede, "diz quantos fragmentos faltam")
	_checar(Progressao.trocar_doces(j.inventario, "brasalim", 1) == por and j.inventario.quantidade("frag_brasalim") == por and j.inventario.quantidade("doce_universal") == 29, "1 doce vira %d fragmentos" % por)
	_checar(not Progressao.checar_evolucao(m, j.inventario).pode, "alguns fragmentos ainda não bastam")
	Progressao.trocar_doces(j.inventario, "brasarion", ceili((pede - por) / float(por)))
	_checar(Progressao.evoluir(m, j.inventario) and j.inventario.quantidade("frag_brasalim") < pede, "com todos os fragmentos evolui e gasta os fragmentos")
	var baixo := Mistico.criar("brasalim", 2, rng)
	j.inventario.adicionar("frag_brasalim", 200)
	_checar(not Progressao.checar_evolucao(baixo, j.inventario).pode, "fragmentos não pulam o nível")
	_checar(Progressao.trocar_doces(j.inventario, "brasalim", 999) == (30 - 1 - ceili((pede - por) / float(por))) * por and j.inventario.quantidade("doce_universal") == 0, "não troca mais doces do que tem")
	j.inventario.adicionar("doce_universal", 1)
	j.inventario.adicionar(Progressao.chave_fragmento("ramagal"), 100)
	var r2 := Mistico.criar("ramagal", 30, rng)
	_checar(Progressao.evoluir(r2, j.inventario) and j.inventario.quantidade("doce_universal") == 1, "com fragmentos, guarda o doce")


func _prints() -> void:
	# aviso de recompensa em destaque no mundo
	var jm := Jogador.novo("Aprendiz", "fogo", rng)
	jm.mundo.tutorial_visto = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = jm
	cena.entrada_real = false
	root.add_child(cena)
	for i in 120:
		await process_frame
	cena._recompensa("doce_universal", "Doce Universal!", "Vale 5 fragmentos da espécie que você escolher.", Color("#c58cff"))
	await create_timer(0.9).timeout
	_checar(cena.ultima_recompensa == "Doce Universal!", "aviso de recompensa aparece")
	root.get_texture().get_image().save_png("res://prints/recompensa_doce.png")
	await create_timer(2.0).timeout
	cena.queue_free()
	await process_frame
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	j.nivel = 24
	j.inventario.aco_negro = 33450
	for r in ["comum", "epica", "lendaria", "incomum", "rara", "cintilante", "lendaria"]:
		Ovos.adicionar(j, r)
	var l := Ovos.lista(j)
	l[0].falta = 40.0
	l[1].falta = 1310.0
	j.inventario.adicionar("incubadora_amarela", 2)
	j.inventario.adicionar("incubadora_azul", 1)
	Ovos.por(j, l[2], "amarela")
	l[2].falta = 3900.0
	j.diario["ovos_chocados"] = 4
	for id in ["jaguaraz", "harpionte"]:
		j.diario.especies_capturadas[id] = 1
	var t := TelaOvos.new()
	t.jogador = j
	root.add_child(t)
	await create_timer(0.5).timeout
	_checar(String(t.escolhido.r) == "lendaria", "abre no ovo guardado mais raro")
	root.get_texture().get_image().save_png("res://prints/ovos.png")
	# clicar no ovo abre a aba com todas as criaturas que podem sair
	var ms := Time.get_ticks_msec()
	t._escolher(l[6])
	await process_frame
	await process_frame
	print("  aba aberta em %d ms" % (Time.get_ticks_msec() - ms))
	_checar(is_instance_valid(t.aba), "clicar no ovo abre a aba das criaturas")
	var quantas: int = t.aba.find_children("*", "GridContainer", true, false).reduce(func(a, g): return a + g.get_child_count(), 0)
	_checar(quantas == Ovos.especies_possiveis("epica").size() + Ovos.especies_possiveis("lendaria").size(), "a aba mostra todas (%d)" % quantas)
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/ovos_criaturas.png")
	_checar(t.fechar_aba() and not t.fechar_aba(), "Esc fecha a aba antes da tela")
	t._escolher(l[0])
	await process_frame
	await process_frame
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/ovos_criaturas_comum.png")
	t.fechar_aba()
	t.escolhido = l[6]
	t.atualizar()
	t.botoes.usar_amarela.pressed.emit()
	await process_frame
	_checar(Ovos.em(l[6]) == "amarela" and j.inventario.quantidade("incubadora_amarela") == 0, "Usar põe o ovo na amarela")
	t.botoes.comprar_vermelha.pressed.emit()
	await process_frame
	_checar(j.inventario.quantidade("incubadora_vermelha") == 1 and j.inventario.aco_negro == 25450, "Comprar gasta o Aço")
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/ovos_depois.png")
	t.queue_free()
	var vz := TelaOvos.new()
	vz.jogador = Jogador.novo("Aprendiz", "fogo", rng)
	root.add_child(vz)
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/ovos_vazio.png")
	vz.queue_free()
	var a := AberturaOvo.new()
	var m := Mistico.criar("jaguaraz", 24, rng, {"hp": 15, "atk": 14, "def": 13})
	a.resultado = {"raridade": "lendaria", "mistico": m, "fragmentos": 153, "nova": true}
	root.add_child(a)
	await create_timer(3.3).timeout
	root.get_texture().get_image().save_png("res://prints/ovo_choca.png")
	await create_timer(1.9).timeout
	_checar(a.pronto, "a cena chega ao fim sozinha")
	root.get_texture().get_image().save_png("res://prints/ovo_nasce.png")
	a.queue_free()
