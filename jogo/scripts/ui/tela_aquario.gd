class_name TelaAquario
extends Control
## O fundo do Aquário Vivo: as criaturas de Água do jogador nadando de verdade. Clicar numa faz ela responder.
## O cenário (luz, areia, algas, bolhas) é desenhado aqui, sem imagem nova.

var jogador: Jogador
var _peixes: Array = []  # {mi, tex, p, v, fase, alvo_y, eco}
var _bolhas: Array = []
var _algas: Array = []
var _t := 0.0
var _palco: Control
var _nome: Label
var _sobre := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color("#0b3a5c")
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.mouse_filter = Control.MOUSE_FILTER_STOP
	_palco.draw.connect(_desenhar)
	_palco.gui_input.connect(_entrada)
	add_child(_palco)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 17:
		_algas.append({"x": 30.0 + i * 77.0 + r.randf_range(-24, 24), "h": r.randf_range(90, 250), "f": r.randf() * TAU,
			"cor": [Color("#1f7a5a"), Color("#2b9468"), Color("#7a3a72"), Color("#176a63")][i % 4], "l": r.randf_range(9, 17)})
	for i in 34:
		_bolhas.append({"x": r.randf() * 1280, "y": r.randf() * 720, "r": r.randf_range(2.5, 9), "v": r.randf_range(24, 74), "f": r.randf() * TAU})
	var lista := MoveisVivos.criaturas(jogador, "agua", 8)
	for k in lista.size():
		var mi: Mistico = lista[k]
		var tex := reduzida(mi.especie_id, clampf(165.0 * pow(maxf(0.1, mi.altura_m), 0.38), 96, 270), mi.cor_giro if mi.cintilante else 0.0)
		if tex:
			_peixes.append({"mi": mi, "tex": tex, "p": Vector2(r.randf_range(160, 1120), 160 + (k % 4) * 108 + r.randf_range(-20, 20)),
				"v": r.randf_range(34, 78) * (1 if r.randf() < 0.5 else -1), "fase": r.randf() * TAU, "eco": 0.0})
	_peixes.sort_custom(func(a, b): return a.tex.get_height() < b.tex.get_height())  # as grandes na frente
	var tit := Tema.label("Aquário Vivo", 32, Color.WHITE, true)
	tit.position = Vector2(34, 18)
	add_child(tit)
	var sub := Tema.label("Suas criaturas de Água. Clique numa para chamá-la." if not _peixes.is_empty()
		else "Ainda vazio: capture criaturas de Água e elas aparecem nadando aqui.", 17, Color("#cdefff"), true)
	sub.position = Vector2(36, 62)
	add_child(sub)
	_nome = Tema.label("", 20, Color.WHITE, true)
	_nome.size = Vector2(360, 30)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nome)


static var _cache := {}


## A arte da criatura sem as margens vazias, com `alt` pixels de altura (nítida, com a cor do Cintilante).
static func reduzida(especie: String, alt: float, giro := 0.0) -> Texture2D:
	var chave := "%s@%d@%.3f" % [especie, roundi(alt), giro]
	if not _cache.has(chave):
		_cache[chave] = _reduzir("res://arte/criaturas/%s.png" % especie, alt, giro)
	return _cache[chave]


static func _reduzir(caminho: String, alt: float, giro := 0.0) -> Texture2D:
	if not ResourceLoader.exists(caminho):
		return null
	var img: Image = (load(caminho) as Texture2D).get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img = img.get_region(img.get_used_rect())
	var s := minf(alt / img.get_height(), alt * 1.6 / img.get_width())
	img.resize(maxi(1, roundi(img.get_width() * s)), maxi(1, roundi(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	if giro > 0.0:
		CasaUI._girar_cor(img, giro)
	return ImageTexture.create_from_image(img)


func _process(dt: float) -> void:
	_t += dt
	for b in _bolhas:
		b.y -= b.v * dt
		if b.y < -12:
			b.y = 730.0
			b.x = fposmod(b.x + 311.0, 1280.0)
	for p in _peixes:
		var meio: float = p.tex.get_width() / 2.0
		p.p.x += p.v * dt * (2.6 if p.eco > 0.0 else 1.0)
		p.eco = maxf(0.0, p.eco - dt)
		if p.p.x < meio + 16 and p.v < 0 or p.p.x > 1264 - meio and p.v > 0:
			p.v = -p.v
	_palco.queue_redraw()
	if _sobre >= 0 and _sobre < _peixes.size():
		var q: Dictionary = _peixes[_sobre]
		_nome.position = _centro(q) + Vector2(-180, -q.tex.get_height() / 2.0 - 36)


func _centro(p: Dictionary) -> Vector2:
	return p.p + Vector2(0, sin(_t * 0.9 + p.fase) * 16.0)


func _peixe_em(pos: Vector2) -> int:
	for i in range(_peixes.size() - 1, -1, -1):
		var t: Vector2 = _peixes[i].tex.get_size()
		if Rect2(_centro(_peixes[i]) - t / 2.0, t).has_point(pos):
			return i
	return -1


func _entrada(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_sobre = _peixe_em(ev.position)
		_nome.text = "%s · nível %d" % [_peixes[_sobre].mi.nome_exibido(), _peixes[_sobre].mi.nivel] if _sobre >= 0 else ""
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var i := _peixe_em(ev.position)
		if i >= 0:
			chamar(i)


func chamar(i: int) -> void:
	_peixes[i].eco = 1.4
	Som.voz_de(_peixes[i].mi)


func _desenhar() -> void:
	var c := _palco
	# água: mais clara em cima
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("#3fb6d8"), Color("#2f9ccc"), Color("#0a2c52"), Color("#0b3560")]))
	for i in 6:  # raios de luz
		var x := 80.0 + i * 230.0 + sin(_t * 0.23 + i) * 46.0
		var a := 0.055 + 0.03 * sin(_t * 0.5 + i * 1.7)
		c.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 74, 0), Vector2(x - 40, 640), Vector2(x - 210, 640)]),
			PackedColorArray([Color(1, 1, 0.9, a * 2.0), Color(1, 1, 0.9, a * 2.0), Color(1, 1, 0.9, 0), Color(1, 1, 0.9, 0)]))
	# pedras do fundo
	for i in 7:
		c.draw_circle(Vector2(60 + i * 205, 690 + (i % 3) * 12), 62 + (i * 37) % 44, Color("#0d3350"))
	for g in _algas:
		_alga(c, g)
	# areia
	var areia := PackedVector2Array([Vector2(0, 720)])
	for i in 33:
		areia.append(Vector2(i * 40, 664 + sin(i * 0.7) * 9.0 + sin(i * 0.23 + 1) * 8.0))
	areia.append(Vector2(1280, 720))
	c.draw_colored_polygon(areia, Color("#c9ab74"))
	for i in 60:
		c.draw_circle(Vector2(fposmod(i * 197.3, 1280.0), 690 + fposmod(i * 41.7, 28.0)), 2.0, Color("#a98a58") if i % 2 else Color("#e6cd98"))
	for i in _peixes.size():
		var p: Dictionary = _peixes[i]
		var t: Vector2 = p.tex.get_size()
		var o := _centro(p)
		var inc := clampf(cos(_t * 0.9 + p.fase) * 0.06, -0.06, 0.06) * signf(p.v)
		c.draw_set_transform(Vector2(o.x, 672), 0.0, Vector2(1, 0.22))
		c.draw_circle(Vector2.ZERO, t.x * 0.36, Color(0.1, 0.08, 0.1, 0.20))
		# a arte olha para a esquerda; nadando para a direita, espelha
		c.draw_set_transform(o, inc, Vector2(-1 if p.v > 0 else 1, 1.0 + sin(_t * 2.2 + p.fase) * 0.018))
		c.draw_texture(p.tex, -t / 2.0, Color(0.88, 0.98, 1.0) if i != _sobre else Color(1.08, 1.08, 1.08))
		c.draw_set_transform(Vector2.ZERO)
		if p.eco > 0.0:
			for k in 3:
				var f := 1.0 - fposmod(p.eco + k * 0.33, 1.0)
				c.draw_circle(o + Vector2((k - 1) * 26, -t.y / 2.0 - f * 54), 6.0 + 4.0 * f, Color(1, 0.62, 0.78, 1.0 - f))
	for b in _bolhas:
		var bp := Vector2(b.x + sin(_t * 1.6 + b.f) * 9.0, b.y)
		c.draw_circle(bp, b.r, Color(1, 1, 1, 0.13))
		c.draw_arc(bp, b.r, 0, TAU, 14, Color(1, 1, 1, 0.45), 1.5)
		c.draw_circle(bp - Vector2(b.r, b.r) * 0.35, b.r * 0.22, Color(1, 1, 1, 0.8))
	c.draw_rect(Rect2(0, 0, 1280, 104), Color(0.02, 0.10, 0.18, 0.42))


func _alga(c: Control, g: Dictionary) -> void:
	var esq := PackedVector2Array()
	var dir_ := PackedVector2Array()
	for k in 9:
		var f := k / 8.0
		var x: float = g.x + sin(_t * 1.1 + g.f + f * 2.6) * 22.0 * f
		var l: float = g.l * (1.0 - f * 0.92)
		esq.append(Vector2(x - l, 700 - g.h * f))
		dir_.append(Vector2(x + l, 700 - g.h * f))
	dir_.reverse()
	esq.append_array(dir_)
	c.draw_colored_polygon(esq, g.cor)
