class_name TelaFesta
extends Control
## Tela da festa da época [F]: a árvore com as estrelas acesas, o presente do dia, os marcos, as 3 missões de hoje
## e a loja que troca Fichas. O presente só abre perto da árvore (o botão leva o mago até lá); o resto vale de
## qualquer lugar. Regras em core/festas.gd.

signal mudou
signal ir_ate_arvore
signal ir_missao(id: String)

var AZUL := Festas.cor("destaque")  # a cor da festa

var jogador: Jogador
var aba := "festa"  # "festa" ou "loja"
var perto := false
var tem_arvore := true
var btn_presente: Button  # testes
var btn_marcos: Array = []  # testes
var abertura: AberturaTesouro
var _tempo := 0.0
var _rng := RandomNumberGenerator.new()
var _palco: Control
var _ui := FestaUI.new(null)  # só pelo desenho da árvore
var _msg := ""
var _msg_ruim := false
var _rolagem := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_rng.randomize()
	Som.entrar(self, Som.existente(String(Festas.tema().get("musica", "festa_inverno"))))
	_montar()


func _process(dt: float) -> void:
	_tempo += dt
	if is_instance_valid(_palco):
		_palco.queue_redraw()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	btn_presente = null
	btn_marcos = []
	var fundo := ColorRect.new()
	fundo.color = Festas.cor("ceu1")
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.draw.connect(_desenhar_fundo)
	add_child(_palco)
	_montar_topo()
	if aba == "loja":
		_montar_loja()
	else:
		_montar_arvore()
		_montar_presente()
		_montar_missoes()
		_montar_marcos()
	call_deferred("_fechar_na_frente")


func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)
	if is_instance_valid(abertura) and not abertura.is_queued_for_deletion():
		move_child(abertura, -1)


func _desenhar_fundo() -> void:
	# céu em faixas, morros e o que cai do céu, conforme a festa
	var dia: bool = Festas.tema().is_empty() or String(Festas.tema().ar) != "neve"
	for i in 9:
		_palco.draw_rect(Rect2(0, i * 80, 1280, 80), Festas.cor("ceu1").lerp(Festas.cor("ceu2"), i / 8.0))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 0 if dia else 60:
		var p := Vector2(r.randf() * 1280, r.randf() * 420)
		_palco.draw_circle(p, 0.8 + r.randf() * 1.3, Color(1, 1, 1, 0.3 + 0.4 * absf(sin(_tempo * (0.5 + r.randf()) + i))))
	for camada in 2:
		var pts := PackedVector2Array([Vector2(0, 720)])
		for x in range(0, 1301, 20):
			pts.append(Vector2(x, 600 + camada * 42 + sin(x * 0.006 + camada * 2.2) * 26))
		pts.append(Vector2(1300, 720))
		_palco.draw_colored_polygon(pts, (Color("#4f9e57") if camada == 0 else Color("#6fbf62")) if dia else (Color("#8fb3e6") if camada == 0 else Color("#dcecff")))
	if dia:
		for i in 5:  # nuvens devagar
			var x := fposmod(i * 290.0 + _tempo * (6 + i), 1500.0) - 110.0
			for k in 4:
				_palco.draw_circle(Vector2(x + k * 34, 120 + (i * 83) % 260 - (k % 2) * 12), 30.0 - absf(k - 1.5) * 6, Color(1, 1, 1, 0.16))
		for i in 70:  # flores nos morros
			_palco.draw_circle(Vector2(r.randf() * 1280, 660 + r.randf() * 60), 3.0, [Color("#ffc62e"), Color("#f58cb8"), Color("#cdb0f6")][i % 3])
	if aba == "festa":
		_ui.desenhar_arvore(_palco, Vector2(224, 640), 1.32, Festas.estrelas(jogador), _tempo)
	if dia:
		FestaUI.petalas(_palco, Vector2(1280, 720), _tempo)
		return
	for i in 46:
		var h := absi(hash(Vector2i(i, 3)))
		var y := fposmod(float(h % 760) + _tempo * (24 + h % 30), 760.0) - 20.0
		var x := fposmod(float((h >> 8) % 1300) + sin(_tempo * 0.6 + i) * 22.0, 1300.0) - 10.0
		_palco.draw_rect(Rect2(x, y, 2 + h % 3, 2 + h % 3), Color(1, 1, 1, 0.55))


# ================================================================ topo

func _montar_topo() -> void:
	var f := Festas.info()
	if f.is_empty():
		return
	var t := Tema.label(String(f.nome), 32, Color.WHITE, true)
	t.position = Vector2(28, 12)
	add_child(t)
	var d := Festas.dias_restantes()
	var sub := "Dia %d  ·  %s" % [Festas.dia_da_festa(), "é o último dia!" if d == 1 else "faltam %d dias" % d]
	var esp := Festas.especial()
	if not esp.is_empty():
		sub += "  ·  Hoje: %s" % String(esp.nome)
	var s := Tema.label(sub, 16, AZUL)
	s.position = Vector2(30, 54)
	add_child(s)
	var hb := HBoxContainer.new()
	hb.position = Vector2(640, 20)
	hb.add_theme_constant_override("separation", 8)
	add_child(hb)
	for par in [["festa", Festas.texto("aba")], ["loja", "Loja da festa"]]:
		var chave := String(par[0])
		var b := Tema.botao(String(par[1]), func():
			aba = chave
			_msg = ""
			_rolagem = 0
			_montar(), aba == chave)
		b.custom_minimum_size = Vector2(172, 44)
		hb.add_child(b)
	var p := PanelContainer.new()
	p.position = Vector2(1046, 16)
	p.custom_minimum_size = Vector2(206, 52)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Festas.cor("botao"), 0.95), 26, Color("#ffd24a"), 2, 6))
	add_child(p)
	var hf := HBoxContainer.new()
	hf.alignment = BoxContainer.ALIGNMENT_CENTER
	hf.add_theme_constant_override("separation", 8)
	p.add_child(hf)
	hf.add_child(Tema.icone_item("ficha_festa", 36))
	hf.add_child(Tema.label("%s Fichas" % Rotina.milhar(Festas.fichas(jogador)), 19, Color("#ffe08a"), true))


func _painel(r: Rect2, borda := Festas.cor("borda")) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Festas.cor("painel"), 0.92), 16, borda, 2, 0))
	add_child(p)
	return p


func _rotulo(pai: Control, texto: String, tam: int, cor: Color, r: Rect2, centro := false, sombra := false) -> Label:
	var l := Tema.label(texto, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


# ================================================================ árvore, presente, missões e marcos

func _montar_arvore() -> void:
	var n := Festas.estrelas(jogador)
	var tot := Festas.total_estrelas()
	var p := _painel(Rect2(66, 650, 316, 50), Color("#ffd24a"))
	_rotulo(p, Festas.texto("acesas") % [mini(n, tot), tot] if n < tot else Festas.texto("todas"), 20, Color("#ffe08a"), Rect2(0, 10, 316, 30), true, true)


func _montar_presente() -> void:
	var disp := Festas.presente_disponivel(jogador)
	var p := _painel(Rect2(436, 88, 400, 250), Color("#ffd24a") if disp else Festas.cor("borda"))
	_rotulo(p, "Presente do dia", 21, Color.WHITE, Rect2(16, 10, 368, 28), true, true)
	if not disp:
		_rotulo(p, "O de hoje já foi aberto.", 17, Tema.TEXTO, Rect2(16, 92, 368, 26), true)
		var amanha: Array = (Festas.info().presentes as Array)[int(Festas.estado(jogador).presentes) % (Festas.info().presentes as Array).size()]
		if Festas.dias_restantes() > 1:
			_rotulo(p, "Amanhã: " + Festas.texto_itens(amanha), 15, AZUL, Rect2(24, 128, 352, 60), true)
		_rotulo(p, "Novo presente em %s" % TelaRotina._relogio(Rotina.falta_para_amanha(Festas.agora())), 14, Tema.TEXTO_SUAVE, Rect2(16, 204, 368, 22), true)
		return
	var itens := Festas.itens_do_presente(jogador)
	var lado := 58
	var passo := mini(92, int(368 / itens.size()))
	var x0 := 200 - passo * itens.size() / 2
	for i in itens.size():
		var ic := Tema.icone_item(Rotina.icone_item(String(itens[i][0])), lado)
		ic.position = Vector2(x0 + i * passo + (passo - lado) / 2, 48)
		ic.size = Vector2(lado, lado)
		ic.tooltip_text = Festas.nome_item(String(itens[i][0]))
		p.add_child(ic)
		_rotulo(p, "×%d" % int(itens[i][1]), 16, Color.WHITE, Rect2(x0 + i * passo, 108, passo, 22), true, true)
	_rotulo(p, Festas.texto_itens(itens) + " e " + Festas.texto("mais_um"), 14, AZUL, Rect2(20, 134, 360, 44), true)
	btn_presente = Tema.botao("Abrir presente" if perto else (Festas.texto("ir") if tem_arvore else Festas.texto("longe")), _abrir_presente, true)
	btn_presente.position = Vector2(436 + 60, 88 + 188)
	btn_presente.custom_minimum_size = Vector2(280, 48)
	btn_presente.disabled = not perto and not tem_arvore
	add_child(btn_presente)


func _abrir_presente() -> void:
	if not perto:
		ir_ate_arvore.emit()
		return
	var itens := Festas.abrir_presente(jogador)
	if itens.is_empty():
		return
	_entregar(itens, "Presente da festa")


## Mostra o que veio: baús abrem na hora com a animação da Rotina, o resto entra junto no resumo.
func _entregar(itens: Array, tit: String) -> void:
	var fila: Array = []
	var extras: Array = []
	for it in itens:
		if Tesouros.eh(String(it[0])):
			for k in int(it[1]):
				var r := Tesouros.abrir(jogador, String(it[0]), _rng, Rotina.agora())
				if not r.is_empty():
					fila.append(r)
		else:
			extras.append(it)
	fila.sort_custom(func(a, b): return Tesouros.ORDEM.find(a.tipo) < Tesouros.ORDEM.find(b.tipo))
	mudou.emit()  # salva já: nada se perde se o jogo fechar na animação
	abertura = AberturaTesouro.new()
	abertura.fila = fila
	abertura.extras = extras
	abertura.titulo = tit
	add_child(abertura)
	abertura.terminou.connect(func():
		abertura.queue_free()
		_montar())


func _montar_missoes() -> void:
	var lista := Festas.missoes(jogador)
	var p := _painel(Rect2(856, 88, 396, 390))
	_rotulo(p, "Missões de hoje", 21, Color.WHITE, Rect2(16, 10, 364, 28), true, true)
	var y := 46
	for ms in lista:
		var inf := Festas.info_missao(String(ms.id))
		var feito := bool(ms.feito)
		var c := Panel.new()
		c.position = Vector2(12, y)
		c.size = Vector2(372, 88)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#1b3a35") if feito else Festas.cor("cartao"), 12, Tema.BOM if feito else Festas.cor("cartao_borda"), 2, 0))
		p.add_child(c)
		var ic := Tema.icone_item(String(inf.icone), 52)
		ic.position = Vector2(10, 16)
		ic.size = Vector2(52, 52)
		c.add_child(ic)
		_rotulo(c, Festas.texto_missao(ms), 16, Color.WHITE, Rect2(74, 6, 288, 22), false, true)
		_rotulo(c, "Feita! +" + Festas.texto_itens(Festas.info().missoes.premio) if feito else String(inf.dica), 13, Tema.BOM if feito else Tema.TEXTO_SUAVE, Rect2(74, 30, 290, 22))
		var barra := ProgressBar.new()
		barra.position = Vector2(74, 62)
		barra.custom_minimum_size = Vector2(126, 12)
		barra.max_value = int(ms.alvo)
		barra.value = Festas.progresso(jogador, ms)
		barra.show_percentage = false
		c.add_child(barra)
		_rotulo(c, "%d / %d" % [Festas.progresso(jogador, ms), int(ms.alvo)], 13, Tema.TEXTO, Rect2(200, 58, 90, 20), true)
		if not feito:
			var mid := String(ms.id)
			var bi := Tema.botao("Ir", func(): ir_missao.emit(mid))
			bi.position = Vector2(856 + 12 + 302, 88 + y + 48)
			bi.custom_minimum_size = Vector2(62, 34)
			for e in ["normal", "hover", "pressed"]:  # margem curta: com a do tema ele passava da borda do cartão
				bi.add_theme_stylebox_override(e, Tema.caixa(Tema.PAINEL_2 if e == "normal" else Color("#3a2f72"), 10, Tema.OURO, 1, 3))
			bi.tooltip_text = "O mago sai andando até lá"
			add_child(bi)
		y += 94
	var completo := bool((Festas.estado(jogador).missoes as Dictionary).get("completo", false))
	_rotulo(p, "As 3 de hoje: +%s e %s%s" % [Festas.texto_itens(Festas.info().missoes.completo), Festas.texto("as_tres"), "  ✓" if completo else ""], 14, Tema.BOM if completo else Color("#ffe08a"), Rect2(16, y + 6, 364, 44), true)


func _montar_marcos() -> void:
	var p := _painel(Rect2(436, 494, 816, 158))
	var marcos: Array = Festas.info().marcos
	var prontos := Festas.marcos_prontos(jogador)
	var n := Festas.estrelas(jogador)
	var larg := 816.0 / marcos.size()
	for i in marcos.size():
		var mc: Dictionary = marcos[i]
		var pego := Festas._tem(Festas.estado(jogador).marcos, i)
		var pronto := i in prontos
		var x := i * larg
		var ic: Control
		var nome := ""
		if mc.has("traje"):
			ic = _icone_traje(String(mc.traje))
			nome = "Traje %s" % String(Dados.trajes.get(String(mc.traje), {}).get("nome", ""))
		else:
			ic = Tema.icone_item(Rotina.icone_item(String(mc.itens[0][0])), 60)
			nome = Festas.nome_item(String(mc.itens[0][0]))
		ic.position = Vector2(x + larg / 2 - 30, 34)
		ic.size = Vector2(60, 60)
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		ic.tooltip_text = ("Traje e " if mc.has("traje") else "") + Festas.texto_itens(mc.itens)
		if pego:
			ic.modulate = Color(0.5, 0.55, 0.7, 0.7)
		p.add_child(ic)
		_rotulo(p, Festas.texto("marco") % int(mc.estrelas), 15, Color("#ffe08a") if n >= int(mc.estrelas) else AZUL, Rect2(x, 8, larg, 22), true, true)
		if pronto:
			var idx := i
			var b := Tema.botao("Pegar", func(): _pegar_marco(idx), true)
			b.position = Vector2(436 + x + larg / 2 - 60, 494 + 104)
			b.custom_minimum_size = Vector2(120, 42)
			add_child(b)
			btn_marcos.append(b)
		else:
			_rotulo(p, "Pego ✓" if pego else nome, 14, Tema.BOM if pego else Tema.TEXTO, Rect2(x + 6, 102, larg - 12, 44), true)
	# o presente e as missões mandam na tela; esta linha só explica de onde vêm as estrelas
	var ex := _rotulo(self, Festas.texto("explica"), 15, Color.WHITE, Rect2(436, 352, 400, 60), true)
	ex.add_theme_constant_override("outline_size", 5)
	ex.add_theme_color_override("font_outline_color", Color(Festas.cor("painel"), 0.9))
	var bl := Tema.botao("Ver a loja da festa", func():
		aba = "loja"
		_montar())
	bl.position = Vector2(536, 420)
	bl.custom_minimum_size = Vector2(200, 44)
	add_child(bl)


func _icone_traje(id: String) -> TextureRect:
	var t := TextureRect.new()
	var tex: Texture2D = load("res://arte/mapa/traje_%s_%s.png" % [id, jogador.genero])
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, tex.get_width() / _quadros(tex).x, tex.get_height() / _quadros(tex).y)
	t.texture = at
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


static func _quadros(tex: Texture2D) -> Vector2:
	return Vector2(3, 4) if tex.get_width() % 3 == 0 else Vector2(4, 4)


func _pegar_marco(i: int) -> void:
	var r := Festas.pegar_marco(jogador, i)
	if r.is_empty():
		return
	var tit := ("Prêmio: " + Festas.texto("marco")) % int(Festas.info().marcos[i].estrelas)
	if String(r.traje) != "":
		var e := jogador.vestir_traje(String(r.traje))
		tit = "Traje %s: %s" % [String(Dados.trajes[r.traje].nome), "já está vestido!" if e == "" else "guardado no menu Visual."]
	_entregar(r.itens, tit)


# ================================================================ loja

func _montar_loja() -> void:
	var p := _painel(Rect2(28, 88, 1224, 562))
	_rotulo(p, "Os móveis só existem aqui e vão para o armazém da casa. No fim da festa, cada Ficha que sobrar vira %d de Aço Negro." % int(Festas.info().aco_por_ficha),
		15, AZUL, Rect2(20, 8, 1184, 24), true)
	var sc := ScrollContainer.new()
	sc.position = Vector2(44, 124)
	sc.size = Vector2(1200, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	sc.set_deferred("scroll_vertical", _rolagem)
	sc.get_v_scroll_bar().value_changed.connect(func(v): _rolagem = int(v))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	for o in Festas.info().loja:
		g.add_child(_cartao(o))
	var ms := _rotulo(self, _msg, 17, Tema.RUIM if _msg_ruim else Tema.BOM, Rect2(40, 668, 1040, 28), true, true)
	ms.add_theme_constant_override("outline_size", 6)
	ms.add_theme_color_override("font_outline_color", Festas.cor("ceu1"))


func _cartao(o: Dictionary) -> Control:
	var movel := o.has("movel")
	var id := Festas.id_oferta(o)
	var resta := int(o.limite) - Festas.comprados(jogador, o)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(290, 116)
	p.add_theme_stylebox_override("panel", Tema.caixa(Festas.cor("cartao") if not movel else Color("#2a2358"), 12, Festas.cor("cartao_borda") if not movel else Color("#7a5fc0"), 2, 5))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var ic: Control
	if movel:
		var t := TextureRect.new()
		t.texture = load("res://arte/mapa/%s.png" % String(Casa.movel(id).sprite))
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic = t
	else:
		ic = Tema.icone_item(Rotina.icone_item(id), 76)
	ic.custom_minimum_size = Vector2(76, 76)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var nome := Tema.label(String(Casa.movel(id).nome) if movel else Rotina.nome_item(id), 15, Color.WHITE, true)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size = Vector2(178, 40)
	v.add_child(nome)
	v.add_child(Tema.label("Esgotado" if resta <= 0 else "Resta%s %d" % ["" if resta == 1 else "m", resta], 14, Tema.TEXTO_SUAVE))
	var preco := int(o.preco)
	var b := Tema.botao("%d Fichas" % preco, func():
		var e := Festas.comprar(jogador, o)
		_msg_ruim = e != ""
		_msg = e if e != "" else "%s é seu!%s" % [String(Casa.movel(id).nome) if movel else Rotina.nome_item(id), " Está no armazém da casa." if movel else ""]
		Som.efeito("ui_erro" if e != "" else "moeda")
		if e == "":
			mudou.emit()
		_montar(), Festas.fichas(jogador) >= preco and resta > 0)
	b.disabled = resta <= 0 or Festas.fichas(jogador) < preco
	v.add_child(b)
	return p
