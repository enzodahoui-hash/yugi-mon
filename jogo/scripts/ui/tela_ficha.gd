class_name TelaFicha
extends Control
## Ficha do Mago [M]: à esquerda o retrato, o título, o XP, as medalhas e o próximo marco; à direita três
## abas: Poder (o número que soma tudo e o que sobe mais fácil), Atributos (gastar os pontos de nível), Conquistas (medalhas e prêmios) e Números (estatísticas).

signal mudou
signal ir_para(acao: String)  # aba Poder: a tela que faz o número subir

const ABAS := [["poder", "Poder"], ["atributos", "Atributos"], ["conquistas", "Conquistas"], ["numeros", "Números"], ["recordes", "Recordes"]]

var jogador: Jogador
var aba := "atributos"
var cat := "captura"  # categoria aberta nas Conquistas ("quase" = as mais perto de sair)
var botoes_mais := {}  # testes: atributo -> botão +1
var btn_refazer: Button  # testes
var _confirmar_refazer := false
var _escolhendo_titulo := false
var _msg := ""
var _tempo := 0.0
var _brilho: Control
var _pulso := {}  # atributo -> tempo do brilho depois de gastar
var _ret := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _process(dt: float) -> void:
	_tempo += dt
	if is_instance_valid(_brilho):
		_brilho.queue_redraw()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	_ret = Conquistas.retrato(jogador)
	botoes_mais = {}
	btn_refazer = null
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	_montar_mago()
	var x := 372.0
	for a in ABAS:
		var texto := String(a[1])
		if a[0] == "atributos" and jogador.pontos_livres > 0:
			texto += "  (%d)" % jogador.pontos_livres
		elif a[0] == "conquistas":
			texto += "  %d/%d" % [jogador.conquistas.size(), Conquistas.lista().size()]
		var id := String(a[0])
		var b := Tema.botao(texto, func():
			aba = id
			_msg = ""
			_escolhendo_titulo = false
			_montar(), aba == id)
		b.position = Vector2(x, 20)
		b.custom_minimum_size = Vector2(170, 44)
		b.add_theme_font_size_override("font_size", 16)
		add_child(b)
		x += 179
	match aba:
		"poder":
			_montar_poder()
		"atributos":
			_montar_atributos()
		"conquistas":
			_montar_conquistas()
		"numeros":
			_montar_numeros()
		"recordes":
			_montar_recordes()
	if _escolhendo_titulo:
		_montar_titulos()


func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)


# ---------------------------------------------------------------- o mago (coluna da esquerda)

func _montar_mago() -> void:
	var cl := jogador.classe()
	var cor := Color(String(cl.get("moldura", "#b58cff")))
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, cor, 2, 0))
	p.position = Vector2(20, 20)
	p.size = Vector2(332, 680)
	add_child(p)
	_brilho = Control.new()
	_brilho.position = Vector2(20, 20)
	_brilho.size = Vector2(332, 260)
	_brilho.clip_contents = true
	_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var luz := _brilho  # a tela remontada troca _brilho; cada um desenha em si mesmo
	_brilho.draw.connect(func():
		var c := Vector2(166, 138)
		for i in 14:
			var a := _tempo * 0.18 + TAU * i / 14.0
			luz.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.09) * 210, c + Vector2.from_angle(a + 0.09) * 210]), Color(cor, 0.07))
		luz.draw_circle(c, 104, Color(cor, 0.12))
		if AuraMago.ligada(jogador):
			AuraMago.desenhar(luz, Vector2(166, 236), AuraMago.grau(jogador), AuraMago.cor(jogador), _tempo, 2.1)
		luz.draw_arc(c, 108, 0, TAU, 64, Color(cor, 0.5), 2)
		for i in 6:
			var a := -_tempo * 0.4 + TAU * i / 6.0
			luz.draw_circle(c + Vector2.from_angle(a) * 108, 3.0 + sin(_tempo * 2 + i), Color(cor, 0.9)))
	add_child(_brilho)
	var tex := Pele.textura(jogador.caminho_retrato("determinado"), jogador.tom_pele)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2(86, 54)
		tr.size = Vector2(200, 200)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	var mold := AlbumArmadura.arte_moldura(jogador)  # prêmio do Circuito dos Magos ou do Álbum de armaduras
	if mold != "":
		var qm := TextureRect.new()
		qm.name = "MolduraRetrato"
		qm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qm.texture = load(mold)
		qm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		qm.position = Vector2(62, 32)
		qm.set_deferred("size", Vector2(248, 240))
		qm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(qm)
	var placa := PecasGinasio.painel(self, Rect2(86, 250, 200, 26), Color("#150e26"), Tema.OURO, 1, 8)
	PecasGinasio.texto(placa, "Poder  %s" % milhar(PoderMago.total(jogador)), 16, Tema.OURO, Rect2(0, 1, 200, 24), 1, true)
	_centro(Tema.label(jogador.nome, 28, Tema.TEXTO, true), 278)
	var tit := Conquistas.titulo(jogador)
	_centro(Tema.label(("“%s”" % tit) if tit != "" else "sem título", 17, Tema.OURO if tit != "" else Tema.TEXTO_SUAVE), 312)
	_centro(Tema.label("%s  ·  Nível %d" % [cl.get("nome", ""), jogador.nivel], 17, cor), 336)
	var falta := Progressao.xp_para_nivel_mago(jogador.nivel)
	var b := ProgressBar.new()
	b.position = Vector2(44, 368)
	_barra_fina(b, Vector2(284, 12), Tema.OURO)
	b.max_value = falta
	b.value = jogador.xp
	add_child(b)
	_centro(Tema.label("%d / %d XP" % [jogador.xp, falta], 14, Tema.TEXTO_SUAVE), 382)
	var n_tit := Conquistas.titulos(jogador).size()
	var bt := Tema.botao("Trocar título (%d)" % n_tit if n_tit > 0 else "Títulos vêm das conquistas", func():
		_escolhendo_titulo = not _escolhendo_titulo
		_montar())
	bt.disabled = n_tit == 0
	bt.position = Vector2(44, 408)
	bt.size = Vector2(284, 40)
	bt.custom_minimum_size = Vector2(284, 40)
	add_child(bt)
	# medalhas
	var md := Conquistas.medalhas(jogador)
	var k := 0
	for m in Conquistas.MEDALHAS:
		var inf: Dictionary = Conquistas.cfg().medalhas[m]
		var ic := Tema.icone_item(String(inf.icone), 48)
		ic.position = Vector2(46 + k * 72, 462)
		ic.size = Vector2(48, 48)
		if int(md[m]) == 0:
			ic.modulate = Color(0.4, 0.4, 0.5, 0.8)
		add_child(ic)
		var l := Tema.label("%d" % int(md[m]), 18, Color(String(inf.cor)), true)
		l.position = Vector2(46 + k * 72, 508)
		l.size = Vector2(48, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		k += 1
	var bo := Conquistas.bonus(jogador)
	_centro(Tema.label("Medalhas: +%s%% para todas as criaturas" % _num(bo * 100.0), 14, Tema.BOM if bo > 0.0 else Tema.TEXTO_SUAVE), 536)
	# próximo marco
	var pm := Marcos.proximo(jogador)
	if not pm.is_empty():
		_centro(Tema.label("Próximo marco: nível %d" % int(pm.nivel), 15, Tema.OURO, true), 566)
		var txt := "\n".join(pm.itens.slice(0, 3).map(func(it): return String(it.texto)))
		var l := Tema.label(txt, 14, Tema.TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(38, 590)
		l.size = Vector2(296, 100)
		add_child(l)


func _centro(l: Label, y: float) -> void:
	_uma_linha(l, Vector2(320, 26))
	l.position = Vector2(26, y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)


## Texto de uma linha numa largura fixa: a largura só vale depois que o corte entra na conta do Godot.
static func _uma_linha(l: Label, tam: Vector2) -> void:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = tam
	l.set_deferred("size", tam)


## Barra sem porcentagem e sem margem: os estilos entram antes do tamanho, senão ela não aceita ser fina.
static func _barra_fina(b: ProgressBar, tam: Vector2, cor: Color) -> void:
	b.show_percentage = false
	var raio := int(tam.y / 2.0)
	b.add_theme_stylebox_override("fill", Tema.caixa(cor, raio, Color(0, 0, 0, 0), 0, 0))
	b.add_theme_stylebox_override("background", Tema.caixa(Color(0, 0, 0, 0.45), raio, Color(0, 0, 0, 0), 0, 0))
	b.custom_minimum_size = tam
	b.set_deferred("size", tam)


static func _num(v: float) -> String:
	return ("%d" % roundi(v)) if is_equal_approx(v, roundf(v)) else ("%.1f" % v).replace(".", ",")


## 1234567 -> "1.234.567".
static func milhar(n: int) -> String:
	var s := str(absi(n))
	var r := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			r += "."
		r += s[i]
	return ("-" if n < 0 else "") + r


# ---------------------------------------------------------------- poder

var botoes_poder := []  # testes


func _montar_poder() -> void:
	botoes_poder = []
	PecasGinasio.texto(self, milhar(PoderMago.total(jogador)), 54, Tema.OURO, Rect2(372, 78, 888, 66), 1, true)
	PecasGinasio.texto(self, "Tudo o que é do mago somado num número. Serve para você comparar; nenhuma luta usa ele.", 15, Tema.TEXTO_SUAVE, Rect2(372, 146, 888, 22), 1)
	var l := PoderMago.partes(jogador)
	var topo := maxi(1, int(l[0][1]))
	var y := 184.0
	for p in l:
		PecasGinasio.texto(self, String(p[0]), 17, Tema.TEXTO, Rect2(400, y, 160, 24), 0, true)
		PecasGinasio.painel(self, Rect2(566, y + 5, 520, 14), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 0, 7)
		if int(p[1]) > 0:
			PecasGinasio.painel(self, Rect2(566, y + 5, maxf(14.0, 520.0 * int(p[1]) / topo), 14), Color("#b58cff"), Color(0, 0, 0, 0), 0, 7)
		PecasGinasio.texto(self, milhar(int(p[1])), 17, Tema.OURO if int(p[1]) > 0 else Tema.TEXTO_SUAVE, Rect2(1096, y, 130, 24), 2, true)
		y += 33
	PecasGinasio.texto(self, "Sobe mais fácil agora", 20, Tema.OURO, Rect2(400, y + 14, 500, 28), 0, true)
	y += 50
	var f := PoderMago.facil(jogador)
	if f.is_empty():
		PecasGinasio.texto(self, "Nada pronto agora. Lute, minere e abra baús: o que der para subir aparece aqui.", 16, Tema.TEXTO_SUAVE, Rect2(400, y + 6, 826, 26))
	for it in f:
		var b := PecasGinasio.botao(self, "", Rect2(400, y, 826, 50), func():
			if it.acao == "ficha":
				aba = "atributos"
				_montar()
			else:
				ir_para.emit(it.acao))
		var ic := Tema.icone_item(String(it.icone), 38)
		ic.position = Vector2(10, 6)
		ic.size = Vector2(38, 38)
		b.add_child(ic)
		PecasGinasio.texto(b, String(it.texto), 17, Tema.TEXTO, Rect2(60, 13, 620, 26), 0, true)
		PecasGinasio.texto(b, "Ir ›", 17, Tema.OURO, Rect2(720, 13, 92, 26), 2, true)
		botoes_poder.append(b)
		y += 56


# ---------------------------------------------------------------- atributos

func _montar_atributos() -> void:
	var tem := jogador.pontos_livres > 0
	var t := Tema.label("Pontos para gastar: %d" % jogador.pontos_livres, 24, Tema.OURO if tem else Tema.TEXTO_SUAVE, true)
	t.position = Vector2(372, 78)
	add_child(t)
	var s := Tema.label(_msg if _msg != "" else "Cada nível de mago dá 1 ponto. O máximo por atributo é %d." % Atributos.teto(), 14, Tema.BOM if _msg != "" else Tema.TEXTO_SUAVE)
	s.position = Vector2(372, 110)
	add_child(s)
	var c := Atributos.custo_refazer(jogador)
	var tb := "Redistribuir (grátis)" if c == 0 else "Redistribuir (%s Aço)" % milhar(c)
	if _confirmar_refazer:
		tb = "Confirmar: devolver tudo?"
	btn_refazer = Tema.botao(tb, _refazer)
	btn_refazer.disabled = Atributos.gastos(jogador) == 0
	btn_refazer.position = Vector2(1000, 84)
	btn_refazer.custom_minimum_size = Vector2(260, 42)
	add_child(btn_refazer)
	var y := 138.0
	for id in Atributos.ORDEM:
		_linha_atributo(id, y)
		y += 74


func _linha_atributo(id: String, y: float) -> void:
	var inf := Atributos.info(id)
	var cor := Color(String(inf.cor))
	var n := Atributos.pontos(jogador, id)
	var cheio := n >= Atributos.teto()
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 12, cor if _pulso.get(id, false) else Color(Tema.BORDA, 0.8), 2, 0))
	p.position = Vector2(372, y)
	p.size = Vector2(888, 68)
	add_child(p)
	if _pulso.get(id, false):  # brilho curto na linha que acabou de receber ponto
		_pulso.erase(id)
		p.modulate = Color(1.6, 1.6, 1.6)
		p.create_tween().tween_property(p, "modulate", Color.WHITE, 0.4)
	var ic := Tema.icone_item(String(inf.icone), 52)
	ic.position = Vector2(382, y + 8)
	ic.size = Vector2(52, 52)
	add_child(ic)
	var nome := Tema.label(String(inf.nome), 19, cor, true)
	nome.position = Vector2(446, y + 6)
	add_child(nome)
	var tx := Tema.label(String(inf.texto), 14, Tema.TEXTO_SUAVE)
	tx.position = Vector2(446, y + 44)
	add_child(tx)
	# barra de pontos
	var bar := Control.new()
	bar.position = Vector2(446, y + 32)
	bar.size = Vector2(330, 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		var w := 330.0 / Atributos.teto()
		for i in Atributos.teto():
			bar.draw_rect(Rect2(i * w, 0, w - 2, 9), cor if i < n else Color(1, 1, 1, 0.1)))
	add_child(bar)
	var q := Tema.label("%d/%d" % [n, Atributos.teto()], 15, Tema.TEXTO)
	q.position = Vector2(690, y + 7)
	q.size = Vector2(86, 22)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(q)
	# o que dá agora
	var agora := Tema.label("\n".join(Atributos.textos(id, n, true)), 14, Tema.TEXTO if n > 0 else Tema.TEXTO_SUAVE)
	agora.position = Vector2(796, y + 4)
	agora.size = Vector2(290, 60)
	agora.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	agora.add_theme_constant_override("line_spacing", -2)
	add_child(agora)
	if cheio:
		var mx := Tema.label("Máximo", 17, Tema.OURO, true)
		mx.position = Vector2(1140, y + 20)
		add_child(mx)
		return
	var b1 := Tema.botao("+1", func(): _gastar(id, 1), jogador.pontos_livres > 0)
	b1.disabled = jogador.pontos_livres <= 0
	b1.position = Vector2(1102, y + 12)
	b1.custom_minimum_size = Vector2(68, 44)
	b1.tooltip_text = _dica(id, n)
	add_child(b1)
	botoes_mais[id] = b1
	var b5 := Tema.botao("+5", func(): _gastar(id, 5))
	b5.disabled = jogador.pontos_livres < 5
	b5.position = Vector2(1180, y + 12)
	b5.custom_minimum_size = Vector2(68, 44)
	add_child(b5)


func _dica(id: String, n: int) -> String:
	var d := "Com mais 1 ponto:\n" + "\n".join(Atributos.textos(id, n + 1))
	var f := Atributos.falta_degrau(id, n)
	return d + ("\n(próximo degrau em %d ponto%s)" % [f, "" if f == 1 else "s"] if f > 1 else "")


func _gastar(id: String, n: int) -> void:
	var antes := Atributos.textos(id, Atributos.pontos(jogador, id))
	var q := Atributos.gastar(jogador, id, n)
	if q == 0:
		return
	Som.efeito("bonus")
	_pulso[id] = true
	_confirmar_refazer = false
	var depois := Atributos.textos(id, Atributos.pontos(jogador, id))
	var novo := ""
	for i in depois.size():
		if depois[i] != antes[i]:
			novo = String(depois[i])
	_msg = "%s +%d%s" % [Atributos.info(id).nome, q, (": agora " + novo) if novo != "" else ""]
	mudou.emit()
	_montar()


func _refazer() -> void:
	if not _confirmar_refazer:
		_confirmar_refazer = true
		_montar()
		return
	_confirmar_refazer = false
	var r := Atributos.refazer(jogador)
	_msg = r if r != "" else "Todos os pontos voltaram. Monte o seu mago do jeito que quiser."
	if r == "":
		Som.efeito("recompensa")
		mudou.emit()
	else:
		Som.efeito("ui_erro")
	_montar()


# ---------------------------------------------------------------- conquistas

func _montar_conquistas() -> void:
	var g := GridContainer.new()  # categorias em duas linhas
	g.columns = 6
	g.position = Vector2(372, 76)
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	add_child(g)
	g.add_child(_chip("quase", "Quase lá", "desafio_diario", -1, 0))
	for c in Conquistas.cfg().categorias:
		var l := Conquistas.lista(String(c.id))
		var f := l.filter(func(x): return Conquistas.feita(jogador, String(x.id))).size()
		g.add_child(_chip(String(c.id), String(c.nome), String(c.icone), f, l.size()))
	var sc := ScrollContainer.new()
	sc.position = Vector2(372, 176)
	sc.size = Vector2(892, 476)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 8)
	sc.add_child(gr)
	for c in (Conquistas.quase(jogador, 12) if cat == "quase" else Conquistas.lista(cat)):
		gr.add_child(_cartao(c))


func _chip(id: String, nome: String, icone: String, f: int, total: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(142, 42)
	b.focus_mode = Control.FOCUS_NONE
	var sel := cat == id
	var completa := total > 0 and f == total
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, Tema.caixa(Color("#7b45d6") if sel else (Tema.PAINEL_2 if e == "hover" else Tema.PAINEL), 12, Tema.OURO if completa else (Color("#b58cff") if sel else Tema.BORDA), 2, 4))
	b.pressed.connect(func():
		cat = id
		_montar())
	var ic := Tema.icone_item(icone, 26)
	ic.position = Vector2(7, 8)
	ic.size = Vector2(26, 26)
	b.add_child(ic)
	var l := Tema.label(nome, 14, Tema.TEXTO)
	l.position = Vector2(38, 3 if total > 0 else 11)
	b.add_child(l)
	if total > 0:
		var q := Tema.label("%d de %d" % [f, total], 14, Tema.OURO if completa else Tema.TEXTO_SUAVE)
		q.position = Vector2(38, 21)
		b.add_child(q)
	return b


func _cartao(c: Dictionary) -> Control:
	var id := String(c.id)
	var feita := Conquistas.feita(jogador, id)
	var oculta := bool(c.get("secreta", false)) and not feita
	var md: Dictionary = Conquistas.medalha(id)
	var cor := Color(String(md.cor))
	var r := Panel.new()
	r.custom_minimum_size = Vector2(436, 88)
	r.add_theme_stylebox_override("panel", Tema.caixa(Color("#2b2352") if feita else Tema.PAINEL, 12, cor if feita else Color(Tema.BORDA, 0.7), 2, 0))
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic := Tema.icone_item("atr_secreta" if oculta else String(md.icone), 60)
	ic.position = Vector2(8, 14)
	ic.size = Vector2(60, 60)
	if not feita and not oculta:
		ic.modulate = Color(0.38, 0.38, 0.48)
	r.add_child(ic)
	var nome := Tema.label("???" if oculta else String(c.nome), 17, cor if feita else Tema.TEXTO, feita)
	nome.position = Vector2(78, 5)
	_uma_linha(nome, Vector2(350, 24))
	r.add_child(nome)
	var tx := Tema.label("Conquista secreta: descubra jogando." if oculta else String(c.texto), 14, Tema.TEXTO_SUAVE)
	tx.position = Vector2(78, 28)
	_uma_linha(tx, Vector2(350, 20))
	r.add_child(tx)
	if feita:
		var partes: Array = ["+%s%% às criaturas" % _num(float(md.bonus) * 100.0)]
		if c.has("titulo"):
			partes.append("título “%s”" % String(c.titulo[1 if jogador.genero == "menina" else 0]))
		var ok := Tema.label("✓ " + "  ·  ".join(partes), 14, Tema.BOM)
		ok.position = Vector2(78, 56)
		_uma_linha(ok, Vector2(350, 20))
		r.add_child(ok)
	elif not oculta:
		var v := Conquistas.valor(jogador, c, _ret)
		var meta := int(c.meta)
		var b := ProgressBar.new()
		b.position = Vector2(78, 52)
		_barra_fina(b, Vector2(210, 10), cor)
		b.max_value = meta
		b.value = mini(v, meta)
		r.add_child(b)
		var pct := String(c.tipo) in ["tipo_pct", "bestiario"]
		var q := Tema.label("%d%% de %d%%" % [mini(v, meta), meta] if pct else "%s / %s" % [milhar(mini(v, meta)), milhar(meta)], 14, Tema.TEXTO)
		q.position = Vector2(296, 47)
		q.size = Vector2(132, 20)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(q)
		var pr := Tema.label(("Título + " if c.has("titulo") else "Prêmio: ") + Rotina.texto_itens(Conquistas.premio(jogador, id)), 14, Tema.OURO)
		pr.position = Vector2(78, 66)
		_uma_linha(pr, Vector2(350, 18))
		r.add_child(pr)
	return r


# ---------------------------------------------------------------- títulos

func _montar_titulos() -> void:
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.6)
	veu.size = Vector2(1280, 720)
	veu.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_escolhendo_titulo = false
			_montar())
	add_child(veu)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2, 16))
	p.position = Vector2(400, 110)
	p.custom_minimum_size = Vector2(480, 0)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Tema.label("Escolha o seu título", 24, Tema.OURO, true))
	v.add_child(Tema.label("Ele aparece embaixo do seu nome no mapa e nos duelos.", 14, Tema.TEXTO_SUAVE))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(448, 380)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 6)
	sc.add_child(l)
	for t in [{"id": "nenhum", "texto": "Sem título"}] + Conquistas.titulos(jogador):
		var id := String(t.id)
		var b := Tema.botao(String(t.texto), func():
			escolher_titulo(id), jogador.titulo_ativo == id)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(b)


func escolher_titulo(id: String) -> void:
	jogador.titulo_ativo = id
	_escolhendo_titulo = false
	Som.efeito("selo_gravar")
	mudou.emit()
	_montar()


# ---------------------------------------------------------------- recordes

func _painel_recordes(titulo: String, icone: String, nota: String, onde: Rect2) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 14))
	p.position = onde.position
	p.custom_minimum_size = onde.size
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	h.add_child(Tema.icone_item(icone, 30))
	h.add_child(Tema.label(titulo, 20, Tema.OURO, true))
	if nota != "":
		v.add_child(Tema.label(nota, 14, Tema.TEXTO_SUAVE))
	return v


func _linha_recorde(v: VBoxContainer, nome: String, valor: String, tem: bool) -> void:
	var ln := HBoxContainer.new()
	var a := Tema.label(nome, 15, Tema.TEXTO if tem else Tema.TEXTO_SUAVE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.add_child(a)
	ln.add_child(Tema.label(valor, 16 if tem else 14, Color("#ffe27a") if tem else Tema.TEXTO_SUAVE, tem))
	v.add_child(ln)


func _montar_recordes() -> void:
	var j := jogador
	var v := _painel_recordes("Raids e Ozne", "pergaminho_fenda", "Vencer em menos rodadas", Rect2(372, 80, 438, 280))
	for x in [["raid_s:1", "1 estrela"], ["raid_s:2", "2 estrelas"], ["raid_s:3", "3 estrelas"], ["raid_s:4", "4 estrelas"], ["raid_s:5", "5 estrelas"], ["raid_s:lendaria", "Raid Lendária"], ["raid_s:mitica", "Fenda Mítica"], ["ozne", "Ozne"]]:
		var r := Recordes.valor(j, x[0])
		_linha_recorde(v, x[1], Recordes.texto(x[0], r) if r > 0 else "sem recorde", r > 0)
	v = _painel_recordes("Desafio do Mês", "circuito_estrela", "Vencer cada andar em menos rodadas. Recomeça todo mês.", Rect2(822, 80, 438, 400))
	for k in 12:
		var r := Recordes.do_desafio(j, k)
		_linha_recorde(v, "Andar %d" % (k + 1), Recordes.texto("desafio", r) if r > 0 else "sem recorde", r > 0)
	v = _painel_recordes("Torres", "torre_sem_fim", "", Rect2(372, 372, 438, 108))
	var tr := Recordes.valor(j, "torre")
	_linha_recorde(v, "Vencer uma torre com %d guardiãs ou mais" % Recordes.TORRE_MIN, Recordes.texto("torre", tr) if tr > 0 else "sem recorde", tr > 0)
	if TorreSemFim.liberado(j):
		var tf := TorreSemFim.recorde(j)
		_linha_recorde(v, "Torre sem Fim", "andar %d" % tf if tf > 0 else "sem recorde", tf > 0)
	v = _painel_recordes("Circuito dos Magos", "circuito_eclipse", "A divisão mais alta de cada temporada", Rect2(372, 492, 888, 150))
	var ts := Recordes.temporadas(j).slice(0, 7)
	if ts.is_empty():
		_linha_recorde(v, "Jogue uma série do Circuito para começar.", "", false)
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	for t in ts:
		var inf := Circuito.info(int(t.div))
		var c := VBoxContainer.new()
		c.custom_minimum_size.x = 108
		c.add_theme_constant_override("separation", 0)
		h.add_child(c)
		var ic := Tema.icone_item("circuito_" + String(inf.id), 44)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(ic)
		for par in [[String(inf.nome), 14, Color(String(inf.cor)).lightened(0.3)], ["agora" if t.get("agora", false) else "temporada %d" % int(t.temporada), 12, Tema.TEXTO_SUAVE]]:
			var l := Tema.label(par[0], par[1], par[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)


# ---------------------------------------------------------------- números

func _montar_numeros() -> void:
	var d := jogador.diario
	var j := jogador
	var bat := int(d.batalhas)
	var forte: Mistico = null
	var usada: Mistico = null
	for m in j.estabulo:
		if forte == null or m.pm() > forte.pm():
			forte = m
		if usada == null or int(m.estatisticas.get("batalhas", 0)) > int(usada.estatisticas.get("batalhas", 0)):
			usada = m
	var grupos := [
		["Batalhas", "chama_sequencia", [
			["Batalhas na natureza", milhar(bat)], ["Vitórias", "%s  (%d%%)" % [milhar(int(d.vitorias)), roundi(100.0 * int(d.vitorias) / maxi(1, bat))]],
			["Sequência atual", str(Sequencia.atual(j))], ["Maior sequência", str(Sequencia.recorde(j))],
			["Duelos vencidos", str(int(d.get("duelos_vencidos", 0)))], ["Raids vencidas", str(int(j.raid.get("vencidas", 0)))]]],
		["Criaturas", "trevo_dourado", [
			["Capturas", milhar(int(d.capturas))], ["Escaparam", milhar(int(d.fugas))],
			["Bestiário", "%d de %d" % [_ret.formas.size(), Dados.total_bestiario(_ret.formas)]], ["Cintilantes", str(Conquistas.contador(j, "cintilantes_capturados"))],
			["Evoluções", str(Conquistas.contador(j, "evolucoes"))], ["Ovos chocados", str(int(d.get("ovos_chocados", 0)))]]],
		["Mundo", "botas_trilha", [
			["Passos", milhar(int(d.get("casas_andadas", 0)))], ["Totens girados", milhar(int(d.get("totens_girados", 0)))],
			["Viagens", str(int(d.get("viagens", 0)))], ["Expedições", str(int(d.get("expedicoes", 0)))],
			["Missões", str(int(d.missoes_concluidas))], ["Tempo de jogo", _tempo_txt(float(d.get("tempo_jogo_s", 0.0)))]]],
		["Trabalho", "ramo_picaretas", [
			["Aço Negro juntado", milhar(int(d.aco_total))], ["Batidas na mina", milhar(int(d.batidas_mineracao))],
			["Baús abertos", str(int(d.get("baus_abertos", 0)))], ["Espíritos", str(j.espiritos.size())],
			["Desafios do Dia", str(int(d.get("desafios_feitos", 0)))], ["Dias seguidos (recorde)", str(int(Rotina.estado(j).recorde))]]],
	]
	var i := 0
	for g in grupos:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 14))
		p.position = Vector2(372 + (i % 2) * 450, 80 + int(i / 2) * 236)
		p.custom_minimum_size = Vector2(438, 226)
		add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		p.add_child(v)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		h.add_child(Tema.icone_item(String(g[1]), 30))
		h.add_child(Tema.label(String(g[0]), 20, Tema.OURO, true))
		for it in g[2]:
			var ln := HBoxContainer.new()
			var a := Tema.label(String(it[0]), 15, Tema.TEXTO_SUAVE)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ln.add_child(a)
			ln.add_child(Tema.label(String(it[1]), 16, Tema.TEXTO))
			v.add_child(ln)
		i += 1
	var x := 372.0
	for par in [["A mais forte", forte, "PM %s" % milhar(forte.pm()) if forte else ""], ["A que mais lutou", usada, "%d batalhas" % int(usada.estatisticas.get("batalhas", 0)) if usada else ""]]:
		if par[1] == null:
			continue
		var m: Mistico = par[1]
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.cor_elemento(m.elementos[0]), 2, 0))
		p.position = Vector2(x, 556)
		p.size = Vector2(438 if x < 800 else 290, 96)
		add_child(p)
		var a := ArteCriatura.new()
		a.de_mistico(m)
		a.position = Vector2(6, 4)
		a.size = Vector2(88, 88)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(a)
		var t1 := Tema.label(String(par[0]), 14, Tema.TEXTO_SUAVE)
		t1.position = Vector2(104, 10)
		p.add_child(t1)
		var t2 := Tema.label(m.nome_exibido(), 20, Tema.TEXTO, true)
		t2.position = Vector2(104, 28)
		_uma_linha(t2, Vector2(p.size.x - 112, 28))
		p.add_child(t2)
		var t3 := Tema.label("%s  ·  Nv %d" % [par[2], m.nivel], 14, Tema.OURO)
		t3.position = Vector2(104, 60)
		p.add_child(t3)
		x += 450


static func _tempo_txt(s: float) -> String:
	var mi := int(s / 60.0)
	return "%dh %02dmin" % [int(mi / 60), mi % 60] if mi >= 60 else "%d min" % mi
