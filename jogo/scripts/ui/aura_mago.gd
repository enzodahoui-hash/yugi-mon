class_name AuraMago
extends RefCounted
## Aura do mago (M4, aprovado em 26/12): uma relíquia de nível 7, 9 ou 10 presa num espírito equipado acende uma aura
## em volta do mago, cada vez mais forte. Só visual: não muda luta nenhuma. A cor é a do conjunto da relíquia.
## Desliga em Trajes → Efeitos do mago (Jogador.mundo.aura_reliquias = false).

const NIVEIS := [7, 9, 10]


## A relíquia equipada de nível mais alto ({} se nenhuma). A peça de armadura reforçada acende igual (E2).
static func fonte(j: Jogador) -> Dictionary:
	var m := {}
	for sid in j.espiritos_equipados:
		for uid in j.espiritos.get(sid, {}).get("reliquias", []):
			var r := Reliquias.buscar(j, String(uid)) if String(uid) != "" else {}
			if not r.is_empty() and int(r.nivel) > int(m.get("nivel", 0)):
				m = r
	return m


static func grau_do_nivel(n: int) -> int:
	return NIVEIS.filter(func(x): return n >= x).size()


static func grau(j: Jogador) -> int:
	return grau_do_nivel(maxi(int(fonte(j).get("nivel", 0)), int(Armadura.mais_reforcada(j).get("nv", 0))))


static func ligada(j: Jogador) -> bool:
	return bool(j.mundo.get("aura_reliquias", true))


static func cor(j: Jogador) -> Color:
	var r := fonte(j)
	var p := Armadura.mais_reforcada(j)
	if int(p.get("nv", 0)) > int(r.get("nivel", 0)):
		return Color(String(Armadura.conjunto(p).cor)).lightened(0.2)
	if r.is_empty():
		return Color.WHITE
	return Tema.cor_elemento(String(Reliquias.conjunto(String(r.id)).get("tipos", ["neutro"])[0])).lightened(0.2)


## Desenha atrás do mago. `pe`: meio dos pés; `esc`: 1 no mapa (mago de ~70 px).
static func desenhar(c: CanvasItem, pe: Vector2, g: int, cr: Color, t: float, esc := 1.0) -> void:
	if g <= 0:
		return
	var claro := cr.lerp(Color.WHITE, 0.55)
	var pulso := 0.85 + 0.15 * sin(t * 2.2)
	# o chão aceso
	c.draw_set_transform(pe, 0.0, Vector2(esc, esc * 0.4))
	for i in 4:
		c.draw_circle(Vector2.ZERO, 40.0 + g * 3.0 - i * 8.0, Color(cr, (0.10 + 0.04 * g) * pulso))
	if g == 3:
		c.draw_arc(Vector2.ZERO, 46.0, 0, TAU, 48, Color(claro, 0.7 * pulso), 2.5)
	# o brilho em volta do corpo
	c.draw_set_transform(pe - Vector2(0, 38 * esc), 0.0, Vector2(esc, esc * 1.35))
	for i in 5:
		c.draw_circle(Vector2.ZERO, 36.0 + g * 3.0 - i * 5.0, Color(cr, 0.035 + 0.02 * g))
	# as línguas de luz que sobem, das de fora (baixas) para as do meio (altas)
	c.draw_set_transform(pe, 0.0, Vector2(esc, esc))
	var n: int = [0, 5, 7, 9][g]
	for i in n:
		var u := i / float(n - 1) * 2.0 - 1.0
		var h: float = [0.0, 62.0, 96.0, 128.0][g] * (1.0 - 0.38 * absf(u)) * (0.82 + 0.18 * sin(t * (3.1 + i % 3) + i * 1.9))
		var x := u * (28.0 + g * 4.0)
		var y := -5.0 + (1.0 - absf(u)) * 6.0
		var w := 8.0 + g * 1.4
		var s := sin(t * 2.6 + i * 1.4) * 5.0
		_lingua(c, Vector2(x, y), w, h, s + u * 5.0, Color(cr, 0.42 + 0.11 * g))
		if g >= 2:
			_lingua(c, Vector2(x, y), w * 0.45, h * 0.62, s * 0.6 + u * 3.0, Color(claro, 0.40 + 0.12 * g))
	# faíscas
	for i in [0, 4, 8, 12][g]:
		var f := fposmod(t * (0.32 + 0.06 * (i % 3)) + i * 0.173, 1.0)
		var p := Vector2(sin(i * 2.1 + t * 0.9) * (26.0 + g * 3.0), -6.0 - f * (56.0 + g * 16.0))
		var r := 3.0 if i % 3 == 0 else 2.0
		c.draw_rect(Rect2(p, Vector2(r, r)), Color(claro, (1.0 - f) * 0.95))
	if g == 3:  # três estrelas girando em volta
		for i in 3:
			var a := t * 1.5 + i * TAU / 3.0
			var p := Vector2(cos(a) * 38.0, -40.0 + sin(a) * 12.0)
			var pts := PackedVector2Array()
			for k in 8:
				pts.append(p + Vector2.from_angle(k * PI / 4.0) * (6.0 if k % 2 == 0 else 2.2))
			c.draw_colored_polygon(pts, Color(claro, 0.95))
	c.draw_set_transform(Vector2.ZERO)


static func _lingua(c: CanvasItem, p: Vector2, w: float, h: float, s: float, cr: Color) -> void:
	var nada := Color(cr, 0.0)
	var meio := Color(cr, cr.a * 0.85)
	c.draw_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(w, 0), p + Vector2(w * 0.7 + s * 0.4, -h * 0.5), p + Vector2(s, -h), p + Vector2(-w * 0.7 + s * 0.4, -h * 0.5)]),
		PackedColorArray([Color(cr, cr.a * 0.6), Color(cr, cr.a * 0.6), meio, nada, meio]))
