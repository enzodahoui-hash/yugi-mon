extends SceneTree
## Abre a tela da criatura, fortalece, evolui e navega. Com vídeo, salva prints.

func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_tela_criatura.json"  # nunca toca no save real
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	# o mago novato segura a criatura: o botão diz em que nível dele ela volta a subir
	cena.jogador.nivel = 1
	cena._atual().nivel = 30
	cena._atualizar()
	assert(cena.btn_fortalecer.disabled and cena.btn_fortalecer.text.contains("mago no nível 21"), "limite do mago")
	await _print("criatura_limite_mago")
	cena._atual().nivel = 14
	cena._atual().recalcular()
	cena.jogador.nivel = 60
	cena._atualizar()
	await _print("criatura_antes")
	var m: Mistico = cena._atual()
	var nv := m.nivel
	cena.btn_fortalecer.pressed.emit()
	assert(m.nivel == nv + 1, "fortalecer")
	cena.btn_evoluir.pressed.emit()
	print("Depois de evoluir: ", m.nome, " nv ", m.nivel, " PM ", m.pm())
	await _print("criatura_evoluiu")
	# com doces e sem fragmentos não evolui: a ficha oferece a troca, e só a troca gasta os doces
	var inv: Inventario = cena.jogador.inventario
	var t: Mistico = Mistico.criar("faiscao", 36, RandomNumberGenerator.new())
	cena.jogador.adicionar_mistico(t)
	cena.indice = cena.jogador.estabulo.find(t)
	inv.itens["frag_faisquim"] = 8
	inv.itens["doce_universal"] = 20
	cena._atualizar()
	assert(cena.btn_evoluir.disabled and cena.btn_doces.visible, "sem os 75 fragmentos o botão fica apagado")
	cena.btn_evoluir.pressed.emit()
	assert(t.especie_id == "faiscao" and inv.quantidade("doce_universal") == 20, "não evoluiu nem gastou doce")
	await create_timer(0.9).timeout
	await _print("criatura_sem_fragmentos")
	cena.btn_doces.pressed.emit()
	await process_frame
	assert(cena.tela_doces.qtd == 14, "sugere os 14 doces que fecham 75")
	await _print("criatura_trocar_doces")
	cena.tela_doces.botoes.trocar.pressed.emit()
	await process_frame
	assert(inv.quantidade("frag_faisquim") == 78 and inv.quantidade("doce_universal") == 6 and not cena.btn_evoluir.disabled)
	cena.btn_evoluir.pressed.emit()
	assert(t.especie_id == "trovascao" and inv.quantidade("frag_faisquim") == 3, "evoluiu gastando os 75 fragmentos")
	await create_timer(4.0).timeout
	assert(not cena.arte.sem_arte, "Thunderuff aparece com a arte dele")
	await _print("criatura_trovascao")
	cena.indice = 3
	cena._atualizar()
	await _print("criatura_outra")
	# o selo diz a raridade de cada uma, com acento e estrelas nas de cima
	for par in [["ventrilho", ""], ["zenitar", "★ MÍTICA ★"], ["slumbrax", "★ LENDÁRIA ★"]]:
		var r: Mistico = Mistico.criar(String(par[0]), 45, RandomNumberGenerator.new())
		cena.jogador.adicionar_mistico(r)
		cena.indice = cena.jogador.estabulo.find(r)
		cena._atualizar()
		assert(cena.selo_rar.raridade == r.raridade and (par[1] == "" or cena.selo_rar.texto.text == par[1]), "selo de raridade")
		await create_timer(0.4).timeout
		await _print("criatura_raridade_" + r.raridade)
	cena.indice = 3
	cena._atualizar()
	# as outras abas, e a ficha de uma criatura Única
	for a in ["atributos", "golpes", "mais"]:
		cena._botoes_aba[a].pressed.emit()
		assert(cena._paginas[a].visible and not cena._paginas.crescer.visible, "aba " + a)
		await _print("criatura_aba_" + a)
	var u: Mistico = Mistico.criar("jaguaraz", 45, RandomNumberGenerator.new(), {"atk": 15, "def": 15, "hp": 15})
	u.cintilante = true
	u.cor_giro = 1.4
	u.peso_kg = float(Dados.especies.jaguaraz.peso_kg) * 1.25 * 1.25
	cena.jogador.adicionar_mistico(u)
	cena.indice = cena.jogador.estabulo.find(u)
	cena._botoes_aba.crescer.pressed.emit()
	await create_timer(0.5).timeout
	await _print("criatura_unica")
	cena._passar(-1)
	assert(cena._atual() != u, "a seta passa para a outra")
	cena.indice = 3
	cena._atualizar()
	# tela de golpes: equipados, disponíveis com custo e próximos por nível
	cena._abrir_golpes()
	await _print("criatura_golpes")
	cena._golpes_tela.queue_free()
	# favoritar pela estrela: marca, salva na hora e desmarca
	var fav: Mistico = cena._atual()
	var antes: bool = fav.favorito
	cena.estrela.pressed.emit()
	assert(fav.favorito != antes, "a estrela não alternou o favorito")
	assert(cena.estrela.text == ("★" if fav.favorito else "☆"))
	var txt := FileAccess.get_file_as_string(Jogador.caminho_save)
	assert(txt.contains("\"favorito\": %s" % str(fav.favorito).to_lower()) or txt.contains("\"favorito\":%s" % str(fav.favorito).to_lower()), "favorito não foi salvo")
	await _print("criatura_favorita")
	cena.estrela.pressed.emit()
	assert(fav.favorito == antes)
	# nível 40: o custo mostra as Marcas de Batalha e o botão diz quantas faltam
	fav.nivel = 40
	fav.marcas_batalha = 1
	fav.recalcular()
	cena._atualizar()
	assert(cena.recursos_lbl.text.contains("1 / 10"), "vitórias que ela pede, na tela")
	assert(cena.btn_fortalecer.disabled and cena.btn_fortalecer.text.contains("9 pontos de batalha"), "botão diz quantos pontos faltam")
	await create_timer(1.0).timeout  # espera a entrada da arte terminar
	await _print("criatura_marcas")
	# com as vitórias, sobe sem gastar mais nada
	fav.marcas_batalha = 14
	cena.jogador.inventario.essencia_mistica = 0
	cena.jogador.inventario.itens["po_arcano"] = 0
	cena._atualizar()
	assert(not cena.btn_fortalecer.disabled, "com tudo, o botão libera")
	await _print("criatura_essencia")
	cena._fortalecer()
	assert(fav.nivel == 41 and fav.marcas_batalha == 4, "gasta só as vitórias")
	# lendária: a ficha mostra que ela vai até o 55, e no 55 para
	var l: Mistico = Mistico.criar("jaguaraz", 52, RandomNumberGenerator.new())
	cena.jogador.adicionar_mistico(l)
	cena.indice = cena.jogador.estabulo.find(l)
	l.marcas_batalha = 6
	cena._atualizar()
	assert(cena.nivel_lbl.text.contains("Nível 52 de 55") and cena.recursos_lbl.text.contains("6 / 58"), "vai até o 55")
	await create_timer(1.0).timeout
	await _print("criatura_nivel_55")
	l.nivel = 55
	l.recalcular()
	cena._atualizar()
	assert(cena.btn_fortalecer.disabled and cena.btn_fortalecer.text == "Nível máximo", "no 55 acabou")
	print("TELA CRIATURA OK")
	quit()


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
