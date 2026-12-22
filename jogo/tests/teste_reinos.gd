extends SceneTree
## Os 7 reinos: cada mapa carrega com o tema certo (chão, escola, casas e objetos
## do reino), tudo o que importa é alcançável a pé a partir da chegada, e o
## Portão dos Reinos leva de um reino a outro com a tela de chegada. Com tela,
## salva prints em prints/reino_<tema>_*.png.

const TEMAS := ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]
var cena: Control


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_reinos.json"  # nunca toca no save real
	Festas.desligada = true  # os reinos como são, em qualquer data (com neve: teste_festa)
	Dados.garantir()
	Engine.time_scale = 4.0
	# 1) checagens dos mapas, sem tela
	for tema in TEMAS:
		_checar_mapa(Mapa.carregar("reino_" + tema), tema)
	var ini := Mapa.carregar("reino_inicial")
	assert(ini.chegada != Vector2i(-1, -1) and ini.passavel(ini.chegada), "reino inicial sem chegada válida")
	assert(not ini.caminho(ini.encontrar("S")[0], ini.chegada).is_empty(), "portão do reino inicial inalcançável")

	# 2) mundo de verdade: portal, viagem e prints de cada reino
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	cena = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = Jogador.novo("Teste", "fogo", rng)
	cena.jogador.nivel = 12
	cena.entrada_real = false  # ignora teclado e mouse reais durante o teste
	root.add_child(cena)
	for i in 20: await process_frame
	for i in 60:
		if not cena.bloqueado:
			break
		cena._avancou.emit()
		for k in 6: await process_frame
	assert(not cena.bloqueado, "introdução não terminou")
	# Portão dos Reinos (do reino inicial): nível 12 abre os 3 primeiros reinos da campanha do Fogo
	cena.abrir_viagem()
	for i in 20: await process_frame
	await _print("reinos_portal")
	var destinos: Array = cena._destinos_viagem()
	assert(destinos.size() == 8, "o portal deve listar o Reino de Ozne e os 7 reinos")
	assert(destinos[1].tema == "fogo" and destinos[1].aberto, "o reino natal (Fogo) deve abrir primeiro")
	assert(not destinos[7].aberto and destinos[7].tema == "agua", "o nêmesis (Água) deve ser o último e estar fechado")
	for c in cena.camada_modal.get_children():
		c.queue_free()
	cena.bloqueado = false
	for i in 5: await process_frame
	# viagem com tela de chegada
	Engine.time_scale = 1.0
	cena._viajar(destinos[1])
	for i in 70: await process_frame
	await _print("reinos_chegada_fogo")
	Engine.time_scale = 4.0
	for i in 600:
		await process_frame
		if not cena.bloqueado and cena.mapa.id == "reino_fogo":
			break
	assert(cena.mapa.id == "reino_fogo", "a viagem não levou ao Reino do Fogo")
	assert(cena.pos == cena.mapa.chegada, "jogador não apareceu na chegada")
	# vistas de cada reino
	for tema in TEMAS:
		if cena.mapa.id != "reino_" + tema:
			cena._entrar_mapa("reino_" + tema, Vector2i(-1, -1), true)
		var m: Mapa = cena.mapa
		var nomes := {}
		for o in cena._objetos:
			nomes[String(o.tex.resource_path.get_file().get_basename()).trim_suffix("_hd")] = true
		var escola: String = m.predios.get("E", "")
		assert(nomes.has(escola), "%s: escola %s não desenhada" % [tema, escola])
		if ResourceLoader.exists("res://arte/mapa/%s_hd.png" % escola):
			var achou_hd := false
			for o in cena._objetos:
				achou_hd = achou_hd or o.tex.resource_path.ends_with(escola + "_hd.png")
			assert(achou_hd, "%s: escola sem a versão nítida" % tema)
		var casas := 0
		for n in nomes:
			if String(n).begins_with("casa_%s_" % tema):
				casas += 1
		assert(casas >= 3, "%s: casas do reino não aparecem (%d)" % [tema, casas])
		var objs := 0
		for n in nomes:
			if String(n).begins_with("obj_%s_" % tema):
				objs += 1
		assert(objs >= 6, "%s: poucos objetos do reino no mapa (%d)" % [tema, objs])
		for vista in [Vector2i(35, 16), Vector2i(48, 40), Vector2i(14, 14), Vector2i(32, 33)]:
			cena.pos = vista
			cena.pos_vis = Vector2(vista)
			cena._revelar()
			for i in 8: await process_frame
			await _print("reino_%s_%d_%d" % [tema, vista.x, vista.y])
		cena.pos = m.chegada
		cena.pos_vis = Vector2(m.chegada)
	print("REINOS OK")
	quit()


func _checar_mapa(m: Mapa, tema: String) -> void:
	assert(m.id == "reino_" + tema and m.tema == tema and m.reino == tema, "%s: tema/reino errado" % tema)
	assert(m.grade.size() == m.altura and m.grade[0].length() == m.largura, "%s: grade com tamanho errado" % tema)
	assert(m.passavel(m.chegada), "%s: chegada bloqueada" % tema)
	assert(ResourceLoader.exists("res://arte/mapa/chao_%s.png" % tema), "%s: falta o chão do reino" % tema)
	assert(ResourceLoader.exists("res://arte/mapa/%s.png" % m.predios.E), "%s: falta a escola" % tema)
	for c in m.casas:
		assert(ResourceLoader.exists("res://arte/mapa/%s.png" % c), "%s: falta %s" % [tema, c])
	for l in m.sprites:
		for n in m.sprites[l]:
			assert(ResourceLoader.exists("res://arte/mapa/%s.png" % n), "%s: falta o sprite %s" % [tema, n])
	# tudo alcançável a pé a partir da chegada
	var alvos := {"porta da escola": m.encontrar("x")[0], "portão": m.encontrar("X")[0], "mercado": m.encontrar("K")[0], "fonte": m.encontrar("F")[0]}
	for c in m.encontrar("N"):
		alvos["NPC %s" % m.npcs.get("%d,%d" % [c.x, c.y], {}).get("nome", "?")] = c
	for c in m.encontrar("d"):
		alvos["casa %d,%d" % [c.x, c.y]] = c
	for letra in ["w", "v", "8", "9", "0", "b"]:
		for c in m.encontrar(letra):
			alvos["%s em %d,%d" % [letra, c.x, c.y]] = c
	for nome in alvos:
		assert(not m.caminho(m.chegada, alvos[nome]).is_empty(), "%s: %s inalcançável" % [tema, nome])
	# encontros: as zonas selvagens têm grama alta e espécies válidas
	var selvagens := 0
	for z in m.zonas:
		for e in z.especies:
			assert(Dados.especies.has(e), "%s: espécie desconhecida %s" % [tema, e])
		if not (z.especies as Array).is_empty():
			selvagens += 1
	assert(selvagens == 4 and m.encontrar("\"").size() > 200, "%s: faltam áreas de encontro" % tema)
	print("%s ok: %d casas, %d NPCs, %d pedras" % [tema, m.encontrar("d").size(), m.encontrar("N").size(), m.encontrar("w").size() + m.encontrar("v").size() + m.encontrar("8").size() + m.encontrar("9").size() + m.encontrar("0").size()])


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
