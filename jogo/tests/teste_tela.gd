extends SceneTree
## Abre a tela de batalha, joga uma partida pelos botões e (se houver vídeo) salva prints.

func _initialize() -> void:
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var ids: Array = Dados.especies.keys()
	for i in 3:
		cena._alternar(ids[i], true)
	await _print("escolha")
	cena._comecar()
	await process_frame
	var passos := 0
	while passos < 300 and cena.batalha != null:
		passos += 1
		var b: Batalha = cena.batalha
		match b.estado:
			Batalha.Estado.AGUARDANDO_JOGADOR:
				if b.pode_usar_carta():
					cena.btn_usar.pressed.emit()
				if b.estado == Batalha.Estado.AGUARDANDO_JOGADOR:
					if passos == 3:
						await _print("batalha")
					cena.caixa_golpes.get_child(-1).pressed.emit()
			Batalha.Estado.TROCA_OBRIGATORIA:
				for n in cena.caixa_troca.get_children():
					if n is Button and not n.disabled:
						n.pressed.emit()
						break
			Batalha.Estado.CAPTURA:
				await _print("captura")
				cena.caixa_captura.get_child(-1).pressed.emit()
			_:
				print("Fim: ", Batalha.Estado.keys()[b.estado], " em ", b.turno, " turnos")
				await _print("fim")
				break
		await process_frame
	print("TELA OK")
	quit()


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
