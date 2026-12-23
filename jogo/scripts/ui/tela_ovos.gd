class_name TelaOvos
extends Control
## Tela de Ovos: em cima, as incubadoras acesas com o ovo dentro e os passos que faltam; no meio, os ovos
## guardados; embaixo, as quatro incubadoras de comprar e usar e, ao lado, o que pode sair do ovo escolhido.
## Clicar num ovo escolhe e abre a aba com todas as criaturas que podem sair dele (pedido do dono);
## "Usar" põe o escolhido naquela incubadora.

signal mudou
signal abrir_creche

var jogador: Jogador
var escolhido: Dictionary = {}  # testes: o ovo selecionado
var botoes := {}  # testes: {"usar_azul": Button, "comprar_azul": Button, "fixa": Button}
var aba: Control  # testes: a aba das criaturas do ovo
var _msg := ""
var _msg_cor := Tema.BOM


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.985)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	Ovos.preencher(jogador)
	var g := Ovos.guardados(jogador)
	if not g.is_empty():
		escolhido = _mais_raro(g)
	elif not Ovos.chocando(jogador).is_empty():
		escolhido = Ovos.chocando(jogador)[0]
	atualizar()


func _mais_raro(ovos: Array) -> Dictionary:
	var r: Dictionary = ovos[0]
	for o in ovos:
		if float(o.total) > float(r.total):
			r = o
	return r


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg := 0.0, forte := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.size = Vector2(larg, tam + 8)
		l.set_deferred("size", Vector2(larg, tam + 8))
	pai.add_child(l)
	return l


func atualizar() -> void:
	for n in get_children().slice(1):
		if not n.has_meta("fechar_modal"):
			n.queue_free()
	botoes = {}
	if not escolhido.is_empty() and not Ovos.lista(jogador).any(func(o): return is_same(o, escolhido)):
		escolhido = {}
	_txt("Ovos", 32, Tema.OURO, Vector2(40, 8), self, 0.0, true)
	_txt("Eles chocam nas incubadoras enquanto você anda jogando. Na Vigília os passos não contam.", 15, Tema.TEXTO_SUAVE, Vector2(142, 24), self)
	if bool(Creche.estado(jogador).aberta):  # quem já falou com a Cuidadora abre a Creche daqui
		var f := Creche.faltam(jogador)
		var cb := Tema.botao("Creche" if f < 0 else "Creche: ovo em %s" % Rotina.milhar(f), func(): abrir_creche.emit())
		cb.icon = DesenhoOvo.tex("ovo_comum")
		cb.add_theme_constant_override("icon_max_width", 24)
		cb.add_theme_font_size_override("font_size", 14)
		_botao(cb, Vector2(826, 10), Vector2(198, 38), self)
		botoes["creche"] = cb
	var aco := Tema.icone_item("aco_negro", 30)
	aco.position = Vector2(1040, 14)
	aco.size = Vector2(30, 30)
	add_child(aco)
	_txt("%s de Aço Negro" % Rotina.milhar(jogador.inventario.aco_negro), 18, Color("#a8ecff"), Vector2(1076, 16), self, 0.0, true)
	_montar_chocando()
	_montar_guardados()
	_montar_incubadoras()
	_montar_detalhe()
	for n in get_children():  # o Fechar do mundo fica por cima
		if n.has_meta("fechar_modal") and not n.is_queued_for_deletion():
			move_child(n, -1)


func _escolher(o: Dictionary) -> void:
	escolhido = o
	_msg = ""
	Som.efeito("ui_clique")
	atualizar.call_deferred()
	abrir_aba.call_deferred()


## Cartão clicável de um ovo.
func _toque(p: Control, o: Dictionary) -> void:
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_escolher(o))


# ---------------------------------------------------------------- incubadoras acesas

func _montar_chocando() -> void:
	var fixas := Ovos.chocando(jogador).filter(func(o): return Ovos.em(o) == "fixa")
	var outras := Ovos.chocando(jogador).filter(func(o): return Ovos.em(o) != "fixa")
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 54)
	sc.size = Vector2(1200, 236)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	sc.add_child(h)
	for i in int(Ovos.cfg().fixas):
		h.add_child(_cartao_inc("fixa", fixas[i] if i < fixas.size() else {}))
	for o in outras:
		h.add_child(_cartao_inc(Ovos.em(o), o))
	for i in range(int(Ovos.cfg().fixas) + outras.size(), 6):
		var p := Panel.new()
		p.custom_minimum_size = Vector2(190, 224)
		p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.35), 14, Color(Tema.BORDA, 0.35), 2, 0))
		_txt("+", 44, Color(Tema.TEXTO_SUAVE, 0.4), Vector2(0, 60), p, 190)
		_txt("Mais uma incubadora", 13, Color(Tema.TEXTO_SUAVE, 0.7), Vector2(0, 124), p, 190)
		_txt("choca outro ovo junto", 13, Color(Tema.TEXTO_SUAVE, 0.7), Vector2(0, 142), p, 190)
		h.add_child(p)


func _cartao_inc(tipo: String, o: Dictionary) -> Control:
	var inc := Ovos.incubadora(tipo)
	var cor := Color(String(inc.cor))
	var sel := not o.is_empty() and is_same(o, escolhido)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(190, 224)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.13), 14, Tema.OURO if sel else Color(cor, 0.9), 4 if sel else 2, 0))
	_txt(String(inc.nome) if float(inc.reduz) <= 0.0 else "%s  −%d%%" % [String(inc.nome).trim_prefix("Incubadora "), roundi(float(inc.reduz) * 100)], 14, cor.lightened(0.3), Vector2(0, 5), p, 190, true)
	var d := DesenhoOvo.new()
	d.inc = tipo
	d.position = Vector2(25, 22)
	d.size = Vector2(140, 134)
	p.add_child(d)
	if o.is_empty():
		_txt("Livre", 16, Tema.TEXTO_SUAVE, Vector2(0, 160), p, 190, true)
		_txt("Gire totens para achar ovos", 12, Tema.TEXTO_SUAVE, Vector2(0, 186), p, 190)
		return p
	var inf := Ovos.info(String(o.r))
	var cr := Color(String(inf.cor))
	d.raridade = String(o.r)
	d.prog = 1.0 - float(o.falta) / maxf(1.0, float(o.total))
	_txt(Ovos.nome_de(o), 16, cr.lightened(0.25), Vector2(0, 152), p, 190, true)
	var barra := ProgressBar.new()
	barra.show_percentage = false
	barra.add_theme_stylebox_override("fill", Tema.caixa(cr, 6, Color(0, 0, 0, 0), 0, 0))
	barra.add_theme_stylebox_override("background", Tema.caixa(Color("#0d0a1c"), 6, Tema.BORDA, 1, 0))
	barra.max_value = float(o.total)
	barra.value = float(o.total) - float(o.falta)
	barra.position = Vector2(14, 178)
	barra.set_deferred("size", Vector2(162, 13))
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(barra)
	_txt("Faltam %s passos" % Rotina.milhar(Ovos.passos(jogador, o)), 14, Tema.TEXTO, Vector2(0, 195), p, 190)
	_toque(p, o)
	return p


# ---------------------------------------------------------------- ovos guardados

func _montar_guardados() -> void:
	var g := Ovos.guardados(jogador)
	var maximo := int(Ovos.cfg().max_ovos)
	_txt("Ovos guardados", 18, Tema.TEXTO, Vector2(40, 296), self, 0.0, true)
	_txt("%d de %d ovos ao todo  ·  as 2 incubadoras do mago se enchem sozinhas  ·  chocados até hoje: %d" % [Ovos.lista(jogador).size(), maximo, int(jogador.diario.get("ovos_chocados", 0))], 13, Tema.TEXTO_SUAVE, Vector2(190, 301), self)
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 326)
	sc.size = Vector2(1200, 112)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	sc.add_child(h)
	for i in maxi(maximo, g.size()):
		var o: Dictionary = g[i] if i < g.size() else {}
		var sel := not o.is_empty() and is_same(o, escolhido)
		var cor := Color(String(Ovos.info(String(o.r)).cor)) if not o.is_empty() else Tema.BORDA
		var p := Panel.new()
		p.custom_minimum_size = Vector2(126, 104)
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.12) if not o.is_empty() else Color(Tema.PAINEL, 0.35), 12, Tema.OURO if sel else Color(cor, 0.85 if not o.is_empty() else 0.35), 4 if sel else 2, 0))
		h.add_child(p)
		if o.is_empty():
			continue
		var d := DesenhoOvo.new()
		d.raridade = String(o.r)
		d.prog = 1.0 - float(o.falta) / maxf(1.0, float(o.total))
		d.position = Vector2(30, 5)
		d.size = Vector2(66, 66)
		p.add_child(d)
		_txt(Ovos.nome_de(o).trim_prefix("Ovo ").trim_prefix("de "), 13, cor.lightened(0.3), Vector2(0, 68), p, 126, true)
		_txt("%s passos" % Rotina.milhar(ceili(float(o.falta))), 11, Tema.TEXTO_SUAVE, Vector2(0, 84), p, 126)
		_toque(p, o)


# ---------------------------------------------------------------- comprar e usar

func _montar_incubadoras() -> void:
	for i in Ovos.INCUBADORAS.size():
		var tipo: String = Ovos.INCUBADORAS[i]
		var inc := Ovos.incubadora(tipo)
		var cor := Color(String(inc.cor))
		var tem := jogador.inventario.quantidade(Ovos.item(tipo))
		var p := Panel.new()
		p.position = Vector2(40 + i * 196, 446)
		p.size = Vector2(188, 254)
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.16), 14, cor, 2, 0))
		add_child(p)
		_txt(String(inc.nome), 16, cor.lightened(0.3), Vector2(0, 6), p, 188, true)
		var ic := Tema.icone_item(Ovos.item(tipo), 96)
		ic.position = Vector2(46, 26)
		ic.size = Vector2(96, 96)
		p.add_child(ic)
		var q := _txt("×%d" % tem, 20, Tema.OURO if tem > 0 else Tema.TEXTO_SUAVE, Vector2(142, 92), p, 0.0, true)
		q.add_theme_constant_override("outline_size", 6)
		q.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
		var red := roundi(float(inc.reduz) * 100)
		_txt("−%d%% de passos" % red if red > 0 else "Passos normais", 17, Tema.TEXTO, Vector2(0, 122), p, 188, true)
		var usar := Tema.botao("Usar", _usar.bind(tipo), tem > 0)
		var pode := not escolhido.is_empty() and Ovos.em(escolhido) in ["", "fixa"]
		if pode:
			usar.text = "Usar: %s passos" % Rotina.milhar(Ovos.passos(jogador, escolhido, tipo))
		usar.disabled = tem == 0 or not pode
		usar.add_theme_font_size_override("font_size", 14)
		_botao(usar, Vector2(10, 152), Vector2(168, 42), p)
		botoes["usar_" + tipo] = usar
		var compra := Tema.botao(Rotina.milhar(int(inc.preco)), _comprar.bind(tipo))
		compra.tooltip_text = "Comprar por %s de Aço Negro" % Rotina.milhar(int(inc.preco))
		compra.icon = DesenhoOvo.tex("aco_negro")
		compra.add_theme_constant_override("icon_max_width", 22)
		compra.add_theme_font_size_override("font_size", 14)
		compra.disabled = jogador.inventario.aco_negro < int(inc.preco)
		_botao(compra, Vector2(10, 201), Vector2(168, 42), p)
		botoes["comprar_" + tipo] = compra


func _botao(b: Button, p: Vector2, tam: Vector2, pai: Control) -> void:
	b.position = p
	b.custom_minimum_size = tam
	b.clip_text = true
	b.set_deferred("size", tam)
	pai.add_child(b)


func _usar(tipo: String) -> void:
	var erro := Ovos.por(jogador, escolhido, tipo)
	if erro == "":
		_dizer("%s na %s!" % [Ovos.nome_de(escolhido), Ovos.incubadora(tipo).nome], true)
		Som.efeito("conquista")
		mudou.emit()
	else:
		_dizer(erro, false)
	atualizar.call_deferred()


func _comprar(tipo: String) -> void:
	var erro := Ovos.comprar(jogador, tipo)
	_dizer(erro if erro != "" else "%s comprada!" % Ovos.incubadora(tipo).nome, erro == "")
	Som.efeito("ui_erro" if erro != "" else "moeda")
	if erro == "":
		mudou.emit()
	atualizar.call_deferred()


func _dizer(t: String, bom: bool) -> void:
	_msg = t
	_msg_cor = Tema.BOM if bom else Tema.RUIM


# ---------------------------------------------------------------- o que pode sair

func _montar_detalhe() -> void:
	var p := Panel.new()
	p.position = Vector2(828, 446)
	p.size = Vector2(412, 212)
	add_child(p)
	if escolhido.is_empty():
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 0))
		_txt("Ovos que os totens dão", 17, Tema.TEXTO, Vector2(0, 8), p, 412, true)
		var total := 0.0
		for r in Ovos.ORDEM:
			total += float(Ovos.info(r).peso)
		var y := 38
		for r in Ovos.ORDEM:
			var inf := Ovos.info(r)
			if float(inf.peso) <= 0.0:
				continue
			var ic := Tema.icone_item("ovo_" + r, 28)
			ic.position = Vector2(18, y)
			ic.size = Vector2(28, 28)
			p.add_child(ic)
			_txt("%s (%s)" % [inf.nome, inf.cor_nome], 15, Color(String(inf.cor)).lightened(0.2), Vector2(54, y + 2), p)
			_txt("%d%%" % roundi(float(inf.peso) / total * 100), 15, Tema.OURO, Vector2(246, y + 2), p, 0.0, true)
			_txt("%s passos" % Rotina.milhar(int(inf.distancia)), 14, Tema.TEXTO_SUAVE, Vector2(300, y + 3), p)
			y += 33
		_mensagem()
		return
	var inf := Ovos.info(String(escolhido.r))
	var cor := Color(String(inf.cor))
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.12), 14, cor, 2, 0))
	_txt(Ovos.nome_de(escolhido), 20, cor.lightened(0.25), Vector2(16, 6), p, 0.0, true)
	# chances por raridade de criatura, e os retratos (quem você nunca pegou fica em silhueta)
	var ch := Ovos.chances_de(escolhido)
	var nomes := {"comum": "comum", "incomum": "incomum", "rara": "rara", "epica": "épica", "lendaria": "lendária"}
	var partes: Array = []
	for r in ch:
		partes.append("%d%% %s" % [roundi(float(ch[r]) * 100), nomes.get(r, r)])
	_txt("Sai uma criatura:  " + "  ou  ".join(partes) + ("  (sempre Cintilante)" if bool(inf.get("cintilante", false)) else ""), 14, Tema.TEXTO, Vector2(16, 48), p)
	var ids: Array = []
	var ordem: Array = ch.keys()
	ordem.reverse()  # as mais raras primeiro
	for r in ordem:
		ids.append_array(Ovos.especies_de(escolhido, String(r)).map(func(id): return [id, r]))
	var ver := Tema.botao("Ver as %d criaturas" % ids.size() if ids.size() > 1 else "Ver a criatura", abrir_aba)
	ver.add_theme_font_size_override("font_size", 13)
	_botao(ver, Vector2(222, 5), Vector2(180, 28), p)
	botoes["ver"] = ver
	if Ovos.da_creche(escolhido):
		_txt("Filhote da Creche: dois dos três IVs", 14, Color("#ffb3d9"), Vector2(80, 84), p)
		_txt("vieram do pai ou da mãe.", 14, Color("#ffb3d9"), Vector2(80, 104), p)
	var sc := ScrollContainer.new()
	sc.position = Vector2(12, 72)
	sc.size = Vector2(390, 92)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	sc.add_child(g)
	for par in ids:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(50, 50)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.tooltip_text = String(Dados.especies[par[0]].nome)
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#0d0a1c"), 8, Tema.OURO if String(par[1]) == "lendaria" else Tema.BORDA, 2 if String(par[1]) == "lendaria" else 1, 0))
		var im := TextureRect.new()
		im.texture = load("res://arte/criaturas/%s.png" % par[0])
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(3, 3)
		im.size = Vector2(44, 44)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(im)
		g.add_child(c)
	if Ovos.em(escolhido) == "":
		var troca := Ovos.fixo_a_trocar(jogador) if Ovos.fixas_livres(jogador) == 0 else {}
		var b := Tema.botao("Chocar na Incubadora do Mago" if troca.is_empty() else "Trocar com o %s (faltam %s)" % [Ovos.nome_de(troca), Rotina.milhar(Ovos.passos(jogador, troca))], _usar.bind("fixa"))
		b.add_theme_font_size_override("font_size", 14)
		_botao(b, Vector2(12, 167), Vector2(388, 36), p)
		botoes["fixa"] = b
	else:
		_txt("Chocando: faltam %s passos" % Rotina.milhar(Ovos.passos(jogador, escolhido)), 16, Tema.BOM, Vector2(0, 172), p, 412, true)
	_mensagem()


func _mensagem() -> void:
	if _msg != "":
		var l := _txt(_msg, 15, _msg_cor, Vector2(828, 668), self, 0.0, true)
		l.size = Vector2(280, 24)


# ---------------------------------------------------------------- aba: tudo o que pode sair do ovo

const NOMES_GRUPO := {"comum": "Comuns", "incomum": "Incomuns", "rara": "Raras", "epica": "Épicas", "lendaria": "Lendárias"}


## Fecha a aba, se estiver aberta. Devolve se fechou algo (o Esc do mundo pergunta antes de fechar a tela).
func fechar_aba() -> bool:
	if not is_instance_valid(aba) or aba.is_queued_for_deletion():
		return false
	aba.queue_free()
	aba = null
	Som.efeito("ui_fechar")
	return true


func abrir_aba() -> void:
	if escolhido.is_empty():
		return
	if is_instance_valid(aba):
		aba.queue_free()
	var inf := Ovos.info(String(escolhido.r))
	var cor := Color(String(inf.cor))
	aba = Control.new()
	aba.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aba.z_index = 20
	aba.mouse_filter = Control.MOUSE_FILTER_STOP
	aba.gui_input.connect(func(ev: InputEvent):  # clicar fora fecha
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			fechar_aba())
	aba.set_meta("fechar_modal", true)  # sobrevive quando a tela se remonta
	add_child(aba)
	var escuro := ColorRect.new()
	escuro.color = Color(0.02, 0.01, 0.05, 0.8)
	escuro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aba.add_child(escuro)
	var p := Panel.new()
	p.position = Vector2(60, 24)
	p.size = Vector2(1160, 672)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.06), 18, cor, 3, 0))
	aba.add_child(p)
	var ovo := DesenhoOvo.new()
	ovo.raridade = String(escolhido.r)
	ovo.prog = 1.0 - float(escolhido.falta) / maxf(1.0, float(escolhido.total))
	ovo.position = Vector2(20, 8)
	ovo.size = Vector2(92, 92)
	p.add_child(ovo)
	var ch := Ovos.chances_de(escolhido)
	var ordem: Array = ch.keys()
	ordem.reverse()  # as mais raras primeiro
	var total := 0
	var tenho := 0
	var grupos: Array = []
	for r in ordem:
		var ids := Ovos.especies_de(escolhido, String(r))
		var meus := ids.filter(func(id): return ArteCriatura.estado_especie(jogador, id) == "capturada").size()
		total += ids.size()
		tenho += meus
		grupos.append([String(r), ids, meus])
	_txt("O que pode sair do %s" % Ovos.nome_de(escolhido), 28, cor.lightened(0.3), Vector2(122, 12), p, 0.0, true)
	var onde := "faltam %s passos" % Rotina.milhar(Ovos.passos(jogador, escolhido)) if Ovos.em(escolhido) != "" else "guardado, %s passos" % Rotina.milhar(ceili(float(escolhido.falta)))
	_txt("%d criaturas  ·  você já tem %d  ·  %s  ·  +%d fragmentos ao chocar%s" % [total, tenho, onde, Ovos.fragmentos_de(escolhido) + 3, "  ·  sempre Cintilante" if bool(inf.get("cintilante", false)) else ""], 15, Tema.TEXTO_SUAVE, Vector2(122, 52), p)
	var volta := Tema.botao("Voltar [Esc]", fechar_aba)
	_botao(volta, Vector2(1010, 18), Vector2(132, 42), p)
	var sc := ScrollContainer.new()
	sc.position = Vector2(20, 104)
	sc.size = Vector2(1124, 494)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	for g in grupos:
		var cg := Color(String(AberturaOvo.CORES.get(g[0], "#ffffff")))
		var pct := float(ch[g[0]]) * 100.0
		v.add_child(Tema.label("%s  ·  %d%% de chance  ·  %s%% cada  ·  você tem %d de %d" % [NOMES_GRUPO.get(g[0], g[0]), roundi(pct), ("%.1f" % (pct / g[1].size())).replace(".", ","), g[2], g[1].size()], 18, cg.lightened(0.15), true))
		var gr := GridContainer.new()
		gr.columns = 8
		gr.add_theme_constant_override("h_separation", 10)
		gr.add_theme_constant_override("v_separation", 10)
		v.add_child(gr)
		for id in g[1]:
			gr.add_child(_cartao_criatura(String(id), cg))
	_rodape_aba(p)


func _cartao_criatura(id: String, cor: Color) -> Control:
	var tem := ArteCriatura.estado_especie(jogador, id) == "capturada"
	var c := Panel.new()
	c.custom_minimum_size = Vector2(128, 146)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f0b20").lerp(cor, 0.12), 12, cor if not tem else Color(cor, 0.45), 2, 0))
	var im := TextureRect.new()
	im.texture = load("res://arte/criaturas/%s.png" % id)
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = Vector2(14, 5)
	im.size = Vector2(100, 94)
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(im)
	_txt(String(Dados.especies[id].nome), 14, Tema.TEXTO, Vector2(2, 100), c, 124, true)
	_txt("✓ Você tem" if tem else "Nova!", 12, Tema.BOM if tem else Tema.OURO, Vector2(2, 121), c, 124)
	return c


## No pé da aba: pôr o ovo para chocar dali mesmo.
func _rodape_aba(p: Control) -> void:
	var inc := Ovos.em(escolhido)
	if inc != "" and inc != "fixa":
		_txt("Chocando na %s." % Ovos.incubadora(inc).nome, 17, Tema.BOM, Vector2(0, 622), p, 1160, true)
		return
	var h := HBoxContainer.new()
	h.position = Vector2(20, 612)
	h.size = Vector2(1120, 44)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(Tema.label("Chocando na do Mago. Acelerar com:" if inc == "fixa" else "Chocar com:", 16, Tema.TEXTO))
	var tipos: Array = Ovos.INCUBADORAS.filter(func(t): return jogador.inventario.quantidade(Ovos.item(t)) > 0 and not (inc == "fixa" and t == "normal"))
	if inc == "":
		tipos.push_front("fixa")
	for t in tipos:
		var nome := "Do Mago" if t == "fixa" else String(Ovos.incubadora(t).nome).trim_prefix("Incubadora ")
		var b := Tema.botao("%s: %s passos" % [nome, Rotina.milhar(Ovos.passos(jogador, escolhido, t))], func():
			fechar_aba()
			_usar(t), t != "fixa")
		b.icon = DesenhoOvo.tex(Ovos.item(t))
		b.add_theme_constant_override("icon_max_width", 30)
		b.add_theme_font_size_override("font_size", 14)
		h.add_child(b)
	if tipos.is_empty():
		h.add_child(Tema.label("compre uma incubadora colorida na tela de Ovos.", 15, Tema.TEXTO_SUAVE))
