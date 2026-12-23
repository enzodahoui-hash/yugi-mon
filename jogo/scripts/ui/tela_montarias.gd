class_name TelaMontarias
extends Control
## Estábulo de montarias: comprar com Lumes e escolher qual usar.

signal mudou

var jogador: Jogador
var em_terra := true  # sobre a água não dá para trocar por uma que não flutua
var botoes := {}  # testes
var _msg := ""
var _festa: Control = null  # a cena de quando a lendária é comprada
var _ruim := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal") and c != _festa:
			c.queue_free()
	botoes = {}
	var cor := Color("#dca23a")
	PecasGinasio.fundo(self, cor)
	PecasGinasio.texto(self, "Montarias", 36, Tema.OURO, Rect2(40, 20, 600, 48), 0, true)
	PecasGinasio.texto(self, "Valem ao ar livre. Monte e desça com o botão Montar ou a tecla Shift.", 17, Tema.TEXTO_SUAVE, Rect2(42, 70, 760, 28))
	var pl := PecasGinasio.painel(self, Rect2(880, 22, 360, 66), Color("#1d1430"), cor, 2)
	PecasGinasio.figura(pl, "res://arte/itens/lume.png", Rect2(12, 5, 56, 56))
	PecasGinasio.texto(pl, "%d Lumes" % Ginasios.lumes(jogador), 24, Color("#ffe27a"), Rect2(80, 6, 270, 32), 0, true)
	PecasGinasio.texto(pl, "Ganhe defendendo torres", 15, Tema.TEXTO_SUAVE, Rect2(80, 38, 270, 22))
	var e := Montarias.estado(jogador)
	var i := 0
	for id in Montarias.cfg().ordem:
		var inf := Montarias.info(id)
		var tem := Montarias.tem(jogador, id)
		var usa: bool = tem and String(e.usa) == id
		var p := PecasGinasio.painel(self, Rect2(40 + i * 303, 112, 291, 500), Color("#1d1430").lerp(cor, 0.16 if usa else 0.04), Tema.OURO if usa else (Color("#8d7ab8") if tem else Color("#4a3a6e")), 4 if usa else 2, 18)
		var f := PecasGinasio.painel(p, Rect2(16, 16, 259, 190), Color("#2c2046"), Color(1, 1, 1, 0.12), 1)
		var lenda: bool = inf.get("lendaria", false)
		var v := Vitrine.new()  # todas aparecem em movimento
		v.size = f.size
		v.arte = {"vassoura": "vassoura_%d", "tapete": "tapete_lado_%d"}.get(id, id + "_lado")
		v.raios = lenda
		v.voa = inf.flutua
		v.clip_contents = true
		f.add_child(v)
		PecasGinasio.texto(p, String(inf.nome), 22, Tema.OURO if usa else Color.WHITE, Rect2(8, 214, 275, 32), 1, true)
		PecasGinasio.texto(p, "Velocidade ×%s%s" % [str(inf.vel).replace(".", ","), "  ·  flutua" if inf.flutua else ""], 16, Color("#8fe3ff"), Rect2(8, 246, 275, 26), 1)
		PecasGinasio.texto(p, String(inf.texto), 15, Tema.TEXTO, Rect2(18, 268 if lenda else 280, 255, 110), 1)
		if lenda and not tem:
			var y := 337
			for x in Montarias.provas(jogador, id):
				PecasGinasio.texto(p, x.texto, 13, Color("#b8ffb0") if x.ok else Tema.TEXTO_SUAVE, Rect2(16, y, 206, 20), 0)
				PecasGinasio.texto(p, "✓" if x.ok else "%d/%d" % [x.tem, x.meta], 13, Color("#b8ffb0") if x.ok else Color("#ffcf7a"), Rect2(216, y, 60, 20), 2, true)
				y += 17
		if not tem:
			var l := PecasGinasio.painel(p, Rect2(76, 407 if lenda else 394, 140, 32 if lenda else 36), Color(0, 0, 0, 0.35), cor, 1, 18)
			PecasGinasio.figura(l, "res://arte/itens/lume.png", Rect2(12, 4, 28, 28))
			PecasGinasio.texto(l, str(int(inf.preco)), 19, Color("#ffe27a"), Rect2(46, 5, 84, 26), 0, true)
		var t := "Descer" if usa and e.montado else ("Montar" if tem else "Comprar")
		var b := PecasGinasio.botao(p, t, Rect2(45, 441 if lenda and not tem else 438, 201, 40 if lenda and not tem else 48), _acao.bind(id), not tem or not usa, 18)
		if not tem and Ginasios.lumes(jogador) < int(inf.preco):
			b.disabled = true
			b.text = "Faltam %d" % (int(inf.preco) - Ginasios.lumes(jogador))
		elif not tem and not Montarias.provada(jogador, id):
			b.disabled = true
			b.text = "Faltam provas"
		botoes[id] = b
		i += 1
	PecasGinasio.texto(self, _msg if _msg != "" else "Montado, cada casa conta um pouco menos para os ovos, mas você anda bem mais: no fim eles chocam antes.", 16, (Color("#ffb0a8") if _ruim else Color("#b8ffb0")) if _msg != "" else Tema.TEXTO_SUAVE, Rect2(40, 630, 1050, 50))
	if _festa:
		move_child(_festa, -1)
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _acao(id: String) -> void:
	var e := Montarias.estado(jogador)
	var inf := Montarias.info(id)
	_ruim = false
	if not em_terra and (e.usa == id and e.montado or not inf.flutua):
		_msg = "Vá até terra firme primeiro."
		_ruim = true
	elif not Montarias.tem(jogador, id):
		var r := Montarias.comprar(jogador, id)
		_ruim = r != ""
		_msg = r if _ruim else "%s é sua! Já está pronta para você montar." % inf.nome
		if not _ruim:
			Som.jingle("conquista_jingle")
			if inf.get("lendaria", false):
				_celebrar(inf)
	elif e.usa == id and e.montado:
		e.montado = false
		_msg = "Você desceu."
	else:
		Montarias.escolher(jogador, id)
		_msg = "Você está usando: %s." % inf.nome
		Som.efeito("ui_clique")
	if _ruim:
		Som.efeito("ui_erro")
	else:
		mudou.emit()
	_montar.call_deferred()


## A cena do troféu: a vassoura cruza a tela, para no centro e brilha. Toque ou Enter fecha.
func _celebrar(inf: Dictionary) -> void:
	_festa = Control.new()
	_festa.size = Vector2(1280, 720)
	_festa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_festa)
	var preto := ColorRect.new()
	preto.color = Color(0.03, 0.02, 0.09)
	preto.size = _festa.size
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_festa.add_child(preto)
	var v := Vitrine.new()
	v.size = _festa.size
	v.esc = 3.0
	v.entrada = 0.0
	_festa.add_child(v)
	PecasGinasio.texto(_festa, String(inf.nome).to_upper(), 58, Tema.OURO, Rect2(0, 70, 1280, 80), 1, true)
	PecasGinasio.texto(_festa, "O troféu mais raro dos reinos agora é seu.", 22, Color("#cfe9ff"), Rect2(0, 146, 1280, 36), 1)
	PecasGinasio.botao(_festa, "Voar!", Rect2(530, 610, 220, 60), func():
		if _festa:
			_festa.queue_free()
			_festa = null, true, 24)


## A montaria voando na vitrine: o céu passa e a arte ondula. A lendária ainda ganha raios girando.
class Vitrine extends Control:
	var esc := 1.0
	var arte := "vassoura_%d"
	var raios := true
	var voa := true
	var entrada := 1.0  # 0 = ainda fora da tela
	var _t := 0.0
	var _q: Array[Texture2D] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if "%d" in arte:
			for i in 4:
				_q.append(load("res://arte/mapa/montaria_%s.png" % (arte % i)))
			return
		var folha: Texture2D = load("res://arte/mapa/montaria_%s.png" % arte)
		for i in range(4, 10):  # os quadros da corrida
			var a := AtlasTexture.new()
			a.atlas = folha
			a.region = Rect2(i * folha.get_width() / 10.0, 0, folha.get_width() / 10.0, folha.get_height())
			_q.append(a)

	func _process(dt: float) -> void:
		_t += dt
		entrada = minf(1.0, entrada + dt / 1.1)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var raio := size.length() * 0.6
		for i in 12 if raios else 0:
			var a := _t * 0.18 + i * TAU / 12.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * raio, c + Vector2.from_angle(a + 0.24) * raio]), Color(0.42, 0.62, 1.0, 0.10 * entrada))
		for i in 26:  # o céu corre para trás
			var v := 40.0 + (i * 37) % 90
			var x := fposmod(i * 97.0 + _t * v * esc, size.x + 40.0) - 20.0
			var y := fposmod(i * 61.0, size.y)
			draw_line(Vector2(x, y), Vector2(x + v * 0.16 * esc, y), Color(0.75, 0.9, 1.0, 0.25 + 0.35 * absf(sin(_t * 2.0 + i))), 1.0 * esc)
		var tam := _q[0].get_size() * esc
		var e := 1.0 - pow(1.0 - entrada, 3.0)
		var p := c + Vector2(lerpf(size.x, 0.0, e), sin(_t * 2.2) * 5.0 * esc if voa else 14.0)
		draw_set_transform(p, -0.10 + sin(_t * 1.4) * 0.03 if voa else 0.0)
		draw_texture_rect(_q[int(_t * (9.0 if voa else 12.0)) % _q.size()], Rect2(-tam / 2.0, tam), false)
		draw_set_transform(Vector2.ZERO)
		if entrada < 1.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.95, 1.0, 0.5 * sin(entrada * PI)))
