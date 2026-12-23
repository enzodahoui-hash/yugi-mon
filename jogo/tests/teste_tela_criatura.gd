extends SceneTree
## Abre a tela da criatura, fortalece, evolui e navega. Com vídeo, salva prints.

func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_tela_criatura.json"  # nunca toca no save real
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	root.add_child(cena)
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
	assert(not cena.arte.sem_arte, "Trovascão aparece com a arte dele")
	await _print("criatura_trovascao")
	cena.indice = 3
	cena._atualizar()
	await _print("criatura_outra")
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
	assert(cena.recursos_lbl.text.contains("Marcas de Batalha 1 / 3"), "custo de Marcas na tela")
	assert(cena.btn_fortalecer.disabled and cena.btn_fortalecer.text.contains("2 Marcas"), "botão diz quantas Marcas faltam")
	await create_timer(1.0).timeout  # espera a entrada da arte terminar
	await _print("criatura_marcas")
	# com Marcas de sobra, o que segura é a Essência Mística
	fav.marcas_batalha = 9
	cena.jogador.inventario.essencia_mistica = 20
	cena.jogador.inventario.itens["po_arcano"] = 99999
	cena._atualizar()
	assert(cena.btn_fortalecer.disabled and cena.btn_fortalecer.text.contains("40 de Essência Mística"), "botão diz quanta Essência falta")
	cena.jogador.inventario.essencia_mistica = 500
	cena._atualizar()
	assert(not cena.btn_fortalecer.disabled, "com tudo, o botão libera")
	await _print("criatura_essencia")
	cena._fortalecer()
	assert(fav.nivel == 41 and cena.jogador.inventario.essencia_mistica == 440 and fav.marcas_batalha == 6, "gasta Marcas e Essência")
	# lendária: a ficha mostra que ela vai até o 55, e no 55 para
	var l: Mistico = Mistico.criar("jaguaraz", 52, RandomNumberGenerator.new())
	cena.jogador.adicionar_mistico(l)
	cena.indice = cena.jogador.estabulo.find(l)
	l.marcas_batalha = 6
	cena._atualizar()
	assert(cena.hp_lbl.text.contains("Nível 52 de 55") and cena.recursos_lbl.text.contains("6 / 15"), "vai até o 55")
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
