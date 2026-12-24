class_name ApresentacaoDuelo
extends Control
## Abertura dos duelos contra magos: a tela racha na diagonal, você entra de um lado e o rival do
## outro, com nome, título, fala e time. Dura poucos segundos; clique ou tecla pula.
## Com "animações reduzidas" aparece parada e some logo.

signal terminou

const DUR := 3.6
const DUR_REDUZIDA := 2.2
const CHOQUE := 0.42  # as duas metades se encontram
const TOPO_X := 706.0  # a diagonal vai de (TOPO_X, 0) a (BASE_X, 720)
const BASE_X := 574.0

var jogador: Jogador
var rival := "Adversário"      ## nome mostrado
var rival_id := ""             ## id da ilustração (Retratos.id_de)
var rival_sprite := ""         ## boneco do mapa, se não houver ilustração
var legenda := ""              ## linha do alto: "Liga de Brasária · duelo 3 de 5"
var titulo_rival := ""
var fala := ""
var time_eu: Array = []
var time_ele: Array = []

var _t := 0.0
var _fim := false
var _anim := true
var _cor_eu := Color("#6a4bd6")
var _cor_ele := Color("#c0453a")
var _corpo_eu: TextureRect
var _corpo_ele: TextureRect
var _frente: Control
var _icones := {}  # espécie -> textura
var _bateu := false


static var _falas := {}


static func dados() -> Dictionary:
	if _falas.is_empty():
		_falas = JSON.parse_string(FileAccess.get_file_as_string("res://data/falas_duelo.json"))
	return _falas


## Título e falas do personagem; quem não tem os próprios usa o grupo (liga, campeao, geral).
static func ficha(id: String, grupo := "geral") -> Dictionary:
	var d := dados()
	return d.personagens.get(id, d.grupos.get(grupo, d.grupos.geral))


static func sortear_fala(id: String, momento: String, grupo := "geral", semente := -1) -> String:
	var l: Array = ficha(id, grupo).get(momento, [])
	if l.is_empty():
		return ""
	return String(l[(randi() if semente < 0 else semente) % l.size()])


func _ready() -> void:
	Tema.aplicar(self)
	size = Vector2(1280, 720)
	z_index = 300  # acima dos painéis da batalha
	mouse_filter = Control.MOUSE_FILTER_STOP
	_anim = Config.animacoes_completas()
	if not time_ele.is_empty():
		_cor_ele = _cor_do_time(time_ele)
	var corpo_eu: Texture2D = null
	if jogador:
		corpo_eu = Pele.textura("res://arte/personagens/%s_frente.png" % Jogador.id_arte(jogador.genero, jogador.fase_vida()), jogador.tom_pele)
	_corpo_eu = _corpo(corpo_eu, false)
	var arte := Retratos.corpo(rival_id)
	if arte:
		_corpo_ele = _corpo(arte, false)
	else:
		arte = Retratos.do_boneco(rival_sprite, false)
		if arte:
			_corpo_ele = _corpo(arte, true)
		elif not time_ele.is_empty():  # mesa de duelo: quem aparece é a primeira criatura
			_corpo_ele = _corpo(_icone(String(time_ele[0].especie_id)), false, 520.0)
	for m in time_eu + time_ele:
		_icone(String(m.especie_id))
	_frente = Control.new()
	_frente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frente.draw.connect(_desenhar_frente)
	add_child(_frente)
	if not _anim:
		_t = CHOQUE + 0.6
	Som.efeito("ui_abrir")
	_posicionar()


func _cor_do_time(t: Array) -> Color:
	var c := Tema.cor_elemento(String(t[0].elementos[0]))
	return Color.from_hsv(c.h, clampf(c.s, 0.35, 0.8), 0.62)


func _icone(id: String) -> Texture2D:
	if not _icones.has(id):
		var cam := "res://arte/criaturas/%s.png" % id
		_icones[id] = load(cam) if ResourceLoader.exists(cam) else null
	return _icones[id]


func _corpo(tex: Texture2D, pixel: bool, altura := 0.0) -> TextureRect:
	if tex == null:
		return null
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	var esc := 860.0 / tex.get_height()
	if pixel:
		esc = floorf(520.0 / tex.get_height())  # escala inteira: nada de pixel torto
	elif altura > 0.0:
		esc = altura / tex.get_height()
	tr.size = Vector2(tex.get_size()) * esc
	add_child(tr)
	return tr


func _process(dt: float) -> void:
	if _fim:
		return
	_t += dt
	if _anim and not _bateu and _t >= CHOQUE:
		_bateu = true
		Som.efeito("golpe_metal", 1.0, 0.8)
	_posicionar()
	queue_redraw()
	_frente.queue_redraw()
	if _t >= (DUR if _anim else CHOQUE + 0.6 + DUR_REDUZIDA):
		pular()


func pular() -> void:
	if _fim:
		return
	_fim = true
	terminou.emit()


func _input(ev: InputEvent) -> void:
	var foi: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
		or (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventKey and ev.pressed and not ev.echo)
	if foi and _t > 0.25:
		get_viewport().set_input_as_handled()
		pular()


## 1 = fora da tela, 0 = no lugar.
func _fora() -> float:
	var p := clampf(_t / CHOQUE, 0.0, 1.0)
	return 1.0 - p * p


func _tremor() -> Vector2:
	var q := _t - CHOQUE
	if not _anim or q < 0.0 or q > 0.3:
		return Vector2.ZERO
	return Vector2(sin(q * 95.0), cos(q * 80.0)) * 11.0 * (1.0 - q / 0.3)


func _posicionar() -> void:
	var f := _fora()
	var deriva := (_t - CHOQUE) * 5.0 if _anim else 0.0  # aproximação lenta, como num filme
	if _corpo_eu:
		_corpo_eu.position = Vector2(318.0 - _corpo_eu.size.x / 2.0 - f * 720.0 + deriva, 70) + _tremor()
	if _corpo_ele:
		var y := 70.0 if _corpo_ele.size.y > 700.0 else 540.0 - _corpo_ele.size.y
		_corpo_ele.position = Vector2(962.0 - _corpo_ele.size.x / 2.0 + f * 720.0 - deriva, y) + _tremor()


func _diag(y: float) -> float:
	return lerpf(TOPO_X, BASE_X, y / 720.0)


func _draw() -> void:
	draw_rect(Rect2(-20, -20, 1320, 760), Color(0.02, 0.01, 0.06, minf(1.0, _t * 6.0)))
	var d := _fora() * 760.0
	var tr := _tremor()
	var ae := Vector2(-d, 0) + tr
	var ad := Vector2(d, 0) + tr
	draw_polygon([Vector2(-20, -20) + ae, Vector2(_diag(-20), -20) + ae, Vector2(_diag(740), 740) + ae, Vector2(-20, 740) + ae],
		[_cor_eu.darkened(0.72), _cor_eu, _cor_eu.lightened(0.12), _cor_eu.darkened(0.45)])
	draw_polygon([Vector2(_diag(-20), -20) + ad, Vector2(1300, -20) + ad, Vector2(1300, 740) + ad, Vector2(_diag(740), 740) + ad],
		[_cor_ele, _cor_ele.darkened(0.72), _cor_ele.darkened(0.45), _cor_ele.lightened(0.12)])
	# riscos de velocidade, presos cada um na sua metade
	for i in 26:
		var y := fmod(i * 97.0 + 13.0, 720.0)
		var c := 120.0 + fmod(i * 61.0, 240.0)
		var x := fmod(i * 173.0 + _t * (900.0 + i * 23.0 if _anim else 0.0), 1700.0) - 300.0
		var cor := Color(1, 1, 1, 0.05 + 0.05 * float(i % 3))
		if i % 2 == 0:
			var x2 := minf(x + c, _diag(y) - 4.0)
			if x2 > x:
				draw_rect(Rect2(Vector2(x, y) + ae, Vector2(x2 - x, 2 + i % 3)), cor)
		else:
			var x1 := maxf(1280.0 - x - c, _diag(y) + 4.0)
			if 1280.0 - x > x1:
				draw_rect(Rect2(Vector2(x1, y) + ad, Vector2(1280.0 - x - x1, 2 + i % 3)), cor)


func _texto(c: Control, f: Font, p: Vector2, t: String, tam: int, cor: Color, larg := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while larg > 0.0 and tam > 12 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
		tam -= 1
	c.draw_string_outline(f, p, t, alin, larg, tam, 7, Color(0.04, 0.02, 0.1, 0.95))
	c.draw_string(f, p, t, alin, larg, tam, cor)


func _desenhar_frente() -> void:
	var c := _frente
	var f := get_theme_default_font()
	var tr := _tremor()
	var q := _t - CHOQUE
	if q < 0.0:
		return
	# a rachadura dourada
	for k in 3:
		var larg: float = [16.0, 8.0, 3.0][k]
		var cor: Color = [Color(1, 0.75, 0.25, 0.28), Color("#ffcf4a"), Color(1, 1, 0.92)][k]
		c.draw_line(Vector2(_diag(-20), -20) + tr, Vector2(_diag(740), 740) + tr, cor, larg)
	var surge := clampf(q / 0.28, 0.0, 1.0)
	# faixas do rodapé: nome, título e time
	var desl := (1.0 - surge) * 60.0
	_placa(c, f, false, desl, surge)
	_placa(c, f, true, desl, surge)
	if legenda != "":
		var w := f.get_string_size(legenda, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 48.0
		c.draw_rect(Rect2(640 - w / 2, 18 - desl, w, 38), Color(0.05, 0.03, 0.12, 0.88 * surge))
		c.draw_rect(Rect2(640 - w / 2, 18 - desl, w, 38), Color(Tema.OURO, surge), false, 2.0)
		_texto(c, f, Vector2(640 - w / 2, 44 - desl), legenda, 20, Color(Tema.OURO, surge), w, HORIZONTAL_ALIGNMENT_CENTER)
	# o selo do meio: estrela de oito pontas com o X das varinhas
	var esc := 1.0
	if _anim:
		esc = 1.0 + 1.6 * pow(1.0 - clampf(q / 0.22, 0.0, 1.0), 2.0) + 0.03 * sin(_t * 5.0)
	var o := Vector2(_diag(300.0), 300.0) + tr
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(o + Vector2.from_angle(TAU * i / 16.0 + (_t * 0.25 if _anim else 0.0)) * (66.0 if i % 2 == 0 else 46.0) * esc)
	c.draw_colored_polygon(pts, Color("#2a1650"))
	pts.append(pts[0])
	c.draw_polyline(pts, Tema.OURO, 4.0, true)
	c.draw_circle(o, 34.0 * esc, Color("#130a2c"))
	for s in [-1.0, 1.0]:
		var a := o + Vector2(-20.0 * s, 20.0) * esc
		var b := o + Vector2(17.0 * s, -17.0) * esc
		c.draw_line(a, b, Color("#2a0f00"), 11.0 * esc, true)
		c.draw_line(a, b, Color("#c98b4a"), 6.0 * esc, true)
		c.draw_circle(b, 8.0 * esc, _cor_eu.lightened(0.45) if s > 0 else _cor_ele.lightened(0.45))
		c.draw_circle(b, 4.0 * esc, Color.WHITE)
	if _anim and q < 0.22:
		c.draw_rect(Rect2(-20, -20, 1320, 760), Color(1, 1, 1, 0.8 * (1.0 - q / 0.22)))
	if q > 0.8:
		_texto(c, f, Vector2(0, 712), "toque para pular" if ControleToque.ativo else "[clique para pular]", 13, Color(1, 1, 1, 0.6), 1280, HORIZONTAL_ALIGNMENT_CENTER)


func _placa(c: Control, f: Font, dir: bool, desl: float, alfa: float) -> void:
	var nome := rival if dir else (jogador.nome if jogador else "Você")
	var sub := titulo_rival
	if not dir and jogador:
		var tit := Conquistas.titulo(jogador)
		sub = "Mago de nível %d%s" % [jogador.nivel, ("  ·  " + tit) if tit != "" else ""]
	var time := time_ele if dir else time_eu
	var tem_fala := dir and fala != ""
	var y0 := 548.0 + desl
	var x0 := 646.0 if dir else -20.0
	var x1 := 1300.0 if dir else 586.0
	var cor := (_cor_ele if dir else _cor_eu)
	# a borda de dentro acompanha a diagonal
	var pol := PackedVector2Array([Vector2(x0 + (12 if dir else 0), y0), Vector2(x1 + (0 if dir else 26), y0), Vector2(x1, y0 + 138), Vector2(x0 - (12 if dir else 0), y0 + 138)])
	c.draw_colored_polygon(pol, Color(0.05, 0.03, 0.12, 0.86 * alfa))
	c.draw_line(pol[0], pol[1], Color(cor.lightened(0.4), alfa), 3.0)
	c.draw_line(pol[3], pol[2], Color(cor.lightened(0.4), alfa), 3.0)
	var tx := x0 + 26.0 if dir else 34.0
	var larg := 590.0 if dir else 530.0
	_texto(c, f, Vector2(tx, y0 + 38), nome, 32, Color(1, 1, 1, alfa), larg)
	_texto(c, f, Vector2(tx, y0 + 64), sub, 17, Color(cor.lightened(0.6), alfa), larg)
	if tem_fala:
		_texto(c, f, Vector2(tx, y0 + 104), "\"%s\"" % fala, 20, Color(Tema.OURO, alfa), larg)
	# o time, em medalhões na borda de cima da placa
	var n := mini(time.size(), 6)
	for i in n:
		var m = time[i]
		var p := Vector2(1236.0 - (n - 1 - i) * 82.0 if dir else 44.0 + i * 82.0, y0 - 34.0)
		var atraso := clampf((_t - CHOQUE - 0.2 - i * 0.09) / 0.16, 0.0, 1.0) if _anim else 1.0
		if atraso <= 0.0:
			continue
		var r := 35.0 * atraso
		c.draw_circle(p, r + 4.0, Tema.OURO)
		c.draw_circle(p, r, Tema.cor_elemento(String(m.elementos[0])).darkened(0.55))
		var tex: Texture2D = _icones.get(String(m.especie_id))
		if tex:
			c.draw_texture_rect(tex, Rect2(p - Vector2(r, r) * 0.92, Vector2(r, r) * 1.84), false)
	if not dir and jogador:
		var soma := 0
		var teto := 0
		for m in time:
			soma += m.pm()
			teto = maxi(teto, int(m.teto_pm))
		if teto > 0 and not time.is_empty():  # liga com limite: a soma parecia passar do limite
			_texto(c, f, Vector2(tx, y0 + 104), "Cada Místico: até %s PM  ·  seu time: média %s" % [Rotina.milhar(teto), Rotina.milhar(roundi(soma / float(time.size())))], 18, Color(Tema.OURO, alfa), larg)
			return
		_texto(c, f, Vector2(tx, y0 + 104), "Força do time: %s PM" % Rotina.milhar(soma), 20, Color(Tema.OURO, alfa), larg)
