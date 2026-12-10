extends SceneTree
## Abre o menu, vai para a escolha inicial, escolhe Marévoa e salva prints.

func _initialize() -> void:
	Dados.garantir()
	var cena: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(cena)
	for i in 10: await process_frame
	await _print("menu_inicio")
	cena._abrir_escolha()
	for i in 30: await process_frame
	cena._selecionar("marevoa")
	for i in 20: await process_frame
	await _print("menu_escolha")
	print("MENU OK")
	quit()


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
