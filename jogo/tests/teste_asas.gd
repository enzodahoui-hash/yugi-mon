extends SceneTree
## Asas do mago (M5): sem desenho aprovado nada existe; com desenho, o marco libera, troca, tira, salva e desenha nas 4 direções.
## O desenho daqui é um rascunho feito na hora, só para o teste: nunca vai para arte/.

var falhas := 0


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _rascunho() -> ImageTexture:
	var im := Image.create(216, 140, false, Image.FORMAT_RGBA8)
	for y in 140:
		for x in 216:
			var d := absf(x - 107.5) / 108.0
			if absf(y - 70.0 + 45.0 * d) < 8.0 + 42.0 * sin(d * PI):
				im.set_pixel(x, y, Color("#8f7bd8") if int(d * 12.0) % 3 else Color("#1a1428"))
	return ImageTexture.create_from_image(im)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_asas.json"
	Dados.garantir()
	await process_frame
	var rng := RandomNumberGenerator.new()
	var j := Jogador.novo("Teste", "fogo", rng)
	var ids: Array = (TorreSemFim.cfg().asas as Array).map(func(a): return String(a.id))
	_ok(ids.size() == 5 and (TorreSemFim.cfg().asas as Array).map(func(a): return int(a.nivel)) == [45, 55, 65, 70, 75], "cinco asas nos cinco marcos")
	j.nivel = 80
	for id in ids:
		if not FileAccess.file_exists("res://arte/mapa/%s.png" % id):
			j.mundo["asas"] = id
			_ok(Asas.em_uso(j) == "" and not Asas.minhas(j).any(func(a): return a.id == id), "%s sem desenho não aparece" % id)
	var guardadas := []
	for id in ids:
		if not Asas.pronta(id):
			var t := _rascunho()
			t.take_over_path(Asas.caminho(id))
			guardadas.append(t)
	j.mundo["asas"] = ""
	j.nivel = 44
	_ok(Asas.minhas(j).is_empty(), "nível 44: nenhuma")
	j.nivel = 55
	_ok(Asas.minhas(j).size() == 2 and Asas.trocar(j) == ids[0] and Asas.trocar(j) == ids[1] and Asas.trocar(j) == "", "nível 55: troca entre duas e tira")
	Asas.trocar(j)
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Asas.em_uso(j2) == ids[0] and Asas.nome(ids[0]) == "Asas de Folha", "a escolha é salva")
	if DisplayServer.get_name() != "headless":
		var folha := Control.new()
		folha.size = Vector2(1280, 720)
		root.add_child(folha)
		var tex: Texture2D = load("res://arte/mapa/%s.png" % j.sprite_mapa())
		var asa := _rascunho()
		var q := Vector2(tex.get_width() / 3.0, tex.get_height() / 4.0)
		folha.draw.connect(func():
			folha.draw_rect(Rect2(0, 0, 1280, 720), Color("#5d8a4a"))
			for l in 4:
				folha.draw_set_transform(Vector2(160 + l * 320, 460), 0.0, Vector2(3, 3))
				var corpo := func(): folha.draw_texture_rect_region(tex, Rect2(-24, -70, 48, 72), Rect2(Vector2(0, l) * q, q))
				if l == 3:
					corpo.call()
				AsasMago.desenhar(folha, asa, Vector2(0, -28), l, 0.6, false)
				if l != 3:
					corpo.call())
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://asas_rascunho.png")
		print("foto: ", ProjectSettings.globalize_path("user://asas_rascunho.png"))
	print("teste_asas: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)
