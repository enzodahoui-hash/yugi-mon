class_name FalasUI
extends RefCounted
## Balões curtos dos moradores que estão perto do mago (uma pessoa por vez, com pausa entre um e outro).
## O texto vem de Falas.balao; conversar de verdade continua sendo apertar E.

const PERTO := 6.0
const DURA := 3.4

var m  # o mundo (scripts/ui/mundo.gd)
var texto := ""
var _quem := {}  # {"cel": Vector2i} ou {"passeio": i}
var _t := 0.0
var _espera := 4.0


func _init(mundo) -> void:
	m = mundo


func _onde() -> Vector2:
	return m._pos_passeio(m.mapa.passeios[_quem.passeio], _quem.passeio) if _quem.has("passeio") else Vector2(_quem.cel)


func calar() -> void:
	texto = ""
	_quem = {}
	_espera = m.rng.randf_range(5.0, 9.0)


## Alguém da história fala em cima da célula `cel` (a fuga da Crônica).
func dizer(t: String, cel: Vector2i) -> void:
	texto = t
	_quem = {"cel": cel}
	_t = 0.0


func processar(dt: float) -> void:
	if texto != "":
		_t += dt
		if _t >= DURA or m.bloqueado or (_quem.has("passeio") and _quem.passeio >= m.mapa.passeios.size()) or _onde().distance_to(m.pos_vis) > PERTO + 3.0:
			calar()
		return
	if m.bloqueado or m.vigilia != null:
		return
	_espera -= dt
	if _espera > 0.0:
		return
	falar_alguem()


## Escolhe alguém por perto (não quem está colado no mago: esse está conversando). false = ninguém.
func falar_alguem() -> bool:
	var ops: Array = []
	for k in m.mapa.npcs:
		var n: Dictionary = m.mapa.npcs[k]
		var p: PackedStringArray = String(k).split(",")
		var c := Vector2i(int(p[0]), int(p[1]))
		if n.has("pessoa") and _serve(Vector2(c)):
			ops.append([{"cel": c}, String(n.get("papel", "morador"))])
	for i in m.mapa.passeios.size():
		var ps: Dictionary = m.mapa.passeios[i]
		if ps.has("pessoa") and _serve(m._pos_passeio(ps, i)):
			ops.append([{"passeio": i}, String(ps.get("papel", "morador"))])
	if ops.is_empty():
		_espera = 2.0
		return false
	var o: Array = ops[m.rng.randi_range(0, ops.size() - 1)]
	texto = Falas.balao(m.jogador, m.mapa, o[1], m.rng)
	_quem = o[0]
	_t = 0.0
	return texto != ""


func _serve(p: Vector2) -> bool:
	var d: float = p.distance_to(m.pos_vis)
	var tela: Vector2 = p * m.T - m.camera  # o balão não pode cair embaixo dos painéis de cima nem dos botões
	return d >= 1.6 and d <= PERTO and tela.x > 60.0 and tela.x < m.size.x - 100.0 and tela.y > 215.0 and tela.y < 600.0


func desenhar(c: Control) -> void:
	if texto == "" or _quem.is_empty():
		return
	var a := clampf(minf(_t / 0.18, (DURA - _t) / 0.35), 0.0, 1.0)
	var fonte: Font = m.get_theme_default_font()
	var tam := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var pe: Vector2 = _onde() * m.T - m.camera + Vector2(m.T / 2.0, -m.T * 0.62 - 6.0 * (1.0 - a))
	var caixa := Rect2((pe - Vector2(tam.x / 2.0 + 11, 36)).round(), Vector2(tam.x + 22, 28).round())
	caixa.position.x = clampf(caixa.position.x, 8.0, m.size.x - caixa.size.x - 8.0)
	var borda := Color(0.16, 0.11, 0.26, a)
	var papel := Color(1.0, 0.98, 0.92, a)
	c.draw_rect(Rect2(caixa.position + Vector2(0, 3), caixa.size), Color(0, 0, 0, 0.25 * a))
	# cantos em degrau: balão de pixel art
	c.draw_rect(caixa.grow_individual(0, 3, 0, 3), borda)
	c.draw_rect(caixa.grow_individual(3, 0, 3, 0), borda)
	c.draw_colored_polygon(PackedVector2Array([Vector2(pe.x - 9, caixa.end.y + 2), Vector2(pe.x + 9, caixa.end.y + 2), Vector2(pe.x, caixa.end.y + 13)]), borda)
	c.draw_rect(caixa, papel)
	c.draw_colored_polygon(PackedVector2Array([Vector2(pe.x - 6, caixa.end.y - 1), Vector2(pe.x + 6, caixa.end.y - 1), Vector2(pe.x, caixa.end.y + 8)]), papel)
	c.draw_string(fonte, caixa.position + Vector2(11, 20), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, borda)
