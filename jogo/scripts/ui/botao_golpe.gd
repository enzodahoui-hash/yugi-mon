class_name BotaoGolpe
extends Button
## Botão de golpe das duas batalhas: ícone do tipo, nome, elemento e o que ele deve causar agora
## (dano previsto, ▲ forte / ▼ fraco, NOCAUTE, chance de acertar). O número no canto é a tecla.

var titulo := ""
var sub := ""
var previsao := {}
var motivo := ""  ## por que não dá para usar (recarga, medo…)
var nota := ""  ## aviso no lugar da previsão (ex.: sem golpe livre)
var alvo_nome := ""  ## nos duelos: contra quem é a previsão
var tecla := 0
var cor := Color.WHITE
var tex: Texture2D
var _t := 0.0


static func criar(g: Dictionary, p: Dictionary, n: int, acao: Callable) -> BotaoGolpe:
	var b := BotaoGolpe.new()
	b.titulo = String(g.nome)
	b.sub = "%s · %s" % [Dados.nome_elemento(g.elemento), Dados.tipos_golpe.get(String(g.get("tipo", "projetil")), "")]
	b.previsao = p
	b.tecla = n
	b.cor = Tema.cor_elemento(String(g.elemento))
	b.tex = EfeitosBatalha.macia("tipo_" + String(g.get("tipo", "projetil")))
	b.tooltip_text = "%s · poder %d\n%s" % [g.nome, int(g.poder), g.get("texto", "")]
	b.custom_minimum_size = Vector2(200, 84)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	b.estilo(false)
	return b


func estilo(escolhido: bool) -> void:
	add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.35 if escolhido else 0.6), 12, Tema.OURO if escolhido else cor, 3))
	add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.42), 12, Tema.OURO, 3))
	add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.3), 12, Tema.OURO, 3))
	add_theme_stylebox_override("disabled", Tema.caixa(cor.darkened(0.78), 12, cor.darkened(0.45), 2))


func _process(dt: float) -> void:
	if String(previsao.get("nocaute", "")) != "" and not disabled:  # o selo de nocaute pulsa
		_t += dt
		queue_redraw()


func _escrever(f: Font, pos: Vector2, t: String, larg: float, tam: int, c: Color, minimo := 11) -> void:
	while tam > minimo and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
		tam -= 1
	draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, larg, tam, 4, Color(0, 0, 0, 0.7))
	draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, larg, tam, c)


func _draw() -> void:
	var f := get_theme_font("font", "Button")
	var ap := 0.5 if disabled else 1.0
	var w := size.x
	if tex:
		draw_texture_rect(tex, Rect2(10, 12, 30, 30), false, Color(cor.lightened(0.4), ap))
	_escrever(f, Vector2(48, 25), titulo, w - 48.0 - (26.0 if tecla > 0 else 10.0), 17, Color(1, 1, 1, ap), 12)
	_escrever(f, Vector2(48, 43), sub, w - 58.0, 13, Color(0.92, 0.9, 1.0, 0.85 * ap))
	if tecla > 0 and not ControleToque.ativo:
		draw_rect(Rect2(w - 23, 7, 16, 17), Color(0, 0, 0, 0.45))
		draw_string(f, Vector2(w - 23, 20), str(tecla), HORIZONTAL_ALIGNMENT_CENTER, 16, 12, Color(1, 1, 1, 0.8 * ap))
	draw_line(Vector2(10, 51), Vector2(w - 10, 51), Color(1, 1, 1, 0.14), 1.0)
	var y := 72.0
	if motivo != "" or nota != "":
		_escrever(f, Vector2(12, y), motivo if motivo != "" else nota, w - 24, 14, Color("#ffd0a0"))
		return
	if previsao.is_empty():
		return
	if previsao.apoio:
		_escrever(f, Vector2(12, y), "Apoio", w - 24, 15, Color("#a8ffd0"))
		return
	if String(previsao.motivo) != "":
		_escrever(f, Vector2(12, y), String(previsao.motivo).capitalize() if alvo_nome == "" else "%s: %s" % [alvo_nome, previsao.motivo], w - 24, 14, Color("#ffb0a0"))
		return
	var mult := float(previsao.mult)
	var c := Tema.OURO if mult > 1.0 else (Color("#b4b0c8") if mult < 1.0 else Color.WHITE)
	var num := str(int(previsao.media))
	_escrever(f, Vector2(12, y + 2), num, 90, 22, Color(c, ap))
	var x := 12.0 + f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 6.0
	var extra := "▲ forte" if mult > 1.0 else ("▼ fraco" if mult < 1.0 else "dano")
	if previsao.concentra:
		extra += " · 2 turnos"
	elif float(previsao.chance) < 0.995:
		extra += " · %d%%" % roundi(float(previsao.chance) * 100.0)
	var noc := String(previsao.nocaute)
	var larg_n := 0.0
	if noc != "" and not previsao.concentra:
		var tn := "NOCAUTE" if noc == "certo" else "NOCAUTE?"
		larg_n = f.get_string_size(tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
		var br := 0.75 + 0.25 * sin(_t * 6.0)
		draw_rect(Rect2(w - larg_n - 8, 57, larg_n, 20), Color(Color("#d63a2a") if noc == "certo" else Color("#8a4a1a"), br * ap))
		draw_string(f, Vector2(w - larg_n - 1, 72), tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, ap))
		larg_n += 8.0
	_escrever(f, Vector2(x, y), extra, maxf(20.0, w - x - larg_n - 10.0), 14, Color(c, ap), 10)
