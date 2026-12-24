extends SceneTree
## Semana dos Reinos: tipo do dia e evento do fim de semana em datas fixas, o que cada evento muda (cintilantes, Aço,
## fendas, Caçada, totens, Torneio), a carta e as medalhas sem pagar duas vezes quando o relógio volta, save antigo,
## o Pregoeiro nas 8 praças e as telas (com prints).

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _t(ano: int, mes: int, dia: int, hora := 12) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": ano, "month": mes, "day": dia, "hour": hora, "minute": 0, "second": 0}))


## Um instante do primeiro fim de semana (a partir de 25/12/2026) em que o evento `id` vale.
func _quando(id: String) -> int:
	for i in 6:
		var t := _t(2026, 12, 26) + i * 7 * 86400
		if Eventos.evento_da_semana(t) == id:
			return t
	return -1


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_semana.json"
	Config.caminho = "user://teste_semana.cfg"
	Rotina.fuso_s = 0
	Festas.desligada = true
	_ok(Eventos.desligado and Eventos.chave() == "", "nos testes o calendário começa desligado")
	Eventos.desligado = false
	Dados.garantir()
	_calendario()
	_efeitos()
	_encontros()
	_hora_especie()
	_torneio()
	_praca()
	await _telas()
	Eventos.t_teste = -1
	Eventos.desligado = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_semana: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


## V1: quarta das 18h às 21h, 2º sábado e o convite.
func _hora_especie() -> void:
	var antes := Eventos.t_teste
	var qua := _t(2026, 12, 23, 18)
	_ok(HoraEspecie.agora(qua - 60).is_empty() and not HoraEspecie.agora(qua).is_empty(), "começa na quarta às 18h")
	_ok(not HoraEspecie.agora(qua + 3 * 3600 - 1).is_empty() and HoraEspecie.agora(qua + 3 * 3600).is_empty(), "acaba às 21h")
	var sab := HoraEspecie.agora(_t(2027, 1, 9, 10))
	_ok(not sab.is_empty() and String(Dados.especies[sab.especie].raridade) == "rara", "2º sábado (9/1/2027): uma rara")
	_ok(HoraEspecie.agora(_t(2027, 1, 2, 10)).is_empty() and HoraEspecie.agora(_t(2027, 1, 16, 10)).is_empty(), "nos outros sábados não")
	var pr := HoraEspecie.proxima(_t(2026, 12, 24, 12))
	_ok(int(pr.ini) == _t(2026, 12, 30, 18) and not pr.sabado, "a próxima é a quarta seguinte")
	_ok(HoraEspecie.proxima(_t(2027, 1, 7, 12)).sabado, "e, na semana dele, o sábado")
	var vistas := {}
	for i in 20:
		var id := HoraEspecie.da_semana(qua + i * 7 * 86400)
		_ok(ResourceLoader.exists("res://arte/criaturas/%s.png" % id) and Dados.especies[id].get("na_natureza", true) != false, "%s tem arte e mora na natureza" % id)
		vistas[id] = true
	_ok(vistas.size() == 20, "20 semanas sem repetir")
	# o convite: um por semana, 1 hora
	var j := _novo()
	var t := _t(2026, 12, 24, 12)
	_ok(HoraEspecie.tem_convite(j, t) and HoraEspecie.usar_convite(j, t) == "", "usa o convite na quinta")
	_ok(HoraEspecie.usar_convite(j, t + 2 * 3600) != "" and HoraEspecie.tem_convite(j, t + 7 * 86400), "um por semana")
	Eventos.t_teste = t + 60
	var a := HoraEspecie.agora()
	_ok(a.get("convite", false) and HoraEspecie.agora(t + 3600).is_empty(), "vale 1 hora")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var n := 0
	for i in 1000:
		n += 1 if Eventos.sortear_encontro(["tatuzim"], 25, 0, rng, false, "agua") == a.especie else 0
	_ok(n > 540 and n < 660, "domina 60%% da grama: %d de 1000" % n)
	var m := Mistico.criar(String(a.especie), 10, rng)
	var ch := Progressao.chave_fragmento(m.especie_id)
	var f0 := j.inventario.quantidade(ch)
	j.adicionar_mistico(m)
	_ok(j.inventario.quantidade(ch) - f0 == 6 and HoraEspecie.mult_cintilante(m.especie_id) == 3.0 and HoraEspecie.mult_cintilante("tatuzim") in [1.0, 3.0], "fragmentos em dobro e mais cintilantes")
	HoraEspecie.carregar(_novo())
	_ok(HoraEspecie.agora().is_empty(), "outro save não herda o convite")
	Eventos.t_teste = antes


func _novo(nivel := 30) -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = nivel
	return j


func _calendario() -> void:
	# 22/12/2026 é terça-feira
	_ok(Eventos.dia_da_semana(_t(2026, 12, 22)) == 1 and Eventos.dia_da_semana(_t(2026, 12, 27, 23)) == 6 and Eventos.dia_da_semana(_t(2026, 12, 28, 0)) == 0, "dia da semana")
	var tipos: Array = []
	for d in 4:
		var tp := Eventos.tipo_do_dia(_t(2026, 12, 21 + d))
		_ok(tp != "" and not tp in tipos and Eventos.ativo(_t(2026, 12, 21 + d)) == "", "segunda a quinta: um tipo por dia, sem repetir")
		tipos.append(tp)
	_ok(not Eventos.tipo_da_cacada(_t(2026, 12, 22)) in tipos, "a Caçada usa outro tipo")
	_ok(Eventos.tipo_do_dia(_t(2026, 12, 25, 10)) == "" and Eventos.ativo(_t(2026, 12, 25, 17)) == "", "sexta antes das 18h: nada")
	_ok(Eventos.ativo(_t(2026, 12, 25, 18)) == "cintilantes" and Eventos.ativo(_t(2026, 12, 27, 23)) == "cintilantes" and Eventos.ativo(_t(2026, 12, 28, 0)) == "", "sexta 18h a domingo 23h59")
	var vistos := {}
	for i in 6:
		vistos[Eventos.evento_da_semana(_t(2026, 12, 22), i)] = true
	_ok(vistos.size() == 6, "os 6 eventos em rodízio")
	_ok(Eventos.fim_evento(_t(2026, 12, 26)) == _t(2026, 12, 28, 0) and Eventos.inicio_evento(_t(2026, 12, 22)) == _t(2026, 12, 25, 18), "começo e fim")
	# o mesmo dia dá sempre o mesmo tipo, e as semanas mudam a ordem
	Eventos._ordem.clear()
	_ok(Eventos.tipo_do_dia(_t(2026, 12, 21)) == tipos[0], "a ordem sai da data")
	var iguais := 0
	for s in 20:
		if Eventos.ordem(2973 + s) == Eventos.ordem(2974 + s):
			iguais += 1
	_ok(iguais == 0, "cada semana embaralha de novo")
	# fuso do Brasil (3 h a menos): 20h59 de sexta em UTC ainda é 17h59 aqui
	Rotina.fuso_s = -3 * 3600 + 86400 * 2
	_ok(Eventos.ativo(_t(2026, 12, 25, 20)) == "" and Eventos.ativo(_t(2026, 12, 25, 21)) == "cintilantes" and Eventos.ativo(_t(2026, 12, 28, 2)) == "cintilantes" and Eventos.ativo(_t(2026, 12, 28, 3)) == "", "vale a hora local")
	Rotina.fuso_s = 0


func _efeitos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Noites Cintilantes: 3× mais, medido no sorteio de verdade
	var contar := func() -> int:
		var n := 0
		var r := RandomNumberGenerator.new()
		r.seed = 3
		var mi := Mistico.criar("brasalim", 5, r)
		for i in 60000:
			mi.cintilante = false
			mi.sortear_individuo(r, 0)
			n += 1 if mi.cintilante else 0
		return n
	Eventos.t_teste = _t(2026, 12, 22)
	var normal: int = contar.call()
	Eventos.t_teste = _quando("cintilantes")
	var evento: int = contar.call()
	print("  cintilantes em 60.000: normal %d, evento %d" % [normal, evento])
	_ok(evento > normal * 2.2 and evento < normal * 4.0, "cintilantes ×3")
	# Febre do Aço
	Eventos.t_teste = _quando("aco")
	_ok(Eventos.mult_aco(1.0) == 2.0 and Eventos.mult_aco(3.0) == 5.0 and Eventos.mult_aco(6.0) == 6.0 and Eventos.mult_cintilante() == 1.0, "Aço ×2 com teto ×5")
	# Fendas em Fúria
	Eventos.t_teste = _quando("fendas")
	_ok(Eventos.max_fendas(2) == 4 and Eventos.intervalo_fendas(1200) == 600 and Eventos.bau_da_fenda(5) == "tesouro_cristal", "fendas em dobro e baú")
	var j := _novo()
	var mapa := Mapa.carregar("reino_fogo")
	for i in 6:
		Raids.atualizar_fendas(j, mapa, rng, Eventos.t_teste + i * 601)
	_ok(j.raid.fendas["reino_fogo"].size() == 4, "4 fendas abertas no reino")
	# Festival dos Totens
	Eventos.t_teste = _quando("totens")
	var agora := float(Eventos.t_teste)
	var frutas := 0
	for i in 40:
		var r := Colecao.girar_totem(j, "reino_fogo:1,%d" % i, rng, agora)
		_ok(r.ok and Colecao.segundos_para_totem(j, "reino_fogo:1,%d" % i, agora) == 60, "recarga de 1 minuto")
		for id in r.itens:
			if Captura.dados().frutas.has(id):
				frutas += 1
				_ok(int(r.itens[id]) % 2 == 0, "frutas em dobro")
		for id in j.inventario.itens.keys():
			j.inventario.itens.erase(id)
	_ok(frutas > 0, "saíram frutas")
	Eventos.t_teste = _t(2026, 12, 22)
	Colecao.girar_totem(j, "reino_fogo:2,2", rng, agora)
	_ok(Colecao.segundos_para_totem(j, "reino_fogo:2,2", agora) == int(Colecao.dados().recarga_s), "fora do evento a recarga é a de sempre")
	_ok(Eventos.mult_aco(1.5) == 1.5 and Eventos.max_fendas(2) == 2 and Eventos.bau_da_fenda(5) == "", "fora do evento nada muda")


func _encontros() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var mapa := Mapa.carregar("reino_agua")
	var area: Array = mapa.zonas[0].especies
	# o tipo do dia pesa 3×
	var dia := -1
	for i in 60:
		var t := _t(2026, 12, 21) + i * 86400
		if Eventos.tipo_do_dia(t) == "agua":
			dia = t
			break
	_ok(dia > 0, "a Água também tem o dia dela")
	var conta := func(tp: String, a: Array, isca := false) -> float:
		var n := 0
		for i in 3000:
			if tp in Dados.especies[Eventos.sortear_encontro(a, 30, 0, rng, false, "agua", isca)].elementos:
				n += 1
		return n / 3000.0
	var misto: Array = Dados.especies.keys().filter(func(id): return Eventos._aparece(id, 30) and String(Dados.especies[id].raridade) == "comum")
	Eventos.desligado = true
	var antes: float = conta.call("agua", misto)
	Eventos.desligado = false
	Eventos.t_teste = dia
	var depois: float = conta.call("agua", misto)
	print("  Água numa área mista: %.0f%% → %.0f%% no dia dela" % [antes * 100, depois * 100])
	_ok(depois / (1.0 - depois) > 2.2 * antes / (1.0 - antes), "3× mais comum no dia do tipo")
	# num lugar sem o tipo do dia, às vezes aparece um visitante, e só filhote comum ou incomum
	var sem_agua := misto.filter(func(id): return not "agua" in Dados.especies[id].elementos)
	var v: float = conta.call("agua", sem_agua)
	_ok(v > 0.05 and v < 0.25, "visitantes: %.2f" % v)
	_ok(Eventos.visitantes("agua").all(func(id): return Progressao.especie_base(id) == id and String(Dados.especies[id].raridade) in ["comum", "incomum"]), "visitante é filhote")
	for tp in Eventos.cfg().tipos:
		_ok(Eventos.visitantes(tp).size() >= 3, "há visitantes de " + tp)
	# Caçada: só o tipo da vez, em todo mapa e nível; com isca acesa, a isca manda
	Eventos.t_teste = _quando("cacada")
	var tipo := Eventos.tipo_da_cacada()
	for id in Rastreio.MAPAS:
		for z in Mapa.carregar(id).zonas:
			if (z.get("especies", []) as Array).is_empty():
				continue
			for nv in [1, 30, 60]:
				for i in 6:
					var e := Eventos.sortear_encontro(z.especies, nv, 0, rng, false, Campanha.elemento_do_mapa(id))
					_ok(tipo in Dados.especies[e].elementos, "%s na Caçada de %s (%s)" % [e, tipo, id])
	if tipo != "agua":
		_ok(conta.call("agua", area, true) > 0.3, "a isca vence a Caçada")
	# Essência: +25% no dia do tipo e +50% na Caçada, contando para as conquistas
	var j := _novo()
	var mi := Mistico.criar(String(Eventos.visitantes(tipo)[0]), 5, rng)
	_ok(is_equal_approx(Eventos.bonus_essencia(mi.especie_id), 0.5), "+50% na Caçada")
	var txt := Colecao.ao_capturar(j, mi, false)
	_ok(String(txt[0]).contains("+50%") and int(Eventos.estado(j).capturas_tipo) == 1, "a captura diz o bônus: %s" % txt[0])
	Eventos.t_teste = dia
	_ok(is_equal_approx(Eventos.bonus_essencia(String(Eventos.visitantes("agua")[0])), 0.25) and Eventos.bonus_essencia("brasalim") == 0.0, "+25% só para o tipo do dia")


func _torneio() -> void:
	var j := _novo()
	Eventos.t_teste = _t(2026, 12, 22)
	_ok(Eventos.vitoria_aluno(j, "fogo", "a1") == 0, "fora do Torneio não há medalha")
	var t0 := _quando("torneio")
	Eventos.t_teste = t0
	_ok(Eventos.vitoria_aluno(j, "fogo", "a1") == 4 and Eventos.vitoria_aluno(j, "fogo", "a1") == 2, "1ª do dia contra o aluno vale mais")
	_ok(Eventos.vitoria_aluno(j, "fogo", "a2", 2.0) == 6 and Eventos.vitoria_aluno(j, "agua", "a1", 1.5) == 5, "ligas com limite pagam mais")
	Eventos.t_teste = t0 + 86400
	_ok(Eventos.vitoria_aluno(j, "fogo", "a1") == 4, "no dia seguinte o bônus volta")
	Eventos.t_teste = t0
	_ok(Eventos.vitoria_aluno(j, "fogo", "a1") == 2, "voltar o relógio não repete o bônus")
	_ok(Eventos.medalhas(j) == 23 and int(Eventos.estado(j).medalhas_total) == 23, "somou certo")
	# carta da semana
	_ok(Eventos.pegar_carta(j).size() == 3 and Eventos.pegar_carta(j).is_empty(), "uma carta por semana")
	Eventos.t_teste = t0 - 7 * 86400
	_ok(not Eventos.carta_disponivel(j), "voltar a data não dá outra carta")
	Eventos.t_teste = t0 + 7 * 86400
	_ok(Eventos.carta_disponivel(j), "semana nova, carta nova")
	# trocas
	var loja: Array = Eventos.cfg().loja
	_ok(Eventos.comprar(j, loja[0]) != "" and Eventos.medalhas(j) == 23, "sem medalhas não troca")
	Eventos.estado(j).medalhas = 500
	for o in loja:
		_ok(Eventos.comprar(j, o) == "", "troca " + Eventos.id_oferta(o))
		if o.has("movel"):
			_ok(int(Casa.estado(j).inventario_moveis.get(o.movel, 0)) == 1 and Casa.comprar(j, o.movel) != "", "móvel do Torneio não se compra com Aço")
	_ok("campeao_torneio" in j.trajes and Eventos.comprar(j, loja[0]) != "", "o traje é um só")
	_ok(Conquistas.valor(j, {"tipo": "semana", "arg": "medalhas_total"}, {}) == 23, "conquista lê as medalhas")
	# save: ida e volta e save antigo
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.to_dict()))
	var j2 := Jogador.from_dict(d)
	_ok(Eventos.medalhas(j2) == Eventos.medalhas(j) and "campeao_torneio" in j2.trajes, "medalhas no save")
	d.erase("semana")
	_ok(Eventos.medalhas(Jogador.from_dict(d)) == 0, "save sem o campo da semana")


func _praca() -> void:
	Eventos.t_teste = _t(2026, 12, 22)
	for id in Rastreio.MAPAS:
		var m := Mapa.carregar(id)
		var c := Eventos.celula_pregoeiro(id)
		_ok(m.passavel(c) and m.passavel(c + Vector2i.RIGHT), "lugar livre em " + id)
		Eventos.aplicar(m)
		_ok(not m.passavel(c) and not m.passavel(c + Vector2i.RIGHT), "o Pregoeiro ocupa o lugar em " + id)
		_ok(not m.caminho(m.chegada, c + Vector2i.DOWN).is_empty(), "dá para chegar nele em " + id)
	for id in Eventos.cfg().eventos:
		_ok(ResourceLoader.exists("res://arte/itens/%s.png" % Eventos.info(id).icone), "ícone de " + id)
	for tp in Eventos.cfg().tipos:
		_ok(ResourceLoader.exists("res://arte/itens/tipo_%s.png" % tp), "ícone do tipo " + tp)


func _foto(nome: String) -> void:
	if com_janela:
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _telas() -> void:
	Eventos.t_teste = _t(2026, 12, 22)
	var j := _novo(24)
	j.mundo["tutorial_visto"] = true
	j.mundo["batalha_guiada_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.inventario.aco_negro = 48210
	BausEspirito.verificar(j)
	for id in Eventos.visitantes(Eventos.tipo_do_dia()).slice(0, 6):
		j.diario.especies_vistas[id] = 1
	j.mundo.mapa = "reino_inicial"
	var c := Eventos.celula_pregoeiro("reino_inicial")
	j.mundo.x = c.x
	j.mundo.y = c.y + 1
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.0).timeout
	var ui = mundo.semana_ui
	_ok(ui.botao.visible and ui._selo.visible, "o aviso do HUD aparece, com a carta esperando")
	_ok(String(mundo._texto_dica(c)).contains("Pregoeiro") and String(mundo._texto_dica(c + Vector2i.RIGHT)).contains("quadro"), "dicas de tecla")
	await _foto("semana_hud")
	ui.abrir()
	await process_frame
	var tela: TelaSemana = mundo.camada_modal.get_children().filter(func(x): return x is TelaSemana)[0]
	await _foto("semana_calendario")
	tela._usar_convite()
	await _foto("semana_convite")
	HoraEspecie.usar_convite(j)
	mundo._fechar_modal(tela)
	ui._t_confere = 0.0
	await create_timer(0.6).timeout
	_ok(ui._titulo.text.begins_with("Hora: "), "o aviso mostra a espécie da hora")
	await _foto("semana_hora")
	for caso in [["semana_evento", _quando("fendas")], ["semana_cacada", _quando("cacada")], ["semana_sexta", _t(2026, 12, 25, 15)]]:
		Eventos.t_teste = caso[1]
		ui._t_confere = 0.0
		await process_frame
		ui.atualizar()
		ui.abrir()
		await _foto(caso[0])
		mundo._fechar_modal(mundo.camada_modal.get_children().filter(func(x): return x is TelaSemana and not x.is_queued_for_deletion())[0])
	Eventos.t_teste = _quando("torneio")
	Eventos.estado(j).medalhas = 63
	ui.abrir("loja")
	await process_frame
	tela = mundo.camada_modal.get_children().filter(func(x): return x is TelaSemana and not x.is_queued_for_deletion())[0]
	await _foto("semana_loja")
	tela._trocar(Eventos.cfg().loja[0], "Campeão do Torneio")
	_ok(Eventos.medalhas(j) == 3 and "campeao_torneio" in j.trajes, "troca pela tela")
	mundo._fechar_modal(tela)
	# o traje ganho aparece na tela de Trajes e dá para vestir (a categoria "festa" ficava de fora)
	mundo.abrir_trajes()
	await process_frame
	var vestir: Array = []
	for b in mundo.camada_modal.find_children("*", "Button", true, false):
		if b.text == "Vestir" and b.get_parent().get_child(1).text == "Campeão do Torneio":
			vestir.append(b)
	_ok(vestir.size() == 1, "o traje do Torneio está na tela de Trajes")
	if not vestir.is_empty():
		vestir[0].pressed.emit()
	await process_frame
	_ok(j.traje == "campeao_torneio", "vestiu o traje do Torneio")
	for x in mundo.camada_modal.get_children():
		mundo._fechar_modal(x)
	await process_frame
	await _foto("semana_evento_hud")
	mundo.queue_free()
	await process_frame
