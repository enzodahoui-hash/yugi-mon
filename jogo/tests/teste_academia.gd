extends SceneTree
## Academia e Biblioteca Arcana: aulas pagam uma vez, a formatura sai na sexta, o enigma é um por dia e o mesmo
## o dia todo, os livros pagam uma vez, o save guarda, as duas portas abrem e ninguém fica preso lá dentro.
## Com vídeo, salva prints: academia, academia_aulas, biblioteca, biblioteca_enigma, leitura_museu, leitura_quadro.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_academia.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 5
	_aulas()
	_enigmas()
	_livros()
	await _telas()
	print("ACADEMIA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _aulas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var lista := Academia.aulas()
	for a in lista:
		_checar((a.opcoes as Array).size() == 3 and not (a.premio as Array).is_empty() and (a.falas as Array).size() == 3, "aula completa: " + String(a.id))
		for p in a.premio:
			_checar(String(p[0]) in ["aco", "essencia"] or Dados.itens.has(String(p[0])), "prêmio existe: " + String(p[0]))
	var aco := j.inventario.aco_negro
	var formou := 0
	for a in lista:
		var r := Academia.concluir_aula(j, a)
		_checar(r.premio != "", "prêmio na primeira vez")
		_checar(Academia.concluir_aula(j, a).premio == "", "sem prêmio na segunda")
		formou += int(r.formatura != "")
	_checar(formou == 1 and Academia.estado(j).formado, "uma formatura, na última aula")
	_checar(j.inventario.aco_negro - aco == 500 and j.inventario.quantidade("tesouro_ouro") == 1, "os prêmios chegaram")
	for i in 30:
		var q := Academia.embaralhar(lista[0].opcoes, rng)
		_checar(q.opcoes[q.certa] == lista[0].opcoes[0], "embaralhar não perde a certa")
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Academia.aula_feita(volta, "iv") and Academia.estado(volta).formado, "o save guarda")


func _enigmas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	for id in ["brasalim", "fagulpe", "medusar", "mantifolha", "granitor", "ventrilho"]:
		if Dados.especies.has(id):
			j.diario.especies_vistas[id] = 1
	var tipos := {}
	var t0 := 1800000000
	for d in 200:
		var t := t0 + d * 86400
		var q := Academia.enigma(j, t)
		_checar(q.opcoes.size() == 3 and q.certa >= 0 and q.opcoes[0] != q.opcoes[1] and q.opcoes[1] != q.opcoes[2] and q.opcoes[0] != q.opcoes[2], "enigma com 3 opções diferentes")
		_checar(str(q) == str(Academia.enigma(j, t + 600)), "o mesmo o dia todo")
		tipos[String(q.pergunta).left(16)] = true
		if String(q.pergunta).begins_with("Qual elemento causa"):
			var alvo := ""
			for e in Dados.elementos:
				if String(q.pergunta).ends_with(" %s?" % Dados.elementos[e].nome):
					alvo = e
			var bons := 0
			for e in Dados.elementos:
				if String(Dados.elementos[e].nome) in q.opcoes and Dados.multiplicador(e, [alvo]) > 1.0:
					bons += 1
			_checar(bons == 1, "só uma resposta certa: " + q.pergunta)
	_checar(tipos.size() >= 5, "perguntas variadas: %d" % tipos.size())
	var bonus := 0
	for d in 7:
		var r := Academia.responder(j, t0 + d * 86400, true)
		_checar(r.certo and r.premio != "", "acerto paga")
		bonus += int(r.bonus != "")
		_checar(Academia.responder(j, t0 + d * 86400 + 60, true).is_empty(), "uma resposta por dia")
	_checar(bonus == 1, "bônus no sétimo seguido")
	var e := Academia.responder(j, t0 + 8 * 86400, false)
	_checar(not e.certo and e.premio != "" and int(e.seguidos) == 0, "errar dá consolo e zera a sequência")


func _livros() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var n := 0
	for vez in 2:
		for tema in Dados.reinos.reinos:
			n += int(Academia.ler_livro(j, tema) != "")
	_checar(n == 1, "os sete livros pagam uma vez")
	_checar(Academia.roda_dos_elementos().size() == 11, "a roda tem os 11 elementos, sem o Neutro")


func _foto(nome: String) -> void:
	for i in 10:
		await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _menu(mundo: Control) -> Control:
	for c in mundo.camada_modal.get_children():
		if (c.has_meta("menu_interior") or c.has_meta("leitura")) and not c.is_queued_for_deletion():
			return c
	return null


func _telas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 12
	for k in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue"]:
		j.mundo[k] = true
	j.mundo.mapa = "reino_inicial"
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	mundo._ate_conquistas = 99999
	root.add_child(mundo)
	for i in 6:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(4.0).timeout  # o símbolo da festa some sozinho
	var nomes: Array = mundo.lugares.map(func(l): return l.nome)
	_checar("Academia Arcana" in nomes and "Biblioteca Arcana" in nomes, "as duas no Painel da Cidade: " + str(nomes))
	_checar(mundo.lugares.all(func(l): return not String(l.faz).contains("breve")), "nada em breve no painel")
	for par in [["59,25", "int_academia_ozne", "academia"], ["61,39", "int_biblioteca_ozne", "biblioteca"]]:
		var pt: Dictionary = Interiores.entradas("reino_inicial").get(par[0], {})
		_checar(String(pt.get("mapa", "")) == par[1], "porta de " + par[1])
		var sala := Mapa.carregar(par[1])
		var ini := Vector2i(int(pt.get("x", 0)), int(pt.get("y", 0)))
		var vistos := {ini: true}
		var fila := [ini]
		while not fila.is_empty():
			var c: Vector2i = fila.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + d
				if not vistos.has(n) and sala.passavel(n):
					vistos[n] = true
					fila.append(n)
		for k in sala.acoes.keys() + sala.npcs.keys():
			var p: PackedStringArray = String(k).split(",")
			var c := Vector2i(int(p[0]), int(p[1]))
			_checar([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d): return vistos.has(c + d)) or sala.acoes.has("%d,%d" % [c.x - 1, c.y]) or sala.acoes.has("%d,%d" % [c.x + 1, c.y]), "%s: dá para chegar em %s" % [par[1], k])
		mundo._entrar_mapa(par[1], ini)
		mundo.bloqueado = false
		mundo.pos = Vector2i(19, 14 if par[2] == "academia" else 16)
		mundo.pos_vis = Vector2(mundo.pos)
		for i in 40:
			await process_frame
		await _foto(par[2])
		mundo._acoes.executar({"tipo": "academia" if par[2] == "academia" else "enigma"}, Vector2i(-1, -1))
		await process_frame
		await process_frame
		_checar(_menu(mundo) != null, "o menu abre em " + par[2])
		_checar(_menu(mundo).get_child(1).get_global_rect().end.y <= 720.0, "o menu cabe na tela em " + par[2])
		await _foto("academia_aulas" if par[2] == "academia" else "biblioteca_enigma")
		mundo._acoes.fechar_menu()
		await process_frame
		await process_frame
	for par in [[{"tipo": "museu", "parte": "lendarias"}, "leitura_museu"], [{"tipo": "globo"}, "leitura_globo"], [{"tipo": "observatorio"}, "leitura_observatorio"], [{"tipo": "missoes"}, "leitura_quadro"]]:
		mundo.bloqueado = false
		mundo._acoes.executar(par[0], Vector2i(-1, -1))
		for i in 4:
			await process_frame
		var l := _menu(mundo)
		_checar(l != null, par[1] + " abre")
		if l:
			_checar(l.get_child(1).get_global_rect().end.y <= 700.0, "%s cabe na tela: %d" % [par[1], int(l.get_child(1).get_global_rect().end.y)])
			await _foto(par[1])
			mundo._fechar_modal(l)
			await process_frame
	mundo.queue_free()
	await process_frame
