class_name TelaRunas
extends Control
## Antes de um duelo de magos: escolher a runa (teto de PM). Cada cartão mostra o prêmio e como o time entra.

signal escolheu(id: String)  # "" = desistiu

var jogador: Jogador
var time: Array = []
var adversario := ""
var botoes := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.08, 0.93)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_txt("Escolha a runa do duelo", 30, Tema.OURO, Vector2(0, 22), self, 1280, true)
	_txt("Contra %s. A runa limita o PM: quem passa entra enfraquecido até o teto, só neste duelo." % adversario, 16, Tema.TEXTO, Vector2(0, 64), self, 1280)
	var x := 28.0
	for id in Runas.ordem():
		_cartao(String(id), Vector2(x, 102))
		x += 309
	_txt("Com teto, vale mais ter ATQ baixo e DEF e HP altos (0/15/15). No duelo livre, o melhor é 15/15/15. Compare em Criaturas ▸ Evolução.", 15, Color("#8fd0ff"), Vector2(0, 622), self, 1280)
	var v := Tema.botao("Agora não [Esc]", func(): escolheu.emit(""))
	v.position = Vector2(540, 656)
	v.custom_minimum_size = Vector2(200, 44)
	add_child(v)


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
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
	p.size = Vector2(297, 510)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#171230").lerp(cor, 0.07), 16, cor, 2, 0))
	add_child(p)
	var ic := Tema.icone_item(String(inf.icone), 76)
	ic.position = Vector2(110, 10)
	ic.size = Vector2(76, 76)
	p.add_child(ic)
	_txt(String(inf.nome), 20, cor.lightened(0.25), Vector2(0, 88), p, 297, true)
	_txt("até %s de PM" % Rotina.milhar(teto) if teto > 0 else "sem limite de PM", 17, Tema.TEXTO, Vector2(0, 116), p, 297, true)
	var d := Tema.label(String(inf.texto), 13, Tema.TEXTO_SUAVE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.position = Vector2(16, 144)
	d.size = Vector2(265, 40)
	p.add_child(d)
	_txt("Aço Negro ×%s" % ("%.2f" % float(inf.mult_aco)).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", ","), 16, Color("#a8ecff"), Vector2(0, 190), p, 297, true)
	if String(inf.bau) != "":
		var livre := Runas.bau_disponivel(jogador, id)
		var b := Tema.icone_item(String(inf.bau), 40)
		b.position = Vector2(22, 216)
		b.size = Vector2(40, 40)
		b.modulate = Color.WHITE if livre else Color(1, 1, 1, 0.35)
		p.add_child(b)
		_txt("%s na 1ª vitória" % Dados.itens[inf.bau].nome if livre else "Baú de hoje já ganho ✓", 13, Tema.OURO if livre else Tema.TEXTO_SUAVE, Vector2(64, 225), p, 224)
	else:
		_txt("Prêmio normal do duelo", 13, Tema.TEXTO_SUAVE, Vector2(0, 225), p, 297)
	var y := 264.0
	for m in time.slice(0, 3):
		var pm: int = m.pm()
		var c := Panel.new()
		c.position = Vector2(12, y)
		c.size = Vector2(273, 58)
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#100c22"), 10, Tema.cor_elemento(m.elementos[0]).darkened(0.3), 1, 0))
		p.add_child(c)
		var im := TextureRect.new()
		im.texture = load("res://arte/criaturas/%s.png" % m.especie_id)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(4, 3)
		im.size = Vector2(54, 52)
		c.add_child(im)
		_txt(m.nome_exibido(), 14, Tema.TEXTO, Vector2(60, 5), c, 208, true)
		if teto > 0:
			var nota := Avaliacao.nota_duelo(m, teto)
			_txt("PM %s → %s  ·  IV de duelo %d" % [Rotina.milhar(pm), Rotina.milhar(teto), nota] if pm > teto else "PM %s  ·  IV de duelo %d" % [Rotina.milhar(pm), nota], 12, Color("#8fd0ff") if nota >= 80 else Tema.TEXTO_SUAVE, Vector2(60, 30), c, 208)
		else:
			_txt("PM %s  ·  IV %d%%" % [Rotina.milhar(pm), m.iv_porcento()], 12, Tema.TEXTO_SUAVE, Vector2(60, 30), c, 208)
		y += 62
	var bt := Tema.botao("Duelar", func(): escolheu.emit(id), teto > 0)
	bt.position = Vector2(48, 456)
	bt.custom_minimum_size = Vector2(200, 44)
	p.add_child(bt)
	botoes[id] = bt
