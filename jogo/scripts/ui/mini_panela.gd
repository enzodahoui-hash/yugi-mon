class_name MiniPanela
extends Control
## Mini-jogo da Cozinha: o ponteiro corre pela barra e o jogador para no ponto certo (faixa dourada = o prato
## mais forte que o fogão permite). Em 5 segundos o prato fica pronto sozinho. Depois, o prato servido.

signal parou(estrelas: int)
signal acabou

const BARRA := Rect2(360, 470, 560, 34)

var jogador: Jogador
var rng: RandomNumberGenerator
var icone := ""
var nome := ""
var centro := 0.5
var ponteiro := 0.0
var estado := "jogando"  # jogando | servido
var botoes := {}
var _t := 0.0
var _estrelas := 1
var _res := {}
var _fumaca: Array = []
var _panela: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.obter()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # o fogão é pixel art ampliada
	centro = rng.randf_range(0.28, 0.8)
	var tp := "res://arte/mapa/obj_int_casa_fogao_arcano.png"
	if ResourceLoader.exists(tp):
		_panela = load(tp)
	var b := Tema.botao("Tirar do fogo! [Espaço]", parar, true)
	b.position = Vector2(500, 560)
	b.custom_minimum_size = Vector2(280, 54)
	add_child(b)
	botoes["parar"] = b


func _process(dt: float) -> void:
	_t += dt
	if estado == "jogando":
		ponteiro = pingpong(_t * 0.62 + _t * _t * 0.025, 1.0)
		if _t >= float(Cozinha.cfg().segundos):
			parar()
	if rng.randf() < dt * 14.0:
		_fumaca.append({"p": Vector2(640 + rng.randf_range(-46, 46), 250), "v": rng.randf_range(40, 80), "t": 0.0, "f": rng.randf() * TAU})
	for f in _fumaca:
		f.t += dt
	_fumaca = _fumaca.filter(func(f): return f.t < 1.6)
	queue_redraw()


func _input(ev: InputEvent) -> void:
	if estado == "jogando" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		parar()
	elif estado == "servido" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E] and _t > 0.6:
		get_viewport().set_input_as_handled()
		acabou.emit()


func parar() -> void:
	if estado != "jogando":
		return
	estado = "servido"
	_estrelas = Cozinha.estrelas(jogador, ponteiro, centro)
	parou.emit(_estrelas)


## O prato servido: estrelas caindo uma a uma, efeito, XP e receitas novas.
func mostrar(r: Dictionary) -> void:
	_res = r
	_t = 0.0
	botoes.parar.queue_free()
	var rc := Cozinha.receita(String(r.id))
	var topo: bool = int(r.q) == Cozinha.max_estrelas(jogador)
	Som.efeito("conquista" if topo else "recompensa")
	var ic := Tema.icone_item(Cozinha.icone(String(r.id)), 190)
	ic.position = Vector2(545, 150)
	ic.size = Vector2(190, 190)
	ic.pivot_offset = Vector2(95, 95)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ic.scale = Vector2.ZERO
	add_child(ic)
	ic.create_tween().tween_property(ic, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in Cozinha.max_estrelas(jogador):
		var e := _txt("★", 46, Tema.OURO if i < int(r.q) else Color("#3d3358"), 348, 60)
		e.position.x = 640 + (i - Cozinha.max_estrelas(jogador) / 2.0) * 60
		e.pivot_offset = Vector2(30, 30)
		if i < int(r.q):
			e.scale = Vector2.ZERO
			var tw := e.create_tween()
			tw.tween_interval(0.35 + i * 0.2)
			tw.tween_property(e, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_txt("%s%s" % [String(rc.nome), "  ×%d" % int(r.porcoes) if int(r.porcoes) > 1 else ""], 30, Tema.OURO, 410, 1280)
	_txt("%s por %s" % [Cozinha.texto_efeito(String(r.id), int(r.q)), Cozinha.texto_duracao(String(r.id), int(r.q))], 18, Tema.TEXTO, 452, 1280)
	var linhas := ["+%d XP de Cozinha%s" % [int(r.xp), "  ·  nível %d!" % Oficios.nivel(jogador, "cozinha") if int(r.subiu) > 0 else ""]]
	if r.get("descobriu", false):
		linhas.append("Você descobriu esta receita!")
	elif r.has("descobriu") and String(r.id) == "sopa":
		linhas.append("Essa mistura não é de nenhuma receita. Tente outra!")
	if not (r.novas as Array).is_empty():
		linhas.append("Receita nova: %s!" % ", ".join((r.novas as Array).map(func(x): return Cozinha.receita(x).nome)))
	for i in linhas.size():
		_txt(linhas[i], 17, Tema.BOM if i > 0 else Tema.TEXTO_SUAVE, 484 + i * 26, 1280)
	var b := Tema.botao("Continuar", func(): acabou.emit(), true)
	b.position = Vector2(540, 590)
	b.custom_minimum_size = Vector2(200, 50)
	add_child(b)
	botoes["continuar"] = b


func _txt(s: String, tam: int, c: Color, y: float, larg: float) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.position = Vector2(0, y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(larg, tam + 14)
	l.set_deferred("size", Vector2(larg, tam + 14))
	add_child(l)
	return l


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.09, 0.95))
	draw_circle(Vector2(640, 260), 250, Color(1.0, 0.55, 0.2, 0.05))
	draw_circle(Vector2(640, 260), 170, Color(1.0, 0.6, 0.25, 0.07))
	var fonte := get_theme_default_font()
	if estado == "servido":
		if not _res.is_empty():
			for i in 14:  # raios girando atrás do prato
				var a := _t * 0.35 + i * TAU / 14.0
				var d := Vector2(cos(a), sin(a))
				draw_colored_polygon(PackedVector2Array([Vector2(640, 245), Vector2(640, 245) + d.rotated(-0.09) * 230, Vector2(640, 245) + d.rotated(0.09) * 230]), Color(1.0, 0.8, 0.35, 0.06 + 0.04 * int(_res.q)))
		return
	draw_string(fonte, Vector2(0, 78), nome, HORIZONTAL_ALIGNMENT_CENTER, 1280, 32, Tema.OURO)
	draw_string(fonte, Vector2(0, 112), "Pare o ponteiro na faixa dourada.", HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Tema.TEXTO)
	if _panela:
		var tam := Vector2(_panela.get_size()) * 7.0
		draw_texture_rect(_panela, Rect2(Vector2(640, 420) - Vector2(tam.x / 2.0, tam.y), tam), false)
	for f in _fumaca:
		var v: float = f.t / 1.6
		draw_circle(Vector2(f.p.x + sin(f.f + f.t * 3.0) * 10.0, f.p.y - f.v * f.t), 7.0 + 12.0 * v, Color(0.9, 0.92, 1.0, 0.22 * (1.0 - v)))
	# barra
	var fx := Cozinha.faixas(jogador)
	draw_rect(BARRA.grow(5), Color("#0a0714"))
	draw_rect(BARRA, Color("#54304a"))
	var x := func(v: float) -> float: return BARRA.position.x + clampf(v, 0.0, 1.0) * BARRA.size.x
	var a0: float = x.call(centro - fx.bom / 2.0)
	var a1: float = x.call(centro + fx.bom / 2.0)
	draw_rect(Rect2(a0, BARRA.position.y, a1 - a0, BARRA.size.y), Color("#d9803a"))
	a0 = x.call(centro - fx.perfeito / 2.0)
	a1 = x.call(centro + fx.perfeito / 2.0)
	draw_rect(Rect2(a0, BARRA.position.y, a1 - a0, BARRA.size.y), Color("#ffd34d"))
	var px: float = x.call(ponteiro)
	draw_rect(Rect2(px - 3, BARRA.position.y - 12, 6, BARRA.size.y + 24), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(px - 11, BARRA.position.y - 24), Vector2(px + 11, BARRA.position.y - 24), Vector2(px, BARRA.position.y - 8)]), Color.WHITE)
	var resta := maxf(0.0, 1.0 - _t / float(Cozinha.cfg().segundos))
	draw_rect(Rect2(BARRA.position.x, BARRA.end.y + 16, BARRA.size.x * resta, 5), Color("#ff9a4d"))
