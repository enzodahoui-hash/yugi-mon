extends SceneTree
## O save não pode sumir: gravação cortada, arquivo quebrado, cópias e a pergunta do Novo jogo.
var falhas := 0


func _checar(ok: bool, msg: String) -> void:
	if not ok:
		falhas += 1
		print("  FALHOU: ", msg)


func _apagar() -> void:
	for fim in ["", ".tmp", ".c1", ".c2", ".c3", ".quebrado", ".antigo", ".antes_de_baixar", ".antes_de_trocar"]:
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
	# levar para outro aparelho (F18)
	j.nivel = 54
	j.salvar()
	_checar(LevarSave.nome_do_arquivo(j).begins_with("misticos-lia-nv54-") and LevarSave.nome_do_arquivo(j).ends_with(".json"), "nome do arquivo")
	var outro := Jogador.novo("Bia Ávila", "agua", rng)
	outro.nivel = 12
	_checar(LevarSave.gravar("user://teste_levar.json", LevarSave.texto(outro)), "grava o arquivo")
	var lido := LevarSave.ler(FileAccess.get_file_as_string("user://teste_levar.json"))
	_checar(lido.erro == "" and lido.nome == "Bia Ávila" and lido.nivel == 12, "o arquivo diz quem está nele")
	for ruim in ["", "oi", "[1,2]", "{\"nome\": \"x\"}", LevarSave.texto(outro).left(900), "{\"versao\": 9999, \"nome\": \"a\", \"nivel\": 1, \"estabulo\": [], \"inventario\": {}, \"diario\": {}}"]:
		_checar(LevarSave.ler(ruim).erro != "", "arquivo ruim é recusado: " + String(ruim).left(20))
	var op := TelaOpcoes.new()
	op.jogador = j
	root.add_child(op)
	await process_frame
	op.conferir_arquivo("oi")
	_checar(op.pergunta == null and op.aviso_arquivo.text.contains("não é um jogo"), "avisa e não pergunta nada")
	op.conferir_arquivo(LevarSave.texto(outro))
	await create_timer(0.3).timeout
	_checar(op.pergunta != null and Jogador.carregar().nome == "Lia", "pergunta antes de trocar")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/save_trocar.png")
		op.pergunta.queue_free()
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/save_opcoes.png")
	op.queue_free()
	_checar(LevarSave.aplicar(lido) and not j.salvar(), "trocou, e o jogo antigo não grava por cima")
	_checar(Jogador.carregar().nome == "Bia Ávila" and int(Jogador._ler(Jogador.caminho_save + ".antes_de_trocar").nivel) == 54, "entra o do arquivo e o daqui fica guardado")
	_checar(j.salvar(), "depois de carregar, volta a gravar")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://teste_levar.json"))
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
	_teste_baixar(rng)
	_apagar()
	print("SAVE OK" if falhas == 0 else "SAVE %d FALHAS" % falhas)
	quit(falhas)


## Pedido do dono em 25/12: quem chegou alto antes da regra e nunca lutou desce, uma vez só.
func _teste_baixar(rng: RandomNumberGenerator) -> void:
	_apagar()
	var j := Jogador.novo("Lia", "fogo", rng)
	j.nivel = 40
	j.diario.erase("sem_luta_baixadas")
	var ini: Mistico = j.estabulo[0]
	ini.nivel = 45
	var por := {}
	for caso in [["parada", 48, "Margem do Lago"], ["lutou", 48, "Margem do Lago"], ["duelou", 48, "Margem do Lago"], ["com_po", 34, "Margem do Lago"], ["do_ovo", 40, "Ovo"], ["baixa", 12, "Margem do Lago"], ["no_time", 50, "Margem do Lago"], ["no_maximo", 50, "Margem do Lago"]]:
		var m := Mistico.criar("fumarel", int(caso[1]), rng)
		m.uid = String(caso[0])
		j.adicionar_mistico(m, String(caso[2]))
		por[caso[0]] = m
	por.lutou.estatisticas.batalhas = 1
	por.duelou.marcas_batalha = 2
	por.com_po.golpes_vistos_nivel = 32  # chegou no 32 e subiu 2 com Pó
	j.time_ids = [ini.uid, "no_time"]
	var po: int = j.inventario.quantidade("po_arcano")
	j.salvar()
	var k := Jogador.carregar()
	var nv := func(uid: String) -> int: return k.buscar(uid).nivel
	var minimo := Campanha.nivel_minimo_da_forma("fumarel")
	_checar(nv.call("parada") == maxi(30, minimo) and nv.call("no_maximo") == maxi(30, minimo), "quem nunca lutou desce para o nível de chegada")
	_checar(nv.call("do_ovo") == maxi(20, minimo), "a do ovo desce para o 20")
	_checar(nv.call("lutou") == 48 and nv.call("duelou") == 48, "quem lutou fica")
	_checar(nv.call("no_time") == 50 and k.buscar(ini.uid).nivel == 45 and nv.call("baixa") == 12, "time no máximo, inicial e as baixas ficam")
	_checar(nv.call("com_po") == 30 and k.inventario.quantidade("po_arcano") == po + roundi(60 * pow(1.07, 31)) + roundi(60 * pow(1.07, 32)), "o Pó gasto nela volta")
	var p: Mistico = k.buscar("parada")
	_checar(p.hp == p.hp_max and p.golpes_vistos_nivel == p.nivel and p.golpes.all(func(g): return g in p.golpes_aprendidos()), "vida cheia e só golpes que ela sabe")
	_checar(k.avisos.any(func(a): return a is Dictionary and String(a.get("recompensa", ["", ""])[1]) == "Hora de treinar!"), "o jogo avisa")
	_checar(FileAccess.file_exists(Jogador.caminho_save + ".antes_de_baixar"), "o save de antes fica guardado")
	p.nivel = 44  # treinou de novo
	k.salvar()
	_checar(Jogador.carregar().buscar("parada").nivel == 44, "acontece uma vez só")
