extends SceneTree
## Fase H6: raids. Fendas no mapa (até 2 por reino, 1 hora, só a partir do nível 30), Pergaminho de Fenda
## (1 grátis por dia), chefe gigante por estrelas, escudo em fases, golpe especial a cada 3 rodadas com
## desvio por deslize (perfeito −85%, parcial −40%), Foco com 2 perfeitos, 2ª fase nas 5 estrelas,
## limite de 20 rodadas, aprendizes com reserva e recompensas. Simula cenários para o equilíbrio.
## Com vídeo, salva o mapa com a fenda, a entrada, o aviso de desvio e o resultado.

var _premio_print: Array = []
var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_raids.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 6606
	_dados()
	_fendas()
	_pergaminho()
	_desvio()
	_batalha()
	_simular()
	if DisplayServer.get_name() != "headless" and has_method("_prints"):
		await call("_prints")
	print("RAIDS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _dados() -> void:
	for n in range(1, 6):
		var e := Raids.estrela(n)
		_checar(not e.is_empty(), "%d estrelas configuradas" % n)
		_checar(not Raids.candidatos_chefe(String(e.chefe)).is_empty(), "há chefes para %d estrelas" % n)
	_checar(int(Raids.estrela(5).fases) == 2, "5 estrelas tem 2 fases")
	_checar(Dados.itens.has("pergaminho_fenda"), "Pergaminho de Fenda nos itens")
	for id in Raids.candidatos_chefe("lendaria"):
		_checar(Dados.especies[id].raridade == "lendaria" and id != "heptarion", "lendária %s" % id)
	for id in Raids.candidatos_chefe("dragao"):
		_checar(Dados.especies[id].get("classe", "") == "dragao" and not Dados.especies[id].has("evolucao"), "dragão final %s" % id)
	_checar(Modos.modo("raid").get("max_rodadas", 0) == float(Raids.dados().limite_rodadas) and int(Raids.dados().limite_rodadas) == 20, "limite de 20 rodadas")


func _fendas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var mapa := Mapa.carregar("reino_fogo")
	var t := 1_000_000
	j.nivel = 17  # do 18 ao 29 só existe a fenda de treino (teste_treino_raid)
	_checar(not Raids.atualizar_fendas(j, mapa, rng, t) and Raids.fendas_de(j, mapa.id, t).is_empty(), "sem fendas antes do 30")
	j.nivel = 30
	_checar(Raids.atualizar_fendas(j, mapa, rng, t), "abre uma fenda no 30")
	var fs := Raids.fendas_de(j, mapa.id, t)
	_checar(fs.size() == 1, "1 fenda")
	var f: Dictionary = fs[0]
	_checar(Ginasios.celula(String(f.torre)) == Vector2i(int(f.x), int(f.y)), "em cima de uma torre")
	_checar(not Raids.aberta(f, t) and Raids.aberta(f, t + 300), "5 minutos no casulo antes de abrir")
	_checar(Raids.aberta({"x": 1, "y": 1, "expira": t + 9}, t), "fenda de save antigo já nasce aberta")
	_checar(int(f.estrelas) in [1, 2], "no nível 30 só 1 ou 2 estrelas (%d)" % int(f.estrelas))
	_checar(Dados.especies.has(f.chefe), "chefe existe")
	_checar(not Raids.atualizar_fendas(j, mapa, rng, t + 60), "a próxima espera o intervalo")
	Raids.atualizar_fendas(j, mapa, rng, t + 1200)
	_checar(Raids.fendas_de(j, mapa.id, t + 1200).size() == 2, "2 fendas")
	Raids.atualizar_fendas(j, mapa, rng, t + 2400)
	_checar(Raids.fendas_de(j, mapa.id, t + 2400).size() == 2, "nunca mais de 2 por reino")
	var a: Dictionary = Raids.fendas_de(j, mapa.id, t + 2400)[0]
	_checar(not Raids.fenda_em(j, mapa.id, Vector2i(int(a.x), int(a.y)), t + 2400).is_empty(), "acha a fenda na célula")
	_checar(Raids.fendas_de(j, mapa.id, t + 3901).size() == 1, "some depois de 1 hora aberta")
	Raids.remover_fenda(j, mapa.id, a)
	_checar(Raids.fenda_em(j, mapa.id, Vector2i(int(a.x), int(a.y)), t + 2400).is_empty(), "removida ao entrar")
	var casa := Mapa.carregar("reino_inicial")
	_checar(not Raids.atualizar_fendas(j, casa, rng, t), "o Reino de Ozne não tem fendas")
	# estrelas pelo nível
	for i in 200:
		var e := Raids.sortear_estrelas(34, rng)
		_checar(e < 3, "3★ só no 35, 4★ só no 40, 5★ só no 50")
	var viu5 := false
	for i in 400:
		viu5 = viu5 or Raids.sortear_estrelas(50, rng) == 5
	_checar(viu5, "5 estrelas aparecem no 50")
	# save
	j.salvar()
	var c := Jogador.carregar()
	_checar((c.raid.fendas.get(mapa.id, []) as Array).size() == (j.raid.fendas[mapa.id] as Array).size(), "fendas no save")
	var d := j.to_dict()
	d.erase("raid")
	_checar(Jogador.from_dict(d).raid.fendas.is_empty(), "save antigo abre sem fendas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))


func _pergaminho() -> void:
	var j := Jogador.novo("Teste", "agua", rng)
	_checar(Raids.pergaminhos(j, "2026-12-13") == 1, "1 grátis por dia")
	_checar(Raids.gastar_pergaminho(j, "2026-12-13"), "usa o grátis")
	_checar(Raids.pergaminhos(j, "2026-12-13") == 0 and not Raids.gastar_pergaminho(j, "2026-12-13"), "acabou por hoje")
	j.inventario.adicionar("pergaminho_fenda", 2)
	_checar(Raids.pergaminhos(j, "2026-12-13") == 2 and Raids.gastar_pergaminho(j, "2026-12-13"), "usa da mochila")
	_checar(j.inventario.quantidade("pergaminho_fenda") == 1, "gastou 1")
	_checar(Raids.pergaminhos(j, "2026-12-14") == 2, "no dia seguinte ganha outro grátis")


func _desvio() -> void:
	_checar(BatalhaRaid.julgar(0.0, true) == "perfeito" and BatalhaRaid.julgar(0.12, true) == "perfeito", "dentro de 0,25 s: perfeito")
	_checar(BatalhaRaid.julgar(-0.2, true) == "parcial" and BatalhaRaid.julgar(0.37, true) == "parcial", "um pouco cedo ou tarde: desvio")
	_checar(BatalhaRaid.julgar(0.4, true) == "falhou" and BatalhaRaid.julgar(0.0, false) == "falhou", "tarde demais ou direção errada")
	_checar(BatalhaRaid.julgar(0.24, true, true) == "perfeito", "janela maior (0,5 s)")
	_checar(is_equal_approx(BatalhaRaid.reducao("perfeito"), 0.85) and is_equal_approx(BatalhaRaid.reducao("parcial"), 0.4) and BatalhaRaid.reducao("falhou") == 0.0, "reduções")


## Time do jogador: 6 formas finais (raras e épicas), sem lendárias.
func _time(nivel: int, r: RandomNumberGenerator) -> Array[Mistico]:
	var ops := Raids.candidatos_chefe("final")
	var t: Array[Mistico] = []
	for i in 6:
		var m := Mistico.criar(String(ops[r.randi_range(0, ops.size() - 1)]), nivel, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _raid(est: int, nivel: int, n_aprendizes: int, posto: int, r: RandomNumberGenerator, semente: int) -> BatalhaRaid:
	var t := _time(nivel, r)
	var f := {"estrelas": est, "chefe": Raids.escolher_chefe(est, "", r)}
	var chefe := Raids.criar_chefe(f, nivel, 6 + n_aprendizes, r)
	var b := BatalhaRaid.new(t, chefe, Modos.modo("raid"), Raids.info(f), semente, Dados.config_cartas.deck_inicial_teste)
	var ids := ["iris", "nara", "otto"]
	for k in n_aprendizes:
		var a := Aprendizes.novo(ids[k])
		a.posto = posto
		var ms := _time(nivel, r).slice(0, 3)
		var j := Jogador.new()
		j.nivel = nivel
		var copias: Array = ms.map(func(m): return Aprendizes.mistico_de_batalha(j, a, m))
		b.adicionar_reforco(copias[0], Aprendizes.info_batalha(a), copias.slice(1))
	return b


func _batalha() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var b := _raid(4, 45, 3, 2, r, 3)
	_checar(b.time.size() == 9 and b.proprios().size() == 6 and b.reforcos.size() == 3, "6 seus + 1 de cada aprendiz")
	_checar(b.inimigos.size() == 1 and b.casa[b.chefe] == Vector2i(0, 1), "chefe sozinho, na frente")
	var casas := {}
	for m in b.time:
		casas[b.casa[m]] = true
	_checar(casas.size() == 9, "cada um numa casa da grade 3x3")
	b.comecar()
	_checar(b.escudo_chefe > 0, "começa com escudo (100%)")
	_checar(b.ordem_rodada.filter(func(x): return x == b.chefe).size() == 3, "chefe de 4★ age 3 vezes por rodada")
	# o escudo absorve antes da vida
	var hp0 := b.chefe.hp
	var esc0 := b.escudo_chefe
	b._aplicar_golpe(b.time[0], b.chefe, Dados.golpes[b.time[0].golpes[0]], true)
	_checar(b.chefe.hp == hp0 or b.escudo_chefe == 0, "o escudo protege a vida")
	_checar(b.escudo_chefe < esc0 or b.escudo_chefe == 0, "o escudo gasta")
	# golpe especial na 3ª rodada
	var viu := false
	var passos := 0
	while passos < 400 and not b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		passos += 1
		if b.aguardando_desvio():
			viu = true
			_checar(b.rodada % 3 == 0, "especial nas rodadas múltiplas de 3")
			_checar(not b.pode_agir(), "ninguém age enquanto espera o desvio")
			var hp_antes: Array = b.vivos(b.time).map(func(m): return m.hp)
			var vivos_antes := b.vivos(b.time)
			b.resolver_desvio("perfeito")
			var perdeu := 0
			for i in vivos_antes.size():
				perdeu += int(hp_antes[i]) - vivos_antes[i].hp
			_checar(perdeu >= 0, "perfeito ainda pode raspar")
			break
		b.acao_automatica() if b.pode_agir() else null
		if not b.pode_agir() and not b.aguardando_desvio():
			break
	_checar(viu, "o chefe prepara o golpe especial")
	# desvio perfeito: racha o escudo, dá mana e, sem escudo, fere o chefe sem derrubar
	var bp := _raid(4, 45, 0, 0, r, 31)
	bp.comecar()
	bp.mana = 0
	var e0 := bp.escudo_chefe
	bp._premiar_perfeito()
	_checar(bp.mana == 1 and bp.escudo_chefe == e0 - ceili(bp.escudo_max * float(Raids.dados().desvio.perfeito_escudo)), "perfeito racha o escudo e dá 1 de mana")
	bp.escudo_chefe = 0
	var h0 := bp.chefe.hp
	bp._premiar_perfeito()
	_checar(bp.chefe.hp < h0, "sem escudo, o contragolpe fere o chefe")
	bp.escudo_chefe = 0
	bp.chefe.hp = 3
	bp._premiar_perfeito()
	_checar(bp.chefe.hp == 1 and bp.estado != Batalha.Estado.VITORIA, "mas não derruba sozinho")
	# Foco com 2 perfeitos seguidos
	var b2 := _raid(1, 40, 0, 0, r, 4)
	b2.comecar()
	b2.perfeitos_seguidos = 1
	b2._preparar_especial()
	b2.resolver_desvio("perfeito")
	_checar(b2.desvios_perfeitos == 1 and b2.perfeitos_seguidos == 0, "2º perfeito zera a sequência")
	_checar(b2.lider() == null or b2.lider().buffs.has("foco") or b2.estado == Batalha.Estado.VITORIA, "Foco no líder")
	# 2ª fase
	var b5 := _raid(5, 50, 0, 0, r, 5)
	b5.comecar()
	b5.chefe.hp = 0
	_checar(not b5._verificar() and b5.fase == 2 and b5.chefe.hp == b5.chefe.hp_max, "5★: volta para a 2ª fase")
	b5.chefe.hp = 0
	_checar(b5._verificar() and b5.estado == Batalha.Estado.VITORIA, "vence na 2ª fase")
	# limite de rodadas
	var bt := _raid(1, 40, 0, 0, r, 6)
	bt.comecar()
	bt._fim_por_tempo()
	_checar(bt.estado == Batalha.Estado.DERROTA, "acabou o tempo: a raid falha")
	# reserva do aprendiz entra quando o 1º cai
	var br := _raid(1, 40, 1, 0, r, 7)
	br.comecar()
	var primeiro: Mistico = br.reforcos[0]
	var casa_antes: Vector2i = br.casa[primeiro]
	primeiro.hp = 0
	br._trocar_reforcos_caidos()
	_checar(br.reforcos.size() == 2 and br.casa[br.reforcos[1]] == casa_antes, "a reserva entra na mesma casa")
	_checar(br.usado_por["iris"] == br.reforcos[1].uid, "registra quem lutou")
	# Supremo do posto Mago, 1 vez por raid
	var bm := _raid(2, 50, 1, 3, r, 8)
	bm.comecar()
	var refm: Mistico = bm.reforcos[0]
	bm._carta_reforco(refm)
	_checar(bm._supremo_aprendiz.has("iris"), "aprendiz Mago usa o Supremo")
	bm.rodada += 5
	var antes := bm.cartas_reforco
	bm._carta_reforco(refm)
	_checar(bm.cartas_reforco == antes + 1 and bm._supremo_aprendiz.size() == 1, "o Supremo só 1 vez; depois, carta comum")
	# resultado e recompensas
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 40
	var a := Aprendizes.novo("iris")
	j.aprendizes.append(a)
	var bw := _raid(1, 40, 0, 0, r, 9)
	bw.comecar()
	bw.estado = Batalha.Estado.VITORIA
	bw.desvios_perfeitos = 2
	var po := j.inventario.quantidade("po_arcano")
	var txt := Raids.aplicar_resultado(j, {"estrelas": 1, "chefe": bw.chefe.especie_id}, bw, [a], rng)
	_checar(j.inventario.quantidade("po_arcano") > po and int(j.raid.vencidas) == 1 and int(j.raid.perfeitos) == 2, "recompensas e contadores")
	_checar(int(a.raids) == 1 and int(a.batalhas) == 1, "o aprendiz conta a raid")
	_checar(not txt.any(func(x): return String(x).contains("em breve")), "a captura já existe (H7): sem 'em breve'")
	# F4: a 1ª derrota do dia devolve o pergaminho; F5: a mítica cansa 8% por derrota, até 40%
	var bl := _raid(1, 40, 0, 0, r, 10)
	bl.comecar()
	bl.estado = Batalha.Estado.DERROTA
	var pg := j.inventario.quantidade("pergaminho_fenda")
	Raids.aplicar_resultado(j, {"estrelas": 1, "chefe": bl.chefe.especie_id}, bl, [], rng)
	_checar(j.inventario.quantidade("pergaminho_fenda") == pg + 1, "a primeira derrota do dia devolve o pergaminho")
	var fm := {"estrelas": 5, "chefe": "zenitar", "mitica": true}
	var cheio := Raids.criar_chefe(fm, 40, 9, _rng_fixo()).hp_max
	var p0 := RaidChance.chance(fm, bl.proprios(), [])
	for i in 7:
		Raids.aplicar_resultado(j, fm, bl, [], rng)
	_checar(j.inventario.quantidade("pergaminho_fenda") == pg + 1, "as outras não")
	fm["perdas"] = Raids.perdas_mitica(j)
	_checar(int(fm.perdas) == 7 and is_equal_approx(Raids.cansaco(7), 0.4), "o cansaço para em 40%")
	var cansado := Raids.criar_chefe(fm, 40, 9, _rng_fixo()).hp_max
	_checar(absf(cansado / float(cheio) - 0.6) < 0.02, "e tira vida do chefe (%d de %d)" % [cansado, cheio])
	_checar(RaidChance.chance(fm, bl.proprios(), []) > p0, "a chance mostrada sobe junto")
	_checar(Raids.perdas_mitica(j, Raids.agora() + 8 * 86400) == 0, "na outra semana ele volta inteiro")
	# painel do fim: o que aumentou vira ícone, o resto continua em texto
	var antes_p := PremioRaid.retrato(j)
	var txt_p := Raids.aplicar_resultado(j, {"estrelas": 4, "chefe": bw.chefe.especie_id, "elemento": "fogo"}, bw, [], rng)
	var g := PremioRaid.ganhos(antes_p, PremioRaid.retrato(j))
	_checar(g.any(func(x): return x[0] == "aco" and int(x[1]) == 4 * int(Raids.dados().recompensas.aco_por_estrela)), "o painel conta o Aço ganho")
	_checar(g.any(func(x): return String(x[0]).begins_with("frag_")) and g.any(func(x): return x[0] == "po_arcano"), "e os fragmentos e o Pó")
	_checar(not PremioRaid.linhas(txt_p).any(func(x): return String(x).begins_with("Raid vencida!")), "sem repetir em texto")
	_premio_print = [g, ["Capturado: Embersire, PM 2.410!"] + txt_p]


## Cenários de equilíbrio (100 raids cada). desvio: chance de perfeito / parcial.
func _simular() -> void:
	var cenarios := [
		["1★ sozinho, nv 32", 1, 32, 0, 0, 0.3, 0.3],
		["2★ sozinho, nv 35", 2, 35, 0, 0, 0.3, 0.3],
		["3★ sozinho, nv 40", 3, 40, 0, 0, 0.3, 0.3],
		["4★ sozinho, nv 45", 4, 45, 0, 0, 0.3, 0.3],
		["4★ sozinho, nv 45, sem desviar", 4, 45, 0, 0, 0.0, 0.0],
		["4★ sozinho, nv 45, só perfeitos", 4, 45, 0, 0, 1.0, 0.0],
		["4★ + 3 Adeptos, nv 45", 4, 45, 3, 2, 0.3, 0.3],
		["4★ + 3 Adeptos, nv 50", 4, 50, 3, 2, 0.3, 0.3],
		["5★ + 3 Magos, nv 50", 5, 50, 3, 3, 0.3, 0.3],
	]
	var res := {}
	for c in cenarios:
		var v := 0
		var rod := 0
		for i in 100:
			var r := RandomNumberGenerator.new()
			r.seed = 5000 + i
			var b := _raid(c[1], c[2], c[3], c[4], r, i)
			b.comecar()
			var pp: float = c[5]
			var pa: float = c[6]
			b.jogar_ate_o_fim(func():
				var x := r.randf()
				return "perfeito" if x < pp else ("parcial" if x < pp + pa else "falhou"))
			if b.estado == Batalha.Estado.VITORIA:
				v += 1
			rod += b.rodada
		res[c[0]] = v
		print("Raid %s: vitória %d%% · %.1f rodadas" % [c[0], v, rod / 100.0])
	_checar(res["4★ sozinho, nv 45"] > 0, "4★ dá para vencer sozinho")
	_checar(res["4★ + 3 Adeptos, nv 45"] > res["4★ sozinho, nv 45"], "aprendizes ajudam")
	_checar(res["4★ sozinho, nv 45"] >= res["4★ sozinho, nv 45, sem desviar"], "desviar ajuda")
	_checar(res["4★ sozinho, nv 45, só perfeitos"] >= res["4★ sozinho, nv 45, sem desviar"] + 10, "desviar tudo muda a luta")


# ---------------------------------------------------------------- prints

func _prints() -> void:
	Config.caminho = "user://teste_config_raids.cfg"
	Config.recarregar()
	var pr := PremioRaid.new()
	pr.montar(_premio_print[0], _premio_print[1], 4)
	root.add_child(pr)
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("res://prints/raid_premio.png")
	_checar(pr.btn.get_global_rect().end.y < 720, "o painel cabe na tela")
	pr.free()
	# o mapa do reino com a fenda, revelado em volta dela
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 45
	for id in ["brasoberano", "glaciomar", "silvanteon", "monturrak", "ciclonarca", "nevascor", "mangrakor"]:
		j.adicionar_mistico(Mistico.criar(id, 45, rng))
	j.time_ids = [j.estabulo[1].uid, j.estabulo[2].uid, j.estabulo[3].uid]
	j.aprendizes_candidatos = ["iris"]
	Aprendizes.escolher(j, "iris")
	Aprendizes.emprestar(j, "iris", j.estabulo[6].uid, 0)
	Aprendizes.emprestar(j, "iris", j.estabulo[7].uid, 0)
	j.aprendizes[0].posto = 2
	var mapa := Mapa.carregar("reino_fogo")
	var t := Raids.agora()
	Raids.atualizar_fendas(j, mapa, rng, t)
	var f: Dictionary = Raids.fendas_de(j, mapa.id, t)[0]
	f.estrelas = 4
	f.chefe = Raids.escolher_chefe(4, "fogo", rng)
	j.mundo.mapa = "reino_fogo"
	j.mundo.x = int(f.x)
	j.mundo.y = int(f.y) + 2
	j.mundo.tutorial_visto = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true  # sem a Diretora no meio do print
	root.add_child(cena)
	for i in 10:
		await process_frame
	cena.revelado.fill(1)
	cena.direcao = Vector2i.UP
	await _print("raid_fenda_mapa")
	# a entrada (escolha dos 6)
	var ent := TelaEntradaRaid.new()
	ent.jogador = j
	ent.fenda = f
	root.add_child(ent)
	await _print("raid_entrada")
	var uids := ent.escolhidos.duplicate()
	ent.queue_free()
	cena.queue_free()
	# a batalha: formação, aviso de desvio, perfeito e fim
	var time_raid: Array[Mistico] = []
	for uid in uids:
		time_raid.append(j.buscar(uid))
	var a: Dictionary = j.aprendizes[0]
	var ms := Aprendizes.misticos_de_raid(j, a)
	var chefe := Raids.criar_chefe(f, 45, 7, rng)
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = time_raid
	tela.raid_chefe = chefe
	tela.raid_info = Raids.info(f)
	tela.reforcos_raid = [[ms[0], Aprendizes.info_batalha(a), ms.slice(1)]]
	tela.modo = Modos.modo("raid")
	tela.auto_desvio = "perfeito"
	root.add_child(tela)
	await _print("raid_formacao")
	tela.comecar_luta()
	var b: BatalhaRaid = tela.batalha
	var desvio_ok := false
	for i in 3000:
		if tela.desvio_na_tela and not desvio_ok:
			desvio_ok = true
			for k in 20:  # o anel no meio do caminho
				await process_frame
			await _print("raid_desvio")
		if not tela.tocando and b.pode_agir():
			if desvio_ok and b.rodada >= 4:
				break
			tela.jogar_automatico()
		await process_frame
	_checar(desvio_ok, "a tela mostra o aviso de desvio")
	await _print("raid_batalha")
	for i in 600:
		if not tela.tocando:
			break
		await process_frame
	b.chefe.hp = 0
	b._verificar()
	tela._mostrar_fim()
	for i in 30:
		await process_frame
	await _print("raid_fim")
	tela.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _rng_fixo() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	return r
