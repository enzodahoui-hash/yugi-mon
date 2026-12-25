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


## Símbolos (♂ ♀ ★ ⚔ ⚙ ✦ …) que a fonte padrão não tem: no navegador viravam quadradinhos.
## A fonte de reserva vem de ferramentas/gerar_fonte_simbolos.py (recorte da DejaVu Sans).
const FONTES_RESERVA := ["res://fontes/simbolos.ttf", "res://fontes/emojis.ttf"]


static func _ligar_simbolos() -> void:
	var base: Font = ThemeDB.fallback_font
	if base == null or base.has_meta("simbolos_ligados"):
		return
	var fb := base.fallbacks.duplicate()
	for p in FONTES_RESERVA:
		var f: Font = null
		if ResourceLoader.exists(p):
			f = load(p)
		elif FileAccess.file_exists(p):  # baixou a atualização e ainda não importou: lê o arquivo direto
			var ff := FontFile.new()
			if ff.load_dynamic_font(p) == OK:
				f = ff
		if f:
			fb.append(f)
	base.fallbacks = fb
	base.set_meta("simbolos_ligados", true)


static func obter() -> Theme:
	if _tema:
		return _tema
	_ligar_simbolos()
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


## Molduras do HUD (jogo/arte/ui/). Cada uma: [margens da textura E,C,D,B], [margens do conteúdo E,C,D,B].
## Sem a imagem, volta para a caixa lisa de sempre.
const MOLDURAS := {
	"hud_painel": [[12, 12, 12, 12], [20, 16, 20, 16]],
	"hud_mini": [[12, 12, 12, 12], [12, 12, 12, 12]],
	"hud_botao_normal": [[12, 12, 12, 12], [4, 4, 4, 4]],
	"hud_botao_aceso": [[12, 12, 12, 12], [4, 4, 4, 4]],
	"hud_pergaminho": [[24, 12, 66, 36], [32, 16, 44, 18]],
	"hud_faixa": [[42, 12, 42, 30], [56, 10, 56, 26]],
}


static func moldura_ui(nome: String) -> StyleBox:
	var caminho := "res://arte/ui/%s.png" % ("hud_painel" if nome == "hud_mini" else nome)
	if not MOLDURAS.has(nome) or not ResourceLoader.exists(caminho):
		return caixa(Color(PAINEL, 0.9), 14, BORDA, 2, 12)
	var m: Array = MOLDURAS[nome]
	var s := StyleBoxTexture.new()
	s.texture = load(caminho)
	s.texture_margin_left = m[0][0]
	s.texture_margin_top = m[0][1]
	s.texture_margin_right = m[0][2]
	s.texture_margin_bottom = m[0][3]
	s.content_margin_left = m[1][0]
	s.content_margin_top = m[1][1]
	s.content_margin_right = m[1][2]
	s.content_margin_bottom = m[1][3]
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


## Número curto para painéis apertados: 950, 80,7 mil, 1,2 mi.
static func curto(n: int) -> String:
	if n < 10000:
		return str(n)
	return (("%.1f mil" % (n / 1000.0)) if n < 1000000 else ("%.1f mi" % (n / 1000000.0))).replace(".", ",")


static func botao(t: String, acao: Callable, destaque := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(acao)
	if destaque:
		b.add_theme_stylebox_override("normal", caixa(Color("#7b45d6"), 12, Color("#b58cff"), 2))
		b.add_theme_stylebox_override("hover", caixa(Color("#8f57ee"), 12, OURO, 2))
	return b


## Botão vermelho de saída (sair da batalha, deixar a criatura ir): sempre fácil de achar.
static func botao_sair(t: String, acao: Callable) -> Button:
	var b := botao(t, acao)
	b.add_theme_stylebox_override("normal", caixa(Color("#7a2633"), 12, Color("#d9616f"), 2))
	b.add_theme_stylebox_override("hover", caixa(Color("#963041"), 12, Color("#ffb0b8"), 2))
	b.add_theme_stylebox_override("pressed", caixa(Color("#5e1c27"), 12, Color("#d9616f"), 2))
	b.add_theme_color_override("font_color", Color("#ffe6e9"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


## Botão da barra do HUD: ícone grande, nome embaixo e a tecla num selinho no canto.
## icone é o id de uma arte de jogo/arte/itens/ ou um símbolo de texto (ex.: "⚙").
static func botao_dock(icone: String, texto: String, tecla: String, acao: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(80, 74)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = texto + ("  [%s]" % tecla if tecla != "" else "")
	var normal := moldura_ui("hud_botao_normal")
	var hover := moldura_ui("hud_botao_aceso")
	var apertado := moldura_ui("hud_botao_aceso")
	if apertado is StyleBoxTexture:
		apertado.modulate_color = Color(0.75, 0.75, 0.8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", apertado)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(acao)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic: Control
	if ResourceLoader.exists("res://arte/itens/%s.png" % icone):
		ic = icone_item(icone, 40)
	else:
		var g := label(icone, 28, OURO, true)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.custom_minimum_size = Vector2(40, 40)
		g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ic = g
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var l := label(texto, 13, TEXTO, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if tecla != "":
		var selo := PanelContainer.new()
		selo.add_theme_stylebox_override("panel", caixa(OURO, 6, Color(0, 0, 0, 0), 0, 2))
		selo.position = Vector2(56, 3)
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := label(tecla, 11, Color("#16122a"), true)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.add_child(t)
		b.add_child(selo)
	# cresce um pouco ao passar o mouse
	b.pivot_offset = Vector2(40, 37)
	b.mouse_entered.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(1.08, 1.08), 0.08))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.08))
	return b


static func cor_elemento(el: String) -> Color:
	Dados.garantir()
	return Color(Dados.elementos[el].cor) if Dados.elementos.has(el) else TEXTO


static func icone_elemento(el: String) -> String:
	return {"fogo": "🔥", "agua": "💧", "floresta": "🌿", "pedra": "⛰", "vento": "🌪", "neve": "❄", "pantano": "🫧", "metal": "⚙", "eletrico": "⚡", "fantasma": "👻", "dragao": "🔥", "neutro": "✦"}.get(el, "✦")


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
