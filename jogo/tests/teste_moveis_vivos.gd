extends SceneTree
## Móveis com função (Fase O, seção 4): regras de uso diário, lareira, banho, piano, mesa de duelo, criaturas à
## mostra, Relógio Arcano, Espelho e a compra dos conjuntos Rústico e Real. Com vídeo, salva a casa e as telas.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_moveis_vivos.json"
	Config.caminho = "user://teste_config_moveis_vivos.cfg"
	Dados.garantir()
	Festas.desligada = true
	Rotina.fuso_s = 0
	rng.seed = 77
	_catalogo()
	_diario()
	_descanso()
	_banho_e_ninar()
	_piano()
	_mostra()
	_mesa()
	_agenda()
	_aparencia()
	await _no_mundo()
	print("teste_moveis_vivos: %s" % ("tudo certo, OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _com_criaturas(ids: Array) -> Jogador:
	var j := Jogador.novo("Morador", "fogo", rng)
	j.nivel = 30
	for id in ids:
		j.estabulo.append(Mistico.criar(id, 24, rng))
	return j


func _de(elemento: String, n: int) -> Array:
	var r: Array = Dados.especies.keys().filter(func(id): return elemento in Dados.especies[id].elementos and not Dados.especies[id].has("festa"))
	r.sort()
	return r.slice(0, n)


## Todo móvel novo tem arte, preço e uma ação que a tela sabe fazer.
func _catalogo() -> void:
	var com_acao := {"lareira": 3, "banho": 1, "caixa_musica": 1, "piano": 1, "aquario": 1, "poleiro": 1, "parede_trofeus": 1,
		"estante_espiritos": 1, "telescopio": 2, "tapete_voador": 1, "espelho": 1, "duelo_mesa": 1, "agenda": 1}
	var conta := {}
	var conj := {"rustico": 0, "real": 0}
	for id in Casa.catalogo().moveis:
		var d := Casa.movel(id)
		_ok(ResourceLoader.exists("res://arte/mapa/%s.png" % d.sprite), "arte do móvel " + id)
		var a := String(d.get("acao", ""))
		conta[a] = int(conta.get(a, 0)) + 1
		if conj.has(String(d.get("conjunto", ""))):
			conj[String(d.conjunto)] += 1
	for a in com_acao:
		_ok(int(conta.get(a, 0)) == com_acao[a], "móveis com a ação %s: %d" % [a, int(conta.get(a, 0))])
		_ok(Casa.DICAS.has(a), "dica da ação " + a)
	_ok(conj.rustico == 9 and conj.real == 9, "conjuntos Rústico e Real completos: %s" % conj)
	for m in MoveisVivos.MUSICAS:
		_ok(m[0] == "" or ResourceLoader.exists("res://audio/musica/%s.ogg" % m[0]), "música " + String(m[0]))
	_ok(ResourceLoader.exists("res://audio/musica/casa_ninar.ogg"), "canção de ninar")


func _diario() -> void:
	var j := _com_criaturas([])
	var t := 86400 * 100 + 5000
	_ok(MoveisVivos.usar(j, "x", t) and not MoveisVivos.usar(j, "x", t + 3600), "uma vez por dia")
	_ok(not MoveisVivos.usar(j, "x", t - 86400 * 3), "voltar o relógio não libera")
	_ok(MoveisVivos.usar(j, "x", t + 86400), "libera no dia seguinte")
	var v := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(not MoveisVivos.disponivel(v, "x", t + 86400), "o uso do dia fica no save")


func _descanso() -> void:
	var j := _com_criaturas([])
	var t := Rotina.agora()
	_ok(is_equal_approx(MoveisVivos.mult_xp(j, t), 1.0), "sem lareira, XP normal")
	MoveisVivos.descansar(j, t)
	_ok(is_equal_approx(MoveisVivos.mult_xp(j, t + 3599), 1.05), "descanso dá +5%")
	_ok(is_equal_approx(MoveisVivos.mult_xp(j, t + 3601), 1.0), "acaba em 1 hora")
	_ok(MoveisVivos.descanso_s(j, t - 90000) == 0, "relógio atrasado não estica")


func _banho_e_ninar() -> void:
	var j := _com_criaturas(["marolim"] if Dados.especies.has("marolim") else _de("agua", 1))
	var mi: Mistico = j.time()[0]
	var antes := Companheiro.pontos(j, mi.uid)
	mi.hp = 1
	_ok(MoveisVivos.banho(j) == j.time().size() and mi.hp == mi.hp_max, "o banho cura e dá amizade ao time")
	_ok(Companheiro.pontos(j, mi.uid) == antes + MoveisVivos.AMIZADE_BANHO, "amizade do banho")
	_ok(MoveisVivos.banho(j) == 0, "amizade do banho só uma vez por dia")
	Lar.escolher_pet(j, j.estabulo.back())
	var pet := Lar.pet(j)
	_ok(pet != null, "tem pet")
	if pet:
		var a2 := Companheiro.pontos(j, pet.uid)
		_ok(pet.nome_exibido() in MoveisVivos.ninar(j) and Companheiro.pontos(j, pet.uid) == a2 + MoveisVivos.AMIZADE_NINAR, "a canção dá amizade ao pet")
		_ok(MoveisVivos.ninar(j).is_empty(), "a canção só vale uma vez por dia")


func _piano() -> void:
	var j := _com_criaturas([])
	_ok(MoveisVivos.musica(j) == "", "sem escolha, a música de sempre")
	MoveisVivos.escolher_musica(j, "casa_valsa")
	_ok(MoveisVivos.musica(Jogador.from_dict(j.to_dict())) == "casa_valsa", "a música escolhida fica no save")
	Casa.estado(j)["musica"] = "nao_existe"
	_ok(MoveisVivos.musica(j) == "", "música desconhecida volta à de sempre")


func _mostra() -> void:
	var ids := _de("agua", 5)
	var j := _com_criaturas(ids + [ids[0]])
	var l := MoveisVivos.criaturas(j, "agua", 3)
	_ok(l.size() == 3 and l[0].pm() >= l[1].pm(), "as 3 mais fortes de Água")
	var especies := {}
	for x in MoveisVivos.criaturas(j, "agua", 20):
		especies[x.especie_id] = int(especies.get(x.especie_id, 0)) + 1
	_ok(especies.values().max() == 1, "sem espécie repetida")
	var fraca: Mistico = MoveisVivos.criaturas(j, "agua", 20).back()
	fraca.favorito = true
	_ok(MoveisVivos.criaturas(j, "agua", 1)[0].uid == fraca.uid, "a favorita vem primeiro")


func _mesa() -> void:
	var t := 86400 * 20000
	var times := {}
	for d in 20:
		var a := MoveisVivos.time_da_mesa(30, t + d * 86400)
		_ok(a.size() == 3 and a == MoveisVivos.time_da_mesa(30, t + d * 86400 + 3000), "o mesmo time o dia todo")
		times[str(a)] = true
		for id in a:
			_ok(Dados.especies.has(id), "espécie da mesa existe")
	_ok(times.size() >= 15, "o time muda de um dia para o outro: %d em 20" % times.size())
	_ok(MoveisVivos.forma_no_nivel("brasalim", 1) == "brasalim" and MoveisVivos.forma_no_nivel("brasalim", 60) != "brasalim", "forma certa para o nível")
	var j := _com_criaturas([])
	var aco: int = j.inventario.quantidade("aco_negro")
	var itens := MoveisVivos.premio_mesa(j)
	_ok(itens.size() == 3 and j.inventario.quantidade("aco_negro") == aco + MoveisVivos.DUELO_ACO, "prêmio da mesa")
	_ok(MoveisVivos.premio_mesa(j).is_empty(), "prêmio da mesa só uma vez por dia")


func _agenda() -> void:
	var j := _com_criaturas([])
	var l := MoveisVivos.agenda(j)
	_ok(l.size() >= 3, "agenda com o básico: %d" % l.size())
	for e in l:
		_ok(ResourceLoader.exists("res://arte/itens/%s.png" % e.icone), "ícone da agenda: " + String(e.icone))
	_ok(not l.any(func(e): return e.titulo == "Mesa de Duelo"), "sem a mesa em casa, ela não aparece")


func _aparencia() -> void:
	var j := _com_criaturas([])
	j.mudar_aparencia("menina", 3)
	_ok(j.genero == "menina" and j.tom_pele == 3, "o espelho troca corpo e pele")
	j.mudar_aparencia("xx", 1)
	_ok(j.genero == "menina", "corpo desconhecido não quebra")


# ---------------------------------------------------------------- na casa de verdade

func _no_mundo() -> void:
	var j := _com_criaturas(_de("agua", 5) + _de("vento", 3) + ["brasarion"])
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.espiritos = {}
	for id in Espiritos.lista().slice(0, 4).map(func(e): return e.id):
		j.espiritos[id] = {"estrelas": 1}
	Casa.estado(j)["nivel"] = 4
	for id in Casa.catalogo().moveis:
		Casa.estado(j).inventario_moveis[id] = 1
	Casa.montar(j, "casa_jogador_4")
	Casa.estado(j).moveis = Casa.estado(j).moveis.filter(func(mv): return Casa.movel(String(mv.id)).has("bau") or String(Casa.movel(String(mv.id)).get("acao", "")) in ["cama", "porta"])
	var postos := {}
	for id in ["aquario_vivo", "poleiro_vivo", "lareira_pedra", "piano_encantado", "caixa_musica", "banheira", "parede_trofeus", "estante_espiritos",
			"mesa_duelo", "mesa_alquimia", "espelho_magico", "relogio_arcano", "luneta", "tapete_voador"]:
		postos[id] = Casa.colocar_sozinho(j, id)
		_ok(postos[id], "coube na casa: " + id)
	for x in Conquistas.lista().slice(0, 14):
		j.conquistas[String(x.id)] = 1
	Lar.escolher_pet(j, j.estabulo.back())
	BausEspirito.verificar(j)
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await process_frame
	mundo._teleporte("casa_jogador_4", Vector2i(-1, -1), "Casa")
	while not Casa.eh_casa(mundo.mapa.id):
		await process_frame
	await create_timer(1.8).timeout
	_ok(Casa.eh_casa(mundo.mapa.id), "está em casa: " + mundo.mapa.id)
	var video := DisplayServer.get_name() != "headless"
	var ui: MoveisUI = mundo.casa_ui.moveis
	Eventos.desligado = false  # o telescópio abre a Semana dos Reinos
	# cada ação responde (nada de botão falso) e fecha limpo
	for par in [["aquario", "moveis_aquario"], ["agenda", "moveis_agenda"], ["espelho", "moveis_espelho"], ["parede_trofeus", ""],
			["estante_espiritos", ""], ["telescopio", ""], ["tapete_voador", "moveis_tapete"], ["guarda_roupa", ""]]:
		_ok(ui.acao(par[0], {"nome": "Relógio Arcano"}), "ação conhecida: " + par[0])
		for i in 30:
			await process_frame
		_ok(mundo.camada_modal.get_child_count() > 0, "abriu a tela de " + par[0])
		if par[0] == "aquario":
			var tela: TelaAquario = mundo.camada_modal.get_child(mundo.camada_modal.get_child_count() - 1)
			_ok(tela._peixes.size() == 5, "5 criaturas nadando: %d" % tela._peixes.size())
			tela.chamar(4)
			for i in 20:
				await process_frame
		if video and par[1] != "":
			await _foto(par[1])
		for x in mundo.camada_modal.get_children():
			mundo._fechar_modal(x)
		await process_frame
		_ok(not mundo.bloqueado, "fechou a tela de " + par[0])
	ui.acao("lareira", {})
	_ok(MoveisVivos.descanso_s(j) > 3500, "a lareira deu o descanso")
	ui.acao("banho", {})
	ui.acao("caixa_musica", {})
	for i in 60:
		await process_frame
	if video:
		await _foto("moveis_lareira")
		# a parede inteira de móveis, sem o painel da casa na frente
		mundo.casa_ui.painel.visible = false
		await _foto("moveis_casa")
		mundo.casa_ui.painel.visible = true
		await _conjuntos(mundo, j)
	# o piano troca a música da casa e só da casa
	MoveisVivos.escolher_musica(j, "casa_ragtime")
	_ok(mundo.musica_daqui() == "casa_ragtime", "o piano manda na música da casa")
	ui.acao("piano", {})
	for i in 10:
		await process_frame
	if video:
		await _foto("moveis_piano")
	for b in mundo.camada_modal.find_children("*", "Button", true, false):
		if b.text.contains("Valsa"):
			b.pressed.emit()
			break
	for i in 5:
		await process_frame
	_ok(MoveisVivos.musica(j) == "casa_valsa", "escolheu a valsa pelo menu do piano")
	mundo._teleporte("reino_inicial", Vector2i(-1, -1), "Ozne")
	while Casa.eh_casa(mundo.mapa.id):
		await process_frame
	await create_timer(1.5).timeout
	_ok(mundo.musica_daqui() != "casa_valsa", "fora de casa, a música do lugar")
	if video:
		var tela := Control.new()
		tela.size = Vector2(1280, 720)
		var ceu := TextureRect.new()
		ceu.texture = load("res://arte/reinos/%s.png" % "agua") if ResourceLoader.exists("res://arte/reinos/agua.png") else null
		ceu.size = tela.size
		tela.add_child(ceu)
		mundo.camada_modal.add_child(tela)
		mundo._voo_do_tapete(tela)
		await create_timer(1.6).timeout
		await _foto("moveis_voo")
	mundo.queue_free()
	await process_frame


## Troca a decoração pelos conjuntos Rústico e Real e fotografa os dois.
func _conjuntos(mundo, j: Jogador) -> void:
	var guarda: Array = Casa.estado(j).moveis.duplicate(true)
	for conj in ["rustico", "real"]:
		Casa.estado(j).moveis = guarda.filter(func(mv): return Casa.movel(String(mv.id)).has("bau"))
		for id in Casa.catalogo().moveis:
			if String(Casa.movel(id).get("conjunto", "")) == conj:
				Casa.estado(j).inventario_moveis[id] = 1
				_ok(Casa.colocar_sozinho(j, id), "coube: " + id)
		mundo.casa_ui.reaplicar()
		mundo.casa_ui.painel.visible = false
		for i in 6:
			await process_frame
		await _foto("moveis_" + conj)
	Casa.estado(j).moveis = guarda
	mundo.casa_ui.reaplicar()
	mundo.casa_ui.painel.visible = true


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
