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
	_linha(p, 92, [["Copiar o meu jogo de verdade para cá", _copiar]], "copiar")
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
