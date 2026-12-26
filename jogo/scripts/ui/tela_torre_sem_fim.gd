class_name TelaTorreSemFim
extends TelaDesafioMes
## Torre sem Fim: a torre desenhada com o andar de agora, os próximos magos, a regra da semana, o time e o prêmio.
## Regras em core/torre_sem_fim.gd; a escolha do time e a luta são as do Desafio do Mês.

const VISTOS := 5  ## andares mostrados, do atual para cima


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Color("#0b0a1e")
	fundo.size = size
	add_child(fundo)
	_corpo = Control.new()
	_corpo.size = size
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corpo)
	andar = 0
	_andares = [TorreSemFim.andar(int(TorreSemFim.estado(jogador).andar) + 1)]
	time = DesafioMes.sugerir(jogador, _andares[0])
	_montar()


func _montar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	var n := int(_andares[0].k) + 1
	_txt("Torre sem Fim", 32, Tema.OURO, Vector2(28, 10), _corpo, 420, true)
	_txt("A regra muda em %s  ·  cada criatura vence até %d andares por semana  ·  recorde: %s" % [Eventos.duracao(Eventos._segunda(Eventos.agora()) + 7 * 86400 - Eventos.agora()), int(TorreSemFim.cfg().usos),
		"andar %d" % TorreSemFim.recorde(jogador) if TorreSemFim.recorde(jogador) > 0 else "nenhum ainda"], 15, Tema.TEXTO_SUAVE, Vector2(28, 52), _corpo, 1000)
	_torre(n)
	for i in VISTOS:
		_mago(n + i, i)
	_regra_e_premio(n)
	_lado(_andares[0])


## A torre à esquerda: andares vencidos acesos, o atual com moldura, os de cima apagados e sumindo no céu.
func _torre(n: int) -> void:
	var c := Control.new()
	c.position = Vector2(28, 88)
	c.size = Vector2(250, 568)
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo.add_child(c)
	c.draw.connect(func():
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for i in 14:
			c.draw_rect(Rect2(0, i * 41, 250, 41), Color("#0d0c26").lerp(Color("#3a2a66"), i / 14.0))
		for i in 60:
			var p := Vector2(rng.randf() * 250, rng.randf() * 420)
			c.draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1, 1, 0.9, rng.randf_range(0.25, 0.9)))
		var alt := 92.0
		for i in range(-1, 6):  # um andar vencido embaixo e o resto para cima
			var y := 568.0 - (i + 2) * alt + 46.0
			var m := 92.0 - (i + 1) * 5.0
			var num := n + i
			var x := 125.0 - m
			var luz := 1.0 - maxf(0.0, i - 1) * 0.15
			c.draw_rect(Rect2(x - 3, y, m * 2 + 6, alt), Color("#120d26"))
			c.draw_rect(Rect2(x, y, m * 2, alt), Color("#5c4e8c") * Color(luz, luz, luz))
			c.draw_rect(Rect2(x, y, m * 0.55, alt), Color("#7c6cb4") * Color(luz, luz, luz))
			c.draw_rect(Rect2(125 + m * 0.5, y, m * 0.5, alt), Color("#403468") * Color(luz, luz, luz))
			for t in 5:  # tijolos
				for u in 4:
					c.draw_rect(Rect2(x + 8 + u * m * 0.5 + (t % 2) * 14, y + 16 + t * 15, 18, 2), Color(0, 0, 0, 0.16))
			c.draw_rect(Rect2(x - 7, y, m * 2 + 14, 8), Color("#120d26"))
			c.draw_rect(Rect2(x - 5, y + 2, m * 2 + 10, 4), (Color("#ff7a8a") if num % 10 == 0 else Color("#f2c14e")) * Color(luz, luz, luz) if num % 5 == 0 else Color("#a08ad8") * Color(luz, luz, luz))
			var acesa := i < 0
			for jx in [-0.5, 0.5]:
				var jr := Rect2(125 + jx * m - 11, y + 30, 22, 38)
				c.draw_rect(jr.grow(3), Color("#120d26"))
				c.draw_rect(jr, Color("#ffe08a") if acesa else (Color("#ff9a6a") if i == 0 else Color("#241c44")))
				c.draw_rect(Rect2(jr.position + Vector2(10, 0), Vector2(2, 38)), Color("#120d26"))
			if i == 0:
				c.draw_rect(Rect2(x - 7, y, m * 2 + 14, alt), Tema.OURO, false, 3.0)
			c.draw_string_outline(get_theme_default_font(), Vector2(125 - 30, y + 58), str(num), HORIZONTAL_ALIGNMENT_CENTER, 60, 22, 6, Color("#120d26"))
			c.draw_string(get_theme_default_font(), Vector2(125 - 30, y + 58), str(num), HORIZONTAL_ALIGNMENT_CENTER, 60, 22, Tema.OURO if i == 0 else Color(1, 1, 1, 0.9)))


## Quem espera em cada um dos próximos andares, de baixo para cima.
func _mago(n: int, i: int) -> void:
	var a := TorreSemFim.andar(n)
	var c := _caixa(Vector2(292, 562 - i * 92), Vector2(270, 84), Color("#2a2050") if i == 0 else Color("#171230"), Tema.OURO if i == 0 else (Color(1, 1, 1, 0.15) if _tipo(a) == "" else _cor_tipo(a)), 2 if i == 0 or a.chefe else 1)
	_rosto(String(a.rival), Rect2(8, 8, 68, 68), c)
	_txt("Andar %d%s" % [n, _tipo(a)], 14, _cor_tipo(a), Vector2(86, 8), c, 176, true)
	_txt(String(Rivais.info(a.rival).nome), 16, Tema.TEXTO, Vector2(86, 28), c, 178, true)
	_txt("estilo %s" % Rivais.estilo(String(a.rival)).nome, 13, Tema.TEXTO_SUAVE, Vector2(86, 53), c, 176)
	c.modulate.a = 1.0 if i == 0 else 0.92 - i * 0.12


static func _tipo(a: Dictionary) -> String:
	return "  ·  chefe" if a.chefe else ("  ·  objetivo" if a.has("objetivo") else "")


static func _cor_tipo(a: Dictionary) -> Color:
	return Color("#ff9d8f") if a.chefe else (Tema.OURO if a.has("objetivo") else Tema.TEXTO_SUAVE)


func _regra_e_premio(n: int) -> void:
	var r: Dictionary = _andares[0]
	var c := _caixa(Vector2(292, 88), Vector2(546, 96), Color("#2a2050"), Color("#8f7be0"))
	_txt("Regra da semana: %s" % r.nome, 19, Tema.OURO, Vector2(16, 8), c, 510, true)
	_paragrafo(String(r.texto), 15, Tema.TEXTO, Vector2(16, 38), c, Vector2(514, 50))
	var alvo := n + (5 - n % 5) % 5
	var p := _caixa(Vector2(576, 194), Vector2(262, 268), Color("#171230"), Color(1, 1, 1, 0.15))
	_txt("Prêmios", 18, Tema.OURO, Vector2(16, 8), p, 220, true)
	for i in 3:
		var k := alvo + i * 5
		var q := _caixa(Vector2(12, 42 + i * 74), Vector2(238, 66), Color("#3a2c10") if i == 0 else Color("#100c22"), Tema.OURO if i == 0 else Color(1, 1, 1, 0.12), 1, p)
		_txt("Andar %d" % k, 14, Tema.OURO if i == 0 else Tema.TEXTO_SUAVE, Vector2(10, 4), q, 100, true)
		var x := 0
		for it in TorreSemFim.premio(k):
			var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), 28)
			ic.position = Vector2(10 + x * 112, 28)
			ic.size = Vector2(28, 28)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			q.add_child(ic)
			_txt(Rotina.milhar(int(it[1])), 15, Tema.TEXTO, Vector2(44 + x * 112, 30), q, 70, true)
			x += 1
	var f := _caixa(Vector2(576, 470), Vector2(262, 176), Color("#171230"), Color(1, 1, 1, 0.15))
	_txt("Tentativas de hoje", 16, Tema.TEXTO, Vector2(16, 8), f, 230, true)
	var tot := int(TorreSemFim.cfg().quedas)
	var sobra := TorreSemFim.folego(jogador)
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func():
		for i in tot:  # chamas acesas
			var o := Vector2(44 + i * 58, 66)
			var on := i < sobra
			d.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -24), o + Vector2(13, 2), o + Vector2(8, 15), o + Vector2(-8, 15), o + Vector2(-13, 2)]), Color("#ff8a3a") if on else Color(1, 1, 1, 0.12))
			if on:
				d.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(6, 5), o + Vector2(0, 13), o + Vector2(-6, 5)]), Color("#ffe08a")))
	f.add_child(d)
	_paragrafo("Só a derrota gasta uma e amanhã voltam as %d. Segunda, você volta ao último chefe vencido." % tot, 14, Tema.TEXTO_SUAVE, Vector2(16, 92), f, Vector2(232, 78))


func _lado(a: Dictionary) -> void:
	var c := _caixa(Vector2(852, 88), Vector2(400, 568), Color("#171230"), Color("#ff7a8a") if a.chefe else Color("#6a58b0"), 2)
	_rosto(String(a.rival), Rect2(14, 12, 84, 84), c)
	_txt("Andar %d%s" % [int(a.k) + 1, _tipo(a)], 15, Tema.TEXTO_SUAVE, Vector2(112, 12), c, 274)
	_txt(String(Rivais.info(a.rival).nome), 22, Tema.TEXTO, Vector2(112, 32), c, 276, true)
	_txt("nível %d  ·  força %d%%" % [DesafioMes.nivel_rival(time, a), roundi(float(a.forca) * 100)] if not time.is_empty() else "força %d%%" % roundi(float(a.forca) * 100), 14, Tema.TEXTO_SUAVE, Vector2(112, 66), c, 276)
	if a.has("objetivo"):
		var ob := _caixa(Vector2(12, 440), Vector2(376, 62), Color("#3a2c10"), Tema.OURO, 1, c)
		_txt(String(a.objetivo.nome), 14, Tema.OURO, Vector2(10, 2), ob, 356, true)
		_paragrafo(String(a.objetivo.texto), 12, Tema.TEXTO, Vector2(10, 22), ob, Vector2(358, 38))
	var tit := "A cada andar o rival bate mais forte e pensa melhor."
	var cor := Tema.TEXTO_SUAVE
	if not resultado.is_empty():
		tit = "Andar %d vencido!" % int(resultado.andar) if resultado.venceu else "Não foi desta vez. Troque o time ou as cartas."
		cor = Tema.BOM if resultado.venceu else Color("#ff9d8f")
		if resultado.recorde:
			tit += " Novo recorde!"
			cor = Tema.OURO
	_txt(tit, 16 if not resultado.is_empty() else 14, cor, Vector2(16, 112), c, 372, not resultado.is_empty())
	if not (resultado.get("itens", []) as Array).is_empty():
		_txt("Você ganhou %s." % Rotina.texto_itens(resultado.itens) + (" (com o prêmio do andar %d)" % int(resultado.volta) if resultado.has("volta") else ""), 14, Tema.OURO, Vector2(16, 138), c, 372)
	_txt("Seu time", 16, Tema.TEXTO, Vector2(16, 176), c, 120, true)
	_paragrafo("O nível do rival acompanha o do seu time: criaturas mais novas também servem para subir.", 13, Tema.TEXTO_SUAVE, Vector2(16, 202), c, Vector2(368, 40))
	for i in int(a.n):
		_vaga(c, Vector2(14 + i * 126, 256), 120, time[i] if i < time.size() else null, a)
	var pr := DesafioMes.problemas(jogador, time, a)
	if TorreSemFim.folego(jogador) == 0:
		pr = ["Sem tentativas hoje. Elas voltam amanhã."]
	elif time.is_empty():
		pr = ["Nenhuma criatura sua cabe nesta regra agora."]
	if not pr.is_empty():
		_paragrafo(String(pr[0]), 14, Color("#ff9d8f"), Vector2(16, 392 if not a.has("objetivo") else 384), c, Vector2(368, 44))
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
