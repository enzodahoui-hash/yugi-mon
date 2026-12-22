class_name PainelResumo
extends VBoxContainer
## Resumo do fim da luta (as duas batalhas): quanto cada Místico causou, quem foi o destaque, quantos
## derrubou e o maior golpe. As barras enchem na hora em que aparece.

var destaque: Mistico


static func criar(r: ResumoBatalha, time: Array, rodape := "", larg := 500.0) -> PainelResumo:
	var p := PainelResumo.new()
	p.add_theme_constant_override("separation", 6)
	p.destaque = r.destaque(time)
	var topo := 1.0
	for m in time:
		topo = maxf(topo, float(r.de(m).causado))
	var k := 0
	var lista := time.filter(func(m): return int(r.de(m).causado) > 0 or int(r.de(m).recebido) > 0)
	lista.sort_custom(func(a, b): return int(r.de(a).causado) > int(r.de(b).causado))
	for m in lista.slice(0, 4):
		p.add_child(p._linha(m, r.de(m), topo, larg, k))
		k += 1
	var tm := r.texto_maior()
	if tm != "":
		p._rodape(tm, Color("#ffe9a8"), larg)
	if rodape != "":
		p._rodape(rodape, Tema.TEXTO_SUAVE, larg)
	return p


func _rodape(t: String, cor: Color, larg: float) -> void:
	var l := Tema.label(t, 15, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(larg, 0)
	add_child(l)


func _linha(m: Mistico, d: Dictionary, topo: float, larg: float, k: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.set_meta("m", m)
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.animar = false
	a.custom_minimum_size = Vector2(46, 46)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if m.caido():
		a.modulate = Color(0.55, 0.55, 0.65)
	h.add_child(a)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var hn := HBoxContainer.new()
	hn.add_theme_constant_override("separation", 8)
	v.add_child(hn)
	hn.add_child(Tema.label(m.nome_exibido(), 16, Color.WHITE, true))
	if m == destaque:
		var s := Tema.label("DESTAQUE", 12, Color("#3a2200"))
		s.add_theme_stylebox_override("normal", Tema.caixa(Tema.OURO, 8, Color.WHITE, 1, 2))
		hn.add_child(s)
	var partes: Array = []
	if int(d.derrubou) > 0:
		partes.append("derrubou %d" % int(d.derrubou))
	if int(d.criticos) > 0:
		partes.append("%d crítico%s" % [int(d.criticos), "s" if int(d.criticos) > 1 else ""])
	if m.caido():
		partes.append("caiu")
	var det := Tema.label(" · ".join(partes), 13, Tema.TEXTO_SUAVE)
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hn.add_child(det)
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, 18)
	b.show_percentage = false
	b.max_value = topo
	b.add_theme_stylebox_override("background", Tema.caixa(Color(1, 1, 1, 0.08), 8, Color(0, 0, 0, 0), 0, 0))
	b.add_theme_stylebox_override("fill", Tema.caixa(Tema.OURO if m == destaque else Tema.cor_elemento(String(m.elementos[0])), 8, Color(0, 0, 0, 0), 0, 0))
	v.add_child(b)
	var n := Tema.label("%d de dano" % int(d.causado), 13, Color.WHITE)
	n.add_theme_constant_override("outline_size", 5)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	n.position = Vector2(8, 0)
	b.add_child(n)
	b.ready.connect(func(): b.create_tween().tween_property(b, "value", float(d.causado), 0.6).set_delay(0.15 + 0.12 * k).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	h.custom_minimum_size = Vector2(larg, 48)
	return h
