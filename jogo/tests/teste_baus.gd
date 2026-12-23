extends SceneTree
## Baús Espirituais: um por nível do mago a partir do 20 (Dourado a cada 5), boas-vindas para quem já
## passou do 20, abrir dá Essência, Pó Espiritual, Aço Negro e às vezes um espírito; a abertura
## cinematográfica abre na tela de Espíritos. Com vídeo, salva prints da abertura (lendário, épico e sem espírito).

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_baus.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 2020
	_regras()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("BAUS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras() -> void:
	# jogador novo (nível 1): nada; sobe até o 21 → 2 baús (20 Dourado, 21 comum)
	var j := Jogador.novo("T", "fogo", rng)
	_checar(BausEspirito.verificar(j).is_empty(), "nível 1 não ganha baú")
	_checar(int(j.mundo.bau_nivel) == j.nivel, "começa a contar")
	while j.nivel < 21:
		j.dar_xp(Progressao.xp_para_nivel_mago(j.nivel))
	_checar(j.inventario.quantidade("bau_espiritual_dourado") == 1, "nível 20 dá Dourado (%d)" % j.inventario.quantidade("bau_espiritual_dourado"))
	_checar(j.inventario.quantidade("bau_espiritual") == 1, "nível 21 dá baú comum (%d)" % j.inventario.quantidade("bau_espiritual"))
	var avisos_bau := j.avisos.filter(func(a): return a is Dictionary and a.has("bau"))
	_checar(avisos_bau.size() == 2, "avisa cada baú na tela (%d)" % avisos_bau.size())
	_checar(BausEspirito.verificar(j).is_empty(), "não dá de novo o mesmo nível")
	# save antigo já no nível 33 sem a marca: ganha 1 Dourado de boas-vindas, uma vez
	var v := Jogador.novo("V", "agua", rng)
	v.nivel = 33
	v.mundo.erase("bau_nivel")
	_checar(BausEspirito.verificar(v) == ["bau_espiritual_dourado"], "boas-vindas: 1 Dourado")
	_checar(BausEspirito.verificar(v).is_empty(), "boas-vindas só uma vez")
	v.nivel = 35
	_checar(BausEspirito.verificar(v) == ["bau_espiritual", "bau_espiritual_dourado"], "34 comum e 35 Dourado")
	# abrir
	var antes_aco := j.inventario.aco_negro
	var antes_ess := j.inventario.essencia_arcana
	var r := BausEspirito.abrir(j, "bau_espiritual", rng)
	_checar(not r.is_empty() and j.inventario.quantidade("bau_espiritual") == 0, "abriu e gastou o baú")
	_checar(j.inventario.aco_negro - antes_aco == int(r.aco) and int(r.aco) >= 40, "Aço Negro entra")
	_checar(j.inventario.essencia_arcana - antes_ess == int(r.essencia) and int(r.essencia) >= 3, "Essência entra")
	_checar(BausEspirito.abrir(j, "bau_espiritual", rng).is_empty(), "sem baú não abre")
	# chance de espírito: Dourado dá mais e os raros são mais raros
	var cont := {"bau_espiritual": {}, "bau_espiritual_dourado": {}}
	for tipo in cont:
		for i in 20000:
			var x := BausEspirito.sortear_raridade(tipo, rng)
			cont[tipo][x] = int(cont[tipo].get(x, 0)) + 1
	var c: Dictionary = cont.bau_espiritual
	var d: Dictionary = cont.bau_espiritual_dourado
	_checar(int(c.get("incomum", 0)) > int(c.get("raro", 0)) and int(c.get("raro", 0)) > int(c.get("epico", 0)) and int(c.get("epico", 0)) > int(c.get("lendario", 0)), "mais raro, menos chance %s" % str(c))
	_checar(int(c.get("lendario", 0)) > 0, "lendário pode sair")
	_checar(int(d.get("", 0)) < int(c.get("", 0)) and int(d.get("lendario", 0)) > int(c.get("lendario", 0)), "Dourado dá mais espírito")
	# espírito sai do baú
	var e := Jogador.novo("E", "fogo", rng)
	e.nivel = 30
	e.inventario.adicionar("bau_espiritual_dourado", 300)
	var achou := false
	for i in 300:
		var rr := BausEspirito.abrir(e, "bau_espiritual_dourado", rng)
		if String(rr.espirito) != "":
			achou = true
			_checar(e.espiritos.has(String(rr.espirito)), "o espírito entra na coleção")
			_checar(not rr.verdes.is_empty() and Espiritos.total_copias(e, "incomum") > 0, "o baú sempre traz espíritos incomuns")
			break
	_checar(achou, "algum espírito em 300 Dourados")
	# save guarda a contagem
	var dd := j.to_dict()
	var j2 := Jogador.from_dict(dd)
	_checar(int(j2.mundo.get("bau_nivel", -1)) == j.nivel, "contagem no save")


func _esp(rar: String) -> String:
	for x in Espiritos.lista():
		if String(x.raridade) == rar and TelaEspiritos.arte(String(x.id)) != null:
			return String(x.id)
	return ""


func _prints() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 30
	j.inventario.adicionar("bau_espiritual", 2)
	j.inventario.adicionar("bau_espiritual_dourado", 1)
	var tela := TelaEspiritos.new()
	tela.jogador = j
	root.add_child(tela)
	await create_timer(0.3).timeout
	_checar(tela.btn_bau != null and not tela.btn_bau.disabled, "botão de abrir baú ligado")
	await _print("baus_tela")
	for caso in [["lendario", "bau_espiritual_dourado"], ["epico", "bau_espiritual_dourado"], ["", "bau_espiritual"]]:
		var id := _esp(caso[0]) if caso[0] != "" else ""
		var res := {"tipo": caso[1], "essencia": 9, "po": 40, "aco": 220, "espirito": id, "raridade": caso[0] if id != "" else "", "novo": true, "texto": "", "verdes": {"gotelim": 4, "seixim": 3}}
		tela.mostrar_abertura(res)
		var a: AberturaBau = tela.abertura
		var nome: String = "baus_" + (caso[0] if caso[0] != "" else "sem")
		await create_timer(a.t_estouro * 0.8).timeout
		await _print(nome + "_1_tremendo")
		await create_timer(a.t_estouro * 0.2 + 0.12).timeout
		await _print(nome + "_2_estouro")
		await create_timer(a.t_fim - a.t_estouro + 0.2).timeout
		_checar(a._btn.visible, "Continuar aparece no fim")
		await _print(nome + "_3_revelado")
		a._btn.pressed.emit()
		await create_timer(0.3).timeout
		_checar(not is_instance_valid(a), "Continuar fecha a abertura")
	tela.queue_free()


func _print(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
