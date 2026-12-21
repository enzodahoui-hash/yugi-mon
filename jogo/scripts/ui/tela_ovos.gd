class_name TelaOvos
extends Control
## Aba Ovos: a chocadeira do mago. Mostra cada ovo, a raridade e quanto falta andar para chocar.
## Todos chocam juntos enquanto o mago anda; os raros pedem mais caminhada.

var jogador: Jogador
var _grade: GridContainer
var _rodape: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var titulo := Tema.label("Ovos", 32, Tema.OURO, true)
	titulo.position = Vector2(24, 10)
	add_child(titulo)
	var sub := Tema.label("Os totens às vezes dão ovos. Eles chocam sozinhos enquanto você anda: os raros demoram mais.", 15, Tema.TEXTO_SUAVE)
	sub.position = Vector2(130, 24)
	add_child(sub)
	_grade = GridContainer.new()
	_grade.columns = 3
	_grade.position = Vector2(150, 70)
	_grade.add_theme_constant_override("h_separation", 16)
	_grade.add_theme_constant_override("v_separation", 14)
	add_child(_grade)
	_rodape = Tema.label("", 15, Tema.TEXTO_SUAVE)
	_rodape.position = Vector2(150, 632)
	_rodape.size = Vector2(940, 60)
	_rodape.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_rodape)
	atualizar()


func atualizar() -> void:
	for n in _grade.get_children():
		n.queue_free()
	var ovos := Ovos.lista(jogador)
	var maximo := int(Ovos.cfg().get("max_ovos", 9))
	for i in maximo:
		_grade.add_child(_cartao(ovos[i] if i < ovos.size() else {}))
	var linhas: Array = []
	for r in Ovos.ORDEM:
		var inf := Ovos.info(r)
		linhas.append("%s: %d passos, +%d fragmentos" % [inf.nome, int(inf.distancia), int(inf.fragmentos) + 3])
	_rodape.text = "%d de %d ovos  ·  chocados até hoje: %d\n%s" % [ovos.size(), maximo, int(jogador.diario.get("ovos_chocados", 0)), "   ·   ".join(linhas)]


func _cartao(o: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(312, 170)
	var vazio := o.is_empty()
	var inf := {} if vazio else Ovos.info(String(o.r))
	var cor := Color(String(inf.get("cor", "#5a5478")))
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Color(cor, 0.35 if vazio else 0.9), 2))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var ovo := Control.new()
	ovo.custom_minimum_size = Vector2(96, 130)
	ovo.draw.connect(func(): _desenhar_ovo(ovo, cor, vazio, 0.0 if vazio else 1.0 - float(o.falta) / maxf(1.0, float(o.total))))
	h.add_child(ovo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	if vazio:
		v.add_child(Tema.label("Espaço livre", 18, Tema.TEXTO_SUAVE, true))
		var d := Tema.label("Gire Totens Rúnicos para ganhar ovos.", 14, Tema.TEXTO_SUAVE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		return p
	v.add_child(Tema.label(String(inf.nome), 19, cor.lightened(0.2), true))
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(0, 16)
	barra.show_percentage = false
	barra.max_value = float(o.total)
	barra.value = float(o.total) - float(o.falta)
	barra.add_theme_stylebox_override("fill", Tema.caixa(cor, 6))
	barra.add_theme_stylebox_override("background", Tema.caixa(Color(0, 0, 0, 0.35), 6))
	v.add_child(barra)
	v.add_child(Tema.label("Faltam %d passos" % ceili(float(o.falta)), 15, Tema.TEXTO))
	v.add_child(Tema.label("Choca com +%d fragmentos" % (int(inf.fragmentos) + 3), 13, Tema.TEXTO_SUAVE))
	return p


## Ovo desenhado: casca clara com pintas na cor da raridade; rachaduras aparecem perto de chocar.
func _desenhar_ovo(c: Control, cor: Color, vazio: bool, prog: float) -> void:
	var centro := Vector2(48, 70)
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var y := sin(a)
		var lx := 34.0 * (1.0 - 0.18 * y) if y < 0 else 34.0
		pts.append(centro + Vector2(cos(a) * lx, y * (46.0 if y < 0 else 40.0)))
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-30, 44), centro + Vector2(30, 44), centro + Vector2(26, 50), centro + Vector2(-26, 50)]), Color(0, 0, 0, 0.25))
	if vazio:
		c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(cor, 0.5), 2.0, true)
		return
	c.draw_colored_polygon(pts, Color("#f4ecd8"))
	for k in [[Vector2(-12, -18), 7.0], [Vector2(14, -4), 6.0], [Vector2(-6, 16), 8.0], [Vector2(16, 22), 5.0], [Vector2(-20, 6), 4.0]]:
		c.draw_circle(centro + k[0], k[1], cor)
	c.draw_circle(centro + Vector2(-12, -26), 6, Color(1, 1, 1, 0.5))
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#3a2e4a"), 2.5, true)
	if prog >= 0.75:  # quase chocando: rachadura
		var r := PackedVector2Array([centro + Vector2(-20, -4), centro + Vector2(-10, -12), centro + Vector2(-2, -2), centro + Vector2(8, -12), centro + Vector2(18, -4)])
		c.draw_polyline(r, Color("#3a2e4a"), 2.5)
