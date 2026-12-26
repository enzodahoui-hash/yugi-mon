class_name TelaGuerraNeve
extends Control
## Guerra de Neve com o Téo: durante alguns segundos, bonecos saem de trás dos montes e o mago acerta com bolas de
## neve (clique). Gorro azul vale 10, gorro verde (mais rápido) 20, estrela cadente 40. A lanterna tira 20.
## Acertos seguidos aumentam o combo. As primeiras partidas do dia pagam Fichas; depois é por recorde.

signal mudou

const PASTA := "res://arte/mapa/neve/"
const TIPOS := {
	"azul": {"tex": "neve/boneco_alvo", "pts": 10, "peso": 56, "dura": 1.9, "tam": Vector2(134, 163)},
	"verde": {"tex": "neve/boneco_alvo2", "pts": 20, "peso": 26, "dura": 1.25, "tam": Vector2(116, 141)},
	"lanterna": {"tex": "obj_int_inverno_lanterna", "pts": -20, "peso": 18, "dura": 1.9, "tam": Vector2(72, 144)},
}
const TOCAS := [Vector2(170, 402), Vector2(400, 397), Vector2(640, 404), Vector2(880, 397), Vector2(1110, 402),
	Vector2(262, 570), Vector2(514, 576), Vector2(766, 576), Vector2(1018, 570)]
const BASE_MONTE := 60.0  # o alvo é cortado aqui, atrás do monte
const VOO := 0.2  # segundos da bola até o alvo

var jogador: Jogador
var fase := "inicio"  # inicio, jogando, fim
var tempo := 0.0
var pontos := 0
var combo := 0
var melhor_combo := 0
var alvos: Array = []  # {tipo, toca, t, dura, morto, t_morte}
var estrela := {}  # {p, v} da estrela cadente
var bolas: Array = []  # {de, ate, t}
var rng := RandomNumberGenerator.new()
var resultado := {}
var btn_comecar: Button  # testes
var _t := 0.0
var _prox := 0.0
var _prox_estrela := 7.0
var _textos: Array = []  # {p, s, cor, t}
var _lascas: Array = []  # {p, v, t}
var _tremor := 0.0
var _tex := {}
var _palco: Control
var _quadro: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	for k in TIPOS:
		_tex[k] = load("res://arte/mapa/%s.png" % TIPOS[k].tex)
	_tex["estrela"] = load(PASTA + "estrela_alvo.png")
	_tex["bola"] = load("res://arte/itens/bola_neve.png")
	Som.entrar(self, Som.existente("festa_inverno"))
	_montar_palco()
	_palco.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			atirar(ev.position))


func _montar_palco() -> void:
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_palco.draw.connect(_desenhar)
	add_child(_palco)
	_montar_quadro()


## O que muda na brincadeira de outra festa (`TelaPipas` troca estas quatro, o passo e o desenho).
func festa() -> String:
	return "inverno"


func titulo() -> String:
	return "Guerra de Neve"


func instrucao() -> String:
	return "Clique para jogar bolas de neve durante %d segundos." % int(_duracao())


## [desenho, pontos, é ruim?]
func amostras() -> Array:
	return [["azul", "+10", false], ["verde", "+20", false], ["estrela", "+40", false], ["lanterna", "-20", true]]


func _duracao() -> float:
	return float(Festas.info(festa()).guerra.segundos)


func comecar() -> void:
	fase = "jogando"
	tempo = _duracao()
	pontos = 0
	combo = 0
	melhor_combo = 0
	alvos = []
	bolas = []
	estrela = {}
	_prox = 0.3
	_prox_estrela = rng.randf_range(5.0, 9.0)
	if is_instance_valid(_quadro):
		_quadro.queue_free()
	Som.efeito("encontro")


func _process(dt: float) -> void:
	avancar(minf(dt, 0.1))
	_palco.queue_redraw()


## Um passo do jogo (os testes chamam direto).
func avancar(dt: float) -> void:
	_passar_efeitos(dt)
	for b in bolas:
		b.t += dt
		if b.t >= VOO and not b.get("caiu", false):
			b["caiu"] = true
			_acertar(b.ate)
	bolas = bolas.filter(func(b): return b.t < VOO)
	for a in alvos:
		a.t += dt
	alvos = alvos.filter(func(a): return a.t < a.dura and (a.morto < 0.0 or a.t - a.morto < 0.25))
	if fase != "jogando":
		return
	tempo -= dt
	_prox -= dt
	if _prox <= 0.0:
		_nascer()
		_prox = lerpf(0.42, 0.85, clampf(tempo / _duracao(), 0.0, 1.0))  # vai acelerando
	_prox_estrela -= dt
	if _prox_estrela <= 0.0 and estrela.is_empty():
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		estrela = {"p": Vector2(-80 if dir > 0 else 1360, rng.randf_range(130, 200)), "v": Vector2(430.0 * dir, 26.0)}
		_prox_estrela = rng.randf_range(8.0, 12.0)
	if not estrela.is_empty():
		estrela.p += estrela.v * dt
		if estrela.p.x < -100 or estrela.p.x > 1380:
			estrela = {}
	if tempo <= 0.0:
		_terminar()


func _passar_efeitos(dt: float) -> void:
	_t += dt
	_tremor = maxf(0.0, _tremor - dt * 3.0)
	for l in _lascas:
		l.t += dt
		l.v.y += 620.0 * dt
		l.p += l.v * dt
	_lascas = _lascas.filter(func(l): return l.t < 0.6)
	for x in _textos:
		x.t += dt
	_textos = _textos.filter(func(x): return x.t < 0.9)


func _nascer() -> void:
	var livres: Array = []
	for i in TOCAS.size():
		if not alvos.any(func(a): return a.toca == i):
			livres.append(i)
	if livres.is_empty():
		return
	var x := rng.randi_range(1, 100)
	var tipo := "azul"
	for k in TIPOS:
		x -= int(TIPOS[k].peso)
		if x <= 0:
			tipo = k
			break
	alvos.append({"tipo": tipo, "toca": livres[rng.randi_range(0, livres.size() - 1)], "t": 0.0, "dura": float(TIPOS[tipo].dura), "morto": -1.0})


## Quanto do alvo está fora da toca (0 a 1).
func _altura(a: Dictionary) -> float:
	var sobe := clampf(a.t / 0.18, 0.0, 1.0)
	var desce := clampf((a.dura - a.t) / 0.18, 0.0, 1.0)
	return minf(sobe, desce) * (1.0 - clampf((a.t - a.morto) / 0.25, 0.0, 1.0) if a.morto >= 0.0 else 1.0)


func retangulo(a: Dictionary) -> Rect2:
	var tam: Vector2 = TIPOS[a.tipo].tam
	var base: Vector2 = TOCAS[a.toca]
	return Rect2(base.x - tam.x / 2.0, base.y - tam.y * 0.82 * _altura(a), tam.x, tam.y)


func atirar(p: Vector2) -> void:
	if fase != "jogando":
		return
	Som.efeito("arremesso", -6.0, 1.3)
	bolas.append({"de": Vector2(640 + (p.x - 640) * 0.25, 730), "ate": p, "t": 0.0})


func _acertar(p: Vector2) -> void:
	for i in 9:
		_lascas.append({"p": p, "v": Vector2.from_angle(rng.randf_range(-PI, 0.0)) * rng.randf_range(90, 280), "t": 0.0})
	if fase != "jogando":
		return
	if not estrela.is_empty() and estrela.p.distance_to(p) < 70.0:
		estrela = {}
		_somar(40, p)
		return
	var melhor := {}
	for a in alvos:  # o da frente (toca mais embaixo) ganha
		if a.morto < 0.0 and _altura(a) > 0.25 and retangulo(a).grow(10).has_point(p) and p.y < TOCAS[a.toca].y + 26:
			if melhor.is_empty() or TOCAS[a.toca].y > TOCAS[melhor.toca].y:
				melhor = a
	if melhor.is_empty():
		combo = 0
		return
	melhor.morto = melhor.t
	_somar(int(TIPOS[melhor.tipo].pts), p)


func _somar(pts: int, p: Vector2) -> void:
	if pts < 0:
		combo = 0
		pontos = maxi(0, pontos + pts)
		_tremor = 1.0
		Som.efeito("ui_erro")
		_textos.append({"p": p, "s": "%d" % pts, "cor": Color("#ff6a6a"), "t": 0.0})
		return
	combo += 1
	melhor_combo = maxi(melhor_combo, combo)
	var extra := mini(combo / 5, 4) * 2  # a cada 5 seguidos, +2 por acerto (até +8)
	pontos += pts + extra
	Som.efeito("batida_mina", -4.0, 1.2 + minf(combo, 12) * 0.04)
	_textos.append({"p": p, "s": "+%d" % (pts + extra), "cor": Color("#ffe08a") if pts >= 20 else Color.WHITE, "t": 0.0})


func _terminar() -> void:
	fase = "fim"
	tempo = 0.0
	estrela = {}
	resultado = Festas.fim_da_guerra(jogador, pontos)
	Som.jingle("conquista_jingle" if bool(resultado.recorde) else "revela_incomum")
	mudou.emit()
	_montar_quadro()


# ================================================================ desenho

func _montar_quadro() -> void:
	if is_instance_valid(_quadro):
		_quadro.queue_free()
	_quadro = PanelContainer.new()
	_quadro.position = Vector2(400, 170)
	_quadro.custom_minimum_size = Vector2(480, 0)
	_quadro.add_theme_stylebox_override("panel", Tema.caixa(Color(Festas.cor("painel"), 0.96), 20, Festas.cor("destaque"), 3, 20))
	add_child(_quadro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_quadro.add_child(v)
	var recorde := int((Festas.estado(jogador).get("guerra", {}) as Dictionary).get("recorde", 0))
	if fase == "inicio":
		_linha(v, titulo(), 34, Color.WHITE)
		_linha(v, instrucao(), 17, Color("#bfe6ff"))
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 18)
		v.add_child(h)
		for par in amostras():
			var c := VBoxContainer.new()
			var t := TextureRect.new()
			t.texture = _tex[par[0]]
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(84, 92)
			c.add_child(t)
			_linha(c, String(par[1]), 20, Color("#ff8a8a") if bool(par[2]) else Color("#ffe08a"))
			h.add_child(c)
	else:
		_linha(v, "%d pontos" % pontos, 40, Color("#ffe08a"))
		_linha(v, "Novo recorde!" if bool(resultado.recorde) else "Seu recorde: %d" % recorde, 18, Color("#8ff0b0") if bool(resultado.recorde) else Color("#bfe6ff"))
		_linha(v, "Maior sequência de acertos: %d" % melhor_combo, 16, Tema.TEXTO)
		if int(resultado.fichas) > 0:
			var hf := HBoxContainer.new()
			hf.alignment = BoxContainer.ALIGNMENT_CENTER
			hf.add_child(Tema.icone_item("ficha_festa", 44))
			hf.add_child(Tema.label("+%d Fichas da Festa" % int(resultado.fichas), 22, Color("#ffe08a"), true))
			v.add_child(hf)
	var n := Festas.guerras_pagas(jogador)
	_linha(v, "%d partida%s com Fichas hoje" % [n, "" if n == 1 else "s"] if n > 0 else "As Fichas de hoje acabaram: agora é pelo recorde.", 15, Tema.TEXTO_SUAVE)
	btn_comecar = Tema.botao("Começar" if fase == "inicio" else "Jogar de novo", comecar, true)
	btn_comecar.custom_minimum_size = Vector2(0, 54)
	v.add_child(btn_comecar)


func _linha(pai: Control, s: String, tam: int, cor: Color) -> void:
	var l := Tema.label(s, tam, cor, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if tam < 30 and pai is VBoxContainer and pai.get_parent() == _quadro else TextServer.AUTOWRAP_OFF
	pai.add_child(l)


func _desenhar() -> void:
	var c := _palco
	var treme := Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)) * _tremor if _tremor > 0.0 else Vector2.ZERO
	c.draw_set_transform(treme)
	for i in 10:
		c.draw_rect(Rect2(-20, i * 34 - 10, 1320, 36), Color("#142454").lerp(Color("#6f9be0"), i / 9.0))
	for i in 40:
		var h := absi(hash(Vector2i(i, 17)))
		c.draw_circle(Vector2(h % 1280, (h >> 8) % 230), 1.0 + h % 2, Color(1, 1, 1, 0.35 + 0.4 * absf(sin(_t + i))))
	# pinheiros ao fundo
	for i in 15:
		var x := i * 94.0 - 20 + (i * 37) % 40
		var hh := 120.0 + (i * 53) % 70
		for k in 3:
			var y := 330.0 - k * hh * 0.27
			var l := (62.0 - k * 16) * hh / 150.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - l, y), Vector2(x + l, y), Vector2(x, y - hh * 0.5)]), Color("#24508a").lerp(Color("#2f6a8f"), (i % 3) / 3.0))
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - l * 0.45, y - hh * 0.28), Vector2(x + l * 0.45, y - hh * 0.28), Vector2(x, y - hh * 0.5)]), Color("#dcecff"))
	c.draw_rect(Rect2(-20, 322, 1320, 420), Color("#cfe2fa"))
	_fileira(c, 0, 5)
	c.draw_rect(Rect2(-20, 470, 1320, 280), Color("#e2effe"))
	_fileira(c, 5, 9)
	c.draw_rect(Rect2(-20, 640, 1320, 120), Color("#f4faff"))
	if not estrela.is_empty():
		for k in 7:
			c.draw_circle(estrela.p - estrela.v.normalized() * k * 24.0, 22.0 - k * 2.8, Color(1, 0.9, 0.5, 0.28 - k * 0.035))
		c.draw_texture_rect(_tex.estrela, Rect2(estrela.p - Vector2(48, 48), Vector2(96, 96)), false)
	for b in bolas:
		var k: float = b.t / VOO
		var p: Vector2 = (b.de as Vector2).lerp(b.ate, k) - Vector2(0, sin(k * PI) * 70.0)
		var r := lerpf(34.0, 15.0, k)
		c.draw_circle(p + Vector2(2, 3), r, Color("#7fa3d8"))
		c.draw_circle(p, r, Color.WHITE)
	for l in _lascas:
		c.draw_circle(l.p, 6.0 * (1.0 - l.t / 0.6) + 1.0, Color(1, 1, 1, 0.95))
	var fonte := get_theme_default_font()
	_desenhar_textos(c, fonte)
	c.draw_set_transform(Vector2.ZERO)
	if fase == "jogando":
		_placar(c, fonte)


func _desenhar_textos(c: Control, fonte: Font) -> void:
	for x in _textos:
		var p2: Vector2 = x.p - Vector2(40, 30 + x.t * 60)
		c.draw_string_outline(fonte, p2, x.s, HORIZONTAL_ALIGNMENT_CENTER, 80, 34, 10, Color("#142454", 1.0 - x.t / 0.9))
		c.draw_string(fonte, p2, x.s, HORIZONTAL_ALIGNMENT_CENTER, 80, 34, Color(x.cor, 1.0 - x.t / 0.9))


func _fileira(c: Control, de: int, ate: int) -> void:
	for a in alvos:
		if a.toca >= de and a.toca < ate:
			var r := retangulo(a)
			var vis := minf(r.size.y, TOCAS[a.toca].y + BASE_MONTE - r.position.y)  # só o que sai de trás do monte
			if vis > 1.0:
				var tt: Vector2 = _tex[a.tipo].get_size()
				c.draw_texture_rect_region(_tex[a.tipo], Rect2(r.position, Vector2(r.size.x, vis)), Rect2(0, 0, tt.x, tt.y * vis / r.size.y),
					Color(1.6, 1.6, 1.6) if a.morto >= 0.0 else Color.WHITE)
	for i in range(de, ate):  # o monte fica na frente e esconde a base
		var p: Vector2 = TOCAS[i]
		var larg := 104.0 if de == 0 else 122.0
		var pts := PackedVector2Array()
		for k in 21:
			var ang := PI + PI * k / 20.0
			pts.append(p + Vector2(cos(ang) * larg, 74 + sin(ang) * (74 + 6 * sin(k * 1.7 + i))))
		c.draw_colored_polygon(pts, Color("#f7fbff"))
		c.draw_polyline(pts, Color("#8fb3e6"), 4.0)
		# base reta: o chão da fileira cobre o resto
		c.draw_circle(p + Vector2(-larg * 0.35, 34), 9, Color("#dbe9fb"))
		c.draw_circle(p + Vector2(larg * 0.3, 48), 7, Color("#dbe9fb"))


func _placar(c: Control, fonte: Font) -> void:
	c.draw_style_box(Tema.caixa(Color(Festas.cor("painel"), 0.88), 18, Festas.cor("destaque"), 2, 0), Rect2(24, 18, 250, 74))
	c.draw_string(fonte, Vector2(24, 66), "%d" % pontos, HORIZONTAL_ALIGNMENT_CENTER, 250, 42, Color("#ffe08a"))
	c.draw_style_box(Tema.caixa(Color(Festas.cor("painel"), 0.88), 18, Festas.cor("destaque"), 2, 0), Rect2(1006, 18, 250, 74))
	c.draw_string(fonte, Vector2(1006, 66), "%d s" % ceili(tempo), HORIZONTAL_ALIGNMENT_CENTER, 250, 42, Color("#ff8a8a") if tempo < 6.0 else Color.WHITE)
	if combo >= 3:
		c.draw_string_outline(fonte, Vector2(440, 74), "Combo ×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, 400, 36, 10, Color("#142454"))
		c.draw_string(fonte, Vector2(440, 74), "Combo ×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, 400, 36, Color("#ffd24a"))
	var f := clampf(tempo / _duracao(), 0.0, 1.0)
	c.draw_rect(Rect2(300, 26, 680, 10), Color("#101d42", 0.8))
	c.draw_rect(Rect2(300, 26, 680 * f, 10), Festas.cor("destaque") if f > 0.2 else Color("#ff8a8a"))
