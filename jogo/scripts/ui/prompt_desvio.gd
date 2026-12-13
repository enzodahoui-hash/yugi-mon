class_name PromptDesvio
extends Control
## Aviso de desvio da raid (H6): a tela escurece, uma seta grande mostra a direção e um anel encolhe em
## volta do seu Místico. O jogador desliza na direção da seta (arrastar o mouse, o dedo, ou a seta/WASD
## do teclado) quando o anel encaixa no círculo. Emite `resolvido` com "perfeito", "parcial" ou "falhou".
## O tempo é real (não acelera com o ×2). `auto`: resolve sozinho com esse resultado (prints e testes).

signal resolvido(resultado: String)

var centro := Vector2(400, 330)
var direcao := Vector2i.UP
var nome_golpe := ""
var janela_maior := false
var auto := ""
const RAIO := 62.0

var _inicio := 0
var _tempo_anel := 1.4
var _limite := 2.0
var _arrasto_de := Vector2.INF
var _feito := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var d: Dictionary = Raids.dados().desvio
	_tempo_anel = float(d.tempo_anel)
	_limite = _tempo_anel + (float(d.janela_maior) if janela_maior else float(d.janela_perfeito)) * 0.5 + float(d.margem) + 0.05
	_inicio = Time.get_ticks_msec()


## Segundos desde que o anel começou a encolher (tempo real).
func tempo() -> float:
	return (Time.get_ticks_msec() - _inicio) / 1000.0


## Raio do anel agora: começa em 3× e encaixa no círculo em `_tempo_anel`; depois continua encolhendo.
func raio_anel() -> float:
	return RAIO * maxf(0.35, 3.0 - 2.0 * tempo() / _tempo_anel)


func _process(_dt: float) -> void:
	queue_redraw()
	if _feito:
		return
	if auto != "" and tempo() >= _tempo_anel:
		_resolver(auto)
	elif tempo() > _limite:
		_resolver("falhou")


func _input(ev: InputEvent) -> void:
	if _feito:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var d := {KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
			KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT}
		if d.has(ev.physical_keycode):
			get_viewport().set_input_as_handled()
			deslizou(d[ev.physical_keycode])
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if ev.pressed:
			_arrasto_de = ev.position
		elif _arrasto_de != Vector2.INF:
			_fim_arrasto(ev.position)
	elif ev is InputEventMouseMotion and _arrasto_de != Vector2.INF and (ev.position - _arrasto_de).length() > 70.0:
		_fim_arrasto(ev.position)  # não precisa soltar: o deslize conta assim que anda o bastante


func _fim_arrasto(p: Vector2) -> void:
	var v := p - _arrasto_de
	_arrasto_de = Vector2.INF
	if v.length() < 30.0:
		return  # foi só um clique
	deslizou(Vector2i(signi(roundi(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, signi(roundi(v.y))))


## O jogador deslizou para `d` agora.
func deslizou(d: Vector2i) -> void:
	if _feito:
		return
	_resolver(BatalhaRaid.julgar(tempo() - _tempo_anel, d == direcao, janela_maior))


func _resolver(r: String) -> void:
	_feito = true
	resolvido.emit(r)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.06, 0.45))
	var f := get_theme_default_font()
	var titulo := "%s!  Deslize para %s" % [nome_golpe, {Vector2i.UP: "cima ↑", Vector2i.DOWN: "baixo ↓", Vector2i.LEFT: "a esquerda ←", Vector2i.RIGHT: "a direita →"}[direcao]]
	var w := f.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string_outline(f, Vector2(640 - w * 0.5, 150), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(640 - w * 0.5, 150), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Tema.OURO)
	# círculo-alvo e o anel que encolhe (verde quando está na hora)
	var perto := absf(tempo() - _tempo_anel) <= 0.18
	draw_arc(centro, RAIO, 0, TAU, 64, Color(1, 1, 1, 0.9), 4.0)
	draw_arc(centro, raio_anel(), 0, TAU, 64, Color("#7dffa0") if perto else Color("#ff9a5a"), 6.0)
	# seta grande na direção do desvio
	var dv := Vector2(direcao)
	var base := centro + dv * (RAIO + 30)
	var ponta := centro + dv * (RAIO + 150)
	var lado := Vector2(-dv.y, dv.x)
	var pulso := 1.0 + 0.08 * sin(tempo() * 14.0)
	draw_line(base, ponta - dv * 30, Tema.OURO, 22.0 * pulso)
	draw_colored_polygon(PackedVector2Array([ponta + dv * 10, ponta - dv * 40 + lado * 40 * pulso, ponta - dv * 40 - lado * 40 * pulso]), Tema.OURO)
	var dica := "arraste o mouse, deslize o dedo ou use as setas"
	var wd := f.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(f, Vector2(640 - wd * 0.5, 186), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(640 - wd * 0.5, 186), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Tema.TEXTO)
