class_name TelaSelosVigilia
extends Control
## Antes (ou no meio) da Vigília na grama alta: quais selos ela pode gastar e quantos de cada ficam guardados.
## A escolha fica no save (Jogador.vigilia_selos) e vale para as próximas noites.

signal confirmou

const NOMES := {"cobre": "Selo de Cobre", "prata": "Selo de Prata", "ouro": "Selo de Ouro", "diamante": "Diamante"}
const RESERVAS := [0, 5, 10, 20, 50, 100]

var jogador: Jogador
var andando := false  # a vigília já está rodando: o botão só fecha
var botoes := {}  # testes: "cobre", "reserva_10", "comecar"


func _ready() -> void:
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes.clear()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.size = size
	add_child(fundo)
	move_child(fundo, 0)
	var p := PanelContainer.new()
	p.position = Vector2(290, 96)
	p.custom_minimum_size = Vector2(700, 0)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 22))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Tema.label("Selos da Vigília", 28, Tema.OURO, true))
	v.add_child(Tema.label("Marque os selos que o mago pode gastar sozinho. Nos outros ele não encosta.", 16, Tema.TEXTO_SUAVE))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	v.add_child(linha)
	var e := Vigilia.escolha(jogador)
	for s in Vigilia.SELOS:
		linha.add_child(_cartao(s, s in e.usar))
	v.add_child(Tema.label("Guardar sempre (de cada tipo marcado)", 17, Tema.OURO))
	var rl := HBoxContainer.new()
	rl.add_theme_constant_override("separation", 8)
	v.add_child(rl)
	for n in RESERVAS:
		var b := Tema.botao("Nenhum" if n == 0 else str(n), func():
			Vigilia.definir(jogador, e.usar, n)
			_montar(), int(e.reserva) == n)
		b.custom_minimum_size = Vector2(98, 44)
		rl.add_child(b)
		botoes["reserva_%d" % n] = b
	var livres := Vigilia.selos_livres(jogador)
	var frase := "Ela gasta no máximo %d selo%s e para sozinha." % [livres, "" if livres == 1 else "s"]
	if (e.usar as Array).is_empty():
		frase = "Marque pelo menos um selo."
	elif livres == 0:
		frase = "Com essa reserva não sobra selo para gastar."
	v.add_child(Tema.label(frase, 17, Tema.BOM if livres > 0 else Tema.RUIM))
	v.add_child(Tema.label("Captura da Vigília rende %d%% da Seiva Arcana: a cheia é de quem joga." % roundi(float(Vigilia.cfg().mistica) * 100), 14, Tema.TEXTO_SUAVE))
	var c := Tema.botao("Pronto" if andando else "Começar a Vigília", func(): confirmou.emit(), true)
	c.disabled = livres == 0 and not andando
	c.custom_minimum_size = Vector2(0, 52)
	v.add_child(c)
	botoes["comecar"] = c


func _cartao(s: String, ligado: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(157, 150)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var cor: Color = Tema.BOM if ligado else Tema.BORDA
	b.add_theme_stylebox_override("normal", Tema.caixa(Color("#24352b") if ligado else Tema.PAINEL_2, 12, cor, 3 if ligado else 2, 8))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#2c4235") if ligado else Tema.PAINEL_2.lightened(0.08), 12, Tema.OURO, 3, 8))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL_2, 12, Tema.OURO, 3, 8))
	b.pressed.connect(func():
		var e := Vigilia.escolha(jogador)
		var usar: Array = (e.usar as Array).duplicate()
		if s in usar:
			usar.erase(s)
		else:
			usar.append(s)
		Vigilia.definir(jogador, usar, int(e.reserva))
		_montar())
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var ic := Tema.icone_item("selo_" + s, 56)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)
	for t in [[NOMES[s], 17, Tema.TEXTO], ["Você tem %d" % jogador.inventario.quantidade("selo_" + s), 14, Tema.TEXTO_SUAVE],
			["✓ Pode gastar" if ligado else "Não gasta", 15, Tema.BOM if ligado else Tema.TEXTO_SUAVE]]:
		var l := Tema.label(t[0], t[1], t[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
	botoes[s] = b
	return b
