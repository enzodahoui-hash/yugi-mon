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
	_checar(Oficina.ramos().size() == 6 and n == 42, "6 ramos e 42 nós")
	var breve: Array = []
	for r in Oficina.ramos():
		for no in r.nos:
			if no.get("em_breve", false):
				breve.append(String(no.id))
	breve.sort()
	_checar(breve == ["bussola_veios", "isca_aromatica", "lanterna_cristal", "lanterna_mineiro"], "Em breve só nos nós sem sistema: %s" % [breve])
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
	_checar(Oficina.motivo(j, "cabo_freixo").begins_with("Falta Essência"), "sem Essência não compra")
	j.inventario.essencia_mistica = 80
	_checar(Oficina.comprar(j, "cabo_freixo") == "" and j.inventario.aco_negro == 0 and j.inventario.essencia_mistica == 0, "compra e desconta certo")
	_checar(is_equal_approx(Oficina.duracao_batida(j), 6.9), "cabo tira 0,1 s")
	_checar(Oficina.motivo(j, "lanterna_mineiro") == "Em breve.", "nó sem sistema fica Em breve")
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
	# Lentes de Foto e Papéis e Pisos: um extra em cima do que já é aberto a todos
	_checar(Oficina.valor(j, "filtros_foto") == 0.0 and Oficina.valor(j, "desconto_decoracao") == 0.0, "sem os nós, nenhum extra")
	_checar(Oficina.comprar(j, "modo_foto") == "" and Oficina.valor(j, "filtros_foto") == 4.0, "Lentes de Foto: 4 filtros a mais")
	_checar(Oficina.comprar(j, "papeis_pisos") == "" and is_equal_approx(Oficina.valor(j, "desconto_decoracao"), 0.20), "Papéis e Pisos: 20% de desconto")
	# casa: o mesmo ampliar do construtor
	_checar(not Oficina.tem(j, "casa_2"), "casa nível 1")
	var aco := j.inventario.aco_negro
	_checar(Oficina.comprar(j, "casa_2") == "" and Casa.nivel(j) == 2 and j.inventario.aco_negro == aco - 6000, "Casinha pelo mural amplia a casa")
	_checar(Oficina.tem(j, "casa_2"), "nó da casa marcado")
	var cap := Casa.capacidade(j)
	Oficina.comprar(j, "casa_3")
	Oficina.comprar(j, "bau_extra_1")
	_checar(Casa.capacidade(j) >= cap + 100, "Baú Extra I dá +100 no armazém")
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
	tela.queue_free()
	print("OFICINA OK" if falhas == 0 else "OFICINA FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _print(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
