class_name TelaCriador
extends Control
## Painel do modo criador (F1): nível, XP, time, doces, frutas, selos e moedas. Regras em core/criador.gd.

signal mudou

const DOCES := ["doce_universal", "doce_animo", "jabuticaba_runica", "pitanga_dourada", "caja_gemeo"]
const SELOS := ["selo_cobre", "selo_prata", "selo_ouro", "selo_diamante"]
const MOEDAS := [["aco", "Aço Negro", 50000], ["essencia_arcana", "Gema Arcana", 500], ["essencia_mistica", "Seiva Arcana", 5000], ["lumes", "Lumes", 1000], ["po_arcano", "Pó Arcano", 5000], ["po_espiritual", "Pó Espiritual", 200]]

var jogador: Jogador
var botoes := {}  # testes
var msg := ""
var copiou := false
var aba := ""         # "" = painel de sempre; senão, uma de Criador.ABAS
var pagina := 0
var busca := ""

const POR_PAGINA := 24


func _ready() -> void:
	theme = Tema.obter()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	var f := ColorRect.new()
	f.color = Color(0.03, 0.02, 0.08, 0.93)
	f.size = size
	add_child(f)
	move_child(f, 0)
	_txt("Modo criador", 30, Tema.OURO, Vector2(30, 14))
	_txt("Este é um jogo separado: o seu de verdade não muda.", 16, Tema.TEXTO_SUAVE, Vector2(270, 26))
	for i in 2:
		var bt := _bt(["Mago e moedas", "Tudo do jogo"][i], func():
			aba = "" if i == 0 else "itens"
			pagina = 0
			busca = ""
			msg = ""
			_montar(), (aba == "") == (i == 0))
		bt.position = Vector2(700 + i * 184, 14)
		bt.size = Vector2(176, 42)
		add_child(bt)
		botoes["modo%d" % i] = bt
	var mx := _bt("Pôr tudo no máximo", func():
		JanelaSim.pedir(self, "Pôr tudo no máximo?", "Mago no nível máximo, Oficina toda comprada, espíritos, relíquias e armadura no topo. Suas criaturas não mudam.", "Pôr no máximo", _maximo, "Cancelar"), true)
	mx.position = Vector2(1068, 14)
	mx.size = Vector2(188, 42)
	add_child(mx)
	botoes["maximo"] = mx
	if aba != "":
		_tudo()
		_pe()
		return
	# mago
	var p := _painel(Rect2(24, 66, 604, 190), "Mago: nível %d" % jogador.nivel)
	_linha(p, 44, [["−10", _nivel.bind(-10)], ["−1", _nivel.bind(-1)], ["+1", _nivel.bind(1)], ["+5", _nivel.bind(5)], ["+10", _nivel.bind(10)], ["Máximo", _nivel.bind(99)]], "nivel")
	_linha(p, 92, [["+1.000 XP", _xp.bind(1000)], ["+10.000 XP", _xp.bind(10000)], ["+100.000 XP", _xp.bind(100000)]], "xp")
	_linha(p, 140, [1, 2, 5, 10, 50].map(func(n): return ["XP ×%d" % n, func(): _feito("Todo XP agora vale ×%d." % n, func(): Criador.xp_vezes = n), Criador.xp_vezes == n]), "vezes")
	# time
	var nomes := ", ".join(jogador.time().map(func(m): return "%s Nv %d" % [m.nome_exibido(), m.nivel]))
	p = _painel(Rect2(24, 268, 604, 190), "Time")
	var l := _txt(nomes if nomes != "" else "Nenhuma criatura no time.", 14, Tema.TEXTO_SUAVE, Vector2(80, 14), p)
	l.size = Vector2(510, 22)
	l.clip_text = true
	_linha(p, 44, [["−5 níveis", _time.bind(-5)], ["+1 nível", _time.bind(1)], ["+5 níveis", _time.bind(5)], ["Nível máximo", _time.bind(99)]], "time")
	_linha(p, 92, [["+50 fragmentos do time", func(): _feito("+50 fragmentos de cada família do time.", func(): Criador.fragmentos_do_time(jogador, 50))],
		["+500 fragmentos do time", func(): _feito("+500 fragmentos de cada família do time.", func(): Criador.fragmentos_do_time(jogador, 500))]], "frag")
	_linha(p, 140, [["Curar todas as criaturas", func(): _feito("Todas curadas.", func(): Criador.curar(jogador))]], "curar")
	# espíritos e jogo de verdade
	p = _painel(Rect2(24, 470, 604, 172), "Espíritos e jogo")
	_linha(p, 44, [["Todos os espíritos", func(): _feito("Todos os espíritos na coleção.", func():
			for e in Espiritos.lista():
				if not jogador.espiritos.has(String(e.id)):
					Espiritos.ganhar(jogador, String(e.id)))],
		["+4 cópias de cada", func(): _feito("+4 cópias de cada espírito que você tem.", func():
			for id in jogador.espiritos:
				jogador.espiritos[id]["copias"] = Espiritos.copias(jogador, id) + 4)]], "esp")
	_linha(p, 92, [["Copiar o meu jogo para cá", _copiar], ["Voltar ao meu jogo", _sair]], "copiar")
	botoes.copiar0.disabled = not Criador.tem_de_verdade()
	_txt("Copiar apaga o jogo do criador e volta ao menu.", 13, Tema.TEXTO_SUAVE, Vector2(16, 142), p)
	# doces e frutas, selos, moedas
	p = _painel(Rect2(644, 66, 612, 576), "Doces, frutas, selos e moedas")
	var y := 44.0
	for id in DOCES + SELOS:
		_item(p, id, String(Dados.itens[id].nome), 10, y)
		y += 35.0
	for m in MOEDAS:
		_item(p, m[0], m[1], m[2], y)
		y += 35.0
	_pe()


func _maximo() -> void:
	_feito("Tudo no máximo.", func(): Criador.no_maximo(jogador))


## A página "Tudo do jogo": uma aba por tipo de coisa, com busca.
func _tudo() -> void:
	var larg := 1232.0 / Criador.ABAS.size()
	for i in Criador.ABAS.size():
		var id := String(Criador.ABAS[i][0])
		var b := _bt(Criador.ABAS[i][1], func():
			aba = id
			pagina = 0
			busca = ""
			msg = ""
			_montar(), aba == id)
		b.position = Vector2(24 + i * larg, 68)
		b.size = Vector2(larg - 6, 42)
		add_child(b)
		botoes["aba_" + id] = b
	var l := Criador.catalogo(jogador, aba)
	if busca != "":
		l = l.filter(func(x): return busca.to_lower() in String(x.nome).to_lower())
	var unicos: bool = not l.is_empty() and l[0].unico
	var ed := LineEdit.new()
	ed.placeholder_text = "Buscar nome"
	ed.text = busca
	ed.position = Vector2(24, 116)
	ed.size = Vector2(300, 40)
	ed.text_submitted.connect(func(t):
		busca = t
		pagina = 0
		_montar())
	add_child(ed)
	botoes["busca"] = ed
	var todos := _bt("Dar todos desta aba" if unicos else "Dar 10 de cada desta aba", func(): _feito("Aba inteira entregue.", func(): Criador.dar_aba(jogador, aba, 10 if aba != "armaduras" else 1)), true)
	if aba == "armaduras":
		todos.text = "Dar 1 de cada desta aba"
	todos.position = Vector2(336, 118)
	todos.size = Vector2(250, 40)
	add_child(todos)
	botoes["todos"] = todos
	if aba in ["reliquias", "armaduras"]:
		_txt("Todas vêm lendárias.%s" % (" A mochila guarda %d peças." % int(Armadura.cfg().mochila) if aba == "armaduras" else ""), 15, Tema.TEXTO_SUAVE, Vector2(600, 127))
	var pags := maxi(1, ceili(l.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, pags - 1)
	if pags > 1:
		for s in 2:
			var d := _bt("◀" if s == 0 else "▶", func():
				pagina = posmod(pagina + (-1 if s == 0 else 1), pags)
				_montar())
			d.position = Vector2(1080 + s * 128, 118)
			d.size = Vector2(48, 40)
			add_child(d)
			botoes["pag%d" % s] = d
		var lp := _txt("%d de %d" % [pagina + 1, pags], 16, Tema.TEXTO, Vector2(1128, 127))
		lp.size = Vector2(80, 24)
		lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if l.is_empty():
		_txt("Nada com esse nome.", 18, Tema.TEXTO_SUAVE, Vector2(24, 190))
	var parte := l.slice(pagina * POR_PAGINA, (pagina + 1) * POR_PAGINA)
	for i in parte.size():
		_coisa(parte[i], Rect2(24 + (i % 3) * 411, 168 + (i / 3) * 61, 403, 55))


func _coisa(x: Dictionary, r: Rect2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 10, Tema.OURO if x.tem > 0 else Tema.BORDA, 2, 0))
	p.position = r.position
	p.size = r.size
	add_child(p)
	var ic := String(x.icone)
	if ic.begins_with("traje:"):
		PecasGinasio.figura(p, "", Rect2(8, 4, 43, 47)).texture = Retratos.do_boneco(ic.trim_prefix("traje:"), false)
	elif ic.begins_with("res://"):
		PecasGinasio.figura(p, ic, Rect2(8, 6, 43, 43), false)
	elif aba == "itens":
		var t := Tema.icone_item(ic, 40)
		t.position = Vector2(9, 7)
		p.add_child(t)
	else:
		PecasGinasio.figura(p, "res://arte/itens/%s.png" % ic, Rect2(8, 6, 43, 43), false)
	var ln := _txt(String(x.nome), 15, Tema.TEXTO, Vector2(60, 5), p)
	ln.clip_text = true
	ln.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ln.size = Vector2(196 if not x.unico else 224, 24)
	_txt(("É seu" if x.tem > 0 else "Falta") if x.unico else "Você tem %s" % Rotina.milhar(int(x.tem)), 14, Tema.OURO if x.tem > 0 else Tema.TEXTO_SUAVE, Vector2(60, 28), p)
	var id := String(x.id)
	if x.unico:
		if x.tem > 0:
			return
		var b := _bt("Dar", func(): _feito("%s agora é seu." % x.nome, func(): Criador.dar(jogador, aba, id, 1)))
		b.position = Vector2(290, 8)
		b.size = Vector2(104, 40)
		p.add_child(b)
		botoes["dar_" + id] = b
		return
	for k in 2:
		var n: int = [1, 10][k]
		var b := _bt("+%d" % n, func(): _feito("+%d %s." % [n, x.nome], func(): Criador.dar(jogador, aba, id, n)))
		b.position = Vector2(262 + k * 68, 8)
		b.size = Vector2(64, 40)
		p.add_child(b)
		botoes["dar_%s%d" % [id, k]] = b


func _pe() -> void:
	if msg != "":
		var lm := _txt(msg, 17, Tema.BOM, Vector2(24, 664))
		lm.size = Vector2(1080, 26)
		lm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child.call_deferred(c, -1)


func _item(p: Control, id: String, nome: String, n: int, y: float) -> void:
	var ic := Tema.icone_item(id, 28)
	ic.position = Vector2(16, y + 1)
	p.add_child(ic)
	_txt(nome, 15, Tema.TEXTO, Vector2(54, y + 4), p)
	var tem := 0
	match id:
		"aco": tem = jogador.inventario.aco_negro
		"essencia_arcana": tem = jogador.inventario.essencia_arcana
		"essencia_mistica": tem = jogador.inventario.essencia_mistica
		"lumes": tem = Ginasios.lumes(jogador)
		_: tem = jogador.inventario.quantidade(id)
	var q := _txt(Rotina.milhar(tem), 15, Tema.OURO, Vector2(270, y + 4), p)
	q.size = Vector2(110, 22)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for k in 2:
		var soma: int = [n, n * 10][k]
		var b := _bt("+" + Rotina.milhar(soma), func(): _feito("+%s %s." % [Rotina.milhar(soma), nome], func(): Criador.moeda(jogador, id, soma)))
		b.position = Vector2(394 + k * 104, y)
		b.size = Vector2(98, 30)
		p.add_child(b)
		botoes[id + str(k)] = b


func _nivel(d: int) -> void:
	_feito("", func(): Criador.nivel_do_mago(jogador, jogador.nivel + d))
	msg = "Mago no nível %d." % jogador.nivel
	_montar()


func _xp(n: int) -> void:
	_feito("+%s XP de mago." % Rotina.milhar(n), func(): jogador.dar_xp(n))


func _time(d: int) -> void:
	_feito("Time no novo nível, de vida cheia.", func(): Criador.nivel_do_time(jogador, d))


func _copiar() -> void:
	JanelaSim.pedir(self, "Copiar o jogo de verdade?", "O jogo do criador será apagado e começa de novo a partir do seu jogo de verdade, que não muda.", "Copiar", func():
		if Criador.copiar_de_verdade():
			copiou = true
			get_tree().change_scene_to_file("res://scenes/menu.tscn"), "Cancelar")


## Fechar a tela já salva o jogo do criador; o menu inicial volta ao de verdade.
func _sair() -> void:
	Criador.escolher(false)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _feito(texto: String, fn: Callable) -> void:
	fn.call()
	msg = texto
	Som.efeito("bonus")
	mudou.emit()
	_montar()


func _painel(r: Rect2, titulo: String) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 0))
	p.position = r.position
	p.size = r.size
	add_child(p)
	_txt(titulo, 19, Tema.OURO, Vector2(16, 10), p)
	return p


func _linha(p: Control, y: float, itens: Array, chave: String) -> void:
	var h := HBoxContainer.new()
	h.position = Vector2(16, y)
	h.size = Vector2(p.size.x - 32, 40)
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	for i in itens.size():
		var b := _bt(itens[i][0], itens[i][1], itens[i].size() > 2 and itens[i][2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		h.add_child(b)
		botoes[chave + str(i)] = b


func _bt(t: String, fn: Callable, destaque := false) -> Button:
	var b := Tema.botao(t, fn, destaque)
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2.ZERO
	for e in ["normal", "hover", "pressed", "disabled"]:
		var cx: StyleBox = (b.get_theme_stylebox(e) if b.has_theme_stylebox_override(e) else theme.get_stylebox(e, "Button")).duplicate()
		cx.set_content_margin_all(4)
		b.add_theme_stylebox_override(e, cx)
	return b


func _txt(t: String, tam: int, cor: Color, pos: Vector2, pai: Control = null) -> Label:
	var l := Tema.label(t, tam, cor)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(pai if pai else self).add_child(l)
	return l
