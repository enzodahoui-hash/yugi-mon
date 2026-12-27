class_name TelaOficios
extends Control
## Ofícios da casa (Fase O, briefing 5): três abas. Cozinha (livro de receitas, improviso, panela no ponto certo e
## pratos prontos), Forja (relíquia nova no martelo e fundir 3 em 1) e Jardim (canteiros em tempo real).
## Regras em Oficios, Cozinha, Forja e Jardim. A aba fechada diz o que comprar no Mural da Oficina.

signal mudou
signal abrir_mural(no_id: String)
signal abrir_armadura

const ABAS := [["cozinha", "cozinha_arcana"], ["forja", "fornalha_1"], ["jardim", "jardim"]]
const COR := {"cozinha": Color("#ff9a4d"), "forja": Color("#8fb4ff"), "jardim": Color("#7fd46a")}

var jogador: Jogador
var rng := RandomNumberGenerator.new()
var aba_atual := "cozinha"
var receita := ""
var porcoes := 1
var improviso := false
var tres: Array = []  # ingredientes do improviso
var conj := ""
var tipo := "amuleto"
var forno := 0
var fundir: Array = []  # uids
var pag_fundir := 0
var semente := ""
var msg := ""
var msg_cor := Tema.OURO
var botoes := {}  # testes
var aba: Control  # mini-jogo ou revelação por cima (o Esc fecha primeiro)
var _corpo: Control
var _vivos: Array = []  # funções chamadas a cada segundo (contagens)
var _t := 0.0
var _prontos := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	rng.randomize()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color("#171022")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_corpo = Control.new()
	_corpo.size = Vector2(1280, 720)
	add_child(_corpo)
	Cozinha.conferir_receitas(jogador)
	atualizar()


func _process(dt: float) -> void:
	_t += dt
	if _t < 1.0:
		return
	_t = 0.0
	for f in _vivos:
		f.call()
	if aba_atual == "jardim" and Oficios.aberto(jogador, "jardim") and Jardim.prontos(jogador) != _prontos:
		atualizar()


# ================================================================ peças de tela

func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg := 0.0, forte := false, centro := true, linhas := 1) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT
		if linhas > 1:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.max_lines_visible = linhas
		else:
			l.clip_text = true
		var t := Vector2(larg, (tam + 7) * linhas)
		l.size = t
		l.set_deferred("size", t)
	pai.add_child(l)
	return l


func _icone(id: String, p: Vector2, tam: float, pai: Control, cor := Color.WHITE) -> Control:
	var i := Tema.icone_item(id, int(tam))
	i.position = p
	i.size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.modulate = cor
	pai.add_child(i)
	return i


func _painel(r: Rect2, cor: Color, fundo := Color("#221a36"), pai: Control = null) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Tema.caixa(fundo, 14, cor, 2, 0))
	(pai if pai else _corpo).add_child(p)
	return p


func _bt(texto: String, acao: Callable, r: Rect2, pai: Control, fonte := 14, destaque := false) -> Button:
	var b := Tema.botao(texto, acao, destaque)
	b.add_theme_font_size_override("font_size", fonte)
	b.custom_minimum_size = Vector2.ZERO
	for e in ["normal", "hover", "pressed", "disabled"]:
		var cx: StyleBox = (b.get_theme_stylebox(e) if b.has_theme_stylebox_override(e) else Tema.obter().get_stylebox(e, "Button")).duplicate()
		cx.content_margin_left = 6
		cx.content_margin_right = 6
		cx.content_margin_top = 2
		cx.content_margin_bottom = 2
		b.add_theme_stylebox_override(e, cx)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = r.position
	b.size = r.size
	b.set_deferred("size", r.size)
	pai.add_child(b)
	return b


## Cartão clicável: um botão com a borda dada; o conteúdo vai por cima.
func _cartao(r: Rect2, cor: Color, sel: bool, acao: Callable, pai: Control, fundo := Color("#1b1530")) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = r.position
	b.size = r.size
	var f := fundo.lerp(cor, 0.22) if sel else fundo
	b.add_theme_stylebox_override("normal", Tema.caixa(f, 10, cor if sel else Color(cor, 0.4), 3 if sel else 1, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(f.lightened(0.08), 10, Tema.OURO, 2, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(f.darkened(0.1), 10, Tema.OURO, 3, 0))
	b.add_theme_stylebox_override("disabled", Tema.caixa(fundo.darkened(0.3), 10, Color(cor, 0.2), 1, 0))
	b.pressed.connect(func():
		Som.efeito("ui_clique")
		acao.call())
	pai.add_child(b)
	return b


func _aviso(t: String, ruim := false) -> void:
	msg = t
	msg_cor = Tema.RUIM if ruim else Tema.OURO
	if ruim:
		Som.efeito("ui_erro")


static func tempo(s: int) -> String:
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60]
	return "%d min %02d s" % [s / 60, s % 60] if s >= 60 else "%d s" % s


# ================================================================ montagem

func atualizar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	_vivos = []
	botoes = {}
	_topo()
	if not Oficios.aberto(jogador, aba_atual):
		_fechada()
	elif aba_atual == "cozinha":
		_cozinha()
	elif aba_atual == "forja":
		_forja()
	else:
		_jardim()


func _trocar(a: String) -> void:
	aba_atual = a
	msg = ""
	atualizar()


func _topo() -> void:
	_txt("Ofícios da Casa", 26, Tema.OURO, Vector2(24, 8), _corpo, 0.0, true)
	_icone("aco_negro", Vector2(24, 44), 24, _corpo)
	_txt("%s Aço Negro" % Rotina.milhar(jogador.inventario.aco_negro), 15, Color("#9fe3ff"), Vector2(52, 46), _corpo)
	var x := 300.0
	for a in ABAS:
		var o := String(a[0])
		var ab := Oficios.aberto(jogador, o)
		var b := _cartao(Rect2(x, 10, 306, 62), COR[o], aba_atual == o, func(): _trocar(o), _corpo)
		botoes["aba_" + o] = b
		_icone(String(a[1]), Vector2(8, 7), 48, b, Color.WHITE if ab else Color(0.4, 0.4, 0.45))
		_txt(String(Oficios.info(o).nome), 18, COR[o].lightened(0.3) if ab else Tema.TEXTO_SUAVE, Vector2(64, 5), b, 232, true, false)
		if ab:
			var n := Oficios.nivel(jogador, o)
			var topo := n >= int(Oficios.dados().nivel_max)
			_txt("Nível %d%s" % [n, "  ·  máximo!" if topo else ""], 13, Tema.TEXTO, Vector2(64, 32), b, 110, false, false)
			var larg := 118.0
			var fb := ColorRect.new()
			fb.color = Color("#0c0819")
			fb.position = Vector2(178, 38)
			fb.size = Vector2(larg, 9)
			fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(fb)
			var xp := int(Oficios.estado(jogador)[o].xp)
			var pr := ColorRect.new()
			pr.color = COR[o]
			pr.position = fb.position
			pr.size = Vector2(larg * (1.0 if topo else clampf(float(xp) / Oficios.xp_para_subir(n), 0.0, 1.0)), 9)
			pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pr)
			b.tooltip_text = "" if topo else "%d de %d de XP para o nível %d" % [xp, Oficios.xp_para_subir(n), n + 1]
			if o == "jardim" and Jardim.prontos(jogador) > 0:
				var s := _txt("%d" % Jardim.prontos(jogador), 14, Color.WHITE, Vector2(286, -8), b, 26, true)
				s.add_theme_stylebox_override("normal", Tema.caixa(Color("#2f9e63"), 11, Color.WHITE, 2, 0))
		else:
			_txt("Fechado: compre no Mural da Oficina", 12, Tema.TEXTO_SUAVE, Vector2(64, 33), b, 232, false, false)
		x += 314
	_txt(msg, 16, msg_cor, Vector2(24, 682), _corpo, 1070, true, false)


func _fechada() -> void:
	var no := Oficina.no(String(Oficios.info(aba_atual).no))
	var p := _painel(Rect2(340, 150, 600, 420), COR[aba_atual])
	_icone(String(no.icone), Vector2(236, 26), 128, p)
	_txt(String(Oficios.info(aba_atual).nome), 28, COR[aba_atual].lightened(0.3), Vector2(0, 164), p, 600, true)
	_txt(String(no.efeito), 17, Tema.TEXTO, Vector2(50, 206), p, 500, false, true, 2)
	var preco := "%s Aço Negro" % Rotina.milhar(Oficina.preco_aco(String(no.id)))
	_txt(preco, 18, Color("#9fe3ff"), Vector2(0, 268), p, 600, true)
	var m := Oficina.motivo(jogador, String(no.id))
	_txt(m if m != "" else "Você já pode comprar!", 15, Tema.TEXTO_SUAVE if m != "" else Tema.BOM, Vector2(0, 298), p, 600)
	botoes["mural"] = _bt("Ver no Mural da Oficina", func(): abrir_mural.emit(String(no.id)), Rect2(170, 340, 260, 48), p, 17, true)


# ================================================================ cozinha

func _cozinha() -> void:
	# livro de receitas
	var p := _painel(Rect2(20, 86, 620, 588), COR.cozinha.darkened(0.45))
	var conhecidas: Array = Oficios.estado(jogador).receitas
	_txt("Livro de receitas", 20, Tema.OURO, Vector2(16, 10), p, 300, true, false)
	_txt("%d de %d" % [conhecidas.size(), Oficios.dados().receitas.size()], 14, Tema.TEXTO_SUAVE, Vector2(500, 14), p, 104)
	if receita == "" or not Oficios.dados().receitas.has(receita):
		receita = String(conhecidas[0])
	var i := 0
	for id in Oficios.dados().receitas:
		_cartao_receita(String(id), Rect2(12 + (i % 4) * 150, 42 + (i / 4) * 122, 146, 118), p)
		i += 1
	var im := _cartao(Rect2(12, 534, 596, 42), Color("#c58cff"), improviso, func():
		improviso = true
		tres = []
		msg = ""
		atualizar(), p)
	_txt("Improvisar: junte 3 ingredientes e tente descobrir uma receita", 15, Color("#d9b8ff"), Vector2(0, 9), im, 596, true)
	botoes["improvisar"] = im
	if improviso:
		_painel_improviso()
	else:
		_painel_receita()
	_painel_pratos()


func _cartao_receita(id: String, r: Rect2, pai: Control) -> void:
	var rc := Cozinha.receita(id)
	var sabe := Cozinha.conhece(jogador, id)
	var pode := sabe and Cozinha.motivo(jogador, id) == ""
	var b := _cartao(r, COR.cozinha if pode else Color("#8a7fb0"), not improviso and receita == id, func():
		receita = id
		improviso = false
		msg = ""
		atualizar(), pai)
	botoes["receita_" + id] = b
	_icone(Cozinha.icone(id), Vector2(40, 6), 66, b, (Color.WHITE if pode else Color(0.62, 0.6, 0.68)) if sabe else Color(0.06, 0.04, 0.12))
	if sabe:
		_txt(String(rc.nome), 13, Tema.TEXTO if pode else Tema.TEXTO_SUAVE, Vector2(4, 74), b, 138, pode, true, 2)
	else:
		_txt("?", 34, Color("#6d6390"), Vector2(40, 14), b, 66, true)
		_txt("Só na festa" if String(rc.get("festa", "")) != "" and not Cozinha.disponivel(id) else "Cozinha nível %d" % int(rc.nivel), 13, Tema.TEXTO_SUAVE, Vector2(4, 82), b, 138)


func _estrelas(n: int, p: Vector2, tam: int, pai: Control, larg := 0.0) -> void:
	_txt("★".repeat(n), tam, Tema.OURO, p, pai, larg, true, larg > 0.0)


func _painel_receita() -> void:
	var p := _painel(Rect2(652, 86, 608, 342), COR.cozinha)
	var rc := Cozinha.receita(receita)
	if not Cozinha.conhece(jogador, receita):
		_icone(Cozinha.icone(receita), Vector2(244, 40), 120, p, Color(0.06, 0.04, 0.12))
		_txt("Receita desconhecida", 22, Tema.OURO, Vector2(0, 176), p, 608, true)
		var como := "Aparece sozinha quando a Cozinha chegar ao nível %d. Ou descubra antes, improvisando com os ingredientes certos." % int(rc.nivel)
		if String(rc.get("festa", "")) != "":
			como = "Receita da Nívea: aparece no livro durante a Festa do Inverno Estrelado."
		_txt(como, 16, Tema.TEXTO, Vector2(60, 212), p, 488, false, true, 3)
		return
	_icone(Cozinha.icone(receita), Vector2(14, 12), 104, p)
	_txt(String(rc.nome), 22, Tema.OURO, Vector2(130, 12), p, 466, true, false)
	_txt(String(rc.texto), 14, Tema.TEXTO_SUAVE, Vector2(130, 42), p, 466, false, false)
	var maxe := Cozinha.max_estrelas(jogador)
	for q in [1, 2, 3]:
		var cor: Color = Tema.TEXTO if q <= maxe else Color("#6d6390")
		_estrelas(q, Vector2(130, 44 + q * 22), 15, p)
		_txt("%s  ·  %s" % [Cozinha.texto_efeito(receita, q), Cozinha.texto_duracao(receita, q)] if q <= maxe else "pede o Fogão de Pedra (Mural da Oficina)", 14, cor, Vector2(186, 45 + q * 22), p, 416, false, false)
	# ingredientes
	var ing: Dictionary = rc.ingredientes
	var larg := minf(112.0, 580.0 / ing.size())
	var x := (608.0 - larg * ing.size()) / 2.0
	for i in ing:
		var tem := Oficios.quantidade(jogador, i)
		var pede := int(ing[i]) * porcoes
		var ok := tem >= pede
		var tm := minf(56.0, larg - 14.0)
		_icone(String(i), Vector2(x + (larg - tm) / 2.0, 142), tm, p, Color.WHITE if ok else Color(0.6, 0.55, 0.6))
		_txt("%d/%d" % [tem, pede], 16, Tema.BOM if ok else Tema.RUIM, Vector2(x, 200), p, larg, true)
		var nm := _txt(Oficios.nome(i), 12, Tema.TEXTO_SUAVE, Vector2(x + 2, 222), p, larg - 4, false, true, 2)
		nm.mouse_filter = Control.MOUSE_FILTER_PASS
		nm.tooltip_text = "Onde achar: %s" % String(Oficios.dados().ingredientes.get(i, {}).get("onde", "Jardim, totens e mapa"))
		x += larg
	# porções e cozinhar
	if Cozinha.porcoes_max(jogador) > 1:
		for n in [1, 2]:
			var bp := _bt("×%d" % n, func():
				porcoes = n
				atualizar(), Rect2(20 + (n - 1) * 58, 284, 52, 44), p, 17, porcoes == n)
			botoes["porcao_%d" % n] = bp
	else:
		porcoes = 1
	var m := Cozinha.motivo(jogador, receita, porcoes)
	if m != "":
		_txt(m, 14, Tema.RUIM, Vector2(20, 262), p, 568)
	var b := _bt("Cozinhar", func(): _abrir_panela(func(q): return Cozinha.cozinhar(jogador, receita, q, porcoes), Cozinha.icone(receita), String(rc.nome)), Rect2(184, 284, 240, 46), p, 19, true)
	b.disabled = m != ""
	botoes["cozinhar"] = b


func _painel_improviso() -> void:
	var p := _painel(Rect2(652, 86, 608, 342), Color("#c58cff"))
	_txt("Improvisar", 22, Tema.OURO, Vector2(16, 10), p, 200, true, false)
	_txt("Acertar a mistura de uma receita ensina ela na hora.", 14, Tema.TEXTO_SUAVE, Vector2(160, 15), p, 432, false, false)
	for i in 3:
		var tem := i < tres.size()
		var b := _cartao(Rect2(150 + i * 104, 44, 96, 84), Color("#c58cff"), tem, func():
			if i < tres.size():
				tres.remove_at(i)
				atualizar(), p)
		if tem:
			_icone(String(tres[i]), Vector2(20, 6), 56, b)
			_txt(Oficios.nome(tres[i]), 11, Tema.TEXTO, Vector2(2, 62), b, 92)
		else:
			_txt("%d" % (i + 1), 28, Color("#5a4f80"), Vector2(0, 20), b, 96, true)
	var k := 0
	for id in Oficios.dados().ingredientes:
		var livre: int = Oficios.quantidade(jogador, id) - tres.count(id)
		var b := _cartao(Rect2(16 + (k % 7) * 83, 138 + (k / 7) * 72, 78, 68), Color("#8a7fb0"), false, func():
			if tres.size() < 3 and Oficios.quantidade(jogador, id) - tres.count(id) > 0:
				tres.append(id)
				atualizar(), p)
		b.disabled = livre <= 0 or tres.size() >= 3
		b.tooltip_text = "%s\nOnde achar: %s" % [Oficios.nome(id), Oficios.dados().ingredientes[id].onde]
		_icone(id, Vector2(16, 3), 46, b, Color.WHITE if livre > 0 else Color(0.3, 0.28, 0.35))
		_txt("×%d" % livre, 13, Tema.OURO if livre > 0 else Tema.TEXTO_SUAVE, Vector2(0, 47), b, 78, true)
		botoes["ing_" + String(id)] = b
		k += 1
	var bc := _bt("Pôr na panela", func():
		var lista := tres.duplicate()
		_abrir_panela(func(q): return Cozinha.improvisar(jogador, lista, q), "sopa_misteriosa", "Improviso"), Rect2(184, 288, 240, 44), p, 18, true)
	bc.disabled = tres.size() != 3
	botoes["panela"] = bc


func _painel_pratos() -> void:
	var p := _painel(Rect2(652, 438, 608, 216), COR.cozinha.darkened(0.45))
	var a := Cozinha.ativo(jogador)
	if a.is_empty():
		_txt("Nenhum prato fazendo efeito agora", 15, Tema.TEXTO_SUAVE, Vector2(16, 10), p, 576, false, false)
	else:
		_icone(Cozinha.icone(String(a.id)), Vector2(12, 4), 34, p)
		_txt("%s %s: %s" % [Cozinha.receita(String(a.id)).nome, "★".repeat(int(a.q)), Cozinha.texto_efeito(String(a.id), int(a.q))], 14, Tema.BOM, Vector2(52, 11), p, 440, true, false)
		var rest := _txt("", 14, Tema.OURO, Vector2(488, 11), p, 110, true)
		var f := func():
			if is_instance_valid(rest):
				rest.text = tempo(Cozinha.restante_s(jogador))
		f.call()
		_vivos.append(f)
	var l := Cozinha.pratos(jogador)
	if l.is_empty():
		_txt("Os pratos prontos ficam aqui e na Mochila. Coma antes da mina, da caça ou de um duelo.", 15, Tema.TEXTO_SUAVE, Vector2(60, 96), p, 488, false, true, 2)
		return
	var sc := ScrollContainer.new()
	sc.position = Vector2(10, 44)
	sc.size = Vector2(588, 164)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	sc.add_child(h)
	for pr in l:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(138, 150)
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#1b1530"), 10, Color(COR.cozinha, 0.5), 1, 0))
		c.tooltip_text = "%s: %s por %s." % [Cozinha.receita(pr.id).nome, Cozinha.texto_efeito(pr.id, pr.q), Cozinha.texto_duracao(pr.id, pr.q)]
		h.add_child(c)
		_icone(Cozinha.icone(pr.id), Vector2(8, 6), 58, c)
		_estrelas(pr.q, Vector2(66, 8), 15, c, 70)
		_txt("×%d" % pr.qtd, 20, Tema.TEXTO, Vector2(66, 32), c, 70, true)
		_txt(String(Cozinha.receita(pr.id).nome), 12, Tema.TEXTO_SUAVE, Vector2(4, 66), c, 130, false, true, 2)
		botoes["comer_" + String(pr.chave)] = _bt("Comer", func(): _comer(pr), Rect2(6, 108, 82, 34), c, 14, true)
		var bc := _bt("♥", func(): _dar(pr), Rect2(94, 108, 38, 34), c, 17)
		bc.tooltip_text = "Dar ao companheiro (1 por dia): sobe a amizade."
		botoes["dar_" + String(pr.chave)] = bc


func _comer(pr: Dictionary) -> void:
	var a := Cozinha.ativo(jogador)
	if not a.is_empty() and not (String(a.id) == pr.id and int(a.q) == pr.q) and Cozinha.restante_s(jogador) > 60:
		_confirmar("Trocar o efeito de %s (faltam %s) pelo de %s?" % [Cozinha.receita(String(a.id)).nome, tempo(Cozinha.restante_s(jogador)), Cozinha.receita(pr.id).nome], func(): _comer_ja(pr))
		return
	_comer_ja(pr)


func _comer_ja(pr: Dictionary) -> void:
	var r := Cozinha.comer(jogador, pr.chave)
	_aviso(r if r != "" else "%s: %s." % [Cozinha.receita(pr.id).nome, Cozinha.texto_efeito(pr.id, pr.q)], r != "")
	if r == "":
		Som.efeito("cura")
	mudou.emit()
	atualizar()


func _dar(pr: Dictionary) -> void:
	var r := Cozinha.dar_ao_companheiro(jogador, pr.chave)
	_aviso(String(r.texto), not r.ok)
	if r.ok:
		Som.efeito("doce")
	mudou.emit()
	atualizar()


## A panela: o ponteiro para, `servir` gasta os ingredientes e o resultado aparece.
func _abrir_panela(servir: Callable, icone: String, nome: String) -> void:
	var mj := MiniPanela.new()
	mj.jogador = jogador
	mj.rng = rng
	mj.icone = icone
	mj.nome = nome
	_por_cima(mj)
	mj.parou.connect(func(q: int):
		var r: Dictionary = servir.call(q)
		if not r.ok:
			_aviso(String(r.motivo), true)
			_fechar()
			atualizar()
			return
		mudou.emit()
		mj.mostrar(r))
	mj.acabou.connect(func():
		tres = []
		_fechar()
		atualizar())


# ================================================================ forja

func _forja() -> void:
	_forjar_painel()
	_fundir_painel()


func _forjar_painel() -> void:
	var p := _painel(Rect2(20, 86, 700, 588), COR.forja.darkened(0.45))
	_txt("Forjar relíquia", 20, Tema.OURO, Vector2(16, 10), p, 300, true, false)
	_txt("A bigorna copia conjuntos que você já achou.", 14, Tema.TEXTO_SUAVE, Vector2(330, 14), p, 354)
	var sei := Forja.conjuntos(jogador)
	if conj == "" and not sei.is_empty():
		conj = String(sei[0])
	var k := 0
	for cid in Reliquias.cfg().conjuntos:
		var c: Dictionary = Reliquias.cfg().conjuntos[cid]
		var tem: bool = cid in sei
		var b := _cartao(Rect2(12 + (k % 3) * 226, 42 + (k / 3) * 66, 220, 60), COR.forja, conj == cid, func():
			conj = cid
			msg = ""
			atualizar(), p)
		b.disabled = not tem
		_icone(Reliquias.icone(Forja.peca_de(cid, "amuleto")), Vector2(6, 6), 48, b, Color.WHITE if tem else Color(0.06, 0.04, 0.12))
		_txt(String(c.nome) if tem else "Desconhecido", 14, Tema.TEXTO if tem else Tema.TEXTO_SUAVE, Vector2(58, 8), b, 156, tem, false)
		_txt(Reliquias._tipos_txt(c.tipos) if tem else "Ache uma relíquia dele", 12, Tema.TEXTO_SUAVE, Vector2(58, 31), b, 156, false, false)
		botoes["conj_" + String(cid)] = b
		k += 1
	k = 0
	for t in Reliquias.cfg().pecas_nome:
		var id := Forja.peca_de(conj, t) if conj != "" else ""
		var b := _cartao(Rect2(12 + k * 169, 184, 164, 112), COR.forja, tipo == t, func():
			tipo = t
			atualizar(), p)
		_icone(Reliquias.icone(id if id != "" else Forja.peca_de("brasa", t)), Vector2(52, 6), 60, b, Color.WHITE if id != "" else Color(0.06, 0.04, 0.12))
		_txt(String(Reliquias.peca(id).nome) if id != "" else String(Reliquias.cfg().pecas_nome[t]), 13, Tema.TEXTO, Vector2(4, 68), b, 156, true)
		_txt({"amuleto": "dá ataque", "anel": "dá vida e defesa", "cristal": "dá ataque ao tipo", "selo": "dá um bônus de coleta"}[t], 12, Tema.TEXTO_SUAVE, Vector2(4, 88), b, 156)
		botoes["tipo_" + String(t)] = b
		k += 1
	for i in Forja.cfg().fornalhas.size():
		var f := Forja.fornalha(i)
		var ab := Forja.aberta(jogador, i)
		var b := _cartao(Rect2(12 + i * 226, 304, 220, 196), COR.forja, forno == i and ab, func():
			forno = i
			msg = ""
			atualizar(), p)
		b.disabled = not ab
		botoes["forno_%d" % i] = b
		_icone(String(f.no), Vector2(8, 8), 54, b, Color.WHITE if ab else Color(0.35, 0.33, 0.4))
		_txt(String(f.nome), 15, Tema.TEXTO if ab else Tema.TEXTO_SUAVE, Vector2(66, 12), b, 150, true, false)
		_txt("%s Aço" % Rotina.milhar(Forja.custo(jogador, i)) if ab else "no Mural da Oficina", 14, Color("#9fe3ff") if ab else Tema.TEXTO_SUAVE, Vector2(66, 36), b, 150, false, false)
		var y := 70.0
		for r in Reliquias.RARIDADES:
			if not f.chances.has(r):
				continue
			var ch := float(f.chances[r])
			var br := ColorRect.new()
			br.color = Color(Reliquias.cor(r), 0.85 if ab else 0.3)
			br.position = Vector2(96, y + 6)
			br.size = Vector2(76.0 * ch, 9)
			br.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(br)
			_txt(String(Reliquias.cfg().raridades[r].nome), 13, Reliquias.cor(r) if ab else Tema.TEXTO_SUAVE, Vector2(12, y), b, 82, true, false)
			_txt("%d%%" % roundi(ch * 100), 13, Tema.TEXTO, Vector2(172, y), b, 44, true)
			y += 24
		_txt("%d Lascas de Minério" % int(f.minerio), 13, Tema.TEXTO_SUAVE, Vector2(6, 166), b, 208)
	var m := Forja.motivo(jogador, forno, conj, tipo) if conj != "" else "Ache a sua primeira relíquia (raids e mineração) para começar a forjar."
	_txt(m if m != "" else "Bata no ritmo: cada martelada certa aumenta a chance de sair uma raridade acima.", 14, Tema.RUIM if m != "" else Tema.TEXTO_SUAVE, Vector2(16, 508), p, 668)
	var b := _bt("Forjar", _abrir_martelo, Rect2(230, 534, 240, 46), p, 19, true)
	b.disabled = m != ""
	botoes["forjar"] = b
	if Armadura.liberada(jogador):
		botoes["armadura"] = _bt("Reforçar armadura", func(): abrir_armadura.emit(), Rect2(490, 534, 196, 46), p, 16)


func _abrir_martelo() -> void:
	var mj := MiniMartelo.new()
	mj.jogador = jogador
	mj.icone = Reliquias.icone(Forja.peca_de(conj, tipo))
	_por_cima(mj)
	mj.terminou.connect(func(acertos: int):
		var r := Forja.forjar(jogador, forno, conj, tipo, acertos, rng)
		_mostrar_reliquia(mj, r))
	mj.acabou.connect(func():
		_fechar()
		atualizar())


func _mostrar_reliquia(mj: MiniMartelo, r: Dictionary) -> void:
	if not r.ok:
		_aviso(String(r.motivo), true)
		_fechar()
		atualizar()
		return
	mudou.emit()
	mj.mostrar(r)


func _fundir_painel() -> void:
	var p := _painel(Rect2(732, 86, 528, 568), Color("#ff9a5a").darkened(0.4))
	_txt("Fundir 3 em 1", 20, Tema.OURO, Vector2(16, 10), p, 200, true, false)
	_txt("Três soltas da mesma raridade viram uma melhor.", 14, Tema.TEXTO_SUAVE, Vector2(176, 14), p, 340)
	fundir = fundir.filter(func(u): return not Reliquias.buscar(jogador, String(u)).is_empty())
	for i in 3:
		var tem := i < fundir.size()
		var r := Reliquias.buscar(jogador, String(fundir[i])) if tem else {}
		var b := _cartao(Rect2(36 + i * 104, 46, 96, 96), Reliquias.cor(r.raridade) if tem else Color("#8a7fb0"), tem, func():
			if i < fundir.size():
				fundir.remove_at(i)
				atualizar(), p)
		if tem:
			_icone(Reliquias.icone(r.id), Vector2(16, 10), 64, b)
		else:
			_txt("%d" % (i + 1), 28, Color("#5a4f80"), Vector2(0, 26), b, 96, true)
	var rar := String(Reliquias.buscar(jogador, String(fundir[0])).raridade) if not fundir.is_empty() else ""
	var acima := Reliquias.RARIDADES.find(rar) + 1
	_txt("→", 30, Tema.OURO, Vector2(346, 70), p, 40, true)
	if rar != "" and acima < Reliquias.RARIDADES.size():
		var alvo: String = Reliquias.RARIDADES[acima]
		var q := _painel(Rect2(392, 46, 96, 96), Reliquias.cor(alvo), Color("#1b1530"), p)
		_txt("?", 40, Reliquias.cor(alvo), Vector2(0, 8), q, 96, true)
		_txt(String(Reliquias.cfg().raridades[alvo].nome), 14, Reliquias.cor(alvo), Vector2(0, 66), q, 96, true)
	var m := Forja.motivo_fundir(jogador, fundir)
	var bt := _bt("Fundir%s" % (" · %s Aço" % Rotina.milhar(Forja.custo_fundir(jogador, rar)) if rar != "" and rar != "lendaria" else ""), func():
		var mj := MiniMartelo.new()
		mj.icone = Reliquias.icone(String(Reliquias.buscar(jogador, String(fundir[0])).id))
		mj.jogador = jogador
		mj.so_revela = true
		_por_cima(mj)
		mj.acabou.connect(func():
			_fechar()
			atualizar())
		var res := Forja.fundir(jogador, fundir, rng)
		fundir = []
		_mostrar_reliquia(mj, res), Rect2(144, 152, 240, 40), p, 16, true)
	bt.disabled = m != ""
	botoes["fundir"] = bt
	_txt(m if m != "" else "O Aço que você gastou nos níveis delas volta pela metade.", 13, Tema.TEXTO_SUAVE, Vector2(10, 196), p, 508)
	# soltas, as mais fracas primeiro
	var l: Array = []
	for r in Reliquias.RARIDADES:
		if r != "lendaria" and (rar == "" or rar == r):
			l.append_array(Forja.soltas(jogador, r))
	if l.is_empty():
		_txt("Nenhuma relíquia solta. As presas nos espíritos não entram na fornalha.", 15, Tema.TEXTO_SUAVE, Vector2(60, 340), p, 408, false, true, 2)
		return
	const PAG := 15
	var total := ceili(l.size() / float(PAG))
	pag_fundir = clampi(pag_fundir, 0, total - 1)
	var k := 0
	for r in l.slice(pag_fundir * PAG, (pag_fundir + 1) * PAG):
		var uid := String(r.uid)
		var dentro: bool = uid in fundir
		var b := _cartao(Rect2(14 + (k % 5) * 101, 224 + (k / 5) * 100, 96, 94), Reliquias.cor(r.raridade), dentro, func():
			if uid in fundir:
				fundir.erase(uid)
			elif fundir.size() < 3:
				fundir.append(uid)
			atualizar(), p)
		b.tooltip_text = "%s\n%s\n%s" % [Reliquias.nome(r), Reliquias.texto_efeito(r), Reliquias.conjunto(r.id).nome]
		_icone(Reliquias.icone(r.id), Vector2(20, 5), 56, b)
		_txt("%s nv %d" % [Reliquias.cfg().raridades[r.raridade].nome, int(r.nivel)], 12, Reliquias.cor(r.raridade), Vector2(0, 66), b, 96, true)
		botoes["solta_" + uid] = b
		k += 1
	if total > 1:
		_bt("◀", func():
			pag_fundir = posmod(pag_fundir - 1, total)
			atualizar(), Rect2(150, 530, 44, 30), p, 15)
		_txt("%d de %d" % [pag_fundir + 1, total], 14, Tema.TEXTO_SUAVE, Vector2(200, 535), p, 128)
		_bt("▶", func():
			pag_fundir = posmod(pag_fundir + 1, total)
			atualizar(), Rect2(334, 530, 44, 30), p, 15)


# ================================================================ jardim

func _jardim() -> void:
	var c := Jardim.canteiros(jogador)
	_prontos = Jardim.prontos(jogador)
	var p := _painel(Rect2(20, 86, 840, 588), COR.jardim.darkened(0.5), Color("#16241c"))
	_txt("Canteiros", 20, Tema.OURO, Vector2(16, 10), p, 200, true, false)
	var aj := Jardim.ajudante(jogador)
	_txt("%s rega tudo sozinho quando você planta." % aj.nome_exibido() if aj else "Companheiro com amizade %d ou mais rega para você." % int(Jardim.cfg().amizade_rega), 14, Tema.BOM if aj else Tema.TEXTO_SUAVE, Vector2(200, 14), p, 440)
	var total: int = Jardim.cfg().canteiros[-1][1]
	for i in total:
		_canteiro(i, c, Vector2(20 + (i % 3) * 272, 46 + (i / 3) * 250), p)
	var secos := c.filter(func(x): return not x.is_empty() and not x.get("regado", false) and not Jardim.pronto(x)).size()
	var br := _bt("Regar tudo (+20%% na colheita)" % [] if secos > 0 else "Nada para regar", func():
		for i in c.size():
			Jardim.regar(jogador, i)
		Som.efeito("golpe_agua", -8.0, 1.3)
		_aviso("Terra molhada: 20% a mais na colheita.")
		mudou.emit()
		atualizar(), Rect2(150, 546, 260, 34), p, 15)
	br.disabled = secos == 0
	botoes["regar"] = br
	var bc := _bt("Colher tudo (%d)" % _prontos if _prontos > 0 else "Nada para colher ainda", func(): _colher(range(c.size())), Rect2(430, 546, 260, 34), p, 15, _prontos > 0)
	bc.disabled = _prontos == 0
	botoes["colher"] = bc
	_sementes()


func _canteiro(i: int, c: Array, pos: Vector2, pai: Control) -> void:
	var existe := i < c.size()
	var ca: Dictionary = c[i] if existe else {}
	var pronta := existe and Jardim.pronto(ca)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = Vector2(256, 240)
	b.add_theme_stylebox_override("normal", Tema.caixa(Color(0, 0, 0, 0.0), 12, Color(0, 0, 0, 0), 0, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color(1, 1, 1, 0.05), 12, Tema.OURO if existe else Color(0, 0, 0, 0), 2, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color(1, 1, 1, 0.09), 12, Tema.OURO, 2, 0))
	b.add_theme_stylebox_override("disabled", Tema.caixa(Color(0, 0, 0, 0.0), 12, Color(0, 0, 0, 0), 0, 0))
	pai.add_child(b)
	botoes["canteiro_%d" % i] = b
	var terra := TextureRect.new()
	terra.texture = load("res://arte/itens/%s.png" % ("canteiro_molhado" if ca.get("regado", false) else "canteiro_seco"))
	terra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terra.position = Vector2(0, 62)
	terra.size = Vector2(256, 160)
	terra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	terra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(terra)
	if not existe:
		b.disabled = true
		terra.modulate = Color(0.3, 0.3, 0.36)
		var niv := 0
		for par in Jardim.cfg().canteiros:
			if int(par[1]) > i:
				niv = int(par[0])
				break
		_txt("Jardim nível %d" % niv, 16, Tema.TEXTO_SUAVE, Vector2(0, 120), b, 256, true)
		return
	if ca.is_empty():
		_txt("Vazio" if semente == "" else "Plantar aqui", 16, Tema.TEXTO if semente != "" else Tema.TEXTO_SUAVE, Vector2(0, 120), b, 256, true)
		b.pressed.connect(func(): _plantar(i))
		return
	var id := String(ca.semente)
	var pg := Jardim.progresso(ca)
	var fase := "planta_broto" if pg < 0.34 else ("planta_muda" if pg < 1.0 else "planta_pe")
	var tm := {"planta_broto": 56.0, "planta_muda": 84.0, "planta_pe": 104.0}[fase] as float
	for k in 3:
		var base := Vector2(52 + k * 76, 150 + (k % 2) * 14)
		var pl := _icone(fase, base - Vector2(tm / 2.0, tm), tm, b)
		if pronta:
			for q in [Vector2(-26, -72), Vector2(6, -86), Vector2(-8, -50)]:
				_icone(id, base + q, 28, b)
			var tw := pl.create_tween().set_loops()
			tw.tween_property(pl, "position:y", pl.position.y - 3, 0.7 + k * 0.1).set_trans(Tween.TRANS_SINE)
			tw.tween_property(pl, "position:y", pl.position.y, 0.7 + k * 0.1).set_trans(Tween.TRANS_SINE)
	_txt(Oficios.nome(id), 15, Tema.OURO if pronta else Tema.TEXTO, Vector2(0, 2), b, 256, true)
	if pronta:
		_txt("Pronta! Toque para colher", 14, Tema.BOM, Vector2(0, 22), b, 256, true)
		b.pressed.connect(func(): _colher([i]))
	else:
		var fb := ColorRect.new()
		fb.color = Color("#0c0819")
		fb.position = Vector2(24, 226)
		fb.size = Vector2(208, 8)
		fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fb)
		var pr := ColorRect.new()
		pr.color = COR.jardim
		pr.position = fb.position
		pr.size = Vector2(208 * pg, 8)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pr)
		var l := _txt("", 14, Tema.TEXTO_SUAVE, Vector2(0, 22), b, 256)
		var f := func():
			if is_instance_valid(l):
				l.text = "faltam " + tempo(Jardim.falta_s(ca)) + ("" if ca.get("regado", false) else "  ·  seca")
				pr.size.x = 208 * Jardim.progresso(ca)
		f.call()
		_vivos.append(f)
		b.pressed.connect(func():
			var m := Jardim.regar(jogador, i)
			_aviso(m if m != "" else "Regou: 20% a mais na colheita.", false)
			if m == "":
				Som.efeito("golpe_agua", -8.0, 1.3)
				mudou.emit()
			atualizar())


func _sementes() -> void:
	var p := _painel(Rect2(872, 86, 388, 568), COR.jardim.darkened(0.3))
	_txt("Sementes", 20, Tema.OURO, Vector2(16, 10), p, 200, true, false)
	_txt("Escolha e toque num canteiro", 13, Tema.TEXTO_SUAVE, Vector2(170, 15), p, 206)
	var y := 44.0
	var tem: Dictionary = Oficios.estado(jogador).sementes
	for id in Oficios.dados().plantas:
		var pl := Jardim.planta(id)
		var n := int(tem.get(id, 0))
		var abre := Oficios.nivel(jogador, "jardim") >= int(pl.nivel)
		var b := _cartao(Rect2(12, y, 364, 60), COR.jardim, semente == id, func():
			semente = "" if semente == id else id
			msg = ""
			atualizar(), p)
		b.disabled = n <= 0 or not abre
		botoes["semente_" + String(id)] = b
		_icone("semente_" + String(id), Vector2(6, 5), 50, b, Color.WHITE if n > 0 and abre else (Color(0.45, 0.43, 0.5) if abre else Color(0.12, 0.1, 0.18)))
		_txt(Oficios.nome(id), 15, Tema.TEXTO if n > 0 and abre else Tema.TEXTO_SUAVE, Vector2(64, 8), b, 220, true, false)
		_txt("%s  ·  rende %d a %d" % [_horas(Jardim.tempo_s(jogador, id)), int(pl.qtd[0]), int(pl.qtd[1])] if abre else "Jardim nível %d" % int(pl.nivel), 13, Tema.TEXTO_SUAVE, Vector2(64, 31), b, 220, false, false)
		_txt("×%d" % n, 19, Tema.OURO if n > 0 else Tema.TEXTO_SUAVE, Vector2(288, 16), b, 70, true)
		y += 64.5


static func _horas(s: int) -> String:
	var mi := roundi(s / 60.0)
	return "%d min" % mi if mi < 60 else ("%d h" % (mi / 60) if mi % 60 == 0 else "%d h %02d" % [mi / 60, mi % 60])


func _plantar(i: int) -> void:
	if semente == "":
		_aviso("Escolha uma semente à direita. Elas caem de totens e criaturas, e o mercado do Reino de Ozne vende.", true)
	else:
		var m := Jardim.plantar(jogador, i, semente)
		_aviso(m if m != "" else "Plantou %s." % Oficios.nome(semente), m != "")
		if m == "":
			Som.efeito("passo", 0.0, 0.7)
			if int(Oficios.estado(jogador).sementes.get(semente, 0)) <= 0:
				semente = ""
			mudou.emit()
	atualizar()


func _colher(quais: Array) -> void:
	var soma := {}
	var xp := 0
	var subiu := 0
	for i in quais:
		var r := Jardim.colher(jogador, int(i), rng)
		if not r.ok:
			continue
		soma[r.id] = int(soma.get(r.id, 0)) + int(r.qtd)
		if r.semente:
			soma["semente_" + String(r.id)] = int(soma.get("semente_" + String(r.id), 0)) + 1
		xp += int(r.xp)
		subiu += int(r.subiu)
	if soma.is_empty():
		return
	var partes: Array = []
	for id in soma:
		partes.append("%d× %s" % [soma[id], Oficios.nome(id)])
	_aviso("Colheu %s.  +%d XP%s" % [", ".join(partes), xp, "  ·  Jardim nível %d!" % Oficios.nivel(jogador, "jardim") if subiu > 0 else ""])
	Som.efeito("nivel" if subiu > 0 else "recompensa")
	mudou.emit()
	atualizar()


# ================================================================ por cima

func _por_cima(c: Control) -> void:
	_fechar()
	aba = c
	c.z_index = 20
	add_child(c)


## O Esc do mundo chama isto antes de fechar a tela: true = havia algo por cima.
func fechar_aba() -> bool:
	if not _fechar():
		return false
	atualizar()
	return true


func _fechar() -> bool:
	if not is_instance_valid(aba) or aba.is_queued_for_deletion():
		return false
	aba.queue_free()
	aba = null
	return true


func _confirmar(pergunta: String, sim: Callable) -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.05, 0.75)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(f)
	_por_cima(c)
	var p := _painel(Rect2(380, 260, 520, 190), Tema.OURO, Color("#221a36"), c)
	_txt(pergunta, 18, Tema.TEXTO, Vector2(30, 24), p, 460, false, true, 3)
	botoes["sim"] = _bt("Trocar", func():
		_fechar()
		sim.call(), Rect2(90, 126, 160, 44), p, 17, true)
	botoes["nao"] = _bt("Deixar como está", func(): _fechar(), Rect2(270, 126, 160, 44), p, 15)
