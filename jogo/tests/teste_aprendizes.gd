extends SceneTree
## Fase H5: aprendizes. Vagas nos níveis 30/38/45, 3 candidatos por vaga, empréstimo de até 3 Místicos
## (com espera de 1 dia depois de devolver), postos Iniciante → Mago, cópia de batalha com limite de
## nível e bônus de elemento, save com valores padrão e o reforço na batalha estratégica.
## Com vídeo, salva a escolha, as fichas, o seletor de empréstimo e a formação com o reforço.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_aprendizes.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 3038
	_dados()
	_vagas()
	_emprestimo()
	_postos()
	_save()
	_batalha()
	_simular()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("APRENDIZES %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _jogador(nivel := 30) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	for id in ["brasalim", "gelino", "granitor", "ventrilho", "marevoa", "fumarel"]:
		var m := Mistico.criar(id, 35, rng)
		j.adicionar_mistico(m)
	j.time_ids = [j.estabulo[0].uid, j.estabulo[1].uid, j.estabulo[2].uid]
	return j


func _dados() -> void:
	var d := Aprendizes.dados()
	_checar(d.niveis_vaga.map(func(x): return int(x)) == [30, 38, 45], "vagas nos níveis 30/38/45")
	_checar(d.postos.size() == 4 and d.postos[0].nome == "Iniciante" and d.postos[3].nome == "Mago", "4 postos de Iniciante a Mago")
	_checar(d.candidatos.size() >= 9, "candidatos suficientes para as 3 vagas")
	for id in d.candidatos:
		var c: Dictionary = d.candidatos[id]
		_checar(Dados.elementos.has(c.elemento) and c.elemento != "neutro", "%s tem elemento" % id)
		_checar(Aprendizes.carta_propria(String(c.elemento)) != "", "carta própria de %s" % c.elemento)
	for id in d.deck_base:
		_checar(Dados.cartas.has(id), "carta %s existe" % id)


func _vagas() -> void:
	_checar(Aprendizes.vagas_liberadas(29) == 0 and Aprendizes.vagas_liberadas(30) == 1, "1ª vaga no 30")
	_checar(Aprendizes.vagas_liberadas(38) == 2 and Aprendizes.vagas_liberadas(45) == 3 and Aprendizes.vagas_liberadas(60) == 3, "máximo de 3")
	_checar(Aprendizes.proxima_vaga(31) == 38 and Aprendizes.proxima_vaga(50) == 0, "próxima vaga")
	var j := _jogador(29)
	_checar(not Aprendizes.vaga_pendente(j) and Aprendizes.candidatos(j, rng).is_empty(), "sem vaga antes do 30")
	j.nivel = 30
	_checar(Aprendizes.vaga_pendente(j), "vaga aberta no 30")
	var c := Aprendizes.candidatos(j, rng)
	_checar(c.size() == 3, "3 candidatos")
	var els := {}
	for id in c:
		els[Aprendizes.candidato(id).elemento] = true
	_checar(els.size() == 3, "candidatos de elementos diferentes")
	_checar(Aprendizes.candidatos(j, rng) == c, "os mesmos candidatos ao reabrir")
	_checar(Aprendizes.escolher(j, "nao_existe") != "", "não escolhe quem não é candidato")
	_checar(Aprendizes.escolher(j, c[1]) == "", "escolhe o candidato")
	_checar(j.aprendizes.size() == 1 and not Aprendizes.vaga_pendente(j) and j.aprendizes_candidatos.is_empty(), "vaga preenchida")
	_checar(Aprendizes.escolher(j, c[0]) != "", "sem 2ª vaga no 30")
	j.nivel = 38
	var c2 := Aprendizes.candidatos(j, rng)
	_checar(c2.size() == 3 and not c[1] in c2, "nova vaga sem repetir o aprendiz")
	Aprendizes.escolher(j, c2[0])
	j.nivel = 45
	Aprendizes.escolher(j, Aprendizes.candidatos(j, rng)[2])
	_checar(j.aprendizes.size() == 3, "3 aprendizes no 45")
	j.nivel = 60
	_checar(not Aprendizes.vaga_pendente(j), "nunca mais de 3")


func _emprestimo() -> void:
	var j := _jogador()
	j.aprendizes_candidatos = ["iris"]
	Aprendizes.escolher(j, "iris")
	var t := 1_000_000
	var no_time: Mistico = j.estabulo[1]
	_checar(Aprendizes.emprestar(j, "iris", no_time.uid, t) == "", "empresta do time")
	_checar(not no_time.uid in j.time_ids and j.time_ids.size() == 3, "sai do time e o time se completa")
	_checar(Aprendizes.com_quem(j, no_time.uid) == "iris", "está com a Íris")
	_checar(j.buscar(no_time.uid) != null, "continua no seu estábulo")
	_checar(Aprendizes.emprestar(j, "iris", no_time.uid, t) != "", "não empresta duas vezes")
	Aprendizes.emprestar(j, "iris", j.estabulo[3].uid, t)
	Aprendizes.emprestar(j, "iris", j.estabulo[4].uid, t)
	_checar(Aprendizes.buscar(j, "iris").emprestados.size() == 3, "3 Místicos emprestados")
	_checar(Aprendizes.emprestar(j, "iris", j.estabulo[5].uid, t) != "", "máximo de 3 por aprendiz")
	j.completar_time()
	for uid in j.time_ids:
		_checar(Aprendizes.com_quem(j, uid) == "", "emprestado não volta sozinho ao time")
	_checar(Aprendizes.devolver(j, no_time.uid, t), "devolve")
	_checar(Aprendizes.com_quem(j, no_time.uid) == "", "voltou")
	_checar(Aprendizes.emprestar(j, "iris", no_time.uid, t + 3600) != "", "espera de 1 dia para emprestar de novo")
	_checar(Aprendizes.espera_restante(j, no_time.uid, t + 3600) == 86400 - 3600, "tempo de espera")
	_checar(Aprendizes.emprestar(j, "iris", no_time.uid, t + 86400) == "", "depois de 1 dia pode")
	# não deixa o time vazio
	var j2 := Jogador.novo("Solo", "agua", rng)
	j2.nivel = 30
	j2.aprendizes.append(Aprendizes.novo("nara"))
	_checar(Aprendizes.emprestar(j2, "nara", j2.estabulo[0].uid, t) != "", "não empresta o único do time")


func _postos() -> void:
	var a := Aprendizes.novo("iris")
	_checar(Aprendizes.posto(a).id == "iniciante" and Aprendizes.limite_nivel(a, 40) == 30, "Iniciante: limite 30")
	_checar(not "brasa_viva" in Aprendizes.deck(a), "Iniciante sem carta própria")
	var novos: Array = []
	for i in 20:
		novos.append_array(Aprendizes.registrar_batalha(a, i % 2 == 0, "uid_a" if i < 15 else "uid_b"))
	_checar(novos == ["Aprendiz"] and Aprendizes.limite_nivel(a, 40) == 40, "20 batalhas: Aprendiz, limite 40")
	_checar(int(a.vitorias) == 10 and Aprendizes.favorito(a) == "uid_a", "vitórias e favorito")
	for i in 40:
		Aprendizes.registrar_batalha(a, true)
	_checar(Aprendizes.posto(a).id == "aprendiz", "60 batalhas sem raid ainda é Aprendiz")
	for i in 3:
		Aprendizes.registrar_batalha(a, true, "", true)
	_checar(Aprendizes.posto(a).id == "adepto" and Aprendizes.limite_nivel(a, 40) == 50, "3 raids: Adepto, limite 50")
	_checar("brasa_viva" in Aprendizes.deck(a) and Aprendizes.info_batalha(a).escolhe_melhor, "Adepto ganha a carta do elemento e escolhe melhor")
	a.batalhas = 149
	a.raids = 10
	Aprendizes.registrar_batalha(a, true)
	_checar(Aprendizes.posto(a).id == "mago" and Aprendizes.limite_nivel(a, 47) == 47, "Mago: limite igual ao do mago")
	_checar(Aprendizes.proximo_posto(a).is_empty(), "Mago é o último posto")
	# cópia de batalha
	var j := _jogador()
	var b := Aprendizes.novo("iris")
	var fogo := Mistico.criar("brasalim", 44, rng)
	var copia := Aprendizes.mistico_de_batalha(j, b, fogo)
	_checar(copia.nivel == 30 and fogo.nivel == 44, "a cópia luta no nível 30 e o original não muda")
	var ref := Mistico.from_dict(fogo.to_dict())
	ref.nivel = 30
	ref.recalcular(false)
	var vinc := float(Aprendizes.dados().bonus_reforco)
	_checar(copia.atk == roundi(ref.atk * (1.1 + vinc)) and copia.def == roundi(ref.def * (1.1 + vinc)), "vínculo +20% e elemento +10%")
	_checar(copia.hp == copia.hp_max, "entra com vida cheia")
	var gelo := Mistico.criar("gelino", 20, rng)
	var cg := Aprendizes.mistico_de_batalha(j, b, gelo)
	_checar(cg.nivel == 20 and cg.atk == roundi(gelo.atk * (1.0 + vinc)), "outro elemento: só o vínculo, nível abaixo do limite fica")
	b.emprestados = [gelo.uid]
	j.estabulo.append(gelo)
	j.estabulo.append(fogo)
	b.emprestados.append(fogo.uid)
	_checar(Aprendizes.escolher_mistico(j, b) != null, "escolhe um Místico para o reforço")


func _save() -> void:
	var j := _jogador()
	j.aprendizes_candidatos = ["teo", "nara", "joca"]
	Aprendizes.escolher(j, "teo")
	Aprendizes.emprestar(j, "teo", j.estabulo[1].uid, 5)
	Aprendizes.registrar_batalha(j.aprendizes[0], true, j.estabulo[1].uid)
	Aprendizes.devolver(j, j.estabulo[1].uid, 10)
	j.nivel = 38
	Aprendizes.candidatos(j, rng)
	j.salvar()
	var c := Jogador.carregar()
	_checar(c.aprendizes.size() == 1 and String(c.aprendizes[0].id) == "teo" and int(c.aprendizes[0].vitorias) == 1, "aprendiz salvo")
	_checar(c.aprendizes_candidatos.size() == 3, "candidatos salvos")
	_checar(int(c.emprestimo_espera.get(j.estabulo[1].uid, 0)) == 10 + 86400, "espera salva")
	# save antigo, sem os campos novos
	var d := j.to_dict()
	d.erase("aprendizes")
	d.erase("aprendizes_candidatos")
	d.erase("emprestimo_espera")
	var velho := Jogador.from_dict(d)
	_checar(velho.aprendizes.is_empty() and velho.aprendizes_candidatos.is_empty() and velho.emprestimo_espera.is_empty(), "save antigo abre com padrão")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))


func _times(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var a: Array[Mistico] = []
	var b: Array[Mistico] = []
	for id in ["brasalim", "gelino", "ventrilho"]:
		a.append(Mistico.criar(id, 20, r))
	for id in ["granitor", "marevoa", "fumarel"]:
		b.append(Mistico.criar(id, 20, r))
	for m in a + b:
		m.sortear_golpes(r)
	return [a, b]


func _batalha() -> void:
	var t := _times(11)
	var modo := Modos.modo("mago")
	var bs := BatalhaEstrategica.new(t[0], t[1], modo, 5, Dados.config_cartas.deck_inicial_teste, Modos.adversario("treinadora_vela").deck)
	var a := Aprendizes.novo("iris")
	var ref := Mistico.criar("brasalim", 20, rng)
	ref.sortear_golpes(rng)
	bs.adicionar_reforco(ref, Aprendizes.info_batalha(a))
	_checar(bs.time.size() == 4 and bs.proprios().size() == 3 and bs.eh_reforco(ref), "reforço entra no time")
	_checar(bs.casa.has(ref) and bs.quem_esta(bs.time, bs.casa[ref]) == ref, "reforço tem uma casa só dele")
	_checar(bs.duplas_de(ref).is_empty(), "reforço não faz golpe em dupla")
	bs.comecar()
	var vez_reforco := false
	var passos := 0
	while bs.pode_agir() and passos < 600:
		if bs.atual == ref:
			vez_reforco = true
		bs.acao_automatica()
		passos += 1
	_checar(not vez_reforco, "o jogador nunca controla o reforço")
	_checar(bs.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "a batalha termina")
	_checar(bs.cartas_reforco > 0 and bs.cartas_reforco <= int(ceil(bs.rodada / 3.0)), "Iniciante: 1 carta a cada 3 rodadas (%d em %d)" % [bs.cartas_reforco, bs.rodada])
	# todos os seus caem: derrota, mesmo com o reforço de pé
	var t2 := _times(12)
	var b2 := BatalhaEstrategica.new(t2[0], t2[1], {"cartas": false, "max_rodadas": 15}, 6)
	var r2 := Mistico.criar("brasalim", 20, rng)
	b2.adicionar_reforco(r2, Aprendizes.info_batalha(a))
	for m in t2[0]:
		if m != r2:
			m.hp = 0
	_checar(b2._verificar() and b2.estado == Batalha.Estado.DERROTA, "derrota quando os seus caem")


## Duelo com a Vela (as mesmas 100 batalhas) sem e com aprendiz Iniciante de reforço.
func _simular() -> void:
	var adv := Modos.adversario("treinadora_vela")
	var ids: Array = Dados.especies.keys()
	var res := {}
	for com_reforco in [false, true]:
		var v := 0
		var cartas := 0
		for i in 300:
			var r := RandomNumberGenerator.new()
			r.seed = 900 + i
			var nivel := r.randi_range(8, 25)
			var a: Array[Mistico] = []
			var b: Array[Mistico] = []
			for k in 3:
				a.append(Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], nivel, r))
				b.append(Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], maxi(3, nivel + int(adv.nivel_rel)), r))
				a[k].sortear_golpes(r)
				b[k].sortear_golpes(r)
			var m: Mistico = null
			if com_reforco:
				m = Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], nivel, r)
				m.sortear_golpes(r)
				Aprendizes.fortalecer(m, Aprendizes.novo("teo"))
				b.append(Aprendizes.extra_do_adversario(b, ids, r))  # o adversário também ganha um 4º
			var bs := BatalhaEstrategica.new(a, b, Modos.modo(String(adv.modo)), i, Dados.config_cartas.deck_inicial_teste, adv.deck)
			if com_reforco:
				if i == 0:
					_checar(bs.inimigos.size() == 4, "4 contra 4 com reforço")
				bs.adicionar_reforco(m, Aprendizes.info_batalha(Aprendizes.novo("teo")))
			bs.comecar()
			var passos := 0
			while bs.pode_agir() and passos < 600:
				bs.acao_automatica()
				passos += 1
			if bs.estado == Batalha.Estado.VITORIA:
				v += 1
			cartas += bs.cartas_reforco
		res[com_reforco] = v
		if com_reforco:
			print("Vela, 300 batalhas: sem reforço %d · com aprendiz Iniciante %d vitórias (%.1f cartas do aprendiz por batalha)" % [res[false], v, cartas / 300.0])
	_checar(res[true] >= res[false], "o reforço ajuda")


# ---------------------------------------------------------------- prints

func _prints() -> void:
	var j := _jogador(38)
	j.aprendizes_candidatos = ["iris", "nara", "luana"]
	Aprendizes.escolher(j, "iris")
	Aprendizes.emprestar(j, "iris", j.estabulo[0].uid, 0)
	Aprendizes.emprestar(j, "iris", j.estabulo[3].uid, 0)
	for i in 23:
		Aprendizes.registrar_batalha(j.aprendizes[0], i % 3 != 0, j.estabulo[0].uid)
	j.aprendizes_candidatos = ["otto", "moa", "bento"]
	var tela := TelaAprendizes.new()
	tela.jogador = j
	tela.modo_escolha = true
	root.add_child(tela)
	await _print("aprendizes_escolha")
	tela._escolher("otto")
	await _print("aprendizes_fichas")
	tela._abrir_seletor(Aprendizes.buscar(j, "otto"))
	await _print("aprendizes_emprestar")
	tela.queue_free()
	# formação da Arena com o reforço
	var t := _times(21)
	var a: Dictionary = j.aprendizes[0]
	var et := TelaEstrategica.new()
	et.jogador = j
	et.time_jogador = t[0]
	et.time_inimigo = t[1]
	et.modo = Modos.modo("mago")
	et.nome_adversario = "Treinadora Vela"
	et.deck_inimigo = Modos.adversario("treinadora_vela").deck
	et.reforco = Aprendizes.mistico_de_batalha(j, a, Aprendizes.escolher_mistico(j, a))
	et.reforco_info = Aprendizes.info_batalha(a)
	root.add_child(et)
	await _print("aprendizes_reforco_formacao")
	et.comecar_luta()
	for i in 900:
		if not et.tocando and et.batalha.pode_agir() and et.batalha.rodada >= 3:
			break
		if not et.tocando and et.batalha.pode_agir():
			et.jogar_automatico()
		await process_frame
	await _print("aprendizes_reforco_batalha")
	et.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
