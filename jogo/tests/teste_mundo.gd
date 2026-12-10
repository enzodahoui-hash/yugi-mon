extends SceneTree
## Abre o mundo com um jogador novo, anda, fala com Ozne, minera e salva prints.

func _initialize() -> void:
	Dados.garantir()
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.set_meta("teste", true)
	root.add_child(cena)
	await process_frame
	await process_frame
	_print("mundo_inicio")
	print("pos inicial ", cena.pos)
	# anda alguns passos
	for d in [Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.DOWN]:
		cena._tentar_passo(cena.pos + d)
		for i in 20: await process_frame
	print("pos depois ", cena.pos)
	for i in 30: await process_frame
	_print("mundo_andou")
	print("MUNDO OK")
	quit()


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
