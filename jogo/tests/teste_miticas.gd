extends SceneTree
## Míticas (pedido do dono em 24/12): acima de toda lendária, fora da grama, do ovo e das raids comuns; vêm na Fenda
## Mítica, uma por semana do nível 40 em diante. Mede a luta e a captura.

const APROVADAS := ["forjarca", "invictor", "infinarco", "heptarion", "grimorix", "zenitar", "cumulux", "neveter", "luamar"]
var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_miticas.json"
	Dados.garantir()
	rng.seed = 24
	_forca()
	_onde()
	_fenda()
	_captura()
	_luta()
	if DisplayServer.get_name() != "headless":
		await _telas()
	print("MITICAS OK" if falhas == 0 else "MITICAS: %d falha(s)" % falhas)
	quit(falhas)


func _pm(id: String) -> int:
	return Mistico.criar(id, Progressao.nivel_max_de(id), rng, {"hp": 15, "atk": 15, "def": 15}).pm()


func _forca() -> void:
	var menor := 99999
	var maior_lend := 0
	for id in Dados.especies:
		var r := String(Dados.especies[id].raridade)
		_ok((r == "mitica") == (id in APROVADAS), "só as nove aprovadas são míticas (%s)" % id)
		_ok(r != "suprema", "nenhuma criatura ficou como suprema")
		if r == "mitica":
			menor = mini(menor, _pm(id))
			_ok(Progressao.nivel_max_de(id) == 55, "%s chega ao 55" % id)
			_ok(String(Dados.especies[id].descricao).begins_with("Mítica: "), "texto de %s" % id)
		elif r == "lendaria":
			maior_lend = maxi(maior_lend, _pm(id))
	print("PM máximo: lendária mais forte %d, mítica mais fraca %d" % [maior_lend, menor])
	_ok(menor >= maior_lend + 100, "a mítica mais fraca passa da lendária mais forte")
	_ok(_pm("forjarca") <= 4850, "e o topo fica perto de 4.800")
	# toda tabela por raridade conhece a mítica
	for t in [Captura.dados().chance_base_raid, Captura.dados().defesa, Dados.config_cartas.captura_base, Lar.cfg().pet.raridade, Montarias.cfg().misticos.vel, Montarias.cfg().misticos.ovo]:
		_ok((t as Dictionary).has("mitica"), "tabela sem mítica: %s" % str(t).left(60))


func _onde() -> void:
	for id in Campanha.lendarias_selvagens():
		_ok(not id in APROVADAS, "%s não sai da grama" % id)
	for i in 300:
		_ok(not Campanha.especie_arbusto_secreto(rng, 50) in APROVADAS, "nem do arbusto secreto")
		_ok(not Raids.escolher_chefe(4 + i % 2, "fogo", rng) in APROVADAS, "nem das raids comuns")
	var area: Array = APROVADAS + ["brasalim"]
	for i in 400:
		_ok(not Campanha.sortear_encontro(area, 60, 0, rng) in APROVADAS, "nem de uma zona que ainda tenha o nome dela")
	for r in ["comum", "incomum", "rara", "epica", "lendaria"]:
		for id in Ovos.especies_possiveis(r):
			_ok(not id in APROVADAS, "nem do ovo")


func _fenda() -> void:
	var fogo := Mapa.carregar("reino_fogo")
	var agua := Mapa.carregar("reino_agua")
	var j := Jogador.novo("T", "fogo", rng)
	var t := Raids.agora()
	j.nivel = 39
	Raids.atualizar_fendas(j, fogo, rng, t)
	_ok(Raids.mitica_de(j).is_empty(), "no 39 ainda não")
	j.nivel = 40
	Raids.atualizar_fendas(j, fogo, rng, t + 1)
	var m := Raids.mitica_de(j)
	_ok(m.get("mapa", "") == "reino_fogo" and Raids.aberta(m.f, t + 1), "no 40 ela já nasce aberta")
	_ok(is_equal_approx(float(Raids.regra(m.f).mult_hp), float(Raids.dados().mitica.regra.mult_hp)) and float(Raids.regra(m.f).mult_hp) > float(Raids.estrela(5).mult_hp) and int(Raids.regra(m.f).fases) == 2, "regra própria sobre a de 5 estrelas")
	_ok(Raids.fendas_de(j, fogo.id, t + 1).size() == 2, "a raid comum continua vindo ao lado dela")
	_ok(String(m.f.torre) != String(Raids.fendas_de(j, fogo.id, t + 1).filter(func(x): return not Raids.fica(x))[0].torre), "em outra torre")
	Raids.atualizar_fendas(j, agua, rng, t + 2)
	_ok(Raids.mitica_de(j).mapa == "reino_agua" and Raids.mitica_de(j).f.chefe == m.f.chefe, "segue o mago com o mesmo mítico")
	# a fenda fica a semana toda: a torre embaixo dela continua na disputa
	var id := String(Raids.mitica_de(j).f.torre)
	Ginasios.escolher_ordem(j, "fogo")
	Ginasios.cfg().npc.chance_ataque = 0.0  # a guardiã não cai no meio da conta
	Ginasios.cfg().npc.chance_aliado = 0.0
	var tr := Ginasios.torre(j, id)
	tr.guardas = []
	tr.ordem = ""
	var guarda := Mistico.criar("brasoberano", 35, rng)
	j.estabulo.append(guarda)
	_ok(Ginasios.colocar(j, id, guarda, Ginasios.agora() - 6 * 3600) == "", "guardiã na torre")
	_ok(Andarilhos.pode_atacar(j, id, {"ordem": "agua"}), "mago rival ataca a torre com a Fenda Mítica em cima")
	tr.guardas = []
	# rodízio: sem Ozne vencido o Heptarion não vem; depois vem 1 em 8
	var vistos := {}
	for s in 16:
		vistos[Raids.mitico_da_semana(j, t + s * 7 * 86400)] = 1
	_ok(vistos.size() == 7 and not vistos.has("heptarion"), "antes de Ozne, sete no rodízio (%s)" % str(vistos.keys()))
	j.mundo["ozne_vencido"] = true
	vistos.clear()
	for s in 8:
		vistos[Raids.mitico_da_semana(j, t + s * 7 * 86400)] = 1
	_ok(vistos.size() == 8, "depois de Ozne, os oito em oito semanas")
	j.mundo.erase("ozne_vencido")
	# save e volta
	j.salvar()
	_ok(not Raids.mitica_de(Jogador.carregar()).is_empty(), "a fenda fica no save")
	# vitória fecha a semana
	var f: Dictionary = Raids.mitica_de(j).f
	var time: Array[Mistico] = [Mistico.criar("brasoberano", 40, rng)]
	var b := BatalhaRaid.new(time, Raids.criar_chefe(f, 40, 1, rng), Modos.modo("raid"), Raids.info(f), 1)
	b.comecar()
	b.estado = Batalha.Estado.VITORIA
	Raids.aplicar_resultado(j, f, b, [], rng)
	_ok(not Raids.mitica_disponivel(j) and Raids.mitica_disponivel(j, t + 8 * 86400), "uma vitória por semana")
	_ok(String(f.chefe) in j.raid.lendarias_vencidas, "acende no mural")
	Raids.atualizar_fendas(j, agua, rng, t + 3)
	_ok(Raids.mitica_de(j).is_empty(), "a fenda some")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))


func _captura() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	_ok(Raids.mult_mitica(j) == 1.0, "sem fuga, chance normal")
	for k in 9:
		Raids.contar_mitica(j, false)
	_ok(is_equal_approx(Raids.mult_mitica(j), 3.0), "a ajuda cresce até 3×")
	Raids.contar_mitica(j, true)
	_ok(Raids.mult_mitica(j) == 1.0, "pegou: começa de novo")
	for fugas in [0, 1, 2, 4]:
		var pegou := {"forjarca": 0, "solionte": 0}
		for id in pegou:
			for i in 1500:
				var s := Captura.new(Mistico.criar(id, 45, rng), 8, 1.0, i, true)
				if id == "forjarca":
					s.mult_fuga = 1.0 + fugas * 0.5
				while not s.acabou():
					s.arremessar(rng.randf() < 0.85, 0.5, true, "jabuticaba_runica")
				pegou[id] += 1 if s.resultado == "capturado" else 0
		print("Captura em 8 arremessos, %d fuga(s) antes: mítica %d%%, lendária de raid %d%%" % [fugas, pegou.forjarca / 15, pegou.solionte / 15])


func _time(nivel: int, r: RandomNumberGenerator) -> Array[Mistico]:
	var ops := Raids.candidatos_chefe("final")
	var t: Array[Mistico] = []
	for i in 6:
		var m := Mistico.criar(String(ops[r.randi_range(0, ops.size() - 1)]), nivel, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _luta() -> void:
	var res := {}
	for c in [["mítica sozinho nv 40", true, 40, 0], ["mítica + 3 Adeptos nv 45", true, 45, 3], ["mítica + 3 Adeptos nv 50", true, 50, 3], ["5★ + 3 Adeptos nv 50", false, 50, 3]]:
		var v := 0
		var n := 180 if c[2] == 50 else 60  # as duas que são comparadas: com 60 a sorte decidia
		for i in n:
			var r := RandomNumberGenerator.new()
			r.seed = 900 + i
			var f := {"estrelas": 5, "chefe": Raids.dados().mitica.rodizio[i % 8] if c[1] else Raids.escolher_chefe(5, "", r), "mitica": c[1]}
			var b := BatalhaRaid.new(_time(c[2], r), Raids.criar_chefe(f, c[2], 6 + c[3], r), Modos.modo("raid"), Raids.info(f), i, Dados.config_cartas.deck_inicial_teste)
			for k in c[3]:
				var a := Aprendizes.novo(["iris", "nara", "otto"][k])
				a.posto = 2
				var j := Jogador.new()
				j.nivel = c[2]
				var cop: Array = _time(c[2], r).slice(0, 3).map(func(m): return Aprendizes.mistico_de_batalha(j, a, m))
				b.adicionar_reforco(cop[0], Aprendizes.info_batalha(a), cop.slice(1))
			b.comecar()
			b.jogar_ate_o_fim(func():
				var x := r.randf()
				return "perfeito" if x < 0.3 else ("parcial" if x < 0.6 else "falhou"))
			v += 1 if b.estado == Batalha.Estado.VITORIA else 0
		res[c[0]] = v * 100.0 / n
		print("Raid %s: vitória %d%%" % [c[0], roundi(v * 100.0 / n)])
	_ok(res["mítica + 3 Adeptos nv 50"] > 20.0 and res["mítica + 3 Adeptos nv 50"] < res["5★ + 3 Adeptos nv 50"], "mais difícil que a de 5 estrelas, mas dá")


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _telas() -> void:
	Festas.desligada = true
	Ginasios.cfg().npc.chance_ataque = 0.0
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 42
	j.estabulo.clear()
	for m in _time(42, rng):
		j.estabulo.append(m)
	j.inventario.adicionar("pergaminho_fenda", 5)
	j.mundo.mapa = "reino_fogo"
	Ginasios.escolher_ordem(j, "fogo")
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.4).timeout
	m.revelado.fill(1)
	m.nevoa_cv.modulate.a = 0.0
	if m.faixa_zona:
		m.faixa_zona.modulate.a = 0.0
	var mi := Raids.mitica_de(j)
	_ok(not mi.is_empty() and mi.mapa == "reino_fogo", "entrar no reino abre a Fenda Mítica")
	await create_timer(1.6).timeout
	while m.bloqueado and m.camada_modal.get_child_count() > 0:  # o Presente do Dia abre sozinho
		m._fechar_modal(m.camada_modal.get_child(-1))
		await process_frame
	var c := Ginasios.celula(String(mi.f.torre))
	m.pos = c + Vector2i(0, 2)
	m.pos_vis = Vector2(m.pos)
	await _foto("mitica_mapa")
	m.ginasios_ui.abrir(String(mi.f.torre))
	await _foto("mitica_torre")
	m._fechar_modal(m.ginasios_ui.tela)
	await process_frame
	var ent := TelaEntradaRaid.new()
	ent.jogador = j
	ent.fenda = mi.f
	ent.size = Vector2(1280, 720)
	root.add_child(ent)
	await _foto("mitica_entrada")
	ent.queue_free()
	var b := TelaBestiario.new()
	b.jogador = j
	b.size = Vector2(1280, 720)
	root.add_child(b)
	await process_frame
	b.mudar_filtro("mitica")
	b.mostrar("infinarco")
	await _foto("mitica_bestiario")
	b.queue_free()
	m.queue_free()
	await process_frame
