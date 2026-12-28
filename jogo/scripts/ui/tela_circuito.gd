class_name TelaCircuito
extends Control
## Circuito dos Magos: sua divisão, a tabela dos 20 magos, a liga da semana, os 5 rivais da série e o prêmio por vitórias.

signal duelar(choque: bool)  # só vale ao começar a série: depois ela segue no mesmo jeito
signal trocar_time

var jogador: Jogador
var resultado := {}  ## o duelo que acabou agora (Circuito.registrar), para mostrar os pontos e o prêmio
var t_agora := -1  # testes
var btn_duelar: Button  # testes
var btn_time: Button  # testes
var btn_classico: Button  # só antes de começar a série
var _lado: Panel
var _ver_divisoes := false


func _agora() -> int:
	return t_agora if t_agora >= 0 else Circuito.agora()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = size
	add_child(fundo)
	var e := Circuito.estado(jogador, _agora())
	_topo()
	_divisao(e)
	_semanas()
	_serie(e)
	_premios(e)
	_direita(e)


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg: float, forte := false, meio := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	if meio:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_deferred("size", Vector2(larg, tam + 9))
	pai.add_child(l)
	return l


func _caixa(p: Vector2, t: Vector2, cor: Color, borda: Color, larg := 1) -> Panel:
	var c := Panel.new()
	c.position = p
	c.size = t
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel", Tema.caixa(cor, 14, borda, larg, 0))
	add_child(c)
	return c


func _icone(id: String, p: Vector2, tam: int, pai: Control) -> Control:
	var i := Tema.icone_item(id, tam)
	i.position = p
	i.size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(i)
	return i


func _topo() -> void:
	_txt("Circuito dos Magos", 32, Tema.OURO, Vector2(28, 10), self, 420, true)
	var dias := 7 - Eventos.dia_da_semana(_agora()) + 7 * (4 - Circuito.semana(_agora()))
	_txt("Temporada %d, acaba em %d dia%s  ·  a tabela fecha no domingo à noite" % [Circuito.temporada(_agora()), dias, "" if dias == 1 else "s"], 15, Tema.TEXTO_SUAVE, Vector2(28, 50), self, 700)


func _divisao(e: Dictionary) -> void:
	var d := int(e.div)
	var inf := Circuito.info(d)
	var cor := Color(String(inf.cor))
	var tb: Dictionary = Circuito.cfg().tabela
	var pos := Circuito.posicao_agora(jogador, _agora())
	var c := _caixa(Vector2(28, 84), Vector2(300, 408), Color("#171230").lerp(cor, 0.1), cor, 2)
	_icone("circuito_" + String(inf.id), Vector2(84, 8), 132, c)
	_txt("Divisão " + String(inf.nome), 26, cor.lightened(0.3), Vector2(0, 142), c, 300, true, true)
	_txt("%dº lugar" % pos, 34, Tema.OURO if pos <= int(tb.sobem) else (Color("#ff9d8f") if pos > int(tb.magos) - int(tb.descem) else Tema.TEXTO), Vector2(0, 178), c, 300, true, true)
	_txt("%d pontos nesta semana" % int(e.pts), 15, Tema.TEXTO, Vector2(0, 224), c, 300, false, true)
	_txt(_recado(e, pos), 14, Tema.TEXTO_SUAVE, Vector2(0, 247), c, 300, false, true)
	var perde := int(Circuito.cfg().derrota[d])
	_txt("Vitória +%d a +30" % int(Circuito.cfg().vitoria), 15, Tema.BOM, Vector2(0, 282), c, 300, true, true)
	_txt("Derrota −%d" % perde if perde > 0 else "Derrota não tira pontos aqui", 15, Color("#ff9d8f") if perde > 0 else Tema.TEXTO_SUAVE, Vector2(0, 304), c, 300, true, true)
	_txt("Quem você vence perde %d pontos." % int(tb.tira), 13, Tema.TEXTO_SUAVE, Vector2(0, 330), c, 300, false, true)
	_txt("Sobem os %d primeiros, descem os %d últimos." % [int(tb.sobem), int(tb.descem)], 13, Tema.TEXTO_SUAVE, Vector2(0, 350), c, 300, false, true)
	_txt("O 1º lugar sobe duas divisões.", 13, Tema.TEXTO_SUAVE, Vector2(0, 370), c, 300, false, true)


## Quanto falta para a zona de subir, ou para sair da de descer.
func _recado(e: Dictionary, pos: int) -> String:
	var tb: Dictionary = Circuito.cfg().tabela
	var l := Circuito.tabela_agora(jogador, _agora())
	if int(e.lutas_sem) == 0:
		return "Duele para entrar na disputa da semana."
	if pos <= int(tb.sobem):
		return "Você está subindo de divisão!" if int(e.div) < 6 else "Você está entre os melhores!"
	var faixa: int = int(tb.sobem) - 1 if pos <= int(tb.magos) - int(tb.descem) else int(tb.magos) - int(tb.descem) - 1
	var falta := int(l[faixa].pts) - int(e.pts) + 1
	return "Faltam %d pontos para %s." % [falta, "subir" if faixa < 10 else "não descer"]


func _semanas() -> void:
	var x := 344.0
	var hoje := Circuito.semana(_agora())
	for k in 5:
		var inf := Runas.info(String(Circuito.cfg().regras[k]))
		var agora := k == hoje
		var cor := Color(String(inf.cor))
		var c := _caixa(Vector2(x, 84), Vector2(116, 74), Color("#171230").lerp(cor, 0.22 if agora else 0.03), cor if agora else Color(1, 1, 1, 0.13), 2 if agora else 1)
		c.modulate.a = 1.0 if k >= hoje else 0.45
		_txt("esta semana" if agora else "semana %d" % (k + 1), 12, Tema.OURO if agora else Tema.TEXTO_SUAVE, Vector2(0, 5), c, 116, agora, true)
		_txt(String(inf.curto), 17, cor.lightened(0.3), Vector2(0, 23), c, 116, true, true)
		_txt("até %s" % Rotina.milhar(int(inf.teto)) if int(inf.teto) > 0 else "sem limite", 13, Tema.TEXTO, Vector2(0, 48), c, 116, false, true)
		x += 122


func _serie(e: Dictionary) -> void:
	var c := _caixa(Vector2(344, 168), Vector2(604, 324), Color("#171230"), Color("#6a58b0"), 2)
	var s: Dictionary = e.serie
	var fim: bool = resultado.get("fim", false)
	var mostra: Dictionary = resultado.serie if fim else s
	var liga := Runas.info(String(mostra.get("liga", Circuito.liga(_agora()))))
	if resultado.is_empty():
		_txt("Série em andamento" if not s.is_empty() else "Nova série de 5 duelos", 20, Tema.OURO, Vector2(18, 10), c, 380, true)
	else:
		var p := int(resultado.pontos)
		_txt(("Vitória! " if resultado.venceu else "Derrota. ") + ("%+d pontos" % p if p != 0 else ("Nenhum ponto perdido" if resultado.vale else "Série extra, sem pontos")), 20, Tema.BOM if resultado.venceu else Color("#ff9d8f"), Vector2(18, 10), c, 380, true)
		if int(resultado.pos) != int(resultado.pos_antes):
			var sobe := int(resultado.pos) < int(resultado.pos_antes)
			_txt("%dº → %dº lugar" % [int(resultado.pos_antes), int(resultado.pos)], 18, Tema.OURO if sobe else Color("#ff9d8f"), Vector2(420, 11), c, 180, true)
	_txt(("Choque de Magos · " if bool(mostra.get("choque", false)) else ("Duelo clássico · " if not mostra.is_empty() else "")) + "%s · %s" % [liga.nome, "até %s de PM" % Rotina.milhar(int(liga.teto)) if int(liga.teto) > 0 else "sem limite"], 14, Color(String(liga.cor)).lightened(0.25), Vector2(18, 38), c, 400)
	var res: Array = mostra.get("res", [])
	for k in 5:
		_rival(c, Vector2(18 + k * 115, 64), String(mostra.rivais[k]) if not mostra.is_empty() else "", res[k] if k < res.size() else null, not fim and not s.is_empty() and k == res.size(), k)
	var y := 196.0
	if fim:
		var it: Array = resultado.itens
		_txt("Série encerrada: %d de 5 vitórias" % int(resultado.vitorias), 18, Tema.TEXTO, Vector2(0, y), c, 604, true, true)
		_txt("+" + Rotina.texto_itens(it) if not it.is_empty() else "As %d séries com prêmio de hoje já foram. Esta foi só treino." % int(Circuito.cfg().series_por_dia), 16, Tema.OURO if not it.is_empty() else Tema.TEXTO_SUAVE, Vector2(0, y + 26), c, 604, true, true)
	elif not s.is_empty():
		var id := String(s.rivais[res.size()])
		var est := Rivais.estilo(id)
		var placar := Rivais.texto_placar(jogador, id)
		_txt("Próximo: %s  ·  estilo %s" % [Rivais.info(id).nome, est.nome], 17, Tema.TEXTO, Vector2(18, y), c, 570, true)
		var dica := "%s%s." % [String(est.texto)[0].to_upper(), String(est.texto).substr(1)]
		if bool(s.get("choque", false)):
			dica = "Manias que você já percebeu: %d de %d. Cada duelo mostra mais uma." % [DueloChoque.manias_vistas(jogador, id), (DueloChoque.mago(id).manias as Array).size()]
		_txt(dica, 14, Tema.TEXTO_SUAVE, Vector2(18, y + 25), c, 570)
		_txt(placar + "." if placar != "" else "Vocês nunca duelaram.", 14, Color("#8fd0ff"), Vector2(18, y + 45), c, 570)
	else:
		_txt("Quatro magos e, no fim, um professor ou campeão. Você luta quando quiser:", 14, Tema.TEXTO_SUAVE, Vector2(18, y), c, 570)
		_txt("a série fica guardada. Hoje ainda %s com prêmio." % ("há 1 série" if Circuito.series_restantes(jogador, _agora()) == 1 else ("há %d séries" % Circuito.series_restantes(jogador, _agora()) if Circuito.series_restantes(jogador, _agora()) > 0 else "dá para jogar por pontos, mas não há mais séries")), 14, Tema.TEXTO_SUAVE, Vector2(18, y + 21), c, 570)
	var time := jogador.time()
	var liga_id := String(s.get("liga", Circuito.liga(_agora())))
	var fora := Circuito.barrados(time, liga_id)
	if not fora.is_empty():
		_txt(" ".join(fora), 14, Color("#ff9d8f"), Vector2(18, 262), c, 570, true)
	var nova := s.is_empty()  # a série inteira segue o jeito escolhido no começo
	btn_duelar = Tema.botao("Série em Choque" if nova else "Duelo %d de 5" % (res.size() + 1), func(): duelar.emit(nova or bool(s.get("choque", false))), true)
	btn_duelar.position = Vector2(344 + 18, 168 + 270 + (12 if not fora.is_empty() else 0))
	btn_duelar.custom_minimum_size = Vector2(196 if nova else 300, 46 if fora.is_empty() else 38)
	btn_duelar.disabled = not fora.is_empty() or time.is_empty()
	add_child(btn_duelar)
	if nova:
		btn_classico = Tema.botao("Série clássica", func(): duelar.emit(false))
		btn_classico.position = Vector2(344 + 224, btn_duelar.position.y)
		btn_classico.custom_minimum_size = Vector2(178, btn_duelar.custom_minimum_size.y)
		btn_classico.disabled = btn_duelar.disabled
		add_child(btn_classico)
	btn_time = Tema.botao("Trocar o time", func(): trocar_time.emit())
	btn_time.position = Vector2(344 + (412 if nova else 330), btn_duelar.position.y)
	btn_time.custom_minimum_size = Vector2(174 if nova else 256, btn_duelar.custom_minimum_size.y)
	add_child(btn_time)


func _rival(c: Panel, p: Vector2, id: String, res, vez: bool, k: int) -> void:
	var cx := Panel.new()
	cx.position = p
	cx.size = Vector2(108, 122)
	var borda := Tema.OURO if vez else (Tema.BOM if res == true else (Color("#ff7a6a") if res == false else Color(1, 1, 1, 0.14)))
	cx.add_theme_stylebox_override("panel", Tema.caixa(Color("#100c22"), 10, borda, 2 if vez or res != null else 1, 0))
	c.add_child(cx)
	var nome := "?"
	if id != "":
		var inf := Rivais.info(id)
		nome = String(inf.nome)
		var tex := Retratos.rosto(Retratos.id_de(nome), "perdeu" if res == true else ("venceu" if res == false else "neutro"))
		var pixel := tex == null
		if pixel:
			tex = Retratos.do_boneco(String(inf.get("sprite", "")))
		if tex:
			var tr := TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.texture = tex
			tr.position = Vector2(19, 6)
			tr.set_deferred("size", Vector2(70, 70))
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
			tr.modulate = Color(0.5, 0.5, 0.6) if res != null else Color.WHITE
			cx.add_child(tr)
	else:
		_txt("?", 38, Color(1, 1, 1, 0.25), Vector2(0, 14), cx, 108, true, true)
	var partes := nome.split(" ") if id != "" else PackedStringArray(["duelo %d" % (k + 1)])
	_txt(partes[-1] if partes[0].begins_with("Campe") or partes[0].begins_with("Prof") else partes[0], 14, Tema.TEXTO, Vector2(0, 77), cx, 108, true, true)
	var rot := "último" if k == 4 else ""
	if res != null:
		rot = "vitória" if res else "derrota"
	elif vez:
		rot = "agora"
	_txt(rot, 13, borda if borda.a > 0.5 else Tema.TEXTO_SUAVE, Vector2(0, 97), cx, 108, false, true)


func _premios(e: Dictionary) -> void:
	var c := _caixa(Vector2(28, 504), Vector2(920, 150), Color("#171230"), Color(1, 1, 1, 0.13))
	var rest := Circuito.series_restantes(jogador, _agora())
	_txt("Prêmio da série, pelo número de vitórias", 17, Tema.OURO, Vector2(16, 8), c, 440, true)
	_txt("Hoje restam %d de %d séries com prêmio" % [rest, int(Circuito.cfg().series_por_dia)], 14, Tema.TEXTO_SUAVE, Vector2(600, 10), c, 304)
	var v := Circuito.vitorias(resultado.serie) if resultado.get("fim", false) else Circuito.vitorias(e.serie)
	for k in 6:
		var cel := Panel.new()
		cel.position = Vector2(14 + k * 150, 38)
		cel.size = Vector2(142, 100)
		var on: bool = k == v and (not (e.serie as Dictionary).is_empty() or resultado.get("fim", false))
		cel.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a2210") if on else Color("#100c22"), 10, Tema.OURO if on else Color(1, 1, 1, 0.12), 2 if on else 1, 0))
		c.add_child(cel)
		_txt("%d vitória%s" % [k, "" if k == 1 else "s"], 14, Tema.TEXTO, Vector2(0, 5), cel, 142, true, true)
		var itens: Array = Circuito.cfg().premios[k]
		_icone("aco_negro", Vector2(50, 27) if itens.size() == 1 else Vector2(20, 27), 42, cel)
		if itens.size() > 1:
			_icone(String(itens[1][0]), Vector2(74, 24), 48, cel)
		_txt("%s de Aço" % Rotina.milhar(int(itens[0][1])), 14, Color("#a8ecff"), Vector2(0, 73), cel, 142, true, true)


## A tabela da semana ou a escada das divisões: dois botões em cima trocam uma pela outra.
func _direita(e: Dictionary) -> void:
	if is_instance_valid(_lado):
		_lado.queue_free()
	var c := _caixa(Vector2(964, 84), Vector2(288, 570), Color("#171230"), Color(1, 1, 1, 0.13))
	_lado = c
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in 2:
		var b := Tema.botao(["Tabela", "Divisões"][k], func():
			_ver_divisoes = k == 1
			_direita(e))
		b.position = Vector2(8 + k * 138, 6)
		b.custom_minimum_size = Vector2(134, 32)
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = _ver_divisoes == (k == 1)
		c.add_child(b)
	if _ver_divisoes:
		_escada(e, c)
	else:
		_tabela(c)


func _tabela(c: Panel) -> void:
	var tb: Dictionary = Circuito.cfg().tabela
	var l := Circuito.tabela_agora(jogador, _agora())
	for i in l.size():
		var eu: bool = String(l[i].id) == ""
		var sobe := i < int(tb.sobem)
		var desce := i >= int(tb.magos) - int(tb.descem)
		var cor := Tema.BOM if sobe else (Color("#ff7a6a") if desce else Color(1, 1, 1, 0.5))
		var linha := Panel.new()
		linha.position = Vector2(8, 46 + i * 26)
		linha.size = Vector2(272, 24)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_theme_stylebox_override("panel", Tema.caixa(Color("#3a2e10") if eu else Color("#100c22").lerp(cor, 0.1 if sobe or desce else 0.0), 6, Tema.OURO if eu else Color(1, 1, 1, 0.06), 1, 0))
		c.add_child(linha)
		_txt("%d" % (i + 1), 14, cor, Vector2(2, 1), linha, 26, true, true)
		_txt(String(l[i].nome) + ("  (você)" if eu else ""), 14, Tema.OURO if eu else Tema.TEXTO, Vector2(32, 1), linha, 176, eu)
		var p := _txt(Rotina.milhar(int(l[i].pts)), 14, Tema.TEXTO, Vector2(204, 1), linha, 60, eu)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _escada(e: Dictionary, c: Panel) -> void:
	var atual := int(e.div)
	var tem: Array = (e.get("premios", []) as Array).map(func(x): return int(x))
	for k in 7:
		var d := 6 - k
		var inf := Circuito.info(d)
		var cor := Color(String(inf.cor))
		var l := Panel.new()
		l.position = Vector2(10, 44 + k * 75)
		l.size = Vector2(268, 69)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_stylebox_override("panel", Tema.caixa(Color("#100c22").lerp(cor, 0.2 if d == atual else 0.0), 10, cor if d == atual else Color(1, 1, 1, 0.1), 2 if d == atual else 1, 0))
		c.add_child(l)
		_icone("circuito_" + String(inf.id), Vector2(6, 5), 58, l)
		_txt(String(inf.nome) + ("  ·  você" if d == atual else ""), 17, cor.lightened(0.3), Vector2(74, 4), l, 190, true)
		_txt("“%s”%s" % [Circuito.texto_titulo(jogador, d), "  ✓" if d in Circuito.titulos(jogador) else ""], 13, Tema.TEXTO, Vector2(74, 26), l, 190)
		_txt(", ".join(inf.premios) + ("  ✓" if d in tem else ""), 12, Tema.BOM if d in tem else Tema.TEXTO_SUAVE, Vector2(74, 45), l, 190)
