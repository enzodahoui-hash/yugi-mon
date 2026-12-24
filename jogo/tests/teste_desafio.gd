extends SceneTree
## Desafio de verdade (pedido do dono, 23/12): as melhores coisas da Oficina pedem provas, não só Aço Negro, e a
## Essência Mística se ganha lutando. Confere também se toda prova pode ser cumprida e quanto tempo o topo pede.
## Rodar: godot --headless --path . --script res://tests/teste_desafio.gd   (com janela, salva os prints desafio_*)

var falhas := 0


func _checar(ok: bool, texto: String) -> void:
	if not ok:
		falhas += 1
		print("  FALHOU: ", texto)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_desafio.json"
	Dados.garantir()
	_provas()
	_mistica()
	await _tela()
	print("DESAFIO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j := Jogador.novo("Teste", "pedra", rng)
	j.nivel = 60
	j.inventario.aco_negro = 50000000
	j.inventario.essencia_mistica = 500000
	return j


func _provas() -> void:
	var j := _novo()
	var com := 0
	for r in Oficina.ramos():
		for n in r.nos:
			var l := Oficina.provas(j, String(n.id))
			com += 0 if l.is_empty() else 1
			if String(n.raridade) == "amarela":
				_checar(l.size() >= 2, "%s (lendário) pede pelo menos 2 provas" % n.id)
			for i in l.size():
				var p: Dictionary = n.provas[i]
				_checar(not l[i].ok, "%s não vem pronta num save novo: %s" % [n.id, p.texto])
				match String(p.tipo):  # metas que têm um máximo no jogo
					"insignias", "ligas":
						_checar(int(p.meta) <= 7, "%s: %s é possível" % [n.id, p.texto])
					"torres_reinos":
						_checar(int(p.meta) <= 8, "%s: %s é possível" % [n.id, p.texto])
					"mistico":
						_checar(int(p.meta) <= (4500 if String(p.arg) == "pm" else 50), "%s: %s é possível" % [n.id, p.texto])
	_checar(com >= 25, "a maioria dos nós pede prova (%d)" % com)
	# rico não compra o que não provou
	j.oficina.append("cabo_freixo")
	_checar(Oficina.motivo(j, "picareta_verde") == "Provas: 0 de 1 feitas.", "sem prova não compra: " + Oficina.motivo(j, "picareta_verde"))
	var antes := j.inventario.aco_negro
	_checar(Oficina.comprar(j, "picareta_verde") != "" and j.inventario.aco_negro == antes, "e não gasta nada")
	j.diario.vitorias = 40
	_checar(Oficina.comprar(j, "picareta_verde") == "", "com 40 vitórias compra")
	_checar(Oficina.provas(j, "picareta_verde")[0].ok, "a prova fica marcada")
	# a casa segue a mesma regra no construtor
	Casa.estado(j).nivel = 2
	_checar(Casa.pode_ampliar(j).contains("Concluir 10 missões (0 de 10)"), "construtor diz a prova: " + Casa.pode_ampliar(j))
	_checar(not Casa.ampliar(j), "construtor não amplia sem prova")
	j.diario.missoes_concluidas = 10
	_checar(Casa.ampliar(j) and Casa.nivel(j) == 3, "com as missões, amplia")
	# quem já tinha continua tendo
	j.oficina.append("picareta_amarela")
	_checar(Oficina.tem(j, "picareta_amarela"), "o que já foi comprado não some")


func _mistica() -> void:
	var j := _novo()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var time: Array[Mistico] = [j.time()[0]]
	var alvo := Mistico.criar(time[0].especie_id, 30, rng)
	var e := j.inventario.essencia_mistica
	var b := Batalha.new(time, alvo, [], 1)
	var txt := Sequencia.fim_de_batalha(j, b, "selvagem", true)
	_checar(j.inventario.essencia_mistica - e == 3 and String(txt[0]).contains("3 Essência Mística"), "selvagem nível 30 dá 3 e avisa: %s" % [txt])
	e = j.inventario.essencia_mistica
	Sequencia.fim_de_batalha(j, b, "selvagem", false)
	_checar(j.inventario.essencia_mistica == e, "derrota não dá")
	_checar(Talentos.essencia_vitoria(j, "duelo", 30) == 12 and Talentos.essencia_vitoria(j, "guardia", 30) == 7, "duelo 12, guardiã 7")
	# ginásio: guardiãs e a torre
	var id := String(Ginasios.torres_do_mapa("reino_inicial")[0].id)
	Ginasios.escolher_ordem(j, String(Ginasios.ordens()[0]))
	var tr := Ginasios.torre(j, id)
	var caidas: Array = tr.guardas.duplicate()
	for g in caidas:
		g.animo = 0.01
	var esperado := int(Talentos.cfg().essencia.torre)
	for g in caidas:
		esperado += Talentos.essencia_vitoria(j, "guardia", int(g.nivel))
	var r := Ginasios.fim_da_luta(j, id, caidas, time, true, rng)
	_checar(r.tomou and j.inventario.essencia_mistica - e == esperado, "tomar a torre dá %d (deu %d)" % [esperado, j.inventario.essencia_mistica - e])
	_checar(Conquistas.valor(j, {"tipo": "torres_reinos"}, {}) == 1 and Conquistas.valor(j, {"tipo": "torres"}, {}) == 1, "a torre conta nas provas")
	# uma hora de jogo variado x a Árvore Arcana cheia
	var hora := 10 * 6 + 12 * Talentos.essencia_vitoria(j, "selvagem", 45) + 4 * Talentos.essencia_vitoria(j, "duelo", 45) + 2 * 60 + 2 * (30 + 3 * Talentos.essencia_vitoria(j, "guardia", 45))
	var total := 0
	for tl in Talentos.cfg().nos:
		total += int(Talentos.no(tl).custo)
	print("  Mística: ~%d por hora jogando de tudo; Árvore Arcana inteira %.0f h" % [hora, float(total) / hora])
	_checar(float(total) / hora > 60.0 and float(total) / hora < 130.0, "a Árvore cheia é desafio, mas não é impossível")
	for ramo in Oficina.ramos():
		for n in ramo.nos:
			_checar(not n.has("essencia"), "%s custa só Aço" % n.id)


func _tela() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var j := _novo()
	j.nivel = 38
	j.inventario.aco_negro = 85695
	j.inventario.essencia_mistica = 11
	j.oficina.append_array(["cabo_freixo", "picareta_verde", "lamina_temperada"])
	j.diario.vitorias = 212
	j.diario["duelos_vencidos"] = 9
	j.raid["vencidas"] = 3
	Ginasios.estado(j).conquistas = 1
	for s in ["", "picareta_azul", "picareta_amarela", "sacola_selos"]:
		var t := TelaOficina.new()
		t.jogador = j
		t.size = Vector2(1280, 720)
		root.add_child(t)
		t.sel = s
		t._montar()
		for _i in 8:
			await process_frame
		root.get_texture().get_image().save_png("res://prints/desafio_%s.png" % (s if s != "" else "mural"))
		t.queue_free()
		await process_frame
