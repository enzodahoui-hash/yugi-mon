extends SceneTree
## Gera prints/galeria.png com todas as espécies (arte procedural).

func _initialize() -> void:
	Dados.garantir()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var i := 0
	for id in Dados.especies:
		var a := ArteCriatura.new()
		a.especie_id = id
		a.position = Vector2(20 + (i % 5) * 250, 10 + int(i / 5) * 350)
		a.size = Vector2(230, 230)
		a._t = i * 0.7
		a.animar = false
		root.add_child(a)
		var l := Tema.label(Dados.especies[id].nome, 20, Tema.TEXTO)
		l.position = a.position + Vector2(70, 240)
		root.add_child(l)
		i += 1
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/galeria.png")
	print("GALERIA OK")
	quit()
