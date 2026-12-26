class_name JanelaAlfa
extends Control
## Aviso antes da luta com o Selvagem Alfa (F1): quem é, contra o que ele é fraco, quem levar e como segurar o golpe.
## Uso: `if await JanelaAlfa.perguntar(camada, inimigo, time): lutar`.

signal escolheu(lutar: bool)
const VERMELHO := Color("#ff6a4a")
var btn_lutar: Button
var btn_sair: Button


static func perguntar(pai: Control, ini: Mistico, time: Array, dourado := false) -> bool:
	var w := JanelaAlfa.new()
	w._montar(pai, ini, time, dourado)
	var r: bool = await w.escolheu
	w.queue_free()
	return r


func _montar(pai: Control, ini: Mistico, time: Array, dourado := false) -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	pai.add_child(self)
	var f := ColorRect.new()
	f.color = Color(0.05, 0.01, 0.03, 0.78)
	f.size = size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL if not dourado else Color("#2f2010"), 18, VERMELHO if not dourado else InvasaoUI.OURO, 3, 24))
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	p.add_child(h)
	var a := ArteCriatura.new()
	a.de_mistico(ini)
	if dourado:
		a.modulate = Color(1.2, 1.06, 0.76)
	a.custom_minimum_size = Vector2(270, 270)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(a)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(500, 0)
	h.add_child(v)
	v.add_child(Tema.label("Selvagem Alfa!" if not dourado else "Alfa Dourado!", 30, VERMELHO if not dourado else InvasaoUI.OURO, true))
	v.add_child(Tema.label("%s%s  ·  Nv %d  ·  muito mais vida" % [ini.nome_exibido(), ini.marcas(), ini.nivel], 20, Color.WHITE, true))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	v.add_child(hb)
	for e in ini.elementos:
		hb.add_child(Tema.etiqueta_elemento(String(e)))
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	v.add_child(fr)
	fr.add_child(Tema.label("Fraco contra", 16, Tema.TEXTO_SUAVE))
	var fracos: Array = Dados.elementos.keys().filter(func(e): return Dados.multiplicador(String(e), ini.elementos) > 1.0)
	fracos.sort_custom(func(x, y): return Dados.multiplicador(String(x), ini.elementos) > Dados.multiplicador(String(y), ini.elementos))
	for e in fracos.slice(0, 4):
		fr.add_child(Tema.etiqueta_elemento(String(e)))
	var bons := Alfa.bons_contra(time, ini)
	_linha(v, "No seu time, %s." % ("leva vantagem: " + ", ".join(bons.map(func(m): return m.nome_exibido()))) if not bons.is_empty() else "Ninguém do seu time leva vantagem contra ele.",
		Color("#7dffa0") if not bons.is_empty() else Color("#ffb0a0"))
	_linha(v, "Ele junta força e solta um golpe enorme. Quando avisar, toque em Defender: tira só %d%% e ele perde a vez." % roundi(float(Alfa.cfg().guarda) * 100.0))
	_linha(v, "Vencer paga %d× Aço Negro e Pó Arcano, e %d pontos de batalha." % [int(Alfa.cfg().premio), Progressao.quanto_vale("alfa")] + (" E ele solta 1 %s." % Rotina.nome_item(String(Invasao.cfg().bau)) if dourado else ""), Tema.OURO)
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", 14)
	v.add_child(b)
	btn_sair = Tema.botao("Sair de perto", func(): escolheu.emit(false))
	btn_lutar = Tema.botao("Enfrentar", func(): escolheu.emit(true), true)
	for x in [btn_sair, btn_lutar]:
		x.custom_minimum_size = Vector2(200, 50)
		b.add_child(x)
	p.reset_size()
	(func(): p.position = ((Vector2(1280, 720) - p.size) * 0.5).round()).call_deferred()
	Som.voz_de(ini, 2.0, 0.8)


func _linha(v: VBoxContainer, t: String, cor := Tema.TEXTO) -> void:
	var l := Tema.label(t, 16, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(500, 0)
	v.add_child(l)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		escolheu.emit(ev.physical_keycode != KEY_ESCAPE)
