extends SceneTree
## Aura do mago (M4): níveis 7, 9 e 10 de relíquia equipada, cor do conjunto, liga e desliga, save e telas.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	await create_timer(0.7).timeout
	if com_janela:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_aura.json"
	Config.caminho = "user://teste_aura.cfg"
	Festas.desligada = true
	Eventos.desligado = true
	Dados.garantir()
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 24
	_ok(AuraMago.grau(j) == 0 and AuraMago.fonte(j).is_empty(), "sem relíquia, sem aura")
	var ep := Espiritos.sortear("epico", rng)
	Espiritos.ganhar(j, ep)
	Reliquias.ganhar(j, "anel_magma", "rara")
	var r: Dictionary = j.reliquias[-1]
	for par in [[6, 0], [7, 1], [8, 1], [9, 2], [10, 3]]:
		r.nivel = par[0]
		_ok(AuraMago.grau(j) == 0, "solta não acende")
		_ok(AuraMago.grau_do_nivel(par[0]) == par[1], "nível %d dá aura %d" % par)
	_ok(Reliquias.por(j, ep, 0, String(r.uid)) == "" and AuraMago.grau(j) == 3, "presa num espírito equipado, acende")
	_ok(AuraMago.cor(j) == Tema.cor_elemento("fogo").lightened(0.2), "cor do conjunto")
	j.espiritos_equipados.clear()
	_ok(AuraMago.grau(j) == 0, "espírito fora do time: apaga")
	j.espiritos_equipados.append(ep)
	var antes := Espiritos.bonus_criatura(j, j.estabulo[0]).duplicate()
	j.mundo["aura_reliquias"] = false
	_ok(not AuraMago.ligada(j) and Espiritos.bonus_criatura(j, j.estabulo[0]) == antes, "desliga e não muda força nenhuma")
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(not AuraMago.ligada(j2) and AuraMago.grau(j2) == 3, "a escolha é salva")
	j.mundo["aura_reliquias"] = true

	# os três graus lado a lado, com o mago do mapa
	var folha := Control.new()
	folha.size = Vector2(1280, 720)
	root.add_child(folha)
	var tex: Texture2D = load("res://arte/mapa/traje_celeste_menino.png")
	folha.draw.connect(func():
		folha.draw_rect(Rect2(0, 0, 1280, 720), Color("#5d8a4a"))
		folha.draw_rect(Rect2(0, 360, 1280, 360), Color("#3a3148"))
		for l in 2:
			for g in 4:
				var pe := Vector2(170 + g * 310, 290 + l * 360)
				AuraMago.desenhar(folha, pe, g, Tema.cor_elemento(["fogo", "neve", "floresta", "dragao"][(g + l) % 4]).lightened(0.2), 2.3 + g, 2.0)
				folha.draw_texture_rect_region(tex, Rect2(pe - Vector2(64, 180), Vector2(128, 192)), Rect2(0, 0, 64, 96)))
	await _foto("aura_graus")
	folha.free()

	for x in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[x] = true
	Passos.estado(j)
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.5).timeout
	for i in 60:
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		await process_frame
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	mundo.pos = Vector2i(mundo.pos.x, mundo.pos.y + 3)
	mundo.pos_vis = Vector2(mundo.pos)
	await create_timer(3.0).timeout
	await _foto("aura_mapa")
	_ok(mundo._aura_grau == 3, "acesa no mapa")
	mundo.bloqueado = false
	mundo.abrir_trajes()
	await _foto("aura_trajes")
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await process_frame
	mundo.free()
	var ficha := TelaFicha.new()
	ficha.jogador = j
	root.add_child(ficha)
	await _foto("aura_ficha")
	ficha.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_aura_mago: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)
