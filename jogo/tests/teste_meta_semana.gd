extends SceneTree
## Meta da semana: 9 metas em 3 trilhas, escolha de 1 prêmio no domingo, escolha guardada, 7 selos e a
## criatura rara. Com vídeo, salva prints da aba na Rotina.

const SEG := 1797811200  # segunda-feira
var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_meta_semana.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 12
	_regras()
	_selos()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("META DA SEMANA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(nivel: int) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	j.diario.capturas = 500  # o que já tinha antes da semana não conta
	return j


func _regras() -> void:
	var t := SEG + 3600 * 12
	var dom := t + 6 * 86400
	for tr in MetaSemana.trilhas():
		_ok((tr.metas as Array).size() == 3 and (tr.niveis as Array).size() == 3, "%s tem 3 metas e 3 prêmios" % tr.nome)
		for lista in tr.niveis + tr.get("niveis_sem_bau", []):
			for it in lista:
				var id := String(it[0])
				_ok(id in ["aco", "escolha_raro"] or id.begins_with("espirito_") or id.begins_with("ovo_") or Dados.itens.has(id), "o prêmio %s existe" % id)
	var j := _novo(30)
	_ok(MetaSemana.niveis(j, t) == [0, 0, 0], "a semana começa zerada")
	j.diario.capturas += 40
	_ok(MetaSemana.niveis(j, t) == [1, 0, 0], "40 capturas: 1 meta de Explorar")
	for id in ["reino_inicial", "reino_fogo", "reino_agua", "reino_fogo", "reino_neve"]:
		MetaSemana.visitar(j, id, t)
	j.diario["totens_girados"] = 15
	_ok(MetaSemana.niveis(j, t) == [3, 0, 0], "15 totens e 3 reinos diferentes completam a trilha")
	_ok(not MetaSemana.pode_escolher(j, t) and MetaSemana.escolher(j, 0, t).is_empty(), "antes do domingo não dá para escolher")
	_ok(MetaSemana.pode_escolher(j, dom), "no domingo dá")
	_ok(MetaSemana.escolher(j, 1, dom).is_empty(), "trilha sem meta feita não paga")
	_ok(MetaSemana.escolher(j, 0, dom) == [["tesouro_grimorio", 1.0]] and j.inventario.quantidade("tesouro_grimorio") == 1, "3 metas de Explorar: Baú do Grimório")
	_ok(not MetaSemana.pode_escolher(j, dom) and MetaSemana.escolher(j, 0, dom).is_empty(), "só 1 prêmio por semana")
	_ok(MetaSemana.niveis(j, dom + 86400) == [0, 0, 0] and not MetaSemana.tem_guardada(j, dom + 86400), "segunda-feira: metas novas, nada guardado")
	# semana sem escolha: fica guardada, junto com a nova
	var t2 := dom + 86400
	j.diario["circuito_series"] = 3
	j.raid["vencidas"] = 2
	Ginasios.estado(j)["conquistas"] = 3
	_ok(MetaSemana.niveis(j, t2) == [0, 3, 0], "séries, raids e torres completam Lutar")
	var t3 := t2 + 9 * 86400
	_ok(MetaSemana.tem_guardada(j, t3) and MetaSemana.pode_escolher(j, t3) and MetaSemana.niveis(j, t3) == [0, 3, 0], "quem esquece de escolher escolhe depois")
	var ops := MetaSemana.espiritos_da_escolha(j, t3)
	_ok(ops.size() == 3 and ops == MetaSemana.espiritos_da_escolha(j, t3) and ops.all(func(x): return Espiritos.dados(x).raridade == "raro"), "3 espíritos raros, sempre os mesmos")
	_ok(MetaSemana.escolher(j, 1, t3).is_empty() and MetaSemana.escolher(j, 1, t3, "fagulhim").is_empty(), "é preciso dizer qual espírito")
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(not MetaSemana.escolher(j, 1, t3, ops[1]).is_empty() and j.espiritos.has(ops[1]), "o espírito escolhido entra na coleção (depois de salvar e abrir)")
	_ok(not MetaSemana.tem_guardada(j, t3) and MetaSemana.niveis(j, t3) == [0, 0, 0], "a guardada sai da frente e a semana atual aparece")
	# as 9 prontas liberam antes do domingo; novato tem metas que ele consegue fazer
	var n := _novo(5)
	var e := MetaSemana.estado(n, t)
	for tr in MetaSemana.trilhas():
		for m in tr.metas:
			var x := MetaSemana.meta(m, e)
			_ok(not String(x.conta) in ["series", "raids", "reinos", "fusoes"], "nível 5 não recebe a meta %s" % x.texto)
	n.nivel = 25
	_ok(int(MetaSemana.estado(n, t).nivel) == 5, "a meta não muda no meio da semana")
	n.nivel = 5
	n.diario.capturas += 40
	n.diario["totens_girados"] = 15
	n.diario["casas_andadas"] = 4000
	n.diario["vitorias"] = 25
	n.diario["duelos_vencidos"] = 6
	Ginasios.estado(n)["conquistas"] = 3
	n.diario["evolucoes"] = {"brasarion": 3}
	n.diario["ovos_chocados"] = 2
	n.diario["missoes_concluidas"] = 3
	_ok(MetaSemana.niveis(n, t) == [3, 3, 3] and MetaSemana.pode_escolher(n, t), "as 9 prontas liberam a escolha antes do domingo")
	var aco := n.inventario.aco_negro
	_ok(not MetaSemana.escolher(n, 1, t).is_empty() and n.inventario.aco_negro == aco + 15000, "sem Espíritos ainda (nível 5), Lutar paga em Aço")


func _selos() -> void:
	var j := _novo(30)
	var t := SEG + 3600 * 12
	_ok(not MetaSemana.carimbar(j, t), "sem desafio feito não há selo")
	for k in 7:
		var dia := t + k * 3 * 86400  # pulando dias
		Rotina.desafios(j, dia)[0].feito = true
		_ok(MetaSemana.carimbar(j, dia) and not MetaSemana.carimbar(j, dia), "1 selo por dia (%d)" % (k + 1))
	var fim := t + 18 * 86400
	_ok(MetaSemana.pode_chamar(j, fim), "7 selos chamam a criatura rara, mesmo pulando dias")
	for k in 40:
		MetaSemana.estado(j, fim).selos = 7
		var id := MetaSemana.chamar(j, [] if k % 2 == 0 else Mapa.carregar("reino_fogo").especies_selvagens, rng, fim)
		_ok(String(Dados.especies[id].raridade) in ["rara", "epica"] and ResourceLoader.exists("res://arte/criaturas/%s.png" % id) and not bool(Dados.especies[id].get("arte_pendente", false)), "%s é rara e tem arte aprovada" % id)
	_ok(int(MetaSemana.estado(j, fim).selos) == 0 and MetaSemana.chamar(j, [], rng, fim) == "", "os selos são gastos")


func _foto(nome: String) -> void:
	await create_timer(0.35).timeout
	await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _prints() -> void:
	var j := _novo(30)
	var t := SEG + 3600 * 12
	MetaSemana.estado(j, t)
	j.diario.capturas += 40
	j.diario["totens_girados"] = 9
	MetaSemana.visitar(j, "reino_fogo", t)
	j.diario["circuito_series"] = 3
	j.raid["vencidas"] = 2
	Ginasios.estado(j)["conquistas"] = 3
	j.diario["evolucoes"] = {"brasarion": 3}
	j.diario["ovos_chocados"] = 2
	MetaSemana.estado(j, t).selos = 4
	var tela := TelaRotina.new()
	tela.jogador = j
	tela.t_agora = t
	root.add_child(tela)
	await _foto("rotina_hoje")
	(tela.abas.semana as Button).pressed.emit()
	await _foto("meta_semana")
	_ok(tela.botoes_meta.slice(0, 3).all(func(b): return b.disabled), "antes do domingo os botões esperam")
	tela.t_agora = t + 6 * 86400
	MetaSemana.estado(j, tela.t_agora).selos = 7
	tela._montar()
	await _foto("meta_semana_domingo")
	_ok(tela.botoes_meta.all(func(b): return not b.disabled), "no domingo os 3 prêmios e a criatura rara estão livres")
	(tela.botoes_meta[1] as Button).pressed.emit()
	await _foto("meta_semana_espirito")
	var antes := j.espiritos.size()
	(tela.painel_espirito.find_child("quero_1", true, false) as Button).pressed.emit()
	await _foto("meta_semana_ganhou")
	_ok(j.espiritos.size() > antes and tela.botoes_meta.slice(0, 3).all(func(b): return b.disabled), "escolher entrega e fecha a semana")
	var chamou := [false]
	tela.chamar_rara.connect(func(): chamou[0] = true)
	(tela.botoes_meta[3] as Button).pressed.emit()
	_ok(chamou[0], "o botão dos selos chama a criatura")
	tela.queue_free()
