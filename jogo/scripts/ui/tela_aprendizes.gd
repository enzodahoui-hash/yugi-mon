class_name TelaAprendizes
extends Control
## Tela dos aprendizes (H5), aberta pelo estábulo ou quando a Diretora apresenta uma vaga.
## Com vaga aberta mostra os 3 candidatos para escolher; senão, a ficha de cada aprendiz:
## posto, progresso, vitórias, raids, Místico favorito e os até 3 Místicos emprestados.
## Regras em scripts/core/aprendizes.gd.

signal escolheu(id: String)

var jogador: Jogador
var rng := RandomNumberGenerator.new()
## Mostra a escolha de candidatos (se houver vaga) em vez das fichas.
var modo_escolha := false
var _corpo: Control
var _msg: Label
var _seletor: Control


func _ready() -> void:
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	rng.randomize()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_corpo = Control.new()
	_corpo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_corpo)
	_msg = Tema.label("", 17, Tema.BOM, true)
	_msg.position = Vector2(40, 666)
	_msg.size = Vector2(1060, 30)
	add_child(_msg)
	atualizar()


func atualizar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	if modo_escolha and Aprendizes.vaga_pendente(jogador):
		_montar_escolha()
	else:
		modo_escolha = false
		_montar_fichas()


func _titulo(t: String, sub: String) -> void:
	var l := Tema.label(t, 30, Tema.OURO, true)
	l.position = Vector2(40, 18)
	_corpo.add_child(l)
	var s := Tema.label(sub, 15, Tema.TEXTO_SUAVE)
	s.position = Vector2(40, 62)
	s.size = Vector2(1200, 24)
	_corpo.add_child(s)


# ---------------------------------------------------------------- escolha

func _montar_escolha() -> void:
	var vaga := jogador.aprendizes.size() + 1
	_titulo("Escolha seu %dº aprendiz" % vaga, "Alunos da Academia Arcana. Cada um luta melhor com Místicos do próprio elemento (+%d%% de ATK e DEF)." % roundi(float(Aprendizes.dados().bonus_elemento) * 100))
	var h := HBoxContainer.new()
	h.position = Vector2(40, 110)
	h.add_theme_constant_override("separation", 24)
	_corpo.add_child(h)
	for id in Aprendizes.candidatos(jogador, rng):
		var c := Aprendizes.candidato(id)
		var p := _cartao(390, 500)
		h.add_child(p)
		var v: VBoxContainer = p.get_child(0)
		var topo := HBoxContainer.new()
		topo.add_theme_constant_override("separation", 14)
		v.add_child(topo)
		topo.add_child(retrato(id, 110))
		var tv := VBoxContainer.new()
		topo.add_child(tv)
		tv.add_child(Tema.label(String(c.nome), 26, Tema.TEXTO, true))
		tv.add_child(Tema.etiqueta_elemento(String(c.elemento)))
		tv.add_child(Tema.label(String(c.personalidade), 15, Tema.TEXTO_SUAVE))
		var fala := Tema.label("“%s”" % c.fala, 17)
		fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fala.custom_minimum_size = Vector2(350, 90)
		v.add_child(fala)
		var carta := Aprendizes.carta_propria(String(c.elemento))
		var info := Tema.label("Carta própria como Adepto: %s" % (Dados.cartas[carta].nome if carta != "" else "—"), 14, Tema.TEXTO_SUAVE)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(350, 0)
		v.add_child(info)
		var esp := Control.new()
		esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(esp)
		var b := Tema.botao("Escolher %s" % c.nome, _escolher.bind(String(id)), true)
		b.custom_minimum_size = Vector2(0, 52)
		v.add_child(b)


func _escolher(id: String) -> void:
	if Aprendizes.escolher(jogador, id) != "":
		return
	_msg.text = "%s agora é seu aprendiz! Empreste Místicos para treinar junto." % Aprendizes.candidato(id).nome
	modo_escolha = false
	escolheu.emit(id)
	atualizar()


# ---------------------------------------------------------------- fichas

func _montar_fichas() -> void:
	var prox := Aprendizes.proxima_vaga(jogador.nivel)
	var sub := "Empreste até %d Místicos a cada aprendiz. Eles continuam seus; um devolvido só pode ser emprestado de novo depois de 1 dia." % int(Aprendizes.dados().max_misticos)
	if prox > 0:
		sub += "  Próxima vaga no nível %d." % prox
	_titulo("Aprendizes", sub)
	if jogador.aprendizes.is_empty() and not Aprendizes.vaga_pendente(jogador):
		var l := Tema.label("Quando você se tornar Mago Formado (nível %d), a Diretora Ilvara vai apresentar os alunos da Academia Arcana para você escolher seu primeiro aprendiz." % int(Aprendizes.dados().niveis_vaga[0]), 20, Tema.TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(140, 260)
		l.size = Vector2(1000, 120)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_corpo.add_child(l)
		return
	var h := HBoxContainer.new()
	h.position = Vector2(40, 100)
	h.add_theme_constant_override("separation", 24)
	_corpo.add_child(h)
	for a in jogador.aprendizes:
		h.add_child(_ficha(a))
	if Aprendizes.vaga_pendente(jogador):
		var p := _cartao(390, 548)
		h.add_child(p)
		var v: VBoxContainer = p.get_child(0)
		var l := Tema.label("Há uma vaga aberta!", 22, Tema.OURO, true)
		v.add_child(l)
		v.add_child(Tema.label("Escolha entre 3 alunos da Academia.", 15, Tema.TEXTO_SUAVE))
		var b := Tema.botao("Ver candidatos", func():
			modo_escolha = true
			atualizar(), true)
		b.custom_minimum_size = Vector2(0, 52)
		v.add_child(b)


func _ficha(a: Dictionary) -> Control:
	var p := _cartao(390, 548)
	var v: VBoxContainer = p.get_child(0)
	var c := Aprendizes.candidato(String(a.id))
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	v.add_child(topo)
	topo.add_child(retrato(String(a.id), 84))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	topo.add_child(tv)
	tv.add_child(Tema.label(String(c.nome), 24, Tema.TEXTO, true))
	var ph := HBoxContainer.new()
	ph.add_child(Tema.etiqueta_elemento(String(c.elemento)))
	ph.add_child(Tema.label("  " + String(Aprendizes.posto(a).nome), 17, Tema.OURO, true))
	tv.add_child(ph)
	tv.add_child(Tema.label(String(c.personalidade), 13, Tema.TEXTO_SUAVE))
	# progresso de posto
	var prox := Aprendizes.proximo_posto(a)
	var txt := "Posto máximo." if prox.is_empty() else "Próximo: %s — batalhas %d/%d%s" % [prox.nome, int(a.batalhas), int(prox.batalhas),
		(" · raids %d/%d" % [int(a.raids), int(prox.raids)]) if int(prox.raids) > 0 else ""]
	v.add_child(Tema.label(txt, 14, Tema.TEXTO))
	var pt := Tema.label(String(Aprendizes.posto(a).texto), 13, Tema.TEXTO_SUAVE)
	pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pt.custom_minimum_size = Vector2(350, 36)
	v.add_child(pt)
	var fav := jogador.buscar(Aprendizes.favorito(a))
	v.add_child(Tema.label("Vitórias %d · Batalhas %d · Raids %d" % [int(a.vitorias), int(a.batalhas), int(a.raids)], 14, Tema.TEXTO))
	v.add_child(Tema.label("Favorito: %s" % (fav.nome_exibido() if fav else "—"), 14, Tema.TEXTO_SUAVE))
	v.add_child(Tema.label("Místicos emprestados (%d/%d) · lutam até o nível %d" % [a.emprestados.size(), int(Aprendizes.dados().max_misticos),
		Aprendizes.limite_nivel(a, jogador.nivel)], 15, Tema.OURO, true))
	for uid in a.emprestados:
		var m := jogador.buscar(uid)
		if m == null:
			continue
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		v.add_child(linha)
		linha.add_child(_mini(m))
		var nl := Tema.label("%s%s\nNv %d%s" % [m.nome_exibido(), m.marcas(), m.nivel, "  ✦ elemento dele" if Aprendizes.elemento(a) in m.elementos else ""], 14)
		nl.custom_minimum_size = Vector2(210, 0)
		linha.add_child(nl)
		linha.add_child(Tema.botao("Devolver", _devolver.bind(String(uid))))
	var esp := Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(esp)
	var b := Tema.botao("Emprestar Místico", _abrir_seletor.bind(a), true)
	b.custom_minimum_size = Vector2(0, 46)
	b.disabled = a.emprestados.size() >= int(Aprendizes.dados().max_misticos)
	v.add_child(b)
	return p


func _devolver(uid: String) -> void:
	var m := jogador.buscar(uid)
	if Aprendizes.devolver(jogador, uid):
		_msg.text = "%s voltou para você." % m.nome_exibido()
	atualizar()


func _abrir_seletor(a: Dictionary) -> void:
	if _seletor:
		_seletor.queue_free()
	_seletor = ColorRect.new()
	(_seletor as ColorRect).color = Color(0, 0, 0, 0.75)
	_seletor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_seletor)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2, 18))
	p.position = Vector2(140, 60)
	p.size = Vector2(1000, 600)
	_seletor.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Tema.label("Emprestar para %s (%s)" % [Aprendizes.nome(a), Dados.nome_elemento(Aprendizes.elemento(a))], 22, Tema.OURO, true))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 470)
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	var lista := jogador.estabulo.duplicate()
	lista.sort_custom(func(x, y): return (Aprendizes.elemento(a) in x.elementos) and not (Aprendizes.elemento(a) in y.elementos) or \
		((Aprendizes.elemento(a) in x.elementos) == (Aprendizes.elemento(a) in y.elementos) and x.pm() > y.pm()))
	for m in lista:
		var motivo := Aprendizes.motivo_nao_emprestar(jogador, a, m.uid)
		var linha := HBoxContainer.new()
		linha.custom_minimum_size = Vector2(460, 56)
		linha.add_theme_constant_override("separation", 8)
		g.add_child(linha)
		linha.add_child(_mini(m))
		var nl := Tema.label("%s%s · Nv %d · PM %d%s\n%s" % [m.nome_exibido(), m.marcas(), m.nivel, m.pm(), "  ✦" if Aprendizes.elemento(a) in m.elementos else "",
			motivo if motivo != "" else ("no seu time" if m.uid in jogador.time_ids else "no estábulo")], 13, Tema.TEXTO if motivo == "" else Tema.TEXTO_SUAVE)
		nl.custom_minimum_size = Vector2(250, 0)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(nl)
		var b := Tema.botao("Emprestar", _emprestar.bind(String(a.id), m.uid))
		b.disabled = motivo != ""
		linha.add_child(b)
	v.add_child(Tema.botao("Cancelar", func():
		_seletor.queue_free()
		_seletor = null))


func _emprestar(aid: String, uid: String) -> void:
	var r := Aprendizes.emprestar(jogador, aid, uid)
	_msg.text = r if r != "" else "%s foi treinar com %s." % [jogador.buscar(uid).nome_exibido(), Aprendizes.nome(Aprendizes.buscar(jogador, aid))]
	if _seletor:
		_seletor.queue_free()
		_seletor = null
	atualizar()


# ---------------------------------------------------------------- peças

func _cartao(w: int, h: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.BORDA, 2, 16))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return p


func _mini(m: Mistico) -> Control:
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.custom_minimum_size = Vector2(52, 52)
	a.animar = false
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a


## Retrato do aprendiz: a arte em arte/personagens/aprendiz_<id>_neutro.png quando existir;
## senão, um medalhão na cor do elemento com a inicial do nome.
static func retrato(id: String, tam: int) -> Control:
	var cam := "res://arte/personagens/aprendiz_%s_neutro.png" % id
	if ResourceLoader.exists(cam):
		var t := TextureRect.new()
		t.texture = load(cam)
		t.custom_minimum_size = Vector2(tam, tam)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return t
	var c := Aprendizes.candidato(id)
	var cor := Tema.cor_elemento(String(c.get("elemento", "neutro")))
	var r := Control.new()
	r.custom_minimum_size = Vector2(tam, tam)
	r.draw.connect(func():
		var centro := Vector2(tam, tam) * 0.5
		r.draw_circle(centro, tam * 0.5, cor.darkened(0.55))
		r.draw_circle(centro, tam * 0.44, cor.darkened(0.15))
		r.draw_arc(centro, tam * 0.47, 0, TAU, 48, Tema.OURO, 3.0)
		var f := r.get_theme_default_font()
		var ini := String(c.get("nome", "?")).substr(0, 1)
		var fs := int(tam * 0.5)
		var w := f.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		r.draw_string_outline(f, Vector2(centro.x - w * 0.5, centro.y + fs * 0.36), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
		r.draw_string(f, Vector2(centro.x - w * 0.5, centro.y + fs * 0.36), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE))
	return r
