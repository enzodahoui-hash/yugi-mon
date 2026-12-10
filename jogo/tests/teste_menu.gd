extends SceneTree
## Abre o menu, cria o aprendiz (gênero e tom de pele), escolhe Marévoa e salva prints.

func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_menu.json"  # nunca toca no save real
	Dados.garantir()
	var cena: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(cena)
	for i in 10: await process_frame
	await _print("menu_inicio")
	cena._abrir_criacao()
	cena._nome.text = "Kaio"
	cena._escolher_tom(3)
	for i in 30: await process_frame
	await _print("menu_criacao")
	assert(cena._prev_ref.texture != null, "prévia do menino deveria existir")
	cena._escolher_genero("menina")
	for i in 10: await process_frame
	await _print("menu_criacao_menina")
	cena._escolher_genero("menino")
	cena._abrir_escolha()
	for i in 30: await process_frame
	cena._selecionar("marevoa")
	for i in 20: await process_frame
	await _print("menu_escolha")
	assert(cena._genero == "menino" and cena._tom == 3)
	print("MENU OK")
	quit()


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
