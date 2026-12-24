class_name SeloVoador
extends Control
## O selo em movimento: arco com profundidade, curva de verdade, peso, rastro, impacto, queda com quique e os
## balanços no chão. Uma peça só para a tela de arremesso (TelaCaptura) e para a captura rápida da batalha.
## Só visual: quem chama já decidiu o resultado. Todas as posições são da tela (pai em 1280×720).
## O voo mede tudo por `k` (0 = na mão, 1 = na criatura), com perspectiva: o selo encolhe e desacelera ao se afastar.

const RAIO := 40.0
const DURACAO_VOO := 0.68
const GANCHO := 235.0  # desvio máximo da curva, em pixels: sai para fora e fecha no fim
const LONGE := 1.5  # força da perspectiva

var cor := Color("#c87533")
var pos := Vector2(640, 640)
var esc := 1.0
var giro := 0.0  # giro no próprio eixo
var deitado := 1.0  # 1 = de frente, 0,2 = quase de perfil
var tombo := 0.0  # inclinação do disco na tela
var chao := 0.0  # y do chão embaixo do selo (0 = sem sombra)
var brilho := 0.0
var fechado := 0.0  # 1 = capturou: o selo apaga e fica só a runa
var visivel := true
var feixe := 0.0
var feixe_alvo := Vector2.ZERO
var tremor := 0.0  # quem usa lê para sacudir a tela
var _t := 0.0
var _rastro: Array = []  # [posição, escala, idade]
var _rastro_on := false
var _faiscas: Array = []  # [pos, vel, vida, vida total, tamanho, cor, gravidade]
var _cacos: Array = []  # [pos, vel, giro, vel giro, vida]


func _init(p_cor := Color("#c87533")) -> void:
	cor = p_cor
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Onde o selo está no instante k. Devolve {pos, esc, chao}. `lado`: +1 sai pela esquerda e fecha para a direita.
static func ponto_do_voo(k: float, de: Vector2, ate: Vector2, chao_fim: float, lado := 0.0, alto := 125.0) -> Dictionary:
	var s := 1.0 / (1.0 + LONGE * k)
	var p := (1.0 - s) / (1.0 - 1.0 / (1.0 + LONGE))
	var b := de.lerp(ate, p)
	b.y -= alto * 4.0 * k * (1.0 - k) * (0.45 + 0.55 * s)
	b.x -= lado * GANCHO * 6.75 * k * k * (1.0 - k)  # pico em 2/3 do voo: a curva fecha rápido, no fim
	return {"pos": b, "esc": 0.08 + 1.15 * s if k > 0.08 else 1.0 + 2.0 * k * (1.0 - k / 0.08) * 0.1 + (0.08 + 1.15 * s - 1.0) * k / 0.08,
		"chao": lerpf(maxf(de.y + 50.0, chao_fim), chao_fim, p)}


func voar(ate: Vector2, chao_fim: float, lado := 0.0, alto := 125.0, dur := DURACAO_VOO) -> void:
	var de := pos
	var giro0 := giro
	var esc0 := esc
	_rastro.clear()
	_rastro_on = true
	await _passo(dur, func(k: float):
		var d := ponto_do_voo(k, de, ate, chao_fim, lado, alto)
		var ant := pos
		pos = d.pos
		esc = float(d.esc) * lerpf(esc0, 1.0, minf(1.0, k * 4.0))
		chao = d.chao
		if lado != 0.0:  # disco deitado, inclinado para dentro da curva, girando rápido
			giro = giro0 + signf(lado) * TAU * 4.5 * k
			deitado = lerpf(1.0, 0.5, minf(1.0, k * 5.0))
			tombo = lerpf(0.0, -signf(lado) * 0.6, minf(1.0, k * 5.0)) + signf(lado) * 0.95 * smoothstep(0.55, 1.0, k)
		else:  # reto: vira de ponta a ponta, cada vez mais devagar
			giro = giro0 + 0.8 * k
			deitado = cos(TAU * 2.0 * (1.0 - pow(1.0 - k, 1.6)))
			tombo = clampf((pos.x - ant.x) * 0.03, -0.35, 0.35)
		if Config.efeitos_completos() and k < 0.96:
			_soltar_faisca(pos + Vector2(randf_range(-9, 9), randf_range(-9, 9)) * esc, Vector2(randf_range(-18, 18), randf_range(-8, 34)), 0.42, 3.4 * esc))
	_rastro_on = false
	deitado = 1.0


## Bateu na criatura: congela um instante, clarão, onda, faíscas para trás e a criatura sente o peso.
func impacto(arte: Control, forte := false) -> void:
	Som.efeito("critico" if forte else "golpe_neutro")
	tremor = 13.0 if forte else 8.0
	brilho = 1.0
	EfeitosBatalha.clarao(self, pos, cor.lightened(0.5), 92 if forte else 66, 0.24)
	EfeitosBatalha.anel(self, pos, cor.lightened(0.6), 170 if forte else 120, 0.4)
	var n := (34 if forte else 20) if Config.efeitos_completos() else 8
	for i in n:
		var a := TAU * i / n + randf_range(-0.2, 0.2)
		_soltar_faisca(pos, Vector2(cos(a), sin(a)) * randf_range(120, 420), randf_range(0.3, 0.6), randf_range(2.5, 5.5), 620.0)
	var e0 := arte.scale
	arte.scale = e0 * Vector2(1.16, 0.84)
	await _passo(0.06, func(_k): pass)
	create_tween().tween_property(arte, "scale", e0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Quica para trás, abre no ar e puxa a criatura para dentro num feixe.
func puxar(arte: Control, topo: Vector2) -> void:
	var de := pos
	var esc0 := esc
	var g0 := giro
	await _passo(0.26, func(k: float):
		var s := 1.0 - pow(1.0 - k, 3.0)
		pos = de.lerp(topo, s)
		esc = lerpf(esc0, 0.74, s)
		tombo = lerpf(tombo, 0.0, k)
		giro = g0 + TAU * s)
	feixe_alvo = arte.position + arte.pivot_offset
	var p0 := arte.position
	var e0 := arte.scale
	Som.efeito("suspense", 4.0)
	await _passo(0.4, func(k: float):
		var s := k * k * k
		feixe = minf(1.0, k * 4.0)
		brilho = 0.5 + 0.5 * sin(k * 40.0)
		giro = g0 + TAU + 9.0 * k * k
		arte.position = p0.lerp(p0 + (pos - feixe_alvo), s)
		arte.scale = e0 * Vector2(lerpf(1.0, 0.03, s) * (1.0 - 0.35 * sin(k * PI)), lerpf(1.0, 0.03, s) * (1.0 + 0.25 * sin(k * PI)))
		arte.rotation = 0.7 * s
		arte.modulate = Color(1.0 + 2.5 * k, 1.0 + 2.5 * k, 1.0 + 2.5 * k, 1.0 - s))
	arte.position = p0
	arte.rotation = 0.0
	feixe = 0.0
	brilho = 1.0
	EfeitosBatalha.clarao(self, pos, cor.lightened(0.6), 54, 0.18)
	Som.efeito("bonus")
	await _passo(0.12, func(k: float): esc = 0.74 + 0.22 * sin(k * PI))


## Cai com peso até o chão e quica cada vez mais baixo, levantando poeira.
func cair(y_chao: float, desvio := 0.0) -> void:
	chao = y_chao
	var alvo := y_chao - RAIO * esc * 0.72
	var x0 := pos.x
	var g0 := giro
	var y0 := pos.y
	await _passo(0.3, func(k: float):
		pos = Vector2(x0 + desvio * 0.5 * k, lerpf(y0, alvo, k * k))
		giro = g0 + desvio * 0.01 * k)
	for q in [[46.0, 0.3], [15.0, 0.18], [4.0, 0.1]]:
		_poeira(Vector2(pos.x, y_chao), float(q[0]) / 46.0)
		Som.efeito("passo", 14.0 * float(q[0]) / 46.0)
		tremor = maxf(tremor, float(q[0]) * 0.09)
		var xq := pos.x
		var eq := esc
		await _passo(float(q[1]), func(k: float):
			pos = Vector2(xq + desvio * 0.17 * k, alvo - float(q[0]) * 4.0 * k * (1.0 - k))
			deitado = 1.0 - 0.14 * sin(k * PI)
			esc = eq)
	deitado = 1.0


## Balança no chão: rola para um lado e para o outro, com a criatura lutando dentro.
func balancar(i: int, lado: float) -> void:
	Som.efeito("batimento", float(i) * 1.5)
	var x0 := pos.x
	var g0 := giro
	var amp := 0.72 + 0.1 * i
	brilho = 1.0
	_soltar_leque(pos + Vector2(0, -RAIO * esc), 5)
	await _passo(0.48, func(k: float):
		var a := lado * amp * sin(k * TAU) * (1.0 - 0.45 * k)
		pos.x = x0 + a * RAIO * esc
		giro = g0 + a)
	pos.x = x0
	giro = g0
	await _passo(0.16 + 0.06 * i, func(_k): pass)


## Capturou: estala, fecha e a runa apaga devagar.
func fechar() -> void:
	brilho = 1.0
	tremor = 4.0
	EfeitosBatalha.anel(self, pos, Color(1, 1, 1, 0.95), 130, 0.45)
	EfeitosBatalha.clarao(self, pos, cor.lightened(0.6), 60, 0.25)
	_soltar_leque(pos, 22 if Config.efeitos_completos() else 6)
	var e0 := esc
	await _passo(0.3, func(k: float):
		esc = e0 * (1.0 + 0.24 * sin(k * PI))
		fechado = k)


## Escapou: racha em cacos e a criatura salta de volta maior e assenta.
func quebrar(arte: Control, escala_final := Vector2.ONE) -> void:
	var p := pos
	await _passo(0.16, func(k: float):
		brilho = 1.0
		pos = p + Vector2(randf_range(-5, 5), randf_range(-3, 3)) * k)
	visivel = false
	tremor = 9.0
	Som.efeito("captura_falha")
	EfeitosBatalha.clarao(self, p, Color.WHITE, 95, 0.28)
	EfeitosBatalha.anel(self, p, cor.lightened(0.5), 160, 0.4)
	for i in 9:
		var a := -PI * (0.08 + 0.84 * i / 8.0)
		_cacos.append([p, Vector2(cos(a), sin(a)) * randf_range(230, 430), randf() * TAU, randf_range(-12, 12), 0.75])
	arte.visible = true
	arte.rotation = 0.0
	arte.scale = escala_final * 0.1
	arte.modulate = Color(3.2, 3.2, 3.2)
	var tw := create_tween().set_parallel()
	tw.tween_property(arte, "scale", escala_final, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(arte, "modulate", Color.WHITE, 0.4)
	await tw.finished


## A criatura rebate: o selo volta girando na direção de quem joga e sai da tela.
func rebater(arte: Control) -> void:
	var lado := 1.0 if randf() < 0.5 else -1.0
	var p0 := arte.position
	var tw := create_tween()
	tw.tween_property(arte, "position", p0 + Vector2(lado * 26, -20), 0.07)
	tw.tween_property(arte, "position", p0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.efeito("captura_falha")
	tremor = 10.0
	EfeitosBatalha.clarao(self, pos, Color.WHITE, 74, 0.2)
	_soltar_leque(pos, 14)
	var de := pos
	var e0 := esc
	_rastro.clear()
	_rastro_on = true
	await _passo(0.5, func(k: float):
		pos = de + Vector2(lado * 620.0 * k, -330.0 * k + 760.0 * k * k)
		esc = lerpf(e0, 1.9, k * k)
		deitado = cos(k * 22.0)
		giro = lado * 9.0 * k)
	_rastro_on = false
	visivel = false


## Errou: cai no chão, quica e rola para longe até sumir.
func perder(vel_x := 0.0) -> void:
	var y := maxf(pos.y + 40.0, chao)
	Som.efeito("passo", 8.0)
	await cair(y, clampf(vel_x, -160.0, 160.0) if absf(vel_x) > 12.0 else 60.0 * (1.0 if randf() < 0.5 else -1.0))
	var p0 := pos
	var g0 := giro
	var d := signf(p0.x - 640.0) if absf(p0.x - 640.0) > 1.0 else 1.0
	await _passo(0.34, func(k: float):
		pos.x = p0.x + d * 70.0 * (1.0 - pow(1.0 - k, 2.0))
		giro = g0 + d * 2.4 * k
		modulate.a = 1.0 - k * k)
	visivel = false
	modulate.a = 1.0


## Um selo novo sobe para a mão.
func voltar_para_mao(origem: Vector2) -> void:
	visivel = true
	fechado = 0.0
	chao = 0.0
	giro = 0.0
	tombo = 0.0
	deitado = 1.0
	_rastro.clear()
	await _passo(0.24, func(k: float):
		var s := 1.0 - pow(1.0 - k, 3.0)
		pos = origem + Vector2(0, 130.0 * (1.0 - s))
		esc = lerpf(0.7, 1.0, s))


# ---------------------------------------------------------------- por dentro

func _passo(dur: float, fn: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(fn, 0.0, 1.0, dur)
	await tw.finished


func _soltar_faisca(p: Vector2, v: Vector2, vida: float, tam: float, grav := 60.0) -> void:
	if _faiscas.size() < 160:
		_faiscas.append([p, v, vida, vida, tam, cor.lightened(randf_range(0.2, 0.75)), grav])


func _soltar_leque(p: Vector2, n: int) -> void:
	for i in n:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		_soltar_faisca(p, Vector2(cos(a), sin(a)) * randf_range(70, 240), randf_range(0.3, 0.6), randf_range(2.0, 4.5), 420.0)


func _poeira(p: Vector2, f: float) -> void:
	var n := int((14 if Config.efeitos_completos() else 5) * f) + 2
	for i in n:
		var l := 1.0 if i % 2 == 0 else -1.0
		_faiscas.append([p + Vector2(l * randf_range(4, 16), -2), Vector2(l * randf_range(40, 130) * (0.4 + f), randf_range(-46, -8)), 0.42, 0.42,
			randf_range(4, 9) * (0.5 + f * 0.6), Color(0.86, 0.8, 0.7, 0.55), 40.0])


func _process(dt: float) -> void:
	_t += dt
	brilho = move_toward(brilho, 0.0, dt * 2.6)
	tremor = move_toward(tremor, 0.0, dt * 42.0)
	if _rastro_on:
		_rastro.append([pos, esc, 0.0])
	for r in _rastro:
		r[2] += dt
	while not _rastro.is_empty() and _rastro[0][2] > 0.26:
		_rastro.pop_front()
	for f in _faiscas:
		f[1].y += f[6] * dt
		f[1] *= 1.0 - 1.6 * dt
		f[0] += f[1] * dt
		f[2] -= dt
	_faiscas = _faiscas.filter(func(f): return f[2] > 0.0)
	for c in _cacos:
		c[1].y += 1100.0 * dt
		c[0] += c[1] * dt
		c[2] += c[3] * dt
		c[4] -= dt
	_cacos = _cacos.filter(func(c): return c[4] > 0.0)
	queue_redraw()


func _draw() -> void:
	if visivel and chao > 0.0:  # sombra: menor e mais clara quanto mais alto
		var alt := maxf(0.0, chao - pos.y - RAIO * esc)
		var f := 1.0 / (1.0 + alt * 0.006)
		draw_set_transform(Vector2(pos.x, chao), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, RAIO * esc * (0.55 + 0.45 * f), Color(0, 0, 0, 0.42 * f))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if feixe > 0.0:
		_desenhar_feixe()
	_desenhar_rastro()
	for f in _faiscas:
		var q: float = f[2] / f[3]
		var c: Color = f[5]
		c.a *= minf(1.0, q * 1.6)
		var l: float = f[4] * (0.4 + 0.6 * q)
		draw_rect(Rect2((f[0] as Vector2).round() - Vector2(l, l) * 0.5, Vector2(l, l)), c)
	if visivel:
		_desenhar_disco()
	for c in _cacos:
		var lado := RAIO * 0.42
		var a: float = c[2]
		var pts := PackedVector2Array([c[0] + Vector2(cos(a), sin(a)) * lado, c[0] + Vector2(cos(a + 2.2), sin(a + 2.2)) * lado * 0.8, c[0] + Vector2(cos(a + 3.9), sin(a + 3.9)) * lado * 0.6])
		draw_colored_polygon(pts, Color(cor.lightened(0.15), minf(1.0, c[4] * 2.5)))
		draw_polyline(pts, Color(cor.lightened(0.7), minf(1.0, c[4] * 2.5)), 2.0)


## Fita de luz que afina para trás, seguindo o caminho de verdade (é ela que mostra a curva).
func _desenhar_rastro() -> void:
	if _rastro.size() < 3:
		return
	for camada in [[1.0, Color(cor.lightened(0.15), 0.34)], [0.5, Color(cor.lightened(0.7), 0.6)]]:
		for i in range(1, _rastro.size()):
			var a: Vector2 = _rastro[i - 1][0]
			var b: Vector2 = _rastro[i][0]
			if a.distance_squared_to(b) < 0.5:
				continue
			var n := (b - a).normalized().orthogonal()
			var fa := maxf(0.0, 1.0 - float(_rastro[i - 1][2]) / 0.26)
			var fb := maxf(0.0, 1.0 - float(_rastro[i][2]) / 0.26)
			var la: float = RAIO * float(_rastro[i - 1][1]) * fa * float(camada[0]) * 0.85
			var lb: float = RAIO * float(_rastro[i][1]) * fb * float(camada[0]) * 0.85
			var c: Color = camada[1]
			var ca := Color(c, c.a * fa)
			var cb := Color(c, c.a * fb)
			if la + lb > 0.6:
				draw_primitive(PackedVector2Array([a + n * la, b + n * lb, b - n * lb]), PackedColorArray([ca, cb, cb]), PackedVector2Array())
				draw_primitive(PackedVector2Array([a + n * la, b - n * lb, a - n * la]), PackedColorArray([ca, cb, ca]), PackedVector2Array())


func _desenhar_feixe() -> void:
	var d := feixe_alvo - pos
	var n := d.normalized().orthogonal()
	for camada in [[92.0, 0.2], [58.0, 0.28], [26.0, 0.45]]:
		var l: float = float(camada[0]) * feixe * (0.92 + 0.08 * sin(_t * 50.0))
		var c := cor.lightened(0.6)
		draw_primitive(PackedVector2Array([pos, feixe_alvo + n * l, feixe_alvo - n * l]),
			PackedColorArray([Color(c, camada[1]), Color(c, float(camada[1]) * 0.35), Color(c, float(camada[1]) * 0.35)]), PackedVector2Array())


## O disco com espessura: duas camadas escuras atrás dão o corpo da moeda quando ela vira.
func _desenhar_disco() -> void:
	var ach := maxf(0.16, absf(deitado))
	if brilho > 0.01:
		draw_circle(pos, RAIO * esc * (1.25 + 0.35 * brilho), Color(cor.lightened(0.5), 0.28 * brilho))
	var esp := Vector2(sin(tombo), cos(tombo)) * Vector2(-1, 1) * RAIO * esc * 0.3 * sqrt(maxf(0.0, 1.0 - ach * ach))
	for i in 4:
		draw_set_transform_matrix(Transform2D(tombo, Vector2(esc, esc * ach), 0.0, pos + esp * (1.0 - i / 4.0)))
		draw_circle(Vector2.ZERO, RAIO, cor.darkened(0.55 - 0.05 * i))
	var m := Transform2D(tombo, Vector2(esc, esc * ach), 0.0, pos) * Transform2D(giro, Vector2.ZERO)
	draw_set_transform_matrix(m)
	EfeitosBatalha.desenhar_selo(self, Vector2.ZERO, RAIO, cor.darkened(0.42 * fechado), 0.0 if fechado > 0.0 else _t * 0.35)
	# luz fixa em cima: o brilho não gira com o disco
	draw_set_transform_matrix(Transform2D(tombo, Vector2(esc, esc * ach), 0.0, pos))
	draw_arc(Vector2.ZERO, RAIO * 0.92, -PI * 0.86, -PI * 0.34, 14, Color(1, 1, 1, 0.55), 4.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
