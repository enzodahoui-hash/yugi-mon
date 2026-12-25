extends SceneTree
## O save não pode sumir: gravação cortada, arquivo quebrado, cópias e a pergunta do Novo jogo.
var falhas := 0


func _checar(ok: bool, msg: String) -> void:
	if not ok:
		falhas += 1
		print("  FALHOU: ", msg)


func _apagar() -> void:
	for fim in ["", ".tmp", ".c1", ".c2", ".c3", ".quebrado", ".antigo"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save + fim))


func _escrever(fim: String, texto: String) -> void:
	var f := FileAccess.open(Jogador.caminho_save + fim, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_seguro.json"
	await process_frame
	Dados.garantir()
	_apagar()
	_checar(not Jogador.tem_save() and Jogador.carregar() == null, "sem save, não inventa um")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var j := Jogador.novo("Lia", "fogo", rng)
	j.nivel = 46
	_checar(j.salvar() and Jogador.carregar().nivel == 46 and not FileAccess.file_exists(Jogador.caminho_save + ".tmp"), "grava e lê, sem sobra")
	j.nivel = 47
	_checar(j.salvar() and FileAccess.file_exists(Jogador.caminho_save + ".c1"), "a segunda gravação guarda a anterior")
	j.nivel = 48
	j.salvar()
	_checar(int(Jogador._ler(Jogador.caminho_save + ".c1").nivel) == 46, "cópias espaçadas: não troca a cada gravação")
	# arquivo cortado no meio
	var bom := FileAccess.get_file_as_string(Jogador.caminho_save)
	_escrever("", bom.left(bom.length() / 2))
	Jogador.recuperado = ""
	var r := Jogador.carregar()
	_checar(r != null and r.nome == "Lia" and r.nivel == 46 and Jogador.recuperado.contains("cópia"), "save cortado volta da cópia")
	_checar(FileAccess.file_exists(Jogador.caminho_save + ".quebrado") and Jogador.carregar().nivel == 46, "o quebrado fica guardado e o save já está consertado")
	# caiu entre apagar o velho e pôr o novo
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Jogador.caminho_save), ProjectSettings.globalize_path(Jogador.caminho_save + ".tmp"))
	_checar(Jogador.tem_save() and Jogador.carregar().nivel == 46, "queda no meio da troca não perde nada")
	# gravação nova cortada: o save bom continua valendo
	j.salvar()
	_escrever(".tmp", bom.left(500))
	_checar(Jogador.carregar().nivel == 48, "gravação cortada ao lado não estraga o save")
	# giro das cópias
	for n in [51, 52, 53, 54]:
		j.nivel = n
		j.salvar()
		Jogador._guardar_copia(Jogador.caminho_save, true)
	_checar([1, 2, 3].map(func(i): return int(Jogador._ler("%s.c%d" % [Jogador.caminho_save, i]).nivel)) == [54, 53, 52], "ficam as três últimas cópias")
	# o menu pergunta antes de começar de novo
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	for i in 5:
		await process_frame
	menu._pedir_comecar()
	for i in 5:
		await process_frame
	var janela := menu.get_children().filter(func(c): return c is JanelaSim)
	_checar(janela.size() == 1 and Jogador.carregar().nivel == 54, "Novo jogo pergunta e ainda não mexeu no save")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.6).timeout
		root.get_texture().get_image().save_png("res://prints/menu_novo_jogo.png")
	if not janela.is_empty():
		janela[0].btn_nao.pressed.emit()
	Jogador.guardar_antigo()
	_checar(int(Jogador._ler(Jogador.caminho_save + ".antigo").nivel) == 54, "o jogo antigo fica guardado")
	_apagar()
	print("SAVE OK" if falhas == 0 else "SAVE %d FALHAS" % falhas)
	quit(falhas)
