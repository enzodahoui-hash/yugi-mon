class_name FichaItem
extends Control
## Ficha de um item ou moeda por cima de qualquer tela: o que é, para que serve e como conseguir, com os mesmos textos
## da Mochila. Tocar no desenho de um item ou num preço curto ("400 Aço", "3 Gemas") abre: quem acha o toque é
## `procurar`, chamado pelo _input do mundo, então vale em todas as telas sem ligar uma por uma.

## Palavra do preço -> item. As mais longas primeiro: "Pó Espiritual" antes de "Pó".
const MOEDAS := [["Aço", "aco_negro"], ["Gema", "essencia_arcana"], ["Seiva", "essencia_mistica"], ["Lume", "lume"],
	["Pó Espiritual", "po_espiritual"], ["Pó Arcano", "po_arcano"], ["Brasõ", "brasao_guilda"], ["Brasão", "brasao_guilda"],
	["Lasca", "fragmento_minerio"], ["Doce Universal", "doce_universal"], ["Doces Universais", "doce_universal"]]

var jogador: Jogador
var mundo: Node
var id := ""


static func abrir(pai: Control, j: Jogador, item: String, m: Node = null) -> FichaItem:
	var w := FichaItem.new()
	w.jogador = j
	w.mundo = m
	w.id = item
	pai.add_child(w)
	return w


func _ready() -> void:
	size = Vector2(1280, 720)
	z_index = 50
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.obter()
	set_meta("ficha_aberta", true)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.07, 0.66)
	f.size = size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 22))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size = Vector2(520, 0)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	h.add_child(Tema.icone_item(String(TelaMochila.ficha(id).get("icone", id)), 80))
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(t)
	t.add_child(Tema.label(TelaMochila.nome(id), 24, Tema.OURO, true))
	t.add_child(Tema.label("Você tem %s" % Rotina.milhar(TelaMochila.quantidade(jogador, id)), 16))
	var fi := TelaMochila.ficha(id)
	var lib: Array = TelaMochila.liberado(jogador, id)
	for b in [["O QUE É", String(fi.get("que", "")), Tema.OURO], ["PARA QUE SERVE", TelaMochila.serve(id), Tema.BOM],
			["ONDE USAR", String(fi.get("onde", "")) if lib[0] else String(lib[1]), Color("#8fd8ff")],
			["COMO CONSEGUIR MAIS", TelaMochila.como_conseguir(jogador, id), Color("#ffb870")]]:
		if String(b[1]) == "":
			continue
		v.add_child(Tema.label(b[0], 14, b[2], true))
		var l := Tema.label(b[1], 16)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(520, 0)
		v.add_child(l)
	var bs := HBoxContainer.new()
	bs.alignment = BoxContainer.ALIGNMENT_CENTER
	bs.add_theme_constant_override("separation", 12)
	v.add_child(bs)
	if mundo:
		bs.add_child(Tema.botao("Abrir na Mochila  ▸", func(): mundo.mochila_em(id)))
	var ok := Tema.botao("Entendi", queue_free, true)
	ok.custom_minimum_size = Vector2(150, 46)
	bs.add_child(ok)
	await get_tree().process_frame  # a altura só é certa depois que os textos quebram a linha
	p.reset_size()
	p.position = ((size - p.size) * 0.5).round()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()


## O item que está debaixo do dedo ("" = nenhum). Botões ficam de fora: neles o toque já faz outra coisa.
static func procurar(raiz: Node, onde: Vector2) -> String:
	var r := _descer(raiz, onde)
	return r if r != "-" else ""


## "" = nada aqui; "-" = algo na frente segura o toque.
static func _descer(n: Node, onde: Vector2) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	var c := n as Control
	var dentro := c != null and Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform_with_canvas().affine_inverse() * onde)
	if c != null and c.clip_contents and not dentro:
		return ""
	if c is BaseButton or n.has_meta("ficha_aberta"):
		return "-" if dentro else ""
	for i in range(n.get_child_count() - 1, -1, -1):
		var r := _descer(n.get_child(i), onde)
		if r != "":
			return r
	if not dentro:
		return ""
	var id := do_controle(c)
	if id != "":
		return id
	return "-" if c.mouse_filter == Control.MOUSE_FILTER_STOP or not c.gui_input.get_connections().is_empty() else ""


static func do_controle(c: Control) -> String:
	if c.has_meta("ficha_item"):
		return String(c.get_meta("ficha_item"))
	var id := ""
	if c is TextureRect and c.texture != null and String(c.texture.resource_path).begins_with("res://arte/itens/"):
		id = String(c.texture.resource_path).get_file().get_basename()
	elif c is Label and String(c.text).length() <= 32 and _tem_numero(c.text):
		var achou := MOEDAS.filter(func(m): return String(c.text).contains(m[0]))
		if achou.size() == 1:  # "Aço Negro 300 · Seiva 20" é um resumo de várias: não dá para saber qual
			id = achou[0][1]
	return id if id != "" and not TelaMochila.ficha(id).is_empty() else ""


static func _tem_numero(t: String) -> bool:
	for ch in t:
		if ch >= "0" and ch <= "9":
			return true
	return false
