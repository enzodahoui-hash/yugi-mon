class_name TelaCidade
extends Control
## Painel da Cidade [Tab]: todos os lugares do mapa atual com símbolo, o que se faz ali e "Ir até lá"
## (o mago anda sozinho, sem teleporte). No fim, os pontos mais perto: totem aceso e grama alta.

var mundo: Node = null
var jogador: Jogador
var _grade: GridContainer
var botoes := {}  # tipo -> Button (testes)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.93)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var titulo := Tema.label(String(mundo.mapa.nome), 32, Tema.OURO, true)
	titulo.position = Vector2(40, 16)
	add_child(titulo)
	var sub := Tema.label("Escolha um lugar e o mago vai andando até lá. O símbolo é o mesmo do letreiro na porta.", 16, Tema.TEXTO_SUAVE)
	sub.position = Vector2(42, 60)
	add_child(sub)
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 96)
	sc.size = Vector2(1200, 556)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	_grade = GridContainer.new()
	_grade.columns = 2
	_grade.add_theme_constant_override("h_separation", 12)
	_grade.add_theme_constant_override("v_separation", 10)
	sc.add_child(_grade)
	for l in mundo.lugares_do_painel():
		_grade.add_child(_cartao(l))


func _cartao(l: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(584, 84)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.95), 12, Color(Tema.OURO, 0.55), 2, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var ic := TextureRect.new()
	ic.texture = load("res://arte/mapa/lugar_%s.png" % l.tipo)
	ic.custom_minimum_size = Vector2(60, 60)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.modulate.a = 0.45 if l.em_breve else 1.0
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	v.add_child(Tema.label(String(l.nome), 19, Tema.TEXTO if not l.em_breve else Tema.TEXTO_SUAVE, true))
	var faz := Tema.label(String(l.faz), 15, Tema.TEXTO_SUAVE)
	faz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(faz)
	var lado := VBoxContainer.new()
	lado.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(lado)
	var passos := int(l.get("passos", 0))
	var b := Tema.botao("Ir até lá", func(): mundo.ir_ao_lugar(l, self))
	b.custom_minimum_size = Vector2(118, 40)
	b.focus_mode = Control.FOCUS_NONE
	lado.add_child(b)
	var d := Tema.label("%d passos" % passos if passos > 1 else "aqui do lado", 14, Tema.TEXTO_SUAVE)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lado.add_child(d)
	botoes[l.tipo] = b
	return p
