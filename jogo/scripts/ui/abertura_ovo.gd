class_name AberturaOvo
extends Control
## A cena do ovo chocando: o ovo balança em três sustos, cada um abrindo mais rachaduras de luz, estoura em
## cacos e a criatura aparece com a raridade, os fragmentos e o selo de nova. O Ovo Lendário demora mais, e
## se sair uma lendária a tela fica dourada antes. A criatura já foi entregue: pular não perde nada.

signal terminou

const C := Vector2(640, 330)
var resultado: Dictionary = {}  # de Ovos.chocar
var pronto := false  # testes: a criatura já apareceu
var _t := 0.0
var _abre := 3.0
var _sustos: Array = []
var _parts: Array = []  # [pos, vel, vida, tam, cor, giro]
var _rng := RandomNumberGenerator.new()
var _cor := Color.WHITE
var _cor_sai := Color.WHITE
var _tremor := 0.0
var _ovo: DesenhoOvo
var _raro := 0
const CORES := {"comum": "#cfd6e4", "incomum": "#6fdc8c", "rara": "#5a9dff", "epica": "#c07cff", "lendaria": "#ffc83d", "mitica": "#ff5d7a", "suprema": "#ff7ad9"}
const NOMES := {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "epica": "Épica", "lendaria": "LENDÁRIA", "mitica": "MÍTICA", "suprema": "SUPREMA"}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.obter()
	_rng.randomize()
	Som.entrar(self, "")
	var m: Mistico = resultado.mistico
	_cor = Color(String(Ovos.info(String(resultado.raridade)).cor))
	_cor_sai = Color(String(CORES.get(m.raridade, "#ffffff")))
	_raro = maxi(0, ["comum", "incomum", "rara", "epica", "lendaria", "mitica", "suprema"].find(m.raridade))
	_abre = {"comum": 1.6, "incomum": 1.9, "rara": 2.4, "epica": 3.0, "cintilante": 3.2, "lendaria": 3.8}.get(String(resultado.raridade), 2.4)
	if not Config.animacoes_completas():
		_abre *= 0.45
	_sustos = [_abre * 0.22, _abre * 0.48, _abre * 0.72]
	_ovo = DesenhoOvo.new()
	_ovo.raridade = String(resultado.raridade)
	_ovo.size = Vector2(300, 300)
	_ovo.position = C - Vector2(150, 150)
	_ovo.pivot_offset = Vector2(150, 280)
	add_child(_ovo)
	_linha("O %s está chocando!" % resultado.get("nome", Ovos.info(String(resultado.raridade)).nome), 30, _cor.lightened(0.3), 60).set_meta("some", true)
	if _raro >= 3:
		Som.efeito("suspense", -3.0, clampf(2.6 / _abre, 0.7, 1.5), 0.0)


func _linha(s: String, tam: int, c: Color, y: float) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(1280, tam + 14)
	l.pivot_offset = Vector2(640, tam * 0.5)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _estourar() -> void:
	pronto = true
	_t = maxf(_t, _abre)
	_abre = _t
	_sustos = []
	_ovo.visible = false
	for n in get_children():
		if n.has_meta("some"):
			n.queue_free()
	var m: Mistico = resultado.mistico
	_tremor = 10.0 + 5.0 * _raro
	for i in 26:  # cacos da casca
		_parts.append([C + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-90, 90)), Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(200, 620) + Vector2(0, -160), _rng.randf_range(0.8, 1.5), _rng.randf_range(9, 20), _cor.lerp(Color.WHITE, _rng.randf() * 0.4), _rng.randf_range(-9, 9)])
	for i in 30 + _raro * 16:
		_parts.append([C, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(120, 520 + 60 * _raro), _rng.randf_range(0.7, 1.7), _rng.randf_range(3, 6), _cor_sai.lerp(Color.WHITE, _rng.randf() * 0.6), 0.0])
	Som.efeito("ovo_chocar")
	Som.efeito("bau_estouro", -8.0 + _raro * 1.5, 1.2 - _raro * 0.05)
	Som.voz_de(m)
	Som.jingle(["revela_incomum", "revela_incomum", "revela_raro", "revela_epico", "revela_lendario", "revela_lendario"][_raro])
	var arte := ArteCriatura.new()
	arte.size = Vector2(520, 460)
	arte.position = C - Vector2(260, 290)
	arte.pivot_offset = Vector2(260, 330)
	arte.scale = Vector2(0.15, 0.15)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arte.de_mistico(m)
	add_child(arte)
	arte.create_tween().tween_property(arte, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var linhas: Array = [_linha(m.nome + (" ★" if m.cintilante else ""), 48, Color.WHITE, 496),
		_linha(String(NOMES.get(m.raridade, "")) + ("  ·  CINTILANTE" if m.cintilante else "") + ("  ·  Nova no Grimório!" if bool(resultado.get("nova", false)) else ""), 24, _cor_sai.lightened(0.15), 554),
		_linha("+%d fragmentos  ·  IV %d/%d/%d" % [int(resultado.fragmentos), int(m.iv.hp), int(m.iv.atk), int(m.iv.def)], 18, Tema.TEXTO_SUAVE, 590)]
	for i in linhas.size():
		linhas[i].modulate.a = 0.0
		linhas[i].create_tween().tween_property(linhas[i], "modulate:a", 1.0, 0.25).set_delay(0.3 + i * 0.18)
	var b := Tema.botao("Continuar", func(): terminou.emit(), true)
	b.position = Vector2(560, 640)
	b.custom_minimum_size = Vector2(160, 46)
	add_child(b)


func acelerar() -> void:
	if not pronto:
		_estourar()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		acelerar()


func _process(dt: float) -> void:
	_t += dt
	if not pronto:
		var k := clampf(_t / _abre, 0.0, 1.0)
		if not _sustos.is_empty() and _t >= float(_sustos[0]):
			_sustos.pop_front()
			_tremor = 9.0
			Som.efeito("bau_tremer", -2.0, 1.3)
			for i in 10:
				_parts.append([C + Vector2(_rng.randf_range(-50, 50), _rng.randf_range(-60, 60)), Vector2(_rng.randf_range(-200, 200), _rng.randf_range(-260, -60)), 0.7, _rng.randf_range(4, 9), _cor, _rng.randf_range(-9, 9)])
		_ovo.prog = 0.6 + 0.14 * (3 - _sustos.size()) if _sustos.size() < 3 else 0.5
		_ovo.scale = Vector2.ONE * (1.0 + 0.14 * k * k)
		if _t >= _abre:
			_estourar()
	_tremor = maxf(0.0, _tremor - dt * 28.0)
	position = Vector2(_rng.randf_range(-_tremor, _tremor), _rng.randf_range(-_tremor, _tremor)) if _tremor > 0.2 else Vector2.ZERO
	for p in _parts:
		p[1] += Vector2(0, 520 if p[5] != 0.0 else 90) * dt
		p[0] += p[1] * dt
		p[2] -= dt
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / _abre, 0.0, 1.0)
	var d := _t - _abre if pronto else 0.0
	draw_rect(Rect2(-40, -40, 1360, 800), Color(0.025, 0.015, 0.06, 0.97))
	# no fim do suspense a luz já denuncia a raridade do que vem
	var cor := _cor.lerp(_cor_sai, smoothstep(0.72, 1.0, k))
	for i in 7:
		draw_circle(C, (130.0 + 90.0 * k + (90.0 + 20.0 * _raro if pronto else 0.0)) * (1.0 - i * 0.13), Color(cor, 0.03 + 0.05 * k * (i + 1) / 7.0))
	var nr := 8 + 3 * _raro
	var comp := minf(d * 1600.0, 520.0 + 60.0 * _raro) if pronto else 420.0 * smoothstep(0.45, 1.0, k)
	if comp > 1.0:
		for i in nr:
			var a := _t * (0.2 + 0.04 * _raro) + TAU * i / nr
			draw_colored_polygon(PackedVector2Array([C, C + Vector2.from_angle(a - 0.08) * comp, C + Vector2.from_angle(a + 0.08) * comp]), Color(cor, (0.08 + 0.02 * _raro) * (1.0 if pronto else k)))
	if pronto and d < 0.9:
		for i in 1 + _raro / 2:
			draw_arc(C, maxf(1.0, (d - i * 0.12) * 1000.0), 0, TAU, 80, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - d / 0.9), 7.0)
	for p in _parts:
		var al := clampf(float(p[2]) * 1.6, 0.0, 1.0)
		if p[5] != 0.0:  # caco de casca
			var s: float = p[3]
			draw_set_transform(p[0], float(p[2]) * float(p[5]))
			draw_colored_polygon(PackedVector2Array([Vector2(-s, -s * 0.4), Vector2(s * 0.2, -s * 0.8), Vector2(s, s * 0.3), Vector2(-s * 0.3, s * 0.7)]), Color(p[4], al))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(p[0], p[3], Color(p[4], al))
	if pronto and d < 0.5:
		draw_rect(Rect2(-40, -40, 1360, 800), Color(cor.lerp(Color.WHITE, 0.7), (0.4 + 0.1 * _raro) * (1.0 - d / 0.5)))
