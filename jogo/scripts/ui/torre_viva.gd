class_name TorreViva
extends Control
## A torre de ginásio em movimento, no mapa e nas telas: o coração flutua, o pano balança, as runas pulsam e cada Ordem
## solta as suas partículas. No chão, um círculo acende uma luz por guardiã. Quando muda de dono, ela se transforma.
## As camadas vêm de ferramentas/gerar_torres.py. Desenha com (0, 0) no meio da base; o altar fica em y = -168.

const TAM := Vector2(144, 216)
const NUCLEO := Vector2(0, -82)   # centro do coração (NY do gerador)
const PANO := Vector2(-20, -161)  # canto de cima do pano (PX, PY)
const PAS := Vector2(51, -188)    # cata-ventos da Ordem do Vento
const LUGARES := 5                # guardiãs que cabem numa torre
const VIRADA := 2.2               # segundos da transformação
const TROCA := 0.9                # quando a forma nova aparece

static var _tx := {}

var ordem := ""
var de := ""          # forma antiga, quando acabou de mudar de dono
var virando := false
var escala := 1.0
var guardas := -1     # -1 = sem o círculo no chão
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	if virando and _t < VIRADA:
		desenhar_virada(self, Vector2.ZERO, escala, de, ordem, _t, _t, guardas)
	else:
		desenhar(self, Vector2.ZERO, escala, ordem, _t, guardas)


static func _tex(nome: String) -> Texture2D:
	if not _tx.has(nome):
		var arq := "res://arte/mapa/%s_hd.png" % nome
		_tx[nome] = load(arq) if ResourceLoader.exists(arq) else null
	return _tx[nome]


static func _elipse(c: CanvasItem, p: Vector2, rx: float, ry: float, cor: Color) -> void:
	var q := PackedVector2Array()
	for i in 28:
		q.append(p + Vector2(cos(i * TAU / 28.0) * rx, sin(i * TAU / 28.0) * ry))
	c.draw_colored_polygon(q, cor)


static func _aro(c: CanvasItem, p: Vector2, rx: float, ry: float, cor: Color, larg := 2.0, a0 := 0.0, a1 := TAU) -> void:
	var q := PackedVector2Array()
	for i in 33:
		var a := lerpf(a0, a1, i / 32.0)
		q.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_polyline(q, cor, larg)


## `estica` deforma a torre (a transformação usa); `branco` acende o corpo inteiro (0 a 1).
static func desenhar(c: CanvasItem, base: Vector2, esc: float, o: String, t: float, luzes := -1, estica := Vector2.ONE, branco := 0.0) -> void:
	var id := "torre_" + (o if o != "" else "livre")
	var cor := Ginasios.cor(o)
	var clara := Ginasios.cor_clara(o)
	var viva := o != ""
	var pulso := 0.5 + 0.5 * sin(t * 2.2)
	var m := Transform2D(0.0, Vector2(esc, esc), 0.0, base)
	c.draw_set_transform_matrix(m)
	_elipse(c, Vector2(5, -8), 76, 25, Color(0, 0, 0, 0.26))
	if luzes >= 0:
		_circulo(c, cor, clara, luzes, t, pulso)
	m = Transform2D(0.0, Vector2(esc, esc) * estica, 0.0, base)
	c.draw_set_transform_matrix(m)
	_particulas(c, o, t, false)
	var tom := Color.WHITE.lerp(Color(4, 4, 4), branco)
	var corpo := _tex(id + "_corpo")
	if corpo:
		c.draw_texture_rect(corpo, Rect2(-TAM.x / 2.0, -TAM.y, TAM.x, TAM.y), false, tom)
	var luz := _tex(id + "_luz")
	if luz and viva:
		c.draw_texture_rect(luz, Rect2(-TAM.x / 2.0, -TAM.y, TAM.x, TAM.y), false, Color(1, 1, 1, 0.10 + 0.55 * pulso * pulso))
	if o == "vento":
		var pas := _tex("torre_vento_pas")
		if pas:
			for s in [-1.0, 1.0]:
				c.draw_set_transform_matrix(m * Transform2D(t * 3.2 * s, Vector2(PAS.x * s, PAS.y)))
				c.draw_texture_rect(pas, Rect2(-13, -13, 26, 26), false, tom)
			c.draw_set_transform_matrix(m)
	# coração
	var alt := roundf(sin(t * 1.8) * 3.0) if viva else 0.0
	if viva:
		c.draw_circle(NUCLEO + Vector2(0, alt), 32 + pulso * 5, Color(clara, 0.12))
		c.draw_circle(NUCLEO + Vector2(0, alt), 22 + pulso * 3, Color(clara, 0.14))
	var nu := _tex(id + "_nucleo")
	if nu:
		c.draw_texture_rect(nu, Rect2(NUCLEO + Vector2(-28, -32 + alt), Vector2(56, 64)), false, tom.lerp(Color(1.35, 1.35, 1.35), 0.5 * pulso if viva and branco == 0.0 else 0.0))
	# pano: fatias de 4 px, cada vez mais soltas para baixo
	var pano := _tex(id + "_pano")
	if pano:
		for i in 13:
			var dx := roundf(sin(t * 2.4 - i * 0.55) * i * 0.24)
			c.draw_texture_rect_region(pano, Rect2(PANO + Vector2(dx, i * 4), Vector2(40, 4)), Rect2(0, i * 4, 40, 4), tom)
	_particulas(c, o, t, true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Círculo rúnico no chão: uma luz acesa para cada guardiã que defende a torre.
static func _circulo(c: CanvasItem, cor: Color, clara: Color, acesas: int, t: float, pulso: float) -> void:
	var p := Vector2(0, -12)
	_aro(c, p, 84, 27, Color(0, 0, 0, 0.35), 4.0)
	_aro(c, p, 84, 27, Color(cor.lightened(0.15), 0.55 + 0.25 * pulso if acesas > 0 else 0.35), 2.0)
	if acesas > 0:
		for k in 3:  # brilhos que correm pelo aro
			var a := t * 0.7 + k * TAU / 3.0
			_aro(c, p, 84, 27, Color(clara, 0.85), 2.0, a, a + 0.35)
	for i in LUGARES:
		var a := deg_to_rad(150.0 - i * 30.0)
		var q := p + Vector2(cos(a) * 84, sin(a) * 27)
		var on := i < acesas
		if on:
			c.draw_circle(q, 9 + pulso * 2, Color(clara, 0.25))
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -7), q + Vector2(6, 0), q + Vector2(0, 7), q + Vector2(-6, 0)]), Color("#22162c"))
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5), q + Vector2(4, 0), q + Vector2(0, 5), q + Vector2(-4, 0)]), clara if on else Color("#54486a"))


static func _px(c: CanvasItem, p: Vector2, tam: float, cor: Color) -> void:
	c.draw_rect(Rect2(p.round() - Vector2(tam, tam) / 2.0, Vector2(tam, tam)), cor)


## O que cada Ordem solta no ar. `frente` separa o que passa por trás da torre.
static func _particulas(c: CanvasItem, o: String, t: float, frente: bool) -> void:
	if Config.qualidade_baixa():
		return
	match o:
		"fogo":
			if frente:
				for k in 10:
					var f := fposmod(t * (0.28 + 0.03 * (k % 4)) + k * 0.173, 1.0)
					var x := sin(k * 2.7) * 56.0 + sin(t * 1.6 + k) * 5.0
					_px(c, Vector2(x, lerpf(-34, -176, f)), 4.0 if f < 0.5 else 3.0, Color("#ffd86a").lerp(Color("#e0421c"), f) * Color(1, 1, 1, 1.0 - f))
		"agua":
			if frente:
				for k in 8:
					var s := -1.0 if k % 2 else 1.0
					var f := fposmod(t * 0.9 + k * 0.27, 1.0)
					_px(c, Vector2(s * (44.0 + k % 3 * 3.0), lerpf(-124, -34, f * f)), 3.0, Color(0.86, 0.96, 1.0, 1.0 - f * 0.5))
				for k in 2:
					var f := fposmod(t * 0.45 + k * 0.5, 1.0)
					_aro(c, Vector2(0, -31), 8 + f * 22, 2 + f * 5, Color(0.9, 1.0, 1.0, 0.7 * (1.0 - f)), 1.5)
		"floresta":
			if frente:
				for k in 6:
					var f := fposmod(t * 0.14 + k * 0.167, 1.0)
					var p := Vector2(sin(k * 3.1) * 58.0 + sin(t * 1.3 + k * 2.0) * 10.0, lerpf(-164, -14, f))
					c.draw_line(p, p + Vector2(4, 0).rotated(sin(t * 2.0 + k) * 1.2), Color("#9ad84e" if k % 3 else "#ff9ab0", minf(1.0, (1.0 - f) * 4.0)), 3.0)
				for k in 4:  # vaga-lumes
					var p := Vector2(sin(t * 0.5 + k * 1.9) * 50.0, -90 + sin(t * 0.8 + k * 2.6) * 44.0)
					var b := 0.5 + 0.5 * sin(t * 3.0 + k * 1.7)
					c.draw_circle(p, 5.0, Color(1.0, 0.95, 0.5, 0.18 * b))
					_px(c, p, 2.0, Color(1.0, 0.97, 0.65, b))
		"pedra":
			for k in 6:  # lascas orbitando o coração
				var a := t * 0.9 + k * TAU / 6.0
				if (sin(a) > 0.0) == frente:
					var p := NUCLEO + Vector2(cos(a) * 34.0, sin(a) * 9.0 + sin(k * 2.0) * 16.0)
					_px(c, p, 6.0, Color("#3a261c"))
					_px(c, p, 4.0, Color("#ffe08a" if k % 2 else "#c89a6c"))
		"vento":
			for k in 4:  # fitas de ar em volta da torre
				var a := t * 1.7 + k * TAU / 4.0
				if (sin(a + 0.4) > 0.0) == frente:
					var y := -50.0 - k * 34.0 + sin(t + k) * 6.0
					for i in 5:
						_aro(c, Vector2(0, y), 74, 15, Color(0.86, 1.0, 0.98, 0.14 + i * 0.13), 2.0, a + i * 0.16, a + (i + 1) * 0.16)
		"neve":
			if frente:
				for k in 11:
					var f := fposmod(t * (0.13 + 0.02 * (k % 3)) + k * 0.091, 1.0)
					var p := Vector2(sin(k * 2.3) * 66.0 + sin(t * 0.9 + k) * 8.0, lerpf(-196, -8, f))
					_px(c, p, 4.0 if k % 3 == 0 else 3.0, Color(1, 1, 1, minf(1.0, minf(f, 1.0 - f) * 6.0)))
				for k in 3:  # cintilar do gelo
					var b := maxf(0.0, sin(t * 2.0 + k * 2.1))
					var p := Vector2([-42.0, 38.0, 58.0][k], [-120.0, -100.0, -60.0][k])
					c.draw_line(p - Vector2(5 * b, 0), p + Vector2(5 * b, 0), Color(1, 1, 1, b), 1.5)
					c.draw_line(p - Vector2(0, 5 * b), p + Vector2(0, 5 * b), Color(1, 1, 1, b), 1.5)
		"pantano":
			if frente:
				for k in 7:
					var f := fposmod(t * 0.2 + k * 0.143, 1.0)
					var p := Vector2(sin(k * 2.9) * 44.0 + sin(t * 1.4 + k * 1.7) * 6.0, lerpf(-26, -126, f))
					var r := (2.0 + k % 3 * 1.4) * (0.6 + f * 0.8)
					var a := minf(1.0, (1.0 - f) * 5.0)
					c.draw_circle(p, r, Color(0.66, 0.9, 0.3, 0.35 * a))
					c.draw_arc(p, r, 0, TAU, 12, Color(0.9, 1.0, 0.6, 0.9 * a), 1.0)


## A torre trocando de dono: treme e se acende, um clarão, e a forma nova cresce do chão.
static func desenhar_virada(c: CanvasItem, base: Vector2, esc: float, antes: String, depois: String, p: float, t: float, luzes := -1) -> void:
	var clara := Ginasios.cor_clara(depois if depois != "" else antes)
	if p < TROCA:
		var f := p / TROCA
		var treme := Vector2(roundf(sin(p * 70.0) * 3.0 * f), 0) * esc
		desenhar(c, base + treme, esc, antes, t, 0 if luzes >= 0 else -1, Vector2(1.0 - 0.08 * f, 1.0 + 0.05 * f), f * f)
	else:
		var f := clampf((p - TROCA) / 0.55, 0.0, 1.0)
		var mola := 1.0 - cos(f * PI * 2.5) * exp(-f * 4.0) if f < 1.0 else 1.0
		desenhar(c, base, esc, depois, t, luzes, Vector2(1.0 + (1.0 - mola) * 0.35, maxf(0.05, mola)), 1.0 - f)
	c.draw_set_transform_matrix(Transform2D(0.0, Vector2(esc, esc), 0.0, base))
	# coluna de luz
	var forca := clampf(p / TROCA, 0.0, 1.0) if p < TROCA else clampf(1.0 - (p - TROCA) / 0.8, 0.0, 1.0)
	for k in 3:
		var w := (62.0 - k * 18.0) * forca
		c.draw_rect(Rect2(-w, -520, w * 2.0, 508), Color(clara.lightened(k * 0.3), 0.16 * forca))
	if p >= TROCA:
		var g := clampf((p - TROCA) / 0.9, 0.0, 1.0)
		for k in 2:  # onda no chão
			_aro(c, Vector2(0, -12), 60 + g * (190 - k * 50), 20 + g * (62 - k * 16), Color(clara, 0.9 * (1.0 - g)), 5.0 - k * 2.0)
		for k in 22:  # estilhaços
			var a := k * 2.4
			var q := Vector2(cos(a) * (30 + 110 * g), -90 + sin(a) * 60.0 * g - 70.0 * g + 170.0 * g * g)
			_px(c, q, 6.0 - g * 3.0, Color(clara if k % 2 else Color.WHITE, 1.0 - g))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
