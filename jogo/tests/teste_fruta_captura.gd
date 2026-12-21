extends SceneTree
## Captura com arremesso automático: antes do primeiro selo pergunta se quer usar uma fruta
## (só quando há fruta na mochila). Escolher gasta 1 fruta no arremesso; "Seguir sem fruta" não gasta.

var cena: Control


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_fruta_captura.json"  # nunca toca no save real
	Config.caminho = "user://teste_config_fruta_captura.cfg"  # nunca toca na configuração real
	Dados.garantir()
	Config.definir_captura_automatica(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11

	# 1) com fruta: pergunta, escolhe a Pitanga e o arremesso automático gasta 1
	var j := Jogador.novo("T", "fogo", rng)
	j.inventario.adicionar("pitanga_dourada", 2)
	j.inventario.adicionar("selo_cobre", 5)
	await _batalha(j, rng)
	cena._mostrar_captura()
	await process_frame
	assert(cena.btn_fruta_sem != null and is_instance_valid(cena.btn_fruta_sem), "deveria perguntar pela fruta")
	await _print("fruta_pergunta")
	var escolheu := false
	for b in cena.sobreposicao.find_children("*", "Button", true, false):
		if String(b.text).begins_with(String(Dados.itens.pitanga_dourada.nome)):
			b.pressed.emit()
			escolheu = true
			break
	assert(escolheu, "botão da Pitanga")
	await create_timer(0.3).timeout
	assert(j.inventario.quantidade("pitanga_dourada") == 1, "a fruta deveria ser gasta no arremesso (%d)" % j.inventario.quantidade("pitanga_dourada"))
	await create_timer(2.0).timeout
	cena.queue_free()
	await process_frame

	# 2) com fruta, mas segue sem: não gasta
	var j2 := Jogador.novo("T", "fogo", rng)
	j2.inventario.adicionar("jabuticaba_runica", 1)
	j2.inventario.adicionar("selo_cobre", 5)
	await _batalha(j2, rng)
	cena._mostrar_captura()
	await process_frame
	cena.btn_fruta_sem.pressed.emit()
	await create_timer(0.3).timeout
	assert(j2.inventario.quantidade("jabuticaba_runica") == 1, "sem fruta não gasta")
	await create_timer(2.0).timeout
	cena.queue_free()
	await process_frame

	# 3) sem fruta: não pergunta, arremessa direto
	var j3 := Jogador.novo("T", "fogo", rng)
	j3.inventario.adicionar("selo_cobre", 5)
	await _batalha(j3, rng)
	cena._mostrar_captura()
	await process_frame
	assert(cena.btn_fruta_sem == null, "sem fruta não deveria perguntar")
	await create_timer(2.0).timeout
	cena.queue_free()
	await process_frame

	# 4) padrão (captura automática desligada): janela com frutas e os 3 selos, nada lançado sozinho
	Config.definir_captura_automatica(false)
	var j4 := Jogador.novo("T", "fogo", rng)
	j4.inventario.adicionar("pitanga_dourada", 2)
	j4.inventario.adicionar("selo_cobre", 5)
	j4.inventario.adicionar("selo_prata", 3)
	j4.inventario.adicionar("selo_ouro", 1)
	var cobre_antes := j4.inventario.quantidade("selo_cobre")
	await _batalha(j4, rng)
	cena._mostrar_captura()
	await process_frame
	var textos := []
	for b in cena.sobreposicao.find_children("*", "Button", true, false):
		textos.append(String(b.text))
	var tudo := " | ".join(textos)
	assert(tudo.contains("Selo de Cobre") and tudo.contains("Selo de Prata") and tudo.contains("Selo de Ouro"), "janela com os 3 selos: " + tudo)
	assert(tudo.contains(String(Dados.itens.pitanga_dourada.nome).split(" ")[0]), "janela com a fruta")
	assert(j4.inventario.quantidade("selo_cobre") == cobre_antes, "nada foi lançado sozinho")
	await _print("captura_janela_escolha")
	cena.queue_free()
	await process_frame

	# 5) sair já na pergunta da fruta: deixa ir, sem gastar fruta nem selo
	Config.definir_captura_automatica(true)
	var j5 := Jogador.novo("T", "fogo", rng)
	j5.inventario.adicionar("pitanga_dourada", 1)
	var selos5 := j5.inventario.quantidade("selo_cobre")
	await _batalha(j5, rng)
	cena._mostrar_captura()
	await process_frame
	var sair: Button = null
	for b in cena.sobreposicao.find_children("*", "Button", true, false):
		if String(b.text).contains("Sair da batalha"):
			sair = b
	assert(sair != null, "a pergunta da fruta tem o botão de sair")
	await _print("captura_sair_fruta")
	sair.pressed.emit()
	await process_frame
	assert(cena.batalha.estado == Batalha.Estado.FUGIU, "saiu da captura")
	assert(j5.inventario.quantidade("pitanga_dourada") == 1 and j5.inventario.quantidade("selo_cobre") == selos5, "sair não gasta nada")
	cena.queue_free()
	await process_frame
	Config.definir_captura_automatica(false)
	print("FRUTA CAPTURA OK")
	quit()


func _batalha(j: Jogador, rng: RandomNumberGenerator) -> void:
	cena = load("res://scenes/batalha.tscn").instantiate()
	cena.jogador = j
	cena.time_inicial = [Mistico.criar("brasalim", 12, rng), Mistico.criar("marevoa", 12, rng), Mistico.criar("gelino", 12, rng)] as Array[Mistico]
	cena.inimigo_inicial = Campanha.criar_selvagem("ramagal", 10, 1, rng)
	root.add_child(cena)
	await create_timer(0.5).timeout
	var b: Batalha = cena.batalha
	b.inimigo.hp = 0
	b._verificar()
	assert(b.estado == Batalha.Estado.CAPTURA)


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
