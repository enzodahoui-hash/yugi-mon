class_name TelaOficina
extends Control
## Mural da Oficina (Fase P): quadro escuro com grade, 6 ramos em colunas de cartões (a borda é a raridade),
## linhas finas ligando cada nó aos pais e a ficha da Ferreira à direita, com o botão Comprar só quando dá.

signal mudou

const COR := {"comum": Color("#b9bccb"), "verde": Color("#4fc27a"), "azul": Color("#4f8cf0"), "vermelha": Color("#e5505c"), "amarela": Color("#f2c13a")}
const COL_X := 14.0
const COL_L := 152.0
const CARTAO := Vector2(146, 52)

var jogador: Jogador
var sel := ""
var msg := ""
var _centros := {}  # id -> posição (canto esquerdo, meio) do cartão


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	_centros.clear()
	var fundo := ColorRect.new()
	fundo.color = Color("#1b1a20")
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var grade := Control.new()  # grade fraca do quadro
	grade.size = Vector2(1280, 720)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.draw.connect(func():
		for x in range(0, 1280, 32):
			grade.draw_line(Vector2(x, 0), Vector2(x, 720), Color(1, 1, 1, 0.035))
		for y in range(0, 720, 32):
			grade.draw_line(Vector2(0, y), Vector2(1280, y), Color(1, 1, 1, 0.035)))
	add_child(grade)
	var cab := Tema.label("Mural da Oficina", 28, Tema.OURO, true)
	cab.position = Vector2(16, 8)
	add_child(cab)
	var saldo := HBoxContainer.new()
	saldo.position = Vector2(300, 12)
	saldo.add_theme_constant_override("separation", 8)
	add_child(saldo)
	saldo.add_child(Tema.icone_item("aco_negro", 28))
	saldo.add_child(Tema.label("%s Aço Negro" % Rotina.milhar(jogador.inventario.aco_negro), 17))
	var linhas := Control.new()
	linhas.size = Vector2(1280, 720)
	linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(linhas)
	var rs := Oficina.ramos()
	for i in rs.size():
		_montar_coluna(rs[i], COL_X + i * COL_L)
	linhas.draw.connect(func(): _desenhar_linhas(linhas))
	linhas.queue_redraw()
	_montar_ficha()


func _montar_coluna(r: Dictionary, x: float) -> void:
	var topo := PanelContainer.new()
	topo.position = Vector2(x, 52)
	topo.custom_minimum_size = Vector2(CARTAO.x, 56)
	topo.add_theme_stylebox_override("panel", Tema.caixa(Color("#efe6cf"), 6, Color("#b8a77a"), 1, 4))
	add_child(topo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	topo.add_child(h)
	h.add_child(Tema.icone_item("ramo_" + String(r.id), 40))
	var n := 0
	for no in r.nos:
		if Oficina.tem(jogador, String(no.id)):
			n += 1
	var t := Tema.label("%s\n%d/%d" % [r.nome, n, r.nos.size()], 14, Color("#2b2418"))
	h.add_child(t)
	var y := 118.0
	for no in r.nos:
		_cartao(String(no.id), Vector2(x, y))
		y += 60.0


func _estado(id: String) -> String:
	if Oficina.tem(jogador, id):
		return "tem"
	var m := Oficina.motivo(jogador, id)
	if m == "":
		return "pode"
	if m == "Em breve.":
		return "breve"
	return "falta" if m.begins_with("Falta") else "trancado"


func _cartao(id: String, pos: Vector2) -> void:
	var d := Oficina.no(id)
	var est := _estado(id)
	var cor: Color = COR.get(String(d.raridade), Tema.BORDA)
	var fundo := Color("#26242e")
	if est == "tem":
		fundo = Color("#24352b")
	elif est == "pode":
		fundo = Color("#352a52")
	var b := Button.new()
	b.position = pos
	b.size = CARTAO
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lg := 4 if id == sel else 2
	var borda := cor if est in ["tem", "pode"] else Color(cor, 0.45)
	b.add_theme_stylebox_override("normal", Tema.caixa(fundo, 8, borda, lg, 2))
	b.add_theme_stylebox_override("hover", Tema.caixa(fundo.lightened(0.1), 8, Tema.OURO, lg, 2))
	b.add_theme_stylebox_override("pressed", Tema.caixa(fundo.darkened(0.2), 8, Tema.OURO, lg, 2))
	b.pressed.connect(func():
		sel = id
		msg = ""
		_montar())
	add_child(b)
	_centros[id] = pos + Vector2(0, CARTAO.y / 2)
	var h := HBoxContainer.new()
	h.position = Vector2(5, 6)
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ic := Tema.icone_item(String(d.icone), 34)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if est in ["trancado", "breve", "falta"]:
		ic.modulate = Color(0.35, 0.35, 0.4) if est != "falta" else Color(0.75, 0.75, 0.8)
	h.add_child(ic)
	var sub := "✓" if est == "tem" else ("Em breve" if est == "breve" else "%s Aço" % _curto(Oficina.preco_aco(id)))
	var pv := Oficina.provas(jogador, id) if est == "trancado" else []
	if not pv.is_empty() and Oficina.motivo(jogador, id).begins_with("Provas"):  # só falta provar: o cartão conta quantas
		sub = "Provas %d/%d" % [pv.filter(func(p): return p.ok).size(), pv.size()]
	if id == jogador.picareta_equipada:
		sub = "✓ equipada"
	var v := VBoxContainer.new()  # nome em até duas linhas e o preço embaixo: nada fica cortado
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(94, 40)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var cor_txt: Color = Tema.TEXTO if est != "trancado" else Tema.TEXTO_SUAVE
	var fonte := get_theme_default_font()
	var cabe: bool = fonte.get_string_size(String(d.nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= 94.0
	var l := Tema.label(String(d.nome), 12 if cabe else 11, cor_txt)
	l.custom_minimum_size = Vector2(94, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	var ls := Tema.label(sub, 12 if cabe else 11, Tema.BOM if est == "tem" else (Color("#9fe3ff") if est == "pode" else cor_txt))
	ls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ls)


func _curto(n: int) -> String:
	return Tema.curto(n) if n >= 1000000 else ("%dk" % (n / 1000) if n >= 10000 else str(n))


func _desenhar_linhas(c: Control) -> void:
	for id in _centros:
		for p in Oficina.no(id).pais:
			if not _centros.has(String(p)):
				continue
			var a: Vector2 = _centros[String(p)]
			var b: Vector2 = _centros[id]
			var cor := Color(1, 1, 1, 0.55) if Oficina.tem(jogador, String(p)) else Color(1, 1, 1, 0.18)
			var xl := a.x - 6
			c.draw_line(a, Vector2(xl, a.y), cor, 1.5)
			c.draw_line(Vector2(xl, a.y), Vector2(xl, b.y), cor, 1.5)
			c.draw_line(Vector2(xl, b.y), b, cor, 1.5)


func _montar_ficha() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.96), 14, Tema.BORDA, 2, 12))
	p.position = Vector2(938, 52)
	p.size = Vector2(330, 610)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	var ret := TextureRect.new()
	ret.custom_minimum_size = Vector2(96, 96)
	ret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ret.rotation_degrees = -3
	var expr := "feliz" if msg.begins_with("Desbloqueado") else "neutro"
	if ResourceLoader.exists("res://arte/personagens/ferreira_%s.png" % expr):
		ret.texture = load("res://arte/personagens/ferreira_%s.png" % expr)
	topo.add_child(ret)
	var fala := Tema.label("Ferreira: \"Traga Aço Negro e feitos de verdade, e eu te entrego coisa boa.\"", 14, Tema.TEXTO_SUAVE)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size = Vector2(196, 0)
	topo.add_child(fala)
	v.add_child(HSeparator.new())
	if sel == "":
		var dica := Tema.label("Toque num cartão para ver o que ele faz. A borda é a raridade: comum, verde, azul, vermelha e amarela (lendária).", 15, Tema.TEXTO)
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dica.custom_minimum_size = Vector2(300, 0)
		v.add_child(dica)
		v.add_child(Tema.label("Picareta: %s" % Oficina.no(Oficina.picareta(jogador)).nome, 15, Tema.OURO))
		v.add_child(Tema.label("Batida: %.1f s   ·   Aço +%d%%" % [Oficina.duracao_batida(jogador), roundi(Oficina.bonus_aco(jogador) * 100)], 15, Tema.TEXTO_SUAVE))
		_mostrar_proximos(v)
	else:
		var d := Oficina.no(sel)
		v.add_child(Tema.label(String(d.nome), 21, COR.get(String(d.raridade), Tema.OURO), true))
		var ef := Tema.label(String(d.efeito), 15, Tema.TEXTO)
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.custom_minimum_size = Vector2(300, 0)
		v.add_child(ef)
		var preco := "%s Aço Negro" % Rotina.milhar(Oficina.preco_aco(sel))
		if Oficina.preco_aco(sel) > 0:
			v.add_child(Tema.label(preco, 15, Color("#9fe3ff")))
		_mostrar_provas(v)
		var est := _estado(sel)
		if est == "tem":
			v.add_child(Tema.label("✓ Desbloqueado", 17, Tema.BOM))
			if sel in Oficina.PICARETAS:
				var eq := Tema.botao("Equipada" if jogador.picareta_equipada == sel else "Equipar esta picareta", func():
					Oficina.equipar_picareta(jogador, sel)
					msg = "Picareta equipada."
					mudou.emit()
					_montar(), false)
				eq.disabled = jogador.picareta_equipada == sel
				v.add_child(eq)
		elif est == "breve":
			v.add_child(Tema.label("Em breve.", 15, Tema.TEXTO_SUAVE))
		else:
			var m := Oficina.motivo(jogador, sel)
			if m == "":
				v.add_child(Tema.botao("Comprar", func():
					var r := Oficina.comprar(jogador, sel)
					msg = ("Desbloqueado: %s! %s" % [d.nome, Oficina.recado]).strip_edges() if r == "" else r
					if r == "":
						Som.efeito("conquista")
						mudou.emit()
					_montar(), true))
			else:
				var lm := Tema.label(m, 15, Tema.RUIM)
				lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lm.custom_minimum_size = Vector2(300, 0)
				v.add_child(lm)
	if msg != "":
		var lm := Tema.label(msg, 16, Tema.OURO, true)
		lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lm.custom_minimum_size = Vector2(300, 0)
		v.add_child(lm)


## Feitos que o nó escolhido pede, um por linha, com o quanto já andou.
func _mostrar_provas(v: VBoxContainer) -> void:
	var l := Oficina.provas(jogador, sel)
	if l.is_empty() or Oficina.tem(jogador, sel):
		return
	v.add_child(Tema.label("Provas", 15, Tema.OURO))
	for p in l:
		var h := HBoxContainer.new()
		h.custom_minimum_size = Vector2(300, 0)
		v.add_child(h)
		var t := Tema.label(("✓ " if p.ok else "• ") + String(p.texto), 14, Tema.BOM if p.ok else Tema.TEXTO)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(t)
		h.add_child(Tema.label("%s/%s" % [Rotina.milhar(p.tem), Rotina.milhar(p.meta)], 14, Tema.BOM if p.ok else Tema.TEXTO_SUAVE))


## Os três mais baratos que só dependem de Aço: o que dá para mirar agora. Tocar abre o cartão.
func _mostrar_proximos(v: VBoxContainer) -> void:
	var l: Array = []
	for r in Oficina.ramos():
		for n in r.nos:
			var m := Oficina.motivo(jogador, String(n.id))
			if not Oficina.tem(jogador, String(n.id)) and (m == "" or m.begins_with("Falta Aço")):
				l.append(String(n.id))
	l.sort_custom(func(a, b): return Oficina.preco_aco(a) < Oficina.preco_aco(b))
	if l.is_empty():
		return
	v.add_child(HSeparator.new())
	v.add_child(Tema.label("Ao seu alcance", 15, Tema.OURO))
	for id in l.slice(0, 3):
		var falta := Oficina.preco_aco(id) - jogador.inventario.aco_negro
		var b := Tema.botao("%s\n%s" % [Oficina.no(id).nome, "%s de Aço" % Rotina.milhar(Oficina.preco_aco(id)) if falta <= 0 else "faltam %s de Aço" % Rotina.milhar(falta)], func():
			sel = id
			msg = ""
			_montar(), falta <= 0)
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(300, 52)
		v.add_child(b)


## O botão "Fechar [Esc]" do mundo volta para a frente depois de remontar a tela.
func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)
