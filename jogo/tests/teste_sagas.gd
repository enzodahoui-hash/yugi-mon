extends SceneTree
## Sagas: dados certos, dificuldade medida dos sete chefes, cansaço depois da derrota, corrida possível a pé, crescer
## juntos, e as sete histórias jogadas do começo ao fim no mapa de verdade, com prints.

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


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_sagas.json"
	Dados.garantir()
	Eventos.desligado = true
	Ginasios.cfg().npc.chance_ataque = 0.0
	rng.seed = 11
	_dados()
	_regras()
	_dificuldade()
	await _no_mundo()
	print("teste_sagas OK" if falhas == 0 else "teste_sagas: %d FALHAS" % falhas)
	quit(1 if falhas > 0 else 0)


func _jogador(nivel: int) -> Jogador:
	var j := Jogador.novo("Lua", "agua", rng)
	j.nivel = nivel
	j.missoes["m01_primeira_captura"] = {"estado": "concluida", "progresso": 1}
	return j


func _dados() -> void:
	var ids := Cronica.ids("saga")
	_ok(ids.size() == 7, "sete sagas (%d)" % ids.size())
	var dadas := {}
	for id in ids:
		var h := Cronica.def(id)
		dadas[String(h.criatura)] = true
		_ok(Dados.especies.has(h.criatura) and bool(Dados.especies[h.criatura].get("so_saga", false)), "%s dá uma criatura de saga" % id)
		var tipos: Array = h.passos.map(func(p): return String(p.tipo))
		_ok(tipos.count("chefe") == 1 and tipos.count("juntos") >= 4 and tipos.count("corrida") <= 1, "%s: um chefe e a parte de crescer juntos" % id)
		for i in range(1, h.passos.size() - 1):
			_ok(h.passos[i].has("dica") or String(h.passos[i].tipo) == "falar", "%s passo %d tem dica" % [id, i])
			_ok(String(h.passos[i].get("dica", "")).length() <= 150, "%s passo %d: dica curta" % [id, i])
			for it in h.passos[i].get("ganha", []):
				_ok(Rotina.nome_item(String(it[0])) != "", "%s: prêmio %s existe" % [id, it[0]])
		var c: Dictionary = h.passos[tipos.find("chefe")]
		var antes := 1.0
		for f in c.fases:
			_ok(float(f.vida) < antes, "%s: fases em ordem" % id)
			antes = float(f.vida)
	# toda criatura de saga tem uma história (as formas maiores vêm da evolução)
	for e in Dados.especies:
		if bool(Dados.especies[e].get("so_saga", false)):
			_ok(Dados.linha_de(e).any(func(x): return dadas.has(x)), "%s se consegue em alguma saga" % e)


func _regras() -> void:
	var j := _jogador(13)
	_ok(not Cronica.liberada(j, "saga_flickit"), "Flickit espera o nível 14")
	j.nivel = 14
	_ok(Cronica.liberada(j, "saga_flickit") and not Cronica.liberada(j, "saga_maelvolt"), "no 14 só a primeira")
	# crescer juntos: só conta com a criatura da saga
	Cronica.comecar(j, "saga_flickit")
	var e: Dictionary = Cronica.estado(j).saga_flickit
	var i0 := _passo_de("saga_flickit", "juntos")
	e.passo = i0
	var outra := Mistico.criar("brasalim", 12, rng)
	var vela := Sagas.ganhar(j, "saga_flickit", 14, rng)
	_ok(vela.especie_id == "flickit" and j.buscar(vela.uid) == vela and mini(vela.iv.hp, mini(vela.iv.atk, vela.iv.def)) >= 10, "a criatura entra na coleção com IV bom")
	_ok(Sagas.encontrada(j, "saga_flickit"), "a saga sabe que já veio")
	Sagas.juntos(j, "andar", 1, [outra])
	Sagas.juntos(j, "andar", 1, [null])
	_ok(int(e.prog) == 0, "andar com outra não conta")
	var frag := j.inventario.quantidade(Progressao.chave_fragmento("flickit"))
	for i in 500:
		Sagas.juntos(j, "andar", 1, [vela])
	_ok(int(e.passo) == i0 + 1 and j.inventario.quantidade(Progressao.chave_fragmento("flickit")) == frag + 15, "500 casas fecham o passo e dão fragmentos")
	Sagas.luta_limpa = true
	Sagas.juntos(j, "vencer", 1, [outra, vela])
	Sagas.luta_limpa = false
	_ok(int(e.prog) == 2, "luta limpa vale por duas")
	e.passo = i0 + 3
	e.prog = 0
	_ok(not Sagas.conferir(j), "sem evoluir não fecha")
	vela.especie_id = "candlemourn"
	_ok(Sagas.conferir(j) and int(e.passo) == i0 + 4, "evoluir fecha")
	# derrota cansa o chefe, até o limite
	for i in 9:
		Sagas.perdeu(j, "saga_flickit")
	_ok(is_equal_approx(Sagas.cansaco(j, "saga_flickit"), 0.4), "o cansaço para em 40%")
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Sagas.encontrada(j2, "saga_flickit") and is_equal_approx(Sagas.cansaco(j2, "saga_flickit"), 0.4), "o save guarda a saga")
	Missoes.avisos.clear()


func _passo_de(id: String, tipo: String) -> int:
	var ps: Array = Cronica.def(id).passos
	for i in ps.size():
		if String(ps[i].tipo) == tipo:
			return i
	return -1


## Três formas do estágio certo para o nível. `bom`: escolhidas contra os tipos do chefe.
func _time(nivel: int, p: Dictionary, criatura: String, bom: bool, r: RandomNumberGenerator) -> Array[Mistico]:
	var l: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.raridade) in ["incomum", "rara"] and not e.get("so_saga", false) and not e.get("arte_pendente", false) \
				and Dados.estagio(id) == (1 if nivel < 30 else 2) and Dados.linha_de(id).size() == 3:
			l.append(id)
	var t: Array[Mistico] = []
	var cands: Array = []
	for i in (18 if bom else 3):
		var m := Mistico.criar(l[r.randi() % l.size()], nivel, r)
		m.sortear_golpes(r)
		cands.append([Sagas.jeito(m, p, criatura), m])
	if bom:
		cands.sort_custom(func(a, b): return a[0] > b[0])
	for c in cands.slice(0, 3):
		t.append(c[1])
	return t


func _dificuldade() -> void:
	const N := 60
	for id in Cronica.ids("saga"):
		var h := Cronica.def(id)
		var p: Dictionary = h.passos[_passo_de(id, "chefe")]
		var j := _jogador(int(h.nivel))
		Cronica.comecar(j, id)
		var v := {"qualquer": 0, "bom": 0, "cansado": 0}
		var turnos := 0
		for modo in v:
			Cronica.estado(j)[id]["quedas"] = 3 if modo == "cansado" else 0
			for i in N:
				var r := RandomNumberGenerator.new()
				r.seed = 700 + i
				var nivel := int(h.nivel) + 1
				var t := _time(nivel, p, String(h.criatura), modo == "bom", r)
				var b := Batalha.new(t, Sagas.criar_chefe(j, id, p, nivel, 3, r), j.deck, i + 1)
				b.fases = p.fases.duplicate(true)
				b.sem_captura = true
				b.comecar()
				var n := 0
				while n < 400 and b.estado in [Batalha.Estado.AGUARDANDO_JOGADOR, Batalha.Estado.TROCA_OBRIGATORIA]:
					n += 1
					b.acao_automatica()
				_ok(n < 400, "%s: a luta acaba" % id)
				_ok(b.estado != Batalha.Estado.CAPTURA, "%s: chefe não abre captura" % id)
				if b.estado == Batalha.Estado.FUGIU:
					v[modo] += 1
				turnos += b.turno
		print("%s: time qualquer %d%%, time certo %d%%, qualquer depois de 3 quedas %d%%, %.1f turnos" % [h.criatura, v.qualquer * 100 / N, v.bom * 100 / N, v.cansado * 100 / N, turnos / float(N * 3)])
		_ok(v.bom >= N * 0.55 and v.bom <= N * 0.97, "%s: time certo vence, mas não de graça" % id)
		_ok(v.qualquer <= N * 0.6, "%s: time qualquer sofre" % id)
		_ok(v.cansado > v.qualquer, "%s: o cansaço ajuda" % id)


# ================================================================ no mundo

var _andando := false
var _quer := {}  # classe da tela -> nome da foto


func _fazer(f: Callable) -> void:
	_andando = true
	var g := func():
		await f.call()
		_andando = false
	g.call()
	var n := 0
	while _andando and n < 3000:
		n += 1
		if mundo._modal_e_dialogo():
			mundo._avancou.emit()
		for c in mundo.camada_modal.get_children():
			if c.is_queued_for_deletion():
				continue
			if c is PaginaCronica:
				c.fechou.emit()
			elif c is ChegadaSaga:
				await create_timer(2.6).timeout
				if _quer.has("chegada"):
					await _foto(_quer.chegada)
				c.botoes.levar.pressed.emit()
			elif c.has_meta("menu_interior"):
				mundo._acoes._escolheu.emit(int(Cronica.passo(mundo.jogador, _id).get("certa", 0)))
		await process_frame
	_ok(n < 3000, "%s não travou" % _id)
	mundo.bloqueado = false


var _id := ""


func _cels(id: String) -> Array:
	return mundo.mapa.extras.keys().filter(func(c): return String(mundo.mapa.extras[c]).begins_with("cron|%s|" % id))


func _ir(c: Vector2i) -> void:
	if mundo.cronica_ui.cartao:
		mundo.cronica_ui.cartao.visible = false
	mundo.pos = c
	mundo.pos_vis = Vector2(c)
	mundo._revelar()
	mundo._atualizar_camera()


func _resolver(id: String) -> void:
	_id = id
	var ui: CronicaUI = mundo.cronica_ui
	var j: Jogador = mundo.jogador
	var p := Cronica.passo(j, id)
	var antes := int(Cronica.estado(j)[id].passo)
	var fotos := id in ["saga_flickit", "saga_cryember", "saga_quickmire"]
	match String(p.tipo):
		"falar", "enigma":
			await _fazer(func(): await ui.falar_com(Cronica.nome_de(j, id, String(p.quem))))
		"pistas":
			var cels := _cels(id)
			_ok(cels.size() == (p.pistas as Array).size(), "%s passo %d: pistas no chão" % [id, antes])
			for c in cels:
				_ok(not mundo.mapa.caminho(mundo.mapa.chegada, c).is_empty(), "%s: dá para chegar na pista" % id)
				await _fazer(func(): await ui.interagir(c))
		"perseguir":
			for i in (p.pontos as Array).size():
				var cels := _cels(id)
				_ok(cels.size() == 1, "%s: a figura está no ponto %d" % [id, i])
				mundo.pos_vis = Vector2(cels[0]) + Vector2(1, 0)
				mundo.bloqueado = false
				ui._fuga()
				if i == p.pontos.size() - 1:
					await _fazer(func(): await ui.interagir(cels[0]))
		"corrida":
			var cels := _cels(id)
			_ok(cels.size() == int(p.n), "%s: %d luzes no mapa (%d)" % [id, p.n, cels.size()])
			for c in cels:
				_ok(not mundo.mapa.caminho(mundo.mapa.chegada, c).is_empty(), "%s: dá para chegar na luz" % id)
			# deixar o tempo acabar: recomeça e dá mais tempo
			await _fazer(func(): await ui.interagir(cels[0]))
			var t1: float = ui._corrida.total
			_ir(cels[0])
			ui._correr(t1 + 1.0)
			_ok(ui._corrida.is_empty() and int(Cronica.estado(j)[id].prog) == 0, "%s: o tempo acaba e recomeça" % id)
			await _fazer(func(): await ui.interagir(cels[0]))
			_ok(ui._corrida.total > t1, "%s: a segunda tentativa tem mais tempo" % id)
			# a pé, andando o caminho de verdade no ritmo do jogo
			var casas := 0
			var aqui: Vector2i = cels[0]
			var faltam := cels.slice(1)
			while not faltam.is_empty():
				faltam.sort_custom(func(a, b): return mundo.mapa.caminho(aqui, a).size() < mundo.mapa.caminho(aqui, b).size())
				casas += mundo.mapa.caminho(aqui, faltam[0]).size()
				aqui = faltam.pop_front()
			print("  %s: %d casas a pé = %.0f s, tempo %.0f s" % [id, casas, casas * mundo.PASSO, t1])
			_ok(casas * float(mundo.PASSO) <= t1 * 0.85, "%s: dá para fazer a pé na primeira" % id)
			if fotos:
				_ir(cels[0] + Vector2i(1, 1))
				await _foto("saga_corrida_" + id.trim_prefix("saga_"))
			await _fazer(func():
				for c in cels:
					mundo.pos_vis = Vector2(c)
					ui._correr(0.01)
				while not ui._corrida.is_empty() or ui._ocupada or int(Cronica.estado(j)[id].passo) == antes:
					await process_frame)
		"chefe":
			await _chefe(id, p, fotos)
		"fazer":
			while int(Cronica.estado(j)[id].passo) == antes:
				Missoes.registrar(j, "vencer", 1, [p.objetivo.get("elemento", "")])
			mundo._atualizar_hud()
		"juntos":
			var alvo: Mistico = Sagas.da_familia(j, id)[0]
			match String(p.objetivo.tipo):
				"nivel":
					alvo.nivel = int(p.objetivo.quantidade)
				"evoluir":
					alvo.especie_id = String(Dados.linha_de(alvo.especie_id)[1])
				_:
					Sagas.juntos(j, String(p.objetivo.tipo), int(p.objetivo.quantidade), [alvo])
			Sagas.conferir(j)
			mundo._atualizar_hud()
	_ok(Cronica.concluida(j, id) or int(Cronica.estado(j)[id].passo) == antes + 1, "%s: passo %d (%s) andou" % [id, antes, p.tipo])


func _chefe(id: String, p: Dictionary, fotos: bool) -> void:
	var ui: CronicaUI = mundo.cronica_ui
	var j: Jogador = mundo.jogador
	var nome := id.trim_prefix("saga_")
	var cels := _cels(id)
	_ok(cels.size() == 1 and not mundo.mapa.caminho(mundo.mapa.chegada, cels[0]).is_empty(), "%s: o chefe está no mapa" % id)
	if fotos:
		_ir(cels[0] + Vector2i(2, 1))
		await _foto("saga_chefe_" + nome)
	# perder: fica mais fraco e continua lá
	var t: Array[Mistico] = j.time()
	var nivel: int = mundo._nivel_medio_time()
	var perdida := Batalha.new(t, Sagas.criar_chefe(j, id, p, nivel, 3, rng), j.deck, 1)
	var cheio := perdida.inimigo.hp_max
	perdida.estado = Batalha.Estado.DERROTA
	await _fazer(func(): await ui.fim_do_chefe(id, p, cels[0], perdida, nivel))
	_ok(Sagas.criar_chefe(j, id, p, nivel, 3, rng).hp_max < cheio, "%s: voltou com menos vida" % id)
	_ok(_cels(id).size() == 1, "%s: o chefe continua no mapa" % id)
	# a luta pela tela de verdade
	mundo.bloqueado = false
	ui.interagir(cels[0])
	for i in 6:
		await process_frame
	_ok(ui.tela_chefe != null and is_instance_valid(ui.tela_chefe), "%s: a preparação abre" % id)
	if fotos:
		await _foto("saga_preparo_" + nome)
	ui.tela_chefe._apertou("sugerido")
	await process_frame
	await process_frame
	_ok(j.time_ids.size() == 3, "a sugestão monta um time de 3")
	ui.tela_chefe._apertou("lutar")
	var cena: Control = null
	for i in 900:
		if mundo._modal_e_dialogo():
			mundo._avancou.emit()
		for c in mundo.camada_modal.get_children():
			if c.has_method("_verificar_fim"):
				cena = c
		if cena and cena.batalha:
			break
		await process_frame
	_ok(cena != null and cena.batalha.sem_captura and cena.batalha.fases.size() == (p.fases as Array).size(), "%s: a luta do chefe abre com as fases" % id)
	if cena == null:
		return
	if fotos:
		await create_timer(1.8).timeout
		await _foto("saga_luta_" + nome)
	var b: Batalha = cena.batalha
	for f in p.fases:  # cada fase dispara uma vez, na ordem
		b.inimigo.hp = maxi(1, int(b.inimigo.hp_max * float(f.vida)))
		b._mudar_fase()
	_ok(b.fases.is_empty(), "%s: todas as fases passaram" % id)
	b.inimigo.hp = 0
	b._verificar()
	_ok(b.estado == Batalha.Estado.FUGIU and not b.jogador_fugiu, "%s: vitória sem captura" % id)
	if fotos:
		_quer["chegada"] = "saga_chegada_" + nome
	var n0 := j.estabulo.size()
	await _fazer(func():
		cena.terminou.emit(b)
		while ui._ocupada or int(Cronica.estado(j)[id].passo) == _passo_de(id, "chefe"):
			await process_frame)
	_quer.clear()
	_ok(j.estabulo.size() == n0 + 1 and String(j.estabulo[-1].especie_id) == String(Cronica.def(id).criatura), "%s: a criatura veio" % id)
	_ok(j.companheiro_uid == j.estabulo[-1].uid, "%s: Andar com ele deixa de companheiro" % id)


func _no_mundo() -> void:
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.entrada_real = false
	var j := _jogador(41)
	for id in ["fornatatu", "tartalmirante", "musgareu", "titamurro", "ciclonarca", "nevascor", "trovascao"]:
		var x := Mistico.criar(id, 38, rng)
		x.sortear_golpes(rng)
		j.adicionar_mistico(x, "teste")
	j.time_ids.assign(j.estabulo.slice(1, 4).map(func(x): return x.uid))
	mundo.jogador = j
	j.mundo["mapa"] = "reino_inicial"
	j.mundo["tutorial_visto"] = true
	j.mundo["rastreio_entregue"] = true
	mundo._vaga_apresentada = true
	Conquistas.verificar(j)
	root.add_child(mundo)
	mundo.rng.seed = 4
	for i in 4:
		await process_frame
	mundo._ate_conquistas = 99999
	j.mundo["intro_feita"] = true
	mundo.toasts.visible = false
	var ui: CronicaUI = mundo.cronica_ui
	for id in Cronica.ids("saga"):
		mundo._entrar_mapa(Cronica.mapa_de(id), Vector2i(-1, -1), true)
		await process_frame
		ui._cartoes.clear()
		_id = id
		var quem := Cronica.nome_de(j, id, String(Cronica.def(id).quem))
		_ok(ui.marca(quem) == "!", "%s: %s chama o mago" % [id, quem])
		await _fazer(func(): await ui.falar_com(quem))
		_ok(Cronica.ativa(j, id), "%s começou" % id)
		_ok(String(j.mundo.get("missao_seguida", "")) == Cronica.PREFIXO + id, "%s vira a missão do HUD" % id)
		ui._cartoes.clear()
		var n := 0
		while Cronica.ativa(j, id) and n < 16:
			n += 1
			ui._cartoes.clear()
			if id == "saga_cryember" and String(Cronica.passo(j, id).tipo) in ["fazer", "juntos"]:
				_livro(j, id)
				await _foto("saga_livro_" + String(Cronica.passo(j, id).tipo))
				_fechar()
			var fr := falhas
			await _resolver(id)
			if falhas > fr and int(Cronica.estado(j)[id].passo) < n:
				break
		_ok(Cronica.concluida(j, id), "%s chegou ao fim" % id)
	_ok(Cronica.quantas(j, "saga") == 7, "sete sagas concluídas")


func _livro(j: Jogador, id: String) -> void:
	mundo.bloqueado = false
	mundo.abrir_diario("saga")
	for c in mundo.camada_modal.get_children():
		if c is TelaMissoes:
			c.escolhida.saga = id
			c._montar()


func _fechar() -> void:
	for c in mundo.camada_modal.get_children():
		c.queue_free()
	mundo.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mundo.bloqueado = false
