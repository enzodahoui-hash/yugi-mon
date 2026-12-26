extends SceneTree
## C6: um sistema novo por vez, com frase, tarefa curta e prêmio. Save que já passou não perde nada.

var falhas := 0
var rng := RandomNumberGenerator.new()
var m


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_passos.json"
	Dados.garantir()
	rng.seed = 3
	_regras()
	if DisplayServer.get_name() != "headless":
		await _mundo()
	print("PASSOS OK" if falhas == 0 else "PASSOS: %d falha(s)" % falhas)
	quit(falhas)


func _regras() -> void:
	var niveis := {}
	for p in Passos.lista():
		_ok(not niveis.has(int(p.nivel)), "um sistema por nível: %d" % int(p.nivel))
		niveis[int(p.nivel)] = true
		_ok(String(p.frase).length() > 20 and String(p.tarefa) != "" and not (p.premio as Array).is_empty(), "%s tem frase, tarefa e prêmio" % p.id)
		_ok(ResourceLoader.exists("res://arte/itens/%s.png" % p.icone), "%s tem desenho" % p.id)
	_ok(int(Talentos.cfg().nivel_abre) == int(Passos.passo("arvore").nivel) and int(Guilda.cfg().nivel) == int(Passos.passo("guilda").nivel)
		and int(Circuito.cfg().nivel_min) == int(Passos.passo("circuito").nivel) and int(Ginasios.cfg().nivel_min) == int(Passos.passo("ginasio").nivel), "os níveis batem com cada sistema")
	# mago novo: nada aberto, um passo de cada vez
	var j := Jogador.novo("T", "agua", rng)
	Passos.estado(j)
	_ok(Passos.atual(j).is_empty() and not Talentos.aberta(j) and not Passos.aberto(j, "vigilia"), "no nível 1 não há passo")
	j.nivel = 7
	var ids := []
	while not Passos.atual(j).is_empty():
		var p := Passos.atual(j)
		ids.append(p.id)
		Passos.apresentar(j, p)
		if p.id == "arvore":
			_ok(j.inventario.essencia_mistica >= 20 and Talentos.motivo(j, "domador_1_1") == "", "a Árvore já chega com Seiva para 1 talento")
			_ok(not Passos.feita(j, p), "ainda falta aprender")
			j.talentos["domador_1_1"] = true
			_ok(Passos.feita(j, p), "aprendeu, está feito")
		_ok(Passos.concluir(j, p) != "", "prêmio de %s" % p.id)
		j.diario.batalhas += 2
		_ok(Passos.atual(j).is_empty(), "depois de %s, 2 lutas ainda não bastam" % p.id)
		j.diario.batalhas += 1
	_ok(ids == ["rotina", "totem", "oficina", "ginasio", "semana", "arvore"], "ordem: %s" % str(ids))
	var antes := j.inventario.essencia_mistica
	_ok(not Passos.apresentar(j, Passos.passo("semana")) or j.inventario.essencia_mistica == antes, "o presente não se repete")
	# save de antes da regra, no nível 5: a Árvore e a Vigília continuam; Guilda e Circuito seguem o nível novo
	var v := Jogador.novo("V", "fogo", rng)
	v.nivel = 5
	v.diario.batalhas = 40
	v.mundo.erase("passos")
	_ok(Talentos.aberta(v) and Passos.aberto(v, "vigilia") and Passos.atual(v).is_empty(), "nível 5 antigo não perde a Árvore nem a Vigília")
	_ok(not Guilda.liberada(v), "e a Guilda espera o nível")
	v.mundo.erase("passos")
	v.nivel = 10
	_ok(Guilda.liberada(v) and Circuito.liberado(v), "nível 10 antigo continua com Guilda e Circuito")
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_ok(Guilda.liberada(volta) and Passos.atual(volta).is_empty(), "sobrevive ao save")


func _mundo() -> void:
	var j := Jogador.novo("Léo", "agua", rng)
	Passos.estado(j)
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[k] = true
	j.mundo.nivel_festejado = 7
	j.nivel = 7
	for id in ["rotina", "totem", "oficina", "ginasio"]:
		Passos.estado(j).feitos[id] = true
	Eventos.desligado = false
	m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	root.add_child(m)
	m._ate_conquistas = 99999
	await create_timer(0.6).timeout
	while m.bloqueado and m.camada_modal.get_child_count() > 0:
		m._fechar_modal(m.camada_modal.get_child(-1))
		await process_frame
	m.bloqueado = false
	await create_timer(1.6).timeout
	var u: PassosUI = m.passos_ui
	_ok(u.botao.visible and "Semana" in u._titulo.text, "o aviso mostra o primeiro passo: %s" % u._titulo.text)
	await _print("passos_aviso")
	u.abrir_carta()
	await create_timer(0.3).timeout
	await _print("passos_carta")
	var carta: Control = m.camada_modal.get_child(-1)
	for b in carta.find_children("*", "Button", true, false):
		if b.text == "Abrir agora":
			b.pressed.emit()
			break
	await create_timer(0.3).timeout
	_ok(m.camada_modal.get_child_count() == 1 and m.camada_modal.get_child(-1) is TelaSemana, "o botão leva para a tela certa")
	m._fechar_modal(m.camada_modal.get_child(-1))
	await create_timer(1.0).timeout
	_ok(Passos.estado(j).feitos.has("semana"), "visitou, tarefa feita")
	await _print("passos_premio")
	u._t = 0.0
	await create_timer(0.8).timeout
	_ok(not u.botao.visible, "o próximo sistema espera 3 lutas")
	j.diario.batalhas += 3
	u._t = 0.0
	await create_timer(0.8).timeout
	_ok("Árvore" in u._titulo.text and j.inventario.essencia_mistica >= 20, "depois vem a Árvore")
	_ok(not m.iniciar_vigilia(), "Vigília fechada até o nível 10")


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
