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
	return {"fogo": "🔥", "agua": "💧", "floresta": "🌿", "pedra": "⛰", "vento": "🌪", "neve": "❄", "pantano": "🫧", "neutro": "✦"}.get(el, "✦")


## Selo colorido com o nome do elemento.
static func etiqueta_elemento(el: String) -> PanelContainer:
	var p := PanelContainer.new()
	var c := cor_elemento(el)
	p.add_theme_stylebox_override("panel", caixa(c, 20, c.lightened(0.3), 1, 3))
	var l := label(Dados.nome_elemento(el), 14, Color("#16122a"))
	p.add_child(l)
	return p
