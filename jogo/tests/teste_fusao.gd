extends SceneTree
## Fusão de Espíritos (pedido do dono, 23/12): cópias, receitas, Promessa, save, ganhos nas atividades,
## troca direta do espírito equipado e as telas.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Dados.garantir()
	Jogador.caminho_save = "user://teste_fusao.json"
	rng.seed = 11
	_regras()
	_ganhos()
	_troca()
	_reliquias()
	if DisplayServer.get_name() != "headless":
		await _telas()
		await _tela_reliquias()
	print("FUSAO OK" if falhas == 0 else "FUSAO: %d falha(s)" % falhas)
	quit(falhas)


func _regras() -> void:
	var j := Jogador.novo("T", "agua", rng)
	j.nivel = 30
	Espiritos.ganhar(j, "gotelim")
	_checar(Espiritos.copias(j, "gotelim") == 0 and Espiritos.fusoes_prontas(j) == 0, "o primeiro não é cópia")
	for i in 3:
		Espiritos.ganhar(j, "gotelim")
	_checar(Espiritos.fusoes_prontas(j, "incomum") == 0 and Espiritos.fundir(j, "incomum", ["gotelim", "gotelim", "gotelim", "gotelim"], rng).is_empty(), "3 cópias não bastam e o espírito em uso nunca é gasto")
	Espiritos.ganhar(j, "seixim")
	_checar(Espiritos.fundir(j, "incomum", ["gotelim", "gotelim", "gotelim", "seixim"], rng).is_empty() and Espiritos.copias(j, "gotelim") == 3, "não funde o único Seixim nem gasta o resto")
	Espiritos.ganhar(j, "seixim")
	_checar(Espiritos.fundir(j, "raro", ["gotelim", "gotelim", "gotelim", "seixim"], rng).is_empty(), "grau errado não funde")
	var ids := Espiritos.escolher_copias(j, "incomum")
	_checar(ids.size() == 4 and ids.count("gotelim") == 3 and ids.count("seixim") == 1, "preenche com o que mais sobra")
	var r := Espiritos.fundir(j, "incomum", ids, rng)
	_checar(not r.is_empty() and String(r.raridade) == ("raro" if r.sucesso else "incomum"), "a fusão devolve um espírito do grau certo")
	_checar(Espiritos.total_copias(j, "incomum") <= 1 and j.espiritos.has("gotelim") and j.espiritos.has("seixim"), "gastou as 4 cópias e manteve os espíritos")
	# chance e Promessa: falhas seguidas nunca passam do limite
	for g in ["incomum", "raro", "epico"]:
		var k := Jogador.novo("K", "fogo", rng)
		var rc := Espiritos.receita(g)
		Espiritos.ganhar_varios(k, g, 9000, rng)
		var rs := Espiritos.fundir_tudo(k, g, rng, 2000)
		var deu := 0
		var seguidas := 0
		var pior := 0
		for x in rs:
			deu += int(x.sucesso)
			seguidas = 0 if x.sucesso else seguidas + 1
			pior = maxi(pior, seguidas)
		var p := float(rc.chance)
		var esperado := p / (1.0 - pow(1.0 - p, int(rc.promessa) + 1))
		_checar(rs.size() == 2000 and absf(deu / 2000.0 - esperado) < 0.03, "%s: taxa perto do esperado (%.3f e %.3f)" % [g, deu / 2000.0, esperado])
		_checar(pior == int(rc.promessa), "%s: no máximo %d falhas seguidas (%d)" % [g, rc.promessa, pior])
	# lendários repetidos chamam um que falta
	var l := Jogador.novo("L", "fogo", rng)
	for i in 4:
		Espiritos.ganhar(l, "aurelion")
	var rl := Espiritos.fundir(l, "lendario", ["aurelion", "aurelion", "aurelion"], rng)
	_checar(rl.sucesso and rl.novo and String(rl.id) != "aurelion", "3 lendários repetidos dão um novo")
	# save
	Espiritos.ganhar_varios(j, "incomum", 40, rng)
	j.mundo["promessa_fusao"] = {"incomum": 4}
	j.salvar()
	var c := Jogador.carregar()
	_checar(Espiritos.total_copias(c, "incomum") == Espiritos.total_copias(j, "incomum") and Espiritos.falta_promessa(c, "incomum") == 2, "save guarda as cópias e a Promessa")
	var velho := j.to_dict().duplicate(true)
	for id in velho.espiritos:
		velho.espiritos[id].erase("copias")
	velho.mundo.erase("promessa_fusao")
	var v := Jogador.from_dict(velho)
	_checar(v.espiritos.size() == j.espiritos.size() and Espiritos.total_copias(v, "incomum") == 0 and Espiritos.falta_promessa(v, "incomum") == 6, "save antigo abre sem cópias")


func _ganhos() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 14
	for f in Espiritos.cfg().ganhos:
		_checar(Espiritos.achar(j, f, rng, 999.0) == "", "nada de espírito antes do nível 15 (%s)" % f)
	j.nivel = 30
	for f in Espiritos.cfg().ganhos:
		var antes := j.espiritos.size() + Espiritos.total_copias(j, "incomum")
		_checar(Espiritos.achar(j, f, rng, 999.0) != "" and j.espiritos.size() + Espiritos.total_copias(j, "incomum") > antes, "%s dá espírito" % f)
	for rar in Espiritos.ORDEM:
		var antes := _total(j)
		Rotina.dar(j, "espirito_" + rar, 3)
		_checar(_total(j) == antes + 3 and j.inventario.quantidade("espirito_" + rar) == 0, "prêmio de espírito %s vai direto para a coleção" % rar)
		_checar(ResourceLoader.exists("res://arte/itens/espirito_%s.png" % rar), "ícone do espírito " + rar)
	_checar(Rotina.texto_itens([["espirito_incomum", 5], ["espirito_raro", 1]]) == "5 Espíritos Incomuns, 1 Espírito Raro", "nome no plural")
	var n := 0
	for i in 200:
		if Espiritos.achar(j, "selvagem", rng) != "":
			n += 1
	_checar(n > 75 and n < 130, "cerca de metade das batalhas dá espírito (%d de 200)" % n)


func _total(j: Jogador) -> int:
	var n := j.espiritos.size()
	for r in Espiritos.ORDEM:
		n += Espiritos.total_copias(j, r)
	return n


func _troca() -> void:
	var j := Jogador.novo("T", "agua", rng)
	j.nivel = 15
	Espiritos.ganhar(j, "brumim")
	Espiritos.ganhar(j, "olhocacador")
	_checar(j.espiritos_equipados == ["brumim"] and Espiritos.podem_sair(j, "olhocacador") == ["brumim"], "espaço cheio: o Brumim pode sair")
	_checar(Espiritos.trocar(j, "olhocacador", "brumim") and j.espiritos_equipados == ["olhocacador"], "troca direta")
	_checar(not Espiritos.trocar(j, "olhocacador", "brumim"), "não troca quem já entrou")
	j.nivel = 35
	Espiritos.ganhar(j, "aurelion")
	Espiritos.ganhar(j, "maeforja")
	_checar(Espiritos.podem_sair(j, "maeforja") == ["aurelion"], "lendário só troca com o lendário em uso")
	_checar(Espiritos.podem_sair(j, "brumim") == [], "com espaço livre, não precisa sair ninguém")


func _reliquias() -> void:
	var j := Jogador.novo("T", "agua", rng)
	j.nivel = 30
	for f in Reliquias.cfg().ganhos:
		_checar(Reliquias.achar(j, f, rng, 999.0) == "", "sem espírito, nada de relíquia (%s)" % f)
	Espiritos.ganhar(j, "gotelim")
	Espiritos.ganhar(j, "forjador")
	for f in Reliquias.cfg().ganhos:
		var n := j.reliquias.size()
		_checar(Reliquias.achar(j, f, rng, 999.0) != "" and j.reliquias.size() > n, "%s dá relíquia" % f)
	j.reliquias.clear()
	for i in 4:
		Reliquias.ganhar(j, "amuleto_brasa", "comum")
	Reliquias.por(j, "gotelim", 0, String(j.reliquias[0].uid))
	_checar(Reliquias.fusoes_prontas(j, "comum") == 0 and Reliquias.fundir(j, "comum", j.reliquias.map(func(r): return r.uid), rng).is_empty() and j.reliquias.size() == 4, "a presa no espírito nunca é gasta")
	Reliquias.ganhar(j, "anel_magma", "comum")
	var solta := String(j.reliquias[1].uid)
	_checar(Reliquias.fundir(j, "comum", [solta, solta, solta, solta], rng).is_empty() and j.reliquias.size() == 5, "a mesma peça não entra duas vezes")
	Reliquias.buscar(j, solta).nivel = 3
	_checar(Reliquias.fusoes_prontas(j, "comum") == 0 and Reliquias.para_fundir(j, "comum", true).size() == 4, "fortalecida só entra à mão")
	var aco := j.inventario.aco_negro
	var volta := Reliquias.aco_investido(Reliquias.buscar(j, solta)) / 2
	j.mundo["promessa_reliquia"] = {"comum": int(Reliquias.receita("comum").promessa)}
	var r := Reliquias.fundir(j, "comum", Reliquias.para_fundir(j, "comum", true).map(func(x): return x.uid), rng)
	_checar(r.sucesso and r.garantido and r.raridade == "rara" and String(Reliquias.peca(r.id).conjunto) == "brasa", "Promessa cheia dá uma rara do mesmo conjunto")
	_checar(j.reliquias.size() == 2 and volta > 0 and j.inventario.aco_negro == aco + volta, "gasta 4, dá 1 e devolve metade do Aço dos níveis")
	for g in ["comum", "rara", "epica"]:
		var k := Jogador.novo("K", "fogo", rng)
		var rc := Reliquias.receita(g)
		var deu := 0
		var total := 0
		var pior := 0
		var seguidas := 0
		for volta_i in 6:
			Reliquias.ganhar_varias(k, g, 800, rng)
			for x in Reliquias.fundir_tudo(k, g, rng):
				total += 1
				deu += int(x.sucesso)
				seguidas = 0 if x.sucesso else seguidas + 1
				pior = maxi(pior, seguidas)
			k.reliquias.clear()
		var p := float(rc.chance)
		var esperado := p / (1.0 - pow(1.0 - p, int(rc.promessa) + 1))
		_checar(total == 1200 and absf(deu / float(total) - esperado) < 0.045, "%s: taxa %.3f, esperado %.3f" % [g, deu / float(total), esperado])
		_checar(pior <= int(rc.promessa), "%s: no máximo %d falhas seguidas (%d)" % [g, rc.promessa, pior])
	var l := Jogador.novo("L", "fogo", rng)
	for i in 3:
		Reliquias.ganhar(l, "selo_perola", "lendaria")
	var rl := Reliquias.fundir(l, "lendaria", l.reliquias.map(func(x): return x.uid), rng)
	_checar(rl.sucesso and rl.novo and String(rl.id) != "selo_perola", "3 lendárias dão uma que falta")
	for rar in Reliquias.RARIDADES:
		var n := j.reliquias.size()
		Rotina.dar(j, "reliquia_" + rar, 2)
		_checar(j.reliquias.size() == n + 2 and ResourceLoader.exists("res://arte/itens/reliquia_%s.png" % rar), "prêmio e ícone de relíquia " + rar)
	_checar(Rotina.texto_itens([["reliquia_comum", 3], ["reliquia_epica", 1]]) == "3 Relíquias Comuns, 1 Relíquia Épica", "relíquias no plural")
	j.salvar()
	_checar(Reliquias.falta_promessa(Jogador.carregar(), "comum") == Reliquias.falta_promessa(j, "comum"), "save guarda a Promessa das relíquias")


func _tela_reliquias() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 40
	Espiritos.ganhar(j, "gotelim")
	Reliquias.ganhar_varias(j, "comum", 75, rng)
	Reliquias.ganhar_varias(j, "rara", 9, rng)
	j.reliquias[3].nivel = 4
	var t := TelaEspiritos.new()
	t.jogador = j
	t.aba = "reliquias"
	root.add_child(t)
	await create_timer(0.3).timeout
	await _print("fusao_reliquias_bolsa")
	t.abrir_fusao(true)
	await create_timer(0.3).timeout
	t.fusao._preencher()
	await create_timer(0.3).timeout
	await _print("fusao_reliquias_cheia")
	_checar(t.fusao.vagas.size() == 4, "preenche as 4 vagas")
	j.mundo["promessa_reliquia"] = {"comum": 5}
	t.fusao.fundir()
	await create_timer(0.7).timeout
	await _print("fusao_reliquias_girando")
	t.fusao._t_fase = 5.0
	await create_timer(0.8).timeout
	_checar(bool(t.fusao.res.sucesso), "a tela mostra o sucesso")
	await _print("fusao_reliquias_sucesso")
	t.fusao.voltar()
	await create_timer(0.2).timeout
	var antes := [t.fusao.btn_fundir.global_position, t.fusao.btn_tudo.global_position]
	t.fusao._preencher()
	await create_timer(0.2).timeout
	_checar(antes == [t.fusao.btn_fundir.global_position, t.fusao.btn_tudo.global_position], "os botões não andam depois de Preencher")
	var tinha := j.reliquias.size()
	t.fusao.pedir_tudo()
	await create_timer(0.2).timeout
	_checar(is_instance_valid(t.fusao.pergunta) and j.reliquias.size() == tinha, "Fundir tudo pergunta antes de gastar")
	await _print("fusao_pergunta")
	t.fusao.fundir_tudo()
	t.fusao._t_fase = 5.0
	await create_timer(1.6).timeout
	await _print("fusao_reliquias_tudo")
	t.fusao.voltar()
	t.fusao.outra.emit()
	await create_timer(0.3).timeout
	_checar(is_instance_valid(t.fusao) and not t.fusao is TelaFusaoReliquias, "o botão leva à Fusão de Espíritos")
	t.queue_free()


func _telas() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 40
	j.inventario.adicionar("bau_espiritual", 3)
	Espiritos.ganhar_varios(j, "incomum", 90, rng)
	Espiritos.ganhar_varios(j, "raro", 16, rng)
	Espiritos.ganhar(j, "olhocacador")
	var t := TelaEspiritos.new()
	t.jogador = j
	root.add_child(t)
	await create_timer(0.3).timeout
	for id in ["olhocacador", "forjador", "guardiao"]:  # um que não está em uso
		if j.espiritos.has(id) and not id in j.espiritos_equipados:
			t.sel = id
	_checar(Espiritos.podem_sair(j, t.sel).size() == 3, "três podem sair")
	t._montar()
	await _print("fusao_espiritos_tela")
	t.saindo = true
	t._montar()
	await _print("fusao_trocar_quem_sai")
	var sai := String(j.espiritos_equipados[1])
	t.tocar_espaco(sai)
	_checar(j.espiritos_equipados[1] == t.sel and not sai in j.espiritos_equipados, "tocar no espaço troca")
	await _print("fusao_trocado")
	t.abrir_fusao()
	var f := t.fusao
	await create_timer(0.3).timeout
	await _print("fusao_vazia")
	f._preencher()
	await create_timer(0.4).timeout
	await _print("fusao_cheia")
	j.mundo["promessa_fusao"] = {"incomum": 0}
	f.fundir()
	await create_timer(0.9).timeout
	await _print("fusao_girando")
	await create_timer(1.3).timeout
	_checar(f.fase == "resultado" and f.btn_ok != null, "mostra o resultado")
	f.voltar()
	# sucesso garantido e fracasso forçado
	for caso in [["sucesso", 6], ["falha", 0]]:
		for tent in 40:
			j.mundo["promessa_fusao"] = {"incomum": caso[1]}
			f.grau = "incomum"
			f._preencher()
			f.fundir()
			f._t_fase = 5.0
			await create_timer(0.8).timeout
			if bool(f.res.sucesso) == (caso[0] == "sucesso"):
				break
			f.voltar()
		await _print("fusao_" + caso[0])
		f.voltar()
	j.mundo["promessa_fusao"] = {"incomum": 6}
	Espiritos.ganhar_varios(j, "incomum", 120, rng)
	f.voltar()
	await _print("fusao_promessa_cheia")
	f.fundir_tudo()
	f._t_fase = 5.0
	await create_timer(1.6).timeout
	_checar(f.varios.size() > 20 and Espiritos.fusoes_prontas(j, "incomum") == 0, "fundir tudo gasta todas as cópias")
	await _print("fusao_tudo")
	f.voltar()
	f.fechou.emit()
	await create_timer(0.2).timeout
	_checar(not is_instance_valid(f), "voltar fecha a Fusão")
	# baús em sequência
	t._abrir_bau()
	t.abertura.t = t.abertura.t_fim
	await create_timer(1.2).timeout
	await _print("fusao_bau_em_sequencia")
	t.abertura.outro.emit()
	await create_timer(0.3).timeout
	_checar(is_instance_valid(t.abertura) and t.abertura.restam == 1, "Abrir outro emenda no próximo baú")
	t.queue_free()


func _print(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
