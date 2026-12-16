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
	print("TELA CRIATURA OK")
	quit()


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
