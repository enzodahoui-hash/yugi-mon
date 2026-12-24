class_name JanelaSim
extends Control
## Pergunta de sim ou não por cima de qualquer tela. JanelaSim.pedir(pai, título, texto, botão, ao_confirmar).

var btn_sim: Button
var btn_nao: Button


static func pedir(pai: Control, titulo: String, texto: String, sim: String, fn: Callable, nao := "Agora não") -> JanelaSim:
	var w := JanelaSim.new()
	w.size = Vector2(1280, 720)
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	pai.add_child(w)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.07, 0.72)
	f.size = Vector2(1280, 720)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(f)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 24))
	w.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(500, 0)
	p.add_child(v)
	var t := Tema.label(titulo, 26, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := Tema.label(texto, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(500, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	w.btn_nao = Tema.botao(nao, w.queue_free)
	w.btn_sim = Tema.botao(sim, func():
		w.queue_free()
		fn.call(), true)
	for b in [w.btn_nao, w.btn_sim]:
		b.custom_minimum_size = Vector2(200, 48)
		h.add_child(b)
	p.reset_size()
	p.position = ((Vector2(1280, 720) - p.get_combined_minimum_size()) * 0.5).round()
	return w
