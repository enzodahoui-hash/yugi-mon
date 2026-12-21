class_name AberturaBau
extends Control
## Abertura cinematográfica do Baú Espiritual. Quanto mais raro o espírito, maior o espetáculo:
## o baú treme mais e por mais tempo, o clarão é mais forte, a tela treme, raios giram, partículas
## explodem, o espírito surge em silhueta antes da cor e o título da raridade entra grande.
## Clique antes do fim pula para o resultado; depois, "Continuar" fecha.

signal terminou

var resultado: Dictionary = {}
var t := 0.0
var nivel := 0  # 0 sem espírito, 1 incomum, 2 raro, 3 épico, 4 lendário
var cor := Color.WHITE
var cor_bau := Color("#9a8cff")
var t_estouro := 1.4
var t_fim := 3.0
var _parts: Array = []  # [pos, vel, vida, tam, cor]
var _bau: TextureRect
var _arte: TextureRect
var _titulo: Label
var _nome: Label
var _sub: Label
var _loot: VBoxContainer
var _btn: Button
var _rng := RandomNumberGenerator.new()
var _estourou := false
var _pulou := false
var _prox_tremida := 0.0
const C := Vector2(640, 330)
const NIVEIS := {"": 0, "incomum": 1, "raro": 2, "epico": 3, "lendario": 4}
const TITULOS := {0: "Baú aberto!", 1: "Espírito Incomum!", 2: "Espírito Raro!", 3: "ESPÍRITO ÉPICO!", 4: "LENDÁRIO!"}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	nivel = int(NIVEIS.get(String(resultado.get("raridade", "")), 0))
	var inf := BausEspirito.info(String(resultado.get("tipo", "bau_espiritual")))
	cor_bau = Color(String(inf.get("cor", "#9a8cff")))
	cor = Color(String(Espiritos.cfg().raridades.get(String(resultado.raridade), {}).get("cor", inf.get("cor", "#ffffff")))) if nivel > 0 else cor_bau
	if not Config.animacoes_completas():
		t_estouro = 0.5
		t_fim = 1.2
	else:
		t_estouro = 1.1 + 0.45 * nivel + (0.8 if nivel >= 4 else 0.0)  # o lendário segura mais
		t_fim = t_estouro + 1.6 + 0.5 * nivel
	Som.entrar(self, "")  # silêncio: só o baú, a tensão e a revelação
	if nivel >= 2 and Config.animacoes_completas():
		Som.efeito("suspense", 0.0, clampf(2.6 / t_estouro, 0.7, 1.4), 0.0)
	_bau = TextureRect.new()
	var p := "res://arte/itens/%s.png" % String(resultado.get("tipo", "bau_espiritual"))
	_bau.texture = load(p) if ResourceLoader.exists(p) else null
	_bau.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bau.size = Vector2(200, 200)
	_bau.pivot_offset = Vector2(100, 100)
	_bau.position = C - Vector2(100, 100)
	_bau.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_bau)
	_arte = TextureRect.new()
	_arte.texture = TelaEspiritos.arte(String(resultado.espirito)) if String(resultado.espirito) != "" else null
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var lado := 260.0 + 30.0 * nivel
	_arte.size = Vector2(lado, lado)
	_arte.pivot_offset = _arte.size * 0.5
	_arte.position = C - _arte.size * 0.5 - Vector2(0, 20)
	_arte.scale = Vector2.ZERO
	add_child(_arte)
	_titulo = _texto(TITULOS[nivel], 30 + 8 * nivel, cor if nivel > 0 else Tema.OURO, 70)
	var nome := ""
	if String(resultado.espirito) != "":
		var d := Espiritos.dados(String(resultado.espirito))
		nome = String(d.get("nome", "")) + ("   ·   NOVO!" if resultado.get("novo", false) else "   ·   repetido, virou Pó Espiritual")
	else:
		nome = String(inf.get("nome", "Baú Espiritual"))
	_nome = _texto(nome, 22, Tema.TEXTO, 540)
	_sub = _texto("", 15, Tema.TEXTO_SUAVE, 572)
	_loot = VBoxContainer.new()
	_loot.add_theme_constant_override("separation", 4)
	_loot.position = Vector2(1280 - 330, 420)
	_loot.size = Vector2(300, 140)
	_loot.modulate.a = 0.0
	add_child(_loot)
	for linha in [["essencia_arcana", "+%d Essência Arcana" % int(resultado.get("essencia", 0))],
			["po_espiritual", "+%d Pó Espiritual" % int(resultado.get("po", 0))],
			["aco_negro", "+%d Aço Negro" % int(resultado.get("aco", 0))]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(Tema.icone_item(linha[0], 32))
		h.add_child(Tema.label(linha[1], 19, Tema.TEXTO, true))
		h.modulate.a = 0.0
		_loot.add_child(h)
	_btn = Tema.botao("Continuar", func(): terminou.emit())
	_btn.position = Vector2(560, 640)
	_btn.size = Vector2(160, 46)
	_btn.visible = false
	add_child(_btn)


func _texto(s: String, tam: int, c: Color, y: float) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, tam + 16)
	l.position = Vector2(0, y)
	l.pivot_offset = Vector2(640, (tam + 16) * 0.5)
	l.modulate.a = 0.0
	add_child(l)
	return l


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and t < t_fim:
		_pulou = true
		t = t_fim  # pula para o resultado


func _unhandled_input(ev: InputEvent) -> void:
	if t >= t_fim and ev.is_action_pressed("ui_cancel"):
		terminou.emit()


func _process(dt: float) -> void:
	t += dt
	var antes := t - dt
	if not _estourou and t >= t_estouro:
		_estourou = true
		_estouro()
	# ---------------- antes do estouro: o baú treme cada vez mais
	var k := clampf(t / t_estouro, 0.0, 1.0)
	if t < t_estouro:
		if t >= _prox_tremida:  # as tremidas vão ficando mais rápidas
			_prox_tremida = t + lerpf(0.42, 0.2, k)
			Som.efeito("bau_tremer", -6.0 + 6.0 * k, 0.9 + 0.3 * k)
		var amp := (2.0 + 3.0 * nivel) * k * k
		_bau.position = C - Vector2(100, 100) + Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))
		_bau.rotation = sin(t * (18.0 + 6.0 * nivel)) * 0.06 * k * (1 + nivel * 0.3)
		_bau.scale = Vector2.ONE * (1.0 + 0.08 * k + (0.06 * sin(t * 9.0) * k if nivel >= 4 else 0.0))
		if nivel >= 1 and _rng.randf() < 0.25 + 0.15 * nivel:  # faíscas sugadas para o baú
			var a := _rng.randf() * TAU
			var pos := C + Vector2.from_angle(a) * _rng.randf_range(220, 380)
			_parts.append([pos, (C - pos) * 1.4, 0.7, _rng.randf_range(2, 4), _cor_pre(k)])
	else:
		# depois: o baú cai e some, o espírito sobe
		var d := t - t_estouro
		_bau.rotation = 0.0
		if String(resultado.espirito) != "":  # com espírito: o baú cai e some, ele sobe
			_bau.position = C - Vector2(100, 100) + Vector2(0, minf(d * 260.0, 260.0))
			_bau.modulate.a = clampf(1.0 - d * 2.5, 0.0, 1.0)
		else:  # sem espírito: o baú fica aberto no centro, pulsando
			_bau.position = C - Vector2(100, 100) + Vector2(0, sin(t * 2.0) * 6.0)
			_bau.scale = Vector2.ONE * (1.12 + 0.03 * sin(t * 3.0))
		if String(resultado.espirito) != "":
			var s := _curva_pulo(clampf(d / 0.55, 0.0, 1.0))
			_arte.scale = Vector2.ONE * s
			_arte.position.y = C.y - _arte.size.y * 0.5 - 20 + sin(t * 1.8) * 8.0
			var silhueta := 0.15 + 0.25 * maxi(0, nivel - 2)  # épico e lendário: silhueta antes da cor
			var c := clampf((d - silhueta) / 0.35, 0.0, 1.0)
			_arte.modulate = Color(c, c, c, 1.0) if d < silhueta + 0.35 else Color.WHITE
			if nivel >= 3 and antes - t_estouro < silhueta + 0.35 and d >= silhueta + 0.35:
				_estouro(0.6)  # segundo estouro na revelação
		_titulo.modulate.a = clampf((d - 0.35) * 3.0, 0.0, 1.0)
		var e := clampf((d - 0.35) / 0.4, 0.0, 1.0)
		_titulo.scale = Vector2.ONE * lerpf(2.2 if nivel >= 3 else 1.5, 1.0, _suave(e)) * (1.0 + (0.04 * sin(t * 6.0) if nivel >= 3 else 0.0))
		_nome.modulate.a = clampf((d - 0.8) * 3.0, 0.0, 1.0)
		_loot.modulate.a = clampf((d - 1.0) * 3.0, 0.0, 1.0)
		for i in _loot.get_child_count():
			_loot.get_child(i).modulate.a = clampf((d - 1.0 - 0.25 * i) * 4.0, 0.0, 1.0)
		if nivel >= 4 and _rng.randf() < 0.6:  # chuva dourada do lendário
			_parts.append([Vector2(_rng.randf_range(0, 1280), -10), Vector2(_rng.randf_range(-20, 20), _rng.randf_range(120, 260)), 3.0, _rng.randf_range(2, 4), Color(cor, 0.9)])
	# tremor da tela logo depois do estouro
	var dt_e := t - t_estouro
	if dt_e >= 0.0 and dt_e < 0.5 + 0.15 * nivel:
		var amp_t := (3.0 + 5.0 * nivel) * (1.0 - dt_e / (0.5 + 0.15 * nivel))
		position = Vector2(_rng.randf_range(-amp_t, amp_t), _rng.randf_range(-amp_t, amp_t))
	else:
		position = Vector2.ZERO
	if t >= t_fim and not _btn.visible:
		_btn.visible = true
		if _pulou:
			for p in _parts:
				p[2] = minf(p[2], 0.3)
	# partículas
	for p in _parts:
		p[1] += Vector2(0, 160) * dt if p[2] < 2.5 else Vector2.ZERO
		p[0] += p[1] * dt
		p[2] -= dt
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	queue_redraw()


func _cor_pre(k: float) -> Color:
	# o lendário "engana": começa na cor do baú e só no fim vira dourado
	if nivel >= 4:
		return cor_bau.lerp(cor, clampf((k - 0.6) / 0.4, 0.0, 1.0))
	return cor_bau.lerp(cor, k)


func _estouro(forca := 1.0) -> void:
	Som.efeito("bau_estouro", -6.0 + nivel * 2.0 if forca >= 1.0 else -4.0, 1.1 - nivel * 0.07)
	if forca >= 1.0:
		var j: String = {1: "revela_incomum", 2: "revela_raro", 3: "revela_epico", 4: "revela_lendario"}.get(nivel, "")
		if j != "":
			Som.jingle(j)
		else:
			Som.efeito("bau_abrir")
	var n := int((24 + 34 * nivel) * forca)
	for i in n:
		var a := _rng.randf() * TAU
		var v := Vector2.from_angle(a) * _rng.randf_range(160, 420 + 120 * nivel)
		var c := cor.lerp(Color.WHITE, _rng.randf() * 0.5)
		_parts.append([C, v, _rng.randf_range(0.6, 1.4 + 0.2 * nivel), _rng.randf_range(2.5, 5.5), c])


func _curva_pulo(x: float) -> float:
	# 0 → 1,15 → 1
	if x < 0.7:
		return _suave(x / 0.7) * 1.15
	return lerpf(1.15, 1.0, (x - 0.7) / 0.3)


func _suave(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3)


func _draw() -> void:
	var k := clampf(t / t_estouro, 0.0, 1.0)
	var d := t - t_estouro
	# fundo escuro; o lendário pulsa como batida de coração antes de estourar
	var escuro := 0.9 + (0.1 * absf(sin(t * 5.0)) * k if nivel >= 4 and d < 0.0 else 0.0)
	draw_rect(Rect2(-40, -40, 1360, 800), Color(0.02, 0.01, 0.05, escuro))
	var c_aura := _cor_pre(k) if d < 0.0 else cor
	# aura atrás do baú
	var raio := 70.0 + 90.0 * k + (40.0 * nivel if d >= 0.0 else 0.0)
	for i in 6:
		draw_circle(C, raio * (1.0 - i * 0.14), Color(c_aura, 0.05 + 0.02 * i))
	# raios girando
	if d >= 0.0:
		var nr := 8 + 4 * nivel
		var comp := minf(d * 900.0, 420.0 + 120.0 * nivel)
		var gira := t * (0.35 + 0.1 * nivel)
		for i in nr:
			var a := gira + TAU * i / nr
			var w := 0.05 + 0.015 * nivel
			var pts := PackedVector2Array([C, C + Vector2.from_angle(a - w) * comp, C + Vector2.from_angle(a + w) * comp])
			draw_colored_polygon(pts, Color(cor, 0.16 + 0.04 * nivel))
		# ondas de choque
		for onda in ([0.0, 0.35] if nivel >= 3 else [0.0]):
			var dd: float = d - onda
			if dd > 0.0 and dd < 0.9:
				draw_arc(C, dd * (700.0 + 200.0 * nivel), 0, TAU, 96, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - dd / 0.9), 6.0 + 2.0 * nivel)
	# partículas
	for p in _parts:
		draw_circle(p[0], p[3], Color(p[4], clampf(p[2], 0.0, 1.0)))
	# clarão do estouro
	if d >= 0.0 and d < 0.6:
		draw_rect(Rect2(-40, -40, 1360, 800), Color(cor.lerp(Color.WHITE, 0.7), (0.35 + 0.15 * nivel) * (1.0 - d / 0.6)))
