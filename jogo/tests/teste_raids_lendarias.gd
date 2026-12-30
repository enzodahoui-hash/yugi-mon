extends SceneTree
## Raids Lendárias (30/12): uma por reino, rodízio, uma vitória por semana, cansaço, a sala dos magos, a luta cheia e o melhor time.

var falhas := 0


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _init() -> void:
	Jogador.caminho_save = "user://teste_raids_lendarias.json"
	_rodar.call_deferred()


func _jogador(nivel: int, lv := 40) -> Jogador:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var j := Jogador.novo("Teste", "fogo", r)
	j.nivel = nivel
	var esp: Array = Dados.especies.keys().filter(func(e): return String(Dados.especies[e].raridade) in ["rara", "epica"] and ResourceLoader.exists("res://arte/criaturas/%s.png" % e))
	esp.sort()
	for i in 40:
		var m := Mistico.criar(String(esp[(i * 7) % esp.size()]), lv - i % 9, r)
		m.ajustar_sexo()
		j.adicionar_mistico(m)
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[k] = true
	j.mundo["nivel_festejado"] = 99
	Ginasios.escolher_ordem(j, "fogo")
	return j


func _regras() -> void:
	var todas: Array = []
	for r in Raids.dados().lendaria.reinos:
		todas.append_array(Raids.dados().lendaria.reinos[r])
	var quais: Array = Dados.especies.keys().filter(func(e): return Dados.especies[e].raridade == "lendaria" and not Dados.especies[e].get("so_saga", false))
	_ok(todas.size() == quais.size() and quais.all(func(e): return todas.count(e) == 1), "toda lendária fora das sagas está em um reino só")
	var j := _jogador(40)
	var t := Raids.agora()
	var vistas := {}
	for s in 6:
		var l := Raids.lendarias_da_semana(j, t + s * 7 * 86400)
		var ids := {}
		for x in l:
			ids[x.chefe] = true
			vistas[x.chefe] = true
		_ok(l.size() == 7 and ids.size() == 7, "sete reinos, sete lendárias diferentes")
	_ok(vistas.size() == todas.size(), "em seis semanas todas passam: %d de %d" % [vistas.size(), todas.size()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mapa := Mapa.carregar("reino_fogo")
	Raids.atualizar_fendas(j, mapa, rng, t)
	var acha := func(tt: int) -> Array: return Raids.fendas_de(j, "reino_fogo", tt).filter(func(f): return bool(f.get("lendaria", false)))
	var fs: Array = acha.call(t)
	_ok(fs.size() == 1 and fs[0].has("torre") and Raids.aberta(fs[0], t), "ela já nasce aberta numa torre")
	Raids.atualizar_fendas(j, mapa, rng, t + 3600)
	_ok(acha.call(t + 3600).size() == 1, "não repete")
	var novo := _jogador(24)
	Raids.atualizar_fendas(novo, mapa, rng, t)
	_ok(Raids.fendas_de(novo, "reino_fogo", t).filter(func(f): return bool(f.get("lendaria", false))).is_empty(), "antes do nível 25 não vem")
	novo.nivel = 25
	Raids.atualizar_fendas(novo, mapa, rng, t)
	_ok(Raids.fendas_de(novo, "reino_fogo", t).any(func(f): return bool(f.get("lendaria", false))), "no 25 ela vem")
	# perder cansa, vencer tira da semana
	var f: Dictionary = fs[0]
	var grupo: Array = j.estabulo.slice(0, 6)
	_ok(Raids.cansaco(3, f) > Raids.cansaco(1, f) and Raids.cansaco(99, f) <= 0.36, "cada derrota cansa, com teto")
	for venceu in [false, true]:
		f["perdas"] = Raids.perdas(j, f)
		var chefe := Raids.criar_chefe(f, 40, 14, rng)
		var b := LutaRaid.new(grupo, chefe, Raids.info(f), 1, Andarilhos.reforcos_raid(Andarilhos.para_a_sala(j, "reino_fogo", 8, t), 8, 8))
		b.estado = BatalhaGinasio.Estado.VITORIA if venceu else BatalhaGinasio.Estado.DERROTA
		Raids.aplicar_resultado(j, f, b, [], rng)
		if not venceu:
			_ok(Raids.perdas(j, f) == 1 and not Raids.lendaria_vencida(j, "fogo"), "a derrota conta")
			_ok(Raids.criar_chefe({"estrelas": 4, "lendaria": true, "chefe": f.chefe, "elemento": "fogo", "perdas": 1}, 40, 14, rng).hp_max < chefe.hp_max, "e tira vida dela")
	_ok(Raids.lendaria_vencida(j, "fogo") and not Raids.lendaria_vencida(j, "agua"), "vencida só neste reino")
	Raids.atualizar_fendas(j, mapa, rng, Raids.agora())
	_ok(acha.call(Raids.agora()).is_empty(), "não volta na mesma semana")
	Raids.atualizar_fendas(j, mapa, rng, Raids.agora() + 7 * 86400)
	_ok(acha.call(Raids.agora() + 7 * 86400).size() == 1, "na outra semana vem outra")
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Raids.lendaria_vencida(volta, "fogo"), "o save lembra")
	# a sala
	var magos := Andarilhos.para_a_sala(j, "reino_fogo", 8, t)
	var nomes := {}
	for b in magos:
		nomes[b.nome] = true
	_ok(magos.size() == 8 and nomes.size() == 8, "oito magos diferentes")
	_ok(Andarilhos.para_a_sala(j, "reino_fogo", 8, t).map(func(b): return b.nome) == magos.map(func(b): return b.nome), "os mesmos na mesma hora")
	# melhor time
	var contra := TimeIdeal.para_raid(j.estabulo, f, 6)
	var fortes: Array = j.estabulo.duplicate()
	fortes.sort_custom(func(a, b): return a.pm() > b.pm())
	_ok(contra.size() == 6, "o melhor time vem completo")
	print("  chance com o melhor time %.2f, com os mais fortes %.2f" % [RaidChance.chance(f, contra, []), RaidChance.chance(f, fortes.slice(0, 6), [])])
	_ok(RaidChance.nota(f, contra, []) >= RaidChance.nota(f, fortes.slice(0, 6), []) * 0.98, "e não perde para os mais fortes")


## Joga de verdade, no dado: quem não desvia sofre, quem desvia e leva o time certo costuma vencer.
func _equilibrio() -> void:
	var j := _jogador(40)
	var res := {0.0: 0, 0.7: 0}
	var ls: Array = Raids.dados().lendaria.reinos.values().map(func(l): return l[0])
	for i in 14:
		var r := RandomNumberGenerator.new()
		r.seed = 100 + i
		var f := {"estrelas": 4, "lendaria": true, "chefe": ls[i % ls.size()], "elemento": "fogo"}
		var time := TimeIdeal.para_raid(j.estabulo, f, 6)
		for d in res:
			var aj := Andarilhos.reforcos_raid(Andarilhos.para_a_sala(j, "reino_fogo", 8, i * 7200), 8, 8)
			var b := LutaRaid.new(time, Raids.criar_chefe(f, 38, 14, r), Raids.info(f), i, aj)
			b.jogar_sozinha(d, d, r)
			res[d] += int(b.venceu())
	print("  vitórias em 14: sem desviar %d, desviando bem %d" % [res[0.0], res[0.7]])
	_ok(res[0.7] >= 9 and res[0.7] >= res[0.0], "ganhável para quem desvia")
	_ok(res[0.0] < 14, "sem desviar não é passeio")


func _rodar() -> void:
	Dados.garantir()
	_regras()
	_equilibrio()
	var j := _jogador(40)
	j.inventario.adicionar("pergaminho_fenda", 3)
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.4).timeout
	m.passos_ui.set("calado", true)
	m.bloqueado = false
	m._entrar_mapa("reino_fogo", Vector2i(-1, -1), true)
	await create_timer(1.8).timeout
	while m.camada_modal.get_child_count() > 0:
		m._fechar_modal(m.camada_modal.get_child(-1))
		await process_frame
	m.bloqueado = false
	m.revelado.fill(1)
	var fs: Array = Raids.fendas_de(j, m.mapa.id).filter(func(f): return bool(f.get("lendaria", false)))
	_ok(fs.size() == 1, "a lendária está no mapa")
	var f: Dictionary = fs[0]
	m.pos = Ginasios.celula(String(f.torre)) + Vector2i(0, 2)
	m.pos_vis = Vector2(m.pos)
	await _foto("lendaria_mapa")
	m.abrir_lendarias()
	await process_frame
	var tl := m.camada_modal.get_child(-1) as TelaLendarias
	_ok(tl != null and tl.botoes.has("fogo"), "a tela das sete mostra a daqui")
	await _foto("lendarias_semana")
	m._fechar_modal(tl)
	await process_frame
	m.bloqueado = false
	m.ginasios_ui.abrir(String(f.torre))
	await _foto("lendaria_torre")
	m._fechar_modal(m.ginasios_ui.tela)
	await process_frame
	m.bloqueado = false
	# entrada → sala → sair não gasta
	var antes := Raids.pergaminhos(j)
	for vez in 2:
		m.abrir_fenda(f, "", true)
		await process_frame
		var ent := m.camada_modal.get_child(-1) as TelaEntradaRaid
		_ok(ent != null and ent.ajudantes.size() == 8, "a entrada já conta os oito magos")
		ent.btn_ideal.pressed.emit()
		await process_frame
		await process_frame
		if vez == 0:
			await _foto("lendaria_entrada")
		ent.entrar.emit(ent.escolhidos.duplicate())
		await process_frame
		await process_frame
		var s: SalaRaid = m.sala
		_ok(s != null and s.chegaram == 0, "a sala abre só com você")
		if s == null:
			break
		if vez == 0:
			await create_timer(2.6).timeout
			_ok(s.chegaram >= 1 and s.chegaram < 8, "os magos chegam aos poucos: %d" % s.chegaram)
			await _foto("lendaria_sala_chegando")
			s.btn_sair.pressed.emit()
			await process_frame
			await process_frame
			_ok(Raids.pergaminhos(j) == antes and not m.bloqueado and m.sala == null, "sair da sala não gasta nada")
			_ok(Raids.fendas_de(j, m.mapa.id).any(func(x): return bool(x.get("lendaria", false))), "e ela continua lá")
			continue
		s._conta = 0.0
		var ate := Time.get_ticks_msec() + 14000
		while s.chegaram < 8 and Time.get_ticks_msec() < ate:
			await process_frame
		_ok(s.chegaram == 8, "a sala enche sozinha")
		await _foto("lendaria_sala_cheia")
		s.comecar_ja()
		await create_timer(2.0).timeout
	_ok(Raids.pergaminhos(j) == antes - 1, "o pergaminho sai quando a luta começa")
	var tr := m.camada_modal.get_child(-1) as TelaRaid
	_ok(tr != null and tr.luta().aliados.size() == 8 and tr._arte_ajuda.size() == 8, "os oito entram na luta")
	if tr:
		await create_timer(2.0).timeout
		for i in 6:
			tr.b.tocar()
			await create_timer(0.3).timeout
		await _foto("lendaria_luta")
		var l := tr.luta()
		_ok(l.dano_aprendizes > 0, "e batem nela")
		l.ini().hp = 1.0
		l.escudo = 0.0
		l._limiar = 9
		var ate2 := Time.get_ticks_msec() + 12000
		while l.estado == BatalhaGinasio.Estado.LUTANDO and Time.get_ticks_msec() < ate2:
			l.tocar()
			await process_frame
		_ok(l.venceu(), "cai")
		await create_timer(2.0).timeout
		await _foto("lendaria_fim")
	m.queue_free()
	await process_frame
	print("RAIDS LENDARIAS OK" if falhas == 0 else "FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
