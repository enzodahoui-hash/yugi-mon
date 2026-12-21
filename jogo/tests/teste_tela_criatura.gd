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
	print("TELA CRIATURA OK")
	quit()


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
