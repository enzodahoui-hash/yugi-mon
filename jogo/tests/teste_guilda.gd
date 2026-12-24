extends SceneTree
## Salão da Guilda: contratos dos Procurados, serviços, postos, balcão, a caça no mapa e os prints da tela.

var falhas := 0
var mundo: Control


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.35).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _jogador(nivel := 24) -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = nivel
	var ids: Array = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].raridade) in ["incomum", "rara"] and not Dados.especies[id].has("festa"))
	for i in 10:
		var m := Mistico.criar(String(ids[i * 7 % ids.size()]), 14 + i * 2, rng)
		j.estabulo.append(m)
	return j


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_guilda.json"
	Config.caminho = "user://teste_guilda.cfg"
	Rotina.fuso_s = 0
	Eventos.t_teste = 1800000000
	Dados.garantir()
	_regras_contrato()
	_regras_servico()
	_regras_posto()
	await _no_mundo()
	Eventos.t_teste = -1
	if FileAccess.file_exists(Jogador.caminho_save):
		DirAccess.remove_absolute(Jogador.caminho_save)
	print("teste_guilda OK" if falhas == 0 else "teste_guilda: %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _regras_contrato() -> void:
	# em qualquer nível e dia, os três contratos são possíveis de cumprir
	for nv in [10, 18, 30, 50]:
		var j := _jogador(nv)
		for d in 12:
			var l := Guilda.contratos(j, 1800000000 + d * 86400)
			_ok(l.size() == 3, "três por dia")
			for c in l:
				var z := Guilda.zonas_de_caca(String(c.mapa)).filter(func(x): return String(x.nome) == String(c.zona))
				_ok(z.size() == 1 and String(c.mapa) in Guilda.reinos_abertos(j), "nível %d: zona com grama num reino aberto (%s)" % [nv, c.zona])
				_ok(not String(Dados.especies[c.especie].raridade) in ["lendaria", "suprema"] and c.pistas == 0, "nada de lendária")
			_ok(l[0].especie != l[1].especie and l[1].especie != l[2].especie and l[0].alcunha != l[1].alcunha, "criaturas e alcunhas diferentes")
	var j := _jogador()
	var l := Guilda.contratos(j)
	_ok(Guilda.contratos(j) == l and Guilda.ativo(j).is_empty(), "o dia todo com os mesmos contratos")
	_ok(Guilda.aceitar(j, 2).contains("Batedor"), "Mortal só no posto de Batedor")
	_ok(Guilda.aceitar(j, 0) == "" and Guilda.ativo(j) == l[0], "aceitou")
	_ok(Guilda.pisou_grama(j, "reino_inicial", "Outro lugar").is_empty(), "fora da zona não conta")
	var pistas := 0
	var achou := {}
	var passos := 0
	while achou.is_empty() and passos < 100:
		passos += 1
		var r := Guilda.pisou_grama(j, l[0].mapa, l[0].zona)
		pistas += 1 if r.has("pista") else 0
		achou = r.get("achou", {})
	_ok(pistas == 3 and passos == 32, "3 pistas e ele aparece (%d passos)" % passos)
	_ok(Guilda.aceitar(j, 1) == "" and l[0].estado == "aberto" and l[0].pistas == 3, "trocar de contrato guarda as pistas")
	Guilda.aceitar(j, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for c in l:
		var m := Guilda.criar_procurado(c, 20, 3, rng)
		var inf: Dictionary = Guilda.cfg().contratos[c.dif]
		_ok(m.apelido == c.alcunha and mini(m.iv.hp, mini(m.iv.atk, m.iv.def)) >= int(inf.iv_min) and m.nivel == 20 + int(inf.nivel), "Procurado %s" % c.dif)
		var hp := m.hp_max
		m.recalcular(false)
		_ok(hp > m.hp_max, "a força a mais some na captura")
	var perdeu := Guilda.fim_da_caca(j, false, false)
	_ok(not perdeu.cumprido and l[0].pistas == 2 and Guilda.brasoes(j) == 0, "perdeu: falta uma pista")
	var prata := j.inventario.quantidade("selo_prata")
	var v := Guilda.fim_da_caca(j, true, true)
	_ok(v.cumprido and Guilda.brasoes(j) == 5 and j.inventario.quantidade("selo_prata") == prata + 2 and int(j.diario.contratos_guilda) == 1, "cumpriu e recebeu")
	_ok(Guilda.aceitar(j, 0) != "" and Guilda.fim_da_caca(j, true, true).cumprido == false, "não paga duas vezes")
	# vira o dia: o contrato em andamento continua, os outros mudam
	Guilda.aceitar(j, 1)
	l[1].pistas = 2
	var alc := String(l[1].alcunha)
	var l2 := Guilda.contratos(j, Eventos.t_teste + 86400)
	_ok(l2[1].alcunha == alc and l2[1].pistas == 2 and l2[0].estado == "aberto", "o contrato aceito passa de um dia para o outro")
	# os três do dia
	Guilda.ganhar_brasoes(j, 100)
	var antes := Guilda.brasoes(j)
	for i in 3:
		_ok(Guilda.aceitar(j, i) == "", "aceita %d" % i)
		var f := Guilda.fim_da_caca(j, true, false)
		_ok(f.os_tres == (i == 2), "bônus só no terceiro")
	_ok(Guilda.brasoes(j) == antes + 5 + 9 + 15 + 5 and Guilda.estado(j).mural.size() == 4, "Brasões dos três e o mural")


func _regras_servico() -> void:
	var j := _jogador()
	var l := Guilda.oferta(j)
	_ok(l.size() == 6, "seis serviços por dia")
	var ids := {}
	for s in l:
		ids[s.id] = true
	_ok(ids.size() == 6, "sem repetir")
	var livres := Guilda.candidatas(j, l[0])
	_ok(livres.size() > 5 and livres.all(func(x): return not x[0].uid in j.time_ids), "o time não vai")
	_ok(livres[0][1] >= livres[-1][1], "quem rende mais vem primeiro")
	var m: Mistico = livres[0][0]
	_ok(Guilda.enviar(j, 0, m) == "" and Guilda.em_servico(j, m.uid), "saiu para o serviço")
	_ok(Guilda.enviar(j, 0, livres[1][0]) != "", "o mesmo serviço não sai duas vezes")
	_ok(Guilda.enviar(j, 1, m) != "", "a mesma criatura também não")
	_ok(Guilda.enviar(j, 1, livres[1][0]) == "" and Guilda.enviar(j, 2, livres[2][0]).contains("2 serviços"), "duas vagas no começo")
	# ocupada em todo lugar
	_ok(j.alternar_time(m.uid).contains("Guilda") and j.onde_esta(m.uid) == "Em serviço da Guilda", "não entra no time")
	j.time_automatico()
	_ok(not m.uid in j.time_ids, "nem no automático")
	_ok(Lar.escolher_pet(j, m) != "" and Creche.motivo(j, m) != "", "nem pet, nem Creche")
	_ok(Colecao.iniciar_expedicao(j, m.uid, "fogo", 0) != "", "nem expedição")
	# passa pelo save
	var j2 := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Guilda.em_servico(j2, m.uid) and Guilda.contratos(j2).size() == 3, "o save guarda")
	_ok(Guilda.conferir_servicos(j2, Eventos.t_teste + 3000).is_empty(), "antes da hora não volta")
	var aco := j2.inventario.aco_negro
	var r := Guilda.conferir_servicos(j2, Eventos.t_teste + 3 * 3600 + 5)
	_ok(r.size() == 2 and j2.inventario.aco_negro > aco and Guilda.brasoes(j2) == 2 and not Guilda.em_servico(j2, m.uid), "voltaram com o pagamento")
	Guilda.chamar_de_volta(j, m.uid)
	_ok(not Guilda.em_servico(j, m.uid) and not Guilda.oferta(j)[0].feito and Guilda.brasoes(j) == 0, "chamar antes da hora: sem pagamento, serviço reaberto")
	# tipo certo e PM pedido rendem mais
	_ok(Guilda.pagamento(j, l[4], 2.0).aco == 2 * Guilda.pagamento(j, l[4], 1.0).aco, "rendimento dobra o Aço")
	# save antigo, sem a Guilda
	var velho := j.to_dict()
	velho.mundo.erase("guilda")
	var j3 := Jogador.from_dict(JSON.parse_string(JSON.stringify(velho)))
	_ok(Guilda.ativo(j3).is_empty() and Guilda.conferir_servicos(j3).is_empty() and Guilda.contratos(j3).size() == 3, "save antigo abre")


func _regras_posto() -> void:
	var j := _jogador()
	_ok(Guilda.posto(j) == 0 and Guilda.vagas(j) == 2, "começa Aspirante")
	Guilda.ganhar_brasoes(j, 125)
	var p := Guilda.conferir_posto(j)
	_ok(p.size() == 2 and p[1].nome == "Caçador" and Guilda.vagas(j) == 3 and Guilda.conferir_posto(j).is_empty(), "sobe de posto e recebe uma vez")
	for o in Guilda.cfg().loja:
		if o.has("movel"):
			_ok(not Casa.movel(String(o.movel)).is_empty() and Casa.comprar(j, String(o.movel)).contains("Brasões"), "móvel só da Guilda")
	var q: Dictionary = Guilda.cfg().loja.filter(func(o): return o.has("movel"))[0]
	_ok(Guilda.trocar(j, q) == "" and Casa.guardados(j, String(q.movel)) == 1 and Guilda.brasoes(j) == 125 - int(q.preco), "troca o móvel")
	_ok(Guilda.posto(j) == 2, "gastar não rebaixa")
	Guilda.estado(j).brasoes = 1
	_ok(Guilda.trocar(j, Guilda.cfg().loja[0]) != "", "sem Brasões não troca")
	# todos os postos pagam itens que existem
	Guilda.ganhar_brasoes(j, 5000)
	_ok(Guilda.conferir_posto(j).size() == 3 and Guilda.vagas(j) == 4, "chega a Lenda da Guilda")


## Espera os símbolos de recompensa sumirem, para o print sair limpo.
func _sem_simbolos() -> void:
	while mundo._fila_recompensa + 1.2 > Time.get_ticks_msec() / 1000.0:
		await create_timer(0.2).timeout


func _tela() -> TelaGuilda:
	for x in mundo.camada_modal.get_children():
		if x is TelaGuilda and not x.is_queued_for_deletion():
			return x
	return null


func _no_mundo() -> void:
	var j := _jogador()
	j.mundo["batalha_guiada_feita"] = true
	j.diario.batalhas = 3
	j.mundo["mapa"] = "int_guilda_ozne"
	j.mundo["pos"] = [20, 12]
	j.salvar()
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = Jogador.carregar()
	root.add_child(mundo)
	await create_timer(0.6).timeout
	for x in mundo.camada_modal.get_children():
		mundo._fechar_modal(x)
	j = mundo.jogador
	mundo._ate_conquistas = 99999
	mundo._entrar_mapa("int_guilda_ozne", Vector2i(20, 12))
	await create_timer(1.2).timeout
	await _sem_simbolos()
	await _foto("guilda_salao")
	_ok(String(mundo._texto_dica(Vector2i(20, 9))).contains("Jaciara"), "dica da Capitã")
	_ok(String(mundo._texto_dica(Vector2i(9, 5))).contains("Procurados"), "o cartaz da parede também abre o mural")
	Guilda.estado(j).aberta = true
	await mundo.guilda_ui.visitar("contratos")
	await process_frame
	var t := _tela()
	_ok(t != null, "a tela abre")
	t.botoes["aceitar_0"].pressed.emit()
	await _foto("guilda_procurados")
	_ok(t.botoes.has("ir") and not Guilda.ativo(j).is_empty(), "aceitou pela tela")
	t.botoes["aba_servicos"].pressed.emit()
	await process_frame
	await process_frame
	t.botoes["servico_4"].pressed.emit()
	await _foto("guilda_servicos_escolha")
	t.botoes["enviar_0"].pressed.emit()
	await _foto("guilda_servicos")
	_ok(Guilda.estado(j).servicos.size() == 1, "enviou pela tela")
	Guilda.ganhar_brasoes(j, 160)
	var esp: Array = Dados.especies.keys()
	for i in 9:
		Guilda.estado(j).mural.append({"especie": esp[i * 11], "alcunha": Guilda.cfg().alcunhas[i * 3][0], "dif": Guilda.DIFICULDADES[i % 3], "capturado": i % 2 == 0, "t": 0})
	t.botoes["aba_posto"].pressed.emit()
	await _foto("guilda_posto")
	t.botoes["aba_balcao"].pressed.emit()
	await _foto("guilda_balcao")
	t.botoes["trocar_7"].pressed.emit()
	await process_frame
	_ok(Casa.guardados(j, "guilda_estandarte") == 1, "trocou pelo Balcão")
	mundo._fechar_modal(t)
	# do salão, "Ir até lá" anda até a porta
	mundo.guilda_ui.ir_ate_a_caca()
	_ok(not mundo.caminho.is_empty(), "sai andando")
	_ok(mundo.guilda_ui.seguindo, "guarda o destino da caça")
	mundo.caminho.clear()
	mundo._entrar_mapa("reino_inicial", Vector2i(50, 50))
	await create_timer(2.5).timeout
	_ok(mundo.pos != Vector2i(50, 50) or not mundo.caminho.is_empty() or mundo.guilda_ui.destino() == "reino_inicial", "na rua, segue sozinho até o Portão")
	mundo.caminho.clear()
	mundo.guilda_ui.seguindo = false
	# na zona do contrato: seta, pistas e o Procurado
	var c := Guilda.ativo(j)
	c.mapa = "reino_inicial"
	c.zona = "Campo das Flores"
	mundo._entrar_mapa("reino_inicial", Vector2i(50, 50))
	await create_timer(1.5).timeout
	_ok(String(mundo.guilda_ui.alvo_da_seta().get("zona", "")) == "Campo das Flores" and mundo.guilda_ui.aviso() != null, "seta e aviso")
	await _sem_simbolos()
	await _foto("guilda_seta")
	var grama: Vector2i = mundo.mapa.encontrar("\"").filter(func(x): return String(mundo.mapa.zona_em(x).get("nome", "")) == "Campo das Flores")[0]
	mundo.pos = grama
	mundo.pos_vis = Vector2(grama)
	for i in 7:
		mundo.guilda_ui.pisou_grama()
	_ok(int(c.pistas) == 0 and not mundo.guilda_ui.pisou_grama() and int(c.pistas) == 1, "a 8ª casa dá a pista")
	await create_timer(0.5).timeout
	await _foto("guilda_pista")
	mundo.bloqueado = false
	mundo._encontro(String(c.especie), c)
	await create_timer(2.5).timeout
	var bat: Control = null
	for x in mundo.camada_modal.get_children():
		if "inimigo_inicial" in x:
			bat = x
	_ok(bat != null and bat.batalha.inimigo.apelido == String(c.alcunha), "a batalha é com o Procurado")
	await _foto("guilda_batalha")
	if bat:
		bat.batalha.estado = Batalha.Estado.CAPTURADO
		bat.terminou.emit(bat.batalha)
		await create_timer(0.8).timeout
	_ok(String(c.estado) == "feito" and mundo.ultima_recompensa != "", "contrato cumprido no mundo")
	await _foto("guilda_cumprido")
	# a criatura volta sozinha
	Eventos.t_teste += 9 * 3600
	mundo.bloqueado = false
	mundo.guilda_ui.processar(10.0)
	_ok(Guilda.estado(j).servicos.is_empty() and mundo.ultima_recompensa.contains("voltou"), "voltou do serviço")
	mundo.queue_free()
	await process_frame
