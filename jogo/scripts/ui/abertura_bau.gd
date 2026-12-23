class_name AberturaBau
extends Control
## Abertura dos Baús Espirituais. O baú desce sobre um círculo de runas, a luz vaza pela fresta enquanto ele
## treme, a tampa abre com um tranco, fogos-espírito saem voando e os prêmios sobem em cartas. Se vier um
## espírito, ele sobe de dentro do baú em silhueta e só depois ganha cor: quanto mais raro, maior o espetáculo.
## Arte em camadas de ferramentas/gerar_baus_espirituais.py (_corpo, _tampa e _aberta, com o mesmo encaixe).
## Clique antes do fim pula para o resultado; depois, "Continuar" fecha e "Abrir outro" emenda no próximo.

signal terminou
signal outro

const C := Vector2(640, 268)  # meio do baú
const LADO := 372.0
const FRESTA := 0.542  # altura da emenda da tampa, em fração do desenho
const CARTA := Vector2(148, 168)
const CARTAS_Y := 478.0
const NIVEIS := {"": 0, "incomum": 1, "raro": 2, "epico": 3, "lendario": 4}
const TITULOS := {0: "Baú aberto!", 1: "Espírito Incomum!", 2: "Espírito Raro!", 3: "ESPÍRITO ÉPICO!", 4: "LENDÁRIO!"}

var resultado: Dictionary = {}
var restam := 0  # baús que ainda dá para abrir em seguida
var t := 0.0
var nivel := 0  # 0 sem espírito, 1 incomum, 2 raro, 3 épico, 4 lendário
var cor := Color.WHITE
var cor_bau := Color("#6ff2ff")
var t_estouro := 1.4
var t_fim := 3.0
var _parts: Array = []  # [pos, vel, vida, tam, cor]
var _fogos: Array = []  # [pos, vel, vida, tam, fase]: fogos-espírito que sobem ondulando
var _bau: Control
var _camadas := {}
var _luz: Control
var _arte: TextureRect
var _titulo: Label
var _nome: Label
var _cartas: Array = []
var _barra: HBoxContainer
var _btn: Button
var _rng := RandomNumberGenerator.new()
var _estourou := false
var _revelou := false
var _prox_tremida := 0.0
var _brilho: Texture2D
var _chama: Texture2D
var _fundo: Texture2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_brilho = load("res://arte/efeitos/brilho.png")
	_chama = load("res://arte/efeitos/chama.png")
	if ResourceLoader.exists("res://arte/reinos/espiritos_fundo.png"):
		_fundo = load("res://arte/reinos/espiritos_fundo.png")
	var tipo := String(resultado.get("tipo", "bau_espiritual"))
	nivel = int(NIVEIS.get(String(resultado.get("raridade", "")), 0))
	var inf := BausEspirito.info(tipo)
	cor_bau = Color(String(inf.get("luz", inf.get("cor", "#6ff2ff"))))
	cor = Color(String(Espiritos.cfg().raridades.get(String(resultado.raridade), {}).get("cor", "#ffffff"))) if nivel > 0 else cor_bau
	if not Config.animacoes_completas():
		t_estouro = 0.5
		t_fim = 1.2
	else:
		t_estouro = 1.15 + 0.42 * nivel + (0.7 if nivel >= 4 else 0.0)  # o lendário segura mais
		t_fim = t_estouro + 1.5 + 0.4 * nivel
	Som.entrar(self, "")  # silêncio: só o baú, a tensão e a revelação
	if nivel >= 2 and Config.animacoes_completas():
		Som.efeito("suspense", 0.0, clampf(2.6 / t_estouro, 0.7, 1.4), 0.0)
	_montar_bau(tipo)
	_montar_espirito()
	_titulo = _texto(TITULOS[nivel], 34 + 6 * nivel, cor.lightened(0.25) if nivel > 0 else Tema.OURO, 14)
	var nome := String(inf.get("nome", "Baú Espiritual"))
	if String(resultado.espirito) != "":
		nome = String(Espiritos.dados(String(resultado.espirito)).get("nome", "")) + ("   ·   NOVO!" if resultado.get("novo", false) else "   ·   você já tem: guardado para a Fusão")
	_nome = _texto(nome, 20, Tema.TEXTO, 62 + 7 * nivel)
	_montar_cartas()
	_barra = HBoxContainer.new()
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.add_theme_constant_override("separation", 14)
	_barra.position = Vector2(0, 662)
	_barra.size = Vector2(1280, 46)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.visible = false
	add_child(_barra)
	if restam > 0:
		_barra.add_child(Tema.botao("Abrir outro  (%s)" % ("falta 1" if restam == 1 else "faltam %d" % restam), func(): outro.emit(), true))
	_btn = Tema.botao("Continuar", func(): terminou.emit(), restam <= 0)
	_btn.visible = false
	_barra.add_child(_btn)


func _montar_bau(tipo: String) -> void:
	_bau = Control.new()
	_bau.size = Vector2(LADO, LADO)
	_bau.pivot_offset = Vector2(LADO * 0.5, LADO * 0.88)  # balança apoiado nos pés
	_bau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bau)
	for k in ["_aberta", "_corpo", "_tampa"]:
		var r := TextureRect.new()
		r.texture = load("res://arte/itens/%s%s.png" % [tipo, k])
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.size = Vector2(LADO, LADO)
		r.pivot_offset = Vector2(LADO * 0.5, LADO * FRESTA)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bau.add_child(r)
		_camadas[k] = r
	_camadas["_aberta"].visible = false
	_luz = Control.new()  # a luz que vaza pela fresta antes de abrir
	_luz.size = Vector2(LADO, LADO)
	_luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aditivo := CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luz.material = aditivo
	_luz.draw.connect(_desenhar_fresta)
	_bau.add_child(_luz)


func _montar_espirito() -> void:
	_arte = TextureRect.new()
	_arte.texture = TelaEspiritos.arte(String(resultado.espirito)) if String(resultado.espirito) != "" else null
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var lado := 236.0 + 14.0 * nivel
	_arte.size = Vector2(lado, lado)
	_arte.pivot_offset = _arte.size * 0.5
	_arte.scale = Vector2.ZERO
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arte)


func _montar_cartas() -> void:
	var premios := [{"item": "essencia_arcana", "nome": "Essência Arcana", "qtd": int(resultado.get("essencia", 0)), "cor": "#b878ff"},
		{"item": "po_espiritual", "nome": "Pó Espiritual", "qtd": int(resultado.get("po", 0)), "cor": "#8fd8ff"},
		{"item": "aco_negro", "nome": "Aço Negro", "qtd": int(resultado.get("aco", 0)), "cor": "#3fd0d8"}]
	premios = premios.filter(func(p): return p.qtd > 0)
	var n_verdes := 0
	for id in resultado.get("verdes", {}):
		n_verdes += int(resultado.verdes[id])
	if n_verdes > 0:  # os espíritos incomuns que sempre vêm no baú
		premios.push_front({"item": "espirito_incomum", "nome": "Espíritos Incomuns", "qtd": n_verdes, "cor": "#5fcf6a"})
	var n := premios.size()
	var x0 := 640.0 - (n * CARTA.x + (n - 1) * 16.0) * 0.5
	for i in n:
		var c := carta(premios[i], CARTA)
		c.set_meta("lugar", Vector2(x0 + i * (CARTA.x + 16.0), CARTAS_Y))
		c.pivot_offset = CARTA * 0.5
		c.modulate.a = 0.0
		add_child(c)
		_cartas.append(c)


## Carta de prêmio: {item | espirito, nome, qtd, cor}. Também usada pela Fusão.
static func carta(p: Dictionary, tam: Vector2) -> Control:
	var c := Color(String(p.get("cor", "#b58cff")))
	var r := Panel.new()
	r.size = tam
	r.custom_minimum_size = tam
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_stylebox_override("panel", Tema.caixa(Color("#14102a").lerp(c, 0.17), 14, c, 3, 0))
	var lado := tam.y * 0.46
	var ic: Control
	if String(p.get("espirito", "")) != "":
		var tr := TextureRect.new()
		tr.texture = TelaEspiritos.arte(String(p.espirito))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic = tr
	else:
		ic = Tema.icone_item(String(p.item), int(lado))
	r.add_child(ic)
	ic.position = Vector2((tam.x - lado) * 0.5, tam.y * 0.07)
	ic.size = Vector2(lado, lado)
	for linha in [[String(p.nome), 14, Tema.TEXTO, 0.54, 0.20], ["+%s" % Rotina.milhar(int(p.qtd)), 24, Tema.OURO, 0.75, 0.2]]:
		var l := Tema.label(String(linha[0]), int(linha[1]), linha[2], true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		l.position = Vector2(6, tam.y * float(linha[3]))
		l.size = Vector2(tam.x - 12, tam.y * float(linha[4]))
		r.add_child(l)
	return r


func _texto(s: String, tam: int, c: Color, y: float) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, tam + 16)
	l.position = Vector2(0, y)
	l.pivot_offset = Vector2(640, (tam + 16) * 0.5)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	l.modulate.a = 0.0
	add_child(l)
	return l


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and t < t_fim:
		t = t_fim  # pula para o resultado


func _unhandled_input(ev: InputEvent) -> void:
	if t >= t_fim and ev.is_action_pressed("ui_cancel"):
		terminou.emit()


func _tem_espirito() -> bool:
	return String(resultado.espirito) != ""


## Onde fica a boca do baú na tela (de onde tudo sai).
func _boca() -> Vector2:
	return _bau.position + _bau.pivot_offset + (Vector2(LADO * 0.5, LADO * FRESTA) - _bau.pivot_offset) * _bau.scale


func _process(dt: float) -> void:
	t += dt
	if not _estourou and t >= t_estouro:
		_estourou = true
		_abrir()
	var base := C - Vector2(LADO, LADO) * 0.5
	var k := clampf(t / t_estouro, 0.0, 1.0)
	if t < t_estouro:
		_tremer(dt, base, k)
	else:
		_depois_de_abrir(base, t - t_estouro)
	# tremor da tela logo depois de abrir
	var de := t - t_estouro
	var dur := 0.4 + 0.12 * nivel
	if de >= 0.0 and de < dur:
		var amp := (3.0 + 4.0 * nivel) * (1.0 - de / dur)
		position = Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))
	else:
		position = Vector2.ZERO
	if t >= t_fim and not _barra.visible:
		_barra.visible = true
		_btn.visible = true
	for p in _parts:
		p[1] += Vector2(0, 160) * dt if p[2] < 2.5 else Vector2.ZERO
		p[0] += p[1] * dt
		p[2] -= dt
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	for f in _fogos:
		f[0] += (f[1] + Vector2(sin(t * 3.0 + f[4]) * 46.0, 0)) * dt
		f[2] -= dt
	_fogos = _fogos.filter(func(f): return f[2] > 0.0)
	_luz.queue_redraw()
	queue_redraw()


## Antes de abrir: o baú desce, assenta e treme cada vez mais rápido, com a tampa batendo.
func _tremer(_dt: float, base: Vector2, k: float) -> void:
	var chega := clampf(t / minf(0.32, t_estouro * 0.4), 0.0, 1.0)
	var amp := (1.5 + 1.8 * nivel) * k * k if chega >= 1.0 else 0.0
	_bau.position = base + Vector2(_rng.randf_range(-amp, amp), -420.0 * (1.0 - chega * chega) + _rng.randf_range(-amp, amp) * 0.4)
	_bau.rotation = sin(t * (17.0 + 4.0 * nivel)) * 0.035 * k * chega
	var assenta := clampf((t - 0.32) / 0.18, 0.0, 1.0)
	var amassa := sin(assenta * PI) * 0.09
	_bau.scale = Vector2(1.0 + amassa, 1.0 - amassa) * (1.0 + 0.05 * k * k)
	_camadas["_tampa"].position.y = -absf(sin(t * (15.0 + 3.0 * nivel))) * (2.0 + 9.0 * k * k) * chega
	if chega >= 1.0 and t >= _prox_tremida:
		_prox_tremida = t + lerpf(0.42, 0.2, k)
		Som.efeito("bau_tremer", -6.0 + 6.0 * k, 0.9 + 0.3 * k)
	if chega >= 1.0 and _rng.randf() < 0.3 + 0.14 * nivel:  # faíscas sugadas para a fresta
		var pos := _boca() + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(230, 380)
		_parts.append([pos, (_boca() - pos) * 1.4, 0.7, _rng.randf_range(2, 4), _cor_pre(k)])


func _depois_de_abrir(base: Vector2, d: float) -> void:
	var tranco := exp(-d * 6.0) * sin(d * 24.0) * 0.11  # mola do tranco da tampa
	var some := _suave(clampf((d - 0.1) / 0.5, 0.0, 1.0)) if _tem_espirito() else 0.0
	var esc := lerpf(1.0, 0.74, some)  # com espírito, o baú encolhe e desce para dar lugar a ele
	_bau.rotation = 0.0
	_bau.scale = Vector2(1.0 - tranco * 0.6, 1.0 + tranco) * esc
	_bau.position = base + Vector2(0, 26.0 * some)
	_camadas["_aberta"].scale = Vector2(1.0, 1.0 + tranco * 1.4)
	if _rng.randf() < 0.10 + 0.05 * nivel:  # fogos-espírito que continuam saindo
		_soltar_fogo(1)
	if _tem_espirito():
		var sobe := _suave(clampf(d / 0.7, 0.0, 1.0))
		_arte.scale = Vector2.ONE * _curva_pulo(clampf(d / 0.6, 0.0, 1.0))
		var alvo := Vector2(640, 222.0 + 4.0 * nivel)
		_arte.position = _boca().lerp(alvo, sobe) - _arte.size * 0.5 + Vector2(0, sin(t * 1.8) * 7.0)
		var silhueta := 0.2 + 0.28 * maxi(0, nivel - 1)  # quanto mais raro, mais tempo só a sombra
		var c := clampf((d - silhueta) / 0.35, 0.0, 1.0)
		_arte.modulate = Color(c, c, c, 1.0)
		if not _revelou and c >= 1.0:
			_revelou = true
			if nivel >= 3:
				_faiscas(Vector2(640, 222), int(26 + 22 * nivel), 0.8)
				Som.efeito("bau_estouro", -5.0, 1.2)
	var e := clampf((d - 0.3) / 0.4, 0.0, 1.0)
	_titulo.modulate.a = clampf((d - 0.3) * 3.0, 0.0, 1.0)
	_titulo.scale = Vector2.ONE * lerpf(2.2 if nivel >= 3 else 1.5, 1.0, _suave(e)) * (1.0 + (0.03 * sin(t * 6.0) if nivel >= 3 else 0.0))
	_nome.modulate.a = clampf((d - 0.55) * 3.0, 0.0, 1.0)
	for i in _cartas.size():  # as cartas saltam da boca do baú, uma a uma
		var c: Control = _cartas[i]
		var q := clampf((d - 0.45 - 0.16 * i) / 0.42, 0.0, 1.0)
		if q > 0.0 and not c.has_meta("soou"):
			c.set_meta("soou", true)
			Som.efeito("carta", 0.0, 1.0 + 0.1 * i)
		var s := _curva_pulo(q)
		c.modulate.a = clampf(q * 4.0, 0.0, 1.0)
		c.scale = Vector2.ONE * maxf(0.05, s)
		c.position = (_boca() - CARTA * 0.5).lerp(c.get_meta("lugar"), _suave(q)) - Vector2(0, sin(q * PI) * 90.0)
	if nivel >= 4 and _rng.randf() < 0.6:  # chuva dourada do lendário
		_parts.append([Vector2(_rng.randf_range(0, 1280), -10), Vector2(_rng.randf_range(-20, 20), _rng.randf_range(120, 260)), 3.0, _rng.randf_range(2, 4), Color(cor, 0.9)])


func _cor_pre(k: float) -> Color:
	# o lendário "engana": começa na cor do baú e só no fim vira dourado
	if nivel >= 4:
		return cor_bau.lerp(cor, clampf((k - 0.6) / 0.4, 0.0, 1.0))
	return cor_bau.lerp(cor, k)


func _abrir() -> void:
	_camadas["_tampa"].visible = false
	_camadas["_aberta"].visible = true
	_luz.visible = false
	Som.efeito("bau_estouro", -6.0 + nivel * 2.0, 1.1 - nivel * 0.07)
	var j: String = {1: "revela_incomum", 2: "revela_raro", 3: "revela_epico", 4: "revela_lendario"}.get(nivel, "")
	if j != "":
		Som.jingle(j)
	else:
		Som.efeito("bau_abrir")
	_faiscas(_boca(), 34 + 34 * nivel, 1.0)
	_soltar_fogo(9 + 4 * nivel)


func _faiscas(de: Vector2, n: int, forca: float) -> void:
	for i in n:
		var a := -PI * 0.5 + _rng.randf_range(-1.5, 1.5)
		_parts.append([de, Vector2.from_angle(a) * _rng.randf_range(180, 480 + 110 * nivel) * forca, _rng.randf_range(0.6, 1.4 + 0.2 * nivel), _rng.randf_range(2.5, 5.5), cor.lerp(Color.WHITE, _rng.randf() * 0.5)])


func _soltar_fogo(n: int) -> void:
	for i in n:
		_fogos.append([_boca() + Vector2(_rng.randf_range(-100, 100), -6), Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-250, -110)), _rng.randf_range(1.1, 2.2), _rng.randf_range(26, 58), _rng.randf() * TAU])


func _curva_pulo(x: float) -> float:
	# 0 → 1,15 → 1
	if x < 0.7:
		return _suave(x / 0.7) * 1.15
	return lerpf(1.15, 1.0, (x - 0.7) / 0.3)


func _suave(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3)


# ---------------------------------------------------------------- desenho

func _desenhar_fresta() -> void:
	var k := clampf(t / t_estouro, 0.0, 1.0)
	if k < 0.2:
		return
	var f := (k - 0.2) / 0.8
	var c := _cor_pre(k)
	var y := LADO * FRESTA
	var pulsa := 0.75 + 0.25 * sin(t * 22.0)
	for i in 4:
		var h := (5.0 + 15.0 * f) * (1.0 - i * 0.22)
		_luz.draw_colored_polygon(PackedVector2Array([Vector2(LADO * 0.12, y), Vector2(LADO * 0.5, y - h), Vector2(LADO * 0.88, y), Vector2(LADO * 0.5, y + h * 0.5)]), Color(c, 0.22 * f * pulsa))
	for i in 7:  # réstias que escapam para cima e para os lados
		var x := LADO * (0.16 + 0.68 * i / 6.0)
		var a := -PI * 0.5 + (i - 3) * 0.24 + sin(t * 3.0 + i) * 0.06
		var comp := (60.0 + 190.0 * f) * (0.7 + 0.3 * sin(t * 9.0 + i * 1.7))
		var o := Vector2(x, y)
		_luz.draw_polygon(PackedVector2Array([o + Vector2(-5, 0), o + Vector2(5, 0), o + Vector2.from_angle(a + 0.07) * comp, o + Vector2.from_angle(a - 0.07) * comp]),
			PackedColorArray([Color(c, 0.5 * f), Color(c, 0.5 * f), Color(c, 0.0), Color(c, 0.0)]))


func _raio(de: Vector2, ang: float, larg: float, comp: float, c: Color) -> void:
	draw_polygon(PackedVector2Array([de, de + Vector2.from_angle(ang - larg) * comp, de + Vector2.from_angle(ang + larg) * comp]),
		PackedColorArray([c, Color(c, 0.0), Color(c, 0.0)]))


func _luz_em(p: Vector2, raio: float, c: Color) -> void:
	draw_texture_rect(_brilho, Rect2(p - Vector2(raio, raio), Vector2(raio, raio) * 2.0), false, c)


func _circulo_de_runas(c: Color, forca: float) -> void:
	var o := Vector2(640, C.y + LADO * 0.38)
	draw_set_transform(o, 0.0, Vector2(1.0, 0.27))
	for r in [[262.0, 4.0, 0.75], [236.0, 2.0, 0.5], [168.0, 2.5, 0.55]]:
		draw_arc(Vector2.ZERO, r[0], 0, TAU, 72, Color(c, float(r[2]) * forca), r[1], true)
	for i in 3:  # dois triângulos girando em sentidos opostos
		for v in [1.0, -1.0]:
			var a: float = t * 0.35 * v + TAU * i / 3.0
			draw_line(Vector2.from_angle(a) * 236.0, Vector2.from_angle(a + TAU / 3.0) * 236.0, Color(c, 0.4 * forca), 2.0, true)
	for i in 12:
		var a := t * 0.2 + TAU * i / 12.0
		draw_circle(Vector2.from_angle(a) * 249.0, 6.0 if i % 3 == 0 else 3.5, Color(c.lerp(Color.WHITE, 0.4), 0.9 * forca))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var k := clampf(t / t_estouro, 0.0, 1.0)
	var d := t - t_estouro
	var aberto := d >= 0.0
	draw_rect(Rect2(-40, -40, 1360, 800), Color(0.025, 0.012, 0.06))
	if _fundo:
		draw_texture_rect(_fundo, Rect2(-20, -12, 1320, 744), false, Color(0.30, 0.28, 0.46))
	var c := _cor_pre(k) if not aberto else cor
	# escurece as bordas; o lendário pulsa como batida de coração antes de abrir
	var pulso := absf(sin(t * 5.0)) * k if nivel >= 4 and not aberto else 0.0
	draw_rect(Rect2(-40, -40, 1360, 800), Color(0.02, 0.01, 0.05, 0.42 + 0.3 * pulso))
	_luz_em(Vector2(640, C.y + 10), 300.0 + 130.0 * k + (60.0 + 30.0 * nivel if aberto else 0.0), Color(c, 0.30 + 0.12 * k))
	_circulo_de_runas(c, 0.35 + 0.65 * k)
	draw_set_transform(Vector2(640, C.y + LADO * 0.39), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 150.0 * _bau.scale.x, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO)
	if aberto:
		var o := _boca() if not _tem_espirito() else _boca().lerp(Vector2(640, 222), _suave(clampf(d / 0.7, 0.0, 1.0)))
		var nr := 12 + 3 * nivel
		var comp := minf(d * 1500.0, 560.0 + 90.0 * nivel)
		for i in nr:  # raios que se apagam nas pontas, em duas voltas opostas
			var larg := 0.045 + 0.012 * (i % 3) + 0.006 * nivel
			_raio(o, t * 0.22 + TAU * i / nr, larg, comp, Color(cor, 0.26 + 0.05 * nivel))
			_raio(o, -t * 0.15 + TAU * (i + 0.5) / nr, larg * 0.6, comp * 0.75, Color(cor.lerp(Color.WHITE, 0.5), 0.14 + 0.03 * nivel))
		var alto := minf(d * 1700.0, 460.0)
		for i in 3:  # coluna de luz que sobe da boca
			var w := (108.0 + 8.0 * sin(t * 4.0 + i)) * (1.0 - i * 0.25) * _bau.scale.x
			var b := _boca()
			draw_polygon(PackedVector2Array([b + Vector2(-w, 0), b + Vector2(w, 0), b + Vector2(w * 1.75, -alto), b + Vector2(-w * 1.75, -alto)]),
				PackedColorArray([Color(cor, 0.34), Color(cor, 0.34), Color(cor, 0.0), Color(cor, 0.0)]))
		for onda in ([0.0, 0.3] if nivel >= 3 else [0.0]):
			var dd: float = d - onda
			if dd > 0.0 and dd < 0.9:
				draw_arc(_boca(), dd * (800.0 + 200.0 * nivel), 0, TAU, 96, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - dd / 0.9), 5.0 + 2.0 * nivel)
	for f in _fogos:  # fogos-espírito
		var al := clampf(float(f[2]) * 1.4, 0.0, 1.0)
		var s: float = f[3]
		_luz_em(f[0], s * 0.9, Color(cor, 0.35 * al))
		draw_texture_rect(_chama, Rect2(f[0] - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(cor.lerp(Color.WHITE, 0.35), al))
	for p in _parts:
		draw_circle(p[0], p[3], Color(p[4], clampf(p[2], 0.0, 1.0)))
	if aberto and d < 0.5:
		draw_rect(Rect2(-40, -40, 1360, 800), Color(cor.lerp(Color.WHITE, 0.7), (0.35 + 0.13 * nivel) * (1.0 - d / 0.5)))
