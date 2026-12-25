class_name EfeitosBatalha
extends RefCounted
## Efeitos visuais da batalha, feitos só com código: partículas (CPUParticles2D, funciona no
## GL Compatibility) com texturas de pixel geradas aqui, desenhos animados (anéis, círculo
## rúnico, selo, linhas de velocidade) e o shader de dissolução do desmaio.
## Nada aqui mexe nas regras: a tela de batalha só chama estas funções para enfeitar.

## Escala dos pixels das partículas (o mundo usa tile 16 desenhado em escala 3).
const PX := 4.0
## Partículas sem contorno escuro (fumaça, riscos e pontinhos de ambiente).
const SEM_CONTORNO := ["fumaca", "linha", "ponto"]

## Desenhos das partículas: "1" branco, "2" cinza claro, "3" branco translúcido.
const PADROES := {
	"ponto": ["11", "11"],
	"faisca": [".1.", "111", ".1."],
	"brasa": [".22.", "2112", "2112", ".22."],
	"gota": [".1.", "111", "111", ".2."],
	"folha": ["..11", ".112", "1121", "121.", "2..."],
	"espinho": ["1", "1", "1", "2", "2"],
	"cristal": [".1.", "111", "121", "111", ".1."],
	"floco": ["1.1.1", ".111.", "11211", ".111.", "1.1.1"],
	"bolha": [".111.", "1..21", "1...1", "1...1", ".111."],
	"lama": [".22.", "2112", "1111", ".11."],
	"estilhaco": [".11", "121", "11."],
	"estrela": ["..1..", ".111.", "11111", ".1.1.", "1...1"],
	"fumaca": [".333.", "33333", "33333", "33333", ".333."],
	"linha": ["11111111"],
}

static var _texturas := {}
static var _shader_dissolver: Shader
## Texturas MACIAS (arte pintada, filtro linear) geradas por ferramentas/gerar_efeitos.py.
static var _macias := {}
static var _mat_add: CanvasItemMaterial


static func macia(nome: String) -> Texture2D:
	if not _macias.has(nome):
		var cam := "res://arte/efeitos/%s.png" % nome
		_macias[nome] = load(cam) if ResourceLoader.exists(cam) else null
	var t: Texture2D = _macias[nome]
	return t if t else textura(nome)


## Material de mistura aditiva (núcleos brilhantes, raios, anéis de choque).
static func aditivo() -> CanvasItemMaterial:
	if _mat_add == null:
		_mat_add = CanvasItemMaterial.new()
		_mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _mat_add


## Sprite macio que cresce de `t0` a `t1` pixels e some com suavidade (easing, nada linear).
static func luz(pai: Node, nome: String, pos: Vector2, cor: Color, t0: float, t1: float, dur: float,
		add := true, giro := 0.0, achatado := 1.0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = macia(nome)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if add:
		sp.material = aditivo()
	sp.position = pos
	sp.modulate = cor
	var base := float(sp.texture.get_width())
	sp.scale = Vector2(t0 / base, t0 / base * achatado)
	if giro != 0.0:
		sp.rotation = randf() * TAU
	pai.add_child(sp)
	var tw := sp.create_tween().set_parallel()
	tw.tween_property(sp, "scale", Vector2(t1 / base, t1 / base * achatado), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 0.0, dur * 0.65).set_delay(dur * 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if giro != 0.0:
		tw.tween_property(sp, "rotation", sp.rotation + giro, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(sp.queue_free)
	return sp


static func textura(nome: String) -> Texture2D:
	if _texturas.has(nome):
		return _texturas[nome]
	var linhas: Array = PADROES.get(nome, PADROES.ponto)
	var borda := 0 if nome in SEM_CONTORNO else 1
	var w := String(linhas[0]).length()
	var h := linhas.size()
	var img := Image.create(w + borda * 2, h + borda * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var l := String(linhas[y])
		for x in l.length():
			match l[x]:
				"1": img.set_pixel(x + borda, y + borda, Color.WHITE)
				"2": img.set_pixel(x + borda, y + borda, Color(0.75, 0.75, 0.78))
				"3": img.set_pixel(x + borda, y + borda, Color(1, 1, 1, 0.6))
	if borda:  # contorno escuro de 1 pixel, como nos sprites do jogo (lê bem em qualquer fundo)
		var base := img.duplicate() as Image
		for y in img.get_height():
			for x in img.get_width():
				if base.get_pixel(x, y).a > 0.0:
					continue
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and base.get_pixel(q.x, q.y).a > 0.5:
						img.set_pixel(x, y, Color(0.12, 0.08, 0.16, 0.6))
						break
	var t := ImageTexture.create_from_image(img)
	_texturas[nome] = t
	return t


static func rampa(cores: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	for i in cores.size():
		offs.append(float(i) / maxf(1.0, cores.size() - 1))
	g.offsets = offs
	g.colors = PackedColorArray(cores)
	return g


## Cria um emissor de partículas. Chaves de `d` (todas opcionais):
## tex, qtd, vida, explosao, dir, abertura, vel [min,max], grav, escala [min,max], cores,
## raio (emissão em círculo), caixa (Vector2 meia-largura/altura), giro [min,max], orbita [min,max],
## radial [min,max], tangencial [min,max], amort [min,max], alinhar, unico (padrão true), local.
static func particulas(pai: Node, pos: Vector2, d: Dictionary) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	if d.has("m"):  # textura macia, no acabamento pintado das criaturas
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		p.texture = macia(d.m)
		if d.get("add", false):
			p.material = aditivo()
	else:
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.texture = textura(d.get("tex", "ponto"))
	p.amount = maxi(1, int(d.get("qtd", 20)))
	p.lifetime = d.get("vida", 0.6)
	p.one_shot = d.get("unico", true)
	p.explosiveness = d.get("explosao", 0.9 if p.one_shot else 0.0)
	p.randomness = 0.4
	p.local_coords = d.get("local", false)
	p.position = pos
	p.direction = d.get("dir", Vector2.UP)
	p.spread = d.get("abertura", 180.0)
	var vel: Array = d.get("vel", [80, 200])
	p.initial_velocity_min = vel[0]
	p.initial_velocity_max = vel[1]
	p.gravity = d.get("grav", Vector2.ZERO)
	var esc: Array = d.get("escala", [0.4, 0.7] if d.has("m") else [PX, PX])
	p.scale_amount_min = esc[0]
	p.scale_amount_max = esc[1]
	if d.has("raio"):
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = d.raio
	elif d.has("caixa"):
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = d.caixa
	for par in [["giro", "angular_velocity"], ["orbita", "orbit_velocity"], ["radial", "radial_accel"],
			["tangencial", "tangential_accel"], ["amort", "damping"]]:
		if d.has(par[0]):
			p.set(par[1] + "_min", d[par[0]][0])
			p.set(par[1] + "_max", d[par[0]][1])
	if d.has("giro"):
		p.angle_min = 0
		p.angle_max = 360
	p.particle_flag_align_y = d.get("alinhar", false)
	if d.has("cores"):
		p.color_ramp = rampa(d.cores)
	if d.has("encolher"):
		var cv := Curve.new()
		cv.add_point(Vector2(0, 1))
		cv.add_point(Vector2(1, 0.2))
		p.scale_amount_curve = cv
	pai.add_child(p)
	p.emitting = true
	if p.one_shot:
		pai.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)
	return p


## Para um emissor contínuo e o apaga quando a última partícula sumir.
static func parar(p: CPUParticles2D) -> void:
	if not is_instance_valid(p):
		return
	p.emitting = false
	p.get_tree().create_timer(p.lifetime + 0.3).timeout.connect(p.queue_free)


# ============================================================ desenhos animados

## Control que se redesenha a cada quadro com fn(no, progresso 0..1) e some no fim.
class Desenho extends Control:
	var dur := 0.5
	var t := 0.0
	var fn: Callable
	var infinito := false

	func _init(f: Callable, d: float) -> void:
		fn = f
		dur = d
		infinito = d <= 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		t += dt
		if not infinito and t >= dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		fn.call(self, t if infinito else clampf(t / dur, 0.0, 1.0))


static func desenho(pai: Node, fn: Callable, dur: float) -> Control:
	if pai == null:  # a luta fechou antes do efeito marcado para depois
		return null
	var c := Desenho.new(fn, dur)
	pai.add_child(c)
	return c


## Anel que cresce e some (choques, ondas).
static func anel(pai: Node, centro: Vector2, cor: Color, raio_final := 90.0, dur := 0.4, achatado := 1.0, largura := 6.0) -> void:
	var _f0 := func(c: Control, p: float):
		var r := lerpf(raio_final * 0.15, raio_final, 1.0 - pow(1.0 - p, 2.0))
		var col := cor
		col.a = cor.a * (1.0 - p)
		_elipse_linha(c, centro, Vector2(r, r * achatado), col, largura * (1.0 - p * 0.6))
	desenho(pai, _f0, dur)


## Clarão redondo no ponto de impacto.
static func clarao(pai: Node, centro: Vector2, cor: Color, raio := 60.0, dur := 0.22) -> void:
	var _f1 := func(c: Control, p: float):
		var a := (1.0 - p)
		for i in 3:
			var col := cor.lightened(0.3 * i)
			col.a = a * (0.25 + 0.25 * i)
			c.draw_circle(centro, raio * (1.0 - i * 0.3) * (0.6 + p * 0.6), col)
	desenho(pai, _f1, dur)


static func _elipse_linha(c: Control, centro: Vector2, r: Vector2, cor: Color, largura: float, segs := 48) -> void:
	var pts := PackedVector2Array()
	for i in segs + 1:
		var a := TAU * i / segs
		pts.append(centro + Vector2(cos(a) * r.x, sin(a) * r.y))
	c.draw_polyline(pts, cor, largura)


## Círculo rúnico achatado no chão (entrada de criatura e carta de prisão).
static func circulo_runico(pai: Node, centro: Vector2, raio: float, cor: Color, dur := 0.9, coluna := true) -> void:
	var _f2 := func(c: Control, p: float):
		var a := minf(1.0, p / 0.2) * minf(1.0, (1.0 - p) / 0.35)
		var giro := p * 2.4
		var achat := 0.36
		var col := cor
		col.a = a
		var col2 := cor.lightened(0.45)
		col2.a = a * 0.9
		if coluna:
			for i in 6:  # coluna de luz subindo
				var cl := cor.lightened(0.5)
				cl.a = a * 0.12 * (1.0 - i / 6.0)
				var w := raio * 1.6 * (1.0 - i * 0.08)
				c.draw_rect(Rect2(centro.x - w / 2, centro.y - raio * 2.2 * (i + 1) / 6.0, w, raio * 2.2 / 6.0 + 1), cl)
		_elipse_linha(c, centro, Vector2(raio, raio * achat), col, 4)
		_elipse_linha(c, centro, Vector2(raio * 0.78, raio * 0.78 * achat), col2, 2)
		_elipse_linha(c, centro, Vector2(raio * 0.42, raio * 0.42 * achat), col, 2)
		for k in 8:  # runas girando entre os dois anéis
			var ang := giro + TAU * k / 8.0
			var pc := centro + Vector2(cos(ang), sin(ang) * achat) * raio * 0.89
			var tg := Vector2(-sin(ang), cos(ang) * achat).normalized() * 7.0
			var nr := Vector2(0, -6)
			match k % 4:
				0:
					c.draw_line(pc - tg, pc + tg, col2, 2)
					c.draw_line(pc, pc + nr, col2, 2)
				1:
					c.draw_line(pc - tg + nr, pc + tg, col2, 2)
					c.draw_line(pc + tg + nr, pc - tg, col2, 2)
				2:
					c.draw_rect(Rect2(pc - Vector2(3, 5), Vector2(6, 6)), col2, false, 2)
				3:
					c.draw_line(pc + nr, pc - tg, col2, 2)
					c.draw_line(pc + nr, pc + tg, col2, 2)
		for k in 6:  # estrela interna
			var a1 := -giro * 1.5 + TAU * k / 6.0
			var a2 := a1 + TAU * 2.0 / 6.0
			c.draw_line(centro + Vector2(cos(a1), sin(a1) * achat) * raio * 0.78,
				centro + Vector2(cos(a2), sin(a2) * achat) * raio * 0.78, col, 2)
	desenho(pai, _f2, dur)


## Círculo rúnico fixo no chão, girando devagar sob a criatura (cor na meta "cor", muda na troca).
static func circulo_chao(pai: Node, centro: Vector2, raio: float, cor: Color) -> Control:
	var no: Control
	var _f := func(c: Control, t: float):
		var cr: Color = c.get_meta("cor")
		var achat := 0.3
		var giro := t * 0.25
		var a := 0.32 + 0.08 * sin(t * 1.6)
		_elipse_linha(c, centro, Vector2(raio, raio * achat), Color(cr, a), 3)
		_elipse_linha(c, centro, Vector2(raio * 0.8, raio * 0.8 * achat), Color(cr.lightened(0.4), a * 0.8), 2)
		for k in 12:
			var ang := giro + TAU * k / 12.0
			var pc := centro + Vector2(cos(ang), sin(ang) * achat) * raio * 0.9
			var tg := Vector2(-sin(ang), cos(ang) * achat).normalized() * 5.0
			c.draw_line(pc - tg, pc + tg + Vector2(0, -4 if k % 2 else 3), Color(cr.lightened(0.5), a), 2)
		for k in 6:
			var a1 := -giro * 1.4 + TAU * k / 6.0
			var a2 := a1 + TAU * 2.0 / 6.0
			c.draw_line(centro + Vector2(cos(a1), sin(a1) * achat) * raio * 0.8,
				centro + Vector2(cos(a2), sin(a2) * achat) * raio * 0.8, Color(cr, a * 0.7), 1.5)
	no = desenho(pai, _f, 0)
	no.set_meta("cor", cor)
	return no


## Desenho de um selo de captura (usado pelo nó do selo, que gira e balança).
static func desenhar_selo(c: Control, centro: Vector2, raio: float, cor: Color, t: float) -> void:
	c.draw_circle(centro, raio + 4, Color(0, 0, 0, 0.35))
	c.draw_circle(centro, raio, cor.darkened(0.45))
	c.draw_circle(centro, raio * 0.86, cor)
	c.draw_circle(centro, raio * 0.6, cor.darkened(0.25))
	_elipse_linha(c, centro, Vector2(raio, raio), Color.WHITE, 2)
	for k in 12:  # marcas rúnicas girando na borda
		var a := t * 2.0 + TAU * k / 12.0
		var d := Vector2(cos(a), sin(a))
		c.draw_line(centro + d * raio * 0.66, centro + d * raio * (0.8 if k % 2 == 0 else 0.74), cor.lightened(0.6), 3)
	var pts := PackedVector2Array()  # estrela de 4 pontas no meio
	for k in 8:
		var a := -t * 1.2 + TAU * k / 8.0
		pts.append(centro + Vector2(cos(a), sin(a)) * raio * (0.5 if k % 2 == 0 else 0.2))
	c.draw_colored_polygon(pts, cor.lightened(0.5))
	var brilho := 0.5 + 0.5 * sin(t * 6.0)
	c.draw_circle(centro, raio * 0.14, Color(1, 1, 1, 0.6 + 0.4 * brilho))


## Brilho em volta de uma carta voando (atrás dela).
static func brilho_carta(c: Control, tam: Vector2, cor: Color, t: float) -> void:
	var centro := tam / 2
	for i in 5:
		var col := cor
		col.a = 0.10 + 0.04 * sin(t * 8.0 + i)
		var ext := 10.0 + i * 9.0
		c.draw_rect(Rect2(centro - tam / 2 - Vector2(ext, ext), tam + Vector2(ext, ext) * 2), col)
	for k in 8:  # raios
		var a := t * 1.5 + TAU * k / 8.0
		var col := cor.lightened(0.4)
		col.a = 0.35
		c.draw_line(centro + Vector2(cos(a), sin(a)) * 50, centro + Vector2(cos(a), sin(a)) * 120, col, 3)


# ============================================================ golpes por elemento

## Cores de cada elemento: [claro, principal, escuro].
static func cores(el: String) -> Array:
	var tab := {
		"fogo": [Color("#fff3a0"), Color("#ff8c2a"), Color("#c4321e")],
		"agua": [Color("#e8fbff"), Color("#4fb6f0"), Color("#1f5fa8")],
		"floresta": [Color("#d8ff9a"), Color("#5cc24a"), Color("#2b6a2f")],
		"neve": [Color("#ffffff"), Color("#bfe8ff"), Color("#7fa6d8")],
		"pantano": [Color("#d8f0a0"), Color("#7a9a3f"), Color("#4a3a22")],
		"vento": [Color("#ffffff"), Color("#c8f0e6"), Color("#7fbfb0")],
		"pedra": [Color("#efe0c4"), Color("#a08a6a"), Color("#5a4a3a")],
		"eletrico": [Color("#fffbd0"), Color("#ffe03a"), Color("#3a8fe0")],
		"dragao": [Color("#ffe6c0"), Color("#e0457b"), Color("#5a1846")],
		"fantasma": [Color("#e6fff4"), Color("#a07bf0"), Color("#3d2a6e")],
	}
	if tab.has(el):
		return tab[el]
	var c := Tema.cor_elemento(el)
	return [c.lightened(0.5), c, c.darkened(0.4)]


## Textura macia que representa cada elemento (rastro e partículas da frente).
const FORMA := {"fogo": "chama", "agua": "gota", "floresta": "folha", "neve": "cristal", "pantano": "lodo",
	"vento": "corte", "pedra": "lasca", "fantasma": "chama", "dragao": "chama"}


## Golpe viajando do atacante ao alvo: cabeça de luz com easing, rastro do elemento e um
## risco de luz ligando os dois. Retorna a duração do voo.
static func projetil(pai: Node, de: Vector2, ate: Vector2, el: String, forca := 1.0) -> float:
	Som.efeito("arremesso", -4.0, 1.25)
	var dur := 0.24
	var cs := cores(el)
	var dir := (ate - de).normalized()
	var cabeca := Node2D.new()
	cabeca.position = de
	pai.add_child(cabeca)
	for camada in [[cs[2], 150.0 * forca], [cs[1], 100.0 * forca], [cs[0], 48.0 * forca]]:
		var sp := Sprite2D.new()
		sp.texture = macia("nucleo")
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sp.material = aditivo()
		sp.modulate = camada[0]
		sp.scale = Vector2.ONE * camada[1] / 128.0 * Vector2(1.5, 1.0)
		sp.rotation = dir.angle()
		cabeca.add_child(sp)
	var forma: String = FORMA.get(el, "faisca")
	var d := {"m": forma, "unico": false, "qtd": 40, "vida": 0.45, "vel": [20, 90], "dir": -dir, "abertura": 40.0,
		"raio": 18.0 * forca, "escala": [0.3 * forca, 0.6 * forca], "encolher": true, "add": el == "vento",
		"cores": [cs[0], cs[1], Color(cs[2], 0)]}
	match el:
		"fogo": d.merge({"grav": Vector2(0, -260)}, true)
		"agua": d.merge({"alinhar": true, "vel": [80, 160], "grav": Vector2(0, 500)}, true)
		"floresta": d.merge({"giro": [-400, 400]}, true)
		"neve": d.merge({"giro": [-200, 200]}, true)
		"pantano": d.merge({"grav": Vector2(0, 600)}, true)
		"vento": d.merge({"alinhar": true, "vel": [60, 140], "escala": [0.25, 0.45]}, true)
		"pedra": d.merge({"giro": [-400, 400], "grav": Vector2(0, 600)}, true)
	var p := particulas(pai, de, d)
	var tw := cabeca.create_tween().set_parallel()
	tw.tween_property(cabeca, "position", ate, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position", ate, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		parar(p)
		cabeca.queue_free())
	# risco de luz ligando atacante e alvo
	var r := Sprite2D.new()
	r.texture = macia("risco")
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.material = aditivo()
	r.modulate = Color(cs[0], 0.0)
	r.position = (de + ate) / 2
	r.rotation = dir.angle()
	r.scale = Vector2(de.distance_to(ate) / 256.0, 1.6 * forca)
	pai.add_child(r)
	var tr := r.create_tween()
	tr.tween_property(r, "modulate:a", 0.85, dur * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tr.tween_property(r, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	tr.tween_callback(r.queue_free)
	return dur


## Explosão do golpe no alvo em 3 camadas: fundo macio, núcleo brilhante aditivo e partículas
## grandes na frente, com formas próprias de cada elemento. `forca` > 1 para super efetivo
## e golpe especial (o golpe forte ocupa de 1/3 a 1/2 da tela).
static func impacto(pai: Node, centro: Vector2, el: String, forca := 1.0, de := Vector2.ZERO) -> void:
	Som.golpe(el, clampf((forca - 1.0) * 5.0, -5.0, 4.0), clampf(1.12 - forca * 0.12, 0.8, 1.1))
	var cs := cores(el)
	var q := forca
	var nq := clampf(forca, 0.6, 2.0)
	var vindo := (centro - de).normalized() if de != Vector2.ZERO else Vector2.RIGHT
	var chao := centro + Vector2(0, 90)
	# 1) fundo macio (dá volume e cor ao golpe)
	luz(pai, "brilho", centro, Color(cs[2], 0.75), 140 * q, 560 * q, 0.7, false)
	luz(pai, "fumaca", centro, Color(cs[2].darkened(0.2), 0.55), 180 * q, 460 * q, 0.9, false, 0.8)
	# 2) núcleo brilhante (aditivo), raios e anel de choque
	luz(pai, "nucleo", centro, Color(cs[1], 0.7), 70, 300 * q, 0.34)
	luz(pai, "nucleo", centro, Color(cs[0], 0.75), 40, 140 * q, 0.22)
	luz(pai, "raios", centro, Color(cs[1].lightened(0.3), 0.8), 160 * q, 500 * q, 0.42, true, 0.5)
	luz(pai, "anel", centro, Color(cs[0], 0.7), 80, 480 * q, 0.45)
	luz(pai, "anel", chao, Color(cs[1], 0.7), 80, 460 * q, 0.6, true, 0.0, 0.3)
	# 3) partículas da frente, com a forma de cada elemento
	match el:
		"dragao":  # três garras que rasgam e a chama ruby que sobe
			for k in 3:
				luz(pai, "risco", centro + Vector2(-46 + k * 46, 0) * q, Color(cs[0], 0.95), 90 * q, 360 * q, 0.36).rotation = -1.15
			particulas(pai, centro, {"m": "chama", "qtd": 24 * nq, "vida": 0.9, "vel": [180, 420], "grav": Vector2(0, -300),
				"amort": [120, 220], "raio": 60.0, "escala": [0.6 * q, 1.1 * q], "encolher": true,
				"cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]})
			particulas(pai, centro, {"m": "lasca", "qtd": 18 * nq, "vida": 0.8, "vel": [260, 560], "grav": Vector2(0, 700),
				"giro": [-500, 500], "escala": [0.2 * q, 0.42 * q], "cores": [cs[0], cs[1], Color(cs[2], 0)]})
		"fogo":
			particulas(pai, centro, {"m": "chama", "qtd": 26 * nq, "vida": 0.85, "vel": [200, 460], "grav": Vector2(0, -320),
				"amort": [120, 220], "raio": 50.0, "escala": [0.6 * q, 1.2 * q], "encolher": true,
				"cores": [Color("#ffe066"), cs[1], cs[2], Color(0.3, 0.05, 0.02, 0)]})
			particulas(pai, centro, {"m": "faisca", "qtd": 34 * nq, "vida": 0.7, "vel": [320, 700], "amort": [200, 360],
				"grav": Vector2(0, -120), "escala": [0.15, 0.32], "add": true, "cores": [Color.WHITE, cs[0], Color(cs[1], 0)]})
			particulas(pai, centro, {"m": "fumaca", "qtd": 7, "vida": 1.2, "vel": [40, 110], "grav": Vector2(0, -140),
				"escala": [1.0 * q, 1.8 * q], "raio": 40.0, "giro": [-40, 40], "cores": [Color(0.35, 0.25, 0.25, 0.0), Color(0.3, 0.25, 0.25, 0.45), Color(0.2, 0.2, 0.2, 0)]})
		"agua":
			particulas(pai, centro, {"m": "gota", "qtd": 34 * nq, "vida": 0.85, "dir": Vector2.UP, "abertura": 75.0,
				"vel": [300, 620], "grav": Vector2(0, 1300), "alinhar": true, "raio": 40.0, "escala": [0.35 * q, 0.75 * q],
				"cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"m": "bolha", "qtd": 14 * nq, "vida": 1.1, "vel": [40, 140], "grav": Vector2(0, -90),
				"raio": 60.0, "escala": [0.25, 0.55], "cores": [cs[0], cs[1], Color(cs[1], 0)]})
			luz(pai, "anel", chao, Color(cs[0], 0.9), 120, 700 * q, 0.75, true, 0.0, 0.28)
			luz(pai, "espiral", centro, Color(cs[1], 0.8), 120, 380 * q, 0.6, true, 3.0)
		"floresta":
			particulas(pai, centro, {"m": "folha", "qtd": 28 * nq, "vida": 1.2, "vel": [200, 460], "grav": Vector2(0, 160),
				"amort": [200, 300], "giro": [-500, 500], "tangencial": [80, 180], "raio": 40.0, "escala": [0.45 * q, 0.85 * q],
				"cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"m": "petala", "qtd": 22 * nq, "vida": 1.3, "vel": [120, 320], "grav": Vector2(0, 90),
				"amort": [150, 240], "giro": [-600, 600], "raio": 50.0, "escala": [0.4, 0.7], "cores": [Color("#fff0f6"), Color("#ffb3d1"), Color(1, 0.7, 0.8, 0)]})
			luz(pai, "espiral", centro, Color(cs[0], 0.85), 140, 420 * q, 0.7, true, -4.0)
		"neve":
			particulas(pai, centro, {"m": "cristal", "qtd": 26 * nq, "vida": 0.8, "vel": [300, 620], "amort": [300, 500],
				"alinhar": true, "raio": 30.0, "escala": [0.5 * q, 1.0 * q], "cores": [Color.WHITE, cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"m": "floco", "qtd": 16 * nq, "vida": 1.4, "vel": [40, 140], "grav": Vector2(0, 70),
				"giro": [-120, 120], "raio": 120.0, "escala": [0.25, 0.5], "add": true, "cores": [Color.WHITE, cs[1], Color(cs[1], 0)]})
			particulas(pai, centro, {"m": "fumaca", "qtd": 10, "vida": 1.3, "vel": [40, 120], "amort": [30, 60],
				"escala": [1.4 * q, 2.4 * q], "raio": 50.0, "cores": [Color(0.92, 0.98, 1, 0.6), Color(0.8, 0.9, 1, 0)]})
		"pantano":
			particulas(pai, centro, {"m": "lodo", "qtd": 22 * nq, "vida": 0.9, "dir": Vector2.UP, "abertura": 85.0,
				"vel": [260, 540], "grav": Vector2(0, 1200), "giro": [-200, 200], "raio": 40.0, "escala": [0.45 * q, 0.95 * q],
				"cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]})
			particulas(pai, chao, {"m": "bolha", "qtd": 18 * nq, "vida": 1.4, "vel": [20, 80], "grav": Vector2(0, -160),
				"caixa": Vector2(120, 20), "escala": [0.3, 0.7], "cores": [cs[0], cs[1], Color(cs[1], 0)]})
			particulas(pai, centro, {"m": "fumaca", "qtd": 9, "vida": 1.4, "vel": [30, 80], "grav": Vector2(0, -60),
				"escala": [1.3 * q, 2.2 * q], "raio": 50.0, "cores": [Color(cs[1], 0.0), Color(cs[1].darkened(0.3), 0.5), Color(cs[2], 0)]})
		"vento":
			for k in 3:
				var corte := luz(pai, "corte", centro + Vector2(randf_range(-40, 40), randf_range(-40, 40)), Color(cs[0], 0.95),
					200 * q, 420 * q, 0.45, true)
				corte.rotation = vindo.angle() + PI / 2 + randf_range(-0.6, 0.6)
			luz(pai, "espiral", centro, Color(cs[0], 0.9), 160, 520 * q, 0.75, true, 6.0, 0.7)
			particulas(pai, centro, {"m": "faisca", "qtd": 30 * nq, "vida": 0.9, "vel": [60, 140], "orbita": [1.2, 2.0],
				"radial": [-80, -20], "raio": 140.0, "escala": [0.15, 0.3], "add": true, "cores": [Color.WHITE, cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"m": "folha", "qtd": 10, "vida": 1.0, "vel": [60, 120], "orbita": [1.0, 1.6],
				"giro": [-500, 500], "raio": 100.0, "escala": [0.25, 0.4], "cores": [Color("#d8f0b0"), Color("#7aaa5a", 0)]})
			linhas_velocidade(pai, centro, vindo, cs[0])
		"pedra":
			particulas(pai, centro, {"m": "lasca", "qtd": 22 * nq, "vida": 1.0, "dir": Vector2.UP, "abertura": 100.0,
				"vel": [320, 640], "grav": Vector2(0, 1400), "giro": [-500, 500], "raio": 40.0, "escala": [0.4 * q, 1.0 * q],
				"cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]})
			particulas(pai, chao, {"m": "fumaca", "qtd": 12, "vida": 1.2, "dir": Vector2.UP, "abertura": 80.0,
				"vel": [60, 180], "amort": [80, 120], "escala": [1.4 * q, 2.6 * q], "caixa": Vector2(120, 10),
				"cores": [Color(cs[0], 0.75), Color(cs[1], 0.4), Color(cs[1], 0)]})
		_:
			particulas(pai, centro, {"m": "faisca", "qtd": 30 * nq, "vida": 0.7, "vel": [240, 520], "amort": [200, 320],
				"escala": [0.2, 0.45], "add": true, "cores": [Color.WHITE, cs[0], Color(cs[1], 0)]})


## Aura do golpe especial: brilho gigante na cor do elemento crescendo atrás da criatura,
## partículas subindo e raios girando. `dur` é o tempo da carga.
static func aura(pai: Node, base: Vector2, centro: Vector2, el: String, dur := 0.6) -> void:
	var cs := cores(el)
	for k in 2:  # brilho em duas ondas, a segunda maior (a aura "cresce")
		var g := luz(pai, "brilho", centro, Color(cs[1], 0.95), 160, 560 + k * 200, dur + 0.6, true)
		g.modulate.a = 0.0
		g.create_tween().tween_property(g, "modulate:a", 0.95, 0.2).set_delay(k * 0.18)
	luz(pai, "raios", centro, Color(cs[1].lightened(0.35), 0.85), 240, 720, dur + 0.6, true, 1.6)
	luz(pai, "nucleo", centro, Color(cs[0], 0.6), 100, 360, dur + 0.4, true)
	luz(pai, "anel", base, Color(cs[0], 0.9), 360, 80, dur, true, 0.0, 0.3)
	particulas(pai, base, {"m": FORMA.get(el, "faisca"), "qtd": 60, "vida": 0.9, "explosao": 0.1, "dir": Vector2.UP,
		"abertura": 12.0, "vel": [260, 480], "caixa": Vector2(120, 10), "escala": [0.35, 0.7],
		"encolher": true, "cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]})
	particulas(pai, centro, {"m": "faisca", "qtd": 30, "vida": dur, "explosao": 0.0, "vel": [10, 30], "radial": [-260, -160],
		"raio": 240.0, "escala": [0.12, 0.25], "add": true, "cores": [Color(cs[0], 0), Color.WHITE, cs[0]]})


## Riscos horizontais rápidos (vento e golpes super efetivos).
static func linhas_velocidade(pai: Node, centro: Vector2, dir: Vector2, cor: Color, dur := 0.35) -> void:
	var semente := randi()
	var _f5 := func(c: Control, p: float):
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		var d := dir if dir != Vector2.ZERO else Vector2.RIGHT
		for i in 14:
			var off := Vector2(-d.y, d.x) * rng.randf_range(-90, 90)
			var comp := rng.randf_range(40, 110)
			var ini := centro + off - d * (220 - p * 260 + rng.randf_range(0, 80))
			var col := cor
			col.a = 0.8 * (1.0 - p)
			c.draw_line(ini, ini + d * comp, col, 2 if i % 2 else 3)
	desenho(pai, _f5, dur)


# ============================================================ cartas

## Efeito de carta sobre a criatura (centro = meio da arte, base = pés).
static func efeito_carta(pai: Node, efeito: String, centro: Vector2, base: Vector2, cor_a: Color, cor_b: Color) -> void:
	match efeito:
		"buff_atk", "buff_def", "cura":
			var cs: Array = {"buff_atk": [Color("#fff0a0"), Color("#ff7a3a")], "buff_def": [Color("#e0f4ff"), Color("#4f9cff")],
				"cura": [Color("#e6ffd8"), Color("#4fdc6a")]}[efeito]
			var tex: String = {"buff_atk": "chama", "buff_def": "cristal", "cura": "petala"}[efeito]
			particulas(pai, base, {"m": tex, "qtd": 34, "vida": 1.0, "explosao": 0.2, "dir": Vector2.UP, "abertura": 10.0,
				"vel": [140, 260], "caixa": Vector2(90, 8), "escala": [0.3, 0.55], "encolher": true, "cores": [cs[0], cs[1], Color(cs[1], 0)]})
			particulas(pai, base, {"m": "faisca", "qtd": 24, "vida": 1.0, "explosao": 0.2, "dir": Vector2.UP, "abertura": 14.0,
				"vel": [160, 300], "caixa": Vector2(100, 8), "escala": [0.12, 0.25], "add": true, "cores": [Color.WHITE, cs[1], Color(cs[1], 0)]})
			luz(pai, "brilho", centro, Color(cs[1], 0.8), 120, 420, 0.8)
			anel(pai, base, cs[1], 120, 0.6, 0.35, 5)
			var _f6 := func(c: Control, p: float):  # aura subindo
				for i in 4:
					var col: Color = cs[1]
					col.a = 0.18 * sin(p * PI) * (1.0 - i * 0.2)
					var w := 150.0 - i * 20
					c.draw_rect(Rect2(base.x - w / 2, base.y - 40 - p * 160 - i * 30, w, 40), col)
			desenho(pai, _f6, 0.8)
		"debuff_atk":
			particulas(pai, centro + Vector2(0, -110), {"m": "fumaca", "qtd": 24, "vida": 1.0, "explosao": 0.3, "dir": Vector2.DOWN,
				"abertura": 15.0, "vel": [80, 160], "grav": Vector2(0, 200), "caixa": Vector2(80, 10), "escala": [0.8, 1.4],
				"cores": [Color("#d8a8ff"), Color("#7a3ac8"), Color(0.2, 0.05, 0.3, 0)]})
			anel(pai, base, Color("#7a3ac8"), 110, 0.6, 0.35, 5)
		"fusao":
			particulas(pai, centro, {"m": "faisca", "qtd": 30, "vida": 0.9, "vel": [20, 50], "orbita": [0.8, 1.2], "add": true,
				"radial": [-30, -10], "raio": 110.0, "escala": [0.18, 0.35], "cores": [cor_a.lightened(0.4), cor_a, Color(cor_a, 0)]})
			particulas(pai, centro, {"m": "faisca", "qtd": 30, "vida": 0.9, "vel": [20, 50], "orbita": [-1.2, -0.8], "add": true,
				"radial": [-30, -10], "raio": 110.0, "escala": [0.18, 0.35], "cores": [cor_b.lightened(0.4), cor_b, Color(cor_b, 0)]})
			luz(pai, "espiral", centro, Color(cor_a.lerp(cor_b, 0.5), 0.8), 120, 380, 0.9, true, 4.0)
			var mistura := cor_a.lerp(cor_b, 0.5)
			var _f7 := func():
				if is_instance_valid(pai):
					clarao(pai, centro, mistura, 90, 0.35)
					anel(pai, centro, mistura.lightened(0.3), 140, 0.45)
			pai.get_tree().create_timer(0.55).timeout.connect(_f7)
		"reforco":
			particulas(pai, centro, {"m": "faisca", "qtd": 24, "vida": 0.7, "vel": [140, 260], "amort": [150, 250], "escala": [0.2, 0.4], "add": true,
				"cores": [Color.WHITE, Tema.OURO, Color(Tema.OURO, 0)]})
			anel(pai, centro, Tema.OURO, 120, 0.4)
		"prisao":
			circulo_runico(pai, base, 120, Color("#b07aff"), 1.1, false)
			particulas(pai, base, {"m": "faisca", "qtd": 30, "vida": 0.8, "dir": Vector2.UP, "abertura": 8.0,
				"vel": [80, 160], "caixa": Vector2(110, 8), "escala": [0.15, 0.3], "add": true, "cores": [Color("#f0e0ff"), Color("#9a5aff"), Color(0.4, 0.2, 0.8, 0)]})
		_:
			clarao(pai, centro, Tema.OURO, 60)


# ============================================================ captura e desmaio

static func estouro_estrelas(pai: Node, centro: Vector2) -> void:
	clarao(pai, centro, Color("#fff6c0"), 110, 0.35)
	anel(pai, centro, Tema.OURO, 170, 0.6, 1.0, 6)
	particulas(pai, centro, {"tex": "estrela", "qtd": 36, "vida": 1.0, "vel": [220, 420], "amort": [250, 380],
		"grav": Vector2(0, 160), "escala": [PX, PX * 1.6], "cores": [Color.WHITE, Tema.OURO, Color("#ff9a3a", 0)]})
	particulas(pai, centro, {"tex": "faisca", "qtd": 30, "vida": 0.6, "vel": [120, 260], "cores": [Color.WHITE, Color(Tema.OURO, 0)]})


## Pixels da criatura subindo enquanto ela se dissolve.
static func poeira_dissolucao(pai: Node, area: Rect2, cor: Color) -> void:
	particulas(pai, area.get_center(), {"tex": "ponto", "qtd": 50, "vida": 1.0, "explosao": 0.1, "dir": Vector2.UP,
		"abertura": 20.0, "vel": [30, 90], "grav": Vector2(0, -40), "caixa": area.size / 2 * Vector2(0.6, 0.5),
		"escala": [2.0, PX], "cores": [cor.lightened(0.5), cor, Color(cor, 0)]})


static func material_dissolver() -> ShaderMaterial:
	if _shader_dissolver == null:
		_shader_dissolver = load("res://shaders/criatura_viva.gdshader")  # J1: dissolver + giro + brilho
	var m := ShaderMaterial.new()
	m.shader = _shader_dissolver
	m.set_shader_parameter("progresso", 0.0)
	return m


# ============================================================ ambiente

## Partículas contínuas do elemento do fundo (atrás das criaturas).
static func ambiente(pai: Node, el: String, completo: bool) -> CPUParticles2D:
	var cs := cores(el)
	var d := {"unico": false, "local": true, "explosao": 0.0}
	match el:
		"fogo": d.merge({"tex": "brasa", "qtd": 40, "vida": 6.0, "dir": Vector2.UP, "abertura": 25.0, "vel": [30, 70],
			"grav": Vector2(8, -6), "caixa": Vector2(640, 10), "pos": Vector2(640, 600), "escala": [1.5, 2.5],
			"cores": [Color(cs[0], 0), cs[1], Color(cs[2], 0)]}, true)
		"agua": d.merge({"tex": "faisca", "qtd": 30, "vida": 3.0, "vel": [2, 10], "caixa": Vector2(640, 120),
			"pos": Vector2(640, 260), "escala": [1.5, 2.5], "cores": [Color(1, 1, 1, 0), Color(cs[0], 0.9), Color(1, 1, 1, 0)]}, true)
		"floresta": d.merge({"tex": "folha", "qtd": 18, "vida": 9.0, "dir": Vector2(1, 0.3), "abertura": 30.0, "vel": [20, 50],
			"grav": Vector2(0, 14), "caixa": Vector2(700, 10), "pos": Vector2(600, -20), "giro": [-90, 90], "escala": [2.0, PX],
			"cores": [cs[1], cs[1], Color(cs[2], 0)]}, true)
		"neve": d.merge({"tex": "floco", "qtd": 60, "vida": 9.0, "dir": Vector2(0.3, 1), "abertura": 20.0, "vel": [30, 60],
			"grav": Vector2(4, 10), "caixa": Vector2(700, 10), "pos": Vector2(600, -20), "escala": [1.0, 2.0],
			"cores": [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)]}, true)
		"pantano": d.merge({"tex": "ponto", "qtd": 26, "vida": 5.0, "vel": [5, 20], "grav": Vector2(0, -3), "caixa": Vector2(640, 150),
			"pos": Vector2(640, 380), "escala": [1.5, 2.0], "cores": [Color(0.8, 1, 0.4, 0), Color("#d8ff70"), Color(0.6, 1, 0.3, 0)]}, true)
		"vento": d.merge({"tex": "linha", "qtd": 16, "vida": 2.2, "dir": Vector2.RIGHT, "abertura": 3.0, "vel": [500, 800],
			"caixa": Vector2(10, 260), "pos": Vector2(-60, 300), "escala": [2.0, PX], "alinhar": true,
			"cores": [Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]}, true)
		"pedra": d.merge({"tex": "ponto", "qtd": 30, "vida": 7.0, "dir": Vector2(1, -0.2), "abertura": 40.0, "vel": [8, 24],
			"caixa": Vector2(640, 200), "pos": Vector2(640, 360), "escala": [1.5, 2.5],
			"cores": [Color(cs[0], 0), Color(cs[0], 0.7), Color(cs[0], 0)]}, true)
		_: return null
	if not completo:
		d.qtd = maxi(4, int(d.qtd / 4))
	var p := particulas(pai, d.pos, d)
	p.preprocess = p.lifetime
	return p
