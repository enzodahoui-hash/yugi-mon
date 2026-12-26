class_name TelaPipas
extends TelaGuerraNeve
## Voo da Pipa com o Leo Rajada (Festa das Pipas): a pipa segue o mouse, o dedo ou as setas, com o peso do vento, e
## atravessa argolas que vêm da direita. Argola azul vale 10, dourada 25; nuvem de trovão tira 20 e atordoa a pipa.
## De tempos em tempos passa uma rajada, sempre avisada antes, que empurra a pipa para cima ou para baixo.
## Combo, placar, recorde e Fichas são os mesmos da Guerra de Neve.

const X0 := 150.0
const X1 := 860.0
const Y0 := 130.0
const Y1 := 600.0
const VEL := 760.0  # px por segundo: não dá para pegar tudo, tem de escolher o caminho
const RAIO := 40.0

var pipa_p := Vector2(320, 360)
var alvo_p := Vector2(320, 360)
var coisas: Array = []  # {tipo: "azul" | "ouro" | "nuvem", p, base_y, fase, pega}
var rajada := {}  # {t, dir}: até 0.9 s é aviso, depois empurra por 1.1 s
var tonta := 0.0
var _vel := Vector2.ZERO
var _prox_rajada := 8.0
var _altura_anterior := 360.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	_tex["azul"] = load("res://arte/itens/argola_vento.png")
	_tex["ouro"] = _argola_dourada(_tex.azul)
	_tex["nuvem"] = load("res://arte/itens/nuvem_trovao.png")
	Som.entrar(self, Som.existente(String(Festas.tema().get("musica", "festa_pipas"))))
	_montar_palco()
	_palco.gui_input.connect(func(ev):
		if ev is InputEventMouseMotion or ev is InputEventScreenDrag or ev is InputEventMouseButton or ev is InputEventScreenTouch:
			alvo_p = ev.position)


static func _argola_dourada(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	if im.is_compressed():
		im.decompress()
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.1 and c.v > 0.4 and c.s > 0.15:
				im.set_pixel(x, y, Color.from_hsv(0.12, minf(1.0, c.s * 1.5), c.v, c.a))
	return ImageTexture.create_from_image(im)


func festa() -> String:
	return "pipas"


func titulo() -> String:
	return "Voo da Pipa"


func instrucao() -> String:
	return "Leve a pipa com o mouse, o dedo ou as setas por %d segundos. Passe por dentro das argolas e fuja das nuvens de trovão." % int(_duracao())


func amostras() -> Array:
	return [["azul", "+10", false], ["ouro", "+25", false], ["nuvem", "-20", true]]


func comecar() -> void:
	super.comecar()
	coisas = []
	rajada = {}
	tonta = 0.0
	_vel = Vector2.ZERO
	pipa_p = Vector2(320, 360)
	alvo_p = pipa_p
	_altura_anterior = 360.0
	_prox = 0.2
	_prox_rajada = rng.randf_range(6.0, 9.0)


## Um passo do jogo (os testes chamam direto).
func avancar(dt: float) -> void:
	_passar_efeitos(dt)
	if fase != "jogando":
		return
	tempo -= dt
	var setas := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if setas != Vector2.ZERO:
		alvo_p = pipa_p + setas * 220.0
	alvo_p = alvo_p.clamp(Vector2(X0, Y0), Vector2(X1, Y1))
	tonta = maxf(0.0, tonta - dt)
	var quer := (alvo_p - pipa_p) * 6.0
	_vel = _vel.lerp(quer.limit_length(VEL * (0.35 if tonta > 0.0 else 1.0)), minf(1.0, dt * 9.0))
	_soprar(dt)
	pipa_p = (pipa_p + _vel * dt).clamp(Vector2(X0, Y0), Vector2(X1, Y1))
	_prox -= dt
	if _prox <= 0.0:
		_soltar()
		_prox = lerpf(0.5, 0.82, clampf(tempo / _duracao(), 0.0, 1.0))  # vai acelerando
	var anda := lerpf(430.0, 320.0, clampf(tempo / _duracao(), 0.0, 1.0))
	for o in coisas:
		o.p.x -= anda * dt
		if o.tipo == "ouro":  # a dourada sobe e desce
			o.p.y = o.base_y + sin(_t * 2.4 + o.fase) * 60.0
		if o.pega:
			continue
		var d: Vector2 = o.p - pipa_p
		if o.tipo == "nuvem":
			if d.length() < 66.0:
				o.pega = true
				tonta = 0.8
				_somar(-20, pipa_p)
		elif absf(d.x) < 26.0 and absf(d.y) < RAIO + (12.0 if o.tipo == "azul" else 4.0):
			o.pega = true
			_brilhar(o.p)
			_somar(10 if o.tipo == "azul" else 25, o.p)
		elif o.p.x < pipa_p.x - 60.0:
			o.pega = true  # passou: a sequência acaba
			combo = 0
	coisas = coisas.filter(func(o): return o.p.x > -90.0 and not (o.pega and o.tipo != "nuvem" and o.p.x > pipa_p.x - 40.0))
	if tempo <= 0.0:
		_terminar()


func _soprar(dt: float) -> void:
	if rajada.is_empty():
		_prox_rajada -= dt
		if _prox_rajada <= 0.0:
			rajada = {"t": 0.0, "dir": -1.0 if pipa_p.y > 360.0 else 1.0}
			Som.efeito("arremesso", -10.0, 0.6)
		return
	rajada.t += dt
	if rajada.t > 0.9:
		_vel.y += float(rajada.dir) * 1500.0 * dt
	if rajada.t > 2.0:
		rajada = {}
		_prox_rajada = rng.randf_range(6.0, 9.0)


func _soltar() -> void:
	var x := rng.randi_range(1, 100)
	var tipo := "azul" if x <= 58 else ("ouro" if x <= 74 else "nuvem")
	# a próxima argola fica ao alcance da anterior; a nuvem vem no caminho, com espaço para desviar
	var y := clampf(_altura_anterior + rng.randf_range(-190.0, 190.0), Y0 + 50.0, Y1 - 40.0)
	if tipo == "nuvem":
		y = clampf(_altura_anterior + (95.0 if rng.randf() < 0.5 else -95.0), Y0 + 20.0, Y1)
	else:
		_altura_anterior = y
	coisas.append({"tipo": tipo, "p": Vector2(1360, y), "base_y": y, "fase": -_t * 2.4, "pega": false})


func _brilhar(p: Vector2) -> void:
	for i in 10:
		_lascas.append({"p": p, "v": Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(80, 240), "t": 0.0})


# ================================================================ desenho

func _desenhar() -> void:
	var c := _palco
	var treme := Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)) * _tremor if _tremor > 0.0 else Vector2.ZERO
	c.draw_set_transform(treme)
	for i in 15:
		c.draw_rect(Rect2(-20, i * 50 - 10, 1320, 52), Color("#2a78bd").lerp(Color("#bfe9f7"), minf(1.0, i / 11.0)))
	c.draw_circle(Vector2(1120, 130), 62, Color(1, 0.95, 0.7, 0.35))
	c.draw_circle(Vector2(1120, 130), 44, Color("#fff3b0"))
	for i in 7:  # nuvens claras, ao fundo
		var nx := fposmod(i * 230.0 - _t * (18.0 + i * 5.0), 1560.0) - 140.0
		for k in 4:
			c.draw_circle(Vector2(nx + k * 40, 150 + (i * 97) % 300 - (k % 2) * 16), 36.0 - absf(k - 1.5) * 8.0, Color(1, 1, 1, 0.42))
	for camada in 2:  # morros com ipês, correndo para trás
		var pts := PackedVector2Array([Vector2(-20, 740)])
		var corre := _t * (40.0 + camada * 70.0)
		for x in range(-20, 1321, 20):
			pts.append(Vector2(x, 628 + camada * 34 + sin((x + corre) * 0.008 + camada * 2.0) * 22))
		pts.append(Vector2(1320, 740))
		c.draw_colored_polygon(pts, Color("#4f9e57") if camada == 0 else Color("#6fbf62"))
		for i in 9:
			var ix := fposmod(i * 160.0 + camada * 70.0 - corre, 1440.0) - 80.0
			var iy := 628 + camada * 34 + sin((ix + corre) * 0.008 + camada * 2.0) * 22
			var cor: Color = [Color("#ffc62e"), Color("#f58cb8"), Color("#ab82e4")][(i + camada) % 3]
			c.draw_rect(Rect2(ix - 3, iy - 26, 6, 30), Color("#6b4527"))
			c.draw_circle(Vector2(ix, iy - 38), 20, cor)
			c.draw_circle(Vector2(ix - 14, iy - 28), 13, cor.darkened(0.12))
			c.draw_circle(Vector2(ix + 5, iy - 44), 9, cor.lightened(0.35))
	if not rajada.is_empty():
		_desenhar_rajada(c)
	for o in coisas:
		if o.tipo == "nuvem":
			c.draw_texture_rect(_tex.nuvem, Rect2(o.p - Vector2(74, 66 + 4.0 * sin(_t * 5.0 + o.fase)), Vector2(148, 148)), false)
		elif not o.pega:
			var s := 104.0 if o.tipo == "azul" else 88.0
			c.draw_texture_rect(_tex[o.tipo], Rect2(o.p - Vector2(s * 0.36, s / 2.0), Vector2(s * 0.72, s)), false)
	if fase == "jogando" or fase == "fim":
		var linha := PackedVector2Array()
		var mao := Vector2(120, 700)
		for k in 15:
			var u := k / 14.0
			linha.append(mao.lerp(pipa_p, u) + Vector2(0, sin(u * PI) * 46.0))
		c.draw_polyline(linha, Color(1, 1, 1, 0.7), 2.0, true)
		var giro := clampf(_vel.y / VEL, -1.0, 1.0) * 0.5 + 0.35 + (sin(_t * 30.0) * 0.3 if tonta > 0.0 else 0.0)
		FestaUI.pipa(c, pipa_p, RAIO, 0, _t, 1.0, false, giro)
	for l in _lascas:
		c.draw_circle(l.p, 6.0 * (1.0 - l.t / 0.6) + 1.0, Color(1, 0.95, 0.6, 0.95))
	var fonte := get_theme_default_font()
	_desenhar_textos(c, fonte)
	c.draw_set_transform(Vector2.ZERO)
	if fase == "jogando":
		_placar(c, fonte)


## Antes de empurrar, a rajada avisa: setas do lado para onde ela vai levar a pipa.
func _desenhar_rajada(c: Control) -> void:
	var aviso: bool = rajada.t < 0.9
	var d: float = rajada.dir
	for i in 9:
		var x := fposmod(i * 150.0 + _t * 220.0, 1400.0) - 60.0
		var y := 360.0 + d * fposmod(i * 71.0 + _t * (120.0 if aviso else 620.0), 420.0) - d * 210.0
		c.draw_line(Vector2(x, y), Vector2(x + 26, y + d * 60.0), Color(1, 1, 1, 0.35 if aviso else 0.8), 3.0, true)
	if aviso:
		var p := pipa_p + Vector2(0, d * (74.0 + 8.0 * sin(_t * 12.0)))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 0), p + Vector2(18, 0), p + Vector2(0, d * 24.0)]), Color("#ffffff"))
