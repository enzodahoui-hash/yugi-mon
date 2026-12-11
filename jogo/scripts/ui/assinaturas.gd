class_name Assinaturas
## As 12 Convergências "assinatura", cada uma com animação feita à mão (as outras 72 usam a
## animação montada por camadas em tela_estrategica.gd). Cada função desenha em `pai` e
## devolve quanto tempo dura até o pico do golpe.
##
## ctx: {"de": centro do time que usa, "alvo": centro do outro time, "alvos": [centros],
##       "pes": [pés dos alvos], "dir": 1 se o golpe vai para a direita, -1 se para a esquerda}

const E := preload("res://scripts/ui/efeitos_batalha.gd")


static func tocar(nome: String, pai: Control, ctx: Dictionary) -> float:
	match nome:
		"Sol Nascente": return _sol_nascente(pai, ctx)
		"Dilúvio Primordial": return _diluvio(pai, ctx)
		"Floresta Ancestral": return _floresta(pai, ctx)
		"Coração da Montanha": return _montanha(pai, ctx)
		"Olho do Furacão": return _furacao(pai, ctx)
		"Inverno Absoluto": return _inverno_absoluto(pai, ctx)
		"Brejo Abissal": return _brejo(pai, ctx)
		"Inverno Eterno": return _inverno_eterno(pai, ctx)
		"Despertar da Terra": return _despertar(pai, ctx)
		"Erupção Celeste": return _erupcao(pai, ctx)
		"Tempestade de Vapor": return _vapor(pai, ctx)
		"Primavera Congelada": return _primavera(pai, ctx)
	return 0.0


static func eh_assinatura(nome: String) -> bool:
	return nome in ["Sol Nascente", "Dilúvio Primordial", "Floresta Ancestral", "Coração da Montanha",
		"Olho do Furacão", "Inverno Absoluto", "Brejo Abissal", "Inverno Eterno", "Despertar da Terra",
		"Erupção Celeste", "Tempestade de Vapor", "Primavera Congelada"]


# ---------------------------------------------------------------- ajudas

static func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


static func _fase(p: float, a: float, b: float) -> float:
	return clampf((p - a) / maxf(0.001, b - a), 0.0, 1.0)


## Desenha o polígono só se ele tiver área (no começo das animações os pontos coincidem).
static func _poli(c: Control, pts: PackedVector2Array, cor: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	c.draw_colored_polygon(pts, cor)


static func _circulo_suave(c: Control, centro: Vector2, raio: float, cor: Color, camadas := 8) -> void:
	for i in camadas:
		var k := 1.0 - float(i) / camadas
		c.draw_circle(centro, raio * k, Color(cor, cor.a * (0.12 + 0.88 * (1.0 - k)) / camadas * 2.0))


# ---------------------------------------------------------------- Fogo + Fogo + Fogo
## Um sol nasce atrás do outro time, gira os raios e desaba sobre eles.
static func _sol_nascente(pai: Control, ctx: Dictionary) -> float:
	var alvo: Vector2 = ctx.alvo
	E.desenho(pai, func(c: Control, p: float):
		var sobe := _ease(_fase(p, 0.0, 0.55))
		var cai := _fase(p, 0.72, 1.0)
		var centro := alvo + Vector2(0, lerpf(260, -170, sobe)) + Vector2(0, 230 * cai * cai)
		var r := 120.0 + 40.0 * sobe + 260.0 * cai
		var a := 1.0 - _fase(p, 0.9, 1.0)
		for k in 16:
			var ang := p * 2.5 + TAU * k / 16.0
			var comp := r * (1.6 + 0.25 * sin(p * 20.0 + k))
			c.draw_line(centro + Vector2(cos(ang), sin(ang)) * r * 0.9, centro + Vector2(cos(ang), sin(ang)) * comp, Color(1.0, 0.75, 0.25, 0.5 * a), 10.0)
		_circulo_suave(c, centro, r * 1.5, Color(1.0, 0.45, 0.1, 0.8 * a))
		c.draw_circle(centro, r, Color(1.0, 0.62, 0.18, 0.95 * a))
		c.draw_circle(centro, r * 0.72, Color(1.0, 0.88, 0.5, a))
		c.draw_circle(centro, r * 0.4, Color(1, 1, 0.92, a)), 1.6)
	pai.get_tree().create_timer(1.2).timeout.connect(func(): E.impacto(pai, alvo, "fogo", 2.8))
	return 1.35


# ---------------------------------------------------------------- Água x3
## Uma onda gigante atravessa a arena e engole o outro lado.
static func _diluvio(pai: Control, ctx: Dictionary) -> float:
	var dir: float = ctx.dir
	var alvo: Vector2 = ctx.alvo
	E.desenho(pai, func(c: Control, p: float):
		var frente := lerpf(-200.0, 1480.0, _ease(p)) if dir > 0 else lerpf(1480.0, -200.0, _ease(p))
		var pts := PackedVector2Array()
		var topo := 140.0 + 40.0 * sin(p * 6.0)
		var base := 720.0
		var x0 := -300.0 if dir > 0 else 1580.0
		pts.append(Vector2(x0, base))
		for i in range(1, 41):
			var t := i / 40.0
			var x := lerpf(x0, frente, t)
			var crista := pow(t, 3.0)
			pts.append(Vector2(x, minf(base - 2.0, base - (base - topo) * crista - 30.0 * sin(t * 18.0 + p * 12.0) * t)))
		pts.append(Vector2(frente, base))
		var a := 1.0 - _fase(p, 0.85, 1.0)
		_poli(c, pts, Color(0.12, 0.42, 0.85, 0.78 * a))
		for i in 30:
			var t := i / 29.0
			var x := lerpf(x0, frente, t)
			var y := base - (base - topo) * pow(t, 3.0) - 30.0 * sin(t * 18.0 + p * 12.0) * t
			c.draw_circle(Vector2(x, y), 6.0 + 10.0 * t, Color(0.85, 0.95, 1.0, 0.8 * a * t)), 1.5)
	pai.get_tree().create_timer(0.9).timeout.connect(func():
		for pc in ctx.alvos:
			E.impacto(pai, pc, "agua", 1.6))
	return 1.25


# ---------------------------------------------------------------- Floresta x3
## Troncos ancestrais brotam do chão sob cada inimigo e se abrem em copa de folhas.
static func _floresta(pai: Control, ctx: Dictionary) -> float:
	var pes: Array = ctx.pes
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.88, 1.0)
		for i in pes.size():
			var base: Vector2 = pes[i]
			var cresce := _ease(_fase(p, 0.08 * i, 0.55 + 0.08 * i))
			var h := 330.0 * cresce
			var larg := 34.0
			_poli(c, PackedVector2Array([base + Vector2(-larg, 10), base + Vector2(larg, 10), base + Vector2(larg * 0.4, -h), base + Vector2(-larg * 0.4, -h)]), Color(0.36, 0.22, 0.1, a))
			for k in 5:
				var y := -h * (0.3 + 0.13 * k)
				var lado := 1.0 if k % 2 == 0 else -1.0
				c.draw_line(base + Vector2(0, y), base + Vector2(lado * 70.0 * cresce, y - 50.0 * cresce), Color(0.3, 0.18, 0.08, a), 7.0)
			var copa := _fase(p, 0.45 + 0.08 * i, 0.8)
			if copa > 0.0:
				_circulo_suave(c, base + Vector2(0, -h), 130.0 * copa, Color(0.25, 0.75, 0.3, 0.9 * a))
				c.draw_circle(base + Vector2(0, -h), 80.0 * copa, Color(0.35, 0.85, 0.35, 0.85 * a))
			# raízes no chão
			for k in 6:
				var ang := PI * k / 5.0
				c.draw_line(base, base + Vector2(cos(ang) * 110.0 * cresce, sin(ang) * 16.0), Color(0.4, 0.26, 0.12, a), 5.0), 1.5)
	for i in pes.size():
		var pc: Vector2 = ctx.alvos[i]
		pai.get_tree().create_timer(0.9 + 0.08 * i).timeout.connect(func(): E.impacto(pai, pc, "floresta", 1.5))
	return 1.3


# ---------------------------------------------------------------- Pedra x3
## Rochedos enormes caem do céu sobre cada inimigo, um depois do outro.
static func _montanha(pai: Control, ctx: Dictionary) -> float:
	var alvos: Array = ctx.alvos
	E.desenho(pai, func(c: Control, p: float):
		for i in alvos.size():
			var q := _fase(p, 0.12 * i, 0.55 + 0.12 * i)
			if q <= 0.0 or q >= 1.0:
				continue
			var pc: Vector2 = alvos[i]
			var pos := pc + Vector2(-120.0, -620.0) * (1.0 - q * q)
			var r := 95.0
			var pts := PackedVector2Array()
			for k in 9:
				var ang := TAU * k / 9.0 + q * 2.0
				pts.append(pos + Vector2(cos(ang), sin(ang)) * r * (0.8 + 0.2 * sin(k * 2.3)))
			_poli(c, pts, Color(0.45, 0.38, 0.32))
			c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.25, 0.2, 0.17), 4.0)
			c.draw_line(pos + Vector2(-30, -20), pos + Vector2(10, 15), Color(0.62, 0.55, 0.48), 5.0)
			for k in 4:
				c.draw_line(pos + Vector2(60 + k * 12, -80 - k * 22), pos + Vector2(110 + k * 12, -170 - k * 30), Color(1, 0.9, 0.7, 0.35), 3.0), 1.6)
	for i in alvos.size():
		var pc: Vector2 = alvos[i]
		pai.get_tree().create_timer(1.6 * (0.55 + 0.12 * i)).timeout.connect(func():
			E.impacto(pai, pc, "pedra", 2.0)
			E.anel(pai, pc + Vector2(0, 60), Color(0.8, 0.7, 0.55, 0.8), 220.0, 0.5, 0.3, 8.0))
	return 1.3


# ---------------------------------------------------------------- Vento x3
## Um furacão nasce no meio do outro time, gira cada vez mais rápido e explode.
static func _furacao(pai: Control, ctx: Dictionary) -> float:
	var alvo: Vector2 = ctx.alvo
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.88, 1.0)
		var forca := _ease(_fase(p, 0.0, 0.6))
		for k in 14:
			var y := 180.0 - k * 34.0
			var raio := (40.0 + k * 16.0) * forca
			var giro := p * 30.0 * (1.0 + k * 0.05)
			var pts := PackedVector2Array()
			for s in 25:
				var ang := giro + TAU * s / 24.0 * 0.75
				pts.append(alvo + Vector2(cos(ang) * raio, y + sin(ang) * raio * 0.22))
			c.draw_polyline(pts, Color(0.85, 0.95, 1.0, (0.25 + 0.04 * k) * a), 4.0)
		for k in 20:
			var ang := p * 18.0 + k * 1.7
			var rr := 60.0 + fmod(k * 37.0, 180.0) * forca
			c.draw_circle(alvo + Vector2(cos(ang) * rr, -k * 18.0 + 120.0 + sin(ang) * rr * 0.2), 4.0, Color(0.7, 1.0, 0.8, 0.8 * a)), 1.6)
	pai.get_tree().create_timer(1.25).timeout.connect(func():
		E.impacto(pai, alvo, "vento", 2.4)
		for pc in ctx.alvos:
			E.impacto(pai, pc, "vento", 1.2))
	return 1.35


# ---------------------------------------------------------------- Neve x3
## A tela congela das bordas para dentro, cristais gigantes prendem cada inimigo e estilhaçam.
static func _inverno_absoluto(pai: Control, ctx: Dictionary) -> float:
	var alvos: Array = ctx.alvos
	var pes: Array = ctx.pes
	E.desenho(pai, func(c: Control, p: float):
		var gelo := _ease(_fase(p, 0.0, 0.5))
		var a := 1.0 - _fase(p, 0.9, 1.0)
		var borda := 220.0 * gelo
		for k in 12:
			var t := k / 12.0
			c.draw_rect(Rect2(0, 0, 1280, borda * (1.0 - t)), Color(0.8, 0.92, 1.0, 0.05 * a))
			c.draw_rect(Rect2(0, 720 - borda * (1.0 - t), 1280, borda * (1.0 - t)), Color(0.8, 0.92, 1.0, 0.05 * a))
		for i in alvos.size():
			var cresce := _ease(_fase(p, 0.25 + 0.07 * i, 0.7))
			var base: Vector2 = pes[i]
			for k in 5:
				var ang := -PI / 2 + (k - 2) * 0.35
				var comp := (180.0 + 60.0 * (1 - absf(k - 2) / 2.0)) * cresce
				var ponta := base + Vector2(cos(ang), sin(ang)) * comp
				var lado := Vector2(-sin(ang), cos(ang)) * 22.0
				_poli(c, PackedVector2Array([base + lado, base - lado, ponta]), Color(0.7, 0.88, 1.0, 0.75 * a))
				c.draw_line(base, ponta, Color(1, 1, 1, 0.9 * a), 2.0), 1.6)
	pai.get_tree().create_timer(1.2).timeout.connect(func():
		for pc in alvos:
			E.impacto(pai, pc, "neve", 1.8))
	return 1.35


# ---------------------------------------------------------------- Pântano x3
## Um poço escuro se abre sob o outro time; ondas de lodo sobem e os engolem.
static func _brejo(pai: Control, ctx: Dictionary) -> float:
	var alvo: Vector2 = ctx.alvo
	var pes: Array = ctx.pes
	var chao := alvo + Vector2(0, 95)
	E.desenho(pai, func(c: Control, p: float):
		var abre := _ease(_fase(p, 0.0, 0.45))
		var a := 1.0 - _fase(p, 0.88, 1.0)
		for k in 6:
			var r := (380.0 - k * 50.0) * abre
			var pts := PackedVector2Array()
			for s in 33:
				var ang := TAU * s / 32.0
				pts.append(chao + Vector2(cos(ang) * r, sin(ang) * r * 0.26))
			_poli(c, pts, Color(0.16 - k * 0.02, 0.2 - k * 0.025, 0.1, 0.35 * a))
		var sobe := _fase(p, 0.4, 0.85)
		for base in pes:
			for k in 3:
				var x: float = base.x + (k - 1) * 40.0
				var h := 260.0 * sin(sobe * PI) * (0.7 + 0.15 * k)
				var pts2 := PackedVector2Array([Vector2(x - 26, base.y + 8), Vector2(x + 26, base.y + 8), Vector2(x + 8 * sin(p * 9.0 + k), base.y - h)])
				_poli(c, pts2, Color(0.3, 0.38, 0.16, 0.85 * a))
		for k in 14:
			var bx := chao.x + sin(k * 12.9) * 300.0 * abre
			var by := chao.y - fmod(p * 300.0 + k * 40.0, 200.0)
			c.draw_arc(Vector2(bx, by), 6.0 + k % 3 * 3.0, 0, TAU, 12, Color(0.6, 0.8, 0.35, 0.7 * a), 2.0), 1.6)
	pai.get_tree().create_timer(1.15).timeout.connect(func():
		for pc in ctx.alvos:
			E.impacto(pai, pc, "pantano", 1.6))
	return 1.3


# ---------------------------------------------------------------- Água + Neve + Vento
## Uma nevasca varre a arena na diagonal com lanças de gelo que cravam no outro time.
static func _inverno_eterno(pai: Control, ctx: Dictionary) -> float:
	var dir: float = ctx.dir
	var alvos: Array = ctx.alvos
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.9, 1.0)
		for k in 90:
			var sm := k * 7.31
			var x := fmod(sm * 53.0 + p * 1600.0 * dir, 1400.0) - 60.0
			if dir < 0:
				x = 1340.0 - x
			var y := fmod(sm * 31.0 + p * 500.0, 720.0)
			c.draw_line(Vector2(x, y), Vector2(x - 26.0 * dir, y - 8.0), Color(0.9, 0.96, 1.0, 0.6 * a), 2.0)
		for i in alvos.size():
			for k in 3:
				var q := _fase(p, 0.3 + 0.1 * k + 0.05 * i, 0.55 + 0.1 * k + 0.05 * i)
				if q <= 0.0 or q >= 1.0:
					continue
				var fim: Vector2 = alvos[i] + Vector2((k - 1) * 30.0, (k - 1) * 20.0)
				var ini := fim + Vector2(-500.0 * dir, -400.0)
				var pos := ini.lerp(fim, q)
				var d := (fim - ini).normalized()
				var lado := Vector2(-d.y, d.x) * 9.0
				_poli(c, PackedVector2Array([pos + d * 40.0, pos - d * 50.0 + lado, pos - d * 50.0 - lado]), Color(0.75, 0.92, 1.0, 0.95)), 1.6)
	pai.get_tree().create_timer(1.15).timeout.connect(func():
		for pc in alvos:
			E.impacto(pai, pc, "neve", 1.4)
			E.impacto(pai, pc, "agua", 1.0))
	return 1.3


# ---------------------------------------------------------------- Floresta + Pedra + Pântano
## O chão racha de ponta a ponta; pilares de rocha e cipós rompem sob o outro time.
static func _despertar(pai: Control, ctx: Dictionary) -> float:
	var de: Vector2 = ctx.de
	var pes: Array = ctx.pes
	var origem := de + Vector2(0, 100)
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.9, 1.0)
		var racha := _ease(_fase(p, 0.0, 0.4))
		for base in pes:
			var pts := PackedVector2Array([origem])
			for s in 8:
				var t := (s + 1) / 8.0 * racha
				pts.append(origem.lerp(base, t) + Vector2(0, sin(s * 2.7) * 14.0))
			c.draw_polyline(pts, Color(1.0, 0.65, 0.25, 0.85 * a), 5.0)
			c.draw_polyline(pts, Color(0.12, 0.08, 0.05, a), 2.0)
		var sobe := _ease(_fase(p, 0.38, 0.75))
		for base in pes:
			for k in 3:
				var x: float = base.x + (k - 1) * 56.0
				var h := (150.0 + 40.0 * k) * sobe
				_poli(c, PackedVector2Array([Vector2(x - 24, base.y + 10), Vector2(x + 24, base.y + 10), Vector2(x + 12, base.y - h), Vector2(x - 14, base.y - h + 12)]), Color(0.5, 0.42, 0.34, a))
			for k in 4:
				var pts2 := PackedVector2Array()
				for s in 12:
					var t := s / 11.0
					pts2.append(base + Vector2((k - 1.5) * 30.0 + sin(t * 8.0 + k) * 18.0, -t * 260.0 * sobe))
				c.draw_polyline(pts2, Color(0.3, 0.6, 0.25, a), 5.0), 1.6)
	pai.get_tree().create_timer(1.15).timeout.connect(func():
		for pc in ctx.alvos:
			E.impacto(pai, pc, "pedra", 1.5)
			E.impacto(pai, pc, "floresta", 1.0))
	return 1.3


# ---------------------------------------------------------------- Fogo + Pedra + Vento
## Meteoros em chamas, puxados pelo vento, caem em sequência sobre o outro time.
static func _erupcao(pai: Control, ctx: Dictionary) -> float:
	var dir: float = ctx.dir
	var alvos: Array = ctx.alvos
	var quedas: Array = []
	for i in 7:
		var pc: Vector2 = alvos[i % alvos.size()]
		quedas.append({"fim": pc + Vector2(randf_range(-60, 60), randf_range(-30, 40)), "t0": 0.08 * i})
	E.desenho(pai, func(c: Control, p: float):
		for q in quedas:
			var f := _fase(p, q.t0, q.t0 + 0.45)
			if f <= 0.0 or f >= 1.0:
				continue
			var fim: Vector2 = q.fim
			var ini := fim + Vector2(-520.0 * dir, -640.0)
			var pos := ini.lerp(fim, f * f)
			var d := (fim - ini).normalized()
			for k in 8:
				c.draw_circle(pos - d * k * 22.0, 30.0 - k * 3.2, Color(1.0, 0.5 - k * 0.04, 0.1, 0.7 - k * 0.08))
			c.draw_circle(pos, 26.0, Color(0.4, 0.3, 0.25))
			c.draw_circle(pos + Vector2(-6, -6), 12.0, Color(1.0, 0.7, 0.3)), 1.6)
	for q in quedas:
		var fim: Vector2 = q.fim
		pai.get_tree().create_timer(1.6 * (q.t0 + 0.45)).timeout.connect(func(): E.impacto(pai, fim, "fogo", 1.2))
	return 1.35


# ---------------------------------------------------------------- Água + Fogo + Vento
## Nuvens de vapor fervente cobrem o céu e raios caem sobre cada inimigo.
static func _vapor(pai: Control, ctx: Dictionary) -> float:
	var alvos: Array = ctx.alvos
	var alvo: Vector2 = ctx.alvo
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.9, 1.0)
		var nuvem := _ease(_fase(p, 0.0, 0.4))
		for k in 10:
			var x := alvo.x + (k - 4.5) * 80.0
			_circulo_suave(c, Vector2(x, 90.0 + sin(k * 1.9) * 20.0), 90.0 * nuvem, Color(0.85, 0.85, 0.92, 0.7 * a), 5)
		for i in alvos.size():
			var q := _fase(p, 0.45 + 0.1 * i, 0.6 + 0.1 * i)
			if q <= 0.0 or q >= 1.0:
				continue
			var fim: Vector2 = alvos[i]
			var pts := PackedVector2Array([Vector2(fim.x + 30, 110)])
			for s in 8:
				var t := (s + 1) / 8.0
				pts.append(Vector2(fim.x + 30, 110).lerp(fim, t) + Vector2(sin(s * 5.1 + i) * 26.0, 0))
			c.draw_polyline(pts, Color(0.7, 0.85, 1.0, 0.6), 14.0)
			c.draw_polyline(pts, Color(1, 1, 1, 1), 4.0), 1.6)
	for i in alvos.size():
		var pc: Vector2 = alvos[i]
		pai.get_tree().create_timer(1.6 * (0.6 + 0.1 * i)).timeout.connect(func():
			E.impacto(pai, pc, "agua", 1.3)
			E.impacto(pai, pc, "fogo", 0.9))
	return 1.35


# ---------------------------------------------------------------- Água + Floresta + Neve
## Flores de gelo desabrocham sob cada inimigo e explodem em pétalas cristalinas.
static func _primavera(pai: Control, ctx: Dictionary) -> float:
	var pes: Array = ctx.pes
	E.desenho(pai, func(c: Control, p: float):
		var a := 1.0 - _fase(p, 0.9, 1.0)
		for i in pes.size():
			var base: Vector2 = pes[i] + Vector2(0, -60)
			var abre := _ease(_fase(p, 0.1 + 0.08 * i, 0.6 + 0.08 * i))
			var giro := p * 1.5
			for k in 8:
				var ang := giro + TAU * k / 8.0
				var d := Vector2(cos(ang), sin(ang) * 0.6)
				var lado := Vector2(-d.y, d.x)
				var comp := 150.0 * abre
				_poli(c, PackedVector2Array([base, base + d * comp * 0.5 + lado * 34.0 * abre, base + d * comp, base + d * comp * 0.5 - lado * 34.0 * abre]),
					Color(0.75, 0.92, 1.0, 0.55 * a) if k % 2 == 0 else Color(0.6, 1.0, 0.75, 0.55 * a))
			c.draw_circle(base, 26.0 * abre, Color(1, 1, 1, 0.9 * a))
			var explode := _fase(p, 0.7, 1.0)
			if explode > 0.0:
				for k in 16:
					var ang := TAU * k / 16.0 + i
					c.draw_circle(base + Vector2(cos(ang), sin(ang)) * 260.0 * explode, 7.0 * (1.0 - explode) + 2.0, Color(0.85, 1.0, 0.95, (1.0 - explode))), 1.6)
	pai.get_tree().create_timer(1.15).timeout.connect(func():
		for pc in ctx.alvos:
			E.impacto(pai, pc, "neve", 1.3)
			E.impacto(pai, pc, "floresta", 1.0))
	return 1.3
