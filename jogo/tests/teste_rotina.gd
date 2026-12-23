extends SceneTree
## Rotina do Mago: presente do dia com sequência (1 dia de folga não quebra, semana completa aumenta),
## desafios do dia medidos pelo Diário (com prêmio e o Baú do Dia), primeira vitória do dia em dobro,
## save antigo, a tela e o botão do mundo. Com vídeo, salva a tela antes e depois de resgatar.

var falhas := 0
var rng := RandomNumberGenerator.new()
const DIA := 86400
const T0 := 1_900_000_000  # hora fixa dos testes


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_rotina.json"  # nunca toca no save real
	Dados.garantir()
	Rotina.fuso_s = 0
	rng.seed = 2468
	_itens_existem()
	_save_antigo()
	_presente()
	_folga_e_quebra()
	_semana()
	_desafios()
	_vitoria()
	await _mundo()
	print("ROTINA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(nivel := 12) -> Jogador:
	var j := Jogador.novo("Rotineiro", "agua", rng)
	j.nivel = nivel
	return j


func _itens_existem() -> void:
	var todos: Array = []
	for d in Rotina.cfg().presente:
		todos.append_array(d.itens)
		todos.append_array(d.get("com_nivel", []))
		_checar(d.itens.any(func(it): return Tesouros.eh(String(it[0]))), "todo dia tem Baú do Tesouro")
	for m in Rotina.cfg().trilha:
		todos.append_array(m.itens)
	todos.append_array(Rotina.cfg().primeira_vitoria.itens)
	for d in Rotina.cfg().desafios.lista:
		todos.append_array(d.premio)
	todos.append_array(Rotina.cfg().desafios.completo)
	todos.append_array(Rotina.cfg().desafios.completo_sem_bau)
	for it in todos:
		var id := String(it[0])
		_checar(id in ["aco", "essencia"] or Espiritos.ORDEM.has(id.trim_prefix("espirito_")) or Reliquias.RARIDADES.has(id.trim_prefix("reliquia_")) or Dados.itens.has(id) or not Ovos.info(id.trim_prefix("ovo_")).is_empty(), "item da Rotina existe: %s" % id)
		_checar(ResourceLoader.exists("res://arte/itens/%s.png" % Rotina.icone_item(id)) or id in ["pitanga_dourada", "jabuticaba_runica", "caja_gemeo"], "ícone de %s" % id)
	_checar(Rotina.cfg().presente.size() == 7, "calendário de 7 dias")


func _save_antigo() -> void:
	var j := _novo()
	var d := j.to_dict()
	d.erase("rotina")
	var j2 := Jogador.from_dict(d)
	_checar(j2 != null and j2.rotina.is_empty(), "save antigo abre sem rotina")
	_checar(Rotina.presente_disponivel(j2, T0) and Rotina.sequencia(j2, T0) == 0, "save antigo: presente disponível, sequência 0")
	_checar(Rotina.casa_hoje(j2, T0) == 0, "começa no Dia 1")
	_checar(Rotina.vitoria_disponivel(j2, T0), "save antigo: primeira vitória disponível")


func _presente() -> void:
	var j := _novo()
	var r := Rotina.resgatar_presente(j, T0)
	_checar(not r.is_empty() and int(r.casa) == 0 and int(r.sequencia) == 1, "Dia 1 resgatado (%s)" % str(r))
	_checar(j.inventario.quantidade("tesouro_bronze") == 1, "Dia 1 dá um Baú de Bronze")
	_checar(Rotina.resgatar_presente(j, T0 + 3600).is_empty(), "um presente por dia")
	_checar(not Rotina.presente_disponivel(j, T0 + 3600) and Rotina.casa_hoje(j, T0 + 3600) == 0, "depois de pegar, hoje mostra o Dia 1 pego")
	var r2 := Rotina.resgatar_presente(j, T0 + DIA)
	_checar(int(r2.casa) == 1 and int(r2.sequencia) == 2 and j.inventario.quantidade("tesouro_prata") == 1, "Dia 2: Baú de Prata, sequência 2")
	var volta := Jogador.from_dict(j.to_dict())
	_checar(Rotina.sequencia(volta, T0 + DIA) == 2 and not Rotina.presente_disponivel(volta, T0 + DIA), "rotina vai e volta no save")
	# Dia 7: três Baús do Tesouro, Ovo Épico e, com nível 20+, o Baú Espiritual Dourado
	for k in range(2, 6):
		Rotina.resgatar_presente(j, T0 + DIA * k)
	var baus0 := j.inventario.quantidade("bau_espiritual_dourado")
	j.nivel = 25
	var r7 := Rotina.resgatar_presente(j, T0 + DIA * 6)
	_checar(int(r7.casa) == 6 and j.inventario.quantidade("bau_espiritual_dourado") == baus0 + 1, "Dia 7 dá o Baú Espiritual Dourado")
	_checar(j.inventario.quantidade("tesouro_grimorio") == 1 and j.inventario.quantidade("tesouro_estelar") == 2, "Dia 7: Baú do Grimório e mais")
	_checar(Ovos.lista(j).size() == 2, "Dia 7: Ovo Épico, e o Ovo Raro da trilha")
	_checar(int(r7.trilha.dia) == 7 and j.inventario.quantidade("tesouro_runico") == 2, "trilha: o 7º presente dá prêmio extra")
	var jb := _novo(5)
	_checar(not Rotina.itens_da_casa(jb, 6, T0).any(func(it): return String(it[0]).begins_with("bau_")), "antes do nível 20 não há Baú Espiritual")
	_checar(String(Rotina.itens_da_casa(jb, 6, T0)[0][0]) == "tesouro_grimorio", "o Baú do Grimório sai em qualquer nível")


func _folga_e_quebra() -> void:
	var j := _novo()
	Rotina.resgatar_presente(j, T0)
	Rotina.resgatar_presente(j, T0 + DIA)
	# pulou 1 dia: a sequência continua
	_checar(Rotina.sequencia(j, T0 + DIA * 3) == 2 and Rotina.casa_hoje(j, T0 + DIA * 3) == 2, "1 dia de folga não quebra")
	Rotina.resgatar_presente(j, T0 + DIA * 3)
	_checar(Rotina.sequencia(j, T0 + DIA * 3) == 3, "segue para 3")
	# pulou 2 dias: quebra e volta ao Dia 1
	_checar(Rotina.sequencia(j, T0 + DIA * 6) == 0 and Rotina.casa_hoje(j, T0 + DIA * 6) == 0, "2 dias sem vir quebram a sequência")
	var r := Rotina.resgatar_presente(j, T0 + DIA * 6)
	_checar(int(r.sequencia) == 1 and int(Rotina.estado(j).recorde) == 3, "recomeça em 1 e guarda o recorde 3")


func _semana() -> void:
	var j := _novo()
	for k in 7:
		Rotina.resgatar_presente(j, T0 + DIA * k)
	_checar(Rotina.casa_hoje(j, T0 + DIA * 7) == 0 and Rotina.semanas(j, T0 + DIA * 7) == 1, "depois do Dia 7 volta ao Dia 1 da semana 2")
	Rotina.resgatar_presente(j, T0 + DIA * 7)
	var s1 := Tesouros.mult(_novo(), T0)
	_checar(is_equal_approx(Tesouros.mult(j, T0 + DIA * 7), s1 * 1.25), "semana 2: +25% de Aço nos baús")
	# a trilha não zera quando se falta, e recomeça depois do 28
	var k := _novo()
	var ganhos: Array = []
	for i in 29:
		var rr := Rotina.resgatar_presente(k, T0 + DIA * i * 4)
		if not (rr.trilha as Dictionary).is_empty():
			ganhos.append(int(rr.trilha.dia))
	_checar(ganhos == [7, 14, 21, 28] and Rotina.trilha_pos(k) == 1, "trilha de 28 presentes mesmo faltando (%s)" % str(ganhos))
	_checar(Ovos.lista(k).any(func(o): return String(o.r) == "cintilante"), "o presente 28 dá o Ovo Cintilante")


func _desafios() -> void:
	var j := _novo()
	var lista := Rotina.desafios(j, T0)
	_checar(lista.size() == 3, "3 desafios por dia")
	var ids := {}
	for d in lista:
		ids[d.id] = true
		_checar(int(d.alvo) > 0 and not bool(d.feito), "desafio %s com alvo %d" % [d.id, int(d.alvo)])
		_checar(String(d.id) != "ovos", "sem ovo na chocadeira não sorteia o de chocar")
	_checar(ids.size() == 3, "desafios diferentes")
	var mesmo := Rotina.desafios(j, T0 + 3600)
	_checar(mesmo == lista, "mesmos desafios no mesmo dia")
	_checar(Rotina.verificar(j, T0).is_empty(), "nada feito ainda")
	# faz o primeiro: soma o contador do diário a partir da base
	var d0: Dictionary = lista[0]
	var chave := String(Rotina.info_desafio(String(d0.id)).chave)
	j.diario[chave] = int(j.diario.get(chave, 0)) + int(d0.alvo) - 1
	_checar(Rotina.verificar(j, T0).is_empty() and Rotina.progresso(j, d0) == int(d0.alvo) - 1, "quase lá não conta")
	j.diario[chave] = int(j.diario[chave]) + 1
	var novos := Rotina.verificar(j, T0)
	_checar(novos.size() == 1 and bool(d0.feito) and not bool(novos[0].completo), "primeiro desafio feito")
	_checar(Rotina.verificar(j, T0).is_empty(), "o prêmio sai uma vez só")
	# faz os outros dois: vem o Baú do Dia
	for d in lista:
		var ch := String(Rotina.info_desafio(String(d.id)).chave)
		j.diario[ch] = int(j.diario.get(ch, 0)) + int(d.alvo) + 5
	var baus0 := j.inventario.quantidade("bau_espiritual")
	j.nivel = 20
	var fim := Rotina.verificar(j, T0)
	_checar(fim.size() == 3 and bool(fim[2].completo), "os 3 feitos dão o Baú do Dia (%d novos)" % fim.size())
	_checar(j.inventario.quantidade("bau_espiritual") == baus0 + 1 and j.inventario.quantidade("tesouro_ouro") == 1, "Baú do Dia: Ouro e Espiritual")
	_checar(j.inventario.quantidade("tesouro_bronze") == 3, "cada desafio dá um Baú de Bronze")
	Rotina.estado(j).sequencia = 8
	Rotina.estado(j).dia_presente = Rotina.dia(T0)
	_checar(String(Rotina.premio_completo(j, T0)[0][0]) == "tesouro_runico", "na 2ª semana o Baú do Dia vira Rúnico")
	# no dia seguinte, desafios novos com a base de hoje
	var amanha := Rotina.desafios(j, T0 + DIA)
	_checar(amanha.size() == 3 and Rotina.feitos(j, T0 + DIA) == 0, "desafios novos no dia seguinte")


func _vitoria() -> void:
	var j := _novo()
	_checar(Rotina.usar_vitoria(j, T0) and not Rotina.usar_vitoria(j, T0 + 60), "primeira vitória só uma vez por dia")
	_checar(Rotina.usar_vitoria(j, T0 + DIA), "no dia seguinte volta")


func _esperar(seg: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < seg * 1000.0:
		await process_frame


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://prints")
	img.save_png("res://prints/%s.png" % nome)


func _mundo() -> void:
	var j := _novo(22)
	j.mundo.mapa = "reino_inicial"
	j.mundo.x = 45
	j.mundo.y = 41
	j.mundo["tutorial_visto"] = true
	Rotina.fuso_s = -1  # o mundo usa o relógio de verdade
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 20:
		await process_frame
	_checar(cena.btn_rotina != null and cena.btn_rotina.is_inside_tree(), "botão Rotina na barra")
	_checar(cena.selo_rotina.visible, "selo ! com o presente esperando")
	_checar(not cena.bloqueado, "nos testes a Rotina não abre sozinha")
	# sequência de 4 dias para a tela mostrar o calendário andando
	var hoje := Rotina.agora()
	for k in 4:
		Rotina.resgatar_presente(j, hoje - DIA * (4 - k))
	Rotina.desafios(j, hoje)
	var d0: Dictionary = Rotina.desafios(j, hoje)[0]
	var ch := String(Rotina.info_desafio(String(d0.id)).chave)
	j.diario[ch] = int(j.diario.get(ch, 0)) + int(d0.alvo)
	cena.verificar_rotina()
	_checar(cena.ultimo_desafio != "" and bool(d0.feito), "desafio feito no mundo mostra o prêmio (%s)" % cena.ultimo_desafio)
	var d1: Dictionary = Rotina.desafios(j, hoje)[1]
	var ch1 := String(Rotina.info_desafio(String(d1.id)).chave)
	j.diario[ch1] = int(j.diario.get(ch1, 0)) + int(int(d1.alvo) / 2)
	await _esperar(2.0)
	cena.abrir_rotina()
	await _esperar(0.6)
	var tela: TelaRotina = null
	for c in cena.camada_modal.get_children():
		if c is TelaRotina:
			tela = c
	_checar(tela != null and tela.btn_resgatar != null, "tela da Rotina com o botão Resgatar")
	await _print("rotina_tela")
	tela.btn_resgatar.pressed.emit()
	_checar(not Rotina.presente_disponivel(j, hoje) and Rotina.sequencia(j, hoje) == 5, "resgatar pela tela (sequência 5)")
	_checar(is_instance_valid(tela.abertura), "resgatar já abre o baú")
	await _esperar(0.9)
	await _print("rotina_festa")
	tela.abertura.acelerar()
	_checar(tela.abertura.revelado, "clique revela tudo")
	await _esperar(0.5)
	tela.abertura.terminou.emit()
	await _esperar(0.2)
	await _print("rotina_depois")
	_checar(Tesouros.total(j) > 0 and tela.btn_abrir != null and not tela.btn_abrir.disabled, "baús dos dias anteriores esperando")
	tela.btn_abrir.pressed.emit()
	_checar(Tesouros.total(j) == 0 and is_instance_valid(tela.abertura), "abre todos os guardados")
	tela.abertura.mostrar_resumo()
	await _esperar(1.6)
	await _print("rotina_resumo")
	tela.abertura.terminou.emit()
	await _esperar(0.1)
	cena._fechar_modal(tela)
	await process_frame
	_checar(not cena.selo_rotina.visible, "selo some depois de pegar")
	cena.queue_free()
	await process_frame
