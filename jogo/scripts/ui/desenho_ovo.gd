class_name DesenhoOvo
extends Control
## Um ovo rúnico, solto ou sentado numa incubadora acesa: respira, balança mais perto de chocar, ganha
## rachaduras de luz e a chama da incubadora sobe em volta. Usado na tela de Ovos e na cena de chocar.

var raridade := ""  # "" = vazio
var inc := ""  # tipo da incubadora ("" = só o ovo)
var prog := 0.0  # 0 a 1
var animar := true
var _t := randf() * 9.0
static var _texs := {}


static func tex(nome: String) -> Texture2D:
	if not _texs.has(nome):
		_texs[nome] = load("res://arte/itens/%s.png" % nome)
	return _texs[nome]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(dt: float) -> void:
	if animar and is_visible_in_tree():
		_t += dt
		queue_redraw()


func _draw() -> void:
	var l := minf(size.x, size.y)
	var o := (size - Vector2(l, l)) * 0.5
	var quadro := Rect2(o, Vector2(l, l))
	var meio := o + Vector2(l, l) * 0.5
	if inc != "":
		var cor := Color(String(Ovos.incubadora(inc).cor))
		if raridade != "":
			for i in 4:  # brilho quente atrás do ovo
				draw_circle(meio + Vector2(0, l * 0.02), l * (0.46 - i * 0.08) * (1.0 + 0.05 * sin(_t * 3.0)), Color(cor, 0.07))
		draw_texture_rect(tex("incubadora_%s_tras" % inc), quadro, false, Color.WHITE if raridade != "" else Color(0.7, 0.7, 0.8))
	if raridade != "":
		var le := l * (0.72 if inc != "" else 0.94)
		var pe := meio + Vector2(0, l * 0.30 if inc != "" else l * 0.44)
		var agita := smoothstep(0.7, 1.0, prog)
		var giro := sin(_t * (2.0 + 9.0 * agita)) * (0.02 + 0.09 * agita)
		draw_set_transform(pe, giro, Vector2(1.0 + 0.012 * sin(_t * 2.4), 1.0 - 0.012 * sin(_t * 2.4)))
		draw_texture_rect(tex("ovo_" + raridade), Rect2(-le * 0.5, -le * 0.90, le, le), false)
		rachar(self, Vector2(0, -le * 0.47), le, prog)
		draw_set_transform(Vector2.ZERO)
	if inc != "":
		draw_texture_rect(tex("incubadora_%s_frente" % inc), quadro, false, Color.WHITE if raridade != "" else Color(0.7, 0.7, 0.8))
		if raridade != "":  # brasas que sobem em volta do ovo
			var cor := Color(String(Ovos.incubadora(inc).cor)).lerp(Color.WHITE, 0.35)
			for i in 8:
				var f := fposmod(_t * (0.35 + 0.05 * (i % 3)) + i * 0.37, 1.0)
				var x := (-0.36 + 0.72 * fposmod(i * 0.618, 1.0)) * l + sin(_t * 2.0 + i) * l * 0.02
				var lado := l * 0.022 * (1.0 - f * 0.5)
				draw_rect(Rect2(meio + Vector2(x, l * (0.22 - 0.62 * f)) - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), Color(cor, sin(f * PI) * 0.85))


## Rachaduras de luz: aparecem dos 70% em diante.
static func rachar(c: CanvasItem, centro: Vector2, lado: float, p: float) -> void:
	if p < 0.7:
		return
	var e := lado / 100.0
	var linhas := [[Vector2(-18, 6), Vector2(-9, -3), Vector2(-3, 7), Vector2(6, -4), Vector2(17, 4)], [Vector2(6, -4), Vector2(10, -14), Vector2(4, -20)], [Vector2(-9, -3), Vector2(-14, -13), Vector2(-9, -22)], [Vector2(-3, 7), Vector2(-7, 17), Vector2(1, 24)]]
	var n := 1 + floori((p - 0.7) / 0.1)
	for i in mini(n, linhas.size()):
		var pts := PackedVector2Array()
		for q in linhas[i]:
			pts.append(centro + q * e)
		c.draw_polyline(pts, Color(0.12, 0.05, 0.12, 0.9), 4.0 * e)
		c.draw_polyline(pts, Color(1.0, 0.96, 0.75), 1.8 * e)
