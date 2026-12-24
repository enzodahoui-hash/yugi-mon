class_name TelaVolta
extends Control
## Tela de volta depois de uma semana fora: onde o jogador parou, o que ganhou por descansar e um botão que leva
## até a missão em aberto. Nada aqui cobra o tempo perdido.

var m  # o mundo
var dias := 7


static func criar(mundo, fora: int) -> TelaVolta:
	var t := TelaVolta.new()
	t.m = mundo
	t.dias = fora
	return t


func _ready() -> void:
	size = Vector2(1280, 720)
	var j: Jogador = m.jogador
	var f := ColorRect.new()  # primeiro filho ColorRect: Esc fecha
	f.color = Color(0.03, 0.02, 0.07, 0.78)
	f.size = size
	add_child(f)
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 26))
	q.position = Vector2(290, 84)
	add_child(q)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(648, 0)
	q.add_child(v)
	v.add_child(Tema.label("Que bom ver você de novo, %s!" % j.nome, 28, Tema.OURO, true))
	v.add_child(_texto("Você parou no nível %d. Lugar: %s." % [j.nivel, m.mapa.nome], 17, Tema.TEXTO))
	var time := HBoxContainer.new()
	time.add_theme_constant_override("separation", 12)
	v.add_child(time)
	for x in j.time():
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 12, Tema.BORDA, 1, 6))
		var cv := VBoxContainer.new()
		c.add_child(cv)
		var a := ArteCriatura.new()
		a.especie_id = x.especie_id
		a.custom_minimum_size = Vector2(130, 92)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(a)
		var n := Tema.label("%s  Nv %d" % [x.nome_exibido(), x.nivel], 14)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(n)
		time.add_child(c)
	if Descanso.lutas(j) > 0:
		v.add_child(_linha("descanso_lareira", "Descanso guardado", "XP em dobro nas próximas %d lutas que você vencer." % Descanso.lutas(j), Tema.BOM))
	var id: String = m._missao_em_aberto()
	if id != "":
		var r := TelaMissoes.resumo(j, id)
		v.add_child(_linha("pergaminho", "Você estava em: %s" % r.titulo, String(r.texto) + ("  (%d de %d)" % [r.feito, r.total] if int(r.total) > 0 else ""), Tema.TEXTO))
	var torres := Ginasios.minhas(j).size()
	if torres > 0:
		v.add_child(_linha("lume", "Ginásios", "Suas criaturas ainda guardam %d torre%s." % [torres, "" if torres == 1 else "s"], Tema.TEXTO))
	var b := Tema.botao("Continuar a missão" if id != "" else "Voltar ao jogo", func():
		m._fechar_modal(self)
		if id != "":
			m.ir_para_missao(id), true)
	b.custom_minimum_size = Vector2(260, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


func _texto(t: String, tam: int, cor: Color) -> Label:
	var l := Tema.label(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(580, 0)
	return l


func _linha(icone: String, titulo: String, texto: String, cor: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Tema.icone_item(icone, 44))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(Tema.label(titulo, 17, Tema.OURO, true))
	v.add_child(_texto(texto, 15, cor))
	return h
