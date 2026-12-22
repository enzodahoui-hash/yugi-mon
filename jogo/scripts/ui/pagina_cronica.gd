class_name PaginaCronica
extends Control
## Fim de capítulo: o pedaço da página sobe, a frase se escreve sozinha e os prêmios aparecem embaixo.

signal fechou

var rotulo := ""
var titulo := ""
var texto := ""
var numero := 0  ## página 1..7; 0 = prólogo e capítulo final
var premios: Array = []  ## [[item, qtd]]
var xp := 0
var _t := 0.0
var _lbl: Label
var _bt: Button
var _papel: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.02, 0.09, 0.9)
	fundo.size = Vector2(1280, 720)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_papel = Control.new()
	_papel.position = Vector2(250, 60)
	_papel.size = Vector2(780, 400)
	_papel.pivot_offset = Vector2(390, 200)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.draw.connect(func(): desenhar_papel(_papel, Rect2(0, 0, 780, 400), 7 + numero))
	add_child(_papel)
	_centro(_papel, rotulo.to_upper() + (("  ·  PÁGINA %d DE 7" % numero) if numero > 0 else "  ·  CONCLUÍDO"), 17, Color("#8a5a2a"), 34, 780)
	_centro(_papel, titulo, 34, Color("#4a2a14"), 60, 780)
	_lbl = Label.new()
	_lbl.text = ("“%s”" % texto) if numero > 0 else texto
	_lbl.add_theme_font_size_override("font_size", 23)
	_lbl.add_theme_color_override("font_color", Color("#3d2a18"))
	_lbl.add_theme_constant_override("line_spacing", 8)
	_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl.position = Vector2(76, 122)
	_lbl.custom_minimum_size = Vector2(628, 236)
	_lbl.set_deferred("size", Vector2(628, 236))
	_lbl.visible_ratio = 0.0
	_papel.add_child(_lbl)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.position = Vector2(140, 490)
	h.custom_minimum_size = Vector2(1000, 96)
	add_child(h)
	for p in premios + ([["xp", xp]] if xp > 0 else []):
		h.add_child(cartao_premio(String(p[0]), int(p[1])))
	_bt = Tema.botao("Guardar a página" if numero > 0 else "Continuar", func(): fechou.emit(), true)
	_bt.position = Vector2(510, 626)
	_bt.custom_minimum_size = Vector2(260, 52)
	add_child(_bt)
	Som.jingle("conquista_jingle")
	if not Config.animacoes_completas():
		_t = 60.0


static func cartao_premio(item: String, qtd: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 12, Tema.OURO, 2, 8))
	p.custom_minimum_size = Vector2(150, 92)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var ic := Tema.icone_item("atr_sabedoria" if item == "xp" else Rotina.icone_item(item), 44)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var nome := "XP de mago" if item == "xp" else Rotina.nome_item(item)
	var l := Tema.label(("%s %s" % [Rotina.milhar(qtd), nome]) if qtd > 1 else nome, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return p


static func _centro(pai: Control, t: String, tam: int, cor: Color, y: float, larg: float) -> void:
	var l := Tema.label(t, tam, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.custom_minimum_size = Vector2(larg, 0)
	pai.add_child(l)


## Folha velha com a borda rasgada.
static func desenhar_papel(c: CanvasItem, r: Rect2, semente: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = semente
	var pts := PackedVector2Array()
	var passo := 13.0
	var canto := 15.0  # os lados não chegam ao canto: a borda nunca se cruza
	var x := r.position.x + canto
	while x < r.end.x - canto:
		pts.append(Vector2(x, r.position.y + g.randf() * 5.0))
		x += passo
	var y := r.position.y + canto
	while y < r.end.y - canto:
		pts.append(Vector2(r.end.x - g.randf() * 12.0, y))
		y += passo
	x = r.end.x - canto
	while x > r.position.x + canto:
		pts.append(Vector2(x, r.end.y - g.randf() * 10.0))
		x -= passo
	y = r.end.y - canto
	while y > r.position.y + canto:
		pts.append(Vector2(r.position.x + g.randf() * 5.0, y))
		y -= passo
	var sombra := PackedVector2Array()
	for p in pts:
		sombra.append(p + Vector2(5, 8))
	c.draw_colored_polygon(sombra, Color(0, 0, 0, 0.35))
	c.draw_colored_polygon(pts, Color("#f0dfb8"))
	for i in 26:  # manchas do tempo
		var m := Vector2(g.randf_range(r.position.x + 30, r.end.x - 40), g.randf_range(r.position.y + 24, r.end.y - 30))
		c.draw_circle(m, g.randf_range(5, 24), Color(0.62, 0.42, 0.18, 0.05))
	pts.append(pts[0])
	c.draw_polyline(pts, Color("#a8803f"), 2.0)


func _process(dt: float) -> void:
	_t += dt
	var e := clampf(_t / 0.5, 0.0, 1.0)
	_papel.scale = Vector2.ONE * (0.7 + 0.3 * ease(e, 0.35))
	_papel.modulate.a = e
	_lbl.visible_ratio = clampf((_t - 0.6) / maxf(1.0, texto.length() * 0.022), 0.0, 1.0)


func _gui_input(ev: InputEvent) -> void:  # tocar fora do botão mostra a frase inteira
	if ev is InputEventMouseButton and ev.pressed:
		_t = maxf(_t, 30.0)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		fechar_aba()


## Esc (chamado pelo mundo) e E: primeiro mostra a frase inteira, depois fecha.
func fechar_aba() -> bool:
	if _lbl.visible_ratio < 1.0:
		_t = 60.0
	else:
		fechou.emit()
	return true
