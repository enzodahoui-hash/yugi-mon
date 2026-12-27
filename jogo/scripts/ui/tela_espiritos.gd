class_name TelaEspiritos
extends Control
## Tela dos Espíritos (Fase N, briefing 4.4): o espírito escolhido grande no pedestal, os efeitos à esquerda,
## os espaços equipados e a grade de todos os espíritos à direita (os que faltam aparecem em sombra).

signal mudou

var jogador: Jogador
var sel := ""
var filtro := ""  # "" = todos, ou uma raridade
var aba := "espiritos"  # "espiritos" ou "reliquias"
var saindo := false  # escolhendo qual espírito equipado sai para o sel entrar
var fusao: TelaFusao  # testes
var encaixe := -1  # encaixe de relíquia escolhido no espírito sel (-1 = nenhum)
var _confirmar := ""  # uid que vai destruir a relíquia do encaixe ao ser posto (2º clique confirma)
var msg := ""
var _arte: TextureRect
var _tempo := 0.0
var btn_bau: Button  # testes
var btn_decks: Array = []  # testes
var btn_montar: Button  # testes
var abertura: AberturaBau  # testes
var _rng_bau := RandomNumberGenerator.new()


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
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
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
	_montar_encaixes()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.92), 16, Tema.BORDA, 2, 12))
	p.position = Vector2(846, 62)
	p.size = Vector2(414, 592)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 6)
	v.add_child(abas)
	for a in [["espiritos", "Espíritos"], ["reliquias", "Relíquias (%d)" % jogador.reliquias.size()]]:
		var b := Tema.botao(a[1], func():
			aba = a[0]
			_montar(), aba == a[0])
		abas.add_child(b)
	if aba == "reliquias":
		_montar_reliquias(v)
	else:
		_montar_lista(v)
	if msg != "":
		var m := Tema.label(msg, 15, Tema.OURO, true)
		m.position = Vector2(300, 692)
		m.size = Vector2(540, 24)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(m)


func _montar_topo() -> void:
	var t := Tema.label("Espíritos", 30, Tema.OURO, true)
	t.position = Vector2(28, 14)
	add_child(t)
	var bp := Espiritos.bonus_poder(jogador)
	var r := Tema.label("Gemas Arcanas %d   ·   Pó Espiritual %d   ·   Poder Espiritual %s (+%d%% no time)" % [
		jogador.inventario.essencia_arcana, jogador.inventario.quantidade("po_espiritual"),
		_milhar(Espiritos.poder(jogador)), roundi(bp * 100)], 17, Tema.TEXTO, true)
	r.position = Vector2(250, 22)
	add_child(r)
	# Baús Espirituais (nível 20+): abrir aqui, com a abertura cinematográfica
	var n := BausEspirito.total(jogador)
	var dour := jogador.inventario.quantidade("bau_espiritual_dourado")
	var bb := Tema.botao("Abrir Baú Espiritual  ×%d%s" % [n, ("  (%d dourado%s)" % [dour, "s" if dour > 1 else ""]) if dour > 0 else ""], _abrir_bau)
	bb.position = Vector2(28, 646)
	bb.size = Vector2(340, 48)
	bb.disabled = n <= 0
	bb.tooltip_text = "Do nível 20 do mago em diante, cada nível dá um Baú Espiritual; a cada 5 níveis, um Dourado."
	btn_bau = bb
	add_child(bb)
	var rel := aba == "reliquias"
	var prontas := Reliquias.fusoes_prontas(jogador) if rel else Espiritos.fusoes_prontas(jogador)
	var bfu := Tema.botao(("Fusão de Relíquias" if rel else "Fusão de Espíritos") + ("  (%d)" % prontas if prontas > 0 else ""), func(): abrir_fusao(rel), prontas > 0)
	bfu.position = Vector2(28, 590)
	bfu.size = Vector2(290, 48)
	bfu.tooltip_text = "Junte relíquias soltas para tentar uma mais rara." if rel else "Junte espíritos repetidos para tentar um mais raro."
	add_child(bfu)


## Abre a Fusão por cima desta tela.
func abrir_fusao(de_reliquias := false) -> void:
	if is_instance_valid(fusao):
		return
	fusao = TelaFusaoReliquias.new() if de_reliquias else TelaFusao.new()
	fusao.jogador = jogador
	add_child(fusao)
	fusao.mudou.connect(func(): mudou.emit())
	fusao.outra.connect(func():
		fusao.free()
		aba = "espiritos" if de_reliquias else "reliquias"
		abrir_fusao(not de_reliquias), CONNECT_DEFERRED)
	fusao.fechou.connect(func():
		fusao.queue_free()
		_montar())


func _abrir_bau() -> void:
	if is_instance_valid(abertura):
		return
	var tipo := "bau_espiritual_dourado" if jogador.inventario.quantidade("bau_espiritual_dourado") > 0 else "bau_espiritual"
	_rng_bau.randomize()
	var res := BausEspirito.abrir(jogador, tipo, _rng_bau)
	if res.is_empty():
		return
	mostrar_abertura(res)


## Toca a abertura de um resultado de baú (também usado pelos testes).
func mostrar_abertura(res: Dictionary) -> void:
	abertura = AberturaBau.new()
	abertura.resultado = res
	abertura.restam = BausEspirito.total(jogador)
	add_child(abertura)
	mudou.emit()  # salva já: o que saiu do baú não se perde se o jogo fechar na animação
	var fechar := func():
		abertura.free()
		if String(res.espirito) != "":
			sel = String(res.espirito)
		_montar()
	abertura.terminou.connect(fechar, CONNECT_DEFERRED)
	abertura.outro.connect(func():
		fechar.call()
		_abrir_bau(), CONNECT_DEFERRED)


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
		var o := Tema.label("Ainda não encontrado. Os incomuns caem em quase tudo: batalhas, capturas, totens, torres, mina e baús. Os mais raros saem da Fusão, das raids e dos baús.", 14, Tema.TEXTO_SUAVE)
		o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		o.custom_minimum_size = Vector2(310, 0)
		v.add_child(o)
	# botões embaixo do pedestal: em cima as estrelas, embaixo equipar, trocar ou tirar
	if tem:
		var hb := _linha_botoes(596)
		var hq := _linha_botoes(642)
		var c := Espiritos.custo_estrela(jogador, sel)
		var bf: Button
		if c.is_empty():
			bf = Tema.botao("★ 5 estrelas: no máximo", func(): pass)
			bf.disabled = true
		else:
			bf = Tema.botao("Subir para %d★ · %d Gemas + %d Pó" % [est + 1, c.essencia, c.po], func(): _fortalecer(), true)
			var falta_e := jogador.inventario.essencia_arcana < int(c.essencia)
			var falta_p := jogador.inventario.quantidade("po_espiritual") < int(c.po)
			bf.disabled = falta_e or falta_p
			if bf.disabled:
				var faltas: Array = []
				if falta_e:
					faltas.append("Gemas Arcanas (%d/%d)" % [jogador.inventario.essencia_arcana, c.essencia])
				if falta_p:
					faltas.append("Pó Espiritual (%d/%d)" % [jogador.inventario.quantidade("po_espiritual"), c.po])
				var fl := Tema.label("Falta " + " e ".join(faltas), 14, Tema.RUIM, true)
				fl.position = Vector2(300, 572)
				fl.size = Vector2(540, 22)
				fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				add_child(fl)
		hb.add_child(bf)
		if sel in jogador.espiritos_equipados:
			hq.add_child(Tema.botao("Tirar do espaço", func(): _remover()))
		else:
			var troca := Espiritos.podem_sair(jogador, sel)
			var be: Button
			if troca.size() == 1:  # um só pode sair: troca na hora
				be = Tema.botao("Trocar por %s" % String(Espiritos.dados(String(troca[0])).nome).get_slice(",", 0), func(): _trocar(String(troca[0])), true)
			elif troca.size() > 1:
				be = Tema.botao("Cancelar a troca" if saindo else "Equipar: escolher quem sai", func():
					saindo = not saindo
					_montar(), not saindo)
			else:
				be = Tema.botao("Equipar", func(): _equipar(), true)
				var motivo := Espiritos.pode_equipar(jogador, sel)
				be.disabled = motivo != ""
				be.tooltip_text = motivo
			hq.add_child(be)


func _linha_botoes(y: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.position = Vector2(374, y)
	h.size = Vector2(464, 42)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	return h


## Quatro decks de espíritos: tocar num deles troca todos os equipados de uma vez.
func _montar_decks(v: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	btn_decks = []
	var d := Espiritos.decks(jogador)
	for i in Espiritos.DECKS.size():
		var n: int = d.lista[i].size()
		var b := Tema.botao("%s  %d" % [Espiritos.DECKS[i][0], n], usar_deck.bind(i), i == int(d.ativo))
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Deck %s: %s" % [Espiritos.DECKS[i][0], ", ".join(d.lista[i].map(func(id): return String(Espiritos.dados(String(id)).nome).get_slice(",", 0))) if n > 0 else "vazio"]
		h.add_child(b)
		btn_decks.append(b)


func usar_deck(i: int) -> void:
	if not Espiritos.usar_deck(jogador, i):
		return
	saindo = false
	encaixe = -1
	msg = "Deck %s em uso." % Espiritos.DECKS[i][0] if not jogador.espiritos_equipados.is_empty() else "Deck %s vazio: equipe um por um ou toque em Montar sozinho." % Espiritos.DECKS[i][0]
	if not jogador.espiritos_equipados.is_empty():
		sel = String(jogador.espiritos_equipados[0])
	Som.efeito("bonus")
	mudou.emit()
	_montar()


func _montar_lista(v: VBoxContainer) -> void:
	_montar_decks(v)
	var linha := HBoxContainer.new()
	v.add_child(linha)
	var eq := Tema.label("Toque no que vai sair:" if saindo else "Equipados (%d de %d espaços)" % [jogador.espiritos_equipados.size(), Espiritos.espacos(jogador)], 16, Tema.BOM if saindo else Tema.OURO, true)
	eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(eq)
	btn_montar = _mini("Montar sozinho", func():
		Espiritos.montar_deck(jogador)
		saindo = false
		msg = "Deck %s montado com os melhores que você tem." % Espiritos.DECKS[int(Espiritos.decks(jogador).ativo)][0]
		Som.efeito("bonus")
		mudou.emit()
		_montar())
	btn_montar.disabled = jogador.espiritos.is_empty() or Espiritos.espacos(jogador) == 0
	btn_montar.tooltip_text = "Escolhe os melhores espíritos para o deck aberto."
	linha.add_child(btn_montar)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	v.add_child(slots)
	var total := maxi(6, Espiritos.espacos(jogador))  # o marco Quarto Espírito da Árvore Arcana dá um 7º
	for i in total:
		var s := PanelContainer.new()
		s.pivot_offset = Vector2(29, 29)
		s.custom_minimum_size = Vector2(58, 58) if total <= 6 else Vector2(50, 50)
		var aberto := i < Espiritos.espacos(jogador)
		var id := String(jogador.espiritos_equipados[i]) if i < jogador.espiritos_equipados.size() else ""
		s.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 29, (Tema.OURO if saindo else Espiritos.cor(id)) if id != "" else Tema.BORDA, 4 if saindo and id != "" else 2, 2))
		if id != "":
			var tr := TextureRect.new()
			tr.texture = arte(id)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.add_child(tr)
			s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			s.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					tocar_espaco(id))
		else:
			var l := Tema.label("" if aberto else "🔒%d" % Espiritos.nivel_do_espaco(i), 12, Tema.TEXTO_SUAVE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			s.add_child(l)
		s.tooltip_text = "Abre no nível %d do mago" % Espiritos.nivel_do_espaco(i) if not aberto else (("Trocar " if saindo else "Ver ") + String(Espiritos.dados(id).nome) if id != "" else "Espaço livre")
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
	rol.custom_minimum_size = Vector2(390, 306)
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
		saindo = false
		encaixe = -1
		msg = ""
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
	var cop := Espiritos.copias(jogador, id)
	if cop > 0:  # repetidos guardados para a Fusão
		var lc := Tema.label("×%d" % cop, 14, Tema.OURO, true)
		lc.add_theme_constant_override("outline_size", 5)
		lc.add_theme_color_override("font_outline_color", Color("#120c26"))
		lc.position = Vector2(44, 2)
		lc.size = Vector2(42, 20)
		lc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lc)
	b.tooltip_text = String(Espiritos.dados(id).nome) if tem else "Ainda não encontrado"
	return b


## Toque num espaço equipado: na troca, é ele quem sai; fora dela, mostra o espírito (com "Tirar do espaço").
func tocar_espaco(id: String) -> void:
	if saindo:
		_trocar(id)
		return
	sel = id
	encaixe = -1
	msg = ""
	_montar()


func _trocar(sai: String) -> void:
	saindo = false
	if Espiritos.trocar(jogador, sel, sai):
		msg = "%s entrou no lugar de %s." % [Espiritos.dados(sel).nome, Espiritos.dados(sai).nome]
		Som.efeito("bonus")
		mudou.emit()
	_montar()


func _fortalecer() -> void:
	var e := Espiritos.fortalecer(jogador, sel)
	msg = e if e != "" else "%s subiu para %d★!" % [Espiritos.dados(sel).nome, Espiritos.estrelas(jogador, sel)]
	Som.efeito("nivel" if e == "" else "ui_erro")
	if e == "":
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


# ================================================================ relíquias

## Encaixes de relíquia em arco à direita do pedestal; os bônus de conjunto ficam embaixo do nome.
func _montar_encaixes() -> void:
	if not jogador.espiritos.has(sel):
		return
	var enc := Reliquias.encaixes(jogador, sel)
	for i in enc.size():
		var uid := Reliquias.no_encaixe(jogador, sel, i)
		var r := Reliquias.buscar(jogador, uid)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(724 + [0, 22, 22, 0][i], 168 + i * 92)
		b.size = Vector2(76, 76)
		var borda := Tema.OURO if i == encaixe else (Reliquias.cor(r.raridade) if not r.is_empty() else Tema.BORDA)
		b.add_theme_stylebox_override("normal", Tema.caixa(Color(Tema.PAINEL_2, 0.92), 38, borda, 3, 4))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f72"), 38, Tema.OURO, 3, 4))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), 38, Tema.OURO, 3, 4))
		add_child(b)
		if not r.is_empty():
			var ic := Tema.icone_item(Reliquias.icone(r.id), 56)
			ic.position = Vector2(10, 10)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
			b.tooltip_text = "%s\n%s" % [Reliquias.nome(r), Reliquias.texto_efeito(r)]
		else:
			var l := Tema.label("+" if enc[i].aberto else "🔒\n%d★" % enc[i].estrela, 15 if not enc[i].aberto else 30, Tema.TEXTO_SUAVE)
			l.size = Vector2(76, 76)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
			b.tooltip_text = "Encaixe livre: escolha uma relíquia" if enc[i].aberto else "Abre com %d estrelas" % enc[i].estrela
		b.pressed.connect(func():
			encaixe = i
			aba = "reliquias"
			_confirmar = ""
			msg = ""
			_montar())
	var y := 136
	for cid in Reliquias.conjuntos_ativos(jogador, sel):
		var l := Tema.label(Reliquias.texto_conjunto(cid), 14, Tema.BOM, true)
		l.position = Vector2(300, y)
		l.size = Vector2(520, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		y += 20


func _montar_reliquias(v: VBoxContainer) -> void:
	var tem := jogador.espiritos.has(sel)
	var enc := Reliquias.encaixes(jogador, sel) if tem else []
	if tem and encaixe >= 0 and encaixe < enc.size():
		v.add_child(Tema.label("%s · encaixe %d" % [Espiritos.dados(sel).nome, encaixe + 1], 16, Tema.OURO, true))
		if not enc[encaixe].aberto:
			v.add_child(Tema.label("Fechado: abre com %d estrelas." % enc[encaixe].estrela, 14, Tema.TEXTO_SUAVE))
		var uid := Reliquias.no_encaixe(jogador, sel, encaixe)
		if uid != "":
			v.add_child(_linha_reliquia(Reliquias.buscar(jogador, uid), true))
	else:
		var d := Tema.label("Clique num encaixe ao lado do espírito para pôr uma relíquia. Cada espírito tem mais encaixes conforme a raridade e as estrelas.", 14, Tema.TEXTO_SUAVE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(386, 0)
		v.add_child(d)
	v.add_child(Tema.label("Na bolsa", 15, Tema.TEXTO_SUAVE, true))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(390, 330)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	rol.add_child(lista)
	var soltas := jogador.reliquias.filter(func(r): return Reliquias.onde(jogador, String(r.uid)).is_empty())
	soltas.sort_custom(func(a, b): return Reliquias.RARIDADES.find(String(a.raridade)) > Reliquias.RARIDADES.find(String(b.raridade)))
	if soltas.is_empty():
		var n := Tema.label("Nenhuma relíquia solta. Elas caem em batalhas, torres, raids (o conjunto do reino), na mina (Forja Profunda), nos totens (Caçador de Estrelas) e nos baús.", 14, Tema.TEXTO_SUAVE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(380, 0)
		lista.add_child(n)
	# iguais de nível 1 numa linha só (com a Fusão, a bolsa junta dezenas de peças)
	var pilhas := {}
	for r in soltas:
		var k := "%s|%s" % [r.id, r.raridade] if int(r.nivel) <= 1 else String(r.uid)
		if not pilhas.has(k):
			pilhas[k] = {"r": r, "n": 0}
		pilhas[k].n += 1
	for k in pilhas:
		lista.add_child(_linha_reliquia(pilhas[k].r, false, int(pilhas[k].n)))


func _linha_reliquia(r: Dictionary, presa: bool, quantas := 1) -> Control:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 10, Reliquias.cor(r.raridade), 2, 6))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	c.add_child(h)
	h.add_child(Tema.icone_item(Reliquias.icone(r.id), 44))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Tema.label(Reliquias.nome(r) + ("  ×%d" % quantas if quantas > 1 else ""), 13, Reliquias.cor(r.raridade), true))
	var ef := Tema.label(Reliquias.texto_efeito(r) + "  ·  " + String(Reliquias.conjunto(r.id).nome), 12, Tema.TEXTO)
	ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # o efeito mais comprido alargava o painel para fora da tela
	ef.custom_minimum_size = Vector2(300, 0)
	v.add_child(ef)
	var bts := HBoxContainer.new()
	bts.add_theme_constant_override("separation", 4)
	v.add_child(bts)
	var uid := String(r.uid)
	if presa:
		bts.add_child(_mini("Tirar · %s Aço" % Rotina.milhar(int(Reliquias.cfg().custo_tirar_aco)), func():
			_resultado(Reliquias.tirar(jogador, sel, encaixe), "Relíquia de volta à bolsa.")))
	elif jogador.espiritos.has(sel) and encaixe >= 0:
		var motivo := Reliquias.pode_por(jogador, sel, encaixe, uid)
		var ocupado := Reliquias.no_encaixe(jogador, sel, encaixe) != ""
		var txt := "Confirmar (destrói a atual)" if _confirmar == uid else "Pôr no encaixe"
		var bp := _mini(txt, func():
			if ocupado and _confirmar != uid:
				_confirmar = uid
				msg = "A relíquia do encaixe será destruída. Clique de novo para confirmar, ou use Tirar antes."
				_montar()
				return
			_confirmar = ""
			_resultado(Reliquias.por(jogador, sel, encaixe, uid), "Relíquia presa ao espírito."))
		bp.disabled = motivo != ""
		bp.tooltip_text = motivo
		bts.add_child(bp)
		if motivo != "" and enc_aberto(encaixe):
			v.add_child(Tema.label(motivo, 11, Tema.RUIM))
	var cn := Reliquias.custo_nivel(r)
	var bf := _mini("Nível · %d Aço" % cn if cn > 0 else "Nível máx.", func():
		_resultado(Reliquias.fortalecer(jogador, uid), _texto_nivel(uid, int(r.nivel) + 1)))
	bf.disabled = cn <= 0 or jogador.inventario.aco_negro < cn
	bts.add_child(bf)
	if not presa:
		bts.add_child(_mini("Desmontar", func():
			var t := Reliquias.desmontar(jogador, uid)
			msg = t
			mudou.emit()
			_montar()))
	return c


func _mini(t: String, f: Callable) -> Button:
	var b := Tema.botao(t, f)
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(0, 28)
	return b


func _resultado(erro: String, ok: String) -> void:
	msg = erro if erro != "" else ok
	if erro == "":
		mudou.emit()
	_montar()


func enc_aberto(i: int) -> bool:
	var e := Reliquias.encaixes(jogador, sel)
	return i < e.size() and bool(e[i].aberto)


## O botão "Fechar [Esc]" do mundo volta para a frente depois de remontar a tela.
func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)


## Nos níveis 7, 9 e 10 de uma relíquia equipada a aura do mago acende ou cresce.
func _texto_nivel(uid: String, n: int) -> String:
	var t := "Relíquia no nível %d." % n
	if n in AuraMago.NIVEIS and String(AuraMago.fonte(jogador).get("uid", "")) == uid:
		t += [" A aura do mago acendeu!", " A aura do mago ficou mais forte!", " A aura do mago está no máximo!"][AuraMago.grau_do_nivel(n) - 1]
	return t
