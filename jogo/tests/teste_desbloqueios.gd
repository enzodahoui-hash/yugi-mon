extends SceneTree
## Os desbloqueios que estavam "Em breve" no Mural da Oficina: lanternas, Bússola de Veios, Isca Aromática,
## Papéis e Pisos e os extras do Modo Foto. Também garante que nenhum "Em breve" chegue ao jogador.

var falhas := 0
var cena: Control


func _ok(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Dados.garantir()
	Jogador.caminho_save = "user://teste_desbloqueios.json"
	Oficina.sem_provas = true  # as provas têm teste próprio (teste_desafio)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	_regras(rng)
	_sem_em_breve()
	await _no_mundo(rng)
	print("DESBLOQUEIOS OK" if falhas == 0 else "DESBLOQUEIOS FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _rico(rng: RandomNumberGenerator, el: String) -> Jogador:
	var j := Jogador.novo("Teste", el, rng)
	j.nivel = 55
	j.inventario.aco_negro = 5000000
	j.inventario.essencia_mistica = 50000
	j.mundo["intro_feita"] = true
	return j


func _regras(rng: RandomNumberGenerator) -> void:
	var j := _rico(rng, "fogo")
	# luz e pedras
	_ok(Oficina.mult_luz(j) == 1.0 and not Oficina.ve_veios(j) and not Oficina.ve_pedras(j), "sem comprar nada, nada muda")
	Oficina.comprar(j, "lanterna_mineiro")
	_ok(is_equal_approx(Oficina.mult_luz(j), 1.25), "Lanterna de Mineiro: +25%")
	Oficina.comprar(j, "bussola_veios")
	_ok(Oficina.ve_veios(j) and not Oficina.ve_pedras(j), "Bússola mostra os veios")
	Oficina.comprar(j, "lanterna_cristal")
	_ok(is_equal_approx(Oficina.mult_luz(j), 1.5) and Oficina.ve_pedras(j), "Lanterna de Cristal substitui a luz e mostra as batidas")
	# isca
	var receita: Dictionary = Interiores.receitas().filter(func(r): return String(r.resultado) == "isca_aromatica")[0]
	j.inventario.adicionar("erva_cura", 10)
	j.inventario.adicionar("flor_visao", 10)
	_ok(not Escola.fazer(j, receita), "sem o desbloqueio a receita fica fechada")
	_ok(Oficina.comprar(j, "isca_aromatica") == "" and j.inventario.quantidade("isca_aromatica") == 2 and Oficina.recado != "", "vem com 2 iscas")
	_ok(Escola.fazer(j, receita) and j.inventario.quantidade("isca_aromatica") == 3, "a receita abre na Alquimia")
	_ok(is_equal_approx(Colecao.chance_encontro(j, 0.1), 0.1), "sem isca acesa, a chance é a normal")
	_ok(Colecao.usar_efeito(j, "isca_aromatica") == "" and is_equal_approx(Colecao.efeito_restante(j, "isca_aromatica"), 300.0), "5 minutos")
	_ok(is_equal_approx(Colecao.chance_encontro(j, 0.1), 0.2) and Colecao.chance_encontro(j, 0.4) <= 0.5, "dobro de encontros, com teto")
	var fogo := ""
	var outro := ""
	for id in Dados.especies:
		if "fogo" in Dados.especies[id].elementos:
			fogo = id
		else:
			outro = id
	_ok(Colecao.area_da_isca(j, [fogo, outro], "fogo") == [fogo], "só criaturas do reino")
	_ok(Colecao.area_da_isca(j, [outro], "fogo") == [outro] and Colecao.area_da_isca(j, [fogo, outro], "") == [fogo, outro], "área sem ninguém do reino, ou Ozne: fica como era")
	Colecao.usar_efeito(j, "isca_aromatica")
	Colecao.usar_efeito(j, "isca_aromatica")
	_ok(is_equal_approx(Colecao.efeito_restante(j, "isca_aromatica"), 900.0), "acumula até 15 minutos")
	var k := Jogador.from_dict(j.to_dict())
	_ok(is_equal_approx(Colecao.efeito_restante(k, "isca_aromatica"), 900.0) and Oficina.ve_pedras(k), "vai e volta no save")
	Colecao.avancar_efeitos(j, 901.0)
	_ok(not Colecao.efeito_ativo(j, "isca_aromatica"), "a isca acaba")
	# papéis e pisos
	var p := int(Decoracao.cfg().pisos.xadrez.preco)
	_ok(Oficina.preco_decoracao(j, p) == p, "preço cheio sem o desbloqueio")
	Oficina.comprar(j, "papeis_pisos")
	var antes := j.inventario.aco_negro
	_ok(Decoracao.aplicar(j, "casa_jogador_1", "pisos", "xadrez") == "" and antes - j.inventario.aco_negro == roundi(p * 0.75), "piso 25% mais barato")
	_ok(not Oficina.foto_extra(j) and Oficina.comprar(j, "modo_foto") == "" and Oficina.foto_extra(j), "Modo Foto soma filtros e molduras")


## Nenhum texto dos dados diz "em breve", toda loja das salas tem mercadoria e toda sala usa uma ação que existe.
func _sem_em_breve() -> void:
	for arq in DirAccess.get_files_at("res://data"):
		if arq.ends_with(".json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + arq))
			_varrer(d, arq)
	var codigo := FileAccess.get_file_as_string("res://scripts/ui/acoes_interior.gd") + FileAccess.get_file_as_string("res://scripts/ui/casa_ui.gd") + FileAccess.get_file_as_string("res://scripts/ui/moveis_ui.gd") \
		+ FileAccess.get_file_as_string("res://scripts/core/moveis_vivos.gd") + FileAccess.get_file_as_string("res://scripts/core/oficios.gd")
	var n := 0
	for arq in DirAccess.get_files_at("res://data/mapas"):
		if not arq.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas/" + arq))
		_varrer(d, arq)
		var acoes = d.get("acoes", {})
		for a in (acoes.values() if acoes is Dictionary else acoes):
			if not a is Dictionary or not a.has("tipo"):
				continue
			n += 1
			_ok(codigo.contains("\"%s\"" % a.tipo), "%s: ação %s existe" % [arq, a.tipo])
			if String(a.tipo) == "loja":
				var lj := Interiores.loja(String(a.get("loja", "")))
				_ok(not lj.is_empty() and (not (lj.get("itens", {}) as Dictionary).is_empty() or lj.has("vazia") or String(a.loja) == "loja_moveis"), "%s: loja %s" % [arq, a.get("loja", "")])
	_ok(n > 50, "olhou as ações das salas (%d)" % n)


func _varrer(d, onde: String) -> void:
	if d is Dictionary:
		for k in d:
			if not String(k).begins_with("_"):
				_varrer(d[k], onde)
	elif d is Array:
		for x in d:
			_varrer(x, onde)
	elif d is String:
		_ok(not d.to_lower().contains("em breve"), "%s: \"%s\"" % [onde, d.left(80)])


func _no_mundo(rng: RandomNumberGenerator) -> void:
	cena = load("res://scenes/mundo.tscn").instantiate()
	var j := _rico(rng, "fogo")
	cena.jogador = j
	cena.entrada_real = false
	cena._ate_conquistas = 99999
	cena._vaga_apresentada = true  # sem a escolha de aprendiz e a entrega do Rastreio por cima das telas
	j.mundo["rastreio_entregue"] = true
	root.add_child(cena)
	for i in 20:
		await process_frame
	for i in 40:
		if not cena.bloqueado:
			break
		cena._avancou.emit()
		for k in 6:
			await process_frame
	# mina: antes e depois
	var perto := _ao_lado_de_pedra("int_mina_ozne_2")
	cena._entrar_mapa("int_mina_ozne_2", perto)
	for i in 12:
		await process_frame
	_ok(not cena.painel_minimapa.visible, "sem a Bússola não há minimapa na mina")
	await _foto("desbloq_mina_antes")
	for id in ["lanterna_mineiro", "bussola_veios", "lanterna_cristal", "isca_aromatica", "modo_foto", "papeis_pisos"]:
		_ok(Oficina.comprar(j, id) == "", "compra " + id)
	var gasta: PedraMineracao = cena.pedras.values()[0]
	for k in cena.pedras:  # a pedra ao lado do mago fica esgotada para mostrar o relógio
		var pk: PackedStringArray = String(k).split(",")
		if (Vector2i(int(pk[0]), int(pk[1])) - perto).length() <= 1.5:
			gasta = cena.pedras[k]
	while not gasta.esgotada():
		gasta.bater(rng)
	cena._atualizar_hud()
	for i in 6:
		await process_frame
	_ok(cena.painel_minimapa.visible, "com a Bússola o minimapa aparece na mina")
	await _foto("desbloq_mina_depois")
	# reino: pedras no minimapa mesmo na névoa e a isca acesa
	cena._entrar_mapa("reino_fogo", _grama("reino_fogo"))
	for i in 12:
		await process_frame
	var bolsa: TelaMochila = _mochila()
	bolsa.escolher("isca_aromatica")
	bolsa.ir("efeito")
	for i in 4:
		await process_frame
	_ok(Colecao.efeito_ativo(j, "isca_aromatica"), "a isca acende pela mochila")
	await _foto("desbloq_isca_mochila")
	cena._fechar_modal(cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1))
	for i in 90:
		await process_frame
	await _foto("desbloq_reino")
	# loja de trajes: só o que tem desenho
	cena.abrir_trajes()
	await process_frame
	var txt := _textos(cena.camada_modal)
	_ok(not txt.contains("Em breve") and not txt.contains("Manto Estelar") and txt.contains("Dragão"), "a loja só mostra traje com desenho")
	await _foto("desbloq_trajes")
	cena._fechar_modal(cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1))
	for i in 3:
		await process_frame
	# Modo Foto com as molduras novas
	cena.abrir_foto()
	await process_frame
	var f: ModoFoto = cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1)
	for i in ModoFoto.FILTROS_LIVRES:
		f.trocar_filtro()
	for i in 4:
		_ok(f._modo == ModoFoto.FILTROS_LIVRES + i, "filtro extra %d" % i)
		if i < 3:
			f.trocar_moldura()
		for k in 3:
			await process_frame
		await _foto("desbloq_foto_%d" % (i + 1))
		f.trocar_filtro()
	_ok(f._modo == 0, "depois do último filtro volta ao primeiro")
	cena._fechar_modal(f)
	cena.queue_free()
	await process_frame


func _mochila() -> Control:
	cena.abrir_mochila()
	return cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1)


func _textos(n: Node) -> String:
	var r := ""
	if n is Label or n is Button:
		r += n.text + "|"
	for f in n.get_children():
		r += _textos(f)
	return r


func _ao_lado_de_pedra(id: String) -> Vector2i:
	var m := Mapa.carregar(id)
	for l in "9":
		for c in m.encontrar(l):
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if m.passavel(c + d):
					return c + d
	return Vector2i(5, 5)


func _grama(id: String) -> Vector2i:
	var m := Mapa.carregar(id)
	var l := m.encontrar("\"")
	return l[l.size() / 2]


func _foto(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
