extends SceneTree
## Menu em dois grupos (27/12): tudo que a lista antiga abria continua a um toque, o que falta abrir aparece uma vez por grupo
## e nenhuma frase é cortada. Prints: menu_novo, menu_meio, menu_cheio, menu_mago.

var falhas := 0
var m


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _print(n: String) -> void:
	await _quadros(6)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % n)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_menu_jogo.json"
	Dados.garantir()
	Festas.desligada = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	j.mundo["intro_feita"] = true
	j.mundo["tutorial_visto"] = true
	j.mundo["nivel_festejado"] = 99
	j.diario.batalhas = 300
	j.diario["capturas"] = 40
	for sp in ["jaguaraz", "granitor", "trovascao"]:
		var x := Mistico.criar(sp, 40, rng)
		j.estabulo.append(x)
	m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	await _quadros(20)
	for caso in [["novo", 3], ["meio", 14], ["vinte_e_cinco", 25], ["cheio", 60]]:
		j.nivel = caso[1]
		if caso[0] == "cheio":
			Guilda.estado(j).aberta = true
			Ginasios.escolher_ordem(j, "fogo")
			j.inventario.aco_negro = 90000
		m.bloqueado = false
		m.abrir_menu()
		await _print("menu_" + caso[0])
		var t: TelaMenu = m.camada_modal.get_child(-1)
		if j.nivel == 25:
			_ok(t.lutar().any(func(x): return x[1] == "Raids Lendárias" and "venc" in String(x[3])), "Raids Lendárias no Menu já no 25")
		for g in [t.lutar(), t.aventura()]:
			_ok(g.size() <= TelaMenu.POR_GRUPO, "%s: o grupo cabe (%d)" % [caso[0], g.size()])
			_ok(g.filter(func(x): return not (x[4] as Callable).is_valid()).size() <= 1, "%s: só um item por abrir" % caso[0])
			for x in g:
				for par in [[x[1] + ("  [%s]" % x[2] if x[2] != "" else ""), 18, 205.0], [x[3], 15, 207.0]]:
					var w := t.get_theme_default_font().get_string_size(par[0], HORIZONTAL_ALIGNMENT_LEFT, -1, par[1]).x
					_ok(w <= par[2], "%s: \"%s\" cortado (%d de %d)" % [caso[0], par[0], w, par[2]])
				_ok(ResourceLoader.exists("res://arte/itens/%s.png" % x[0]), "%s: ícone %s" % [caso[0], x[0]])
		_ok(t.agora().size() <= 3, "no máximo 3 dicas")
		if caso[0] != "cheio":
			m._fechar_modal(t)
			await _quadros(2)
	# cada botão fecha o menu e abre a tela dele
	var tela: TelaMenu = m.camada_modal.get_child(-1)
	var nomes: Array = tela.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("nome") and not b.disabled).map(func(b): return b.get_meta("nome"))
	_ok(nomes.size() == 14, "8 de lutar e 6 de aventura no nível 60: %s" % [nomes])
	for nome in nomes:
		if nome == "Vigília":
			continue  # não é tela: liga na hora
		var bt: Button = tela.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("nome") and b.get_meta("nome") == nome)[0]
		bt.pressed.emit()
		await _quadros(3)
		var abriu: Node = m.camada_modal.get_child(-1) if m.camada_modal.get_child_count() > 0 else null
		_ok(abriu != null and not abriu is TelaMenu, "%s abre a tela dela" % nome)
		if abriu:
			m._fechar_modal(abriu)
		await _quadros(3)
		m.bloqueado = false
		m.abrir_menu()
		await _quadros(3)
		tela = m.camada_modal.get_child(-1)
	m._fechar_modal(tela)
	await _quadros(3)
	# os menus pequenos da barra: a frase nunca passa da borda
	for b in [m.btn_mago, m.btn_criaturas]:
		b.pressed.emit()
		await _quadros(4)
		var p: Control = m._grupo_aberto.get_child(1)
		var r := Rect2(p.global_position, p.size * p.scale)
		_ok(Rect2(0, 0, 1280, 720).encloses(r), "o menu da barra cabe: %s" % r)
		for l in p.find_children("*", "Label", true, false):
			_ok(l.global_position.x + l.size.x * p.scale.x <= r.end.x, "\"%s\" passa da borda" % l.text)
		if b == m.btn_mago:
			await create_timer(0.6).timeout
			_ok(not m._letreiro_na_tela(), "nenhum letreiro por cima do menu aberto")
			await _print("menu_mago")
		m._fechar_grupo()
	print("MENU OK" if falhas == 0 else "MENU COM %d FALHAS" % falhas)
	quit(1 if falhas else 0)
