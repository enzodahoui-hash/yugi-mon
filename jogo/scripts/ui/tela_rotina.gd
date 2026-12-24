class_name TelaRotina
extends Control
## Rotina do Mago: o calendário de 7 dias com um Baú do Tesouro por dia (o sétimo é o do Grimório, com mais
## baús junto), a trilha dos 28 presentes, os 3 Desafios do Dia, o Baú do Dia e a Primeira Vitória do Dia.
## Resgatar já abre os baús (AberturaTesouro). Os baús ganhos jogando esperam no botão "Abrir baús".

signal mudou
signal chamar_rara  ## gastar os 7 selos num encontro com criatura rara

var jogador: Jogador
var aba := "hoje"  ## "hoje" ou "semana" (Meta da semana)
var abas := {}  # testes
var botoes_meta: Array = []  # testes
var painel_espirito: Control
var t_agora := -1  # testes fixam a hora; -1 = relógio do computador
var btn_resgatar: Button  # testes
var btn_abrir: Button  # testes
var abertura: AberturaTesouro  # testes
var _tempo := 0.0
var _vivos: Array = []  # desenhos que mudam a cada quadro (brilhos dos cartões)
var _rng := RandomNumberGenerator.new()
var _lbl_relogio: Label
var _ceu: Control


func agora() -> int:
	return t_agora if t_agora >= 0 else Rotina.agora()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _process(dt: float) -> void:
	_tempo += dt
	for v in _vivos:
		if is_instance_valid(v):
			v.queue_redraw()
	if is_instance_valid(_ceu):
		_ceu.queue_redraw()
	if is_instance_valid(_lbl_relogio) and int(_tempo * 2) % 2 == 0:
		_lbl_relogio.text = "Novos desafios e presente em %s" % _relogio(Rotina.falta_para_amanha(agora()))


static func _relogio(s: int) -> String:
	var h := int(s / 3600)
	var mi := int((s % 3600) / 60)
	return "%dh %02dmin" % [h, mi] if h > 0 else "%d min" % maxi(mi, 1)


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	_vivos = []
	btn_resgatar = null
	btn_abrir = null
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var ceu := Control.new()  # estrelinhas que piscam
	ceu.size = Vector2(1280, 720)
	ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ceu.draw.connect(func():
		var r := RandomNumberGenerator.new()
		r.seed = 99
		for i in 70:
			var p := Vector2(r.randf() * 1280, r.randf() * 720)
			var a := 0.25 + 0.35 * sin(_tempo * (0.8 + r.randf() * 1.5) + i)
			ceu.draw_circle(p, 1.0 + r.randf() * 1.2, Color(0.85, 0.8, 1.0, a)))
	add_child(ceu)
	_ceu = ceu
	_montar_topo()
	_montar_abas()
	_lbl_relogio = null
	if aba == "semana":
		_montar_semana()
		return
	_montar_calendario()
	_montar_trilha()
	_montar_desafios()
	_montar_vitoria()


func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)


# ---------------------------------------------------------------- topo

func _montar_topo() -> void:
	var h := HBoxContainer.new()
	h.position = Vector2(40, 22)
	h.add_theme_constant_override("separation", 14)
	add_child(h)
	h.add_child(Tema.icone_item("calendario_rotina", 56))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(Tema.label("Rotina do Mago", 34, Tema.OURO, true))
	# baús guardados (dos desafios, da sequência de vitórias, das conquistas...)
	var n := Tesouros.total(jogador)
	btn_abrir = Tema.botao("Abrir baús  ×%d" % n if n > 0 else "Nenhum baú guardado", abrir_guardados, n > 0)
	btn_abrir.disabled = n == 0
	btn_abrir.position = Vector2(646, 26)
	btn_abrir.custom_minimum_size = Vector2(270, 52)
	add_child(btn_abrir)
	if n > 0:
		var lista := Tesouros.guardados(jogador)
		for i in lista.size():
			var ic := Tema.icone_item(String(lista[i][0]), 34)
			ic.position = Vector2(6 + i * 13, 9) if lista.size() > 3 else Vector2(8 + i * 24, 9)
			ic.size = Vector2(34, 34)
			btn_abrir.add_child(ic)
		btn_abrir.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# sequência à direita
	var seq := Rotina.sequencia(jogador, agora())
	var p := PanelContainer.new()
	p.position = Vector2(930, 14)
	p.custom_minimum_size = Vector2(310, 0)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a1630", 0.95), 14, Color("#ff9a3c"), 2, 8))
	add_child(p)
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 10)
	p.add_child(hs)
	var chama := Tema.icone_item("chama_sequencia", 52)
	if seq == 0:
		chama.modulate = Color(0.45, 0.45, 0.5)
	hs.add_child(chama)
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", -2)
	hs.add_child(vs)
	vs.add_child(Tema.label("Sequência: %d dia%s" % [seq, "" if seq == 1 else "s"], 22, Color("#ffcf7a") if seq > 0 else Tema.TEXTO_SUAVE, true))
	vs.add_child(Tema.label("Recorde %d  ·  1 dia de folga não quebra" % int(Rotina.estado(jogador).recorde), 12, Tema.TEXTO_SUAVE))
	var sem := Rotina.semanas(jogador, agora())
	if sem > 0:
		vs.add_child(Tema.label("Semana %d: +%d%% de Aço em todo baú" % [sem + 1, roundi((Rotina.mult_semana(jogador, agora()) - 1.0) * 100)], 12, Tema.BOM))


# ---------------------------------------------------------------- abas e meta da semana

func _montar_abas() -> void:
	abas = {}
	var x := 382.0
	for a in [["hoje", "Hoje", 84.0], ["semana", "Meta da semana", 164.0]]:
		var pend: bool = a[0] == "semana" and MetaSemana.pendente(jogador, agora())
		var b := Tema.botao(String(a[1]) + ("  !" if pend else ""), func():
			aba = String(a[0])
			_montar(), aba == a[0])
		b.position = Vector2(x, 30)
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(float(a[2]), 44)
		b.set_deferred("size", Vector2(float(a[2]), 44))
		add_child(b)
		abas[a[0]] = b
		x += float(a[2]) + 8


func _tx(s: String, tam: int, c: Color, p: Vector2, larg: float, pai: Control, forte := false, meio := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if meio:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_deferred("size", Vector2(larg, tam + 9))
	pai.add_child(l)
	return l


func _montar_semana() -> void:
	botoes_meta = []
	var t := agora()
	var e := MetaSemana.estado(jogador, t)
	var guardada := MetaSemana.tem_guardada(jogador, t)
	var niveis := MetaSemana.niveis(jogador, t)
	var pode := MetaSemana.pode_escolher(jogador, t)
	var dias := 6 - Eventos.dia_da_semana(t)
	var aviso := "Cumpra as metas e, no domingo, escolha 1 dos 3 prêmios. Falta%s %d dia%s." % ["m" if dias > 1 else "", dias, "" if dias == 1 else "s"]
	if guardada:
		aviso = "Você tem um prêmio de uma semana passada guardado. Escolha 1 dos 3."
	elif bool(e.escolheu):
		aviso = "Prêmio desta semana escolhido. As metas novas chegam na segunda-feira."
	elif pode:
		aviso = "É hora de escolher: 1 dos 3 prêmios. Sem pressa, ele não some."
	elif dias == 0:
		aviso = "Hoje é domingo: cumpra 1 meta para abrir um prêmio."
	_tx(aviso, 17, Tema.OURO if pode else Tema.TEXTO, Vector2(40, 102), 1200, self, true)
	for i in 3:
		_trilha_da_semana(i, int(niveis[i]), pode, guardada, e)
	_montar_selos(e)


func _trilha_da_semana(i: int, nivel: int, pode: bool, guardada: bool, e: Dictionary) -> void:
	var tr: Dictionary = MetaSemana.trilhas()[i]
	var cor := Color(String(tr.cor))
	var c := Panel.new()
	c.position = Vector2(40 + i * 404, 134)
	c.size = Vector2(392, 392)
	c.add_theme_stylebox_override("panel", Tema.caixa(Color("#171230").lerp(cor, 0.07), 14, cor if nivel > 0 else cor.darkened(0.45), 2, 0))
	add_child(c)
	var ic := Tema.icone_item(String(tr.icone), 40)
	ic.position = Vector2(14, 10)
	ic.size = Vector2(40, 40)
	c.add_child(ic)
	_tx(String(tr.nome), 22, cor.lightened(0.3), Vector2(64, 12), 200, c, true)
	_tx("%d de 3" % nivel, 18, Tema.TEXTO, Vector2(290, 16), 90, c, true)
	for k in 3:
		var m := MetaSemana.meta(tr.metas[k], e)
		var v := MetaSemana.progresso(jogador, tr.metas[k], e)
		var ok := v >= int(m.alvo)
		var y := 60.0 + k * 52
		_tx(String(m.texto), 16, Tema.BOM if ok else Tema.TEXTO, Vector2(16, y), 270, c)
		_tx("feito ✓" if ok else "%s / %s" % [Rotina.milhar(v), Rotina.milhar(int(m.alvo))], 14, Tema.BOM if ok else Tema.TEXTO_SUAVE, Vector2(286, y + 1), 96, c)
		for barra in [[360.0, Color(1, 1, 1, 0.1)], [360.0 * v / float(m.alvo), Tema.BOM if ok else cor]]:
			if float(barra[0]) >= 8.0:
				var b := Panel.new()
				b.position = Vector2(16, y + 29)
				b.size = Vector2(float(barra[0]), 8)
				b.add_theme_stylebox_override("panel", Tema.caixa(barra[1], 4, Color(0, 0, 0, 0), 0, 0))
				c.add_child(b)
	_tx("Prêmio pelas metas feitas", 14, Tema.TEXTO_SUAVE, Vector2(16, 218), 360, c)
	for n in [1, 2, 3]:
		var on: bool = n == nivel
		var l := Panel.new()
		l.position = Vector2(12, 242 + (n - 1) * 33)
		l.size = Vector2(368, 30)
		l.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a2210") if on else Color("#100c22"), 8, Tema.OURO if on else Color(1, 1, 1, 0.1), 2 if on else 1, 0))
		c.add_child(l)
		_tx("%d" % n, 15, Tema.OURO if on else Tema.TEXTO_SUAVE, Vector2(10, 4), 20, l, true)
		_tx(MetaSemana.texto_premio(MetaSemana.premio(jogador, i, n)), 14, Tema.TEXTO if on else Tema.TEXTO_SUAVE, Vector2(30, 5), 332, l, on)
	var livre := pode and nivel > 0
	var txt := "Escolher este" if livre else ("Escolha no domingo" if nivel > 0 and not bool(e.escolheu) else ("Semana encerrada" if bool(e.escolheu) else "Cumpra 1 meta"))
	var bt := Tema.botao(txt, func(): _escolher_meta(i), livre)
	bt.disabled = not livre
	bt.position = Vector2(12, 344)
	bt.custom_minimum_size = Vector2(368, 40)
	c.add_child(bt)
	botoes_meta.append(bt)


func _montar_selos(e: Dictionary) -> void:
	var c := Panel.new()
	c.position = Vector2(40, 538)
	c.size = Vector2(1060, 104)
	c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 0))
	add_child(c)
	var total := int(MetaSemana.cfg().selos)
	var n := int(e.selos)
	_tx("Selos: %d de %d" % [n, total], 19, Tema.OURO, Vector2(16, 12), 200, c, true)
	_tx("1 por dia com um Desafio", 13, Tema.TEXTO_SUAVE, Vector2(16, 42), 220, c)
	_tx("feito. Pode pular dias.", 13, Tema.TEXTO_SUAVE, Vector2(16, 60), 220, c)
	for k in total:
		var s := Panel.new()
		s.position = Vector2(240 + k * 74, 20)
		s.size = Vector2(64, 64)
		s.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a2210") if k < n else Color("#100c22"), 32, Tema.OURO if k < n else Color(1, 1, 1, 0.16), 2, 0))
		c.add_child(s)
		if k < n:
			var ic := Tema.icone_item("desafio_diario", 40)
			ic.position = Vector2(12, 12)
			ic.size = Vector2(40, 40)
			s.add_child(ic)
		else:
			_tx(str(k + 1), 20, Color(1, 1, 1, 0.3), Vector2(0, 17), 64, s, true, true)
	var b := Tema.botao("Chamar criatura rara" if n >= total else "7 selos: criatura rara", func(): chamar_rara.emit(), n >= total)
	b.disabled = n < total
	b.position = Vector2(780, 27)
	b.custom_minimum_size = Vector2(264, 50)
	c.add_child(b)
	botoes_meta.append(b)


func _escolher_meta(i: int, espirito := "") -> void:
	var t := agora()
	var itens := MetaSemana.premio(jogador, i, int(MetaSemana.niveis(jogador, t)[i]))
	if MetaSemana.pede_espirito(itens) and espirito == "":
		_perguntar_espirito(i)
		return
	var ganhos := MetaSemana.escolher(jogador, i, t, espirito)
	if ganhos.is_empty():
		return
	Som.efeito("conquista")
	mudou.emit()
	_montar()
	var txt := MetaSemana.texto_premio(ganhos.map(func(it): return ["escolha_raro", 1] if String(it[0]) == "escolha_raro" else it))
	if espirito != "":
		txt = txt.replace("Espírito Raro à escolha", String(Espiritos.dados(espirito).nome))
	var l := _tx("Você ganhou: " + txt, 18, Tema.BOM, Vector2(40, 650), 1060, self, true)
	l.name = "ganho_meta"


func _perguntar_espirito(i: int) -> void:
	painel_espirito = Control.new()
	painel_espirito.size = Vector2(1280, 720)
	add_child(painel_espirito)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.06, 0.82)
	f.size = Vector2(1280, 720)
	painel_espirito.add_child(f)
	var p := Panel.new()
	p.position = Vector2(250, 160)
	p.size = Vector2(780, 390)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Color("#5ab4ff"), 2, 0))
	painel_espirito.add_child(p)
	_tx("Escolha 1 Espírito Raro", 26, Tema.OURO, Vector2(0, 16), 780, p, true, true)
	var ops := MetaSemana.espiritos_da_escolha(jogador, agora())
	for k in ops.size():
		var d := Espiritos.dados(String(ops[k]))
		var c := Panel.new()
		c.position = Vector2(24 + k * 247, 62)
		c.size = Vector2(238, 254)
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#100c22"), 12, Color("#5ab4ff", 0.6), 1, 0))
		p.add_child(c)
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = load("res://arte/criaturas/espirito_%s.png" % ops[k])
		tr.position = Vector2(59, 6)
		tr.set_deferred("size", Vector2(120, 112))
		c.add_child(tr)
		_tx(String(d.nome), 18, Tema.TEXTO, Vector2(0, 118), 238, c, true, true)
		var ef := Tema.label("\n".join(Espiritos.textos_efeitos(String(ops[k]), 1)), 13, Tema.TEXTO_SUAVE)
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ef.position = Vector2(10, 144)
		ef.set_deferred("size", Vector2(218, 58))
		c.add_child(ef)
		var b := Tema.botao("Quero este", func(): _escolher_meta(i, String(ops[k])), true)
		b.position = Vector2(14, 206)
		b.custom_minimum_size = Vector2(210, 40)
		b.name = "quero_%d" % k
		c.add_child(b)
	var v := Tema.botao("Voltar", func():
		painel_espirito.queue_free()
		painel_espirito = null)
	v.position = Vector2(290, 332)
	v.custom_minimum_size = Vector2(200, 42)
	p.add_child(v)


# ---------------------------------------------------------------- calendário

func _montar_calendario() -> void:
	var hoje := Rotina.casa_hoje(jogador, agora())
	var pode := Rotina.presente_disponivel(jogador, agora())
	for i in 7:
		var estado := "futuro"
		if i < hoje or (i == hoje and not pode):
			estado = "pego"
		elif i == hoje:
			estado = "hoje"
		elif i == hoje + 1 and not pode:
			estado = "amanha"
		var c := _cartao(i, estado)
		c.position = Vector2(40 + i * 148, 98)
		add_child(c)


## O Baú do Tesouro mais valioso de uma lista de prêmios.
static func _melhor_bau(itens: Array) -> String:
	var melhor := ""
	for it in itens:
		if Tesouros.eh(String(it[0])) and Tesouros.ORDEM.find(String(it[0])) > Tesouros.ORDEM.find(melhor):
			melhor = String(it[0])
	return melhor


func _cartao(i: int, estado: String) -> Control:
	var grande := bool(Rotina.cfg().presente[i].get("grande", false))
	var itens := Rotina.itens_da_casa(jogador, i, agora())
	var melhor := _melhor_bau(itens)
	var cor := Color(String(Tesouros.info(melhor).get("cor", "#b58cff")))
	var raiz := Control.new()
	raiz.size = Vector2(312 if grande else 140, 232)
	var p := Panel.new()
	p.size = raiz.size
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.05 if estado == "pego" else 0.16), 14,
		Tema.OURO if estado == "hoje" else (Color(cor, 0.35) if estado == "pego" else cor), 4 if estado == "hoje" else 2, 0))
	raiz.add_child(p)
	var meio := Vector2(raiz.size.x * 0.5, (86 if estado == "hoje" else 92) if grande else 84)
	if estado != "pego":  # raios e faíscas atrás do baú: mais fortes no de hoje e no Dia 7
		var luz := Control.new()
		luz.size = raiz.size
		luz.clip_contents = true
		luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var forca := 1.0 if estado == "hoje" or grande else 0.45
		luz.draw.connect(func():
			for k in 10:
				var a := _tempo * 0.35 * forca + TAU * k / 10.0
				luz.draw_colored_polygon(PackedVector2Array([meio, meio + Vector2.from_angle(a - 0.12) * 240, meio + Vector2.from_angle(a + 0.12) * 240]), Color(cor, 0.09 * forca))
			for k in 4:
				luz.draw_circle(meio, (54.0 + (16.0 if grande else 0.0)) * (1.0 - k * 0.2) * (1.0 + 0.06 * sin(_tempo * 3.0)), Color(cor, 0.09 * forca))
			var rr := RandomNumberGenerator.new()
			rr.seed = i + 11
			for k in (22 if grande else 9):  # faíscas que sobem
				var vel := 0.25 + rr.randf() * 0.4
				var fase := fposmod(_tempo * vel + rr.randf(), 1.0)
				luz.draw_circle(Vector2(raiz.size.x * rr.randf(), 172 - 160 * fase), 1.2 + rr.randf() * 1.8, Color(cor.lerp(Color.WHITE, 0.5), sin(fase * PI) * 0.9 * forca)))
		raiz.add_child(luz)
		_vivos.append(luz)
	if estado == "hoje":
		var halo := Control.new()
		halo.size = raiz.size
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.draw.connect(func():
			var a := 0.4 + 0.3 * sin(_tempo * 4.0)
			for k in 4:
				halo.draw_rect(Rect2(Vector2(-3 - k * 3, -3 - k * 3), raiz.size + Vector2(6 + k * 6, 6 + k * 6)), Color(Tema.OURO, a * (0.6 - k * 0.14)), false, 3.0))
		raiz.add_child(halo)
		_vivos.append(halo)
	var dia := _linha("DIA %d" % (i + 1) if not grande else "DIA 7  ·  MEGA BAÚ", 15 if not grande else 18, Tema.OURO if estado == "hoje" or grande else Tema.TEXTO, 6, raiz)
	# os baús: o melhor no centro e na frente, os outros dos lados
	var baus: Array = []
	var outros: Array = []
	for it in itens:
		if Tesouros.eh(String(it[0])):
			baus.append(String(it[0]))
		else:
			outros.append(it)
	var lado := [84, 88, 94, 98, 102, 104, 150][i] as int
	var lugares := [Vector2.ZERO, Vector2(-96, 14), Vector2(96, 14)] if grande else [Vector2.ZERO, Vector2(38, 24)]
	for k in range(baus.size() - 1, -1, -1):
		var l := lado if k == 0 else roundi(lado * (0.62 if grande else 0.52))
		var ic := Tema.icone_item(String(baus[k]), l)
		ic.size = Vector2(l, l)
		ic.position = meio + lugares[mini(k, lugares.size() - 1)] - ic.size * 0.5
		if baus.size() > 1 and not grande and k == 0:
			ic.position.x -= 8
		if estado == "pego":
			ic.modulate = Color(0.45, 0.45, 0.55, 0.7)
		raiz.add_child(ic)
	for k in outros.size():
		var ic := Tema.icone_item(Rotina.icone_item(String(outros[k][0])), 40 if grande else 34)
		var ls := 40.0 if grande else 34.0
		ic.size = Vector2(ls, ls)
		ic.position = Vector2(raiz.size.x - ls - 8 - k * (ls + 2), (116 if estado == "hoje" else 128) if grande else 26)
		if estado == "pego":
			ic.modulate = Color(0.45, 0.45, 0.55, 0.7)
		raiz.add_child(ic)
	# o Aço garantido em destaque
	var fraco := estado == "pego"
	_linha("+%s Aço" % Rotina.milhar(Tesouros.aco_minimo(jogador, itens, agora())), 26 if grande else 18, Color("#6d8a96") if fraco else Color("#a8ecff"), (150 if estado == "hoje" else 162) if grande else 136, raiz)
	if not grande:
		var n := 0
		for b in baus:
			n += int(Tesouros.info(b).premios)
		_linha("ou mais, e %d prêmio%s" % [n, "" if n == 1 else "s"], 11, Tema.TEXTO_SUAVE, 159, raiz)
	match estado:
		"hoje":
			btn_resgatar = Tema.botao("ABRIR!", _resgatar, true)
			btn_resgatar.size = Vector2(raiz.size.x - 20, 42)
			btn_resgatar.custom_minimum_size = btn_resgatar.size
			btn_resgatar.position = Vector2(10, 183)
			raiz.add_child(btn_resgatar)
		"pego":
			_linha("✓  Pego", 16, Tema.BOM, 190, raiz)
		"amanha":
			_linha("Amanhã!", 16, Tema.OURO, 190, raiz)
		_:
			_linha("3 baús, 1 Ovo Épico e sorte de lendário" if grande else String(Tesouros.info(melhor).get("nome", "")), 13, cor.lightened(0.35), 194, raiz)
	dia.move_to_front()
	return raiz


func _linha(s: String, tam: int, c: Color, y: float, pai: Control) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(2, y)
	l.size = Vector2(pai.size.x - 4, tam + 8)
	l.set_deferred("size", l.custom_minimum_size + Vector2(pai.size.x - 4, tam + 8))  # letra menor só reduz o mínimo no quadro seguinte
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _resgatar() -> void:
	var r := Rotina.resgatar_presente(jogador, agora())
	if r.is_empty():
		return
	var tit := "Presente do Dia %d  ·  sequência de %d dia%s" % [int(r.casa) + 1, int(r.sequencia), "" if int(r.sequencia) == 1 else "s"]
	if bool(r.recorde) and int(r.sequencia) > 1:
		tit += "  ·  novo recorde!"
	var itens: Array = r.itens.duplicate()
	if not (r.trilha as Dictionary).is_empty():
		tit += "  ·  trilha: presente %d!" % int(r.trilha.dia)
		itens.append_array(r.trilha.itens)
	_abrir(itens, tit)


## Abre tudo o que está guardado na mochila.
func abrir_guardados() -> void:
	_abrir(Tesouros.guardados(jogador), "Baús guardados")


## Abre os Baús do Tesouro de uma lista [[item, qtd]] (o resto entra no resumo) e mostra a animação.
func _abrir(itens: Array, tit: String) -> void:
	if is_instance_valid(abertura):
		return
	_rng.randomize()
	var fila: Array = []
	var extras: Array = []
	for it in itens:
		if Tesouros.eh(String(it[0])):
			for k in int(it[1]):
				var r := Tesouros.abrir(jogador, String(it[0]), _rng, agora())
				if not r.is_empty():
					fila.append(r)
		else:
			extras.append(it)
	fila.sort_custom(func(a, b): return Tesouros.ORDEM.find(a.tipo) < Tesouros.ORDEM.find(b.tipo))  # o melhor por último
	if fila.is_empty() and extras.is_empty():
		return
	mudou.emit()  # salva já: o que saiu não se perde se o jogo fechar na animação
	mostrar_abertura(fila, extras, tit)


func mostrar_abertura(fila: Array, extras: Array, tit: String) -> void:
	abertura = AberturaTesouro.new()
	abertura.fila = fila
	abertura.extras = extras
	abertura.titulo = tit
	add_child(abertura)
	abertura.terminou.connect(func():
		abertura.queue_free()
		_montar())


# ---------------------------------------------------------------- trilha dos 28 presentes

func _montar_trilha() -> void:
	var pos := Rotina.trilha_pos(jogador)
	var t := Tema.label("Trilha dos 28 presentes", 17, Tema.TEXTO, true)
	t.position = Vector2(40, 340)
	add_child(t)
	var s := Tema.label("%d de 28  ·  faltar um dia não apaga" % pos, 13, Tema.TEXTO_SUAVE)
	s.position = Vector2(258, 344)
	add_child(s)
	var trilha := Control.new()
	trilha.position = Vector2(40, 366)
	trilha.size = Vector2(1200, 74)
	trilha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trilha.draw.connect(func():
		var w := 1200.0
		trilha.draw_style_box(Tema.caixa(Color("#0d0a1c"), 7, Tema.BORDA, 1, 0), Rect2(0, 30, w, 14))
		if pos > 0:
			trilha.draw_style_box(Tema.caixa(Tema.OURO, 6, Color(0, 0, 0, 0), 0, 0), Rect2(1, 31, w * pos / 28.0, 12))
			var x := w * pos / 28.0
			trilha.draw_circle(Vector2(x, 37), 9.0 + 2.0 * sin(_tempo * 4.0), Color(1, 0.95, 0.6, 0.5))
			trilha.draw_circle(Vector2(x, 37), 5.0, Color.WHITE)
		for k in range(1, 28):
			if k % 7 != 0:
				trilha.draw_circle(Vector2(w * k / 28.0, 37), 2.0, Color(0, 0, 0, 0.5) if k <= pos else Color(1, 1, 1, 0.25)))
	add_child(trilha)
	_vivos.append(trilha)
	for m in Rotina.cfg().trilha:
		var itens: Array = m.itens
		var cor := Color(String(Tesouros.info(_melhor_bau(itens)).get("cor", "#b58cff")))
		var larg := 58.0 + (itens.size() - 1) * 40.0
		var p := Panel.new()
		p.size = Vector2(larg, 62)
		p.position = Vector2(minf(1200.0 * int(m.dia) / 28.0 - larg * 0.5, 1200.0 - larg), 6)
		p.tooltip_text = "Presente %d: %s" % [int(m.dia), Rotina.texto_itens(itens)]
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.2), 12, cor, 2, 0))
		trilha.add_child(p)
		for k in itens.size():
			var ic := Tema.icone_item(Rotina.icone_item(String(itens[k][0])), 46)
			ic.size = Vector2(46, 46)
			ic.position = Vector2(6 + k * 40, 3)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(ic)
			if int(itens[k][1]) > 1:
				var q := Tema.label("×%d" % int(itens[k][1]), 13, Tema.OURO, true)
				q.position = Vector2(30 + k * 40, 26)
				q.add_theme_constant_override("outline_size", 5)
				q.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
				p.add_child(q)
		var n := Tema.label("%d" % int(m.dia), 12, cor.lightened(0.4), true)
		n.position = Vector2(0, 43)
		n.size = Vector2(larg, 18)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(n)


# ---------------------------------------------------------------- desafios

func _montar_desafios() -> void:
	var t := Tema.label("Desafios de hoje", 20, Tema.TEXTO, true)
	t.position = Vector2(40, 446)
	add_child(t)
	_lbl_relogio = Tema.label("", 14, Tema.TEXTO_SUAVE)
	_lbl_relogio.position = Vector2(214, 451)
	add_child(_lbl_relogio)
	var lista := Rotina.desafios(jogador, agora())
	for i in lista.size():
		var d: Dictionary = lista[i]
		var feito := bool(d.feito)
		var p := Panel.new()
		p.position = Vector2(40 + i * 296, 478)
		p.size = Vector2(286, 140)
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#16261c") if feito else Tema.PAINEL, 12, Tema.BOM if feito else Tema.BORDA, 2, 0))
		add_child(p)
		var tx := Tema.label(Rotina.texto_desafio(d), 17, Tema.TEXTO, true)
		tx.position = Vector2(14, 8)
		tx.size = Vector2(260, 24)
		p.add_child(tx)
		var prog := Rotina.progresso(jogador, d)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.add_theme_stylebox_override("background", Tema.caixa(Color("#0d0a1c"), 6, Tema.BORDA, 1, 0))
		barra.add_theme_stylebox_override("fill", Tema.caixa(Tema.BOM if feito else Tema.OURO, 6, Color(0, 0, 0, 0), 0, 0))
		barra.max_value = int(d.alvo)
		barra.value = prog
		barra.position = Vector2(14, 42)
		barra.custom_minimum_size = Vector2(176, 14)
		barra.set_deferred("size", Vector2(176, 14))
		p.add_child(barra)
		var q := Tema.label("%d / %d" % [prog, int(d.alvo)] if not feito else "Feito! ✓", 14, Tema.BOM if feito else Tema.TEXTO_SUAVE)
		q.position = Vector2(198, 37)
		p.add_child(q)
		var x := 12.0
		for it in Rotina.premio_desafio(d):
			var bau := Tesouros.eh(String(it[0]))
			var l := 56.0 if bau else 34.0
			var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), int(l))
			ic.size = Vector2(l, l)
			ic.position = Vector2(x, 96 - l * 0.5)
			if feito:
				ic.modulate = Color(1, 1, 1, 0.5)
			p.add_child(ic)
			x += l + 3
			if not bau:
				var n := Tema.label("%s" % Rotina.milhar(int(it[1])), 17, Tema.OURO, true)
				n.position = Vector2(x, 84)
				p.add_child(n)
				x += 22.0 + 10.0 * maxi(1, str(int(it[1])).length())
			else:
				x += 8
	# Baú do Dia
	var feitos := Rotina.feitos(jogador, agora())
	var total := lista.size()
	var completo := bool(Rotina.estado(jogador).desafios.get("completo", false))
	var premio := Rotina.premio_completo(jogador, agora())
	var cor := Color(String(Tesouros.info(_melhor_bau(premio)).get("cor", "#b58cff")))
	var pb := Panel.new()
	pb.position = Vector2(928, 450)
	pb.size = Vector2(312, 200)
	pb.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.16), 14, Tema.OURO if completo else cor, 2, 0))
	add_child(pb)
	_linha("Baú do Dia", 20, Tema.OURO, 6, pb)
	var larg := 0.0
	for k in premio.size():
		larg += 96.0 if k == 0 else 66.0
	var x := (312.0 - larg) * 0.5
	for k in premio.size():
		var l := 96.0 if k == 0 else 66.0
		var ic := Tema.icone_item(Rotina.icone_item(String(premio[k][0])), int(l))
		ic.size = Vector2(l, l)
		ic.position = Vector2(x, 84 - l * 0.5 + (10 if k > 0 else 0))
		if completo:
			ic.modulate = Color(1, 1, 1, 0.45)
		pb.add_child(ic)
		x += l
	_linha("+%s Aço ou mais" % Rotina.milhar(Tesouros.aco_minimo(jogador, premio, agora())), 16, Color("#a8ecff"), 130, pb)
	var bolas := ""
	for k in total:
		bolas += ("●" if k < feitos else "○") + (" " if k < total - 1 else "")
	_linha("Ganho hoje! ✓" if completo else "%s   faça os %d desafios" % [bolas, total], 15, Tema.BOM if completo else Tema.TEXTO_SUAVE, 162, pb)


# ---------------------------------------------------------------- primeira vitória

func _montar_vitoria() -> void:
	var livre := Rotina.vitoria_disponivel(jogador, agora())
	var pv: Dictionary = Rotina.cfg().primeira_vitoria
	var p := PanelContainer.new()
	p.position = Vector2(40, 628)
	p.custom_minimum_size = Vector2(878, 64)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a2210") if livre else Tema.PAINEL, 12, Tema.OURO if livre else Tema.BORDA, 2, 8))
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	for id in ["vitoria_dia"] + pv.get("itens", []).map(func(it): return Rotina.icone_item(String(it[0]))):
		var ic := Tema.icone_item(id, 46)
		if not livre:
			ic.modulate = Color(0.5, 0.5, 0.55)
		h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	v.add_child(Tema.label("Primeira vitória do dia", 17, Tema.OURO if livre else Tema.TEXTO_SUAVE, true))
	v.add_child(Tema.label("A próxima vitória dá Pó Arcano e Aço Negro ×%d, e mais %s!" % [int(pv.mult), Rotina.texto_itens(pv.get("itens", []))] if livre else "Já usada hoje. Volta amanhã.", 14, Tema.TEXTO if livre else Tema.TEXTO_SUAVE))
