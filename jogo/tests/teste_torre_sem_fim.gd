extends SceneTree
## Torre sem Fim (F8): uma regra por semana, andares que ficam mais fortes, 3 vitórias por criatura, 3 derrotas por dia,
## prêmio a cada 5, recorde, a semana nova na metade dele, os marcos do nível 45 ao 75 e a taxa de vitória por andar.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"
const SEG := 1797811200  # uma segunda-feira


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _novo(nivel := 48) -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = nivel
	j.estabulo.clear()
	j.time_ids.clear()
	var n := 0
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if e.has("arte_pendente") or e.has("festa") or Rivais.forma(id, 44) != id:
			continue
		n += 1
		if n % 2 == 0:
			var m := Mistico.criar(id, 40 + n % 9, rng)
			m.sortear_golpes(rng)
			j.estabulo.append(m)
	for i in 3:
		j.time_ids.append(j.estabulo[i].uid)
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_torre_sem_fim.json"
	Config.caminho = "user://teste_torre_sem_fim.cfg"
	Rotina.fuso_s = 0
	Festas.desligada = true
	Dados.garantir()
	await process_frame
	Eventos.t_teste = SEG + 86400 * 2 + 3600 * 12
	_regras()
	_marcos()
	if not com_janela:
		_medir()  # a medição não precisa de janela
	await _mundo()
	Eventos.t_teste = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_torre_sem_fim: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _regras() -> void:
	var vistas := {}
	for s in 11:
		var r := TorreSemFim.regra(SEG + s * 7 * 86400 + 60)
		vistas[r.id] = true
		_ok(not String(r.nome + r.texto).contains("{"), "texto completo: %s" % r.nome)
	_ok(vistas.size() == 11, "11 semanas, 11 regras (%d)" % vistas.size())
	_ok(TorreSemFim.regra(SEG).id == TorreSemFim.regra(SEG + 6 * 86400).id, "a semana inteira tem a mesma regra")
	var antes := 0.0
	for n in range(1, 80):
		var a := TorreSemFim.andar(n)
		_ok(a.chefe == (n % 10 == 0) and a.has("objetivo") == (n % 10 == 5) and not Rivais.info(a.rival).is_empty() and (a.chefe or float(a.forca) >= antes), "andar %d" % n)
		antes = 0.0 if a.chefe else float(a.forca)
	var j := _novo()
	_ok(not TorreSemFim.liberado(_novo(44)) and TorreSemFim.liberado(j), "abre no 45")
	var time: Array = j.estabulo.slice(0, 3)
	var aco := j.inventario.aco_negro
	for n in range(1, 4):
		TorreSemFim.registrar(j, TorreSemFim.andar(n), time, true)
	_ok(DesafioMes.barra(j, time[0], TorreSemFim.andar(4)) == "Já venceu 3" and DesafioMes.usos(j, time[0].uid) == 0, "3 vitórias por criatura, sem mexer no Desafio do Mês")
	_ok(j.inventario.aco_negro == aco, "sem prêmio antes do 5")
	TorreSemFim.registrar(j, TorreSemFim.andar(4), j.estabulo.slice(3, 6), true)
	var r5 := TorreSemFim.registrar(j, TorreSemFim.andar(5), j.estabulo.slice(3, 6), true)
	_ok(j.inventario.aco_negro == aco + 4000 and (r5.itens as Array).filter(func(x): return not String(x[0]).begins_with("armadura_")).size() == 2 and r5.recorde, "andar 5 paga 4.000 e um baú")
	_ok((TorreSemFim.registrar(j, TorreSemFim.andar(5), [], true).itens as Array).is_empty(), "o mesmo andar não paga duas vezes")
	for k in 3:
		TorreSemFim.registrar(j, TorreSemFim.andar(6), time, false)
	_ok(TorreSemFim.folego(j) == 0 and int(TorreSemFim.estado(j).andar) == 5, "3 derrotas no dia: acabou, mas o andar fica")
	Eventos.t_teste += 86400
	_ok(TorreSemFim.folego(j) == 3, "amanhã volta")
	j.diario.torre_sem_fim.recorde = 23
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(TorreSemFim.recorde(j2) == 23 and int(TorreSemFim.estado(j2).andar) == 5 and TorreSemFim.usos(j2, time[0].uid) == 3, "salva e carrega")
	Eventos.t_teste += 7 * 86400
	_ok(int(TorreSemFim.estado(j2).andar) == 20 and TorreSemFim.usos(j2, time[0].uid) == 0, "a semana nova começa no último chefe vencido, com todas descansadas")
	var aco2 := j2.inventario.aco_negro
	var rv := TorreSemFim.registrar(j2, TorreSemFim.andar(21), [], true)
	_ok(int(rv.get("volta", 0)) == 20 and j2.inventario.aco_negro == aco2 + 10000, "a primeira vitória da semana paga de novo o chefe do 20")
	_ok((TorreSemFim.registrar(j2, TorreSemFim.andar(22), [], true).itens as Array).is_empty(), "só a primeira")
	Eventos.t_teste -= 8 * 86400


func _marcos() -> void:
	var j := _novo(44)
	TorreSemFim.dar_marcos(j)
	_ok(j.avisos.is_empty(), "nada antes do 45")
	j.nivel = 71
	TorreSemFim.dar_marcos(j)
	TorreSemFim.dar_marcos(j)
	_ok(j.avisos.size() == 4 and Casa.guardados(j, "torre_estandarte") == 1 and "marco_abissal" in j.trajes, "quem já passou recebe os quatro, uma vez só")
	_ok(TorreSemFim.ligado(j, "estrelas") and TorreSemFim.ligado(j, "aura"), "efeitos já chegam ligados")
	TorreSemFim.alternar(j, "aura")
	_ok(not TorreSemFim.ligado(j, "aura") and TorreSemFim.efeitos(j).size() == 2, "e dá para desligar")
	for id in ["marco_abissal", "marco_noite"]:
		for g in ["menino", "menina"]:
			_ok(Dados.trajes.has(id) and Jogador.traje_tem_arte(id, g), "traje %s %s tem arte" % [id, g])


## Uma luta igual à do jogo, com o time sugerido.
func _luta(j: Jogador, n: int, t: int, pensa: bool, semente: int) -> bool:
	var a := TorreSemFim.andar(n, t)
	var time: Array[Mistico] = []
	var bons: Array = j.estabulo.filter(func(m): return DesafioMes.barra(j, m, a) == "")
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	while time.size() < int(a.n):
		var m: Mistico = bons[rng.randi() % bons.size()]
		if not m in time:
			time.append(m)
	var liga := String(a.liga)
	var alvo := Runas.pm_alvo(time, liga, int(a.nivel_rel)) if Runas.teto(liga) > 0 else 0
	var ini := Rivais.montar(j, String(a.rival), int(a.n), DesafioMes.nivel_rival(time, a), alvo, [])
	Runas.aplicar_rival(ini, liga)
	Runas.aplicar(time, liga)
	var md: Dictionary = Modos.modo("mago").duplicate(true)
	if String(a.clima) != "":
		md["clima"] = a.clima
	md.merge(a.modo, true)
	var b := BatalhaEstrategica.new(time, ini, md, semente, j.deck, Rivais.deck(String(a.rival)))
	b.esperteza = float(a.esperteza)
	b.forca_rival = float(a.forca)
	b.comecar()
	var k := 0
	while b.pode_agir() and k < 300:
		k += 1
		if pensa:
			b.acao_automatica()
		else:
			b.acao_do_plano()
	Runas.soltar(time)
	for m in time:
		m.hp = m.hp_max
		m.buffs.clear()
	return b.estado == Batalha.Estado.VITORIA


func _medir() -> void:
	var j := _novo()
	var taxas := {}
	for n in [1, 4, 5, 10, 14, 15, 20, 25, 30]:
		var v := [0, 0]
		var N := 44
		for i in N:
			for p in 2:
				if _luta(j, n, SEG + (i % 11) * 7 * 86400 + 60, p == 0, 100 + i):
					v[p] += 1
		taxas[n] = 100.0 * v[0] / N
		print("  andar %d: pensando %d%%, no Auto %d%%" % [n, roundi(taxas[n]), roundi(100.0 * v[1] / N)])
	_ok(taxas[1] >= 70.0 and taxas[1] > taxas[10] and taxas[10] > taxas[30], "começa fácil e aperta")
	_ok(taxas[10] >= 35.0 and taxas[10] <= 75.0, "o andar 10 é uma luta de verdade")
	_ok(taxas[30] <= 30.0, "o andar 30 é para poucos")


func _foto(nome: String) -> void:
	await create_timer(0.5).timeout
	if com_janela:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _mundo() -> void:
	var j := _novo(71)
	for x in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[x] = true
	Passos.estado(j)
	TorreSemFim.dar_marcos(j)
	j.avisos.clear()
	for n in range(1, 13):
		TorreSemFim.registrar(j, TorreSemFim.andar(n), j.estabulo.slice(n * 3, n * 3 + 3), true)
	j.vestir_traje("marco_abissal")
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.6).timeout
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.3).timeout
	mundo.bloqueado = false
	for y in range(-6, 7):  # anda até a calçada livre mais longe, para o rastro aparecer
		for x in [6, -6, 5, -5]:
			if mundo.caminho.is_empty() and mundo.mapa.passavel(mundo.pos + Vector2i(x, y)):
				mundo.caminho = mundo.mapa.caminho(mundo.pos, mundo.pos + Vector2i(x, y))
	await create_timer(0.8).timeout
	await _foto("torre_marcos_no_mapa")
	mundo.bloqueado = false
	mundo.abrir_trajes()
	await _foto("torre_marcos_trajes")
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await process_frame
	mundo.bloqueado = false
	var ui: TorreSemFimUI = mundo.torre_ui
	ui.abrir()
	await process_frame
	_ok(int(ui.tela._andares[0].k) == 12, "abre no andar 13")
	await _foto("torre_tela")
	_ok(not ui.tela.btn_lutar.disabled, "o time sugerido pode lutar")
	ui.tela.btn_lutar.pressed.emit()
	await create_timer(0.8).timeout
	var ls: Array = mundo.camada_modal.get_children().filter(func(x): return x is TelaEstrategica)
	_ok(ls.size() == 1, "a luta abre")
	if ls.size() == 1:
		var b: BatalhaEstrategica = ls[0].batalha
		_ok(is_equal_approx(b.forca_rival, float(TorreSemFim.andar(13).forca)), "o rival luta com a força do andar")
		b.estado = Batalha.Estado.VITORIA
		ls[0].terminou.emit(b)
		await create_timer(0.8).timeout
		_ok(TorreSemFim.recorde(j) == 13 and bool(ui.tela.resultado.get("recorde", false)), "volta para a torre com recorde novo")
		await _foto("torre_vitoria")
	for n in [15, 25]:  # os dois andares de objetivo
		TorreSemFim.estado(j).andar = n - 1
		for c in mundo.camada_modal.get_children():
			mundo._fechar_modal(c)
		await create_timer(0.3).timeout
		mundo.bloqueado = false
		ui.abrir()
		await _foto("torre_objetivo_%d" % n)
		ui.tela.btn_lutar.pressed.emit()
		await create_timer(0.8).timeout
		var te: Array = mundo.camada_modal.get_children().filter(func(x): return x is TelaEstrategica)
		_ok(te.size() == 1 and te[0].barra_objetivo != null, "andar %d abre com o objetivo na tela" % n)
		if te.size() != 1:
			continue
		var cena: TelaEstrategica = te[0]
		var bo: BatalhaEstrategica = cena.batalha
		var bot: Array = cena.find_children("*", "Button", true, false).filter(func(x): return x.is_visible_in_tree() and String(x.text).begins_with("Lutar"))
		if not bot.is_empty():
			bot[0].pressed.emit()
		await create_timer(2.5).timeout
		if n == 25:
			bo.golpe_acertou.emit(true, int(bo.objetivo.vida_max) / 2, 1.0, 1, 1)
			await create_timer(1.0).timeout
			await _foto("torre_portao")
			bo.golpe_acertou.emit(true, int(bo.objetivo.vida_max), 1.0, 1, 1)
			_ok(bo._verificar() and bo.estado == Batalha.Estado.VITORIA, "portão no chão vence na hora")
		else:
			await _foto("torre_reliquia_guarda")
			bo.objetivo.guarda.hp = 0
			bo._verificar()
			_ok(bo.objetivo.leva != null and bo.estado != Batalha.Estado.VITORIA, "derrubar a guardiã não basta: alguém pega a relíquia")
			var ate := Time.get_ticks_msec() + 25000  # por tempo: com a máquina cheia, contar quadros falhava
			while Time.get_ticks_msec() < ate:
				if cena._obj_vis.leva != null: break
				await process_frame
			_ok(cena._obj_vis.leva != null, "a tela mostra quem pegou a relíquia")
			await _foto("torre_reliquia_leva")
			bo.rodada += 1
			_ok(bo._entregou() and bo.estado == Batalha.Estado.VITORIA, "segurou uma rodada: trouxe de volta")
		cena.terminou.emit(bo)
		await create_timer(0.6).timeout
		_ok(int(TorreSemFim.estado(j).andar) == n, "o andar %d conta" % n)
	mundo.free()
