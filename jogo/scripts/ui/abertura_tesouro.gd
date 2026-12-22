class_name AberturaTesouro
extends Control
## Abertura dos Baús do Tesouro, um por um: o baú cai do alto, treme, a tampa voa, o Aço Negro jorra com o
## contador correndo (e a Sorte Grande batendo na tela), e os prêmios sobem em cartas viradas que se revelam
## da mais comum à mais rara. No fim, um resumo com tudo. Os prêmios já foram entregues antes da animação:
## fechar no meio não perde nada. Clique acelera; "Abrir todos" pula para o resumo.

signal terminou

const C := Vector2(640, 208)
const LADO := 256.0
const CARTA := Vector2(156, 206)

var fila: Array = []  # resultados de Tesouros.abrir, na ordem
var extras: Array = []  # [[item, qtd]] que vieram junto e não são baú (ovo, baú espiritual...)
var titulo := ""
var atual := -1
var revelado := false  # testes: as cartas do baú atual já viraram
var no_resumo := false  # testes
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _agenda: Array = []  # [tempo, Callable] do baú atual
var _parts: Array = []  # [pos, vel, vida, tam, cor, aço?]
var _cor := Color.WHITE
var _tier := 0
var _abriu_em := -1.0
var _t_abre := 1.0
var _palco: Control
var _caixa: TextureRect
var _tampa: TextureRect
var _inteiro: TextureRect
var _num: Label
var _sorte: Label
var _cartas: Array = []
var _barra: HBoxContainer
var _aco_de := 0.0
var _aco_ate := 0.0
var _aco_t0 := -1.0
var _aco_dur := 0.8
var _tremor := 0.0
var _ic_aco: Texture2D
var _brilho_raro := Color.TRANSPARENT  # clarão da carta épica ou lendária
var _brilho_t := 99.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_ic_aco = load("res://arte/itens/aco_negro.png")
	Som.entrar(self, "")
	if fila.is_empty():
		mostrar_resumo()
	else:
		proximo()


func _tex(nome: String, lado: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://arte/itens/%s.png" % nome)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.size = Vector2(lado, lado)
	r.pivot_offset = r.size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _texto(s: String, tam: int, c: Color, y: float, pai: Control) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, tam + 18)
	l.position = Vector2(0, y)
	l.pivot_offset = Vector2(640, (tam + 18) * 0.5)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	pai.add_child(l)
	return l


# ---------------------------------------------------------------- um baú

func proximo() -> void:
	atual += 1
	if atual >= fila.size():
		mostrar_resumo()
		return
	if is_instance_valid(_palco):
		_palco.queue_free()
	_t = 0.0
	_abriu_em = -1.0
	_aco_t0 = -1.0
	_agenda = []
	_cartas = []
	_brilho_t = 99.0
	revelado = false
	var r: Dictionary = fila[atual]
	var inf := Tesouros.info(String(r.tipo))
	_cor = Color(String(inf.cor))
	_tier = Tesouros.ORDEM.find(String(r.tipo))
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_palco)
	_caixa = _tex(String(r.tipo) + "_caixa", LADO)
	_tampa = _tex(String(r.tipo) + "_tampa", LADO)
	_inteiro = _tex(String(r.tipo), LADO)
	for x in [_caixa, _tampa, _inteiro]:
		x.position = C - Vector2(LADO, LADO) * 0.5
		_palco.add_child(x)
	_caixa.visible = false
	_tampa.visible = false
	_texto(titulo if titulo != "" else "Baús do Tesouro", 18, Tema.TEXTO_SUAVE, 10, _palco)
	var nome := String(inf.nome) + ("   ·   %d de %d" % [atual + 1, fila.size()] if fila.size() > 1 else "")
	_texto(nome, 28, _cor.lightened(0.25), 34, _palco)
	_num = _texto("", 44, Color("#bdeeff"), 366, _palco)
	_num.modulate.a = 0.0
	_sorte = _texto("", 50, Tema.OURO, 312, _palco)
	_sorte.modulate.a = 0.0
	_barra = HBoxContainer.new()
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.add_theme_constant_override("separation", 14)
	_barra.position = Vector2(0, 660)
	_barra.size = Vector2(1280, 46)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(_barra)
	if fila.size() - atual > 1:
		var pular_tudo := Tema.botao("Abrir todos de uma vez", mostrar_resumo)
		_barra.add_child(pular_tudo)
	# o roteiro deste baú
	var completas := Config.animacoes_completas()
	var ritmo := 1.0 if completas else 0.4
	if atual > 0:
		ritmo *= 0.75  # do segundo em diante, mais ligeiro
	_t_abre = (0.95 + 0.17 * _tier) * ritmo
	_agenda.append([0.34 * ritmo, func():
		_tremor = maxf(_tremor, 5.0 + _tier)
		Som.efeito("bau_tremer", 0.0, 0.8)
		for i in 14:
			_parts.append([C + Vector2(_rng.randf_range(-90, 90), 108), Vector2(_rng.randf_range(-160, 160), _rng.randf_range(-70, -10)), 0.5, _rng.randf_range(3, 6), Color(0.8, 0.75, 0.9, 0.5), false])])
	if _tier >= 4 and completas:
		_agenda.append([0.4 * ritmo, func(): Som.efeito("suspense", -4.0, clampf(2.0 / _t_abre, 0.8, 1.6), 0.0)])
	_agenda.append([_t_abre, _abrir_agora])
	var t := _t_abre + 0.95 * ritmo
	if int(r.sorte) > 1:
		_agenda.append([t, _bater_sorte])
		t += 1.05 * ritmo
	var n: int = r.premios.size()
	for i in n:
		_criar_carta(i, r.premios[i], n)
	_agenda.append([t, _subir_cartas])
	t += 0.45 * ritmo
	for i in n:
		var q: int = Tesouros.RARIDADES.find(r.premios[i].raridade)
		t += [0.18, 0.24, 0.34, 0.6, 1.0][q] * ritmo
		_agenda.append([t, _virar.bind(i)])
	t += 0.5 * ritmo
	_agenda.append([t, _fim_do_bau])


func _abrir_agora() -> void:
	var r: Dictionary = fila[atual]
	_abriu_em = _t
	_inteiro.visible = false
	_caixa.visible = true
	_tampa.visible = true
	Som.efeito("bau_estouro", -5.0 + _tier * 1.2, 1.15 - _tier * 0.05)
	Som.efeito("bau_abrir")
	_tremor = maxf(_tremor, 6.0 + _tier * 2.5)
	for i in 26 + _tier * 12:
		var a := -PI / 2 + _rng.randf_range(-1.1, 1.1)
		_parts.append([C + Vector2(0, -10), Vector2.from_angle(a) * _rng.randf_range(220, 620), _rng.randf_range(0.6, 1.3), _rng.randf_range(2.5, 5.5), _cor.lerp(Color.WHITE, _rng.randf() * 0.6), false])
	for i in 14 + _tier * 7:  # o Aço Negro jorra
		_parts.append([C + Vector2(_rng.randf_range(-40, 40), -10), Vector2(_rng.randf_range(-330, 330), _rng.randf_range(-640, -300)), _rng.randf_range(0.9, 1.5), _rng.randf_range(24, 40), Color.WHITE, true])
	_contar(0, int(r.aco_base), 0.75)
	Som.efeito("aco")


func _contar(de: int, ate: int, dur: float) -> void:
	_aco_de = de
	_aco_ate = ate
	_aco_t0 = _t
	_aco_dur = dur
	_num.modulate.a = 1.0


func _bater_sorte() -> void:
	var r: Dictionary = fila[atual]
	var s := int(r.sorte)
	_sorte.text = "SORTE GRANDE!  ×%d" % s
	_sorte.modulate.a = 1.0
	_sorte.scale = Vector2(3.2, 3.2)
	_sorte.create_tween().tween_property(_sorte, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_IN)
	_tremor = maxf(_tremor, 8.0 + s * 2.0)
	_brilho_raro = Tema.OURO
	_brilho_t = 0.0
	Som.efeito("critico")
	Som.jingle("conquista_jingle" if s < 5 else "revela_lendario")
	for i in 20 + s * 8:
		_parts.append([C + Vector2(_rng.randf_range(-60, 60), 60), Vector2(_rng.randf_range(-420, 420), _rng.randf_range(-640, -200)), _rng.randf_range(0.9, 1.7), _rng.randf_range(26, 44), Color.WHITE, true])
	_contar(int(r.aco_base), int(r.aco), 0.8)


func _criar_carta(i: int, p: Dictionary, n: int) -> void:
	var c := Control.new()
	c.size = CARTA
	c.pivot_offset = CARTA * 0.5
	var x0 := 640.0 - (n * CARTA.x + (n - 1) * 16.0) * 0.5
	c.set_meta("lugar", Vector2(x0 + i * (CARTA.x + 16.0), 436))
	c.position = C - CARTA * 0.5
	c.modulate.a = 0.0
	c.scale = Vector2(0.2, 0.2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(c)
	var verso := Control.new()
	verso.size = CARTA
	verso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verso.draw.connect(func():
		verso.draw_style_box(Tema.caixa(Color("#1c1440"), 14, Color("#8a6ae0"), 3, 0), Rect2(Vector2.ZERO, CARTA))
		verso.draw_arc(CARTA * 0.5, 44, 0, TAU, 40, Color("#b58cff", 0.7), 3)
		verso.draw_arc(CARTA * 0.5, 34, 0, TAU, 40, Color("#b58cff", 0.35), 2)
		for k in 6:
			var a := TAU * k / 6.0 - PI / 2
			verso.draw_line(CARTA * 0.5 + Vector2.from_angle(a) * 34, CARTA * 0.5 + Vector2.from_angle(a + TAU / 3.0) * 34, Color("#ffd76a", 0.55), 2))
	c.add_child(verso)
	var frente := carta_premio(p, CARTA)
	frente.visible = false
	c.add_child(frente)
	c.set_meta("verso", verso)
	c.set_meta("frente", frente)
	c.set_meta("raridade", Tesouros.RARIDADES.find(p.raridade))
	_cartas.append(c)


## Carta de prêmio (também usada no resumo).
static func carta_premio(p: Dictionary, tam: Vector2) -> Control:
	var inf: Dictionary = Tesouros.cfg().raridades.get(String(p.get("raridade", "")), {"nome": "", "cor": "#b58cff"})
	var cor := Color(String(inf.cor))
	var r := Panel.new()
	r.size = tam
	r.custom_minimum_size = tam
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_stylebox_override("panel", Tema.caixa(Color("#14102a").lerp(cor, 0.16), 14, cor, 3, 0))
	var lado := tam.y * 0.42
	var ic := Tema.icone_item(Rotina.icone_item(String(p.item)), int(lado))
	ic.position = Vector2((tam.x - lado) * 0.5, tam.y * 0.13)
	ic.size = Vector2(lado, lado)
	r.add_child(ic)
	for linha in [[String(inf.nome).to_upper(), 11, cor, 0.03, 0.10], [Rotina.nome_item(String(p.item)) if String(p.item) != "" else "", 13, Tema.TEXTO, 0.57, 0.20],
			["×%s" % Rotina.milhar(int(p.qtd)), 24, Tema.OURO, 0.79, 0.17]]:
		var l := Tema.label(String(linha[0]), int(linha[1]), linha[2], true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		l.position = Vector2(6, tam.y * float(linha[3]))
		l.size = Vector2(tam.x - 12, tam.y * float(linha[4]))
		r.add_child(l)
	return r


func _subir_cartas() -> void:
	for i in _cartas.size():
		var c: Control = _cartas[i]
		var tw := c.create_tween().set_parallel()
		var d := i * 0.06
		tw.tween_property(c, "position", c.get_meta("lugar"), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(d)
		tw.tween_property(c, "scale", Vector2.ONE, 0.38).set_delay(d)
		tw.tween_property(c, "modulate:a", 1.0, 0.15).set_delay(d)
	Som.efeito("carta")


func _virar(i: int, na_hora := false) -> void:
	var c: Control = _cartas[i]
	if c.get_meta("frente").visible:
		return
	var q := int(c.get_meta("raridade"))
	var trocar := func():
		c.get_meta("verso").visible = false
		c.get_meta("frente").visible = true
	if na_hora:
		trocar.call()
		c.position = c.get_meta("lugar")
		c.scale = Vector2.ONE
		c.modulate.a = 1.0
		return
	var tw := c.create_tween()
	tw.tween_property(c, "scale:x", 0.0, 0.1)
	tw.tween_callback(trocar)
	tw.tween_property(c, "scale", Vector2(1.12, 1.12) if q >= 2 else Vector2.ONE, 0.13)
	tw.tween_property(c, "scale", Vector2.ONE, 0.15)
	Som.efeito("carta", 0.0, 1.0 + 0.08 * i)
	if q >= 2:
		var cor := Color(String(Tesouros.cfg().raridades[Tesouros.RARIDADES[q]].cor))
		var pos: Vector2 = c.get_meta("lugar") + CARTA * 0.5
		for k in 14 + 18 * (q - 1):
			_parts.append([pos, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(120, 260 + 110 * q), _rng.randf_range(0.5, 1.2), _rng.randf_range(2.5, 5), cor.lerp(Color.WHITE, _rng.randf() * 0.5), false])
		Som.jingle({2: "revela_raro", 3: "revela_epico", 4: "revela_lendario"}[q])
		if q >= 3:
			_brilho_raro = cor
			_brilho_t = 0.0
			_tremor = maxf(_tremor, 7.0 if q == 3 else 18.0)


func _fim_do_bau() -> void:
	revelado = true
	for n in _barra.get_children():
		n.queue_free()
	var restam := fila.size() - atual - 1
	if restam > 0:
		_barra.add_child(Tema.botao("Próximo baú  (%s)" % ("falta 1" if restam == 1 else "faltam %d" % restam), proximo, true))
		_barra.add_child(Tema.botao("Abrir todos de uma vez", mostrar_resumo))
	elif fila.size() > 1 or not extras.is_empty():
		_barra.add_child(Tema.botao("Ver tudo o que ganhei", mostrar_resumo, true))
	else:
		_barra.add_child(Tema.botao("Continuar", func(): terminou.emit(), true))


## Termina a animação do baú atual na hora (clique).
func acelerar() -> void:
	if no_resumo or revelado:
		return
	var r: Dictionary = fila[atual]
	_agenda = []
	if _abriu_em < 0.0:
		_abrir_agora()
	_contar(int(r.aco), int(r.aco), 0.01)
	if int(r.sorte) > 1:
		_sorte.text = "SORTE GRANDE!  ×%d" % int(r.sorte)
		_sorte.modulate.a = 1.0
		_sorte.scale = Vector2.ONE
	for i in _cartas.size():
		_virar(i, true)
	_fim_do_bau()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		acelerar()


# ---------------------------------------------------------------- resumo

func mostrar_resumo() -> void:
	no_resumo = true
	atual = fila.size()
	_agenda = []
	if is_instance_valid(_palco):
		_palco.queue_free()
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_palco)
	var r := Tesouros.resumo(fila)
	var premios: Array = r.premios
	for e in extras:  # soma com o que já saiu dos baús, ou entra na frente
		var igual: Array = premios.filter(func(p): return p.item == e[0])
		if igual.is_empty():
			premios.push_front({"item": e[0], "qtd": int(e[1]), "raridade": ""})
		else:
			igual[0].qtd += int(e[1])
	_cor = Tema.OURO
	_tier = 6
	_t = 0.0
	_abriu_em = 0.0
	_texto(titulo if titulo != "" else "Baús do Tesouro", 20, Tema.TEXTO_SUAVE, 22, _palco)
	_texto("%d baú%s aberto%s!" % [fila.size(), "" if fila.size() == 1 else "s", "" if fila.size() == 1 else "s"] if not fila.is_empty() else "Prêmios!", 40, Tema.OURO, 48, _palco)
	_num = _texto("", 60, Color("#bdeeff"), 108, _palco)
	_sorte = null
	if int(r.aco) > 0:
		_contar(0, int(r.aco), 1.1)
		Som.efeito("aco")
	Som.jingle("conquista_jingle")
	var tam := Vector2(132, 168)
	var por_linha := 8
	var sc := ScrollContainer.new()
	var linhas := ceili(premios.size() / float(por_linha))
	sc.position = Vector2(52, 210 if linhas > 1 else 290)
	sc.size = Vector2(1190, minf(440, linhas * (tam.y + 12) + 8))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_palco.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	var h: HBoxContainer
	for i in premios.size():
		if i % por_linha == 0:
			h = HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_theme_constant_override("separation", 12)
			v.add_child(h)
		var c := carta_premio(premios[i], tam)
		c.modulate.a = 0.0
		h.add_child(c)
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.25 + minf(i, 24) * 0.06)
	_barra = HBoxContainer.new()
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.position = Vector2(0, 662)
	_barra.size = Vector2(1280, 46)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(_barra)
	_barra.add_child(Tema.botao("Continuar", func(): terminou.emit(), true))


# ---------------------------------------------------------------- quadro a quadro

func _process(dt: float) -> void:
	_t += dt
	_brilho_t += dt
	while not _agenda.is_empty() and _t >= float(_agenda[0][0]):
		var a: Array = _agenda.pop_front()
		(a[1] as Callable).call()
	if _aco_t0 >= 0.0 and is_instance_valid(_num):
		var k := clampf((_t - _aco_t0) / _aco_dur, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3)
		_num.text = "+%s Aço Negro" % Rotina.milhar(roundi(lerpf(_aco_de, _aco_ate, k)))
		_num.scale = Vector2.ONE * (1.0 + 0.12 * sin(k * PI))
	if not no_resumo and is_instance_valid(_inteiro):
		var base := C - Vector2(LADO, LADO) * 0.5
		if _abriu_em < 0.0:
			var cai := clampf(_t / minf(0.34, _t_abre * 0.36), 0.0, 1.0)
			var k := clampf(_t / _t_abre, 0.0, 1.0)
			var amp := (1.5 + _tier) * k * k if cai >= 1.0 else 0.0
			_inteiro.position = base + Vector2(_rng.randf_range(-amp, amp), -460.0 * (1.0 - cai * cai) + _rng.randf_range(-amp, amp))
			_inteiro.rotation = sin(_t * (20.0 + 3.0 * _tier)) * 0.05 * k * (1.0 if cai >= 1.0 else 0.0)
			_inteiro.scale = Vector2.ONE * (1.0 + 0.1 * k * k)
		else:
			var d := _t - _abriu_em
			_caixa.position = base + Vector2(0, sin(_t * 2.0) * 3.0)
			_tampa.position = base + Vector2(120.0 * d, -420.0 * d + 330.0 * d * d)
			_tampa.rotation = d * 2.6
			_tampa.modulate.a = clampf(1.6 - d * 1.8, 0.0, 1.0)
	_tremor = maxf(0.0, _tremor - dt * 26.0)
	position = Vector2(_rng.randf_range(-_tremor, _tremor), _rng.randf_range(-_tremor, _tremor)) if _tremor > 0.2 else Vector2.ZERO
	if no_resumo and _rng.randf() < 0.35:  # chuva de brilho no resumo
		_parts.append([Vector2(_rng.randf_range(0, 1280), -20), Vector2(_rng.randf_range(-20, 20), _rng.randf_range(60, 160)), 3.5, _rng.randf_range(2, 4) if _rng.randf() < 0.7 else 24.0, Tema.OURO, false])
		_parts[-1][5] = _parts[-1][3] > 20.0
	for p in _parts:
		p[1] += Vector2(0, 620 if p[5] and not no_resumo else 120) * dt
		p[0] += p[1] * dt
		p[2] -= dt
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-40, -40, 1360, 800), Color(0.025, 0.015, 0.06, 0.97))
	var c := C if not no_resumo else Vector2(640, 150)
	var k := clampf(_t / maxf(_t_abre, 0.1), 0.0, 1.0)
	var aberto := _abriu_em >= 0.0
	var d := _t - _abriu_em if aberto else 0.0
	for i in 7:  # aura
		draw_circle(c, (90.0 + 60.0 * k + (70.0 + 22.0 * _tier if aberto else 0.0)) * (1.0 - i * 0.13), Color(_cor, 0.035 + 0.012 * i))
	if aberto:
		var nr := 10 + 2 * _tier
		var comp := minf(d * 1500.0, 460.0 + 60.0 * _tier)
		for i in nr:
			var a := _t * (0.25 + 0.03 * _tier) + TAU * i / nr
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.075) * comp, c + Vector2.from_angle(a + 0.075) * comp]), Color(_cor, 0.10 + 0.012 * _tier))
		if not no_resumo:  # coluna de luz que sai do baú
			var larg := 70.0 + 14.0 * sin(_t * 5.0)
			var alto := minf(d * 1600.0, 420.0)
			for i in 4:
				var w := larg * (1.0 - i * 0.2)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-w, 6), c + Vector2(w, 6), c + Vector2(w * 1.7, -alto), c + Vector2(-w * 1.7, -alto)]), Color(_cor.lerp(Color.WHITE, 0.3), 0.09))
			if d < 0.8:
				draw_arc(c, d * 900.0, 0, TAU, 80, Color(_cor.lerp(Color.WHITE, 0.4), 1.0 - d / 0.8), 7.0)
	if _brilho_t < 1.4 and _brilho_raro.a > 0.0:  # clarão da carta épica, lendária ou da Sorte Grande
		var f := 1.0 - _brilho_t / 1.4
		draw_rect(Rect2(-40, -40, 1360, 800), Color(_brilho_raro, 0.34 * f * f))
	for p in _parts:
		var al := clampf(float(p[2]) * 1.6, 0.0, 1.0)
		if p[5]:
			var s: float = p[3]
			draw_set_transform(p[0], float(p[2]) * 5.0)
			draw_texture_rect(_ic_aco, Rect2(-s * 0.5, -s * 0.5, s, s), false, Color(1, 1, 1, al))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(p[0], p[3], Color(p[4], Color(p[4]).a * al))
	if aberto and not no_resumo and d < 0.45:
		draw_rect(Rect2(-40, -40, 1360, 800), Color(_cor.lerp(Color.WHITE, 0.75), (0.35 + 0.07 * _tier) * (1.0 - d / 0.45)))
