class_name TelaRunas
extends Control
## Antes de um duelo de magos: escolher a liga (1.000, 2.000 ou sem limite de PM). Cada cartão mostra o prêmio
## e como o time entra. O botão de baixo abre a explicação do 0/15/15 (TelaGuiaIV).

signal escolheu(id: String)  # "" = desistiu

const LARG := 398.0

var jogador: Jogador
var time: Array = []
var adversario := ""
var premio_fixo := 0  ## > 0: o duelo paga este Aço Negro em qualquer liga
var botoes := {}
var guia: TelaGuiaIV


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.08, 0.93)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_txt("Escolha a liga do duelo", 30, Tema.OURO, Vector2(0, 20), self, 1280, true)
	_txt("Contra %s. Quem passa do limite de PM entra enfraquecido até caber, só neste duelo." % adversario, 16, Tema.TEXTO, Vector2(0, 62), self, 1280)
	var x := 28.0
	for id in Runas.ordem():
		_cartao(String(id), Vector2(x, 100))
		x += LARG + 15
	var g := Tema.botao("Por que ATQ 0 é melhor com limite?", abrir_guia)
	g.position = Vector2(350, 652)
	g.custom_minimum_size = Vector2(390, 52)
	g.icon = load("res://arte/itens/escudo_duelo.png")
	g.add_theme_constant_override("icon_max_width", 28)
	add_child(g)
	botoes["guia"] = g
	var v := Tema.botao("Agora não [Esc]", func(): escolheu.emit(""))
	v.position = Vector2(756, 652)
	v.custom_minimum_size = Vector2(170, 52)
	add_child(v)


func abrir_guia() -> void:
	guia = TelaGuiaIV.new()
	guia.jogador = jogador
	guia.lista = time.duplicate()
	guia.fechou.connect(func():
		guia.queue_free()
		guia = null)
	add_child(guia)


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if guia:
			guia.fechou.emit()
		else:
			escolheu.emit("")


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg: float, forte := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.size = Vector2(larg, tam + 8)
	l.set_deferred("size", Vector2(larg, tam + 8))
	pai.add_child(l)
	return l


func _cartao(id: String, pos: Vector2) -> void:
	var inf := Runas.info(id)
	var cor := Color(String(inf.cor))
	var teto := int(inf.teto)
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(LARG, 538)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#171230").lerp(cor, 0.07), 16, cor, 2, 0))
	add_child(p)
	var ic := Tema.icone_item(String(inf.icone), 84)
	ic.position = Vector2(26, 16)
	ic.size = Vector2(84, 84)
	p.add_child(ic)
	_txt(String(inf.nome), 24, cor.lightened(0.25), Vector2(112, 16), p, LARG - 124, true)
	_txt("%s de PM" % Rotina.milhar(teto) if teto > 0 else "sem limite", 26, Tema.TEXTO, Vector2(112, 50), p, LARG - 124, true)
	var d := Tema.label(String(inf.texto), 14, Tema.TEXTO_SUAVE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.position = Vector2(20, 106)
	d.size = Vector2(LARG - 40, 42)
	p.add_child(d)
	var barra := Runas.problemas(time, id)
	if not barra.is_empty():
		d.text = " ".join(barra)
		d.add_theme_color_override("font_color", Color("#ff9d8f"))
	_txt("IV que rende mais aqui: %s" % ("0 / 15 / 15" if teto > 0 else "15 / 15 / 15"), 16, Color("#8fd0ff") if teto > 0 else Tema.OURO, Vector2(0, 150), p, LARG, true)
	_txt("+%s de Aço Negro" % Rotina.milhar(premio_fixo) if premio_fixo > 0 else "Aço Negro ×%s" % ("%.2f" % float(inf.mult_aco)).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", ","), 16, Color("#a8ecff"), Vector2(0, 180), p, LARG, true)
	if String(inf.bau) != "":
		var livre := Runas.bau_disponivel(jogador, id)
		var b := Tema.icone_item(String(inf.bau), 44)
		b.position = Vector2(70, 208)
		b.size = Vector2(44, 44)
		b.modulate = Color.WHITE if livre else Color(1, 1, 1, 0.35)
		p.add_child(b)
		_txt("%s na 1ª vitória" % Dados.itens[inf.bau].nome if livre else "Baú de hoje já ganho ✓", 14, Tema.OURO if livre else Tema.TEXTO_SUAVE, Vector2(116, 219), p, 220)
	else:
		_txt("Prêmio normal do duelo", 14, Tema.TEXTO_SUAVE, Vector2(0, 219), p, LARG)
	var y := 262.0
	for m in time.slice(0, 3):
		var pm: int = m.pm()
		var c := Panel.new()
		c.position = Vector2(14, y)
		c.size = Vector2(LARG - 28, 66)
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#100c22"), 10, Tema.cor_elemento(m.elementos[0]).darkened(0.3), 1, 0))
		p.add_child(c)
		var im := TextureRect.new()
		im.texture = load("res://arte/criaturas/%s.png" % m.especie_id)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(6, 3)
		im.size = Vector2(66, 60)
		c.add_child(im)
		_txt("%s  ·  %d/%d/%d" % [m.nome_exibido(), int(m.iv.atk), int(m.iv.def), int(m.iv.hp)], 16, Tema.TEXTO, Vector2(76, 6), c, 288, true)
		if teto > 0:
			var nota := Avaliacao.nota_duelo(m, teto)
			var ponto := Runas.no_ponto(m, id)
			_txt("PM %s → %s  ·  nota de duelo %d" % [Rotina.milhar(pm), Rotina.milhar(teto), nota] if not ponto else "★ No ponto: +8%% de vida  ·  PM %s" % Rotina.milhar(pm), 14, Tema.OURO if ponto else (Color("#8fd0ff") if nota >= 80 else Tema.TEXTO_SUAVE), Vector2(76, 34), c, 288)
		else:
			_txt("PM %s  ·  IV %d%%" % [Rotina.milhar(pm), m.iv_porcento()], 14, Tema.TEXTO_SUAVE, Vector2(76, 34), c, 288)
		y += 70
	var bt := Tema.botao("Duelar", func(): escolheu.emit(id), teto > 0)
	bt.disabled = not barra.is_empty()
	bt.position = Vector2((LARG - 230) / 2.0, 482)
	bt.custom_minimum_size = Vector2(230, 44)
	p.add_child(bt)
	botoes[id] = bt
