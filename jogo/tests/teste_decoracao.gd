extends SceneTree
## Decoração da casa (Fase O, seção 4): piso e parede por cômodo, tinta dos móveis e Modo Foto.
## Com vídeo, salva as salas decoradas, a tela de escolha, as tintas e uma foto com filtro e moldura.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_decoracao.json"
	Config.caminho = "user://teste_config_decoracao.cfg"
	Dados.garantir()
	Festas.desligada = true
	rng.seed = 5
	_dados()
	_estampas()
	_tintas()
	_extras_da_oficina()
	await _no_mundo()
	print("teste_decoracao: %s" % ("tudo certo, OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(aco := 0) -> Jogador:
	var j := Jogador.novo("Decorador", "fogo", rng)
	j.inventario.aco_negro = aco
	Casa.montar(j, "casa_jogador_1")
	return j


func _dados() -> void:
	for grupo in Decoracao.GRUPOS:
		var l: Dictionary = Decoracao.cfg()[grupo]
		_ok(l.size() == 12, "12 opções de " + grupo)
		for id in l:
			_ok(ResourceLoader.exists("%s%s_%s.png" % [Decoracao.PASTA, Decoracao.GRUPOS[grupo], id]), "estampa " + id)
			_ok(int(l[id].preco) >= 500 and Color.html_is_valid(String(l[id].cor)), "preço e cor de " + id)
	for n in range(1, 6):
		_ok(Decoracao.aceita("int_casa_%d" % n), "casa %d aceita decoração" % n)
	_ok(not Decoracao.aceita("int_mercado") and not Decoracao.aceita(""), "só a casa do jogador aceita")


func _estampas() -> void:
	var j := _novo(2800)
	_ok(Decoracao.usando(j, "casa_jogador_1") == {"piso": "", "parede": ""}, "save sem decoração: original")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "marmore").begins_with("Faltam") and j.inventario.aco_negro == 2800, "sem Aço não compra")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "carvalho") == "" and j.inventario.aco_negro == 400, "compra e aplica")
	_ok(Decoracao.aplicar(j, "casa_jogador_2", "pisos", "carvalho") == "" and j.inventario.aco_negro == 400, "em outro cômodo é grátis")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "") == "", "voltar ao original é grátis")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "xyz") != "" and Decoracao.aplicar(j, "casa_jogador_1", "teto", "x") != "", "estampa desconhecida não passa")
	var v := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Decoracao.usando(v, "casa_jogador_2").piso == "carvalho" and Decoracao.tem(v, "pisos", "carvalho"), "vai e volta no save")
	var original := Decoracao.sala("int_casa_4", "", "")
	var t0 := Time.get_ticks_msec()
	var nova := Decoracao.sala("int_casa_4", "xadrez", "florido")
	_ok(Time.get_ticks_msec() - t0 < 400, "montar a sala é rápido: %d ms" % (Time.get_ticks_msec() - t0))
	_ok(nova.get_size() == original.get_size(), "mesmo tamanho da sala original")
	var a := original.get_image()
	var b := nova.get_image()
	if a.is_compressed():
		a.decompress()
	_ok(a.get_pixel(200, 150) != b.get_pixel(200, 150) and a.get_pixel(90, 12) != b.get_pixel(90, 12), "piso e parede mudaram")
	_ok(a.get_pixel(118, 12).is_equal_approx(b.get_pixel(118, 12)), "a janela ficou como era")
	_ok(Decoracao.sala("int_casa_4", "xadrez", "florido") == nova, "a sala pronta é reaproveitada")


func _tintas() -> void:
	var j := _novo(1400)
	Casa.estado(j).moveis = [{"id": "rustico_sofa", "comodo": "casa_jogador_1", "x": 4, "y": 4, "giro": 0}]
	_ok(Decoracao.tinta_de(j, 0) == "", "móvel começa na cor original")
	_ok(Decoracao.pintar(j, 0, "rubi") == "" and Decoracao.tinta_de(j, 0) == "rubi" and j.inventario.aco_negro == 200, "pinta e cobra")
	_ok(Decoracao.pintar(j, 0, "rubi") == "" and j.inventario.aco_negro == 200, "a mesma cor não cobra de novo")
	_ok(Decoracao.pintar(j, 0, "safira").begins_with("Faltam"), "sem Aço não pinta")
	_ok(Casa.guardar(j, 0) == "" and Casa.colocar(j, "casa_jogador_1", "rustico_sofa", 4, 4) == "" and Decoracao.tinta_de(j, 0) == "rubi", "guardado e recolocado, continua pintado")
	_ok(Decoracao.pintar(j, 0, "") == "" and Decoracao.tinta_de(j, 0) == "", "voltar à cor original é grátis")
	_ok(Decoracao.pintar(j, 9, "rubi") != "", "móvel que não existe não quebra")
	var tex: Texture2D = load("res://arte/mapa/obj_int_moveis2_rustico_sofa.png")
	for t in Decoracao.cfg().tintas:
		if t != "original":
			_ok(Decoracao.pintado(tex, "sofa_teste", t).get_image().get_data() != Decoracao.pintado(tex, "sofa_teste", "").get_image().get_data(), "a tinta %s muda o móvel" % t)
	_ok(Decoracao.cor_pintada(Color(0.05, 0.03, 0.05), "ouro").is_equal_approx(Color(0.05, 0.03, 0.05)), "o contorno escuro não muda")


## Os nós do Mural da Oficina só somam: sem eles, tudo continua aberto pelo preço cheio e com os filtros de sempre.
func _extras_da_oficina() -> void:
	var j := _novo(3000)
	_ok(Decoracao.preco(j, "pisos", "carvalho") == 2400 and Decoracao.preco(j, "tintas", "rubi") == 1200, "sem o nó, preço cheio")
	_ok(Decoracao.preco(j, "pisos", "") == 0 and Decoracao.preco(j, "tintas", "") == 0, "o original é grátis")
	_ok(ModoFoto.filtros(j).size() == 6, "sem o nó, os 6 filtros de sempre")
	j.oficina.append("papeis_pisos")
	_ok(Decoracao.preco(j, "pisos", "carvalho") == 1920 and Decoracao.preco(j, "paredes", "creme") == 1600 and Decoracao.preco(j, "tintas", "rubi") == 960, "com o nó, 20% a menos")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "carvalho") == "" and j.inventario.aco_negro == 1080, "a estampa cobra com desconto")
	Casa.estado(j).moveis = [{"id": "rustico_sofa", "comodo": "casa_jogador_1", "x": 4, "y": 4, "giro": 0}]
	_ok(Decoracao.pintar(j, 0, "rubi") == "" and j.inventario.aco_negro == 120, "a tinta cobra com desconto")
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "paredes", "creme") == "Faltam 1480 de Aço Negro.", "o que falta conta o desconto")
	j.oficina.append("modo_foto")
	var f := ModoFoto.filtros(j)
	_ok(f.size() == 10 and f.slice(0, 6) == ModoFoto.FILTROS, "com as Lentes, 4 filtros a mais no fim da lista")
	for i in range(1, f.size()):
		_ok(ModoFoto.SHADER.contains("modo == %d)" % i), "o filtro %s tem efeito" % f[i])


func _no_mundo() -> void:
	var j := _novo(90000)
	j.nivel = 30
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	Casa.estado(j)["nivel"] = 4
	Casa.estado(j)["aviso_bau"] = true
	Casa.montar(j, "casa_jogador_4")
	Casa.estado(j).inventario_moveis["rustico_sofa"] = 1
	BausEspirito.verificar(j)
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await process_frame
	mundo._teleporte("casa_jogador_4", Vector2i(-1, -1), "Casa")
	while not Casa.eh_casa(mundo.mapa.id):
		await process_frame
	await create_timer(2.0).timeout
	var antes = mundo._chao[0]
	mundo.casa_ui.abrir_decoracao()
	await process_frame
	var tela: TelaDecoracao = mundo.camada_modal.get_child(mundo.camada_modal.get_child_count() - 1)
	tela._ver.piso = "marmore"
	tela._atualizar()
	await _foto("decor_piso")
	_ok(tela._botao.text.contains("24.000") and not tela._botao.disabled, "o botão diz o preço")
	j.oficina.append("papeis_pisos")
	tela._atualizar()
	_ok(tela._botao.text.contains("19.200"), "o botão mostra o preço com desconto: " + tela._botao.text)
	await _foto("decor_piso_desconto")
	tela._aplicar()
	_ok(tela._botao.disabled and Decoracao.usando(j, "casa_jogador_4").piso == "marmore", "comprou pelo botão")
	tela._aba = "paredes"
	tela._ver.parede = "estrelas"
	tela._atualizar()
	await _foto("decor_parede")
	tela._aplicar()
	mundo._fechar_modal(tela)
	await process_frame
	_ok(mundo._chao[0] != antes, "a sala do jogo trocou")
	# tinta pelo Editor
	mundo.casa_ui.alternar_decorar()
	await process_frame
	var idx := 0
	for i in Casa.estado(j).moveis.size():
		if String(Casa.estado(j).moveis[i].id) == "cama_simples" or String(Casa.movel(String(Casa.estado(j).moveis[i].id)).get("acao", "")) == "cama":
			idx = i
	mundo.casa_ui.abrir_tinta(idx)
	await process_frame
	await _foto("decor_tinta")
	var tt: TelaTinta = mundo.camada_modal.get_child(mundo.camada_modal.get_child_count() - 1)
	tt.pintou.emit("safira")
	await process_frame
	_ok(Decoracao.tinta_de(j, idx) == "safira" and not mundo.bloqueado, "pintou pelo Editor e voltou para ele")
	mundo.casa_ui.sair_decorar()
	for i in 5:
		await process_frame
	await _foto("decor_sala")
	# Modo Foto: esconde tudo, dá zoom, salva e devolve o HUD
	var hud_antes: Array = mundo.get_children().filter(func(n): return n is CanvasItem and n.visible)
	var pasta := ProjectSettings.globalize_path("user://teste_fotos")
	var f := await _modo_foto(mundo, pasta)
	f.trocar_zoom()
	f.trocar_filtro()
	for i in 4:
		await process_frame
	_ok(not mundo.casa_ui.painel.visible and mundo.foto_zoom > 1.3, "HUD escondido e câmera aproximada")
	if DisplayServer.get_name() != "headless":
		await f.tirar()
		_ok(int(j.diario.get("fotos", 0)) == 1, "conta a foto para a conquista")
		var arqs := DirAccess.get_files_at(pasta)
		_ok(arqs.size() == 1, "a foto foi salva: %s" % [arqs])
		for a in arqs:
			var img := Image.load_from_file(pasta.path_join(a))
			img.save_png("res://prints/decor_foto.png")
			DirAccess.remove_absolute(pasta.path_join(a))
		await _foto("decor_modo_foto")
	mundo._fechar_modal(f)
	for i in 3:
		await process_frame
	var hud_depois: Array = mundo.get_children().filter(func(n): return n is CanvasItem and n.visible)
	_ok(hud_antes.size() == hud_depois.size() and not mundo.foto_ativa and mundo.mundo_cv.scale == Vector2.ONE, "o HUD voltou inteiro: %d e %d" % [hud_antes.size(), hud_depois.size()])
	# no mundo aberto a câmera solta não passa da borda do mapa
	mundo._teleporte("reino_inicial", Vector2i(45, 41), "Ozne")
	while Casa.eh_casa(mundo.mapa.id):
		await process_frame
	await create_timer(1.6).timeout
	f = await _modo_foto(mundo, pasta)
	mundo.foto_desvio = Vector2(-99999, -99999)
	for i in 3:
		await process_frame
	_ok(mundo.camera == Vector2.ZERO, "para na borda do mapa: %s" % mundo.camera)
	mundo.foto_desvio = Vector2(0, 0)
	for i in 4:
		f.trocar_filtro()
	for i in 4:
		await process_frame
	await _foto("decor_foto_mundo")
	f.trocar_filtro()
	f.trocar_filtro()
	_ok(f._modo == 0 and f._aviso.text.contains("Mural da Oficina"), "sem as Lentes a volta tem 6 filtros e diz onde há mais")
	j.oficina.append("modo_foto")
	for i in 5:
		f.trocar_filtro()
	for i in ModoFoto.FILTROS_LENTES.size():
		f.trocar_filtro()
		_ok(f._aviso.text == ModoFoto.FILTROS_LENTES[i], "filtro novo %s" % f._aviso.text)
		for q in 3:
			await process_frame
		await _foto("decor_lente_%d" % (i + 1))
	f.trocar_filtro()
	_ok(f._modo == 0 and f._aviso.text == "Sem filtro", "com as Lentes a volta tem 10 filtros")
	mundo.queue_free()
	await process_frame


func _modo_foto(mundo, pasta: String) -> ModoFoto:
	mundo.abrir_foto()
	await process_frame
	var f: ModoFoto = mundo.camada_modal.get_child(mundo.camada_modal.get_child_count() - 1)
	f.pasta = pasta
	return f


func _foto(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
