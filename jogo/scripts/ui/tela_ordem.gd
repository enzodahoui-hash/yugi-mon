class_name TelaOrdem
extends Control
## Escolha da cor (a Ordem) para quem já tinha um jogo salvo. No jogo novo a escolha fica ao lado do inicial (menu.gd).

signal escolheu(ordem: String)

var sugerida := "fogo"
var atual := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	atual = sugerida
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	var cor := Ginasios.cor(atual)
	PecasGinasio.fundo(self, cor)
	PecasGinasio.texto(self, "Escolha a sua cor", 38, Tema.OURO, Rect2(0, 30, 1280, 50), 1, true)
	PecasGinasio.texto(self, "Toda torre que você dominar fica com ela. É para sempre: sugerimos a do seu primeiro Místico.", 18, Tema.TEXTO, Rect2(140, 84, 1000, 30), 1)
	var i := 0
	for o in Ginasios.ordens():
		var b := Button.new()
		b.position = Vector2(40 + i * 172, 140 if o != atual else 128)
		b.size = Vector2(164, 340)
		b.custom_minimum_size = b.size
		b.focus_mode = Control.FOCUS_NONE
		var c: Color = Ginasios.cor(o)
		b.add_theme_stylebox_override("normal", Tema.caixa(Color("#1d1430").lerp(c, 0.28 if o == atual else 0.10), 16, Color.WHITE if o == atual else c, 4 if o == atual else 2, 0))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#1d1430").lerp(c, 0.36), 16, Color.WHITE, 3, 0))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#1d1430").lerp(c, 0.45), 16, Color.WHITE, 4, 0))
		b.pressed.connect(func():
			atual = o
			Som.efeito("ui_clique")
			_montar.call_deferred())
		add_child(b)
		PecasGinasio.figura(b, "res://arte/mapa/torre_%s_hd.png" % o, Rect2(10, 80, 144, 216))
		PecasGinasio.criatura(b, Mistico.criar(String(Dados.reinos.reinos[o].inicial), 5, RandomNumberGenerator.new()), Rect2(36, 34, 92, 92))
		PecasGinasio.texto(b, Ginasios.nome_ordem(o), 17, Color.WHITE, Rect2(4, 304, 156, 26), 1, true)
		i += 1
	PecasGinasio.texto(self, "%s%s" % [Ginasios.nome_ordem(atual), "  ·  a do seu primeiro Místico" if atual == sugerida else ""], 24, Ginasios.cor_clara(atual), Rect2(0, 506, 1280, 34), 1, true)
	PecasGinasio.texto(self, "As 7 cores valem o mesmo: nenhuma dá vantagem na luta.", 16, Tema.TEXTO_SUAVE, Rect2(0, 542, 1280, 26), 1)
	PecasGinasio.botao(self, "Ficar com esta cor", Rect2(480, 590, 320, 60), func(): escolheu.emit(atual), true, 20)
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break
