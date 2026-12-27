class_name MapaDesenho
extends RefCounted
## O desenho limpo do mapa (minimapa e tela Mapa): cores chapadas tiradas do chão do próprio reino, caminhos claros,
## água com margem, árvores redondas e prédios com contorno. Nada de tile encolhido: era ele que virava ruído.

const NEVOA := Color(0.075, 0.06, 0.14)
const CONTORNO := Color("#2b1f3d")
const PREDIO := Color("#efe2c4")
const COPAS := {"": Color("#2f7a3e"), "agua": Color("#3b9a5c"), "floresta": Color("#22683a"), "fogo": Color("#a4502c"), "neve": Color("#7fa6bf"),
	"pantano": Color("#4a6b3a"), "pedra": Color("#7a7f52"), "vento": Color("#5fae7a"), "ermo": Color("#4a3f78")}
const PREDIOS := "HCMGZJVIKFXE13"

var m: Node  # o mundo
var _cor := {}  # tipo de chão -> cor média do reino
var _neve := 0.0


func _init(mundo: Node) -> void:
	m = mundo
	_neve = 0.45 if m.festa_ui and m.mapa.exterior and m.festa_ui.nevando else 0.0
	_medir()


func tipo(c: Vector2i) -> String:
	return tipo_de(m.mapa, c)


static func tipo_de(mapa: Mapa, c: Vector2i) -> String:
	var t: String = mapa.tile(c)
	if mapa.predios.has(t) or (t in PREDIOS and not mapa.sprites.has(t)):
		return "predio"
	if t in "TPY":
		return "copa"
	match mapa.chao_de(c):
		"~": return "agua"
		"=", ":", "_", "g": return "caminho"
		"\"": return "grama"
	return "chao"


## A cor de cada tipo é a média do chão pintado do reino, com o caminho sempre mais claro e o mato mais escuro.
func _medir() -> void:
	_cor = {"chao": Color("#6fbf62"), "caminho": Color("#e2c88e"), "grama": Color("#3f8f4c"), "agua": Color("#4a8de0")}
	var img: Image = m._mini_chao
	if img and m.mapa.exterior and img.get_width() == m.mapa.largura:
		var soma := {}
		for y in m.mapa.altura:
			for x in m.mapa.largura:
				var tp := tipo(Vector2i(x, y))
				if _cor.has(tp):
					var s: Array = soma.get_or_add(tp, [0.0, 0.0, 0.0, 0])
					var p := img.get_pixel(x, y)
					s[0] += p.r
					s[1] += p.g
					s[2] += p.b
					s[3] += 1
		for tp in soma:
			_cor[tp] = Color(soma[tp][0] / soma[tp][3], soma[tp][1] / soma[tp][3], soma[tp][2] / soma[tp][3])
	var base: Color = _cor.chao
	base.v = clampf(base.v, 0.42, 0.72)
	_cor.chao = base.lerp(Color("#e6eef8"), _neve)
	_cor.caminho = _afastar(_cor.caminho, _cor.chao, 0.17)
	_cor.grama = _afastar(_cor.grama, _cor.chao, -0.13)


## Garante a diferença de claridade entre duas cores (positivo = mais clara que a outra).
static func _afastar(c: Color, de: Color, falta: float) -> Color:
	var alvo := de.get_luminance() + falta
	for i in 20:
		if (falta > 0.0 and c.get_luminance() >= alvo) or (falta < 0.0 and c.get_luminance() <= alvo):
			break
		c = c.lightened(0.08) if falta > 0.0 else c.darkened(0.08)
	return c


func imagem(q: int) -> Image:
	var img := Image.create(m.mapa.largura * q, m.mapa.altura * q, false, Image.FORMAT_RGBA8)
	img.fill(NEVOA)
	for y in m.mapa.altura:
		for x in m.mapa.largura:
			if m.revelado[y * m.mapa.largura + x]:
				pintar(img, Vector2i(x, y), q)
	return img


## Pinta uma casa do mapa num quadrado de `q` pixels (6 ou mais).
func pintar(img: Image, c: Vector2i, q: int) -> void:
	var o := c * q
	var tudo := Rect2i(o, Vector2i(q, q))
	var t: String = m.mapa.tile(c)
	if not m.mapa.exterior:  # mina: chão de terra, parede escura e as passagens claras
		var cor := Color("#8a7466") if m.mapa.passavel(c) or m.PEDRA_LETRA.has(t) else Color("#2b2233")
		img.fill_rect(tudo, Color("#ffd98a") if m.mapa.portas.has(m._k(c)) else cor)
		return
	var tp := tipo(c)
	match tp:
		"predio":
			img.fill_rect(tudo, PREDIO)
			var em_cima: bool = m.mapa.tile(c + Vector2i.UP) == t
			if em_cima and m.mapa.tile(c + Vector2i.DOWN) != t:  # a última linha é a fachada; o resto é telhado
				img.fill_rect(tudo, PREDIO.darkened(0.22))
			for d in [[Vector2i.UP, Rect2i(o, Vector2i(q, 1))], [Vector2i.DOWN, Rect2i(o + Vector2i(0, q - 1), Vector2i(q, 1))],
					[Vector2i.LEFT, Rect2i(o, Vector2i(1, q))], [Vector2i.RIGHT, Rect2i(o + Vector2i(q - 1, 0), Vector2i(1, q))]]:
				if m.mapa.tile(c + d[0]) != t:
					img.fill_rect(d[1], CONTORNO)
			return
		"agua":
			img.fill_rect(tudo, _cor.agua)
			var margem: Color = (_cor.agua as Color).lightened(0.45)
			for d in [[Vector2i.UP, Rect2i(o, Vector2i(q, 1))], [Vector2i.DOWN, Rect2i(o + Vector2i(0, q - 1), Vector2i(q, 1))],
					[Vector2i.LEFT, Rect2i(o, Vector2i(1, q))], [Vector2i.RIGHT, Rect2i(o + Vector2i(q - 1, 0), Vector2i(1, q))]]:
				if m.mapa.dentro(c + d[0]) and tipo(c + d[0]) != "agua":
					img.fill_rect(d[1], margem)
			return
		"copa":
			_copa(img, o, q, COPAS.get(m.mapa.tema, COPAS[""]))
			return
	img.fill_rect(tudo, _cor[tp])
	if tp == "grama":  # duas folhas por casa: dá para reconhecer o mato alto
		var f: Color = (_cor.grama as Color).lightened(0.22)
		img.fill_rect(Rect2i(o + Vector2i(1, 1), Vector2i(1, q / 3)), f)
		img.fill_rect(Rect2i(o + Vector2i(q / 2 + 1, q / 2), Vector2i(1, q / 3)), f)
	if m.PEDRA_LETRA.has(t):
		img.fill_rect(Rect2i(o + Vector2i(1, 1), Vector2i(q - 2, q - 2)), CONTORNO)
		img.fill_rect(Rect2i(o + Vector2i(2, 2), Vector2i(q - 4, q - 4)), Color("#bfe6ff"))
	elif String(m.mapa.extras.get(c, "")) == "arvore":
		_copa(img, o, q, Color("#1f9a6c"))
	elif not m.mapa.passavel(c) and not String(m.mapa.extras.get(c, "")).begins_with("bau|"):  # objeto pequeno: só um ponto discreto
		img.fill_rect(Rect2i(o + Vector2i(q / 3, q / 3), Vector2i(q / 3, q / 3)), (_cor[tp] as Color).darkened(0.3))


func _copa(img: Image, o: Vector2i, q: int, cor: Color) -> void:
	img.fill_rect(Rect2i(o, Vector2i(q, q)), cor.darkened(0.3))
	img.fill_rect(Rect2i(o + Vector2i(1, 0), Vector2i(q - 2, q - 1)), cor)
	img.fill_rect(Rect2i(o + Vector2i(1, 0), Vector2i(q / 2, q / 3)), cor.lightened(0.2).lerp(Color.WHITE, _neve))


# ================================================================ o que vai por cima (minimapa e tela Mapa)

## Símbolos, torres, andarilhos, missão e o mago. `esc` = pixels por casa; o chamador já deslocou o desenho.
static func por_cima(m: Node, cv: Control, esc: Vector2, simbolo: float) -> void:
	for c in m.mapa.encontrar("O"):
		cv.draw_circle((Vector2(c) + Vector2(0.5, 0.5)) * esc, 3.0, Color("#c9a6ff"))
	if m.caminho.size() > 1:  # por onde ele está indo
		var pts := PackedVector2Array([(m.pos_vis + Vector2(0.5, 0.5)) * esc])
		for c in m.caminho:
			pts.append((Vector2(c) + Vector2(0.5, 0.5)) * esc)
		cv.draw_polyline(pts, Color(0.1, 0.05, 0.2, 0.7), 4.0)
		cv.draw_polyline(pts, Color("#ffe27a"), 2.0)
	for l in m.lugares:  # símbolo de cada lugar já visto
		var cel: Vector2i = l.portas[0]
		if l.tipo == "morada" or not m.revelado[cel.y * m.mapa.largura + cel.x]:
			continue
		var tex: Texture2D = m._textura("lugar_" + String(l.tipo))
		if tex:
			var o := ((Vector2(cel) + Vector2(0.5, 0.0)) * esc).round()
			cv.draw_circle(o, simbolo * 0.62, Color("#ffd98a"))
			cv.draw_circle(o, simbolo * 0.62 - 1.5, Color("#2a1f4a"))
			cv.draw_texture_rect(tex, Rect2(o - Vector2(simbolo, simbolo) * 0.42, Vector2(simbolo, simbolo) * 0.84), false)
	if Oficina.ve_veios(m.jogador):
		m._desenhar_veios_mini(cv, esc)
	m.ginasios_ui.desenhar_mini(cv, esc)
	m.andarilhos_ui.desenhar_mini(cv, esc)
	m.cronica_ui.desenhar_mini(cv, esc)
	m.invasao_ui.desenhar_mini(cv, esc)
	m.baus_ui.desenhar_mini(cv, esc)


## O mago: seta que aponta para onde ele olha.
static func mago(m: Node, cv: Control, p: Vector2, r: float) -> void:
	var d := Vector2(m.direcao) if m.direcao != Vector2i.ZERO else Vector2.DOWN
	var l := Vector2(-d.y, d.x)
	cv.draw_circle(p, r * (1.5 + 0.15 * sin(m._t * 5.0)), Color(1, 0.35, 0.48, 0.35))
	for k in [[1.35, Color("#2a1030")], [1.0, Color.WHITE]]:
		var e: float = r * k[0]
		cv.draw_colored_polygon(PackedVector2Array([p + d * e * 1.15, p - d * e * 0.8 + l * e * 0.85, p - d * e * 0.35, p - d * e * 0.8 - l * e * 0.85]), k[1])
	cv.draw_circle(p, r * 0.32, Color("#ff5a7a"))


## Losango dourado do destino da missão (também na borda do minimapa, quando está longe).
static func alvo(m: Node, cv: Control, p: Vector2) -> void:
	var r := 6.0 + sin(m._t * 4.0)
	cv.draw_colored_polygon(m._losango(p, r + 2.0), Color("#2a1030"))
	cv.draw_colored_polygon(m._losango(p, r), Color("#ffd84a"))
	cv.draw_colored_polygon(m._losango(p, r * 0.45), Color("#a8480f"))
