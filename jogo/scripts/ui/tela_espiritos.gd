class_name TelaEspiritos
extends Control
## Tela dos Espíritos (Fase N, briefing 4.4): o espírito escolhido grande no pedestal, os efeitos à esquerda,
## os espaços equipados e a grade de todos os espíritos à direita (os que faltam aparecem em sombra).

signal mudou

var jogador: Jogador
var sel := ""
var filtro := ""  # "" = todos, ou uma raridade
var _arte: TextureRect
var _tempo := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	if sel == "":
		sel = String(jogador.espiritos_equipados[0]) if not jogador.espiritos_equipados.is_empty() else (String(jogador.espiritos.keys()[0]) if not jogador.espiritos.is_empty() else String(Espiritos.lista()[0].id))
	_montar()


func _process(dt: float) -> void:
	_tempo += dt
	if is_instance_valid(_arte):
		_arte.position.y = 150 + sin(_tempo * 1.6) * 8.0


static func arte(id: String) -> Texture2D:
	var p := "res://arte/criaturas/espirito_%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null


func _montar() -> void:
	for c in get_children():
		c.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	if ResourceLoader.exists("res://arte/reinos/espiritos_fundo.png"):
		var f := TextureRect.new()
		f.texture = load("res://arte/reinos/espiritos_fundo.png")
		f.size = Vector2(1280, 720)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.modulate = Color(0.55, 0.55, 0.7)
		add_child(f)
	_montar_topo()
	_montar_pedestal()
	_montar_lista()


func _montar_topo() -> void:
	var t := Tema.label("Espíritos", 30, Tema.OURO, true)
	t.position = Vector2(28, 14)
	add_child(t)
	var bp := Espiritos.bonus_poder(jogador)
	var r := Tema.label("Essência Arcana %d   ·   Pó Espiritual %d   ·   Poder Espiritual %s (+%d%% no time)" % [
		jogador.inventario.essencia_arcana, jogador.inventario.quantidade("po_espiritual"),
		_milhar(Espiritos.poder(jogador)), roundi(bp * 100)], 17, Tema.TEXTO, true)
	r.position = Vector2(250, 22)
	add_child(r)


func _milhar(n: int) -> String:
	var s := str(n)
	return s if n < 1000 else "%s.%s" % [s.substr(0, s.length() - 3), s.substr(s.length() - 3)]


func _montar_pedestal() -> void:
	var d := Espiritos.dados(sel)
	var tem := jogador.espiritos.has(sel)
	var est := Espiritos.estrelas(jogador, sel)
	var cor := Espiritos.cor(sel)
	# nome, raridade e estrelas
	var nome := Tema.label(String(d.nome) if tem else "???", 28, cor, true)
	nome.position = Vector2(300, 66)
	nome.size = Vector2(520, 40)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(nome)
	var sub := Tema.label("%s   %s" % [Espiritos.raridade(sel).nome, ("★".repeat(est) + "☆".repeat(5 - est)) if tem else ""], 18, cor, true)
	sub.position = Vector2(300, 104)
	sub.size = Vector2(520, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	# pedestal e o espírito flutuando
	if ResourceLoader.exists("res://arte/mapa/espiritos_pedestal.png"):
		var ped := TextureRect.new()
		ped.texture = load("res://arte/mapa/espiritos_pedestal.png")
		ped.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ped.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ped.position = Vector2(410, 420)
		ped.size = Vector2(300, 160)
		ped.modulate = Color(1, 1, 1) if tem else Color(0.6, 0.6, 0.7)
		add_child(ped)
	_arte = TextureRect.new()
	_arte.texture = arte(sel)
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arte.position = Vector2(400, 150)
	_arte.size = Vector2(320, 300)
	if not tem:
		_arte.modulate = Color(0, 0, 0, 0.85)
	add_child(_arte)
	# efeitos à esquerda
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.88), 14, Color(cor, 0.8), 2, 12))
	caixa.position = Vector2(24, 150)
	caixa.custom_minimum_size = Vector2(340, 0)
	add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	caixa.add_child(v)
	v.add_child(Tema.label("Efeitos" + (" (%d★)" % est if tem else " (1★)"), 18, Tema.OURO, true))
	for tx in Espiritos.textos_efeitos(sel, maxi(1, est)):
		var l := Tema.label("• " + tx, 15, Tema.TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(310, 0)
		v.add_child(l)
	if tem and est < 5:
		v.add_child(Tema.label("Na próxima estrela (%d★):" % (est + 1), 15, Tema.TEXTO_SUAVE))
		for tx in Espiritos.textos_efeitos(sel, est + 1):
			var l := Tema.label("  " + tx, 14, Tema.BOM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(310, 0)
			v.add_child(l)
	if not tem:
		var o := Tema.label("Ainda não encontrado. Básicos: totens, vitórias e mineração (Pedra Azul ou acima). Raros, épicos e lendários: raids de 3, 4 e 5 estrelas.", 14, Tema.TEXTO_SUAVE)
		o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		o.custom_minimum_size = Vector2(310, 0)
		v.add_child(o)
	# botões embaixo do pedestal
	if tem:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.position = Vector2(330, 596)
		add_child(hb)
		var c := Espiritos.custo_estrela(jogador, sel)
		var bf: Button
		if c.is_empty():
			bf = Tema.botao("Fortalecer (máximo)", func(): pass)
			bf.disabled = true
		else:
			bf = Tema.botao("Fortalecer · %d Essência + %d Pó" % [c.essencia, c.po], func(): _fortalecer())
			bf.disabled = jogador.inventario.essencia_arcana < int(c.essencia) or jogador.inventario.quantidade("po_espiritual") < int(c.po)
		hb.add_child(bf)
		if sel in jogador.espiritos_equipados:
			hb.add_child(Tema.botao("Remover", func(): _remover()))
		else:
			var be := Tema.botao("Equipar", func(): _equipar(), true)
			var motivo := Espiritos.pode_equipar(jogador, sel)
			be.disabled = motivo != ""
			be.tooltip_text = motivo
			hb.add_child(be)
			if motivo != "":
				var av := Tema.label(motivo, 14, Tema.RUIM)
				av.position = Vector2(330, 644)
				add_child(av)


func _montar_lista() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.92), 16, Tema.BORDA, 2, 12))
	p.position = Vector2(846, 62)
	p.size = Vector2(414, 592)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Tema.label("Equipados (%d de %d espaços)" % [jogador.espiritos_equipados.size(), Espiritos.espacos(jogador)], 16, Tema.OURO, true))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	v.add_child(slots)
	for i in 6:
		var s := PanelContainer.new()
		s.custom_minimum_size = Vector2(58, 58)
		var aberto := i < Espiritos.espacos(jogador)
		var id := String(jogador.espiritos_equipados[i]) if i < jogador.espiritos_equipados.size() else ""
		s.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 29, Espiritos.cor(id) if id != "" else Tema.BORDA, 2, 2))
		if id != "":
			var tr := TextureRect.new()
			tr.texture = arte(id)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s.add_child(tr)
		else:
			var l := Tema.label("" if aberto else "🔒%d" % Espiritos.nivel_do_espaco(i), 12, Tema.TEXTO_SUAVE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			s.add_child(l)
		s.tooltip_text = "Abre no nível %d do mago" % Espiritos.nivel_do_espaco(i) if not aberto else ""
		slots.add_child(s)
	var filtros := HBoxContainer.new()
	filtros.add_theme_constant_override("separation", 4)
	v.add_child(filtros)
	for f in ["", "incomum", "raro", "epico", "lendario"]:
		var nome: String = "Todos" if f == "" else String(Espiritos.cfg().raridades[f].nome)
		var b := Tema.botao(nome, func():
			filtro = f
			_montar())
		b.add_theme_font_size_override("font_size", 13)
		if f == filtro:
			b.add_theme_color_override("font_color", Tema.OURO)
		filtros.add_child(b)
	var donos := 0
	for e in Espiritos.lista():
		if jogador.espiritos.has(String(e.id)):
			donos += 1
	v.add_child(Tema.label("Coleção: %d de %d" % [donos, Espiritos.lista().size()], 14, Tema.TEXTO_SUAVE))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(390, 400)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol.add_child(g)
	for rar in Espiritos.ORDEM:
		if filtro != "" and filtro != rar:
			continue
		for e in Espiritos.lista():
			if String(e.raridade) == rar:
				g.add_child(_carta(String(e.id)))


func _carta(id: String) -> Control:
	var tem := jogador.espiritos.has(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(90, 104)
	b.focus_mode = Control.FOCUS_NONE
	var cor := Espiritos.cor(id)
	var borda := Tema.OURO if id == sel else (cor if tem else Color(cor, 0.35))
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2, 10, borda, 3 if id == sel else 2, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f72"), 10, Tema.OURO, 2, 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), 10, Tema.OURO, 2, 4))
	b.pressed.connect(func():
		sel = id
		_montar())
	var tr := TextureRect.new()
	tr.texture = arte(id)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(8, 4)
	tr.size = Vector2(74, 74)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not tem:
		tr.modulate = Color(0, 0, 0, 0.8)
	b.add_child(tr)
	var txt := ("★".repeat(Espiritos.estrelas(jogador, id)) + (" ●" if id in jogador.espiritos_equipados else "")) if tem else "?"
	var l := Tema.label(txt, 13, cor if tem else Tema.TEXTO_SUAVE, true)
	l.position = Vector2(0, 78)
	l.size = Vector2(90, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.tooltip_text = String(Espiritos.dados(id).nome) if tem else "Ainda não encontrado"
	return b


func _fortalecer() -> void:
	if Espiritos.fortalecer(jogador, sel) == "":
		mudou.emit()
	_montar()


func _equipar() -> void:
	if Espiritos.equipar(jogador, sel) == "":
		mudou.emit()
	_montar()


func _remover() -> void:
	Espiritos.remover(jogador, sel)
	mudou.emit()
	_montar()
