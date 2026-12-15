class_name Tema
extends RefCounted
## Tema visual único do jogo (cores, botões, painéis). Use Tema.aplicar(no_raiz).

const FUNDO := Color("#120e24")
const PAINEL := Color("#1e1838")
const PAINEL_2 := Color("#2a2250")
const BORDA := Color("#4b3f86")
const TEXTO := Color("#efeaff")
const TEXTO_SUAVE := Color("#a89fd0")
const OURO := Color("#f2c14e")
const BOM := Color("#7dffa0")
const RUIM := Color("#ff8a7a")
const MANA := Color("#5aa8ff")

static var _tema: Theme


static func aplicar(no: Control) -> void:
	no.theme = obter()


static func obter() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font_size = 17
	t.set_color("font_color", "Label", TEXTO)
	# botões
	t.set_stylebox("normal", "Button", caixa(PAINEL_2, 12, BORDA, 2))
	t.set_stylebox("hover", "Button", caixa(PAINEL_2.lightened(0.12), 12, OURO, 2))
	t.set_stylebox("pressed", "Button", caixa(PAINEL_2.darkened(0.2), 12, OURO, 2))
	t.set_stylebox("disabled", "Button", caixa(Color(PAINEL, 0.6), 12, Color(BORDA, 0.4), 2))
	t.set_stylebox("focus", "Button", caixa(Color(0, 0, 0, 0), 12, Color(OURO, 0.6), 2))
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", OURO)
	t.set_color("font_disabled_color", "Button", Color(TEXTO_SUAVE, 0.5))
	t.set_constant("h_separation", "Button", 8)
	# painéis
	t.set_stylebox("panel", "PanelContainer", caixa(Color(PAINEL, 0.94), 16, BORDA, 2))
	t.set_stylebox("panel", "Panel", caixa(Color(PAINEL, 0.94), 16, BORDA, 2))
	# campos
	t.set_stylebox("normal", "LineEdit", caixa(PAINEL, 10, BORDA, 2))
	t.set_stylebox("focus", "LineEdit", caixa(PAINEL, 10, OURO, 2))
	t.set_color("font_color", "LineEdit", TEXTO)
	# barras
	t.set_stylebox("background", "ProgressBar", caixa(Color(0, 0, 0, 0.45), 8))
	t.set_stylebox("fill", "ProgressBar", caixa(Color("#3ddc84"), 8))
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	_tema = t
	return t


static func caixa(cor: Color, raio := 12, borda := Color(0, 0, 0, 0), largura_borda := 0, margem := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = borda
	s.set_border_width_all(largura_borda)
	s.content_margin_left = margem + 4
	s.content_margin_right = margem + 4
	s.content_margin_top = margem
	s.content_margin_bottom = margem
	s.anti_aliasing = true
	return s


static func label(t: String, tam := 17, cor := TEXTO, sombra := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if sombra:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
	return l


static func botao(t: String, acao: Callable, destaque := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(acao)
	if destaque:
		b.add_theme_stylebox_override("normal", caixa(Color("#7b45d6"), 12, Color("#b58cff"), 2))
		b.add_theme_stylebox_override("hover", caixa(Color("#8f57ee"), 12, OURO, 2))
	return b


static func cor_elemento(el: String) -> Color:
	Dados.garantir()
	return Color(Dados.elementos[el].cor) if Dados.elementos.has(el) else TEXTO


static func icone_elemento(el: String) -> String:
	return {"fogo": "🔥", "agua": "💧", "floresta": "🌿", "pedra": "⛰", "vento": "🌪", "neve": "❄", "pantano": "🫧", "metal": "⚙", "eletrico": "⚡", "neutro": "✦"}.get(el, "✦")


## Selo colorido com o nome do elemento.
static func etiqueta_elemento(el: String) -> PanelContainer:
	var p := PanelContainer.new()
	var c := cor_elemento(el)
	p.add_theme_stylebox_override("panel", caixa(c, 20, c.lightened(0.3), 1, 3))
	var l := label(Dados.nome_elemento(el), 14, Color("#16122a"))
	p.add_child(l)
	return p


## Ícone de um item (arte/itens/<id>.png). Sem arte: círculo colorido com a inicial.
## Frutas de captura desenhadas (até as artes do briefing existirem em arte/itens/<id>.png).
static func desenhar_fruta(c: CanvasItem, id: String, centro: Vector2, r: float) -> void:
	var folha := Color("#4caf50")
	match id:
		"jabuticaba_runica":  # cacho roxo-escuro brilhante com runas azuis
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-r * 0.1, -r * 0.8), centro + Vector2(r * 0.6, -r * 0.95), centro + Vector2(r * 0.2, -r * 0.55)]), folha)
			for p in [Vector2(-0.35, 0.15), Vector2(0.35, 0.15), Vector2(0, -0.25), Vector2(0, 0.5)]:
				var q: Vector2 = centro + p * r
				c.draw_circle(q, r * 0.36, Color("#2a1440"))
				c.draw_circle(q + Vector2(-r * 0.1, -r * 0.12), r * 0.09, Color(1, 1, 1, 0.7))
				c.draw_line(q + Vector2(-r * 0.08, r * 0.05), q + Vector2(r * 0.1, r * 0.05), Color("#7fd0ff"), 2.0)
				c.draw_line(q + Vector2(0, -r * 0.05), q + Vector2(0, r * 0.15), Color("#7fd0ff"), 2.0)
		"pitanga_dourada":  # dourada com gomos e um brilho
			c.draw_circle(centro + Vector2(0, r * 0.1), r * 0.72, Color("#f2b632"))
			for k in 6:
				var a := TAU * k / 6.0
				c.draw_line(centro + Vector2(0, r * 0.1), centro + Vector2(0, r * 0.1) + Vector2(cos(a), sin(a)) * r * 0.7, Color("#c98a10"), 2.0)
			c.draw_circle(centro + Vector2(-r * 0.25, -r * 0.15), r * 0.14, Color(1, 1, 0.85, 0.9))
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r * 0.55), centro + Vector2(r * 0.55, -r * 0.95), centro + Vector2(r * 0.25, -r * 0.45)]), folha)
			c.draw_line(centro + Vector2(r * 0.55, -r * 0.75), centro + Vector2(r * 0.8, -r), Color(1, 1, 0.7), 2.0)
		"caja_gemeo":  # dois cajás amarelo-alaranjados unidos pelo cabo
			for s in [-1.0, 1.0]:
				var q: Vector2 = centro + Vector2(s * r * 0.36, r * 0.15)
				c.draw_set_transform(q, s * 0.25, Vector2(0.75, 1.0))
				c.draw_circle(Vector2.ZERO, r * 0.48, Color("#f5a623"))
				c.draw_circle(Vector2(-r * 0.12, -r * 0.18), r * 0.12, Color(1, 1, 0.8, 0.8))
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				c.draw_line(q + Vector2(0, -r * 0.45), centro + Vector2(0, -r * 0.7), Color("#6b4a2a"), 2.5)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r * 0.7), centro + Vector2(r * 0.45, -r * 0.95), centro + Vector2(r * 0.15, -r * 0.55)]), folha)


static func icone_item(id: String, tam := 40) -> Control:
	if id in ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"] and not ResourceLoader.exists("res://arte/itens/%s.png" % id):
		var f := Control.new()
		f.custom_minimum_size = Vector2(tam, tam)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.draw.connect(func(): desenhar_fruta(f, id, Vector2(tam, tam) * 0.5, tam * 0.5))
		return f
	var p := "res://arte/itens/%s.png" % ("pergaminho" if id.begins_with("pergaminho_") else id)
	if not ResourceLoader.exists(p):
		# pedras/fragmentos de elemento usam a cor do elemento
		var base := id
		for pre in ["pedra_", "frag_"]:
			if id.begins_with(pre):
				base = id.substr(pre.length())
				if ResourceLoader.exists("res://arte/itens/pedra_universal.png") and pre == "pedra_" and base == "universal":
					p = "res://arte/itens/pedra_universal.png"
	if ResourceLoader.exists(p):
		var t := TextureRect.new()
		t.texture = load(p)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(tam, tam)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	var el := id.get_slice("_", id.get_slice_count("_") - 1)
	var cor := cor_elemento(el) if ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"].has(el) else Color("#8a7fc0")
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(tam, tam)
	c.add_theme_stylebox_override("panel", caixa(cor, tam / 2, cor.lightened(0.4), 2, 0))
	var l := label(id.substr(0, 1).to_upper(), int(tam * 0.45), Color.WHITE, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(l)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
