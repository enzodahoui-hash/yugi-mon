class_name PecasGinasio
extends RefCounted
## Peças das telas de ginásio: fundo na cor da Ordem, textos, figuras, barra de ânimo e a torre com a guardiã em cima.


static var _recortes := {}


## Sprite da criatura recortado e reduzido para caber em `alt` px de altura.
static func recorte(especie: String, alt: int) -> Texture2D:
	var chave := "%s_%d" % [especie, alt]
	if not _recortes.has(chave):
		var t: Texture2D = null
		var arq := "res://arte/criaturas/%s.png" % especie
		if ResourceLoader.exists(arq):
			var img: Image = (load(arq) as Texture2D).get_image().duplicate()
			if img.is_compressed():
				img.decompress()
			img = img.get_region(img.get_used_rect())
			var e := minf(alt / float(img.get_height()), alt * 1.35 / img.get_width())
			img.resize(maxi(1, roundi(img.get_width() * e)), maxi(1, roundi(img.get_height() * e)), Image.INTERPOLATE_LANCZOS)
			t = ImageTexture.create_from_image(img)
		_recortes[chave] = t
	return _recortes[chave]


static func texto(pai: Control, t: String, tam: int, cor: Color, r: Rect2, alinha := 0, sombra := false) -> Label:
	var l := Tema.label(t, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = alinha as HorizontalAlignment
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


static func figura(pai: Control, arq: String, r: Rect2, nitida := true) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(arq) if ResourceLoader.exists(arq) else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if nitida else CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


static func painel(pai: Control, r: Rect2, cor: Color, borda: Color, larg := 2, raio := 14) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.custom_minimum_size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", Tema.caixa(cor, raio, borda, larg, 0))
	pai.add_child(p)
	return p


static func botao(pai: Control, t: String, r: Rect2, acao: Callable, destaque := false, tam := 17) -> Button:
	var b := Tema.botao(t, acao, destaque)
	b.add_theme_font_size_override("font_size", tam)
	b.position = r.position
	b.custom_minimum_size = r.size
	b.focus_mode = Control.FOCUS_NONE
	pai.add_child(b)
	b.set_deferred("size", r.size)
	return b


static func criatura(pai: Control, m: Mistico, r: Rect2, animar := false) -> ArteCriatura:
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.animar = animar
	a.position = r.position
	a.size = r.size
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(a)
	return a


## Fundo: céu na cor da Ordem, raios e um chão de pedra. O primeiro filho é um ColorRect: o Esc do mundo fecha a tela.
static func fundo(pai: Control, cor: Color) -> ColorRect:
	var f := ColorRect.new()
	f.color = Color("#150e26").lerp(cor, 0.16)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.size = Vector2(1280, 720)
	f.draw.connect(func():
		var c := Vector2(230, 330)
		for i in 18:
			var a := TAU * i / 18.0
			f.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1400, c + Vector2.from_angle(a + TAU / 36.0) * 1400]), Color(cor, 0.05))
		for i in 6:
			f.draw_circle(c, 330.0 - i * 45.0, Color(cor, 0.035)))
	pai.add_child(f)
	pai.move_child(f, 0)
	return f


static func cor_animo(a: float) -> Color:
	return Color("#4fd06a") if a > 60.0 else (Color("#f2c14e") if a > 30.0 else Color("#f0604a"))


static func barra(pai: Control, r: Rect2, fracao: float, cor: Color) -> Panel:
	painel(pai, r, Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.18), 1, int(r.size.y / 2.0))
	return painel(pai, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * clampf(fracao, 0.0, 1.0)), r.size.y)), cor, Color(1, 1, 1, 0.25), 1, int(r.size.y / 2.0))


static func torre_viva(pai: Control, o: String, base: Vector2, escala := 1.0) -> TorreViva:
	var tv := TorreViva.new()
	tv.ordem = o
	tv.escala = escala
	tv.position = base
	pai.add_child(tv)
	return tv


## A torre grande com a guardiã de destaque em cima (telas).
## `antes` diferente do dono atual faz a torre se transformar na tela.
static func torre(pai: Control, j: Jogador, tr: Dictionary, base: Vector2, escala := 2.0, antes := "-") -> void:
	var o := String(tr.ordem)
	var tam := TorreViva.TAM * escala
	var tv := torre_viva(pai, o, base, escala)
	tv.guardas = tr.guardas.size()
	if antes != "-" and antes != o:
		tv.de = antes
		tv.virando = true
	var g := Ginasios.destaque(j, tr)
	if g.is_empty():
		return
	var m := Ginasios.mistico_de(j, g)
	var arte := recorte(m.especie_id, roundi(92 * escala))
	if arte == null:
		return
	var t := figura(pai, "", Rect2(base - Vector2(arte.get_width() / 2.0, tam.y - 54.0 * escala + arte.get_height()), arte.get_size()), false)
	t.texture = arte
	t.pivot_offset = Vector2(arte.get_width() / 2.0, arte.get_height())
	var tw := t.create_tween().set_loops()  # respira
	tw.tween_property(t, "scale", Vector2(0.99, 1.025), 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE)


static func relogio(s: int) -> String:
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


static func horas(s: int) -> String:
	return "%d h %02d min" % [s / 3600, s / 60 % 60] if s >= 3600 else "%d min" % maxi(1, s / 60)


static var _topos := {}


## Altura da cabeça (px a partir do alto da arte) de uma criatura desenhada pela ArteCriatura num quadrado de `lado` px.
static func topo(m: Mistico, lado: float) -> float:
	if not _topos.has(m.especie_id):
		var vazio := 0.12
		var arq := "res://arte/criaturas/%s.png" % m.especie_id
		if ResourceLoader.exists(arq):
			var img: Image = (load(arq) as Texture2D).get_image().duplicate()
			if img.is_compressed():
				img.decompress()
			vazio = float(img.get_used_rect().position.y) / img.get_height()
		_topos[m.especie_id] = vazio
	var estagio: float = [0.68, 0.86, 1.04][clampi(Dados.estagio(m.especie_id), 0, 2)]  # o mesmo de ArteCriatura
	return lado * (0.94 - (0.62 + estagio * 0.36) * (1.0 - float(_topos[m.especie_id])))


## Coração do ânimo: enche de baixo para cima e muda de cor quando está acabando.
static func coracao(c: CanvasItem, p: Vector2, tam: float, fracao: float) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) / 16.0 * tam)
	var m := func(q: PackedVector2Array, e: float) -> PackedVector2Array:
		return Transform2D(0.0, Vector2(e, e), 0.0, p) * q
	c.draw_colored_polygon(m.call(pts, 1.24), Color.WHITE)
	c.draw_colored_polygon(m.call(pts, 1.08), Color("#3a1a34"))
	var y := lerpf(tam * 1.08, -tam * 0.82, clampf(fracao, 0.0, 1.0))
	var cor := Color("#ff4f7a") if fracao > 0.6 else (Color("#ffa23c") if fracao > 0.3 else Color("#c4566a"))
	var ret := PackedVector2Array([Vector2(-tam * 2, y), Vector2(tam * 2, y), Vector2(tam * 2, tam * 2), Vector2(-tam * 2, tam * 2)])
	for q in Geometry2D.intersect_polygons(pts, ret):
		c.draw_colored_polygon(m.call(q, 1.0), cor)
	c.draw_circle(p + Vector2(-tam * 0.45, -tam * 0.35), tam * 0.16, Color(1, 1, 1, 0.65))
