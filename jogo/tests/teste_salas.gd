extends SceneTree
## Mobília das salas e curiosidades: nada fecha caminho, toda peça tem arte e frase, examinar conta e paga uma vez só.

var falhas := 0


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_salas.json"  # nunca toca no save real
	Dados.garantir()
	var n_salas := 0
	var pecas := {}
	for arq in DirAccess.get_files_at("res://data/mapas"):
		if not arq.begins_with("int_") or not arq.ends_with(".json"):
			continue
		n_salas += 1
		var id := arq.get_basename()
		var m := Mapa.carregar(id)
		# todo chão da sala é alcançável a partir da saída
		var fila: Array[Vector2i] = []
		var vistos := {}
		for k in m.portas:
			var xy: PackedStringArray = String(k).split(",")
			var p := Vector2i(int(xy[0]), int(xy[1]))
			fila.append(p)
			vistos[p] = true
		while not fila.is_empty():
			var a: Vector2i = fila.pop_back()
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var b: Vector2i = a + d
				if m.dentro(b) and not vistos.has(b) and m.passavel(b):
					vistos[b] = true
					fila.append(b)
		for alvos: Dictionary in [m.npcs, m.acoes]:
			for k in alvos:
				var xy: PackedStringArray = String(k).split(",")
				var p := Vector2i(int(xy[0]), int(xy[1]))
				var perto := false
				for d: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					perto = perto or vistos.has(p + d)
				_checar(perto, "%s: não dá para chegar em %s" % [id, k])
		for mv in m.moveis:
			_checar(ResourceLoader.exists("res://arte/mapa/%s.png" % mv.s), "%s: falta a arte %s" % [id, mv.s])
			var peca := Curiosidades.em(m, Vector2i(int(mv.x), int(mv.y)))
			if peca != "":
				pecas[peca] = true
			elif AcoesInterior.acao_em(m, Vector2i(int(mv.x), int(mv.y))).is_empty():
				_checar(false, "%s: %s não tem frase nem ação" % [id, mv.s])
		if id.begins_with("int_morada_"):
			_checar(m.moveis.size() >= 3, "%s: casa de morador com %d móveis" % [id, m.moveis.size()])
	_checar(n_salas > 100, "salas carregadas (%d)" % n_salas)
	_checar(pecas.size() == Curiosidades.total(), "toda frase tem uma peça em alguma sala (%d de %d)" % [pecas.size(), Curiosidades.total()])
	# examinar
	var j := Jogador.novo("Teste", "fogo", RandomNumberGenerator.new())
	var aco := j.inventario.aco_negro
	_checar(Curiosidades.dica(j, "vento_pipa") == "[E] Examinar", "peça nova não entrega o nome")
	_checar(String(Curiosidades.examinar(j, "vento_pipa")[0]).contains("Curiosidade nova"), "a primeira vez avisa")
	_checar(j.inventario.aco_negro == aco + 10 and int(j.diario.curiosidades) == 1, "a primeira vez paga e conta")
	_checar(not String(Curiosidades.examinar(j, "vento_pipa")[0]).contains("Curiosidade nova"), "a segunda só mostra a frase")
	_checar(j.inventario.aco_negro == aco + 10, "a segunda não paga")
	_checar(Curiosidades.dica(j, "vento_pipa").contains("Pipa"), "depois de vista mostra o nome")
	# no mundo, com a tecla E
	j.mundo["intro_feita"] = true
	j.mundo["tutorial_visto"] = true
	j.mundo.mapa = "int_morada_neve_2"
	j.mundo.x = 5
	j.mundo.y = 6
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 10:
		await process_frame
	var alvo: Dictionary = cena.mapa.moveis[0]
	var cel := Vector2i(int(alvo.x), int(alvo.y))
	_checar(cena._texto_dica(cel) == "[E] Examinar", "a dica aparece no móvel (%s)" % cena._texto_dica(cel))
	cena.interagir(cel)
	for i in 40:
		await process_frame
	_checar(int(j.diario.curiosidades) == 2, "apertar E no móvel conta")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/sala_curiosidade.png")
	# sair para a cidade e entrar de novo: a água do rio fica lá fora
	cena._entrar_mapa("reino_inicial", Vector2i(61, 40))
	for i in 5:
		await process_frame
	_checar(cena._agua_viva != null, "a cidade tem a água animada")
	cena._entrar_mapa("int_biblioteca_ozne", Vector2i(19, 14))
	for i in 5:
		await process_frame
	_checar(cena._agua_viva == null, "dentro do prédio não corre a água de fora")
	print("SALAS OK" if falhas == 0 else "SALAS: %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)
