extends SceneTree
## Creche dos Místicos: só casal da mesma linha bota ovo, quem está ocupado não entra (e sai sozinho), o ovo
## vem depois dos passos certos, espera lugar, nasce da forma inicial com 2 dos 3 IVs dos pais, e o save guarda.
## Com vídeo, salva prints: creche, creche_vazia, creche_ovo e creche_mundo.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_creche.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 99
	_casais()
	_ovo()
	_heranca()
	_save()
	_muitos()
	await _telas()
	print("CRECHE %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(j: Jogador, id: String, sexo: String, hp := 10, atk := 10, def := 10) -> Mistico:
	var m := Mistico.criar(id, 12, rng, {"hp": hp, "atk": atk, "def": def})
	m.sexo = sexo
	j.adicionar_mistico(m, "Teste")
	return m


## Uma espécie sem evolução de lendária e com a segunda forma da mesma linha.
func _evoluida(id: String) -> String:
	return String(Dados.especies[id].evolucao.para)


func _casais() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var pai := _novo(j, "brasalim", "macho", 15, 2, 14)
	var pai2 := _novo(j, "brasalim", "macho", 3, 3, 3)
	var mae := _novo(j, _evoluida("brasalim"), "femea", 12, 0, 15)
	var outra := _novo(j, "mantarau" if Dados.especies.has("mantarau") else "lontrix", "femea")
	_checar(Creche.combinam(pai, mae), "a forma evoluída conta como a mesma família")
	_checar(not Creche.combinam(pai, pai2), "dois machos não formam casal")
	_checar(not Creche.combinam(pai, outra), "famílias diferentes não formam casal")
	_checar(Creche.deixar(j, pai) == "" and Creche.faltam(j) == -1, "um só não bota ovo")
	_checar(Creche.deixar(j, mae) == "" and Creche.casal(j), "macho e fêmea formam o casal")
	Creche.andar(j, 40, rng)
	Creche.deixar(j, pai2)
	_checar(Creche.pais(j).size() == 2 and pai2 in Creche.pais(j) and not pai in Creche.pais(j), "outro macho troca de lugar com o que estava")
	_checar(is_zero_approx(float(Creche.estado(j).anda)), "trocar recomeça o ovo")
	Creche.andar(j, 40, rng)
	_checar(j.alternar_time(mae.uid) == "" and not Creche.casal(j) and is_zero_approx(float(Creche.estado(j).anda)), "quem entra no time sai da creche")
	_checar(Creche.deixar(j, mae).contains("time"), "quem está no time não entra na creche")
	j.alternar_time(mae.uid)
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.raridade) == "lendaria" or String(e.get("sexo", "")) != "":
			var m := Mistico.criar(id, 5, rng)
			m.sortear_sexo(rng)
			_checar(Creche.motivo(j, m) != "", "%s não gera filhote" % id)
	var l := Creche.linhas(j)
	_checar(l.size() == 1 and String(l[0].base) == Progressao.especie_base("brasalim"), "só a família com casal aparece")
	Creche.melhor_casal(j, l[0])
	_checar(pai in Creche.pais(j) and mae in Creche.pais(j), "melhor IV escolhe o pai de IV alto")
	Creche.andar(j, 40, rng)
	Creche.melhor_casal(j, l[0])
	_checar(float(Creche.estado(j).anda) > 0.0, "pedir o mesmo casal não recomeça o ovo")
	var raro := _novo(j, "brasalim", "macho", 14, 0, 14)
	Creche.melhor_casal(j, Creche.linhas(j)[0], true)
	_checar(raro in Creche.pais(j), "casal para ligas prefere ATK baixo")


func _ovo() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	_checar(Creche.andar(j, 9999, rng).is_empty(), "sem casal não há ovo")
	Creche.deixar(j, _novo(j, "brasalim", "macho", 15, 1, 15))
	Creche.deixar(j, _novo(j, "brasalim", "femea", 15, 1, 15))
	var total := Creche.passos_do_ovo("brasalim")
	_checar(Creche.andar(j, total - 1, rng).is_empty() and Creche.faltam(j) == 1, "falta 1 passo")
	var o := Creche.andar(j, 1, rng)
	_checar(not o.is_empty() and Ovos.lista(j).size() == 1 and Ovos.em(o) == "fixa", "o ovo vem e já vai para a incubadora livre")
	_checar(Creche.faltam(j) == int(total), "o próximo ovo começa sozinho")
	_checar(Ovos.especies_de(o, String(o.r)) == [Progressao.especie_base("brasalim")] and Ovos.nome_de(o).begins_with("Ovo de "), "o ovo diz quem vai nascer")
	# com a lista cheia, espera
	while not Ovos.cheio(j):
		Ovos.adicionar(j, "comum")
	_checar(Creche.andar(j, 99999, rng).is_empty() and Creche.faltam(j) == 0, "sem lugar, o ovo espera pronto")
	Ovos.lista(j).pop_back()
	_checar(not Creche.andar(j, 1, rng).is_empty(), "abriu lugar, o ovo entra")


func _heranca() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var a := _novo(j, "brasalim", "macho", 15, 0, 15)
	var b := _novo(j, "brasalim", "femea", 15, 0, 15)
	var certos := 0
	var perfeitos := 0
	for i in 800:
		var iv := Creche.herdar(a, b, rng)
		var iguais := int(iv.hp == 15) + int(iv.atk == 0) + int(iv.def == 15)
		if iguais >= 2:
			certos += 1
		if iguais == 3:
			perfeitos += 1
	_checar(certos == 800, "sempre 2 IVs dos pais")
	_checar(perfeitos > 25 and perfeitos < 80, "o terceiro é sorteado (1 em 16): %d em 800" % perfeitos)
	var fora := {"r": Creche.raridade(Progressao.especie_base("brasalim")), "falta": 0.0, "total": 1.0, "linha": Progressao.especie_base("brasalim"), "iv": {"hp": 15.0, "atk": 0.0, "def": 15.0}, "cint": 1.0}
	var antes := j.inventario.quantidade(Progressao.chave_fragmento("brasalim"))
	var res := Ovos.chocar(j, String(fora.r), rng, fora)
	var m: Mistico = res.mistico
	_checar(m.especie_id == String(fora.linha) and m.iv == {"hp": 15, "atk": 0, "def": 15}, "nasce da forma inicial com o IV do ovo")
	_checar(m.cintilante and bool(res.filhote) and String(m.capturado_em.local) == "Creche", "a chance de Cintilante do ovo vale")
	_checar(j.inventario.quantidade(Progressao.chave_fragmento("brasalim")) - antes == Ovos.fragmentos_de(fora) + 3 and Ovos.fragmentos_de(fora) < Ovos.fragmentos_de({"r": fora.r}), "dá metade dos fragmentos do ovo de totem")
	_checar(int(j.diario.filhotes) == 1, "conta para as conquistas")
	a.cintilante = true
	_checar(is_equal_approx(Mistico.chance_cintilante_filhote(a, b), 0.03), "3 em 100 com pai Cintilante")


func _save() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	_checar(Creche.pais(j).is_empty() and not bool(Creche.estado(j).aberta), "save sem creche abre vazio")
	Creche.deixar(j, _novo(j, "brasalim", "macho"))
	Creche.deixar(j, _novo(j, "brasalim", "femea"))
	Creche.andar(j, Creche.passos_do_ovo("brasalim") + 0.0, rng)
	Creche.andar(j, 33, rng)
	var falta := Creche.faltam(j)
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_checar(Creche.casal(volta) and Creche.faltam(volta) == falta, "o casal e os passos voltam do save")
	var o: Dictionary = Ovos.lista(volta)[0]
	var ch := Ovos.andar(volta, float(o.falta) + 1.0, rng)
	_checar(ch.size() == 1 and bool(ch[0].filhote), "o ovo salvo choca com o IV herdado")
	volta.estabulo.erase(Creche.pais(volta)[0])
	_checar(not Creche.casal(volta) and Creche.pais(volta).size() == 1, "se um dos pais não existe mais, a creche se ajeita")


func _muitos() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var ids: Array = Dados.especies.keys()
	for i in 3000:
		var m := Mistico.criar(ids[i % ids.size()], 10, rng)
		m.sortear_sexo(rng)
		m.uid = "m%d" % i
		j.estabulo.append(m)
	Creche.melhor_casal(j, Creche.linhas(j)[0])
	var t := Time.get_ticks_usec()
	Creche.linhas(j)
	var lista := (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	for i in 20:
		Creche.andar(j, 0.01, rng)
	var passo := (Time.get_ticks_usec() - t) / 20000.0
	print("3000 criaturas: famílias em %.0f ms, passo em %.2f ms" % [lista, passo])
	_checar(lista < 400.0 and passo < 6.0, "rápido com 3000 criaturas")


func _foto(nome: String) -> void:
	for i in 8:
		await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _telas() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	for id in ["fumarel", "brasalim"]:
		if Dados.especies.has(id):
			for i in 5:
				_novo(j, id if i % 2 == 0 or not Dados.especies[id].get("evolucao", null) is Dictionary else _evoluida(id), "macho" if i < 3 else "femea", rng.randi_range(0, 15), rng.randi_range(0, 15), rng.randi_range(0, 15))
	var n := 0
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if n < 8 and Progressao.especie_base(id) == id and String(e.raridade) in ["rara", "incomum"] and String(e.get("sexo", "")) == "" and not e.has("festa"):
			for s in ["macho", "femea", "femea"]:
				_novo(j, id, s, rng.randi_range(4, 15), rng.randi_range(0, 15), rng.randi_range(4, 15))
			n += 1
	j.nivel = 12
	j.avisos.clear()  # sem festa de IV por cima dos prints
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true  # sem diálogos por cima dos prints
	var mundo: Control = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	for i in 8:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(4.0).timeout  # o símbolo da festa some sozinho
	mundo.bloqueado = false
	mundo.abrir_creche()
	await process_frame
	var cena: TelaCreche = null
	for c in mundo.camada_modal.get_children():
		if c is TelaCreche:
			cena = c
	_checar(cena != null, "a tela abre")
	if cena == null:
		return
	await _foto("creche_vazia")
	(cena.botoes.melhor as Button).pressed.emit()
	await process_frame
	await process_frame
	_checar(Creche.casal(mundo.jogador), "o botão deixa o melhor casal")
	Creche.andar(mundo.jogador, 90, rng)
	cena.atualizar()
	await _foto("creche")
	(cena.botoes.tirar_macho as Button).pressed.emit()
	await process_frame
	await process_frame
	_checar(Creche.pais(mundo.jogador).size() == 1, "Buscar tira da creche")
	(cena.botoes.ligas as Button).pressed.emit()
	await process_frame
	await process_frame
	Creche.estado(mundo.jogador)["aberta"] = true
	mundo._ovo_da_creche(Creche.andar(mundo.jogador, 5000, rng))
	(cena.botoes.ovos as Button).pressed.emit()
	await process_frame
	await process_frame
	var ovos: TelaOvos = null
	for c in mundo.camada_modal.get_children():
		if c is TelaOvos and not c.is_queued_for_deletion():
			ovos = c
	_checar(ovos != null and ovos.botoes.has("creche"), "a tela de Ovos abre e leva de volta à Creche")
	if ovos:
		await _foto("creche_ovo")
		ovos.abrir_aba()
		await process_frame
		_checar(is_instance_valid(ovos.aba), "a aba do ovo da Creche abre")
		ovos.fechar_aba()
	mundo.queue_free()
	await process_frame
