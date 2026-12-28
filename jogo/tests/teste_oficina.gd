extends SceneTree
## Mural da Oficina (Fase P): pais, nível, preço, picaretas e piso da batida, Golpe Lendário, efeitos, save e tela.

var falhas := 0


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Dados.garantir()
	Jogador.caminho_save = "user://teste_oficina.json"
	Oficina.sem_provas = true  # as provas têm teste próprio (teste_desafio)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "pedra", rng)
	var n := 0
	for r in Oficina.ramos():
		n += r.nos.size()
		for no in r.nos:
			_checar(ResourceLoader.exists("res://arte/itens/%s.png" % no.icone), "ícone de " + String(no.id))
			for p in no.pais:
				_checar(not Oficina.no(String(p)).is_empty(), "pai existe: %s" % p)
	_checar(Oficina.ramos().size() == 6 and n == 45, "6 ramos e 45 nós")
	_checar(Oficina.tem(j, "picareta_comum") and Oficina.tem(j, "moveis_comuns"), "começa com a picareta comum e os móveis comuns")
	_checar(is_equal_approx(Oficina.duracao_batida(j), 7.0), "batida da picareta comum 7,0 s")
	# regras de compra
	j.inventario.aco_negro = 0
	j.inventario.essencia_mistica = 0
	j.nivel = 1
	_checar(Oficina.motivo(j, "picareta_verde").begins_with("Precisa: Cabo de Freixo"), "sem o pai não compra")
	_checar(Oficina.motivo(j, "cabo_freixo").begins_with("Precisa: nível 5"), "sem o nível não compra")
	j.nivel = 60
	_checar(Oficina.motivo(j, "cabo_freixo").begins_with("Falta Aço"), "sem Aço não compra")
	j.inventario.aco_negro = 3000
	j.inventario.essencia_mistica = 80
	_checar(Oficina.comprar(j, "cabo_freixo") == "" and j.inventario.aco_negro == 0 and j.inventario.essencia_mistica == 80, "compra só com Aço: a Seiva Arcana não sai")
	var pagou := Jogador.novo("Velho", "agua", rng)
	pagou.oficina.append_array(["cabo_freixo", "picareta_verde"])
	Oficina.migrar(pagou)
	Oficina.migrar(pagou)
	_checar(pagou.inventario.essencia_mistica == 380, "save antigo recebe de volta a Essência que o Mural cobrou, uma vez só")
	_checar(is_equal_approx(Oficina.duracao_batida(j), 6.9), "cabo tira 0,1 s")
	for r in Oficina.ramos():
		for no in r.nos:
			_checar(not no.get("em_breve", false), "%s já funciona (nada em breve no mural)" % no.id)
			_checar(int(no.aco) == 0 or String(no.id).begins_with("casa_") or String(no.id).begins_with("fornalha") or not (no.valores as Dictionary).is_empty()
				or Oficios.TODOS.any(func(o): return String(Oficios.info(o).no) == String(no.id)) or String(no.id) in ["cama_pet", "fogao_pedra", "estufa"], "%s tem efeito nos dados" % no.id)
	# todas as picaretas
	j.inventario.aco_negro = 10000000
	j.inventario.essencia_mistica = 1000000
	for id in ["picareta_verde", "lamina_temperada", "picareta_azul", "gema_foco", "picareta_vermelha", "empunhadura_runica", "picareta_amarela"]:
		_checar(Oficina.comprar(j, id) == "", "compra " + id)
	_checar(j.picareta_equipada == "picareta_amarela", "a melhor picareta entra equipada")
	_checar(is_equal_approx(Oficina.duracao_batida(j), 5.2 - 0.3), "amarela com cabo e empunhadura: 4,9 s")
	_checar(is_equal_approx(Oficina.bonus_aco(j), 0.33), "amarela +30% e lâmina +3%")
	_checar(Oficina.golpe_lendario(j) == 25, "Golpe Lendário a cada 25")
	j.atributos.vigor = 90
	j.talentos["minerador_m2"] = true
	_checar(Oficina.duracao_batida(j) >= Oficina.PISO_BATIDA - 0.0001, "a batida nunca passa do piso de 3,5 s")
	j.atributos.vigor = 0
	j.talentos.clear()
	_checar(Oficina.equipar_picareta(j, "picareta_azul") == "" and is_equal_approx(Oficina.bonus_aco(j), 0.13), "trocar para a azul muda o bônus")
	_checar(Oficina.equipar_picareta(j, "lanterna_mineiro") != "", "só equipa picareta")
	# outros ramos
	_checar(Oficina.comprar(j, "botas_trilha") == "" and Oficina.comprar(j, "botas_vento") == "", "compra as botas")
	_checar(is_equal_approx(Oficina.mult_velocidade(j), 1.10), "botas substituem: +10%")
	_checar(Oficina.comprar(j, "sacola_selos") == "" and Oficina.preco_loja(j, "selo_cobre", 100) == 90, "Sacola: selo de cobre 10% mais barato")
	_checar(Oficina.preco_loja(j, "selo_prata", 100) == 100, "Sacola não mexe na prata")
	Oficina.comprar(j, "luvas_arremesso")
	Captura.bonus_excelente = Oficina.bonus_excelente(j)
	var a: Dictionary = Captura.dados().acertos
	_checar(Captura.acerto_por_anel(float(a.excelente.anel_max) * 1.05) == "excelente", "luvas aumentam a faixa de Excelente")
	Captura.bonus_excelente = 0.0
	# móveis
	_checar(not Oficina.movel_liberado(j, 2400), "móvel caro fechado sem o nó")
	_checar(Casa.comprar(j, "cama_dossel").begins_with("Desbloqueie"), "a loja de móveis respeita o mural")
	for id in ["moveis_verdes", "moveis_azuis"]:
		Oficina.comprar(j, id)
	_checar(Casa.comprar(j, "cama_dossel") == "", "com os móveis raros compra a cama de dossel")
	# casa: o mesmo ampliar do construtor
	_checar(not Oficina.tem(j, "casa_2"), "casa nível 1")
	var aco := j.inventario.aco_negro
	_checar(Oficina.comprar(j, "casa_2") == "" and Casa.nivel(j) == 2 and j.inventario.aco_negro == aco - 6000, "Casinha pelo mural amplia a casa")
	_checar(Oficina.tem(j, "casa_2"), "nó da casa marcado")
	var cap := Casa.capacidade(j)
	Oficina.comprar(j, "casa_3")
	Oficina.comprar(j, "bau_extra_1")
	_checar(Casa.capacidade(j) >= cap + 20, "Baú Extra I dá +20 lugares")
	# save
	j.salvar()
	var k := Jogador.carregar()
	_checar(k.oficina.size() == j.oficina.size() and k.picareta_equipada == "picareta_azul", "save guarda o mural e a picareta")
	var velho := j.to_dict()
	velho.erase("oficina")
	velho.erase("picareta_equipada")
	var v := Jogador.from_dict(velho)
	_checar(v.oficina.has("picareta_comum") and v.picareta_equipada == "picareta_comum", "save antigo abre com o padrão")
	Oficina.migrar(v)
	_checar(Oficina.movel_liberado(v, 2400), "save antigo com cama de dossel libera a faixa dela")
	# tela
	var tela := TelaOficina.new()
	tela.jogador = j
	tela.theme = Tema.obter()
	root.add_child(tela)
	await process_frame
	await process_frame
	await _print("oficina_mural")
	tela.sel = "picareta_amarela"
	tela._montar()
	await _print("oficina_comprado")
	var j2 := Jogador.novo("Novo", "agua", rng)
	j2.nivel = 12
	j2.inventario.aco_negro = 9000
	j2.inventario.essencia_mistica = 200
	tela.jogador = j2
	tela.sel = "cabo_freixo"
	tela._montar()
	await _print("oficina_disponivel")
	tela.sel = "picareta_vermelha"
	tela._montar()
	await _print("oficina_bloqueado")
	# toques: ramo, cartão, comprar e o que ele abre
	_tocar(tela, "ramo", "casa")
	_checar(tela.ramo == "casa" and tela.sel == "" and _achar(tela, "no", "casa_2") != null, "o ramo mostra os cartões dele")
	_checar(_achar(tela, "no", "picareta_comum") == null, "e só os dele")
	for ra in Oficina.ramos():
		_tocar(tela, "ramo", String(ra.id))
		for nn in ra.nos:
			_checar(_achar(tela, "no", String(nn.id)) != null, "cartão de " + String(nn.nome))
		if ra.id == "captura":
			await _print("oficina_captura")
	_tocar(tela, "ramo", "picaretas")
	_tocar(tela, "no", "cabo_freixo")
	_checar(tela.sel == "cabo_freixo", "tocar no cartão abre a ficha")
	for bt in tela.find_children("*", "Button", true, false):
		if bt.text == "Comprar" and not bt.is_queued_for_deletion():
			bt.pressed.emit()
			break
	_checar(Oficina.tem(j2, "cabo_freixo") and j2.inventario.aco_negro == 6000, "o botão Comprar compra")
	tela.queue_free()
	print("OFICINA OK" if falhas == 0 else "OFICINA FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _achar(t: Control, chave: String, valor: String) -> Button:
	for b in t.find_children("*", "Button", true, false):
		if b.has_meta(chave) and String(b.get_meta(chave)) == valor and not b.is_queued_for_deletion():
			return b
	return null


func _tocar(t: Control, chave: String, valor: String) -> void:
	var b := _achar(t, chave, valor)
	_checar(b != null, "botão %s %s" % [chave, valor])
	if b != null:
		b.pressed.emit()


func _print(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
