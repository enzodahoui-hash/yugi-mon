class_name CartaVisual
extends Control
## Desenha uma carta de mago: moldura, nome, custo (na gema), ilustração e texto.
## Com `virada = true` mostra o verso. `virar_para_frente()` anima o giro.
##
## Medidas tiradas da moldura em 400x600 (arte/cartas/moldura.png) e
## escaladas para o tamanho do nó.

const BASE := Vector2(400, 600)
const R_NOME := Rect2(62, 40, 240, 38)
const C_GEMA := Vector2(352, 58)
const R_ARTE := Rect2(50, 88, 300, 286)
const R_TEXTO := Rect2(56, 404, 288, 132)

const COR_RARIDADE := {
	"comum": Color("#b9b4c9"), "incomum": Color("#6fe39a"), "rara": Color("#5aa8ff"),
	"epica": Color("#c77dff"), "lendaria": Color("#f2c14e"), "suprema": Color("#ffd23d"),
}
const NOME_RARIDADE := {"epica": "épica", "lendaria": "lendária"}  # as que têm acento
const ARTE_EFEITO := {
	"buff_atk": {"cor": Color("#ff7a3d"), "cor2": Color("#5a1a10")},
	"buff_def": {"cor": Color("#4fb3ff"), "cor2": Color("#0f2a55")},
	"debuff_atk": {"cor": Color("#b45cff"), "cor2": Color("#22103f")},
	"cura": {"cor": Color("#5fe08a"), "cor2": Color("#0f3a24")},
	"reforco": {"cor": Color("#f2c14e"), "cor2": Color("#4a3410")},
	"fusao": {"cor": Color("#ff5fd0"), "cor2": Color("#2a0f4a")},
	"prisao": {"cor": Color("#9fe8ff"), "cor2": Color("#10243a")},
}

static var _moldura: Texture2D
static var _verso: Texture2D

var carta_id := "":
	set(v):
		carta_id = v
		_arte = null
		var p := "res://arte/cartas/%s.png" % String((Dados.cartas.get(v, {}) as Dictionary).get("arte", v))
		if v != "" and ResourceLoader.exists(p):
			_arte = load(p)
		queue_redraw()
var virada := false:
	set(v):
		virada = v
		queue_redraw()
var so_arte := false  # sem o texto do efeito: quem usa mostra o texto do lado, em tamanho de ler
var apagada := false:
	set(v):
		apagada = v
		queue_redraw()

var _arte: Texture2D
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	if _moldura == null and ResourceLoader.exists("res://arte/cartas/moldura.png"):
		_moldura = load("res://arte/cartas/moldura.png")
	if _verso == null and ResourceLoader.exists("res://arte/cartas/verso.png"):
		_verso = load("res://arte/cartas/verso.png")
	resized.connect(queue_redraw)


func _process(dt: float) -> void:
	_t += dt
	if is_visible_in_tree() and not virada and carta_id != "":
		queue_redraw()


## Mostra o verso e gira até a frente (usado ao comprar uma carta).
func virar_para_frente(duracao := 0.35) -> void:
	pivot_offset = size / 2
	virada = true
	scale = Vector2(1, 1)
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, duracao / 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): virada = false)
	tw.tween_property(self, "scale:x", 1.0, duracao / 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _k() -> float:
	return size.x / BASE.x


func _r(r: Rect2) -> Rect2:
	return Rect2(r.position * _k(), r.size * _k())


func _draw() -> void:
	var tam := Vector2(size.x, size.x * 1.5)
	if virada or carta_id == "":
		if _verso:
			draw_texture_rect(_verso, Rect2(Vector2.ZERO, tam), false, Color(1, 1, 1, 0.45) if apagada else Color.WHITE)
		else:
			draw_rect(Rect2(Vector2.ZERO, tam), Color("#1e1838"))
		return
	var c: Dictionary = Dados.cartas.get(carta_id, {})
	var mod := Color(0.55, 0.55, 0.6) if apagada else Color.WHITE
	# ilustração (atrás da moldura)
	var ra := _r(R_ARTE)
	if _arte:
		draw_texture_rect(_arte, ra, false, mod)
	else:
		_desenhar_ilustracao(ra, String(c.get("efeito", "")), mod)
	# moldura
	if _moldura:
		draw_texture_rect(_moldura, Rect2(Vector2.ZERO, tam), false, mod)
	var fonte := get_theme_default_font()
	var k := _k()
	# nome (só em cartas maiores; na pequena fica ilegível)
	var rn := _r(R_NOME)
	if size.x < 120:
		rn = Rect2()
	var nome := String(c.get("nome", carta_id))
	var tn := int(clampf(26 * k, 8, 40))
	while rn.size.x > 0 and tn > 8 and fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tn).x > rn.size.x - 8 * k:
		tn -= 1
	if rn.size.x > 0:
		var ny := rn.position.y + rn.size.y / 2 + fonte.get_ascent(tn) * 0.36
		draw_string(fonte, Vector2(rn.position.x, ny), nome, HORIZONTAL_ALIGNMENT_CENTER, rn.size.x, tn, Color("#3a2410"))
	# custo na gema
	var custo := str(int(c.get("custo", 0)))
	var tc := int(clampf(34 * k, 9, 52))
	var cg := C_GEMA * k
	var lc := fonte.get_string_size(custo, HORIZONTAL_ALIGNMENT_LEFT, -1, tc).x
	var pc := cg + Vector2(-lc / 2, fonte.get_ascent(tc) * 0.36)
	draw_string_outline(fonte, pc, custo, HORIZONTAL_ALIGNMENT_LEFT, -1, tc, max(2, int(5 * k)), Color("#0b1640"))
	draw_string(fonte, pc, custo, HORIZONTAL_ALIGNMENT_LEFT, -1, tc, Color.WHITE)
	# raridade (faixa fina no topo da caixa de texto)
	var rt := _r(R_TEXTO)
	var rar := String(c.get("raridade", "comum"))
	var cor_r: Color = COR_RARIDADE.get(rar, Color.WHITE)
	var tr := int(clampf(15 * k, 7, 22))
	if size.x >= 120:
		draw_string(fonte, rt.position + Vector2(0, fonte.get_ascent(tr)), String(NOME_RARIDADE.get(rar, rar)).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rt.size.x, tr, cor_r.darkened(0.35))
		# texto do efeito
		if so_arte:
			return
		var tt := int(clampf(19 * k, 7, 28))
		draw_multiline_string(fonte, rt.position + Vector2(4 * k, fonte.get_ascent(tr) + 10 * k + fonte.get_ascent(tt)), String(c.get("texto", "")), HORIZONTAL_ALIGNMENT_CENTER, rt.size.x - 8 * k, tt, -1, Color("#3a2410"))
	else:
		# carta pequena: só um ponto colorido de raridade
		draw_circle(rt.get_center(), 10 * k + 2, cor_r)


## Ilustração gerada por código enquanto a carta não tem arte própria.
func _desenhar_ilustracao(r: Rect2, efeito: String, mod: Color) -> void:
	var el := String(Dados.cartas.get(carta_id, {}).get("elemento", ""))
	if el != "":
		_desenhar_elemental(r, el, efeito == "supremo", mod)
		return
	var a: Dictionary = ARTE_EFEITO.get(efeito, {"cor": Color("#9b8cff"), "cor2": Color("#1e1838")})
	var cor: Color = a.cor * mod
	var cor2: Color = a.cor2 * mod
	draw_rect(r, cor2)
	var ctr := r.get_center()
	var s := r.size.x / 300.0
	# halo pulsante e raios
	for i in 6:
		draw_circle(ctr, (130 - i * 18) * s, Color(cor, 0.05 + i * 0.03))
	for i in 12:
		var ang := _t * 0.25 + TAU * i / 12.0
		draw_line(ctr, ctr + Vector2.from_angle(ang) * 150 * s, Color(cor, 0.10), 6 * s)
	# círculo de runas
	draw_arc(ctr, 104 * s, 0, TAU, 64, Color(cor, 0.55), 3 * s)
	draw_arc(ctr, 92 * s, 0, TAU, 64, Color(cor, 0.30), 2 * s)
	for i in 7:
		var p := ctr + Vector2.from_angle(-_t * 0.4 + TAU * i / 7.0) * 98 * s
		draw_circle(p, 6 * s, Color(cor, 0.9))
	var claro := cor.lightened(0.45)
	var contorno := cor2.darkened(0.4)
	match efeito:
		"buff_atk":  # espada
			_poligono(ctr, s, [Vector2(0, -78), Vector2(14, -50), Vector2(10, 30), Vector2(-10, 30), Vector2(-14, -50)], claro, contorno)
			_poligono(ctr, s, [Vector2(-42, 30), Vector2(42, 30), Vector2(42, 42), Vector2(-42, 42)], cor, contorno)
			_poligono(ctr, s, [Vector2(-8, 42), Vector2(8, 42), Vector2(8, 76), Vector2(-8, 76)], cor.darkened(0.3), contorno)
		"buff_def":  # escudo
			_poligono(ctr, s, [Vector2(-60, -64), Vector2(60, -64), Vector2(56, 10), Vector2(0, 74), Vector2(-56, 10)], cor, contorno)
			_poligono(ctr, s, [Vector2(-40, -46), Vector2(40, -46), Vector2(37, 6), Vector2(0, 50), Vector2(-37, 6)], claro, contorno)
			_poligono(ctr, s, [Vector2(-6, -40), Vector2(6, -40), Vector2(6, 40), Vector2(-6, 40)], cor, Color(0, 0, 0, 0))
		"debuff_atk":  # espada quebrada
			_poligono(ctr, s, [Vector2(-10, -78), Vector2(8, -54), Vector2(2, -18), Vector2(-16, -8), Vector2(-22, -54)], claro, contorno)
			_poligono(ctr, s, [Vector2(4, -2), Vector2(20, 8), Vector2(14, 34), Vector2(-6, 34)], claro, contorno)
			_poligono(ctr, s, [Vector2(-36, 34), Vector2(44, 34), Vector2(44, 46), Vector2(-36, 46)], cor, contorno)
			_poligono(ctr, s, [Vector2(0, 46), Vector2(14, 46), Vector2(14, 78), Vector2(0, 78)], cor.darkened(0.3), contorno)
		"cura":  # cruz
			_poligono(ctr, s, [Vector2(-20, -66), Vector2(20, -66), Vector2(20, -20), Vector2(66, -20), Vector2(66, 20), Vector2(20, 20), Vector2(20, 66), Vector2(-20, 66), Vector2(-20, 20), Vector2(-66, 20), Vector2(-66, -20), Vector2(-20, -20)], claro, contorno)
		"reforco":  # estrela
			var pts: Array = []
			for i in 10:
				pts.append(Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * (74.0 if i % 2 == 0 else 32.0))
			_poligono(ctr, s, pts, claro, contorno)
		"fusao":  # dois orbes que se cruzam
			draw_circle(ctr + Vector2(-26, 0) * s, 46 * s, Color("#ff7a3d") * mod)
			draw_circle(ctr + Vector2(26, 0) * s, 46 * s, Color("#4fb3ff") * mod)
			draw_circle(ctr, 26 * s, claro)
			draw_arc(ctr + Vector2(-26, 0) * s, 46 * s, 0, TAU, 48, contorno, 4 * s)
			draw_arc(ctr + Vector2(26, 0) * s, 46 * s, 0, TAU, 48, contorno, 4 * s)
		"prisao":  # selo com corrente
			draw_circle(ctr, 58 * s, cor)
			draw_arc(ctr, 58 * s, 0, TAU, 48, contorno, 5 * s)
			draw_arc(ctr, 40 * s, 0, TAU, 48, claro, 4 * s)
			for i in 4:
				var ang := TAU * i / 4.0 + PI / 4
				draw_line(ctr + Vector2.from_angle(ang) * 22 * s, ctr + Vector2.from_angle(ang) * 40 * s, claro, 5 * s)
			_poligono(ctr, s, [Vector2(-10, -12), Vector2(10, -12), Vector2(10, 14), Vector2(-10, 14)], claro, contorno)
		_:
			draw_circle(ctr, 50 * s, claro)


## Cartas de elemento: fundo na cor do elemento, símbolo macio do elemento no centro; os
## golpes supremos ganham raios dourados girando e uma coroa de luz.
func _desenhar_elemental(r: Rect2, el: String, supremo: bool, mod: Color) -> void:
	var cor: Color = Tema.cor_elemento(el) * mod
	var fundo := cor.darkened(0.75)
	draw_rect(r, fundo)
	var ctr := r.get_center()
	var s := r.size.x / 300.0
	for i in 6:
		draw_circle(ctr, (140 - i * 20) * s, Color(cor, 0.05 + i * 0.035))
	var n := 16 if supremo else 10
	for i in n:
		var ang := _t * (0.5 if supremo else 0.25) + TAU * i / float(n)
		draw_line(ctr, ctr + Vector2.from_angle(ang) * 160 * s, Color(Color("#ffd23d") if supremo else cor, 0.16 if supremo else 0.10), (8 if supremo else 6) * s)
	draw_arc(ctr, 104 * s, 0, TAU, 64, Color(cor.lightened(0.3), 0.6), 3 * s)
	if supremo:
		draw_arc(ctr, 118 * s, 0, TAU, 64, Color(Color("#ffd23d") * mod, 0.8), 4 * s)
		for i in 8:
			var p := ctr + Vector2.from_angle(_t * 0.6 + TAU * i / 8.0) * 118 * s
			draw_circle(p, 7 * s, Color("#fff3b0") * mod)
	var tex := EfeitosBatalha.macia(String(EfeitosBatalha.FORMA.get(el, "brilho")))
	var brilho := EfeitosBatalha.macia("brilho")
	var tam := (250.0 if supremo else 215.0) * s
	draw_texture_rect(brilho, Rect2(ctr - Vector2(tam, tam) * 0.6, Vector2(tam, tam) * 1.2), false, Color(cor.lightened(0.3), 0.45))
	if tex:  # símbolo desenhado duas vezes para ficar vivo sobre o fundo escuro
		var rr := Rect2(ctr - Vector2(tam, tam) / 2, Vector2(tam, tam))
		draw_texture_rect(tex, rr, false, cor.lightened(0.15))
		draw_texture_rect(tex, rr.grow(-tam * 0.12), false, Color(cor.lightened(0.55), 0.9))


func _poligono(ctr: Vector2, s: float, pts: Array, cor: Color, contorno: Color) -> void:
	var pv := PackedVector2Array()
	for p in pts:
		pv.append(ctr + (p as Vector2) * s)
	draw_colored_polygon(pv, cor)
	if contorno.a > 0:
		pv.append(pv[0])
		draw_polyline(pv, contorno, maxf(2.0, 4 * s), true)
