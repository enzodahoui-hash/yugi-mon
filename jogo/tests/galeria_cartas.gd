extends SceneTree
## prints/cartas.png: todas as cartas (frente), o verso e uma carta pequena.

func _initialize() -> void:
	Dados.garantir()
	var fundo := ColorRect.new()
	fundo.color = Color("#120e24")
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var ids: Array = Dados.cartas.keys()
	var x := 16.0
	for i in ids.size():
		var c := CartaVisual.new()
		c.size = Vector2(108, 162)
		c.position = Vector2(16 + (i % 11) * 114, 10 + int(i / 11) * 170)
		c.carta_id = ids[i]
		root.add_child(c)
	var v := CartaVisual.new()
	v.size = Vector2(220, 330)
	v.position = Vector2(16, 360)
	v.virada = true
	root.add_child(v)
	var g := CartaVisual.new()
	g.size = Vector2(220, 330)
	g.position = Vector2(256, 360)
	g.carta_id = "supremo_fogo"
	root.add_child(g)
	g = CartaVisual.new()
	g.size = Vector2(220, 330)
	g.position = Vector2(496, 360)
	g.carta_id = "toque_glacial"
	root.add_child(g)
	var p := CartaVisual.new()
	p.size = Vector2(90, 135)
	p.position = Vector2(740, 360)
	p.carta_id = "bencao"
	root.add_child(p)
	var ap := CartaVisual.new()
	ap.size = Vector2(90, 135)
	ap.position = Vector2(840, 360)
	ap.carta_id = "maldicao"
	ap.apagada = true
	root.add_child(ap)
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/cartas.png")
	print("CARTAS OK")
	quit()
