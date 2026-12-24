class_name TelaChefeSaga
extends Control
## Antes do chefe da saga: quem é, o que vence ele, como o seu time se sai e um time sugerido com o que você tem.

signal escolheu(op: String)  # "lutar", "time" ou ""

var jogador: Jogador
var id := ""
var passo: Dictionary
var botoes := {}  # testes


static func criar(j: Jogador, p_id: String, p: Dictionary) -> TelaChefeSaga:
	var t := TelaChefeSaga.new()
	t.jogador = j
	t.id = p_id
	t.passo = p
	return t


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _txt(pai: Control, t: String, tam: int, cor: Color, r: Rect2, sombra := false) -> Label:
	var l := Tema.label(t, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


func _montar() -> void:
	for c in get_children():
		c.queue_free()
	botoes = {}
	var criatura := String(Cronica.def(id).criatura)
	var e: Dictionary = Dados.especies[criatura]
	var cor := Tema.cor_elemento(String(e.elementos[0]))
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc fecha
	fundo.color = Color("#0e0818")
	fundo.size = Vector2(1280, 720)
	fundo.draw.connect(func():
		for i in 14:  # luz do tipo atrás da criatura
			fundo.draw_circle(Vector2(330, 330), 330.0 - i * 22.0, Color(cor, 0.035))
		fundo.draw_rect(Rect2(660, 0, 620, 720), Color(0.09, 0.06, 0.16, 0.92))
		fundo.draw_rect(Rect2(658, 0, 3, 720), Color(cor, 0.7)))
	add_child(fundo)
	var art := ArteCriatura.new()
	art.de_especie(criatura)
	art.position = Vector2(90, 120)
	art.size = Vector2(480, 430)
	add_child(art)
	_txt(self, String(Cronica.def(id).nome), 18, cor.lightened(0.35), Rect2(40, 28, 580, 26))
	_txt(self, String(e.nome), 40, Color.WHITE, Rect2(40, 50, 580, 52), true)
	var tp := HBoxContainer.new()
	tp.position = Vector2(40, 580)
	add_child(tp)
	for el in e.elementos:
		tp.add_child(Tema.etiqueta_elemento(el))
	var can := roundi(Sagas.cansaco(jogador, id) * 100)
	if can > 0:
		_txt(self, "Ele ainda está cansado da última luta: %d%% menos vida." % can, 17, Tema.BOM, Rect2(40, 624, 580, 50))

	_txt(self, "O que vence %s" % e.nome, 20, Tema.OURO, Rect2(692, 26, 560, 28), true)
	var y := 62.0
	var lutas := Sagas.tipos_da_luta(passo, criatura)
	for i in lutas.size():
		if lutas.size() > 1:
			_txt(self, "No começo" if i == 0 else "Quando é só %s" % Dados.nome_elemento(lutas[i][0]), 15, Tema.TEXTO_SUAVE, Rect2(692, y + 4, 170, 24))
		var h := HBoxContainer.new()
		h.position = Vector2(692 if lutas.size() == 1 else 866, y)
		h.add_theme_constant_override("separation", 6)
		add_child(h)
		for x in Sagas.tipos_bons(lutas[i]).slice(0, 4 if lutas.size() == 1 else 3):
			h.add_child(Tema.etiqueta_elemento(x[0]))
			if x[1] > 2.0:
				h.add_child(Tema.label("em dobro!", 13, Tema.BOM))
		y += 38
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Tema.caixa(Color("#2b2146"), 10, Color(Tema.OURO, 0.5), 1, 12))
	caixa.position = Vector2(692, y + 6)
	add_child(caixa)
	var d := Tema.label("Dica: " + String(passo.dica), 16, Color("#f3e6c0"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(532, 66)
	caixa.add_child(d)

	_txt(self, "Seu time", 20, Tema.OURO, Rect2(692, 300, 300, 28), true)
	_linha(jogador.time(), 332.0)
	var sug := Sagas.time_sugerido(jogador, passo, criatura)
	var ids: Array = sug.map(func(m): return m.uid)
	var igual := ids.all(func(u): return u in jogador.time_ids) and ids.size() == jogador.time_ids.size()
	if igual:
		_txt(self, "É o melhor time que você tem para esta luta.", 16, Tema.BOM, Rect2(692, 470, 560, 26))
	else:
		_txt(self, "Sugestão com as suas criaturas", 17, Tema.TEXTO_SUAVE, Rect2(692, 462, 400, 26))
		_linha(sug, 490.0)
	var x := 692.0
	for b in [["lutar", "Enfrentar", 200], ["sugerido", "Usar sugestão", 176], ["", "Depois", 140]]:
		var op: String = b[0]
		var bt := Tema.botao(b[1], func(): _apertou(op), op == "lutar")
		bt.position = Vector2(x, 646)
		bt.custom_minimum_size = Vector2(b[2], 50)
		bt.disabled = op == "sugerido" and igual
		add_child(bt)
		botoes[op] = bt
		x += b[2] + 16


func _apertou(op: String) -> void:
	if op == "sugerido":
		var ids: Array[String] = []
		for m in Sagas.time_sugerido(jogador, passo, String(Cronica.def(id).criatura)):
			ids.append(m.uid)
		jogador.time_ids.assign(ids)
		Som.efeito("ui_clique")
		_montar.call_deferred()
		return
	escolheu.emit(op)


func _linha(l: Array, y: float) -> void:
	var x := 692.0
	for m in l.slice(0, 3):
		var j := Sagas.jeito(m, passo, String(Cronica.def(id).criatura))
		var ver: Array = ["Leva vantagem", Tema.BOM] if j >= 1.5 else (["Equilibrado", Tema.TEXTO] if j >= 0.8 else ["Vai sofrer", Tema.RUIM])
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#221a38"), 10, Color(ver[1], 0.55), 2, 0))
		p.position = Vector2(x, y)
		p.size = Vector2(180, 124)
		add_child(p)
		var a := ArteCriatura.new()
		a.de_mistico(m)
		a.position = Vector2(50, 2)
		a.size = Vector2(80, 66)
		p.add_child(a)
		for t in [[m.nome_exibido(), 14, Color.WHITE, 68], ["Nv %d · PM %d" % [m.nivel, m.pm()], 13, Tema.TEXTO_SUAVE, 86], [ver[0], 14, ver[1], 103]]:
			var lb := _txt(p, t[0], t[1], t[2], Rect2(4, t[3], 172, 18))
			lb.autowrap_mode = TextServer.AUTOWRAP_OFF
			lb.clip_text = true
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x += 192
