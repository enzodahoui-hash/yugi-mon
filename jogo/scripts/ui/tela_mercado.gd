class_name TelaMercado
extends Control
## Balcão de qualquer loja: cada mercadoria diz para que serve, quanto você já tem e quanto custa (em vermelho quando
## não dá), com botões de 1, 10 e o máximo. Regras em core/mercado.gd. `grupos`: [[título do grupo, [ofertas]], ...].

const VERMELHO := Color("#ff7b86")
const COR_ACO := Color("#9fe3ff")
const COR_GEMA := Color("#e9a6ff")

var jogador: Jogador
var mundo: Node = null
var titulo := "Mercado da Praça"
var sub := ""
var grupos: Array = []
var linhas := {}  # id -> {"oferta", "tem", "preco", "b1", "b10", "bmax"} (testes usam)
var msg: Label
var _saldos := {}


func _ready() -> void:
	Dados.garantir()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(0.03, 0.02, 0.07, 0.72)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := Panel.new()
	p.position = Vector2(110, 24)
	p.size = Vector2(1060, 630)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 0))
	add_child(p)
	_por(p, Tema.label(titulo, 30, Tema.OURO, true), Vector2(26, 12))
	var tem_gema := grupos.any(func(g): return g[1].any(func(o): return o.gemas))
	var x := 1034.0
	for m in ["essencia_arcana", "aco_negro"] if tem_gema else ["aco_negro"]:
		x -= 176.0
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(Tema.icone_item(m, 32))
		_saldos[m] = Tema.label("", 19, COR_GEMA if m == "essencia_arcana" else COR_ACO, true)
		h.add_child(_saldos[m])
		_por(p, h, Vector2(x, 16))
	_por(p, Tema.label(sub if sub != "" else "Toque no desenho de um item para ver a ficha dele.", 14, Tema.TEXTO_SUAVE), Vector2(28, 54))
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size = Vector2(1024, 506)
	_por(p, rol, Vector2(20, 82))
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	lista.custom_minimum_size = Vector2(1008, 0)
	rol.add_child(lista)
	for g in grupos:
		if (g[1] as Array).is_empty():
			continue
		if String(g[0]) != "":
			lista.add_child(Tema.label(String(g[0]), 18, Tema.OURO, true))
		for o in g[1]:
			lista.add_child(_linha(o))
	msg = Tema.label("", 16, Tema.BOM)
	msg.size = Vector2(1000, 26)
	msg.clip_text = true
	_por(p, msg, Vector2(28, 594))
	atualizar()


func _por(pai: Control, no: Control, onde: Vector2) -> void:
	no.position = onde
	pai.add_child(no)


func _linha(o: Dictionary) -> Control:
	var q := Panel.new()
	q.custom_minimum_size = Vector2(1004, 74)
	q.mouse_filter = Control.MOUSE_FILTER_PASS  # arrastar em cima da linha rola a lista
	q.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 12, Tema.BORDA, 1, 0))
	var ic := Tema.icone_item(Reliquias.icone(String(o.id)) if String(o.tipo) == "reliquia" else String(o.id), 56)
	ic.size = Vector2(56, 56)
	ic.set_meta("ficha_item", "" if String(o.tipo) == "reliquia" else String(o.id))
	_por(q, ic, Vector2(10, 9))
	_por(q, Tema.label(String(o.nome), 18, Tema.TEXTO, true), Vector2(78, 5))
	var serve := Tema.label(String(o.serve), 14, Tema.TEXTO_SUAVE)
	serve.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	serve.max_lines_visible = 2
	serve.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	serve.add_theme_constant_override("line_spacing", -3)
	serve.custom_minimum_size = Vector2(470, 40)
	_por(q, serve, Vector2(78, 31))
	serve.size = Vector2(470, 40)
	var tem := Tema.label("", 14, Tema.TEXTO_SUAVE)
	tem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tem.size = Vector2(120, 20)
	_por(q, tem, Vector2(566, 42))
	var moeda := Tema.icone_item("essencia_arcana" if o.gemas else "aco_negro", 24)
	moeda.size = Vector2(24, 24)
	_por(q, moeda, Vector2(572, 13))
	var preco := Tema.label("", 18, COR_ACO, true)
	preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	preco.size = Vector2(88, 26)
	_por(q, preco, Vector2(598, 12))
	var l := {"oferta": o, "tem": tem, "preco": preco}
	var x := 706.0
	for par in [["b1", 1, 84.0], ["b10", 10, 84.0], ["bmax", -1, 110.0]]:
		if int(o.limite) == 1 and par[0] != "b1":
			continue
		var n: int = par[1]
		var b := Tema.botao("", func(): comprar(o, n), n == 1)
		b.custom_minimum_size = Vector2(par[2] if int(o.limite) != 1 else 290.0, 46)
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		_por(q, b, Vector2(x, 14))
		l[par[0]] = b
		x += float(par[2]) + 6.0
	linhas[String(o.id)] = l
	return q


func atualizar() -> void:
	for m in _saldos:
		_saldos[m].text = Rotina.milhar(TelaMochila.quantidade(jogador, m))
	for id in linhas:
		var l: Dictionary = linhas[id]
		var o: Dictionary = l.oferta
		var mx := Mercado.maximo(jogador, o)
		var um := Mercado.saldo(jogador, o) >= int(o.preco)
		l.preco.text = Rotina.milhar(int(o.preco))
		l.preco.add_theme_color_override("font_color", (COR_GEMA if o.gemas else COR_ACO) if um else VERMELHO)
		if String(o.tipo) == "reliquia":
			l.tem.text = "1 por dia"
			l.b1.text = "Comprado hoje" if Mercado.ja_comprou_reliquia(jogador) else "Comprar"
			l.b1.disabled = mx < 1
			continue
		l.tem.text = "você tem %s" % Tema.curto(Mercado.tem(jogador, o))
		l.b1.text = "×1"
		l.b10.text = "×10"
		l.bmax.text = "Máx. %d" % mx if mx > 0 else "Máx."
		l.b1.disabled = mx < 1
		l.b10.disabled = mx < 10
		l.bmax.disabled = mx < 2


## n < 0 = o máximo. Compra grande pergunta antes, para um toque errado não levar o Aço todo.
func comprar(o: Dictionary, n: int) -> void:
	if n < 0:
		n = Mercado.maximo(jogador, o)
		if n > 10:
			var custo := "%s Gemas Arcanas" if o.gemas else "%s de Aço Negro"
			JanelaSim.pedir(self, "Comprar %d?" % n, "%d× %s por %s." % [n, o.nome, custo % Rotina.milhar(int(o.preco) * n)], "Comprar %d" % n, func(): _fechar_compra(o, n))
			return
	_fechar_compra(o, n)


func _fechar_compra(o: Dictionary, n: int) -> void:
	var erro := Mercado.comprar(jogador, o, n)
	Som.efeito("ui_erro" if erro != "" else "bonus")
	msg.text = erro if erro != "" else "Comprou %s%s." % ["%d× " % n if n > 1 else "", o.nome]
	msg.add_theme_color_override("font_color", VERMELHO if erro != "" else Tema.BOM)
	atualizar()
	if mundo and erro == "":
		mundo._atualizar_hud()
		mundo._autosalvar()
