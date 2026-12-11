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
	var esc: Array = d.get("escala", [PX, PX])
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
	}
	if tab.has(el):
		return tab[el]
	var c := Tema.cor_elemento(el)
	return [c.lightened(0.5), c, c.darkened(0.4)]


## Rastro que viaja do atacante até o alvo. Retorna a duração do voo.
static func projetil(pai: Node, de: Vector2, ate: Vector2, el: String) -> float:
	var dur := 0.2
	var cs := cores(el)
	var dir := (ate - de).normalized()
	var d := {"unico": false, "qtd": 36, "vida": 0.3, "vel": [10, 40], "abertura": 180.0, "raio": 8.0,
		"cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]}
	match el:
		"fogo": d.merge({"tex": "brasa", "vel": [20, 60], "grav": Vector2(0, -80)}, true)
		"agua": d.merge({"tex": "gota", "qtd": 60, "dir": -dir, "abertura": 12.0, "vel": [40, 90], "raio": 4.0, "alinhar": true}, true)
		"floresta": d.merge({"tex": "folha", "giro": [-400, 400], "qtd": 24}, true)
		"neve": d.merge({"tex": "cristal", "qtd": 30}, true)
		"pantano": d.merge({"tex": "lama", "grav": Vector2(0, 200), "qtd": 24}, true)
		"vento": d.merge({"tex": "linha", "dir": -dir, "abertura": 6.0, "vel": [60, 140], "alinhar": true, "escala": [2.0, 3.0]}, true)
		"pedra": d.merge({"tex": "estilhaco", "giro": [-300, 300], "grav": Vector2(0, 150), "qtd": 20}, true)
		_: d.merge({"tex": "faisca"}, true)
	var p := particulas(pai, de, d)
	var tw := p.create_tween()
	tw.tween_property(p, "position", ate, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(parar.bind(p))
	if el == "agua":  # jato: linha contínua de água
		var _f3 := func(c: Control, pr: float):
			var fim := de.lerp(ate, minf(1.0, pr * 1.6))
			var ini := de.lerp(ate, maxf(0.0, pr * 1.6 - 0.6))
			var a := 1.0 - maxf(0.0, pr - 0.6) / 0.4
			c.draw_line(ini, fim, Color(cs[2], 0.8 * a), 14)
			c.draw_line(ini, fim, Color(cs[1], a), 8)
			c.draw_line(ini, fim, Color(cs[0], a), 3)
		desenho(pai, _f3, dur * 1.6)
	return dur


## Explosão do golpe no alvo, com a cara de cada elemento. `forca` > 1 para super efetivo.
static func impacto(pai: Node, centro: Vector2, el: String, forca := 1.0, de := Vector2.ZERO) -> void:
	var cs := cores(el)
	var q := forca
	var nq := forca * 0.6  # quantidade: poucas e bem espalhadas leem melhor que um bolo
	var vindo := (centro - de).normalized() if de != Vector2.ZERO else Vector2.RIGHT
	match el:
		"fogo":
			clarao(pai, centro, cs[1], 70 * q)
			particulas(pai, centro, {"tex": "brasa", "qtd": 46 * nq, "vida": 0.7, "vel": [200, 420], "grav": Vector2(0, -120),
				"amort": [60, 120], "raio": 26.0, "cores": [cs[0], cs[1], cs[2], Color(0.2, 0.05, 0.05, 0)], "encolher": true})
			particulas(pai, centro, {"tex": "fumaca", "qtd": 8, "vida": 0.9, "vel": [40, 90], "grav": Vector2(0, -120),
				"escala": [3.0, 5.0], "raio": 30.0, "cores": [Color(1.0, 0.85, 0.6, 0.0), Color(0.75, 0.6, 0.5, 0.35), Color(0.5, 0.45, 0.45, 0)]})
			anel(pai, centro, cs[0], 95 * q, 0.35, 0.8)
		"agua":
			particulas(pai, centro, {"tex": "gota", "qtd": 40 * nq, "vida": 0.75, "dir": Vector2.UP, "abertura": 75.0,
				"vel": [180, 380], "grav": Vector2(0, 900), "alinhar": true, "raio": 26.0, "cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"tex": "bolha", "qtd": 10, "vida": 0.8, "vel": [30, 90], "grav": Vector2(0, -60),
				"raio": 30.0, "escala": [2.0, 3.0], "cores": [cs[0], Color(cs[1], 0)]})
			anel(pai, centro + Vector2(0, 50), cs[0], 110 * q, 0.5, 0.35, 5)
			anel(pai, centro + Vector2(0, 50), cs[1], 70 * q, 0.4, 0.35, 4)
		"floresta":
			particulas(pai, centro, {"tex": "folha", "qtd": 30 * nq, "vida": 1.0, "vel": [120, 260], "grav": Vector2(0, 140),
				"amort": [140, 220], "giro": [-500, 500], "tangencial": [60, 140], "raio": 28.0, "cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"tex": "espinho", "qtd": 18 * nq, "vida": 0.35, "vel": [380, 560], "alinhar": true,
				"cores": [Color("#e8f0c0"), Color("#6a8a2a"), Color(cs[2], 0)]})
			anel(pai, centro, cs[1], 80 * q, 0.3, 0.9, 4)
		"neve":
			particulas(pai, centro, {"tex": "cristal", "qtd": 30 * nq, "vida": 0.7, "vel": [160, 320], "amort": [200, 300],
				"giro": [-200, 200], "raio": 24.0, "cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"tex": "fumaca", "qtd": 16, "vida": 1.1, "vel": [30, 80], "amort": [20, 40],
				"escala": [5.0, 9.0], "raio": 30.0, "cores": [Color(0.9, 0.97, 1, 0.55), Color(0.8, 0.9, 1, 0)]})
			particulas(pai, centro + Vector2(0, -60), {"tex": "floco", "qtd": 14, "vida": 1.0, "vel": [10, 40],
				"grav": Vector2(0, 90), "caixa": Vector2(80, 10), "escala": [2.0, 3.0], "cores": [cs[0], Color(cs[1], 0)]})
			clarao(pai, centro, cs[1], 60 * q)
		"pantano":
			particulas(pai, centro, {"tex": "lama", "qtd": 26 * nq, "vida": 0.7, "dir": Vector2.UP, "abertura": 85.0,
				"vel": [150, 300], "grav": Vector2(0, 800), "giro": [-200, 200], "raio": 26.0,
				"cores": [cs[1], cs[2], Color(cs[2], 0)]})
			particulas(pai, centro + Vector2(0, 30), {"tex": "bolha", "qtd": 16 * nq, "vida": 1.1, "vel": [10, 40],
				"grav": Vector2(0, -120), "caixa": Vector2(60, 20), "escala": [2.0, 4.0], "cores": [cs[0], cs[1], Color(cs[1], 0)]})
			anel(pai, centro + Vector2(0, 50), cs[2], 90 * q, 0.45, 0.35, 6)
		"vento":
			particulas(pai, centro, {"tex": "faisca", "qtd": 40 * nq, "vida": 0.8, "vel": [40, 80], "orbita": [1.4, 2.2],
				"radial": [-60, -20], "raio": 70.0, "cores": [cs[0], cs[1], Color(cs[2], 0)]})
			particulas(pai, centro, {"tex": "folha", "qtd": 10, "vida": 0.8, "vel": [40, 80], "orbita": [1.0, 1.6],
				"giro": [-400, 400], "raio": 50.0, "escala": [2.0, 3.0], "cores": [Color("#b8e08a"), Color("#6a9a4a", 0)]})
			var _f4 := func(c: Control, p: float):  # redemoinho
				for k in 3:
					var pts := PackedVector2Array()
					for i in 30:
						var u := i / 29.0
						var a := u * TAU * 1.6 + p * 10.0 + k * TAU / 3.0
						var r := (20 + u * 70) * (0.6 + p * 0.5)
						pts.append(centro + Vector2(cos(a) * r, sin(a) * r * 0.55 - u * 60 + 30))
					c.draw_polyline(pts, Color(cs[0], 0.7 * (1.0 - p)), 3)
			desenho(pai, _f4, 0.6)
			linhas_velocidade(pai, centro, vindo, cs[0])
		"pedra":
			particulas(pai, centro, {"tex": "estilhaco", "qtd": 30 * nq, "vida": 0.8, "dir": Vector2.UP, "abertura": 100.0,
				"vel": [200, 420], "grav": Vector2(0, 1000), "giro": [-500, 500], "raio": 26.0, "escala": [PX, PX * 1.5],
				"cores": [cs[0], cs[1], cs[2], Color(cs[2], 0)]})
			particulas(pai, centro + Vector2(0, 50), {"tex": "fumaca", "qtd": 14, "vida": 0.9, "dir": Vector2.UP, "abertura": 80.0,
				"vel": [40, 120], "amort": [60, 90], "escala": [4.0, 8.0], "caixa": Vector2(50, 6),
				"cores": [Color(cs[0], 0.7), Color(cs[1], 0)]})
			anel(pai, centro + Vector2(0, 50), cs[1], 100 * q, 0.35, 0.35, 7)
		_:
			clarao(pai, centro, cs[1], 60 * q)
			particulas(pai, centro, {"tex": "faisca", "qtd": 24 * nq, "vida": 0.5, "vel": [120, 260], "cores": [cs[0], Color(cs[1], 0)]})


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
			var tex: String = {"buff_atk": "faisca", "buff_def": "cristal", "cura": "estrela"}[efeito]
			particulas(pai, base, {"tex": tex, "qtd": 40, "vida": 1.0, "explosao": 0.2, "dir": Vector2.UP, "abertura": 10.0,
				"vel": [120, 220], "caixa": Vector2(80, 8), "cores": [cs[0], cs[1], Color(cs[1], 0)]})
			anel(pai, base, cs[1], 120, 0.6, 0.35, 5)
			var _f6 := func(c: Control, p: float):  # aura subindo
				for i in 4:
					var col: Color = cs[1]
					col.a = 0.18 * sin(p * PI) * (1.0 - i * 0.2)
					var w := 150.0 - i * 20
					c.draw_rect(Rect2(base.x - w / 2, base.y - 40 - p * 160 - i * 30, w, 40), col)
			desenho(pai, _f6, 0.8)
		"debuff_atk":
			particulas(pai, centro + Vector2(0, -110), {"tex": "fumaca", "qtd": 30, "vida": 0.9, "explosao": 0.3, "dir": Vector2.DOWN,
				"abertura": 15.0, "vel": [80, 160], "grav": Vector2(0, 200), "caixa": Vector2(80, 10), "escala": [3.0, 5.0],
				"cores": [Color("#d8a8ff"), Color("#7a3ac8"), Color(0.2, 0.05, 0.3, 0)]})
			anel(pai, base, Color("#7a3ac8"), 110, 0.6, 0.35, 5)
		"fusao":
			particulas(pai, centro, {"tex": "faisca", "qtd": 30, "vida": 0.9, "vel": [20, 50], "orbita": [0.8, 1.2],
				"radial": [-30, -10], "raio": 90.0, "cores": [cor_a.lightened(0.4), cor_a, Color(cor_a, 0)]})
			particulas(pai, centro, {"tex": "faisca", "qtd": 30, "vida": 0.9, "vel": [20, 50], "orbita": [-1.2, -0.8],
				"radial": [-30, -10], "raio": 90.0, "cores": [cor_b.lightened(0.4), cor_b, Color(cor_b, 0)]})
			var mistura := cor_a.lerp(cor_b, 0.5)
			var _f7 := func():
				if is_instance_valid(pai):
					clarao(pai, centro, mistura, 90, 0.35)
					anel(pai, centro, mistura.lightened(0.3), 140, 0.45)
			pai.get_tree().create_timer(0.55).timeout.connect(_f7)
		"reforco":
			particulas(pai, centro, {"tex": "estrela", "qtd": 24, "vida": 0.7, "vel": [140, 260], "amort": [150, 250],
				"cores": [Color.WHITE, Tema.OURO, Color(Tema.OURO, 0)]})
			anel(pai, centro, Tema.OURO, 120, 0.4)
		"prisao":
			circulo_runico(pai, base, 120, Color("#b07aff"), 1.1, false)
			particulas(pai, base, {"tex": "faisca", "qtd": 30, "vida": 0.8, "dir": Vector2.UP, "abertura": 8.0,
				"vel": [80, 160], "caixa": Vector2(110, 8), "cores": [Color("#f0e0ff"), Color("#9a5aff"), Color(0.4, 0.2, 0.8, 0)]})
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
		_shader_dissolver = Shader.new()
		_shader_dissolver.code = """
shader_type canvas_item;
// Dissolução em blocos de pixel (desmaio). progresso 0 = inteiro, 1 = sumiu.
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_borda : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float tam_pixel = 6.0;
float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 bloco = floor(FRAGCOORD.xy / tam_pixel);
	float n = ruido(bloco) * 0.6 + (1.0 - SCREEN_UV.y) * 0.25;
	float limite = progresso * 1.1;
	if (n < limite - 0.08) {
		COLOR.a = 0.0;
	} else if (n < limite) {
		COLOR.rgb = mix(COLOR.rgb, cor_borda.rgb, 0.85);
	}
}
"""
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
