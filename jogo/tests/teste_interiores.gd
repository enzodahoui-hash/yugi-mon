extends SceneTree
## Fase I: interiores. Para cada sala gerada (data/mapas/int_*.json): todo o chão é alcançável a partir
## da entrada, toda porta leva a um mapa que existe e cai num lugar andável, as ações e as pessoas ficam
## de frente para chão livre e os móveis têm arte (ou o provisório). Confere as regras da escola
## (aulas, prova, insígnia, ranking, alquimia), a Liga, as lojas e que um save antigo (sem os campos
## novos) abre. Com vídeo, salva prints de cada tipo de sala.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_interiores.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 4242
	_salas()
	_entradas_do_mundo()
	_escola()
	_alquimia()
	_lojas()
	_save()
	if has_method("_extra"):
		call("_extra")
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("INTERIORES %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


static func ids_salas() -> Array:
	var r: Array = []
	for f in DirAccess.get_files_at("res://data/mapas"):
		if f.begins_with("int_") and f.ends_with(".json"):
			r.append(f.get_basename())
	r.sort()
	return r


## Células andáveis alcançáveis a partir de "inicio" (portas contam como andáveis, mas não se atravessa).
func _alcance(m: Mapa, inicio: Vector2i) -> Dictionary:
	var visto := {inicio: true}
	var fila: Array[Vector2i] = [inicio]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		if not m.porta_em(c).is_empty() and c != inicio:
			continue
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if visto.has(n) or not m.dentro(n):
				continue
			if m.passavel(n) or not m.porta_em(n).is_empty():
				visto[n] = true
				fila.append(n)
	return visto


func _salas() -> void:
	var ids := ids_salas()
	_checar(ids.size() >= 49, "há salas geradas (%d)" % ids.size())
	for id in ids:
		var m := Mapa.carregar(id)
		_checar(m != null and not m.exterior, "%s carrega como interior" % id)
		if m == null:
			continue
		_checar(m.casca != "", "%s tem casca" % id)
		# a saída (primeira porta da borda de baixo) e o lugar onde se chega
		var saida := Vector2i(-1, -1)
		for k in m.portas:
			var pk: PackedStringArray = String(k).split(",")
			var c := Vector2i(int(pk[0]), int(pk[1]))
			if c.y == m.altura - 1:
				saida = c
			var p: Dictionary = m.portas[k]
			var destino := Mapa.carregar(String(p.mapa))
			_checar(destino != null, "%s: porta %s leva a %s, que existe" % [id, k, p.mapa])
			if destino:
				var cel := Vector2i(int(p.x), int(p.y))
				_checar(destino.passavel(cel) and destino.porta_em(cel).is_empty(), "%s: porta %s chega em chão livre de %s %s" % [id, k, p.mapa, cel])
		_checar(saida != Vector2i(-1, -1), "%s tem saída embaixo" % id)
		if saida == Vector2i(-1, -1):
			continue
		var alc := _alcance(m, saida + Vector2i.UP)
		var soltos := 0
		for y in m.altura:
			for x in m.largura:
				var c := Vector2i(x, y)
				if (m.passavel(c) or not m.porta_em(c).is_empty()) and not alc.has(c):
					soltos += 1
		_checar(soltos == 0, "%s: todo o chão e as portas se alcançam da entrada (%d soltos)" % [id, soltos])
		# ações e pessoas: dá para ficar de frente a partir de chão alcançável
		var alvos: Array = m.acoes.keys()
		alvos.append_array(m.npcs.keys())
		for k in alvos:
			var pk: PackedStringArray = String(k).split(",")
			var c := Vector2i(int(pk[0]), int(pk[1]))
			var tem_frente := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if alc.has(c + d) and m.passavel(c + d):
					tem_frente = true
			_checar(tem_frente, "%s: dá para interagir com %s" % [id, k])
		for mv in m.moveis:
			_checar(int(mv.get("w", 0)) >= 1, "%s: móvel %s tem pegada" % [id, mv.s])


func _entradas_do_mundo() -> void:
	for tema in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var m := Mapa.carregar("reino_" + tema)
		var p := m.porta_em(Vector2i(35, 13))
		_checar(String(p.get("mapa", "")) == "int_escola_%s_saguao" % tema, "a escola de %s leva ao saguão" % tema)
		_checar(Interiores.escola(tema).get("aulas", []).size() == 3, "%s: 3 aulas" % tema)


func _escola() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	_checar(not Escola.pode_prova(j, "fogo"), "prova trancada sem aulas")
	for i in 3:
		Escola.recompensar_aula(j, "fogo", i, rng)
	_checar(Escola.aulas_feitas(j, "fogo") == 3 and Escola.pode_prova(j, "fogo"), "3 aulas abrem a prova")
	var aco := j.inventario.aco_negro
	var txt := Escola.recompensar_prova(j, "fogo", rng)
	_checar(Escola.tem_insignia(j, "fogo") and "fogo" in j.reinos_conquistados, "a prova dá a Insígnia do Reino")
	_checar(j.inventario.aco_negro == aco + 5000 and txt.size() >= 2, "e Aço Negro")
	Escola.recompensar_prova(j, "fogo", rng)
	_checar(j.insignias.count("fogo") == 1, "a revanche não repete a insígnia")
	_checar(Escola.carta_do_elemento("fogo", true, rng) != "", "há carta suprema de Fogo")
	Escola.registrar_duelo_aluno(j, "fogo")
	var r := Escola.ranking(j, "fogo")
	_checar(r.size() == 4 and r[r.size() - 1].get("voce", false), "ranking: com 1 vitória você é o último")
	for k in 8:
		Escola.registrar_duelo_aluno(j, "fogo")
	_checar(Escola.ranking(j, "fogo")[0].get("voce", false), "com 9 vitórias você lidera")
	j.nivel = 20
	var time := Escola.montar_time(Interiores.escola("fogo").aulas[0].especies, 12, 2, rng)
	_checar(time.size() == 2 and time[0].nivel == 12, "times de NPC no nível pedido")


func _alquimia() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var r: Dictionary = Interiores.receitas()[0]
	_checar(not Escola.pode_fazer(j, r) or j.inventario.quantidade("erva_cura") >= 3, "receita exige ingredientes")
	j.inventario.adicionar("erva_cura", 3)
	var antes := j.inventario.quantidade(String(r.resultado))
	_checar(Escola.fazer(j, r), "faz a receita com os ingredientes")
	_checar(j.inventario.quantidade(String(r.resultado)) == antes + int(r.qtd) and j.inventario.quantidade("erva_cura") == 0, "gasta e entrega")
	for rc in Interiores.receitas():
		_checar(Dados.itens.has(String(rc.resultado)), "receita de item que existe: %s" % rc.resultado)
		for it in rc.ingredientes:
			_checar(Dados.itens.has(String(it)), "ingrediente existe: %s" % it)


func _lojas() -> void:
	for id in Interiores.dados().get("lojas", {}):
		for it in Interiores.loja(id).get("itens", {}):
			_checar(Dados.itens.has(String(it)), "loja %s vende item que existe: %s" % [id, it])


func _save() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var d: Dictionary = j.to_dict()
	for campo in ["insignias", "aulas_feitas", "duelos_escola", "liga", "museu"]:
		_checar(d.has(campo), "o save grava %s" % campo)
		d.erase(campo)
	var j2: Jogador = Jogador.from_dict(d)
	_checar(j2 != null and j2.insignias.is_empty() and j2.aulas_feitas.is_empty() and j2.liga.is_empty(), "save antigo abre com os campos vazios")
	j.insignias.append("agua")
	j.aulas_feitas["agua"] = [0, 1]
	var j3: Jogador = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(j3.insignias == ["agua"] and Escola.aulas_feitas(j3, "agua") == 2, "insígnias e aulas voltam do save")


# ---------------------------------------------------------------- prints

func _prints() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 20
	j.mundo.tutorial_visto = true
	var salas: Array = [["int_escola_fogo_saguao", Vector2i(19, 14), "interior_escola_saguao"], ["int_escola_fogo_sala", Vector2i(12, 8), "interior_escola_sala"],
		["int_escola_fogo_patio", Vector2i(19, 15), "interior_escola_patio"], ["int_escola_neve_sala", Vector2i(12, 9), "interior_escola_neve_sala"]]
	if has_method("_salas_print"):
		salas.append_array(call("_salas_print"))
	for s in salas:
		j.mundo.mapa = s[0]
		j.mundo.x = s[1].x
		j.mundo.y = s[1].y
		var cena: Control = load("res://scenes/mundo.tscn").instantiate()
		cena.jogador = j
		cena.entrada_real = false
		cena._vaga_apresentada = true
		root.add_child(cena)
		for i in 10:
			await process_frame
		cena.direcao = Vector2i.UP
		await _print(s[2])
		cena.queue_free()
		await process_frame
	# entrada da escola no mundo, com a plaquinha
	j.mundo.mapa = "reino_fogo"
	j.mundo.x = 35
	j.mundo.y = 15
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	for i in 10:
		await process_frame
	mundo.revelado.fill(1)
	mundo.direcao = Vector2i.UP
	await _print("interior_entrada_mundo")
	mundo.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


# ---------------------------------------------------------------- I3 a I8

func _extra() -> void:
	# portas das capitais e da Cidade de Ozne
	for tema in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var m := Mapa.carregar("reino_" + tema)
		_checar(String(m.porta_em(Vector2i(30, 30)).get("mapa", "")) == "int_ginasio_" + tema, "%s: ginásio na casa x=30" % tema)
		_checar(String(m.porta_em(Vector2i(41, 30)).get("mapa", "")) == "int_fendas_" + tema, "%s: santuário das fendas na x=41" % tema)
		_checar(String(m.porta_em(Vector2i(46, 30)).get("mapa", "")) == "int_cura_" + tema, "%s: santuário de cura na x=46" % tema)
		var lg := Interiores.liga(tema)
		_checar((lg.magos as Array).size() == 5 and (lg.niveis as Array).size() == 5, "%s: Liga com 5 magos" % tema)
		for c in lg.deck:
			_checar(Dados.cartas.has(String(c)), "%s: carta do deck da Liga existe (%s)" % [tema, c])
		_checar((lg.especies as Array).size() >= 3, "%s: espécies da Liga" % tema)
	var oz := Mapa.carregar("reino_inicial")
	for par in [[Vector2i(61, 44), "int_mercado_ozne"], [Vector2i(42, 58), "int_museu_ozne"], [Vector2i(33, 43), "int_cartas_ozne"],
			[Vector2i(34, 39), "int_guilda_ozne"], [Vector2i(87, 39), "int_mina_ozne_1"], [Vector2i(44, 11), "int_covil_1"], [Vector2i(55, 38), "int_torre"]]:
		_checar(String(oz.porta_em(par[0]).get("mapa", "")) == par[1], "Ozne: %s leva a %s" % [par[0], par[1]])
	_checar(oz.porta_em(Vector2i(45, 39)).get("mapa", "") == "casa_jogador_1", "a porta de casa continua no mesmo lugar (Cabana, Fase M)")
	_checar(String(Mapa.carregar("reino_pedra").porta_em(Vector2i(58, 50)).get("mapa", "")) == "int_mina_pedra_1", "Pedra: mina profunda")
	# portas com condição
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 10
	var tav := oz.porta_em(Vector2i(34, 39))
	_checar(not AcoesInterior.porta_liberada(j, tav), "Salão da Guilda fechado antes do nível 11")
	j.nivel = 11
	_checar(AcoesInterior.porta_liberada(j, tav), "e aberta no 11")
	_checar(String(Mapa.carregar("int_guilda_ozne").porta_em(Vector2i(33, 5)).get("mapa", "")) == "int_taverna_ozne", "a Taverna fica pela porta de dentro do Salão")
	_checar(not AcoesInterior.porta_liberada(j, oz.porta_em(Vector2i(55, 38))), "a torre pede o nível 50")
	var c1 := Mapa.carregar("int_covil_1")
	var avancar := c1.porta_em(Vector2i(19, 5))
	j.nivel = 30
	_checar(not AcoesInterior.porta_liberada(j, avancar), "covil: passagem trancada com soldados de pé")
	j.mundo["covil_vencidos"] = ["e0", "e1"]
	_checar(AcoesInterior.porta_liberada(j, avancar), "covil: vencidos os 2 soldados, a passagem abre")
	_checar(not AcoesInterior.porta_liberada(j, Mapa.carregar("int_covil_2").porta_em(Vector2i(19, 5))), "a 2ª sala ainda está trancada")
	# mina: pedras em cada andar, mais fundo = mais escuro e pedras melhores
	var esc_ant := 0.0
	for a in [1, 2, 3]:
		var mm := Mapa.carregar("int_mina_ozne_%d" % a)
		var n := 0
		for letra in ["w", "v", "8", "9", "0"]:
			n += mm.encontrar(letra).size()
		_checar(n >= 10 and mm.escuro, "mina %dº andar: pedras e escuro" % a)
		_checar(mm.escuridao > esc_ant, "mina %dº andar mais escura que o de cima" % a)
		esc_ant = mm.escuridao
	_checar(Mapa.carregar("int_mina_ozne_3").encontrar("0").size() > 0 and Mapa.carregar("int_mina_ozne_1").encontrar("0").is_empty(), "pedra amarela só no fundo")
	# Liga: semana e o save
	j.liga["fogo"] = {"vencida": true, "semana": AcoesInterior.semana(), "melhor": 5}
	var j2: Jogador = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(j2.liga.fogo.vencida and int(j2.liga.fogo.melhor) == 5, "a Liga volta do save")
	_checar(Interiores.loja("loja_moveis").get("itens", {}).is_empty(), "loja de móveis diz em breve (sem itens falsos)")


func _salas_print() -> Array:
	return [["int_ginasio_fogo", Vector2i(19, 12), "interior_ginasio"], ["int_fendas_fogo", Vector2i(19, 14), "interior_fendas"],
		["int_mercado_ozne", Vector2i(12, 9), "interior_mercado"], ["int_ferreiro_fogo", Vector2i(12, 10), "interior_ferreiro"],
		["int_alquimista_agua", Vector2i(12, 10), "interior_alquimista"], ["int_cartas_ozne", Vector2i(12, 10), "interior_cartas"],
		["int_moveis_vento", Vector2i(12, 10), "interior_moveis"], ["int_joalheria_pedra", Vector2i(12, 10), "interior_joalheria"],
		["int_cura_fogo", Vector2i(12, 9), "interior_cura"], ["int_creche_floresta", Vector2i(12, 10), "interior_creche"],
		["int_museu_ozne", Vector2i(19, 12), "interior_museu"], ["int_observatorio_neve", Vector2i(12, 10), "interior_observatorio"],
		["int_taverna_ozne", Vector2i(12, 9), "interior_taverna"], ["int_mina_ozne_1", Vector2i(19, 11), "interior_mina_1"],
		["int_mina_ozne_3", Vector2i(19, 11), "interior_mina_3"], ["int_covil_3", Vector2i(19, 14), "interior_covil"],
		["int_torre", Vector2i(19, 14), "interior_torre"]]
