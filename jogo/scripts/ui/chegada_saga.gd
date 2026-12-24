class_name ChegadaSaga
extends Control
## A criatura da saga escolhe você: a sombra dela no escuro, a luz abre e o próximo objetivo já aparece.

signal fechou(companheira: bool)

var mistico: Mistico
var titulo := ""
var proximo := ""
var ganho := ""
var t := 0.0
var _arte: ArteCriatura
var _partes: Array = []
var _cor := Color.WHITE
var botoes := {}


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_cor = Tema.cor_elemento(String(mistico.elementos[0]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(mistico.uid)
	for i in 70:
		_partes.append([rng.randf() * TAU, rng.randf_range(0.1, 1.0), rng.randf_range(0.0, 1.0), rng.randf_range(1.5, 4.0)])
	_arte = ArteCriatura.new()
	_arte.de_mistico(mistico)
	_arte.sombra = ArteCriatura.Sombra.SOMBRA
	_arte.position = Vector2(400, 96)
	_arte.size = Vector2(480, 400)
	_arte.pivot_offset = Vector2(240, 360)
	add_child(_arte)
	var painel := Control.new()
	painel.size = size
	painel.modulate.a = 0.0
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(painel)
	for l in [["★ BRILHANTE!  " + mistico.nome if mistico.cintilante else mistico.nome, 46, Color.WHITE, 26], ["%s · Nv %d · PM %d · IV %d/%d/%d" % [
			" e ".join(mistico.elementos.map(func(el): return Dados.nome_elemento(el))), mistico.nivel, mistico.pm(), mistico.iv.hp, mistico.iv.atk, mistico.iv.def], 18, _cor.lightened(0.45), 84],
			["Agora vocês crescem juntos", 22, Tema.OURO, 520], [proximo, 18, Tema.TEXTO, 554], [("Prêmio: " + ganho) if ganho != "" else "", 16, Tema.BOM, 582]]:
		var lb := Tema.label(l[0], l[1], l[2], true)
		lb.position = Vector2(140, l[3])
		lb.custom_minimum_size = Vector2(1000, 0)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_child(lb)
	var x := 400.0
	for b in [["levar", "Andar com ele", true], ["ok", "Continuar", false]]:
		var bt := Tema.botao(b[1], func(): fechou.emit(b[0] == "levar"), b[2])
		bt.position = Vector2(x, 628)
		bt.custom_minimum_size = Vector2(230, 54)
		painel.add_child(bt)
		botoes[b[0]] = bt
		x += 250
	Som.efeito("suspense")
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_callback(func():
		_arte.revelar()
		Som.voz_de(mistico)
		Som.jingle("conquista_jingle"))
	tw.tween_property(_arte, "scale", Vector2.ONE * 1.08, 0.18)
	tw.tween_property(_arte, "scale", Vector2.ONE, 0.25)
	tw.tween_property(painel, "modulate:a", 1.0, 0.35)


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	var abre := clampf((t - 1.5) / 0.5, 0.0, 1.0)
	var c := Vector2(640, 320)
	draw_rect(Rect2(0, 0, 1280, 720), Color("#0b0616"))
	for i in 10:
		draw_circle(c, (180.0 + 260.0 * abre) * (1.0 - i * 0.09), Color(_cor, 0.02 + 0.035 * abre))
	if abre > 0.0:
		for i in 14:  # raios girando atrás
			var a := t * 0.12 + TAU * i / 14.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.07) * 760.0 * abre, c + Vector2.from_angle(a + 0.07) * 760.0 * abre]), Color(_cor, 0.07))
	for p in _partes:  # fagulhas que sobem
		var k := fposmod(p[2] + t * (0.08 + p[1] * 0.1), 1.0)
		var q := Vector2(640 + cos(p[0]) * 420.0 * p[1] + sin(t + p[0]) * 14.0, 520.0 - k * 460.0)
		draw_circle(q, p[3] * sin(k * PI), Color(_cor.lerp(Color.WHITE, 0.5), 0.75 * sin(k * PI) * (0.35 + 0.65 * abre)))
	draw_set_transform(Vector2(640, 486), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, 210.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var clar := clampf(1.0 - absf(t - 1.6) / 0.35, 0.0, 1.0)
	if clar > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, clar * 0.8))
