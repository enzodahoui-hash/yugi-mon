class_name TelaTinta
extends Control
## Tintas do Editor da casa: o móvel escolhido em todas as cores. Clicar pinta na hora.

signal pintou(tinta: String)

var jogador: Jogador
var idx := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.08, 0.72)
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var mv: Dictionary = Casa.estado(jogador).moveis[idx]
	var d := Casa.movel(String(mv.id))
	var p := PanelContainer.new()
	p.position = Vector2(230, 40)
	p.custom_minimum_size = Vector2(820, 0)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Color("#b58cff"), 2, 16))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Tema.label("Pintar: %s" % String(d.nome), 25, Color("#d7c2ff"), true))
	v.add_child(Tema.label("Aço Negro: %s. A cor original é sempre grátis." % Rotina.milhar(jogador.inventario.aco_negro), 15, Tema.TEXTO_SUAVE))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	var tex: Texture2D = load("res://arte/mapa/%s.png" % d.sprite)
	for id in Decoracao.cfg().tintas:
		var tinta: String = "" if id == "original" else String(id)
		var t: Dictionary = Decoracao.cfg().tintas[id]
		var atual := Decoracao.tinta_de(jogador, idx) == tinta
		var b := Button.new()
		b.custom_minimum_size = Vector2(252, 158)
		for est in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(est, Tema.caixa(Tema.PAINEL_2 if est == "hover" else Color("#171029"), 12, Tema.OURO if atual else Color("#43386e"), 3 if atual else 1, 0))
		b.disabled = not atual and Oficina.preco_decoracao(jogador, int(t.preco)) > jogador.inventario.aco_negro
		b.pressed.connect(func(): pintou.emit(tinta))
		var im := TextureRect.new()
		im.texture = Decoracao.pintado(tex, String(d.sprite), tinta)
		im.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(12, 8)
		im.size = Vector2(228, 104)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		im.modulate.a = 0.45 if b.disabled else 1.0
		b.add_child(im)
		var n := Tema.label(String(t.nome), 15, Color.WHITE)
		n.position = Vector2(12, 116)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		var pr := Tema.label("em uso" if atual else ("grátis" if int(t.preco) == 0 else "%d de Aço" % Oficina.preco_decoracao(jogador, int(t.preco))), 13, Tema.BOM if atual else (Tema.RUIM if b.disabled else Color("#ffd98a")))
		pr.position = Vector2(12, 135)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pr)
		g.add_child(b)
