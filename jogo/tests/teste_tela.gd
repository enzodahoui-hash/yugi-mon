extends SceneTree
## Abre a tela de batalha (modo teste), joga uma partida pela interface e salva prints (com vídeo).

func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_tela.json"  # nunca toca no save real
	Engine.time_scale = 4.0
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var ids: Array = Dados.especies.keys()
	for i in 3:
		cena._alternar(ids[i], true)
	await _print("escolha")
	cena._comecar_teste()
	var passos := 0
	var printou := false
	while passos < 30000 and cena.batalha != null:
		passos += 1
		await process_frame
		if cena._tocando:
			continue
		var b: Batalha = cena.batalha
		match b.estado:
			Batalha.Estado.AGUARDANDO_JOGADOR:
				if b.pode_usar_carta() and not cena.btn_usar.disabled:
					cena.btn_usar.pressed.emit()
					continue
				if not printou and b.turno >= 2:
					printou = true
					await _print("batalha")
					# J3: câmera de cinema da batalha comum (só o palco aproxima; painéis ficam parados)
					cena._camera(cena._centro(cena.arte_ini), 1.12, 0.05)
					await create_timer(0.2).timeout
					for q in 6: await process_frame  # máquina ocupada: um quadro só pode engolir o tempo todo
					assert(cena.palco.scale.x > 1.05 or not Config.animacoes_completas(), "câmera de cinema não aproximou")
					await _print("anim_j3_camera_comum")
					cena._camera_volta(0.05)
					await create_timer(0.15).timeout
				for n in cena.caixa_golpes.get_children():
					if n is Button and not n.disabled:
						n.pressed.emit()
						break
			Batalha.Estado.TROCA_OBRIGATORIA:
				for n in cena.caixa_troca.get_children():
					if n is Button and not n.disabled:
						n.pressed.emit()
						break
			Batalha.Estado.CAPTURA:
				await _print("captura")
				await cena._tentar("ouro")  # espera a animação do selo acabar antes de tentar de novo
				await create_timer(0.5).timeout
			_:
				print("Fim: ", Batalha.Estado.keys()[b.estado], " em ", b.turno, " turnos")
				await _print("fim")
				break
	print("TELA OK" if passos < 30000 else "TELA TRAVOU")
	quit()


func _print(nome: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/batalha_%s.png" % nome)
