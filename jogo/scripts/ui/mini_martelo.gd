class_name MiniMartelo
extends Control
## Mini-jogo da Forja: um anel fecha sobre a bigorna e o jogador bate quando ele encosta na marca, três vezes.
## Cada batida certa aumenta a chance de a relíquia sair uma raridade acima. Depois, a relíquia revelada.

signal terminou(acertos: int)
signal acabou

const ALVO := 74.0
const TOLERANCIA := 13.0
const MEIO := Vector2(640, 330)

var jogador: Jogador
var icone := ""
var so_revela := false  # fundir: sem martelo, só a revelação
var acertos := 0
var batidas: Array = []  # true/false de cada batida
var estado := "jogando"  # jogando | revelado
var botoes := {}
var _t := 0.0
var _raio := 170.0
var _faiscas: Array = []
var _tremor := 0.0
var _res := {}
var _peca: Control  # a relíquia em brasa, em cima da bigorna
var _bigorna: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.obter()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # a bigorna é pixel art ampliada
	_peca = Tema.icone_item(icone, 90)
	_peca.size = Vector2(90, 90)
	_peca.position = MEIO - Vector2(45, 78)
	_peca.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_peca.visible = not so_revela
	add_child(_peca)
	if ResourceLoader.exists("res://arte/mapa/obj_int_casa_bigorna_runica.png"):
		_bigorna = load("res://arte/mapa/obj_int_casa_bigorna_runica.png")
	if so_revela:
		estado = "revelado"
		return
	var b := Tema.botao("Bater! [Espaço]", bater, true)
	b.position = Vector2(520, 580)
	b.custom_minimum_size = Vector2(240, 54)
	add_child(b)
	botoes["bater"] = b


func _process(dt: float) -> void:
	_t += dt
	_tremor = maxf(0.0, _tremor - dt * 40.0)
	for f in _faiscas:
		f.v.y += 520.0 * dt
		f.p += f.v * dt
		f.t += dt
	_faiscas = _faiscas.filter(func(f): return f.t < 0.7)
	if estado == "jogando":
		_raio = 170.0 - _t * (95.0 + batidas.size() * 22.0)
		if _t < 0.0:
			_raio = 170.0
		if _raio < ALVO - 34.0:
			_marcar(false)
	queue_redraw()


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]):
		return
	if estado == "jogando":
		get_viewport().set_input_as_handled()
		bater()
	elif not _res.is_empty() and _t > 0.8:
		get_viewport().set_input_as_handled()
		acabou.emit()


func bater() -> void:
	if estado == "jogando" and _t > 0.0:
		_marcar(absf(_raio - ALVO) <= TOLERANCIA)


func _marcar(certo: bool) -> void:
	batidas.append(certo)
	if certo:
		acertos += 1
	Som.efeito("batida_mina", 0.0 if certo else -8.0, 1.0 + 0.12 * acertos if certo else 0.6)
	_tremor = 10.0 if certo else 3.0
	for i in (26 if certo else 7):
		var a := -PI * randf()
		_faiscas.append({"p": MEIO + Vector2(randf_range(-20, 20), 0), "v": Vector2(cos(a), sin(a)) * randf_range(120, 420), "t": 0.0})
	_t = -0.35  # respiro entre as batidas
	if batidas.size() >= 3:
		estado = "revelado"
		botoes.bater.queue_free()
		terminou.emit(acertos)


## A relíquia pronta. Com um respiro de suspense: a luz cresce na cor da raridade e ela aparece.
func mostrar(r: Dictionary) -> void:
	_res = r
	_peca.visible = false
	estado = "revelado"
	_t = 0.0
	var cor := Reliquias.cor(String(r.raridade))
	Som.efeito("suspense", -6.0)
	var ic := Tema.icone_item(Reliquias.icone(String(r.id)), 170)
	ic.position = MEIO - Vector2(85, 125)
	ic.size = Vector2(170, 170)
	ic.pivot_offset = Vector2(85, 85)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ic.scale = Vector2.ZERO
	add_child(ic)
	var tw := ic.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func(): Som.efeito("supremo" if String(r.raridade) == "lendaria" else "conquista"))
	tw.tween_property(ic, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var peca := Reliquias.buscar(jogador, String(r.uid))
	var linhas := [[String(Reliquias.peca(String(r.id)).nome), 32, Tema.OURO], ["%s  ·  %s" % [Reliquias.cfg().raridades[r.raridade].nome, Reliquias.conjunto(String(r.id)).nome], 20, cor],
		[Reliquias.texto_efeito(peca), 18, Tema.TEXTO]]
	if r.get("melhorou", false):
		linhas.append(["As marteladas certas subiram a raridade!", 17, Tema.BOM])
	if int(r.get("aco_volta", 0)) > 0:
		linhas.append(["%s de Aço Negro voltaram dos níveis das três." % Rotina.milhar(int(r.aco_volta)), 16, Color("#9fe3ff")])
	linhas.append(["+%d XP de Forja%s" % [int(r.xp), "  ·  nível %d!" % Oficios.nivel(jogador, "forja") if int(r.subiu) > 0 else ""], 16, Tema.TEXTO_SUAVE])
	var y := 400.0
	for l in linhas:
		var lb := Tema.label(String(l[0]), int(l[1]), l[2], true)
		lb.position = Vector2(0, y)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.size = Vector2(1280, int(l[1]) + 12)
		lb.set_deferred("size", Vector2(1280, int(l[1]) + 12))
		lb.modulate.a = 0.0
		add_child(lb)
		var t2 := lb.create_tween()
		t2.tween_interval(0.95)
		t2.tween_property(lb, "modulate:a", 1.0, 0.25)
		y += int(l[1]) + 13
	var b := Tema.botao("Continuar", func(): acabou.emit(), true)
	b.position = Vector2(540, 610)
	b.custom_minimum_size = Vector2(200, 50)
	add_child(b)
	botoes["continuar"] = b


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.03, 0.08, 0.96))
	var fonte := get_theme_default_font()
	if estado == "revelado" and not _res.is_empty():
		var cor := Reliquias.cor(String(_res.raridade))
		var f := clampf(_t / 0.7, 0.0, 1.0)
		var n: int = 8 + 4 * Reliquias.RARIDADES.find(String(_res.raridade))
		for i in n:
			var a := _t * 0.4 + i * TAU / n
			var d := Vector2(cos(a), sin(a))
			draw_colored_polygon(PackedVector2Array([MEIO - Vector2(0, 40), MEIO - Vector2(0, 40) + d.rotated(-0.08) * 330 * f, MEIO - Vector2(0, 40) + d.rotated(0.08) * 330 * f]), Color(cor, 0.16))
		draw_circle(MEIO - Vector2(0, 40), 20 + 130 * f, Color(cor, 0.12))
		if _t > 0.7 and _t < 1.05:
			draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, 0.6 * (1.0 - (_t - 0.7) / 0.35)))
		return
	var tr := Vector2(randf_range(-_tremor, _tremor), randf_range(-_tremor, _tremor)) * 0.6
	draw_circle(MEIO, 260, Color(1.0, 0.5, 0.2, 0.05))
	draw_string(fonte, Vector2(0, 78), "Bata no ritmo", HORIZONTAL_ALIGNMENT_CENTER, 1280, 32, Tema.OURO)
	draw_string(fonte, Vector2(0, 112), "Martele quando o anel encostar na marca dourada.", HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Tema.TEXTO)
	if _bigorna:
		var tam := Vector2(_bigorna.get_size()) * 9.0
		draw_texture_rect(_bigorna, Rect2(MEIO + tr + Vector2(-tam.x / 2.0, -6), tam), false)
	var quente := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
	_peca.position = MEIO + tr - Vector2(45, 78)
	_peca.modulate = Color(1.0, 0.62 + 0.2 * quente, 0.42 + 0.2 * quente)
	draw_arc(MEIO - Vector2(0, 32), ALVO, 0, TAU, 64, Color("#ffd34d"), 6.0, true)
	if _t > 0.0:
		var certo := absf(_raio - ALVO) <= TOLERANCIA
		draw_arc(MEIO - Vector2(0, 32), maxf(4.0, _raio), 0, TAU, 72, Color.WHITE if certo else Color("#ff8a4d"), 5.0, true)
	for f in _faiscas:
		draw_rect(Rect2(f.p, Vector2(5, 5)), Color(1.0, 0.75 - 0.4 * f.t, 0.25, 1.0 - f.t / 0.7))
	for i in 3:
		var c := Color("#3d3358")
		if i < batidas.size():
			c = Tema.OURO if batidas[i] else Tema.RUIM
		draw_circle(Vector2(592 + i * 48, 150), 13, Color("#0a0714"))
		draw_circle(Vector2(592 + i * 48, 150), 10, c)
