extends SceneTree
## Fase O1: som. Todo som pedido no código existe, toda espécie tem grito, cada mapa e cada batalha
## tem a música certa, a música do lugar volta sozinha, volumes ficam guardados e nada quebra sem o arquivo.


func _initialize() -> void:
	Config.caminho = "user://config_teste_som.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	Dados.garantir()
	_arquivos()
	await process_frame  # a raiz só entra na árvore no primeiro quadro
	_mapas()
	_pilha()
	_volumes()
	_marcos()
	await _jogo()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	print("teste_som OK")
	quit()


func _existe(p: String) -> bool:
	return FileAccess.file_exists(p) or ResourceLoader.exists(p)


## Procura no código tudo o que é pedido por nome e confere se o arquivo está lá.
func _arquivos() -> void:
	var re := {"efeito": RegEx.create_from_string("Som\\.efeito(?:\\.bind)?\\(\"([a-z0-9_]+)\""), "jingle": RegEx.create_from_string("Som\\.jingle(?:\\.bind)?\\(\"([a-z0-9_]+)\"")}
	var n := 0
	for pasta in ["res://scripts/ui", "res://scripts/core"]:
		for arq in DirAccess.get_files_at(pasta):
			if not arq.ends_with(".gd"):
				continue
			var txt := FileAccess.get_file_as_string(pasta + "/" + arq)
			for tipo in re:
				for r in re[tipo].search_all(txt):
					var id: String = r.get_string(1)
					n += 1
					assert(_existe((Som.PASTA_FX if tipo == "efeito" else Som.PASTA_MUSICA) % id), "%s pede %s '%s' que não existe" % [arq, tipo, id])
	assert(n > 50, "poucos sons ligados: %d" % n)
	for id in Som.AJUSTE:
		assert(_existe(Som.PASTA_FX % id), "ajuste de volume para efeito que não existe: " + String(id))
	for id in ["revela_incomum", "revela_raro", "revela_epico", "revela_lendario"]:
		assert(_existe(Som.PASTA_MUSICA % id))
	for el in Dados.elementos:
		if el != "neutro":
			assert(_existe(Som.PASTA_FX % ("golpe_" + String(el))) or el in ["misterioso", "arcano", "lutador", "inseto", "dragao"], "elemento sem som de golpe: " + String(el))
	for id in Dados.especies:
		assert(_existe(Som.PASTA_VOZ % id), "espécie sem grito: " + String(id))


func _mapas() -> void:
	var usadas := {}
	for arq in DirAccess.get_files_at("res://data/mapas"):
		if arq.ends_with(".json"):
			for noite in [false, true]:
				var m := Som.musica_do_mapa(arq.get_basename(), noite)
				assert(m != "" and _existe(Som.PASTA_MUSICA % m), "%s sem música (%s)" % [arq, m])
				usadas[m] = true
	assert(usadas.size() >= 13, "pouca variedade: %s" % [usadas.keys()])
	assert(Som.musica_do_mapa("reino_inicial", true) != Som.musica_do_mapa("reino_inicial", false))
	assert(Som.existente("mansao") == "casa" and Som.existente("nao_existe_isso") == "")


func _pilha() -> void:
	Som.base("reino_fogo")
	assert(Som.tocando == "reino_fogo")
	var tela := Node.new()
	root.add_child(tela)
	Som.entrar(tela, "batalha_selvagem")
	assert(Som.tocando == "batalha_selvagem")
	Som.base("reino_agua")  # trocar o lugar por baixo não corta a batalha
	assert(Som.tocando == "batalha_selvagem")
	Som.entrar(tela, "")
	assert(Som.tocando == "", "fim da batalha: silêncio para a vinheta")
	var dentro := Node.new()
	root.add_child(dentro)
	Som.entrar(dentro, "batalha_raid")
	root.remove_child(tela)
	tela.free()
	assert(Som.tocando == "batalha_raid", "sair a de baixo não mexe na de cima")
	root.remove_child(dentro)
	dentro.free()
	assert(Som.tocando == "reino_agua", "a música do lugar volta sozinha")
	Som.efeito("efeito_que_nao_existe")
	Som.voz("especie_que_nao_existe")
	Som.jingle("vinheta_que_nao_existe")
	Som._ultimo_ms.clear()
	Som.contagem.clear()
	Som.efeito("moeda")
	Som.efeito("moeda")
	assert(int(Som.contagem.moeda) == 1, "o mesmo som colado não toca duas vezes")


func _volumes() -> void:
	assert(Config.volume("Musica") == 60 and not Config.mudo())
	Config.definir_volume("Musica", 35)
	Config.definir_volume("Vozes", 250)
	Config.definir_mudo(true)
	Config.recarregar()
	assert(Config.volume("Musica") == 35 and Config.volume("Vozes") == 100 and Config.mudo(), "volumes ficam guardados")
	Som.preparar_canais()
	for c in Som.CANAIS:
		assert(AudioServer.get_bus_index(c) > 0)
	assert(AudioServer.is_bus_mute(0))
	Config.definir_mudo(false)
	Config.definir_volume("Efeitos", 0)
	Som.aplicar_volumes()
	assert(not AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")))
	var antes := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))
	Config.definir_volume("Musica", 80)
	Som.aplicar_volumes()
	assert(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) > antes)
	Config.definir_volume("Efeitos", 80)
	Som.aplicar_volumes()
	# aba de áudio: quatro barras de verdade
	var op := TelaOpcoes.new()
	op.aba = "audio"
	root.add_child(op)
	var b: HSlider = op.find_child("VolumeMusica", true, false)
	assert(b != null and op.find_children("Volume*", "HSlider", true, false).size() == 4)
	b.value = 20
	assert(Config.volume("Musica") == 20)
	op.free()


func _marcos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var j := Jogador.novo("Teste", "fogo", rng)
	assert(not Marcos.do_nivel(j, 20).is_empty() and Marcos.do_nivel(j, 1).is_empty())
	assert(Marcos.do_nivel(j, 3).size() >= 1, "nível 3 abre o segundo reino")
	assert(Marcos.entre(j, 1, 80).size() >= 25)
	j.nivel = 4
	assert(int(Marcos.proximo(j).nivel) == 5)
	j.nivel = 80
	assert(Marcos.proximo(j).is_empty())


func _jogo() -> void:
	Jogador.caminho_save = "user://save_teste_som.json"
	Festas.desligada = true  # a música do reino, em qualquer data (a da festa é conferida em teste_festa)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "agua", rng)
	j.mundo["tutorial_visto"] = true
	j.nivel = 19
	BausMundo.estado(j).dito = true  # o letreiro dos baús faria a festa de nível esperar na fila
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	for i in 5:
		await process_frame
	assert(Som.tocando in ["reino_ozne_dia", "reino_ozne_noite", "casa"], Som.tocando)
	assert(not is_instance_valid(mundo._festa_nivel), "save antigo não ganha festa atrasada")
	Som.contagem.clear()
	j.inventario.aco_negro = 500
	await process_frame
	j.inventario.aco_negro = 100
	await process_frame
	await process_frame
	assert(int(Som.contagem.get("moeda", 0)) == 1, "gastar Aço faz som de moeda")
	while mundo._t < 0.7 or mundo.bloqueado:
		await process_frame
	Som.ultimo_jingle = ""
	j.nivel = 21
	await process_frame
	await process_frame
	assert(is_instance_valid(mundo._festa_nivel) and Som.ultimo_jingle == "conquista_jingle")
	assert(int(j.mundo.nivel_festejado) == 21)
	if DisplayServer.get_name() != "headless":
		await create_timer(2.6).timeout
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://prints"))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/som_festa_nivel.png")
	mundo._entrar_mapa("reino_neve", Vector2i(5, 5), true)
	assert(Som.tocando == "reino_neve")
	mundo.abrir_opcoes()
	await process_frame
	var op: TelaOpcoes = mundo.camada_modal.find_children("*", "TelaOpcoes", true, false)[0] if not mundo.camada_modal.find_children("*", "TelaOpcoes", true, false).is_empty() else mundo.camada_modal.get_child(-1)
	op._trocar_aba("audio")
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		if is_instance_valid(mundo._festa_nivel):
			mundo._festa_nivel.queue_free()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/som_opcoes.png")
	mundo.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
