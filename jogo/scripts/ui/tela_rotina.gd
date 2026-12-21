class_name TelaRotina
extends Control
## Rotina do Mago: o calendário do Presente do Dia (7 casas, a sétima é o baú), a sequência de dias,
## os 3 Desafios do Dia com barra de progresso e o Baú do Dia, e a Primeira Vitória do Dia.
## Ao resgatar o presente, uma festa no centro da tela mostra o que veio.

signal mudou

var jogador: Jogador
var t_agora := -1  # testes fixam a hora; -1 = relógio do computador
var btn_resgatar: Button  # testes
var _tempo := 0.0
var _cartao_hoje: Control
var _festa: Control
var _festa_t := -1.0
var _festa_dados := {}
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
	if is_instance_valid(_cartao_hoje):
		_cartao_hoje.queue_redraw()
	if is_instance_valid(_ceu):
		_ceu.queue_redraw()
	if is_instance_valid(_lbl_relogio) and int(_tempo * 2) % 2 == 0:
		_lbl_relogio.text = "Novos desafios e presente em %s" % _relogio(Rotina.falta_para_amanha(agora()))
	if _festa_t >= 0.0:
		_festa_t += dt
		if is_instance_valid(_festa):
			_festa.queue_redraw()
		if _festa_t > 3.4:
			_fechar_festa()


static func _relogio(s: int) -> String:
	var h := int(s / 3600)
	var mi := int((s % 3600) / 60)
	return "%dh %02dmin" % [h, mi] if h > 0 else "%d min" % maxi(mi, 1)


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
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
	_montar_calendario()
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
	h.add_child(Tema.icone_item("calendario_rotina", 60))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(Tema.label("Rotina do Mago", 34, Tema.OURO, true))
	v.add_child(Tema.label("Volte todo dia: o presente cresce com a sequência e os desafios mudam à meia-noite.", 15, Tema.TEXTO_SUAVE))
	# sequência à direita
	var seq := Rotina.sequencia(jogador, agora())
	var p := PanelContainer.new()
	p.position = Vector2(930, 20)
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
		vs.add_child(Tema.label("Semana %d: +%d%% nos presentes" % [sem + 1, roundi((Rotina.mult_semana(jogador, agora()) - 1.0) * 100)], 12, Tema.BOM))


# ---------------------------------------------------------------- calendário

func _montar_calendario() -> void:
	var t := Tema.label("Presente do Dia", 22, Tema.TEXTO, true)
	t.position = Vector2(40, 104)
	add_child(t)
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
		c.position = Vector2(40 + i * 172, 140)
		add_child(c)


func _cartao(i: int, estado: String) -> Control:
	var grande := bool(Rotina.cfg().presente[i].get("grande", false))
	var raiz := Control.new()
	raiz.size = Vector2(160, 196)
	var cor_borda := Tema.BORDA
	var cor_fundo := Tema.PAINEL
	if estado == "hoje":
		cor_borda = Tema.OURO
		cor_fundo = Color("#3a2c12")
	elif estado == "pego":
		cor_fundo = Color("#18142c")
	elif grande:
		cor_borda = Color("#b58cff")
		cor_fundo = Color("#2a1f4a")
	if estado == "hoje":
		_cartao_hoje = raiz
		raiz.draw.connect(func():  # brilho pulsando em volta do cartão de hoje
			var a := 0.35 + 0.25 * sin(_tempo * 4.0)
			for k in 4:
				raiz.draw_rect(Rect2(Vector2(-4 - k * 3, -4 - k * 3), raiz.size + Vector2(8 + k * 6, 8 + k * 6)), Color(Tema.OURO, a * (0.5 - k * 0.11)), false, 3.0))
	var p := PanelContainer.new()
	p.size = raiz.size
	p.add_theme_stylebox_override("panel", Tema.caixa(cor_fundo, 14, cor_borda, 3 if estado == "hoje" or grande else 2, 8))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var dia := Tema.label("DIA %d" % (i + 1), 15, Tema.OURO if estado == "hoje" else Tema.TEXTO_SUAVE, true)
	dia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dia)
	var itens := Rotina.itens_da_casa(jogador, i, agora())
	var hi := HBoxContainer.new()
	hi.alignment = BoxContainer.ALIGNMENT_CENTER
	hi.add_theme_constant_override("separation", 2)
	for it in itens:
		hi.add_child(Tema.icone_item(Rotina.icone_item(String(it[0])), 64 if itens.size() == 1 else 46))
	v.add_child(hi)
	var txt := Tema.label(Rotina.texto_itens(itens), 12, Tema.TEXTO)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(136, 34)
	v.add_child(txt)
	match estado:
		"hoje":
			btn_resgatar = Tema.botao("Resgatar!", _resgatar, true)
			btn_resgatar.custom_minimum_size = Vector2(0, 34)
			v.add_child(btn_resgatar)
		"pego":
			var ok := Tema.label("✓  Pego", 15, Tema.BOM, true)
			ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ok)
			hi.modulate = Color(1, 1, 1, 0.45)
			txt.modulate = Color(1, 1, 1, 0.5)
		"amanha":
			var am := Tema.label("Amanhã", 14, Tema.OURO)
			am.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(am)
		_:
			var fu := Tema.label("Baú!" if grande else " ", 14, Color("#d7c2ff"), true)
			fu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(fu)
	return raiz


func _resgatar() -> void:
	var r := Rotina.resgatar_presente(jogador, agora())
	if r.is_empty():
		return
	mudou.emit()
	_festa_dados = r
	_montar()
	_abrir_festa()
	Som.jingle("conquista_jingle")


# ---------------------------------------------------------------- festa do presente

func _abrir_festa() -> void:
	var fe := Control.new()
	_festa = fe
	fe.size = Vector2(1280, 720)
	fe.mouse_filter = Control.MOUSE_FILTER_STOP
	fe.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and _festa_t > 0.6:
			_fechar_festa())
	add_child(fe)
	_festa_t = 0.0
	var itens: Array = _festa_dados.itens
	fe.draw.connect(func():
		var t := maxf(_festa_t, 0.0) if _festa_t >= 0.0 else 3.4
		var c := Vector2(640, 300)
		fe.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.08, minf(t * 3.0, 0.82)))
		for k in 14:  # raios girando
			var a := t * 0.6 + TAU * k / 14.0
			var r := 520.0 * minf(t * 2.5, 1.0)
			fe.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.07) * r, c + Vector2.from_angle(a + 0.07) * r]), Color(1.0, 0.8, 0.3, 0.12))
		fe.draw_circle(c, 110.0 * minf(t * 3.0, 1.0), Color(1.0, 0.85, 0.4, 0.18))
		var rr := RandomNumberGenerator.new()
		rr.seed = 7
		for k in 40:  # faíscas que saem do centro
			var a := rr.randf() * TAU
			var vel := 160.0 + rr.randf() * 260.0
			var d := vel * minf(t, 1.6)
			var al := clampf(1.6 - t, 0.0, 1.0)
			fe.draw_circle(c + Vector2.from_angle(a) * d + Vector2(0, 60 * t * t), 2.0 + rr.randf() * 2.5, Color(1.0, 0.9 - rr.randf() * 0.3, 0.4, al)))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.size = Vector2(1280, 360)
	v.position = Vector2(0, 150)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fe.add_child(v)
	var hi := HBoxContainer.new()
	hi.alignment = BoxContainer.ALIGNMENT_CENTER
	hi.add_theme_constant_override("separation", 24)
	for it in itens:
		hi.add_child(Tema.icone_item(Rotina.icone_item(String(it[0])), 120))
	hi.pivot_offset = Vector2(640, 60)
	v.add_child(hi)
	var tit := Tema.label("Presente do Dia %d!" % (int(_festa_dados.casa) + 1), 34, Tema.OURO, true)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tit)
	var sub := Tema.label("+ " + Rotina.texto_itens(itens), 20, Tema.TEXTO, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var s := int(_festa_dados.sequencia)
	var txt_seq := "Sequência de %d dia%s!" % [s, "" if s == 1 else "s"]
	if bool(_festa_dados.get("recorde", false)) and s > 1:
		txt_seq += "  Novo recorde!"
	var seq := Tema.label(txt_seq, 20, Color("#ffb066"), true)
	seq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(seq)
	hi.scale = Vector2(0.2, 0.2)
	v.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 1.0, 0.3)
	tw.tween_property(hi, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fechar_festa() -> void:
	_festa_t = -1.0
	if is_instance_valid(_festa):
		var f := _festa
		var tw := create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.3)
		tw.tween_callback(f.queue_free)
	_festa = null


# ---------------------------------------------------------------- desafios

func _montar_desafios() -> void:
	var t := Tema.label("Desafios de hoje", 22, Tema.TEXTO, true)
	t.position = Vector2(40, 352)
	add_child(t)
	_lbl_relogio = Tema.label("", 14, Tema.TEXTO_SUAVE)
	_lbl_relogio.position = Vector2(290, 358)
	add_child(_lbl_relogio)
	var lista := Rotina.desafios(jogador, agora())
	for i in lista.size():
		var d: Dictionary = lista[i]
		var feito := bool(d.feito)
		var p := PanelContainer.new()
		p.position = Vector2(40, 390 + i * 82)
		p.custom_minimum_size = Vector2(800, 72)
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#16261c") if feito else Tema.PAINEL, 12, Tema.BOM if feito else Tema.BORDA, 2, 8))
		add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		p.add_child(h)
		h.add_child(Tema.icone_item("desafio_diario", 48))
		var vv := VBoxContainer.new()
		vv.add_theme_constant_override("separation", 4)
		vv.custom_minimum_size = Vector2(420, 0)
		h.add_child(vv)
		var prog := Rotina.progresso(jogador, d)
		vv.add_child(Tema.label(Rotina.texto_desafio(d), 18, Tema.TEXTO, true))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		vv.add_child(hb)
		var barra := ProgressBar.new()
		barra.custom_minimum_size = Vector2(320, 14)
		barra.show_percentage = false
		barra.max_value = int(d.alvo)
		barra.value = prog
		barra.add_theme_stylebox_override("background", Tema.caixa(Color("#0d0a1c"), 6, Tema.BORDA, 1, 0))
		barra.add_theme_stylebox_override("fill", Tema.caixa(Tema.BOM if feito else Tema.OURO, 6, Color(0, 0, 0, 0), 0, 0))
		hb.add_child(barra)
		hb.add_child(Tema.label("%d / %d" % [prog, int(d.alvo)], 14, Tema.BOM if feito else Tema.TEXTO_SUAVE))
		var hp := HBoxContainer.new()
		hp.add_theme_constant_override("separation", 6)
		hp.custom_minimum_size = Vector2(250, 0)
		h.add_child(hp)
		for it in Rotina.premio_desafio(d):
			hp.add_child(Tema.icone_item(Rotina.icone_item(String(it[0])), 34))
			hp.add_child(Tema.label("%d" % int(it[1]), 15, Tema.OURO))
		if feito:
			hp.add_child(Tema.label("  ✓", 24, Tema.BOM, true))
	# Baú do Dia
	var feitos := Rotina.feitos(jogador, agora())
	var total := lista.size()
	var completo := bool(Rotina.estado(jogador).desafios.get("completo", false))
	var pb := PanelContainer.new()
	pb.position = Vector2(864, 390)
	pb.custom_minimum_size = Vector2(376, 236)
	pb.add_theme_stylebox_override("panel", Tema.caixa(Color("#241a40"), 14, Tema.OURO if completo else Color("#b58cff"), 2, 10))
	add_child(pb)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	pb.add_child(vb)
	var tb := Tema.label("Baú do Dia", 22, Tema.OURO, true)
	tb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tb)
	var premio := Rotina.premio_completo(jogador)
	var hi := HBoxContainer.new()
	hi.alignment = BoxContainer.ALIGNMENT_CENTER
	for it in premio:
		var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), 76)
		if completo:
			ic.modulate = Color(1, 1, 1, 0.5)
		hi.add_child(ic)
	vb.add_child(hi)
	var tp := Tema.label(Rotina.texto_itens(premio), 14, Tema.TEXTO)
	tp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tp)
	var pontos := HBoxContainer.new()
	pontos.alignment = BoxContainer.ALIGNMENT_CENTER
	pontos.add_theme_constant_override("separation", 10)
	for k in total:
		var bolinha := Tema.label("●" if k < feitos else "○", 22, Tema.BOM if k < feitos else Tema.TEXTO_SUAVE, true)
		pontos.add_child(bolinha)
	vb.add_child(pontos)
	var est := Tema.label("Ganho hoje! ✓" if completo else "Complete os %d desafios (%d / %d)" % [total, feitos, total], 15, Tema.BOM if completo else Tema.TEXTO_SUAVE)
	est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(est)


# ---------------------------------------------------------------- primeira vitória

func _montar_vitoria() -> void:
	var livre := Rotina.vitoria_disponivel(jogador, agora())
	var p := PanelContainer.new()
	p.position = Vector2(40, 640)
	p.custom_minimum_size = Vector2(800, 56)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a2210") if livre else Tema.PAINEL, 12, Tema.OURO if livre else Tema.BORDA, 2, 6))
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var ic := Tema.icone_item("vitoria_dia", 42)
	if not livre:
		ic.modulate = Color(0.5, 0.5, 0.55)
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	v.add_child(Tema.label("Primeira vitória do dia", 17, Tema.OURO if livre else Tema.TEXTO_SUAVE, true))
	v.add_child(Tema.label("Disponível: a próxima vitória dá Pó Arcano e Aço Negro em dobro!" if livre else "Já usada hoje. Volta amanhã.", 13, Tema.TEXTO if livre else Tema.TEXTO_SUAVE))
