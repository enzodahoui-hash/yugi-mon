extends SceneTree
## Gera prints/galeria.png com todas as espécies (arte procedural).

func _initialize() -> void:
	Dados.garantir()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	# todas cabem numa tela: grade de 16 colunas (com 138 espécies, 9 linhas)
	var i := 0
	var col := 16
	var cel := Vector2(1280.0 / col, 720.0 / ceili(Dados.especies.size() / float(col)))
	for id in TelaBestiario.ordem_bestiario():
		var a := ArteCriatura.new()
		a.especie_id = id
		a.position = Vector2((i % col) * cel.x, int(i / col) * cel.y)
		a.size = Vector2(cel.x, cel.y - 14)
		a._t = i * 0.7
		a.animar = false
		root.add_child(a)
		var l := Tema.label(Dados.especies[id].nome, 11, Tema.TEXTO)
		l.position = a.position + Vector2(0, cel.y - 15)
		l.size = Vector2(cel.x, 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		root.add_child(l)
		i += 1
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/galeria.png")
	print("GALERIA OK")
	quit()
