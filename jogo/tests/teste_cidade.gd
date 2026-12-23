extends SceneTree
## Chão pintado (em dia com cada mapa), letreiros, minimapa e Painel da Cidade nos 8 mapas de fora.

const MAPAS := ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_neve", "reino_pantano", "reino_vento", "reino_pedra"]


## Toda versão nítida mede exatamente 3x a peça que diz o tamanho no mapa; as peças de fora têm a sua.
func _arte_nitida() -> void:
	var n := 0
	for arq in ResourceLoader.list_directory("res://arte/mapa/"):
		if arq.begins_with("torre_") and arq.get_slice("_", 2) in ["corpo", "nucleo", "pano", "luz", "pas"]:
			continue  # camadas da torre viva: só existem nítidas (o teste_ginasios confere)
		if arq.ends_with("_hd.png"):
			var hd: Texture2D = load("res://arte/mapa/" + arq)
			var base: Texture2D = load("res://arte/mapa/" + arq.replace("_hd.png", ".png"))
			assert(hd.get_size() == base.get_size() * 3.0, arq)
			n += 1
	var pecas := ["fonte", "estatua", "estatua_1", "poste", "banco", "poco", "barris", "placa", "portao", "pilar", "pilar_quebrado", "rocha", "arbusto", "arbusto_vazio"]
	for k in 3:
		pecas.append_array(["barraca_%d" % k, "pinheiro_%d" % k])
	for k in 5:
		pecas.append_array(["arvore_%d" % k, "casa_jogador_%d" % (k + 1), "pedra_%s" % ["branca", "verde", "azul", "amarela", "vermelha"][k]])
	for k in 16:
		pecas.append("cerca_%d" % k)
	for p in pecas:
		assert(ResourceLoader.exists("res://arte/mapa/%s_hd.png" % p), "falta a versão nítida de " + p)
	print("%d peças nítidas" % n)


## Cada pedaço de cerca aponta para as cercas vizinhas, e só para elas.
func _cercas(mundo, id: String) -> void:
	for o in mundo._objetos:
		if o.tipo != "f":
			continue
		var liga := 0
		var v := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		for i in 4:
			if mundo.mapa.dentro(o.cel + v[i]) and mundo.mapa.tile(o.cel + v[i]) == "f":
				liga |= 1 << i
		assert(o.tex.resource_path.get_file() == "cerca_%d_hd.png" % liga, "%s: cerca solta em %s" % [id, o.cel])


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	Jogador.caminho_save = "user://teste_save_cidade.json"
	Config.caminho = "user://teste_config_cidade.cfg"
	Dados.garantir()
	Festas.desligada = true
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/mapa/chao/indice.json"))
	for id in MAPAS:
		var m := Mapa.carregar(id)
		assert(String(indice.get(id, "")) == m.digital, "chão velho em %s: rode ferramentas/gerar_chao_pintado.py" % id)
		var tam := Vector2(m.largura, m.altura)
		assert((load("res://arte/mapa/chao/%s.png" % id) as Texture2D).get_size() == tam * 16.0)
		assert((load("res://arte/mapa/chao/%s_agua.png" % id) as Texture2D).get_size() == tam * 32.0)
		assert((load("res://arte/mapa/chao/%s_mini.png" % id) as Texture2D).get_size() == tam)
		# lugares: cada um com nome, serventia, símbolo e porta alcançável a partir da chegada
		var tipos := {}
		for l in Lugares.da_cidade(m):
			assert(String(l.nome) != "" and not l.portas.is_empty(), "%s sem nome em %s" % [l.tipo, id])
			if l.tipo == "morada":
				continue
			assert(not tipos.has(l.tipo), "%s repetido em %s" % [l.tipo, id])
			tipos[l.tipo] = true
			assert(String(l.faz) != "", l.tipo)
			assert(ResourceLoader.exists("res://arte/mapa/lugar_%s.png" % l.tipo), l.tipo)
			assert(ResourceLoader.exists("res://arte/mapa/letreiro_%s.png" % l.tipo), l.tipo)
		for t in ["escola", "cura", "portao"]:
			assert(tipos.has(t), "%s sem %s" % [id, t])
		assert(tipos.size() >= 7, id)
		_quintais(m)
	_arte_nitida()

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Lia", "agua", rng)
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await process_frame
	await process_frame
	for id in MAPAS:
		var t0 := Time.get_ticks_msec()
		var m2 := Mapa.carregar(id)
		mundo._entrar_mapa(id, Vector2i(-1, -1), true)
		var ms := Time.get_ticks_msec() - t0
		await process_frame
		await process_frame
		assert(mundo._agua_viva != null, "%s não usou o chão pintado" % id)
		print("%s: %d lugares, trocou de mapa em %d ms" % [id, mundo.lugares.size(), ms])
		var letreiros: int = mundo._objetos.filter(func(o): return o.tipo == "letreiro").size()
		assert(letreiros >= 7, "%s só com %d letreiros" % [id, letreiros])
		_cercas(mundo, id)
		var painel: Array = mundo.lugares_do_painel()
		for l in painel:
			var chega := false
			for c in l.portas.slice(0, 40):
				if c == mundo.pos or (c - mundo.pos).length() <= 1.01 or not mundo.mapa.caminho(mundo.pos, c).is_empty():
					chega = true
					break
			assert(chega or l.tipo == "covil", "%s: sem caminho até %s" % [id, l.nome])

	# a casa maior muda a grade de Ozne, mas o chão pintado continua valendo
	Casa.estado(j)["nivel"] = 4
	mundo._entrar_mapa("reino_inicial", Vector2i(47, 43))
	assert(Casa.nivel(j) == 4 and mundo._agua_viva != null, "a casa grande derrubou o chão pintado")
	mundo.revelado.fill(1)
	mundo._montar_minimapa()
	await _print("cidade_ozne")

	# abrir o painel e mandar o mago ao Santuário de Cura
	mundo._entrar_mapa("reino_agua", Vector2i(-1, -1), true)
	mundo.revelado.fill(1)
	mundo._montar_minimapa()
	await process_frame
	mundo.abrir_cidade()
	await process_frame
	var tela: TelaCidade = null
	for c in mundo.camada_modal.get_children():
		if c is TelaCidade:
			tela = c
	assert(tela != null and tela.botoes.has("cura") and tela.botoes.has("mercado"))
	await _print("cidade_painel")
	tela.botoes["cura"].pressed.emit()
	await process_frame
	assert(not mundo.bloqueado and not mundo.caminho.is_empty(), "o mago não saiu andando")
	var destino: Vector2i = mundo.caminho[-1]
	assert(mundo.mapa.porta_em(destino).mapa == "int_cura_agua" or String(mundo.mapa.porta_em(destino + Vector2i.UP).get("mapa", "")) == "int_cura_agua")
	mundo.caminho.clear()
	mundo.pos = Vector2i(30, 32)
	mundo.pos_vis = Vector2(30, 32)
	await create_timer(0.4).timeout
	await _print("cidade_letreiros")
	mundo.queue_free()
	await process_frame
	print("teste_cidade OK")
	quit()


## Quintais: a arte existe, bloqueiam a passagem e não prendem ninguém; e os aldeões antigos não voltaram.
func _quintais(m: Mapa) -> void:
	var n := 0
	for letra in "([{]}<>/')":
		assert(letra in m.bloqueia, letra)
		for s in m.sprites.get(letra, []):
			assert(ResourceLoader.exists("res://arte/mapa/%s.png" % s), s)
		var cels := m.encontrar(letra)
		n += cels.size()
		assert(cels.is_empty() or m.sprites.has(letra), "%s sem arte em %s" % [letra, m.id])
	assert(n >= 25, "%s só com %d peças de quintal" % [m.id, n])
	var visto := {m.chegada: true}
	var fila: Array[Vector2i] = [m.chegada]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not visto.has(c + d) and m.passavel(c + d):
				visto[c + d] = true
				fila.append(c + d)
	for l in m.npcs:
		var p: PackedStringArray = String(l).split(",")
		var cel := Vector2i(int(p[0]), int(p[1]))
		assert([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d): return visto.has(cel + d)), "%s preso em %s" % [m.npcs[l].nome, m.id])
		assert(not String(m.npcs[l].sprite).begins_with("aldeao_"), "aldeão antigo em " + m.id)
	for pas in m.passeios:
		assert(not String(pas.sprite).begins_with("aldeao_"), "aldeão antigo passeando em " + m.id)
		for pt in pas.pontos:
			assert(m.passavel(Vector2i(int(pt[0]), int(pt[1]))), "rota bloqueada em " + m.id)


func _print(nome: String) -> void:
	for i in 20:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
