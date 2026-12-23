class_name TelaDecoracao
extends Control
## Piso e parede do cômodo: clicar numa estampa mostra a sala pronta; o botão compra e aplica.

signal mudou

var jogador: Jogador
var comodo := ""
var casca := ""
var _aba := "pisos"
var _ver := {"piso": "", "parede": ""}
var _sala: TextureRect
var _grade: GridContainer
var _botao: Button
var _info: Label
var _abas := {}
var _aco: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.08, 0.86)
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	_ver = Decoracao.usando(jogador, comodo)
	var p := Panel.new()
	p.position = Vector2(24, 18)
	p.size = Vector2(1232, 636)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2, 0))
	add_child(p)
	_por(Tema.label("Piso e parede", 28, Tema.OURO, true), Vector2(48, 28))
	_por(Tema.label("Cada estampa é comprada uma vez e vale para todos os cômodos.", 15, Tema.TEXTO_SUAVE), Vector2(50, 66))
	_aco = Tema.label("", 17, Color("#ffd98a"))
	_por(_aco, Vector2(1040, 40))
	# prévia da sala, sempre com os pixels inteiros
	var moldura := Panel.new()
	moldura.position = Vector2(46, 100)
	moldura.size = Vector2(652, 440)
	moldura.add_theme_stylebox_override("panel", Tema.caixa(Color("#0c0818"), 10, Color("#5a4a8a"), 2, 0))
	add_child(moldura)
	_sala = TextureRect.new()
	_sala.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sala.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_sala)
	_info = Tema.label("", 18, Color.WHITE, true)
	_por(_info, Vector2(50, 552))
	_botao = Tema.botao("", _aplicar, true)
	_botao.custom_minimum_size = Vector2(300, 52)
	_por(_botao, Vector2(398, 586))
	var x := 722.0
	for a in [["pisos", "Piso"], ["paredes", "Parede"]]:
		var id := String(a[0])
		var b := Tema.botao(String(a[1]), func():
			_aba = id
			_atualizar())
		b.custom_minimum_size = Vector2(150, 40)
		_por(b, Vector2(x, 90))
		_abas[id] = b
		x += 160.0
	_grade = GridContainer.new()
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 8)
	_por(_grade, Vector2(722, 146))
	_atualizar()


func _por(n: Control, pos: Vector2) -> void:
	n.position = pos
	add_child(n)


func _atualizar() -> void:
	var campo: String = Decoracao.GRUPOS[_aba]
	_sala.texture = Decoracao.sala(casca, _ver.piso, _ver.parede)
	var tam := _sala.texture.get_size()
	var k := minf(636.0 / tam.x, 424.0 / tam.y)
	_sala.size = tam * (floorf(k * 2.0) / 2.0 if k >= 1.0 else k)  # de meio em meio: sala grande sem borrar
	_sala.position = (Vector2(372, 320) - _sala.size / 2.0).round()
	_aco.text = "Aço Negro: %s" % Rotina.milhar(jogador.inventario.aco_negro)
	for id in _abas:
		var ativa: bool = id == _aba
		_abas[id].add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2 if ativa else Tema.PAINEL, 12, Tema.OURO if ativa else Tema.BORDA, 3 if ativa else 2))
	for f in _grade.get_children():
		_grade.remove_child(f)
		f.queue_free()
	_grade.add_child(_cartao("", {"nome": "Original", "preco": 0}, campo))
	for id in Decoracao.cfg()[_aba]:
		_grade.add_child(_cartao(id, Decoracao.cfg()[_aba][id], campo))
	var id_v := String(_ver[campo])
	var d: Dictionary = Decoracao.cfg()[_aba].get(id_v, {"nome": "Original", "preco": 0})
	_info.text = String(d.nome)
	var em_uso: bool = Decoracao.usando(jogador, comodo)[campo] == id_v
	var falta := Oficina.preco_decoracao(jogador, int(d.preco)) - jogador.inventario.aco_negro
	if em_uso:
		_botao.text = "Já está na sala"
	elif Decoracao.tem(jogador, _aba, id_v):
		_botao.text = "Usar nesta sala"
	else:
		_botao.text = "Comprar por %s de Aço" % Rotina.milhar(Oficina.preco_decoracao(jogador, int(d.preco))) if falta <= 0 else "Faltam %s de Aço" % Rotina.milhar(falta)
	_botao.disabled = em_uso or (not Decoracao.tem(jogador, _aba, id_v) and falta > 0)


func _cartao(id: String, d: Dictionary, campo: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(166, 92)
	var marcado: bool = _ver[campo] == id
	for est in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(est, Tema.caixa(Tema.PAINEL_2 if est == "hover" or marcado else Color("#171029"), 10, Tema.OURO if marcado else Color("#43386e"), 3 if marcado else 1, 0))
	b.pressed.connect(func():
		_ver[campo] = id
		_atualizar())
	var t := TextureRect.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # sem isto a estampa de 32 px não encolhe e cobre o nome
	t.position = Vector2(8, 7)
	t.size = Vector2(75, 24)  # 2x: a estampa lado a lado, como na sala
	t.scale = Vector2(2, 2)
	if id != "":
		t.texture = load(Decoracao.PASTA + "%s_%s.png" % [campo, id])
		t.stretch_mode = TextureRect.STRETCH_TILE
	else:
		t.texture = load("res://arte/interiores/%s.png" % casca)
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	b.add_child(t)
	var n := Tema.label(String(d.nome), 12, Color.WHITE)
	n.position = Vector2(8, 58)
	n.clip_text = true
	n.set_deferred("size", Vector2(152, 16))
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	var em_uso: bool = Decoracao.usando(jogador, comodo)[campo] == id
	var pr := Tema.label("em uso" if em_uso else ("sua" if Decoracao.tem(jogador, _aba, id) else "%s Aço" % Rotina.milhar(Oficina.preco_decoracao(jogador, int(d.preco)))), 12, Tema.BOM if em_uso else (Color("#ffd98a") if not Decoracao.tem(jogador, _aba, id) else Tema.TEXTO_SUAVE))
	pr.position = Vector2(8, 73)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pr)
	return b


func _aplicar() -> void:
	var campo: String = Decoracao.GRUPOS[_aba]
	var mot := Decoracao.aplicar(jogador, comodo, _aba, String(_ver[campo]))
	if mot != "":
		_info.text = mot
		Som.efeito("ui_erro")
		return
	Som.efeito("recompensa")
	mudou.emit()
	_atualizar()
