class_name TelaOficina
extends Control
## Mural da Oficina (Fase P): os 6 ramos à esquerda, os cartões de UM ramo no meio (a borda é a raridade)
## e a ficha da Ferreira à direita, com o botão Comprar só quando dá.

signal mudou

const COR := {"comum": Color("#b9bccb"), "verde": Color("#4fc27a"), "azul": Color("#4f8cf0"), "vermelha": Color("#e5505c"), "amarela": Color("#f2c13a")}
const NOME_COR := {"comum": "Comum", "verde": "Incomum", "azul": "Rara", "vermelha": "Épica", "amarela": "Lendária"}
const CARTAO := Vector2(314, 110)

var jogador: Jogador
var ramo := ""  # vazio: abre no ramo do cartão escolhido ou no primeiro que tem algo para comprar
var sel := ""
var msg := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	if sel != "" and not Oficina.no(sel).is_empty():
		ramo = String(Oficina.no(sel).ramo)
	if ramo == "":
		ramo = _primeiro_ramo()
	var fundo := ColorRect.new()
	fundo.color = Color("#1b1a20")
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	PecasGinasio.texto(self, "Mural da Oficina", 28, Tema.OURO, Rect2(20, 10, 320, 40), 0, true)
	PecasGinasio.figura(self, "res://arte/itens/aco_negro.png", Rect2(904, 12, 38, 38), false)
	PecasGinasio.texto(self, "%s de Aço Negro" % Rotina.milhar(jogador.inventario.aco_negro), 20, Tema.TEXTO, Rect2(950, 16, 310, 30))
	var y := 64.0
	for r in Oficina.ramos():
		_botao_ramo(r, Rect2(16, y, 216, 90))
		y += 98.0
	_montar_cartoes()
	_montar_ficha()


func _primeiro_ramo() -> String:
	for r in Oficina.ramos():
		if _para_comprar(r) > 0:
			return String(r.id)
	return String(Oficina.ramos()[0].id)


func _para_comprar(r: Dictionary) -> int:
	return r.nos.filter(func(no): return _estado(String(no.id)) == "pode").size()


func _botao_ramo(r: Dictionary, ret: Rect2) -> void:
	var aberto := String(r.id) == ramo
	var b := _caixa_botao(ret, Color("#3a2f5c") if aberto else Color("#26242e"), Tema.OURO if aberto else Color("#4a4658"), 3 if aberto else 2)
	b.set_meta("ramo", String(r.id))
	b.pressed.connect(func():
		ramo = String(r.id)
		sel = ""
		msg = ""
		_montar())
	PecasGinasio.figura(b, "res://arte/itens/ramo_%s.png" % r.id, Rect2(8, 15, 60, 60), false)
	PecasGinasio.texto(b, String(r.nome), 18, Tema.TEXTO, Rect2(76, 8, 134, 26))
	var n: int = r.nos.filter(func(no): return Oficina.tem(jogador, String(no.id))).size()
	var total: int = r.nos.size()
	PecasGinasio.texto(b, "%d de %d" % [n, total] if n < total else "✓ completo", 15, Tema.TEXTO_SUAVE if n < total else Tema.BOM, Rect2(76, 33, 134, 22))
	var c := _para_comprar(r)
	if c > 0:
		PecasGinasio.texto(b, "%d para comprar" % c, 15, Tema.OURO, Rect2(76, 57, 138, 22))


func _caixa_botao(ret: Rect2, cor: Color, borda: Color, larg: int) -> Button:
	var b := Button.new()
	b.position = ret.position
	b.size = ret.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", Tema.caixa(cor, 12, borda, larg, 2))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.lightened(0.1), 12, Tema.OURO, larg, 2))
	b.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.2), 12, Tema.OURO, larg, 2))
	add_child(b)
	return b


func _estado(id: String) -> String:
	if Oficina.tem(jogador, id):
		return "tem"
	var m := Oficina.motivo(jogador, id)
	if m == "":
		return "pode"
	if m == "Em breve.":
		return "breve"
	return "falta" if m.begins_with("Falta") else "trancado"


func _montar_cartoes() -> void:
	var k := 0
	for r in Oficina.ramos():
		if String(r.id) != ramo:
			continue
		for no in r.nos:
			_cartao(String(no.id), Vector2(248 + (k % 2) * 326, 64 + int(k / 2.0) * 119))
			k += 1


func _cartao(id: String, pos: Vector2) -> void:
	var d := Oficina.no(id)
	var est := _estado(id)
	var cor: Color = COR.get(String(d.raridade), Tema.BORDA)
	var fundo: Color = {"tem": Color("#24352b"), "pode": Color("#3d2f63"), "falta": Color("#2b2836")}.get(est, Color("#222027"))
	var b := _caixa_botao(Rect2(pos, CARTAO), fundo, cor if est != "trancado" and est != "breve" else Color(cor, 0.4), 4 if id == sel else 2)
	b.set_meta("no", id)
	b.pressed.connect(func():
		sel = id
		msg = ""
		_montar())
	var fig := PecasGinasio.figura(b, "res://arte/itens/%s.png" % d.icone, Rect2(12, 21, 68, 68), false)
	if est in ["trancado", "breve"]:
		fig.modulate = Color(0.5, 0.5, 0.56)
	var caixa := VBoxContainer.new()  # nome em até duas linhas e a situação logo embaixo, no meio do cartão
	caixa.position = Vector2(92, 8)
	caixa.custom_minimum_size = Vector2(212, 94)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 2)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caixa)
	var quase := Tema.TEXTO if est != "trancado" else Color("#b9b3cc")
	var situacao := _situacao(id, est)
	for par in [[String(d.nome), 18, quase], [situacao[0], 15, situacao[1]]]:
		var l := Tema.label(par[0], par[1], par[2])
		l.custom_minimum_size = Vector2(212, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(l)


## O que o cartão diz embaixo do nome: [texto, cor]. Quem está trancado conta o que falta primeiro.
func _situacao(id: String, est: String) -> Array:
	if est == "tem":
		return ["✓ Equipada" if id == Oficina.picareta(jogador) else "✓ É seu", Tema.BOM]
	if est == "pode":
		return ["Comprar por %s" % Rotina.milhar(Oficina.preco_aco(id)), Tema.OURO]
	if est == "breve":
		return ["Em breve", Tema.TEXTO_SUAVE]
	if est == "falta":
		return ["Faltam %s de Aço" % Rotina.milhar(Oficina.preco_aco(id) - jogador.inventario.aco_negro), Color("#9fe3ff")]
	for p in Oficina.no(id).pais:
		if not Oficina.tem(jogador, String(p)):
			return ["Depois de %s" % Oficina.no(String(p)).nome, Tema.TEXTO_SUAVE]
	var pv := Oficina.provas(jogador, id)
	if Oficina.motivo(jogador, id).begins_with("Provas"):  # só falta provar: o cartão conta quantas
		return ["Provas: %d de %d" % [pv.filter(func(p): return p.ok).size(), pv.size()], Color("#ffcf8a")]
	return [Oficina.motivo(jogador, id).replace("Precisa: ", "Mago ").trim_suffix("."), Tema.TEXTO_SUAVE]


func _montar_ficha() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.96), 14, Tema.BORDA, 2, 12))
	p.position = Vector2(904, 64)
	p.size = Vector2(360, 590)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	var ret := TextureRect.new()
	ret.custom_minimum_size = Vector2(88, 88)
	ret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ret.rotation_degrees = -3
	var expr := "feliz" if msg.begins_with("Desbloqueado") else "neutro"
	if ResourceLoader.exists("res://arte/personagens/ferreira_%s.png" % expr):
		ret.texture = load("res://arte/personagens/ferreira_%s.png" % expr)
	topo.add_child(ret)
	var fala := Tema.label("Ferreira: \"Traga Aço Negro e feitos de verdade, e eu te entrego coisa boa.\"", 15, Tema.TEXTO_SUAVE)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size = Vector2(226, 0)
	topo.add_child(fala)
	v.add_child(HSeparator.new())
	if sel == "":
		var dica := Tema.label("Toque num cartão para ver o que ele faz.", 16, Tema.TEXTO)
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dica.custom_minimum_size = Vector2(326, 0)
		v.add_child(dica)
		v.add_child(Tema.label("Picareta: %s" % Oficina.no(Oficina.picareta(jogador)).nome, 16, Tema.OURO))
		v.add_child(Tema.label("Batida: %.1f s   ·   Aço +%d%%" % [Oficina.duracao_batida(jogador), roundi(Oficina.bonus_aco(jogador) * 100)], 15, Tema.TEXTO_SUAVE))
		_mostrar_proximos(v)
	else:
		var d := Oficina.no(sel)
		var cor: Color = COR.get(String(d.raridade), Tema.OURO)
		var tit := HBoxContainer.new()
		tit.add_theme_constant_override("separation", 12)
		v.add_child(tit)
		tit.add_child(Tema.icone_item(String(d.icone), 72))
		var nomes := VBoxContainer.new()
		nomes.alignment = BoxContainer.ALIGNMENT_CENTER
		tit.add_child(nomes)
		var nome := Tema.label(String(d.nome), 22, cor, true)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.custom_minimum_size = Vector2(240, 0)
		nomes.add_child(nome)
		nomes.add_child(Tema.label(String(NOME_COR.get(String(d.raridade), "")), 15, Tema.TEXTO_SUAVE))
		var ef := Tema.label(String(d.efeito), 16, Tema.TEXTO)
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.custom_minimum_size = Vector2(326, 0)
		v.add_child(ef)
		var preco := "%s Aço Negro" % Rotina.milhar(Oficina.preco_aco(sel))
		if Oficina.preco_aco(sel) > 0:
			v.add_child(Tema.label(preco, 17, Color("#9fe3ff")))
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
				lm.custom_minimum_size = Vector2(326, 0)
				v.add_child(lm)
		_mostrar_filhos(v)
	if msg != "":
		var lm := Tema.label(msg, 16, Tema.OURO, true)
		lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lm.custom_minimum_size = Vector2(326, 0)
		v.add_child(lm)


## Feitos que o nó escolhido pede, um por linha, com o quanto já andou.
func _mostrar_provas(v: VBoxContainer) -> void:
	var l := Oficina.provas(jogador, sel)
	if l.is_empty() or Oficina.tem(jogador, sel):
		return
	v.add_child(Tema.label("Provas", 17, Tema.OURO))
	for p in l:
		var h := HBoxContainer.new()
		h.custom_minimum_size = Vector2(326, 0)
		v.add_child(h)
		var t := Tema.label(("✓ " if p.ok else "• ") + String(p.texto), 15, Tema.BOM if p.ok else Tema.TEXTO)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(t)
		h.add_child(Tema.label("%s/%s" % [Rotina.milhar(p.tem), Rotina.milhar(p.meta)], 15, Tema.BOM if p.ok else Tema.TEXTO_SUAVE))


## O que este nó abre: tocar pula para o cartão.
func _mostrar_filhos(v: VBoxContainer) -> void:
	var l: Array = []
	for r in Oficina.ramos():
		for n in r.nos:
			if sel in n.pais and not Oficina.tem(jogador, String(n.id)):
				l.append(String(n.id))
	if l.is_empty():
		return
	v.add_child(HSeparator.new())
	v.add_child(Tema.label("Abre depois", 17, Tema.OURO))
	for id in l:
		var b := Tema.botao(String(Oficina.no(id).nome), func():
			sel = id
			msg = ""
			_montar())
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(326, 44)
		v.add_child(b)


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
	v.add_child(Tema.label("Ao seu alcance", 17, Tema.OURO))
	for id in l.slice(0, 3):
		var falta := Oficina.preco_aco(id) - jogador.inventario.aco_negro
		var b := Tema.botao("%s\n%s" % [Oficina.no(id).nome, "%s de Aço" % Rotina.milhar(Oficina.preco_aco(id)) if falta <= 0 else "faltam %s de Aço" % Rotina.milhar(falta)], func():
			sel = id
			msg = ""
			_montar(), falta <= 0)
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(326, 58)
		v.add_child(b)


## O botão "Fechar [Esc]" do mundo volta para a frente depois de remontar a tela.
func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)
