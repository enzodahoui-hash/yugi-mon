extends SceneTree
## Fase H8: batalha final com Ozne. A Torre abre no nível 50 (Arquimago); Ozne luta com o Heptarion e
## 2 lendárias; quando caem, o Grimorix entra para a última fase; vencer entrega o Grimorix (1 por save),
## a revanche dá recompensas menores, a derrota não tira nada. Simula 200 finais para o equilíbrio.
## Com vídeo, salva a porta fechada, a revelação, a confirmação, a formação na torre, o grimório se
## abrindo e a tela de fim da campanha.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_final.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 8808
	_dados()
	_batalha()
	_resultado()
	_save()
	_simular()
	if DisplayServer.get_name() != "headless" and has_method("_prints"):
		await call("_prints")
	print("FINAL %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _time(nivel: int, r: RandomNumberGenerator) -> Array[Mistico]:
	# o jogador leva formas finais raras ou épicas (as finais incomuns do lote 2 são mais fracas)
	var finais: Array = Raids.candidatos_chefe("final").filter(func(id): return Dados.especies[id].raridade in ["rara", "epica"])
	var t: Array[Mistico] = []
	for k in 3:
		var m := Mistico.criar(finais[r.randi_range(0, finais.size() - 1)], nivel, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _dados() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 49
	_checar(not Final.liberada(j), "nível 49: a torre continua fechada")
	j.nivel = 50
	_checar(Final.liberada(j), "nível 50: a torre abre")
	_checar(Final.nivel_ozne(30) == 50 and Final.nivel_ozne(60) == 60, "Ozne luta no nível do seu time (no mínimo 50)")
	var t := Final.time_ozne(50, rng)
	_checar(t.size() == 3 and t[0].especie_id == "heptarion", "Ozne leva o Heptarion")
	_checar(t[1].raridade == "lendaria" and t[2].raridade == "lendaria" and t[1].especie_id != t[2].especie_id, "e 2 lendárias diferentes")
	var g := Final.supremo_ozne(50, rng)
	_checar(g.especie_id == "grimorix" and "pagina_final" in Dados.especies.grimorix.golpes, "o Grimorix e a Página Final")
	_checar(ResourceLoader.exists("res://arte/interiores/int_torre_ozne.png"), "fundo da torre existe")


func _batalha() -> void:
	var b := Final.criar_batalha(_time(50, rng), 50, rng, Dados.config_cartas.deck_inicial_teste, 1)
	var entrou := []
	b.grimorio_aberto.connect(func(s): entrou.append(s))
	b.comecar()
	for m in b.inimigos.duplicate():
		m.hp = 0
	b._verificar()
	_checar(b.fase == 2 and entrou.size() == 1 and b.supremo in b.inimigos, "os 3 caem: o Grimorix entra")
	_checar(b.estado != Batalha.Estado.VITORIA and b.supremo.hp == b.supremo.hp_max, "ainda não é vitória; ele entra com vida cheia")
	_checar(b.casa[b.supremo] == Vector2i(1, 1), "no meio do lado de Ozne")
	b.supremo.hp = 0
	b._verificar()
	_checar(b.estado == Batalha.Estado.VITORIA, "derrubar o Grimorix vence")
	var b2 := Final.criar_batalha(_time(50, rng), 50, rng, [], 2)
	b2.comecar()
	b2._fim_por_tempo()
	_checar(b2.estado == Batalha.Estado.DERROTA, "acabaram as rodadas: Ozne vence")


func _vitoria(j: Jogador) -> Dictionary:
	var t := j.time()
	var b := Final.criar_batalha(t, 50, rng, [], 3)
	b.estado = Batalha.Estado.VITORIA
	return Final.aplicar_resultado(j, b, t, rng)


func _resultado() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 50
	var n0 := j.estabulo.size()
	var aco := j.inventario.aco_negro
	var r := _vitoria(j)
	_checar(r.primeira and r.grimorix != null and j.estabulo.size() == n0 + 1, "1ª vitória: o Grimorix vem para o estábulo")
	_checar(Final.vencida(j) and Final.tem_grimorix(j), "Ozne vencido e Grimorix recebido")
	_checar(j.inventario.aco_negro - aco == int(Final.dados().recompensas.aco_negro), "recompensa grande na 1ª vez")
	aco = j.inventario.aco_negro
	var r2 := _vitoria(j)
	_checar(not r2.primeira and r2.grimorix == null and j.estabulo.size() == n0 + 1, "revanche: sem 2º Grimorix")
	_checar(j.inventario.aco_negro - aco == int(Final.dados().revanche.aco_semana), "1ª revanche da semana vale o prêmio grande")
	aco = j.inventario.aco_negro
	_vitoria(j)
	_checar(j.inventario.aco_negro - aco == int(Final.dados().revanche.aco_negro), "as outras revanches da semana dão a recompensa menor")
	# derrota não tira nada
	var j2 := Jogador.novo("Teste", "agua", rng)
	j2.nivel = 50
	var b := Final.criar_batalha(j2.time(), 50, rng, [], 4)
	b.estado = Batalha.Estado.DERROTA
	var n2 := j2.estabulo.size()
	var a2 := j2.inventario.aco_negro
	var r3 := Final.aplicar_resultado(j2, b, j2.time(), rng)
	_checar(r3.grimorix == null and j2.estabulo.size() == n2 and j2.inventario.aco_negro == a2 and not Final.vencida(j2), "derrota não tira nem dá nada")


func _save() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 50
	_vitoria(j)
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Final.vencida(j2) and Final.tem_grimorix(j2), "o save guarda a final vencida e o Grimorix")
	var antigo := j.to_dict()
	(antigo.mundo as Dictionary).erase("ozne_vencido")
	(antigo.mundo as Dictionary).erase("grimorix_recebido")
	(antigo.mundo as Dictionary).erase("ozne_revelado")
	var j3 := Jogador.from_dict(antigo)
	_checar(not Final.vencida(j3), "save antigo: final ainda não vencida")
	_checar(Final.tem_grimorix(j3), "save antigo com Grimorix no estábulo: não ganha outro")


## Jogador automático com 3 formas finais no nível 50, sem aprendizes.
func _simular() -> void:
	var v := 0
	var f2 := 0
	var rod := 0
	for i in 200:
		var r := RandomNumberGenerator.new()
		r.seed = 5000 + i
		var b := Final.criar_batalha(_time(50, r), Final.nivel_ozne(50), r, Dados.config_cartas.deck_inicial_teste, i)
		b.jogar_ate_o_fim()
		if b.estado == Batalha.Estado.VITORIA:
			v += 1
		if b.fase == 2:
			f2 += 1
		rod += b.rodada
	print("Final com Ozne, 200 batalhas (3 formas finais nv 50): vitória %.0f%% · chegou ao Grimorix %.0f%% · %.1f rodadas" % [v / 2.0, f2 / 2.0, rod / 200.0])
	_checar(v > 40 and v < 120, "a final é difícil, mas dá para vencer")


func _prints() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 50
	j.estabulo.clear()
	j.time_ids.clear()
	for id in ["brasoberano", "glaciomar", "silvanteon"]:
		var m := Mistico.criar(id, 50, rng)
		m.sortear_golpes(rng)
		j.adicionar_mistico(m)
		j.time_ids.append(m.uid)
	var mapa := Mapa.carregar("reino_inicial")
	var porta: Vector2i = mapa.encontrar("m")[0]
	j.mundo.mapa = "reino_inicial"
	j.mundo.x = porta.x
	j.mundo.y = porta.y + 1
	j.mundo.tutorial_visto = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 10:
		await process_frame
	cena.revelado.fill(1)
	cena.direcao = Vector2i.UP
	# a revelação (1ª fala com a imagem da torre ao fundo)
	cena._porta_torre()
	for i in 40:
		await process_frame
	await _print("final_revelacao")
	cena.camada_modal.get_children().map(func(c): c.queue_free())
	cena.bloqueado = false
	cena.queue_free()
	# a batalha: formação na torre, o grimório se abrindo
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = j.time()
	tela.time_inimigo = Final.time_ozne(50, rng)
	tela.final_supremo = Final.supremo_ozne(50, rng)
	tela.modo = Final.modo()
	tela.nome_adversario = "Ozne"
	tela.deck_inimigo = Final.dados().deck
	tela.fundo_caminho = "res://arte/interiores/int_torre_ozne.png"
	root.add_child(tela)
	await _print("final_formacao")
	tela.comecar_luta()
	var b: BatalhaFinal = tela.batalha
	for i in 120:
		await process_frame
	for m in b.inimigos.duplicate():
		m.hp = 1
	var banner := false
	for i in 4000:
		if tela.combo_na_tela and b.fase == 2 and not banner:
			banner = true
			await _print("final_grimorio")
		if b.fase == 2 and banner and not tela.tocando:
			break
		if not tela.tocando and b.pode_agir():
			tela.jogar_automatico()
		await process_frame
	_checar(banner, "a tela mostra 'O grimório se abre'")
	for i in 20:
		await process_frame
	await _print("final_grimorix_em_campo")
	tela.queue_free()
	# a tela de fim da campanha
	var cena2: Control = load("res://scenes/mundo.tscn").instantiate()
	cena2.jogador = j
	cena2.entrada_real = false
	cena2._vaga_apresentada = true
	root.add_child(cena2)
	for i in 10:
		await process_frame
	cena2._tela_fim(Final.supremo_ozne(50, rng))
	await _print("final_fim")
	cena2.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
