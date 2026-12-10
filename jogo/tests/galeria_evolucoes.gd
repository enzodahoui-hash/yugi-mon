extends SceneTree
## prints/evolucoes.png: as 7 linhas evolutivas (colunas) nos 3 estágios (linhas).

func _initialize() -> void:
	Dados.garantir()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var col := 0
	for el in Dados.reinos.reinos:
		var id: String = Dados.reinos.reinos[el].inicial
		var est := 0
		while true:
			var a := ArteCriatura.new()
			a.especie_id = id
			a.animar = false
			a.position = Vector2(8 + col * 182, 4 + est * 236)
			a.size = Vector2(176, 200)
			root.add_child(a)
			var l := Tema.label(Dados.especies[id].nome, 17, Tema.TEXTO)
			l.position = Vector2(8 + col * 182, 204 + est * 236)
			l.size = Vector2(176, 24)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			root.add_child(l)
			if not Dados.especies[id].has("evolucao"):
				break
			id = Dados.especies[id].evolucao.para
			est += 1
		col += 1
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/evolucoes.png")
	print("EVOLUCOES OK")
	quit()
