extends SceneTree
## Fase H4: golpes em dupla (18 de espécie + Sopro Duplo, Montaria de Guerra e Enxame Duplo) e as
## combinações de classe passivas (Laço de Família, Mestre e Aprendiz, Combo de Arena) na batalha
## estratégica. Com vídeo, salva o botão de dupla e a animação.

var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


var rng := RandomNumberGenerator.new()


func _m(id: String, nv := 30, sexo := "macho") -> Mistico:
	var m := Mistico.criar(id, nv, rng)
	m.sexo = sexo
	return m


## Batalha 3x3 sem cartas; o time do jogador é `t`, os inimigos são resistentes (nv 40).
func _batalha(t: Array[Mistico], e: Array[Mistico] = []) -> BatalhaEstrategica:
	if e.is_empty():
		e = [_m("granitor", 40), _m("basaltor", 40), _m("ventrilho", 40)]
	var b := BatalhaEstrategica.new(t, e, {"cartas": false, "max_rodadas": 15}, 7)
	return b


func _tem(b: BatalhaEstrategica, m: Mistico, gid: String) -> bool:
	return b.duplas_de(m).any(func(d): return d.golpe == gid)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_duplas.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 404
	_dados()
	_duplas()
	_passivas()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("DUPLAS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _dados() -> void:
	_checar(Dados.duplas.size() == 21, "18 duplas de espécie + 3 de classe (%d)" % Dados.duplas.size())
	for d in Dados.duplas:
		_checar(Dados.golpes.has(d.golpe) and Dados.golpes[d.golpe].get("dupla", false), "golpe %s cadastrado" % d.golpe)
		_checar(not Dados.itens.has("pergaminho_" + String(d.golpe)), "%s não vira Pergaminho" % d.golpe)
	for id in Dados.aprende:
		for par in Dados.aprende[id]:
			_checar(not String(par[1]).begins_with("dupla_"), "%s não aprende golpe em dupla" % id)
	_checar(Dados.linha_de("brasoberano") == ["brasalim", "brasarion", "brasoberano"] or Dados.linha_de("brasoberano").size() == 3, "linha de 3 formas")
	_checar(Dados.estagio(Dados.linha_de("brasoberano")[0]) == 0 and Dados.estagio("brasoberano") == 2, "estágio na linha")


func _duplas() -> void:
	# qualquer forma da linha serve
	var t: Array[Mistico] = [_m("brasalim", 10), _m("tatuzim", 10), _m("gelino", 10)]
	var b := _batalha(t)
	_checar(_tem(b, t[0], "dupla_fornalha_rolante") and _tem(b, t[1], "dupla_fornalha_rolante"), "Fornalha Rolante com as primeiras formas")
	_checar(not _tem(b, t[2], "dupla_fornalha_rolante"), "quem não é da dupla não tem o botão")
	# custo, ação dos dois, área e força pelas formas
	var tf: Array[Mistico] = [_m("brasoberano", 35), _m("fornatatu", 35), _m("gelino", 30)]
	var bf := _batalha(tf)
	bf.comecar()
	bf.medidor[false] = 40
	bf.atual = tf[0]
	bf.estado = Batalha.Estado.AGUARDANDO_JOGADOR
	_checar(not bf.jogador_dupla("dupla_fornalha_rolante", tf[1]), "sem medidor não faz dupla")
	bf.medidor[false] = 70
	bf.ordem = [tf[1], tf[2]] as Array[Mistico]
	var hp_antes: Array = bf.inimigos.map(func(x): return x.hp)
	bf.mana = 0
	var ok := bf.jogador_dupla("dupla_fornalha_rolante", tf[1])
	_checar(ok, "dupla feita")
	_checar(bf.duplas_feitas == 1, "contador de duplas")
	var feridos := 0
	var queimando := 0
	for i in bf.inimigos.size():
		if bf.inimigos[i].hp < int(hp_antes[i]):
			feridos += 1
		if bf.inimigos[i].buffs.has("queimadura"):
			queimando += 1
	_checar(feridos == 3 and queimando >= 1, "Fornalha Rolante atinge e queima todos (%d feridos, %d queimando)" % [feridos, queimando])
	_checar(not tf[1] in bf.ordem, "o parceiro gasta a ação da rodada")
	# força pelas formas: 2ª e 3ª formas somam +10% cada
	var bx := _batalha([_m("brasoberano", 35), _m("fornatatu", 35), _m("gelino", 30)] as Array[Mistico])
	var g: Dictionary = Dados.golpes.dupla_fornalha_rolante
	var base := float(bx._calcular(bx.time[0], bx.inimigos[0], g, false).dano)
	bx._mult_dupla = 1.0 + 0.1 * (Dados.estagio("brasoberano") + Dados.estagio("fornatatu"))
	var forte := float(bx._calcular(bx.time[0], bx.inimigos[0], g, false).dano)
	_checar(absf(forte / base - (1.0 + 0.1 * (Dados.estagio("brasoberano") + Dados.estagio("fornatatu")))) < 0.03, "cada forma acima da 1ª soma +10%% (%.2f)" % (forte / base))
	# parceiro que já agiu descansa na próxima vez
	var bc := _batalha([_m("lebrisco", 20), _m("planarisco", 20), _m("gelino", 20)] as Array[Mistico])
	bc.comecar()
	bc.medidor[false] = 100
	bc.atual = bc.time[0]
	bc.estado = Batalha.Estado.AGUARDANDO_JOGADOR
	bc.ordem = [] as Array[Mistico]
	bc._fazer_dupla(bc.time[0], bc.time[1], "dupla_corrida_do_vento_branco", true)
	_checar(bc._cansado.has(bc.time[1]), "parceiro que já agiu perde a próxima vez")
	_checar(bc.time[0].buffs.has("primeiro") and bc.time[1].buffs.has("primeiro"), "Corrida do Vento Branco: os dois agem primeiro")
	_checar(int(bc.medidor[false]) == 50, "dupla gasta %d do medidor" % BatalhaEstrategica.CUSTO_DUPLA)
	# Iceberg Blindado: escudo no time
	var bi := _batalha([_m("patinguejo", 20), _m("morselido", 20), _m("gelino", 20)] as Array[Mistico])
	bi.comecar()
	bi.medidor[false] = 60
	bi._fazer_dupla(bi.time[0], bi.time[1], "dupla_iceberg_blindado", true)
	_checar(bi.vivos(bi.time).all(func(x): return x.buffs.has("escudo")), "Iceberg Blindado: escudo no time todo (de pé)")
	# classes: dragões, dragão + lutador, insetos, Heptárion + dragão
	var bd := _batalha([_m("capidraco", 30), _m("moreiel", 30), _m("socalim", 30)] as Array[Mistico])
	_checar(_tem(bd, bd.time[0], "dupla_sopro_duplo"), "2 dragões: Sopro Duplo")
	_checar(_tem(bd, bd.time[0], "dupla_montaria_de_guerra"), "dragão + lutador: Montaria de Guerra")
	bd.comecar()
	bd.medidor[false] = 60
	var acertos := [0]
	var quem := []
	bd.golpe_acertou.connect(func(_a, _v, _m2, _h, _x):
		acertos[0] += 1
		quem.append(bd.ultimo_atac))
	bd._fazer_dupla(bd.time[0], bd.time[1], "dupla_sopro_duplo", true)
	_checar(acertos[0] == 2 and quem.has(bd.time[0]) and quem.has(bd.time[1]), "Sopro Duplo: os dois sopram")
	quem.clear()
	bd.medidor[false] = 60
	bd._fazer_dupla(bd.time[0], bd.time[2], "dupla_montaria_de_guerra", true)
	_checar(quem.size() >= 1 and quem[0] == bd.time[2], "Montaria de Guerra: quem golpeia é o lutador")
	var bn := _batalha([_m("mantifolha", 30), _m("libelodo", 30), _m("gelino", 30)] as Array[Mistico])
	_checar(_tem(bn, bn.time[0], "dupla_enxame_duplo"), "2 insetos: Enxame Duplo")
	var bh := _batalha([_m("heptarion", 50), _m("capidraco", 30), _m("gelino", 30)] as Array[Mistico])
	_checar(_tem(bh, bh.time[0], "dupla_revoada_draconica"), "Heptárion + dragão: Revoada Dracônica")
	# IA usa a dupla quando rende mais
	var bia := _batalha([_m("brasoberano", 40), _m("fornatatu", 40), _m("gelino", 30)] as Array[Mistico],
		[_m("gelino", 20), _m("gelino", 20), _m("gelino", 20)] as Array[Mistico])
	bia.medidor[false] = 60
	_checar(not bia._ia_dupla(bia.time[0], 10.0).is_empty(), "IA escolhe a dupla quando vale a pena")
	bia.medidor[false] = 100
	_checar(bia._ia_dupla(bia.time[0], 10.0).is_empty(), "IA guarda o medidor cheio para a Convergência")


func _passivas() -> void:
	# Laço de Família: macho e fêmea da mesma espécie
	var bl := _batalha([_m("gelino", 20, "macho"), _m("gelino", 20, "femea"), _m("brasalim", 20)] as Array[Mistico])
	bl.comecar()
	_checar(bl.time[0].buffs.has("laco") and bl.time[1].buffs.has("laco") and not bl.time[2].buffs.has("laco"), "Laço de Família nos dois")
	_checar(bl.passivas.any(func(t): return String(t).begins_with("Laço de Família")), "Laço de Família anunciado")
	var g: Dictionary = Dados.golpes.bola_neve
	var com := bl._mod_posicao(bl.time[0], bl.inimigos[0], g)
	bl.time[0].hp = bl.time[0].hp_max - 30
	bl._usar_golpe(bl.time[0], bl.inimigos[0], "bola_neve", true)
	_checar(not bl.time[0].buffs.has("laco") and bl.time[0].hp > bl.time[0].hp_max - 30, "Laço: some depois do golpe e cura 10%")
	_checar(absf(com / bl._mod_posicao(bl.time[0], bl.inimigos[0], g) - 1.25) < 0.01, "Laço: +25% no golpe")
	# Mestre e Aprendiz
	var bm := _batalha([_m("brasalim", 20), _m("brasoberano", 35), _m("gelino", 20)] as Array[Mistico])
	bm.comecar()
	_checar(bm._tem_mestre(bm.time[0]) and not bm._tem_mestre(bm.time[1]), "Mestre e Aprendiz: só a forma menor")
	var com_m := bm._mod_posicao(bm.time[0], bm.inimigos[0], Dados.golpes.chama_viva)
	bm.time[1].hp = 0
	_checar(absf(com_m / bm._mod_posicao(bm.time[0], bm.inimigos[0], Dados.golpes.chama_viva) - 1.3) < 0.01, "Mestre e Aprendiz: +30%, some se o mestre cai")
	# Combo de Arena
	var ba := _batalha([_m("socalim", 30), _m("pedrunho", 30), _m("gelino", 30)] as Array[Mistico])
	ba.comecar()
	_checar(ba._passo_embalo(ba.time[0]) == Vector2(0.15, 0.6), "Combo de Arena: +15% até +60%")
	ba.time[1].hp = 0
	_checar(ba._passo_embalo(ba.time[0]) == Vector2(0.1, 0.5), "sem o 2º lutador volta ao normal")


func _prints() -> void:
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	var te: Array[Mistico] = [_m("brasoberano", 35), _m("fornatatu", 35), _m("gelino", 25, "femea")]
	for m in te:
		j.adicionar_mistico(m)
	var ee: Array[Mistico] = [_m("basaltor", 25), _m("gelino", 25), _m("ondaris", 25)]
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = te
	tela.time_inimigo = ee
	tela.modo = {"cartas": false, "max_rodadas": 15}
	tela.nome_adversario = "Treinadora Vela"
	root.add_child(tela)
	for i in 10:
		await process_frame
	tela.comecar_luta()
	var b: BatalhaEstrategica = tela.batalha
	for i in 600:
		if not tela.tocando and b.pode_agir() and b.atual in [te[0], te[1]]:
			break
		if not tela.tocando and b.pode_agir():
			tela.jogar_automatico()
		await process_frame
	b.medidor[false] = 60
	tela._atualizar_painel()
	for i in 10:
		await process_frame
	await _print("dupla_botao")
	var parceiro: Mistico = te[1] if b.atual == te[0] else te[0]
	tela._agir(func(): b.jogador_dupla("dupla_fornalha_rolante", parceiro))
	for i in 600:
		if tela.combo_na_tela:
			break
		await process_frame
	await _print("dupla_animacao")
	tela.queue_free()


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
