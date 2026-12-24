class_name TelaMissoes
extends Control
## Livro de Missões [J]: o que está em andamento, a Crônica em capítulos, as histórias dos moradores, as páginas
## encontradas e o Diário (números). Toda missão tem "Ir até lá" e "Seguir" (a que aparece no HUD).

signal ir(id: String)
signal seguir(id: String)

const TINTA := Color("#3d2a18")
const TINTA2 := Color("#7a5a38")
const PAPEL := Color("#f6e8c8")
const ABAS := [["andamento", "Em aberto"], ["cronica", "Crônica"], ["lado", "Moradores"], ["saga", "Sagas"], ["paginas", "A Página"], ["diario", "Diário"]]
const FUNDOS := {"inicial": "res://arte/interiores/int_biblioteca_arcana.png"}

var jogador: Jogador
var seguida := ""
var numeros: Array = []  # linhas do Diário (o mundo monta)
var aba := "andamento"
var escolhida := {"cronica": "", "lado": "", "saga": ""}
var botoes := {}  # testes


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color("#2a1a30")
	fundo.size = Vector2(1280, 720)
	fundo.draw.connect(func(): _capa(fundo))
	add_child(fundo)
	move_child(fundo, 0)
	_texto(self, "Livro de Missões", 30, Tema.OURO, Rect2(36, 14, 330, 44), false, true)
	var x := 372.0
	for a in ABAS:
		var id: String = a[0]
		var b := Tema.botao(a[1], func():
			aba = id
			_montar.call_deferred(), aba == id)
		b.position = Vector2(x, 18)
		b.custom_minimum_size = Vector2(140, 44)
		add_child(b)
		botoes[id] = b
		x += 147
	match aba:
		"cronica", "lado", "saga":
			_historias(aba)
		"paginas":
			_pagina()
		"diario":
			_diario()
		_:
			_andamento()
	for n in get_children():  # o Fechar do mundo fica por cima
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _capa(p: Control) -> void:
	p.draw_rect(Rect2(0, 0, 1280, 78), Color("#1c1024"))
	p.draw_rect(Rect2(0, 76, 1280, 3), Color("#d9a441"))
	for i in 40:  # couro
		p.draw_rect(Rect2(0, 80 + i * 16, 1280, 1), Color(1, 1, 1, 0.018))
	p.draw_rect(Rect2(14, 90, 1252, 566), Color("#d9a441", 0.35), false, 2)


# ================================================================ peças

func _texto(pai: Control, t: String, tam: int, cor: Color, r: Rect2, centro := false, sombra := false) -> Label:
	var l := Tema.label(t, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


static func cor_do_reino(reino: String) -> Color:
	return Color("#b58cff") if reino in ["inicial", ""] else Tema.cor_elemento(reino)


## O que uma missão mostra: {titulo, texto, feito, total, tag, cor, premio: [[item, qtd]], pronta, historia}.
static func resumo(j: Jogador, id: String) -> Dictionary:
	if id.begins_with(Cronica.PREFIXO):
		var h := id.trim_prefix(Cronica.PREFIXO)
		var d := Cronica.def(h)
		var pr := Cronica.progresso(j, h)
		return {"titulo": String(d.nome), "texto": String(Cronica.passo(j, h).get("texto", d.resumo)), "feito": pr[0], "total": pr[1],
			"tag": "%s · %s" % [Cronica.rotulo(j, h), Cronica.nome_reino(h)], "cor": cor_do_reino(String(d.reino)), "pronta": false,
			"premio": premio_da_historia(j, h), "historia": true}
	var m := Missoes.def(id)
	var st: Dictionary = j.missoes.get(id, {"estado": "ativa", "progresso": 0})
	var rec: Dictionary = m.get("recompensa", {})
	var itens: Array = []
	if rec.has("aco_negro"):
		itens.append(["aco", int(rec.aco_negro)])
	for it in rec.get("itens", {}):
		itens.append([it, int(rec.itens[it])])
	var tag := "Pedido de Ozne"
	var reino := String(m.get("reino", ""))
	if reino != "":
		tag = "Jornada dos Reinos"
	elif String(m.get("giver", "")).begins_with("npc_"):
		tag = "Pedido de morador"
		reino = String(m.objetivo.get("elemento", ""))
	return {"titulo": String(m.get("titulo", id)).trim_prefix("Pedido: "), "texto": String(m.get("texto", "")), "feito": int(st.progresso), "total": int(m.objetivo.quantidade),
		"tag": tag, "cor": cor_do_reino(reino), "premio": itens, "pronta": String(st.estado) == "pronta", "historia": false}


static func premio_da_historia(j: Jogador, id: String) -> Array:
	var p: Dictionary = Cronica.def(id).premio
	return [["aco", int(p.aco) + int(p.aco_nivel) * j.nivel]] + (p.itens as Array)


func _premios(pai: Control, l: Array, pos: Vector2, tam := 34) -> void:
	var x := pos.x
	for it in l:
		var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), tam)
		ic.position = Vector2(x, pos.y)
		ic.size = Vector2(tam, tam)
		ic.tooltip_text = "%d× %s" % [int(it[1]), Rotina.nome_item(String(it[0]))]
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		pai.add_child(ic)
		if int(it[1]) > 1:
			var q := Tema.label(Tema.curto(int(it[1])), 14, TINTA)
			q.position = Vector2(x + tam + 3, pos.y + tam - 24)
			pai.add_child(q)
			x += q.get_minimum_size().x + 4
		x += tam + 12


func _barra(pai: Control, r: Rect2, feito: int, total: int, cor: Color) -> void:
	var b := Control.new()
	b.position = r.position
	b.size = r.size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.draw.connect(func():
		b.draw_rect(Rect2(Vector2.ZERO, r.size), Color(0.24, 0.16, 0.09, 0.25))
		b.draw_rect(Rect2(Vector2.ZERO, Vector2(r.size.x * clampf(float(feito) / maxi(1, total), 0, 1), r.size.y)), cor.darkened(0.15))
		b.draw_rect(Rect2(Vector2.ZERO, r.size), TINTA2, false, 2))
	pai.add_child(b)


func _botoes_da_missao(pai: Control, id: String, pos: Vector2) -> void:
	var b := Tema.botao("Ir até lá", func(): ir.emit(id), true)
	b.position = pos
	b.custom_minimum_size = Vector2(130, 42)
	pai.add_child(b)
	botoes["ir:" + id] = b
	var s := Tema.botao("Seguindo" if seguida == id else "Seguir", func():
		seguida = id
		seguir.emit(id)
		_montar.call_deferred())
	s.disabled = seguida == id
	s.position = pos + Vector2(0, 48)
	s.custom_minimum_size = Vector2(130, 38)
	s.tooltip_text = "Mostra esta missão no alto da tela, com a seta até ela"
	pai.add_child(s)
	botoes["seguir:" + id] = s


# ================================================================ em andamento

func _andamento() -> void:
	var l: Array = []
	for id in Cronica.ativas(jogador):
		l.append(Cronica.PREFIXO + String(id))
	for id in jogador.missoes:
		if String(jogador.missoes[id].estado) != "concluida" and not Missoes.def(id).is_empty():
			l.append(id)
	l.sort_custom(func(a, b): return a == seguida and b != seguida)
	if l.is_empty():
		_texto(self, "Nenhuma missão em aberto. Na Crônica e em Moradores dá para ver o que ainda falta começar.", 20, PAPEL, Rect2(200, 320, 880, 60), true)
		return
	var sc := ScrollContainer.new()
	sc.position = Vector2(28, 102)
	sc.size = Vector2(1224, 544)
	add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	for id in l:
		v.add_child(_cartao(id))


func _cartao(id: String) -> Control:
	var r := resumo(jogador, id)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(1200, 118)
	p.add_theme_stylebox_override("panel", Tema.caixa(PAPEL, 8, Tema.OURO if seguida == id else TINTA2, 4 if seguida == id else 2, 0))
	var faixa := ColorRect.new()
	faixa.color = r.cor
	faixa.position = Vector2(8, 8)
	faixa.size = Vector2(8, 102)
	p.add_child(faixa)
	_texto(p, r.tag, 14, (r.cor as Color).darkened(0.55), Rect2(30, 8, 700, 20))
	_texto(p, r.titulo, 21, TINTA, Rect2(30, 26, 700, 28))
	_texto(p, "Pronta! Fale com %s para receber." % Missoes.nome_giver(id) if r.pronta else r.texto, 16, Color("#2f7a3a") if r.pronta else TINTA2, Rect2(30, 56, 700, 44))
	if int(r.total) > 0:
		_barra(p, Rect2(30, 101, 420, 9), r.feito, r.total, r.cor)
		_texto(p, "%d / %d" % [r.feito, r.total], 14, TINTA2, Rect2(460, 94, 100, 20))
	_texto(p, "Recompensa" if not r.historia else "No fim da história", 14, TINTA2, Rect2(756, 14, 260, 20))
	_premios(p, r.premio, Vector2(756, 42))
	_botoes_da_missao(p, id, Vector2(1056, 14))
	return p


# ================================================================ Crônica e Moradores

func _situacao(id: String) -> String:
	if Cronica.concluida(jogador, id):
		return "feita"
	if Cronica.ativa(jogador, id):
		return "ativa"
	return "pode" if Cronica.liberada(jogador, id) else "fechada"


func _historias(tipo: String) -> void:
	var l: Array = Cronica.ids(tipo)
	if String(escolhida[tipo]) == "":
		escolhida[tipo] = l[0]
		for id in l:
			if _situacao(id) == "ativa":
				escolhida[tipo] = id
				break
	for i in l.size():
		var id: String = l[i]
		var c := _capitulo(id, tipo)
		c.position = Vector2(28 + (i % 3) * 262, 102 + (i / 3) * 182)
		add_child(c)
	var feitas := Cronica.quantas(jogador, tipo)
	_texto(self, "%d de %d concluídas" % [feitas, l.size()] if tipo != "cronica" else "%d de %d capítulos concluídos" % [feitas, l.size()], 17, PAPEL, Rect2(32, 668, 500, 26))
	if tipo == "saga":
		Passos.abriu(jogador, "sagas")
		_texto(self, "Cada saga traz uma criatura que não aparece em nenhum outro lugar.", 17, PAPEL, Rect2(290, 668, 760, 26))
		_saga(String(escolhida[tipo]))
	else:
		_detalhe(String(escolhida[tipo]))


func _capitulo(id: String, tipo: String) -> Control:
	var d := Cronica.def(id)
	var st := _situacao(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(252, 172)
	b.size = Vector2(252, 172)
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_NONE
	var marcado: bool = escolhida[tipo] == id
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, Tema.caixa(Color("#1a1024"), 6, Tema.OURO if marcado or e == "hover" else Color("#6a4a7a"), 4 if marcado else 2, 0))
	b.pressed.connect(func():
		escolhida[tipo] = id
		_montar.call_deferred())
	var cam := String(FUNDOS.get(String(d.reino), "res://arte/reinos/vista_%s.png" % d.reino))
	if ResourceLoader.exists(cam):
		var t := TextureRect.new()
		t.texture = load(cam)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.position = Vector2(5, 5)
		t.size = Vector2(242, 162)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.modulate = Color(0.30, 0.27, 0.36) if st == "fechada" else (Color(0.95, 0.95, 0.95) if st != "pode" else Color(0.62, 0.6, 0.7))
		b.add_child(t)
	if tipo == "saga":
		var a := ArteCriatura.new()
		a.de_especie(String(d.criatura))
		a.sombra = ArteCriatura.Sombra.NADA if Sagas.encontrada(jogador, id) else ArteCriatura.Sombra.SOMBRA
		a.position = Vector2(132, 4)
		a.size = Vector2(108, 94)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(a)
	var f := ColorRect.new()
	f.color = Color(0.07, 0.03, 0.12, 0.82)
	f.position = Vector2(5, 97)
	f.size = Vector2(242, 70)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(f)
	var rot := Cronica.nome_reino(id) if tipo != "cronica" else (Cronica.rotulo(jogador, id) + ("" if id in ["cap_ozne", "cap_final"] else " · " + Cronica.nome_reino(id)))
	_texto(b, rot, 14, cor_do_reino(String(d.reino)).lightened(0.35), Rect2(12, 100, 230, 18))
	_texto(b, String(d.nome) if st != "fechada" or tipo == "cronica" else "???", 17, Color.WHITE, Rect2(12, 118, 230, 46), false, true)
	var selo := ""
	var cor := Tema.BOM
	match st:
		"feita":
			selo = "Concluída"
		"ativa":
			selo = "Passo %d de %d" % [int(Cronica.estado(jogador)[id].passo) + 1, (d.passos as Array).size()]
			cor = Tema.OURO
		"pode":
			selo = "Pode começar"
			cor = Color("#9fe3ff")
		"fechada" when tipo == "saga":
			selo = "Nível %d" % int(d.nivel)
			cor = Color("#b9adc9")
	if selo != "":
		var s := Tema.label(selo, 14, Color("#1a1024"))
		s.add_theme_stylebox_override("normal", Tema.caixa(cor, 6, Color(0, 0, 0, 0), 0, 5))
		s.position = Vector2(12, 12)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(s)
	botoes["cap:" + id] = b
	return b


func _detalhe(id: String) -> void:
	var d := Cronica.def(id)
	var st := _situacao(id)
	var p := Control.new()
	p.position = Vector2(824, 102)
	p.size = Vector2(428, 540)
	p.draw.connect(func(): PaginaCronica.desenhar_papel(p, Rect2(0, 0, 428, 540), hash(id)))
	add_child(p)
	_texto(p, d.nome, 23, TINTA, Rect2(24, 16, 376, 32))
	_texto(p, d.get("sub", "Contada por %s, em %s." % [Cronica.nome_de(jogador, id, String(d.get("quem", ""))), Cronica.nome_reino(id)]), 15, TINTA2, Rect2(24, 50, 376, 40))
	_texto(p, d.resumo, 16, TINTA, Rect2(24, 94, 376, 88))
	var y := 184.0
	if st == "fechada":
		_texto(p, _como_abre(id), 16, Color("#a33a20"), Rect2(24, y, 376, 60))
	elif st == "pode":
		_texto(p, "Fale com %s, em %s, para começar." % [Cronica.nome_de(jogador, id, String(d.quem)), Cronica.nome_reino(id)] if d.has("quem") else "Viaje até %s para começar." % Cronica.nome_reino(id), 16, Color("#2f7a3a"), Rect2(24, y, 376, 50))
	else:
		var agora: int = (d.passos as Array).size() if st == "feita" else int(Cronica.estado(jogador)[id].passo)
		for i in (d.passos as Array).size():
			if i > agora:
				_texto(p, "…", 15, TINTA2, Rect2(48, y, 340, 20))
				break
			var feito := i < agora
			var alto := 26.0 if get_theme_default_font().get_string_size(String(d.passos[i].texto), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 346.0 else 45.0
			_texto(p, "✓" if feito else "•", 16, Color("#2f7a3a") if feito else Color("#a33a20"), Rect2(24, y, 20, 20))
			_texto(p, d.passos[i].texto, 15, TINTA2 if feito else TINTA, Rect2(48, y, 352, alto))
			y += alto
	_texto(p, "Recompensa do fim" if st != "feita" else "Você recebeu", 14, TINTA2, Rect2(24, 432, 240, 20))
	_premios(p, premio_da_historia(jogador, id), Vector2(24, 460), 40)
	if st == "ativa":
		_botoes_da_missao(p, Cronica.PREFIXO + id, Vector2(276, 436))
	elif st == "pode":
		var b := Tema.botao("Ir até lá", func(): ir.emit(Cronica.PREFIXO + id), true)
		b.position = Vector2(276, 456)
		b.custom_minimum_size = Vector2(130, 46)
		p.add_child(b)
		botoes["ir:" + Cronica.PREFIXO + id] = b


## Página da saga: a criatura (sombra até ser encontrada), o passo de agora com a dica e o que já ficou para trás.
func _saga(id: String) -> void:
	var d := Cronica.def(id)
	var st := _situacao(id)
	var achou := Sagas.encontrada(jogador, id)
	var e: Dictionary = Dados.especies[String(d.criatura)]
	var p := Control.new()
	p.position = Vector2(824, 102)
	p.size = Vector2(428, 540)
	p.draw.connect(func(): PaginaCronica.desenhar_papel(p, Rect2(0, 0, 428, 540), hash(id)))
	add_child(p)
	var a := ArteCriatura.new()
	a.de_especie(String(d.criatura))
	a.sombra = ArteCriatura.Sombra.NADA if achou else ArteCriatura.Sombra.SOMBRA
	a.position = Vector2(262, 12)
	a.size = Vector2(146, 128)
	p.add_child(a)
	_texto(p, d.nome, 22, TINTA, Rect2(24, 16, 236, 32))
	_texto(p, e.nome if achou else "Quem será?", 17, Color("#8a4a1a"), Rect2(24, 48, 230, 24))
	var tp := HBoxContainer.new()
	tp.position = Vector2(24, 76)
	p.add_child(tp)
	for el in e.elementos:
		tp.add_child(Tema.etiqueta_elemento(el))
	_texto(p, d.resumo, 15, TINTA, Rect2(24, 142, 380, 62))
	var y := 212.0
	if st == "fechada":
		_texto(p, "Abre no nível de mago %d. Você está no %d." % [int(d.nivel), jogador.nivel], 16, Color("#a33a20"), Rect2(24, y, 380, 60))
	elif st == "pode":
		_texto(p, "Fale com %s, em %s, para começar." % [Cronica.nome_de(jogador, id, String(d.quem)), Cronica.nome_reino(id)], 16, Color("#2f7a3a"), Rect2(24, y, 380, 60))
	elif st == "feita":
		_texto(p, "Saga concluída. %s está na sua coleção." % e.nome, 16, Color("#2f7a3a"), Rect2(24, y, 380, 60))
	else:
		var n := int(Cronica.estado(jogador)[id].passo)
		var passos: Array = d.passos
		var ps: Dictionary = passos[n]
		var pr := Cronica.progresso(jogador, id)
		_texto(p, "%s  ·  passo %d de %d" % ["Crescer juntos" if achou else "Encontrar", n + 1, passos.size()], 14, TINTA2, Rect2(24, y, 380, 20))
		_barra(p, Rect2(24, y + 22, 380, 6), n, passos.size(), Color("#d9a441"))
		_texto(p, ps.texto, 18, TINTA, Rect2(24, y + 36, 380, 48))
		if int(pr[1]) > 0:
			_barra(p, Rect2(24, y + 92, 290, 11), pr[0], pr[1], Tema.cor_elemento(String(e.elementos[0])))
			_texto(p, "%d / %d" % [pr[0], pr[1]], 15, TINTA2, Rect2(324, y + 86, 90, 22))
		if ps.has("dica"):
			_texto(p, "Dica: " + String(ps.dica), 15, Color("#5a2a6a"), Rect2(24, y + 112, 380, 64))
		var g := Sagas.texto_ganho(id, ps)
		if g != "":
			_texto(p, "Neste passo: " + g, 14, Color("#2f7a3a"), Rect2(24, y + 178, 380, 36))
	_texto(p, "No fim da saga" if st != "feita" else "Você recebeu", 14, TINTA2, Rect2(24, 432, 240, 20))
	_premios(p, premio_da_historia(jogador, id), Vector2(24, 460), 36)
	if st == "ativa":
		_botoes_da_missao(p, Cronica.PREFIXO + id, Vector2(276, 432))
	elif st == "pode":
		var b := Tema.botao("Ir até lá", func(): ir.emit(Cronica.PREFIXO + id), true)
		b.position = Vector2(276, 456)
		b.custom_minimum_size = Vector2(130, 46)
		p.add_child(b)
		botoes["ir:" + Cronica.PREFIXO + id] = b


func _como_abre(id: String) -> String:
	if String((jogador.missoes.get("m01_primeira_captura", {}) as Dictionary).get("estado", "")) != "concluida":
		return "Abre depois da primeira missão de Ozne: capturar um Místico."
	if id == "cap_final":
		return "Abre com os 7 pedaços da página. Você tem %d." % Cronica.paginas(jogador).size()
	return "Abre depois do Prólogo, na Cidade de Ozne."


# ================================================================ a página

func _pagina() -> void:
	var n := Cronica.paginas(jogador).size()
	var p := Control.new()
	p.position = Vector2(120, 98)
	p.size = Vector2(1040, 552)
	p.draw.connect(func(): PaginaCronica.desenhar_papel(p, Rect2(0, 0, 1040, 552), 3))
	add_child(p)
	_texto(p, "A página arrancada  ·  %d de 7 pedaços" % n, 24, TINTA, Rect2(40, 16, 960, 32), true)
	for i in 7:
		var y := 60.0 + i * 66.0
		var tem := i < n
		_texto(p, str(i + 1), 26, Color("#a8803f") if tem else Color("#c9b48a"), Rect2(34, y + 6, 40, 36), true)
		_texto(p, Cronica.texto_pagina(i + 1) if tem else "Este pedaço ainda está com a Ordem do Eclipse.", 16, TINTA if tem else Color("#b39c70"), Rect2(86, y + 4, 910, 60))
	if Cronica.concluida(jogador, "cap_final"):
		_texto(p, "Ozne", 26, Color("#5a2a6a"), Rect2(820, 516, 180, 32), true)


# ================================================================ diário

func _diario() -> void:
	var p := Control.new()
	p.position = Vector2(240, 98)
	p.size = Vector2(800, 552)
	p.draw.connect(func(): PaginaCronica.desenhar_papel(p, Rect2(0, 0, 800, 552), 5))
	add_child(p)
	_texto(p, "Diário do Mago", 26, TINTA, Rect2(40, 22, 720, 36), true)
	for i in numeros.size():
		_texto(p, numeros[i][0], 18, TINTA2, Rect2(80, 78 + i * 38, 440, 28))
		var v := _texto(p, numeros[i][1], 20, TINTA, Rect2(520, 76 + i * 38, 200, 30))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
