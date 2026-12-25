class_name AnimGolpes
extends RefCounted
## Animações próprias da expansão de golpes (H3), em cima dos efeitos de EfeitosBatalha:
## um motivo para cada golpe de lendária (e a Página Final do Grimorix), a faixa com o nome das
## assinaturas e lendárias e a aura dos golpes de apoio. As telas chamam só com efeitos completos.

const COR_REINO := {"fogo": "#ff6a2e", "agua": "#3fa6ff", "floresta": "#58c94a", "pedra": "#b08a5a",
	"vento": "#bfe8ff", "neve": "#e8f6ff", "pantano": "#9a5cc8"}


## Faixa com o nome do golpe no meio da tela (assinaturas e lendárias).
static func faixa_nome(pai: Node, nome: String, cor: Color, lendario := false) -> void:
	var l := Tema.label(nome, 40 if lendario else 30, cor.lightened(0.45), true)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, 60)
	l.position = Vector2(-80, 62)  # no alto, entre os painéis, sem cobrir o número do dano
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel()
	tw.tween_property(l, "position:x", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.2)
	tw.chain().tween_interval(0.9)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(l.queue_free)


## Golpe de apoio: aura subindo e anel no chão de quem usou.
static func apoio(pai: Node, centro: Vector2, base: Vector2, el: String) -> void:
	var cor := Tema.cor_elemento(el if el != "neutro" else "vento")
	EfeitosBatalha.aura(pai, base, centro, el if el != "neutro" else "vento", 0.7)
	EfeitosBatalha.anel(pai, base, Color(cor, 0.9), 110.0, 0.6, 0.32, 5.0)
	EfeitosBatalha.particulas(pai, base, {"m": "brilho", "qtd": 24, "vida": 0.9, "dir": Vector2.UP, "abertura": 25.0,
		"vel": [120, 260], "raio": 50.0, "escala": [0.12, 0.3], "add": true, "cores": [Color.WHITE, cor, Color(cor, 0)]})


## Motivo de cada golpe de lendária. Devolve quanto tempo esperar antes do impacto.
static func motivo(pai: Node, gid: String, c_atac: Vector2, c_alvo: Vector2, base_alvo: Vector2, el: String) -> float:
	var cor := Tema.cor_elemento(el if el != "neutro" else "vento")
	match gid:
		"garra_constelada":  # garra dourada: 5 arranhões rápidos em X
			for i in 5:
				var ang := (PI / 4.0) * (1 if i % 2 == 0 else -1)
				var d := Vector2(cos(ang), sin(ang)) * 90.0
				var p0 := c_alvo + Vector2(-30 + i * 15, -20)
				pai.get_tree().create_timer(i * 0.09).timeout.connect(func():
					var _f := func(c: Control, t: float):
						var col := Color("#ffd84d")
						col.a = 1.0 - t
						c.draw_line(p0 - d, p0 - d + d * 2.0 * minf(1.0, t * 3.0), col, 7.0 * (1.0 - t * 0.5))
					EfeitosBatalha.desenho(pai, _f, 0.35))
			EfeitosBatalha.particulas(pai, c_atac, {"m": "brilho", "qtd": 18, "vida": 0.6, "raio": 60.0, "vel": [20, 80],
				"escala": [0.1, 0.25], "add": true, "cores": [Color("#fff6b0"), Color("#ffd84d"), Color(1, 0.8, 0.2, 0)]})
			return 0.55
		"grito_racha_montanhas":  # anéis de som saindo do bico e rachaduras no chão
			for i in 4:
				pai.get_tree().create_timer(i * 0.12).timeout.connect(func():
					EfeitosBatalha.anel(pai, c_atac, Color(cor.lightened(0.4), 0.85), 260.0, 0.45, 0.8, 6.0))
			EfeitosBatalha.particulas(pai, base_alvo, {"m": "lasca", "qtd": 26, "vida": 1.0, "dir": Vector2.UP, "abertura": 50.0,
				"vel": [300, 700], "grav": Vector2(0, 1300), "escala": [0.3, 0.6], "cores": [Color("#b08a5a"), Color("#5a4630")]})
			return 0.5
		"canto_sob_o_gelo":  # notas de luz azul e cristais subindo
			EfeitosBatalha.particulas(pai, c_atac, {"m": "brilho", "qtd": 30, "vida": 1.1, "dir": Vector2.UP, "abertura": 70.0,
				"vel": [80, 220], "raio": 70.0, "escala": [0.15, 0.35], "add": true, "cores": [Color("#e8fbff"), Color("#5fc0ff"), Color(0.3, 0.6, 1, 0)]})
			EfeitosBatalha.particulas(pai, base_alvo, {"tex": "cristal", "qtd": 16, "vida": 0.9, "dir": Vector2.UP, "abertura": 20.0,
				"vel": [200, 420], "caixa": Vector2(160, 10), "cores": [Color("#e8fbff"), Color("#8fe3ff")]})
			return 0.6
		"sete_reinos", "pagina_final":  # sete raios, um de cada reino, que viram um feixe branco
			var i := 0
			for e in COR_REINO:
				var ce := Color(String(COR_REINO[e]))
				var origem := c_atac + Vector2(0, -40).rotated(i * TAU / 7.0)
				pai.get_tree().create_timer(i * 0.07).timeout.connect(func():
					var _f := func(c: Control, t: float):
						var col := ce
						col.a = 1.0 - t
						c.draw_line(origem, origem.lerp(c_alvo, minf(1.0, t * 2.5)), col, 9.0)
					EfeitosBatalha.desenho(pai, _f, 0.45))
				i += 1
			pai.get_tree().create_timer(0.55).timeout.connect(func():
				EfeitosBatalha.luz(pai, "risco", c_atac.lerp(c_alvo, 0.5), Color(1, 1, 1, 0.95), 600, 1100, 0.5, true))
			return 0.75
		"punho_invicto":  # quatro punhos de elementos diferentes
			var ordem := ["fogo", "pedra", "neve", "vento"]
			for k in 4:
				var ek: String = ordem[k]
				pai.get_tree().create_timer(k * 0.12).timeout.connect(func():
					EfeitosBatalha.clarao(pai, c_alvo + Vector2(randf_range(-30, 30), randf_range(-30, 30)), Tema.cor_elemento(ek), 70.0, 0.25))
			return 0.5
		"mare_da_lua_cheia":  # lua cheia atrás da arena e gotas de luz prateada
			EfeitosBatalha.luz(pai, "brilho", Vector2(640, 120), Color("#f2f4ff"), 120, 320, 1.4, true)
			EfeitosBatalha.particulas(pai, Vector2(640, -20), {"m": "brilho", "qtd": 40, "vida": 1.2, "dir": Vector2.DOWN, "abertura": 20.0,
				"vel": [260, 480], "caixa": Vector2(560, 10), "escala": [0.08, 0.2], "add": true, "cores": [Color.WHITE, Color("#cfd8ff"), Color(0.8, 0.85, 1, 0)]})
			return 0.6
		"estouro_de_trovao":  # o touro atravessa a tela com raios atrás
			var faixa := EfeitosBatalha.luz(pai, "risco", Vector2(-100, c_alvo.y), Color("#fff27a"), 900, 1300, 0.5, true, 0.0, 0.3)
			faixa.create_tween().tween_property(faixa, "position:x", 1400.0, 0.4)
			for k in 3:
				EfeitosBatalha.luz(pai, "risco", Vector2(300 + k * 300, 200), Color("#fff6b0"), 400, 600, 0.3, true).rotation = PI / 2
			return 0.45
		"floresta_desperta":  # raízes prendem o alvo e frutos de luz
			for k in 5:
				EfeitosBatalha.luz(pai, "risco", base_alvo + Vector2(-60 + k * 30, -40), Color("#58c94a"), 60, 200, 0.6, false).rotation = PI / 2 + randf_range(-0.4, 0.4)
			EfeitosBatalha.particulas(pai, c_atac, {"m": "brilho", "qtd": 14, "vida": 0.9, "raio": 60.0, "vel": [30, 90],
				"escala": [0.15, 0.3], "add": true, "cores": [Color("#fff6b0"), Color("#ffb347"), Color(1, 0.6, 0.2, 0)]})
			return 0.55
		"inverno_milenar":  # neve cai das araucárias e raízes geladas sobem no alvo
			EfeitosBatalha.particulas(pai, c_atac + Vector2(0, -90), {"m": "brilho", "qtd": 34, "vida": 1.1, "dir": Vector2.DOWN, "abertura": 30.0,
				"vel": [60, 160], "caixa": Vector2(110, 10), "escala": [0.1, 0.24], "cores": [Color.WHITE, Color("#d5efff"), Color(0.8, 0.93, 1, 0)]})
			for k in 5:
				EfeitosBatalha.luz(pai, "risco", base_alvo + Vector2(-64 + k * 32, -44), Color("#9fdcff") if k % 2 == 0 else Color("#7a5636"),
					60, 220, 0.7, k % 2 == 0).rotation = PI / 2 + (k - 2) * -0.16
			EfeitosBatalha.particulas(pai, base_alvo, {"tex": "cristal", "qtd": 14, "vida": 0.9, "dir": Vector2.UP, "abertura": 26.0,
				"vel": [180, 380], "caixa": Vector2(130, 10), "cores": [Color("#f2fbff"), Color("#8fe3ff")]})
			return 0.6
		"codigo_primordial":  # runas acendem em fila e o feixe dourado
			for k in 6:
				pai.get_tree().create_timer(k * 0.05).timeout.connect(func():
					EfeitosBatalha.clarao(pai, c_atac + Vector2(0, 90 - k * 34), Color("#ffd76a"), 26.0, 0.25))
			pai.get_tree().create_timer(0.34).timeout.connect(func():
				var feixe := func(c: Control, t: float):
					c.draw_line(c_atac + Vector2(0, -80), c_alvo, Color(1, 0.84, 0.4, 1.0 - t), 22.0 * (1.0 - t))
					c.draw_line(c_atac + Vector2(0, -80), c_alvo, Color(1, 1, 0.9, 1.0 - t), 8.0 * (1.0 - t))
				EfeitosBatalha.desenho(pai, feixe, 0.4))
			return 0.65
		"cancao_do_bosque":  # folhas e notas rodando em volta do alvo
			for k in 3:
				pai.get_tree().create_timer(k * 0.13).timeout.connect(func():
					EfeitosBatalha.anel(pai, c_atac, Color(0.6, 0.95, 0.75, 0.8), 230.0, 0.6, 0.8, 5.0))
			EfeitosBatalha.particulas(pai, c_alvo, {"m": "brilho", "qtd": 36, "vida": 1.1, "raio": 110.0, "vel": [5, 20], "tangencial": [220, 300],
				"escala": [0.1, 0.24], "cores": [Color("#d9f7a8"), Color("#6fcf5a"), Color(0.4, 0.8, 0.7, 0)]})
			return 0.6
		"veu_da_aurora":  # faixas de aurora descem do céu
			var cores_a := [Color("#5cf2a8"), Color("#8a6bff"), Color("#58d8ff"), Color("#b07bff"), Color("#5cf2a8")]
			for k in 5:
				EfeitosBatalha.luz(pai, "risco", Vector2(c_alvo.x - 180 + k * 90, c_alvo.y - 130), Color(cores_a[k], 0.8), 200, 620, 0.9, true).rotation = PI / 2 + (k - 2) * 0.06
			return 0.6
		"mare_suspensa":  # lua clara e o mar que sobe e cai
			EfeitosBatalha.luz(pai, "brilho", c_atac, Color("#eef3ff"), 80, 340, 1.0, true)
			var onda := func(c: Control, t: float):  # some nas pontas para não virar uma caixa
				var sobe := sin(minf(t * 1.6, 1.0) * PI * 0.5) * (1.0 - maxf(0.0, t - 0.7) / 0.3)
				var some := 1.0 - maxf(0.0, t - 0.75) / 0.25
				for camada in 3:
					var pts := PackedVector2Array()
					var meia := 230.0 - camada * 34.0
					for k in 33:
						var u := k / 32.0 * 2.0 - 1.0
						pts.append(base_alvo + Vector2(u * meia, 10.0 - sobe * (200.0 - camada * 46.0) * pow(maxf(0.0, 1.0 - u * u), 0.8) + sin(k * 0.8 + t * 13.0 + camada) * 6.0 * (1.0 - absf(u))))
					for k in range(31, 0, -1):
						var u2 := k / 32.0 * 2.0 - 1.0
						pts.append(base_alvo + Vector2(u2 * meia, 12.0 + 26.0 * sqrt(maxf(0.0, 1.0 - u2 * u2))))
					c.draw_colored_polygon(pts, Color([Color("#2f7fc4"), Color("#4fb0ea"), Color("#a9e4ff")][camada], 0.42 * some))
			EfeitosBatalha.desenho(pai, onda, 0.9)
			return 0.7
		"silencio_branco":  # floco gigante no chão e branco parado
			var floco := func(c: Control, t: float):
				var r := 190.0 * minf(1.0, t * 2.5)
				var cor_f := Color(0.86, 0.96, 1.0, 1.0 - t * t)
				for k in 6:
					var d := Vector2.from_angle(k * TAU / 6.0)
					var p := func(v: Vector2) -> Vector2: return base_alvo + Vector2(v.x, v.y * 0.4)
					c.draw_line(base_alvo, p.call(d * r), cor_f, 7.0)
					for f: float in [0.5, 0.75]:
						c.draw_line(p.call(d * r * f), p.call(d * r * f + d.rotated(0.8) * r * 0.24), cor_f, 5.0)
						c.draw_line(p.call(d * r * f), p.call(d * r * f + d.rotated(-0.8) * r * 0.24), cor_f, 5.0)
			EfeitosBatalha.desenho(pai, floco, 0.95)
			EfeitosBatalha.particulas(pai, base_alvo, {"tex": "cristal", "qtd": 18, "vida": 1.0, "dir": Vector2.UP, "abertura": 14.0,
				"vel": [160, 420], "caixa": Vector2(150, 10), "cores": [Color.WHITE, Color("#bfe8ff")]})
			return 0.65
		"galope_da_tempestade":  # nuvem atravessa e os raios caem depois
			EfeitosBatalha.particulas(pai, c_atac.lerp(c_alvo, 0.5), {"m": "fumaca", "qtd": 34, "vida": 0.8, "caixa": Vector2(absf(c_alvo.x - c_atac.x) * 0.5, 60),
				"vel": [40, 120], "escala": [0.8, 1.7], "cores": [Color(0.85, 0.88, 0.95, 0.0), Color(0.75, 0.79, 0.88, 0.75), Color(0.6, 0.64, 0.75, 0)]})
			for k in 4:
				pai.get_tree().create_timer(0.18 + k * 0.08).timeout.connect(func():
					var x: float = lerpf(c_atac.x, c_alvo.x, (k + 1) / 4.0)
					EfeitosBatalha.luz(pai, "risco", Vector2(x, 210), Color("#ffe773"), 420, 640, 0.28, true).rotation = PI / 2
					EfeitosBatalha.clarao(pai, Vector2(x, lerpf(c_atac.y, c_alvo.y, (k + 1) / 4.0)), Color("#fff6b0"), 60.0, 0.2))
			return 0.6
		"meio_dia_eterno":  # a estrela cresce e a coluna de sol desce
			EfeitosBatalha.luz(pai, "brilho", c_atac + Vector2(0, -90), Color("#fff3b0"), 40, 300, 0.7, true)
			pai.get_tree().create_timer(0.3).timeout.connect(func():
				var coluna := func(c: Control, t: float):  # luz mais forte no meio, sem borda dura
					var l := 150.0 * sin(minf(1.0, t * 1.15) * PI)
					for k in 9:
						var w := l * (1.0 - k / 9.0)
						c.draw_rect(Rect2(c_alvo.x - w * 0.5, -20, w, base_alvo.y + 20), Color(1, 0.7 + k * 0.03, 0.25 + k * 0.07, 0.13))
						c.draw_set_transform(Vector2(c_alvo.x, base_alvo.y), 0.0, Vector2(1.0, 0.3))
						c.draw_circle(Vector2.ZERO, w * 0.5, Color(1, 0.7 + k * 0.03, 0.25 + k * 0.07, 0.13))
						c.draw_set_transform(Vector2.ZERO)
				EfeitosBatalha.desenho(pai, coluna, 0.55)
				EfeitosBatalha.anel(pai, base_alvo, Color("#ffb347"), 200.0, 0.5, 0.35, 10.0))
			return 0.75
		"tempestade_engolida":  # chuva pesada e raios sobre o alvo
			EfeitosBatalha.particulas(pai, Vector2(c_alvo.x, 70), {"m": "fumaca", "qtd": 26, "vida": 1.1, "caixa": Vector2(170, 24),
				"vel": [10, 40], "escala": [0.9, 1.6], "cores": [Color(0.35, 0.42, 0.5, 0), Color(0.35, 0.42, 0.5, 0.85), Color(0.3, 0.36, 0.45, 0)]})
			EfeitosBatalha.particulas(pai, Vector2(c_alvo.x, 90), {"tex": "gota", "qtd": 46, "vida": 0.7, "dir": Vector2.DOWN, "abertura": 4.0,
				"vel": [560, 760], "caixa": Vector2(170, 10), "cores": [Color("#e8fbff"), Color("#58c4d8")]})
			for k in 3:
				pai.get_tree().create_timer(0.2 + k * 0.13).timeout.connect(func():
					EfeitosBatalha.luz(pai, "risco", Vector2(c_alvo.x - 70 + k * 70, 220), Color("#ffe773"), 380, 600, 0.26, true).rotation = PI / 2)
			return 0.7
		"polo_invertido":  # linhas de força puxam o alvo e o martelo cai
			var campo := func(c: Control, t: float):
				for k in 5:
					var alt := (k - 2) * 62.0
					var pts := PackedVector2Array()
					for i in 25:
						var u := i / 24.0
						pts.append(c_alvo.lerp(c_atac, u) + Vector2(0, alt * sin(u * PI) * (1.0 + 0.1 * sin(t * 20.0 + k))))
					c.draw_polyline(pts, Color(1, 0.88, 0.3, 0.8 * (1.0 - t)), 4.0, true)
			EfeitosBatalha.desenho(pai, campo, 0.45)
			pai.get_tree().create_timer(0.38).timeout.connect(func():
				EfeitosBatalha.anel(pai, base_alvo, Color("#9fb4d0"), 210.0, 0.45, 0.35, 12.0)
				EfeitosBatalha.clarao(pai, c_alvo, Color("#fff6b0"), 120.0, 0.25))
			return 0.65
		"duas_verdades":  # rajada de fogo e rajada de gelo trançadas
			var tranca := func(c: Control, t: float):
				var ate := minf(1.0, t * 2.2)
				var perp := (c_alvo - c_atac).normalized().orthogonal()
				for lado in 2:
					var pts := PackedVector2Array()
					for i in 41:
						var u := i / 40.0 * ate
						pts.append(c_atac.lerp(c_alvo, u) + perp * sin(u * 11.0 + t * 9.0 + lado * PI) * 46.0 * sin(u * PI))
					var tom: Color = [Color("#ff8c2a"), Color("#9fe4ff")][lado]
					c.draw_polyline(pts, Color(tom, 0.45 * (1.0 - t)), 22.0, true)
					c.draw_polyline(pts, Color(tom.lightened(0.5), 1.0 - t * t), 8.0, true)
			EfeitosBatalha.desenho(pai, tranca, 0.8)
			pai.get_tree().create_timer(0.4).timeout.connect(func():
				EfeitosBatalha.particulas(pai, c_alvo, {"tex": "cristal", "qtd": 14, "vida": 0.6, "vel": [160, 340], "cores": [Color.WHITE, Color("#8fe3ff")]})
				EfeitosBatalha.particulas(pai, c_alvo, {"tex": "chama", "qtd": 14, "vida": 0.6, "vel": [120, 300], "add": true, "cores": [Color("#fff3a0"), Color("#ff7a2e")]}))
			return 0.65
		"sono_dos_reinos":  # a noite desce em volta do alvo com estrelas de quatro pontas
			var noite := func(c: Control, t: float):
				var a := sin(t * PI)
				for k in 22:
					c.draw_circle(c_alvo, 250.0 - k * 8.0, Color("#1c2350", 0.045 * a))
				for k in 11:
					var p := c_alvo + Vector2(cos(k * 2.4) * (60.0 + k * 13.0), -170.0 + fmod(k * 61.0, 150.0) + t * 130.0)
					var r := (7.0 + (k % 3) * 5.0) * a
					c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.7), p + Vector2(r * 0.35, -r * 0.35), p + Vector2(r * 1.7, 0), p + Vector2(r * 0.35, r * 0.35),
						p + Vector2(0, r * 1.7), p + Vector2(-r * 0.35, r * 0.35), p + Vector2(-r * 1.7, 0), p + Vector2(-r * 0.35, -r * 0.35)]), Color("#fff4cf", a)) if r > 0.5 else null
			EfeitosBatalha.desenho(pai, noite, 1.2)
			EfeitosBatalha.anel(pai, base_alvo, Color("#b9c4ff"), 200.0, 0.9, 0.32, 8.0)
			return 0.75
		"chama_que_guia":  # chamas azuis acendem no caminho, uma por uma, e a última cresce
			for k in 6:
				var p := c_atac.lerp(base_alvo, (k + 1) / 6.0)
				p.y = lerpf(c_atac.y + 70.0, base_alvo.y, (k + 1) / 6.0)
				var ultima := k == 5
				pai.get_tree().create_timer(0.09 * k).timeout.connect(func():
					EfeitosBatalha.particulas(pai, p, {"m": "chama", "escala": [0.5, 0.95] if ultima else [0.32, 0.5], "qtd": 9 if ultima else 4, "vida": 0.8 if ultima else 0.55, "dir": Vector2.UP, "abertura": 16.0,
						"vel": [160, 420] if ultima else [40, 120], "caixa": Vector2(46 if ultima else 10, 6), "add": true, "cores": [Color("#eafcff"), Color("#46b8ff"), Color("#2a4fd0")]}))
			return 0.7
		"eco_do_silencio":  # duas fitas dão a volta no alvo e se fecham
			var fitas := func(c: Control, t: float):
				var a := sin(minf(1.0, t * 1.1) * PI)
				for k in 2:
					var pts := PackedVector2Array()
					for i in 27:
						var ang := i * 0.24 + t * 7.0 + k * PI
						pts.append(c_alvo + Vector2(cos(ang) * (165.0 - 95.0 * t), sin(ang) * 46.0 + (i - 13) * 7.0))
					c.draw_polyline(pts, Color("#1f6f6b", 0.8 * a), 17.0, true)
					c.draw_polyline(pts, Color("#c9fff0", 0.9 * a), 4.0, true)
			EfeitosBatalha.desenho(pai, fitas, 0.95)
			EfeitosBatalha.anel(pai, c_alvo, Color("#a8ffe6"), 170.0, 0.8, 0.8, 6.0)
			return 0.65
		"mil_formas":  # poça de mercúrio corre pelo chão e sobe em gotas
			var poca := func(c: Control, t: float):
				var u := minf(1.0, t * 1.9)
				var p := Vector2(lerpf(c_atac.x, base_alvo.x, u), base_alvo.y + 60.0 * (1.0 - u))
				c.draw_set_transform(p, 0.0, Vector2(1.0, 0.28))
				for k in 3:
					c.draw_circle(Vector2(sin(t * 14.0 + k * 2.0) * 16.0, 0), 120.0 - k * 34.0, Color(["#5d6470", "#a9b0bd", "#eef2fa"][k], 0.75 * (1.0 - t * t)))
				c.draw_set_transform(Vector2.ZERO)
			EfeitosBatalha.desenho(pai, poca, 0.9)
			pai.get_tree().create_timer(0.42).timeout.connect(func():
				EfeitosBatalha.particulas(pai, base_alvo, {"tex": "gota", "qtd": 26, "vida": 0.8, "dir": Vector2.UP, "abertura": 30.0,
					"vel": [220, 460], "grav": Vector2(0, 700), "cores": [Color("#f4f7ff"), Color("#9aa2b2"), Color("#7a5fa8")]}))
			return 0.7
		"cova_aberta":  # rachadura verde no chão e ossos que sobem
			EfeitosBatalha.anel(pai, base_alvo, Color("#7dffb8"), 190.0, 0.7, 0.32, 9.0)
			for k in 6:
				EfeitosBatalha.luz(pai, "risco", base_alvo + Vector2(-90 + k * 36, -46), Color("#f0e4c4"), 50, 210, 0.7, false).rotation = PI / 2 + (k - 2.5) * -0.17
			EfeitosBatalha.particulas(pai, base_alvo, {"tex": "chama", "qtd": 18, "vida": 0.8, "dir": Vector2.UP, "abertura": 20.0,
				"vel": [90, 230], "caixa": Vector2(110, 10), "add": true, "cores": [Color("#d8ffe8"), Color("#4fe39a")]})
			return 0.6
		"abraco_do_fundo":  # piche sobe em volta do alvo e fecha
			var piche := func(c: Control, t: float):  # tentáculos curvos, grossos na base, que se fecham sobre o alvo
				var sobe := sin(minf(1.0, t * 1.5) * PI * 0.5) * (1.0 - maxf(0.0, t - 0.75) / 0.25)
				c.draw_set_transform(base_alvo + Vector2(0, 6), 0.0, Vector2(1.0, 0.26))
				c.draw_circle(Vector2.ZERO, 150.0 * minf(1.0, sobe * 1.6), Color("#1b1329"))
				c.draw_set_transform(Vector2.ZERO)
				for k in 6:
					var lado := (k - 2.5) / 2.5
					for i in 15:
						var u := i / 14.0 * sobe
						var onda := sin(u * 5.0 + t * 9.0 + k) * 9.0 * u
						var p := base_alvo + Vector2(lado * 118.0 * (1.0 + 0.35 * sin(u * PI) - 0.75 * u * u) + onda, 4.0 - u * (175.0 - absf(lado) * 30.0))
						var r := lerpf(19.0, 5.0, i / 14.0)
						c.draw_circle(p, r, Color("#1f162d"))
						c.draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.28, Color(0.55, 0.42, 0.82, 0.8))
			EfeitosBatalha.desenho(pai, piche, 0.9)
			return 0.65
		"vigilia_das_velas":  # sete chamas roxas acendem em roda e caem no alvo
			for k in 7:
				pai.get_tree().create_timer(k * 0.05).timeout.connect(func():
					var de := c_alvo + Vector2.from_angle(-PI + k * PI / 6.0) * Vector2(210, 170)
					EfeitosBatalha.particulas(pai, de, {"tex": "chama", "qtd": 9, "vida": 0.9, "dir": (c_alvo - de).normalized(), "abertura": 8.0,
						"vel": [120, 260], "add": true, "cores": [Color("#f3e6ff"), Color("#a45cff"), Color("#5b2ab0")]}))
			pai.get_tree().create_timer(0.5).timeout.connect(func(): EfeitosBatalha.clarao(pai, c_alvo, Color("#c79bff"), 130.0, 0.3))
			return 0.75
		"olhos_da_nevoa":  # névoa e olhos que se abrem como lanternas
			EfeitosBatalha.particulas(pai, Vector2(640, 420), {"m": "fumaca", "qtd": 30, "vida": 1.4, "caixa": Vector2(620, 120),
				"vel": [10, 40], "escala": [1.0, 2.0], "cores": [Color(0.8, 0.75, 0.9, 0.0), Color(0.8, 0.75, 0.9, 0.45), Color(0.8, 0.75, 0.9, 0)]})
			for k in 2:
				EfeitosBatalha.luz(pai, "brilho", c_atac + Vector2(-26 + k * 52, -20), Color("#ffe14d"), 10, 90, 0.8, true)
			return 0.6
		"areia_do_tempo":  # ampulheta: areia dourada em espiral e tela sépia
			var sepia := ColorRect.new()
			sepia.color = Color(0.45, 0.32, 0.12, 0.0)
			sepia.size = Vector2(1280, 720)
			sepia.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pai.add_child(sepia)
			var tw := sepia.create_tween()
			tw.tween_property(sepia, "color:a", 0.35, 0.2)
			tw.tween_interval(0.6)
			tw.tween_property(sepia, "color:a", 0.0, 0.3)
			tw.tween_callback(sepia.queue_free)
			EfeitosBatalha.particulas(pai, c_alvo, {"m": "brilho", "qtd": 50, "vida": 1.0, "raio": 120.0, "vel": [10, 30],
				"tangencial": [200, 300], "radial": [-120, -80], "escala": [0.08, 0.18], "add": true, "cores": [Color("#ffe7a0"), Color("#d9a54a"), Color(0.8, 0.6, 0.2, 0)]})
			return 0.7
		"uivo_das_estrelas":  # céu noturno e estrelas cadentes
			for k in 4:
				var de := Vector2(c_alvo.x - 300 + k * 60, -30)
				pai.get_tree().create_timer(k * 0.1).timeout.connect(func():
					EfeitosBatalha.projetil(pai, de, c_alvo, "neve", 1.2))
			return 0.55
		"fogo_fatuo_guardiao":  # anel de chamas azuis em volta do alvo
			var azul := Color("#5fb8ff")
			EfeitosBatalha.particulas(pai, c_alvo, {"m": "brilho", "qtd": 40, "vida": 0.9, "raio": 90.0, "vel": [5, 20],
				"tangencial": [260, 340], "escala": [0.15, 0.3], "add": true, "cores": [Color.WHITE, azul, Color(azul, 0)]})
			EfeitosBatalha.anel(pai, base_alvo, azul, 120.0, 0.7, 0.35, 8.0)
			return 0.55
		"ciclo_eterno":  # sete pequenos golpes em roda
			var j := 0
			for e in COR_REINO:
				var ce2 := Color(String(COR_REINO[e]))
				var p := c_alvo + Vector2(70, 0).rotated(j * TAU / 7.0)
				pai.get_tree().create_timer(j * 0.06).timeout.connect(func(): EfeitosBatalha.clarao(pai, p, ce2, 40.0, 0.3))
				j += 1
			return 0.55
	EfeitosBatalha.clarao(pai, c_alvo, cor, 80.0, 0.3)
	return 0.3
