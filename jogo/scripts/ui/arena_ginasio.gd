class_name ArenaGinasio
extends Control
## A arena de dentro das torres: paisagem do reino atrás, arquibancada com a torcida pulando, braseiros acesos e os
## panos e runas na cor de quem domina. Usada na TelaTorre e na luta. Camadas de ferramentas/gerar_arena_ginasio.py.

const COLUNAS := [70.0, 260.0, 450.0, 830.0, 1020.0, 1210.0]

var _publico: Array = []
var _fogo: Control
var _t := 0.0
var _festa := 0.0  # a torcida pula mais alto por um tempo


static func criar(pai: Control, reino: String, cor: Color) -> ArenaGinasio:
	var a := ArenaGinasio.new()
	a.size = Vector2(1280, 720)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.clip_contents = true
	pai.add_child(a)
	var arq := "res://arte/batalha/%s.png" % reino
	a._camada(arq if ResourceLoader.exists(arq) else "res://arte/batalha/inicial.png")
	a._camada("res://arte/batalha/arena_fundo.png")
	for g in ["a", "b"]:
		a._publico.append(a._camada("res://arte/batalha/arena_publico_%s.png" % g))
	a._camada("res://arte/batalha/arena_frente.png")
	a._camada("res://arte/batalha/arena_cor.png").self_modulate = cor
	a._fogo = Control.new()
	a._fogo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a._fogo.draw.connect(a._desenhar_fogo)
	a.add_child(a._fogo)
	return a


func _camada(arq: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(arq)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = Vector2(1280, 720)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## Golpe forte, queda ou vitória: a arquibancada se anima.
func vibrar(segundos := 1.2) -> void:
	_festa = maxf(_festa, segundos)


func _process(dt: float) -> void:
	_t = Time.get_ticks_msec() / 1000.0
	_festa = maxf(0.0, _festa - dt)
	if Config.qualidade_baixa():
		return
	var alto := 9.0 if _festa > 0.0 else 2.5
	var vel := 11.0 if _festa > 0.0 else 3.2
	for i in _publico.size():
		_publico[i].position.y = -roundf(absf(sin(_t * vel + i * PI / 2.0)) * alto)
	_fogo.queue_redraw()


func _desenhar_fogo() -> void:
	for i in COLUNAS.size():
		var x: float = COLUNAS[i]
		var k := (x - 640.0) / 640.0
		var p := Vector2(x, 108.0 + 40.0 * k * k - 25.0)
		_fogo.draw_circle(p + Vector2(0, -12), 34.0 + sin(_t * 9.0 + i) * 3.0, Color(1.0, 0.7, 0.3, 0.13))
		for c in [[13.0, 32.0, Color("#e8502a")], [9.0, 23.0, Color("#ff9a38")], [5.0, 14.0, Color("#ffe48a")]]:
			var l: float = c[0]
			var a: float = c[1] * (1.0 + 0.16 * sin(_t * 12.0 + i * 2.1 + l))
			var b: float = sin(_t * 8.0 + i * 1.7 + l * 0.3) * 4.0
			_fogo.draw_colored_polygon(PackedVector2Array([p + Vector2(-l, 0), p + Vector2(-l * 0.8, -a * 0.45), p + Vector2(b, -a), p + Vector2(l * 0.8, -a * 0.45), p + Vector2(l, 0)]), c[2])
