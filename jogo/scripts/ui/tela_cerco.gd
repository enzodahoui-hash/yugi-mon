class_name TelaCerco
extends TelaDesafioMes
## Cerco de domingo: o castelo com a bandeira de quem está nele, as 3 fases, o time da fase e o prêmio.
## Regras em core/cerco.gd; a escolha do time e a luta são as do Desafio do Mês.

var destino := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Color("#140d1c")
	fundo.size = size
	add_child(fundo)
	_corpo = Control.new()
	_corpo.size = size
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corpo)
	andar = 0
	if Cerco.valendo(jogador):
		_andares = [Cerco.fase(jogador, mini(int(Cerco.estado(jogador).fase), Cerco.fases().size() - 1))]
		time = DesafioMes.sugerir(jogador, _andares[0])
	_montar()


func _montar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	var vale := Cerco.valendo(jogador)
	var e := Cerco.estado(jogador)
	_txt("Cerco de Domingo", 32, Tema.OURO, Vector2(28, 10), _corpo, 480, true)
	var sub := "Todo domingo, a Ordem com mais torres defende o castelo de uma capital. O próximo começa em %s." % Eventos.duracao(Cerco.falta())
	if vale:
		sub = "%s  ·  acaba em %s  ·  cada criatura vence só uma fase" % [("O castelo do %s é da sua Ordem" % destino.get("nome", "") if Cerco.venceu_hoje(jogador) else "%s defende o castelo do %s" % [Ginasios.nome_ordem(String(e.ordem)), destino.get("nome", "")]), Eventos.duracao(Cerco.falta())]
	_txt(sub, 15, Tema.TEXTO_SUAVE, Vector2(28, 52), _corpo, 1220)
	_castelo(vale)
	for k in Cerco.fases().size():
		_fase(k, vale)
	_premio()
	if vale:
		_lado(_andares[0])
	else:
		_regras()


func _castelo(vale: bool) -> void:
	var d: Dictionary = Cerco.estado(jogador).dono
	var reino := String(Cerco.estado(jogador).reino) if vale else String(d.get("reino", ""))
	var c := _caixa(Vector2(28, 88), Vector2(420, 330), Color("#1d1430"), Tema.OURO, 2)
	c.clip_contents = true
	var el := reino.trim_prefix("reino_") if reino != "" else Ginasios.ordem(jogador)
	PecasGinasio.figura(c, "res://arte/mapa/escola_%s_hd.png" % (el if el != "" else "fogo"), Rect2(20, 36, 380, 262))
	var o := Cerco.bandeira(jogador, reino)
	if o == "":
		_txt("Nenhuma bandeira sua hoje", 15, Tema.TEXTO_SUAVE, Vector2(0, 298), c, 420, false, true)
		return
	var b := Control.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		CercoUI.desenhar_bandeira(b, Vector2(60, 296), 0.85, o, t)
		CercoUI.desenhar_bandeira(b, Vector2(312, 296), 0.85, o, t + 1.3))
	b.set_script(preload("res://scripts/ui/redesenha.gd"))
	c.add_child(b)
	_txt("Bandeira da %s" % Ginasios.nome_ordem(o), 16, Ginasios.cor_clara(o), Vector2(0, 298), c, 420, true, true)


func _fase(k: int, vale: bool) -> void:
	var f: Dictionary = Cerco.fases()[k]
	var feita := vale and int(Cerco.estado(jogador).fase) > k
	var agora := vale and int(Cerco.estado(jogador).fase) == k
	var c := _caixa(Vector2(464, 88 + k * 112), Vector2(374, 104), Color("#2a2050") if agora else Color("#171230"), Tema.OURO if agora else (Tema.BOM if feita else Color(1, 1, 1, 0.15)), 2 if agora or feita else 1)
	var larg := 350.0
	if vale:
		_rosto(String(Cerco.fase(jogador, k).rival), Rect2(10, 14, 76, 76), c)
		larg = 270.0
	var x := 364.0 - larg
	_txt("%d. %s" % [k + 1, f.nome], 18, Tema.OURO if agora else Tema.TEXTO, Vector2(x, 8), c, larg - 74, true)
	if feita:
		_txt("vencida", 14, Tema.BOM, Vector2(290, 11), c, 74, true, true)
	_paragrafo(String(Cerco.fase(jogador, k).texto) if vale else String(f.texto), 13, Tema.TEXTO_SUAVE, Vector2(x, 36), c, Vector2(larg, 60))


func _premio() -> void:
	var c := _caixa(Vector2(28, 430), Vector2(810, 226), Color("#171230"), Color(1, 1, 1, 0.15))
	_txt("O que você ganha", 18, Tema.OURO, Vector2(16, 8), c, 300, true)
	for k in Cerco.fases().size():
		var q := _caixa(Vector2(16 + k * 262, 42), Vector2(254, 70), Color("#100c22"), Color(1, 1, 1, 0.12), 1, c)
		_txt("Fase %d" % (k + 1), 14, Tema.TEXTO_SUAVE, Vector2(12, 6), q, 120, true)
		var it: Array = Cerco.fases()[k].itens[0]
		var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), 32)
		ic.position = Vector2(12, 32)
		ic.size = Vector2(32, 32)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.add_child(ic)
		_txt(Rotina.texto_itens([it]), 15, Tema.TEXTO, Vector2(52, 35), q, 196, true)
	var pc := roundi(float(Cerco.cfg().desconto) * 100)
	_txt("Castelo tomado: %d Lumes, a sua bandeira nele e %d%% de desconto nas lojas até o outro domingo." % [int(Cerco.cfg().lumes), pc], 15, Tema.TEXTO, Vector2(16, 126), c, 780)
	var d := Cerco.desconto(jogador)
	_txt("O desconto está valendo por mais %s." % Eventos.duracao(int(Cerco.estado(jogador).dono.ate) - Eventos.agora()) if d > 0.0 else "Se a Ordem com mais torres for a sua, você defende o castelo e o prêmio é o mesmo.", 15,
		Tema.BOM if d > 0.0 else Tema.TEXTO_SUAVE, Vector2(16, 152), c, 780, d > 0.0)
	_txt("Castelos ganhos: %d" % int(jogador.diario.get("cercos", 0)), 15, Tema.OURO, Vector2(16, 184), c, 400, true)


func _regras() -> void:
	var c := _caixa(Vector2(852, 88), Vector2(400, 568), Color("#171230"), Color("#6a58b0"), 2)
	_txt("Como se preparar", 20, Tema.OURO, Vector2(18, 14), c, 360, true)
	var y := 56.0
	for s in ["São 3 lutas de 3 contra 3. Quem vence uma fase descansa nas outras: prepare 9 criaturas.",
			"Guarde as mais fortes para o Salão do Trono, onde está a campeã ou o campeão da Ordem.",
			"O nível dos rivais segue a média das suas 9 criaturas de nível mais alto.",
			"Só a derrota gasta tentativa: são %d por domingo." % int(Cerco.cfg().quedas),
			"Tome torres durante a semana: a Ordem com mais delas é quem fica no castelo."]:
		_paragrafo("•  " + s, 16, Tema.TEXTO, Vector2(18, y), c, Vector2(364, 70))
		y += 84.0


func _lado(a: Dictionary) -> void:
	var fim := Cerco.venceu_hoje(jogador)
	var c := _caixa(Vector2(852, 88), Vector2(400, 568), Color("#171230"), Color("#ff7a8a") if a.chefe else Color("#6a58b0"), 2)
	var tit := ""
	var cor := Tema.TEXTO_SUAVE
	if not resultado.is_empty():
		tit = "O castelo é seu!" if resultado.conquistou else ("Fase vencida!" if resultado.venceu else "Não foi desta vez. Troque o time ou as cartas.")
		cor = Tema.OURO if resultado.conquistou else (Tema.BOM if resultado.venceu else Color("#ff9d8f"))
	if fim:
		_txt("O castelo é seu!", 26, Tema.OURO, Vector2(0, 150), c, 400, true, true)
		_txt(Ginasios.nome_ordem(Ginasios.ordem(jogador)), 18, Ginasios.cor_clara(Ginasios.ordem(jogador)), Vector2(0, 190), c, 400, true, true)
		var g := "Você recebeu %s e %s." % [Rotina.texto_itens(resultado.itens), Ginasios.texto_lumes(resultado.lumes)] if resultado.get("conquistou", false) else "Domingo que vem tem outro cerco."
		_paragrafo(g, 16, Tema.TEXTO, Vector2(30, 236), c, Vector2(340, 80))
		return
	_rosto(String(a.rival), Rect2(14, 12, 84, 84), c)
	_txt("Fase %d de %d%s" % [int(a.k) + 1, Cerco.fases().size(), "  ·  chefe" if a.chefe else ""], 15, Tema.TEXTO_SUAVE, Vector2(112, 12), c, 274)
	_txt(String(Rivais.info(a.rival).nome), 22, Tema.TEXTO, Vector2(112, 32), c, 276, true)
	_txt("nível %d  ·  estilo %s" % [int(a.nivel), Rivais.estilo(String(a.rival)).nome], 14, Tema.TEXTO_SUAVE, Vector2(112, 64), c, 276)
	_txt(tit, 16, cor, Vector2(16, 108), c, 372, true)
	if not (resultado.get("itens", []) as Array).is_empty():
		_txt("Você ganhou %s." % Rotina.texto_itens(resultado.itens), 14, Tema.OURO, Vector2(16, 134), c, 372)
	var rg := _caixa(Vector2(12, 164), Vector2(376, 84), Color("#3a2c10"), Tema.OURO, 1, c)
	_txt(String(a.nome), 15, Tema.OURO, Vector2(10, 3), rg, 356, true)
	_paragrafo(String(a.texto), 13, Tema.TEXTO, Vector2(10, 26), rg, Vector2(358, 52))
	_txt("Seu time", 16, Tema.TEXTO, Vector2(16, 260), c, 120, true)
	for i in int(a.n):
		_vaga(c, Vector2(14 + i * 126, 290), 120, time[i] if i < time.size() else null, a)
	_txt("Tentativas: %d de %d" % [Cerco.folego(jogador), int(Cerco.cfg().quedas)], 14, Tema.TEXTO_SUAVE, Vector2(200, 262), c, 186, false, true)
	var pr := DesafioMes.problemas(jogador, time, a)
	if Cerco.folego(jogador) == 0:
		pr = ["Acabaram as tentativas. Domingo que vem tem outro cerco."]
	elif time.is_empty():
		pr = ["Nenhuma criatura livre: quem venceu uma fase descansa."]
	if not pr.is_empty():
		_paragrafo(String(pr[0]), 14, Color("#ff9d8f"), Vector2(16, 424), c, Vector2(368, 44))
	var bt := Tema.botao("Escolher time", _abrir_escolha)
	bt.name = "Escolher"
	bt.position = Vector2(14, 510)
	bt.custom_minimum_size = Vector2(180, 46)
	c.add_child(bt)
	btn_lutar = Tema.botao("Lutar", func(): lutar.emit(a, time.duplicate()), true)
	btn_lutar.position = Vector2(206, 510)
	btn_lutar.custom_minimum_size = Vector2(180, 46)
	btn_lutar.disabled = not pr.is_empty()
	c.add_child(btn_lutar)


## Aqui cada criatura vence uma fase só: não há bolinhas para contar.
func _pontos(_pai: Control, _p: Vector2, _n: int) -> void:
	pass
